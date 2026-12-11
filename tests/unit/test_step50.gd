extends TestCase
## Step 50: the core sounds are baked offline (tools/audio/sfx_forge.py) and played from files.

## Every sound the forge bakes (its SOUNDS list), grouped as the forge groups them.
const BAKED := ["step_grass", "step_dirt", "step_stone", "step_wood", "step_sand", "step_water",
	"step_metal", "step_mire", "whoosh", "whoosh_heavy", "hit_longblade", "hit_twinblades",
	"hit_greatblade", "hit_spear", "hit_rapier", "hit_lance", "hit_warhammer", "hit_mace", "hit_flail",
	"hit_gauntlets", "hit_talons", "hit_breakers", "hit_handcannon", "hit_rifle", "hit_scattergun",
	"hit_launcher", "hit_lobber", "hit_burner", "hit_slash", "hit_blunt", "hit_shot", "hit_pierce",
	"hit_crush", "hit_force", "impact_flesh", "impact_shell", "impact_spirit", "impact_earth",
	"impact_heavy", "block", "parry", "crit_ring", "hurt", "kill"]


func test_every_baked_sound_is_a_known_sound_with_all_variants() -> void:
	for name in BAKED:
		check(SfxSynth.SOUNDS.has(name), "%s is in SfxSynth.SOUNDS" % name)
		for v in SfxSynth.VARIANTS:
			check(ResourceLoader.exists(SfxSynth.baked_path(name, v)), "%s_%d.ogg is baked" % [name, v])


func test_the_baked_file_wins_and_the_recipe_is_the_fallback() -> void:
	var s: AudioStream = SfxSynth.stream("step_grass", 1)
	check(s is AudioStreamOggVorbis, "a baked sound plays its file")
	check(not (s as AudioStreamOggVorbis).loop, "one-shots don't loop")
	check(s != SfxSynth.stream("step_grass", 2), "variants are different files")
	check(s.get_length() > 0.1 and s.get_length() < 1.0, "a step is a short one-shot")
	check(SfxSynth.stream("lev_roar", 0) is AudioStreamWAV, "an unbaked sound still uses its recipe")
	SfxSynth.use_baked = false
	check(SfxSynth.stream("step_grass", 1) is AudioStreamWAV, "use_baked off plays the recipe")
	SfxSynth.use_baked = true
