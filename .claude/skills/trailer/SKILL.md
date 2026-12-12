---
name: trailer
description: Record, extend or recut the ShardFall gameplay trailer - Movie Maker shots on the Vulkan renderer driven by an autopilot (tools/trailer.gd), the recorder (tools/sh/trailer.sh) and the cutter with captions, fades and the music bed (tools/trailer_cut.py). Covers staging a new shot (field, camp, Spire, boss phases, events, the hunt), re-recording one shot, changing the order, captions or music, and checking the result. Use for "make a trailer", "update the trailer", a new shot or a recut.
---

# Gameplay trailer

The trailer is recorded **in the game**: no edits to the game and no video editing beyond the cut.
Each shot is one Godot run under Movie Maker (`--write-movie`, `--fixed-fps 30`, Vulkan under
xvfb), with the player flown by a small autopilot. The cutter puts the clips together with title
captions, fades, the game's own sound and a music bed. Current cut and shot table:
`docs/trailer/README.md` (87 s, 1280×720 letterboxed 2.39:1, 30 fps → `docs/trailer/shardfall_trailer.mp4`).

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
tools/sh/trailer.sh                                   # every shot (~15 min) then the cut
tools/sh/trailer.sh out.mp4 boss:7                    # re-record one shot, re-cut with the rest
NO_CUT=1 tools/sh/trailer.sh /dev/null camp:2         # try one new shot fast, no cut
python3 tools/trailer_cut.py /tmp/trailer out.mp4     # re-cut only (captions, fades, music)
```
- Clips, logs and `REC` frames go to `$TRAILER_DIR` (default `/tmp/trailer`): `<shot>.avi`,
  `<shot>.log`, `<shot>.rec`. A re-cut reuses whatever clips are there, so a fresh container needs
  the whole trailer recorded once.
- The cutter needs `ffmpeg` and the Inter font, which `tools/sh/setup.sh` does not install:
  `apt-get install -y ffmpeg fonts-inter`.
- Record one shot at a time (they use a lot of memory, like `render.sh`). A shot that never prints
  `REC` stops at 3000 frames: check `<shot>.log` for `SCRIPT ERROR` (the recorder greps it).
- `TRAILER_DIR=… TRAILER_DEBUG=1` prints camera, player and focus positions (boss shot) to tune framing.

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
- **The look is approved** (CLAUDE.md lighting): don't change the environment for a shot beyond
  `arena.apply_look()`. Judge on Vulkan only.
- Montage cuts of 2 s are fine when they land on beats (the weapons shot); otherwise 3–8 s; the whole cut 60–90 s. Lead with the world, end on the logo.
- Colours mean what they mean in game (red danger, blue friendly); no caption in red.
- Boss room: keep the player out of the middle (the Leviathan's pool; the player drops through).

## What is filmed, and what is not (step 60 cut, 87 s)
Filmed: vista, Spire gate front, camp + portal, chasm jump, meteor event, Elite pack fight, parry (slow
motion), four weapon families, chest burst + level-up, evolution sequence, ambush, shock, geyser, Leviathan
storm + topple, crown break + flood, title. Not yet filmed, candidates for the next cut:
the hunt (`arena.forced_field_hunt = 1`, `field.hunt`), the other events (`traveler`, `rockslide`,
`burrow`, `colour`), the Gate Siege and the Lantern Deep (when built), the Spire secrets, the camp's other
stalls, wildlife (gulls, dragonflies: faint on camera, enlarge first), the new region when it exists.

## Making it cinematic (what step 60 learned)
- **Music first.** Cut to the track's beat grid: `BPM`, `BEAT`, `MUSIC_OFFSET` in `trailer_cut.py`; every
  shot is a whole number of beats (`CUT` has beats per shot), so each hard cut lands on a beat. Find a new
  track's grid with numpy onset peaks (spacing = beat), then line the shots up with its sections (the quiet
  intro, the drop, the big section, any silent break: the logo hit goes on a silent break).
- **Director's camera** (`_cam` in `trailer.gd`): keyframes `[time, offset, yaw°, pitch°, distance, fov]`,
  Catmull-Rom between them, anchored on a point or the player. `rig.distance` and `_current_distance` are
  both set so the move is exact. For a camera that stays beside a running player, pass `yaw_deg` computed
  from the heading (see `chasm`).
- **Slow motion** is `Engine.time_scale` (0.28-0.35) for ~20-80 frames: parry, meteor fall, topple, crown.
  Reset it to 1.0 when the shot ends.
- **Camera angles.** Low angles are blocked by dungeon walls: in the Spire keep pitch 33-40 and distance
  15-19. Close cameras make name plates and loot labels huge and they overlap: keep distance >= 8.
- **Game options are fair play**: `GameSettings.values["numbers"] = 1` (crits and big hits only; in memory,
  never saved) keeps the frame readable. The `Music` bus is muted so the game's own music never fights the bed.
- **Walking into a gate asks "Enter?"** (`DungeonDoor`): keep the player well clear and aim the camera at it.
- **Menus bring the HUD back**: `arena.hud.visible = false` every frame, not once.
- **Finish**: leave the approved lighting alone: contrast +5%, a soft bloom, a gentle vignette, grain and the
  2.39:1 bars only. A colour grade (cool shadows / warm lights) made it look purple and muddy; rejected.
- **Audio**: the game's effects are cut shot by shot (`sfx.wav`) and mixed under the track with risers into
  each drop, booms on the drops, the crown break and the logo. Loudness: -15 LUFS, peak -1.1 dB.
- A full recording is ~40 min; record in batches in the background and look at 3-4 frames per shot with a
  contact sheet (`ffmpeg ... xstack`), not at the whole clip.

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
- The mp4 is committed: the 87 s cut is 17 MB at `-crf 27` (`trailer_cut.py`).
  Shrink any committed stills with `tools/sh/shrink_pngs.py`.
- Commit `Trailer: <what>` with the session's attribution; merge to `main` per CLAUDE.md.

## Lessons
- The boss shot used to show the room overview; framing the point between player and boss from a
  low side angle (`rig.clear_frame()`, `rig.target = null`) reads far better.
- Frames before `REC` are loading; the cutter trims them using `<shot>.rec`, so a missing `.rec`
  means the clip starts on a black load.
