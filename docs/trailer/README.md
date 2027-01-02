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

## The combat trailer (step 594)
`docs/trailer/evoshard_combat_trailer.mp4`: 71.5 s, the same look and music, about fighting only. The owner asked for "a big focus on the combat and
different weapons and how stuff works and tiers of weapons and status effects", without "a bot that just attacks standing in one spot".

| Beats | What it shows | Takes |
|---|---|---|
| 0-28 | read the warning, make it pay, parry (the third in a row is a Counterburst), a charged blow, never stand still | `c_read`, `c_parry`, `c_charge`, `c_rifle` |
| 28-60 | the eight kinds of weapon, one family fighting for each, all 23 families named in the small print | `c_twin` `c_spear` `c_axe` `c_hammer` `c_shot` `c_lob` `c_talons` `c_staff` |
| 60-84 | seven grades: one Lance planted seven times, then in the hand, a grade every two beats up to Omega | `c_row`, `c_tiers` |
| 84-112 | two statuses make a reaction: Shatter, Conduct, Blight Flare, Sunder, Arc Bleed, Overload | `c_shatter` ... `c_overload` |
| 112-140 | Omega gear against a crowd, a Custodian and two packs, then the logo | `c_mob` `c_last` `c_twin` `c_star` |

- **The pilot** (`tools/trailer_combat.gd`, `FIGHTS`) plays through the real sticks and buttons: it circles, leaves red warnings before they land, goes in for a few
  blows, comes out, and parries what it can. It logs every hit, parry, evade and reaction as `EV <s> <what>`, and its speed twice a second.
- Takes differ from run to run, so record three of each (`name@1`, `name@2`, ...) and pick from the logs. `CUT` in `tools/combat_cut.py` starts each take a whole
  number of beats before one of its events.
```
RATE=240 TRAILER_DIR=raw JOBS=3 tools/sh/trailer_combat.sh c_read@1:7 c_read@2:7 c_twin@1:5 ...
RATE=240 tools/sh/trailer_blur.sh raw clips c_read@1 c_twin@1 ...
python3 tools/combat_cut.py clips out.mp4
```

## The endgame showcase (step 714)
An all-in-one introduction to what waits after the story: Gate Siege, the difficulty modes, Second Floors, Distorted dungeons, the Lantern Deep, the Long Wager,
Overload, Aether Faults and Challenge Runs. Each chapter says what it is, how it works and why to try it, over staged real play. 3 min 39 s, the trailer's look and track, narrated by **Alfred,
the saved voice `butler`** (`narrate.py --voice butler`, which needs `$PATCH_VOICE`, so the PC): he shows a guest the rest of the house.
- **Words**: `docs/trailer/endgame_script.json` (one entry a line; `narrate.py build` reads it). Facts in it were checked against the GDD and `compendium_endgame.gd`.
- **Shots**: `tools/trailer_endgame.gd`, one `s_<name>()` each: it builds the real screen, room or boss through the game's own calls, then a pilot plays it. `s_` shots are the
  siege, `m_` the modes, `b_` bosses and second floors, `d_` Distorted, `e_` the Deep, `w_` the Wager, `v_` Overload, `f_` Faults, `c_` Challenge Runs.
- **Cut**: `tools/endgame_cut.py`. `shots(line, caption, (clip, start, share, dB) ...)` gives every line its own pictures, `CHAPTERS` its title, unlock line and place in the track.
  Lines last as long as they are spoken, so the cut re-times itself once the voice exists; without it the length is a guess and the words are subtitles in the lower bar (`--subs` keeps them with the voice).
```
. tools/sh/env.sh; mkdir -p proj; cp docs/trailer/endgame_script.json proj/script.json
$PATCH_VOICE/venv/Scripts/python tools/patch_video/narrate.py takes proj --voice butler   # on the PC (skill patch-video): four takes a line
$PATCH_VOICE/venv/Scripts/python tools/patch_video/narrate.py page proj          # listen and pick, then: narrate.py build proj "picks"
TRAILER_DIR=clips JOBS=4 tools/sh/trailer_endgame.sh $(python3 tools/endgame_cut.py clips proj x --shots)
python3 tools/endgame_cut.py clips proj out.mp4                        # --only siege,modes  --draft
STRIP=1 SIZE=640x360 JOBS=3 tools/sh/trailer_endgame.sh m_wedge:6      # a contact sheet, two pictures a second
TIMES=1 $GODOT --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/trailer_endgame.gd -- m_wedge 6   # no picture: hits, foes, errors (20 s)
```
- **Moves and titles**: `tools/trailer_moves.py`. `MOVES` in the cutter names the move into each chapter (push, whip, tear, dark, light); it lives in the last 15 and first 24 frames of the two
  shots, so the cut stays on its beat. Menus dissolve. Look at every join a few frames apart: a push into a bare floor, or a clip that opens on fog, shows only there.
- **Second takes** (`siege_b`, `c_run_b` ...): the same shot recorded with `SEED=7` into another folder, renamed with `_b`: `c_run f_room f_solarch v_fight s_wave siege w_tide d_court e_gate:10 d_dark b_klaxon e_ambush`.
- **Whole video at its best**: clips recorded as below, `WIDTH=2560` for the cutter, then scale that down for the 1080p and phone copies.
- **As short videos, one a section **: recorded at 2560x1440 and 240 pictures a second, blended to 60 with motion blur, then `tools/sh/endgame_clips.sh`: ten videos of
  18-25 s, each with its title, music and the logo; 1080p60 under 30 MB, and a 1440p master.
```
printf '[display]\nwindow/size/borderless=true\n[editor]\nmovie_writer/mjpeg_quality=0.95\n' > override.cfg     # Windows cuts a window with a title bar to the monitor's height; delete it afterwards
RATE=240 SIZE=2560x1440 TRAILER_DIR=raw JOBS=3 tools/sh/trailer_endgame.sh $(python3 tools/endgame_cut.py x proj x --shots)   # 53 min; b_fall with SEED=1
RATE=240 QUALITY=1 tools/sh/trailer_blur.sh raw clips; JOBS=2 tools/sh/endgame_clips.sh clips proj out                       # 8 min, 19 min
```
  Three recordings at once: five left the PC (16 GB) without memory. Camera shake is turned down at `RATE` 240, or a hard hit shows double.
- The long cut is the same command at 1080p without `RATE` (13 min, `JOBS=3`; cut 8 min). Words get a dark fade behind them, darker over menus (`MENUS`). Videos, clips and voice files are not committed.
- In a container record at 1280x720 (about 1.2 frames a second in all, 3 h for the set); never change `trailer_endgame.sh` while it runs.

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
