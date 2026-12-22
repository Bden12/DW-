# Playtest 4 fix plan (owner's notes after region 4's Sun sanctum; 2026-12-21)

**Status: done (steps 353-357, 361, 365, 371, 372).** Every note is fixed. Patch notes in `PATCH-NOTES-playtest-4.md`.

Written against `origin/main` at `3d21b00` (Step 352 is the latest). New steps start at **353**: each session
claims its own number through `session-sync`. Each prompt below is self-contained for a fresh session: copy the
whole fenced block. The model is playtests 1-3 (`docs/PLAN-playtest-3.md`).

## How to run this

| Batch | Items | Hot files | Parallel? |
|---|---|---|---|
| A Quick fix | B1 run sound mid-jump | `combatant.gd`, `creature_model.gd`, `player_controller.gd` | yes, with everything |
| M Menus | M1 menu split → M2 sort with headers → M3 marking keeps your place → M4 loot filter | `game_menus.gd`, `menu_screen.gd`, `bag_sort.gd`, `bulk_mark.gd`, `loot_filter.gd`, `game_settings.gd` | **one after another, in that order** |
| C Compendium | C1 scrolling + tables | `compendium*.gd`, `menu_scroll.gd` | yes, with M (stay out of `game_menus.gd`; if the cut-off is in `menu_screen.gd`, wait for M1 to merge) |
| R Region 4 | R1 where to go after the Starhook | `skyreach_field.gd` | yes |
| S Sun sanctum | S1 sundials: look + solved feedback → S2 Solarch harder, busier arena | `sun_dial.gd`, `dawn_sanctum.gd`, `solarch.gd`, `tuning.gd` | **S1 then S2** (both edit `dawn_sanctum.gd`) |

**Hot files** (one running session per file): `game_menus.gd` (M1-M4), `dawn_sanctum.gd` (S1, S2),
`tuning.gd` (S2, maybe M4: small edits, merge `main` before you ship).

Suggested order: start B1, M1, C1, R1 and S1 together; then M2 and S2; then M3; then M4.

## Your decisions (defaults used in the prompts)
1. **Menu split (M1).** The pause menu's first page shows two big entries plus Resume: **Equipment** (weapons,
   armor, gear/bag, relics, chips, the passive/element trees and the character/stats screen) and the rest
   (Compendium, Options, Save/Quit, maps/goals and anything else not about your build) on that first page.
   Opening the menu lands the cursor on Equipment.
2. **Sort with headers (M2).** Every sort mode gets headers for its own key: *Type* groups by weapon family /
   armor slot / item kind (header per group, e.g. "Longsword", then "Lance"), and within a group sorts by
   rarity (best first), then level/power. *Rarity* groups by rarity, then type. Other existing modes get headers by
   their key. Headers are not selectable; the cursor skips them.
3. **Marking (M3).** Marking or unmarking an item keeps the cursor on that row (and the scroll where it was); no
   jump back to the top. Default also adds "mark and move down" so you can tap down a column.
4. **Loot filter (M4).** First find out what it actually does with "rarity or below" when tier is left at
   none/any (likely a bug: an empty tier blocks everything). Default rule: an unset tier means "any tier", and the
   page shows one plain sentence of what will happen ("Auto-dismantle: Common and Uncommon, any tier"), plus a
   preview count from your bag.
5. **Solarch "much much much harder" (S2).** Default: its blows hit **×1.8** as hard as now, its gaps between attacks
   **×0.65**, and the arena gets the Sun sanctum's hazards running during the fight (per GDD 18: combined
   hazards, changes per phase), no padding adds. Tune on Normal by hand play, not by bot balance numbers
   (difficulty tuning waits for real-play metrics). Change the numbers here if you want more or less.
6. **Sundial look (S1).** The session sends a short proposal with a render (a flat dial plate with hour marks and a
   tall angled gnomon casting a real shadow line) before building.
7. **After the Starhook (R1).** Default: a goal line in the HUD/goal list ("Follow the star anchors to the Sun
   sanctum"), a blue-white anchor trail from the trial to the first Starhook chain, and a short line from the NPC.
   Never reveal the map early.

## Note → prompt index
| Note | Prompt | Status |
|---|---|---|
| "Menus not scrolling such as in the compendium it gets cut off from left to right" | C1 | Step 353 |
| "for readability it should have tables" (compendium) | C1 | Step 353 |
| "menus should be separated … an equipment option … the base menu should have settings and compendium" | M1 | Step 354 |
| "more sorting options … sort by type … then by rarity … headers based on how the sort is applied" | M2 | Step 361 |
| "mark to sell or dismantle … resets your point in the bag each time" | M3 | Step 371 |
| "Loot filter is awkward … rarity or below … nothing at a grade … seems to not work" | M4 | Step 372 |
| "Running sounds still play when you are mid jump" | B1 | Step 357 |
| "hard time understanding where to go after getting the hook in region 4" | R1 | Step 356 |
| "sundial room in dawn sanctum isn't really apparent as to if you completed the goal" | S1 | Step 355 |
| "The sundials dont really look like sundials" | S1 | Step 355 |
| "boss … after getting the starhook should hit much much much harder … cooldowns faster … more going on in the room" | S2 | Step 365 |

## Prompts

### B1 Run sound mid-jump (batch A)
```
Use lean-session and session-sync. Branch: your claude/ branch; claim the next free step. Skill: sfx.
Playtest note: "Running sounds still play when you are mid jump."
Footsteps come from the model's foot-down events (scripts/visuals/creature_model.gd) into Combatant's footstep code (scripts/combat/combatant.gd ~257). Find why they still fire in the air: the run gait keeps cycling while airborne, or the footstep path does not check is_on_floor(). Fix at the source: no footstep while not on the floor (with a short coyote margin so a step off a ledge still sounds), and the landing plays its own land sound once. Check jump courses and Starhook pulls too (scripts/player/player_controller.gd). Add a unit test: an airborne player with run input makes no footstep. Check: unit tests plus the one bot run python3 tools/sh/scope.py names. Finish with verify-and-ship; hand off if you stop.
```

### M1 Split the pause menu (batch M, first)
```
Use lean-session and session-sync. Claim the next free step. Skills: ui-feature, menu-fit.
Playtest note: "I think the menus should be separated so when I load into the menu there should be an equipment option to select that loads me into everything equipment related and my character screen and then the base menu should have like the settings and compendium and the rest of the menu options."
Start at scripts/ui/game_menus.gd (~130, the root page entries) and scripts/ui/menu_screen.gd. Default (docs/PLAN-playtest-4.md decision 1): the root page shows Equipment first (cursor lands there), which opens a sub-page with weapons, armor, gear/bag, relics, chips, the trees and the character/stats screen; Compendium, Options, Save/Quit and the other non-build entries stay on the root page. Back from a sub-page returns to the entry you came from. Keep every existing page reachable; update the menus bot/tests that pin root-page row counts (grep tests/ and tools/ for the root entries). GDD 16 gets the new structure. Check: unit tests, --smoke, tools/sh/render.sh screenshot_camp bag and weapons. Finish with verify-and-ship; hand off if you stop.
```

### M2 Sort with group headers (batch M, after M1)
```
Use lean-session and session-sync. Claim the next free step. Skills: ui-feature, item-economy.
Playtest note: "The menu needs more sorting options because when I sort my inventory it is still kinda hard to understand what I'm looking at. If I sort by type it should sort all of the same weapon types together and then from there by rarity. It should have headers based on how the sort is applied: above Longswords it would say Longsword, then Lance is next with a header Lance. Same for all gear and items."
Start at scripts/items/bag_sort.gd (modes, sorted, cycle) and its callers in scripts/ui/game_menus.gd (~157, ~184, ~357, ~389, ~432). Default (decision 2): every mode returns groups; Type = family/slot/kind then rarity best-first then level; Rarity = rarity then type; other modes by their key. Show a non-selectable header row per group (UiStyle, a cue besides colour, e.g. the family icon + name + count); the cursor and bulk marking skip headers. Apply to weapons, armor, gear, relics, chips and materials pages. Unit tests for BagSort grouping order. Check: unit tests, --smoke, screenshot_camp bag. Finish with verify-and-ship; hand off if you stop.
```

### M3 Marking keeps your place (batch M, after M2)
```
Use lean-session and session-sync. Claim the next free step. Skills: ui-feature, item-economy.
Playtest note: "The mark to sell or dismantle items is kinda rough right now too as it resets your point in the bag each time you select something. Please go over this and make this function a little bit better."
Start at scripts/economy/bulk_mark.gd and where game_menus.gd rebuilds the bag page after a mark (the rebuild resets the selection/scroll). Default (decision 3): marking keeps the cursor on the same item and the scroll unchanged; add "mark and move down" (the next selectable row, skipping M2's headers); show a running count and total value/materials of what is marked; a clear "Unmark all". Equipped and locked items still cannot be marked. Unit test: mark row N, the selected index stays N. Check: unit tests, --smoke. Finish with verify-and-ship; hand off if you stop.
```

### M4 Loot filter that reads plainly (batch M, last)
```
Use lean-session and session-sync. Claim the next free step. Skills: item-economy, settings-option (if the setting changes), ui-feature.
Playtest note: "The Loot filter is awkward and it is hard to parse how it is even working. If I have it set to rarity or below to auto disassemble and nothing at a grade then it seems to not work as expected?"
Start at scripts/items/loot_filter.gd, scripts/items/dismantle.gd and the filter's setting in scripts/core/game_settings.gd (GDD 06 / 22 describe it). First write unit tests for the exact case: rarity "Uncommon or below", tier unset → a Common drop of any tier must be dismantled. If it fails, that is the bug. Default (decision 4): unset tier means any tier; the filter page shows one plain sentence of the rule and "N items in your bag would match"; relics, chips and quest items are never touched. Say in the report what was actually wrong. Check: unit tests, --smoke. Finish with verify-and-ship; hand off if you stop.
```

### C1 Compendium scrolls and uses tables (batch C)
```
Use lean-session and session-sync. Claim the next free step. Skills: ui-feature, menu-fit.
Playtest note: "Menus not scrolling such as in the compendium it gets cut off from left to right. Also for readability it should have tables as it can be hard to digest what is being shown."
Start at scripts/ui/compendium.gd, compendium_pages.gd, compendium_text.gd and scripts/ui/menu_scroll.gd. Find what overflows sideways (long lines not wrapping, wide formulas, fixed widths) at 1600x900; text must wrap and anything wider must scroll. Then turn list-shaped pages (stats, statuses, weapons, enemies, modifiers) into tables with headed columns (name | value | what it does), using UiStyle; keep the worked examples as text under the table. Stay out of game_menus.gd (batch M owns it); if the cut-off is in menu_screen.gd, wait for M1 to merge first. Run menu-fit over every compendium page. Check: unit tests, --smoke, a screenshot of two compendium pages. Finish with verify-and-ship; hand off if you stop.
```

### R1 Where to go after the Starhook (batch R)
```
Use lean-session and session-sync. Claim the next free step. Skill: field-area.
Playtest note: "Players may have a hard time understanding where to go after getting the hook in region 4. Maybe make that a little more apparent."
Start at scripts/world/skyreach_field.gd (the Starhook trial and the route to the Sun sanctum) and docs/PLAN-region4.md "Starhook". Default (decision 7): after the trial, a goal line ("Follow the star anchors to the Sun sanctum", scripts/progression/goals.gd), a trail of blue-white anchor glyphs that brighten in order from the trial to the first Starhook chain, and one line from the region's NPC. Never reveal the map early (Minimap.reveal_around). Keep blue = safe. Check the bot route still passes: unit tests plus python3 tools/sh/scope.py's region run. Finish with verify-and-ship; hand off if you stop.
```

### S1 Sundials: look like sundials, show when solved (batch S, first)
```
Use lean-session and session-sync. Claim the next free step. Skills: dungeon; creature-model only if you build it in Blender.
Playtest notes: "sundial room in dawn sanctum isn't really apparent as to if you completed the goal or not" and "The sundials don't really look like sundials."
Start at scripts/world/puzzles/sun_dial.gd and its room in scripts/world/dawn_sanctum.gd. First send the user a short proposal with one render crop (tools/sh/render.sh, peek.py): a round dial plate with hour marks, a tall angled gnomon and a shadow line that turns to the target mark (decision 6). Then build it. Solved feedback: each dial locks with a blue-white glow, a click/chime (Sfx.play at the moment it locks) and its mark lit; when all are done, the room plays one clear "solved" beat (light floods the room, the door/reward opens visibly, a short HUD line). Unsolved stays plain, never red unless it hurts. Check: unit tests plus the region 4 sanctum bot run scope.py names. Finish with verify-and-ship; hand off if you stop.
```

### S2 The Solarch hits much harder, busier arena (batch S, after S1)
```
Use lean-session and session-sync. Claim the next free step. Skills: enemy-kind, balance-pass (read only for hits-to-kill; do not tune to bot numbers).
Playtest note: "The boss you unlock in the first little dungeon after getting the Starhook should hit much much much harder. His cooldowns on his attacks should be faster so it can be more difficult, and in general there should be more going on in the room."
That boss is the Solarch (scripts/enemies/solarch.gd; Tuning ~128-150; arena in scripts/world/dawn_sanctum.gd; GDD 18 "The Solarch"). Default (decision 5): its blows ×1.8 the current damage, gaps between attacks ×0.65, and the arena runs the Sun sanctum's own hazards during the fight, changing by phase (GDD 18: combined hazards, warn before they hurt, no padding adds). Keep every tell readable: faster gaps must not shorten the tells. Update the Tuning comments that compare it with Specimen Zero, and GDD 18. Check: unit tests plus the region 4 sanctum bot run (it must still win). Finish with verify-and-ship; hand off if you stop.
```
