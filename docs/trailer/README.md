# Gameplay trailer

`evoshard_trailer.mp4`: 73.5 s, 1920x1080 with a 2.39:1 letterbox, 60 fps. All of it is the game: nine shots are fights staged in the real
world and recorded with Godot's Movie Maker (no edits to the game), the rest come from the films the game itself plays (title,
evolution, boss finisher and tool films), recorded without their words. Cut on the beat grid of the camp track "The Last Chapter"
(117.5 BPM, `assets/music/camp_the_last_chapter.ogg`, the owner's own track).

| Time | Clips | Caption | What you see |
|---|---|---|---|
| 0:00 | `f_below`, `f_run91`, `f_duel` | | a shard falls, Cindrel wakes, a Warcaller waits under the moon |
| 0:06 | `f_duel` | | the drop: they clash |
| 0:08 | `p_cleave`, `p_quake` | Fight up close | Cindrel's Greatblade on a pack; Magmaul's Warhammer in Aetherworks |
| 0:14 | `p_burst` | Chain your parries | Pyrefang, surrounded, opens the crowd with a Counterburst |
| 0:16 | `f_run91` x3 | Four realms to cross | Saltmere, Gloamfen, through a wall in Aetherworks |
| 0:22 | `f_hook91` | | the Starhook, isle to isle over Skyreach |
| 0:27 | `p_twin`, `p_shells`, `p_spear`, `p_scatter` | 23 weapon families | Twinblades, Launcher and Inferno Pillar, Spear, Scattergun |
| 0:35 | `f_evo_*` | Choose your evolution | one face opens its eyes; Pyrefang, Magmaul, Flarelock, Ashveil |
| 0:45 | `f_below` | Face what waits below | the four region bosses, on the track's silent break |
| 0:47 | `rise`, `f_fin_cindrel` | | the Spire Leviathan comes up; Ember Dance ends it |
| 0:53 | `matriarch`, `f_fin_flarelock` | | the Gloam Matriarch leaps; Full Battery ends her |
| 0:59 | `f_fin_pyrefang`, `f_fin_magmaul` | | Red Hunt round the Zenith Sovereign; Mountainfall on Specimen Zero |
| 1:05 | `f_duel` | | the last leap, into white |
| 1:07 | `title` | | the logo |

Every shot is a whole number of beats, so every hard cut lands on a beat. `MUSIC_PARTS` picks three stretches of the track, so its drop
lands on the first clash, its silent break on the line of bosses and its last bar line on the logo. The game's own sound sits well under the
music (`tools/trailer_sound.py` checks it band by band).

Step 589 (29 Dec 2026) made this version, after the owner called the 89 s one awkward and janky. The older shots are still in `tools/trailer.gd`.

## Remaking it
The `trailer` skill (`.claude/skills/trailer/SKILL.md`) has the procedure, the anchors and the lessons.
```
tools/sh/trailer.sh                       # every film and shot, then the cut -> docs/trailer/evoshard_trailer.mp4 (JOBS=4 on a real GPU)
tools/sh/trailer.sh out.mp4 p_twin:5      # re-record one shot (name:seconds), then re-cut with the rest
tools/sh/trailer_films.sh f_duel          # re-record one film
python3 tools/trailer_cut.py /tmp/trailer out.mp4   # re-cut only, after `. tools/sh/env.sh`
```
- Staged fights: `PLAY` in `tools/trailer.gd`. Order, beats, start times, captions, sound levels, music: the tables at the top of `tools/trailer_cut.py`.
- Recorded at `SIZE` (default 1920x1080); the cutter scales bars, captions and bloom to the clips. Windows: see the skill.
- A shot starts at the frame its log prints as `REC <frame>`; the frames before it are the load. Films start at 0.
- Enemies roll their own moves: look at the strip of every new take (skill, "Looking at a shot") before cutting with it.
