# Goldonos

Private WoW Forever economy addon. Version 0.0.1-dev, diagnostic candidate, NOT approved for live use.

Read [PROJECT_STATE.md](PROJECT_STATE.md), [REQUIREMENTS.md](REQUIREMENTS.md), [COMPLIANCE.md](COMPLIANCE.md), and [tests/TEST_CASES.md](tests/TEST_CASES.md) before working or testing.

The addon lives in `Goldonos/`. Its target TOC is 16001 (Forever 1.60.1). No dependencies, AH requests, external communication or game actions. No distribution or public repository authorized.

**Release gate:** do not load in the live game until the private-source policy question is resolved. Offline tests can run with Lua 5.1: `lua tests/smoke.lua` from the repository root. Once cleared, copy the Goldonos directory into the Forever client's Interface/AddOns directory while the game is closed. Use /goldonos. See test cases.

Repository is the single source of truth. Start each session by reading PROJECT_STATE.md. Do not commit credentials, personal SavedVariables or live market data. Keep source readable; keep repository private.
