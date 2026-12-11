# Gameplay trailer

`shardfall_trailer.mp4`: 46 s, 1280×720, 30 fps. It's recorded in the game with Godot's Movie Maker on
the Vulkan renderer: no edits to the game, and the player is flown by a small autopilot.

| Time | Shot | Caption |
|---|---|---|
| 0:00 | `vista`: slow orbit over Saltmere Flats | A shattered world, waiting |
| 0:06 | `chasm`: running the trestle bridge | |
| 0:09 | `fight`: the south-bank pack, combos and spells | Hunt in the wild |
| 0:16 | `parry`: a Gristlehop's bite parried, then the counter | Read the tell. Parry. |
| 0:19 | `hammer`: another pack, with the Warhammer | Every weapon fights its own way |
| 0:24 | `ambush`: the Drowned Spire's first ambush room | Delve into living dungeons |
| 0:30 | `shock`: shock panels | |
| 0:33 | `boss`: the Spire Leviathan's lightning | Face what waits below |
| 0:40 | `title`: the logo over the live backdrop | |

Sound: the game's own effects, under a bed made of the title theme (`TitleTheme`) plus
synthesised drums that build towards the boss. Nothing is sampled.

## Remaking it
The `trailer` skill (`.claude/skills/trailer/SKILL.md`) has the full procedure, the anchors and
the features added since this cut that aren't filmed yet.
```
tools/sh/trailer.sh                       # every shot (~15 min), then the cut → docs/trailer/shardfall_trailer.mp4
tools/sh/trailer.sh out.mp4 boss:7        # re-record one shot (name:seconds), then re-cut with the rest
python3 tools/trailer_cut.py /tmp/trailer out.mp4   # re-cut only (captions, fades, music), after `. tools/sh/env.sh`
```
- Shots and their staging are in `tools/trailer.gd`; the order, captions and music are in `tools/trailer_cut.py`.
- A shot starts at the frame its log prints as `REC <frame>`; the frames before that are loading.
- In the boss room, keep the player out of the middle: that's the Leviathan's pool, and the
  player drops through it. Set `TRAILER_DEBUG=1` to print the camera, player and focus positions.
