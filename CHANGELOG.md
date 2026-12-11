# Changelog

## 0.1.2-dev
- Replace profession spell enumeration with native filtered recipe list and skill-line membership.
- Handle zero child profession ID using valid base ID; field-specific number errors.
- Preserve earlier recipe snapshots when a new filter hides learned recipes; retain all safety guards.
- 28/28 focused local tests; live retest pending.

## 0.1.1-dev
- Realmless identity, Capture All, /gdns, Back, contextual pagination and sync hints.
- 85/85 mock tests. Live character, skills and bags pass; recipe capture fails.

## 0.1.0-dev
- Initial character, profession, bag, recipe and text sync preview. Live acceptance failed.
