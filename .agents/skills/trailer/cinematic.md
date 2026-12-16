# Trailer: what is filmed and how to make it cinematic

Part of the `trailer` skill; `SKILL.md` says when to read this.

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
