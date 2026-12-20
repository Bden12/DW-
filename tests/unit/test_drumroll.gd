extends TestCase
## Playtest 3 B2: Drumroll works with Blunt (axes) and Crush (hammers), not other types. The echo blow carries its own cue.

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


func test_axe_and_hammer_get_the_echo() -> void:
	var a := _setup("Honed Axe")
	check(a[0]._relic_is(RelicDef.Effect.ECHO_FINISHER), "an axe (Blunt) runs Drumroll")
	var hp0: float = a[1].hp
	check(a[0]._echo_blow(0.4 * 1.6), "the echo blow lands on the dummy")
	check(a[1].hp < hp0, "and it does damage")
	_free(a)
	var h := _setup("Warhammer")
	check(h[0]._relic_is(RelicDef.Effect.ECHO_FINISHER), "a hammer (Crush) runs Drumroll too")
	var hp1: float = h[1].hp
	check(h[0]._echo_blow(0.4 * 1.6) and h[1].hp < hp1, "the echo blow lands with a hammer")
	check(h[0].set_relic(h[0].relic), "a hammer can equip it")
	_free(h)
	var s := _setup("Longblade")
	check(not s[0]._relic_is(RelicDef.Effect.ECHO_FINISHER), "a sword (Slash) gets nothing")
	check(not s[0].set_relic(s[0].relic), "and cannot equip it")
	_free(s)


func test_tooltip_names_the_families() -> void:
	var r: RelicDef
	for x in SliceContent.relics():
		if x.id == &"drumroll":
			r = x
	check(r.families_text().contains("Honed Axe"), "the tooltip lists the axes")
	check(r.families_text().contains("Warhammer"), "and the hammers")
	check(not r.families_text().contains("Longblade"), "but not the swords")
	eq(r.types_text(), "Blunt + Crush")
	eq(RelicDef.usable([r], Enums.WeaponType.CRUSH).size(), 1, "the Crush relic page offers it")
	eq(RelicDef.usable([r], Enums.WeaponType.SLASH).size(), 0, "the Slash page does not")
