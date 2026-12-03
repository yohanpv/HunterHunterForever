# HunterHunter Forever — WoW Forever fixes, EllesmereUI compatibility and French localization

This document describes the changes made to HunterHunter Forever 0.1.2 (original author: sleepyheeaad, MIT license; original project: [HunterHunter on CurseForge](https://www.curseforge.com/wow/addons/hunterhunter)) so that it works correctly on the WoW Forever client (interface 16001), in particular with a French client.

Modified files: `HunterHunter.lua`, `Ammunition.lua`, `Localization.lua`, `ForeverUICompat.lua`, `HunterHunterForever.toc`. No other addon file was changed.

## 1. APIs removed or moved in the Forever client

The Forever client runs on the modern engine. Several functions inherited from Vanilla no longer exist, or have been moved into `C_*` namespaces. The original addon called them directly, which caused `attempt to call a nil value` errors.

| Old API | Status on Forever | Handling |
|---|---|---|
| `CRAFT_SHOW`, `CRAFT_UPDATE` events | Unknown to the client | Registered through `pcall`; the rest of the file loads |
| `GetNumCrafts`, `GetCraftInfo` (beast training window) | Missing | Already guarded in the original code; beast training scan is inactive |
| `ContainerFrame_Update` (bag hook) | Missing | Hooks on `OnShow` and `UpdateItems` of `ContainerFrame1..N` and `ContainerFrameCombinedBags` |
| `CharacterBagNSlotCount`, `…IconTexture` | Replaced by `button.Count`, `button.icon` | Fallback to the button fields |
| `UnitDebuff` | Missing | `C_UnitAuras.GetDebuffDataByIndex`, with fallback to `UnitDebuff` |
| `GetPetHappiness` | Missing; the happiness value is restricted for addons | `UpdateDisplay` no longer aborts; happiness is shown as `-` |
| `GetPetLoyalty` | Replaced by `C_PetInfo.GetPetLoyalty()` | Automatic fallback; the level is parsed from the returned text |
| `GetPetTrainingPoints` | Replaced by `C_PetInfo.GetPetTrainingPoints()` | Automatic fallback; same return format (total, spent) |
| `GetPetFoodTypes` | Replaced by `C_PetInfo.GetPetFoodTypes()`, which returns a table | Automatic fallback; both formats (varargs or table) are accepted |
| `HasPetSpells`, `GetSpellBookItemName`, `GetSpellBookItemTexture` | Replaced by `C_SpellBook.HasPetSpells` and `C_SpellBook.GetSpellBookItemInfo(index, Enum.SpellBookSpellBank.Pet)` | New API first, old API as fallback |
| `UnitStat("pet", n)` | Returns 0 (restricted stats) | Nothing can be done on the addon side |

Sample values observed in game on a French client:

- `C_PetInfo.GetPetLoyalty()` → `"(Niveau de loyauté 6) Meilleur ami"`
- `C_PetInfo.GetPetTrainingPoints()` → `160, 154`
- `C_PetInfo.GetPetFoodTypes()` → `{ "Viande", "Poisson", "Fromage", "Pain", "Champignon", "Fruit" }`
- `C_SpellBook.HasPetSpells()` → `18`; `Enum.SpellBookSpellBank` → `{ Pet = 1, Player = 0 }`

Pet API calls go through a `SafeCall(fn, ...)` helper that checks the function exists and runs it inside `pcall`.

### Secret values

In some contexts, the Forever client returns "secret values": the addon receives a value, but any comparison or arithmetic on it raises an error such as `attempt to compare … (a secret number value, while execution tainted by 'HunterHunterForever')`. Cases encountered: `UnitCreatureType("target")` (creature type ID) and `UnitRangedAttackPower("player")`.

Fixes:

- `HunterHunterForeverUI.IsSecret(value)` (`ForeverUICompat.lua`) uses `issecretvalue()` when the client provides it, otherwise a `pcall`-protected test;
- `HunterHunterForeverUI.IsBeast()` treats a target with a secret type as "not a beast";
- `ForeverCompat.Plain(...)` (`HunterHunter.lua`) replaces any secret value with `nil`. It is applied to every unit stat read in the pet and target windows (attack power, damage, armor, attack speed, spell bonus, primary stats, resistances, health, level, name, classification) and to `UnitCreatureFamily`. A secret value is displayed as `-`.

Preventive guards, added based on the [WoW Forever addon API cheatsheet](https://wowforeverguides.com/addons/api-cheatsheet) (WoW Forever Guides) for cases that have not caused an error yet:

- **Secret booleans.** A secret boolean cannot be tested (`if`, `and`, `or`, `not`), and `UnitExists` is one of the affected functions. `ForeverCompat.Flag(value, whenSecret)` returns a safe value when the boolean is secret: no target for `UnitExists`, target treated as a player for `UnitIsPlayer` and `UnitPlayerControlled`, different units for `UnitIsUnit`. In that case the target window does not open instead of raising an error.
- **Auras in combat.** Aura data cannot be read in combat; the ID compared by `TargetHasBeastLore` goes through `ForeverCompat.Plain`.
- **Spellcast events.** `castGUID` and `spellID` from `UNIT_SPELLCAST_*` events (Tame Beast detection, spell 1515) go through `ForeverCompat.Plain`. Guidelime fixed the same issue on `UNIT_SPELLCAST_SUCCEEDED` in its 6.000 release.
- **GUIDs.** `UnitGUID` reads go through `ForeverCompat.Plain` before the string is split.

### Ability descriptions

`GetAbilityDescription` uses `C_Spell.GetSpellDescription` when the old `GetSpellDescription` global is missing. Descriptions then come from the client, in its language, instead of the English text bundled with the addon.

## 2. Bugs unrelated to Forever

**SavedVariables initialization order.** `InitializeAddon()` is called explicitly at the end of `HunterHunter.lua`, i.e. before WoW loads the SavedVariables (the client runs the addon's files, then loads its SavedVariables, then fires `ADDON_LOADED`; see the [API cheatsheet](https://wowforeverguides.com/addons/api-cheatsheet#savedvariables-load-order-and-the-betas-restore-bug)). Loading then replaces `HunterHunterForeverDB` with the saved table, and initialization is not run again (`RunOnce`). An incomplete save, for example one written during a session where the addon crashed while loading, left `petOrigins` as `nil` and caused an error when hovering the pet. Fix: the `petOrigins` and `hunterPetAbilities` sub-tables are recreated on `ADDON_LOADED`, and `GetPetClassifications` tolerates their absence.

**Uninitialized experience variables.** `currentXP` and `currentXPMax` stayed `nil` when `UpdateDisplay` returned before reading them, causing a comparison error in `ShowPetInfo`. They are now initialized to 0.

**Wild beast window shown on the player's own pet.** `ShowTargetInfo` excluded players but not the creatures they control. `UnitPlayerControlled("target")` was added to the exclusion condition.

**Windows cut off at the bottom of the screen.** The pet and target windows open next to the cursor without checking the available space. `SetClampedToScreen(true)` was added.

**Pet window opening and closing.** In the original version, both hovering and clicking called `PinPetInfo`, which pins the window, and the function bound to `OnLeave` was empty: the window only closed with a click in the world or the Escape key. New behavior:

- **hovering** the pet frame or the bars shows the window without pinning it (`ForeverCompat.HoverPetInfo`);
- it stays open while the mouse is over the pet frame, the bars or the window itself, so the settings button and the ability tooltips can be reached;
- it closes 0.3 seconds after the mouse has left these three areas; this grace delay prevents the window from closing while moving from the frame to the window (`hhOutsideSince` field, reset when the window is hidden);
- **clicking** the frame or the bars pins the window as before; it then only closes with a click in the world or Escape.

`ForeverCompat.RefreshPetAnchor()` now receives two separate handlers, one for hover and one for click, also applied to the EllesmereUI pet frame. The "Pet" help text was updated in all three languages.

**"Do not show the windows in combat" option.** New checkbox on the Options page (`HunterHunterForeverDB.hideInCombat`, off by default). When checked, `ShowPetInfo` and `ShowTargetInfo` do not open while `InCombatLockdown()` is true, and windows that are already open close on the `PLAYER_REGEN_DISABLED` event. The Options page grows from 430 to 480 pixels to fit the new row.

**Tracking warning and key binding.** New `Tracking.lua` file (loaded before `HunterHunter.lua`) and two settings on the Options page:

- *Warn in combat when tracking does not match the target* (`HunterHunterForeverDB.trackingWarning`, off by default). Only available with at least one point in the Improved Tracking talent, detected by its name (English, French or German). On Forever, `GetNumTalentTabs`, `GetNumTalents` and `GetTalentInfo` do not exist: talents use the modern tree system, read through `C_ClassTalents.GetActiveConfigID`, `C_Traits.GetConfigInfo`, `GetTreeNodes`, `GetNodeInfo`, `GetEntryInfo` and `GetDefinitionInfo` (spell 24293 observed in game). The rank is cached and recomputed on `TRAIT_CONFIG_UPDATED`. On entering combat and on every attackable target change in combat, the creature type (`UnitCreatureType`) is compared with the active tracking (`C_Minimap.GetTrackingInfo`, or `GetTrackingTexture` as a fallback). On a mismatch, and if the matching tracking is known, a message is shown (`RaidNotice_AddMessage`) with the raid warning sound, once per target and per combat.
- *Key for the matching tracking* (`HunterHunterForeverDB.trackingKey`). Casting a spell is a protected action: the key is bound (`SetOverrideBindingClick`) to a secure button `HunterHunterTrackingButton` whose spell is prepared out of combat, on every target change. Secure attributes cannot change in combat, so the key casts the tracking prepared before combat. Click the setting button then press a key (with Shift, Ctrl, Alt) to set it, Escape to cancel, right-click to clear it.

Type → spell mapping: beast 1494, dragonkin 19879, demon 19878, elemental 19880, giant 19882, undead 19884, humanoid 19883. A secret type or a type without tracking (critter, mechanical…) is ignored. The Options page grows to 560 pixels.

In combat, the creature type, whether the target exists and is attackable, its GUID and the active state of tracking can be secret. These values are read on every target change out of combat and kept; in combat, a secret value is replaced by the last value read for the same target. The check runs inside `pcall`. The `/hhpistage` (or `/hhtracking`) command prints every condition and why the last check stopped.

## 3. EllesmereUI compatibility

EllesmereUI replaces Blizzard's unit frames and parents `PetFrame` to a hidden frame (`EllesmereUIUnitFrames_Hider`). The addon's bars, created as children of `PetFrame`, were therefore hidden, and the window could no longer be opened on hover.

Changes:

- the experience and loyalty bars are parented to `UIParent` and only anchored below the active pet frame;
- `ForeverCompat.GetPetAnchor()` returns `EllesmereUIUnitFrames_Pet` if it exists, otherwise `PetFrame`;
- `ForeverCompat.RefreshPetAnchor()` is called on every `UpdateDisplay` refresh, which handles a frame created late; it installs the `OnEnter` (hover), `OnLeave` and `OnMouseDown` (pin) hooks only once per frame;
- the window's auto-close logic tests the mouse position against the active frame;
- the bars are only shown while the active pet frame is visible.

Limitation: the onboarding animation is still attached to the Blizzard portrait and is not shown with EllesmereUI.

## 4. French localization

**Interface.** A `frFR` section was added to `HunterHunterLocale` (`Localization.lua`), covering all 168 keys of the English section. Also added: a `HunterHunterZoneNamesFR` table for zone names, a "Français" button on the Language page, and French as the default language for a `frFR` client.

**Client data.** On a French client, the game returns family, ability and food names in French, while the addon's tables are keyed in English or German. The `ForeverCompat` table contains:

- `families`: French family name → English, applied through `ForeverCompat.UnitCreatureFamily()` to every `UnitCreatureFamily` call;
- `abilities`: French ability name → English, applied at the start of `CanonicalAbilityName()`;
- `loyaltyLevels` and `LoyaltyLevel()`: extraction of the loyalty level from the `C_PetInfo.GetPetLoyalty()` text;
- `familyNamesFR` and `abilityNamesFR`: reverse tables for French display;
- `DataLanguage()`: the creature database only exists in English and German, so French mode uses the English names (the catalog receives this language through its `getLanguage` dependency).

Other adjustments: French food names in `FOOD_KEYS`, detection of the "Vous avez appris un nouveau sort" message for the learned ability alert, French parsing of the Beast Lore tooltip ("apprivois…"), and the "Puiss. d'attaque" label shortened to fit the window column.

**Translations verified in game**: Bear family ("Ours"); Claw, Growl, Natural Armor, Great Stamina and the five Resistances; "Meilleur ami" loyalty title; food types.

**Unverified translations**: other families; Bite, Cower, Dive, Dash, Prowl, Furious Howl, Lightning Breath, Scorpid Poison, Shell Shield; loyalty titles 1 to 5; zone names; exact format of the learned ability message.

## 5. Technical constraints

- **200 local variables limit.** The main chunk of `HunterHunter.lua` is close to the Lua 5.1 limit (200 active local variables). All additions are grouped in a single `ForeverCompat` table; adding a new top-level `local` would raise a `too many local variables` error.
- **Validation.** The three modified Lua files were checked with a Lua compiler (`luac -p`). Runtime errors can only be seen in game.

## 6. Known limitations

- Pet happiness and primary stats: not exposed to addons by Forever.
- Beast training window scan: inactive without the Craft API.
- Creature names in the catalog: shown in English in French mode.
- Origin of pets tamed before the addon was installed: unknown.

## 7. References

- [WoW Forever addon API cheatsheet](https://wowforeverguides.com/addons/api-cheatsheet) (WoW Forever Guides): removed globals, secret values, SavedVariables load order, Forever detection.
- [Secret Values](https://warcraft.wiki.gg/wiki/Secret_Values) (Warcraft Wiki).
- [Patch 12.0.0/API changes](https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes) (Warcraft Wiki).

## 8. Diagnostic commands

With the pet summoned, in chat:

```
/dump GetPetHappiness, GetPetLoyalty, GetPetExperience, GetPetTrainingPoints
/dump C_PetInfo.GetPetLoyalty(), C_PetInfo.GetPetTrainingPoints()
/dump C_PetInfo.GetPetFoodTypes and C_PetInfo.GetPetFoodTypes()
/dump C_SpellBook and C_SpellBook.HasPetSpells and C_SpellBook.HasPetSpells(), Enum.SpellBookSpellBank
/run for i=1,C_SpellBook.HasPetSpells() do local s=C_SpellBook.GetSpellBookItemInfo(i,1) print(i,s.name,s.subName) end
/dump UnitStat("pet", 1), UnitStat("pet", 3)
```

`/fstack` identifies the name of an interface frame (for example the pet frame of a replacement UI).
