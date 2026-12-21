extends TestCase
## Step 321 (plan row R4-13): the Skyreach Isles' map, hook links, doors, veils and recipes.


func _layout() -> TileLayout:
	return TileLayout.new(SkyreachField.MAP, SkyreachField.ORIGIN_COL, 0.0, "")


func _land(l: TileLayout, c: int, r: int) -> bool:
	return not "v#".contains(l.at(c, r))


func test_map_has_its_markers() -> void:
	var l := _layout()
	eq(l.find("C").size(), 1, "one portal home")
	eq(l.find("w").size(), 1, "the hub waystone")
	eq(l.find("h").size(), 1, "the landing stone")
	eq(l.find("N").size(), 1, "the Celestial")
	eq(l.find("u").size(), 1, "the Starhook altar")
	for ch in ["E", "F", "G", "O"]:
		eq(l.find(ch).size(), 1, "sanctum door %s" % ch)
	check(l.find("e").size() >= 8, "event spots")
	for c in l.find("p"):
		check(SkyreachField.PACK_AT.has(c), "pack %s has a recipe" % str(c))
	for id in SkyreachField.PACK_AT.values():
		check(Encounter.RECIPES.has(id), "%s is a recipe" % id)
	for c in SkyreachField.UPDRAFTS:
		check(_land(l, roundi(c.x), roundi(c.y)), "updraft %s stands on land" % str(c))


func test_sanctum_doors_need_the_hook() -> void:
	var l := _layout()
	var seen := {}
	var q: Array[Vector2i] = [l.find("C")[0]]
	seen[q[0]] = true
	var shut := {}
	for c in SkyreachField.GATE_CELLS + SkyreachField.GLASS_CELLS + SkyreachField.VEIL_CELLS[&"moon"] + SkyreachField.VEIL_CELLS[&"star"]:
		shut[c] = true
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and _land(l, n.x, n.y) and not shut.has(n):
				seen[n] = true
				q.append(n)
	for ch in ["w", "h", "N", "u", "O"]:   # O: the citadel's door (step 358) is on the hub, on foot
		check(seen.has(l.find(ch)[0]), "%s is reachable on foot" % ch)
	for ch in ["E", "F", "G"]:
		check(not seen.has(l.find(ch)[0]), "door %s is not reachable on foot" % ch)


func test_hook_links_fit_the_starhook() -> void:
	var l := _layout()
	for name in SkyreachField.HOOKS:
		var f: Dictionary = SkyreachField.HOOKS[name]
		var pts: Array = [f.from] + f.anchors
		var world: Array = []
		for p in pts:
			world.append(Vector3(p.x * TileLayout.CELL, 0.0, p.y * TileLayout.CELL))
		check(Starhook.validate(world).is_empty(), "%s: %s" % [name, str(Starhook.validate(world))])
		var last: Vector2 = f.anchors[f.anchors.size() - 1]
		check(_land(l, roundi(last.x), roundi(last.y)), "%s: the last anchor is over land" % name)
		check(_land(l, roundi(f.from.x), roundi(f.from.y)), "%s: it starts on land" % name)
		check(_land(l, roundi(f.land.x), roundi(f.land.y)), "%s: it ends on land" % name)


func test_recipes_use_region_four_kinds() -> void:
	for id in Encounter.set_ids("skyreach"):
		for w in Encounter.RECIPES[id].get("waves", []):
			for e in w:
				check(e.kind in Encounter.REGION4_KINDS, "%s: %s is a region 4 kind" % [id, e.kind])


func test_markers_stand_on_ground_not_on_the_rim() -> void:
	var l := _layout()
	for ch in ["p", "e", "$", "g", "a", "z", "N", "h", "w", "u"]:
		for c in l.find(ch):
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				check(_land(l, c.x + d.x, c.y + d.y), "%s at %s has ground on every side (a chest on the rim hangs over the cloud sea)" % [ch, str(c)])


## Step 362: every sanctum spoke hooks both ways. From the link's start, facing its landing, the Starhook's own
## pick takes the link's own anchors in order (all of the field's in play, shared ones included), so neither
## direction strands you on an isle (the back links were missing and the sanctum isles were dead ends) and a back
## link's anchors never cut in on the way out.
func test_sanctum_spokes_hook_both_ways() -> void:
	var all: Array = []
	var seen := {}
	var root := Node3D.new()
	TestCase.tree.root.add_child(root)
	for name in SkyreachField.HOOKS:
		for p in SkyreachField.HOOKS[name].anchors:
			if not seen.has(p):
				seen[p] = true
				var a := StarAnchor.new()
				a.position = Vector3(p.x * TileLayout.CELL, SkyreachField.ANCHOR_LIFT, p.y * TileLayout.CELL)
				root.add_child(a)
				all.append(a)
	for name in ["dawn", "dawnback", "moon", "moonback", "star", "starback"]:
		var f: Dictionary = SkyreachField.HOOKS[name]
		var pos := Vector3(f.from.x * TileLayout.CELL, 0.0, f.from.y * TileLayout.CELL)
		var cur: StarAnchor = null
		for i in f.anchors.size():
			var want := Vector3(f.anchors[i].x * TileLayout.CELL, SkyreachField.ANCHOR_LIFT, f.anchors[i].y * TileLayout.CELL)
			var to := want - pos
			var a := Starhook.pick(null, pos, Vector3(to.x, 0, to.z).normalized(), all, cur)
			var ok := a != null and a.position.distance_to(want) < 0.1
			check(ok, "%s: hop %d takes %s" % [name, i + 1, str(f.anchors[i])])
			if not ok:
				break
			cur = a
			pos = a.position - Vector3(0, Tuning.HOOK_HANG_DROP, 0)
	root.free()


## Step 358: the citadel has a door in the field: on the hub's north rim (open ground south of it, the cloud sea behind),
## a key in SANCTUM_CELLS so it is built, returns you there, and opens on the three Royal seals only.
func test_citadel_door_on_the_hub() -> void:
	var l := _layout()
	var o: Vector2i = l.find("O")[0]
	eq(SkyreachField.SANCTUM_CELLS.get("citadel", ""), "O", "the citadel's door is built from glyph O")
	check(Vector2(o - Vector2i(40, 36)).length() < 9.0, "the door is on the hub, under the orrery")
	check(not _land(l, o.x, o.y - 1), "the cloud sea is behind the door")
	check(_land(l, o.x, o.y + 1), "open ground in front of the door (where leaving puts you)")
	var dd := RegionDef.skyreach().dungeon("citadel")
	var p := PlayerProgress.new()
	check(not dd.is_open(p), "shut with no seals")
	p.quests_done[SkyreachField.SEAL_DAWN] = true
	p.quests_done[SkyreachField.SEAL_MOONWELL] = true
	check(not dd.is_open(p), "shut with two seals")
	p.quests_done[SkyreachField.SEAL_STARFALL] = true
	check(dd.is_open(p), "open with all three seals")
