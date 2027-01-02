extends "res://tools/armor_sheet.gd"
## The boss Mythics' own models beside their families' (docs/PLAN-boss-mythics.md section 8). Vulkan, through tools/sh/render.sh:
##   render.sh mythic_sheet out.png <boss|id,id,...> [grade] [form]   a row a piece: the family alone, the piece alone, each in hand or worn
##                                                                    from the game camera, then the piece blacked out
##   FORMS=1 render.sh mythic_sheet out.png <id,...> [grade]          a row a piece: on all five forms, from the game camera


func _piece(id: StringName, grade: int, plain: bool) -> GearItem:
	var row: Dictionary = BossMythics.ROWS[id]
	var g := GearItem.of_weapon(SliceContent.weapon(row.family, grade)) if row.weapon else GearItem.of_armor(SliceContent.armor(row.family, grade))
	g.rarity = Enums.Rarity.MYTHIC
	if not plain:
		g.perk = id
	return g


func _alone(g: GearItem) -> Image:
	_clear()
	var m := ModelLibrary.item_shape(g)
	_stage.add_child(m)
	GearArt.frame(_cam, m)
	return await _shot()


func _carried(g: GearItem, form: String, black: bool = false) -> Image:
	_clear()
	var core := g if g.armor != null and g.armor.slot == ArmorDef.Slot.CORE else null
	var m := _wearer(form, core, g if g.armor != null and core == null else null)
	if g.is_weapon():
		m.hold(ModelLibrary.item_shape(g))
		if MoveSets.of(g.weapon.family).get("dual", false):
			m.hold_off(ModelLibrary.item_shape(g))
	m.set_process(true)
	await create_timer(0.3).timeout
	m.set_process(false)
	var h: float = SliceContent.form(StringName(form)).body_height
	var long := 2.4 if g.is_weapon() and not g.weapon.ranged else 1.5
	_look(Vector3(0.0, 1.25, 0.86) if not g.is_weapon() else Vector3(0.5, 1.25, 0.7), Vector3(0, h * 0.5, -0.35 if long > 2.0 else 0.0), maxf(h, 1.2) * long)
	if black:
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color.BLACK
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = ink
	return await _shot()


func _go() -> void:
	_stage_up()
	var ids: Array = []
	for id: StringName in BossMythics.ROWS:
		if String(BossMythics.ROWS[id].boss) == _args[1] or _args[1].split(",").has(String(id)):
			ids.append(id)
	var grade := int(_args[2]) if _args.size() > 2 else Enums.Grade.DELTA
	var form := _args[3] if _args.size() > 3 else "pyrefang"
	var rows: Array = []
	for id: StringName in ids:
		var mine := _piece(id, grade, false)
		var row: Array = []
		if OS.get_environment("FORMS") != "":
			for f: String in FORMS:
				row.append(await _carried(mine, f))
		else:
			var plain := _piece(id, grade, true)
			row = [await _alone(plain), await _alone(mine), await _carried(plain, form), await _carried(mine, form), await _carried(mine, form, true)]
		rows.append(row)
	var sheet := Image.create(_panel.x * rows[0].size(), _panel.y * rows.size(), false, rows[0][0].get_format())
	for r in rows.size():
		for c in rows[r].size():
			sheet.blit_rect(rows[r][c], Rect2i(Vector2i.ZERO, _panel), Vector2i(c * _panel.x, r * _panel.y))
	sheet.save_png(_args[0])
	print("saved ", _args[0])
	quit()
