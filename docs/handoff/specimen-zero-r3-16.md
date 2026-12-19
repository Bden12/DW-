# Handoff: Specimen Zero 1 (step 247, plan row R3-16)
Branch: claude/laughing-cori-2obu9o, merged to main 19 Dec 2026 (with Patient Nine; specimen_zero.glb rebuilt from the current rig)
A stray claim-only branch `claude/specimen-zero-r3-16` repeats the step 247 claim: the owner deletes it on GitHub.
## Done (verified)
- `SpecimenZero` (scripts/enemies/specimen_zero.gd) in arena M: flare → sweep (low turn, tall turn with a gap ring) → vent;
  lunge (lane + slam + shock puddle, or pinned); break gauge; emitter array; phase 2 Breach (coolant vent lines, 2 rails,
  4 prisms bending the sweep into the receiver → long vent; broken array: the south emitter's chain). GDD 18 "Specimen Zero".
- Model: tools/blender/build_creatures.py `specimen_zero` (31k tris, `Hips__core`, `Hips__array`), rig `_r_specimen_zero`,
  hitbox audit 0 flagged, sheet + filmstrip in docs/art.
- Checks: unit 1300 tests, 0 failures; `check.sh --region aetherworks --at boss` 6 PASS (fight 79 s, immortal bot).
## Done since: step 258 (R3-17), 19 Dec 2026
Meltdown, repair drones, Zero Core, goals, records, evolution reqs, `tools/boss_hits.gd -- boss=zero`, the stand-and-hit
bot (`check.sh`-free: `smoke_arena.gd -- --region aetherworks --at stand`) are in; see GDD 18 "Specimen Zero". Open for
the owner / R3-19: with step 260's x1.2 the sweep and slam cost 19% / 22% of max HP on Normal (28% / 31% on Hard), under D12's third on Normal.
## Was not done at step 247 (R3-17's row)
- Meltdown (phase 3), repair drones, rewards (Zero Core, array's extra roll, first-clear Epic), uniques, records, goals,
  evolution reqs; `tools/boss_hits.gd` for Specimen Zero and the stand-and-hit bot (D12 "a third of max HP a hit").
- Known gap: the Breach's floor is vent lines, not raised platforms over a pool (rails are a safe crossing, not the only one).
- Boss sounds reuse `bulwark_clank`, `pipe_charge`, `lev_roar`, `steam_hiss`, `shock_*` (an sfx pass can give it its own).
## Merging main later (expect conflicts with R3-15 Patient Nine, claude/amazing-clarke-yy11bv)
- `tools/blender/rig.json`: don't hand-merge; take either side, then regenerate with
  `$GODOT --headless --path . --script res://tools/export_rig.gd -- res://tools/blender/rig.json`.
- One-line or same-spot inserts, keep both: `ModelLibrary.IDS`, `build_creatures.py` BUILDERS (after voltoad),
  `anim_sheet.gd` (before thornwarden), `scope.py` RULES/CASES, `enemy_moves.gd` CONTACT/HOLDS tails, the enemy-kind
  skill's traps sentence, `smoke_arena.gd`, `test_arena.gd` (`_on_enemy_died` match), `crucible.gd` (rooms list).
- Then `tools/import.sh`, `check.sh`, and rerun `check.sh --region aetherworks --at boss` after the merge.
## Start with
Skills: lean-session, session-sync, enemy-kind, verify-and-ship. Shot: `tools/sh/render.sh screenshot_zero out.png breach`.
