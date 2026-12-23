# Sound rework: what's left

Part of the `sfx-rework` skill; `SKILL.md` says when to read this.

## What's left (GDScript recipes, not yet baked)
| Batch | Sounds | Played from |
|---|---|---|
| Shared hits (fallbacks; still step 50's synthesis) | `hit_crush` (also the Leviathan's bite: `jaw_snap` is built, in `foley.WAITING`, unmarked) `hit_slash` `hit_pierce` `hit_force` | `player_controller.gd` `hit_sound`, `spire_leviathan.gd` |
| Commanders and fields (GDD 17 C, H) | `war_drum` `war_horn` `banner_plant` `banner_break` `field_place` `field_arm` `flash_ignite` `steam_hiss` `blast` | `enemy.gd`, `war_banner.gd`, `field_effect.gd`, `group_tactics.gd` |
| Emergence and on-death (GDD 17 D, 08) | `burrow_burst` `rise_crack` `hatch_crack` `mimic_breath` `vent_rattle` `pot_gurgle` `urn_smash` `rust_burst` `spore_pop` | `spawn_style.gd`, `urn.gd`, `enemy_profiles.gd` |

Done in step 412: UI and places (`ui_*`, `void_pass`, `keeper_chirp`; README §1g), passed in round 1. The user also judged `pipe_*`, `pup_*` and `elem_*`: good as they are.

Done in step 412: all combat, the statuses and buffs, slams, struck objects and spell hits, from CC0 recordings (README §1h). `buff_on` keeps its recipe (the user preferred it twice).
Done in step 50: every `step_*`, `whoosh*`, `swing_*`, `fire_*`, `blast_*`, `hit_*`, `impact_*`, plus `block`, `parry`, `crit_ring`, `hurt` and `kill`.
Done in step 52: the Spire Leviathan batch (`lev_*`, `crystal_shatter`, `water_jet`, `flask_smash`, `burrow_rumble`; README §1f), all passed in round 1.
Done in step 51: the hazards (`shock_*`, `geyser_*`, `spore_hiss`, `spore_burst`; README §1e).
