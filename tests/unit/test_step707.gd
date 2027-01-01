extends TestCase
## Step 707 (docs/reviews/2027-01-01-materials.md, stage C): at the Forge you pick the piece, and everything that can be done to
## it is on its page with its price.


func _player() -> PlayerController:
	var pc: PlayerController = own(PlayerController.new())
	pc.progress = PlayerProgress.new()
	pc.form = SliceContent.form(&"cindrel")
	return pc


func _texts(rows: Array) -> Array:
	return rows.map(func(r): return String(r.text))


func _row(rows: Array, start: String) -> Dictionary:
	var hit := rows.filter(func(r): return String(r.text).begins_with(start))
	return {} if hit.is_empty() else hit[0]


func test_a_new_player_sees_a_short_forge() -> void:
	var pc := _player()
	pc.progress.equipment.weapon = GearItem.of_weapon(SliceContent.weapon("Rifle"))
	pc.progress.inventory.add_gear(pc.progress.equipment.weapon)
	var t := _texts(GameMenus._forge_root(null, pc))
	eq(t.size(), 4, "what you hold, how to get a Prime, Sapstones, Leave: %s" % str(t))
	check(t[0].contains("Rifle"), "the weapon in hand first")
	pc.progress.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon("Mace")))
	pc.progress.items_held[BuildTargets.CHEST_ITEM] = 2
	t = _texts(GameMenus._forge_root(null, pc))
	check(t.has("Another piece from the bag") and t.has("Targeted chests"), "each shows once there is one")


func test_a_piece_shows_every_work_with_its_price() -> void:
	var pc := _player()
	var p := pc.progress
	var g := SliceContent.prime_longblade()
	g.prime_level = 2
	p.inventory.add_gear(g)
	var rows := GameMenus._forge_piece(null, pc, g)
	eq(_row(rows, "Prime: raise to +3").tag, "short of 58 Weapon Parts + 1 Prime Heart")
	check(String(_row(rows, "Prime: raise").desc).contains("any main boss"), "and where it comes from")
	check(_row(rows, "Masterwork: Mk 0 → 1").tag.begins_with("needs "), str(_row(rows, "Masterwork")))
	p.gold = 100000
	p.inventory.add_material(Materials.PARTS, 58)
	p.inventory.add_material(Materials.HEART)
	rows = GameMenus._forge_piece(null, pc, g)
	eq(_row(rows, "Prime: raise").tag, "58 Parts", "payable: the price")
	check(GameMenus._forge_open(p, g) >= 2, "and the list says how much is ready")
	check(_row(rows, "Aetherforge").is_empty() and _row(rows, "Imprint").is_empty(), "nothing it can't use yet")
	var core := GearItem.of_armor(SliceContent.armor("Bark Plate"))
	rows = GameMenus._forge_piece(null, pc, core)
	check(_row(rows, "Prime").is_empty() and _row(rows, "Reroll").disabled, "shop armor: no Prime, nothing to reroll")


func test_an_imprint_shows_from_both_ends() -> void:
	var pc := _player()
	var p := pc.progress
	var old := SliceContent.prime_longblade()
	old.prime_level = 4
	var better := GearItem.of_weapon(SliceContent.weapon("Longblade", Enums.Grade.GAMMA), Enums.Rarity.EPIC)
	var gun := GearItem.of_weapon(SliceContent.weapon("Rifle"))
	for g in [old, better, gun]:
		p.inventory.add_gear(g)
	check(not _row(GameMenus._forge_piece(null, pc, old), "Imprint this Prime").is_empty(), "from the Prime")
	check(not _row(GameMenus._forge_piece(null, pc, better), "Lift it with a Prime").is_empty(), "and from the weapon it can lift")
	check(_row(GameMenus._forge_piece(null, pc, gun), "Lift it").is_empty(), "never across types")


func test_every_material_has_a_shape() -> void:
	var p := PlayerProgress.new()
	var seen := {}
	for e in Materials.all(p):
		var k := Materials.icon(e.id)
		check(k != "material" and k in UiIcon.KINDS, "%s: %s" % [e.name, k])
		if e.group == "The Forge" and k != "chest":
			check(not seen.has(k), "%s looks like %s" % [e.name, seen.get(k, "")])
			seen[k] = e.name
