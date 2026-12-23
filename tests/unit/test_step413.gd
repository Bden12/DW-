extends TestCase
## Step 413: the Deep Chart (GDD 20): roads that all lead somewhere, what a trip costs, and what your save remembers.
## Trips themselves are tools/deep_check.gd (-- chart).


func _p(seed_value := 77, held: Array = []) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.deep_seed = seed_value
	for id in held:
		p.deep_held.append(int(id))
		@warning_ignore("integer_division")
		p.deep_best = maxi(p.deep_best, int(id) / 10)
	return p


func test_every_chart_is_sound() -> void:
	var kinds := {}
	for n in range(1, 121):
		var chart := DeepChart.make(n * 7919)
		var seen := {DeepChart.FIRST: true, 11: true, 13: true}
		var todo: Array = seen.keys()
		while not todo.is_empty():
			for k: int in chart[todo.pop_back()].links:
				if not seen.has(k) and chart[k].depth > 0:
					seen[k] = true
					todo.append(k)
		eq(seen.size(), chart.size(), "chart %d: every cave can be reached" % n)
		for id: int in chart:
			var c: Dictionary = chart[id]
			kinds[c.kind] = true
			if c.depth < DeepChart.LAST:
				check(c.links.any(func(k: int) -> bool: return chart[k].depth == c.depth + 1), "chart %d: %d leads down" % [n, id])
			if c.depth > 1:
				check(c.links.any(func(k: int) -> bool: return chart[k].depth == c.depth - 1), "chart %d: %d leads up" % [n, id])
			for k: int in c.links:      # no two roads cross
				for other: int in chart:
					if chart[other].depth != c.depth or other <= id or chart[k].depth != c.depth + 1:
						continue
					for ok: int in chart[other].links:
						check(chart[ok].depth != c.depth + 1 or ok >= k, "chart %d: %d-%d crosses %d-%d" % [n, id, k, other, ok])
		for row: int in DeepChart.LAMP_ROWS:
			eq(chart.values().filter(func(c: Dictionary) -> bool: return c.depth == row and c.kind == DeepChart.LAMP).size(), 1, "one great lamp at depth %d" % row)
		eq(chart[DeepChart.FIRST].kind, DeepChart.ROAD)
	eq(kinds.size(), DeepChart.KINDS.size() + 1, "every kind of cave turns up")


func test_the_first_trip_is_the_first_cave_and_free() -> void:
	var p := _p()
	for id: int in DeepChart.of(p):
		eq(DeepChart.state(p, id) == DeepChart.State.OPEN, id == DeepChart.FIRST, "%d" % id)
	eq(DeepChart.blocker(p, DeepChart.FIRST), "")
	check(DeepChart.pay(p, DeepChart.FIRST) and p.deep_moss == 0, "free")
	check(DeepChart.hold(p, DeepChart.FIRST) and not DeepChart.hold(p, DeepChart.FIRST), "held once")
	eq(p.deep_best, 1)
	eq(DeepChart.state(p, 11), DeepChart.State.OPEN, "then the rest of depth 1 is within reach")
	eq(DeepChart.blocker(p, 11), "needs 2 more glowmoss")
	check(not DeepChart.pay(p, 11), "no moss, no trip")


## Down one road to the bottom, always paying: the walk grows until a great lamp is lit, and the last road ends at the Gate.
func test_a_road_to_the_bottom() -> void:
	for n in range(1, 25):
		var p := _p(n * 104729, [DeepChart.FIRST])
		var chart := DeepChart.of(p)
		var at := DeepChart.FIRST
		while chart[at].depth < 11:
			var down: Array = chart[at].links.filter(func(k: int) -> bool: return chart[k].depth == chart[at].depth + 1)
			var lamp := down.filter(func(k: int) -> bool: return chart[k].kind == DeepChart.LAMP)
			var to: int = lamp[0] if not lamp.is_empty() else down[0]
			p.deep_moss = DeepChart.cost(p, to)
			check(DeepChart.cost(p, to) <= Tuning.DEEP_MOSS.base + 5 + 10, "never absurd")
			eq(DeepChart.cost(p, to) - DeepChart.cost(p, to, at), DeepChart.walk(p, to), "pressing on saves the walk")
			if chart[at].kind == DeepChart.LAMP:
				eq(DeepChart.walk(p, to), 0, "a great lamp is a way in")
			check(DeepChart.pay(p, to) and p.deep_moss == 0, "paid")
			DeepChart.hold(p, to)
			at = to
		p.deep_moss = 99
		eq(DeepChart.state(p, DeepChart.GATE), DeepChart.State.OPEN, "the bottom of the chart: the Drowned Gate (step 441)")
		eq(DeepChart.blocker(p, DeepChart.GATE, at), "")


func test_walk_counts_the_caves_between() -> void:
	var p := _p(5 * 7919, [DeepChart.FIRST])
	var chart := DeepChart.of(p)
	var second: int = chart[DeepChart.FIRST].links.filter(func(k: int) -> bool: return chart[k].depth == 2)[0]
	eq(DeepChart.walk(p, 11), 0)
	eq(DeepChart.walk(p, second), 1, "through the first cave")
	p.deep_held.append(second)
	var third: int = chart[second].links.filter(func(k: int) -> bool: return chart[k].depth == 3)[0]
	eq(DeepChart.walk(p, third), 2)
	eq(DeepChart.walk(p, second), 1, "going back over a held cave costs its own walk")


func test_deeper_is_harder_and_richer() -> void:
	eq(DeepChart.overload(1), 0)
	eq(DeepChart.overload(11), 5)
	eq(DeepChart.glass(10, 1), 10)
	check(DeepChart.glass(10, 11) >= 19 and DeepChart.glass(4, 1, true) == 6, "deeper and richer seams pay more")
	for n in 30:
		var den := DeepFights.roll(n, 2, false, true).stead as Array
		var had := DeepFights.roll(n, 2).stead as Array
		check(den[-1].any(func(e: Dictionary) -> bool: return e.get("variant", 0) == Enums.Variant.SUPER_ELITE), "something big")
		check(had[-1].any(func(e: Dictionary) -> bool: return e.get("variant", 0) == Enums.Variant.ELITE), "and only there")


func test_the_pack_holds_so_much() -> void:
	var p := _p()
	eq(DeepChart.gather(p, 99), Tuning.DEEP_MOSS.cap)
	eq(DeepChart.gather(p, 1), 0)
	p.deepglass = 1000
	check(not DeepShop.buy_moss(p) and p.deepglass == 1000, "full: nothing sold")
	check(DeepShop.buy_upgrade(p, &"moss") and DeepShop.buy_moss(p), "a bigger pack takes more")
	eq(p.deep_moss, Tuning.DEEP_MOSS.cap + 1)


func test_the_save_keeps_the_chart() -> void:
	var p := _p(4242, [DeepChart.FIRST, 11])
	p.deep_open = true
	p.deep_moss = 7
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	var back := SaveService.from_dict(d)
	check(back.deep_seed == 4242 and back.deep_held == p.deep_held and back.deep_moss == 7, "the same roads, caves and moss")
	eq(DeepChart.cave_seed(back, 11), DeepChart.cave_seed(p, 11), "and the same cave behind each")
	d.deep.held = [12, 999, 12]
	eq(SaveService.from_dict(d).deep_held, [12] as Array[int], "a cave that isn't there is dropped")
	for k in ["seed", "held", "moss"]:
		d.deep.erase(k)
	back = SaveService.from_dict(d)
	DeepChart.of(back)
	check(back.deep_moss == Tuning.DEEP_MOSS.start and back.deep_seed != 0 and back.deep_held == ([DeepChart.FIRST] as Array[int]),
		"a save from before the chart: the first cave held, and a handful of moss")


## The page: every card is on the page, none on top of another, and four directions reach them all.
func test_the_page_can_be_walked() -> void:
	var pc := PlayerController.new()
	own(pc)
	for n in range(1, 40):
		pc.progress = _p(n * 7919, [DeepChart.FIRST])
		var chart := DeepChart.of(pc.progress)
		for step in 14:
			var next: Array = chart.keys().filter(func(id: int) -> bool: return DeepChart.state(pc.progress, id) == DeepChart.State.OPEN)
			pc.progress.deep_held.append(next[(n + step) % next.size()])
		var es := GameMenus._chart_entries(pc, null, 0, Callable(), false)
		var view := DeepChartView.new(es, 0, pc.progress)
		for size: Vector2 in [Vector2(640, 600), Vector2(900, 640)]:
			view.size = size
			var pts := view.points()
			for i in pts.size():
				check(Rect2(Vector2.ZERO, view.size).grow(-DeepChartView.R).has_point(pts[i]), "on the page")
				for j in range(i + 1, pts.size()):
					check(pts[i].distance_to(pts[j]) > DeepChartView.R * 2.0 + 4.0, "%s and %s apart" % [es[i].chart_id, es[j].chart_id])
			var seen := {0: true}
			var todo := [0]
			while not todo.is_empty():
				var at: int = todo.pop_back()
				for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					var to := TreeMap.step(pts, at, d)
					if to >= 0 and not seen.has(to):
						seen[to] = true
						todo.append(to)
			eq(seen.size(), es.size(), "chart %d: every card can be reached" % n)
		view.free()
