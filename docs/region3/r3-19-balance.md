# R3-19 balance pass: measured numbers (row closed by the owner; was a handoff note) (step 265, branch claude/r3-19-balance)

No tuning applied. Normal only; Hard, jumps-under-Chill and a repeat set are still open.

## Setup lessons
- Fresh container: run `tools/sh/import.sh` before any Godot script (stale class cache = parse errors, and `hits_table.gd` then hangs).
- `balance_run.gd -- --region aetherworks --at field|dungeon|boss --build <id>` works (one run per build; no Hard phase for regions).
- The stale blast-doors check is fixed (step 315: `--region aetherworks` passes 12/12, the whole field route runs to the siege).
  A full region run takes ~25 min here: `check.sh` gives it `REGION_TIMEOUT` 1500 s, so pass `REGION_TIMEOUT=3000` when the machine is slow.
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

## Laser runs (step 315, R3-24)
Tuned from the pace model (the bot's frame-step walk is ~10 m/s, so its times mean nothing): wall 4 m/s, grades 2.0 / 1.55 / 1.25 x pace.
Still open: a Hard hand run (Splicerling adds in the corridor are unmeasured) and the bot's **80 wall catches and no saved best time on the
Reactor Yard run** (Gardens and Range finish with 0 catches): check whether the bot snags on the belt or the shock grating there.

## Next
Repeat each build 3x, add Hard (needs a region Hard phase in `balance_run.gd`), jump/Chill notes, then decide one lever (e.g. `REGULAR_DMG` for robots or generator-room waves).
