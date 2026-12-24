# Playtest 2 fix plan (owner's quick notes after Gloamfen / region 2; 2026-12-17)

**Status: done (steps 189-208).** Every note is fixed.

Written against `origin/main` at `e3e7b8a`. Next free step: 189 (each session claims its own through `session-sync`).
Each prompt below is self-contained for a fresh session. More notes are coming: add them as new rows, same shape.

## How to run this
Batches are grouped by hot file so each runs in **its own session**. A, C, D and E can run in parallel.
B runs M1 then M2 in order (both edit `scripts/ui/game_menus.gd`).

| Batch | Items | Hot files | Parallel? |
|---|---|---|---|
| A Bugs | B1 compendium crash, B2 menus off-screen, B3 region 2 collision | `compendium*.gd`, `game_menus.gd`/`menu_screen.gd` (B2 waits for B) , `gloamfen_*.gd` | yes, B2 after batch B |
| B Bag menus | M1 bulk sell/dismantle, M2 drop filter | `game_menus.gd`, `game_settings.gd` | M1 then M2 |
| C Balance | E1 weapon-tech pace, leech cuts, Bloodtithe, drop -25% | `tuning.gd`, `slice_content.gd`, `passive_trees.gd`, `loot_roller.gd`, `tech_progress.gd` | yes |
| D Gloamfen | D1 boss lilypad phase, D2 orb walls for every weapon, N1 zone 2 harder | `blightroot_hollow.gd`, `rot_heart.gd`, `dungeon_base.gd`, `gloamfen_field.gd` | D1 and D2 not together; N1 touches `tuning.gd` so merge `main` first |
| D (also) | D3 dungeon camera zoom | camera script, `dungeon_base.gd` | with D1/D2 only if files apart |
| E Siege | S1 research then rework | `field_kit.gd`, siege code | yes |

**Your decisions** (defaults used in the prompts):
1. Bulk select (M1): equipped and locked items cannot be marked.
2. Drop filter (M2): per-rarity "auto-dismantle at or below" setting (default Off), plus a tier ceiling; never touches relics, chips or quest items. Dismantled items still give materials.
3. Zone 2 (N1): raise enemy level floor and stats for Gloamfen on Normal by about +4 levels; check against GDD 09 balance targets.
4. Leech (C): remove from the passive tree, keep it on chips at a rarer weight. Bloodtithe 4% to 2%.
5. Drops (C): -25% on the roll count/chance, not on rarity weights.

## Note → prompt index
| Note | Prompt | Status |
|---|---|---|
| "Siege event too slow not interesting enough needs research" | S1 | done (step 199) |
| "Menus don't fit in screen" | B2 | done (step 193) |
| "Region 2 collision detection needs work" | B3 | done (step 192) |
| "mark lots of items … sold or dismantled all at once" | M1 | done (step 194) |
| "filter drops … auto destroy white rarity or tier or below" | M2 | done (step 208) |
| "Boss room needs more going on … jump on lilypads" | D1 | done (steps 196, 202) |
| "Normal mode too easy … zone 2 more difficult, higher level" | N1 | done (step 201) |
| "walls blown up by purple balls; only melee can" | D2 | done (step 196) |
| "Weapon tech too fast to upgrade (1200 blast after region 2)" | E1 | done (step 195) |
| "too much leech in skill tree … rarer in chips" | E1 | done (step 195) |
| "too many drops, reduce by 25%" | E1 | done (step 195) |
| "Bloodtithe 4% leech to 2%" | E1 | done (step 195) |
| "launching the compendium crashed the game" | B1 | done (step 189) |
| "big dungeon rooms: zoom out is a LITTLE too much" | D3 | done (steps 200, 202) |

## Prompts

### B1 Compendium crash (batch A)
```
Use lean-session and session-sync. Branch: your claude/ branch; claim the next free step.
Playtest note: "I tried launching the compendium and my game crashed."
Start in scripts/ui/compendium.gd, compendium_pages.gd, compendium_text.gd, compendium_bb.gd and the opener in game_menus.gd/title_ui.gd. Reproduce from both the title screen and the pause menu with a late-game save (region 2 cleared, many items/entries); find the real cause (null entry, new content without a Compendium entry, bad BBCode). Fix it and add a unit test that opens every page with a loaded late-game save. Check: unit tests plus --smoke. Finish with verify-and-ship; hand off if you stop.
```
### B2 Menus don't fit the screen (batch A, after batch B)
```
Use lean-session, ui-feature and session-sync. Claim the next free step. Run this only after M1 and M2 have merged (game_menus.gd is hot).
Playtest note: "Menus don't fit in screen." Ask which menus if you cannot tell: render with tools/sh/render.sh screenshot_camp <bag|weapons|shop> at 1280x720 and 1920x1080 and smaller windows, plus the Options and Compendium pages. Fix by scaling/scrolling through UiStyle and MenuScreen, not per-page hacks (GDD 16). Check: unit tests, the screenshots, peek.py crops. verify-and-ship.
```
### B3 Region 2 collision (batch A)
```
Use lean-session, field-area and session-sync. Claim the next free step.
Playtest note: "Region 2 collision detection needs work." Start in scripts/world/gloamfen_field.gd, gloamfen_courses.gd, field_kit.gd. Audit with a script that walks the player and enemies along the route and checks: walkable props with no collision, invisible walls missing, shots passing through walls (Projectile.SHOTS_PASS rules), places to fall out of the world, enemies stuck. Fix what the audit finds. Run tools/hitbox_audit.gd if sizes change. Check: unit tests plus --region gloamfen if present, else --smoke. verify-and-ship.
```
### M1 Bulk sell / dismantle (batch B)
```
Use lean-session, ui-feature, item-economy and session-sync. Claim the next free step.
Playtest note: "needs to be a way to mark lots of items in your inventory to be sold or dismantled all at once so you dont have to do all of the menu selections every time."
Start in scripts/ui/game_menus.gd (bag page, gear_entry). Add a mark mode: toggle marks per item (equipped and locked cannot be marked), mark-all-visible by rarity, a total payout preview, one confirm (MenuScreen.ask), then Sell or Dismantle all marked. Device prompts via PlayerInput.short_name; mark state shown by more than colour. Test the payout and that marked equipped/locked items are skipped. Check: unit tests, screenshot_camp bag. verify-and-ship.
```
### M2 Drop filter / auto-dismantle (batch B, after M1)
```
Use lean-session, item-economy, settings-option and session-sync. Claim the next free step. Run after M1 merged.
Playtest note: "You should be able to filter drops in such a way that like you can auto destroy items of white rarity or like of a certain tier or below."
Add a loot filter: "auto-dismantle rarity at or below" (Off by default) and "tier at or below", in GameSettings, saved with a default, editable from the bag menu and the title Options. Filtered items are dismantled on pickup for their materials, with a small HUD line; never relics, chips, keys or quest items, never equipped items. Update the title bot's row count and any test pinning Options rows. Check: unit tests, --smoke. verify-and-ship.
```
### E1 Economy and balance trims (batch C)
```
Use lean-session, item-economy, balance-pass and session-sync. Claim the next free step. Unlike the others, this one reads numbers first; call the advisor only if the tech curve needs a new shape.
Playtest notes (quote all): "Weapon tech is still just much too fast to upgrade. Im at almost 1200 blast after finishing the second region." / "There is probably too much leech effects in the skill tree we should remove it from the skill tree and make it more rare in chips." / "You get dropped a bit too many items. We should probably reduce the total amount of drops by like 25%." / "Bloodtithe being 4% leech should drop down to 2%."
Start: scripts/progression/tech_progress.gd, scripts/core/tuning.gd, scripts/progression/passive_trees.gd and element_trees.gd, scripts/loot/loot_roller.gd, scripts/content/slice_content.gd (Bloodtithe). Do: (1) slow weapon-tech growth so a normal region 1 + 2 playthrough ends at roughly a third of today's value; state the numbers before/after; (2) remove leech nodes/effects from every tree (old saves with those nodes refunded safely, read with defaults) and lower the leech weight in chip rolls; (3) cut drop count by 25% per mode, same length arrays as Enums.Mode; (4) Bloodtithe 4% to 2%. Fix tests pinning old numbers. Check: unit tests plus one --full or balance run. verify-and-ship.
```
### D1 Gloamfen boss lilypad phase (batch D)
```
Use lean-session, dungeon, enemy-kind and session-sync. Claim the next free step. Read GDD 18 first.
Playtest note: "Boss room needs a little bit more going on in the dungeon to be interesting. Perhaps a phase where you have to jump on certain lilypads to stay out of the damage."
Start: scripts/world/blightroot_hollow.gd, rot_heart.gd, dungeon_base.gd, gloamfen_courses.gd (jump platforms), skill jump-course. Add a phase where the floor turns harmful (telegraphed first: warn before it hurts) and lilypad platforms are the safe spots; the pad pattern shifts, jumping between them is the puzzle, and the boss's own move opens a break window. Keep it fair on every mode; update the bot's route. Check: --full (boss change). verify-and-ship.
```
### D2 Orb walls for every weapon (batch D, not with D1)
```
Use lean-session, dungeon and session-sync. Claim the next free step.
Playtest notes: "The dungeon has walls you have to blow up by attacking the little purple balls in front and making them explode. only melee weapons can do this currently so it would be nice if everything could."
Find the orb and secret wall code (dungeon_base.gd, blightroot_hollow.gd, drowned_spire.gd; grep orb/secret). Make projectiles, spells, thrown/charged shots and relic blasts trigger it too, not just melee hitboxes. Test per weapon family. Check: unit tests plus --spire or the region bot route. verify-and-ship.
```
### N1 Zone 2 harder (batch D)
```
Use lean-session, difficulty-mode, balance-pass and session-sync. Claim the next free step. Merge main first (tuning.gd is hot).
Playtest note: "Normal mode is just too easy and is barely a challenge so we should make zone 2 quite a bit more difficult ... that may come in the form of making them start at a higher level?"
Raise Gloamfen's enemy level floor (about +4) and check HP/damage against GDD 09 balance targets, without touching region 1 or other modes' arrays beyond Enums.Mode length. Report before/after hits-to-kill. Check: balance run + --region run. verify-and-ship.
```
### S1 Siege rework (batch E)
```
Use lean-session, research and session-sync. Claim the next free step.
Playtest note: "Siege event too slow not interesting enough needs research"
Read the siege code (grep siege in scripts/world, field_kit.gd, hud.gd, goals.gd) and docs/gdd for it. Research 3 comparable defend-the-point/wave events in 3D action RPGs, then post a short comparison and recommendation (pacing, objectives, mid-event twist, reward). Then build the recommended change in the same session unless it is a big new system, in which case stop and ask. Check: unit tests plus --smoke. verify-and-ship.
```
### D3 Dungeon big-room camera zoom (batch D)
```
Use lean-session, dungeon and session-sync. Claim the next free step.
Playtest note: "Also in the big dungeon rooms the zoom out is a LITTLE too much it needs to be a bit less if possible."
Find where the camera pulls back in large rooms (grep camera/zoom/distance/fov in scripts/player, scripts/world/dungeon_base.gd and the dungeon files). Reduce the pull-back by about 15%, keeping the whole room's threats readable; put the number in Tuning. Check: one screenshot of a big room (Vulkan, render.sh) plus unit tests. verify-and-ship.
```
