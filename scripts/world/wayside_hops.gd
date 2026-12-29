class_name WaysideHops
extends Wayside
## The hop trail (step 568): pads rise out of the meadow one after another, a little higher each time, up to a ledge with a small
## chest that you see from the first. Two pads ahead are always up; the one behind you sinks as you land on the next, and none
## holds you for long. Fall off and you are on the grass: the trail goes under and the first pads come up again. Reach the ledge and
## the whole trail rises back for good, a stair down.

const HALF := 1.1
const LEDGE_HALF := 1.8
const AGAIN := 1.4          # s on the grass before the trail starts over

var course: JumpCourse
var pads: Array[JumpPlatform] = []
var ledge: JumpPlatform
var chest: Chest
## The furthest pad landed on (-1 none yet), and which have paid.
var reached := -1
var best := -1
var _stood := 0.0
var _off := 0.0
var _under := 0.0           # s until the first pads come up again after a fall
var _bow := 0.0             # s since the ledge was reached
var _bowed := 0


func fit(s: Survey, at: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var want := rng.randi_range(Tuning.WAYSIDE_HOPS.x, Tuning.WAYSIDE_HOPS.y)
	var sway := 1.0 if rng.randf() < 0.5 else -1.0
	var pts: Array = [Vector3(at.x, 0.0, at.z)]
	if not _pad_room(s, pts[0], 1.8):
		return {}
	var dir := heading
	while pts.size() < want:
		dir = dir.rotated(Vector3.UP, deg_to_rad(rng.randf_range(14.0, 34.0) * sway))
		if pts.size() % 2 == 0:
			sway = -sway
		var gap := rng.randf_range(Tuning.WAYSIDE_HOP_GAP.x, Tuning.WAYSIDE_HOP_GAP.y)
		var next: Vector3 = pts[-1] + dir * step_for(dir, HALF * 2.0, gap)
		if not _pad_room(s, next, 1.8) or not s.ok((pts[-1] as Vector3).lerp(next, 0.5), 1.2):
			break
		pts.append(next)
	# The ledge after the last pad that leaves room for it (a trail cut short is still a trail).
	while pts.size() >= Tuning.WAYSIDE_HOPS.x:
		var last: Vector3 = pts[-1]
		var on: Vector3 = last - pts[-2]
		on = on.normalized()
		var end := last + on * step_for(on, HALF + LEDGE_HALF, Tuning.WAYSIDE_HOP_GAP.x)
		if _pad_room(s, end, 2.6):
			return {"pads": pts, "ledge": end, "points": pts + [end], "keep": pts + [end]}
		pts.pop_back()
	return {}


func _pad_room(s: Survey, p: Vector3, margin: float) -> bool:
	return s.ok(p, margin, Tuning.WAYSIDE_OFF_ROUTE, PADS)


func _top(i: int) -> float:
	return Tuning.WAYSIDE_HOP_FIRST + Tuning.WAYSIDE_HOP_RISE * i


func set_up(f: FieldArea) -> void:
	super(f)
	course = JumpCourse.new()
	var at: Array = layout.pads
	var marks: Array[Transform3D] = []
	for i in at.size():
		var p := JumpPlatform.make(JumpPlatform.Kind.STATIC, at[i] + Vector3(0, _top(i), 0), Vector2.ONE * HALF * 2.0, _top(i) - 0.4)
		p.dress = _dress_pad
		p.raised = i < 2
		pads.append(p)
		course.add(p)
		marks.append(Transform3D(Basis.IDENTITY, at[i] + Vector3(0, 0.04, 0)))
	var high := _top(at.size())
	ledge = JumpPlatform.make(JumpPlatform.Kind.STATIC, layout.ledge + Vector3(0, high, 0), Vector2.ONE * LEDGE_HALF * 2.0, high - 0.4)
	ledge.dress = _dress_ledge
	course.add(ledge)
	for i in at.size():
		course.link(i, i + 1)
	add_child(course)
	_marks(marks)
	chest = Chest.new()
	chest.loot_table = "wayside"
	var on: Vector3 = (layout.ledge - at[-1]).normalized()
	chest.position = layout.ledge + on * 0.7 + Vector3(0, high, 0)
	chest.rotation.y = atan2(on.x, on.z)
	chest.enabled = false          # it opens to whoever climbs up, not from the grass below
	field.add_child(chest)
	chest.used.connect(func(p): field.chest_opened.emit(chest, p))
	field.chests.append(chest)
	_beam = beacon(at[0] + Vector3(0, _top(0), 0), self)
	beacon(layout.ledge + Vector3(0, high, 0), self, GOLD, 6.0)


## Rings of turned earth where the pads wait: the trail reads before it rises.
func _marks(at: Array[Transform3D]) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = HALF * 0.98
	ring.outer_radius = HALF * 1.2
	ring.rings = 24
	ring.ring_segments = 4
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ring
	many.instance_count = at.size()
	for i in at.size():
		many.set_instance_transform(i, at[i].scaled_local(Vector3(1, 0.35, 1)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = many
	m.material_override = EnvMaterials.flat(Color(0.5, 0.78, 0.92), BLUE, 0.5)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _drum(p: JumpPlatform, r: float, look: Dictionary) -> void:
	var deep := p.size.y + p.pillar
	var stem := CylinderMesh.new()
	stem.top_radius = r * 0.8
	stem.bottom_radius = r * 0.62
	stem.height = deep - 0.1
	stem.radial_segments = 10
	p._part(stem, EnvMaterials.flat((look.stone as Color).darkened(0.3))).position.y = -deep * 0.5 - 0.05   # its top under the cap, not in it
	var cap := CylinderMesh.new()
	cap.top_radius = r * 1.1
	cap.bottom_radius = r * 0.96
	cap.height = 0.3
	cap.radial_segments = 14
	p._part(cap, EnvMaterials.flat(look.stone)).position.y = -0.15
	var rim := TorusMesh.new()
	rim.inner_radius = r * 0.94
	rim.outer_radius = r * 1.13
	rim.rings = 28
	rim.ring_segments = 5
	p._part(rim, EnvMaterials.flat(look.rim)).scale.y = 0.4


func _dress_pad(p: JumpPlatform) -> void:
	var look := dress()
	if region_key() == "gloamfen":   # the fen grows its own: lily pads on stalks
		p._build_pad(p.size.y + p.pillar)
	else:
		_drum(p, HALF, look)
	var mark := TorusMesh.new()
	mark.inner_radius = HALF * 0.42
	mark.outer_radius = HALF * 0.54
	mark.rings = 20
	mark.ring_segments = 4
	p._part(mark, EnvMaterials.flat(BLUE, BLUE, 0.9)).scale.y = 0.25


func _dress_ledge(p: JumpPlatform) -> void:
	_drum(p, LEDGE_HALF, dress())
	var mark := TorusMesh.new()
	mark.inner_radius = LEDGE_HALF * 0.72
	mark.outer_radius = LEDGE_HALF * 0.78
	mark.rings = 28
	mark.ring_segments = 4
	p._part(mark, EnvMaterials.flat(GOLD, GOLD, 0.7)).scale.y = 0.25


func tick(delta: float, bodies: Array) -> void:
	if done:
		_rise_back(delta)
		return
	if _under > 0.0:
		_under -= delta
		if _under <= 0.0:
			pads[0].rise()
			pads[1].rise()
		return
	var on := -1
	var who: Node3D = null
	var near := false
	for b in bodies:
		var at := Wayside.where(b)
		if on_pad(ledge, b) or on_chest(b):
			_arrive(at)
			return
		for i in range(pads.size() - 1, on, -1):
			if on_pad(pads[i], b):
				on = i
				who = b
				break
		near = near or at.y > 0.5 and Wayside.flat(at, pads[maxi(reached, 0)].position) < 8.0   # still in the air
	if on >= 0:
		_off = 0.0
		if on != reached:
			_land(on, Wayside.where(who))
		_stood += delta
		if _stood >= Tuning.WAYSIDE_HOP_STAND:
			pads[on].sink(Tuning.WAYSIDE_HOP_WARN)
	elif reached >= 0 and not near:
		_off += delta
		if _off >= AGAIN:
			_start_over()


## Landing on the chest itself counts: it is on the ledge.
func on_chest(b: Node3D) -> bool:
	return Wayside.flat(Wayside.where(b), chest.position) < 0.9 and Wayside.where(b).y > chest.position.y \
		and (not b is CharacterBody3D or (b as CharacterBody3D).is_on_floor())


func _land(i: int, at: Vector3) -> void:
	var was := reached
	reached = i
	_stood = 0.0
	if not started:
		start()
		hide_beam()
	for k in pads.size():
		if k < i and pads[k].raised:
			pads[k].sink(0.25)
		elif k > i and k <= i + 2:
			pads[k].rise()
	if i > was and i > best:
		best = i
		pay(Tuning.WAYSIDE_HOP_PAY, at + Vector3(0, 0.6, 0))
		chime(at, i + 1, BLUE)


## Back under, all of them; the first two come up again once they are down.
func _start_over() -> void:
	reached = -1
	_off = 0.0
	_stood = 0.0
	_under = 1.6
	for p in pads:
		p.sink(0.2)


func _arrive(at: Vector3) -> void:
	started = true
	hide_beam()
	chest.enabled = true
	finish(at)
	pay(Tuning.WAYSIDE_ALL_BONUS, at + Vector3(0, 0.6, 0))
	EventStage.payoff(self, ledge.position, GOLD, 0)
	_bow = 0.0


## The way down: the pads come back up one by one from the ledge, a falling run of notes, and stay.
func _rise_back(delta: float) -> void:
	if _bowed >= pads.size():
		return
	_bow += delta
	if _bow < 0.9 + _bowed * 0.16:   # the last to sink are down by now
		return
	var i := pads.size() - 1 - _bowed
	_bowed += 1
	pads[i].rise()
	if is_inside_tree():
		Sfx.play("moon_chime", pads[i].global_position, -7.0, 1.5 - 0.08 * _bowed)
