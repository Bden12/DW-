---
name: verify-and-ship
description: Verify a ShardFall change and ship it - unit tests, full bot run, Vulkan screenshots/sheets, shrinking committed PNGs, docs, the commit format, pushing and checking the push. Use when finishing any step of work on this repo, before reporting it done.
---

# Verify and ship

## 1. Checks (all must pass; report the real numbers)
- `tools/sh/check.sh`: unit tests, which must end `N tests, 0 failures`.
- `tools/sh/check.sh --smoke`: the unit tests plus the full bot run, about 8 to 12 minutes. Run it in the background: `tools/sh/check.sh --smoke > /tmp/check.log 2>&1 &`. Wait for it with something that ends when the run ends (the background job's own completion notice); never leave an open-ended watcher such as `tail -f` running after it finishes.
  - Every phase must PASS (84 at step 25). Its `mesh_get_surface_count ... Parameter "m" is null` errors are known noise.
- If a test fails because the design changed on purpose (e.g. part counts after the Blender models), update the test so it checks the new rule, and keep a reason in the test. Never delete a check to get green.
- New behaviour gets a unit test (`tests/unit/test_stepNN.gd`; every `test_*` method in `tests/unit/*.gd` runs automatically) and, if it is player-facing, a smoke phase in `tests/smoke_arena.gd`.

## 2. Look at it (Vulkan only)
- Field views: `tools/sh/render.sh screenshot_field <view> out.png [ink toon]`. Views: vista, meadow, bridge, pass, gate, bloom, scout, aerial, chasm, meteor, traveler, elite, combat, guard, parry, map, fullmap.
- Dungeon views: `tools/sh/render.sh screenshot out.png <ambush|sluice|boss|wall|hidden|map|maze|shock|poison|secret|sparks|trial|fog>`.
- Model sheets: `tools/sh/render.sh model_sheet <dir> [ids]`. Filmstrips: `tools/sh/render.sh anim_sheet <dir> [ids | moves <family> | enemies <id>]`.
- **Open every image you produce and look at it** before saying it works. Check the approved lighting (CLAUDE.md), colours (red danger, blue safe), and that nothing important is hidden.

## 3. Docs
- Update what changed:
  - the GDD section (`docs/gdd/`) and the step row in `docs/gdd/13-slice-backlog.md`;
  - `docs/art/README.md` / `docs/audio/README.md` for visual or sound changes;
  - `CLAUDE.md` if it is a new standing rule.
- Regenerate the committed sheets/filmstrips that changed (`docs/art/sheets`, `docs/art/anim`), then shrink them: `$BPY tools/sh/shrink_pngs.py <files>` (any Python with Pillow).

## 4. Commit and push
- Nothing untracked left behind: `git status --short` must be empty after the commit. Never commit `*.import`, `.godot/`, `__pycache__/` or `*.blend1` (they are in `.gitignore`).
- Never discard the user's uncommitted work; revert only your own edits.
- Branch: `claude/gdd-and-slice` (unless told otherwise). Message: `Step NN: <what>`, then a short body of bullets. End with the attribution trailer the session gives. No model names in commits or code. No pull request unless asked.
- Push with `git push origin <branch>`, retrying up to 4 times with backoff (2, 4, 8, 16 s). Then verify: `git fetch origin <branch>; git rev-parse FETCH_HEAD HEAD` must print the same hash twice.

## 5. Report
Show the user the key images (send them), say what passed with the real counts, and name anything not done or still rough.
