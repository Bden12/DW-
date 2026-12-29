class_name RuptureFx
extends ComboFx
## Step 599: Rupture's moment, the one that opens: the body clenches for a breath, everything drawn tight, then one deep
## blow and a crown of blades unfolds from it, low and wide like a flower, out to where the bleeding reaches. A single
## beat where Arc Bleed counts four. Rose, not red: red means danger. One it killed is thrown open along the petals.

const OPEN_AT := 0.15
const PETALS := 9
const CORE := Color(1.0, 0.92, 0.94)
const ROSE := Color(0.95, 0.38, 0.6)
const DROPS := [Color(0.92, 0.36, 0.58), Color(0.62, 0.14, 0.38), Color(1.0, 0.74, 0.84)]


func _start() -> void:
	life = 2.5
	_hold_dead()
	# The breath: short lines pulled in to the wound from all round, and the skin drawn tight.
	for i in 10:
		var dir := Vector3(randf() - 0.5, randf() - 0.35, randf() - 0.5).normalized()
		var far := _mid + dir * (_half.length() + randf_range(0.7, 1.2))
		var line := FxKit.part(self, FxKit.ribbon([far, far.lerp(_mid, 0.4), _mid + dir * _half.length() * 0.35], 0.09, 1.0), FxKit.RIBBON, CORE, ROSE)
		_streak(line, OPEN_AT * 0.8, 0.0, 0.05)
	if _model_of(_info) != null:
		var mat := _skin_material(Color(0.55, 0.1, 0.3, 0.35), CORE, ROSE, _mid, 0.5)
		var far_front := _half.length() * 2.4
		var skins := _skin(_info, mat)
		move(func(age: float) -> bool:
			mat.set_shader_parameter(&"front", far_front * clampf(age / OPEN_AT, 0.0, 1.0))
			return age < OPEN_AT)
		at_time(OPEN_AT, _shed.bind(skins))
	at_time(OPEN_AT, _open)


func _open() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	var reach := float(Tuning.REACTIONS[&"rupture"].radius)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.11, "trauma": 0.46, "light": Color(1.0, 0.55, 0.72),
		"energy": 3.2, "reach": 7.0})
	ImpactFeel.mark(get_parent(), to_global(feet), maxf(_half.x * 1.7, 1.6), FxMarks.mark(&"spokes"), Color(0.28, 0.03, 0.15, 0.82))
	# The petals: long blades up and over, their tips coming down on the reach.
	var turned := randf() * TAU
	for i in PETALS:
		var a := turned + TAU * i / PETALS
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var from := _mid + out * minf(_half.x, 0.5) * 0.5
		var tip := feet + out * reach + Vector3(0, 0.12, 0)
		_petal(from, tip, side)
		at_time(OPEN_AT + 0.1, _tip.bind(tip, out))
	_spray(_mid, 26)
	# The burst's own reach, thin, a little further than the petals.
	_reach_line(_radius, CORE, ROSE, 0.16, 0.22)
	for hit in _hits:
		at_time(OPEN_AT + 0.06 + Vector2(hit.at.x, hit.at.z).length() / 40.0, _gash.bind(hit))
	if _dead:
		_throw_open(_info, Vector3.ZERO, turned)


## One blade: a flat leaf, broad near the wound and drawn out to a hard point, a bright spine down its middle. It
## shoots out in 0.09 s, stands a moment, and thins away.
func _petal(from: Vector3, tip: Vector3, side: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for i in 13:
		var u := i / 12.0
		var at := from.lerp(tip, u) + Vector3(0, sin(PI * pow(u, 0.75)) * 0.4, 0)
		var wide := 0.36 * pow(1.0 - u, 0.8) * minf(u / 0.16, 1.0) + 0.004
		rows.append([at - side * wide, at + Vector3(0, wide * 0.35, 0), at + side * wide, u])
	for i in 12:
		var p: Array = rows[i]
		var q: Array = rows[i + 1]
		for half in 2:   # the two sides of the leaf, folded at the spine
			for v: Array in [[p, half, 0.0], [p, half + 1, 1.0], [q, half + 1, 1.0], [p, half, 0.0], [q, half + 1, 1.0], [q, half, 0.0]]:
				st.set_uv(Vector2(v[0][3], (v[2] if half == 0 else 1.0 - v[2]) * 0.5))
				st.add_vertex(v[0][v[1]])
	_streak(FxKit.part(self, st.commit(), FxKit.RIBBON, CORE, ROSE), 0.09, 0.1, 0.28)


## A petal's tip bites the ground.
func _tip(at: Vector3, out: Vector3) -> void:
	for i in 2:
		var s := randf_range(0.05, 0.09)
		debris.chunk(at, out * randf_range(0.5, 2.0) + Vector3(randf_range(-0.6, 0.6), randf_range(1.5, 3.0), randf_range(-0.6, 0.6)),
			Vector3(s, s, s), DROPS[randi() % 3], 0.0, randf_range(0.3, 0.6), 0.3)


func _spray(at: Vector3, count: int) -> void:
	for i in count:
		var a := randf() * TAU
		var s := randf_range(0.05, 0.11)
		var bit := debris.chunk(at, Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 8.5) + Vector3(0, randf_range(1.0, 4.5), 0),
			Vector3(s, s, s), DROPS[randi() % 3], 0.0, randf_range(0.4, 0.9), 0.35)
		if bit:
			bit.streak = 0.26
			bit.spin = 0.0


## An enemy the petals reach: one upright gash, and drops (those the reaction itself reached now Bleed).
func _gash(hit: Dictionary) -> void:
	var axes := _view_axes()
	var at: Vector3 = hit.at + Vector3(0, 0.75, 0) + _to_eye() * 0.8
	var dir := (Vector3.UP + (axes[0] as Vector3) * 0.25).normalized()
	var long := 0.9 if hit.splash else 0.55
	var cut := FxKit.part(self, FxKit.ribbon(FxKit.arc_points(at + dir * long, at - dir * long, 0.0, (axes[0] as Vector3) * 0.18, 12), 0.36, 1.0),
		FxKit.RIBBON, CORE, ROSE)
	_streak(cut, 0.05, 0.06, 0.24)
	_spray(at, 7 if hit.splash else 3)
	if hit.dead:
		_throw_open(hit.info, hit.at, randf() * TAU)


## A kill opens with it: its pieces ride the petals out, low and fast.
func _throw_open(info: Dictionary, feet: Vector3, turned: float) -> void:
	var ride := func(at: Vector3, core: Vector3, size: Vector3, _group: int) -> Vector3:
		var a := atan2(at.z - core.z, at.x - core.x)
		a = turned + roundf((a - turned) / (TAU / PETALS)) * TAU / PETALS
		var light := clampf(0.6 / maxf(size.length(), 0.2), 0.5, 1.2)
		return Vector3(cos(a), 0, sin(a)) * randf_range(5.0, 7.5) * light + Vector3(0, randf_range(2.0, 3.4), 0)
	_break_apart(info, feet, {"push": ride, "melt": 0.9, "inner": inner_of(Color(0.85, 0.42, 0.58), Color(0.7, 0.16, 0.38))})
