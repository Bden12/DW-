---
name: setup
description: Get a fresh container ready to work on ShardFall - Godot 4.4.1, the software Vulkan driver and xvfb for real-renderer screenshots, and Blender's Python (bpy) for creature models. Use at the start of any session that will run tests, render screenshots/sheets/filmstrips, or build models, or when `godot` / `$GODOT` / `$BPY` is missing.
---

# Setup

1. Run `tools/sh/setup.sh` from the repo root (about 45 s on a fresh container; idempotent, safe to re-run).
   - Godot 4.4.1 from the official GitHub release zip → `~/.local/shardfall/godot`. A binary already there that reports another version (containers may ship 4.3) is replaced; the pin is `GODOT_PIN` in setup.sh.
   - `mesa-vulkan-drivers libvulkan1 xvfb` via apt (it retries after `apt-get update`)
   - a venv at `~/.local/shardfall/bvenv` with `bpy scikit-image pillow`. bpy 5.x needs **Python 3.13**; the container's `python3` is 3.13. If it isn't, find a 3.13 (`uv python install 3.13`).
   - a first headless import, so `.godot/` exists.
   - Pass `--no-blender` to skip bpy (about 1.2 GB) when no model work is planned.
2. In every later shell: `. tools/sh/env.sh`. It sets `$GODOT`, `$BPY` and `VK_ICD_FILENAMES` (lavapipe). Each `tools/sh/*` script sources it itself.
3. **Run `tools/sh/import.sh` once before any test or bot run** if `.godot/` is missing or setup's import didn't finish: without Godot's script class cache every run fails with `Identifier "SpellFx" not declared`-style parse errors and the bot never starts.
4. Smoke-check: `tools/sh/check.sh`. It should print `N tests, 0 failures` (402 at step 63; the count grows over time).

## Known traps
- To import new assets (.glb), run `tools/sh/import.sh` (`--headless --import`, available since Godot 4.4). Import also writes a `.uid` file next to every script: commit them.
- `bpy` must be imported **before** `bmesh` in any Python script.
- Judge visuals only with Vulkan (`tools/sh/render.sh`), never `opengl3`. Renders take about a minute and a lot of memory: run one or two at a time, not in parallel with several others.
- The cloud environment can save this as a setup script (environment tools), so new sessions start ready.
