extends TestCase
## Step 412: the combat mix. Blows lead, air and movement dip under them, tells are never dipped.


func test_blows_lead_and_air_goes_under_them() -> void:
	for n in ["hit_longblade", "hit_talons", "impact_shell", "impact_heavy", "crit_ring", "kill", "block", "parry", "hurt", "blast_launcher", "hit_spell_fire", "strike_metal"]:
		eq(Sfx.bus_of(n), Sfx.LEAD, "%s leads" % n)
	for n in ["whoosh", "swing_warhammer", "step_grass", "hit_rifle", "hit_burner"]:
		eq(Sfx.bus_of(n), Sfx.WORLD, "%s sits under the lead" % n)
	eq(Sfx.bus_of("fire_rifle", true), Sfx.LEAD, "your gun's report leads")
	eq(Sfx.bus_of("fire_rifle"), Sfx.BUS, "someone else's doesn't")


func test_tells_are_never_dipped() -> void:
	for n in ["war_horn", "lev_roar", "status_shock", "burrow_burst", "hit_blunt", "hit_shot", "slam_heavy", "beast_roar", "jaw_snap", "war_beat", "field_arm", "ui_move", "flash_ignite"]:
		eq(Sfx.bus_of(n), Sfx.BUS, "%s goes straight to the SFX bus" % n)


func test_the_mix_buses_feed_the_sfx_bus() -> void:
	GameSettings.bus(Sfx.BUS)
	Sfx._make_mix_buses()
	Sfx._make_mix_buses()
	var lead := AudioServer.get_bus_index(Sfx.LEAD)
	var world := AudioServer.get_bus_index(Sfx.WORLD)
	check(lead > world and world > AudioServer.get_bus_index(Sfx.BUS), "LEAD is mixed before WORLD, both before SFX")
	eq(AudioServer.get_bus_send(lead), Sfx.BUS)
	eq(AudioServer.get_bus_send(world), Sfx.BUS)
	eq(AudioServer.get_bus_effect_count(world), 1, "one compressor, however often it's asked for")
	eq((AudioServer.get_bus_effect(world, 0) as AudioEffectCompressor).sidechain, Sfx.LEAD)


func test_a_round_lands_under_its_report() -> void:
	check(SfxHits.hit_db("hit_rifle") < SfxHits.hit_db("hit_longblade"), "quieter than a blade landing")
	check(SfxHits.material_db("hit_rifle") < SfxHits.material_db("hit_longblade"), "and so is what it struck")


func test_each_status_has_its_own_sound_and_the_bosses_keep_their_lightning() -> void:
	var c := Combatant.STATUS_SFX
	eq(c[Enums.Status.SHOCK], "status_spark")
	eq(c[Enums.Status.BURN], "status_burn")
	eq(c[Enums.Status.BLEED], "status_bleed")
	check(SfxSynth.stream("status_shock", 0) is AudioStreamWAV, "the bosses' lightning keeps its old recipe")
	check(SfxSynth.stream("buff_on", 0) is AudioStreamWAV, "so does an enemy's buff")


func test_each_element_lands_with_its_own_sound() -> void:
	var seen := {}
	for e: Enums.Element in Enums.Element.values():
		var n := SfxHits.spell_sound(e)
		check(SfxSynth.SOUNDS.has(n), "%s is a sound" % n)
		check(not seen.has(n), "%s is only one element's" % n)
		seen[n] = true
	check(SfxHits.material_db("hit_spell_fire") < SfxHits.material_db("hit_longblade"), "the body sits under the spell")


func test_what_breaks_sounds_like_what_it_is() -> void:
	for n in ["break_metal", "break_flesh", "break_stone"]:
		check(SfxSynth.SOUNDS.has(n), "%s is a sound" % n)
		eq(Sfx.bus_of(n), Sfx.BUS, "%s goes straight to the SFX bus" % n)
		check(not SfxSynth.render(n, 0).is_empty(), "%s has a fallback" % n)
	for n in ["burrow_burst", "rust_burst", "hit_crush"]:
		check(SfxSynth.stream(n, 0) is AudioStreamOggVorbis, "%s plays from its file" % n)


func test_a_real_spell_plays_its_elements_sound() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	root.add_child(e)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	var heard := []
	e.damaged.connect(func(_who, r: Dictionary): heard.append(r.get("sfx", "")))
	var s := SpellDef.new()
	s.element = Enums.Element.THUNDER
	s.shape = SpellDef.Shape.BURST
	s.power = 1.0
	pc.spell_strike(e, s)
	eq(heard, ["hit_spell_thunder"])
	e.free()
	pc.free()
