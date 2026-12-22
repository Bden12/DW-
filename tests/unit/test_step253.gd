extends TestCase
## Step 253 (VFX V9): the Distorted-run effects, the curse sign and the Forge flourish.


func test_flourish_timing() -> void:
	check(ForgeFlourish.alpha_at(0.0) == 0.0 and ForgeFlourish.alpha_at(ForgeFlourish.DURATION) == 0.0, "the flourish fades in and out")
	check(ForgeFlourish.alpha_at(0.2) > 0.9, "full strength early")
	check(ForgeFlourish.grow_at(0.25) > 0.5, "it grows fast first (ease-out)")
	check(own(ForgeFlourish.new("bogus")).kind == "none", "an unknown kind reads as nothing changed")
	for k in ["reroll", "twist", "none"]:
		check(ForgeFlourish.LOOKS.has(k), "look for " + k)


func test_curse_count() -> void:
	var d := Distortion.new()
	check(CurseSign.curse_count_of(null) == 0, "no distortion, no sign")
	check(CurseSign.curse_count_of(d) == 0, "no curses, no sign")
	d.curses.append(&"dim_mind")
	d.curses.append(&"lasting_weaken")
	check(CurseSign.curse_count_of(d) == 2, "one bead per curse")


func test_effects_build() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var eng := DistortionEngine.new()
	root.add_child(eng)
	check(eng.find_child("EngineFx", false, false) != null, "the engine has its effect")
	var pk := Pickup.spawn(root, Vector3.ZERO, Pickup.Kind.ITEM, 1, {"type": "material", "item": "aether_core_water",
		"name": "Aether Core", "color": Color.WHITE}, func(_p): return false, RandomNumberGenerator.new())
	check(pk.find_child("CoreFx", false, false) != null, "an Aether Core has its effect")
	var plain := Pickup.spawn(root, Vector3.ZERO, Pickup.Kind.ITEM, 1, {"type": "material", "item": "scrap",
		"name": "Scrap", "color": Color.WHITE}, func(_p): return false, RandomNumberGenerator.new())
	check(plain.find_child("CoreFx", false, false) == null, "other materials do not")
	eng.queue_free()
	pk.queue_free()
	plain.queue_free()
