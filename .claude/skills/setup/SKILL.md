---
name: setup
description: Get a machine ready for EvoShard: Godot 4.4.1, Vulkan for screenshots, Blender's bpy for models; Linux containers and Windows. Use at the start of any session that runs tests, renders or builds models, or when godot, $GODOT or $BPY is missing.
---

# Setup

1. Run `tools/sh/setup.sh` from the repo root (about 2 minutes on a fresh container, most of it the import; idempotent, safe to re-run).
   - Godot 4.4.1 from the official GitHub release zip → `~/.local/evoshard/godot`. A binary already there that reports another version (containers may ship 4.3) is replaced; the pin is `GODOT_PIN` in setup.sh.
   - `mesa-vulkan-drivers libvulkan1 xvfb` via apt (it retries after `apt-get update`)
   - a venv at `~/.local/evoshard/bvenv` with `bpy scikit-image pillow`. bpy 5.x needs **Python 3.13**; the container's `python3` is 3.13. If it isn't, find a 3.13 (`uv python install 3.13`).
   - `tools/sh/import.sh`, so `.godot/` exists and the shadow shapes are baked. A cached cloud image can hold `.import` files older than their baker (step 622); a bare Godot import keeps those as they are, `import.sh` repairs them.
   - Pass `--no-blender` to skip bpy (about 1.2 GB) when no model work is planned.
2. In every later shell: `. tools/sh/env.sh`. It sets `$GODOT`, `$BPY` and `VK_ICD_FILENAMES` (lavapipe). Each `tools/sh/*` script sources it itself.
3. **Run `tools/sh/import.sh` once before any test or bot run** if `.godot/` is missing or setup's import didn't finish: without Godot's script class cache every run fails with `Identifier "SpellFx" not declared`-style parse errors and the bot never starts.
4. Smoke-check: `tools/sh/check.sh`. It should print `N tests, 0 failures` (the count grows with every step; any failure is real).

## Windows (Git Bash)
`setup.sh` is Linux-only; on a Windows machine do this instead (checked 2026-12-14):
- Git for Windows (`winget install --id Git.Git -e`) gives `git` and `C:\Program Files\Git\bin\bash.exe`. Godot 4.4.1 is the downloaded exe (Desktop/Downloads); `env.sh` finds it, or set `GODOT=`.
- `tools/sh/env.sh` detects Windows (`EVOSHARD_WINDOWS=1`): no `VK_ICD_FILENAMES`, the real GPU's Vulkan is used. `render.sh` then skips xvfb and opens a real Godot window for each render, silent and on a Windows desktop of its own (`tools/sh/quiet_window.py`), so the owner never sees or hears it; open any window by hand through it too (about 20 s for a field view). `check.sh` and `branches.sh` run as on Linux.
- From PowerShell, call bash with a single-quoted `-lc` string and pass paths as `C:/...` (set `LOG=C:/...` for the render log); a nested `$var` in a double-quoted string gets expanded by PowerShell first.
- Run `tools/sh/import.sh` once in every new worktree, and in an old one after pulling, before tests or renders (never a bare `godot --import`: it leaves models imported before step 622 without their shadow shapes).
- The bot only passes in reasonable time with `SMOKE_TIME_SCALE=3` (the cap is game time, not frames). Blender 5.x: on the owner's PC it is at `D:\CLAUDESF\blender\blender-5.3.1-windows-x64\blender.exe`; elsewhere wherever you unzipped it (its bundled Python has `bpy`; the system `python` does not, so `tools/sh/glb_tris.py` and the model builders need `blender --background --python <script> -- <args>` instead of `$BPY`). Not tried from Git Bash yet.

- Git: if `git` isn't on PATH (e.g. it only came with GitHub Desktop), add its `cmd` folder to PATH; the hooks find it themselves (`.claude/hooks/py.sh`).
- Patch-note videos (skill `patch-video`): `. /d/CLAUDESF/tools-trailer/env.sh` sets `GODOT`, `PYTHON` (numpy, Pillow), `FONT` and ffmpeg; `export PATCH_VOICE=D:/CLAUDESF/tools-voice` is the narrator. Projects go in `D:/CLAUDESF/tools-voice/<dates>`, finished videos in `D:/CLAUDESF`.
- Hooks need a real Python 3.8+: `python3` on Windows is often the Microsoft Store stub, so `py.sh` tries `python3`, `python` and `py`.

## A Windows build (step 490)
`tools/sh/export.sh [out dir]` makes `EvoShard-<version>-windows.zip` (about 100 MB, under a minute; the first run also fetches Godot's 1 GB export templates) and checks that every game
file is in it and loads. Raise `config/version` in `project.godot` (`0.<step>`) first; the title screen shows it. Run the wide check first (`python3 tools/sh/wide.py`, skill test-scope): it plays the regions and modes no step's own check does. Commit before building, so the read-me names a clean commit.
- Game code must never read `res://tests` or `res://tools`, or open an imported file (`.png`, `.ogg`, `.glb`) with `FileAccess`: neither is in a build. Use `ResourceLoader.exists` and `load`.
- To play a bot on the built files: `--export-pack Windows x.zip`, unzip it, add `tests/` and `tools/`, and run the bot with `--path` there. Wine doesn't start in the cloud container.
- The build shares its save folder with the editor: a new game there replaces the same save. The folder is fixed in `project.godot`
  (`custom_user_dir_name`, `%APPDATA%\Godot\app_userdata\EvoShard`): never change it, players' saves live there. To try the real launch
  without touching the owner's save, set `APPDATA` (Linux: `XDG_DATA_HOME`) to a scratch folder first.
- Let a test launch reach the title (about 20 s) before it quits: closing it while the scripts still load prints false
  "Could not preload" / "Failed to compile" errors (step 555). `--write-movie x.avi --quit-after 2400` shows the first minute.

## Known traps
- To import new assets (.glb), run `tools/sh/import.sh` (`--headless --import`, available since Godot 4.4). Import also writes a `.uid` file next to every script: commit them.
- `bpy` must be imported **before** `bmesh` in any Python script.
- Judge visuals only with Vulkan (`tools/sh/render.sh`), never `opengl3`. Renders take about a minute and a lot of memory: run one or two at a time, not in parallel with several others.
- The cloud environment can save this as a setup script (environment tools), so new sessions start ready.
- **Renders die with `signal 4` after a cloud container resumed** (step 643): it woke on another processor and Mesa's compiled shaders no longer fit. Move `~/.cache/mesa_shader_cache` away and render again.
