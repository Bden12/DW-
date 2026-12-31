class_name Wayside
extends Node3D
## Step 564 (revision 1, F1; GDD 09 "Waysides"): a small moment of 10 to 25 s standing in the open ground
## between a field's packs and events. Not a field event: no "!" on the map, no message, no event spot, no
## enemies, and walking past costs nothing. Each trip code places 3 to 5 of them (`place`), seeded from the
## trip, filling the quietest stretches of the main route first, a few metres off it.
##
## A kind is a subclass (WaysideLaunch, WaysideGust, WaysideHops, WaysideHerd, WaysideRuin) with FieldEventKit's contract:
##   fit(survey, at, heading, rng) -> Dictionary   where it would stand, {} if it doesn't fit there. The
##                                                 layout holds "points" (its things to do: what the quiet
##                                                 audit counts) and "keep" (ground nothing may grow on).
##   set_up(field)       builds it from `layout`
##   start()             the player has taken it up
##   tick(delta, bodies) runs it (FieldArea._process; tests call it)
##   done                finished (once)
##   pay(shards, at)     the reward, through the field's event_reward
## A new kind: a subclass, a KINDS entry and a `make` line.

const KINDS: Array[StringName] = [&"launch", &"gust", &"hops", &"herd", &"ruin"]
## Ground letters a pad may stand on (meadow and shore), and those an arc or a gust lane may also cross
## (the dirt track, when it isn't the main route).
const PADS := ".s"
const OPEN := ".s,"
## Letters a footprint's margin may not reach: rock, water, trees, ravine, ruins, pools, doors, bridges.
const NEVER := "#~Tvrfky=WD"

## The kinds' places on the last trip, per region, so the next starts with the other one (as EventStage.remember).
static var _last := {}

var kind: StringName = &""
var field: FieldArea
var layout: Dictionary = {}
var started := false
var done := false
## Shards paid so far (tests).
var paid := 0
## Woken by a finished field event (WaysideChain, step 568): finishing it pays a little more.
var chained := false
var _beam: MeshInstance3D


static func make(p_kind: StringName) -> Wayside:
	var w: Wayside
	match p_kind:
		&"launch": w = WaysideLaunch.new()
		&"hops": w = WaysideHops.new()
		&"herd": w = WaysideHerd.new()
		&"ruin": w = WaysideRuin.new()
		_: w = WaysideGust.new()
	w.kind = p_kind
	return w


# --- The contract ------------------------------------------------------------------------------------

func fit(_s: Survey, _at: Vector3, _heading: Vector3, _rng: RandomNumberGenerator) -> Dictionary:
	return {}


func set_up(f: FieldArea) -> void:
	field = f


func start() -> void:
	started = true


func tick(_delta: float, _bodies: Array) -> void:
	pass


func finish(at := Vector3.INF) -> void:
	if done:
		return
	done = true
	if chained and at != Vector3.INF:
		pay(Tuning.WAYSIDE_CHAIN_BONUS, at + Vector3(0, 0.6, 0))


## Which way a footprint may run from the way along the route, in the order tried (degrees).
func turns() -> Array:
	return [0.0, 180.0, 35.0, -145.0, -35.0, 145.0, 80.0, -80.0]


## Pays `shards`: they pop out at `at` and fly to the player like any pickup.
func pay(shards: int, at: Vector3) -> void:
	if shards <= 0 or field == null:
		return
	paid += shards
	field.event_reward.emit(shards, 0, at)


func points() -> Array:
	return layout.get("points", [])


# --- Where the route goes and what is on it ----------------------------------------------------------

## The main route walked at `step` m: [{at, d (metres walked so far), flight}]. A jump course or a Starhook
## chain on the route is not walked: it leaves a `flight` sample, which ends a quiet stretch.
static func route_samples(f: FieldArea, step: float = Tuning.WAYSIDE_STEP) -> Array:
	var out: Array = []
	if not f.has_method("route"):
		return out
	var prev: Vector3 = f.arrival_point()
	var d := 0.0
	for wp in f.route():
		if wp.has("at"):
			var from := prev
			for to in f.nav_path(prev, wp.at):
				var leg := Vector2(to.x - from.x, to.z - from.z).length()
				var n := int(ceil(leg / step))
				for i in range(1, n + 1):
					var p := from.lerp(to, float(i) / n)
					d += leg / n
					var c := f.layout.cell_of(p)
					out.append({"at": Vector3(p.x, 0.0, p.z), "d": d, "flight": not f.walkable(c.x, c.y)})
				from = to
			prev = wp.at
		if wp.has("to"):
			prev = wp.to
			out.append({"at": Vector3(prev.x, 0.0, prev.z), "d": d, "flight": true})
	return out


## Everything in the field there is something to do at: packs, events, ambushes and trip zones, chests,
## blooms, people and things to use, jump courses, puzzle pieces and hook anchors, and the waysides
## (`with_waysides`). Ways out (waystones, portals, dungeon doors) are not counted.
static func activity_points(f: FieldArea, with_waysides: bool = true) -> Array:
	var out: Array = []
	for e in f.pack_enemies:
		if is_instance_valid(e):
			out.append(e.position)
	for ev in f.events:
		out.append(ev.at)
	for t in f.triggers + f.trip_zones + f.event_triggers:
		out.append(t.position)
	_collect(f, out)
	for ride in f.rides:   # always there, whatever the trip rolls
		out.append_array(ride.points())
	if with_waysides:
		for w in f.waysides:
			out.append_array(w.points())
	return out


static func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Wayside:
			continue
		if c is JumpCourse:
			for p in (c as JumpCourse).platforms:
				out.append(where(p))
			continue
		if (c is Interactable and not (c is Waystone or c is RealmPortal or c is DungeonDoor)) or c is PullLatch \
				or c is StarAnchor or c is ShadowVeil or c is Thornglass or c is LaserRun:
			out.append(where(c))
		_collect(c, out)


static func where(n: Node) -> Vector3:
	var d := n as Node3D
	return d.global_position if d.is_inside_tree() else d.position


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Siege ground (lanes, maws, ward plinths, sap pods and the Wardheart), which no quiet stretch counts.
static func siege_points(f: FieldArea) -> Array:
	var out: Array = []
	for ch in "M1234PS":
		for c in f.layout.find(ch):
			out.append(f.layout.center_v(c))
	if not out.is_empty() and f.waystone:
		out.append(f.waystone.position)
	return out


static func near_any(p: Vector3, pts: Array, r: float) -> bool:
	for q in pts:
		if absf(q.x - p.x) < r and absf(q.z - p.z) < r and flat(p, q) < r:
			return true
	return false


## Which samples have something to do (or are siege ground, or aren't walked).
static func busy(samples: Array, content: Array, siege: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(samples.size())
	for i in samples.size():
		var s: Dictionary = samples[i]
		out[i] = 1 if s.flight or near_any(s.at, siege, Tuning.WAYSIDE_SIEGE_GROUND) \
			or near_any(s.at, content, Tuning.WAYSIDE_SEEN) else 0
	return out


## The runs of route with nothing to do, longest first: [{from, to (sample indices), length}].
static func stretches(samples: Array, taken: PackedByteArray) -> Array:
	var out: Array = []
	var from := -1
	for i in samples.size() + 1:
		if i < samples.size() and taken[i] == 0:
			if from < 0:
				from = i
		elif from >= 0:
			var length: float = samples[i - 1].d - samples[from].d + 1.0
			out.append({"from": from, "to": i - 1, "length": length})
			from = -1
	out.sort_custom(func(a, b): return a.length > b.length)
	return out


# --- Placing -----------------------------------------------------------------------------------------

## The ground a wayside may stand on, worked out from the field as it stands (before its groves and grass).
class Survey extends RefCounted:
	var field: FieldArea
	var route: Array = []
	var content: Array = []
	var siege: Array = []
	var circles: Array = []          # Vector3(x, z, radius)
	var rects: Array[Rect2] = []
	var _near := {}                  # Vector2i (16 m square) -> the circles reaching into it
	var _samples := {}               # Vector2i (16 m square) -> route sample indices in it
	var _walk := {}                  # Vector2i (4 m square) -> the route's walked points in it
	var _firm := PackedByteArray()   # a cell each, one cell of border round the map: 1 where nothing keeps a wayside's edge off
	var _ground := {}
	var _clear := {}
	var _beside := {}
	var places: Array = []           # every place plan() looked at, and those it took (the chains' spares come from them)
	var chosen: Array = []
	var _hooks: Array = []           # Skyreach's Starhook flight lines: [[a, b]]

	const BUCKET := 16.0
	const NARROW := 4.0

	static func of(f: FieldArea) -> Survey:
		var s := Survey.new()
		s.field = f
		s.route = Wayside.route_samples(f)
		s.content = Wayside.activity_points(f, false)
		s.siege = Wayside.siege_points(f)
		s._keep_outs()
		s._firm_cells()
		s._bucket()
		s._walked()
		return s

	func circle(at: Vector3, r: float) -> void:
		circles.append(Vector3(at.x, at.z, r))

	func _keep_outs() -> void:
		var l := field.layout
		# Every marker on the map: packs, ambushes, trip zones and event spots by a pack's waking range.
		for row in l.height:
			for col in l.width:
				var ch := l.at(col, row)
				if ch == "" or ".,#~Tvs=r".contains(ch):
					continue
				var r := Tuning.WAYSIDE_CLEAR_MARK
				if "paeqz".contains(ch):
					r = Tuning.WAYSIDE_CLEAR_PACK
				elif "M1234PS".contains(ch):
					r = Tuning.WAYSIDE_CLEAR_SIEGE
				circle(l.center(col, row), r)
		for p in siege:
			circle(p, Tuning.WAYSIDE_CLEAR_SIEGE)
		for p in content:
			circle(p, Tuning.WAYSIDE_CLEAR_MARK)
		for ev in field.events:
			circle(ev.at, Tuning.WAYSIDE_CLEAR_PACK)
		circle(field.arrival_point(), Tuning.WAYSIDE_CLEAR_HOME)
		for k in field._keep:
			circle(k, 4.0)
		if field.face_keep_out().size != Vector2.ZERO:
			rects.append(field.face_keep_out().grow(4.0))
		rects.append_array(field.wayside_keep_out)
		_nodes(field)
		if field is SkyreachField:
			var sky := field as SkyreachField
			for hook in SkyreachField.HOOKS.values():
				var pts: Array = [hook.from] + hook.anchors + [hook.land]
				for i in pts.size() - 1:
					var a := sky.at_cell(pts[i])
					var b := sky.at_cell(pts[i + 1])
					_hooks.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])

	func _nodes(n: Node) -> void:
		for c in n.get_children():
			if c is FloorHazard:
				var h := c as FloorHazard
				rects.append(Rect2(h.position.x - h.size.x * 0.5, h.position.z - h.size.y * 0.5, h.size.x, h.size.y).grow(2.0))
			elif c is MoonHazard or c is SunHazard or c is LaserRun:
				circle(Wayside.where(c), 9.0)
			elif c is StarHazard and not c is SkyreachField.SkyGap:
				circle(Wayside.where(c), 7.0)
			elif c is DungeonDoor or c is Waystone or c is RealmPortal:
				circle(Wayside.where(c), Tuning.WAYSIDE_CLEAR_MARK)
			elif c is JumpCourse:
				var course := c as JumpCourse
				var o := Wayside.where(course)
				var box := Rect2(course.pool.position + Vector2(o.x, o.z), course.pool.size)
				for p in course.platforms:
					var at := Wayside.where(p)
					var one := Rect2(at.x - p.size.x * 0.5, at.z - p.size.z * 0.5, p.size.x, p.size.z)
					box = one if box.size == Vector2.ZERO else box.merge(one)
				rects.append(box.grow(5.0))
			_nodes(c)

	func _key(x: float, z: float) -> Vector2i:
		return Vector2i(floori(x / BUCKET), floori(z / BUCKET))

	## ground() asks for the cells round a spot some 250,000 times a field: one table instead of the map's own calls (step 596).
	func _firm_cells() -> void:
		var l := field.layout
		_firm.resize((l.width + 2) * (l.height + 2))
		for row in l.height:
			for col in l.width:
				var ch := l.at(col, row)
				if ch != "" and not Wayside.NEVER.contains(ch) and field.walkable(col, row):
					_firm[(row + 1) * (l.width + 2) + col + 1] = 1

	func _bucket() -> void:
		for c in circles:
			var lo := _key(c.x - c.z, c.y - c.z)
			var hi := _key(c.x + c.z, c.y + c.z)
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					if not _near.has(Vector2i(x, y)):
						_near[Vector2i(x, y)] = []
					_near[Vector2i(x, y)].append(c)
		for i in route.size():
			var key := _key(route[i].at.x, route[i].at.z)
			if not _samples.has(key):
				_samples[key] = []
			_samples[key].append(i)

	## The route samples within sight of any of `pts` and not already `taken`: {index: true}.
	func seen(pts: Array, taken: PackedByteArray) -> Dictionary:
		var out := {}
		var r2 := Tuning.WAYSIDE_SEEN * Tuning.WAYSIDE_SEEN
		for p in pts:
			var key := _key(p.x, p.z)
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					for i in _samples.get(key + Vector2i(dx, dy), []):
						if taken[i] == 0:
							var at: Vector3 = route[i].at
							if (at.x - p.x) * (at.x - p.x) + (at.z - p.z) * (at.z - p.z) < r2:
								out[i] = true
		return out

	func _walked() -> void:
		for sample in route:
			if sample.flight:
				continue
			var at := Vector2(sample.at.x, sample.at.z)
			var key := Vector2i(floori(at.x / NARROW), floori(at.y / NARROW))
			if not _walk.has(key):
				_walk[key] = []
			_walk[key].append(at)

	## Whether `p` is at least `d` m (up to NARROW) from the walked route.
	func off_route(p: Vector3, d: float) -> bool:
		var at := Vector2(p.x, p.z)
		var key := Vector2i(floori(at.x / NARROW), floori(at.y / NARROW))
		var d2 := d * d
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for q in _walk.get(key + Vector2i(dx, dy), []):
					if at.distance_squared_to(q) < d2:
						return false
		return true

	## One of `letters` at `p` and nothing but walkable ground within `margin` m of it.
	func ground(p: Vector3, margin: float, letters: String = Wayside.OPEN) -> bool:
		var key := Vector4i(roundi(p.x * 2.0), roundi(p.z * 2.0), roundi(margin * 2.0), letters.length())
		if _ground.has(key):
			return _ground[key]
		var l := field.layout
		var c := l.cell_of(p)
		var here := l.at(c.x, c.y)
		var ok := here != "" and letters.contains(here) and field.walkable(c.x, c.y)
		if ok:
			var d := margin * 0.7
			var wide := l.width + 2
			var left := l.origin_col + 0.5
			var up := l.height - 0.5
			for o: Vector3 in [Vector3(margin, 0, 0), Vector3(-margin, 0, 0), Vector3(0, 0, margin), Vector3(0, 0, -margin),
					Vector3(d, 0, d), Vector3(-d, 0, d), Vector3(d, 0, -d), Vector3(-d, 0, -d)]:
				var q := p + o   # as TileLayout.cell_of
				var col := clampi(floori(q.x / TileLayout.CELL + left), -1, l.width) + 1
				var row := clampi(floori((q.z - l.bottom_z) / TileLayout.CELL + up), -1, l.height) + 1
				if _firm[row * wide + col] == 0:
					ok = false
					break
		_ground[key] = ok
		return ok

	## Outside every keep-out (packs, events, chests, hazards, courses, siege ground, gates, home).
	func clear(p: Vector3) -> bool:
		var cell := Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))
		if not _clear.has(cell):
			_clear[cell] = _is_clear(p)
		return _clear[cell]

	func _is_clear(p: Vector3) -> bool:
		for c in _near.get(_key(p.x, p.z), []):
			var dx: float = p.x - c.x
			var dz: float = p.z - c.y
			if dx * dx + dz * dz < c.z * c.z:
				return false
		var at := Vector2(p.x, p.z)
		for r in rects:
			if r.has_point(at):
				return false
		for hook in _hooks:
			if Geometry2D.get_closest_point_to_segment(at, hook[0], hook[1]).distance_to(at) < 5.0:
				return false
		return true

	## A spot of the footprint: open ground with `margin` m round it, clear, and at least `from_route` m off
	## the route.
	func ok(p: Vector3, margin: float, from_route: float = 0.0, letters: String = Wayside.OPEN) -> bool:
		if not ground(p, margin, letters) or not clear(p):
			return false
		if from_route <= 0.0:
			return true
		var cell := Vector3i(roundi(p.x * 2.0), roundi(p.z * 2.0), roundi(from_route * 2.0))
		if not _beside.has(cell):
			_beside[cell] = off_route(p, from_route)
		return _beside[cell]


## The route direction at sample `i`.
static func _tangent(samples: Array, i: int) -> Vector3:
	var a: Vector3 = samples[maxi(i - 4, 0)].at
	var b: Vector3 = samples[mini(i + 4, samples.size() - 1)].at
	var t := Vector3(b.x - a.x, 0.0, b.z - a.z)
	return t.normalized() if t.length() > 0.1 else Vector3(0, 0, -1)


## Every place along the route where one of `kinds` fits, this trip: [{kind, layout, points, d, seen (the
## quiet samples it would cover), mid, reach}].
static func _pool(s: Survey, bare: PackedByteArray, kinds: Array, rng: RandomNumberGenerator) -> Array:
	var probes := {}
	for k in kinds:
		probes[k] = make(k)
	var pool: Array = []
	var every := maxi(int(Tuning.WAYSIDE_TRY_EVERY / Tuning.WAYSIDE_STEP), 1)
	var from := rng.randi_range(0, every - 1)
	# One place a kind to each side of each step along the route; a second, finer pass where there's little room.
	for offs in [[7.0, 11.0, 16.0], [5.5, 9.0, 13.5, 20.0]]:
		for i in range(from, s.route.size(), every):
			if s.route[i].flight:
				continue
			var tan := _tangent(s.route, i)
			var side := tan.cross(Vector3.UP)
			for hand in [1.0, -1.0]:
				var first := rng.randi_range(0, offs.size() - 1)
				for n in offs.size():
					var at: Vector3 = s.route[i].at + side * hand * offs[(first + n) % offs.size()] + tan * rng.randf_range(-3.0, 3.0)
					if not s.ok(at, 2.0, Tuning.WAYSIDE_OFF_ROUTE):
						continue
					for k in probes:
						var place := _fit_at(s, probes[k], at, tan, rng)
						if place.is_empty():
							continue
						place.d = s.route[i].d
						place.seen = _seen(s, place.points, bare)
						pool.append(place)
		if pool.size() >= Tuning.WAYSIDE_ENOUGH:
			break
		from = (from + every / 2) % every
	for k in probes:
		probes[k].free()
	return pool


## `probe`'s footprint at `at`: along the route first (you peel off, ride on and rejoin), then turned further
## from it. {} if no heading fits.
static func _fit_at(s: Survey, probe: Wayside, at: Vector3, tan: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	for turn in probe.turns():
		var ahead := tan.rotated(Vector3.UP, deg_to_rad(turn))
		var got: Dictionary = probe.fit(s, at, ahead, rng)
		if got.is_empty():
			continue
		var mid := Vector3.ZERO
		for p in got.points:
			mid += p / got.points.size()
		var reach := 0.0
		for p in got.points:
			reach = maxf(reach, flat(p, mid))
		return {"kind": probe.kind, "layout": got, "points": got.points, "mid": mid, "reach": reach}
	return {}


## The quiet samples a place would cover (every third of its points and its last say it closely enough).
static func _seen(s: Survey, pts: Array, bare: PackedByteArray) -> Array:
	var some: Array = [pts[-1]]
	for i in range(0, pts.size() - 1, 3):
		some.append(pts[i])
	return s.seen(some, bare).keys()


## The least distance between the points of two places (INF once they can't be within `gap`).
static func _gap(a: Dictionary, b: Dictionary, gap: float) -> float:
	if flat(a.mid, b.mid) > a.reach + b.reach + gap:
		return INF
	var best := INF
	for p in a.points:
		for q in b.points:
			best = minf(best, flat(p, q))
	return best


## `{d, kind}` of the chosen spots in route order: true if no two neighbours are the same kind.
static func _takes_turns(chosen: Array, with: Dictionary) -> bool:
	var before := {}
	var after := {}
	for c in chosen:
		if c.d <= with.d and (before.is_empty() or c.d >= before.d):
			before = c
		if c.d > with.d and (after.is_empty() or c.d < after.d):
			after = c
	return (before.is_empty() or before.kind != with.kind) and (after.is_empty() or after.kind != with.kind)


## One choice of places from `pool`: whichever next covers most (long quiet runs weigh ten times), until there
## are `lo` and no run is too long, or there are `hi`. `named` forces the kinds (and lifts the turn-taking);
## `any` takes them as they come, for a field with so little room that the best first choices block the third.
## `strict` picks the opener first (not `avoid`, about the earliest there is) and the rest beyond it.
static func _pick(s: Survey, bare: PackedByteArray, pool: Array, named: Array, lo: int, hi: int, avoid: StringName,
		rng: RandomNumberGenerator, any: bool = false, strict: bool = false) -> Dictionary:
	var taken := bare.duplicate()
	var chosen: Array = []
	var left: Array = pool.duplicate()
	while chosen.size() < hi:
		var weight := PackedByteArray()
		weight.resize(taken.size())
		weight.fill(1)
		var long := false
		for r in stretches(s.route, taken):
			if r.length <= Tuning.WAYSIDE_QUIET_MAX:
				break
			long = true
			for i in range(r.from, r.to + 1):
				weight[i] = 10
		if chosen.size() >= lo and not long:
			break
		var best := {}
		var best_score := -INF
		for c in left:
			if not named.is_empty():
				if c.kind != StringName(named[chosen.size()]):
					continue
			elif not _takes_turns(chosen, c):
				continue
			var gain := 0
			var into_long := false
			for i in c.seen:
				if taken[i] == 0:
					gain += weight[i]
					into_long = into_long or weight[i] > 1
			if chosen.size() >= lo and not into_long:
				continue
			var score := rng.randf() if any else (gain + 4.0) * rng.randf_range(0.6, 1.4) * float(Tuning.WAYSIDE_PULL[c.kind]) * float(c.layout.get("pull", 1.0))
			if named.is_empty() and chosen.any(func(o): return o.kind == c.kind):
				score *= Tuning.WAYSIDE_REPEAT   # a trip shows as many kinds as it can
			for o in chosen:
				if _gap(c, o, Tuning.WAYSIDE_APART) < Tuning.WAYSIDE_APART:
					score *= 0.35   # crowding: only when nothing further off does as well
					break
			if strict:
				if chosen.is_empty():
					if c.kind == avoid:
						continue
					score = rng.randf_range(0.0, 150.0) - c.d
				elif c.d <= chosen[0].d:
					continue
			elif avoid != &"" and c.kind == avoid and chosen.all(func(o): return c.d < o.d):
				score *= 0.1        # last trip opened with this kind
			if score > best_score:
				best_score = score
				best = c
		if best.is_empty():
			break
		chosen.append(best)
		for i in best.seen:
			taken[i] = 1
		var least := Tuning.WAYSIDE_APART_TIGHT * (0.5 if any else 1.0)
		left = left.filter(func(c): return _gap(c, best, least) >= least)
	chosen.sort_custom(func(a, b): return a.d < b.d)
	var over := 0.0
	for r in stretches(s.route, taken):
		if r.length > Tuning.WAYSIDE_QUIET_MAX:
			over += r.length - Tuning.WAYSIDE_QUIET_MAX + 20.0
	var cost := over + (lo - mini(chosen.size(), lo)) * 1000.0 - taken.count(1) * 0.001
	if avoid != &"" and not chosen.is_empty() and chosen[0].kind == avoid:
		cost += 500.0
	return {"chosen": chosen, "cost": cost}


## Where this trip's waysides would go: [{kind, layout}] in route order. Deterministic for a field and a seed.
## `forced` names the kinds (best spot first; [""] is none), otherwise 3 to 5 are taken, no kind twice in a row
## along the route. `place_key` is what the memory of last trip's opener is kept under ("" keeps none).
static func plan(s: Survey, seed_value: int, forced: Array = [], place_key: String = "") -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var named := forced.filter(func(k): return String(k) != "")
	if s.route.is_empty() or (not forced.is_empty() and named.is_empty()):
		return []
	var remembers := EventStage.remember and place_key != "" and named.is_empty()
	var avoid: StringName = _last.get(place_key, &"") if remembers else &""
	var lo := named.size() if not named.is_empty() else Tuning.WAYSIDE_MIN
	var hi := named.size() if not named.is_empty() else Tuning.WAYSIDE_MAX
	var bare := busy(s.route, s.content, s.siege)
	var best := {}
	for look in Tuning.WAYSIDE_LOOKS:   # a field with little room (Gloamfen) can need a second set of places for its third
		if not best.is_empty() and best.chosen.size() >= lo:
			break
		var pool := _pool(s, bare, KINDS, rng)
		s.places.append_array(pool)
		for i in Tuning.WAYSIDE_TRIES * 4:
			if i >= Tuning.WAYSIDE_TRIES and best.chosen.size() >= lo:
				break
			var got := _pick(s, bare, pool, named, lo, hi, avoid, rng, i >= Tuning.WAYSIDE_TRIES, avoid != &"" and i % 2 == 0)
			if best.is_empty() or got.cost < best.cost:
				best = got
	var chosen: Array = best.chosen
	s.chosen = chosen
	if remembers and not chosen.is_empty():
		_last[place_key] = chosen[0].kind
	return chosen.map(func(c): return {"kind": c.kind, "layout": c.layout})


## Builds this trip's waysides into `f` (FieldArea.build calls it, before the groves and grass).
static func place(f: FieldArea) -> void:
	var none := not f.forced_waysides.is_empty() and f.forced_waysides.all(func(k): return String(k) == "")
	if not f.has_method("route") or (none and f.forced_chain != 1):
		return
	var region := f.def.key if f.def != null else String(f.get_script().get_global_name())
	var s := Survey.of(f)
	var trip := hash([f.rng.seed, "wayside"])
	for got in plan(s, trip, f.forced_waysides, "field:%s" % region):
		stand(f, got)
		f._keep.append_array(got.layout.keep)
	if f.forced_chain == 1 or (f.forced_chain < 0 and f.forced_waysides.is_empty()):
		if none:
			plan(s, trip)
			s.chosen = []
		f.wayside_spares = spares(s, trip)
		for got in f.wayside_spares:   # bare ground now, so one may stand there later
			f._keep.append_array(got.layout.keep)


## Builds one wayside ({kind, layout}) into the field.
static func stand(f: FieldArea, got: Dictionary, p_chained: bool = false) -> Wayside:
	var w := make(got.kind)
	w.layout = got.layout
	w.chained = p_chained
	f.add_child(w)
	w.set_up(f)
	f.waysides.append(w)
	return w


## Places kept ready for a chain (step 568): of those plan() looked at, up to WAYSIDE_CHAIN_SPOTS spread along the route, clear of
## what stands and of each other, the kinds in turn.
static func spares(s: Survey, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 1
	var left: Array = s.places.duplicate()
	var out: Array = []
	for o in s.chosen:
		left = left.filter(func(c): return _gap(c, o, Tuning.WAYSIDE_APART) >= Tuning.WAYSIDE_APART)
	var i := rng.randi_range(0, KINDS.size() - 1)
	var dry := 0
	while out.size() < Tuning.WAYSIDE_CHAIN_SPOTS and dry < KINDS.size():
		var kind := KINDS[i % KINDS.size()]
		i += 1
		var mine: Array = left.filter(func(c): return c.kind == kind)
		if mine.is_empty():
			dry += 1
			continue
		dry = 0
		var pick: Dictionary = mine[rng.randi_range(0, mine.size() - 1)]
		out.append({"kind": pick.kind, "layout": pick.layout})
		left = left.filter(func(c): return _gap(c, pick, Tuning.WAYSIDE_APART_TIGHT) >= Tuning.WAYSIDE_APART_TIGHT)
	return out


# --- Dressing ----------------------------------------------------------------------------------------

## The region's colours for waysides: pad stone, its rim, the light's holder. Blue is friendly, gold pays.
const DRESS := {
	"saltmere": {"stone": Color(0.47, 0.48, 0.46), "rim": Color(0.3, 0.42, 0.24), "post": Color(0.36, 0.28, 0.19)},
	"gloamfen": {"stone": Color(0.3, 0.34, 0.2), "rim": Color(0.55, 0.62, 0.28), "post": Color(0.2, 0.18, 0.12)},
	"aetherworks": {"stone": Color(0.34, 0.37, 0.4), "rim": Color(0.62, 0.55, 0.3), "post": Color(0.16, 0.18, 0.21)},
	"skyreach": {"stone": Color(0.8, 0.79, 0.74), "rim": Color(1.0, 0.82, 0.4), "post": Color(0.52, 0.55, 0.62)},
}
const BLUE := Color(0.45, 0.8, 1.0)
const GOLD := Color(1.0, 0.8, 0.35)


func region_key() -> String:
	if field is GloamfenField:
		return "gloamfen"
	if field is AetherworksField:
		return "aetherworks"
	return "skyreach" if field is SkyreachField else "saltmere"


func dress() -> Dictionary:
	return DRESS[region_key()]


## A thin beam that says "something here" from across the meadow.
func beacon(at: Vector3, parent: Node3D, color: Color = BLUE, height: float = 8.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.07
	c.bottom_radius = 0.19
	c.height = height
	c.radial_segments = 8
	c.cap_top = false
	c.cap_bottom = false
	var m := MeshInstance3D.new()
	m.mesh = c
	m.material_override = RewardFx._additive(Color(color, 0.3))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at + Vector3(0, height * 0.5, 0)
	parent.add_child(m)
	return m


## The start's beam fades once you have taken it up.
func hide_beam() -> void:
	if _beam == null or not is_inside_tree():
		return
	var b := _beam
	_beam = null
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3(0.05, 1.0, 0.05), 0.4)
	tw.tween_callback(b.queue_free)


## How far apart along `dir` the middles of two square pads stand for `gap` m between their edges (`halves`: their half sizes
## added up). The pads are never turned, so the step is longer on the slant.
static func step_for(dir: Vector3, halves: float, gap: float) -> float:
	var d := gap
	while d < (halves + gap) * 2.0:
		if Vector2(maxf(absf(dir.x) * d - halves, 0.0), maxf(absf(dir.z) * d - halves, 0.0)).length() >= gap:
			break
		d += 0.05
	return d


## Someone standing on `p` (feet on its top).
static func on_pad(p: JumpPlatform, body: Node3D) -> bool:
	return p.holds(where(body)) and (not body is CharacterBody3D or not body.is_inside_tree() or (body as CharacterBody3D).is_on_floor())


## The catch of a shard or a light: a note that climbs, a ring and a few sparks.
func chime(at: Vector3, step: int, color: Color = GOLD) -> void:
	if not is_inside_tree():
		return
	Sfx.play("moon_chime", at, -3.0, 0.9 + 0.07 * mini(step, 10))
	RewardFx.burst(self, at, color, 10, 3.0, 0.5)
