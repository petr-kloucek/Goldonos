# Goldonos

Goldonos is a free, open-source economy analysis addon project for World of Warcraft: Forever. It is designed to help players understand profession costs, crafting profitability, and market trends without automating gameplay.

## Current status

**0.0.1-dev — diagnostic preview.** The current build checks client version and the presence of selected addon APIs, and maintains a local load counter to test SavedVariables persistence. It does not scan the auction house, collect market data, or perform gameplay actions. Compatibility with the live Forever client has not yet been verified.

## Source and compliance

The complete readable addon source is available in [Goldonos/](Goldonos/). Goldonos is free of charge, contains no advertisements or donation prompts, and does not use external executables, network connections, telemetry, input simulation, or client modification. All future gameplay actions remain under player control. See [COMPLIANCE.md](COMPLIANCE.md) for the current design review and official policy references.

Goldonos is an independent community project, not affiliated with or endorsed by Blizzard Entertainment. Public source availability is not a guarantee of compliance or account safety.

## Installation (development preview)

After reviewing the compliance notes, download the repository ZIP from GitHub, extract it, and copy the inner `Goldonos` directory (containing `Goldonos.toc` and `Core.lua`) into the Forever client's `Interface/AddOns` directory while the game is closed. Open the diagnostics with `/goldonos`. Do not bypass client restrictions or load incompatible builds. Report any Lua errors before proceeding.

## Privacy

Personal SavedVariables, credentials, actual market history, character data, and diagnostic exports are not included in this repository. Do not upload them.

## Roadmap

Planned, not implemented: profession tracking across characters; crafting costs, profit and ROI; recipe availability and leveling costs; market history and estimated demand; personal sales; gathering session analysis; and manually controlled data import/export. Any future data integrations and game API usage require separate compliance and licensing review.

## Project website and complete source

https://github.com/petr-kloucek/Goldonos
