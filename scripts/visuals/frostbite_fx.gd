class_name FrostbiteFx
extends ComboFx
## Step 600: Frostbite's moment, the one that grips. Frost runs IN along the ground to the feet and creeps up the legs,
## creaking, then a ring of ice teeth snaps shut on them and holds as long as the Bind does. Shatter's ice bursts outward;
## this closes inward and stays. One it killed is held by the ankles: the top of it breaks off and falls, the feet stand.
## A boss is not Bound, so the teeth break on it at once.

const SNAP_AT := 0.3
const LIFE_AFTER := 0.75        # the ice letting go, after the hold
const PALE := Color(0.88, 0.89, 1.0)
const LILAC := Color(0.66, 0.66, 0.98)
const DEEP := Color(0.36, 0.34, 0.74)
const BLOOD := Color(0.86, 0.42, 0.72)   # the Bleed frozen into it: rose, not red

var _ice: FxDebris
var _hold_for := 1.5
var _wide := 0.7


func _start() -> void:
	_hold_for = 0.12 if _big else (0.7 if _dead else float(Tuning.REACTIONS[&"frostbite"].secs))
	life = SNAP_AT + _hold_for + LIFE_AFTER + 0.5
	_ice = _more_debris(FxKit.ice_chunk(), ShatterFx.chunk_material(), FxKit.spike(), ShatterFx.spike_material())
	_hold_dead()
	_wide = maxf(_half.x, _half.z) * 0.8 + 0.15
	var feet := Vector3(_mid.x, 0.07, _mid.z)
	# Crooked lines of frost feeling their way in from the enemy's surroundings.
	for i in 9:
		var a := TAU * i / 9.0 + randf_range(-0.22, 0.22)
		var out := Vector3(cos(a), 0, sin(a))
		var pts := FxKit.bolt_points(feet + out * (_wide + randf_range(1.0, 1.7)), feet + out * _wide * 0.6, 7, 0.2)
		for p in pts.size():
			pts[p].y = 0.07
		var vein := FxKit.part(self, FxKit.ribbon(pts, randf_range(0.12, 0.2), 0.5), FxKit.RIBBON, PALE, LILAC)
		_streak(vein, SNAP_AT * randf_range(0.7, 0.95), 0.25, 0.5)
	# ...and up the legs, stopping at the waist.
	if _model_of(_info) != null:
		var frost := _skin_material(Color(0.8, 0.82, 1.0, 0.6), PALE, LILAC, Vector3(_mid.x, 0.0, _mid.z), 0.26)
		frost.set_shader_parameter(&"creep", 1.0)
		frost.set_shader_parameter(&"front", 0.0)
		var skins := _skin(_info, frost)
		var far := Vector2(_half.y * 1.05, _wide).length()
		var ends := SNAP_AT + _hold_for
		move(func(age: float) -> bool:
			var u := clampf(age / SNAP_AT, 0.0, 1.0)
			frost.set_shader_parameter(&"front", far * (0.25 * u + 0.75 * u * u))
			frost.set_shader_parameter(&"fade", clampf((ends + 0.35 - age) / 0.35, 0.0, 1.0))
			if age >= ends + 0.35:
				_shed(skins)
			return age < ends + 0.35)
	at_time(SNAP_AT, _snap)


## Shut: two rows of teeth, leaning in over the feet, all at once.
func _snap() -> void:
	var feet := Vector3(_mid.x, 0.0, _mid.z)
	ImpactFeel.strike(get_parent(), to_global(feet), {"pause": 0.11, "trauma": 0.34, "light": Color(0.76, 0.76, 1.0),
		"energy": 2.4, "reach": 5.5})
	ImpactFeel.mark(get_parent(), to_global(feet), _wide + 1.1, FxKit.frost_texture(), Color(0.86, 0.86, 1.0, 0.85))
	_teeth(feet, _wide, clampf(_half.y * 1.15, 0.7, 1.7), _hold_for)
	for i in 10:
		var a := randf() * TAU
		var s := randf_range(0.05, 0.11)
		_ice.chunk(feet + Vector3(cos(a), 0.5, sin(a)) * _wide, Vector3(cos(a) * 1.6, randf_range(1.0, 2.6), sin(a) * 1.6),
			Vector3(s, s * 0.8, s * 1.3), PALE if i % 3 else BLOOD, 0.0, 0.5, 0.4)
	_reach_line(_radius, PALE, LILAC, 0.16, 0.3)
	for hit in _hits:
		at_time(SNAP_AT + Vector2(hit.at.x, hit.at.z).length() / 24.0, _nip.bind(hit))
	if _dead:
		_break_off(_info, Vector3.ZERO)
	at_time(SNAP_AT + _hold_for, _let_go.bind(feet, _wide))


func _teeth(feet: Vector3, wide: float, tall: float, hold: float) -> void:
	var n := 10
	for row in 2:
		for i in n:
			var a := TAU * (i + 0.5 * row + randf_range(-0.12, 0.12)) / n
			var out := Vector3(cos(a), 0, sin(a))
			var up := (Vector3.UP - out * (0.95 if row == 0 else 0.55)).normalized()
			var size := Vector3(0.95, tall * randf_range(0.8, 1.15) * (1.0 if row == 0 else 0.55), 0.95)   # thin: broad ones read as petals from above
			var color: Color = BLOOD if (i + row) % 5 == 0 else [PALE, LILAC, LILAC, DEEP][randi() % 4]
			_ice.spike(feet + out * (wide + 0.3 + 0.14 * row), up, size, color, 0.0, hold, 0.3)


## The hold runs out: it crumbles where it stands, quietly.
func _let_go(feet: Vector3, wide: float) -> void:
	for i in 16:
		var a := TAU * i / 16.0 + randf_range(-0.2, 0.2)
		var s := randf_range(0.07, 0.17)
		_ice.chunk(feet + Vector3(cos(a), 0, sin(a)) * (wide + 0.2) + Vector3(0, randf_range(0.2, 0.8), 0),
			Vector3(cos(a) * 0.8, randf_range(0.0, 1.2), sin(a) * 0.8), Vector3(s, s * 0.7, s * 1.2),
			[PALE, LILAC, DEEP, BLOOD][randi() % 4], 0.0, 0.35, 0.4)


## The burst nips at another enemy's feet: a few small teeth, soon gone.
func _nip(hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	for i in 5:
		var a := TAU * i / 5.0 + randf() * 0.4
		var out := Vector3(cos(a), 0, sin(a))
		_ice.spike(at + out * 0.62, (Vector3.UP - out * 0.6).normalized(), Vector3(0.9, randf_range(0.5, 0.75), 0.9),
			PALE if i % 2 else LILAC, 0.0, 0.3, 0.3)
	if hit.dead:
		_break_off(hit.info, at)


## A kill: frozen by the feet, it snaps at the shins and the rest goes over in one piece.
func _break_off(info: Dictionary, feet: Vector3) -> void:
	var over := (_view_axes()[0] as Vector3) * (1.0 if randf() < 0.5 else -1.0)
	var above := func(at: Vector3, core: Vector3) -> int:
		return 1 if at.y > core.y * 0.7 + feet.y * 0.3 else 0
	var push := func(_at: Vector3, _core: Vector3, _size: Vector3, group: int) -> Vector3:
		return over * 2.4 + Vector3(0, 1.4, 0) if group == 1 else Vector3.ZERO
	var turn := func(group: int) -> Array:
		return [over.cross(Vector3.DOWN).normalized(), 3.4 if group == 1 else 0.0]
	if not _break_apart(info, feet, {"cuts": false, "group": above, "push": push, "turn": turn, "melt": 0.9,
			"inner": ShatterFx.inner_material()}):
		return
	for i in 10:
		var s := randf_range(0.06, 0.13)
		_ice.chunk(feet + Vector3(randf_range(-0.3, 0.3), 0.5, randf_range(-0.3, 0.3)),
			Vector3(randf_range(-1.5, 1.5), randf_range(1.0, 3.0), randf_range(-1.5, 1.5)), Vector3(s, s, s * 1.4),
			BLOOD if i % 3 == 0 else PALE, feet.y, 0.6, 0.4)
