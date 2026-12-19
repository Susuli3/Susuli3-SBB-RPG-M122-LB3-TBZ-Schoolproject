"""Small, independent, executable reference model for selected SBB JRPG v0.10 rules.

NOT a translation of the entire game, NOT a Python version of the UI, and NOT
proof that the PowerShell implementation works. Intended for independent
expected-outcome tests and comparison with the native PowerShell regression tests.
"""
from __future__ import annotations

from dataclasses import dataclass, field
from decimal import Decimal, ROUND_HALF_UP
from math import ceil, floor
from pathlib import Path
import re

SOURCE = Path(__file__).resolve().parents[2]
RULES_FILE = SOURCE / 'Module' / 'Wirtschaft' / 'Daten' / 'Wirtschaft.psd1'
IDS = ('Second', 'First', 'Restaurant', 'Doppelstock', 'Compliance',
       'BahnhofJoker', 'Traktion', 'Energie')


def numeric_rule(name: str) -> int:
    """Read scalar numbers from existing PowerShell data tables; fail closed."""
    source = RULES_FILE.read_text(encoding='utf-8-sig')
    match = re.search(r'^\s*' + re.escape(name) + r'\s*=\s*(\d+)\s*(?:#.*)?$', source, re.M)
    if match is None:
        raise ValueError(f'Cannot parse PowerShell economy rule: {name}')
    return int(match.group(1))


def initial_stock() -> dict[str, int]:
    source = RULES_FILE.read_text(encoding='utf-8-sig')
    match = re.search(r'\bStock\s*=\s*@\{([^{}]*)\}', source, re.S)
    if match is None:
        raise ValueError('Cannot parse PowerShell Stock data table')
    result = dict((k, int(v)) for k, v in re.findall(r'\b(Second|First|Restaurant)\s*=\s*(\d+)', match.group(1)))
    if set(result) != {'Second', 'First', 'Restaurant'}:
        raise ValueError('Unexpected PowerShell stock categories')
    return result


def round_away_positive(number: float) -> int:
    """Math.Round(x, 0, MidpointRounding.AwayFromZero), for nonnegative x."""
    if number < 0:
        raise ValueError('Prices cannot be negative')
    return int(Decimal(str(number)).quantize(Decimal('1'), rounding=ROUND_HALF_UP))


def round_even(number: float) -> int:
    """PowerShell's default Math.Round uses midpoint-to-even."""
    return round(number)


@dataclass
class Benefit:
    product: str = '*'
    remaining_purchases: int = 0
    fixed_price: int = 0
    discount_percent: int = 0


@dataclass
class Wagon:
    kind: str
    passengers: int
    capacity: int
    derailed: bool = False
    invalid_tickets: int = 0
    persistent_invalid_tickets: int = 0
    decks: int = 1


@dataclass
class Train:
    wagons: list[Wagon] = field(default_factory=list)
    money: int = 120
    vip_boost_attacks: int = 0
    vip_cooldown: int = 0
    chaos_cooldown: int = 0
    first_class_disruption_attacks: int = 0
    inspector_used_segment: int = -1
    inspector: bool = True
    owned_wagons: list[Wagon] = field(default_factory=list)


@dataclass
class Market:
    demand: dict[str, int] = field(default_factory=lambda: dict.fromkeys(IDS, 0))
    stock: dict[str, int] = field(default_factory=initial_stock)
    completed_battles: int = 0
    loot_misses: int = 0
    cooling_single: int = 0
    cooling_all: int = 0
    active_benefit: Benefit | None = None
    active_contract: tuple[str, int] | None = None


def shop_price(market: Market, item: str, base: int, upgrade_level: int = 0) -> int:
    if item not in market.demand:
        raise ValueError(f'Unknown product: {item}')
    growth = 1 + numeric_rule('DemandGrowthPercent') / 100
    level_growth = 1 + numeric_rule('UpgradeGrowthPercent') / 100
    price = round_away_positive(base * level_growth ** max(0, upgrade_level)
                                * growth ** max(0, market.demand[item]))
    benefit = market.active_benefit
    if benefit is not None and benefit.remaining_purchases > 0 and benefit.product in ('*', item):
        if benefit.fixed_price > 0:
            price = min(price, benefit.fixed_price)
        if benefit.discount_percent > 0:
            price = round_away_positive(price * (100 - benefit.discount_percent) / 100)
    return max(1, price)


def purchase(market: Market, item: str) -> None:
    if item not in market.demand:
        raise ValueError(f'Unknown product: {item}')
    if item in market.stock:
        if market.stock[item] <= 0:
            raise ValueError('Out of stock')
        market.stock[item] -= 1
    market.demand[item] += 1
    benefit = market.active_benefit
    if benefit is not None and benefit.remaining_purchases > 0 and benefit.product in ('*', item):
        benefit.remaining_purchases -= 1
        if benefit.remaining_purchases <= 0:
            market.active_benefit = None


def resell(market: Market, train: Train, index: int, base: int, double_deck_base: int) -> int:
    if not 0 <= index < len(train.owned_wagons):
        return 0
    wagon = train.owned_wagons[index]
    if wagon.kind not in market.stock:
        return 0
    value = base + (double_deck_base if wagon.decks > 1 else 0)
    resale = floor(value * numeric_rule('ResalePercent') / 100)
    train.owned_wagons.pop(index)
    train.money += resale
    market.stock[wagon.kind] += 1
    market.demand[wagon.kind] = max(0, market.demand[wagon.kind] - 1)
    return resale


def complete_battle_market(market: Market) -> None:
    market.completed_battles += 1
    if market.completed_battles % numeric_rule('StockRestockEveryBattles') == 0:
        for item, original in initial_stock().items():
            market.stock[item] = max(market.stock[item], original)
    if market.completed_battles % numeric_rule('DemandRecoveryEveryBattles') == 0:
        for item in market.demand:
            market.demand[item] = max(0, market.demand[item] - 1)


def roll_market_loot(market: Market, roll: int, type_roll: int) -> str:
    """Use explicit 1..100 inputs for reproducible test runs."""
    if not (1 <= roll <= 100 and 1 <= type_roll <= 100):
        raise ValueError('Deterministic rolls must be 1..100')
    eligible = (roll <= numeric_rule('MarketDropPercent') or
                market.loot_misses >= numeric_rule('DropGuaranteeAfterMisses'))
    if not eligible:
        market.loot_misses += 1
        return ''
    market.loot_misses = 0
    if type_roll <= 70:
        market.cooling_single += 1
        return 'Nachschublieferung'
    market.cooling_all += 1
    return 'Marktberuhigung'


def cool_market(market: Market, kind: str, item: str = '') -> bool:
    if kind == 'Einzel':
        if market.cooling_single < 1 or item not in market.demand or market.demand[item] <= 0:
            return False
        market.demand[item] = max(0, market.demand[item] - numeric_rule('SingleCoolingPoints'))
        market.cooling_single -= 1
        return True
    if kind == 'Alle':
        if market.cooling_all < 1 or not any(market.demand.values()):
            return False
        for key in market.demand:
            market.demand[key] = max(0, market.demand[key] - numeric_rule('GlobalCoolingPoints'))
        market.cooling_all -= 1
        return True
    return False


def inspection_fine(ejected: int, money: int) -> int:
    uncapped = max(0, ejected) * numeric_rule('FinePerEjectedPassenger')
    cap = floor(max(0, money) * numeric_rule('FineMaximumPercentOfMoney') / 100)
    return min(uncapped, cap)


def vip_ability(actor: Train) -> bool:
    if actor.vip_cooldown > 0:
        return False
    first = [w for w in actor.wagons if w.kind == 'First' and not w.derailed]
    total = sum(w.passengers for w in first)
    if total < 4:
        return False
    amount = max(1, ceil(total * .20))
    second = [w for w in actor.wagons if w.kind == 'Second' and not w.derailed]
    if sum(max(0, w.capacity - w.passengers) for w in second) < amount:
        return False
    remaining = amount
    for source in first:
        if not remaining:
            break
        moved = min(source.passengers, remaining)
        source.passengers -= moved
        source.invalid_tickets = min(source.passengers, source.invalid_tickets)
        source.persistent_invalid_tickets = min(source.passengers, source.persistent_invalid_tickets)
        left = moved
        for target in second:
            added = min(left, max(0, target.capacity - target.passengers))
            target.passengers += added
            left -= added
            if not left:
                break
        remaining -= moved
    assert remaining == 0
    actor.vip_boost_attacks = 2
    actor.vip_cooldown = 3
    return True


def chaos_ability(actor: Train, opponent: Train) -> bool:
    if actor.chaos_cooldown > 0:
        return False
    if not any(w.kind == 'First' and not w.derailed and w.passengers > 0 for w in opponent.wagons):
        return False
    second = [w for w in actor.wagons if w.kind == 'Second' and not w.derailed]
    total = sum(w.passengers for w in second)
    if total < 6:
        return False
    amount = max(1, ceil(total * .15))
    if sum(max(0, w.passengers - w.invalid_tickets) for w in second) < amount:
        return False
    remaining = amount
    for w in second:
        count = min(max(0, w.passengers - w.invalid_tickets), remaining)
        w.invalid_tickets += count
        w.persistent_invalid_tickets += count
        remaining -= count
    assert remaining == 0
    opponent.first_class_disruption_attacks = 2
    actor.chaos_cooldown = 3
    return True


def shuffle_invalid_tickets(train: Train, percent: int) -> None:
    if not 0 <= percent <= 100:
        raise ValueError('Pass an explicit deterministic percentage')
    for w in train.wagons:
        if w.derailed or w.passengers <= 0:
            w.invalid_tickets = 0
            continue
        persistent = min(w.passengers, max(0, w.persistent_invalid_tickets))
        w.persistent_invalid_tickets = persistent
        w.invalid_tickets = persistent + floor((w.passengers - persistent) * percent / 100)


def can_inspect(inspector: Train, segment: int, station_window_turn: int | None = None,
                current_turn: int | None = None) -> bool:
    if not inspector.inspector:
        return False
    if station_window_turn is not None and station_window_turn == current_turn:
        return False
    return inspector.inspector_used_segment != segment


def inspect_once(inspector: Train, segment: int) -> bool:
    if not can_inspect(inspector, segment):
        return False
    inspector.inspector_used_segment = segment
    return True


def start_contract(market: Market, contract_id: str, reputation: int) -> bool:
    min_reputation = {'Ersatzteile': 0, 'Liefergarantie': 10, 'Rahmenvertrag': 20}
    if (contract_id not in min_reputation or reputation < min_reputation[contract_id]
            or market.active_contract is not None or market.active_benefit is not None):
        return False
    market.active_contract = (contract_id, 0)
    return True


def advance_contract(market: Market, victory: bool, derail_occurred: bool = False,
                     ejections: int = 0, level_difference: int = 0) -> str:
    if market.active_contract is None:
        return ''
    contract_id, progress = market.active_contract
    qualified = {'Ersatzteile': victory and not derail_occurred,
                 'Liefergarantie': victory and level_difference >= 2,
                 'Rahmenvertrag': victory and ejections == 0}[contract_id]
    if not qualified:
        return 'no progress'
    progress += 1
    required = {'Ersatzteile': 2, 'Liefergarantie': 1, 'Rahmenvertrag': 4}[contract_id]
    if progress < required:
        market.active_contract = (contract_id, progress)
        return f'{progress}/{required}'
    if contract_id == 'Ersatzteile':
        market.active_benefit = Benefit(product='Second', remaining_purchases=3, discount_percent=15)
    elif contract_id == 'Liefergarantie':
        market.active_benefit = Benefit(product='First', remaining_purchases=3,
                                        fixed_price=shop_price(market, 'First', 55))
        market.stock['First'] = max(3, market.stock['First'] + 2)
    else:
        market.active_benefit = Benefit(product='*', remaining_purchases=5, discount_percent=10)
    market.active_contract = None
    return 'completed'


def region_access(region: str, level: int, reputation: int, defeated_bosses: set[str]) -> bool:
    requirements = {'Mittelland': (1, 0, None),
                    'Alpenraum': (3, 10, 'Mittelland'),
                    'Ostschweiz': (5, 25, 'Alpenraum')}
    if region not in requirements:
        return False
    min_level, min_rep, boss = requirements[region]
    return level >= min_level and reputation >= min_rep and (boss is None or boss in defeated_bosses)


def boss_unlocked(region: str, level: int, wins: int, defeated_bosses: set[str]) -> bool:
    return level >= 2 and wins >= 3 and region not in defeated_bosses
