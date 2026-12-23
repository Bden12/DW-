# Sound rework: what's left

Part of the `sfx-rework` skill; `SKILL.md` says when to read this.

## What's left (GDScript recipes, not yet baked)
| Batch | Sounds | Played from |
|---|---|---|
| Statuses and buffs | `status_on` `status_poison` `status_chill` `status_shock` `status_numb` `status_weaken` `status_exposed` `cleanse` `buff_on` `jolt` `guard_up` | `combatant.gd` `STATUS_SFX`, `status_effects.gd`, `player_controller.gd`, `tether.gd` |
| Commanders and fields (GDD 17 C, H) | `war_drum` `war_horn` `banner_plant` `banner_break` `field_place` `field_arm` `flash_ignite` `steam_hiss` `blast` | `enemy.gd`, `war_banner.gd`, `field_effect.gd`, `group_tactics.gd` |
| Emergence and on-death (GDD 17 D, 08) | `burrow_burst` `rise_crack` `hatch_crack` `mimic_breath` `vent_rattle` `pot_gurgle` `urn_smash` `rust_burst` `spore_pop` | `spawn_style.gd`, `urn.gd`, `enemy_profiles.gd` |

Done in step 412: UI and places (`ui_*`, `void_pass`, `keeper_chirp`; README §1g), passed in round 1. The user also judged `pipe_*`, `pup_*` and `elem_*`: good as they are.
The siege wards borrow status sounds (`ward.gd` `_sound`), so the statuses batch changes them too.

Done in step 50: every `step_*`, `whoosh*`, `swing_*`, `fire_*`, `blast_*`, `hit_*`, `impact_*`, plus `block`, `parry`, `crit_ring`, `hurt` and `kill`.
Done in step 52: the Spire Leviathan batch (`lev_*`, `crystal_shatter`, `water_jet`, `flask_smash`, `burrow_rumble`; README §1f), all passed in round 1.
Done in step 51: the hazards (`shock_*`, `geyser_*`, `spore_hiss`, `spore_burst`; README §1e).
