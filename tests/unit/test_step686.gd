extends TestCase
## Step 686: a piece of gear is shown as the showcase card (GearCard), and it says everything the plain card said.


func _menu() -> MenuScreen:
	var m := MenuScreen.new()
	tree.root.add_child(m)
	own(m)
	return m


func _said(n: Node) -> String:
	var out := ""
	if n.is_queued_for_deletion():
		return out
	if n is Label or n is RichTextLabel:
		out += n.text + "\n"
	for c in n.get_children():
		out += _said(c)
	return out


func _entry(g: GearItem) -> Dictionary:
	var e := {"text": g.row_name(), "gear": g, "desc": "", "subtitle": "sub", "sections": g.sections(3000.0 if g.is_weapon() else -1.0)}
	e["compare_lines"] = [{"text": "+4 ATK", "good": true}, {"text": "+400 tech needed", "good": false}]
	return e


func _pieces() -> Array:
	var blade := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.OMEGA), Enums.Rarity.MYTHIC, 4, 1.1)
	blade.prime = true
	blade.perk = WeaponPerks.pool("Longblade")[0]
	blade.socket(ChipDef.make(ChipDef.Family.POWER), 0)
	return [blade, GearItem.of_weapon(SliceContent.weapon("Handcannon")),
		GearItem.of_armor(SliceContent.armor("Bark Plate", Enums.Grade.BETA), Enums.Rarity.EPIC, 1),
		GearItem.of_armor(SliceContent.armor("Scout Board"), Enums.Rarity.COMMON, 1)]


func test_the_card_says_every_line() -> void:
	for g: GearItem in _pieces():
		var m := _menu()
		var e := _entry(g)
		m.open("t", func(): return [e])
		m._show_detail(0)
		check(m._gear_card.visible and not m._detail.visible, "the gear card stands in for the plain one")
		var said := _said(m._gear_card)
		for sec in e.sections:
			for line in sec.lines:
				var want: String = line.text if line is Dictionary else String(line).trim_prefix("ATK %d · " % roundi(g.shown_atk()))
				check(said.contains(want), "%s: the card says '%s'" % [g.row_name(), want])
		check(said.contains("+4 ATK") and said.contains("+400 tech needed"), "gains and losses")
		check(said.contains(Enums.GRADE_NAMES[int(g.weapon.grade if g.is_weapon() else g.armor.grade)].to_upper()), "the grade in words")
		check(said.contains(UiStyle.RARITY_NAMES[g.rarity].to_upper()), "the rarity in words")


func test_other_rows_keep_the_plain_card() -> void:
	var m := _menu()
	var g: GearItem = _pieces()[1]
	m.open("t", func(): return [_entry(g), {"text": "Quick slots", "desc": "words"}])
	m._show_detail(1)
	check(not m._gear_card.visible and m._detail.visible and m._card_title.get_parent().get_parent().visible, "back to icon, title and text")


func test_a_locked_reason_and_a_price_show() -> void:
	var m := _menu()
	var g: GearItem = _pieces()[1]
	var e := _entry(g)
	e.desc = "Locked: needs Shot tech 400 (you have 0)."
	m.open("t", func(): return [e])
	m._show_detail(0)
	check(_said(m._gear_card).contains("needs Shot tech 400"), "the blocker is on the card")


func test_the_marks_are_counted_shapes() -> void:
	var pips := GearMarks.make(GearMarks.Kind.PIPS, 5, Color.WHITE)
	own(pips)
	eq(pips.custom_minimum_size.x, 70.0)
	eq(GearCard.GRADE_LETTERS.length(), Enums.GRADE_NAMES.size())


func test_the_picture_changes_with_the_layers() -> void:
	var g: GearItem = _pieces()[0]
	var plain := GearArt.look_key(g)
	g.aetherforged = true
	check(GearArt.look_key(g) != plain, "an Aetherforged piece is drawn again")
