# UI polish plan (after playtest 4; 2026-12-21)

**Status: done (steps 375-387).** Every row is built.

Written against `origin/main` at `259be62a`, from a read of the UI code (nothing here was measured in play). It holds
what playtest 4 does **not** cover; `docs/PLAN-playtest-4.md` M3 and M4 were still open when it was written. Each
session claims the next free step number through `session-sync` and names its row (U1-U8). Each prompt is
self-contained for a fresh session: copy the whole fenced block.

## How to run this

| Batch | Items | Hot file | Can start |
|---|---|---|---|
| 1 HUD | U1 boss bar for every boss → U2 quieter loadout, disk icons → U3 message log, pad controls help | `hud.gd` | **now**, one after another |
| 2 Menus | U4 Options in the pause menu → U5 NEW marks on loot | `game_menus.gd`, `menu_screen.gd` | after playtest 4 **M4** merges, one after another |
| 3 Bigger features | U6 goal line on the HUD; U7 loadouts | `hud.gd` (U6), `game_menus.gd` (U7) | U6 after batch 1; U7 after batch 2; the two can run side by side |
| 4 Text size | U8 text size option | `ui_style.gd`, `hud.gd`, `menu_screen.gd`, `title_ui.gd` | last, alone |

Batches 1 and 2 don't share a hot file, so they can run side by side once M4 is in.
**Shared, small edits only** (merge `main` right before shipping): `game_settings.gd`, `save_service.gd`, `docs/gdd/16-ui.md`,
`game_menus.gd` in U3 and U6 (a few lines each: wait if a batch 2 or 3 session has it open).

## Your decisions (defaults used in the prompts)
1. **Boss bar (U1).** Every boss with a break gauge shows it, its phase name where it has one, and "STRIKE NOW" while it
   is open. Display only: no boss numbers change.
2. **Quieter loadout (U2).** Empty and locked relic lines are hidden during play (the menus still show them). Weapon,
   spell and relic names fade to half strength after 6 s with no fight and no change, and come back at once.
3. **Options in the pause menu (U4).** The same list as the title screen, from one shared source, key rebinding included.
4. **NEW marks (U5).** Gear picked up is NEW until you highlight it once. Shop buys and old saves' items are not NEW.
5. **Goal line (U6).** You pin one goal from the Ledger; with none pinned, the first unfinished goal you can see is shown.
   An option turns the line off. It never names a hidden goal or a place you haven't found.
6. **Loadouts (U7).** Three slots, each holding weapon, armor core, armor board, both relics and both spells. Chips stay in
   the gear they are socketed in and are not moved. A missing piece is skipped and named; nothing else is blocked.
   Usable wherever the equipment pages are.
7. **Text size (U8).** Normal, Large (115%) and Larger (130%). Normal looks exactly as now.

## Index
| Finding | Row | Status |
|---|---|---|
| Nine bosses have a break gauge; the HUD draws it, the phase and "STRIKE NOW" for two (Leviathan, Gloam Matriarch) | U1 | ✅ step 375 |
| "No relic" and "Relic 2 locked" sit on the HUD all the time | U2 | ✅ step 378 |
| All four quick slots use the same disk icon | U2 | ✅ step 378 |
| The message log holds six lines and drops the oldest, so loot can push out "Bag full" | U3 | ✅ step 380 |
| The controls help opens with H only and its hint always says "H", also on a pad | U3 | ✅ step 380 |
| Options are on the title screen only; reaching them ends a dungeon run | U4 | done (Step 376) |
| Nothing marks which gear is new | U5 | done (Step 377) |
| Goals are only visible at the Shardkeeper and in the Compendium | U6 | done (Step 383) |
| Changing builds means changing every piece by hand | U7 | ✅ step 382 |
| Several HUD labels are 13 px on the 1600 x 900 canvas, with no size option | U8 | done (Step 387) |

## Prompts

### U1 Boss bar for every boss (batch 1, first)
```
Use lean-session and session-sync. Branch: your claude/ branch; claim the next free step (plan row U1, docs/PLAN-ui-polish.md). Skill: ui-feature.
Problem: Hud._update_boss (scripts/ui/hud.gd) shows the break gauge, phase name and "STRIKE NOW" only for SpireLeviathan and GloamMatriarch, by casting to them. Seven more bosses have break_gauge/break_max: custodian, patient_nine, specimen_zero, solarch, lunarch, astrarch, zenith_sovereign (scripts/enemies/). custodian and patient_nine have no phase_name().
Build: small display hooks on Enemy with safe defaults, beside gate_text() (has a break gauge, its fill 0..1, phase text, state text), overridden per boss; the HUD reads only those and loses its casts. Keep the Leviathan's and Matriarch's texts exactly as they are. Each other boss says its own opening in words, "<WHAT>  ·  STRIKE NOW", matching its is_open() (read what counts as open in each file), and "TOPPLED  ·  STRIKE NOW" with a full bar while toppled. If a boss has both a gate text and a state, show the gate text first, then the state. Display only: no change to damage, gauges, timings or Tuning.
Unit test: every boss class above reports a gauge, its fill stays within 0..1, and toppled/open gives a non-empty state. Update GDD 16 "Top centre: the boss". Check: unit tests plus the bot run python3 tools/sh/scope.py names. Mark U1's row in the index with your step. Finish with verify-and-ship; hand off if you stop.
```

### U2 Quieter loadout and distinct disk icons (batch 1, after U1)
```
Use lean-session and session-sync. Claim the next free step (plan row U2, docs/PLAN-ui-polish.md). Skill: ui-feature.
Start at _build_loadout, _update_loadout and _update_slots in scripts/ui/hud.gd, and scripts/ui/ui_icon.gd (KINDS and the "disk" glyph).
1) Loadout (decision 2): hide the relic lines when a slot is empty or locked, and close the gap so the favourites strip moves up. An equipped relic that is inactive with this weapon must still say so in a word, not just by colour. Weapon, spell and relic names fade to 50% after 6 s without a fight or a change, and return at once on a hit, a cast, a swap or an equip. HP, MP, XP, statuses and the "can't afford this spell" cue never fade.
2) Disk icons: give each disk family its own UiIcon glyph (heal, cure/purge, gate and whatever else the disk defs hold; list them first), different in shape, not only colour. Use them on the quick slots, the quick slot pages, the shop and the Compendium's disk page. In game_menus.gd change only the icon values; if another session has that file claimed, leave those lines for a follow-up and say so.
Unit tests: every disk def maps to a known glyph; the empty and locked relic lines are hidden. Update GDD 16. Check: unit tests, --smoke, one tools/sh/render.sh screenshot_camp camp crop of the top left and the quick slots. Mark U2's row. Finish with verify-and-ship; hand off if you stop.
```

### U3 Message log and pad controls help (batch 1, after U2)
```
Use lean-session and session-sync. Claim the next free step (plan row U3, docs/PLAN-ui-polish.md). Skill: ui-feature.
Start at message(), _rebuild_log, _age_messages, _build_controls, toggle_controls and _unhandled_input in scripts/ui/hud.gd.
1) Log: an identical message still on screen is not added again; its line gets a count ("x3") and its time resets. Add an optional importance argument to message() (default normal, so the existing callers stay as they are). When the log is full, the oldest normal line goes first, never an important one while a normal one is left. Important lines carry a second cue besides colour. Use it for "Bag full" (scripts/world/test_arena.gd), and list any other messages you think deserve it in your report.
2) Controls help: the hint and the overlay's close line name the right input for the last device used (PlayerInput.using_pad, short_name). Find a pad way to open it that is not already taken (read PlayerInput.LABELS and PAD_PROFILES). If no button is free, don't steal one: on a pad the hint points to the pause menu's Controls entry instead. Keep GameMenus.controls_text() true.
Unit tests: repeats merge, an important line survives a flood of normal ones, the hint text follows the device. Update GDD 16. Check: unit tests, --smoke. Mark U3's row. Finish with verify-and-ship; hand off if you stop.
```

### U4 Options in the pause menu (batch 2, first; after playtest 4 M4)
```
Use lean-session and session-sync. First check that playtest 4 M4 has merged (docs/PLAN-playtest-4.md index); if not, stop and say so. Claim the next free step (plan row U4, docs/PLAN-ui-polish.md). Skills: ui-feature, settings-option, menu-fit.
Problem: volume, camera, colorblind mode and key rebinding are only on the title screen, and quitting to it ends a dungeon run.
Start at _options_page, _controls_page, _bind_page and _capture_input in scripts/ui/title_ui.gd, _bag_root in scripts/ui/game_menus.gd (the root page since step 354) and the "on_adjust" rows in scripts/ui/menu_screen.gd.
Build (decision 3): move the option rows into one shared source that both the title page and a new root entry "Options" (after Compendium) build from, so a new option appears in both. Left/right changes a value, Select steps it, the change applies and saves at once, and the cursor and scroll stay put. The title page must look and behave as it does now. Rebinding works in the menu too: while a row waits for input, that input must not also move the menu, close it or act in the game; Esc cancels. An open menu picks up a colorblind change without reopening. The Controls page's "Change any of these: Title screen" line changes to match.
Tests: both pages list the same options; the root-page row counts and tests/smoke_title.gd's Options count (grep tests/ and tools/). Update GDD 15, GDD 16 and the settings-option skill (then python tools/sh/sync_skills.py). Check: unit tests, --smoke, a render of the new page. Mark U4's row. Finish with verify-and-ship; hand off if you stop.
```

### U5 NEW marks on loot (batch 2, after U4)
```
Use lean-session and session-sync. Claim the next free step (plan row U5, docs/PLAN-ui-polish.md). Skills: ui-feature, item-economy.
Start at scripts/items/gear_item.gd, scripts/items/inventory.gd (where drops enter the bag), GameMenus.gear_entry in scripts/ui/game_menus.gd and scripts/core/save_service.gd.
Build (decision 4): a dropped or rewarded piece of gear is NEW until its row has been highlighted once. The row carries a NEW badge (a word, not just a colour) beside any other badge, and Equipment, the weapon and armor rows and "Everything in the bag" show how many are new. Seeing an item clears it everywhere; the badge stays on the row you are on until you move off it, so it can be read. Clearing must not rebuild the page or move the cursor (playtest 4 M3 fixed that; keep it). Opening a page alone clears nothing but the row under the cursor. Shop buys, starting gear and everything in an old save are not NEW: the save field reads with a default.
Unit tests: drop is new, highlight clears it, save round trip, old save has none. Update GDD 16. Check: unit tests, --smoke, --late (save), screenshot_camp bag. Mark U5's row. Finish with verify-and-ship; hand off if you stop.
```

### U6 Goal line on the HUD (batch 3; after batch 1)
```
Use lean-session and session-sync. Claim the next free step (plan row U6, docs/PLAN-ui-polish.md). Skills: ui-feature, settings-option.
Start at scripts/progression/goals.gd (all, is_visible, is_done, is_claimed, value, need), GameMenus.goals_page in scripts/ui/game_menus.gd, _build_right in scripts/ui/hud.gd (minimap, money row, run timer) and scripts/core/save_service.gd.
Build (decision 5): one quiet line at the right edge under the money row: the goal's title and its progress ("Hunt: Mirebulb  4 / 10"). It must not overlap the run timer, the expanded map or a boss fight's HUD; hide it during boss fights and sieges. The Ledger's page lets you pin or unpin one goal (check what Select does on each row today and don't break claiming), with a PINNED badge; the pin is saved, with a default. With no pin, show the first goal that Goals.is_visible allows and is not done. A finished goal reads "Done: claim it at the Shardkeeper" until claimed, then the line moves on. Never show a hidden goal or a place the player has not found. Options gets "Goal line: On / Off" (if U4 has merged, add it to the shared option source). Don't evaluate every goal each frame: refresh on a slow tick or when progress changes.
Unit tests: pin, default pick, hidden goals never shown, done text, save round trip and old save. Update GDD 16 and GDD 15. Check: unit tests, --smoke, a HUD render. Mark U6's row. Finish with verify-and-ship; hand off if you stop.
```

### U7 Loadouts (batch 3; after batch 2)
```
Use lean-session and session-sync. Claim the next free step (plan row U7, docs/PLAN-ui-polish.md). Skills: ui-feature, item-economy.
This adds a save field and a new system: read the code first, then put your design to the advisor (or the user) once before building.
Start at scripts/items/weapon_favourites.gd (the model: slots hold GearItems, a piece that left the bag drops out) and how scripts/core/save_service.gd stores "fav_weapons" (as bag indexes); then scripts/items/equipment.gd, and equip_weapon, toggle_armor, set_relic, set_relic2 and pick_spell on the player. Note that each weapon already remembers its own slot 1 relic. scripts/progression/build_presets.gd is a bot tool, not this: use another name.
Build (decision 6): Equipment gets a "Loadouts" page with three slots. Each saves what you wear now (weapon, armor core, armor board, relic 1, relic 2, two spells), and its card lists the pieces and the stat change against what you wear. Applying goes through the existing equip functions, so tech requirements, locks, spells granted by gear and HP/MP limits all still hold; put the gear on before picking spells. Chips stay in their gear and are not moved. A piece that is gone, or that you can't use now, is skipped and named in one message; the rest still applies. Overwriting a filled slot asks first. Selling, dismantling or destroying a piece that is in a loadout says so in the question it already asks, and bulk marking tags such rows "LOADOUT 1" without blocking them. No new gameplay key.
Unit tests: save and apply, a missing piece, an unusable piece, a relic that doesn't fit, a gear-granted spell, save round trip, old save. Update GDD 06 and GDD 16. Check: unit tests, --smoke, --late (save), a render of the page. Mark U7's row. Finish with verify-and-ship; hand off if you stop.
```

### U8 Text size (batch 4, last and alone)
```
Use lean-session and session-sync. Check that U1-U7 are merged or dropped (docs/PLAN-ui-polish.md index); if one is still running, stop and say so. Claim the next free step (plan row U8). Skills: settings-option, menu-fit, ui-feature.
Start at UiStyle.label and the other font-size helpers in scripts/ui/ui_style.gd; then list every size set outside them (grep font_size and draw_string in scripts/ui/).
First send the user a short proposal: how you scale text (one factor in UiStyle that every text goes through), which fixed boxes will not fit at 130% (quick slots, vitals, boss and siege boxes, menu rows, tree map badges) and what you do about each. Then build it.
Build (decision 7): Options gets "Text size: Normal / Large / Larger" (1.0, 1.15, 1.3), applied at once to the HUD and to an open menu. Normal must look exactly as it does now. At every size text wraps, trims or scrolls, never spills or overlaps. In-world text (nameplates, damage numbers) stays as it is.
Run menu-fit over every menu, title and Compendium page at Larger (also tools/compendium_fit.gd), and at 1280x720. Unit tests: the setting clamps and saves, Normal's sizes are unchanged, pages fit at Larger. Update GDD 15 and GDD 16. Check: unit tests, --smoke, renders of the HUD, the bag and one Compendium page at Larger. Mark U8's row. Finish with verify-and-ship; hand off if you stop.
```
