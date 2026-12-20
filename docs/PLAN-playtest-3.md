# Playtest 3 fix plan (owner's notes after regions 2 and 3; 2026-12-20)

**Status: done (steps 279-294).** Every note is fixed except one: the engine line "Lambda capture at index 0 was freed" during region 3 fights is not found yet (step 294 report); patch notes in `PATCH-NOTES-playtest-3.md`.

Written against `origin/main` at `b028b3f` (Step 278 is the latest). New steps start at **279**: each session
claims its own number through `session-sync`. Each prompt below is self-contained for a fresh session: copy the
whole fenced block. The model is playtest 1/2 (`docs/PLAN-playtest-1.md`, `docs/PLAN-playtest-2.md`).

## How to run this

| Batch | Items | Hot files | Parallel? |
|---|---|---|---|
| A Bugs and quick fixes | B1 region 3 crash, B2 Drumroll, B3 region 2 collision, B4 siege Sentries, B5 laser telegraph (Step 288) | `build_events.gd`/typed vars, `player_controller.gd`, `gloamfen_*.gd`, `aetherworks_field.gd`/`gate_siege.gd`, `laser_hazard.gd` | yes, all five apart |
| B Region 2 bosses | E1 Thornwarden elites (builds the shared `BossAdds` helper), then E2 Matriarch frogs + poison blob | `thornwarden.gd`, `gloam_matriarch.gd`, `blightroot_hollow.gd`, `tuning.gd` | **E1 first**, E2 after E1 merges |
| C Region 3 bosses | E3 Patient Nine, E4 Custodian, E5 Specimen Zero | `patient_nine.gd`, `custodian.gd`, `specimen_zero.gd`, `crucible.gd`, `tuning.gd` | after E1 merges (uses `BossAdds`); E5 after B5 (lasers); E3/E4/E5 one at a time (all edit `crucible.gd`) |
| D Builds | R1 reaction bursts | `reactions.gd`, `element_burst.gd`, `tuning.gd` | yes, with A |
| M Menus | M1 passive tree node cost | `tree_map.gd`, `element_trees_page.gd`, `ascendancy_page.gd` | yes, with A |

**Hot files** (one running session per file): `tuning.gd` (E1–E5, R1: small edits, merge `main` before you ship),
`crucible.gd` (E3, E4, E5), `laser_hazard.gd` (B5, E5), `player_controller.gd` (B2 only here).

Suggested order: start A (all five) + R1 + M1 + E1 together; then E2 and E3; then E4; then E5 last.

## Your decisions (defaults used in the prompts)
1. **Bosses summoning elites vs GDD 18 "no padding adds".** Your notes ask for it, so the default amends the rule:
   adds are allowed when they *gate* something (a shield, a heal, a stun window) or carry a mechanic (frogs that
   slow). E1 writes the amendment into GDD 18 alongside the `BossAdds` helper.
2. **Thornwarden elite count:** Normal 2, Hard 3, Very Hard 4, Nightmare 5 (`Tuning.THORNWARDEN_ELITES`, one per
   `Enums.Mode`). They come at the fight's start, region 2 regular kinds rolled as Elites (`EliteTraits`).
3. **Matriarch frogs:** a "brood call" every ~18 s, 3 small frogs (+1 per mode, at most 6 alive), low damage,
   each hit applies Slow 2 s. **Poison blob:** a lobbed glob every ~6 s between her leaps, red landing circle,
   leaves a small poison puddle 4 s.
4. **Patient Nine:** HP x5 as you asked, plus two new attacks and a phase change at 50%. Re-check hits to kill
   (was 47) against GDD 09; the session reports the number, not just "harder".
5. **Specimen Zero** (your design, kept as written):
   - HP x2.5 and defense up (`Tuning.SZ_*`), tuned so the fight runs ~3–4 min on Normal (Matriarch: 70–90 s).
   - **75%:** invulnerable shield, heals 1% max HP/s (capped back to 90%), summons 3 elites (+1 per mode). Heal and
     shield end when all of them are dead.
   - **25%:** invulnerable again and **stunned** (no attacks of its own), summons 6 elites (+2 per mode), lasers come
     faster and in new patterns (cross, rotating pair, closing box); no heal. When all 6 die it stays stunned a few
     seconds (a free damage window), then fights on in its last phase.
   - Shield/heal/stun have their own cues (blue shield shell, green heal motes, a HUD line "Destroy the elites: 3/3").
6. **Custodian:** "all bosses in dungeon 3 need more going on" → it gets one new attack per phase and a mid-fight
   elite gate like Zero's 75% (3 elites, no heal). The session proposes the attacks in two lines before building.
7. **Reaction bursts (R1):** every reaction also bursts on nearby enemies: radius 4 m, 50% of the reaction's damage,
   plus its control part where it has one (bosses take damage only). Bursts never trigger reactions (no chains).
8. **Sentries in sieges:** removed from both sieges' waves and replaced with walkers that fit the lane (Splicerling/
   Voltoad in region 3). Sentries stay in the field and dungeon. Spawn points are checked on the navmesh so nothing
   stands on a wall.
9. **Laser telegraph:** the dashed red line is the *warning*; the fix makes it read as "about to fire": it fills solid
   from the emitter during the tell, pulses faster at the end, and a charge hum plays (`Sfx.play` at the tell).
   If the playtest meant the dashed line of an *active* sweeper hurts nothing while the beam does, the session
   makes the live beam visually distinct (bright core + glow) and keeps dashes for warnings only.
10. **Region 3 crash:** step 277 (merged 19 Dec) fixed one "previously freed instance" crash in region 3. If your
   playtest ran on a build older than that, it may already be fixed; B1 still hunts for the same pattern elsewhere.

## Note → prompt index
| Note | Prompt | Status |
|---|---|---|
| "Collision in region 2 needs a bit of work" | B3 | Step 282 (stilt-hut colliders widened; `tools/collision_sweep.gd`; owner to point at any other spot) |
| "Thornwarden needs to summon 2 elites … +1 with every difficulty increase" | E1 | Step 284: roar + BossAdds helper, THORNWARDEN_ELITES [2,3,4,5] |
| "I don't think the drumroll relic is working" / "not sure if any of the relic effects are working" | B2 (widened to every relic effect) | Step 279: Drumroll fixed (axes-only + echo cue); every slot-1 effect now has a test and fires |
| "combined status effects should really cause some bigger AOE effects" | R1 | Step 285 |
| "2nd dungeon's boss … frog summon … ads attack for a little damage and slow you … shoot a poison blob" | E2 | Step 289: Brood call (Brood Frogs, `MATRIARCH_BROOD` [3,4,5,6], Slow 2 s) + poison blob every 6 s |
| "passive tree … how much it costs to purchase a node? Needs to be more visible" | M1 | Step 280 |
| "Game crashed while running through region 3 … invalid previously freed instance" | B1 | Step 281 (and 277) |
| "Sentries shouldn't be in siege as they don't move" | B4 | Step 279 |
| "3rd map siege: sentries spawned on top of a wall hanging off" | B4 | Step 279 |
| "Dungeon 3 lasers … the dotted line isn't dangerous? weird telegraph" | B5 | Step 288 |
| "Patient 9 basically was a pushover … 5x as much hp and more attacks" | E3 | Step 290 |
| "all of the bosses in the 3rd dungeon need a lot more going on" | E3, E4, E5 | Steps 290, 291, 292 |
| "final boss 75% … 3 elites, invulnerable, heals … 25% … 6 elites, more lasers, stunned … tankier" | E5 | Step 292: HP x2.5, def x1.25, 75% heal gate (3/4/5/6 Elites), 25% stun gate (6/8/10/12) with cross/pair/box lasers |

## Prompts

### B1 Region 3 crash (batch A)
```
Use lean-session and session-sync. Branch: your claude/ branch; claim the next free step.
Playtest note: "Game crashed while running through region 3? I think it says trying to assign invalid previously freed instance. Region 3 keeps crashing while playing."
Step 277 (commit 4f89bff) already fixed one cause: BuildEvents read a freed attacker after a burn tick/hazard. Start from that commit's diff, then grep for the same pattern elsewhere: typed variables (Combatant, Enemy, Node3D) assigned from something that can be freed — attackers, targets, latch/tether holders, sentry lines, prototype modules, robot wrecks, lab alarm, crucible events (scripts/enemies/{tether,latch,sentry_line,robot_wreck,prototype_module}.gd, scripts/world/{lab_alarm,crucible_events}.gd). Guard with is_instance_valid before the typed assignment. Add a unit test per real site found (free the node, then trigger the path). Check: unit tests plus python3 tools/sh/scope.py's run (expect --region aetherworks --at dungeon, and --at field). Report which sites you fixed and whether any could not be reproduced. Finish with verify-and-ship; hand off if you stop.
```

### B2 Drumroll relic (batch A)
```
Use lean-session and session-sync. Claim the next free step. Skill: item-economy for relic rules.
Playtest note: "I don't think the drumroll relic is working."
Drumroll (slice_content.gd ~461): Blunt slot-1 relic, ECHO_FINISHER, "Combo finishers hit again at 40% damage". Code: PlayerController.swing (~1100-1140) calls _echo(mult * relic.power) on a finisher; _echo (~1374) waits 0.15 s and re-runs _melee_hits.
First write a unit test that equips a Blunt weapon + Drumroll, runs a full combo on a dummy and counts hits/damage — find out whether it is broken or just invisible. Suspects: relic.active_for(weapon) (slot 1 only works for weapon_type BLUNT: is the hammer family the player used BLUNT or CRUSH?), the LOCK_COMBO_CAP path setting finisher=false, _swing_serial, the echo hit having no sound/number of its own. Fix the real cause; if it works but can't be seen, give the echo its own cue (a second arc in a distinct shape, a hit sound via Sfx.play at the echo's contact, a damage number tagged "echo"). Make the relic tooltip say which weapon types it works with if that was the confusion. Check: unit tests (--smoke only if you touched the menus). verify-and-ship.
```

### B3 Region 2 collision (batch A)
```
Use lean-session and session-sync. Claim the next free step. Skills: field-area, dungeon.
Playtest note: "Collision in region 2 needs a bit of work." (Playtest 2's B3, step 192, fixed an earlier set; this is what's left.)
The note does not say where. First run a collision sweep of Gloamfen (scripts/world/gloamfen_field.gd and blightroot_hollow.gd): for each prop/rock/tree/root/lilypad with a mesh, compare its visible footprint with its collider (write a small tools/ script that lists props whose mesh AABB differs from the collision shape by more than ~0.4 m, or that have no collider at all; also walkable-looking ledges the player falls through, and invisible blockers in open ground). Ask the user one question listing the 3-5 worst spots you found, with a screenshot crop of each (tools/sh/render.sh, peek.py), then fix those and any obvious ones. Keep the walls over water carrying Projectile.SHOTS_PASS. Check: hitbox/collision script output, unit tests, --region gloamfen. verify-and-ship.
```

### B4 Sentries in sieges (batch A)
```
Use lean-session and session-sync. Claim the next free step. Skills: field-area, enemy-kind.
Playtest notes: "Sentries shouldn't be in siege as they don't move." and "On the 3rd map the siege event the sentries also spawned on top of a wall hanging off."
Sentries are rooted (EnemyProfiles "Sentry", pattern "post"); a siege needs walkers that come down the lanes. In scripts/world/aetherworks_field.gd SIEGE_WAVES has Sentry entries in waves 2-5: replace them with Splicerling/Voltoad (keep each wave's threat about equal; Bulwark stays the elite). Check the region 2 siege (gloamfen field, gate_siege.gd/siege_lane.gd) for any other non-moving kind too. Then the wall bug: find where siege spawns pick their points (siege_lane.gd / gate_siege.gd / pods) and snap every spawn to the navmesh (NavigationServer3D.map_get_closest_point) with a check that the point is on the floor, not on a wall top; add a unit test that every lane's spawn points are on the navmesh. If tests pin the wave contents, update them. Check: unit tests, --region aetherworks (siege), --region gloamfen if you touched region 2. verify-and-ship.
```

### B5 Laser telegraph (batch A)
```
Use lean-session and session-sync. Claim the next free step. Skills: dungeon (GDD 14 hazards warn before they hurt), ui-feature (colour never the only signal).
Playtest note: "Dungeon 3 lasers are a bit weird because the dotted line isn't dangerous? it is a weird telegraph?"
scripts/world/laser_hazard.gd: every kind shows a red dashed floor line 0.7 s before the beam (shader "dash", ghost lines ~560-610). Make the warning read as "about to fire": during the tell the dashes fill in solid from the emitter end toward the far end, pulse faster in the last 0.25 s, and a rising charge hum plays at the tell's start (Sfx.play from that moment; skill sfx for a new layered recipe with 5 variants). The live beam must look unmistakably different from the warning (bright core, glow — aether glow is allowed in region 3's lab). Check every laser kind (gate, scan bar, low sweeper, twin bars, rearmed corridor lasers, Specimen Zero's sweep if it uses this class). Render one before/after crop (tools/sh/render.sh, Vulkan) and peek.py. Check: unit tests, --region aetherworks --at dungeon. verify-and-ship.
```

### E1 Thornwarden summons elites + the BossAdds helper (batch B, run first)
```
Use lean-session and session-sync. Claim the next free step. Skills: enemy-kind, difficulty-mode.
Playtest note: "Thornwarden needs to summon 2 elites with it and scale that +1 with every difficulty increase."
Owner decision: bosses may summon adds when the adds gate something or carry a mechanic. Amend GDD 18's "No padding adds" rule (docs/gdd/18*.md ~line 52) to say so, then build a small shared helper scripts/enemies/boss_adds.gd (BossAdds): spawn N enemies of given kinds as Elites/Super Elites (EliteTraits) round a boss on the floor (navmesh-snapped, entering via SpawnStyle, never a teleport), track how many are alive, emit all_dead; used later by E2, E3, E4, E5 — keep it general.
Thornwarden (scripts/enemies/thornwarden.gd; its room in blightroot_hollow.gd ~251 "alone"): at the fight's start it roars (a tell) and calls Tuning.THORNWARDEN_ELITES[mode] elites = [2, 3, 4, 5] (one per Enums.Mode; array length must match), region 2 regular kinds. Update the room comment and tests/unit/test_thornwarden.gd (any test that expects it alone). Check: unit tests, --region gloamfen --at dungeon. verify-and-ship.
```

### E2 Gloam Matriarch: frog brood and poison blob (batch B, after E1)
```
Use lean-session and session-sync. Claim the next free step. Skills: enemy-kind, creature-animation, sfx. GDD 18 (as amended by E1).
Playtest note: "2nd dungeon's boss doesn't have enough actual good attacks. It should have a frog summon technique that brings out ads that will attack for a little damage and slow you. He also should shoot a poison blob attack pretty regularly."
scripts/enemies/gloam_matriarch.gd (leap/belly-flop/tongue loop, three phases). Add:
- Brood call: a held croak tell, then BossAdds spawns Tuning.MATRIARCH_BROOD[mode] = [3, 4, 5, 6] small frogs from the water's edge (a new small enemy kind via enemy-kind: EnemyProfiles entry, its own EnemyMoves hop-bite, telegraphed; low damage; each hit applies Slow 2 s through PlayerController.inflict/StatusEffects). At most 6 alive; every ~18 s; not while she is sunk.
- Poison blob: every ~6 s between leaps she lobs a glob at you (red landing circle shown for the flight time; unblockable only if the circle says so), leaving a poison puddle 4 s (reuse the toxic pool code).
Frog model: a small toad from tools/blender/build_creatures.py (skill creature-model) if time allows, else a scaled existing frog-like mesh with a TODO in the handoff. Update tests/unit/test_gloam_matriarch.gd; run tools/hitbox_audit.gd if you add a model. Check: unit tests, --region gloamfen --at dungeon (the bot must still win). verify-and-ship.
```

### E3 Patient Nine: 5x HP and more going on (batch C) — Step 290 (merged)
```
Use lean-session and session-sync. Claim the next free step. Skills: enemy-kind, balance-pass. Wait for E1 (BossAdds) to be on main.
Playtest note: "Patient 9 basically was a pushover, was neat but basically got 3 hit? Needs like 5x as much HP and more attacks and things going on." and "all of the bosses in the 3rd dungeon need a lot more going on."
scripts/enemies/patient_nine.gd and its pen in scripts/world/crucible.gd. HP x5 through Tuning (hits to kill was 47 per docs/handoff/r3-19-balance.md; "3 hit" suggests the player's build — check both). Add two telegraphed attacks that use the pen and pipes, and a phase change at 50% that changes the arena (GDD 18: tell → attack → opening). Propose the two attacks in two lines before building. Update tests/unit/test_patient_nine.gd and the bot check "Patient Nine fought in its pen". Check: unit tests, --region aetherworks --at dungeon; report the new hits-to-kill and fight time. verify-and-ship.
```

### E4 Custodian: more going on (batch C, after E3) - Step 291
```
Use lean-session and session-sync. Claim the next free step. Skills: enemy-kind. Wait for E1 (BossAdds) and E3 (crucible.gd) to be on main.
Playtest note: "Basically all of the bosses in the 3rd dungeon need a lot more going on."
scripts/enemies/custodian.gd. Give it one new telegraphed attack per phase and, at 50%, an elite gate: it shields (invulnerable, blue shell, HUD "Destroy the elites: n/3") while BossAdds' 3 elites (+1 per mode) live; no heal. Propose the new attacks in two lines before building. Raise HP/defense only if the fight now runs under ~90 s on Normal. Check: unit tests, --region aetherworks --at dungeon. verify-and-ship.
```

### E5 Specimen Zero: elite phases, invulnerability, laser storm (batch C, last) - Step 292 (merged)
```
Use lean-session and session-sync. Claim the next free step. Skills: enemy-kind, difficulty-mode, balance-pass. Wait for E1 (BossAdds), B5 (laser_hazard.gd) and E4 (crucible.gd) to be on main. This is the biggest item: a design check with the advisor before building is worth it.
Playtest note: "The final boss at 75% should summon like 3 elites and he goes invulnerable and slowly heals and stops healing once you kill all 3 elites. Then at 25% he goes invulnerable again and this time summons 6 elites and makes more lasers start coming in different patterns and faster but he's stunned. He doesn't heal back this time. He should be tankier with high defense and HP and do whatever you need to make this more interesting."
scripts/enemies/specimen_zero.gd (FLARE/SWEEP/VENT loop, COIL/LUNGE, break gauge, three phases), arena M in crucible.gd, tests test_specimen_zero*.gd. Build:
- HP x2.5 and higher defense in Tuning (SZ_*), aiming ~3-4 min on Normal.
- 75%: a shield (invulnerable, blue shell), heals 1% max HP/s capped at 90%, BossAdds spawns 3 elites (+1 per Enums.Mode step: Tuning.SZ_GATE1 = [3,4,5,6]). Shield and heal end when all are dead. Heal shown as green motes + the HP bar rising.
- 25%: shield again and STUNNED (slumped in the harness, no attacks of its own), 6 elites (Tuning.SZ_GATE2 = [6,8,10,12]), no heal, and the arena's lasers take over: new patterns (cross, rotating pair, closing box) and shorter gaps than the earlier phases, each still warned (B5's telegraph). When all die: stays stunned ~5 s (open, x OPEN_MULT), then fights its last phase with the laser patterns still running, slower.
- HUD line "Destroy the elites: n/N" through the boss bar (ui-feature). Shield hits show "Immune", not 0s.
Keep GDD 18 (tell → attack → opening, break gauge, part, three phases changing the arena) and update GDD 18's Specimen Zero section. Update both test files. Check: unit tests, --region aetherworks --at dungeon (bot must win; report fight time). verify-and-ship.
```

### R1 Reaction bursts (batch D)
```
Use lean-session and session-sync. Claim the next free step. Skills: item-economy (BuildEvents language, GDD 22), sfx.
Playtest note: "I think the combined status effects should really cause some bigger AOE effects as well."
scripts/combat/reactions.gd (PAIRS: Shatter, Conduct, Blight Flare, Sunder, Arc Bleed, Overload; aura + consume; no chains; REACTION_CD) and element_burst.gd. Every reaction also bursts on enemies within Tuning.REACTION_BURST_RADIUS = 4.0 m for REACTION_BURST_SHARE = 0.5 of its damage, plus its control part where it has one (bosses/mini-bosses damage only). Each reaction gets its own burst look (ring shape + colour, never colour alone) and a heavier layered sound. Burst damage never applies statuses that could react (keep "no chains"). Fire a BuildEvents event for the burst so tree nodes/chips can hook it later. Update the Compendium reaction text and GDD 22. Unit test: a reaction on one dummy damages a second dummy 3 m away and not one 6 m away. Check: unit tests, --late (traits/hazards). verify-and-ship.
```

### M1 Passive tree node cost (batch M)
```
Use lean-session, ui-feature and session-sync. Claim the next free step. Then menu-fit.
Playtest note: "In the passive tree I don't see where it says how much it costs to purchase a node? Needs to be more visible."
scripts/ui/tree_map.gd, element_trees_page.gd, ascendancy_page.gd (and game_menus.gd where the tree opens). Show the cost on every purchasable node (a small badge: icon + number) and large in the selected node's panel, with "Buy: <prompt from PlayerInput.short_name> (cost)" and the player's balance beside it; unaffordable = red plus a lock icon (colour never the only signal), affordable = normal. Check: tools/sh/render.sh of the tree page, peek.py crop, unit tests, --smoke. verify-and-ship.
```
