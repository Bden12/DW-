extends TestCase
## M7: stat help text, the tech line, and next_relic cycling
## only through relics the weapon in hand can use.


func _pc() -> PlayerController:
	var pc := PlayerController.new()
	own(pc)
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _relic(id: String, t: Enums.WeaponType, power: float) -> RelicDef:
	var r := RelicDef.new()
	r.id = StringName(id)
	r.display_name = id
	r.weapon_type = t
	r.power = power
	return r


func same(a: RelicDef, b: RelicDef, msg: String = "") -> void:
	check(a == b, "%s wrong relic: %s vs %s" % [msg, a.id if a else "none", b.id if b else "none"])


func _hold(pc: PlayerController, t: Enums.WeaponType) -> void:
	for f in SliceContent.FAMILIES:
		var w := SliceContent.weapon(f)
		if w.type == t:
			pc.weapon = w
			return
	check(false, "no weapon of that type")


func test_next_relic_skips_unusable_wraps_and_handles_one_or_none() -> void:
	var pc := _pc()
	var s1 := _relic("s1", Enums.WeaponType.SLASH, 0.5)
	var p1 := _relic("p1", Enums.WeaponType.PIERCE, 1.0)
	var s2 := _relic("s2", Enums.WeaponType.SLASH, 1.2)
	var s3 := _relic("s3", Enums.WeaponType.SLASH, 0.7)
	pc.relics = [s1, p1, s2, s3]
	_hold(pc, Enums.WeaponType.SLASH)
	pc.set_relic(s1)
	pc.next_relic()
	same(pc.relic, s2)
	pc.next_relic()
	same(pc.relic, s3)
	pc.next_relic()
	same(pc.relic, s1, "wraps among usable ones")
	check(not pc.set_relic(p1), "slot 1 is type-locked: a pierce relic cannot go on a slash weapon")
	same(pc.relic, s1)
	pc.relics = [p1, s1]
	var msgs: Array = []
	pc.notify.connect(func(m): msgs.append(m))
	pc.next_relic()
	same(pc.relic, s1, "one usable: stays")
	eq(msgs.size(), 1)
	check(String(msgs[0]).contains("s1"), "re-shows the relic")
	pc.relics = [p1]
	msgs.clear()
	pc.next_relic()
	same(pc.relic, s1, "none usable: unchanged")
	eq(msgs[0], "No relic chosen for Slash weapons")


func test_equip_weapon_never_picks_a_relic_for_you() -> void:
	var pc := _pc()
	var q := _relic("q", Enums.WeaponType.PIERCE, 1.0)
	pc.relics = [q]
	var g := GearItem.of_weapon(SliceContent.weapon("Spear", 0), Enums.Rarity.COMMON)
	pc.progress.inventory.add_gear(g)
	check(pc.equip_weapon(g), "equipped")
	same(pc.relic, null, "an owned pierce relic is not put on for you")


func test_stat_help_covers_every_stat_and_extras() -> void:
	for k in GearItem.STAT_SHORT + ["ATK", "CRIT", "LEECH", "DODGE", "STUN", "RES", "TECH"]:
		check(StatHelp.what(k) != "", "help for " + k)
	check(StatHelp.what("DODGE").contains("15%") and StatHelp.what("DODGE").contains("20%"), "dodge numbers")
	eq(StatHelp.what("nonsense"), "")


func test_tech_info_next_unlock_and_bar() -> void:
	var t := TechProgress.new()
	var i := StatHelp.tech_info(t, Enums.WeaponType.SLASH)
	eq(i.next_at, 150)
	eq(i.next_grade, "Beta")
	t.values[Enums.WeaponType.SLASH] = 225.0
	i = StatHelp.tech_info(t, Enums.WeaponType.SLASH)
	eq(i.next_at, 400)
	check(absf(i.frac - 75.0 / 250.0) < 0.001, "frac")
	check(StatHelp.tech_line(t, Enums.WeaponType.SLASH).contains("Gamma weapons at 400"), "line")
	t.values[Enums.WeaponType.SLASH] = 3000.0
	eq(StatHelp.tech_info(t, Enums.WeaponType.SLASH).next_at, -1)
	eq(StatHelp.tech_bar(0.5, 4), "[==--]")
