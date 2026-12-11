---
name: trailer
description: Record, extend or recut the ShardFall gameplay trailer - Movie Maker shots on the Vulkan renderer driven by an autopilot (tools/trailer.gd), the recorder (tools/sh/trailer.sh) and the cutter with captions, fades and the music bed (tools/trailer_cut.py). Covers staging a new shot (field, camp, Spire, boss phases, events, the hunt), re-recording one shot, changing the order, captions or music, and checking the result. Use for "make a trailer", "update the trailer", a new shot or a recut.
---

# Gameplay trailer

The trailer is recorded **in the game**: no edits to the game and no video editing beyond the cut.
Each shot is one Godot run under Movie Maker (`--write-movie`, `--fixed-fps 30`, Vulkan under
xvfb), with the player flown by a small autopilot. The cutter puts the clips together with title
captions, fades, the game's own sound and a music bed. Current cut and shot table:
`docs/trailer/README.md` (46 s, 1280×720, 30 fps → `docs/trailer/shardfall_trailer.mp4`).

## Anchors

| What | Where |
|---|---|
| Shot list, seconds per shot, order of recording | `tools/sh/trailer.sh` `SHOTS=(name:secs …)` |
| Shot setup (place player, camera, gear) | `tools/trailer.gd` `_setup()` `match shot` |
| Shot action per frame (autopilot, steering, camera moves) | `tools/trailer.gd` `_act()`; helpers `_steer`, `_autopilot`, `_parry` |
| When recording starts | `REC <frame>` print: `setup_at + LEAD` (45 frames), or a condition (boss: `_boss_up()`) |
| Scene the shot loads | `_initialize()`: `scenes/test_arena.tscn` (`use_save = false`, `forced_field_hunt`, `forced_field_events`), or `scenes/title.tscn` for `title` |
| Order on screen, captions, fades | `tools/trailer_cut.py` `CUT = [(shot, caption), …]`, `FADE` |
| Music bed | `trailer_cut.py` `theme_wav()` (renders `TitleTheme`), `drum()`, `music(total, marks)` |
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
- Keep shots 3–7 s; the whole cut 45–75 s. Lead with the world, end on the logo.
- Colours mean what they mean in game (red danger, blue friendly); no caption in red.
- Boss room: keep the player out of the middle (the Leviathan's pool; the player drops through).

## What's new since the 46 s cut (557f097) — candidates for the next cut
The first cut was made before step 44. These have landed since and aren't on film; the ones marked
★ are what a new cut should show first.

| Feature | Step | How to stage it |
|---|---|---|
| ★ **The Frontier Camp** (aether-tech outpost: alloy, holo signs, portal centrepiece, keepers) | 49 | Don't call `travel_to_region`: the arena starts in camp (`arena.camp`, `camp.portal`, `camp.vendors`, `HoloSign`). Slow dolly toward the Realm Portal, then step into it (the portal fade to the field is a natural cut). |
| ★ **Spire Leviathan rebuilt on GDD 18**: tells, openings, break gauge and **topple**, breakable **crown**, three phases (Tide / Storm / Drowning; the arena floods in phase 3), storm with safe tiles | 44, 47 | `SpireLeviathan` (`scripts/enemies/spire_leviathan.gd`): drop `hp` under `max_hp * PHASE_HP[i]` then `_check_phase()` for a phase change (popup + `_rise_water()` in 3); `_topple()`; `_break_crown()`; `_lightning()` is the storm (`STORM_WARN` tell). Split into two shots: *storm + topple* and *crown breaks → flood*. |
| ★ **Field events** (`meteor`, `traveler`, `elite`, `rockslide`, `burrow`, `colour`) | 41–43 | `arena.forced_field_events = [&"meteor"]` (index = event spot order) before `travel_to_region`; spots in `field.events` (`"at"`). Today the trailer forces them off: set it only in the event shot. |
| ★ **The hunt**: a named Rare roams with a trail on the map, drops a heart-shard | 43 | `arena.forced_field_hunt = 1`; the quarry is `field.hunt`, spots `field.hunt_spots()`. |
| Denser, bigger packs; Elite-led pack; three attack slots | 45 C | Already in the fight shots once re-recorded; frame wider (rig.distance 13–14) so the crowd reads. |
| **On-death effects**: Rustcarapace rust burst (red fuse ring), Mirebulb spore puff | 46 | Spire rooms with Rustcarapace/Mirebulb (`drowned_spire.gd` room recipes); the ambush shot can use the room that has them. |
| **Hazard looks** (GroundFx: grating with red warning edge, live arcs; geyser vent and spout; mire) and their sounds | E | Shock shot already exists — re-record it; add a geyser beat. `tools/sh/render.sh hazard_gallery` shows the looks. |
| Weapon feel: swing arcs that fade, a contact sound per family | 45 A/B | Show 2–3 families back to back (`player.equip_weapon(GearItem.of_weapon(SliceContent.weapon("<name>"), Enums.Rarity.EPIC, 3))`). |
| Readability: smaller damage numbers (crits big), telegraph fills that build, camera-distance option | 48 | Comes free once fights are re-recorded. `GameSettings.camera_distance()` / `CameraRig.base_distance` — the trailer sets `rig.distance` itself, so pick per shot. |
| Jump, mouse aim, smoother walk | playtest | A jump onto/over something in the chasm or field run (`PlayerInput.action(0, "jump")`). |
| **Music: the camp track** "The Last Chapter" (`assets/music/camp_the_last_chapter.ogg`, owner-made, no restrictions; docs/audio/README.md) now plays on the title and in camp | — | Use it as the bed instead of the synth `TitleTheme` (decode with `ffmpeg -i … -ar 48000 -ac 2` in `theme_wav()`), keep the drums building to the boss. Ask the user before switching the bed. |

Suggested next order (~60 s): vista → camp → portal → chasm (jump) → fight (event or Elite pack) →
hunt → parry → hammer/weapons → ambush (on-death bursts) → shock/geyser → boss storm + topple →
crown break + flood → title.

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
- The mp4 is committed: the 46 s cut is 15 MB at `-crf 23` (`trailer_cut.py`); for a longer cut
  raise it to 26 so the file stays about the same size.
  Shrink any committed stills with `tools/sh/shrink_pngs.py`.
- Commit `Trailer: <what>` with the session's attribution; merge to `main` per CLAUDE.md.

## Lessons
- The boss shot used to show the room overview; framing the point between player and boss from a
  low side angle (`rig.clear_frame()`, `rig.target = null`) reads far better.
- Frames before `REC` are loading; the cutter trims them using `<shot>.rec`, so a missing `.rec`
  means the clip starts on a black load.
