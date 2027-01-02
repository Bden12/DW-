# EvoShard – sound effects

Sounds are **synthesised**, except the combat sounds, which since step 412 are layered from **CC0 recordings**
and synthesis (§1h: every source and its licence). Only CC0 is allowed: the repo is public, and no raw recording ships,
only the finished, layered sound. There are three places a sound is made:

- **Foley (step 412): combat.** `tools/audio/foley.py` layers recordings with the forge's synthesis; baked by
  `sfx_forge.py` like the rest. `SF_FOLEY=0` renders the older pure synthesis.

- **Baked (step 50): footsteps, swings, weapon hits, impact layers, block, parry, crit, hurt,
  kill; (step 51) the floor hazards.** `tools/audio/sfx_forge.py` (numpy/scipy) renders them offline at 48 kHz into
  `assets/audio/sfx/<name>_<variant>.ogg`, like the creature models come from a Blender script.
  Offline we can afford proper DSP; see §1b. `SfxSynth.stream()` plays the baked file when it
  exists (`SfxSynth.use_baked`, on by default).
- **Recipes in GDScript (`scripts/audio/sfx_synth.gd`, `sfx_hits.gd`): everything else**
  (statuses, the Leviathan, UI), and the fallback for any baked sound whose file is missing.

```
python3 tools/audio/sfx_forge.py                      # rebake everything (then tools/sh/import.sh)
python3 tools/audio/sfx_forge.py step_grass hit_mace  # only these
python3 tools/audio/sfx_forge.py --out DIR --wav      # WAVs for listening
godot --headless --path . --script res://tools/export_sfx.gd -- out all   # the GDScript recipes as WAVs
```

## 1. What makes hits and footsteps sound good (the research behind this)
- **Layers, not one sound.** A hit is a *transient* (a few ms of bright noise: the snap that tells
  the ear "contact, now"), a *body* (a low thump or a ringing material) and a *tail* (dull
  noise that dies away). The transient sells timing, the body sells weight and material, the tail
  sells space. Each layer is cheap; together they read as one blow.
- **Material is in the resonance.** Metal rings at inharmonic partials with long decays; wood
  rings low and dies quickly; flesh and earth don't ring at all (just a thump and noise). This is
  modal synthesis: a few decaying sines per material.
- **Never the same sound twice.** Repeats are the first thing players notice ("machine gun
  effect"). Each sound has 5 variants (re-seeded recipes with jittered pitches and decays), the
  same variant never plays twice in a row, and each play nudges pitch ±5% and volume ±1.5 dB.
- **Sound follows the animation.** A footstep plays when the foot plants, not on a timer; a hit
  plays on the contact frame, together with the hitstop, spark and shake (art README §7). The
  whoosh plays at the swing, so anticipation → contact is heard too.
- **Footsteps follow the ground.** Grass rustles, dirt thuds, stone clicks, wood knocks, sand
  crunches, water splashes. The floor under the foot picks the sound.
- **Weight and size.** Big creatures step and swing lower (pitch from body height and variant
  scale); running steps land harder than walking ones; the player's steps are louder than
  enemies' so your own rhythm is always readable.
- **Mix for clarity.** Limit how many of one kind play at once, drop a sound fired again within
  30 ms (a sweep through five enemies is one hit, not a phasey stack), and let important sounds
  (kills, crits, getting hurt) steal voices from steps, never the other way round. The player's
  own sounds (steps, swings, getting hurt) skip the caps and outrank everything else of their
  kind, so a pack of enemies walking nearby never drowns out your footsteps; sounds beyond
  hearing range of the camera aren't started at all.
- **Space.** The same step rings in a stone dungeon and stays dry in the field: a reverb whose
  wet level follows how far indoors you are.

## 1b. The baked sounds (step 50): why they sound better
The GDScript recipes ran at 22 kHz with one-pole filters on white noise and a sine thump: nothing
above 11 kHz (where the tick of a step and the bite of a blade live), soft filter slopes, and the
thin "noise burst plus beep" of a retro sound generator. The forge fixes that:
- **48 kHz, real filters.** Butterworth band/low/high-passes, narrow resonant peaks for ringing
  steel, and a state-variable filter whose cutoff sweeps while the sound plays (whooshes that rise
  and fall with the blade's speed, wet flesh that falls in pitch, mud that sucks downward).
- **Particles** (many tiny damped resonant clicks, PhISEM-style) for grass, sand, gravel, bone
  crunch, splinters, debris, crackle and glass. **Bubbles** (rising-pitch sines) for water and mire.
- **Modal synthesis with beating twins** of each partial for metal plates, boards, shields, bells.
- **Two-contact footsteps**: heel, then the toe 35-65 ms later and softer, a sole scuff and the
  body's weight under them, all from the surface's own recipe.
- **Punch:** a pitch-dropping sub thump (a kick drum) under heavy blows, soft saturation (tanh)
  so lows read on small speakers, a short dark room tail, `impact_heavy` dropping the floor out on
  finishers and charged blows.
- **Loudness matched per sound** to the old recipe (`OLD_LOUD`, peak 50 ms RMS) so the in-game mix
  holds; hits and their layers sit `HOT` (1.5 dB) above it. A hard limiter (-0.5 dB) on the SFX
  bus keeps piles of hits from clipping.
- Rendered on the page "EvoShard sounds: old vs new" (step 50) for listening side by side.

## 1c. Round 2 research (step 50 listening review: "combos all sound the same, guns don't stand out")
Sources: game-audio guides and sound-design write-ups (layering, gunshots, fighting-game hits,
whooshes, footsteps; Capcom's SF seminar; Mortal Kombat 1's audio team; footstep-synthesis papers
by Turchet et al. after Farnell). What they agree on, and what it meant here:
- **A hit is several sounds, and the *weapon* owns its swing.** A blade attack is swing + impact
  + ring; a gunshot is crack/transient + body + mechanics + tail (+ sub). We had one shared
  `whoosh` for every family and **no firing sound at all** for guns: you heard only the impact, so
  guns sounded like melee. Fix: a `swing_<family>` per melee family (rapier high and clean,
  greatblade a deep rush with a low rumble, flail a chain whirr, gauntlets a short leather "fwp",
  spear and lance a forward thrust, not an arc) and a `fire_<family>` per gun (handcannon: hammer
  click + snappy boom; rifle: a supersonic N-wave crack, a thin long tail and a bolt cycle;
  scattergun: a wide bassy boom, dense tail and a pump rack; launcher: a tube "thoomp" and a
  rocket hiss; lobber: a hollow pop and a fuse fizz; burner: an ignition "fwump" and a roar).
- **Each weapon class lives in its own band and has a signature layer.** Light weapons sit high
  (rapier, twinblades, talons, rifle), heavy ones low (greatblade, warhammer, breakers, launcher);
  blades ring and tear, blunt weapons crunch and thud, piercing weapons "thuk" and pull out,
  fists slap leather, claws rake, bullets "thwack" (rifle with its crack), pellets patter, blasts
  boom with debris. Same recipe at different settings is what made them all sound alike.
- **Escalation through a combo** (fighting games: hit sounds grow with attack strength, and a
  combo should audibly build, not repeat): each combo step plays its swing and hit a little higher
  (+3.5 % a step); the finisher drops lower, adds the heavy swing and the sub layer.
- **The transient lands on the first hitstop frame; the body decays through the freeze.** Our hits
  already play on the contact frame; the bodies are now long enough to ring through hitstop.
- **Footsteps are an exciter (the foot) on a resonator (the ground)**, heel and toe as separate
  events, with shoe, surface and gear layers. Here the "shoe" is the creature (you *are* the
  creature, GDD 02): soft pads plus claw clicks that only speak on hard ground (stone, wood,
  metal), grass that swishes rather than crunches, sand that compresses with a trickle after,
  water that splashes with drips after, mire that squelches and releases with a suck.
- **Variation:** round-robin variants (we bake 5) plus small pitch/volume jitter (Sfx.play), and
  one-in-a-few extras (a board creak, a drip) so a walk never machine-guns.

## 1d. Round 3 (listening review: steps start alike, water/metal/rifle/parry/hurt weak; "like Zelda")
- **Zelda's approach** (Nintendo's sound team on BotW/TotK; their words via interviews): footsteps
  are recorded foley, central to the feel of the world, and change with speed, surface, gear and
  stealth; they prefer textured, "unrefined" natural sounds to abstract ones; hits on flesh and on
  bone sound different; rewards (an item, a solved puzzle) are musical. We follow the approach,
  never any of their sounds: hits cleaner and less wet (less saturation, a "thwap" flesh layer),
  a musical combo ladder (a semitone a step, the finisher a whole tone under), the parry a tuned
  two-note "ting", the kill's shards with a soft puff.
- **No two steps start the same.** Each step chooses how it lands (a soft roll in, claws first,
  flat, or a scuff into it), how hard, the gap between paws (and sometimes a third settling), a
  brighter or duller tilt, a fur/scale brush; footsteps get 12 variants (`STEP_VARIANTS`). The
  attack's spread across variants went from ±1 ms to ±3-6 ms, its brightness spread 2-4x.
- **Water** was a hiss. Now wading: a cavity "bloop" as the paw breaks the surface, a spray of
  droplets, a slosh, then the paw lifting with water pouring off and a few drips plinking back.
- **Metal** rang like a beep (fixed partials). Now a grating: a hollow "dunk", a short plate
  rattle with fresh random partials each step, dry claw ticks, now and then a loose panel.
- **Rifle** was a thin crack. Now the crack sits on a solid mid "pow" (250-1500 Hz), one clear
  slap back and a chunky two-part bolt with its spring; its hit has more body.
- **Hurt** now carries your creature's own short "hff!" (a formant-filtered voice) over the
  body blow, so getting hit never sounds like hitting.

## 1e. Hazards (step 51, the sfx-rework loop)
The GDD 14 floor hazards rebuilt in the forge (`hazard()` in `tools/audio/sfx_forge.py`). Each sound
is played at its phase change in `floor_hazard.gd`, so its length matches the phase it covers
(shock: off 2.0 s, warn 0.8 s, live 1.6 s; geyser: warn 1.0 s then the burst; spore: hiss 0.6 s, cloud 3.0 s).
The listening page has `cycle:shock|geyser|spore` rows that play the loop at those timings and volumes.

What the research said, and what we did with it:
- **Hum** is magnetostriction: the iron flexes twice per mains cycle, so it sits at twice the line
  frequency (100-120 Hz) with mostly *even* harmonics. `shock_hum` is an asymmetric-clipped buzz
  at 96-124 Hz that sags in pitch as the panel winds down, with its weight lifted into a 300-700 Hz
  resonance so it reads on small speakers (was 96 % below 150 Hz).
- **An arc** is a sharp snap with a fizzing tail over a dense buzz that shudders. `shock_zap` is a crack
  plus a mid "pow" for weight, then a harmonic buzz and a 2-8 kHz sizzle under one flickering
  (`sputter`) envelope, stray snaps, and a spit as it dies. `shock_crackle` (the tell) is a spark train
  coming thicker and brighter, a whine climbing like a capacitor filling, and a rising buzz; it never
  fades before the zap. `shock_tick` (idle) is one to three soft snaps, kept below 7 kHz.
- **A geyser** erupts when gas bubbles swell the pool into a bulge that ruptures into a fountain.
  `geyser_rumble` is large Minnaert bubbles (120-450 Hz) coming faster over a rising rumble, steam
  starting at the end. `geyser_burst` is the rupture (a "thoom" and a hollow pop), a roaring jet whose
  lowpass falls away, a hiss, and its afterlife: the column raining back (droplets).
- **The cave-in vault** (step 266, GDD 09): `vault_rock_warn` is grit trickling from a cracking roof as a rock's
  circle appears; `vault_rock_fall` a crack on contact, a low thud and skittering chips; `vault_rumble` a long swelling
  rumble with grinding and falling grit, played every 5 s of the collapse at a lower pitch and louder each time (the
  deepening); `vault_seal` the cave-in itself, rocks piling for a second and settling.
- **Sinking sands** (step 270, GDD 09): `sand_pour` a long hiss of falling sand over a low hum; `sand_heartbeat` two muffled
  thumps, played faster as the sink meter fills; `sand_drag` the slide under, a gulp of grit and a thud; `slab_crack` stone
  splitting as a cracked slab starts to shake; `sand_ripple` something stirring under the sand before a mound rises.
- **Laser runs** (step 295, GDD 14 "Laser runs"): `run_klaxon` a two-tone blare stepping low-high-low with a hard edge on
  each step, played as the plate starts the run; `purge_hum` one heavy mains throb with a hot sizzle, played on each beat of
  the purge wall's floor band (faster and pitched up as it nears you, never on a timer of its own); `power_down` the kill
  switch: a relay clunk, every beam's hum sliding down to nothing, a last crackle.
- **Crackle and hiss** in procedural fire and steam are sporadic stochastic impulses over filtered noise.
  `spore_hiss` is gas forced through a rubbery cap: a stuttering hiss gliding 0.9 -> 5 kHz, wet spits,
  and a creak of slowing low ticks. `spore_burst` is a puffball "pmf" (one to three caps), a dusty puff,
  the cloud as a soft airy swell, and spore dust settling.
- Variants start differently: which layer leads (a spit, a double tick, a big gloop, a second spurt).

**Round 2 (verdicts: geyser and spore passed; all four shock sounds "both need work").** Round 1's
shock buzz was a smooth synthesised tone with noise clicks laid over it: a buzzer, not an arc. In a
real arc the buzz *is* the sparks (a Jacob's ladder's sharp intermittent buzzing, its pitch falling
as the arc stretches); Farnell's arc patch syncs chirp-impulse crackles to the hum and switches them
with a random gate (noise, big gain, clipper, lowpass). So the shock sounds are now built from one
`spark` (a pressure pulse for body, a chirp sweeping down in ~2 ms, a tick, the panel's metal ringing)
and an `arc_train` of them, one per cycle with jittered period: `shock_zap` is a snap, then that
train at ~110-140 Hz drooping in pitch under an `rgate`, crackles riding it, stuttering out;
`shock_crackle` is sparks speeding up (~7 -> ~120 a second) until they fuse into the buzz as the zap
lands; `shock_hum` is the train powering down (pitch drooping, thinning out: "off, safe");
`shock_tick` is a clean spark with a hint of ring. Sources: [Farnell's arc practical](https://mitp-content-server.mit.edu/books/content/sectbyfn/books_pres_0/8375/designing_sound.zip/practical16.html),
[a Jacob's ladder that drops in pitch as the arc lengthens](https://hackaday.com/2015/03/05/11000-volt-jacobs-ladder-sounds-like-a-lightsaber),
[PhISEM (Cook)](https://www.cs.princeton.edu/~prc/ChucKU/PerryCookPhysicalModelingGameSoundCon2014.pdf).

**Round 3 (round 2's shock: all "both need work"; the user: "fake / synthetic" and "messy / noisy",
and chose a *stylised game zap*: clean, readable, a tonal "zing").** Two faults in round 2: every
spark rang the same fixed 1.25 kHz "panel" resonance (a steady whistle under everything), and an
irregular impulse train at 100+ Hz reads as static mush, not a buzz. Lesson: *realism by physics is
not the target when the user wants stylised; ask for the direction after one failed round.* Now
three clean layers: `crackles` (sparse crisp clusters of 2-6 clicks), `zing` (an FM tone falling
fast), and a smooth `fm` buzz (sidebands at the buzz rate) with a throb. One clear shape per state:
idle `shock_hum` a soft FM hum sliding down and going pure; warning `shock_crackle` buzz pulses
coming faster (~5 -> 25 a second) and higher until they hold; live `shock_zap` a crack and zing,
the throbbing buzz with crackles, and a falling "tsew" when it switches off; `shock_tick` a crackle
and a tiny "tsing".

**Round 4 and the verdicts.** Round 3 passed for hum, crackle, zap and the cycle; the tick still
needed work. Round 4 made the tick the zap in miniature (a click and a tiny falling zing): the user
judged round 3's tick better and the cycle about the same, so round 3's tick ships. It is at -20 dB
in game; revisit it only if it stands out in play. Final: geyser and spore from round 1, the shock
panel from round 3. On Hard (`HARD_DEAD_MULT` 0.8) a geyser's period is 2.76 s, so the 2.1 s
burst's rain-back overlaps the next rumble by ~0.35 s (harmless); the 1.36 s shock hum still ends
inside the shorter 1.6 s dead time. `SfxSynth.SOUNDS` lengths only size the fallback recipe: the
voice pool plays a baked file to its end.

Sources: [Farnell, *Designing Sound*, practicals (fire, electricity)](https://mitp-content-server.mit.edu/books/content/sectbyfn/books_pres_0/8375/designing_sound.zip/practical16.html),
[transformer hum at twice line frequency](https://www.hubbell.com/acmeelectric/en/faq-examples),
[audible noise: whine, hum and buzz](https://applied-ee.github.io/ee-notebook/docs/fundamentals/magnetics-in-practice/audible-noise),
[the acoustics of bulge rise and rupture at Strokkur geyser](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12433364/),
[electricity sound layers](https://morphic.com/resources/sounds/electricity-sound-effect),
[Chadwick & James, animating fire with sound](https://www.cs.cornell.edu/projects/Sound/fire/),
[disruptive audio (warnings that irritate)](https://uxdesign.cc/disruptive-audio-when-sound-works-against-the-game-design-goals-e134a9b2a117).

## 1f. The Spire Leviathan (step 52, the sfx-rework loop)
Round 1 of `lev_roar`, `lev_breach`, `lev_crash`, `crystal_shatter`, `water_jet`, `flask_smash` and
`burrow_rumble` (`leviathan()` in `tools/audio/sfx_forge.py`). The old recipes were 87-99 % below 150 Hz
(roar, crash, burrow) or all above 1 kHz (crystal); the new ones keep weight in 150-1500 Hz too.
What the research said (search results only; most design blogs refuse automated fetches):
- **Creature roars** are several real vocal layers, pitched and processed so no single source shows;
  a wet character comes from gargle and underwater-voice layers, and a repeated identical roar breaks
  immersion. So `lev_roar` is a rough voice (harmonics, an unsteady pitch, a sub-harmonic growl) through
  big low vowel formants, with a ~30 Hz water gargle, bubbles, breath, and a growl that rattles out; the
  first 100 ms differs per variant (indrawn hiss, a bark, a slow swell).
- **Big water entry** is an impact, a low bubble "body" (large trapped bubbles are loud and low) and
  spray, and the tail (water rushing back and bubbling) is what says the water was deep. `lev_breach` is a
  thoom and hollow pop, a sheet of spray whose lowpass falls, bubbles and a rain of droplets.
  `lev_crash` is the dry opposite: crack, thud with a mid "pow", flagstones ringing, skittering rubble.
- **Glass** is a crack, a denser shatter body, then a tinkle of shards as separate quiet layers.
  `crystal_shatter` adds a chime of the crystal itself and puts the shards on a pentatonic ladder so they
  never clash (the rewards-are-musical rule); `flask_smash` is lower, wetter and shorter (liquid, bloops).
- `water_jet` is a hiss whose band narrows and drops as pressure falls, with turbulence and drips after;
  `burrow_rumble` is a growing groan with gravel and stone knocks.
Sources: [creature vocal layering](https://violetrecording.com/how-to-design-a-creature-sound/),
[wet creature vocals](https://boombox-post.squarespace.com/blog/2021/11/9/lunch-and-learn-creature-vocals-concept-and-design),
[monster roar design](https://www.teamjunkfish.com/post/audio-blog-01-monster-roar-sound-design),
[bubbles in big splashes (NASA)](https://svs.gsfc.nasa.gov/20052),
[glass shatter layers](https://pixflow.net/blog/?p=90147).
Verdicts: all seven "New is better" in round 1; baked into `assets/audio/sfx/` and listed in `BAKED`.

## 1g. Menus and places (step 412, the sfx-rework loop)
`ui_move` `ui_confirm` `ui_back` `ui_start` `void_pass` `keeper_chirp`, baked from `places()` in the forge.
- **Menu sounds must survive the hundredth repeat** ([UI sound for indie games](https://bugnet.io/blog/ui-sound-design-for-indie-games)):
  the cursor is mostly touch, quieter and shorter than before; only a pick has weight.
- **Direction carries meaning** ([UI audio from a UI design view](https://www.audiokinetic.com/en/blog/approaching-ui-audio-ui-design-perspective-1)):
  picking rises A to D, backing out is the same two notes falling.
- **One key.** The title theme and stingers are in D minor; the old `ui_start` rang an A major chord over them. The family
  is tuned to D, the start chord has no third, and `Sfx.ui` shifts pitch by 0.3 % at most. Variants differ in touch, never in note.
- **Glass** uses a struck wine glass's partials, 1 : 2.32 : 4.25 : 6.63 ([modal ratios](https://csound.com/manual/misc/modalfreq/)).
- **`void_pass`** measured 85 % below 150 Hz (a rumble on small speakers); now 30 %, with a short gap before the landing.
- **`keeper_chirp`**: the keepers are people since step 301, so it is a whistle, high and rising to read as friendly
  ([robot sounds](https://spectrum.ieee.org/robot-sounds)).
Verdicts: all six "New is better" in round 1. The step 51 pipes and pups and the five `elem_*` were judged too: good as they are.

## 1h. Combat from real recordings (step 412)
The user's verdict on the synthesised combat: fake, weightless, blurred together, not fitting the moment. Now
every swing, blow, report, blast, impact, block, parry, crit, hurt and kill is a recording (or several) for the contact,
with synthesis for weight, air and magic.
- **One job each**, so six sounds at once read as one blow: the swing is air above 250 Hz; the hit leads (80 Hz-8 kHz);
  the material is a colour with no low end of its own, 6 ms behind; `impact_heavy` is only 40-200 Hz; `crit_ring` only sparkle,
  20 ms behind; `kill` starts 70 ms late.
- **Loudness as heard** (`foley.HEARD`, A-weighted 50 ms peak), not raw RMS: matched by RMS, a bassy blow came out about level
  with its own swing.
- **Swings peak at contact:** each family's `peak` comes from `MoveSets.TIME` x `CONTACT`. A new or retimed weapon needs its own.
- **The mix** (`Sfx.bus_of`): blows go to `SFXLead`; steps, swings and whooshes to `SFXWorld`, whose compressor listens to
  `SFXLead` and dips up to 8 dB for about a quarter second; tells, statuses and menus go straight to `SFX`, never dipped.
  A round's hit sits under its report (`SfxHits.SHOT_HIT_DB`).
- **A blade needs its ring.** The pilot's longblade won alone and lost in the fight: without a pitched ring, the combo's
  semitone climb can't be heard.
- **Compare at equal loudness:** the listening page matches old and new fights by LUFS; louder always seems better.
- **Statuses answer the blow** (`Combatant.STATUS_LAG`, 70 ms): in round 1 they won alone and vanished in a fight, because they
  sounded in the blow's own instant. Now each has a real material (flare, ice, slurp, firework crackle) and its own rhythm.
  Burn, Bleed and your own buff (`buff_self`) no longer share `status_on`. Shock is `status_spark`; `status_shock` is only
  the bosses' lightning (Leviathan, Tolmarrow), whose old recipe the user preferred.
- **One moment, one sound:** `hit_blunt` played for every slam, a roar and struck objects, `hit_shot` for every spell. Now a body
  (`slam_heavy`), a limb (`slam_light`), water (`slam_water`) and `beast_roar` go straight to `SFX`; `strike_metal`/`strike_wood` and
  `hit_spell_<element>` (`SfxHits.spell_sound`, with the struck body 5 dB under it) lead. Approved in round 1.
- **Commanders and fields:** no drum or horn is among the recordings, so their pitch is modelled (`_war_skin`: a membrane's modes;
  `_brass`: harder breath is brighter, not only louder) under real hands and wood. The old drum was 99 % below 150 Hz: silent on small
  speakers. A Volley's count is `war_beat`, one stroke a beat; the flashfire bursts with `flash_blast`; the Leviathan bites with
  `jaw_snap`. The user said to put this batch in whole, without marking the sounds one by one.
- **The last batch** (`foley.EMERGE`: emergence, props, on-death, the per-type blows) went in at the user's word with no listening page.
  A tell's rhythm runs to its real length (`rise_crack` heaves at 1.0 s, `vent_rattle` peaks at 0.9 s). `urn_smash` is only clay now:
  what else used it breaks as `break_metal`, `break_flesh` or `break_stone`.
- **The sieges** (`foley.SIEGE`, step 449, in at the user's word with no listening page): a ward no longer sounds like a status landing on you, and
  fires quietly (`siege`, priority 1). `RotHeart.voice` swaps every Rotbloom sound for the Door Core's; the Rotbloom keeps its own.
  Synthesis plus the recordings in the table below; nothing new was downloaded.
- **The finishers** (`foley.FINISH`, step 489; all ten "New is better" in round 1, alone and in a combo). Each plays with its own blow or
  report, so it says only what the blow doesn't: the ground, the air, the round flying on. As heard (`heard_db`), the old hammer quake was one of
  the quietest at -14.4 (nearly all sub) and the spear's needle the loudest at -5.4; now -8 and -10.5. `lean` takes most of what is under 170 Hz
  out of the big ones, so a small speaker still plays them; `late` lets a different layer speak first each time.
  Light debris outlasts the heavy blow ([CRI](https://blog.criware.com/?p=4957)); a ricochet whines because the bent round tumbles ([Wikipedia](https://en.wikipedia.org/wiki/Ricochet)).
- **Your spells and the element reactions** (`foley.SPELLS`, step 491; all 22 rows "New is better" in round 1). The moment was missing before the
  sound was: Ember Bolt, Flare Burst and Minor Mend had no cast sound at all, only a hit. A reaction plays two sounds in one instant, so they split
  the work: `react_*` is the character, `react_burst_*` the weight. The old bursts had up to 94% of their energy under 150 Hz (conduct's was heard
  at -22.5); the new ones have at most 28%.
- **Shatter as one event** (step 565; the owner judged all three of the old-against-new page's rows "new is better", 28 Dec 2026). The two names still play in the same
  instant, but `react_shatter` is now only the first 0.1 s (ice tightening: a stick-slip creak and ticks coming faster, climbing) and
  `react_burst_shatter` is silent until 0.116 s, when the picture bursts (`ShatterFx.BURST_AT`): the tiny silence, then a hard crack with a low
  thump, a crunch, big plates skating and glass that goes on falling to about 1.9 s, past the picture. Recordings: `ice_shatter`,
  `wood_breaking` / `wood_cracking`, a firework bang and a punch from the §1h sources (all CC0); the creak, crack, thump and glass are synthesised.
- **The other five combos and the two ground reactions** (step 569; the listening page is https://claude.ai/artifact/7RMFnExgPuZGEXSRnxFzwn; the owner judged all twelve of its rows "new is better", 28 Dec 2026). Each
  is its own shape, rhythm and pitch, none a retune of another, and each opening (`react_*`) stops as its blow (`react_burst_*`) lands:
  Conduct a thin ticking leader, then the sharpest crack in the game, rolling thunder and a buzzing ground, and one `conduct_zap` for each enemy
  the current climbs (a step higher each); Blight Flare wet skin stretching, then a soft low "whoomph" with no crack at all and embers fizzing;
  Sunder the blade's falling rush, then iron into rock, the ground grinding open and armour plates clanging down one by one; Arc Bleed three cuts
  ("ta, ta, TAH" at 0.06 / 0.17 / 0.28 s) and `arc_bleed_leap` once a leap, 0.11 s apart, a tone higher each; Overload air and a whine dragged
  inward, a blast with blown iron, then sparks skipping quicker and quieter like dropped beads. Flashfire (`flash_blast`) is a wall of flame
  rolling out and embers hissing; steam has its own `steam_burst` (`steam_hiss` stays for the boss vents). `plate_off` is the old
  `react_sunder`, kept for a robot's plate coming off. Recordings: the §1h sources already listed (all CC0); no new ones.
- **Cauterize, Septic and Rupture** (step 599): baked the same way from the §1h sources already listed (all CC0), no new recordings. Not yet judged by the owner. Septic's heartbeat was 84% under 150 Hz at
  first; it is 30% now, so small speakers still beat.
- **Immolate, Frostbite and Exsanguinate** (step 600): the same sources, no new recordings. Not yet judged by the owner.
- **Slag, Black Ice and Deep Freeze** (step 605): the same sources, no new recordings. Not yet judged by the owner.
- **Brittle, Neurotoxin and Short Out** (step 606): the same sources, no new recordings. Not yet judged by the owner.
- **Lightning Rod, Wither and Blister** (step 608): the same sources, no new recordings. Not yet judged by the owner.
- **What puzzles share** (`foley.PUZZLES`, step 492; judged good by the owner, 29 Dec 2026). Answers are notes of the music's key, D minor:
  solved climbs, reset falls through the same notes, a wrong bell rubs a semitone, so the result is clear without looking
  ([Berklee](https://online.berklee.edu/takenote/?p=14985), [Goulet](https://edu.maximegoulet.com/?p=1042): stingers belong in the music's key).
  Bells use a real bell's partials ([Hibberts](https://www.hibberts.co.uk/?p=657)); the hook's throw is whip-like, as in Uncharted 4
  ([A Sound Effect](https://www.asoundeffect.com/?p=31178)). No rust recordings were needed: stick-slip is stick-slip, so slowed bow draws do it.
- **Gloamfen** (`foley.SWAMP`, step 493; judged good by the owner, 29 Dec 2026). A big frog's voice sits at 200-400 Hz with a second band at 1-2 kHz, pulsed
  ([bullfrog calls](https://pmc.ncbi.nlm.nih.gov/articles/PMC1249523)), so the croak is a pulsed voice through those two bands, not a low buzz. A bubble in thick
  mud rings at one clear pitch when its skin snaps ([arXiv 0807.0094](https://arxiv.org/pdf/0807.0094)): `plop`. The rest is wet cloth, splatter, splitting wood and slowed bow draws.
- **Machines, wards, rifts, sand, vaults** (`foley.MACHINES`, step 494; judged good by the owner, 29 Dec 2026). Built on `foley.kit`, the shared layers. A warning
  (`sentry_lock`, `prism_charge`, `laser_charge`) climbs for exactly as long as its danger takes to come. The robot toad is the swamp toad with current in it.
- **Skyreach and the bells** (`foley.SKY`, step 495; judged good by the owner, 29 Dec 2026). Sun is flare and glass, moon is held notes drawn inward, stars are glass and a
  falling whistle, all on notes of D minor. Every bell is `kit.bronze`: a real bell's partials, the high ones dying first, so it stays bronze at any pitch.
- **The Deep and the last few** (`foley.DEEP`, step 496; judged good by the owner, 29 Dec 2026). Lamps, iron, water and the two bosses' voices (`kit.growl`).

Verdicts: combat in two rounds, everything "New is better" after the longblade got its ring back; statuses in two rounds.
`buff_on` (an enemy's buff) keeps its GDScript recipe: "Old is better" twice.

**Recordings.** All CC0 1.0 (public domain, no credit needed), from OpenGameArt, unpacked in `SF_SOUND_SOURCES`
(default `D:/CLAUDESF/sound-sources`), outside the repo. After adding a pack run `foley_slice.py`, and add its row here.

| Folder | Page (opengameart.org/content/...) | Used for |
|---|---|---|
| `weapon_impacts` | medieval-sound-effects-weapon-impacts (Ben Jaszczak, Brian Nelson) | blades, hafts, maces, parry |
| `weapon_textures` | medieval-sound-effects-weapon-textures (the same) | swings, draws, arrows |
| `firearms` | the-free-firearm-sound-library (Jaszczak, Nelson, Kevin Heras, Matthew Nanney) | reports, the launcher's blast |
| `punches` | 37-hitspunches | the body of most blows |
| `wet_towel` | 12-wet-towel-hittingfallingpunching-floor-sounds | flesh, falling bodies |
| `wet_squish` | 8-wet-squish-slurp-impacts | flesh |
| `splatter` | 2-wooden-squish-splatter-sequences | cracks and splits |
| `shield_blocks` | 10-impactshield-blocks | block, shell |
| `bangs` | 25-cc0-bang-firework-sfx | blasts, launcher, `impact_heavy` |
| `flare` | flare-ignition | burner, launcher |
| `ice_shatter` | ice-breakingshattering | spirit, lobber, breakers |
| `metal_wood` | 100-cc0-metal-and-wood-sfx | wood, chain, gun actions, shell |
| `swishes` | swishes-sound-pack | (not used yet) |

## 2. The sounds
Rows for sounds rebuilt in steps 489-496 (§1h) say what each sound means and when it plays; where a row still names recipe helpers such as `_buzz`, the layers are now in `tools/audio/foley.py`.

| Sound | When | Layers |
|---|---|---|
| `hit_<family>` (18, `SfxHits`) | a weapon family's blow lands | one voice per family: longblade a bright steel cut, twinblades two quick slices, greatblade a heavy cleave, spear/rapier/lance a stab, a needle tick, a driving crack, warhammer/mace/flail deep thump, bong, chain jingle, gauntlets a smack, talons raking tears, breakers a rubble crash, guns a crack, a ricochet, a pellet spray, blasts and flame |
| `impact_flesh/shell/spirit/earth` | what the blow struck | quieter layer under the weapon sound, chosen by enemy kind (`SfxHits.MATERIAL`) |
| `impact_heavy` | charged blow or finisher (mult 1.5+) | sub-thump under everything |
| `hit_slash` | a blade lands | steel's bite, a punch under it, a split |
| `hit_blunt` | a parry's counter, Thornbark, a star node | a short, hard, dry punch and knock |
| `hit_shot` | a spell without an element, any hit with no sound of its own | a small "pmf" of force, a glassy edge |
| `hit_spell_fire/water/thunder/dark/ground` | your spell lands | flame and embers / slap and drips / crack and crackle / air sucked in, a sour note / rock breaking up |
| `slam_heavy` / `slam_light` / `slam_water` | an enemy's body / limb / water burst lands | drop, cracking, debris / thud and drag / slap, spray, drops |
| `beast_roar` | the Thornwarden's roar | a rough falling bellow (synthesised) in splitting timber |
| `strike_metal` / `strike_wood` | your blow on a post, module, parried Sluiceguard / a banner, pot, beast part | plate clank / hollow knock, splinters |
| `hit_pierce` | a spear, rapier or lance stabs | a point driven into a haft-hard body, a small wet tick |
| `hit_crush` | a hammer, mace or flail lands | a heavy real blow, wood slam, something cracking |
| `hit_force` | a fist lands | a clean punch and a slap |
| `blast` | a Blast round bursts (quieter and higher for the Burner's small ones) | a charge, stone breaking, the roll, rubble coming down |
| `crit_ring` | on top of a critical hit | three-partial metallic ring |
| `block` | a blow is blocked (auto-block or the guard's shield) | sharp transient + four-partial metal clank |
| `guard_up` | the guard's shield pops up | rising airy sweep + soft rising tone + low swell |
| `parry` | a parried hit | hard crack + five-partial bell clang that rings on + high sparkle + thump |
| `hurt` | the player is hit | dull transient, low thump, mid noise |
| `kill` | an enemy dies | transient, very low long boom, low rumble |
| `whoosh` / `whoosh_heavy` | a swing starts | band-pass noise sweeping up and back down, swelling in |
| `step_grass` | grass | quiet thump + high rustle |
| `step_dirt` | the track, camp | thump + mid noise |
| `step_stone` | the Spire | click + short high ring |
| `step_wood` | bridges | low wooden knock (modal) |
| `step_sand` | shores | a burst of crunchy grains |
| `step_water` | river | splash noise + little bubble chirps |
| `step_mire` | a Spire mire (step E) | heavy wet squelch, a low thud, the suck of the foot pulling out |
| `step_metal` | the camp's alloy deck, a shock grating | bright tap, hollow deck thud, short damped plate ring (modal) |
| `status_burn` / `status_bleed` | Burn / Bleed takes hold | a real flare catching, sap spitting / a wet rip, then drops |
| `status_spark` | a Shock stack (the third is a `jolt`) | a snap, dry firework crackle, a falling buzz |
| `buff_self` | your own buff | a low glass fifth opening upward |
| `status_on` | any other debuff (Blind, Hush) | soft tick, a sour two-note drop, a hiss of air |
| `jolt` | three Shock stacks jolt you or a foe | crackling snap, buzzing falling chirp, fizzing high noise |
| `status_poison` | a Poison stack takes hold | soft wet splat, little rising blips that pop, a low thump |
| `status_chill` | a Chill stack | brittle crackle of grains over a thin cold glass ring |
| `status_shock` | the bosses' lightning (Leviathan, Tolmarrow) | sharp snap, a fading square-wave buzz (`_buzz`), high fizz |
| `status_numb` | Chill turns to Numb; Bind roots you | muffled low tone sagging in pitch, low rumble, soft thud |
| `status_weaken` | Weaken | hollow falling tone and its fifth, a breathy downward sigh |
| `status_exposed` | Exposed | dry crack, a short brittle rattle, a small thump |
| `cleanse` | a Purge, Cure or Minor Mend takes a debuff off you | rising airy sweep, an upward chirp, a bright chime (modal) |
| `buff_on` | an enemy is Rallied, Fortified or Hastened (gold) | warm rising brassy tone and its octave, a glittering shimmer |
| `field_place` | an enemy sets down a field | a soft pat, then breath creeping outward |
| `field_arm` | a field's circle has filled and it's live | a pull inward, a hard shut, a sour hum (D against E flat) that throbs |
| `war_drum` | a commander gives an order | two strokes on a big skin (membrane modes), recorded slap and wood, seed rattles |
| `war_beat` | each beat of a Volley's count | one stroke, stick on the rim |
| `flash_blast` | a flashfire goes off (0.8 s after `flash_ignite`) | a wide fwoomp, a wall of flame roaring outward, embers hissing |
| `jaw_snap` | the Spire Leviathan's bite | bone clop, teeth, spray |
| `war_horn` | the Warcaller's rally horn (its 1.2 s tell) | two modelled horns: a scoop, a leap of a fourth, blown harder; breath, a hall |
| `banner_plant` | a war banner lands and is planted | wood rammed into earth, the shaft shivering, two snaps of cloth |
| `banner_break` | you break a war banner | real wood splitting, cloth ripping, splinters, the pole falling at 0.42 s |
| `flask_smash` | a Torpor sigil or blight flask bursts where it lands | glassy crack, shards tinkling (high rings), a puff of dust |
| `burrow_rumble` | a burrow's tell starts (the ripple runs toward its spot) | a low rumble swelling and fading, a higher partial, gravel ticking |
| `hook_throw` / `hook_latch` | the Starhook leaves the hand / bites its star (a semitone up each link of a chain) | recordings: a whip of air and the cord running out / a hard clink, the line pulled taut, one clear note |
| `mirror_notch` | a sun mirror turns a notch | recordings: a bow's draw as friction, a click home, the glass answering |
| `lens_hum` | each 0.8 s breath of a held Sunlens beam (higher as the thing under it fills) | a warm fifth on D swelling and falling, a breath of air |
| `glass_burn` / `veil_part` | thornglass gives way / a shadow veil parts | a sizzle, a crack, bright splinters / a rising breath, two high chimes |
| `burrow_burst` | it bursts up (also, quieter and higher, a mimic unfolding) | a deep heave, crust tearing, a fan of soil, clods coming down |
| `rise_crack` | a rise's tell (spines through the floor) | slabs cracking faster and harder over dragging stone, the heave at 1.0 s (`SpawnStyle.TELL`) |
| `hatch_crack` | pods split and the swarm spills out | a brittle split, a wet gush, small legs skittering off in bunches |
| `mimic_breath` | a mimic breathing (faint, every 3.5 s within 10 m), and higher as it twitches | air drawn in, let go through a wooden box, a hinge creaking |
| `water_jet` | a Tidepot's jet (and, lower, its splash ring and unfolding) | a hard spit, a hissing gush that narrows, a low surge, drips |
| `siege_offer` | the Wardheart has a deal to offer (step 461) | a low swell, then two glass notes, the second higher |
| `siege_breach` | the Wardheart is hit: the breach alert (step 649) | a blow on the stone, then two falling horn notes |
| `siege_frost` / `siege_spark` / `siege_ember` / `siege_thorn` / `siege_sentinel` | a siege ward fires (step 449) | a soft glass note, frost running out / a tight snap and current / a coal bursting / roots creak, lash, grip / a crystal spear blow |
| `choke_rot` / `choke_cables` | a ward is choked, by rot or in the lab by cables (step 449) | growth slapping over it, its note sagging / cables clamping, power browning out |
| `fence_up` | a lane fence is raised (step 449) | a breaker, a hard ignition, a steady hum |
| `drop_fall` / `drop_land` | a drop pod on its way down (1.5 s, `POD_WARN`) / landing (step 449) | a falling note under a roar closing in / iron into the ground, seal hissing, plates thrown down |
| `core_rise` / `core_open` | the Door Core comes up or enters a phase / is stunned or laid open (step 449) | clamps, a turbine winding up, a lock / power falling away, plates, a clear bell: strike now |
| `core_tell` / `core_blast` / `core_lash` / `core_beam` | its warning / a burst or ring / the cable / the sweeper (step 449) | two hard notes over a building charge / an electric thud / a cable tearing out / a hard held light |
| `core_reboot` / `core_surge` / `core_cap` | the Reboot starts / lands / you break a capacitor or the relay coil (step 449) | relays climbing a ladder of notes / a deep wave of current, scrap stirring / glass and plate, the charge squealing out |
| `break_metal` / `break_flesh` / `break_stone` | a lockdown post, module or robot core scrapped / a beast's sac bursting / a crumbling platform | buckling plate, a dying spark, bolts scattering / skin splitting, it empties, drops / a grinding crack, blocks tumbling |
| `urn_smash` | an urn breaking under a blow | a clay pop, thick shards knocking about, a little brine |
| `pot_gurgle` | a Tidepot waiting as an urn (faint, every 3.5 s within 10 m), its jet's tell and clam-up | fat bubbles and slopping water heard through a jar's own note |
| `vent_rattle` | a swarm vent about to spew | a metal grate shaking faster and harder, air pushing up behind it |
| `lev_roar` | the Spire Leviathan's roar at each new phase (and, quieter and higher, as it rears for a lunge) | a low rough bellow that bends down, a gargle of bubbles in it, breath over the top, a rattling growl at the end |
| `lev_breach` | the Leviathan bursting out of its well (and, lower, diving back in) | a hollow boom, a roaring sheet of spray, droplets raining back |
| `lev_crash` | its lunge landing on the stones, and toppling | a deep body thud, a crack of stone, a slap of water, grit skittering out |
| `crystal_shatter` | its crown breaking | a glassy crack, bright ringing shards that chime away, a fizz of released charge |
| `rust_burst` | a dead Rustcarapace's shell bursting (the contact frame of `rc_burst`) | a charge inside sheet iron, plates thrown and landing |
| `spore_pop` | a dead Mirebulb popping into its spore cloud (`mb_pop`'s contact); a Sporewing's spore bomb blooming | a rubbery wet pop, a push of gas, the cloud fizzing outward |
| `spore_drop` | a Sporewing shaking a spore bomb loose (each drop along its dive, each bomb of its rain) (step 125) | a soft papery flap, a puff, a falling wobble |
| `stump_creak` | a Hollowstump's spit, root-lane and root-burst tells (its `pot_gurgle`) (step 125) | old wood straining: a slow scraped creak, a hollow knock, a wet squelch of rot |
| `poison_spit` | a Hollowstump's spit leaving (its `water_jet`) (step 125) | a wet hawk, a sputtering stream, a sizzle as it lands |
| `root_burst` | a Hollowstump's roots tearing up (the root burst and the root lane landing) (step 125) | a cracking snap of wood, earth heaving, clods and splinters falling back |
| `toad_croak` | a Gloomtoad's leap and tongue tells (step 127) | a deep pulsed throat-sac croak |
| `toad_flop` | the belly-flop landing (step 127) | a wet slap, deep thump, mud splash |
| `toad_tongue` | the tongue lashing (step 127) | a rising lash, sticky snap, slurp |
| `leech_chitter` | a Leechling's hop tell (step 127) | quick wet ticks and a squeak |
| `leech_latch` | a Leechling clamping on (step 127) | a squelch sucking inward, a small thump |
| `leech_drain` | each drain tick (step 127) | a short rising slurp |
| `leech_shake` | a shake and the fling (step 127) | a squeaky pop, rubbery bounce |
| `egg_pulse` | an egg cluster arming (step 127) | two slow wet throbs |
| `egg_smash` | a cluster smashed (step 127) | a soft shell crack and burst |
| `egg_hatch` | a cluster hatching (step 127) | cracks, squelching, high squeaks |
| `bog_drum` | a Bogmarshal's orders (its `war_drum`) (step 126) | a waterlogged drum: a soft low boom through wet skin, a slap, a duller second beat, a squelch |
| `spore_pod` | a Bogmarshal's spore pod or flask bursting on the ground (its `flask_smash`) (step 126) | a dull wet crack, a puff, a soft hiss of spores |
| `mud_surge` | the Burrow order: the tell, and the staff striking the ground (step 126) | a low gurgling swell, a sucking slurp, bubbles rising, a heavy slump |
| `mud_surface` | a squad member coming up out of the mud at its circle (step 126) | a wet burst, a slurp, clods and splatter landing |
| `stalk_creep` | a Rootstalker's grab (the ridge runs in) and its sink (its `burrow_rumble`) (step 128) | a low rumble that grows, woody creaks and root fibres snapping one by one, soil hissing |
| `stalk_burst` | a Rootstalker tearing up beside its snare (step 128) | a deep thud from below, a fast run of splintering cracks, clods and grit falling back |
| `shock_tick` | a dead shock grating's idle spark (step E, GDD 14) | baked: one crisp crackle cluster and a tiny high "tsing", very quiet |
| `shock_crackle` | a shock grating starting its red warning | baked: FM buzz pulses coming faster (~5 -> 25/s) and higher until they hold, crackles thickening, a rising whine |
| `shock_zap` | a shock grating going live | baked: a crisp crack and a falling FM "zing", a throbbing FM buzz with crackles, a falling "tsew" as it switches off |
| `shock_hum` | a shock grating going dead | baked: a soft FM hum sliding down in pitch and going pure (power-down = safe) |
| `geyser_rumble` | a geyser vent's closing ring | baked: big low Minnaert bubbles coming faster over a rising rumble, steam at the end |
| `geyser_burst` | a geyser vent erupting | baked: the bulge rupturing ("thoom" and a hollow pop), a roaring jet falling away, the column raining back |
| `finish_quake` | a blunt/crush finisher's ground quake | recordings (§1h): splitting timber pitched down to stone, a cannon's push, blocks settling, rubble |
| `finish_wave` | a slash finisher's crescent wave | recordings (§1h): a blade's ring and swing, a rush of air opening and thinning |
| `finish_spike` | a pierce finisher's aether spike | recordings (§1h): a crossbow's snap, a bolt passing, torn air; no whistle |
| `finish_palm` | a force finisher's pressure cone | recordings (§1h): a body blow and cloth pitched down, a round push of air |
| `swing_staff` / `hit_staff` / `finish_burst` | the staff's sweep, its hit, its foot planted (step 528) | made in the forge, no recordings: a wooden rush with a thin glass note; the haft's knock, then crystal; a dull drive, a rush outward and three crystal notes. Loudness by ear like their neighbours (`HEARD` in `sfx_forge.py`) |
| `swing_wand` / `hit_wand` / `finish_star` | the wand's flick and bolt, the bolt landing, the big star and the volley (step 535) | made in the forge, no recordings: an airy flick and a small note that falls; a soft pop with a chip of glass; two notes up with air behind them. Kept soft and under 3 kHz, since you hear them four times a second |
| `prime_slash`, `_blunt`, `_shot`, `_pierce`, `_crush`, `_blast`, `_force`, `_cast` | a Prime weapon's every-4th-attack effect, once each (step 730, `PrimeFx.sound`) | recipes, not yet judged by ear: two soft bell notes a fifth apart, shared, over a body of each type's own (two blades of air, a gong's edge, a crack, a tear, splitting stone, a cough and hiss, a push of air, struck glass) |
| `finish_ricochet` | each Handcannon ricochet bounce | recordings (§1h): struck plate, then the bent slug tumbling away, flutter slowing |
| `finish_pierce` | Rifle's armour-piercing 3rd shot | recordings (§1h): a rifle's crack thinned to its edge, plate giving, a long rip of air |
| `finish_scatter` | Scattergun's double-load 3rd shot | recordings (§1h): two real shotgun reports 52 ms apart, bits of metal raining |
| `finish_cluster` | Launcher's bomblets | recordings (§1h): six to eight separate firework cracks, near and far |
| `finish_afterburst` | Lobber's second burst | recordings (§1h): a breath in, a cannon and flare opening wide, glass and drops |
| `finish_fire` | Burner's ground-fire pulses | recordings (§1h): a flare breathing up, then spitting |
| `spell_bolt` / `spell_flare` | Ember Bolt / Flare Burst let go (`PlayerController.CAST_SOUND`, step 491) | recordings (§1h): a flare catching and a swing of air / a cannon and flare opening out, spitting |
| `spell_pillar` | Inferno Pillar let go (`PlayerController.CAST_SOUND`, step 539) | synthesised: a run of flame gusts climbing away one after the other over a low roar |
| `spell_whirl` / `spell_rot` / `spell_chain` | Maelstrom / Rot Cloud / Chain Spark let go (step 548) | synthesised: water winding up faster and closing with a slap / a wet pod bursting, gas and slow bubbles / a crack and three smaller, higher ones a beat apart |
| `spell_star` / `star_land` | Falling Star coming down (1 s) / landing (`SpellZone`) | synthesised: a far shimmer, then air tearing lower and louder / a deep blow, ground breaking, glass ringing out of it |
| `spell_ward` / `spell_chant` / `spell_ring` / `spell_howl` | Stoneward / War Chant / Mending Ring / Dread Howl | synthesised: slabs locking one, two, three / two drums and a bark of voices / four soft notes laid in a circle / a throat opening low, climbing, sinking |
| `spell_mend` | Minor Mend heals | a breath in, three soft notes of the music's key, glass over them |
| `spell_guard` / `spell_quick` | Guard Up / Quickstep | recordings: a plate set in place, a humming fifth / two light passes of air, the second faster |
| `spell_snare` / `spell_purge` / `spell_frost` | Root Snare / Purge / Frost Breath | recordings: a knock, roots cracking up one by one / water flung off, two clear notes / a cold gusting breath, ice crackling |
| `ember_lay` / `ember_burn` | Ember Trail laid, then biting an enemy | recordings: a small flare catching / dry spitting |
| `react_<pair>` | two elements meet on an enemy: the wind-up, cut off as the blow lands | shatter ice locking (0.1 s) / conduct a ticking leader (0.08 s) / blight skin stretching (0.16 s) / sunder a falling rush (0.09 s) / arc_bleed the first cut / overload air dragged in (0.15 s) / cauterize a climbing sizzle (0.26 s) / septic two wet heartbeats (0 and 0.15 s) / rupture a breath sucked in (0.13 s) / immolate two sparks, then fuel catching (0.14 s) / frostbite creaks and ticks coming faster (0.3 s) / exsanguinate a wet breath in (0.12 s) / slag thick bubbles crowding (0.2 s) / black_ice a tight squeal (0.16 s) / deep_freeze a hush closing down (0.18 s) / brittle one clear tink (0.05 s) and a held beat / neurotoxin four zaps stepping up unevenly / short_out a buzz that catches twice and fails / lightning_rod a thin ring rising, ticks quickening / wither three dry creaks climbing / blister three skins stretching |
| `react_burst_<pair>` | the blow, on the picture's contact | shatter crack, thump and falling glass / a sky crack and thunder / a soft low whoomph, embers / iron into rock, plates landing / the second and third cuts / a blast, then skipping sparks / a dry clap of hot iron, a long breath of steam / a wet tear sliding down, gobs landing at 0.66 s, drips / the deepest blow of the bleeds, blades fanning out, a low hum / a whoomph, then a roar that climbs while it is fed / one hard snap, then ice straining twice / a wet rip, a rush rising toward you, a warm D minor pulse at 0.44 s / a low glop, a flow slowing, crust ticking / a dull crack, clicks skittering off in three runs, a dark knock each / a soft weight and one glassy D: the quietest, on purpose / one flat crack, a grind, two plates landing / a tight zap and three thinning twitches / a dry pop, then a whine winding down to a tick / a hard crack on ringing metal, then two lower ones as the arches land / one long tired creak going down, then leaves / one round wet pop, then a run of little ones |
| `conduct_zap` / `arc_bleed_leap` | the current reaching one more enemy / a slash landing on the next one (the game pitches each higher) | a snap and a falling zing / a cut and one clear note |
| `plate_off` | a robot's plate knocked loose | recordings: a plate struck and torn, a rivet gone |
| `steam_burst` | fire ground boiling frost ground away | ice cracking, a column of steam rushing up, water pattering down |
| `valve_turn` | a valve, breaker, relay, brake or lever turned | recordings (§1h): it sticks, bows drawn and blades sheathed slowed into rusty friction, a heavy seat |
| `plate_step` / `plate_solved` / `plate_reset` | a plate taking weight / any puzzle solved / one reset | a knock and a short grind / a bolt, then D G A D climbing / three of them falling, dull, wood lifting |
| `slab_crack` / `vine_rot` | stone splitting / a vine wall giving up | crack, weight letting go, pieces and grit / fibres parting one by one, wet mulch |
| `bulwark_clank` | heavy plate slamming home (bosses, robots; played down to 0.4x) | plate and shield blows, a low ring, loose bits |
| `spore_hiss` | a spore trap stepped on | baked: a stuttering hiss through a rubbery cap gliding up, wet spits, a creak |
| `spore_burst` | a spore trap bursting into its cloud | baked: a puffball "pmf" (1-3 caps), a dusty puff, the cloud swelling, dust settling |
| `hush_heart` | the Hush closing on you in the Lantern Deep, faster and louder as it does (step 404) | two soft low beats, the second duller, no edge |
| `lamp_catch` | a waylamp lit, and each lampstead lamp (step 404) | recordings: a tick, a flare's gulp of air, two soft notes off the glass |
| `glim_chirr` | the Glimmerwick setting off (step 404) | a low friendly purr of clicks through a hollow shell, rising |
| `glim_flare` | the Glimmerwick halting: shutters thrown wide (step 404) | two shell-plates knock, a breath of air, a warm chord in the glass |
| `deep_throw` | a glowseed or blast cap leaving your hand (step 409) | a cloth snap, a soft rising whup of air |
| `seed_wake` | a glowseed landing and lighting its circle (step 409) | a damp pat, three glassy notes opening upward over a breath |
| `cap_fuse` | a blast cap down and burning, as long as its fuse (step 409) | an iron clunk, a spitting hiss that tightens |
| `cap_blast` | the blast cap going off (step 409) | a hard crack, a deep push of air, rock letting go, the roll back off the walls |
| `marrow_hum` | Marrow greeting you at his bench (step 409) | two low closed-mouth notes, the creak of a lamp ring |
| `lamp_work` | one of Marrow's upgrades fitted (step 409) | a brass ratchet, a lid pressed home, a flame coming up warmer |
| `crystal_groan` | a crystal about to fall in the Deep's Crystal Galleries (step 422) | a thin glass whine bending up, cracking ticks, grit |
| `crystal_crash` | it lands (step 422) | a deep blow, a hard bright break, splinters ringing away |
| `roof_groan` | a rockfall starting in the Deep's Fossil Beds (step 422) | a low swelling grind, gravel starting to run |
| `rock_crash` | each boulder landing (step 422) | a dead heavy thud, a crack of stone, rubble settling |
| `lamp_burst` | a gate post's lamp or one on the Lode Warden's back breaking (step 435) | a thick glass pop, a gulp of flame, shards over stone |
| `post_fall` | a gate post knocked over; the Warden toppled (step 435) | an iron groan, a long ringing crash, one bounce |
| `gate_lock` | the Drowned Gate's lock turning (step 441) | eight bolts drawn, quickening, a deep brass boom |
| `gate_open` | its doors swinging open (step 441) | timber groaning up, water let go, a slow warm chord as it gives |
| `flame_take` | a carried flame taken from a lamp (step 441) | a gulp of air, a small warm note going up |
| `flame_gutter` | a blow nearly putting it out (step 441) | two quick flaps of air |
| `flame_out` | it goes out (step 441) | the air falling away, a wet hiss, one low note |
| `pipe_groan` | basalt columns about to come up (step 446) | stone shuddering and ticking in its sockets, climbing |
| `pipe_slam` | they come up (step 446) | a hard stone punch, two hollow pipes a fifth apart, chips |
| `organ_draw` | the Basalt Organ breathing in (step 446) | air pulled in, a low pipe starting to speak, rising |
| `organ_blow` | and out (step 446) | an open chord with the wind roaring over it, running out |
| `iron_fly` | each piece of iron torn off the walls in the Pull (step 435) | a rivet's screech, weight cutting the air |
| `lode_clang` | the lode catching on iron; a blow on it while it wears the iron (step 435) | a dead heavy knock, a bitter ring choked off |
| `lamp_roll` | a great lamp rolling free (step 435) | three bounces on brass, a roll to rest |
| `lode_hum` | the Pull, as long as it drags (step 435) | a beating low hum that climbs, iron ticking |
| `lode_roar` | the Warden's phase roars and its death (step 435) | a wet chest growl opening to a bellow |
| `wick_inhale` | the Wickgulper drinking the air before a Gulp (step 474) | a long rising draught, wet flutter under it |
| `wick_crawl` | its Gulp and Lunge under way (step 474) | fins slapping wet stone, a dragging tail |
| `wick_gulp` | a light going down (step 474) | jaws, a swallow in three, something ringing in there |
| `wick_snap` | its jaws, on you or on the wall (step 474) | a clack, two dozen teeth a hair apart, the weight behind it |
| `wick_roar` | its second phase and its death (step 474) | a drowned moan, sinking |
| `lode_run` | its rush (step 435) | a gallop, plates rattling, gravel thrown |
| `lode_skid` | a rush that met no post (step 435) | a grinding scrape, a shoulder into the wall |
| `lode_rake` | its claws (step 435) | a heavy swing of air, five ticks of edge |
| `lode_slam` | its hands through the floor; coming up from under it (step 435) | its deepest blow, slabs breaking, the hall answering |
| `lode_dig` | it goes under (step 435) | three great strokes of earth, closing over |
| `iron_burst` | the iron thrown off (step 435) | a crack, a spray of ringing iron going away |
| `bell_toll` | a Knellborn's Knell, a chime rung in a second floor (step 427) | the clapper's knock, a low hum, a strike note over it, a slow beat as it dies |
| `bell_hit` | a blow on the bell or its shell; the Bell Rope (step 427) | a dull knock, then a short half-choked ring |
| `bell_raise` | the shell closing as a Knell begins (step 427) | a hum rising out of the air, water drawn up, a glassy edge |
| `bell_crack` | the shell or the bell piece breaking (step 427) | a splitting report, a bent buzzing note, shards on stone |
| `bell_roll` | Tolmarrow rolling in its bell (step 427) | a grinding rumble a turn, the lip clanking round |
| `peal_bell` | the Peal's four bells, by pitch (step 427) | a wooden clapper, then a hung bell's own partials (hum, prime, minor third, fifth, nominal), the high ones dying first |
| `peal_wrong` | the wrong bell of the Peal (step 427) | two bronze bells a semitone apart, choked, plate under them |
| `seam_break` | deepglass broken out of a seam (step 404) | a crack of rock, a bright inharmonic ring, splinters pattering |
| `ui_move` | a menu cursor moves | baked: a fingertip on glass, more touch than note, the softest and shortest of the family (D) |
| `ui_confirm` | a menu pick | baked: soft knock, then two glass notes rising, A to D, the second with a low octave under it |
| `ui_back` | back out of a page | baked: the same two notes falling, duller and shorter, a breath of air |
| `ascend_<form>`, `ascend_cap_<form>` | a point spent in an ascendancy, its capstone (step 674) | baked (`ascend` in the forge): a rise that lands at 0.55 s on the menus' open D: fire catching, rock splitting, a shot and its burst, breath and a whisper; the capstone at full size with a long tail |
| `ui_start` | press start, Continue, New Game | baked: soft deep drum, an open D chord (no third) strummed upward, a swell of air, glass dust, a long fade |
| `void_pass` | "yes" at a dungeon door: into the dungeon (pitch 1.0), back out (1.12, a touch quieter) | baked, 2.1 s: air rushing up a tube, a swell and glass rung backwards, a 55 ms gap, then at ~1 s a soft "fwoomp" and the new place breathing out |
| `keeper_chirp` | a stall keeper greets you as you walk up | baked: a short friendly two-note whistle ending upward, the stall sign warming up behind it |

22 050 Hz, 16-bit mono, 0.12–0.75 s each (`ui_start` 2.2 s, `void_pass` 1.6 s); all 335 streams render in under a second when
the arena loads (`SfxSynth.prewarm`).

## 3. Playing them
- `Sfx.play(name, position, volume_db, pitch, own)` – positional (`AudioStreamPlayer3D`), one
  shared pool of 24 voices on `SFXLead`, `SFXWorld` or `SFX` (`Sfx.bus_of`, §1h). Limits: 6 steps, 4 hits, 3 of anything else at once,
  nothing past 60 m; `own = true` for the player's sounds lifts the limits. Audio rolls its own
  dice, so sounds never shift the game's random rolls.
- Footsteps: `CreatureModel` emits `stepped(at, weight)` when a foot plants (walk/run step, hop
  landing, waddle); `Combatant` asks the scene's `surface_provider` (`TestArena.surface_at` →
  `FieldArea.surface_at` / `DrownedSpire.surface_at`) what's underfoot.
- Hits: the attacker tags the result with `sfx` (player weapons: slash, blunt or shot by tech type);
  `Combatant.receive` plays it, or `block`/`hurt`, plus `crit_ring` and `kill`.
- `Sfx.set_indoor(t)` – 0 in the field, 1 in the Spire (TestArena's zone blend).
- `Sfx.ui(name, volume_db)` – menu sounds, flat (no position), on the `SFX` bus; they play while
  the game is paused. The title screen and the in-game menus (`MenuScreen`) use them.
- Volumes: `GameSettings` (the title's Options) sets the `Master`, `Music` and `SFX` buses.
- **A volume steered every frame goes through `MusicPlayer.level(player, db)`** (step 607), which writes it only when it changed. Godot (4.4.1 to its
  development branch, read Dec 2026) frees a voice's old volume record two frames after a write, while its sound thread may still be reading it: signal 11
  in `AudioServer::_mix_step`. Reproduced in an empty project by holding the sound thread there. The music and ambience went from 10.5 writes
  a frame to 0.7. `AudioStreamPlayer3D` writes once per mix by itself, so 3D sounds keep a tiny risk that only an engine fix removes; it takes the sound
  thread stalling for two whole frames at one exact spot, so it shows mostly in sped-up runs on a busy machine (2 of 61).

## Music
The title theme (`TitleTheme`, GDD 15) is synthesised too: a slow D-minor pad (Dm9, Bbmaj7,
Fadd9, Csus2; two slightly detuned table voices per note, warm bass), crystal bells (inharmonic
partials) falling through a D-minor pentatonic, and low-passed wind that rises and falls twice a
loop. Every layer wraps around the loop point, so the 24 s loop is seamless. 16 kHz mono,
rendered on a worker thread in about 1.5 s and faded in on the `Music` bus.

## The evolution films (step 502)
`tools/audio/evolution_score.py` mixes each film's sound track to the picture, in stereo: `assets/audio/cinematics/<film>_score.ogg` (the
Music volume) and `<film>_fx.ogg` (the Effects volume). It reads the beat times from `scripts/cinematics/evolution_<film>.gd`, so after
moving a beat run it again and import. The music is synthesised there (strings, brass, choir, drums, risers; the Hunt runs at 128 bpm in
D minor, both end in D major); effects are synthesis plus the game's own baked sounds from `assets/audio/sfx/`, no new recordings.
Together the two peak below full scale. While a film plays the game's own music, ambience and effects sink away. Not yet judged by ear.

**Title films (step 551).** `tools/audio/title_score.py` does the same for `title_<film>_score.ogg` and `title_<film>_fx.ogg`, with the same
instruments and beats from `scripts/cinematics/title_<film>.gd`. Synthesis and the game's own sounds only. On Windows leave `soundfile` out of the
venv (its Ogg writer crashes on files this long): the tool then writes through ffmpeg.

**Tool films (step 558).** `tools/audio/tool_score.py` does the same for `tool_starhook_*.ogg` and `tool_sunlens_*.ogg`, beats from
`scripts/cinematics/tool_film_<hook|lens>.gd`. The effects are the tools' own in-game sounds (`hook_throw`, `hook_latch`, `shell_tear`, `lens_hum`,
`moon_chime`, `glass_burn`), so what you hear in the film is what you hear in play. Each star the hook takes rings the next note of the shard's tune.

**The Orrery Citadel opens (step 673).** `tools/audio/citadel_score.py` does the same for `citadel_opens_*.ogg`, beats from `scripts/cinematics/citadel_film.gd`. Each seal
answers with a note of the shard's tune, its ring takes it up an octave higher, and fifteen steps ring as the stair rises. Not yet judged by ear.

**Boss finishers (step 586).** `tools/audio/finish_score.py` does the same for `finish_<dance|hunt|mountain|battery|candle>_*.ogg`, beats from
`scripts/cinematics/finish_<film>.gd`. Synthesis and the game's own sounds only. Every boss plays in every film, so its voice is one beast's, slowed.
Not yet judged by ear.

## Ambience and stingers (step 53, GDD 21 §4 M1 and M3)
Still no sample files: `AmbienceSynth` renders every loop, one-shot and stinger at 16 kHz mono in
GDScript (like `TitleTheme`), on a worker thread when an area is first entered. Playback is
`AmbiencePlayer` (a child of `TestArena`); it is skipped headless like the music, but keeps a
`log` of its switches so tests and bots can read it.

**Buses.** `Ambience` (new; beds and their one-shots, volume option "Ambience", default 0.8) and
`Music` (stingers: they are musical rewards, so the Music option scales them). Both send to
`Master`. `SFX` stays for hits, steps and menu sounds. Beds duck 4 dB for 1.5 s under a stinger.

**Beds.** Each area has 3–4 seamless loops (each a different length, 9–14 s, so their seams drift
apart and the sum repeats only after minutes) plus randomised one-shots (a 3–9 s random gap, a
random variant of 3, a random spot 8–24 m round the listener, pitch ±6 %, volume ±2 dB).
Loops wrap: filters run twice round and the second pass is kept, tones use whole cycles.

| Area | Loops | One-shots |
|---|---|---|
| Frontier Camp (`camp`) | `hum`: machinery, 50 Hz and 100 Hz with a slow beat and a ripple of mid noise · `whine`: aether, two thin tones near 1.4 and 2.1 kHz swelling in and out · `vent`: low airy hiss, breathing · the **Realm Portal hum** (`portal`): a 3D loop at the portal, 110 Hz with a fifth and a shimmer, audible within 22 m | relay click, steam puff, far chime |
| Saltmere Flats (`flats`) | `wind`: low gusting noise · `grass`: a high rustle that swells with the gusts · `shore`: distant surf, always faint · `river`: moving water, its volume follows how much water is within 12 m (sampled round the player with `surface_at`) | gull cry (two glides), wind whistle, reed clatter |
| Drowned Spire (`spire`) | `hum`: deep, 38 Hz and 57 Hz, slowly drifting · `water`: distant running water through stone · `air`: dark, close air with a faint tone · `drips`: sparse drops with a ringing tail | drip (3 pitches), far splash, stone groan |
| Gloamfen (`fen`, step 557) | `mist`: still, close air with a thin hollow note · `insects`: two cricket choirs that answer each other · `frogs`: a far chorus of three voices and small peepers · `mere`: thick water and gas bubbles, louder near water like the river | marsh-gas bubbles, a near frog, a bittern's boom, a stilt creaking |
| Blightroot Hollow (`hollow`, step 557) | `roots`: two low tones that rub, wood under strain · `vat`: something thick simmering far below · `spores`: a slow breath in and out · `seep`: heavy drops of sap with two echoes | the vat gulping, a root creaking, air sighing through the trunk |

| Aetherworks Grounds (`grounds`, step 560) | `ducts`: wind in the ductwork · `transformer`: one substation still live · `overgrowth`: leaves · `coolant`: near water, like the river | a loose panel, a servo that falls and stops, a dead speaker |
| The Crucible (`crucible`, step 560) | `reactor`: a level, slow throb · `vents` · `tanks`: bubbles climbing in strings · `lamps`: a faint buzz | a far clank, a tank, pipework settling |
| Skyreach Isles (`isles`, step 560) | `high_wind` · `cloud_sea`: clouds rolling like surf · `star_glass`: the trees ringing faintly | a glass tree, a gust, a huge distant bird |
| The three sanctums (`sanctum`, step 560) | `vault`: still air · `stone_song`: D and A held in the walls · `dust` | a far bell, stone, a breath |
| Orrery Citadel (`citadel`, step 560) | `orrery`: great rings turning · `gears`: a slow tick and tock · `heights`: wind | a great bell, a gear dropping home, a chain |

**Beds never sound like a tell (step 560).** Lasers warn with a rising hum and a moonlight bridge with a chime, so the lab's beds hold no rising hum
or beep (its servo only falls), and the sanctums and the citadel no high chime (their bells are low).

**A region's own sound (step 557).** `RegionDef.sound` maps a zone (`field`, `dungeon`) to an area that both `AmbienceSynth.BEDS` and
`AreaScore.AREAS` hold; a dungeon's key (`sun`) may name its own (`RegionDef.sound_for`). Every region has its own; the Deep, Faults and the
Wager have their own score (step 592) but still the Spire's ambience. A second floor plays its region's dungeon sound. `tools/export_ambience.gd -- <dir> [area ...]` writes beds and one-shots as WAVs.

**Switching.** `TestArena._update_zone` calls `AmbiencePlayer.set_area(...)` with the zone's area (`camp`, `flats`
or `spire`, or the region's own); the same area is a no-op. The change cross-fades 2 s (old out, new in)
with a minimum hold of 3 s so walking the Spire door does not thrash. Leaving to the title
silences it (the player is freed with the scene).

**Stingers** (D minor like the title theme, 1–4 s, played through `AmbiencePlayer.stinger`):
| Name | When | Shape |
|---|---|---|
| `ambush` | a sealing room slams shut | low drum hit, minor second drone, falling pair |
| `cleared` | the room's gates open | rising bell triad, soft fifth under |
| `boss_phase` | a boss changes phase | heavy hit, dissonant swell up a tritone, cut |
| `level_up` | levels gained | quick arpeggio Dmaj7 up an octave, bright tail |
| `evolution` | evolved | long rising shimmer through three chords, bell crown |
| `chest` | a chest opens | two-note sparkle, a fifth apart |
Stingers never overlap themselves (0.4 s gap) and at most 2 play at once.

**Checks.** `tests/unit/test_ambience.gd`: every loop wraps (first and last samples close, no
click), has energy and no clipping, loops of one bed differ in length, one-shot variants differ,
stingers fade out, area switching logs one fade with the hold kept, the buses exist and send to
Master, the river level follows the water. **Not verifiable without ears:** how the beds sit
against each other and the music, whether the gull and drip shots sound like what they name, the
stinger tunes, the 4 dB duck.

## The adaptive score (step 54, GDD 21 §4 M2)
Synthesised like `TitleTheme` (16 kHz mono, no sample files) by `AreaScore`, played by
`ScorePlayer` on the `Music` bus (so the Music option scales it). **Only the fields and the
dungeons have a synth score.** The camp keeps the owner's own Treblo track (see "Music tracks");
that is also the answer to GDD 21 M4 (a camp theme), by the owner's decision, and the score
never plays over it: the camp zone maps to no score, the track fades out on the way to the portal
(`MusicPlayer.stop`) and back in on the way home, and the score sits at the track's level
(`LEVEL_DB` = `MusicPlayer.LOUD_DB`) so there is no jump.

**Design (the owner asked for calm and rhythmic, the Spire a little darker).** One key and tempo
per area, both on the title theme's tonic D, so the whole game is one family:
| | Saltmere Flats (`flats`) | Drowned Spire (`spire`) |
|---|---|---|
| Mode, tempo | D Dorian, 84 BPM | D minor with the flat second, 68 BPM |
| Chords (2 bars each, 8-bar loop) | Dm9 · G6 · Cmaj7 · Am7 | Dm7 · Ebmaj7 · Gm7 · A (pulls back to D) |
| Loop | 22.9 s | 28.2 s |
| Colour | warm round bells, plucked arpeggio an octave above the pad | inharmonic bells (the title's), an octave lower and sparser, a hollow pluck on half the steps |

**Region 2 (step 557, judged good by the owner, 29 Dec 2026).** Still on D, so the stingers fit, but neither moves like region 1:
| | Gloamfen (`fen`) | Blightroot Hollow (`hollow`) |
|---|---|---|
| Metre, tempo | three beats, 92 BPM: it sways like a boat | five beats, 72 BPM: it limps, over a heartbeat bass |
| Chords (2 bars each) | Dm9 · Bbmaj7#11 · Gm9 · C6/9 · Fmaj9 · Am7 · Bbmaj7#11 · A7sus4 | Dm7b5 · Ebmaj9 · Cm9 · A7b9 |
| Loop | 31.3 s | 33.3 s |
| Colour | a breathy reed (`_reed`) over hollow-log plucks (`_wood`), both with echoes | glass that sinks in pitch as it rings (`_sag`), low hollow-log plucks, longer echoes |

**Regions 3 and 4 (step 560, judged good by the owner, 29 Dec 2026).** All on D:
| Area | Metre, tempo, loop | Colour |
|---|---|---|
| Aetherworks Grounds (`grounds`) | four, pulsed 3 + 3 + 2, 96 BPM, 30 s | square blips like a machine left on (`_blip`), a drifting station chime (`_signal`), chords mostly without a third |
| The Crucible (`crucible`) | seven, 84 BPM, 30 s | the same machine and chime, sour chords (Dm with a major seventh, A7b9) |
| Skyreach Isles (`isles`) | four, 76 BPM, 31.6 s | bowed glass (`_glass`) over a harp run that thins out, wide bright chords |
| The sanctums (`sanctum`) | four, 66 BPM, 29.1 s | far voices on an "ah" (`_choir`) over open fifths, long echoes |
| Orrery Citadel (`citadel`) | six, 104 BPM, 34.6 s | clockwork tines (`_tick`) under dark bells; the one score whose last chord pulls fully home |

**The Deep, the Faults and the Wager (step 592; bass and low chords evened out in step 595; kept by the owner, 29 Dec 2026).** All on D. They have no `RegionDef`, so `ScorePlayer.PLACES` maps `TestArena.region` to their area:
| Area | Metre, tempo, loop | Colour |
|---|---|---|
| The Lantern Deep (`deep`) | nine slow beats, 58 BPM, 46.6 s | one small lamp (`_lamp`: warm, flickering) and its long echoes, slabs of cave stone struck softly (`_stone`), wide low chords; a low bowed melody for the boss |
| An Aether Fault (`fault`) | ten quick pulses, 3 + 3 + 2 + 2, 126 BPM, 38.1 s | muted strings (`_mute`) that run one bar and breathe the next, soft swells that settle instead of rising; a fiddle for the Warden |
| The Long Wager (`wager`) | a swung four, 100 BPM, 28.8 s | a walking bass and a vibraphone (`_vibe`) over finger-plucked strings (`_pizz`); the chords climb D E F G G# A, so the stake goes up; a muted horn for the milestone fight |

**The score never sounds like a tell (step 592).** The Hush warns with a heartbeat, so nothing low in the Deep's score comes in close pairs and its boss has no
drum roll (tested). The new melodies keep off the moonlight bridge's two-note rising chime, and no new voice rises in pitch or brightens as it holds.

`AreaScore`'s header lists the settings an area may add (`bass`, `walk`, `swing`, `roll`, `motif_voice`, `arp_voice`, `lead_voice`, `echo`, `pad_gain`, `heavy_beats`); without them it
gets region 1's, which came out sample for sample as before.

**Stems.** Every stem of an area has the same length and loop point and starts in the same frame
(`play(0.0)` on all eight, only once the whole area is rendered), so they can never drift:
| Layer | Stem | What it is |
|---|---|---|
| explore | `pad` | detuned soft chords, long blends |
| | `motif` | bells falling through the key (the title theme's idea) |
| | `arp` | **the calm rhythm**: a plucked eighth-note ostinato on the chord's tones, accented 1-3-5-7 |
| | `bass` | soft sine root on beats 1 and 3, a fifth between |
| combat | `drums` | kick, two toms, a quiet shaker |
| | `drive` | eighth-note bass pulse, octave up on the accents |
| boss | `lead` | a slow melody, bright voice, slight vibrato |
| | `heavy` | big toms on 1 and 3, a four-hit roll every fourth bar, a crash on each chord, a riser into the loop |

All stems share one gain so the boss mix peaks at 0.6: explore is the quietest, the boss the fullest.
`AreaScore.STATES` gives each state's stem levels (the arp plays in every state, so the rhythm
never stops). Rendering takes about 3 s per area on a worker thread when the area is first entered.

**State.** `ScorePlayer.state_of` reads the live enemies twice a second: any enemy that is alive,
awake (`aggro_range <= 0`, so a sleeping pack is not a fight yet) and within 32 m of the player
makes **combat**; an awake `boss_rank == "boss"` makes **boss** (a mini-boss is combat); `target` is
not used, because every enemy re-targets the nearest player each second. Two rules stop thrashing:
- **Hold:** a state is kept at least 6 s before the next change (`HOLD`).
- **Release:** climbing (explore → combat → boss) happens as soon as the hold is met, but dropping
  waits until the fight has read lower for 4 s (`RELEASE`), so a straggler that wakes just after
  the pack falls does not make the score fall and rise again.
Stems move to their new gain over 2 s (`FADE`); a new area fades the old one out and the new one in
over the same 2 s. Headless runs render nothing but keep `log` (area, start and state entries), which
`tests/smoke_arena.gd` prints (`score: areas ..., states ...`) and checks.

**Checks.** `tests/unit/test_score.gd`: every stem exists, matches the loop's length, is audible and
doesn't clip; stems wrap without a jump; the Spire is slower and measures darker; the states add
layers in order and the arp never drops out; state from enemies; the zone map (camp has none); a
fight logs combat in and out once; a straggler does not thrash; the hold is kept; a blip costs one
short fight. **Not verifiable without ears:** whether it is calm and rhythmic enough, whether the Spire
reads darker rather than just lower, the levels against the beds and effects, the combat and boss layers'
weight, the crossfade length. `tools/export_score.gd -- <dir>` writes explore, combat and boss mixes
(each looped twice) and every stem as WAVs to listen to; name areas after the folder to render only those.

## 4. Adding a sound
1. Add its length to `SfxSynth.SOUNDS` and a recipe in `render()` built from the layer helpers
   (`_transient`, `_thump`, `_noise_band`, `_modal`, `_sweep_noise`, `_grains`, `_chirp`). Use
   the rng and `j` jitter so the 5 variants differ.
2. Play it from the moment it belongs to (an animation event, not a timer).
3. A new floor material: a `step_<surface>` sound, and return it from the area's `surface_at`.
4. `tests/unit/test_step19.gd` checks every sound renders, fades out and doesn't clip.
5. Footsteps, swings and hits (anything the forge bakes) also get a recipe in
   `tools/audio/sfx_forge.py` (add the name to its lists, a `OLD_LOUD` level and to `BAKED` in
   `tests/unit/test_step50.gd`), then rebake and `tools/sh/import.sh`. A new surface's step should
   be baked too: the GDScript recipe alone sounds thin next to the baked ones.


## Music tracks
Sound effects follow §1h. Music may also be a streamed track in `assets/music/`, played by
`MusicPlayer` (loops, fades, Music bus and the Options volume). Each track's source and licence is
listed here.

| File | Where | Source and licence |
|---|---|---|
| `camp_the_last_chapter.ogg` | Title screen and Frontier Camp (fades out on leaving, back in on return) | "The Last Chapter", instrumental, made by the project owner with Treblo; Treblo states no royalties and no usage restrictions on songs you make, free tier included. Converted from the MP3 to OGG Vorbis (q5). |

The title screen hands its player to the camp, so the song carries on without a restart. Headless runs (tests, bots) skip music.


### Step 51: the Leviathan's pipes and brood
Baked from `sfx_forge.py` (`LEVIATHAN`): `pipe_charge` (1.65 s: iron groan, a hiss tightening upward and
trembling faster, two valve clanks: the pitch rise is the tell), `pipe_beam` (1.6 s: crack, short punch,
broadband roaring jet that opens and settles, fine spray, far-wall slap, droplets raining back; played
at the pipe and again at the far end), `pup_spit` (0.8 s: wet gurgle, pop, rising whoosh) and
`pup_splash` (1.0 s: hollow bloom, slap, spray, droplets, bubbles settling). Band check on the first
bake caught the beam and charge 60-85% below 150 Hz; sub was cut until the energy spread (beam 8 /
11 / 33 / 23 / 24 % across 20-150 / -600 / -2.5k / -6k / -16k Hz). Judged by ear in step 412: good as it is.

## Element keystones (step 167, GDD 22)
Five layered GDScript recipes, 5 variants each, played by `ElementBurst` at the moment the burst goes off (`own` = true):
`elem_pyre` (breath, whump, climbing flame roar, embers), `elem_tide` (rush, crash, run-off and drips), `elem_storm` (charge hiss,
lightning crack, rolling thunder), `elem_maw` (falling groan, suction, hollow thud, shimmer), `elem_quake` (deep blow, stone crack, rubble).
Judged by ear in step 412: all five good as they are.
