---
name: trailer
description: Record, extend or recut the EvoShard gameplay trailer: autopilot shots in Movie Maker (tools/trailer.gd, tools/sh/trailer.sh), the cutter with captions and music (tools/trailer_cut.py). Use for "make / update the trailer", a new shot, or a recut.
---

# Gameplay trailer

The trailer is recorded **in the game**: no edits to the game and no video editing beyond the cut.
Each shot is one Godot run under Movie Maker (`--write-movie`, `--fixed-fps 60`, Vulkan under
xvfb), with the player flown by a small autopilot. The cutter puts the clips together with title
captions, fades, the game's own sound and a music bed. Current cut and shot table:
`docs/trailer/README.md` (75.6 s, one opening duel, 26 shots and the logo, 1920×1080 letterboxed 2.39:1, 60 fps → `docs/trailer/evoshard_trailer.mp4`).

## Before anything: the shot test
Every shot needs one idea **and a change on camera** ("X happens, so Y"), 2-4 s long, with the game's sound well under
the music. `cinematic.md` "What a shot must do" and "Sound" are the rules; read them before adding, keeping or cutting a shot.

## Anchors

| What | Where |
|---|---|
| Shot list, seconds per shot, order of recording | `tools/sh/trailer.sh` `SHOTS=(name:secs …)` |
| **Play shots** (staged fights: place, form, weapon, foes, moves, camera drift; step 589) | `tools/trailer.gd` `PLAY`, `_setup_play()`, `_act_play()` |
| **The game's own films**, clean (title, evolution, finisher, tool films) | `tools/sh/trailer_films.sh [name …]`, `tools/trailer_film.gd` |
| **The opening duel** (choreography in beats; step 590) | `tools/trailer_opening.gd`, recorded as `f_open` |
| **The combat trailer** (step 594): a pilot that circles, dodges warnings and parries | `tools/trailer_combat.gd` `FIGHTS`, `tools/sh/trailer_combat.sh`, `tools/combat_cut.py`; README "The combat trailer" |
| **The endgame showcase** (step 714, narrated): siege, modes and every endgame activity | `tools/trailer_endgame.gd` `s_<shot>()`, `tools/sh/trailer_endgame.sh`, `tools/endgame_cut.py`; README "The endgame showcase" |
| Motion blur: record with `RATE=240` or `480`, then blend | `tools/sh/trailer_blur.sh <raw dir> <out dir>` |
| Shot setup (place player, camera, gear) | `tools/trailer.gd` `_setup()` `match shot` |
| Shot action per frame (autopilot, steering, camera moves) | `tools/trailer.gd` `_act()`; helpers `_cam`, `_steer`, `_autopilot`, `_parry`, `_act_boss` |
| When recording starts | `REC <frame>` print: `setup_at + LEAD` (1.5 s), or a condition (boss: `_boss_up()`) |
| Scene the shot loads | `_initialize()`: `scenes/test_arena.tscn` (`use_save = false`, `forced_field_hunt`, `forced_field_events`), or `scenes/title.tscn` for `title` |
| Order on screen, beats per shot, captions, fades | `tools/trailer_cut.py` `CUT = [(clip, beats, start, game sound dB), …]`, `CAPTIONS` (in beats, may span cuts), `HITS` |
| Attack sounds, floating words, hit flashes | `tools/trailer.gd` `SFX_TRIM`, `SFX_GAP`, `_tame()`, `_on_node()`; level per shot: `trailer_cut.py` `CUT`, `game_sound()` |
| A foe group for a shot | `tools/trailer.gd` `_clear_enemies`, `_squad(player, [[kind, offset, HP ×, variant], …])` |
| Music bed | `trailer_cut.py` `music()` (the camp track, `riser()`, `boom()`), `BPM`, `MUSIC_OFFSET`, `MUSIC_PARTS` |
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
  `REC` stops at 6000 frames: check `<shot>.log` for `SCRIPT ERROR` (the recorder greps it).
- `TRAILER_DIR=… TRAILER_DEBUG=1` prints camera, player and focus positions (boss shot) to tune framing.

- **Windows (Git Bash, real GPU)**: `trailer.sh` skips xvfb and opens a window per shot. Set `GODOT` (the
  `_console.exe`), `PYTHON` (one with numpy), `FONT` (InterDisplay-SemiBold.otf, from the Inter release zip) and
  `TRAILER_DIR` as `D:/...` paths, with ffmpeg on `PATH` (`winget install Gyan.FFmpeg`). Godot prints a
  segmentation fault on exit after the clip is complete: harmless, check the frame count. A window's title bar
  trims a 1080p clip to 1061 rows; the cutter pads them back under the letterbox bars.
- `SIZE=1280x720` records smaller; every size in `trailer_cut.py` is written at 720p and scaled to the clips.

## Looking at a shot (cheaply)
Record small (about half a minute a shot) and look at a strip, one frame every half second:
```
SIZE=640x360 NO_CUT=1 tools/sh/trailer.sh /dev/null fight:8
tools/sh/trailer_strip.sh fight          # -> $TRAILER_DIR/fight.png, 5 per row
```
Count seconds off the strip: where does it change, where does it idle? Set `beats` and `skip` from that. REC frame N
is N/60 s into the clip. Record the whole trailer at 1080p only when every strip passes.

## Rules for a shot
- **The game, not a mock-up.** Stage with the game's own APIs (place the player, set the camera,
  force an event, set HP to a phase threshold, call the boss's own move); never add trailer-only
  code to `scripts/`. If a shot needs a hook the game lacks, add a general one (like
  `forced_field_events`) and test it.
- **Never touch the player's save** (`use_save = false`; the title uses `trailer_no_save.json`).
- **No KOs**: `player.hp = player.max_hp` every frame; for bosses raise `max_hp` too. Saltmere shots start at level 15, or the level-up column fires mid-fight.
- **HUD off** (`arena.hud.visible = false`) unless the shot is about the HUD; captions carry the words.
- **The look is approved** (AGENTS.md lighting): don't change the environment for a shot beyond
  `arena.apply_look()`. Judge on Vulkan only.
- 2-4 s a shot, the whole cut under 80 s. End on the logo.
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
4. Add the row to `CUT` in `trailer_cut.py`; keep `f_below`'s line of bosses on the track's silent break (track beats 156-160; see `MUSIC_PARTS`).
5. Re-cut, peek a frame on each caption, and check the length (`ffprobe -show_entries format=duration`).
6. Update `docs/trailer/README.md` (shot table, length, music) and "What is filmed" in `cinematic.md`.

## Shipping
- Tools and docs only: no unit tests or bot run needed (test-scope). If a game hook was added for
  a shot, run the unit tests.
- The mp4 is committed: the 75.6 s 1080p60 cut is about 27 MiB (two passes, `BITRATE=2850k`); keep it
  under 30 MiB or it can't be sent to the user's phone. The cut itself takes about 3 min.
  Shrink any committed stills with `tools/sh/shrink_pngs.py`.
- Commit `Trailer: <what>` with the session's attribution; merge to `main` per AGENTS.md.

## Lessons
- **Step 714, a container without a GPU**: while a world loads or a take waits for its moment, set `root.disable_3d`, never `render_loop_enabled = false`: that one never empties
  the upload buffers and runs out of memory. Try staging with no picture at all first (`TIMES=1`, `--headless`, 20 s a shot, four at once), then a strip, then the take.
- **Step 714, a script is read while it runs**: bash and Godot both pick up edits made during a batch. Change `tools/sh/*.sh` and the shot files between batches.
- **Step 594, a hero who stops dead**: a gamepad left plugged in sends stick noise, and each event wipes what a script holds down with `Input.action_press`.
  `_unplug()` in `trailer.gd` clears the real devices while filming. Check the `EV ... pace` lines of a take before using it (under 1 m/s for a second = standing still).
- **Step 594, `JOBS`**: five 1080p takes at once run out of video memory (`vmaCreateImage failed`, clips that never start). Three is safe on this PC.
- **Step 589, the owner on the 89 s cut: "awkward and janky".** Fourteen 5-9 s takes of the autopilot swinging at one beetle from the same middle
  distance. What replaced it: short staged fights (`PLAY`) and the game's own films, which are already directed. `cinematic.md` "Step 589" has the rules.
- **Watch every strip after a gap** (step 582): the game had grown a phase shield and a war banner that hid the boss and the hero. `_no_bubble()` and the `gated()` lines in `_act_region_boss` clear them.
- Store pictures (every Steam size, plus the website's share image) come from `"$PYTHON" tools/store_art.py [piece ...]`: Cindrel posed in the real field by `tools/store_art.gd`, the logo added after. Look at all sizes together.
- In a software-rendered container a 1080p shot runs about 0.3-0.5 frames/s: `trailer.sh` kills a shot at 20 min, which truncates the clip (the cutter warns "will freeze"). Set `SHOT_TIMEOUT=3600` and `JOBS=2`; the whole trailer takes ~2.5 h. `trailer_cut.py` counts packets when an AVI has no frame count.
- Step 347 added `sovereign` as the last shot before the logo (zero/matriarch/leviathan shortened to 12/12/10 beats); beats total 174 (88.9 s).
- The boss shot used to show the room overview; framing the point between player and boss from a
  low side angle (`rig.clear_frame()`, `rig.target = null`) reads far better.
- Frames before `REC` are loading; the cutter trims them using `<shot>.rec`, so a missing `.rec`
  means the clip starts on a black load.
