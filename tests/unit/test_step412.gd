extends TestCase
## Step 412: the combat mix. Blows lead, air and movement dip under them, tells are never dipped.


func test_blows_lead_and_air_goes_under_them() -> void:
	for n in ["hit_longblade", "hit_talons", "impact_shell", "impact_heavy", "crit_ring", "kill", "block", "parry", "hurt", "blast_launcher"]:
		eq(Sfx.bus_of(n), Sfx.LEAD, "%s leads" % n)
	for n in ["whoosh", "swing_warhammer", "step_grass", "hit_rifle", "hit_burner"]:
		eq(Sfx.bus_of(n), Sfx.WORLD, "%s sits under the lead" % n)
	eq(Sfx.bus_of("fire_rifle", true), Sfx.LEAD, "your gun's report leads")
	eq(Sfx.bus_of("fire_rifle"), Sfx.BUS, "someone else's doesn't")


func test_tells_are_never_dipped() -> void:
	for n in ["war_horn", "lev_roar", "status_shock", "burrow_burst", "hit_blunt", "hit_shot", "ui_move", "flash_ignite"]:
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
