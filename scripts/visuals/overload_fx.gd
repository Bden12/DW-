class_name OverloadFx
extends ComboFx
## Step 569: Overload's moment. Everything near it is dragged inward for a beat (streaks, grit, a closing ring), then
## it blows outward: a dome, two rings, and hot sparks that bounce and skip across the floor. A robot sheds its plates.
## One it killed is squeezed small and blown to pieces.

const BLAST_AT := 0.15
const CORE := Color(1.0, 0.98, 0.85)
const EDGE := Color(1.0, 0.54, 0.1)
const SPARKS := [Color(1.0, 0.98, 0.82), Color(1.0, 0.82, 0.3), Color(1.0, 0.55, 0.12)]
const METAL := [Color(0.62, 0.64, 0.68), Color(0.42, 0.44, 0.49), Color(0.72, 0.6, 0.35)]

var _plates: FxDebris


func _start() -> void:
	life = 2.7
	_hold_dead()
	_plates = _more_debris(FxMarks.box(), FxMarks.lit_material(0.3, 0.75, 0.06), FxMarks.box(), FxMarks.lit_material(0.3))
	# Inward: streaks rush the body, grit lifts toward it, a ring closes, its own glow draws tight.
	for i in 18:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 18.0
		var far := Vector3(cos(a), 0, sin(a)) * randf_range(2.6, 4.2) + Vector3(_mid.x, randf_range(0.05, _mid.y * 2.0), _mid.z)
		var near := _mid + (far - _mid) * 0.16
		var s := FxKit.part(self, FxKit.ribbon([far, far.lerp(near, 0.5), near], randf_range(0.09, 0.17), 1.0), FxKit.RIBBON, CORE, EDGE)
		_streak(s, BLAST_AT * randf_range(0.65, 0.95), 0.0, 0.07)
	for i in 22:
		var a := randf() * TAU
		var far := Vector3(cos(a), 0, sin(a)) * randf_range(1.8, 3.8) + Vector3(_mid.x, randf_range(0.05, 0.5), _mid.z)
		var size := randf_range(0.04, 0.09)
		var bit := debris.chunk(far, (_mid - far) / BLAST_AT, Vector3(size, size, size), SPARKS[randi() % 3], -5.0, BLAST_AT * 0.8, BLAST_AT * 0.2)
		if bit:
			bit.gravity = 0.0
			bit.streak = 0.1
			bit.spin = 0.0
	var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, CORE, EDGE, Vector3(_mid.x, 0.09, _mid.z))
	var shell := FxKit.part(self, FxKit.shell(), FxKit.SOLID, CORE, EDGE, _mid)
	var body := _half * 1.1
	var refs := [weakref(ring), weakref(shell)]
	move(func(age: float) -> bool:
		var u := clampf(age / BLAST_AT, 0.0, 1.0)
		var r = refs[0].get_ref()
		if r != null:
			r.scale = Vector3.ONE * lerpf(3.8, 0.35, u * u)
		var s = refs[1].get_ref()
		if s != null:
			s.scale = body * lerpf(2.1, 0.75, u * u)
			s.set_instance_shader_parameter(&"alpha", 0.04 + 0.2 * u)
		if u >= 1.0:
			for ref in refs:
				if ref.get_ref() != null:
					ref.get_ref().queue_free()
		return u < 1.0)
	var model := _model_of(_info)
	if _dead and model != null and _info.get("breaks", false):
		var tw := create_tween()
		tw.tween_property(model, "scale", model.scale * 0.72, BLAST_AT).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	at_time(BLAST_AT, _blast)


func _blast() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	var here := to_global(feet)
	var radius := float(Tuning.REACTIONS[&"overload"].radius)
	ImpactFeel.strike(get_parent(), here, {"pause": 0.14 if _dead else 0.12, "trauma": 0.58, "light": Color(1.0, 0.72, 0.3),
		"energy": 4.0, "reach": 9.0})
	ImpactFeel.mark(get_parent(), here, minf(radius * 0.75, 2.6), FxMarks.mark(&"spokes"), Color(0.09, 0.045, 0.01, 0.9))
	var flash := FxKit.part(self, FxKit.puff(), FxKit.PUFF, Color(1, 1, 1), EDGE, _mid)
	flash.scale = Vector3.ONE * minf(_half.y * 2.0 + 2.2, 3.4)   # a boss's flash must not swallow its tells
	flash.set_instance_shader_parameter(&"alpha", 0.75)
	FxKit.life(flash, 0.03, 0.01, 0.13, 0.3)
	var dome := FxKit.part(self, FxKit.shell(), FxKit.SOLID, CORE, EDGE, _mid)
	dome.scale = Vector3.ONE * radius * 0.62
	dome.set_instance_shader_parameter(&"alpha", 0.16)   # see-through: never hide an enemy
	FxKit.life(dome, 0.13, 0.0, 0.16, 0.18, Vector3.ZERO, 0.0, false, false)
	for pair: Array in [[_radius, 0.13], [radius * 0.55, 0.08]]:   # two rings: the blast's edge and the burst's reach
		var ring := FxKit.part(self, ComboFx.band(), FxKit.RIBBON, CORE, EDGE, Vector3(0, 0.08, 0))
		ring.scale = Vector3.ONE * float(pair[0])
		FxKit.life(ring, pair[1], 0.04, 0.34, 0.2, Vector3.ZERO, 0.0, false, false)
	_sparks(_mid, 46, 4.0, 11.0)
	_shed_plates(_target.get_ref() if _target else null, _info, _mid)
	for hit in _hits:
		var at: Vector3 = hit.at + Vector3(0, 0.8, 0)
		var dist := _mid.distance_to(at)
		var side := (at - _mid).cross(Vector3.UP).normalized() * dist * 0.18
		var arc := FxKit.part(self, FxKit.ribbon(FxKit.bolt_points(_mid, at, maxi(int(dist * 1.5), 4), 0.24) if hit.splash
			else FxKit.arc_points(_mid, at, 0.5, side, 10), 0.24 if hit.splash else 0.14, 0.4), FxKit.RIBBON, CORE, EDGE)
		_streak(arc, 0.05, 0.05, 0.18)
		at_time(BLAST_AT + dist / 34.0, _shower.bind(hit))
	if _dead:
		_blow_apart(_info, Vector3.ZERO)


## Hot sparks: they fly, hit the floor and skip, and skip again.
func _sparks(at: Vector3, count: int, slow: float, fast: float) -> void:
	for i in count:
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var bit := debris.chunk(at + out * 0.3, out * randf_range(slow, fast) * 0.75 + Vector3(0, randf_range(1.0, 7.0), 0),
			Vector3(0.045, 0.045, 0.07), SPARKS[randi() % 3], 0.0, randf_range(0.6, 1.5), 0.35)
		if bit:
			bit.streak = 0.42
			bit.bounce = 0.68
			bit.spin = 0.0


## A robot that lost plates to this throws them.
func _shed_plates(who: Variant, info: Dictionary, at: Vector3) -> void:
	if who == null or not is_instance_valid(who):
		return
	var lost: int = int(info.get("plates", 0)) - RobotRules.plates_left(who as Combatant)
	for i in lost * 5:
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var s := randf_range(0.2, 0.42)
		var bit := _plates.chunk(at + out * 0.4, out * randf_range(2.5, 5.5) + Vector3(0, randf_range(3.5, 7.0), 0),
			Vector3(s, 0.06, s * randf_range(0.55, 1.0)), METAL[randi() % 3], 0.0, randf_range(1.6, 2.1), 0.4)
		if bit:
			bit.flat = true
			bit.bounce = 0.36


func _shower(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	_sparks(at + Vector3(0, 0.8, 0), 9, 2.0, 5.0)
	var pop := FxKit.part(self, FxKit.puff(), FxKit.PUFF, CORE, EDGE, at + Vector3(0, 0.8, 0))
	pop.scale = Vector3.ONE * 1.5
	FxKit.life(pop, 0.03, 0.02, 0.12, 0.3)
	_shed_plates(hit.victim.get_ref(), hit.info, at + Vector3(0, 0.8, 0))
	if hit.dead:
		_blow_apart(hit.info, at)


func _blow_apart(info: Dictionary, feet: Vector3) -> void:
	var hard := func(at: Vector3, core: Vector3, size: Vector3, _group: int) -> Vector3:
		return ComboFx._burst_push(at, core, size) * 1.45
	if not _break_apart(info, feet, {"inner": inner_of(Color(1.0, 0.72, 0.28), Color(1.0, 0.5, 0.05)), "push": hard}):
		return
	_sparks(feet + Vector3(0, 0.9, 0), 24, 5.0, 12.0)
