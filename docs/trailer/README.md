# Gameplay trailer

`shardfall_trailer.mp4`: 117 s, 1920x1080 with a 2.39:1 letterbox, 30 fps. Recorded in the game with Godot's
Movie Maker on the Vulkan renderer (no edits to the game; the player is flown by a small autopilot and the
camera is directed by keyframes), then cut on the beat grid of the camp track "The Last Chapter"
(117.5 BPM, `assets/music/camp_the_last_chapter.ogg`, the owner's own track).

Three acts: the three realms and the way into them, the hunt and the delve, then what waits at the bottom.

| Time | Shot | Caption | What it shows |
|---|---|---|---|
| | | | **Act I: the world** (the track's quiet intro) |
| 0:00 | `vista` | A shattered world | crane move over Saltmere Flats |
| 0:05 | `fen` | Swallowed by the fen | Gloamfen: the mere, the stilt house and the mist |
| 0:10 | `lab` | Claimed by the machine | the Aetherworks Grounds and the lab dome |
| 0:14 | `camp` | Step through | the aether-tech Frontier Camp, dolly to the Realm Portal (white flash out) |
| | | | **Act II: the hunt and the delve** (from the track's drop) |
| 0:20 | `chasm` | Cross the wilds | the trestle bridge, a jump (the music drops here) |
| 0:24 | `meteor` | Chase falling stars | a field event, the shard meteor falling in slow motion |
| 0:28 | `fight` | Hunt what stalks you | an Elite-led pack, spells with trails and status effects |
| 0:32 | `parry` | Read the tell. Parry. | a parry in slow motion, then the counter |
| 0:36 | `weapons` | Every weapon fights its own way | four families in four quick cuts (the big section starts) |
| 0:44 | `reward` | Loot that lights the way | chest burst, loot beams, level-up column |
| 0:49 | `evolve` | Become something more | the evolution sequence at the camp shrine |
| 0:53 | `ambush` | Delve into living dungeons | the Spire's ambush room, wall kit, on-death bursts |
| 0:57 | `geyser` | The floor fights back | a geyser vent |
| 0:59 | `siege` | Hold the line | the Blight Siege: wards, the Wardheart and a wave on the lanes |
| 1:05 | `robots` | The machines still obey | an Aetherworks security squad against a Warhammer |
| 1:11 | `climb` | Learn every trap | the Crucible's Reactor Climb, jumps over the coolant |
| 1:20 | card | Something is awake | black, on the track's own silent break |
| | | | **Act III: the bosses** (the track's last section) |
| 1:22 | `storm` | Face what waits below | the Spire Leviathan's lightning storm, then the topple in slow motion |
| 1:28 | `crown` | | phase 3: the crown breaks, the arena floods |
| 1:32 | `matriarch` | Break what rules the rot | the Gloam Matriarch's leaps, then the Rot Tide |
| 1:39 | `zero` | Outlast what they made | Specimen Zero's beam sweep, then the Breach |
| 1:50 | `title` | | the logo |

Every shot is a whole number of beats, so every hard cut lands on a beat. The track's structure carries
the story: quiet world intro, the drop at the chasm (beat 39), the big section at the weapons montage
(beat 71), and its silent break at 80 s under the card. On top: risers into the drops, impact hits (one opens
each boss), the game's own effects ducked under the music, and a hit on the logo.

## Remaking it
The `trailer` skill (`.claude/skills/trailer/SKILL.md`) has the procedure, the anchors and the lessons.
```
tools/sh/trailer.sh                       # every shot (~40 min on a software renderer, ~6 min on a real GPU with JOBS=4), then the cut -> docs/trailer/shardfall_trailer.mp4
tools/sh/trailer.sh out.mp4 storm:11      # re-record one shot (name:seconds), then re-cut with the rest
python3 tools/trailer_cut.py /tmp/trailer out.mp4   # re-cut only (beats, captions, finish), after `. tools/sh/env.sh`
```
- Shots and their staging: `tools/trailer.gd` (`_setup`, `_act`, the camera director `_cam`). The order, beats
  per shot, captions, fades and music: `tools/trailer_cut.py` (`CUT`, `music()`).
- Recorded at `SIZE` (default 1920x1080); the cutter scales bars, captions and bloom to the clips. Windows: see the skill.
- A shot starts at the frame its log prints as `REC <frame>`; the frames before it are the load.
- Record each shot a second or two longer than its beats (`beats * 0.51 s`) so the cut has no frozen end.
