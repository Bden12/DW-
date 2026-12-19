---
name: trailer
description: Record, extend or recut the ShardFall gameplay trailer: autopilot shots in Movie Maker (tools/trailer.gd, tools/sh/trailer.sh), the cutter with captions and music (tools/trailer_cut.py). Use for "make / update the trailer", a new shot, or a recut.
---

# Gameplay trailer

The trailer is recorded **in the game**: no edits to the game and no video editing beyond the cut.
Each shot is one Godot run under Movie Maker (`--write-movie`, `--fixed-fps 30`, Vulkan under
xvfb), with the player flown by a small autopilot. The cutter puts the clips together with title
captions, fades, the game's own sound and a music bed. Current cut and shot table:
`docs/trailer/README.md` (117 s, three acts, 1920×1080 letterboxed 2.39:1, 30 fps → `docs/trailer/shardfall_trailer.mp4`).

## Anchors

| What | Where |
|---|---|
| Shot list, seconds per shot, order of recording | `tools/sh/trailer.sh` `SHOTS=(name:secs …)` |
| Shot setup (place player, camera, gear) | `tools/trailer.gd` `_setup()` `match shot` |
| Shot action per frame (autopilot, steering, camera moves) | `tools/trailer.gd` `_act()`; helpers `_cam`, `_steer`, `_autopilot`, `_parry`, `_act_boss` |
| When recording starts | `REC <frame>` print: `setup_at + LEAD` (45 frames), or a condition (boss: `_boss_up()`) |
| Scene the shot loads | `_initialize()`: `scenes/test_arena.tscn` (`use_save = false`, `forced_field_hunt`, `forced_field_events`), or `scenes/title.tscn` for `title` |
| Order on screen, beats per shot, captions, fades | `tools/trailer_cut.py` `CUT = [(shot, caption, beats, skip, fade_in, fade_out), …]`, `FADE` |
| Music bed | `trailer_cut.py` `music()` (the camp track, risers `riser()`, hits `boom()`), `BPM`, `MUSIC_OFFSET` |
| Caption font | `trailer_cut.py` `FONT` (Inter Display SemiBold) |
| Doc to update | `docs/trailer/README.md` (shot table + "Remaking it") |

## Commands
```
. tools/sh/env.sh
tools/sh/trailer.sh                                   # every shot (~40 min in a container) then the cut
tools/sh/trailer.sh out.mp4 boss:7                    # re-record one shot, re-cut with the rest
NO_CUT=1 tools/sh/trailer.sh /dev/null camp:2         # try one new shot fast, no cut
python3 tools/trailer_cut.py /tmp/trailer out.mp4     # re-cut only (captions, fades, music)
```
- Clips, logs and `REC` frames go to `$TRAILER_DIR` (default `/tmp/trailer`): `<shot>.avi`,
  `<shot>.log`, `<shot>.rec`. A re-cut reuses whatever clips are there, so a fresh container needs
  the whole trailer recorded once.
- The cutter needs `ffmpeg` and the Inter font, which `tools/sh/setup.sh` does not install:
  `apt-get install -y ffmpeg fonts-inter`.
- Record one shot at a time in a container (they use a lot of memory, like `render.sh`); on a PC with a real
  GPU `JOBS=4` records four at once (~6 min for the whole trailer). A shot that never prints
  `REC` stops at 3000 frames: check `<shot>.log` for `SCRIPT ERROR` (the recorder greps it).
- `TRAILER_DIR=… TRAILER_DEBUG=1` prints camera, player and focus positions (boss shot) to tune framing.

- **Windows (Git Bash, real GPU)**: `trailer.sh` skips xvfb and opens a window per shot. Set `GODOT` (the
  `_console.exe`), `PYTHON` (one with numpy), `FONT` (InterDisplay-SemiBold.otf, from the Inter release zip) and
  `TRAILER_DIR` as `D:/...` paths, with ffmpeg on `PATH` (`winget install Gyan.FFmpeg`). Godot prints a
  segmentation fault on exit after the clip is complete: harmless, check the frame count. A window's title bar
  trims a 1080p clip to 1061 rows; the cutter pads them back under the letterbox bars.
- `SIZE=1280x720` records smaller; every size in `trailer_cut.py` is written at 720p and scaled to the clips.

## Looking at a shot (cheaply)
Don't watch the whole mp4. Pull a few frames of a clip and peek at them:
```
ffmpeg -v error -ss <secs after REC> -i /tmp/trailer/<shot>.avi -frames:v 1 /tmp/f.png
python3 tools/sh/peek.py /tmp/f.png --width 800
```
REC frame N is N/30 s into the clip. Check 2–3 frames per new shot (start, the money moment, end).

## Rules for a shot
- **The game, not a mock-up.** Stage with the game's own APIs (place the player, set the camera,
  force an event, set HP to a phase threshold, call the boss's own move); never add trailer-only
  code to `scripts/`. If a shot needs a hook the game lacks, add a general one (like
  `forced_field_events`) and test it.
- **Never touch the player's save** (`use_save = false`; the title uses `trailer_no_save.json`).
- **No KOs**: `player.hp = player.max_hp` every frame; for bosses raise `max_hp` too.
- **HUD off** (`arena.hud.visible = false`) unless the shot is about the HUD; captions carry the words.
- **The look is approved** (AGENTS.md lighting): don't change the environment for a shot beyond
  `arena.apply_look()`. Judge on Vulkan only.
- Montage cuts of 2 s are fine when they land on beats (the weapons shot); otherwise 3–8 s; the whole cut up to about 2 min (the length of the track). Lead with the world, end on the logo.
- Colours mean what they mean in game (red danger, blue friendly); no caption in red.
- Boss room: keep the player out of the middle (the Leviathan's pool; the player drops through).

## Cinematic rules (in `cinematic.md`)
What the current cut films and what step 60 learned about camera, pacing and framing. Read it before staging a new shot or a recut.

## Adding a shot (steps)
1. Add `name:secs` to `SHOTS` in `trailer.sh` and a `"name":` branch to `_setup()` (position,
   camera, gear, forced events/hunt set in `_initialize()` only for that shot) and to `_act()`.
2. If the shot waits for something (boss risen, event fired), start `REC` on that condition, as
   the boss shot does with `_boss_up()`, and set `rec_at` there instead of after `LEAD`.
3. `NO_CUT=1 TRAILER_DIR=/tmp/trailer tools/sh/trailer.sh /dev/null name:2`, then peek 2–3 frames.
   Fix framing, re-record at full length.
4. Add `(name, caption)` to `CUT` in `trailer_cut.py`; move the drum build marks if the boss moved.
5. Re-cut, peek a frame on each caption, and check the length (`ffprobe -show_entries format=duration`).
6. Update `docs/trailer/README.md` (shot table, length, music) and this skill's "What's new" table
   (move what's now filmed out of it).

## Shipping
- Tools and docs only: no unit tests or bot run needed (test-scope). If a game hook was added for
  a shot, run the unit tests.
- The mp4 is committed: the 117 s 1080p cut is 33 MB at `-crf 29` (`trailer_cut.py`).
  Shrink any committed stills with `tools/sh/shrink_pngs.py`.
- Commit `Trailer: <what>` with the session's attribution; merge to `main` per AGENTS.md.

## Lessons
- The boss shot used to show the room overview; framing the point between player and boss from a
  low side angle (`rig.clear_frame()`, `rig.target = null`) reads far better.
- Frames before `REC` are loading; the cutter trims them using `<shot>.rec`, so a missing `.rec`
  means the clip starts on a black load.
