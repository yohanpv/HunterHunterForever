# HunterHunter Forever UI compatibility analysis

**Date:** 2026-11-05  
**Version under analysis:** 0.1.1  
**Client:** WoW Forever, interface 16001

## Reported symptoms

1. Hovering a targeted beast does not open the wild-beast panel.
2. Help images sometimes do not appear.
3. Some menu text or buttons appear missing or incomplete.

## Reproduction and evidence

The local client logs do not contain addon Lua errors and no HunterHunter Forever SavedVariables
file had been written at the time of inspection. The available character folder is named
`Sleepyhead-Paladin`; HunterHunter intentionally stops its main initialization for non-hunters.
This does not prove which character produced the report, but `/hhfdiag` now reports the active
class explicitly.

The full WoW runtime cannot be driven headlessly. Two narrower deterministic loops were created:

- `fengari tests/ForeverUICompatTest.lua` reproduces Forever's single-return creature type and
  verifies that both localized string and legacy numeric beast detection work.
- `powershell -File tools/TestForeverMedia.ps1` verifies every referenced addon media path, TGA
  type, bit depth, and power-of-two dimensions.

## Confirmed root cause: beast detection

HunterHunter inherited this check from Anniversary:

```lua
local _, creatureTypeID = UnitCreatureType("target")
return creatureTypeID == 1
```

Installed Forever addons use the first string return from `UnitCreatureType`; the local Forever
API stub also models only one return. With no second return, every beast was rejected. The fix
accepts either numeric ID `1`, English `Beast`, German `Wildtier`, or Blizzard's localized
`BEAST` token.

The same compatibility function is now used by onboarding, panel opening, and tameability checks.

## Confirmed root cause: localization initialization

The screenshot shows that static frame construction completed: the backdrop, title, close button,
navigation button textures, and catalog icon exist. All labels assigned by `RefreshLocalizedUI`,
however, are blank. This isolates the failure to the deferred initialization branch rather than
media loading or frame creation. Forever did not execute the expected matching `ADDON_LOADED`
branch in this load path. Initialization is now an explicit idempotent function called after the
file is fully declared, while the event remains as a fallback. A regression test verifies that it
runs exactly once.

## Confirmed risk: Forever target-frame hierarchy

Forever uses the modern nested target-frame hierarchy
`TargetFrame.TargetFrameContent.TargetFrameContentMain`. Child frames can own the mouse, so an
`OnEnter` hook only on the outer `TargetFrame` is not reliable. HunterHunter now:

- hooks all available unique target/content frames;
- uses a 0.1-second hover watcher as a fallback;
- keeps the panel open while either the target frame or panel is hovered.

## Media audit

All 23 referenced HunterHunter media files exist. The TGA files are uncompressed true-color
type 2, 32-bit, and use power-of-two dimensions (128, 256, or 512). No missing hard-coded
`HunterHunterForever` media path was found. Therefore missing images are more likely a consequence
of a Lua initialization error or page/layout state than absent files.

## Menu/layout assessment

Static Lua/XML loading and all current tests pass, but this cannot prove rendering in Forever.
The inherited UI depends on Blizzard templates, fonts, model frames, and help-page textures.
Partial text/buttons most strongly suggest an earlier runtime exception or a client-specific frame
template/layout difference. No error stack was available to distinguish those cases.

The addon now installs an error recorder before the main UI file and provides `/hhfdiag`. It reports:

- client/build/interface;
- active class and current target creature returns;
- existence of PetFrame, TargetFrame, WorldMapFrame;
- creation of settings, pet-info, and target-info frames;
- QuestieDB availability;
- captured HunterHunter errors.

## Required in-client verification

1. Log into a **hunter** in the Forever client.
2. Run `/reload`.
3. Target a beast and hover the visible target portrait/health area.
4. Open every HunterHunter page once.
5. Run `/hhfdiag` and capture all `[HHF]` lines.
6. If rendering is still incomplete, enable `/console scriptErrors 1`, reload, and capture the
   first error only. Later errors are often consequences.

## Remaining risks

- Old Classic hunter APIs (`GetPetHappiness`, pet training craft APIs, spellbook APIs) still need
  live verification on a Forever hunter.
- Forever combat restrictions/secret values may affect damage and health arithmetic in combat.
- A page-specific screenshot is still required if no Lua error is produced but controls remain
clipped or missing.

During the 0.1.2 validation pass, Fengari also caught the Lua 5.1 main-chunk limit after the new
hover compatibility state was added. That state was moved into one module table, and the complete
`HunterHunter.lua` chunk now compiles below the 200-local limit. Shipping the intermediate build
would have caused another early initialization abort.
- Help artwork was produced from the Anniversary UI and may visually document controls that differ
  in Forever even when the image itself renders correctly.
