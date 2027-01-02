---
name: balance-pass
description: Run and read an EvoShard balance pass (hits to kill, Spire-only or full runs, report vs GDD 09 targets, a small tuning diff). Use after changing enemy HP, damage, cooldowns, counts, weapons or waves, or for "is it balanced / too hard / too easy".
---

# Balance pass

This skill runs and applies a pass. For a second opinion on what to change, or whether a target is right at all: `balance-director` (skill `studio-review`).
Pick the narrowest run (ladder in `test-scope`) and do not tune from one run: bosses swing a lot.
Suggest a lighter model and low effort for the run and the reading; use the advisor only if the
numbers contradict the design, or the change risks saves or the boss/dungeon rules.

## 1. Cheap first: the table (seconds)
`$GODOT --headless --path . --script res://tools/hits_table.gd` works hits to kill out from the
damage formula. Minimums: weak fodder 2, other regular kinds 3, Elites 8 (strongest combo swing, no
crit). Tune `Tuning.ROLE_HP` / `KIND_HP` / `VARIANT_MULTS` / `Tuning.REGULAR_DMG` until it prints 0
below minimum. Its last two stages are region 2 (the Gloamfen entry fixture vs `Encounter.REGION2_KINDS` at the plain
and the mode-raised floor). Enemy HP or defence changes need nothing more than this while iterating.

**Is a stage right for the build people bring?** (step 369, GDD 22 "Build progression") `$GODOT --headless --fixed-fps 60 --path . --script res://tools/power_table.gd`
(45 s; `-- form=magmaul`, `kind=tank`, `stage=hard` for one stage in seconds, `save=<file> at=skyreach`; `-- spells` = weapon against spells) prints kill times and blows survived per stage for a thin, expected and strong build.
Start there for "too easy / too hard" after region 1, and judge a change on all three tiers, never on one save. The builds are data in `tools/build_stages.gd`; after editing
`expected`, run it with `-- write=fixtures` (the later regions' bot starts). Numbers in GDD 09 from before step 369 used the starter kit there: don't compare across.

**Is a pack too light or too heavy?** (step 396, GDD 08 Threat points) `Encounter.recipe_points(id)`, or play them all with `tools/threat_table.gd -- packs seeds=4`
(about 10 min; background): cost should sit near 0.9% × points². Without `packs` it measures the kinds themselves (`-- secs=45 seeds=5`, 6 min; `variant=1..3`).

## 2. Runs: the bot that plays (step 598; background; one watcher)
```
. tools/sh/env.sh
python tools/balance_batch.py run name=before seeds=6 jobs=3 hands=skilled        # new|average|skilled; args="--spire --normal-only --stage hard" for other runs
python tools/balance_batch.py run name=after seeds=6 jobs=3 hands=skilled         # after the change, under a new name
python tools/balance_batch.py compare a=before b=after                             # paired by seed: UP, DOWN or noise
```
- It walks with the stick at the player's speed, pays MP, and steps out, parries and guards with real buttons, late and with mistakes (`tools/human_hand.gd`, `SKILLS`). Damage and falls are real: no odds and no `BOSS_CARE`.
  Warning lengths, mark sizes, attack spacing and the parry window all count here; to the old bot they are invisible. Its skill numbers are assumptions until they are fitted to real play: trust **differences** more than levels.
- `hits[area].why` in a run's line says why each hit got through ("mark: no time", "blow: parry mistimed"). "no warning" or "mark: none on it" growing = the hand can't see something new: teach it (`_see_*`), don't tune. `HANDLOG=1` prints every hit.
- `--seed N` repeats a run blow for blow from a committed save (`tests/fixtures/balance_spire_entry.json`). Two runs of a seed whose `track` differs: something in the fights took its dice or clock from elsewhere (use `Sim.dice()`, `Sim.reseed`, `Sim.roll()`, `Sim.share()`, `Sim.between()`, `Sim.ms()`; an effect's own throttle too, never an instance id as a seed);
  check a change to this with whole runs of several seeds, twice each: the splits step 603 found came after 3 to 10 minutes;
  `TRACK=1` prints a mark each second, so `diff` finds the moment.
- Its numbers don't compare with the old bot's, below and in GDD 09 before step 598.

### The owner's own fights (step 603)
```
python tools/fight_fit.py show                  # what their fights cost, place by place, and every boss (place= mode= narrow it)
python tools/fight_fit.py fit                   # their hands -> tools/fitted_hands.json
python tools/balance_batch.py run name=me hands=fitted     # then compare its levels with `show`
```
- `FightLog` writes a line a fight to `user://fight_log.jsonl`, only on a PC with the empty file `user://fight_log.on` (the owner's; "only run it on my PC"). Never make that file from the game, a menu or a build.
- The bot is watched by the same log (`--fight-log <absolute file>`), so the two are measured alike. New measure: add it in `FightLog` and `measures()`, then `train` and `learn` again (they say how far off each number is).
- The log only looks. A seeded run must print the same `track` with and without it.

### The scorecard and the tuner (step 621): start here for "is it balanced"
```
python tools/balance_card.py                         # Normal and Hard Spire against their targets; sets=normal,hard,very_hard,gloamfen,aetherworks for more
python tools/balance_tune.py run name=<n> sets=...   # looks for small number changes, proves them on new seeds, writes .logs/lab/proposals/<n>/proposal.md
python tools/balance_lab.py stop                     # the owner wants the PC: ends it within seconds, the same command carries on later
```
- **The owner's latest words win** (AGENTS.md, step 712). Asked for "harder", no target, drift line, cap, test or plan default holds it back: reach what they asked, then set those lines to the new numbers and name them. Missed it? Say so and leave it open; never move the goal to the result.
- **Falls are no target.** The card prints them; use them to find faults (killed from full health again and again, dozens in one room), never to call a fight hard enough or to drop a change that made it harder.
- Targets are `tools/balance_targets.json`. `owner` lines are goals; `stands` lines are how the game measured, guards the tuner may not cross and never a reason to change anything.
  Only the owner makes a goal: change `want` or `from` when they say so, with their words in `note`. After a change they accepted, set the `stands` lines it moved to the new numbers.
- **The tuner proposes, the owner decides.** Show them `proposal.md` in plain words and wait for a yes; only then `balance_tune.py apply name=<n>`, checks, GDD 09, merge. The standing
  permission to merge does not cover a proposal. NOT PROVEN is an answer too: don't rerun with other seeds until it passes.
- Levers are `tools/balance_levers.json` (`test_step621.gd` checks every pattern still fits). The modes' multipliers, level leads, waves and layouts are not in it on purpose. A goal no lever moves far enough
  is a design question for the owner. `reach=` widens how far a number may go from the game's own (0.20); say so when you used it.
- A run is remembered by a hash of the game's files, so any edit to `scripts/`, the bot or a fixture means playing again: settle the code first, then measure. A run takes 6-10 min, nine at a time.
- After changing the search: `balance_tune.py selftest all` (a made-up game with known faults): it must never prove a wrong change.

- **After a new hazard, check the hands see it** (step 687): much damage under `why` as "floor" or "mark: none on it" from the new thing means blind, not hard. Four of playtest 6's hazards read up to twice too high until taught
  (`_see_marks`, `_mind_the_beams`, `_mind_the_curtain`). Give the taught hand to the "before" copy (a `git worktree`) too.
- One boss, a minute a run: `balance_run.gd -- --hands skilled --seed N --region <key> --at <boss> --normal-only`. The Wickgulper: `tools/gulper_hands.gd`; the Swarm trial: `tools/swarm_hands.gd`.

## 2b. Runs with the old bot (compare with GDD 09's older tables only)
It runs at 11 m/s, never defends, casts for free, and takes the skilled player's odds off afterwards. **Always pass `--fixed-fps 60`**: its speed follows the frame rate.
```
. tools/sh/env.sh
for i in 1 2 3; do $GODOT --headless --fixed-fps 60 --path . --script res://tools/balance_run.gd -- --spire > /tmp/run$i.log 2>&1 & done; wait
python3 tools/balance_report.py /tmp/run*.log
```
- `--spire` judges **Normal** only (its Hard run has no forge or evolution, so Hard reads far high).
  `--full` is needed for Hard and field numbers. Bosses: 6 Spire-only runs (two batches of 3).
- `--spire` starts from this machine's last `--full` entry, else the committed `tests/fixtures/spire_entry.json`.
- Sanity first: the "Normal run" time must not be -1 and Normal rooms (`N:a`…) must appear.
- Grep the report; never paste a raw log. `tools/boss_hits.gd` prints each boss blow's size.

- **Hard:** `--spire --normal-only --stage hard[:thin|strong] [--line magmaul] [--lv N]` (also with `--region`) starts the bot as that `BuildStages` row in its mode
  (step 385); the old Hard run after a Normal Spire uses a starter kit, ignore it. The report's `N:` rows are then Hard's.

- **Very Hard, Nightmare:** same, `--stage very_hard` / `nightmare` (regions: `--lv 88-94` / `99`). `BIG BLOW` lines name the attacker, rank and traits behind every
  blow of 35%+ of max HP: read them before tuning a room that spikes (it is nearly always a random Super Elite). `tools/special_hits.gd` prints that share per stage in seconds.

- **Aether Faults:** `python3 tools/fault_ceiling.py set=builds|sides|check kits=omega` (step 407) plays whole Faults with finished builds and works out the tier where each runs out
  of clock; background, 10-20 min a set, reruns skip what is in `.logs/ceiling.jsonl` (delete it after a tuning change). GDD 09 "The Aether Fault ceiling".

- **The Lantern Deep:** `tools/deep_table.gd -- fights` and `-- economy` (step 484, side by side, a minute): kill times, blows, both bosses, pack points, deepglass by depth and mode. GDD 20 "Balance pass".

- **Shards (step 573):** `python tools/shard_income.py run seeds=2 jobs=5` plays every region part on Normal and Hard with soft enemies (`balance_run.gd --soft 0.25`, about 50 min in the background), `report` prints pay by source,
  `fill [cost=.. climb=.. share=..]` how fast both trees fill (try a price there first, in a second). Field Elites swing a run by a third: `tools/shard_census.gd` gives the mean pay a body (save its CENSUS lines as `.logs/census.log`). A tree has
  28 nodes a player can own, not 31 (hubs are either/or). After a price change: `power_table.gd -- write=fixtures`. In Git Bash an argument like `only=/field` is turned into a Windows path: leave the slash out.

- **The extra enemy (step 570):** `balance_run.gd` and `siege_run.gd` take `--extra 0` for without it; `parry_audit.gd`, `fault_ceiling.gd` and `benchmark.gd` take `extra=0`.
- **A region's field on Hard and up:** add `--no-siege`. The default bot chases at sieges, loses them over and over and swamps the run.
- **Gate sieges:** `tools/siege_run.gd -- --region saltmere|gloamfen|aetherworks --at siege --stage <row> --lv N` (step 429; `--headless --fixed-fps 60`, 6 side by side, ~3-6 min each), then
  `python3 tools/siege_report.py <logs>`: length, waves, leaks, sap, lane jams, heart phases. Try a change without touching the game: `--rejoin`, `--heart-hp K`, `--siege-lv N`. Keep the default `--bot hold`:
  `chase` runs off after stray packs and lets columns past, which first read as "Hard is never won". Numbers: GDD 19 "Siege measurements".

- **A player who can die:** `python tools/hard_pass.py set=fields|royals|overload [dungeons= kits= levels= seeds= jobs=]` (step 431; background, hours for a whole set; `set=report` reads) plays fields, Royals and
  Overload with `balance_run.gd --person`: real HP, falls counted, `--wall 5` ends a run at five falls in one room. Reruns skip what is in `.logs/hard_pass.jsonl`; delete it after a tuning change.
  A run that takes 3x its siblings is a fault, not a number: read where the bot stood before counting it (two of three such causes were game bugs, steps 443 and 456).

## 3. Read it against the targets (GDD 09: Balance pass, Balance model, Boss balance)
- Targets are for the **skilled** player (dodges, guards, parries); the plain dodger and the bot
  (never dodges, immortal in the dungeon) are the floor and ceiling.
- **The old bot's Normal baseline (GDD 09 step 235, 18 Dec 2026), for comparing only**: the owner has asked for harder since (step 651). Skilled
  A 45%, B 45%, C 51%, trial 34%, boss ~630% at a person's pace (`PERSON_PACE`); 0-2 disks;
  tech ~160 after the Normal clear. Above it is no fault. A mode's start is judged against the END of the mode before (step 728, GDD 09; targets `*_step`), by the same build: `--region skyreach --at citadel|orrery --stage hard --in 0` against `--spire --stage hard`. Rooms count as everything outside the boss rooms (`outside N:boss N:sluice`, step 738). Judge a boss change by whole runs: alone, +75% HP read 1.16x, in whole runs 0.75x, as the player arrives levels higher.
- The bot's hits to kill run about twice the table's; use the table for minimums, the bot for feel.
- A single number off by under ~15% from three runs is noise. Change one lever at a time.
- Anything needing a new design (a room's layout, a boss's phases) is not tuning: stop and tell the user.

## 4. Propose, apply, record
1. State the finding in one line per room ("Ambush C: skilled 70% vs 51% accepted").
2. Make the smallest diff in `Tuning` / the room's wave list (enemy count in a wave +-1, one multiplier, one cooldown; each move at most about 15-20%), not a new mechanic (the owner asked for a size? That size, in as many steps as it takes). Changes to saves, the boss rules or Hard's scaling are not tuning: ask first.
3. Batch the edits, then rerun only the affected check (table, then one batch of 3) and compare to the previous medians. Two reruns that don't converge: stop, report the numbers, ask the user. Before merging, the run `tools/sh/scope.py` names once (`test-scope`; `--spire` for Spire numbers).
4. Record the new medians in a short GDD 09 "Balance pass (step N)" subsection (table of before/after medians, the changes with their values, "still open"; under about 20 lines), like the earlier
   passes, and tell the user what moved. Then `verify-and-ship`.

## 5. Builds (step 183, GDD 22 "Build variety")
- `--build <id>` on `balance_run.gd` / `smoke_arena.gd` puts a `BuildPresets` kit on the player: `cindrel_crit|parry|burn|tank|caster|storm|plague|executioner` (full kit; the last three also swap in their armor),
  `..._early` (Normal-entry kit), `..._probe_etree|echip|arm|chips|perk|relic2` (one piece). `none` = old baseline. `--normal-only` ends after Normal.
  Run **at most 3 bot runs at once** (more distorts the room numbers). Compare: `python3 tools/build_compare.py logs...`.
- Armor: `power_table.gd -- armor part=1/3` ... `3/3` side by side (over a minute; `only=Siege,Bloodrust weapon=Rifle play=mix hp=0.35 boss` narrow it). Kinds carry different element chips: compare kits with the same one.
  Core and board pairs: `armor pairs` (each pair with 0, 1 and 3 key-stat rolls), `pairs=bare`, `pairs=all` (36), with `play=charge form=magmaul boss` (a Longblade's charged play does half its plain damage), `chips=power`, and `foe=guard|parry` (a blow every 3 s; "lost" = HP lost a minute).
- Guns: `tools/gun_table.gd -- guns weapon=Rifle arm=sight stage=hard` (one gun a run, side by side, 1-5 min; `pieces ... part=1/4` = each Flarelock node alone). `power_table.gd` never aims and its enemies never die.
- Casters: `power_table.gd -- spells form=ashveil weapon=Staff|Wand relic=<id> [without=pillar]`: measure every relic and spell choice, the default kit is not the best one (step 543). Its enemies never hit back, so barriers never break there and MP regen never stops.
- Alone-numbers: `tools/build_table.gd` (damage, sustain, uptime per piece), `tools/tree_cost.gd -- build=<id>` (price), `tools/distort_income.gd`.
- The bot only plays Cindrel with whatever weapon it picks up; small kits drown in that noise, only full kits show. Judge room/boss targets on `none`.

## Lessons
- **Many fights in one world distort each other (step 509).** A hit's freeze sets `Engine.time_scale` for everyone, and `Reactions` paused by the wall clock: `power_table.gd` read builds 1.5-1.9x
  too weak for 140 steps. A tool like it undoes the freeze after timers (its `_thaw`) and sets `Reactions.clock_override`; prove it by running one cell alone and getting the same number.
  Bot runs with `--fixed-fps` play faster than the wall clock too, so they probably see too few reactions (not measured).
- **Regions (step 343):** `balance_run.gd -- --region <key> --at <point>` reports one dungeon or boss (`skyreach`: `sun|moon|star|orrery`;
  `aetherworks`: `dungeon|boss`; no `--at` = the field). The report's `econ` XP is the arrival maths: kill XP is `ENEMY_XP_PER_LEVEL x level x reward_mult`, so
  chain the XP from the last measured level (fixtures and the `--at boss` starts force a level). `boss_hits.gd -- boss=<royal|sovereign>
  lv=N chips=N res0` stages a measured level, N Beta resist chips per element, and no form resistances. Compare bosses on
  the same footing (same player level, same resistances); bot times include adds and gates (Zero's Elites).
- Enemy density up means damage taken up; fix with `REGULAR_DMG` before cutting enemies.
- Never delete a failing balance assertion to get green; change the target only with a reason in GDD 09.
