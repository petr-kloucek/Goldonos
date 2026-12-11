# Goldonos

Free, readable economy analysis addon for World of Warcraft: Forever.

## Current controlled test release: 0.1.0-dev
- /goldonos: Characters, Professions, Recipes, Bags, Sync.
- /goldonos diag: previous diagnostic panel.
- Capture character, skills, recipes and bags manually, with at least 5 seconds between captures. Open your own profession window before capturing recipes. Snapshots are local, account-wide, and timestamped; recipe results are explicitly partial.
- Bags include backpack and equipped bags 0–4 only, not bank/equipped gear.
- Sync: Export, copy private text, paste in Sync on the other device, Merge import. Use only your own exports. Do not publish SavedVariables or exports.

Close WoW and back up your prior addon and WTF/SavedVariables. Replace only the inner Goldonos addon folder in Interface/AddOns. Do not bypass restrictions or incompatibility. See [live test plan](tests/0.1.0-dev-plan.md) and [API & ToS audit](audits/0.1.0-dev-2026-12-11.md).

14 previous + 43 new local mock tests passed; the new module is not yet tested in the live client. The old diagnostic counter is retained and a separate tracker DB is initialized. No auction scans, mailbox collection, automated gameplay, external requests or automatic sync. Independent free project, not approved by Blizzard. No paid features, ads or donation requests.

Planned: crafting costs, profit/ROI, quantities, buy vs craft, available/unavailable recipes, cheapest and profitable profession leveling, upgrade planning, market history and estimated demand, personal sales, market timing, manually controlled deal finding and shopping lists. Separate API, data licensing and ToS review for each new feature.
