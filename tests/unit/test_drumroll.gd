extends TestCase
## Playtest 3 B2: Drumroll (a Blunt relic) is Axes only; hammers are Crush. The echo blow works and carries its own cue.

const FAR := Vector3(900, 0, 900)


func _setup(family: String) -> Array:
	var root := (Engine.get_main_loop() as SceneTree).root
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon(family)
	pc.weapon_item = GearItem.of_weapon(pc.weapon)
	root.add_child(pc)
	pc.global_position = FAR
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	root.add_child(e)
	e.global_position = FAR + pc.forward() * 1.5
	for r in SliceContent.relics():
		if r.id == &"drumroll":
			pc.relic = r
	return [pc, e]


func _free(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()


func test_axe_gets_the_echo_hammer_does_not() -> void:
	var a := _setup("Honed Axe")
	check(a[0]._relic_is(RelicDef.Effect.ECHO_FINISHER), "an axe (Blunt) runs Drumroll")
	var hp0: float = a[1].hp
	check(a[0]._echo_blow(0.4 * 1.6), "the echo blow lands on the dummy")
	check(a[1].hp < hp0, "and it does damage")
	_free(a)
	var h := _setup("Warhammer")
	check(not h[0]._relic_is(RelicDef.Effect.ECHO_FINISHER), "a hammer is Crush: Drumroll is inactive")
	_free(h)


func test_tooltip_names_the_families() -> void:
	var r: RelicDef
	for x in SliceContent.relics():
		if x.id == &"drumroll":
			r = x
	check(r.families_text().contains("Honed Axe"), "the tooltip lists the axes")
	check(not r.families_text().contains("Warhammer"), "and not the hammers")
