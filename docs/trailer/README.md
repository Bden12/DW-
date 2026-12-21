# Gameplay trailer

`shardfall_trailer.mp4`: 88 s, 1920x1080 with a 2.39:1 letterbox, 60 fps. Recorded in the game with Godot's
Movie Maker on the Vulkan renderer (no edits to the game; the player is flown by a small autopilot and the
camera is directed by keyframes), then cut on the beat grid of the camp track "The Last Chapter"
(117.5 BPM, `assets/music/camp_the_last_chapter.ogg`, the owner's own track).

Thirteen shots, and something changes in every one. The boss that rises in the first four seconds is the one that breaks at the end.

| Time | Shot | Caption | What changes on screen |
|---|---|---|---|
| 0:00 | `rise` | Something is awake | a pool boils and the Spire Leviathan comes up over the hero |
| 0:04 | `fight` | Hunt what stalks you | a pack is cut down one by one, then its Elite falls (the music drops here) |
| 0:11 | `parry` | Read the tell. Parry. | a Rustcarapace's blow is parried in slow motion, then the counter |
| 0:16 | `weapons` | Every weapon fights its own way | Greatblade on a crowd, Twinblades on one beast, Warhammer on a line |
| 0:25 | `evolve` | Become something more | Cindrel becomes Pyrefang |
| 0:30 | `portal` | Step through | the new body walks into the Realm Portal (white flash) |
| 0:34 | `siege` | Hold the line | Gloamfen's Blight Siege: the wave reaches the hero between the wards |
| 0:41 | `robots` | The machines still obey | an Aetherworks security squad pens the hero in |
| 0:48 | `climb` | Learn every trap | the Crucible's Reactor Climb, jump by jump |
| 0:55 | card | Face what waits below | black, on the track's own silent break |
| 0:57 | `zero` | Outlast what they made | Specimen Zero's beams, then the floor breaches |
| 1:05 | `matriarch` | Break what rules the rot | the Gloam Matriarch leaps, then the Rot Tide floods the room |
| 1:13 | `leviathan` | | the storm, the topple, the crown shatters |
| 1:21 | `title` | | the logo |

Every shot is a whole number of beats, so every hard cut lands on a beat. The cut opens on the track's beat 24 and skips
six bars at beat 108, so its drop lands on the first fight and its silent break on the card. Five impact hits mark the turns of
the story. The game's own sound is levelled shot by shot well under the music: swings and
blows are turned down most and thinned out, and their treble is taken off (`tools/trailer_sound.py` checks it band by band).

## Not in the cut yet: `sovereign` (step 344, R4-28)
A region 4 shot is defined in `tools/trailer.gd` (`sovereign`: the Zenith Sovereign's orrery arena, phase 1 at the rings, then it is
sent to phase 3 and the orrery shatters on camera). It records in this container (Movie Maker works; ~1 min of wall time per second of
shot at 1280x720) but is **not in `SHOTS` or `CUT`**: adding it changes the trailer's length and its beat grid, so it is left for a
recut. Record it alone with `NO_CUT=1 tools/sh/trailer.sh /dev/null sovereign:12`; a cut row would sit between `matriarch` and `leviathan`.

## Remaking it
The `trailer` skill (`.claude/skills/trailer/SKILL.md`) has the procedure, the anchors and the lessons.
```
tools/sh/trailer.sh                       # every shot (~40 min on a software renderer, ~4 min on a real GPU with JOBS=4), then the cut -> docs/trailer/shardfall_trailer.mp4
tools/sh/trailer.sh out.mp4 fight:8       # re-record one shot (name:seconds), then re-cut with the rest
python3 tools/trailer_cut.py /tmp/trailer out.mp4   # re-cut only (beats, captions, finish), after `. tools/sh/env.sh`
```
- Shots and their staging: `tools/trailer.gd` (`_setup`, `_act`, the camera director `_cam`). The order, beats
  per shot, captions, fades, sound levels and music: `tools/trailer_cut.py` (`CUT`, `music()`).
- Recorded at `SIZE` (default 1920x1080); the cutter scales bars, captions and bloom to the clips. Windows: see the skill.
- A shot starts at the frame its log prints as `REC <frame>`; the frames before it are the load.
- Record each shot a second or two longer than its beats (`beats * 0.51 s`) so the cut has no frozen end.
