# R3-19 balance pass: measured, not finished (step 265, branch claude/r3-19-balance)

No tuning applied. Normal only; Hard, jumps-under-Chill and a repeat set are still open.

## Setup lessons
- Fresh container: run `tools/sh/import.sh` before any Godot script (stale class cache = parse errors, and `hits_table.gd` then hangs).
- `balance_run.gd -- --region aetherworks --at field|dungeon|boss --build <id>` works (one run per build; no Hard phase for regions).
- `--at field` ends on a stale check, `aetherworks: the blast doors know they have power` (`tests/smoke_arena.gd:3203`, expects
  `GATE_POWERED`), so a field run stops there. Fails on main, unrelated to balance. Fix the check before relying on `--at field`.
- `--at dungeon --build cindrel_crit` also failed `Patient Nine fought in its pen and ran the pipes (0 runs)` once (bot variance?).

## Numbers (1 run each, Normal; share of real max HP taken; skilled = the GDD 09 target player)
| run | field | field ambush | worst Crucible rooms (skilled) | would-be KOs skilled |
|---|---|---|---|---|
| none (random gear) | 703% | 164% | gen2 184%, lab2 113%, reactor/gen1 ~105% | 4 field |
| cindrel_crit | 454% | 71% | gen1 134%, reactor 61% | 2 field, 1 reactor |
| cindrel_tank | 86% | 33% | (dungeon not run) | 0 |
- Region 1 accepted baseline is ambush skilled ~45-51%; Crucible rooms run 2-4x that on `none`, 1.5-3x on crit. Gen1/gen2 (generators) and field are the heavy spots.
- Arrival: Hollow clear gives Lv 41-42; Grounds enemies 38-43 (player Lv 36 at the field's first area: the bot, not a fixture value); Crucible 38-44, boss 44 on Normal.
- Specimen Zero: bot fight 61 s (boss run, player Lv 52) vs Matriarch 70-90 s. Hits to kill: Zero 143, Patient Nine 47, Custodian 142.
- Region 2 not measured here (no table stage past Gloamfen entry; `hits_table` prints 0 below minimum).
- Build spread is the finding: tank vs random gear differ ~8x in field damage. A retune would trade one against the other; needs the advisor/owner.

## Next
Fix the stale blast-doors check, repeat each build 3x, add Hard (needs a region Hard phase in `balance_run.gd`), jump/Chill and laser notes, then decide one lever (e.g. `REGULAR_DMG` for robots or generator-room waves).
