# Goldonos

Free readable economy-analysis addon for World of Warcraft: Forever.

## Current controlled test release: 0.1.1-dev
- /goldonos or /gdns opens the tracker; /gdns diag opens diagnostics; Back returns.
- Capture All reads own character, skills, bags and the currently open eligible own profession. If closed, recipes are skipped/refused and other snapshots can succeed. Five-second gap between entire capture actions. Separate capture buttons retained for debugging.
- Full two-part name and region replace realm identity. No realm or layer queries; ruleset tracking is pending.
- Sync: Export, Ctrl+C, transfer private text to other device, Sync, Ctrl+V, Merge import. No automatic cloud sync.
- 85/85 local mock tests; live hotfix retest pending. Back up WTF and addon while game closed; replace only the inner Goldonos addon folder, preserve SavedVariables. Do not mix earlier blocked builds. Counter source indicates whether a prior table loaded; absent data cannot be recovered by the addon.

[Hotfix audit](audits/0.1.1-dev-2026-12-11.md) | [Retest plan](tests/0.1.1-dev-plan.md) | [Original failed live report](tests/0.1.0-dev-live-feedback.md).

No auction scans, mailbox collection, automated gameplay, external requests or automatic sync. Independent free project, not approved by Blizzard. Keep SavedVariables and exports private.

Planned: crafting costs, profit/ROI, quantities, buy vs craft, available/unavailable recipes, cheapest and profitable profession leveling, upgrade planning, market history and estimated demand, personal sales, market timing, manually controlled deal finding and shopping lists. Separate API, data licensing and ToS review for each new feature.
