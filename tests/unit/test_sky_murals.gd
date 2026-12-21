extends TestCase
## Step 346 (R4-25 and R4-09 placement): every region 4 kind has a star mural, murals sit on floor, the Royal guards are cast.


func test_every_kind_has_a_mural() -> void:
	var kinds: Array = SkyMurals.all_kinds()
	for k in LabStudy.SKY_KINDS:
		check(k in kinds, "%s has a mural" % k)
	eq(kinds.size(), LabStudy.SKY_KINDS.size())


func _floor_ok(l: TileLayout, at: Vector3) -> bool:
	var c := l.cell_of(at)
	return l.is_floor(c.x, c.y)


func test_dungeon_murals_sit_in_floor_cells_of_their_rooms() -> void:
	var sets := {&"dawn_sanctum": DawnSanctum.make_layout(Enums.Mode.NORMAL),
		&"moonwell_sanctum": MoonwellSanctum.make_layout(Enums.Mode.NORMAL),
		&"starfall_sanctum": StarfallSanctum.make_layout(Enums.Mode.NORMAL)}
	for id in sets:
		var l: TileLayout = sets[id]
		for row in SkyMurals.for_dungeon(id):
			check(l.find(String(row[0])).size() > 0, "%s: room %s exists" % [id, row[0]])
			check(_floor_ok(l, l.room_center(String(row[0])) + (row[1] as Vector3)), "%s: %s mural on floor" % [id, row[2]["target"]])


func test_field_murals_sit_on_floor() -> void:
	var l := TileLayout.new(SkyreachField.MAP, SkyreachField.ORIGIN_COL, 0.0, "")
	var hub := l.center_v(l.find("w")[0])
	var land := l.center_v(l.find("h")[0])
	var rows: Array = SkyMurals.field()
	for i in rows.size():
		check(_floor_ok(l, (hub if i < 2 else land) + rows[i][0]), "field mural %d on floor" % i)


func test_royal_guards_are_cast_in_their_sanctums() -> void:
	for k in ["Dawn Lion", "Tidemoth", "Starstag"]:
		check(Encounter.ROLES.has(k) and k in Encounter.REGION4_KINDS, "%s has a role" % k)
	var moon := JSON.stringify(MoonwellSanctum.HALL_WAVES)
	check(moon.contains("Tidemoth") and not moon.contains("Starstag"), "the Moonwell hall casts the Tidemoth")
	var star := FileAccess.get_file_as_string("res://scripts/world/starfall_sanctum.gd")
	check(star.contains("\"kind\": \"Starstag\""), "the Starfall hall casts the Starstag")
