"""Deterministic reference tests for PowerShell game rules (run: python -m unittest discover -v)."""
import unittest
from pathlib import Path

from reference import (SOURCE, Market, Train, Wagon, Benefit, initial_stock,
    numeric_rule, shop_price, purchase, resell, complete_battle_market,
    roll_market_loot, cool_market, inspection_fine, vip_ability, chaos_ability,
    shuffle_invalid_tickets, can_inspect, inspect_once, start_contract,
    advance_contract, region_access, boss_unlocked)


class ReferenceTests(unittest.TestCase):
    def test_data_loaded_from_powershell_psd1(self):
        self.assertEqual(numeric_rule('DemandGrowthPercent'), 6)
        self.assertEqual(numeric_rule('UpgradeGrowthPercent'), 30)
        self.assertEqual(initial_stock(), {'Second': 3, 'First': 2, 'Restaurant': 1})

    def test_first_upgrade_price_preserved(self):
        self.assertEqual(shop_price(Market(), 'Compliance', 35, 0), 35)

    def test_upgrade_30_percent_and_away_from_zero_rounding(self):
        self.assertEqual(shop_price(Market(), 'Compliance', 35, 1), 46)

    def test_demand_increases_price_and_reduces_stock(self):
        market = Market()
        purchase(market, 'Second')
        self.assertEqual(market.stock['Second'], 2)
        self.assertEqual(market.demand['Second'], 1)
        self.assertEqual(shop_price(market, 'Second', 45), 48)

    def test_out_of_stock_cannot_purchase(self):
        market = Market(stock={'Second': 0, 'First': 2, 'Restaurant': 1})
        with self.assertRaises(ValueError):
            purchase(market, 'Second')
        self.assertEqual(market.demand['Second'], 0)

    def test_resale_half_base_price_rounds_down(self):
        market = Market()
        train = Train(owned_wagons=[Wagon('Second', 0, 40)])
        self.assertEqual(resell(market, train, 0, 45, 65), 22)
        self.assertEqual(train.money, 142)
        self.assertEqual(train.owned_wagons, [])
        self.assertEqual(market.stock['Second'], 4)

    def test_double_deck_resale(self):
        market = Market()
        train = Train(owned_wagons=[Wagon('First', 0, 20, decks=2)])
        self.assertEqual(resell(market, train, 0, 55, 65), 60)

    def test_market_restock_and_demand_recovery_every_two_battles(self):
        market = Market()
        purchase(market, 'Second')
        complete_battle_market(market)
        self.assertEqual((market.stock['Second'], market.demand['Second']), (2, 1))
        complete_battle_market(market)
        self.assertEqual((market.stock['Second'], market.demand['Second']), (3, 0))

    def test_market_12_percent_drop_threshold(self):
        market = Market()
        self.assertEqual(roll_market_loot(market, 12, 80), 'Marktberuhigung')
        self.assertEqual(market.cooling_all, 1)

    def test_market_eighth_win_pity_guarantee(self):
        market = Market()
        for i in range(7):
            self.assertEqual(roll_market_loot(market, 100, 50), '')
        self.assertEqual(roll_market_loot(market, 100, 50), 'Nachschublieferung')
        self.assertEqual(market.loot_misses, 0)

    def test_targeted_cooling_reduces_three(self):
        market = Market(cooling_single=1)
        market.demand['First'] = 5
        self.assertTrue(cool_market(market, 'Einzel', 'First'))
        self.assertEqual(market.demand['First'], 2)
        self.assertEqual(market.cooling_single, 0)

    def test_cooling_not_consumed_when_no_demand(self):
        market = Market(cooling_all=1)
        self.assertFalse(cool_market(market, 'Alle'))
        self.assertEqual(market.cooling_all, 1)

    def test_global_cooling_reduces_all(self):
        market = Market(cooling_all=1)
        market.demand['First'] = 3
        market.demand['Second'] = 2
        self.assertTrue(cool_market(market, 'Alle'))
        self.assertEqual((market.demand['First'], market.demand['Second']), (2, 1))

    def test_inspection_fines_capped_at_twenty_percent_of_cash(self):
        self.assertEqual(inspection_fine(6, 20), 4)
        self.assertEqual(inspection_fine(3, 100), 12)
        self.assertEqual(inspection_fine(0, 100), 0)
        self.assertEqual(inspection_fine(5, 3), 0)

    def test_vip_moves_20_percent(self):
        actor = Train([Wagon('First', 20, 30), Wagon('Second', 12, 35)])
        self.assertTrue(vip_ability(actor))
        self.assertEqual([w.passengers for w in actor.wagons], [16, 16])
        self.assertEqual(actor.vip_boost_attacks, 2)
        self.assertEqual(actor.vip_cooldown, 3)

    def test_vip_fails_without_free_second_class_space_and_is_non_consuming(self):
        actor = Train([Wagon('First', 20, 30), Wagon('Second', 12, 12)])
        self.assertFalse(vip_ability(actor))
        self.assertEqual([w.passengers for w in actor.wagons], [20, 12])
        self.assertEqual(actor.vip_cooldown, 0)

    def test_chaos_invalidates_15_percent_and_debuffs_enemy(self):
        actor = Train([Wagon('First', 16, 30), Wagon('Second', 16, 35)])
        target = Train([Wagon('First', 12, 30)])
        self.assertTrue(chaos_ability(actor, target))
        self.assertEqual(actor.wagons[1].persistent_invalid_tickets, 3)
        self.assertEqual(target.first_class_disruption_attacks, 2)
        self.assertEqual(actor.chaos_cooldown, 3)

    def test_chaos_fails_without_opponent_first_class(self):
        actor = Train([Wagon('Second', 20, 35)])
        target = Train([Wagon('Second', 20, 35)])
        self.assertFalse(chaos_ability(actor, target))
        self.assertEqual(actor.wagons[0].persistent_invalid_tickets, 0)

    def test_persistent_invalid_tickets_survive_reroll(self):
        actor = Train([Wagon('Second', 16, 35, persistent_invalid_tickets=3)])
        shuffle_invalid_tickets(actor, 0)
        self.assertEqual(actor.wagons[0].invalid_tickets, 3)
        shuffle_invalid_tickets(actor, 20)
        self.assertEqual(actor.wagons[0].invalid_tickets, 5)
        self.assertEqual(actor.wagons[0].persistent_invalid_tickets, 3)

    def test_inspector_once_per_segment(self):
        inspector = Train()
        self.assertTrue(inspect_once(inspector, 0))
        self.assertFalse(inspect_once(inspector, 0))
        self.assertTrue(can_inspect(inspector, 1))
        self.assertFalse(can_inspect(inspector, 1, station_window_turn=5, current_turn=5))

    def test_supplier_contract_requires_clean_two_wins(self):
        market = Market()
        self.assertTrue(start_contract(market, 'Ersatzteile', reputation=0))
        self.assertEqual(advance_contract(market, victory=True, derail_occurred=True), 'no progress')
        self.assertEqual(advance_contract(market, victory=True), '1/2')
        self.assertEqual(advance_contract(market, victory=True), 'completed')
        self.assertEqual(market.active_benefit.remaining_purchases, 3)
        self.assertEqual(shop_price(market, 'Second', 45), 38)

    def test_supplier_discount_consumes_three_eligible_purchases(self):
        market = Market(active_benefit=Benefit(product='Second', remaining_purchases=3, discount_percent=15))
        purchase(market, 'First')
        self.assertEqual(market.active_benefit.remaining_purchases, 3)
        purchase(market, 'Second')
        purchase(market, 'Second')
        purchase(market, 'Second')
        self.assertIsNone(market.active_benefit)

    def test_region_requires_boss_and_level_and_reputation(self):
        self.assertFalse(region_access('Alpenraum', 3, 10, set()))
        self.assertTrue(region_access('Alpenraum', 3, 10, {'Mittelland'}))
        self.assertFalse(region_access('Ostschweiz', 5, 24, {'Alpenraum'}))

    def test_boss_requires_level_and_three_wins(self):
        self.assertFalse(boss_unlocked('Mittelland', 1, 3, set()))
        self.assertTrue(boss_unlocked('Mittelland', 2, 3, set()))
        self.assertFalse(boss_unlocked('Mittelland', 2, 3, {'Mittelland'}))

    def test_native_powershell_files_are_present(self):
        for relative in ('Module/Wirtschaft/Logik/Markt.ps1',
                         'Module/Kampf/Regeln/Wagenfaehigkeiten.ps1',
                         'Module/Kampf/Regeln/Billetkontrolle.ps1',
                         'Tests/WirtschaftUndFaehigkeiten.ps1'):
            self.assertTrue((SOURCE / relative).is_file(), relative)


if __name__ == '__main__':
    unittest.main()
