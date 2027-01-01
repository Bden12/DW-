---
name: ui-feature
description: Add or change an EvoShard HUD element or menu page to GDD 16: UiStyle, UiIcon, SignalPalette (colorblind), a cue besides colour, device prompts, MenuScreen pages, gear rows. Use for bars, nameplates, numbers, minimap, menus, tooltips, or "the UI is hard to read".
---

# UI features (HUD and menus)

Rules: GDD 16 (`docs/gdd/16-ui.md`); colours and accessibility in `docs/art/README.md`. Read the GDD 16
section for the area you touch, not the whole page.

## Anchors
| What | Where |
|---|---|
| Look (ink panels, aqua focus, red only for danger, spaced-caps headings) | `scripts/ui/ui_style.gd` (`UiStyle`) |
| Colours that carry meaning (danger, safe, HP, gain/loss, rarity, compass) | `scripts/ui/signal_palette.gd` (`SignalPalette.get_color(key)`, `.rarity(r)`) |
| Icons drawn in code, rarity pips | `scripts/ui/ui_icon.gd` (`UiIcon.make(kind, color, size, pips)`) |
| Build UI (GDD 22): tree pages `scripts/progression/passive_tree.gd` / `passive_trees.gd`, the map of both `scripts/ui/tree_map.gd` (a MenuScreen page `view`; rows from `GameMenus._node_entry` / `ElementTreesPage.node_entry`, figures `GameMenus.tree_facts`), each tree's plate, link and emblem `tree_look.gd` + `tree_plate.gdshader` (shots `screenshot_trees`, no arena, seconds each); status and reaction cues `scripts/combat/reactions.gd`; Forge reroll and Blightwell corruption (`open_corruption`) pages in `game_menus.gd`; Distorted device `scripts/world/distortion.gd` | see left |
| The ascendancy, a page that fills the screen (step 674, GDD 16): `ascendancy_map.gd` (extends `TreeMap`), each form's look in `ascendancy_look.gd`, shaders `asc_*`; `MenuScreen` `full` pages; shots `screenshot_ascendancy` (no arena, ~5 s each) | `scripts/ui/` |
| HUD (edge-ranked: vitals, quick slots, favourites strip, messages) | `scripts/ui/hud.gd` |
| List menus (bag, shops, Forge, shrines), `ask()` yes/no | `scripts/ui/menu_screen.gd` (`MenuScreen.open/push/back/ask`) |
| Menu pages and gear rows | `scripts/ui/game_menus.gd` (`gear_entry`, `_bag_root`, `_buy_page`, `_sell_page`, `open_forge`, Mode Stone) |
| Text size option (step 387): sizes go through `UiStyle.label` / `font_size` / `px`, never a bare `font_size` override; check with `TEXT_SIZE=2` renders and `render.sh text_size_fit` | `scripts/ui/ui_style.gd`, GDD 16 Text size |
| Scrolling, hold-repeat, paging | `scripts/ui/menu_scroll.gd` |
| Nameplates, player bar, damage numbers, minimap | `nameplate.gd`, `player_plate.gd`, `scripts/combat/damage_numbers.gd`, `minimap.gd` |
| Stat and chip help text | `stat_help.gd` (`StatHelp.what`), `chip_help.gd` |
| Button names in prompts | `scripts/player/player_input.gd` (`PlayerInput.short_name(act, kind)`, `describe`) |
| Menu sounds | `Sfx.ui(name)` (`scripts/audio/sfx.gd`) |

## Checklist
1. **Colour:** take every meaningful colour from `SignalPalette` (add a key to `KEYS` and to each mode's table
   if it's new), never a literal `Color(1,0,0)`. Panels and text come from `UiStyle`.
2. **Second cue:** colour is never the only signal: pips on loot, stripes on telegraphs in colorblind modes,
   numbers on bars, an icon or a word. `tests/unit/test_colorblind.gd` checks the palette users.
3. **Prompts:** never write "press E" or "(A)". Build the text from `PlayerInput.short_name(...)` so it follows
   the last device (keyboard, Xbox, PlayStation). `test_pad_glyphs.gd` covers the names.
4. **Menu pages** are Callables that return entries `{"text", "desc", "action", "disabled", ...}`. Gear rows go
   through `GameMenus.gear_entry`, so lock, favourite, compare and sort stay consistent. A destructive action asks
   first (`menu.ask`), and the ask returns to the page it came from (`test_menu_ask.gd`).
5. **Input:** keyboard, mouse and pad all work through Godot's `ui_*` actions. A new key also needs a pad
   button, a line in `GameMenus.controls_text()` and a hint on the page.
6. **The Compendium:** if the feature adds a stat, status, mode, enemy, hazard or weapon family, add its text to
   `scripts/ui/compendium_text.gd` (numbers are read from `Tuning` etc., never typed). `test_compendium.gd` fails otherwise.
   A new field or dungeon event, wayside, walled-off room, ward or boss phase needs its row there too (`test_compendium_lists.gd`), and a boss that calls helpers a line in
   `CompendiumPages.boss_calls`. "See X" must name a page's exact title (tested).
7. **A new option** for it (show/hide, size): use the `settings-option` skill.
8. **Test:** a unit test in `tests/unit/test_<feature>.gd` (any `test_*` method in that folder runs).
   Text and layout changes need only the unit tests (`tools/sh/check.sh`); a new HUD element in play needs `--smoke`.
9. **Look:** `tools/sh/render.sh screenshot_camp <camp|hurt|bag|weapons|shop> out.png`, then
   `tools/sh/peek.py` on the part you changed. For HUD in a fight, `screenshot_field combat`.
10. **Fit:** run the `menu-fit` checklist on every page the change touches (scrolling, cue, row counts).
11. Update the GDD 16 section (your own lines only, per `session-sync`) and ship (`verify-and-ship`).

## Lessons
- **The title bot counts the Options rows** (`tests/smoke_title.gd`, "Options opens"). Adding a row without
  updating that count fails the smoke run (seen at steps 102 and 111).
- Damage numbers: every player-dealt source (guns, relic waves, status ticks, boss parts) goes through
  `DamageNumbers.show`; `test_step99_damage_numbers.gd` lists them. Add a new source there.
- Text with a middle dot or dash: keep files UTF-8. A siege HUD line once showed double-encoded dots.
- The HUD is 1600x900 logical; keep new elements clear of the vitals block (siege HUD lesson: 700 wide, centred).
