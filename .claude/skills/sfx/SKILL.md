---
name: sfx
description: Add or change a synthesised ShardFall sound effect (SfxSynth) - layered transient/body/tail recipes with 5 variants, played through Sfx.play from the animation moment it belongs to, footstep surfaces, voice limits, and listening checks. Use for any new sound, footstep surface, or "it sounds wrong/too repetitive".
---

# Sound effects (synthesised, no sample files)

Two places make sounds (docs/audio/README.md §1b):
- **Baked**: footsteps, swings, weapon hits, impact layers, block, parry, crit, hurt, kill come from
  `tools/audio/sfx_forge.py` (numpy/scipy, 48 kHz) as `assets/audio/sfx/<name>_<v>.ogg`. Edit the
  recipe there, rebake (`python3 tools/audio/sfx_forge.py <names>`), run `tools/sh/import.sh`, and
  build a listening page (old vs new, sequences in context: a walk, a combo) for the user.
  Loudness is matched per sound to `OLD_LOUD`; keep a new sound near its neighbours' levels.
- **GDScript recipes** for everything else, and as the fallback.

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
   - a footstep from `stepped`;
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
- `tests/unit/test_step19.gd` checks every sound renders, fades out, doesn't clip and that the variants differ. Run `tools/sh/check.sh`.
- The bot run counts `Sfx.played`, so a sound that never fires in play shows up.
- Listen: `$GODOT --headless --path . --script res://tools/export_sfx.gd -- /tmp/sfx all` writes every sound and variant as WAVs (without an out dir it writes variant 0 into `docs/audio/`). Send it to the user; you can't judge audio yourself, so say so and ask.
- Update the sound table in the audio README, then `verify-and-ship`.
