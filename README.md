# Goldonos

Free readable economy-analysis addon for World of Warcraft: Forever.

## Current controlled test preview: 0.2.0-dev
- /goldonos or /gdns opens tracker, Crafting opens economy panel. Sync/Export/Merge import hidden, internal codec retained.
- Existing character, skills, bags and learned recipe capture unchanged. Back up WTF and addon with WoW closed; replace only Goldonos folder. Same Goldonos.lua SavedVariables file contains the new economy data. Manual file transfer overwrites, not merges.
- In Crafting, select actual ruleset PVP/PVE/HC. Only use faction AH, not neutral. Open own profession, select a learned simple item recipe; click Capture recipe once. Open native AH Buy tab, manually search/open a commodity; click Capture AH item. No search performed by addon. Five seconds between economy captures.
- Calc: choose recipe ID (auto-filled on capture), desired units (default 10, 1/10/100/custom) and editable assumed AH cut (5% default). Observe material depth, gross, cut, estimated profit and ROI, plus independent one-level buy/make component comparisons. Missing price/depth means unknown. Manual unit price in copper as fallback, clearly marked. Prices are snapshots, not sales.
- 61/61 local mock tests. In-game verification pending. Fixed yield and simple required item recipes only; actual selected API behavior may differ. No history, demand or automatic crafting/AH operations.

[Audit](audits/0.2.0-dev-2026-12-11.md) | [Live retest plan](tests/0.2.0-dev-plan.md) | [Previous live QA](tests/0.1.2-dev-live-feedback.md).

Independent project, not approved by Blizzard. Keep SavedVariables private. No automation, external network requests, AH queries or client modifications. Stop on protected errors or significant slowdown.

Planned: bulk schematic capture after live validation, complete recipe catalog, all-market support, optimized dependency costs, profit/hour, market history and estimated demand (distinct from own completed sales), manual deal finder, profession leveling/upgrade planner, dashboard. Automatic sync deferred.
