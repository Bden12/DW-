# Playtest 6 fix plan (owner's notes on build 0.631; 2026-12-31)

**Status: done (steps 645-687).** Every row is on `main`; no Windows build until the owner asks. One note was never reproduced (sticking on a shrine). The new boss rooms wait for a person to play them. Written against `origin/main` at `db210c09` (step 644). Steps 645-651 are reserved for batch 1; every later row claims the next free number when it starts.
Causes were read from the code; nothing was reproduced in play. "Likely" and "unknown" mean what they say.
The `combat-director` reviewed difficulty and boss arenas for this plan (sections D and S); its numbers are first estimates to be measured.

## How to run this
One session a row. Rows in the same batch own different files and can run together; start a batch when the one before is on `main`.

| Batch | Id | Session | Step | Owns | Size |
|---|---|---|---|---|---|
| 1 | F | Small fixes: Solarch, mud, shrine, Leviathan hitches | 645 | `floor_hazard.gd`, `shrine.gd`, `drowned_spire.gd`, a new warm-up | M |
| 1 | P | Sunlens puzzles, the Sovereign's shield | 646 | `sun_lens.gd`, `sun_dial.gd`, `dawn_sanctum.gd`, `orrery_citadel.gd`, `orrery_shield.gd` | S-M |
| 1 | K | Cold Core direction, the kill-switch runs | 647 | `ordeal_cold_core.gd`, `laser_run.gd`, `grounds_runs.gd`, `aetherworks_field.gd` (**after step 643 merges**) | M |
| 1 | L | Lasers you can read | 648 | `laser_hazard.gd` | S-M |
| 1 | M | Map markers, siege alert and offers | 649 | `minimap.gd`, `hud.gd`, `test_arena.gd` (siege block) | M |
| 1 | H | The Hush after the lampstead | 650 | `deep_dungeon.gd`, `deep_hush.gd` | S |
| 1 | D | Normal 25% harder, packs that can kill, the parry cue | 651 | `tuning.gd`, `enemy.gd`, `field_area.gd` (`_pack`), `attack_telegraph.gd`, `ordeal_guardian.gd` | L |
| 2 | S | Boss arena standard, tried on Klaxon and Vesper | 663, done; accepted by the owner, not played yet | GDD 18, `klaxon.gd`, `vesper.gd`, `royal_pressure.gd` | M |
| 3 | B1 | Patient Nine | 664, done; not played yet | `patient_nine.gd`, `crucible.gd` (pen) | L |
| 3 | B2 | Specimen Zero | 665, done | `specimen_zero.gd` | L |
| 3 | B3 | Astrarch (**after row BL4 of PLAN-boss-looks**) | 666, done; not played yet | `astrarch.gd`, `starfall_sanctum.gd` | L |
| 3 | B4 | Lode Warden | 667, done; not played yet | `lode_warden.gd`, `lode_moves.gd`, `lode_hall.gd` | L |
| 3 | B5 | Tolmarrow | 668, done; not played yet | `tolmarrow.gd`, `sunken_belfry.gd`, `belfry_dressing.gd` | M |
| 4 | B6 | Custodian and Thornwarden | 680, done; not played yet | `custodian.gd`, `thornwarden.gd`, their dungeons' rooms | L |
| 4 | B7 | The other weak arenas, one by one | 679, done; not played yet | `sluiceguard.gd`, `bellwether.gd`, `wickgulper.gd`, `lunarch.gd`, `zenith_sovereign.gd` | L |
| 4 | T | Trials of the Grid and the Swarm ([PLAN-crucible-trials.md](PLAN-crucible-trials.md)) | 678, done; not played yet | `crucible_trial.gd`, `crucible_grid.gd`, `crucible_swarm.gd`, `crucible.gd` (secrets) | L |
| 4 | J | Bigger, harder climbing towers | 671, done | `wayside_ruin.gd` | M |
| 4 | R | Flare run: **done, step 672** ([PLAN-flare-run.md](PLAN-flare-run.md)) | 672 | `flare_run.gd`, `dawn_sanctum.gd` (room X) | M |
| 4 | C | The Orrery Citadel's opening film | 673, done; not played yet | new file in `scripts/cinematics/`, `skyreach_field.gd`, `test_arena.gd` | L |
| 4 | A | Ascendancy trees | 674, done; not played yet | `ascendancy_page.gd`, a new view | L |
| 4 | G | Lantern Deep gear | 676, done; not played yet | `slice_content.gd`, loot files, `tuning.gd` (own block) | L |
| 5 | V | Balance check, patch notes (no build) | 687, done | version, `PATCH-NOTES-playtest-6.md`, overview docs | M |

**No Windows build** until the owner asks for one ("I'll tell you when I want one", 31 Dec 2026). Row V does its checks and patch notes without it; don't offer one.

**Batch 3 has a gate.** It starts only after the owner has played Klaxon and Vesper from row S and said yes to hazards that stay live while the boss is open.
Owner, 31 Dec 2026, before playing them: "the fights are fine I don't need to play it yet". So playing first is no longer required; how they feel in play is still unjudged.

**Boss looks run at the same time** ([PLAN-boss-looks.md](PLAN-boss-looks.md)). Never run a boss's look row and its row here together; check `tools/sh/branches.sh` first.
The pairs: Vesper (BL7 and S), Patient Nine (BL9 and B1), Astrarch (BL4 and B3), Lunarch and Bellwether (BL6, BL8 and B7), Solarch (BL5 and F).

**Shared files in batch 1,** each session only in its own block, merging `main` before it ships: `test_arena.gd` (M the siege messages, H the "held the light" messages, F `autosave` if the shrine
needs it), `hud.gd` (M the alerts, D the disk wait, P the boss bar's shield line), `zenith_sovereign.gd` (P, the shield only), `field_area.gd` (D; step 643's branch edits it too, so merge that first).

**Hot files.** `tuning.gd`: D owns the shared numbers; everyone else adds only their own named block. `test_arena.gd`: M and C are in different batches.
B6 edits only the Custodian's gantry in `crucible.gd`: run it after T, or T after it.
Model: Opus for D, S, B1-B7, A and G; Sonnet for the rest.

## Your decisions (the prompts use the default)
1. **How it gets 25% harder (D).** *Default:* enemies hurt more, chiefly the red attacks you can walk out of; they don't get more health. Damage taken in a dungeon on Normal rises about 25%. Enemy damage in Saltmere, the first hour, stays as it is. This is not a flat 25% on everything: a flat rise would hit the first hour and the Leviathan hardest and still leave packs unable to kill you.
2. **HP Disk wait (D).** *Default:* 8 s becomes 20 s on every mode. Today chained disks out-heal a whole pack until region 4. This is the change you will feel most, and it counts from the first hour and on Hard and above too.
3. **How often you should fall (D).** *Default:* about once per dungeon on Normal after the Spire. Today's target is at most one fall in two dungeons. **Dropped in step 712 (owner): falls are no target.**
4. **Hazards during damage windows (S).** *Default:* they keep running while the boss is open, and drop to half pace when it is toppled. This turns round today's rule that a quiet room is the reward.
5. **"3rd miniboss in region 4" (B3).** *Default:* the Astrarch, the Star Royal.
6. **Patient Nine's elites (B1).** *Default:* 2 Elites at 75%, 1 Super Elite at 25%, as you asked. He is shielded while they live and the wall lasers keep firing.
7. **Dungeon marker (M).** *Default:* a large named emblem that stays on the minimap's edge once you have seen the door. Nothing is shown before you find it.
8. **Kill-switch runs (K).** *Default:* about twice as long (34 m to about 65 m), with one hazard idea added per district. Old best times are kept apart, since the course changes.
9. **Ascendancy look (A).** Three design pictures first; you pick before anything is built.
10. **Deep gear (G).** *Default:* 2 boards, 2 cores and 3 weapon variants, found only there. Each perk is strong in the Deep and modest elsewhere, so nobody is forced to wear them all game.

## Note → prompt index
| Note | What is behind it | Id | Status |
|---|---|---|---|
| Cold Core: "you can only jump a certain direction sometimes" | Plates count in order, and each lap reverses (`LAPS.way` 1, -1, 1). Nothing says so | K | done (step 647) |
| Region 3 kill switch "blocked off", "seems to do nothing"; props missing; short | A solid wall stands right behind the console, so from that side it is walled off. The console answers only while a run is on, started at a plate at the other end (`LaserRun.Console.prompt`). The corridor is bare by design and 34 m long | K | done (step 647) |
| Region 3 siege: alert when enemies break through | Only a text line and a flash on the map mark | M | done (step 649) |
| Siege offers: players should be directed to them | One 6 s message and a ring on the stone | M | done (step 649) |
| Dungeon marker more prominent | A 2 m square, the same as any door | M | done (step 649) |
| Crucible lasers hard to read: two or four? | Two beams; the other lines are floor warnings of where each will be in 0.7 s | L | done (step 648) |
| "Rework regular enemies ... never in a position to die" | Blow rate is capped, disks out-heal a pack, auto-block takes much of the rest | D | done (step 651) |
| Half stuck on a shrine for a second | Unknown. Suspects: the plinth's 0.5 m step, or the save written that moment | F | not reproduced (645) |
| Patient Nine: 2 elites at 75%, super elite at 25%, wall lasers | Phase 1's room has no hazard at all | B1 | done (step 664) |
| Trial of the Grid and of the Swarm are lame | Four corner plates under two sweepers; four tanks to smash | T | done (step 678) |
| Specimen Zero: weak attacks, lame arena, harder | Blows measured at 16-22% of max HP, against a design target of a third; phase 1's room is empty | D, B2 | done (step 665); his own damage more than doubled, the whole fight 167% of max HP (123 before, same hands), 195 wanted |
| Boss rooms need built-in hazards; a standard for all; themed | 6 of 17 arenas fail, 8 are weak, 3 pass | S, B1-B7 | done (steps 663-668, 679, 680); none played by a person yet |
| Ascendancy trees are a list | The nodes already have tree positions; the page draws rows | A | done (674, look A, one per form) |
| Region 4 Ordeal: parrying is tough, no circle | The ring exists only for red circles; these guardians only swing, so none can appear | D | done (step 651; heavy hitters' sign, step 660) |
| Climbing towers: like them; bigger and harder | One size: 4 steps and a crown | J | done (step 671) |
| Flare run is lame | Three flares and a chest in one room | R | done (step 672) |
| Sunlens room: the mirror isn't needed | The dial takes direct light through the pane | P | done (646) |
| Later dial puzzles are easy with the Sunlens | Same cause | P | done (646) |
| Region 4's 3rd miniboss is boring | The arena has no hazard of its own | B3 | done (step 666) |
| Orrery Citadel needs a film, a map mark, a grand entrance | A lock text changes; nothing is announced | C | done (673) |
| Zenith Sovereign: unclear that the shield needs the mirror | One floating line as it rises; direct light does nothing and says nothing | P | done (646) |
| Spire Leviathan laggy at spawn and in some attacks | Likely first-use hitches: the Matriarch has a warm-up (`GloamWarmup`, step 577), the Leviathan has none | F | fixed (645): warm-up; judge on your PC |
| Glimmerwick marked on the minimap | It is not drawn at all | M | done (step 649) |
| The Hush should still hurt after the lampstead, at about half | `done` counts as lit everywhere | H | done (step 650) |
| Lode Warden: harder; lamps out; kills drop light; themed hazards | See B4 | B4 | done (step 667); not played yet |
| Normal 25% harder overall | See D | D | done (step 651) |
| Deep-only boards, cores and weapons | None exist; only three relics drop there | G | done (step 676): 2 boards, 2 cores, 3 weapons; GDD 20 "Deep gear" |
| Super Elites too tanky on Hard | One is worth about 21 regulars of hitting | D | done (step 651) |
| Drowned Spire: mud slows you in mid-air | MIRE never looks at height (`safe_above` is infinite) | F | fixed (645) |
| Tolmarrow stuck on the ceiling; bells that ring AOEs | Reproduced: he was drawn 2.8 m up all fight, and "overturned" he stood upright 8 m up | B5 | done (668), not played yet |
| (found while planning) Solarch's leap pushes you through the floor | Fixed on `claude/windows-build-631`, never merged | F | fixed (645) |
| Liked: Cold Core, region 3 siege and its offers, Patient Nine, the towers, Lantern Deep, Lode Warden | Keep what works | - | noted |

## Batch 1

### F Small fixes
```
Use lean-session and session-sync. Your step number is 645; don't take another. Plan: docs/PLAN-playtest-6.md, item F. Skills: verify-and-ship, dungeon.
Four fixes:
1) Branch origin/claude/windows-build-631 holds the 0.631 build's work, never merged: the Solarch's leap no longer pushes you through the floor (16a5ae93) and a shadow-bake fix (c84b99a7). Read each commit, bring what main still lacks, keep main's newer text in docs, and leave out the stale version number.
2) Note: "In the drowned spire dungeon when you go to jump over the mud pits even when in the air u get slowed down". FloorHazard (scripts/world/floor_hazard.gd) covers() only checks height against safe_above, which is INF for MIRE and TOXIC. Someone in the air must not be slowed. Remember surfaces differ in height, and Tolmarrow's flood, the Deep's pools and jump courses use the same kinds. The 0.15 s hold in PlayerController.apply_terrain must not carry a slow into the jump either.
3) Note: "When you interact with a shrine you get like half stuck on it for a second after that". Cause unknown. Reproduce first: rest at a shrine from each side and log position, velocity and frame time for 1.5 s. Suspects: the 2.4 m wide, 0.5 m high solid plinth in scripts/world/shrine.gd; autosave() on shrine_used (test_arena.gd) freezing the frame. Fix what you measure; check the other solid interactables for the same thing.
4) Note: "The spire leviathan is a bit laggy in its spawn and some attacks". Measure frame times first (tools/matriarch_lab.gd's `frames` is the model). If first uses are to blame, give the fight a warm-up like scripts/visuals/gloam_warmup.gd, sharing its code, started from the Spire long before the boss. If something else is slow, fix or report that.
Done: a unit test for no slow in the air (MIRE and TOXIC); before and after numbers for 3 and 4. Say plainly what only the owner's Windows PC can judge. Check: what python3 tools/sh/scope.py names (likely --region saltmere --at leviathan, and --region skyreach --at solarch). Mark the rows in the plan. Finish with verify-and-ship; hand off if you stop.
```

### P Sunlens puzzles and the Sovereign's shield
```
Use lean-session and session-sync. Your step number is 646; don't take another. Plan: docs/PLAN-playtest-6.md, item P. Skill: dungeon.
Notes: "Right after you get the sunlens ... with the sundials location you dont even need to use the mirror"; "Once you have the sunlens all puzzles that make you bounce the light to the dial are easy because you can just use your light on it and ignore the mirrors"; "Zenith sovereign it is not clear that to break the shield you have to bounce your light off the mirror".
Start in scripts/player/sun_lens.gd (trace already honours `needs_bounce`, used only by OrreryShield), scripts/world/puzzles/sun_dial.gd, dawn_sanctum.gd (dial, lens_dial, LENS_*) and orrery_citadel.gd (its copy of puzzle 1).
Build: the dials of mirror puzzles accept only reflected light, and as many bounces as the puzzle has mirrors, so standing by the last mirror doesn't skip the first. Check by test from a grid of standing spots and angles that no direct or shortcut beam lights them, that the intended answer still does (the sun-eye's own beam too), and that nobody can be locked in. Veils, thornglass and hidden stars keep taking direct light.
Say why: direct light on such a dial or on the Sovereign's shield visibly glances off (a spark, a short sound) with one line, "Only reflected light opens this". While the shield is up, the Sun isle's mirror gets a glow and a guide line toward the crown, and the boss bar says what to do. A shape or words, never colour alone.
Lens room: the player should see mirror, pane and dial at once and work it out.
Tests to watch: test_sunlens, test_step355, test_step386, test_step558. Check: those, then --region skyreach --at sun and --at orrery. Small render of the lens room and of the shield. Mark the rows. Finish with verify-and-ship; hand off if you stop.
```

### K Cold Core direction and the kill-switch runs
```
Use lean-session and session-sync. Your step number is 647; don't take another. Plan: docs/PLAN-playtest-6.md, item K. Skills: jump-course, field-area. Step 643 (the Aetherworks' look) must be on main first: it edits aetherworks_field.gd.
1) Note: "The cold core ordeal is cool but it is odd in that you can only jump a certain direction sometimes for the plates to count". scripts/world/ordeal_cold_core.gd: plates count in order (_stood) and the lap's `way` turns round each lap; nothing says so. Show it: arrows on the plates pointing the way, the next plate lit brighter, a short sweep of light round the ring as a lap begins, the direction in the HUD line. Landing the wrong way gives a soft "other way" cue. Don't change difficulty, fences or clock.
2) Note: "3rd zone has this kill switch blocked off one that seems to do nothing but actually it is just unclear how it works and seems as though the props aren't generated? It isn't very long either." scripts/world/laser_run.gd and grounds_runs.gd: the console answers only while RUNNING, and the run starts at a small blue plate at the entry. A solid wall stands just behind the console (_build), so the owner may have met it from the far side. First look at the approach from both ends on the normal route: the run must explain itself from both, with a sign on the back wall pointing to the start. Make the start unmissable (a lit arch and a sign at the entry: what it is, what it pays). Before a run, the console says "Dead. Start the run at the entry arch". Dress the corridor (lab kit pieces, pipes, warning stripes, broken panels by district) without hiding a tell or a landing.
Longer: LENGTH 34 m to about 65 m, with one more hazard idea per district taken from what the district teaches. The map cells, pace_issues(), throw spots and the grade times must all still hold. Best times are saved by id (IDS): give the longer runs new ids so old records don't stand as impossible times; keep old saves loading.
Tests to watch: test_step572, test_laser_run, the grounds runs' tests, the bot's laser-run route. Check: unit tests, then --region aetherworks. Renders: a lap start, an entry arch, the corridor. Mark the rows. Finish with verify-and-ship; hand off if you stop.
```

### L Lasers you can read
**Done (step 648):** the owner picked look A (posts and arrows).
```
Use lean-session and session-sync. Your step number is 648; don't take another. Plan: docs/PLAN-playtest-6.md, item L. Skills: dungeon, lean-session.
Note: "I dont like how the lasers look in the crucible as it is hard to tell which one to jump over? is it two back to back lazers and the shadow of one of them or 4 total lazers?"
Cause: scripts/world/laser_hazard.gd draws each beam and, on the floor, a red dashed line where it will be in AHEAD (0.7 s). With two beams that is four red lines.
Goal: at a glance you can count the beams, tell which are real, and tell jump from don't-jump. Proposal: the live beam is the only bright line, with a dim contact strip on the floor straight under it and small posts or curtain threads tying beam to floor (low beam: low and thin; tall beam: a full-height curtain). The warning stops being a second line: a faint wedge or chevrons sweeping from the beam in its direction of travel; before a sweep starts it may stay a line. Colour never the only cue. Timing, damage and hit areas don't change, and the warning must still show at least as early.
First make one small picture sheet of today's look and two variants (one beam, two beams, low and tall, game camera) and show it to the owner; build the pick for every Kind (gate, sweeper, scan, twin, cross, ring, rotor, pair, box), including the Cold Core's fences and Specimen Zero's patterns.
Check: the laser unit tests, a hit test that drawn beam and hit beam match, then --region aetherworks --at dungeon. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### M Map markers, siege alert and offers
```
Use lean-session and session-sync. Your step number is 649; don't take another. Plan: docs/PLAN-playtest-6.md, item M. Skills: ui-feature, menu-fit.
Notes: "the dungeon marker on the map should be more prominent"; "the glimmerwick should be marked prominently on your minimap"; region 3's siege: "if you are taking damage an alert should flash across the screen that enemies are breaking through. I love the offers ... but i think the player should be directed toward that".
1) scripts/ui/minimap.gd draws every interactable as a 2.2 m square. Dungeon doors (DungeonDoor leading to a dungeon) get a large emblem of their own shape, their name on the full map, and stay pinned to the minimap's edge once seen. Never before the door has been uncovered (AGENTS.md). Ordinary doors stay small.
2) The Glimmerwick (scripts/deep/glimmerwick.gd) gets a big lantern mark with its light's circle, and an edge arrow when off the minimap. It is your lifeline, so it always shows.
3) Siege, all regions: when GateSiege.heart_leaked fires, a band flashes across the screen, "BREAKING THROUGH: LANE 2", with the Wardheart's share left and an arrow to the lane. Leaks close together make one alert, not a strobe; respect the reduced-flash option if there is one; a sound of its own if one fits. It must not cover telegraphs. A stronger form under 30%.
4) Offers: when offer_opened fires, an edge marker and map pin to the Wardheart with "Offer: until wave 4", staying until taken or closed (the order-to-attack marker of step 500 is the model). The first time ever, one card explains offers. No forced menu.
Tests: marks appear only when they may; leaks are grouped; the marker clears. Renders: minimap with a dungeon, Deep minimap, the alert, the offer marker; menus still fit. Check: unit tests, then --region aetherworks --at siege. Mark the rows. Finish with verify-and-ship; hand off if you stop.
```

### H The Hush after the lampstead
```
Use lean-session and session-sync. Your step number is 650; don't take another. Plan: docs/PLAN-playtest-6.md, item H. Skill: dungeon. GDD 20.
Note: "after you reach the end of the depth you are on and choose whether to go up or continue on the hush should STILL hurt you so you cant just explore freely. Maybe just at like 50% of the rate it did before."
Cause: scripts/deep/deep_dungeon.gd: `lit := done or ...` in _physics_process, _win() clears the Hush, and _heart and the veil go quiet when `done`.
Build: after a win the Hush still builds and drains outside the light at half its strength (one number beside DEEP_HUSH in Tuning; halve the drain, keep the grace). Hazards and rockfalls stay asleep. The lampstead, the beetle, the way up, the onward choice and the reward chests must stand in light, so taking your reward is never punished; add light where it is missing. The screen and heartbeat match the weaker Hush. Change the "held" message and the compendium line so it isn't a surprise. The final kill rule: decide with the existing Hush rules, don't invent one.
Tests: full, half and lit drain; every reward spot is in light in each biome and cave kind. Check: unit tests and the Deep's bot run that scope.py names. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### D Normal 25% harder, packs that can kill, the parry cue
```
Use lean-session and session-sync. Your step number is 651; don't take another. Plan: docs/PLAN-playtest-6.md, item D and "Your decisions" 1-3. Skills: balance-pass, enemy-kind. Use Opus.
Notes: "Overall the game on normal needs to just be a bit harder. Id say it needs to be 25% harder overall straight up"; "im basically never in a position to die against random groups of mobs"; "Super elites might be a bit too tanky on hard"; "parrying in this game is really tough. I dont see the circle on the ground for parry timing either?"
Why packs can't kill now (combat-director, from code and recorded runs): CONTACT_GAP caps any crowd at about 1.07 blows a second; standing still takes about 19 s to die while five regulars die in 4-9 s; auto-block (BLOCK_MAX 0.50, x0.2) takes a third or more off plain blows; an HP Disk gives 450 HP every 8 s, which beats a pack until region 4.
Measure first: the same seeds before and after (tools/balance_card.py), plus tools/parry_audit.gd for time to die standing still. Then, one lever at a time, starting values:
1) Enemy._deal, Regulars and Elites only, by mode (Normal to Nightmare): plain blows x[1.15, 1.10, 1, 1], red specials (not can_block and not guardable) x[1.5, 1.2, 1, 1]. No change up to enemy level 8, full at 22. No single Elite blow over about 45% of max HP on Normal (tools/special_hits.gd).
2) HP Disk cooldown 8 to 20 s (hp_disk_a in DISK_COOLDOWN). The HUD must show the wait clearly.
3) About one led pack in five in regions 2-4 carries one Elite (field_area.gd _pack takes pinned variants). Check the loot it adds.
4) Soft bosses: SZ_DMG_MULT 1.2 to [1.8, 1.6, 1.3, 1.2] by mode (a number becomes an array: find every use first, tests and tools too); Patient Nine's and the Custodian's Strength about x1.6 (the Wickgulper and others were built on the Custodian's and Zero's rows in slice_content.gd: check whether a row is shared or copied, and buff nobody else). Leave the Solarch and the Leviathan.
5) Super Elite HP by mode x[1, 0.7, 0.85, 1]; keep its damage and the shared 15.0.
Goals on Normal, damage taken in dungeon rooms as % of max HP: Spire 308 to 345-385, Hollow 353 to 440, Crucible 356 to 445-480, Specimen Zero 130 to about 195. Kill times within 10% of today (Super Elites on Hard apart). Standing still in regions 2-4: dead in 14 s or less. "Average" hands fall about once a dungeon after the Spire; "new" hands' 9.2 falls in the Spire rise by no more than 1. Re-centre tools/balance_targets.json to the new targets and say so in GDD 09.
Don't: raise HP, MODE_ENEMY_DMG or REGULAR_DMG, add bodies or attack slots, shorten a tell or CONTACT_GAP.
Parry cue: the closing ring exists only on red circles (attack_telegraph.gd _update_cue) for its last 0.25 s; plain swings have none. Lengthen it to about 0.45 s. Give OrdealGuardian (Star Stair) a cue before every blow, as sluiceguard.gd's (0.40 s before), true to its held blows. Keep PARRY_WINDOW 0.28. Then report, don't build, whether plain blows of regular enemies should get a small cue too.
Report a before/after table with what missed its goal. Never tune past the values here by more than a third without asking. Mark the rows. Finish with verify-and-ship; hand off if you stop.
```

## Batch 2

### S Boss arena standard, tried on Klaxon and Vesper
**Done (step 663); accepted by the owner, not played yet.** The standard and the live table are in GDD 18 "The boss arena standard". Leaving the hazards on was not enough: both rooms were empty in phase 1, and Vesper's
comets seldom came near it, so in an opening they now come and circle it. Left out on purpose: turning a hazard on the boss (rule 6), so the question stays one question.
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row S"). Plan: docs/PLAN-playtest-6.md, item S. Skill: enemy-kind. Use Opus.
Note: "The Boss rooms should always have built in hazards that require strategic good positioning and movement to attack during damage phases ... We need a standard for boss arenas to be more hectic in general ... They should all be themed for their specific dungeon or area."
1) Write the standard and the verdict table from this plan (below) into GDD 18 "Rules for every EvoShard boss", and one line in AGENTS.md's Bosses rule. It replaces "the quiet room is the reward": see the comments in royal_pressure.gd, solarch.gd and klaxon.gd, and correct them.
2) Write a shared check: a unit-test helper that puts a boss in phase 1 and in an opening of 2.5 s or more and counts room-hazard warnings; zero fails. List the bosses not rebuilt yet as known failures, and shrink the list row by row.
3) Try it on the two cheapest: Klaxon's floor power (`_power(not is_open())`) and Vesper's comets run on through openings, half pace in a topple.
Then stop and ask the owner to play both: does moving while you hit feel exciting, or like losing your reward? Their answer sets the pace for batch 3.
Check: unit tests and those two bosses' runs. Mark the rows. Finish with verify-and-ship; hand off if you stop.
```

**The standard**
1. **Awake from phase 1.** A room hazard runs within 10 s of the start, without the boss casting it.
2. **Openings stay live.** Every opening of 2.5 s or more sees at least one room event reach the boss's side. It moves you round the boss, not away from it.
3. **Topples are the reward.** Half pace, never fully off.
4. **Always a place to hit from.** At least a third of the boss's edge is safe at any moment, one step away.
5. **Every phase changes the floor,** not only the speed.
6. **Only this place.** The hazard comes from its dungeon, and you can turn at least one against the boss.
7. **Fair.** Full warning on every mode, and at most two red shapes on you at once.

| Boss | Room hazard now | During damage windows | Verdict | Row |
|---|---|---|---|---|
| Patient Nine | None in phase 1; two vents and three puddles later | Two vents, phase 2 only | Fail | B1 |
| Astrarch | None of its own | A star trickle in phase 3 | Fail | B3 |
| Custodian | None | Nothing | Fail | B6, done (680) |
| Thornwarden | None | Only its Elites | Fail | B6, done (680) |
| Klaxon | Charged plates from phase 2 | Switched off | Fail | S |
| Vesper | Dark and comets from phase 2 | Comets vanish | Fail | S |
| Specimen Zero | None in phase 1; vents, then lasers and belts | From phase 2 | Weak | B2 |
| Lode Warden | Posts, light, the Hush | No new event | Weak | B4 |
| Tolmarrow | None in phase 1; flooded walls, pools | Water at the edges | Weak | B5 |
| Sluiceguard | Three geysers at the edges | Far from him | Weak | B7 |
| Bellwether | None in phase 1; soured ground | Old patches | Weak | B7 |
| Wickgulper | Glowcaps; two hazards in phase 2 | Phase 2 only | Weak | B7 |
| Lunarch | Fading bridges | Shared circle only | Weak | B7 |
| Zenith Sovereign | Rings; isles in phase 3 | Nothing while locked | Weak | B7 |
| Matriarch, Leviathan, Solarch | Pools and tide; storm and water; flares and mirrors | Live | Pass | - |

## Batch 3: the weakest fights
Every prompt here also means: read the standard in GDD 18, keep every tell's length, run `tools/hitbox_audit.gd` if a model or size changes, and offer the `combat-director` once at the end.

### B1 Patient Nine
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row B1"). Plan: docs/PLAN-playtest-6.md, item B1, decision 6. Skills: enemy-kind, dungeon. Use Opus.
Note: "I enjoyed the patient 9 fight but i think that at 75% health he should summon 2 elites and then at 25% hp he should summon a super elite. There also needs to be more going on in the arena I think given the theme there should be lazers that shoot out of the walls at intervals."
Start in scripts/enemies/patient_nine.gd and Crucible._build_patient_pen. Room first, then the elites: elites in an empty pen are still an empty pen.
Room: emitters in the pen's walls fire on their own clock from phase 1, warned in the laser look of row L, few and slow at first, more and crossing later. One line crosses the tank he is stuck in during his main opening, so you hit, step and hit. A line can also smash a tank he drinks from, which turns the room against him.
Elites: Enemy.begin_elite_gate at 75% (2 Elites) and 25% (1 Super Elite, its HP scaled for a gate as SZ_GATE_HP does, so it is a fight and not a wait). He is shielded meanwhile and the lasers go on. Must not feel like Specimen Zero's gates: he keeps using the pipes. More on Hard and up. Update the "no padding adds" lines (AGENTS.md, GDD 18): these gate something, at the owner's wish.
Both gates fire once each even if a big hit skips past a threshold; a retry starts clean. Tests: gates, skipping, lasers live in the opening, the arena check. Check: --region aetherworks --at nine on Normal and Hard. Render the pen. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### B2 Specimen Zero
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row B2"). Plan: docs/PLAN-playtest-6.md, item B2. Skills: enemy-kind, dungeon. Use Opus.
Note: "Specimen zero is okay. His regular attacks basically do nothing and the arena is lame he needs that part to be more interesting and he needs to be a bit harder."
Row D raised his blows; check they now cost about 24-33% of max HP on Normal and don't raise them again without measuring.
Regular attacks: write down his moves (tell, shape, answer, opening). Between sweeps he should threaten where you like to stand: give plain blows a follow-up or a puddle that shapes the floor, and use the lunge more. No faster tells.
Arena: phase 1 is an empty floor. Add one slow reactor laser from the start, live during the vent and crossing beside him, so you attack round it; make phase 2's prisms matter sooner and more visibly (bending his own beam into him is the best idea in the fight, so teach it); belts and vents push you between safe hitting spots in phase 3. Keep the rule that one beam reaches you at a time, except where the standard's rule 7 allows two shapes. The elite gates stay.
Check: the arena check, his unit tests, --region aetherworks --at boss on Normal and Hard; fight length within 15% of today. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### B3 Astrarch
**Done (step 666); not played yet.** GDD 18 "The Astrarch", "The room". Its own blows were measured and left alone: on Normal its biggest is level with Specimen Zero's, on Hard 1.11x.
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row B3"). Plan: docs/PLAN-playtest-6.md, item B3, decision 5. Skills: enemy-kind, dungeon. Use Opus. Row BL4 of docs/PLAN-boss-looks.md (its new look, step 642) must be on main first: both edit this boss.
Note: "The 3rd miniboss in region 4 fight is boring and not enough going on remember there needs to always be things popping off in the environment."
Start in scripts/enemies/astrarch.gd and the arena in starfall_sanctum.gd (star_hazard.gd, constellation_lines.gd). The room has no hazard of its own: lines and stars are all its moves.
Build: the arena's rim stars light and fire lines between each other on their own clock from phase 1, drawing constellations across the floor, and go on through its kneel. Each phase draws a harder figure. Pulling a star with the Starhook breaks one line or drops that star on the boss: your way to use the room. At most two red shapes on you.
Check: the arena check, its unit tests, --region skyreach --at astrarch on Normal and Hard. Render each phase from the game camera. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### B4 Lode Warden
**Done (step 667); not played yet.** GDD 20 "The lamps and the room". He eats the posts' light from phase 2; Gristlehops carry lamps in; phase 3's own glow no longer covers where you stand to hit it. Ore carts, dragged iron and
roof falls run by themselves, and a cart can be wrecked on him. The lamps broken off his back stay yours. Pace: `Tuning.LW_ROOM_*`, `LW_DRAG`, `LW_CART`, `BOSS_TOPPLE_PACE`.
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row B4"). Plan: docs/PLAN-playtest-6.md, item B4. Skills: enemy-kind, dungeon. GDD 20 and 18. Use Opus.
Note: "The lode warden is super cool the fight needs to be more difficult though he should take out the lamps and put you in the hush and you have to kill enemies to drop light for you to stay near to remove the stacks and the environment should have more theme specific hazards."
Start in scripts/enemies/lode_warden.gd, lode_moves.gd and scripts/deep/lode_hall.gd (posts, free lamps, falls, light circles). Keep its loop, the posts that catch its Rush, and the lamps on its back.
Build: from phase 2 he goes for the lamps on purpose (a clear tell), and phase 3 is truly dark. When a post dies, a few Deep creatures crawl in carrying light; killed, each drops a small light that burns for some seconds and clears Hush stacks near it. They carry the light, so they aren't padding; cap how many live at once. There is always light to win within reach: test that the Hush can't kill a player who does the right thing. Lights he hasn't seen can also be bait for his Rush.
Theme hazards on their own clock, live in openings: ore carts on rails across the hall, the magnet dragging iron over the floor, roof falls. At least one can be turned on him (a cart into the stuck Warden).
Harder: more from the room than from numbers; measure damage taken and falls before and after. No longer than today plus 15%.
Check: the arena check, light and add tests, his bot run (scope.py names it) on Normal and Hard. Render phase 3: dark but readable. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### B5 Tolmarrow
**Done (step 668), not played yet.** The ceiling note was real, two bugs in one line: turning the model threw away the offset that puts its feet on the floor (2.8 m up, the whole fight), and the
model's own code then undid the turn, so an overturned crab stood upright with its feet 8.6 m up. The bells are the boss's own (`HallBell`), so a Fault's hall has them. Details: GDD 18 "Tolmarrow".
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row B5"). Plan: docs/PLAN-playtest-6.md, item B5. Skills: enemy-kind, creature-animation, dungeon.
Note: "Tolmarrow appears to get stuck on the ceiling kinda. Id like him to have bells around the arena that ring off and he hits them periodically that ring out AOEs".
1) Ceiling: unknown cause. Film a full fight first (every move, topple, phase change, death), logging the body's and the model's height. Suspect: Tolmarrow.turned() lays it on its crown for openings with its legs in the air, about 6 m up, which from the camera can look like hanging from a roof. If that is it, make it read as fallen on its back: it lands hard, rocks, legs flailing, shell rim touching the floor, no floating. If something really is stuck, fix that.
2) Bells: four to six great bells hang round the hall (BellKit, and what BelfryDressing already hangs). From phase 1 one swings and tolls on its own clock: a red ring runs out from it, jumped or walked out of. As a move he strikes one with claw or roll and it answers with a bigger ring; later phases ring two in sequence. The player can strike a bell while he is beside it to stagger him or fill his break gauge. Rings stay live in openings and must differ in look from his own Knell rings.
Check: the arena check, his tests, --region saltmere --at below. Filmstrip of the overturn. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

## Batch 4

### B6 Custodian and Thornwarden
**Done (step 680); not played yet.** GDD 09 "The Thornwarden" and the Custodian's gantry. Chosen by the session, as the owner asked:

*Thornwarden, "the briar bed".* The Hollow teaches roots that grab, bulbs you strike, and vines that rot. His room uses all three.
- **Creeping briars, from the first seconds.** A red strip shows from wall to wall through where you stand, then thorns race down it. Step off it, or hop the front. The next one runs the other way across.
- **His openings.** Each time he is stuck, a briar comes through him on your side: hit, one step round him, hit.
- **Half health, "Overgrowth" (he had no phases).** A briar now leaves a hedge of root clumps in its wake for some seconds. They stop you, your shots, and his charge: put one between you and he tangles in it, stuck for longer. There is always a gap to walk through.
- **Three rot bulbs, yours to use.** Strike one while he is beside it, or let him charge through it: his bark rots and he falls to his knees, open from every side. The room runs at half pace then. His sap keeps the next burst off for a while.
- **Fair.** Nothing in the room binds, a bound player isn't cut, and no briar starts while two red marks are on you or during Hard's extra attack.
- Left out: walls that shut you in (his slow turn needs you to circle him), and more Elites.

*Custodian, "the wash-down" (built after step 678).* It is the lab's caretaker, so its room cleans itself. The Crucible teaches coolant, shock gratings and Shock on robots.
- **The wash boom, from the first seconds.** An arm on ceiling rails crosses the gantry from end to end with a curtain of coolant under it and one dry gap, marked blue. Walk through the gap as it passes.
- **Shock plates.** Two gratings go live in turn from the start, four from half health.
- **Its vent and its topple.** The boom comes to it, so the curtain crosses it while it is open and the gap is on your side; half pace in a topple.
- **Against it.** The curtain soaks it. Soaked and on a live plate, it short-circuits, which already fills 40% of its break gauge.
- Left out: belts (Specimen Zero has them) and wall lasers (Patient Nine).
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row B6"). Plan: docs/PLAN-playtest-6.md, item B6. Skills: enemy-kind, dungeon. Use Opus.
Both fail the boss arena standard (GDD 18): the rooms have no hazard of their own and nothing happens in their openings. Write half a page for each first and show the owner; build what they pick.
Custodian (reactor gantry): e.g. coolant bursts along the pipes, a cleaning arm or belt that crosses the floor on a clock, plates he powers that you can turn on him. Thornwarden (the Hollow): e.g. root walls that grow and wither, thorn lines creeping over the floor, bulbs you burst beside him. Use what each dungeon already teaches.
Check: the arena check, --region aetherworks --at custodian, --region gloamfen --at thornwarden, Normal and Hard. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### B7 The other weak arenas
**Done (step 679); not played yet.** What each room does: GDD 18 "The last five rooms".
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row B7"). Plan: docs/PLAN-playtest-6.md, item B7. Skills: enemy-kind, dungeon. Use Opus.
Sluiceguard, Bellwether, Wickgulper, Lunarch and Zenith Sovereign are weak against the boss arena standard (GDD 18). One change each, the smallest that passes, shipped one at a time:
Sluiceguard: his three edge geysers reach the middle on a clock; keep it gentle, he is the first boss anyone meets. Bellwether: soured ground from phase 1, moving. Wickgulper: cave hazards from phase 1 and beside its openings. Lunarch: tides or moon wells on their own clock through its openings. Sovereign: her Sun, Moon and Star rings touch the floor as they pass, also while she is locked.
List what you will do in five lines and get the owner's yes first. Check each with the arena check and its own bot run, Normal and Hard; the fight's length within 10%. Empty the known-failures list in the test. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### T Trials of the Grid and the Swarm
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row T"). Plan: docs/PLAN-playtest-6.md, item T. Skills: dungeon, jump-course. After row B1 (both edit crucible.gd).
Note: "Trial of the grid in the crucible needs to be overhauled its pretty lame, same with trial of the swarm".
Now (Crucible._build_secret_content, _swarm_*): the Grid is four corner plates under two low sweepers; the Swarm is four tanks to smash before they hatch.
Propose first, half a page each with a small sketch, and wait for the owner's pick. Starting ideas: Grid, a floor of tiles that light in patterns while lasers sweep in time; you stand on the lit ones over three quickening rounds, and a finish that shorts the grid out. Swarm, a hatchery that boils over: tanks pulse in chains, bursting one the right way pops its neighbours, waves pour in, a brood-mother comes last if you are fast. Both: a visible start you choose, three rounds, rising sound and light, a reward by result, a quick retry, losing costs nothing but time.
Then build them, scaled by mode. Keep the saved keys (grid_plates) and secret doors working on old saves. The rooms are roofed and small: check their size first and enlarge the map if needed (tools/crucible_map.py).
Check: unit tests, test_crucible, --region aetherworks --at dungeon. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### R Flare run
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row R"). Plan: docs/PLAN-playtest-6.md, item R. Skills: dungeon, jump-course.
Note: "Flare run is also lame as a dungeon event could be cooler". Now (DawnSanctum, secret X): three staggered flares in one room with a chest at the far side.
Propose half a page first and wait for the owner's yes. Starting idea: a real run. Step on the sun-plate and the dawn comes up behind you: a wall of light sweeps the hall while flares burst in a rhythm you can learn, shade pillars crumble after you use them, and mirrors you pass can be turned to hold the light back a moment. Shade is safe, light burns. Graded by time with a better chest for a clean run; you can always retry, and failing costs little.
Reuse SunHazard and what the sanctum teaches. The room may grow on the text map; it stays a secret. Check: unit tests, --region skyreach --at sun. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### J Climbing towers
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row J"). Plan: docs/PLAN-playtest-6.md, item J. Skill: jump-course.
Note: "I like the little jumping towers that you jump up for a chest at the top while the platforms crumble they should be able to get bigger and more difficult too".
Now: scripts/world/wayside_ruin.gd, one size (4 pillars and a crown, WAYSIDE_RUIN_* in Tuning). Keep that one exactly.
Add two sizes: a middle one (about 7 steps, some shorter-lived, one moving or sinking) and a rare tall one that winds round the tower (about 11 steps with a resting ledge halfway). Later regions and harder modes roll bigger ones more often; pay grows with the climb; the tall one has a real chest. A fall on a tall one returns you to the last ledge, not the ground. Every jump passes the sizing rules in the skill, and the camera must show the next step on the far side of the tower. Placement: a bigger footprint must still fit each field's survey; fall back to a smaller size.
Tests: every step reachable by the jump rules for all sizes and hands; placement in all four fields. Check: unit tests and one field run. Render each size. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### C The Orrery Citadel opens
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row C"). Plan: docs/PLAN-playtest-6.md, item C. Skills: ui-feature, field-area. Use Opus for the film.
Note: "We need a cinematic cutscene to play when the orrery citadel is unlocked and its location marked on the map and it needs a grand entrance as currently theres no way to know".
Now: the third Royal seal (quests_done SEAL_DAWN, SEAL_MOONWELL, SEAL_STARFALL, any order) quietly unlocks door "O" on the hub's north rim (SkyreachField._refresh_doors).
1) Film, once per save, when you come back to the Skyreach field holding all three seals: the three seals fly to the orrery, its rings wake and align, the great door opens, the name lands. About 10 s, skippable, the game paused behind it (scripts/cinematics/gloamfen_glimpse.gd is the model for length, skipping, warm-up frames and when not to play).
2) Entrance: the shut door shows three empty seal sockets that fill as you win them, so the goal is visible from the start; open, it has light, moving rings and a stair fit for a final dungeon.
3) Map: after the film the citadel is pinned on the map and the minimap's edge (the dungeon emblem of row M), and the goal line says to go there. The film is what reveals it.
Old saves that already hold the seals get the pin and one film on their next visit; never in bots, tests or Challenge Runs. Show the owner a storyboard of 4-5 stills before polishing. Check: unit tests (all six seal orders, once only, old saves), --region skyreach --at citadel. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### A Ascendancy trees
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row A"). Plan: docs/PLAN-playtest-6.md, item A, decision 9. Skills: ui-feature, menu-fit. Use Opus.
Note: "The ascendancy trees are a list and need to look epic and amazing and way cooler than any other trees".
Now: scripts/ui/ascendancy_page.gd makes rows. The data is already a tree (scripts/progression/ascendancy.gd: three arms of three and a capstone, each node with a `pos`; forms pyrefang, magmaul, flarelock, ashveil), and TreeMap (scripts/ui/tree_map.gd) already draws the passive trees.
First: three pictures of one form's page at 1600x900 in clearly different directions, for the owner to pick. E.g. the form itself huge behind the tree with the arms as its own fire; a constellation in the shape of the beast; a molten sigil that lights arm by arm. No code beyond what the pictures need.
Then build the pick for every form, each with its own colours, shapes and motion: lit links that flow, a great capstone, a moment with sound when a point is spent and a bigger one for the capstone, and owned arms that change the whole picture. Prefer extending TreeMap over a second tree widget. Controller and mouse, node states by shape as well as colour, text size options, a list view kept for reading, respec as today. Costs and effects don't change.
Tests: every node reachable with a pad, buying and blockers as before, it fits. Check: unit tests and menu-fit. Renders for each form, empty and full. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

### G Lantern Deep gear
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row G"). Plan: docs/PLAN-playtest-6.md, item G, decision 10. Skills: item-economy, weapon-family. GDD 06, 07, 20. Use Opus.
Note: "I'd like to see some gear with some perks helpful to the lantern deep that ONLY drops from there like a couple boards and cores. Also weapons that can ONLY drop from there that are variants of what we have already but can drop with perks to assist in the lantern deep."
Look first at how the armor families and perks are stored (scripts/loot/armor_pool.gd, loot_factory.gd, the armor perk and weapon perk tables in Tuning) and how the last boards and cores were added (docs/PLAN-armor-builds.md, steps 507-519). Then send the owner one table to approve before building: 2 boards, 2 cores, 3 weapon variants of existing families, each with its perk in numbers.
Starting ideas: board, a small light round you after a kill; board, Hush stacks give damage instead of only pain; core, the Glimmerwick's light reaches further for you; core, taking Hush damage charges a ward. Weapons: finishers leave a glowing patch that holds off the Hush; charged blows light enemies up so they take more in the dark; shots carry light. Perks speak the BuildEvents language, are strong in the Deep and modest elsewhere, and nothing makes the Hush pointless: cap total Hush relief and test it.
Drops: only in the Deep (caves, stops, colossus, Lode Warden, endless depths), better odds deeper, and a kindness rule after dry trips. They must not leak into shops, forge rerolls, Faults, chests elsewhere or the wager. Compendium pages say where they drop. Weapon variants get a Deep look on the existing models (skill weapon-family).
Tests: drop sources, no leaks, old saves load, perks' numbers, the relief cap. Check: unit tests and the Deep's run. Mark the row. Finish with verify-and-ship; hand off if you stop.
```

## Batch 5

### V Balance check, build and patch notes
**Done (step 687), without the build.** Numbers: GDD 09 "Balance check after playtest 6". The Zenith Sovereign's floor beam keeps its full damage, the owner's choice: "leave it as B because I want it to be hard".
```
Use lean-session and session-sync. Claim the next free step and name the row ("playtest 6 row V"). Plan: docs/PLAN-playtest-6.md, item V. Skills: balance-pass, playtest-round (section 3), setup (the Windows build), docs-sync.
Everything else in the index should be done or dropped; list what isn't. Measure Normal again against item D's goals, with the rebuilt bosses in (they were changed after D was tuned), and Hard for a sanity check. Propose small corrections as numbers; the owner decides on anything over 10%.
Then python3 tools/sh/wide.py, the version in project.godot, tools/sh/export.sh, PATCH-NOTES-playtest-6.md from what merged with the real numbers, and docs-sync. Merge the build's own commits to main this time: the 0.631 build's fix stayed on its branch.
```
