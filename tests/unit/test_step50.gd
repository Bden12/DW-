extends TestCase
## Step 50: the core sounds are baked offline (tools/audio/sfx_forge.py) and played from files.

## Every sound the forge bakes (its SOUNDS list), grouped as the forge groups them.
const BAKED := ["step_grass", "step_dirt", "step_stone", "step_wood", "step_sand", "step_water",
	"step_metal", "step_mire", "whoosh", "whoosh_heavy", "hit_longblade", "hit_twinblades",
	"hit_greatblade", "hit_spear", "hit_rapier", "hit_lance", "hit_warhammer", "hit_mace", "hit_flail",
	"hit_gauntlets", "hit_talons", "hit_breakers", "hit_handcannon", "hit_rifle", "hit_scattergun",
	"hit_launcher", "hit_lobber", "hit_burner", "hit_slash", "hit_blunt", "hit_shot", "hit_pierce",
	"hit_crush", "hit_force", "impact_flesh", "impact_shell", "impact_spirit", "impact_earth",
	"impact_heavy", "block", "parry", "crit_ring", "hurt", "kill",
	# Round 2: a swing per melee family, a report and a blast per gun.
	"swing_longblade", "swing_twinblades", "swing_greatblade", "swing_spear", "swing_rapier",
	"swing_lance", "swing_warhammer", "swing_mace", "swing_flail", "swing_gauntlets", "swing_talons",
	"swing_breakers", "fire_handcannon", "fire_rifle", "fire_scattergun", "fire_launcher",
	"fire_lobber", "fire_burner", "blast_launcher", "blast_lobber",
	# Step 51: the floor hazards (GDD 14).
	"shock_hum", "shock_crackle", "shock_zap", "shock_tick", "geyser_rumble", "geyser_burst",
	"spore_hiss", "spore_burst", "lev_roar", "lev_breach", "lev_crash", "crystal_shatter", "water_jet",
	"flask_smash", "burrow_rumble", "pipe_charge", "pipe_beam", "pup_spit", "pup_splash",
	# Step 412: the menus and places.
	"ui_move", "ui_confirm", "ui_back", "ui_start", "void_pass", "keeper_chirp",
	# Step 674: the ascendancy.
	"ascend_pyrefang", "ascend_magmaul", "ascend_flarelock", "ascend_ashveil",
	"ascend_cap_pyrefang", "ascend_cap_magmaul", "ascend_cap_flarelock", "ascend_cap_ashveil",
	# Step 412: statuses and your own buff (an enemy's `buff_on` keeps its recipe: the user preferred it).
	"status_on", "status_burn", "status_bleed", "status_poison", "status_chill", "status_spark",
	"status_numb", "status_weaken", "status_exposed", "jolt", "cleanse", "buff_self", "guard_up",
	# Step 412: slams, struck objects, spells landing.
	"slam_heavy", "slam_light", "slam_water", "beast_roar", "strike_metal", "strike_wood",
	"hit_spell_fire", "hit_spell_water", "hit_spell_thunder", "hit_spell_dark", "hit_spell_ground",
	"war_drum", "war_beat", "war_horn", "banner_plant", "banner_break", "field_place", "field_arm",
	"flash_ignite", "flash_blast", "steam_hiss", "jaw_snap",
	# Step 412: what comes out of the world, bursts or breaks.
	"burrow_burst", "rise_crack", "hatch_crack", "mimic_breath", "vent_rattle", "pot_gurgle", "urn_smash",
	"rust_burst", "spore_pop", "break_metal", "break_flesh", "break_stone",
	# Step 449: the sieges.
	"siege_frost", "siege_spark", "siege_ember", "siege_thorn", "siege_sentinel", "choke_rot", "choke_cables",
	"fence_up", "drop_fall", "drop_land", "core_rise", "core_tell", "core_open", "core_blast",
	"core_lash", "core_beam", "core_reboot", "core_surge", "core_cap",
	# Step 489: the finishers.
	"finish_quake", "finish_wave", "finish_spike", "finish_palm", "finish_ricochet", "finish_pierce", "finish_scatter",
	"finish_cluster", "finish_afterburst", "finish_fire",
	# Step 491: your spells, the ember trail and the element reactions.
	"spell_bolt", "spell_flare", "spell_mend", "spell_guard", "spell_quick", "spell_snare", "spell_purge", "spell_frost",
	"ember_lay", "ember_burn",
	"react_shatter", "react_conduct", "react_blight", "react_sunder", "react_arc_bleed", "react_overload",
	"react_burst_shatter", "react_burst_conduct", "react_burst_blight", "react_burst_sunder", "react_burst_arc_bleed", "react_burst_overload",
	# Step 599.
	"react_cauterize", "react_septic", "react_rupture", "react_burst_cauterize", "react_burst_septic", "react_burst_rupture",
	# Step 600.
	"react_immolate", "react_frostbite", "react_exsanguinate", "react_burst_immolate", "react_burst_frostbite", "react_burst_exsanguinate",
	# Step 605.
	"react_slag", "react_black_ice", "react_deep_freeze", "react_burst_slag", "react_burst_black_ice", "react_burst_deep_freeze",
	# Step 606.
	"react_brittle", "react_neurotoxin", "react_short_out", "react_burst_brittle", "react_burst_neurotoxin", "react_burst_short_out",
	# Step 608.
	"react_lightning_rod", "react_wither", "react_blister", "react_burst_lightning_rod", "react_burst_wither", "react_burst_blister",
	# Step 492: what every region's puzzles share.
	"valve_turn", "plate_step", "plate_solved", "plate_reset", "mirror_notch", "lens_hum", "peal_bell",
	"peal_wrong", "lamp_catch", "slab_crack", "bulwark_clank", "vine_rot", "hook_throw", "hook_latch",
	# Step 493: Gloamfen: toads, leeches, eggs, roots, mud, the Rot Heart.
	"toad_croak", "toad_flop", "toad_tongue", "leech_chitter", "leech_latch", "leech_drain", "leech_shake",
	"egg_pulse", "egg_smash", "egg_hatch", "bog_drum", "spore_pod", "spore_drop", "mud_surge", "mud_surface",
	"stalk_creep", "stalk_burst", "root_burst", "bulb_swell", "bulb_burst", "rot_burst", "sac_pop", "roots_creak",
	"roots_snap", "stump_creak", "poison_spit", "toxic_bubble", "rot_tell", "rot_lash", "heart_open", "heart_rise",
	# Step 494: robots, wards, rifts, sand and falling stone.
	"volt_croak", "volt_flop", "splice_drain", "conduit_hum", "conduit_burst", "cable_snap", "overseer_order",
	"overseer_focus", "sentry_ping", "sentry_lock", "sentry_shot", "ward_block", "ward_shatter", "mend_pulse",
	"laser_charge", "run_klaxon", "purge_hum", "power_down", "prism_charge", "prism_beam", "rift_hum", "rift_tick",
	"rift_close", "siege_offer", "cache_grow", "plinth_build", "plinth_upgrade", "plinth_sell", "sand_pour",
	"sand_heartbeat", "sand_drag", "sand_ripple", "vault_rock_warn", "vault_rock_fall", "vault_rumble",
	"vault_seal",
	# Step 495: Skyreach and every bell.
	"aurora_chime", "zenith_drum", "zenith_chime", "star_drain", "star_flare", "comet_whoosh", "comet_impact",
	"moon_hum", "moon_burst", "cloud_shadow", "cloud_breach", "shell_reflect", "shell_tear", "shell_regrow",
	"bell_toll", "bell_hit", "bell_raise", "bell_crack", "bell_roll", "moon_well", "moon_chime", "moon_gone",
	"moon_tide", "star_fall", "star_crash", "star_updraft", "sun_beam", "sun_flare_warn", "sun_flare",
	"glass_burn", "veil_part", "lion_roar", "lion_pounce", "glare_hum", "glare_burn", "moth_hum", "moth_pulse",
	"stag_call", "star_node_charge", "constellation_zap", "star_node_break",
	# Step 496: the Deep, its bosses and the last few.
	"hush_heart", "glim_chirr", "glim_flare", "deep_throw", "seed_wake", "cap_fuse", "cap_blast", "marrow_hum",
	"lamp_work", "seam_break", "crystal_groan", "crystal_crash", "roof_groan", "rock_crash",
	"lamp_burst", "post_fall", "iron_fly", "lode_clang", "lamp_roll", "lode_hum", "pipe_groan", "pipe_slam",
	"organ_draw", "organ_blow", "gate_lock", "gate_open", "flame_take", "flame_gutter", "flame_out", "lode_roar",
	"lode_run", "wick_inhale", "wick_crawl", "wick_gulp", "wick_snap", "wick_roar", "lode_skid", "lode_rake",
	"lode_slam", "lode_dig", "iron_burst"]


func test_every_baked_sound_is_a_known_sound_with_all_variants() -> void:
	for name in BAKED:
		check(SfxSynth.SOUNDS.has(name), "%s is in SfxSynth.SOUNDS" % name)
		for v in SfxSynth.variants_of(name):
			check(ResourceLoader.exists(SfxSynth.baked_path(name, v)), "%s_%d.ogg is baked" % [name, v])


func test_the_baked_file_wins_and_the_recipe_is_the_fallback() -> void:
	var s: AudioStream = SfxSynth.stream("step_grass", 1)
	check(s is AudioStreamOggVorbis, "a baked sound plays its file")
	check(not (s as AudioStreamOggVorbis).loop, "one-shots don't loop")
	check(s != SfxSynth.stream("step_grass", 2), "variants are different files")
	check(s.get_length() > 0.1 and s.get_length() < 1.0, "a step is a short one-shot")
	check(SfxSynth.stream("status_shock", 0) is AudioStreamWAV, "an unbaked sound still uses its recipe")
	SfxSynth.use_baked = false
	check(SfxSynth.stream("step_grass", 1) is AudioStreamWAV, "use_baked off plays the recipe")
	SfxSynth.use_baked = true


func test_every_family_has_its_own_swing_or_report() -> void:
	for family in SfxHits.FAMILY:
		var own: String = SfxHits.swing_sound(family, false)
		var shot: String = SfxHits.fire_sound(family)
		check(own.begins_with("swing_") or shot.begins_with("fire_"), "%s has its own swing or report" % family)
	eq(SfxHits.blast_sound("Launcher"), "blast_launcher")
	eq(SfxHits.blast_sound("Nothing"), "blast", "an unknown family's blast is the shared one")
	check(SfxHits.combo_pitch(2, false) > SfxHits.combo_pitch(0, false), "a combo climbs")
	check(SfxHits.combo_pitch(3, true) < 1.0, "the finisher drops")
