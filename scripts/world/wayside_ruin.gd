class_name WaysideRuin
extends Wayside
## The leaning ruin (step 568): a broken tower with a star-gold crystal on its crown. Four broken pillars climb round it, from the
## side you see first; each cracks as you land, holds a moment, and falls. Nothing but grass is under you, so a fall costs the climb
## and no more: the pillars stand up again a few seconds later. Take the crystal and the tower gives way under you, and you ride the
## crown down.
##
## Step 671: two bigger ones (`layout.size`, Tuning.WAYSIDE_RUIN_SIZES). The small one is as it was. The middle one goes once round the
## tower: some steps hold you for less (stubs with no shaft), one slides. The tall one goes round nearly twice, with a resting ledge
## halfway that a fall brings you back to, and a chest on its crown. The view pulls back and tips down while you climb, so the tower
## never hides the next step. Modes and later regions roll the bigger ones more often; where one doesn't fit, a smaller one stands.

enum Size { SMALL, MIDDLE, TALL }

const STEPS := 4
const HALF := 1.05
const CROWN_HALF := 1.4
const LEAN := 0.22             # radians
const CORE := 1.35             # the tower's radius at the foot
const RIDE := 1.5              # s the crown takes to come down
const TREMBLE := 0.9
const LEDGE_HALF := 1.5
const HANG := 1.6               # how deep a big tower's steps reach under their tops
const AHEAD := 4               # a big one's steps come out this many ahead of you: the next turn up would hide you and your next step
const FOOT_OFF := 0.95         # how far a big tower's foot stands from under its crown, whatever its height

## Tests and tools: the size to try first (-1 rolls it).
static var forced_size := -1

var course: JumpCourse
var steps: Array[JumpPlatform] = []
var crown: JumpPlatform
var gem: Node3D
var _core: Node3D
var _walls: StaticBody3D
var _was: Array[String] = []
var _shake := 0.0
var _t := 0.0
var size := 0
var _want := -1                 # the size this trip's ruins go for (placement asks one probe for every place)
var chest: Chest
var falls := 0                 # times the ledge took someone back
var _plan: Dictionary = Tuning.WAYSIDE_RUIN_SIZES[0]
var _ledge := -1               # the resting ledge's step
var _climbers := {}            # body id -> {on: the last step stood on, peak: the highest since, safe: has been on the ledge, fade, back: when it took them back}
var _viewing := false
var _down_t := 0.0
var _folded := 9.0             # s since the far steps last went back in


static var _climbs := {}         # climb() by hand: placement asks hundreds of times


## A tower has no heading: three places round the spot are looks enough.
func turns() -> Array:
	return [0.0, 180.0, 80.0]


## Everything is measured from the tower's middle; the climb starts on the right or on the left (`hand`). A big one that doesn't fit
## tries the next size down.
func fit(s: Survey, at: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var mid := Vector3(at.x, 0.0, at.z) + heading * 1.5
	if not s.ok(mid, 3.0, Tuning.WAYSIDE_OFF_ROUTE, PADS):
		return {}
	var first := 1.0 if rng.randf() < 0.5 else -1.0
	if _want < 0:   # one roll for all the places looked at: a roll each, and the big ones win by covering more of the route
		_want = roll_size(rng.randf(), region_of(s.field), s.field.mode)
	var want := forced_size if forced_size >= 0 else _want
	for big in range(want, -1, -1):
		var spots: Array = [mid]
		if big != Size.SMALL:   # a wide foot seldom fits just where a small one does: look round it too
			for r in Tuning.WAYSIDE_RUIN_LOOK:
				for i in 8:
					spots.append(mid + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * i / 8.0))
		for spot in spots:
			if big != Size.SMALL and not s.ok(spot, 3.0, Tuning.WAYSIDE_OFF_ROUTE, PADS):
				continue
			for hand in [first, -first]:
				var got := _stand_at(s, spot, big, hand)
				if not got.is_empty():
					return got
	return {}


func _stand_at(s: Survey, mid: Vector3, big: int, hand: float) -> Dictionary:
	var key := Vector2i(big, int(hand))
	if not _climbs.has(key):
		_climbs[key] = tower(big, hand)
	var plan: Dictionary = _climbs[key]
	var round: Array = [mid]
	for p in plan.steps + plan.ends.values():
		# From the third step up a big one's hang over your head and need only the ground under them.
		var margin := 1.8 if big == Size.SMALL or round.size() < 3 else 1.2
		if not s.ok(p + mid, margin, Tuning.WAYSIDE_OFF_ROUTE, PADS):
			return {}
		round.append(p + mid)
	var ends := {}
	for i in plan.ends:
		ends[i] = plan.ends[i] + mid
	return {"mid": mid, "steps": plan.steps.map(func(p): return p + mid), "ends": ends, "size": big, "hand": hand, "points": round, "keep": round,
		"pull": 1.0 if big == Size.SMALL else Tuning.WAYSIDE_RUIN_PULL}


static func region_of(f: FieldArea) -> int:
	return 1 if f is GloamfenField else 2 if f is AetherworksField else 3 if f is SkyreachField else 0


## The size for a roll of 0..1: Tuning's shares by mode, more for each region past the first.
static func roll_size(roll: float, region: int, mode: int) -> int:
	var share: Vector2 = Tuning.WAYSIDE_RUIN_BIG[mode] + Tuning.WAYSIDE_RUIN_BIG_REGION * region
	return Size.TALL if roll < share.y else Size.MIDDLE if roll < share.x + share.y else Size.SMALL


## Where the steps of a tower at the origin stand: {steps, ends: the far end of each sliding step}.
static func tower(big: int, hand: float) -> Dictionary:
	if big == Size.SMALL:
		return {"steps": climb(hand), "ends": {}}
	var plan: Dictionary = Tuning.WAYSIDE_RUIN_SIZES[big]
	var kinds: String = plan.steps
	var spot := func(a: float, r: float) -> Vector3: return Vector3(cos(a) * hand, 0, sin(a)) * r
	var out: Array = []
	var ends := {}
	var a := deg_to_rad(8.0)
	for i in kinds.length():
		var half := LEDGE_HALF if kinds[i] == "L" else HALF
		var r: float = plan.round
		var p: Vector3 = spot.call(a, r)
		if i > 0:
			var from: Vector3 = ends.get(i - 1, out[i - 1])
			var halves := half + (LEDGE_HALF if kinds[i - 1] == "L" else HALF)
			while true:
				# The last keeps the same leap to the crown wherever it comes round: pads are square, so further out on the slant.
				r = plan.round
				while i == kinds.length() - 1 and pad_gap(spot.call(a, r), Vector3.ZERO, HALF + float(plan.crown)) < Tuning.WAYSIDE_RUIN_GAP:
					r += 0.05
				p = spot.call(a, r)
				if pad_gap(from, p, halves) >= plan.gaps[i]:
					break
				a += 0.02
		out.append(p)
		if kinds[i] == "m":
			while p.distance_to(spot.call(a, r)) < Tuning.WAYSIDE_RUIN_SLIDE:
				a += 0.02
			ends[i] = spot.call(a, r)
	return {"steps": out, "ends": ends}


## The steps round a tower at the origin: from beside it, across its near side (+z, the camera's) and up behind the far shoulder.
static func climb(hand: float) -> Array:
	var out: Array = []
	var a := deg_to_rad(8.0)
	for i in STEPS:
		# The last stands further out: the leap to the crown needs the run.
		var r := Tuning.WAYSIDE_RUIN_ROUND + (0.5 if i == STEPS - 1 else 0.0)
		var p := Vector3(cos(a) * hand, 0, sin(a)) * r
		while i > 0 and a < TAU:
			p = Vector3(cos(a) * hand, 0, sin(a)) * r
			if pad_gap(out[-1], p, HALF * 2.0) >= Tuning.WAYSIDE_RUIN_GAP:
				break
			a += 0.02
		out.append(p)
	return out


static func pad_gap(a: Vector3, b: Vector3, halves: float) -> float:
	return Vector2(maxf(absf(a.x - b.x) - halves, 0.0), maxf(absf(a.z - b.z) - halves, 0.0)).length()


func height() -> float:
	return Tuning.WAYSIDE_RUIN_RISE * ((_plan.steps as String).length() + 1)


## Every jump of the climb that breaks the kit's rules, a sliding step taken at either end (empty when it passes).
func reach_issues() -> Array[String]:
	var out: Array[String] = []
	var all: Array = steps + [crown]
	for i in all.size() - 1:
		var a: JumpPlatform = all[i]
		var b: JumpPlatform = all[i + 1]
		var rise := b._home.y - a._home.y
		for from in ([a._home, a.end_b] if a.moves() else [a._home]):
			for to in ([b._home, b.end_b] if b.moves() else [b._home]):
				var gap := pad_gap(from, to, (a.size.x + b.size.x) * 0.5)
				if gap > Tuning.JUMP_GAP_MAX or gap < 0.3 or rise > Tuning.JUMP_RISE_MAX or b.size.x < Tuning.JUMP_LAND_DEPTH:
					out.append("step %d to %d: gap %.2f, rise %.2f" % [i, i + 1, gap, rise])
	return out


func crown_half() -> float:
	return _plan.crown


func set_up(f: FieldArea) -> void:
	super(f)
	size = layout.get("size", 0)
	_plan = Tuning.WAYSIDE_RUIN_SIZES[size]
	var kinds: String = _plan.steps
	_ledge = kinds.find("L")
	course = JumpCourse.new()
	var up := Tuning.WAYSIDE_RUIN_RISE
	for i in kinds.length():
		var top := up * (i + 1)
		# The first two reach the ground; the higher ones hang, their feet above your head, so none grows back into you.
		var deep := top if i < 2 else top - 2.0
		var at: Vector3 = layout.steps[i] + Vector3(0, top, 0)
		if size != Size.SMALL:
			deep = minf(deep, HANG)   # another turn of steps goes by under these
		var p: JumpPlatform
		match kinds[i]:
			"c":
				p = JumpPlatform.make(JumpPlatform.Kind.CRUMBLE, at, Vector2.ONE * HALF * 2.0, maxf(deep - 0.5, 0.1))
				p.crumble_delay = Tuning.WAYSIDE_RUIN_HOLD
			"s":
				p = JumpPlatform.make(JumpPlatform.Kind.CRUMBLE, at, Vector2.ONE * HALF * 2.0, 0.5)
				p.crumble_delay = Tuning.WAYSIDE_RUIN_HOLD_SHORT
			"m":
				p = JumpPlatform.make_log(at, layout.ends[i] + Vector3(0, top, 0), Vector2.ONE * HALF * 2.0)
			"L":
				p = JumpPlatform.make(JumpPlatform.Kind.STATIC, at, Vector2.ONE * LEDGE_HALF * 2.0, 0.6)
		p.crumble_regrow = Tuning.WAYSIDE_RUIN_BACK
		p.dress = _dress_slide if kinds[i] == "m" else _dress_ledge if kinds[i] == "L" else _dress_step
		p.raised = size == Size.SMALL or i <= AHEAD
		steps.append(p)
		_was.append("idle")
		course.add(p)
	crown = JumpPlatform.make(JumpPlatform.Kind.STATIC, layout.mid + Vector3(0, height(), 0), Vector2.ONE * crown_half() * 2.0, 0.0)
	crown.dress = _dress_crown
	course.add(crown)
	for i in kinds.length():
		course.link(i, i + 1)
	add_child(course)
	_build_core()
	gem = Node3D.new()
	gem.position = Vector3(0, 0.95, 0)
	crown.add_child(gem)
	var prize := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.32
	s.height = 1.05
	s.radial_segments = 6
	s.rings = 1
	prize.mesh = s
	prize.material_override = EnvMaterials.flat(Color(1.0, 0.86, 0.45), GOLD, 1.8, 0.3)
	prize.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gem.add_child(prize)
	EventStage.light(gem, GOLD, 0.7, 4.0, 0.6)
	beacon(Vector3(0, 0.6, 0), gem, GOLD, 7.0)
	_beam = beacon(layout.steps[0] + Vector3(0, up, 0), self, BLUE, 5.0)
	if _plan.has("chest"):
		_place_chest(_plan.chest)


## The way from the middle to the back of the crown: away from the last leap (the small one's back is always its far side).
func _back() -> Vector3:
	if size == Size.SMALL:
		return Vector3(0, 0, -1)
	var out: Vector3 = layout.mid - layout.steps[-1]
	return out.normalized()


## The tall one's chest stands at the back of the crown, rides down with it and opens on the grass.
func _place_chest(table: String) -> void:
	chest = Chest.new()
	chest.loot_table = table
	var back := _back()
	chest.position = crown.position + back * (crown_half() - 0.6)
	chest.rotation.y = atan2(back.x, back.z)
	chest.enabled = false
	field.add_child(chest)
	chest.used.connect(func(p): field.chest_opened.emit(chest, p))
	field.chests.append(chest)


# --- Looks -------------------------------------------------------------------------------------------

func _stone() -> Material:
	var look := dress()
	if region_key() == "aetherworks":
		return EnvMaterials.tech_panel(look.stone, look.post, BLUE, 1.2, 0.05, 0.8, 0.4)
	if region_key() == "gloamfen":   # old grey stone in the fen, moss only in the joints
		return EnvMaterials.stone_wall(Color(0.33, 0.34, 0.29), Color(0.2, 0.26, 0.12), BLUE, 0.0, 0.0)
	return EnvMaterials.stone_wall(look.stone, look.rim, BLUE, 0.0, 0.0)


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _top_stone() -> Material:
	return EnvMaterials.flat((Color(0.33, 0.34, 0.29) if region_key() == "gloamfen" else dress().stone as Color).lightened(0.1))


func _glow_ring(p: JumpPlatform, r: float, y: float) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = r - 0.1
	ring.outer_radius = r
	ring.rings = 24
	ring.ring_segments = 4
	var m := p._part(ring, EnvMaterials.flat(BLUE, BLUE, 1.1))
	m.position.y = y
	m.scale.y = 0.4


## A step that slides: a slab with no shaft, afloat on a blue ring of the old builders' light.
func _dress_slide(p: JumpPlatform) -> void:
	p._part(_box(Vector3(p.size.x, 0.34, p.size.z)), _stone()).position.y = -0.17
	p._part(_box(Vector3(p.size.x * 0.94, 0.06, p.size.z * 0.94)), _top_stone()).position.y = -0.02
	_glow_ring(p, HALF * 0.6, 0.02)
	_glow_ring(p, HALF * 0.9, -0.48)
	EventStage.light(p, BLUE, 0.5, 3.0, -0.8)


## The resting ledge: a whole floor of the tower still standing out from it, ringed in blue (safe), on three corbels.
func _dress_ledge(p: JumpPlatform) -> void:
	p._part(_box(Vector3(p.size.x, 0.4, p.size.z)), _stone()).position.y = -0.2
	p._part(_box(Vector3(p.size.x * 0.95, 0.06, p.size.z * 0.95)), _top_stone()).position.y = -0.02
	var under := CylinderMesh.new()
	under.top_radius = LEDGE_HALF * 0.9
	under.bottom_radius = LEDGE_HALF * 0.35
	under.height = 0.9
	under.radial_segments = 9
	p._part(under, _stone()).position.y = -0.8
	_glow_ring(p, LEDGE_HALF * 0.75, 0.02)
	EventStage.light(p, BLUE, 0.7, 4.0, 1.0)


## One broken pillar: a capital that is the step, a shaft narrower than it, and for a hanging one a ragged foot.
func _dress_step(p: JumpPlatform) -> void:
	var look := dress()
	var deep := p.size.y + p.pillar
	var short := p.crumble_delay < Tuning.WAYSIDE_RUIN_HOLD
	if short:   # a worn eight-sided slab on a point of rock: it won't hold you long
		for part in [[0.34, 1.1, -0.17], [0.06, 1.03, -0.02]]:
			var worn := CylinderMesh.new()
			worn.height = part[0]
			worn.top_radius = HALF * part[1]
			worn.bottom_radius = HALF * (part[1] - 0.1)
			worn.radial_segments = 8
			var m := p._part(worn, _stone() if part[0] > 0.1 else EnvMaterials.flat((look.stone as Color).darkened(0.22)))
			m.position.y = part[2]
			m.rotation.y = PI / 8.0
	else:
		p._part(_box(Vector3(p.size.x, 0.34, p.size.z)), _stone()).position.y = -0.17
		p._part(_box(Vector3(p.size.x * 0.94, 0.06, p.size.z * 0.94)), _top_stone()).position.y = -0.02
	var shaft := CylinderMesh.new()
	shaft.top_radius = HALF * 0.74
	shaft.bottom_radius = HALF * (0.12 if short else 0.8 if p.position.y < 2.0 else 0.4)
	shaft.height = maxf(deep - 0.3, 0.2)
	shaft.radial_segments = 9
	p._part(shaft, _stone()).position.y = -0.3 - shaft.height * 0.5
	# Cracks running out from the middle (shown while it gives way).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 6:
		var a := TAU * i / 6.0 + 0.35 * (i % 2)
		var knee := Vector3(cos(a), 0, sin(a)) * HALF * 0.5
		var tip := knee + Vector3(cos(a + 0.5 - (i % 2)), 0, sin(a + 0.5 - (i % 2))) * HALF * 0.5
		var side := Vector3(-sin(a), 0, cos(a)) * 0.08
		for v in [side * 0.6, -side * 0.6, knee - side, side * 0.6, knee - side, knee + side, knee + side, knee - side, tip]:
			st.add_vertex(v)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.08, 0.08)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	p._cracks = p._part(st.commit(), dark)
	p._cracks.position.y = 0.03
	p._cracks.visible = false


func _dress_crown(p: JumpPlatform) -> void:
	var look := dress()
	var half := crown_half()
	var disc := CylinderMesh.new()
	disc.top_radius = half * 1.12
	disc.bottom_radius = half * 0.95
	disc.height = 0.4
	disc.radial_segments = 12
	p._part(disc, _stone()).position.y = -0.2
	var floor_disc := p._part(p._disc(half * 0.98), EnvMaterials.flat((Color(0.33, 0.34, 0.29) if region_key() == "gloamfen" else look.stone as Color).lightened(0.1)))
	floor_disc.position.y = 0.005
	# What is left of the parapet, on the far side: a broken crown against the sky, and out of the leap's way.
	for k in [[-1.25, 0.7], [-0.75, 1.3], [-0.25, 1.75], [0.3, 1.05], [0.85, 0.5]]:
		var a: float = atan2(_back().z, _back().x) + k[0] * 0.75
		var m := p._part(_box(Vector3(0.62, k[1], 0.3)), _stone())
		m.position = Vector3(cos(a) * half * 0.98, k[1] * 0.5 - 0.05, sin(a) * half * 0.98)
		m.rotation.y = -a + PI * 0.5


## The tower: courses of stone leaning together, each shifted a little off the last, window slits, and its fallen blocks round the foot.
func _build_core() -> void:
	_core = Node3D.new()
	var high := height() - 0.35
	var lean: Vector3 = Vector3(-layout.hand, 0, -0.5).normalized()   # away from the first step
	var tilt := LEAN if size == Size.SMALL else atan(FOOT_OFF / high)   # a tall one leaning as far would stand on its own steps
	_core.position = layout.mid - lean * tan(tilt) * high
	_core.basis = Basis(Vector3.UP.cross(lean).normalized(), tilt)
	add_child(_core)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(layout.mid)
	var courses := 6 if size == Size.SMALL else roundi(high / 0.75)
	var tall := high / cos(tilt) / courses
	var foot: float = _plan.core
	for i in courses:
		var k := float(i) / (courses - 1)
		var c := CylinderMesh.new()
		c.bottom_radius = lerpf(foot, foot * 0.76, k) + 0.05
		c.top_radius = c.bottom_radius - 0.08
		c.height = tall
		c.radial_segments = 10
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = _stone()
		m.position = Vector3(rng.randf_range(-0.1, 0.1), tall * (i + 0.5), rng.randf_range(-0.1, 0.1))
		m.rotation.y = rng.randf() * TAU
		_core.add_child(m)
		if i % 4 in [1, 3]:
			var slit := MeshInstance3D.new()
			slit.mesh = _box(Vector3(0.28, tall * 0.8, 0.12))
			slit.material_override = EnvMaterials.flat(Color(0.05, 0.06, 0.08))
			slit.position = Vector3(0.25 if i % 4 == 1 else -0.3, tall * (i + 0.5), c.bottom_radius - 0.02)
			_core.add_child(slit)
	_walls = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = foot * 0.95
	cyl.height = high - 0.2
	cs.shape = cyl
	cs.position.y = high * 0.5
	_walls.add_child(cs)
	_core.add_child(_walls)
	for i in 7:   # low enough to step over
		var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
		var b := MeshInstance3D.new()
		var big := rng.randf_range(0.28, 0.46)
		b.mesh = _box(Vector3(big * 1.5, big, big))
		b.material_override = _stone()
		b.position = layout.mid + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.9, 2.5) + Vector3(0, big * 0.35, 0)
		b.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		add_child(b)


# --- The climb ---------------------------------------------------------------------------------------

func tick(delta: float, bodies: Array) -> void:
	_t += delta
	if gem.visible:
		gem.rotation.y += delta * 1.6
		gem.position.y = 0.95 + sin(_t * 2.0) * 0.08
	for i in steps.size():
		var now := steps[i].state
		if now != _was[i]:
			if now == "cracking":
				_stepped(i)
			elif now == "broken" and not done:
				_drop(steps[i].position, HALF)
			_was[i] = now
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		var k := minf(_shake, 0.5)
		for m in _core.get_children():
			if m is MeshInstance3D:
				m.rotation.x = sin(_t * 47.0 + m.position.y) * 0.03 * k
				m.rotation.z = cos(_t * 41.0 + m.position.y) * 0.03 * k
	if size != Size.SMALL:
		_watch(delta, bodies)
	if done:
		return
	for b in bodies:
		var at := Wayside.where(b)
		if Wayside.flat(at, layout.mid) < crown_half() - 0.25 and at.y > height() - 0.3 and at.y < height() + 1.6:
			_take(at)
			return


## The bigger ones watch who climbs: the view while they are up, and on the tall one the fall back to the ledge.
func _watch(delta: float, bodies: Array) -> void:
	var up := false
	for b in bodies:
		var at := Wayside.where(b)
		var id: int = b.get_instance_id()
		var on := -1
		for i in steps.size():
			if on_pad(steps[i], b):
				on = i
		if on >= 0:
			var was: Dictionary = _climbers.get(id, {})
			_climbers[id] = {"on": on, "peak": at.y, "safe": was.get("safe", false) or on == _ledge, "fade": 0.0, "back": was.get("back", -INF)}
			up = true
			continue
		if not _climbers.has(id):
			continue
		var c: Dictionary = _climbers[id]
		if c.fade > 0.0:
			up = true
			c.fade -= delta
			if c.fade <= 0.0:
				_climbers[id] = {"on": _ledge, "peak": 0.0, "safe": true, "fade": 0.0, "back": _t}
				_back_to_ledge(b)
			continue
		c.peak = maxf(c.peak, at.y)
		if not done and c.safe and at.y < steps[_ledge].position.y - Tuning.WAYSIDE_RUIN_CATCH and _fell(c, at):
			c.fade = JumpCourse.FALL_FADE
			course._fade()
			up = true
		elif at.y < 0.6:
			_climbers.erase(id)
		else:
			up = true
	_unfold(delta)
	_down_t = 0.0 if up else _down_t + delta
	_view(up or (_viewing and _down_t < 0.6), bodies)


## The steps up to AHEAD on from the highest climber are out; with nobody on the tower the far ones go back in.
func _unfold(delta: float) -> void:
	_folded += delta
	if done:
		return
	var top := AHEAD
	for c in _climbers.values():
		top = maxi(top, c.on + AHEAD)
	for i in range(AHEAD + 1, steps.size()):
		if i <= top and not steps[i].raised and _folded > 1.0:   # not while they still sink
			steps[i].rise()
		elif _climbers.is_empty() and steps[i].raised and not steps[i].sinking:
			steps[i].sink(0.2)
			_folded = 0.0


## A fall, or the way down? Walking off the ledge (no jump) or leaping well clear of the tower is leaving; the rest is a missed jump.
func _fell(c: Dictionary, at: Vector3) -> bool:
	if Wayside.flat(at, layout.mid) > float(_plan.round) + Tuning.WAYSIDE_RUIN_CLEAR:
		return false
	if _t - c.back < Tuning.WAYSIDE_RUIN_GRACE:   # just put back, the stick still held
		return true
	return c.on > _ledge or c.peak > steps[c.on].position.y + 0.3


func _back_to_ledge(b: Node3D) -> void:
	if done:
		return
	falls += 1
	var to := course.to_global(steps[_ledge].position) if is_inside_tree() else steps[_ledge].position
	to.y += 0.1
	if b is PlayerController:
		(b as PlayerController).set_down(to)
	else:
		b.global_position = to


## The view of a climber at `at`, seen from `back` (flat, from the tower toward the camera): {center, wide, pitch} for CameraRig.frame_room.
## On the far side it tips down, over the tower; on the near side it lies lower and looks in under the next turn's steps.
func view_of(at: Vector3, back: Vector3) -> Dictionary:
	var out := Vector3(at.x - layout.mid.x, 0, at.z - layout.mid.z)
	var near := out.dot(back) / float(_plan.round)
	var over := rad_to_deg(atan2(maxf(height() - at.y, 0.0), float(_plan.round) - 1.9)) + 9.0
	var far := clampf(over, Tuning.WAYSIDE_RUIN_PITCH_FAR.x, Tuning.WAYSIDE_RUIN_PITCH_FAR.y)
	var pitch := lerpf(far, Tuning.WAYSIDE_RUIN_PITCH, smoothstep(-0.7, 0.7, near))
	return {"center": Vector3(layout.mid.x, at.y + 0.8, layout.mid.z), "wide": Tuning.WAYSIDE_RUIN_VIEW, "pitch": pitch}


func _view(on: bool, bodies: Array) -> void:
	if not is_inside_tree() or on == _viewing and not on:
		return
	_viewing = on
	if not on:
		get_tree().call_group("camera_rig", "clear_frame")
		return
	for b in bodies:
		if _climbers.has(b.get_instance_id()):
			var rig := get_tree().get_first_node_in_group("camera_rig") as Node3D
			var v := view_of(Wayside.where(b), Vector3.BACK.rotated(Vector3.UP, rig.rotation.y if rig else 0.0))
			get_tree().call_group("camera_rig", "frame_room", v.center, Vector2.ONE * float(v.wide), 1.0, v.pitch)
			return


func _exit_tree() -> void:
	if _viewing:
		_viewing = false
		get_tree().call_group("camera_rig", "clear_frame")


## The tower feels every step: it shudders, and sheds more stone the higher you are.
func _stepped(i: int) -> void:
	if not started:
		start()
		hide_beam()
	i = mini(i, STEPS)
	_shake = 0.5 + 0.12 * i
	if not is_inside_tree():
		return
	Sfx.play("roof_groan", layout.mid + Vector3(0, 2, 0), -10.0 + 2.0 * i, 1.25 - 0.08 * i)
	for k in i + 1:
		var a := _t * 3.0 + k * 2.4
		_drop(layout.mid + Vector3(cos(a) * CORE, height() * (0.5 + 0.1 * k), sin(a) * CORE), 0.35)


## Stone coming away at `from` and breaking on the grass (looks only).
func _drop(from: Vector3, big: float) -> void:
	if not is_inside_tree():
		return
	var chunk := MeshInstance3D.new()
	chunk.mesh = _box(Vector3(big, big * 0.7, big * 0.9))
	chunk.material_override = _stone()
	add_child(chunk)
	chunk.position = from
	var down := Vector3(from.x, 0.1, from.z) + (from - (layout.mid as Vector3)).limit_length(1.0) * Vector3(0.5, 0, 0.5)
	var secs := sqrt(maxf(from.y, 0.4) * 2.0 / 14.0)
	var tw := chunk.create_tween()
	tw.tween_property(chunk, "position", down, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(chunk, "rotation", Vector3(3, 1, 2) * secs * 2.0, secs)
	tw.tween_callback(func():
		EventStage.dust(self, down, big * 1.6)
		chunk.queue_free())


func _take(at: Vector3) -> void:
	started = true
	hide_beam()
	gem.visible = false
	finish(at)
	pay(_plan.pay, at + Vector3(0, 0.6, 0))
	chime(at + Vector3(0, 0.6, 0), 5)
	_shake = TREMBLE + RIDE
	if not is_inside_tree():
		if chest:
			chest.enabled = true
		return
	EventStage.payoff(self, crown.position, GOLD, 1)
	Sfx.play("roof_groan", crown.global_position, 0.0, 0.8)
	_walls.queue_free()
	for p in steps:   # no way back up
		p.sink(TREMBLE)
	# The crown rides down on the falling tower, and you on it.
	var low: Vector3 = layout.mid + Vector3(0, 0.4, 0)
	var deep := height() - 0.4
	var ride := RIDE * sqrt(height() / (Tuning.WAYSIDE_RUIN_RISE * (STEPS + 1)))   # a longer way down takes longer
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(TREMBLE)
	tw.tween_callback(func(): Sfx.play("rock_crash", low, -2.0, 0.8))
	tw.tween_property(crown, "position", low, ride).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_core, "position", _core.position - Vector3(0, deep, 0), ride).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if chest:
		tw.parallel().tween_property(chest, "position:y", low.y, ride).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for k in 6:
		tw.parallel().tween_callback(_drop.bind(layout.mid + Vector3(cos(k * 1.05), 0, sin(k * 1.05)) * 1.5 + Vector3(0, height() * (0.9 - 0.12 * k), 0), 0.6)).set_delay(ride * k / 6.0)
	tw.tween_callback(func():
		EventStage.thud(self, low, 3.2)
		Sfx.play("rock_crash", low, 0.0, 0.7)
		if chest:
			chest.enabled = true)
