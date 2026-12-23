extends TestCase
## Step 449: the sieges have sounds of their own; none of them borrows a status's, and the Door Core sounds like a machine.


func test_the_door_core_has_its_own_voice_and_the_rotbloom_keeps_its_own() -> void:
	var h := RotHeart.new()
	for n: String in RotHeart.CORE_VOICE:
		eq(h.voice(n), n, "the Rotbloom keeps %s" % n)
	h.core = true
	for n: String in RotHeart.CORE_VOICE:
		check(h.voice(n).begins_with("core_"), "the core has its own %s" % n)
		check(SfxSynth.SOUNDS.has(h.voice(n)), "%s is a sound" % h.voice(n))
	h.free()


func test_the_drop_pod_falls_for_as_long_as_its_warning() -> void:
	near(float(SfxSynth.SOUNDS["drop_fall"]), GateSiege.POD_WARN, 0.05)
	near(SfxSynth.stream("drop_fall", 0).get_length(), GateSiege.POD_WARN, 0.05)


func test_a_ward_firing_never_crowds_out_what_matters() -> void:
	for n in ["siege_frost", "siege_spark", "siege_ember", "siege_thorn", "siege_sentinel"]:
		check(Sfx.PRIORITY[Sfx.group_of(n)] < Sfx.PRIORITY[Sfx.group_of("choke_rot")], "%s gives way" % n)
		eq(Sfx.bus_of(n), Sfx.BUS)


func test_the_ward_code_borrows_no_status_sound() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/ward.gd")
	check(not src.contains("_sound(\"status_") and not src.contains("_sound(\"hit_"), "wards fire with their own sounds")
