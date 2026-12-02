# PHANTIX Nebula Luxe v0.5.1 — change report

## Source files inspected
- GitHub upload recovered from commit `f8597d7a5860802ee078b9173864c5569b6c64c5`: `PHANTIX_Nebula_Luxe_v0_5_0.lua.txt` (v0.5.0). The file had later been deleted from the current branch.
- Token-free local baseline: `PHANTIX_Nebula_Luxe_FINAL_Settings_Info_NO_TOKEN.lua` (v0.4.0).
- New database: `SAB_DB_Updated_v2.lua` (uploaded 2026-12-02).

## Database comparison
- Previous database: **7,915 unique keys** (7,063 keys are absent from v2).
- New database: **998 unique keys**.
- Keys only in the new database: **146**.
- Keys only in the previous database: **7,063**.
- Shared keys with changed answers: **333**.
- The new database replaces the old database; the two were not merged.

Examples of new keys: `12th mutation`, `13th mutation`, `19th machine`, `20th machine`, `2nd rarest gear`, `6th fuse`, `6th fuse machine`, `active machine`, `admin lucky block cost`, `best brainrot god lucky block brainrot`, `best flying gear`, `best mythic lucky block brainrot`.

## Added to the script
- Embedded the complete SAB_DB v2 table so the main script does not need to load another file at runtime.
- Added a separate complete database module: `PHANTIX_SAB_DB_v2.lua`.
- Added the v0.5 Code Sniper behavior: single-word announcement capture, short duplicate suppression, and display in LAST CODE.
- Added optional clipboard-only `Auto Copy Code`.
- Updated the SNIPER status card so it stays ON while either Riddle Listener or Code Sniper is active.
- Added Code Sniper shutdown cleanup and v0.5.1 version labels.

## Removed / replaced
- Replaced the previous embedded SAB_DB with SAB_DB v2.
- No UI layout was intentionally removed.
- No Cloudflare Worker file was changed, created, or deployed. The Worker URL and request flow in the Lua script remain unchanged.
- No automatic typing, submitting, redeeming, purchasing, or other game action was added.

## Implementation note
The full historical v0.5.0 upload was inspected, but the final file was built from the token-free v0.4.0 baseline and the v0.5 Code Sniper behavior was ported into it. The original v0.5.0 helper layer was not copied byte-for-byte. The standalone DB file contains the full module including its own `GetAnswer` helper; the main script embeds the DB table and continues to use its existing PHANTIX normalization and multi-question solver.

## Security and validation
- The final script has a blank `AI_CONFIG.AuthToken`; it does not copy the credential found in the historical GitHub upload. Rotate that credential if it is still active.
- Static checks passed for the version, database embedding, settings toggles, shutdown cleanup, unchanged Worker URL, and absence of a hard-coded token.
- A Luau compiler/runtime was not available in this environment. Therefore this is **not** claimed to be compiled or in-game tested.
