# Handoff: Step 136 - Gloamfen field (plan row 129, Part C)
Branch: claude/gloamfen-field (pushed: yes)   Base: main @ 4bfd409 (merged in at 78ec31a; main has moved since: merge again)
Model/effort suggested: light/medium, because what is left is tuning, a screenshot, docs and a tick.
Parts A (step 131, `--region gloamfen --at field`, check.sh --region), B (step 135, REGION2_KINDS) and the
fail-fast watch (step 137) are already on main. Step 136 is NOT merged.
## Done (verified)
- Map: `tools/gloamfen_map.py` (source; prints rows and a reach check) -> `GloamfenField.MAP` (47x47, glyph key in the script docstring). Real field in `scripts/world/gloamfen_field.gd`: Stilthome (Scout Wren, stone `h`, cleansing shrine), loop, packs by cell (`PACK_AT`), idol guard packs (`GUARD_AT`), toxic pools/spore traps/roots (Bind rule via `_roots_ok`), 5 blooms, 5 chests, Leechling nest (3 `EggCluster`s armed within 9 m + Hexlantern), events (8 spots), hunt kinds override, gate door (locked, row 130 opens it), gate waystone `w`, causeway `k` (walls + hidden planks until 3 idols lit).
- `GloamfenCourses` (4 courses, `SITES`, `RAMP_BASE`): lily, roots, caps pass `validate()` and `shape_issues()`; dead-tree is optional (4.2 m hops, out and back). `BloomIdol`, `FenWall` (withers its way home).
- Shared edits: `FieldArea` (gate_door/siege/extra_waystones members, `k` water without wall, `hunt_kinds()`, `_nav_blocked` uses `walkable`), `TestArena` (field typed FieldArea, siege-less region branch, extra waystones), `RegionDef.gloamfen()`.
- `tests/unit/test_gloamfen.gd` + bot `_report_region`: unit 860, 0 failures. Last two `check.sh --region gloamfen` runs: 15 PASS, 0 FAIL (first); second was killed at handoff (result unseen). Earlier runs flaked, see below.
- Bot fixes in `tests/smoke_arena.gd`: skips `e.buried` targets (Rootstalker ridges can't be hit), waits beside a buried one, sweeps stragglers before ending; `_on_course()` makes `_walk_to` go straight on pads; actions `stone`, `nest`, `idol`, `causeway`, `walk`; Gloamfen event list; stall dump shows enemies, events and jump state.
## Not done / rough
- Flakiness: runs sometimes stall at jump links (lily s2->s3 / roots log->pad were the culprits; both courses were redrawn axis-aligned, last tried once, passing) or leave one buried Rootstalker alive. Run `check.sh --region gloamfen` 3x; fix what `FAIL stalled` / `left alive` lines say.
- `REGION_CAPS["field"]` is 480 game s; the full route takes about 380 s wall, 50k frames: confirm the cap holds, else raise it.
- Not run: `check.sh --smoke` (must prove region 1 unchanged), the Vulkan vista screenshot (add a Gloamfen view to `tools/screenshot_field.gd`, look with `peek.py`), `bench.sh` scenario, `docs/gdd/09` Gloamfen section, plan row 129 tick, `docs/PLAN-region2.md` note on the final map (pools/dead-tree pool is rows 32-36).
- Deviations to note in the plan: Cap Run has no fork (straight caps then a vent); Stilthome's stone only travels home; idol return is a root wall that withers (the spoke can't be skipped).
## Decisions already made (don't reopen)
- Pools are open `f` cells (not `~`/`v`: those wall every jump); `JumpCourse.set_pool` gives the water. Causeway `k` cells are water with no wall until the third idol.
- Advisor consulted once (layout): re-letter glyphs, keep `M 1-4 P S` free for row 130's siege, pack recipes by cell not reading order, second waystone with its own id.
- Gloamfen is `listed = false` in the Realm Portal until the last region step.
## Next
1. `git switch claude/gloamfen-field && git fetch origin && git merge origin/main`, `tools/sh/import.sh`, then `tools/sh/check.sh --region gloamfen` x3.
2. `check.sh --smoke`, one `screenshot_field` vista of Gloamfen, GDD 09 + plan row 129 tick + a short note, `branches.sh --overlap`, merge to main per `verify-and-ship`.
## Start with
Skills: lean-session, session-sync, field-area, jump-course, test-scope, verify-and-ship. Check: `--region gloamfen`, then `--smoke` once.
Tools: `tools/gloamfen_map.py`; `python3 tools/gloamfen_map.py | grep '^\s"'` regenerates MAP rows. A scratch course check: build `GloamfenCourses.build(key)` and print `validate()`/`shape_issues()`. `jump_gallery.gd -- - cross gf:<key>` is NOT wired (my edit was reverted: the gallery start/ramp makes the bot fall at link 0); use the field run.
