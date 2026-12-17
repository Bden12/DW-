---
name: test-scope
description: Pick and run the narrowest ShardFall check a change needs (unit tests, quick bot, --spire bot, full playthrough, balance runs) and read the results. Use before any bot or balance run, when iterating on dungeon, enemy or balance changes, or to test something faster.
---

# Test scope: run only what the change can affect

A full bot run replays camp, the whole field, the Spire, the forge, evolution, saves and Hard
(about 10-15 minutes). Most changes touch one of those. Run the narrowest check that covers the
change while iterating, and the wider one once, at the end, before merging.

## The ladder
| What changed | While iterating | Once before merging |
|---|---|---|
| Docs, text, tests, tools | `tools/sh/check.sh` (unit tests) | same |
| Camp, menus, HUD, field, field packs | `check.sh --smoke` (camp + field, stops at the Spire gate, ~2 min) | same |
| Spire rooms, waves, hazards, secrets, bosses, enemy stats | `check.sh --spire` (the Spire alone, ~4 min) | `check.sh --full` |
| Region 2 work (Gloamfen field now; siege, dungeon, boss as their rows land) | `check.sh --region gloamfen [--at field|siege|dungeon]` (unit tests + the bot starting straight in the region; `--at siege` ~3 min, `--at dungeon` (Blightroot Hollow) ~5 min, the whole route ~8 min) | `--smoke` once (region 1 unchanged), and `--full` before a region-wide merge |
| Forge, evolution, saves, Hard, anything spanning areas | `check.sh --full` | same |
| Enemy HP, defence, player damage, weapons (hits to kill) | `tools/hits_table.gd` (seconds) | a `--spire` balance pass |
| Enemy counts, damage, cooldowns (how hard a room is) | `balance_run.gd -- --spire` ×3 | `balance_run.gd -- --full` ×3 |

`check.sh` starts the unit tests, the bot and the title bot together (separate save files), so a
run takes as long as its slowest part, not the sum. A red unit test no longer stops the bot: read
the unit line first and discard the bot result if it is red for a reason you are about to fix.
Never start `--full` while iterating; use the narrowest row of the ladder until the last run.

## SMOKE_TIME_SCALE: a faster bot while iterating
`SMOKE_TIME_SCALE=3 tools/sh/check.sh --smoke` runs the game 3x faster: the quick run took 2m33s
against 4m37s at 1x, `--spire` 5m30s -> 2m57s, `--full` 10m32s -> about 6m; all green (`--full`
103 PASS). Higher is no faster (6x took 2m31s): physics still ticks 60 times per game second, so
only the per-frame cost shrinks. The bot re-applies the scale every frame because player hitstop
resets `Engine.time_scale` to 1.0 after each hit. Larger steps may let the bot slip past hazards
or telegraphs it meets at 1x and the damage-per-room numbers differ a lot, so use it as a pre-check
while iterating, never for balance, and run the check that decides a merge at normal speed.

## Debugging the bot, balance runs (in `more.md`)
Read `more.md` when a bot run fails in a way its log doesn't explain, or before a balance run (skill `balance-pass`).

## --spire: the dungeon on its own
- `tests/smoke_arena.gd -- --spire` loads the player as a full run walked into the Spire (level,
  gear, disks, tech): this machine's `user://bot_spire_entry.json` (`SmokeArena.SPIRE_ENTRY`) if a
  full run wrote one, else the committed `tests/fixtures/spire_entry.json`
  (`SmokeArena.spire_entry_path()`). So `--spire` works in a fresh container with no full run.
  It goes straight to the region, through the gate, and plays the Spire route; only the dungeon's
  checks are reported (`SPIRE_CHECKS`). `hits_table.gd` and `boss_hits.gd` use the same fallback.
- A full run (`--full`, or a full balance run) writes the machine's entry as it leaves the field.
  **Refresh the fixture** when the field, the player's growth or loot changes, so it stays a fair
  picture of who walks in: run `check.sh --full`, then
  `cp ~/.local/share/godot/app_userdata/ShardFall/bot_spire_entry.json tests/fixtures/spire_entry.json`
  and commit it. (A stale machine entry shadows the fixture: delete it to test from the fixture.)
- A field change can't be checked with `--spire`; a Spire change can't be signed off with
  `--smoke` (it stops at the gate).

## --region <key>: a later region on its own
- `check.sh --region gloamfen` runs `tests/smoke_arena.gd -- --region gloamfen`: the bot loads
  `RegionDef.entry_fixture()` (`tests/fixtures/<key>_entry.json`, a player as they arrive after the
  previous region's boss: Lv 11, Spire cleared, region 1's stone and siege done), travels straight
  into the region (no camp, no region 1) and reports only that region's checks (`_report_region`).
- `--at <point>` picks the start (`REGION_STARTS` in the bot: `field`, and `siege` for Gloamfen: the three idols
  lit, the causeway up, the player at its end, about 3 min, 9 checks). A row that adds a
  part (dungeon, boss) adds its point there plus what the bot does from it; an unknown point
  fails loudly. An unfinished region has `RegionDef.listed = false` (off the Realm Portal).
- **Fail fast (step 137):** every bot run now fails with `FAIL stalled in <phase> at waypoint <n> (<pos>):
  <chasing>; nav <nav>` after 60 game seconds with no progress (`_progress_watch`: no 1 m closer to the
  waypoint, no enemy near it losing HP or dying, no phase or waypoint change, no menu or pause).
  Boss fights, siege waves and a log's pause all show one of those, so they don't trip it. A
  `--region` run also has its own cap by start point (`REGION_CAPS`: field 1800, siege 900, dungeon 1500 game s; raise it when a
  route grows) and `check.sh` kills it after 900 s (the whole Gloamfen route takes about 8 min). A deliberate unreachable waypoint failed in about 2 min.
- `--region saltmere` is still region 1's normal run (no fixture).
- Refresh `gloamfen_entry.json` the way the Spire one is (below) when the player's growth changes.

## Hits to kill: work it out, don't count it
`$GODOT --headless --path . --script res://tools/hits_table.gd` puts the player's weapon hit
(`DamageCalc.physical`: weapon attack + STR, tech, the swing's combo multiplier, the enemy's
defence and resistance) against every regular kind's HP by rank, at the stages that meet them:
the starter kit at Lv 1 and 3, the Spire entry save at its level and at Lv 13, and Hard's start.
It flags any below the GDD 09 minimums (weak fodder 2, the rest 3, Elites 8, on the strongest
combo swing without a crit). Tune `Tuning.ROLE_HP` / `KIND_HP` / `VARIANT_MULTS` against it, then
confirm how rooms feel with a balance pass. It needs the Spire entry save for the Spire stages.

## Rules that save time
- Run a bot once per change set; batch edits first. Start it in the background and wait for its
  own completion notice; never attach a second watcher.
- Read the summary lines (`check.sh` prints failures and counters); grep logs, never cat them.
- The bot is immortal in the dungeon: KOs in the report are simulated from the damage it took.
- The unit runner calls every test in one frame: a node a test adds to the tree must be `free()`d,
  never `queue_free()`d, or it stays for the rest of the run (step 161: a leftover enemy at the origin
  broke `test_gun_aim`'s raycasts). Failures in another file after yours? Suspect a leftover node.
