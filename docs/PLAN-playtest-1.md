# Playtest 1 fix plan (Jesse, Zeph, general notes; 2026-12-15)

**Status (15 Dec 2026): done.** Every item merged to `main` in steps 79-116 (S3 and E2 merged under their branch names, `claude/s3-buried-chest` and `claude/p2-e2-sluiceguards`). Player-facing summary: `PATCH-NOTES-playtest-1.md`. The next round follows the `playtest-round` skill.

Every note from the playtest is covered below, sorted into categories. Each item is one **self-contained
prompt for a Sonnet session**: copy the whole fenced block into a fresh session. Some notes share a
prompt because they touch the same code (the note text is quoted inside the prompt).

Written against `origin/main` at `b7e00a7` (Step 78 is the latest). New steps start at **79**: each
session claims the next free number through `session-sync`.

## How to run this

**Phase order.** Phases 1 and 2 can run in parallel sessions, as long as two running sessions never
share a "hot file" (table below). Phase 3 (menus) must run **one prompt at a time, in order**: almost
everything there edits `scripts/ui/game_menus.gd`. Phase 4 is the bigger features. Start each one only
after the phase before it has merged.

| Phase | Prompts | Parallel? |
|---|---|---|
| 1 Quick wins and bugs | T1, S1, S2, B1, B2, B3, B4, E1, W8 | yes (watch hot files) |
| 2 Combat, enemies, boss | W1–W7, E2, E3, B5, B6 | yes (watch hot files) |
| 3 Items, economy, menus | M1 → M2 → M3 → M4 → M5 → M6 → M7 | **no, one after another** |
| 4 Bigger features | D1, C1, C2, P1, P2, H1–H5, M8, M9, S3, X1 | a few at a time |

**Hot files**: only one running session per file.
- `scripts/ui/game_menus.gd`: every M prompt, P1, P2, C2
- `scripts/player/player_controller.gd`: W4, W5, W6, W7, C2, B6
- `scripts/world/test_arena.gd`: B2, B3, D1, P2
- `scripts/core/tuning.gd`: T1, W1, W2, M1, P2. These are small number edits, but merge `main` before you ship.
- `scripts/enemies/enemy.gd`: H1, E1, E2, B2
- `scripts/content/slice_content.gd`: W1, W2, W3, W4, D1, M9

**Your decisions.** Each prompt uses the default shown. Change the prompt text if you want something else.
1. **Gate Disk as a portal (D1):** the default is that using it opens a return portal at that spot.
   Going back through it puts you where you used it, and the dungeon run **does not reset**. The disk is still used up.
2. **Disk cooldown (D1):** the default is a shared cooldown on all disks (Gate Disk 60 s, others 8 s).
3. **Bag +15 per difficulty (P2):** the default goes by the *highest mode unlocked*, not the current one.
   Otherwise dropping back to Normal would leave items stranded past the bag's end.
4. **Selling equipped gear (M1):** the default is that equipped items are marked and **can't be sold** until you take them off.
5. **Siege gap between waves (S1):** you gave 10 s for the start. The default gap between waves is 12 → 8 s.
6. **Vague notes** (Lance "better", buried chest "more interesting", "more relics from challenges",
   Rotbloom Heart look): the prompt asks for a short proposal before building. Answer it in that session.
7. **Very Hard (P1)** already exists in code but is locked ("after the slice"). The default unlocks it after
   beating the Leviathan on Hard.

Already partly in the game (the prompts say so, so sessions won't rebuild them): damage numbers
(`DamageNumbers`, setting "numbers"), respawn at the shrine (`TestArena._on_player_died`), and the Very Hard mode enum.

## Note → prompt index

| Note | Prompt |
|---|---|
| Relic charged attack sends blast forward needs major tuning | W4 |
| Display tech skill in weapon slot stat / weapon tech & stats displayed better / relic auto-swap | M7 |
| Floating health bar above head | H2 |
| Health bars on enemies / enemy names readable | H1 |
| Shard & gold pickup slow / shard model not dissipating | B1 |
| Slower strafe walk while aiming / attacking | W7 |
| Siege: shorter gaps between waves and spawns / 10 s start | S1 |
| Rotbloom Heart look + its attacks don't work | B5 |
| Floating damage numbers | H3 |
| Inventory sorting by rank and type | M3 |
| Chip drops +15% | T1 |
| Sluiceguard parry hint | E1 |
| Breakers model -15% | W8 |
| Camera lock behind with R3 | C1 |
| 4 weapon favourites + weapon swap key | C2 |
| Mass chip removal with warning | M6 |
| Death at boss → shrine | B3 |
| Lobber targeting struggles to hit boss | B6 |
| Pups hard to strike | E3 |
| Shop item comparison / buy multiple | M5 |
| Fast scroll through menus | M4 |
| Chip effects listed / chip tooltips | M6 |
| Sell menu shows equipped / gear sells +50% / chips not sold with gear | M1 |
| Compendium of stats and resistances | M8 |
| Item lock | M2 |
| Shop-bought items not dismantlable; dismantle from bag anywhere with a disk chance (user, after Phase 2) | M2 |
| More relics from challenges | M9 |
| Buried chest event more interesting | S3 |
| Weapon finisher effects scale up | W5 |
| More events, higher event spawn rate | S2 |
| Base +SPD by weapon archetype | W6 |
| Gate Disk as a portal / disk cooldown | D1 |
| Vases breakable by guns | B4 |
| Thin Axe should be Slash | W3 |
| Add Very Hard mode | P1 |
| Invisible enemies glitch | B2 |
| Frame pacing / performance | X1 |
| +15 bag slots per difficulty | P2 |
| No compass on the map | H4 |
| Hard Sluiceguard room: +1 Sluiceguard per difficulty | E2 |
| Spire boss +20% HP, +10% Defense | T1 |
| Burner too strong / Gamma damage bug | W1 |
| Lance needs to be better | W2 |
| Colorblind mode | H5 |

---

## 1. Tuning (numbers only)

### T1. Chip drops, Spire boss stats

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/playtest-tuning origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Task: two number changes from playtest notes.
1. "Increase chip drops by 15%." Find where a chip drop is rolled (start in scripts/loot/loot_roller.gd and scripts/loot/loot_factory.gd; chip constants live near CHIP_SLOTS / CHIP_VALUES / PRICE_CHIP in scripts/core/tuning.gd). Multiply the chip drop chance by 1.15. If no single constant exists, add one named Tuning.CHIP_DROP_MULT = 1.15 and apply it where the chance is rolled, so it stays easy to tune.
2. "Spire boss needs 20% increased health and a 10% higher Defense." The Spire boss is the Spire Leviathan (scripts/enemies/spire_leviathan.gd; its stats may also live in scripts/enemies/enemy_profiles.gd or scripts/core/tuning.gd). Raise its base HP by 20% and its Defense by 10% on every mode (the mode multipliers in Tuning.MODE_ENEMY_HP stay as they are). Don't touch the break gauge or its phase thresholds unless they are absolute HP numbers. If they are, scale them by the same 1.2.

Update any unit test that pins these numbers, and the matching GDD line (docs/gdd/18-bosses.md and/or 07-loot.md).
Check (skill test-scope): unit tests (tools/sh/check.sh), then one --spire bot run for the boss change. Report the Leviathan's hits-to-kill before and after if the balance tools give it cheaply (skill balance-pass, Spire-only).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 2. Bugs and investigations

### B1. Shard and gold pickup slow / model not disappearing

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/pickup-fix origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest notes: "Pickup of shards and gold can be a little slow and not pickup properly" and "shard pickup model doesn't always dissipate when collected."
Code: scripts/world/pickup.gd; Tuning.PICKUP_MAGNET (3.5) and Tuning.PICKUP_TOUCH (1.1) in scripts/core/tuning.gd; reward visuals in scripts/visuals/reward_fx.gd.
Do:
1. Find why a shard or gold pickup can be counted but its model stays (or stays uncollected). Likely suspects: the node is freed or hidden only on one code path, a tween or VisualSmoother keeps the model alive, or two players/frames both collect it. Fix it so collecting always gives the value once and then removes the model the same frame (or after a short pop, at most 0.15 s).
2. Make the pull feel snappy: raise PICKUP_MAGNET to about 5.0 and make the fly-in accelerate (use MoveFeel.smooth, never lerp(.., k * delta)), so a shard reaches you in under about 0.35 s from the edge of the magnet range. Items (gear) still need walking over.
3. Add a unit test: a pickup inside the magnet radius is collected within N physics frames, and its node is gone afterwards.
Check (skill test-scope): unit tests, then one --smoke bot run (field pickups).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### B2. Invisible enemies glitch

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/invisible-enemies origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the enemy-kind skill for enemy code.

Playtest note: "Look into invisible enemies glitch": enemies that hit you or can be hit but can't be seen (or the reverse).
Investigate before changing anything. Likely places:
- Spawn and emergence: scripts/enemies/spawn_style.gd. Is the model hidden during emergence and never shown again if the emergence is interrupted (enemy hit or killed mid-emerge, room reset, siege wave end)?
- Travel: Enemy._begin_travel in scripts/enemies/enemy.gd (burrow or dive moves that hide the model). Check that every path that hides the model restores it, including being staggered or killed mid-travel. Pay attention to the newer moves, like the Siltmaw tunnelling heave (step 74).
- VisualSmoother / snap_visual after a teleport-like reposition: the model may be left far from the body.
- Room resets: AmbushRoom / DungeonRun.reset_unfinished_rooms after a player death.
Write down the cause you find and the repro in the commit message. Fix it at the source (not by forcing visible every frame). Add a unit test that interrupts the move you found mid-way and asserts the model is visible and at the body.
Check (skill test-scope): unit tests, then the one bot run that covers where it happens (--smoke for field, --spire for the Spire).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### B3. Dying at the boss should put you back at the dungeon shrine

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/boss-death-shrine origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest note: "Deaths at boss should place you back at the shrine in the dungeon."
This already partly exists: TestArena._on_player_died (scripts/world/test_arena.gd) sends you to the shrine when dungeon.run.state == DungeonRun.State.RUNNING and dungeon.run.checkpoint != &"camp", and to camp otherwise. So this is a bug hunt: find what the boss fight leaves behind that fails that check. Possibilities: the boss arena changes the run state, the checkpoint is never set if the player skipped touching the shrine, or the Leviathan's arena or phase cleanup isn't reset on respawn.
Wanted behaviour: dying in the Leviathan fight puts you at the dungeon's last shrine (the Spire has a shrine near the boss; if the player never touched it, use the nearest shrine before the boss door). The boss resets to full HP and phase 1, and its arena changes (phase hazards, broken parts) reset. hud.boss is cleared and the boss bar returns when you re-enter. Losing shards on KO (Shardkeeper.ko_loss) stays as it is.
Add a unit test for the state check, and make the bot (--full only if needed) or a unit test cover "die in boss arena → at shrine, boss reset".
Check (skill test-scope): unit tests, then --full (boss and save changes need it).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### B4. Vases (urns) breakable by guns

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/urn-shots origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest note: "Vases need to be breakable by gun." In the code vases are urns: scripts/world/urn.gd (class Urn). Gun rounds are scripts/combat/projectile.gd (visuals in scripts/visuals/round_fx.gd).
Find why player shots don't break urns (likely the projectile's collision mask or its hit test only looks at Combatants, or the urn's area/layer). Make every player shot family (Handcannon, Rifle, Scattergun, Launcher, Lobber, Burner) break an urn it hits, with the urn's normal break effect and loot. Shots still stop at walls (CLAUDE.md), and blast or splash rounds break urns in their radius. Enemy shots should NOT break urns.
Add a unit test: a player projectile hitting an Urn breaks it, an enemy projectile does not.
Check (skill test-scope): unit tests, then one --smoke bot run.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### B5. Rotbloom Heart: attacks don't work, look needs updating

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/rot-heart origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the enemy-kind skill (and creature-model if you touch the model).

Playtest note: "Rotbloom heart aesthetics need updating and the attacks it was given don't work?"
Code: scripts/world/rot_heart.gd, scripts/world/gate_siege.gd (_start_heart, heart_maw, _send_runners), and HUD bits in scripts/ui/hud.gd.
Part 1 (bug, do first): list every attack the Rotbloom Heart is meant to have (read rot_heart.gd and docs/gdd/19-gate-siege.md). Then prove which ones never fire or never deal damage, for example with a unit test or a headless run that forces each attack. Fix them so each one has a red telegraph, then a hit that can land, then a counter window (GDD 18 rules: tell → attack → opening, hazards that warn before they hurt).
Part 2 (look): before building, write a short proposal (3–5 bullets: silhouette, pulse animation, rot colours, what glows, how its attacks read) and stop and ask me in the session. Keep it mythic-natural (docs/art/README.md): red means danger. Then build it.
Check (skill test-scope): unit tests, then the bot run that reaches the siege (--smoke covers the field; use --full if the siege is only on the full route). Take one Vulkan screenshot of the heart (tools/sh/render.sh), and look at a small crop with tools/sh/peek.py.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### B6. Lobber struggles to target the boss

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/lobber-aim origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family skill.

Playtest note: "Lobber targeting struggles to get boss." The Lobber is a player gun family (scripts/content/slice_content.gd, scripts/player/player_controller.gd, scripts/combat/projectile.gd, scripts/visuals/round_fx.gd). The boss is the Spire Leviathan (scripts/enemies/spire_leviathan.gd), a large serpent (scripts/visuals/serpent_body.gd).
Find why lobbed rounds miss the Leviathan. Candidates: the arc aims at the boss's origin rather than its hit body (big hit radius or segment positions); the landing point is under water or behind the arena's invisible walls (Projectile.SHOTS_PASS matters here); auto-target picks a far segment; or the boss's hurtbox is too high for a ground splash. Fix it so a Lobber aimed at the boss lands on its nearest exposed part (or its breakable part when that's in reach), and splash damage counts against the boss's hit radius. Keep "hits land where the model is" (GDD 03).
Add a unit test that fires a Lobber round at a Leviathan stand-in and asserts a hit.
Check (skill test-scope): unit tests, then --spire (boss). tools/hitbox_audit.gd must still print 0 flagged.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### X1. Frame pacing and performance

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/perf-pass origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the benchmark skill.

Playtest note: "Look into frameyness and performance as a whole." The playtesters saw stutter or choppy motion.
1. Measure first: tools/sh/bench.sh for every scenario (camp, meadow, vista, crowd, flock, dungeon, boss). Compare against docs/perf/README.md budgets and the last saved report. On this Windows machine fps numbers are real (real GPU Vulkan). Note frame-time spikes and 1% lows, not just averages.
2. Separate the two problems: (a) low fps or spikes: find the scene and cost (draw calls, shadows, SSAO, foliage, enemy count, Label3D damage numbers, particles); (b) judder at good fps, likely smoothing. Check that VisualSmoother is on for the player, enemies, pickups and the camera rig, that nothing uses lerp(.., k * delta) instead of MoveFeel.smooth, and that physics tick vs refresh rate isn't causing it.
3. Write the findings into docs/perf/README.md and propose the top 3 fixes, with expected gain, in the session. Stop and ask me before changing the approved lighting look (CLAUDE.md: TestArena._build_environment / OUTDOOR_LOOK / DUNGEON_LOOK must be kept). Fixes that don't change the look (pooling, culling, fewer shadow casters, LOD, batching) can go ahead.
Check: bench before/after on the scenarios you changed, unit tests, and one --smoke run.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 3. Combat and weapons

### W1. Burner too strong / Gamma damage bug

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/burner-tune origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family and balance-pass skills.

Playtest note (Zeph): "Burner damage is a bit too high. Lower the attack speed by 20% and lower base damage by 15%. I feel like the Gamma's damage is bugged."
Code: the Burner family data is in scripts/content/slice_content.gd (case "Burner"), with feel and timing in scripts/core/tuning.gd and scripts/visuals/move_sets.gd. "Gamma" is the top chip grade (Alpha, Beta, Gamma: Tuning.CHIP_VALUES, scripts/resources/chip_def.gd); it may also be a weapon grade/tier name.
1. Investigate Gamma first: compute the Burner's damage per second with no chips, with Alpha, Beta and Gamma chips/grade, and check that each step matches the intended multipliers in Tuning. Look for a double-applied multiplier, a flame tick that applies the chip bonus on every tick, or a grade index off by one. Fix any bug and say what it was.
2. Then apply the nerf: Burner attack speed −20% (longer interval between flame ticks or combo steps; keep the animation's anticipation → contact → recovery shape, and move the Sfx.play calls with the contact frames) and base damage −15%.
3. Run the balance pass for the Burner vs the other gun families (skill balance-pass, Spire-only) and report the DPS table before/after against the GDD 09 targets.
Update tests that pin Burner numbers, and docs/gdd/04-weapons-tech.md.
Check (skill test-scope): unit tests and --spire.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### W2. Lance needs to be better

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/lance-buff origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family and balance-pass skills.

Playtest note (Zeph): "Lance is relatively bad as it stands, needs to be a bit better somehow."
Code: scripts/content/slice_content.gd (case "Lance", mythic "Sunderlance"), scripts/visuals/move_sets.gd, scripts/core/tuning.gd, the Pierce blow shape in PlayerController._in_blow (scripts/player/player_controller.gd).
1. Measure: run the balance pass (Spire-only) and get the Lance's DPS, reach, hits-to-kill and time-to-first-hit vs the Spear and Rapier (the other Pierce families) and the GDD 09 targets.
2. Propose 2–3 options in the session and wait for my pick. Examples: longer reach or a wider thrust line, a charged lunge that closes distance and pierces through a line of enemies, faster recovery, or more damage per hit. Each option should give the Lance its own identity (heavy, long-reach, line-piercing charge), not just bigger numbers.
3. Build the chosen option, keeping art README §7 keyed timing and hitstop on contact.
Update docs/gdd/04-weapons-tech.md and any pinned tests.
Check (skill test-scope): unit tests, --spire, and a filmstrip if a move changed (skill creature-animation).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### W3. Thin Axe should be a Slash weapon

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/thin-axe-slash origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family skill.

Playtest note: "Thin Axe is probably more of a slash type weapon."
Code: scripts/content/slice_content.gd (the "Thin Axe" family and its Enums.WeaponType), scripts/visuals/move_sets.gd, scripts/visuals/model_library.gd.
Change the Thin Axe's damage type to Enums.WeaponType.SLASH. Side effects to handle:
- Relics are keyed by WeaponType (SliceContent.relics(): Echo Edge and Wind Seam are SLASH). Make sure the Thin Axe now pairs with the Slash relics, and that a save with an old-type relic equipped on a Thin Axe still loads (unequip or swap it, don't crash).
- Enemy affinities and resistances (scripts/enemies/affinity.gd) use the type. Check that no enemy becomes immune by accident.
- If the moveset is chop- or crush-shaped, change the swings to wide arcs so the type matches what you see (keyed timing per art README §7).
Update docs/gdd/04-weapons-tech.md and tests.
Check (skill test-scope): unit tests, then --smoke. Use a filmstrip only if a swing changed.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### W4. Forward-blast relic (Wind Seam / Gale Tip) needs a major buff

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/wind-wave-relic origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family skill.

Playtest note: "Relic that charged attack sends blast forward needs to be majorly tuned up."
This is RelicDef.Effect.WIND_WAVE: Wind Seam (SLASH, power 0.6, length 9.0) and Gale Tip (PIERCE, power 0.6, length 11.0) in SliceContent.relics() (scripts/content/slice_content.gd). The effect itself is in scripts/player/player_controller.gd (search WIND_WAVE) and scripts/resources/relic_def.gd.
Make it feel strong:
- Damage: power 0.6 → 1.2 (×2), and it pierces every enemy in the line (check it isn't stopping at the first target).
- Size: a wider wave (about 2.5 m wide), length +30%. Still stops at walls, but passes the SHOTS_PASS invisible walls.
- Feel: a clear visible wave (a bright slash crescent for Wind Seam, a spiralling gust for Gale Tip), hitstop on each enemy it hits, a light knockback, and its own Sfx.play at release (skill sfx) if it has no sound.
- Update the relic descriptions to state the real numbers.
Compare against Quake Brand / Fault Stone (QUAKE_RING) so the charged-attack relics are roughly equal in value. Report the damage of each in the session.
Check (skill test-scope): unit tests and --spire. Take a short filmstrip or a screenshot of the wave.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### W5. Weapon finisher effects should scale up

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/finisher-scale origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family skill.

Playtest note: "Weapon finisher effects should scale up."
Code: scripts/visuals/finisher_fx.gd, the finisher blows in scripts/player/player_controller.gd and scripts/visuals/move_sets.gd, and Tuning (search "finisher").
Read the note as: the combo finisher's visual and its hit area should be bigger and feel heavier, and grow with weapon tier/grade (higher tier → bigger, brighter finisher). Do:
1. Scale every family's finisher effect by about 1.4× at base. Then add a tier scale (e.g. +10% per weapon grade above the first) so upgrading is visible. Match the hit area to the visual (GDD 03: hits land where the effect is), with screen shake and hitstop scaled the same (still respecting GameSettings "shake").
2. Keep aether glow only on aether-tech parts (art README). Don't let the effect hide enemy telegraphs: cap the size or alpha.
Check (skill test-scope): unit tests, --smoke. Make a filmstrip of 2–3 families (one melee, one heavy, one gun) and look at small crops (tools/sh/peek.py).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### W6. Base +SPD by weapon archetype

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/weapon-spd origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family and balance-pass skills.

Playtest note: "Weapon choice should give a base effect of +SPD based on weapon archetype."
Code: stats are in scripts/stats/stat_block.gd (SPD) and scripts/stats/damage_calc.gd, gear bonuses in scripts/items/gear_item.gd, families and types in scripts/content/slice_content.gd (FAMILIES, Enums.WeaponType).
Add a built-in SPD bonus per archetype, shown on the weapon's stat line (e.g. "Archetype: +8 SPD"). Starting values, tune with the balance pass:
- Light (Twinblades, Rapier, Thin Axe, Gauntlets, Talons, Handcannon): +10%
- Medium (Longblade, Spear, Honed Axe, Mace, Flail, Rifle, Scattergun, Burner, Breakers): +5%
- Heavy (Greatblade, Lance, Double-Head Axe, Warhammer, Launcher, Lobber): +0%
If you think a family belongs in another group, say so in the session. Put the table in Tuning ("Player feel" section, e.g. Tuning.ARCHETYPE_SPD). Follow what SPD already does (check move speed vs attack speed in StatBlock) and document which one it affects. No dodge or stamina (CLAUDE.md).
Update docs/gdd/03-stats-combat.md and 04-weapons-tech.md, and add a unit test.
Check (skill test-scope): unit tests, then --smoke.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### W7. Slower strafe walk while aiming or attacking

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/aim-strafe origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest note: "Slower strafe walk aiming with guns and weapons."
Code: scripts/player/player_controller.gd, scripts/player/move_feel.gd, Tuning "Player feel" (scripts/core/tuning.gd), docs/gdd/03-stats-combat.md (Player feel).
Wanted: while the player is aiming a gun, holding a charge, or in a melee combo, they keep facing the aim or target direction and move in a slower strafe (about 55% of run speed, tunable as Tuning.AIM_STRAFE_SPEED) instead of turning to run. Releasing returns to normal running smoothly (MoveFeel.smooth, never lerp(.., k * delta)). Strafe gait: the feet stay planted and the legs step sideways and backwards correctly (skill creature-animation, art README §7). If the gait system has no strafe yet, use a slowed walk cycle aligned to the move direction relative to facing. No dodge or stamina.
Add a unit test (speed while aiming = AIM_STRAFE_SPEED × run speed; facing stays on aim).
Check (skill test-scope): unit tests, --smoke, and a filmstrip of strafing left, right and back.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### W8. Breakers model 15% smaller

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/breakers-scale origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family skill.

Playtest note: "Breakers item model should scale down like 15%." Breakers is a held weapon family (fist-type, listed with Gauntlets and Talons in SliceContent.FAMILIES). The model comes from tools/blender/build_weapons.py and ModelLibrary.weapon_shape (scripts/visuals/model_library.gd).
Scale the Breakers held model (and its loot/shop display model, if separate) to 0.85×. Prefer changing the scale in build_weapons.py and rebuilding (tools/sh/rebuild_models.sh) over a runtime scale hack. If the family's reach or hit area was sized from the model, keep gameplay reach the same unless the audit flags a mismatch.
Check: tools/hitbox_audit.gd must print 0 flagged; unit tests; take one model sheet or a small screenshot crop to confirm it looks right in hand.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 4. Enemies

### E1. Sluiceguard parry hint

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/sluiceguard-hint origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the enemy-kind skill.

Playtest note: "Sluiceguard should have hint to parry."
Code: scripts/enemies/sluiceguard.gd, its profile in scripts/enemies/enemy_profiles.gd, Tuning (search Sluiceguard), HUD messages in scripts/ui/hud.gd, UI rules in docs/gdd/16-ui.md.
Add a two-part hint:
1. The first time the player meets a Sluiceguard (saved flag, so it's once per save), show a short HUD tip: "Sluiceguard: its shield blocks hits. Parry (<block button>) its strike to break its guard." Use the player's real bound button from PlayerInput.
2. In the fight: when the Sluiceguard winds up a parryable strike, show a clear parry cue on it (a brief bright flash or icon over the weapon at the parry window, not colour alone: shape plus a sound, Sfx.play at the tell moment). Make it the same cue the game uses for any parryable blow, if one exists.
Add a unit test that the tip flag is set once, and that the cue appears in the parry window.
Check (skill test-scope): unit tests, then --spire if the Sluiceguard is in the Spire, otherwise --smoke.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### E2. Sluiceguard room: more Sluiceguards on harder modes

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/sluiceguard-room origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the dungeon and enemy-kind skills.

Playtest note: "In Hard the Sluiceguard room, 2 Sluiceguards should come at once. It increases by 1 per difficulty."
Find the room that spawns the Sluiceguard (scripts/world/drowned_spire.gd and its room/wave tables; ambush logic in scripts/world/ambush_room.gd). Make its Sluiceguard count 1 + int(mode): Normal 1, Hard 2, Very Hard 3, all spawning together. Each still takes an attack slot (CLAUDE.md), so they take turns attacking rather than all swinging at once. Make sure the room's spawn points have room for 3 without overlapping walls, and that the bot route still clears it.
Add a unit test for the count per mode.
Check (skill test-scope): unit tests and --spire. Do a balance-pass Spire-only check on Hard if it's cheap.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### E3. Pups are hard to hit

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/pup-hitbox origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the enemy-kind skill.

Playtest note: "Pups are a bit hard to strike with most weapons." Pups are small enemies (e.g. the Leviathan's Spout Pup: scripts/enemies/spout_pup.gd; search "pup" in scripts/enemies/ and scripts/content/slice_content.gd for others).
Find why melee misses them: a hit radius smaller than the model, a hurtbox centred too high or low for the blow's height, or blows that check a horizontal arc while the pup is below the blade line. Fix it so the hurtbox matches the model (GDD 03), with a small minimum hit radius for tiny enemies (e.g. Tuning.MIN_HIT_RADIUS = 0.6 m), and make melee blows hit low targets in the arc. Don't make pups bigger targets than they look.
Check: tools/hitbox_audit.gd must print 0 flagged; unit test that each melee family's first combo blow hits a pup standing in front at mid-reach; then --spire.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### E4. Enemy (and boss) health bars plus readable names: see H1

(The enemy health bar and readable enemy names are one prompt, H1, because both edit the same
nameplate code in `enemy.gd`.)

## 5. Siege and events

### S1. Siege: faster start and shorter gaps

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/siege-pace origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest notes: "Reduce timing between waves and spawns in siege" and "10 second siege start instead of 20."
Code: scripts/world/gate_siege.gd: FIRST_BREATHER (20.0), BREATHER (12.0), PULSE (3.0), WAVES, and the spawn spacing inside a wave (_process / the wave runner; also scripts/world/siege_lane.gd).
Change: FIRST_BREATHER 20 → 10, BREATHER 12 → 8, and the gap between spawns inside a wave −30% (if it's PULSE, then 3.0 → 2.1). Make sure the HUD countdown and any "next wave in" text use the constants (no hard-coded 20). Keep HARD_SPEED as is. Check that runners still spawn with RUNNER_CLEARANCE (no stacking at the lane mouth).
Update docs/gdd/19-gate-siege.md and tests that pin the numbers.
Check (skill test-scope): unit tests, then the bot run that reaches the siege (--smoke if the field route includes it).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### S2. More field events

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/more-events origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the field-area skill.

Playtest note: "Increase minimum events and increase overall spawn rate of events."
Code: scripts/world/field_area.gd: EVENTS_PER_TRIP (5), EVENT_RANGE, _roll_events(); event types in scripts/world/field_event_kit.gd; colour-pack re-roll chance in Tuning.
Change: guarantee at least 7 events per field trip (EVENTS_PER_TRIP 5 → 7, or a new MIN_EVENTS_PER_TRIP = 7 if the count is random), and raise the overall spawn chance about 30%. If there aren't enough event spots in Saltmere Flats for 7 well spread out, add spots along the route (not on the track or bridges, and not overlapping packs). Events still show on the minimap only once revealed (Minimap.reveal_around, never early).
Update docs/gdd/09-world-dungeons.md (Field areas) and tests.
Check (skill test-scope): unit tests, then --smoke.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### S3. Buried chest event more interesting

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/buried-chest origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the field-area skill.

Playtest note: "The buried chest event needs work to be more interesting."
Code: scripts/world/field_event_kit.gd (the satchel/"dig up the cache" event: "A satchel lies in the grass, a glinting trail leading off the track. Follow it and dig."), scripts/world/rot_cache.gd, scripts/world/chest.gd, scripts/world/event_prop.gd.
First propose 2–3 ways to make it more interesting (keep each small) and wait for my pick. Examples: the trail has 2–3 dig spots where one is a decoy that releases an ambush; digging takes a few seconds while a guardian pack closes in (survive the dig); or the trail is a riddle on a weathered stone that points to landmarks. The reward should scale with the risk. It's a field event, so it should be mythic-natural, with red only for danger.
Build the chosen version, with bot coverage if the event is on the bot route.
Check (skill test-scope): unit tests, then --smoke.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 6. Items, economy and menus (run in order, one at a time)

### M1. Sell menu: show equipped, no selling worn gear, +50% price, chips come back

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/sell-menu origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16 for UI (UiStyle, UiIcon, GameMenus.gear_entry).

Playtest notes: "Sell gear menu does not tell you what is equipped, so you can sell things you are wearing, and gear should sell for 50% more base." and "Chips should not sell off with the gear they are equipped to."
Code: GameMenus._sell_page / open_shop (scripts/ui/game_menus.gd), scripts/economy/shop.gd, Tuning.SELL_RATIO (0.25) and Tuning.DISMANTLE_GOLD_RATIO (scripts/core/tuning.gd), scripts/items/gear_item.gd, scripts/items/inventory.gd, scripts/items/dismantle.gd.
Do:
1. Price: "50% more" → SELL_RATIO 0.25 → 0.375. DISMANTLE_GOLD_RATIO is a share of the sell price, so dismantle gold rises too. Check that selling stays better gold than dismantling (the comment there says so).
2. Equipped items: mark them in the sell list with an "EQUIPPED" badge (text plus an icon, not colour only) and make them unsellable (disabled, with the reason "Unequip first"). Apply the same rule to dismantle.
3. Chips: when gear with socketed chips is sold or dismantled, its chips go back to the chip inventory first. Show this in the confirm line ("2 chips will return to your bag").
4. Add unit tests for all three.
Check (skill test-scope): unit tests, then render tools/sh/render.sh screenshot_camp shop and look at a small crop.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M2. Item lock, shop items can't be dismantled, dismantle from the bag anywhere

Added by the user after Phase 2 (2026-12-15). Both item flags (`locked` and `bought`) go in one
save change. Defaults the user can change: every dismantle (bag or camp station) has a 25% chance of 1–2 disks, and
the Gate Disk isn't in that pool.

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/item-lock origin/main; claim the next free step number. Read CLAUDE.md's standing decisions first. This touches saves: call the advisor once on the save-migration approach before writing it.

Part A, dismantle rules (user request, 2026-12-15): "make it so items purchased from shops can't be dismantled for parts so that doesn't get abused. Make sure there is a dismantle option in your inventory so you can clear items when you're not in the home base. Dismantling them like that should have a chance to give you 1-2 random disks."
Code: scripts/items/dismantle.gd (Dismantle.blocker / dismantle), scripts/economy/shop.gd (where a bought item is created), scripts/items/gear_item.gd, scripts/core/save_service.gd, GameMenus.open_bag and the camp dismantle page (scripts/ui/game_menus.gd), SliceContent.DISK_IDS / disk() and Inventory.add_disk.
1. Shop items: add `bought: bool` to GearItem, set it when a shop sells the item to the player, and save it (old saves load with false). Dismantle.blocker refuses bought items with the reason "Bought from a shop - destroy or sell it". Instead, bought items get a "Destroy" action (bag and camp dismantle page): it removes the item for no gold, shards, components or disks, returns its socketed chips to the bag first, refuses equipped or locked items, and confirms through MenuScreen.ask ("Destroy X? You get nothing back."). Selling a bought item stays allowed. (User, 2026-12-15: "shop items should be destroyable instead of dismantling.")
2. Dismantle anywhere: add "Dismantle" to the bag's item actions (open_bag), usable in the field and dungeons, not only at the camp station. It uses the same Dismantle.blocker rules (equipped, locked, bought) and the same rewards (gold, shards, the family component). It confirms through MenuScreen.ask and shows the rewards.
3. Disk chance: every dismantle, from the bag anywhere or at the camp station (user, 2026-12-15), has Tuning.DISMANTLE_DISK_CHANCE = 0.25 to also give 1–2 random disks (each roll from SliceContent.DISK_IDS except &"gate_disk"; equal odds). Show the disks in the result line. Make the roll use an injectable RNG so tests are deterministic.
Unit tests: bought flag set by the shop and kept through a save round-trip; a bought item can't be dismantled but can be sold or destroyed (destroy gives nothing back and returns its chips); bag dismantle works away from camp; the disk roll gives 0 or 1–2 non-Gate disks and matches the chance over many seeded rolls; the camp station rolls disks the same way. Destroy never rolls disks.

Part B, item lock. Playtest note: "You should be able to lock items so you don't accidentally sell them."
Code: scripts/items/gear_item.gd (add `locked: bool`), scripts/core/save_service.gd (save and load it; old saves load with locked = false), scripts/ui/game_menus.gd (bag, sell and dismantle pages), scripts/items/dismantle.gd, scripts/economy/shop.gd.
Do: a lock toggle on any gear item in the bag (a button/key shown in the menu's hint bar; pick a free binding in PlayerInput, e.g. the same key as "favourite" if one exists, or a new "lock" action that can be rebound). A locked item shows a padlock icon (UiIcon) everywhere it's listed, and can't be sold, dismantled or used as forge fodder (disabled, with the reason "Locked"). Mass actions (sell all junk, etc.) skip locked items.
Add unit tests: the save round-trip keeps lock state; old saves without the field load; selling or dismantling a locked item is refused.
Check (skill test-scope): unit tests, then --full (save change). Render screenshot_camp bag.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M3. Inventory sorting by rank and type

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/bag-sort origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16.

Playtest note: "Inventory sorting by rank and type."
Code: GameMenus.open_bag (scripts/ui/game_menus.gd), scripts/items/inventory.gd, scripts/ui/menu_screen.gd.
Add a sort control to the bag (and the sell page): Rank (rarity high → low, then grade, then level), Type (slot: weapons by family, armor by slot, relics, chips, disks, then rank within each), and Newest. Use one button to cycle the sort, shown in the hint bar. Remember the chosen sort in GameSettings (a new "bag_sort" key in DEFAULTS; add its menu sound via Sfx.ui). Sorting changes only the order you see, not save data. Equipped and locked items keep their badges.
Unit test the comparator for each sort.
Check (skill test-scope): unit tests, then render screenshot_camp bag.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M4. Fast scroll through menus

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/menu-fast-scroll origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16.

Playtest note: "Fast scroll through menus should exist."
Code: scripts/ui/menu_screen.gd (list navigation), scripts/player/player_input.gd (bindings).
Add: (1) hold-to-repeat that speeds up (first repeat after 0.35 s, then every 0.08 s, then 0.04 s after 1 s of holding); (2) page jump: L1/R1 (LB/RB) and PageUp/PageDown jump a page; (3) Home/End or L2/R2 jump to the top or bottom (only where those buttons aren't already used in menus, so check first). Show the page keys in the hint bar. Mouse wheel scrolls faster too. The menu tick sound (Sfx.ui) shouldn't machine-gun: rate-limit it while fast scrolling.
Unit test the repeat timing and the page jump.
Check (skill test-scope): unit tests, then --smoke (menus).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M5. Shop: compare with equipped, buy multiple

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/shop-compare origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16.

Playtest notes: "Comparison between items in shops should exist" and "Shops need a buy multiple option."
Code: GameMenus.open_shop / GameMenus.gear_entry (scripts/ui/game_menus.gd), scripts/economy/shop.gd, scripts/ui/menu_screen.gd.
Do:
1. Compare: when a gear item is highlighted in a shop, show its stats beside the currently equipped item in that slot, with a per-stat change (▲ +12 ATK / ▼ −3 DEF). Use arrows and signs, not colour alone (GDD 16), and include chip slots and the tech skill. If the bag already has a compare view, reuse it.
2. Buy multiple: for stackable goods (disks, consumables, materials, chips if stackable) the buy confirm gets a quantity picker (left/right ±1, L1/R1 ±10, default 1, capped by gold and stack or bag room), showing the total price. Non-stackable gear stays one at a time.
Unit tests for the stat-change maths and the quantity cap.
Check (skill test-scope): unit tests, then render screenshot_camp shop.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M6. Chips: effects listed, tooltips, mass removal

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/chip-ui origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16.

Playtest notes: "Chip effects should actually be listed in the menu when viewing it," "Chips and their effects need a good tooltip explanation," and "Mass chip removal option in the socket menu, with a warning when hovering an item: you should be able to choose to remove all socketed chips."
Code: scripts/resources/chip_def.gd, Tuning.CHIP_VALUES / CHIP_SLOTS, the socket and unsocket menus in scripts/ui/game_menus.gd (search "unsocket" and "socket"), scripts/items/gear_item.gd (its remove-chip function).
Do:
1. Effects listed: wherever a chip or a gear item with chips is shown (bag, socket screen, shop, sell), list each chip's effect in plain words with its real number for its grade ("Gamma Edge: +18% Slash damage").
2. Tooltip: highlighting a chip shows a tooltip panel with the effect, what the stat does in one line (link the wording to the M8 compendium text if it has landed), the grade (Alpha/Beta/Gamma), and what the next grade gives.
3. Mass removal: in the socket menu for a gear item, add "Remove all chips." When it's highlighted, show a warning line with what will happen (the count, and any cost or chip loss if unsocketing has one). Confirm through MenuScreen.ask. All chips return to the bag.
Unit tests: mass removal returns every chip, and the effect text matches CHIP_VALUES.
Check (skill test-scope): unit tests, then render screenshot_camp bag (and weapons).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M7. Weapon slot: tech skill, clearer stats, relic auto-swap

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/weapon-slot-info origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16 (GameMenus.gear_entry).

Playtest notes: "Display tech skill in weapon slot stat," "Weapon tech should be displayed better, and what stats actually do needs to be displayed better," and "On weapon slot, the relic should auto swap to one that works for you."
Code: the weapons and equipment pages in scripts/ui/game_menus.gd (render view: screenshot_camp weapons), GameMenus.gear_entry, scripts/progression/tech_progress.gd, scripts/resources/weapon_def.gd, scripts/resources/relic_def.gd, SliceContent.relics() (relics are keyed by Enums.WeaponType).
Do:
1. The weapon slot entry shows the weapon's tech skill (name, current tech level, a progress bar, and the next unlock) on the main line, not buried.
2. Each stat line gets a one-line "what it does" (ATK: "damage per hit before Defense"; SPD: ...), shown on highlight. Share this text with the M8 compendium if it exists (one source of truth, e.g. a static dictionary in a new scripts/ui/stat_help.gd).
3. Relic auto-swap: when the player equips a weapon whose type doesn't match the equipped relic, automatically equip the best owned relic of the matching type (highest power). If none is owned, unequip and show "No relic for Pierce weapons yet". Show a short HUD or menu line saying what was swapped. Never auto-swap away a relic that already matches.
Unit tests for the auto-swap choice.
Check (skill test-scope): unit tests, then render screenshot_camp weapons.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M8. Compendium (stats, resistances, statuses)

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/compendium origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16. Run after M7 (it shares the stat help text).

Playtest note: "Need a full compendium to view in the menu that breaks down what all stats do, and resistances and stuff."
Build a Compendium page in the pause/camp menu (scripts/ui/game_menus.gd, scripts/ui/menu_screen.gd) with tabs:
- Stats: every stat in StatBlock (scripts/stats/stat_block.gd) with what it does, using the real formula from DamageCalc (scripts/stats/damage_calc.gd) in plain words plus a worked example with the player's current numbers.
- Damage types and resistances: each Enums.WeaponType and element, how affinities work (scripts/enemies/affinity.gd), and what weak/resist/immune multiply by.
- Status effects: each status in scripts/combat/status_effects.gd (what it does, how long, how to cure it).
- Chips, relics and tech: how sockets, grades and tech levels work.
- Enemies: only kinds the player has met (Records), with their weaknesses. Fill in more as you meet them.
Keep the text in one data file (e.g. scripts/ui/compendium_text.gd) and use the M7 stat_help source if it exists. Add a unit test that every StatBlock stat and every status has an entry, so future additions can't be forgotten.
Check (skill test-scope): unit tests, then a screenshot of the page (add a view to tools/screenshot_camp if needed).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### M9. More relics from challenges

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/challenge-relics origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the weapon-family skill for relic effects.

Playtest note: "Much more Relics should be available through challenge completion."
Code: SliceContent.relics() (8 relics now: 2 effects per weapon type pair), RelicDef.Effect (scripts/resources/relic_def.gd), challenge sources: scripts/world/trial.gd, scripts/progression/goals.gd, scripts/progression/records.gd, scripts/world/explore_milestones.gd.
First propose in the session (and wait for my OK): about 8–12 new relics, at least one more per weapon type, with 3–4 new effects (not just number variants), and which challenge awards each (trial times, no-hit boss, siege perfect, exploration milestones, Hard/Very Hard clears, Goals). Each effect should change how you play the weapon.
Then build: the new RelicDef.Effect entries, their effects in PlayerController with visuals and sounds (skill sfx), the reward hooks, and how the menu shows the unlock condition for unowned relics ("Clear the Spire on Hard without being knocked out"). Reward state goes in the save (migration: old saves get none of the new ones, plus any already earned retroactively if Records shows it).
Check (skill test-scope): unit tests, then --full (save change).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 7. HUD, readability and accessibility

### H1. Enemy health bars and readable enemy names

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/enemy-plates origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16 and docs/art/README.md.

Playtest notes: "Health bars on enemies' heads" and "Enemy names need to be a bit more readable, they fade into the ground and effects on the ground."
Code: the enemy name label in scripts/enemies/enemy.gd (search name_label), scripts/enemies/rampage.gd, Label3D style in scripts/combat/damage_numbers.gd (reuse its outline and no-depth-test approach), UiStyle.
Do:
1. A nameplate over each enemy's head: name, then a thin HP bar (plus a barrier overlay for Hexlantern wards and a break gauge for elites if they have one). It shows when the enemy is damaged, targeted or within about 12 m, and fades after about 4 s out of combat. Bosses keep the HUD boss bar and get no nameplate.
2. Readability: draw nameplates without depth test (always on top), as a billboard, with a dark outline and a soft dark backing, and a fixed screen-size feel (scale with distance within limits). The variant (Rare/Elite/Super Elite) is shown by a word or icon plus colour, never colour alone. Enemy bars are red (danger).
3. Performance: one node per enemy, updated only when HP changes.
Unit test: the plate appears on damage and its HP fill matches hp/max_hp.
Check (skill test-scope): unit tests, then a Vulkan screenshot in the field with a pack (tools/sh/render.sh screenshot_field) and a peek crop. Run tools/sh/bench.sh crowd to check the cost.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### H2. Floating health bar above the player

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/player-overhead-bar origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16. If H1 has landed, reuse its nameplate code.

Playtest note: "Floating health bar above head." Read as the player's own bar (enemy bars are H1).
Add an optional small HP bar (and MP bar, if the player has MP) floating over the player creature. It shows when HP changes or is below 50%, and hides when full and out of combat. In co-op (docs/gdd/12-coop.md) it also labels allies. Blue/green means friendly (art README), and there's a numeric or segmented fill, so colour isn't the only signal. Add a GameSettings option "Overhead HP: Auto / Always / Off" (DEFAULTS plus the title options menu, with Sfx.ui). The edge HUD bar stays.
Unit test for the visibility rules.
Check (skill test-scope): unit tests, then render screenshot_camp hurt and peek a crop.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### H3. Floating damage numbers

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/damage-numbers-check origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest note: "Floating damage numbers." These already exist: scripts/combat/damage_numbers.gd (DamageNumbers.show, called from scripts/combat/combatant.gd), filtered by GameSettings "numbers" (default 0 = All). So the playtester either didn't see them in some cases, or found them hard to read.
1. Check which damage sources skip DamageNumbers.show: guns/projectiles (scripts/combat/projectile.gd), relic effects (wind wave, quake ring, split shot, echo), status ticks (burn/poison), field effects, siege heart, and boss parts. Route every player-dealt damage through it.
2. Readability: bigger base size, a stronger outline, crits larger with a "!" and a different shape (not colour only), no depth test, and stacking so fast hits merge (DamageNumbers.merge exists, so check it works for flame ticks).
3. Make sure the setting is visible in the options menu.
Unit test: each damage source above produces a number.
Check (skill test-scope): unit tests, then a field screenshot and a peek crop.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### H4. Compass on the map

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/map-compass origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16.

Playtest note: "There is no compass on the map."
Code: scripts/ui/minimap.gd (_draw, reveal_around), scripts/ui/hud.gd, the full map in scripts/ui/game_menus.gd if there is one, camera yaw in scripts/world/camera_rig.gd.
Add: (1) an N/E/S/W ring on the minimap edge. If the minimap rotates with the camera, the ring rotates with it, and N is clearly marked (a bigger, bold letter plus a tick). If the minimap is north-up, add a small arrow showing camera facing. (2) A compass rose on the full map. (3) Optionally, a thin compass strip at the top of the HUD with markers for the dungeon gate, waystones and revealed events. Never show unrevealed places (Minimap.reveal_around rule).
Unit test for the heading-to-angle maths.
Check (skill test-scope): unit tests, then a field screenshot and a peek crop of the minimap.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### H5. Colorblind mode

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/colorblind origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Follow GDD 16 and docs/art/README.md. Use the research skill briefly for how other action games do colorblind modes (palette swaps vs filters).

Playtest note (Zeph): "Make a colorblind mode."
The game's key signal is red = danger, blue = safe (CLAUDE.md), plus rarity colours, telegraph lanes (gate_siege LANE_RED, attack_telegraph.gd, ground_fx shader, hazard_surface shader), HUD bars and minimap marks.
Do:
1. Add GameSettings "colorblind": Off / Protanopia / Deuteranopia / Tritanopia (DEFAULTS, the title options menu, Sfx.ui).
2. Put every gameplay-meaning colour in one place (a UiStyle palette function, e.g. UiStyle.danger() / safe() / rarity(i)), and have telegraphs, hazards, HUD and minimap read from it. For each mode pick a safe danger/safe pair (e.g. orange/blue for protan and deutan, red/cyan for tritan) and check contrast.
3. Make sure telegraphs also have a shape or pattern cue (stripes, a pulse, an edge ring), so colour is never the only signal (GDD 16 already requires this, so fix any that don't).
4. Don't touch the approved lighting look; this is about signal colours only.
Unit test: every palette entry exists for every mode.
Check (skill test-scope): unit tests, then screenshots of one telegraph and one hazard in each mode (small crops).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 8. Camera and controls

### C1. R3 camera lock behind the character

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/r3-camera origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest note: "Camera lock behind character based on direction with R3."
Code: scripts/world/camera_rig.gd, scripts/player/player_input.gd (ACTIONS, the default pad and keys tables, the rebind list), the title options/controls menu.
Add a rebindable action "camera_recenter": R3 (JOY_BUTTON_RIGHT_STICK) on pad, a free key on keyboard (e.g. Tab or the middle mouse button, after checking for conflicts). Tapping it swings the camera behind the character's facing over about 0.25 s (MoveFeel.smooth, never lerp(.., k * delta)). Holding it, or a GameSettings toggle "Camera follow: Free / Auto-behind", keeps the camera trailing behind the movement direction while moving. The right stick still overrides it. Respect GameSettings camera distance. Check that rig.clear_frame and snap after teleports still work.
Unit test: after recenter, the rig yaw equals the player's facing within a small tolerance.
Check (skill test-scope): unit tests, then --smoke.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### C2. Four weapon favourites and a weapon swap key

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/weapon-favourites origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. This touches saves: call the advisor once on the save shape before writing it.

Playtest note: "Weapon favorites for 4 weapons with weapon swap key reintroduced." A weapon swap existed earlier and was removed (check git log -S "swap" -- scripts/player/ and the GDD history for the old design before building).
Code: scripts/player/player_input.gd (ACTIONS; the pad layout comment: L1 swap spell, R1 use, R2 disk), scripts/player/player_controller.gd (equipping a weapon), scripts/items/equipment.gd, scripts/ui/game_menus.gd (weapons page), scripts/ui/hud.gd, scripts/core/save_service.gd.
Do:
1. Favourites: on the weapons page, mark up to 4 owned weapons as favourites (slots 1–4, shown with a number badge). They're saved; old saves start with the equipped weapon in slot 1.
2. Swap: a rebindable "weapon_swap" action cycles to the next favourite (pad: pick a free button, e.g. D-pad Up, after checking conflicts; keyboard: 1–4 select directly plus Q or another free key to cycle). Swapping is blocked mid-swing and allowed between blows, with a short draw animation and sound (Sfx.play at the draw moment), and the relic auto-swap rule from M7 applies if it has landed.
3. HUD: a small 4-slot strip near the weapon icon showing the favourites and which is active.
Unit tests: cycle order, empty slots skipped, save round-trip.
Check (skill test-scope): unit tests, then --full (save change).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 9. Disks

### D1. Gate Disk as a two-way portal, plus a disk cooldown

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/gate-disk-portal origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. This changes dungeon-run state and saves: call the advisor once on that before writing it.

Playtest notes: "Gate disk doesn't work like it needs to. It needs to actually take you back to the point you used it, like a portal." and "There needs to be a cooldown on disk usage."
Code now: TestArena._on_gate_requested (scripts/world/test_arena.gd) takes a gate_disk and calls _home_with_cover(...): "The Gate Disk carries you back to camp. (The run is over; the Spire resets.)". It's refused while an ambush room is sealed. Disk data: SliceContent DISK_IDS and disk() (scripts/content/slice_content.gd), scripts/resources/disk_def.gd. Return portal: scripts/world/return_portal.gd. Run state: scripts/world/dungeon_run.gd. Save: scripts/core/save_service.gd.
Wanted (defaults decided by the user):
1. Using a Gate Disk in a field or dungeon opens a portal at that spot and takes you to camp. The run does NOT reset: the dungeon's cleared rooms, opened doors, keys and checkpoint are kept. In camp, a return portal (blue, aether-tech look) takes you back to the exact spot (snap_visual after placing). Once you go back through it, it closes. If you take the Realm Portal to a different region, or leave by any other means, the stored return point is dropped and the run resets as before.
2. Still refused inside a sealed ambush room and during a boss fight.
3. The return point survives a save and quit (store the region, dungeon id, position and run state). Old saves load fine.
4. Disk cooldown: a shared cooldown after using any disk (Gate Disk 60 s, other disks 8 s; Tuning.DISK_COOLDOWN dictionary by id). The HUD disk icon shows a radial sweep plus remaining seconds. Pressing during cooldown plays a soft "not yet" Sfx.ui and shows no other effect.
Unit tests: the run state is kept across the round trip; the cooldown blocks; save round-trip of the return point.
Check (skill test-scope): unit tests, then --full (dungeon and save change).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

## 10. Difficulty and progression

### P1. Very Hard mode

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/very-hard origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first. Use the balance-pass skill.

Playtest note: "Add very hard mode."
It already exists in code but is locked: Enums.Mode.VERY_HARD, MODE_NAMES "Very Hard", Tuning.MODE_ENEMY_HP/DMG [1.0, 1.6, 2.2], a loot branch in scripts/loot/loot_factory.gd, and GameMenus.open_modes (scripts/ui/game_menus.gd), which disables it ("after the slice", notes text "Not in the slice yet."). Unlock state: PlayerProgress.mode_unlocked (scripts/creature/player_progress.gd). Design: docs/gdd/10-difficulty.md.
Do:
1. Unlock Very Hard after beating the Spire Leviathan on Hard (mirroring how Hard unlocks), and remove the "after the slice" block. Write proper description text.
2. Check everything that switches on mode handles index 2: Difficulty.enemy_level band shift, the elite and variant odds, the siege HARD_SPEED (decide on a Very Hard value, e.g. 1.35), the boss (Leviathan phases and hazards on Very Hard: GDD 18 says harder modes combine more hazards, so make one visible step up), loot rarity, and Goals and Records.
3. Run a balance pass on Very Hard (Spire-only) and report hits-to-kill and damage taken vs the GDD 09/10 targets. Propose tuning if it's off.
Unit tests for the unlock and every mode-indexed table having 3 entries.
Check (skill test-scope): unit tests, then --full (Hard/mode change).
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```

### P2. +15 bag slots per difficulty

```text
Start with the lean-session and session-sync skills. Then: git fetch origin; git switch -c claude/bag-by-mode origin/main; claim the next free step number (79 or higher). Read CLAUDE.md's standing decisions first.

Playtest note: "Increasing difficulty also increases the amount of inventory slots by 15."
Code: Tuning.BAG_SIZE (60) in scripts/core/tuning.gd, scripts/items/inventory.gd, scripts/ui/game_menus.gd (bag page, counts), scripts/world/test_arena.gd (where the bag size is used), PlayerProgress.mode_unlocked.
Rule (user default): bag size = BAG_SIZE + 15 × (highest mode unlocked), so 60 / 75 / 90. It goes by the highest unlocked mode, not the current mode, so switching back to Normal never leaves items stranded past the end of the bag. Add Tuning.BAG_PER_MODE = 15. The bag page shows the size ("63 / 75"). When a mode unlocks, show a one-time HUD line ("Bag expanded to 75 slots").
Unit tests: size per unlocked mode; an old save with a full 60 bag gains room after unlocking Hard.
Check (skill test-scope): unit tests, then --smoke.
Finish with the verify-and-ship skill. If you stop part-way, write a handoff note.
```
