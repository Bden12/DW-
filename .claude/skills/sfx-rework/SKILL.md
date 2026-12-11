---
name: sfx-rework
description: Rework ShardFall sound effects by ear with the user, the step-50 way - research what the sound should be, rebuild it in the offline forge (tools/audio/sfx_forge.py, 48 kHz, baked .ogg), measure it, publish an old-vs-new listening page, take the user's verdicts, iterate only on what failed, then wire it in and merge. Use for "these sounds are bad / samey / not satisfying", reworking a batch of the remaining GDScript-recipe sounds (hazards, statuses, the Leviathan, UI, emergence, commanders), or giving a new weapon, enemy or surface its sounds.
---

# Reworking sounds by ear (the step-50 loop)

Step 50 rebuilt footsteps, swings, guns and hits over three rounds of listening:
1. Round 1: better DSP alone wasn't enough.
2. Round 2: research found the real faults. Guns had **no firing sound**, every weapon shared one swing, and footsteps were boots when you *are* the creature.
3. Round 3: fixed "every step starts the same".

The method is below; the background is in `docs/audio/README.md` §1b-1d. For a plain new sound with no listening review, use the `sfx` skill instead.

**You cannot hear.** Numbers catch gross faults. Only the user's verdicts say a sound is good. A sound is not "verified" until the user has marked it, whatever the tests say.

## Anchors
| What | Where |
|---|---|
| Recipes, layers, loudness, bake | `tools/audio/sfx_forge.py`: `SOUNDS` lists, `render()`, `OLD_LOUD` / `NEW_LOUD`, `STEP_VARIANTS` |
| Shared layers to build from | in the forge: `click`, `thump`, `crack`, `tear`, `hollow`, `ring`, `modal`, `particles`, `bubbles`, `sweep_band`, `svf`, `clack`, `nwave`, `grunt`, `echo`, `room`, `pad`, `claws` |
| Listening page | `tools/audio/listen_page.py` (+ `listen_page.html`) |
| Numbers | `tools/audio/sfx_measure.py` |
| The old sounds as WAVs | `$GODOT --headless --path . --script res://tools/export_sfx.gd -- DIR all` (writes `name_v0..4.wav`) |
| Baked file wins, recipe is the fallback | `SfxSynth.stream`, `baked_path`, `variants_of`, `_recipe_of` (fallback for names that only exist baked) |
| Weapon hooks | `SfxHits.swing_sound` / `fire_sound` / `blast_sound` / `combo_pitch`; `PlayerController.swing()`, `shoot()`, `_blast()`, `weapon_strike()` (`result.sfx_pitch`) |
| Voices, priorities | `Sfx.PRIORITY` (by name prefix), `MAX_SAME`, `next_variant(last, roll, count)` |
| Tests | `tests/unit/test_step50.gd` (`BAKED` list: every baked name has all its variants), `test_step19.gd` (recipes) |
| Docs | `docs/audio/README.md` (§1 rounds of research, §2 the sound table, §4 adding a sound) |

## The loop
1. **Claim and pick a batch** (`session-sync`). Take one group from *What's left* below: 4-10 sounds that are heard together.
2. **Find each sound's moment before designing it.** Run `grep -rn 'Sfx.play("<name>"' scripts`. Note:
   - who makes it;
   - when it plays (a tell, a contact frame, a loop);
   - its volume, its pitch, and whether it's `own`;
   - whatever plays alongside it.

   The biggest wins in step 50 were missing hooks, not recipes: guns never played a firing sound. Check the moment is even sounded.
3. **Research first, in one go** (WebSearch, `standard`; `extended` for niche topics; several queries in one turn). Look up:
   - what the real thing sounds like (the physics: an N-wave crack, a Minnaert bubble, an exciter on a resonator);
   - how game sound designers layer it;
   - how its classes differ from each other;
   - for anything that repeats, how they avoid sameness.

   Many design blogs block the fetch agent (gamedeveloper, splice, prosoundeffects, asoundeffect were refused); search results usually carry enough. Write the findings and the decisions as a new §1x round in `docs/audio/README.md`, with sources, and give the user the source links.
4. **Style target:** the Zelda games' *approach*, as the user chose:
   - natural, textured foley;
   - clean, readable hits rather than gore or heavy distortion;
   - flesh and bone hits sound different;
   - rewards are musical (a tuned "ting", a semitone ladder).

   Never recreate any of their actual sounds or jingles. Colours of meaning still hold: danger tells must cut through, friendly and UI sounds stay soft.
5. **Export the old sounds** (the Anchors command) to a scratch dir, for the page and the numbers.
6. **Write the recipes in the forge.** Add each name to a list that feeds `SOUNDS`, and give it a recipe built from the shared layers.

   Rules learned the hard way:
   - **Each sound gets a signature layer and its own band**, not one recipe with different settings (round 1's hits all sounded alike).
   - **Variants must start differently**, not just end differently: the ear hears the first 25 ms of every repeat. Vary which part leads, the attack time, the gap between parts, an optional extra event, and the tone tilt. Use extra variants for anything heard every second (`STEP_VARIANTS`).
   - **An afterlife:** what the world does after the sound (drips, a creak, debris settling, a slap-back echo).
   - **Weight lives in 150-1500 Hz as much as in the sub.** Round 2's rifle was a thin crack until it got a mid "pow". Round 1's longblade was 83 % below 150 Hz.
   - **Loudness:** `OLD_LOUD[name]` comes from the old WAV. `sfx_measure.py` prints it as the old side's dB; use the mean over variants, and put new names in `NEW_LOUD`. Hits and impacts sit `HOT` (+1.5 dB) over the old level.
   - **A voice** for creature reactions uses `grunt()`. Keep it short and non-verbal.
   - **Stylised beats physical** when the user wants it: step 51's shock panel failed twice as a
     "real" arc (spark trains, a fixed resonance = a hidden whistle) and passed as clean layers
     (crisp crackle clusters, a falling FM "zing", a smooth FM buzz). After one failed round with no
     comment, ask the user for a direction (`AskUserQuestion`: style options and what bothered them)
     rather than guessing again. Look at a spectrogram for steady lines (a whistle) before publishing.
7. **Measure:** `python3 tools/audio/sfx_measure.py <names> --old-wav DIR`. Watch for:
   - more than 60 % of the energy below 150 Hz;
   - attack spread under about 2 ms on anything that repeats;
   - closest pair under about 1.0 in a family that should differ.

   Fix those before the user hears them. Don't chase anything else in the numbers.
8. **Listening page:** `python3 tools/audio/listen_page.py DIR --title "..." --intro "..." --notes notes.json --old-wav OLDDIR <rows>`.
   - Rows are a sound name, `combo:<family>`, `gun:<family>` or `cycle:<hazard>` (a floor hazard's loop at in-game timings and volumes).
   - Put the sounds in context: a walk, a combo, three shots, the tell then the blast.
   - `notes.json` says in a few words what to listen for on each row.
   - Publish with `publish_files`, using `DIR/files.json` as `files`. The first round is a new artifact; later rounds republish the same slug with `mode: "replace"`.
   - Tell the user to use headphones, mark each row, and paste the copied verdicts.
9. **Iterate on the verdicts only.**
   - Rework "Both need work" and "Old is better"; leave "New is better" alone.
   - Read what the user says between the lines too. "The first noise of every step matches" meant variation at the onset. "Like Zelda" meant the style target.
   - For round 2 and later, compare against the last round: bake it on the branch, commit, then pass `--ref <that commit>` so "Old" is the previous round.
     Or render the last round's forge without baking: `git show <commit>:tools/audio/sfx_forge.py > DIR/sfx_forge.py; python3 DIR/sfx_forge.py --out OLD --wav <names>`, rename `name_N.wav` to `name_vN.wav`, then `--old-wav OLD --ref none`.
   - Research again whenever the user says something is samey or weak. Don't just turn knobs.
10. **Wire it in:**
    - bake (`python3 tools/audio/sfx_forge.py <names>`), then `tools/sh/import.sh`;
    - for a brand-new name: add it to `SfxSynth.SOUNDS` with a `_recipe_of` fallback, a `Sfx.PRIORITY` prefix and the hook that plays it;
    - add the names to `BAKED` in `test_step50.gd`;
    - unit tests, then the bot run the moment needs (`test-scope`: `--smoke` for field and camp sounds, `--spire` for dungeon, hazard and boss ones); check `/tmp/smoke.log` has no `unknown sound`.
11. **Ship when the user's verdicts are in.** Update the README sound table and §1 round, this skill's *What's left*, and the `sfx` skill if a rule changed. Then merge per `verify-and-ship`.

## What's left (GDScript recipes, not yet baked)
| Batch | Sounds | Played from |
|---|---|---|
| Spire Leviathan (GDD 18) | `lev_roar` `lev_breach` `lev_crash` `crystal_shatter` `water_jet` `flask_smash` `burrow_rumble` | `spire_leviathan.gd`, `enemy_moves.gd` |
| Statuses and buffs | `status_on` `status_poison` `status_chill` `status_shock` `status_numb` `status_weaken` `status_exposed` `cleanse` `buff_on` `jolt` `guard_up` | `combatant.gd` `STATUS_SFX`, `status_effects.gd`, `player_controller.gd`, `tether.gd` |
| Commanders and fields (GDD 17 C, H) | `war_drum` `war_horn` `banner_plant` `banner_break` `field_place` `field_arm` `flash_ignite` `steam_hiss` `blast` | `enemy.gd`, `war_banner.gd`, `field_effect.gd`, `group_tactics.gd` |
| Emergence and on-death (GDD 17 D, 08) | `burrow_burst` `rise_crack` `hatch_crack` `mimic_breath` `vent_rattle` `pot_gurgle` `urn_smash` `rust_burst` `spore_pop` | `spawn_style.gd`, `urn.gd`, `enemy_profiles.gd` |
| UI and places (GDD 15, 16) | `ui_move` `ui_confirm` `ui_back` `ui_start` `void_pass` `keeper_chirp` | `menu_screen.gd`, `title_ui.gd`, `test_arena.gd`, `vendor.gd` (UI plays via `Sfx.ui`, not 3D) |

Done in step 50: every `step_*`, `whoosh*`, `swing_*`, `fire_*`, `blast_*`, `hit_*`, `impact_*`, plus `block`, `parry`, `crit_ring`, `hurt` and `kill`.
Done in step 51: the hazards (`shock_*`, `geyser_*`, `spore_hiss`, `spore_burst`; README §1e).

## Costs
- A full bake is about 15 s; one page is 2-6 MB of MP3 for 15-30 rows. Keep a round to one batch.
- A cold Godot import after a bake takes about a minute.
