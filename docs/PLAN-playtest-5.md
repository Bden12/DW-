# Playtest 5 fix plan (owner's notes, first launch through the Drowned Spire; 2026-12-24)

**Status: done (steps 497-501; build 0.504, step 504).** Played on the 0.490 Windows build. Written against `origin/main` at `fff08111` (Step 496 is the
latest). The model is playtests 1-4 (`docs/PLAN-playtest-4.md`). Causes below were read from the code, not reproduced
in play, unless a line says "measured".

## How to run this

Eight notes, grouped into **five sessions by the files they touch**, so all five can start together. Then one last
session makes the build. Each prompt is self-contained: copy the whole fenced block into a fresh session.

| Batch | Session | Step | Owns these files | Size |
|---|---|---|---|---|
| 1, together | L Loading screen | 497 | `title_screen.gd`, `sfx_synth.gd`, `project.godot`, `test_arena.gd` (`_ready` only) | medium |
| 1, together | T Tutorial: Pell's walk, the rabbit's bite | 498 | `scripts/opening/`, `npc.gd`, `person_model.gd`, `enemy_moves.gd` | small |
| 1, together | S Signs: Forge, Drowned Spire | 499 | `vendor.gd`, `holo_sign.gd`, `dungeon_door.gd`, `interactable.gd` | small |
| 1, together | G Siege: stalled walkers, "go attack it" | 500 | `enemy.gd`, `siege_lane.gd`, `gate_siege.gd`, `hud.gd`, `test_arena.gd` (the `heart_risen` block only) | medium |
| 1, together | X Tech by swing speed | 501 | `tech_progress.gd`, `tuning.gd`, `player_controller.gd` (the `add_hit` call), GDD 04 | small |
| 2, after all five | R New build and patch notes | 504 | `project.godot` version, `PATCH-NOTES-playtest-5.md`, overview docs | small |

`test_arena.gd` is the only shared file: L and G edit places about 800 lines apart. Merge `main` before shipping.

**Loading screen:** the session "Windows build progress" has offered to build the same thing. Run it there or as L,
never both.

## Your decisions (defaults used in the prompts)
1. **Rabbit (T).** Only the tutorial's rabbits get the easier, clearer bite. The Gristlehops in Saltmere keep theirs.
2. **Tech (X).** Every weapon earns tech at about the Longblade's pace per second of swinging. Twinblades then gain
   about half as much per hit, and slow weapons gain more, up to x1.5 because they often hit several enemies at once. Tech already earned stays.
3. **Siege goal (G).** "Attack the Rotbloom" stays on screen for the whole last stage, with a marker pointing to it.

## Note → prompt index
| Note | Prompt | Status |
|---|---|---|
| "Pells walking animation is a little awkward and needs that smoothing we applied to our main character" | T | done, step 498 |
| "The rabbit attack is a bit hard to parry … it winds up and then the hit lands immediately" | T | done, step 498 |
| "Launching the game … says not responding for a long time. You suggested a loading screen too" | L | done, step 497: loading screen; longest frozen frame at launch: headless 7.7 s → 0.7 s; software Vulkan about 12 s → 3.5-5.0 s (the first draw of the valley). Total launch time is no shorter. Owner to judge on Windows |
| "The forge sign is blocked by its chimney a bit" | S | done, step 499 |
| "First siege event enemies from the far west kind of sometimes stop going towards the tower" | G | done, step 500: wards no longer pull walkers off their lanes; one left alone for 2 s returns; stuck ones step round. A few more leaks (GDD 19) |
| "After you clear and need to attack the rotbloom in the siege event it should tell you like go attack it" | G | done, step 500: banner, a line that stays, an edge marker with distance and a map pin, in each region's words |
| "Drowned spire text is half cut off by the portal to the dungeon and needs to appear in front of it" | S | done, step 499 |
| "I beat the spire leviathan with the twinblades at 311 tech. Im not sure if they gain tech faster" | X | done (step 501) |

## Batch 1

### L Loading screen
```
Use lean-session and session-sync. Your step number is 497; don't take another. Skill: ui-feature. Plan: docs/PLAN-playtest-5.md, item L.
First check that the "Windows build progress" session has not already claimed or merged a loading screen (tools/sh/branches.sh); if it has, stop and say so.
Playtest note: "Launching the game has a bit of a long windup as you launch it and the game says not responding for a long time. You suggested a loading screen too."
Cause: TitleScreen._ready (scripts/ui/title_screen.gd) does everything in one frame: SfxSynth.prewarm(), the look, the whole Saltmere field, then the UI. Windows calls a window that stops answering "Not responding". Step 496 already cut prewarm (measured in this container: 21.6 s in the 0.490 build, 2.1 s now; building the field is about 3 s more).
Build: a light loading screen that draws in the first frames (game name, a progress bar with a text label, UiStyle look), then the work spread over frames behind it: sounds a few ms per frame, then the field in the smallest pieces it safely allows. Yield between pieces so the window keeps answering. If the field can't be split, measure what single stall is left and report it. Reach the title as before (attract, music, skip_attract). Then look at Continue / New Game into TestArena._ready (edit only _ready in test_arena.gd): if that freezes for more than about a second, cover it with the same screen.
Keep direct loads working: tests, bots and tools load scenes/test_arena.tscn and TitleScreen with live = false and expect them ready at once.
Done: print the startup time and the longest single frame before and after; one render of the loading screen; a unit test that every sound is loaded when the title is ready. Tests to watch: tests/unit/test_title.gd and the title bot. Check: unit tests plus the run python3 tools/sh/scope.py names. The owner must judge the real Windows launch. Mark row L in the plan. Finish with verify-and-ship; hand off if you stop.
```

### T Tutorial: Pell's walk and the rabbit's bite
```
Use lean-session and session-sync. Your step number is 498; don't take another. Skill: creature-animation. Plan: docs/PLAN-playtest-5.md, item T. Stay out of scripts/enemies/enemy.gd (another session owns it).
1) Note: "Pells walking animation is a little awkward and needs that smoothing we applied to our main character."
Cause: Pell (scripts/opening/pell.gd) moves global_position in _physics_process at 60 Hz, but the model hangs straight on the node (Npc._add_person, scripts/world/npc.gd), so on a faster screen it steps along, and PersonModel._measure (scripts/visuals/person_model.gd) reads a speed that jumps between zero and too fast. The player's model hangs under DrawnFrame (scripts/visuals/drawn_frame.gd). Do the same for Pell: model, lantern light and anything else they carry; snap after a placing. Also ease their start, stop and turns (they now go from 0 to 2.7 m/s at once), and check their feet stay planted. Other NPCs stand still: don't change them unless they need it.
2) Note: "The rabbit attack is a bit hard to parry ... I feel like it winds up and then the hit lands immediately."
Cause: TaughtHop (scripts/opening/taught_hop.gd) crouches (gh_coil) for 0.7 s, and that pose is held still after 0.3 s, so nothing says when. Then gh_bite plays over 0.45 s with contact at 25% (EnemyMoves.CONTACT), so the hit lands about 0.11 s after the first visible movement, faster than anyone can react. The parry window is 0.28 s (Tuning.PARRY_WINDOW; leave it). Give the tutorial rabbit its own bite (a new key in scripts/visuals/enemy_moves.gd, set in TaughtHop's profile): crouch, then a clear rise and draw back as the "now" cue, then the lunge, with contact about 0.4 s after the cue starts. Add a small sound on the cue if an existing one fits. Saltmere's Gristlehops keep theirs.
Also: in the "parry" lesson Lessons._loosen (scripts/opening/lessons.gd) still lets a rabbit pounce with its red circle, which a guard can't stop. Turn pounces off while "parry" is the lesson, and make sure the lesson can still end.
Done: a filmstrip of the new bite, a look at Pell walking, and unit tests: Pell's drawn position moves evenly between physics steps; the taught bite's contact comes at least 0.35 s after its cue; no pounce in the parry lesson. Tests to watch: test_firstlight_dell, test_lessons. Check: unit tests plus the run python3 tools/sh/scope.py names. Mark both T rows in the plan. Finish with verify-and-ship; hand off if you stop.
```

### S Signs: the Forge and the Drowned Spire
```
Use lean-session and session-sync. Your step number is 499; don't take another. Skill: verify-and-ship. Plan: docs/PLAN-playtest-5.md, item S.
1) Note: "The forge sign is blocked by its chimney a bit."
Vendor (scripts/world/vendor.gd) puts every stall's sign at (0, 3.25, -1.15); the forge's chimney (tools/blender/build_props.py, stall_forge) stands at x -0.55, z -1.0 and reaches 4.7 m, right in front of it. The forge stall is turned -90 degrees while its sign faces the camera, so work out which side is clear as the player sees it. Move the forge's sign clear of the chimney and its smoke (a per-vendor offset; the Curio stall already has its own height). No model rebuild. Check that the other stalls' signs aren't blocked by their own props.
2) Note: "Drowned spire text is half cut off by the portal to the dungeon and needs to appear in front of it."
Cause: DungeonDoor._build (scripts/world/dungeon_door.gd) puts the title at z = -depth, 5 cm behind the void. The Spire gate alone sets title_height = 3.2 (scripts/world/saltmere_flats.gd), so its title hangs inside the 12.7 m opening and the turned-to-camera text cuts into the void. While the siege has the gate shut, the rot (z = -depth + 0.5, bulging further) covers it too. Bring the title in front of both whenever it hangs inside the opening; doors with their title over the frame stay as they are.
Done: before and after renders of the forge from the walkway, and of the Spire gate both open and shut, from the game camera; a unit test that a title inside the opening stands in front of the void and the rot. Check: unit tests plus the run python3 tools/sh/scope.py names. Mark both S rows in the plan. Finish with verify-and-ship; hand off if you stop.
```

### G Siege: walkers that stop, and telling you to attack the Rotbloom
```
Use lean-session and session-sync. Your step number is 500; don't take another. Skills: enemy-kind, ui-feature. Plan: docs/PLAN-playtest-5.md, item G. GDD 19 is the siege.
1) Note: "First siege event enemies from the far west kind of sometimes stop going towards the tower."
The west lane is lane 1 of Saltmere's siege. Reproduce first: tools/siege_run.gd with --region saltmere --at siege --trace; log any walker that gets no closer to the Wardheart for 4 s, with its lane, position, state and _lane_engaged. Not reproduced yet; suspects, all in Enemy._lane_step (scripts/enemies/enemy.gd ~1202):
 - any loss of HP, from a ward too, sets _lane_engaged. If you are within LANE_DROP (11 m) the walker leaves its lane for you, and ward hits keep resetting the 4 s calm timer;
 - once engaged it uses its field behaviour, which circles you or waits for an attack slot, so it seems to stand about;
 - a walker pushed against a wall, prop or ward has nothing to unstick it (roaming and going home have _roam_stuck and _home_stuck; lanes have none).
Fix what the trace shows. Intended rule: a walker fights only if you block it or hit it yourself, ward hits never pull it off its lane, and one making no progress for about 2 s takes up its lane again. Keep step 437's rule (SiegeLane.rejoin_index never points backwards), LaneFence holds and Leechlings latching onto wards.
2) Note: "After you clear and need to attack the rotbloom in the siege event it should tell you like go attack it."
Today the last stage shows a 3 s banner with the name, a 9 s message, and small text "PHASE 1 · BREAK THE n SPORE SACS · FILL ITS BREAK GAUGE" (GateSiege.next_wave_text; test_arena.gd's heart_risen block ~886). Make the first thing you read an order: a banner "ATTACK THE ROTBLOOM", then a line that stays for the whole stage ("Attack the Rotbloom: break its spore sacs, then strike its heart"), and a marker to it with distance while it is off screen or far, plus its map icon. Red with an icon, not colour alone. The same for the Blightheart (region 2) and the Door Core (region 3), in their own words.
Done: the trace before and after (stalled walkers on every lane, not just the west), unit tests for the ward-hit rule and for getting unstuck, a render of the last stage's HUD. Tests to watch: test_siege, test_siege_heart, test_siege_pacing, test_blight_siege, test_lockdown_siege. This may make the siege harder, as more walkers arrive: report leaks before and after and don't retune. Check: unit tests plus the run python3 tools/sh/scope.py names. Mark both G rows in the plan. Finish with verify-and-ship; hand off if you stop.
```

### X Tech by swing speed
```
Use lean-session and session-sync. Your step number is 501; don't take another. Skill: balance-pass (for reading; no long runs needed). Plan: docs/PLAN-playtest-5.md, item X.
Note: "I beat the spire leviathan with the twinblades at 311 tech. Im not sure if they gain tech faster due to having a fast attack speed."
They do: tech is a flat amount per hit (Tuning.TECH_PER_HIT, TechProgress.add_hit) with nothing for weapon speed. Over a full combo with the finisher's x1.6 pause and the weight speed bonus, on one target: Twinblades 5.6 hits/s, Longblade 3.0, Warhammer 1.4. So Twinblades gain about 1.8x a Longblade per second. The accepted pace is about 160 after region 1 on Normal, measured with a Longblade.
Owner's default: a weapon's tech per hit is scaled so one second of swinging earns about the same for every family. Factor = the family's average time per combo hit / the Longblade's, from WeaponDef.swing_time, combo and Tuning.archetype_spd. Longblade = 1.0 exactly; clamp to about 0.5..1.5 (the cap is there because heavy weapons often hit several enemies per swing). Use the family's base speed only, so attack speed from gear and chips still pays. Look at weapons that land several hits per shot (Scattergun, Burner): count hits per second, not shots. Cast is untouched. Bell Shards (UnderTrip, 200 blows' worth) must stay worth the same for every weapon: leave them at 1.0.
Don't change TECH_PER_HIT, the curve or the grade requirements. Saves keep the tech they have.
Done: a table of all families (hits/s, factor, tech after the hits a Longblade takes to reach 160, before and after), unit tests (Longblade 1.0, Twinblades within 10% of the Longblade per second, clamp, Bell Shards), GDD 04 "Gaining tech" and the Compendium's tech formula (compendium_pages.gd ~485, compendium_text.gd ~241) updated. Tests to watch: test_progression (test_tech_pace_is_the_accepted_one must pass unchanged). Check: unit tests; a bot run only if python3 tools/sh/scope.py names one. Mark row X in the plan. Finish with verify-and-ship; hand off if you stop.
```

## Batch 2, once all five are on `main`

### R New build and patch notes
```
Use lean-session and session-sync. Your step number is 504; don't take another. Skills: playtest-round (section 3), setup (the Windows build), docs-sync. Plan: docs/PLAN-playtest-5.md, item R.
Check the plan's index: rows L, T, S, G and X must all name a step on main; if not, stop and say which are open.
Write PATCH-NOTES-playtest-5.md from what merged, with the real numbers. Set config/version in project.godot to match the latest step (0.490 now), run tools/sh/export.sh, and send me the zip only if it ends with "ready:". Set this plan's status to done and run docs-sync.
What the owner should check in it: how long launch takes and whether Windows still says "Not responding", Pell's walk, parrying the rabbit, the two signs, the west lane, the last siege stage, and tech after the Leviathan.
```
