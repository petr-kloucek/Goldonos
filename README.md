# Goldonos

Free readable economy-analysis addon for World of Warcraft: Forever.

## Current controlled test preview: 0.2.1-dev
- Close WoW, back up WTF and addon; replace only Goldonos folder. Same SavedVariables schema, no reset. Manual offline file transfer overwrites, not merges. Sync controls hidden.
- /gdns -> Crafting -> select actual PVP/PVE/HC. Faction AH only, not neutral.
- Open own profession, clear search and show learned recipes. Click Capture next 20; repeat after 5 seconds until List finished. Unsupported ordinary recipes skipped; unexpected/restricted data aborts entire current batch. Single Capture recipe remains.
- Recipe list: name/owner/profession filters, profit/name sort, clickable rows, quantity default 10, 1/10/100/custom. List ranks direct buy-all; click for recursive plans.
- Calc: Buy All, Craft All known components, Best found (heuristic, not guaranteed optimum), cash/stock value, combined shopping list, price impact. Stock OFF by default; opt-in uses saved bags of selected recipe owner only, no recorded ruleset; confirm age and market. Missing Recipes lists tracker IDs without schematics, not verified market membership.
- AH capture unchanged: manually open commodity in native Buy and Capture AH item. No queries sent by addon. Manual prices still copper; outputs g/s/c. Fee 5% default assumed, editable. Prices are snapshots, not sales.
- 89/89 local mock tests. In-game verification pending; stop on restricted/protected errors or slowdown. No automatic AH/craft actions, external tools or sync. Public readable source, not approved by Blizzard.

[Audit](audits/0.2.1-dev-2026-12-14.md) | [Live retest plan](tests/0.2.1-dev-plan.md) | [Previous QA](tests/0.2.0-dev-live-feedback.md).

Planned: easier AH acquisition within ToS, market history and estimated demand (distinct from own completed sales), non-commodity pricing, complete recipe catalog, improved global optimization, profit/hour, manual deal finder, profession leveling/upgrade planner, gathering and dashboard. Automatic sync deferred.
