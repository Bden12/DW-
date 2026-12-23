extends TestCase
## Step 446 (GDD 20 "The endless Deep"): the chart past the Drowned Gate, the Basalt Organ and its two hazards, and the ranked record.
## Playing it is tools/deep_check.gd (-- endless).

const SEED := 446_001


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


## Holds one road straight down to `depth`.
func _down_to(depth: int, seed_value := SEED) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.deep_seed = seed_value
	p.deep_moss = 999
	var at := DeepChart.FIRST
	DeepChart.hold(p, at)
	while p.deep_best < depth:
		var chart := DeepChart.of(p)
		var on: Array = chart[at].links.filter(func(k: int) -> bool: return chart[k].depth == p.deep_best + 1)
		check(not on.is_empty(), "a road goes on down from %d" % at)
		if on.is_empty():
			break
		at = on[0]
		check(DeepChart.state(p, at) == DeepChart.State.OPEN, "%d is open" % at)
		DeepChart.hold(p, at)
	return p


func test_the_chart_ends_at_the_gate_until_it_is_beaten_and_never_after() -> void:
	var p := _down_to(11)
	eq(DeepChart.bottom(p), DeepChart.LAST, "nothing is drawn under the Gate yet")
	DeepChart.hold(p, DeepChart.GATE)
	eq(DeepChart.bottom(p), 15)
	var next: Array = DeepChart.of(p)[DeepChart.GATE].links.filter(func(k: int) -> bool: return k > DeepChart.GATE)
	check(next.size() >= 3 and next.all(func(k: int) -> bool: return DeepChart.state(p, k) == DeepChart.State.OPEN), "the roads under it are open")
	for depth: int in [30, 75]:
		p = _down_to(depth)
		check(DeepChart.of(p).values().any(func(c: Dictionary) -> bool: return c.depth == depth + 1), "there is always more under %d" % depth)


func test_growing_it_never_changes_what_is_drawn() -> void:
	for n in range(1, 25):
		var s := n * 7919 + 1
		var twelve := var_to_str(DeepChart._first_rows(s))
		var short := DeepChart.make(s, 20).duplicate(true)
		var long := DeepChart.make(s, 48)
		for id: int in short:
			eq(long[id].kind, short[id].kind, "%d keeps its kind" % id)
			for k: int in short[id].links:
				check(k in long[id].links, "%d keeps its roads" % id)
		eq(var_to_str(DeepChart._first_rows(s)), twelve, "the first twelve rows are as they were")
		DeepChart._drawn.erase(s)
		eq(var_to_str(DeepChart.make(s, 48)), var_to_str(long), "drawn in one go or bit by bit, the same chart")
		for depth in range(13, 48):
			var row: Array = long.values().filter(func(c: Dictionary) -> bool: return c.depth == depth)
			check(row.size() >= 3, "%d caves at depth %d" % [row.size(), depth])
			if depth % DeepChart.COLOSSUS_ROWS == 0:
				check(row.all(func(c: Dictionary) -> bool: return c.kind == DeepChart.COLOSSUS), "nothing but colossi at depth %d" % depth)
			elif depth % 3 == 0:
				eq(row.filter(func(c: Dictionary) -> bool: return c.kind == DeepChart.LAMP).size(), 1, "one great lamp at depth %d" % depth)
			for c: Dictionary in row:
				check(c.links.any(func(k: int) -> bool: return long[k].depth == depth + 1), "%d leads down" % c.id)
				check(c.links.any(func(k: int) -> bool: return long[k].depth == depth - 1), "%d leads up" % c.id)
				for o: Dictionary in row:
					if o.id > c.id:
						for a: int in c.links:
							for b: int in o.links:
								check(long[a].depth != depth + 1 or long[b].depth != depth + 1 or b >= a, "%d and %d do not cross" % [c.id, o.id])


func test_no_depth_costs_more_than_a_bare_pouch_holds() -> void:
	var p := _down_to(60)
	for id: int in DeepChart.of(p):
		if DeepChart.state(p, id) == DeepChart.State.OPEN and DeepChart.of(p)[id].depth > 50:
			var from: int = DeepChart.of(p)[id].links.filter(func(k: int) -> bool: return DeepChart.is_held(p, k))[0]
			check(DeepChart.cost(p, id, from) <= int(Tuning.DEEP_MOSS.cap), "going on costs %d" % DeepChart.cost(p, id, from))


func test_a_biome_lasts_four_depths_and_never_comes_twice_running() -> void:
	for d in range(13, 17):
		eq(DeepBiome.at(d, 5), DeepBiome.BASALT, "depth %d" % d)
	var seen := {}
	var unlike := false
	for s in range(1, 30):
		for band in range(4, 30):
			var is_now := DeepBiome.at(band * 4 + 1, s)
			seen[is_now] = true
			check(is_now != DeepBiome.at(band * 4, s), "a change at %d" % (band * 4 + 1))
			for k in range(2, 5):
				eq(DeepBiome.at(band * 4 + k, s), is_now, "and it lasts")
			unlike = unlike or is_now != DeepBiome.at(band * 4 + 1, s + 1)
	eq(seen.size(), 4, "all four come")
	check(unlike, "each player's own order")


func test_from_seventeen_a_cave_has_one_hazard_from_elsewhere() -> void:
	var had := 0
	for n in 24:
		var m := DeepMap.make(n * 6151 + 9, 16 + n % 2 * (1 + n))
		m.biome = DeepBiome.NAMES.keys()[(n / 2) % 4]
		var s := DeepSegment.new()
		s.prepare(m)
		eq(s.biome, m.biome, "the chart says what stone it is")
		var stray: Array = s.hazards.filter(func(h: Dictionary) -> bool: return not h.what in DeepHazards.PAIR[s.biome])
		check(stray.size() <= (0 if m.depth < DeepHazards.STRAY else 1), "depth %d: %d strays" % [m.depth, stray.size()])
		check(stray.all(func(h: Dictionary) -> bool: return h.what != DeepHazards.MIRE or not DeepBiome.is_dry(s.biome)), "no water where it is dry")
		had += stray.size()
		s.free()
	check(had >= 10, "most deep caves have theirs (%d of 12)" % had)


func test_the_walls_stand_on_the_floors_own_honeycomb() -> void:
	for c in DeepRock.pipe_cells(Rect2(-6, -6, 12, 12)):
		for k in 6:      # just inside each corner is still this column
			check(DeepRock.pipe_at(c + Vector2.from_angle(deg_to_rad(60.0 * k + 30.0)) * DeepRock.PIPE * 0.95).distance_to(c) < 0.01, "corner %d of %s" % [k, c])


func test_pipes_warn_then_throw_you_and_never_twice() -> void:
	var f := DeepFall.make(DeepFall.Kind.PIPES, Vector3.ZERO)
	var pc := _player()
	pc.position = f.marks[0] + Vector3(0.5, 0, 0)
	f.advance(f.warn_at(0) + 0.02, [pc])
	eq(f.look(), &"warn", "the ring closes first")
	f.advance(DeepFall.WARN - 0.1, [pc])
	check(pc.hp == pc.max_hp and pc._shove == Vector3.ZERO, "nothing until they come up")
	f.advance(0.1, [pc])
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, DeepFall.SHARE[DeepFall.Kind.PIPES], Enums.Element.GROUND), 0.5, "its share of max HP")
	check(pc._shove.x > 5.0, "and off you go, away from its middle")
	var hp := pc.hp
	f.advance(0.2, [pc])
	eq(pc.hp, hp, "once")
	f.free()
	pc.free()


func test_the_breath_warns_then_carries_you_down_its_lane() -> void:
	for along: float in [0.0, PI / 2.0, PI, -PI / 2.0]:
		var b := DeepBreath.lane(Vector3(20, 0, 5), along, 0.0)
		var pc := _player()
		pc.position = b.position + b.way() * 2.0
		b.advance(b.warn_at(0) + 0.02, [pc])
		eq(b.look(), &"warn", "the lane fills first")
		b.advance(DeepBreath.DRAW - 0.1, [pc])
		check(pc.hp == pc.max_hp and pc._shove == Vector3.ZERO, "nothing until it blows")
		b.advance(0.1, [pc])
		check(b.is_blowing() and pc._shove.normalized().dot(b.way()) > 0.99, "down the lane")
		check(pc._shove.length() > PlayerController.BASE_MOVE_SPEED, "faster than you run")
		var hp := pc.hp
		check(hp < pc.max_hp and hp > pc.max_hp * 0.9, "it hardly hurts")
		b.advance(0.3, [pc])
		eq(pc.hp, hp, "once a breath")
		var side := _player()
		side.position = b.position + b.way().rotated(Vector3.UP, PI / 2.0) * (DeepBreath.HALF.x + 0.2)
		b.advance(0.1, [side])
		check(side._shove == Vector3.ZERO and side.hp == side.max_hp, "a step aside and it goes past")
		b.advance(DeepBreath.BLOW, [side])
		check(not b.is_blowing(), "then it is out of breath")
		var foot := b.footprint()
		check(foot.has_point(Vector2(pc.position.x, pc.position.z)) and is_equal_approx(maxf(foot.size.x, foot.size.y), DeepBreath.HALF.y * 2.0), "the map shows the lane")
		check(Minimap.HAZARD_KINDS.has(b.map_kind()) and Minimap.HAZARD_MARKS.has(b.map_kind()), "with a mark of its own")
		var late := DeepBreath.lane(Vector3.ZERO, 0.0, b.land_at(0) - 0.1)
		var sly := _player()
		late.advance(0.2, [sly])
		check(sly.hp == sly.max_hp and sly._shove == Vector3.ZERO, "no breath without its warning")
		for n: Object in [b, late, pc, side, sly]:
			n.free()


func test_the_record_keeps_the_deepest_and_is_saved() -> void:
	var p := _down_to(14)
	check(not DeepChart.record(p, DeepChart.GATE, "Cindrel", "Longblade"), "the Gate is not ranked")
	check(DeepChart.record(p, 142, "Cindrel", "Longblade"), "under it is")
	check(not DeepChart.record(p, 131, "Cindrel", "Rapier") and not DeepChart.record(p, 140, "Cindrel", "Rapier"), "only deeper is new")
	eq(p.deep_record.depth, 14)
	eq(p.deep_record.weapon, "Longblade")
	var held := p.deep_held.duplicate()
	var again := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(again.deep_held, held, "every cave held, the deep ones too")
	eq(again.deep_record, p.deep_record, "and the record")
	eq(DeepChart.bottom(again), 17)
	check(not DeepChart.knows(SEED, 139) and not DeepChart.knows(SEED, 99_999_992) and not DeepChart.knows(SEED, -4), "a broken save draws nothing")


func test_the_page_follows_you_down() -> void:
	var pc := PlayerController.new()
	own(pc)
	pc.progress = _down_to(40)
	var es := GameMenus._chart_entries(pc, null, 0, Callable(), false)
	eq(DeepChart.of(pc.progress)[es[0].chart_id].depth, 41, "the deepest open cave comes first")
	var view := DeepChartView.new(es, 0, pc.progress)
	view.size = Vector2(640, 600)
	check(view._shows(es[0].chart_id), "and the page opens on it")
	var pts := view.points()
	var seen := {0: true}
	var todo := [0]
	while not todo.is_empty():
		var at: int = todo.pop_back()
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var to := TreeMap.step(pts, at, d)
			if to >= 0 and not seen.has(to):
				seen[to] = true
				todo.append(to)
	eq(seen.size(), es.size(), "every card can be reached")
	for i in es.size():
		view.move_to(i)
		view._from = view._to
		check(view._shows(es[i].chart_id), "%d scrolls into the window" % es[i].chart_id)
	view.free()
	eq(GameMenus._deep_record_row(PlayerProgress.new()).tag, "none yet")
	DeepChart.record(pc.progress, 402, "Cindrel", "Longblade")
	var row := GameMenus._deep_record_row(pc.progress)
	check(row.tag == "depth 40" and "Longblade" in row.desc and "Cindrel" in row.desc, "the Records page says how deep, as whom and with what")
