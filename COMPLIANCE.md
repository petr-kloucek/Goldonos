# Compliance and safety

Reviewed 2026-12-11. This is a design review, not certification or endorsement by Blizzard.

Official references:
- [WoW UI Add-On Development Policy](https://eu.forums.blizzard.com/en/wow/t/wow-user-interface-add-on-development-policy/1642/1)
- [Blizzard EULA](https://www.blizzard.com/en-gb/legal/08b946df-660e-40e4-a072-1fbde65173b1/blizzard-end-user-license-agreement)

## Current diagnostic candidate (0.0.1-dev)

The complete, unobfuscated source is intended to be freely viewable at the project URL. Public visibility must be verified before live use. No fees, ads, donations, or premium features. No external binaries, telemetry, network calls, client modification, memory access, input simulation, automation, protected game actions, auction queries, or bypasses.

Core.lua uses ordinary UI frame APIs, ADDON_LOADED, GetBuildInfo and one local SavedVariables load counter. Other API names are checked for presence only; they are not executed. The user manually opens the UI with /goldonos. No player or market data is collected by this build. Actual game compatibility remains untested.

Future modules require a separate documented review of API availability, server load, data provenance and licensing, protected actions, failure behavior, and current rules. Unclear functionality remains disabled. Source accessibility alone does not establish compliance.

Never commit local SavedVariables, credentials, actual market history or account data. Never load a build in game if its full source is unavailable to the public or a material compliance question remains unresolved.
