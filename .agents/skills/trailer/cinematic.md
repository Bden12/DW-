# Trailer: what is filmed and how to make it cinematic

Part of the `trailer` skill; `SKILL.md` says when to read this.

## Step 590: the opening duel and motion blur (where anything below disagrees, this wins)
The owner on the 589 cut: "the first 25 seconds are rough", and of the standoff: "their movement is not fluid, they awkwardly move towards each other".
- **Never slide a posed body.** That standoff held both in a wind-up pose while the film moved them half a metre. In `trailer_opening.gd` each fighter has a
  speed that eases toward what the shot asks, its place is the sum of that speed, and the legs get the speed it really has. Start a shot mid-stride (`in_stride`).
- **No held wind-up (`HOLDS`) in a quiet shot**: the model trembles in it (sin at 61 rad/s, 1-2 px in a wide): a warning in play, a stutter in a film.
- **Find a stutter by tracking a patch of the picture**, not by counting repeated frames: a tremble has none. Good motion rises and falls once a step.
- **Record at 240-480 and blend down** (`RATE`, `trailer_blur.sh`): real motion blur, and sampling noise goes. It suits every shot; mixing shows.
- **One scene, told in shots**: wake, who has come, walk, run, meet on the drop, answer, comeback. Same two bodies, same screen side, one line of action.
- **Land blows by their contact frame**: `_strike(beat, who, move, secs)` starts the move early enough. Show the weapon that is parried.
- **Play shots: above the fight and close** (pitch 26-36, distance 5-8, fov 36-40), riding with a soft lag. Low and far showed a flat navy sky and a heap of foes.
- **A runner's flame** stays on the blade only with `local_coords`.

## Step 589: what replaced the long takes (where this and step 275 below disagree, this wins)
- **2-4 s a shot, one move each**, cut right after it lands. The step 275 fault was empty shots, not short ones; long autopilot takes were worse.
- **Hero left, foes right**, spread in depth so each reads.
- **Change place, form and weapon every shot.** RARE gear: a legendary's own effects (and what enemies drop: `Pickup`) cloud the picture.
- **Use the films.** Their cameras are directed and they are the game's own engine. Start a shot just after a film's own cut
  (`ffmpeg … select='gt(scene,0.12)',showinfo` lists them), or a stray frame flashes up at the join.
- **Never slow a clip in the cutter** (repeated frames judder): record it again with `SPEED=0.91`.
- **Let a finisher play whole** (8 beats: blows, then the boss burning) instead of halves of two.
- Skyreach at a low camera shows black voids and wall ends: show it by the Starhook film. The Lantern Deep is too dark to film.
- A caption is large, plain and may stay up over several cuts; most shots have none. No black card, no floating words, no prompts.

## What a shot must do (step 275: the owner found the step 273 cut choppy and empty)
That cut had 24 shots in 117 s, and about 35 s of them were a landscape, a run through grass or a chest with
nothing else going on. **Choppy is not only cut rate: it is cutting between shots that each say nothing.**
1. **One idea, and a change.** Write the shot as "X happens, so Y": the beetle lunges → it is parried; the
   hero stands → is changed; the arena is dry → it floods. No change, no shot. Running, jumping on grass, panning over a
   view and standing by a chest are not shots. Show a place by what you do there (the siege is Gloamfen).
2. **Fewer and longer.** 12-14 shots in under 90 s; 5-9 s for a fight, so it can start, turn and land. Nothing under 3 s.
   There is no right average length: cut when the point is made, not to look busy.
3. **The change lands on camera.** Note the second it happens, set `skip` in `CUT` so the dead lead-in is off, and
   cut within 2 s after it. Tune the foe's HP so it falls inside the shot; a fight that never resolves reads as idle.
4. **Cause links shots**: evolve → the new body walks to the portal → white flash → another realm. Put the question
   first (a boss rises) and answer it last (that boss breaks). No logo and no empty vista at the start.
5. **Keep the eye still across a cut.** The subject stays near the middle third, the camera follows softly (`_track`),
   moves in one direction per shot and ends slow. Straight cuts; one flash or fade per act, for a reason.
6. **Highs and lows.** After three fights give a quiet one (evolve, portal), then build. End on the biggest moment.
7. **Readable at a glance, muted.** No floating words (`_on_node` hides name plates, popups, loot labels; numbers are
   off), no white hit flash (`_tame`), three to five foes chosen for the shot (`_squad` after `_clear_enemies`), one
   weapon, spells rare. Distance 8-13 and pitch 14-25 in the open; bosses pitch 25-33, distance 10-18, inside the walls.
8. **Check it as a strip**: one frame every 0.5 s (`tools/sh/trailer_strip.sh`). If four frames in a row look alike, fix the shot.

Sources (read Dec 2026): Derek Lieu, "More trailer editing is not better trailer editing" and "Professional video
editing tidbits" (dereklieu.com); M. J. Cauller, "Salvage your game trailer" and "Worst trailer mistakes"
(gamedeveloper.com); Keywords Studios, "5 top indie trailer tips" (60 s is the target, 90 s the limit); PC Gamer, "The art of
making effective game trailers"; Frame.io, "Editing a game promo or trailer".

**Make takes repeatable**: Elites roll random traits (`_squad` re-rolls the barrier), events drop props on the set
(`_hide_signs`), the Leviathan picks its well: pin whatever the shot depends on, and look at the strip of the take you will use.

## Sound (step 275)
- **Music leads, the game sits under it.** The autopilot never stops swinging, so at game level the attacks bury the
  track. The first fix lowered the average to 14 dB under the music and the owner still heard loud weapons: **an average hides
  clicks.** Swings and blows live over 2 kHz, where the track has room, and stood 14-24 dB above it there.
- Three parts now: `SFX_TRIM` and `SFX_GAP` in `trailer.gd` (swings -26 dB and at most one a second, blows -20 and one per 0.7 s);
  `soften()` in the cutter (treble off); `game_sound()` only ever turns a shot **down** to its `CUT` level (levelling up brought
  the swings back) and holds peaks to 8 dB over it. Boss roars, the evolution and the rise keep their level.
- **Measure by band, not by average**: `python3 tools/trailer_sound.py <clips>` prints each shot's peaks against the music in lows,
  mids and highs. In a fight no band's peaks should pass the music's own level by more than a few dB.
- A sound still sticks out: each shot's log ends with `SFX {name: count}`; trim that group in `SFX_TRIM` and re-record the shot.
- Each shot's sound rings 0.35 s into the next one, so cuts don't chop it.
- **Five hits, two risers at most** (drop, portal, card, bosses, logo). Ten booms wear out; a hit marks a turn of the story.
- The track opens 16 s nearly silent. `MUSIC_FROM` starts later and `SPLICE` drops whole bars so its silent break lands on the card.

## What is filmed, and what is not (since step 589: `docs/trailer/README.md`)
The step 275 cut filmed: rise, fight, parry, weapons, evolve, portal, siege, robots, climb, card, zero, matriarch, leviathan, title. Still in
`trailer.gd` but cut for having no change in them: `vista`, `fen`, `lab`, `camp`, `chasm`, `meteor`, `reward`, `geyser`, `gate`,
`shock`; `storm`, `crown` (now one take: `leviathan`) and `ambush` (needs a lower camera). Not yet filmed: the
hunt (`arena.forced_field_hunt = 1`), the other events, the Spire's secrets, a rare drop from a kill.

## Staging lessons (step 273)
- **Events fire on their own when the player stands near**: `meteor` had already landed before `REC`. Set
  `_ev.fired = true` in `_setup` and clear it just before `fire_event`.
- **Waves need a head start**: start the siege off camera and open `REC` on a condition (`_boss_up`), or the shot
  is over before the walkers arrive. Film lanes from the side, with the gate behind them, not over the Wardheart.
- **Local wildlife crowds a staged squad**: `_clear_enemies(at, radius)` first, then spawn at fixed offsets.
- **Keep the horizon near the top bar** (start pitch about 20 and up): the flat sky renders much darker than its
  set colour on Godot 4.4 while fog is on, near black in regions 2 and 3.

- **Colour in the cutter**: blend the bloom and the vignette in RGB, and convert the full-range clips to TV range.
  Done in YUV (cuts before step 273) the bloom tinted everything purple, the vignette crushed the dungeons, and
  the bars came out grey. Compare one frame of the cut with the same raw frame after any change to the finish.

## Making it cinematic (what step 60 learned)
- **Music first.** Cut to the track's beat grid: `BPM`, `BEAT`, `MUSIC_OFFSET` in `trailer_cut.py`; every
  shot is a whole number of beats (`CUT` has beats per shot), so each hard cut lands on a beat. Find a new
  track's grid with numpy onset peaks (spacing = beat), then line the shots up with its sections (the quiet
  intro, the drop, the big section, any silent break: the logo hit goes on a silent break).
- **Director's camera** (`_cam` in `trailer.gd`): keyframes `[time, offset, yaw°, pitch°, distance, fov]`,
  Catmull-Rom between them, anchored on a point or the player. `rig.distance` and `_current_distance` are
  both set so the move is exact. For a camera that stays beside a running player, pass `yaw_deg` computed
  from the heading (see `chasm`).
- **Slow motion** is `Engine.time_scale` (0.28-0.35) for 0.7-1.2 s: parry, meteor fall, topple, crown.
  Reset it to 1.0 when the shot ends.
- **Camera angles.** Keep the camera inside the room and it can come low: pitch 25-33 at distance 10-17 in the boss
  arenas (the old 50-58 looked like a map). The Spire arena's wall pipes fill the foreground beyond about 15.
- **Game options are fair play**: `GameSettings.values["numbers"] = 2` (off; in memory,
  never saved) keeps the frame readable. The `Music` bus is muted so the game's own music never fights the bed.
- **Walking into a gate asks "Enter?"** (`DungeonDoor`): keep the player well clear and aim the camera at it.
- **Menus bring the HUD back**: `arena.hud.visible = false` every frame, not once.
- **Finish**: leave the approved lighting alone: contrast +5%, a soft bloom, a gentle vignette and the
  2.39:1 bars only (grain went in step 275: it costs a third of the file). A colour grade (cool shadows / warm lights) made it look purple and muddy; rejected.
- **Audio**: see "Sound" above. Loudness: -15 LUFS, peak about -1 dB.
- A full recording is ~40 min; record in batches in the background and look at 3-4 frames per shot with a
  contact sheet (`ffmpeg ... xstack`), not at the whole clip.
