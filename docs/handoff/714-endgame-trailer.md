# Handoff: Step 714 - the endgame showcase trailer (narrated)
Branch: claude/festive-faraday-pl2y5j (pushed: yes, main merged in, not merged to main)   Base: main @ 514d0800
Model/effort suggested: Sonnet, medium: the building is done; what is left is the voice, recording, looking and cutting.
The owner's words: "cinematic trailers showing the various game modes and end game activities in this game and how they work ... gameplay and scenes from it and should look
super AAA ... an all in one video showing each endgame activity and also siege and the difficulty modes ... an introduction to each and entice the player to try these things out.
You can use the Alfred voice for it we use for the patch notes." **Alfred is the saved voice `butler`** (this note said `rival` at first: wrong).
## Done (verified)
- Words: `docs/trailer/endgame_script.json`, facts checked against the GDD and the Compendium. The owner has not read or approved them yet.
- All 35 shots: `tools/trailer_endgame.gd`, each looked at as a small contact sheet. Not re-looked at after the last edits: `b_fall`'s later start, `c_run` without the HUD log, `e_lode` without the shield bubble.
- Cutter: `tools/endgame_cut.py`, run end to end on test clips with a stand-in voice and with subtitles. Never run on the real clips yet.
- Unit tests and bot runs: not run, not needed (tools and docs only).
## Not done / rough
- The voice: nothing recorded. The jabs in the script have no `alt` spellings yet (skill `patch-video`, section 2): add them first.
- Recording at 1920x1080 on the real graphics card. The cloud session is recording a 1280x720 set with subtitles as a fallback; don't wait for it or look for its clips.
- The cut, its loudness check and its sheet; a phone copy.
## Decisions already made (don't reopen)
- One all-in-one video, nine chapters plus an opening and the logo, about 3 min 20 s; the trailer's look (2.39:1, approved grade) and "The Last Chapter" track.
- Every line has its own shots and the cut follows the spoken length, so record the voice **before** the footage: `--shots` then asks for the right lengths.
- The Long Wager's marks have no shop yet: never say what they buy. No KOs on camera, no red captions, no change to `scripts/` for the trailer.
- Videos, clips and voice files are never posted anywhere; clips and voice files are never committed.
## Next
1. Add `alt`s, `narrate.py takes` (jabs 8, the rest 4), then `page`: send the owner `listen.html` and wait for the picks; `build` with them.
2. Record with the list from `endgame_cut.py <clips> <proj> x --shots` at 1920x1080 (`JOBS=3`; five ran out of video memory in step 594). Look at a strip of every clip; enemies roll their own moves.
3. Cut, check loudness (game at least 20 dB under the voice) and a frame every 4 s, make a phone copy under 30 MB, send both to the owner.
4. `docs/trailer/README.md` has the section and the commands; correct the length, delete this note, ship.
## Start with
Skills: lean-session, session-sync, patch-video, trailer. Commands: `docs/trailer/README.md` "The endgame showcase". Check needed: none (tools and docs).
