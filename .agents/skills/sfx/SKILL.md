---
name: sfx
description: Add or change an EvoShard sound (SfxSynth, forge, CC0 foley): layered recipes with 5 variants, played via Sfx.play from its animation moment, footstep surfaces, voice limits. Use for any new sound, footstep surface, or "it sounds wrong / too repetitive".
---

# Sound effects

Reworking existing sounds with the user's ears (research, forge, listening page, verdicts): use the
`sfx-rework` skill. Three places make sounds (docs/audio/README.md §1b, §1h):
- **Foley** (step 412): combat sounds layer CC0 recordings with synthesis in `tools/audio/foley.py` (`HEARD` loudness, one job per
  layer); baked through the forge, needs `SF_SOUND_SOURCES`. **CC0 only**, listed in README §1h; raw recordings never enter the repo;
  a new download needs the user's OK. A new weapon family also needs its swing `peak` at its contact time.
- **Which bus** a new sound plays on is `Sfx.bus_of`: blows lead, air and steps dip under them, tells are never dipped.
- **Baked**: footsteps, swings, weapon hits, impact layers, block, parry, crit, hurt, kill come from
  `tools/audio/sfx_forge.py` (numpy/scipy, 48 kHz) as `assets/audio/sfx/<name>_<v>.ogg`. Edit the
  recipe there, rebake (`python3 tools/audio/sfx_forge.py <names>`), run `tools/sh/import.sh`, and
  build a listening page (old vs new, sequences in context: a walk, a combo) for the user.
  Loudness is matched per sound to `OLD_LOUD`; keep a new sound near its neighbours' levels.
- **GDScript recipes** for everything else, and as the fallback.
- **Weapons own their sounds** (round 2, README §1c): `swing_<family>` (player `swing()` and the
  charged blow), `fire_<family>` (player `shoot()`), `blast_<family>` (player `_blast()`),
  `hit_<family>`, all looked up in `SfxHits` (`swing_sound`, `fire_sound`, `blast_sound`). A
  combo climbs a semitone a hit (`SfxHits.combo_pitch`, carried to the victim as `result.sfx_pitch`). A new weapon
  family gets all of these in the forge, plus a `_recipe_of` fallback in `SfxSynth`.
- Footsteps are a creature's (you *are* the creature): pads, claws on hard ground, the surface's
  afterlife (drips, creaks, the mire's suck). Never boots. Footsteps bake `STEP_VARIANTS` (12),
  and each one must *start* differently (landing style, attack, paw gap, tilt), not only end
  differently: the user hears the first few ms of every step (round 3, README §1d).
- Style target: the Zelda games' approach (natural textured foley, clean readable hits, musical
  rewards), never their actual sounds.

Ambience beds and stingers (step 53) are `AmbienceSynth` / `AmbiencePlayer` (README "Ambience and stingers"): a new region's area adds a `BEDS` entry, an `AreaScore.AREAS` entry of the same name and `RegionDef.sound` (step 557, Gloamfen); a new stinger adds to `STINGERS` and a `_stinger(...)` call at its event in `TestArena`.

Design and research: `docs/audio/README.md` (§4 Adding a sound). Code: `scripts/audio/sfx_synth.gd` (recipes) and `scripts/audio/sfx.gd` (playback).

## Adding a sound
1. Add `name: length_seconds` to `SfxSynth.SOUNDS`.
2. Write its recipe in `render()` from the layer helpers:
   - **Transient** (`_transient`): a few ms of bright noise, which says when contact happened.
   - **Body**, the weight:
     - `_thump` (a pitched drop);
     - `_noise_band`;
     - `_modal` (inharmonic ringing partials for struck objects);
     - `_sweep_noise` (whooshes);
     - `_grains` (gravel, sand);
     - `_chirp`.
   - **Tail:** a short low-passed decay, so it never stops dead.
   - Use the seeded rng and the `j` jitter so the **5 variants** (`VARIANTS`) really differ: pitch, decay, filter, noise.
3. Play it with `Sfx.play(name, at, volume_db, pitch, own)` **from the moment it belongs to**:
   - a footstep from `stepped` (`CreatureModel._step` stays quiet in the air past `STEP_COYOTE`; the landing has its own sound);
   - a hit from the contact frame;
   - a swing from the swing key;
   - a guard from the guard pose.

   Never on a timer. `own = true` for the player's own sounds (never crowded out).
4. If needed, adjust voice rules: `MAX_SAME`, `REPEAT_GAP`, `PRIORITY` (lower is cut first).
5. **A new floor material:** add a `step_<surface>` sound, add it to `SURFACES`, and return the surface from the area's `surface_at` (dungeon or field).

## Check
- Baked sounds: `tests/unit/test_step50.gd` (every name has 5 variants, the file wins, the recipe
  is the fallback). Lesson: you can't hear; check energy below 150 Hz / above 6 kHz with numpy to
  catch a sound drowned in its own thump (the first longblade was 83 % sub), then let the user judge.
  `/tmp/.../distinct.py`-style check: per family, octave-band balance + 90 % energy time, mean
  distance between families (round 2: 2.88 old → 3.65 new) to catch "they all sound the same".
- `tests/unit/test_step19.gd` checks every sound renders, fades out, doesn't clip and that the variants differ. Run `tools/sh/check.sh`.
- The bot run counts `Sfx.played`, so a sound that never fires in play shows up.
- Listen: `$GODOT --headless --path . --script res://tools/export_sfx.gd -- /tmp/sfx all` writes every sound and variant as WAVs (without an out dir it writes variant 0 into `docs/audio/`). Send it to the user; you can't judge audio yourself, so say so and ask.
- Update the sound table in the audio README, then `verify-and-ship`.
