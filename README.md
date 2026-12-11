# Goldonos

Free readable economy-analysis addon for World of Warcraft: Forever.

## Current controlled test release: 0.1.2-dev
- /goldonos or /gdns opens tracker; /gdns diag opens diagnostics; Back returns.
- Capture All reads own character, skills, bags and currently open eligible own profession. Five-second gap between actions.
- Recipe hotfix: clear search and show learned recipes in your own profession window before capture. The list is partial, not a complete catalog. No automatic filter changes.
- Full two-part name and region; no realm or layer queries; rulesets pending.
- Sync: Export, Ctrl+C, transfer private text to other device, Sync, Ctrl+V, Merge import.
- 28/28 focused local mock tests passed for this release. Previous 85-test suite is historical; not rerun. Live retest pending. Back up WTF and addon while game closed; replace only inner Goldonos addon folder.

[Hotfix audit](audits/0.1.2-dev-2026-12-11.md) | [Retest plan](tests/0.1.2-dev-plan.md).

No auction scans, mailbox collection, automated gameplay, external requests or automatic sync. Independent free project, not approved by Blizzard. Keep SavedVariables and exports private.

Planned: crafting costs, profit/ROI, quantities, buy vs craft, available/unavailable recipes, cheapest and profitable profession leveling, upgrade planning, market history and estimated demand, personal sales, market timing, manually controlled deal finding and shopping lists. Separate API, data licensing and ToS review for each new feature.
