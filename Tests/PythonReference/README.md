# SBB JRPG v0.10 — Python reference tests (experimental)

This is **test infrastructure, not a second game**. No PowerShell files, runtime dependencies, save formats or gameplay features have been modified. Python is optional; the PowerShell CLI remains the only official implementation.

## Run

From this directory, run:

```sh
python -m unittest discover -v
```

Requires Python 3.10+ and uses the standard library only. No network needed.

## What is covered

- Reads economy constants and initial stock directly from `Module/Wirtschaft/Daten/Wirtschaft.psd1`.
- Calculates purchase/upgrade prices and fixed-price/discount contract benefits.
- Exercises stock and demand, resale, periodic restock, market cooling and guaranteed loot.
- Calculates percentage-capped inspection fines.
- Simulates VIP / Klassenchaos passenger and ticket-count changes, ability eligibility/cooldowns, ticket reroll persistence, and inspector segment restriction.
- Exercises supplier contract completion and regional unlock predicates.

## Scope and truthfulness

The Python model is an **independent specification mirror**, not a byte-for-byte translation and **cannot invoke PowerShell** in this environment. Tests establish that this Python implementation gives the expected answers for explicitly asserted scenarios. They **do not prove the PowerShell game executes correctly**. Some important behaviours are intentionally *not* modelled, including wagon HP and damage calculations, complete train battle lifecycle, CUI layout, API lookup, JSON migrations, signing, WPF and Windows PowerShell 5.1 compatibility.

It is possible for both languages to share a design mistake, and possible for PowerShell to have unique bugs despite Python tests passing. To test the actual game on Windows, still run:

```powershell
.\SBB-JRPG-Tests.ps1 -SelfTest
```

## Recommended incremental process

1. Define a gameplay rule and a small, deterministic example with expected results.
2. Implement the real feature in PowerShell and add a native regression assertion.
3. Mirror only its pure, deterministic calculation in Python and assert the same expected results.
4. Run Python tests here; run PowerShell tests on Windows or suitable CI regularly.
5. Use disagreements to identify where to inspect the real implementation, rather than assuming the Python model is authoritative.

Do not grow this into a full duplicated GUI/game unless there is a clear reason: keeping two full codebases in sync is a substantial maintenance cost for an ICT school project.
