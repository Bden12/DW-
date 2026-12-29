class_name WaysideRuin
extends Wayside
## The leaning ruin (step 568): a broken tower with a star-gold crystal on its crown. Four broken pillars climb round it, from the
## side you see first; each cracks as you land, holds a moment, and falls. Nothing but grass is under you, so a fall costs the climb
## and no more: the pillars stand up again a few seconds later. Take the crystal and the tower gives way under you, and you ride the
## crown down.

const STEPS := 4
const HALF := 1.05
const CROWN_HALF := 1.4
const LEAN := 0.22             # radians
const CORE := 1.35             # the tower's radius at the foot
const RIDE := 1.5              # s the crown takes to come down
const TREMBLE := 0.9

var course: JumpCourse
var steps: Array[JumpPlatform] = []
var crown: JumpPlatform
var gem: Node3D
var _core: Node3D
var _walls: StaticBody3D
var _was: Array[String] = []
var _shake := 0.0
var _t := 0.0


static var _climbs := {}         # climb() by hand: placement asks hundreds of times


## A tower has no heading: three places round the spot are looks enough.
func turns() -> Array:
	return [0.0, 180.0, 80.0]


## Everything is measured from the tower's middle; the climb starts on the right or on the left (`hand`).
func fit(s: Survey, at: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var mid := Vector3(at.x, 0.0, at.z) + heading * 1.5
	if not s.ok(mid, 3.0, Tuning.WAYSIDE_OFF_ROUTE, PADS):
		return {}
	var first := 1.0 if rng.randf() < 0.5 else -1.0
	for hand in [first, -first]:
		if not _climbs.has(hand):
			_climbs[hand] = climb(hand)
		var pts: Array = _climbs[hand].duplicate()
		var room := true
		for i in pts.size():
			pts[i] += mid
			room = room and s.ok(pts[i], 1.8, Tuning.WAYSIDE_OFF_ROUTE, PADS)
		if room:
			var round: Array = [mid]
			round.append_array(pts)
			return {"mid": mid, "steps": pts, "hand": hand, "points": round, "keep": round}
	return {}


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
	return Tuning.WAYSIDE_RUIN_RISE * (STEPS + 1)


func set_up(f: FieldArea) -> void:
	super(f)
	course = JumpCourse.new()
	var up := Tuning.WAYSIDE_RUIN_RISE
	for i in STEPS:
		var top := up * (i + 1)
		# The first two reach the ground; the higher ones hang, their feet above your head, so none grows back into you.
		var deep := top if i < 2 else top - 2.0
		var p := JumpPlatform.make(JumpPlatform.Kind.CRUMBLE, layout.steps[i] + Vector3(0, top, 0), Vector2.ONE * HALF * 2.0, maxf(deep - 0.5, 0.1))
		p.crumble_delay = Tuning.WAYSIDE_RUIN_HOLD
		p.crumble_regrow = Tuning.WAYSIDE_RUIN_BACK
		p.dress = _dress_step
		steps.append(p)
		_was.append("idle")
		course.add(p)
	crown = JumpPlatform.make(JumpPlatform.Kind.STATIC, layout.mid + Vector3(0, height(), 0), Vector2.ONE * CROWN_HALF * 2.0, 0.0)
	crown.dress = _dress_crown
	course.add(crown)
	for i in STEPS:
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


## One broken pillar: a capital that is the step, a shaft narrower than it, and for a hanging one a ragged foot.
func _dress_step(p: JumpPlatform) -> void:
	var look := dress()
	var deep := p.size.y + p.pillar
	p._part(_box(Vector3(p.size.x, 0.34, p.size.z)), _stone()).position.y = -0.17
	p._part(_box(Vector3(p.size.x * 0.94, 0.06, p.size.z * 0.94)), EnvMaterials.flat((Color(0.33, 0.34, 0.29) if region_key() == "gloamfen" else look.stone as Color).lightened(0.1))).position.y = -0.02
	var shaft := CylinderMesh.new()
	shaft.top_radius = HALF * 0.74
	shaft.bottom_radius = HALF * (0.8 if p.position.y < 2.0 else 0.4)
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
	var disc := CylinderMesh.new()
	disc.top_radius = CROWN_HALF * 1.12
	disc.bottom_radius = CROWN_HALF * 0.95
	disc.height = 0.4
	disc.radial_segments = 12
	p._part(disc, _stone()).position.y = -0.2
	var floor_disc := p._part(p._disc(CROWN_HALF * 0.98), EnvMaterials.flat((Color(0.33, 0.34, 0.29) if region_key() == "gloamfen" else look.stone as Color).lightened(0.1)))
	floor_disc.position.y = 0.005
	# What is left of the parapet, on the far side: a broken crown against the sky, and out of the leap's way.
	for k in [[-1.25, 0.7], [-0.75, 1.3], [-0.25, 1.75], [0.3, 1.05], [0.85, 0.5]]:
		var a: float = -PI * 0.5 + k[0] * 0.75
		var m := p._part(_box(Vector3(0.62, k[1], 0.3)), _stone())
		m.position = Vector3(cos(a) * CROWN_HALF * 0.98, k[1] * 0.5 - 0.05, sin(a) * CROWN_HALF * 0.98)
		m.rotation.y = -a + PI * 0.5


## The tower: courses of stone leaning together, each shifted a little off the last, window slits, and its fallen blocks round the foot.
func _build_core() -> void:
	_core = Node3D.new()
	var high := height() - 0.35
	var lean: Vector3 = Vector3(-layout.hand, 0, -0.5).normalized()   # away from the first step
	_core.position = layout.mid - lean * tan(LEAN) * high
	_core.basis = Basis(Vector3.UP.cross(lean).normalized(), LEAN)
	add_child(_core)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(layout.mid)
	var courses := 6
	var tall := high / cos(LEAN) / courses
	for i in courses:
		var k := float(i) / (courses - 1)
		var c := CylinderMesh.new()
		c.bottom_radius = lerpf(CORE, CORE * 0.76, k) + 0.05
		c.top_radius = c.bottom_radius - 0.08
		c.height = tall
		c.radial_segments = 10
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = _stone()
		m.position = Vector3(rng.randf_range(-0.1, 0.1), tall * (i + 0.5), rng.randf_range(-0.1, 0.1))
		m.rotation.y = rng.randf() * TAU
		_core.add_child(m)
		if i in [1, 3]:
			var slit := MeshInstance3D.new()
			slit.mesh = _box(Vector3(0.28, tall * 0.8, 0.12))
			slit.material_override = EnvMaterials.flat(Color(0.05, 0.06, 0.08))
			slit.position = Vector3(0.25 if i == 1 else -0.3, tall * (i + 0.5), c.bottom_radius - 0.02)
			_core.add_child(slit)
	_walls = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = CORE * 0.95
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
	if done:
		return
	for b in bodies:
		var at := Wayside.where(b)
		if Wayside.flat(at, layout.mid) < 1.15 and at.y > height() - 0.3 and at.y < height() + 1.6:
			_take(at)
			return


## The tower feels every step: it shudders, and sheds more stone the higher you are.
func _stepped(i: int) -> void:
	if not started:
		start()
		hide_beam()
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
	pay(Tuning.WAYSIDE_RUIN_PAY, at + Vector3(0, 0.6, 0))
	chime(at + Vector3(0, 0.6, 0), 5)
	_shake = TREMBLE + RIDE
	if not is_inside_tree():
		return
	EventStage.payoff(self, crown.position, GOLD, 1)
	Sfx.play("roof_groan", crown.global_position, 0.0, 0.8)
	_walls.queue_free()
	for p in steps:   # no way back up
		p.sink(TREMBLE)
	# The crown rides down on the falling tower, and you on it.
	var low: Vector3 = layout.mid + Vector3(0, 0.4, 0)
	var deep := height() - 0.4
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(TREMBLE)
	tw.tween_callback(func(): Sfx.play("rock_crash", low, -2.0, 0.8))
	tw.tween_property(crown, "position", low, RIDE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_core, "position", _core.position - Vector3(0, deep, 0), RIDE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for k in 6:
		tw.parallel().tween_callback(_drop.bind(layout.mid + Vector3(cos(k * 1.05), 0, sin(k * 1.05)) * 1.5 + Vector3(0, height() * (0.9 - 0.12 * k), 0), 0.6)).set_delay(RIDE * k / 6.0)
	tw.tween_callback(func():
		EventStage.thud(self, low, 3.2)
		Sfx.play("rock_crash", low, 0.0, 0.7))
