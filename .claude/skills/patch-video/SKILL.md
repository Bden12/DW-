---
name: patch-video
description: Write EvoShard patch notes and turn them into a narrated video, with a saved voice (Alfred the butler, or the cold rival) reading them over in-game footage of each change, game sound far below the voice (tools/patch_video/). Use for "make the patch notes / a patch notes video", "read the notes in the rival voice", or redoing a line or shot of one.
---

# Patch notes video

Result: `<out>.mp4` (1080p60) and a phone copy under 30 MB. Model: December 27-28 (2:42, 36 shots). A session makes it in
about an hour, most of it recording in the background.

## 1. The notes
- Work from what **merged**: `git log origin/main --since=<date> --no-merges`, and the GDD page or diff behind each step. Real numbers, no step
  numbers or file names. Leave out tools, docs and work still on a branch. `playtest-round` §3 has the written notes' shape.
- The game is **EvoShard**, never its old name.
- Say what changed for the player; if something was taken away, say so and what they keep.

## 2. The script (`<project>/script.json`)
A project is a folder outside the repo. Format: the head of `tools/patch_video/narrate.py`.
- **Which voice: "Alfred" is the saved voice `butler`**, a dry British butler: pass `--voice butler` (the default is `rival`, a different character). If the owner names neither, use
  the last video's. Each needs a script of its own manner: the butler is courteous, understated, with dry asides; lines for one read wrongly in the other.
- The rival: cold, clipped, thinks the listener is slow. Facts first; **about one jab per chapter**, 2-5 words.
- **A jab stays in the same line as the sentence it answers**; said alone, or after a list of stubs, it comes out flat.
- Lines of 1-3 sentences, 5-25 words. No one-word sentences in a row ("Shatter. Conduct."): make them one sentence.
- Give every jab `alt` spellings that move the pause ("How... generous."). Write numbers as words. Spell odd names as they sound if a take gets one wrong.
- 350-500 words is 2.5-3.5 minutes. Chapters: open, one per change, fixes, close.

## 3. The voice
```
N="$PATCH_VOICE/venv/Scripts/python.exe tools/patch_video/narrate.py"
$N takes <project> --only siege-2,look-1 --n 8     # jabs first: eight takes
$N takes <project>                                 # every other line: four
$N page  <project>                                 # listen.html: every take of every line, one already picked
$N build <project> "siege-2=3, look-1=6"           # narration.wav + timing.json
```
- **You can't hear it.** The suggested take is only the clearest one; it can't judge acting. Send `listen.html` (`--only` the jabs, unless asked for all)
  and wait for the owner's picks before the final cut. "Line X is off" → more takes or a new `alt` for that line only.
- The voice is an original character. Never clone or imitate a real person or voice actor; for another voice, describe a new one (`voice.md`).
- `voice.md`: setting up `$PATCH_VOICE`, making a new voice, what was tried. Read it only for those.

## 4. The footage
- One shot per change, showing it **happen** (rules: skill `trailer`, "Rules for a shot"). `shots.md` lists what records what; read it before writing a new shot.
- Record on `main` in a worktree of its own, after `tools/sh/import.sh`. **Try one shot small first** (`SIZE=640x360`) and look at it: missing art shows as plain
  balls and blocks, and `rec.sh` prints "piece missing".
```
tools/patch_video/rec.sh <project> "bell:46:ordeal_play:style=parry,,err=0.02,,level=8" "heart:26:patch_video/shots:heart,,saltmere"
tools/patch_video/sheet.sh sheet.png <project>/clips/*.avi          # ten frames a clip: pick each `at` from this
```

## 5. The cut
`<project>/shots.py` (`SHOTS`, format at the head of `cut.py`): shots by chapter, or by line when a picture must land on its words. Captions: title 1-4
words, a plain second line, no red. A bug fix has nothing to show: use ordinary play and caption it "Fixed".
```
$PYTHON tools/patch_video/cut.py <project> <out.mp4> --phone
```
Check: the printed loudness (**game at least 20 dB under the voice**), no "last frame freezes" line, and a sheet with a frame every 4 s
(`ffmpeg -i out.mp4 -vf "fps=1/4,scale=330:-1,tile=6x8" -frames:v 1 sheet.png`).

## 6. Hand over
Send the phone copy; name both files. Say what is staged, what the notes mention but the video doesn't show, and that you can't hear it.
Never post it anywhere, and commit neither video, clips nor voice files.
