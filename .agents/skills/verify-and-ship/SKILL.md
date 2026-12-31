---
name: verify-and-ship
description: Verify and ship an EvoShard change: unit tests, the bot run it needs, Vulkan screenshots, shrinking PNGs, docs, commit format, merge to main, push and check the push. Use when finishing any step of work, before reporting it done.
---

# Verify and ship

## 1. Checks (all must pass; report the real numbers)
- `tools/sh/check.sh`: unit tests, which must end `N tests, 0 failures`, or say `skipped` (these exact game files already passed: that counts as green). It exits 1 on any failure.
- Pick the bot run by what changed (the user's rule: don't run more than the change needs):
  (the `test-scope` skill has the full ladder, including `--spire` for iterating on the dungeon)
  - **Text, docs, tests or tools only**: `check.sh` alone (docs and skills alone skip the unit tests too).
  - **Gameplay or menus** (HUD, menus, player, enemies, items, field): `tools/sh/check.sh --smoke`, the quick
    bot. It shops, opens every menu, plays the whole field (packs, events, chests, blooms, waystone), walks
    through the gate and stops once the Spire has loaded; then the title bot. A few minutes.
  - **Anything else**: the run `python3 tools/sh/scope.py` names: `--spire` (Spire rooms, bosses,
    secrets, enemy code), `--late` (forge, evolution, saves, Hard, hazards, elite traits),
    `--region <key>` (regions 2-3, which `--split`/`--full` never play), `--split` (smoke, spire and late
    side by side, ~5 min) when region-1 changes span two of those. `--full` (~14 min) only for its
    FULL_ONLY_CHECKS (the hook blocks a wider run; `FORCE_CHECK=1` overrides).
  - Run either in the background: `tools/sh/check.sh --smoke > .logs/check.log 2>&1 &`. Logs live in the worktree's own git-ignored `.logs/` (`$SF_LOGS`, set by `tools/sh/env.sh`; the run prints their paths last), never a fixed `/tmp` path: on Windows every worktree shares one `/tmp`, so parallel sessions read each other's results (step 359). Run it once, and wait for it with the background job's own completion notice; never attach more than one watcher or leave an open-ended one such as `tail -f` running after it finishes.
  - Every check must PASS, and the logs hold no `ERROR` line: `check.sh` fails on any engine error, script error or
    `ORPHAN` (step 389). None is noise: find what the code did. To see which script line caused one, run the game from
    the editor (Debugger > Errors), or `INTERP_AUDIT=1` for `[Physics interpolation]` warnings (`tests/interp_audit.gd`).
  - The bot walking in place prints `stalled at waypoint N, bot at …: <what it is after>; nav …` every
    20 s, and at the frame limit `timed out …` dumps every room's state and the enemies left. A sealed room
    with one enemy alive far off while the bot pushes at its gate was a leashed enemy (sealed-room enemies no longer
    leash). Stalls are often random: run 3 full runs at once to catch one.
- If a test fails because the design changed on purpose (e.g. part counts after the Blender models), update the test so it checks the new rule, and keep a reason in the test. Never delete a check to get green.
- New behaviour gets a unit test (`tests/unit/test_stepNN.gd`; every `test_*` method in `tests/unit/*.gd` runs automatically) and, if it is player-facing, a smoke phase in `tests/smoke_arena.gd`.
  Each test has a 1/60 s frame of its own: a test that steps a body with no floor under it sets `axis_lock_linear_y`, or it falls (step 389); nodes a test builds go through `own()`, or they are reported as `ORPHAN`.

## 2. Look at it (Vulkan only)
- Field views: `tools/sh/render.sh screenshot_field <view> out.png [ink toon]`. Views: vista, meadow, bridge, pass, gate, bloom, scout, aerial, top (straight-down map; `gf_top`/`gf_aerial` for Gloamfen), chasm, meteor, traveler, elite, combat, guard, parry, flock, killzone, map, fullmap.
- Dungeon views: `tools/sh/render.sh screenshot out.png <ambush|sluice|boss|wall|hidden|map|maze|shock|poison|secret|sparks|trial|fog>`.
- Model sheets: `tools/sh/render.sh model_sheet <dir> [ids]`. Filmstrips: `tools/sh/render.sh anim_sheet <dir> [ids | moves <family> | enemies <id>]`.
- **Open every image you produce and look at it** before saying it works. Look through `python3 tools/sh/peek.py <png>` (a small crop) unless judging the model itself. Check the approved lighting (AGENTS.md), colours (red danger, blue safe), and that nothing important is hidden.

## 3. Docs
- Update what changed:
  - the GDD section (`docs/gdd/`) and the step row in `docs/gdd/13-slice-backlog.md`;
  - **not** the Status cell of a `docs/PLAN-*.md` row: name the row in the commit subject and
    `docs-sync` ticks it from `main` (`tools/sh/plan_tick.py`), so step branches don't collide on plan files;
  - `docs/art/README.md` / `docs/audio/README.md` for visual or sound changes;
  - `AGENTS.md` if it is a new standing rule.
  - a skill changed or was added: `python tools/sh/sync_skills.py` (copies it to `.agents/skills/` for Codex; commit both), and `--check` must print nothing.
- Regenerate the committed sheets/filmstrips that changed (`docs/art/sheets`, `docs/art/anim`), then shrink them: `$BPY tools/sh/shrink_pngs.py <files>` (any Python with Pillow).

## 4. Commit and push
- Nothing untracked left behind: `git status --short` must be empty after the commit. Never commit `*.import`, `.godot/`, `__pycache__/` or `*.blend1` (they are in `.gitignore`).
- Never discard the user's uncommitted work; revert only your own edits.
- Branch: `claude/gdd-and-slice` (unless told otherwise). Message: `Step NN: <what> (plan row R3-10)` (the row, if any; `(plan row R3-10, part 1)` while it is unfinished, `(plan rows T1-T5)` for several), then a short body of bullets. End with the attribution trailer the session gives. No model names in commits or code. No pull request unless asked.
- Step numbers: before taking `Step NN`, check every remote branch (`git fetch origin`, then `git log --format=%s HEAD..origin/<b>`) and `docs/gdd/13-slice-backlog.md` for the next free number. Parallel sessions once all took steps 27 and 28 and had to be renumbered (29 title screen, 30 UI, 31 balance, 32 hitboxes).
- Merging session branches: merge the clean ones first, run the unit tests after each merge, and once at the end the runs `scope.py` names for the merged files. When keeping both sides of a conflict, check the lines the two sides share: a dictionary or table row they both carried ends up twice (a duplicated key is a parse error). Recount anything totalled in the docs (e.g. the audio README's stream count = sounds × 5).
- **Then merge to `main`** (standing rule, AGENTS.md): once every check above has passed, `git fetch origin main`;
  if `main` hasn't moved, fast-forward it (`git push origin HEAD:main`); if it has, merge `origin/main` into the
  branch, re-test as below, then push the branch and `HEAD:main`.
  Verify with `git fetch origin main; git rev-parse FETCH_HEAD HEAD`. Never push to `main` with a failing check.
  `check.sh` imports by itself when the merge brought a new `class_name`. If `main` has already moved, merge it in before the
  full run, so the suite runs once. Read the `N tests, 0 failures` line before pushing: never chain the push after
  `check.sh | tail` with `&&`, since `tail` always succeeds (step 197 pushed past a failed run that way).
- **Re-test after merging a moved `main`** (owner's rule, step 669). The step has had its full run (and its bot run) on
  its own work. Before merging, `tools/sh/branches.sh --overlap`: its last list is the step's files that `main` changed too.
    Files under `docs/` and `*.md` don't count (step 670: no test or check reads them).
  - **Nothing else on that list and the merge had no conflict:** re-run only the step's own tests and its own bot or boss run:
    `tools/sh/check.sh [the step's bot flag] --only <its test files>` (no test of its own: the ones covering its files;
    no bot needed: leave the flag out).
  - **Any other file listed, or a conflict (in any file, docs too):** the full run as before.
  - **A batch of side-by-side steps:** whoever coordinates it runs `python3 tools/sh/wide.py` once, after the last one
    lands. A lone step leaves clashes to the wide run before any build or playtest. Accepted trade-off: until then a clash
    between two changes can sit in `main`.
- Push with `git push origin <branch>`, retrying up to 4 times with backoff (2, 4, 8, 16 s). Then verify: `git fetch origin <branch>; git rev-parse FETCH_HEAD HEAD` must print the same hash twice.

## 5. Report
Show the user the key images (send them), say what passed with the real counts, and name anything not done or still rough.
Then set your title to `* <step> <detail>` and tell the front desk (skill `front-desk`, sections 1-2).
