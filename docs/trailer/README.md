# Gameplay trailer

`evoshard_trailer.mp4`: 75.6 s, 1920x1080 with a 2.39:1 letterbox, 60 fps with real motion blur. All of it runs in the game's engine with
the game's own creatures, moves and effects. It opens on a duel choreographed for the trailer (`tools/trailer_opening.gd`); nine shots are
real fights staged in the game's world; the rest come from the films the game itself plays (title, evolution, boss finisher and tool films),
recorded without their words. Cut on the beat grid of the camp track "The Last Chapter" (117.5 BPM,
`assets/music/camp_the_last_chapter.ogg`, the owner's own track).

| Time | Clips | Caption | What you see |
|---|---|---|---|
| 0:00 | `f_open` | | Cindrel wakes; a Warcaller walks in under the moon; they stalk, then run |
| 0:08 | `f_open` | | the drop: spear on blade, a leap over the sweep, three cuts, thrown; the ember takes the blade and it goes back in |
| 0:16 | `p_cleave`, `p_quake` | Fight up close | Cindrel's Greatblade on a pack; Magmaul's Warhammer in Aetherworks |
| 0:20 | `p_burst` | Chain your parries | Pyrefang, surrounded, opens the crowd with a Counterburst |
| 0:22 | `f_run91` x3, `f_hook91` | Four realms to cross | Saltmere, Gloamfen, through a wall in Aetherworks, over Skyreach by Starhook |
| 0:29 | `p_twin`, `p_shells`, `p_spear`, `p_scatter` | 23 weapon families | Twinblades, Launcher and Inferno Pillar, Spear, Scattergun |
| 0:37 | `f_evo_*` | Choose your evolution | one face opens its eyes; Pyrefang, Magmaul, Flarelock, Ashveil |
| 0:47 | `f_below` | Face what waits below | the four region bosses, on the track's silent break |
| 0:49 | `rise`, `f_fin_cindrel` | | the Spire Leviathan comes up; Ember Dance ends it |
| 0:55 | `matriarch`, `f_fin_flarelock` | | the Gloam Matriarch leaps; Full Battery ends her |
| 1:01 | `f_fin_pyrefang`, `f_fin_magmaul` | | Red Hunt round the Zenith Sovereign; Mountainfall on Specimen Zero |
| 1:07 | `f_duel` | | the duel's last leap, into white |
| 1:09 | `title` | | the logo |

Every shot is a whole number of beats, so every hard cut lands on a beat. `MUSIC_PARTS` picks three stretches of the track, so its drop
lands on the first clash, its silent break on the line of bosses and its last bar line on the logo. The game's own sound sits well under the
music (`tools/trailer_sound.py` checks it band by band).

Step 590 (29 Dec 2026) made this version: the owner found the first 25 s rough and the two fighters' walk toward each other stiff. Step 589 was
the short-shot version before it. The older shots are still in `tools/trailer.gd`.

## Remaking it
The `trailer` skill (`.claude/skills/trailer/SKILL.md`) has the procedure, the anchors and the lessons.
```
# raw takes at 240 pictures a second (480 for the opening: about 8 min), then blended to 60 with motion blur, then the cut
RATE=480 TRAILER_DIR=raw480 tools/sh/trailer_films.sh f_open
RATE=240 TRAILER_DIR=raw240 JOBS=4 tools/sh/trailer_films.sh f_below f_run91 ...   # and NO_CUT=1 tools/sh/trailer.sh x p_cleave:4 ...
RATE=480 tools/sh/trailer_blur.sh raw480 clips; RATE=240 tools/sh/trailer_blur.sh raw240 clips
tools/sh/trailer.sh out.mp4 p_twin:5      # re-record one shot (name:seconds), then re-cut with the rest
tools/sh/trailer_films.sh f_duel          # re-record one film
python3 tools/trailer_cut.py clips out.mp4           # re-cut only, after `. tools/sh/env.sh`
```
- The opening duel: `tools/trailer_opening.gd` (times in beats). Without `RATE` everything records at 60 for a quick look.
- Staged fights: `PLAY` in `tools/trailer.gd`. Order, beats, start times, captions, sound levels, music: the tables at the top of `tools/trailer_cut.py`.
- Recorded at `SIZE` (default 1920x1080); the cutter scales bars, captions and bloom to the clips. Windows: see the skill.
- A shot starts at the frame its log prints as `REC <frame>`; the frames before it are the load. Films start at 0.
- Enemies roll their own moves: look at the strip of every new take (skill, "Looking at a shot") before cutting with it.
