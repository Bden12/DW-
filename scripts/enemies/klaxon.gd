class_name Klaxon
extends Knellborn
## Klaxon, the Hammer-Tail (step 438, PLAN-knellborn row K3; GDD 18): the Knellborn under the Crucible, a scorpion of iron the works built to strike
## bells and never told to stop. Its piece of the great bell hangs in its back, and its own tail is the hammer. Thunder, with Specimen Zero's light and
## heat above it. A 30 x 30 hall of iron.
##   PINCER SNAP (close) a wide red cone; the pincers jam: a short opening
##   HAMMERFALL  its signature: the tail comes down where you are, again and again, a low ring off each blow; the last sticks: the long opening
##   LOW SWEEP, CORE VENTS, RAILS  Specimen Zero's, by its own works
## The deck is wired from the start (step 663): six plates go live together, on and on, also while it is open. Phase 2 "Live Floor": six more take turns
## with them; the other colour is never live. Phase 3 "The Hammer Never Stops": its bell beats time under everything else, and on each beat the deck
## arcs where you stand.

const PHASES := ["", "The Tolling", "Live Floor", "The Hammer Never Stops"]
const ROTATION := [[], ["snap", "rails", "hammerfall", "sweep", "snap", "hammerfall", "knell"],
	["sweep", "snap", "hammerfall", "echo", "vents", "rails", "hammerfall", "echo"],
	["hammerfall", "vents", "snap", "echo", "sweep", "hammerfall", "rails", "echo", "knell"]]
const BLOWS := [0, 3, 3, 4]
const SNAP_RADIUS := 8.6
const SNAP_ANGLE := 110.0
const SNAP_JAM := 2.6
const RING_REACH := 9.0          # a hammer blow's own ring stays near it
const SWEEP_RATE := 1.15         # rad/s
const SWEEP_LEN := 24.0
const BEAM_W := 0.9
const SPOKES := 5
const RAILS := 5                 # lanes across the hall
const PANEL := 6.0
const PANEL_LIVE := 5.3          # of it, so its edge is never in doubt
const BEAT_R := 2.1
const CURRENT := Color(0.55, 0.85, 1.0)
const SIZE := 2.3

var panels: Array[FloorHazard] = []
var beats := 0
var _beat_t := 0.0


func rotation_of(p: int) -> Array:
	return ROTATION[p]


func phase_name() -> String:
	return PHASES[phase]


func model_scale() -> float:
	return SIZE


func walk_speed() -> float:
	return 3.6


func keep_near() -> float:
	return 5.6


func clip(move: String, beat: String) -> String:
	match [move, beat]:
		["snap", "tell"]: return "kx_open"
		["snap", "strike"]: return "kx_snap"
		["snap", "recover"]: return "kx_jam"
		["hammerfall", "tell"]: return "kx_raise"
		["hammerfall", "strike"]: return "kx_fall"
		["hammerfall", "recover"]: return "kx_stuck"
		["sweep", "tell"], ["sweep", "strike"]: return "kx_crouch"
		# Tolmarrow's roll and Bellwether's Drive, as a scorpion does them: flat out behind its pincers, and the pincers stay in the wall.
		["bell_roll", "tell"], ["drive", "tell"]: return "kx_open"
		["bell_roll", "strike"], ["drive", "strike"]: return "kx_dash"
		["bell_roll", "recover"], ["drive", "recover"]: return "kx_jam"
		["resound", "tell"]: return "kx_ring"   # Vesper's, as a scorpion does it: hammer on bell (step 445)
		["resound", "strike"]: return "kx_toll"
		["resound", "recover"]: return "kx_stuck"
		["", "ready"]: return "kx_ready"
		["", "roar"]: return "kx_roar"
		["", "knell"]: return "kx_wind"
		["", "toll"]: return "kx_toll"
		["", "topple"]: return "kx_topple"
		["", "up"]: return "kx_up"
	return "kx_ring" if beat == "tell" else ""


func open_text(m: BossMove) -> String:
	match m.id:
		"snap": return "PINCERS JAMMED"
		"hammerfall", "resound": return "HAMMER STUCK"
	return "PINCERS IN THE WALL"


func make_move(which: String) -> BossMove:
	match which:
		"snap":
			# Out of its pincers' reach it vents instead.
			if is_instance_valid(target) and _flat(target.global_position).distance_to(_flat(global_position)) > SNAP_RADIUS + 2.0:
				return _vents()
			return _snap()
		"hammerfall": return Klaxon.hammerfall(self, BLOWS[phase])
		"sweep": return _sweep()
		"vents": return _vents()
		"rails": return _rails(2 if phase < 3 else 3, 1.3)
	return null


# --- Moves -------------------------------------------------------------------------------------------------

## The signature, for itself and for a sibling that rings back. Its rings carry no element, so they never add to a Jolt.
static func hammerfall(who: Knellborn, blows: int) -> Hammerfall:
	var m := Hammerfall.new(blows)
	m.on_blow = func(i: int, at: Vector3) -> void:
		var r := RingVolley.new(1, Enums.Element.NEUTRAL, 0.03)
		r.silent = true
		r.centre = at
		r.reach = RING_REACH
		r.blow = Tuning.KB_RING_BLOW
		r.sound = "bell_hit"
		who.moves.start(r, who, who.target, 1.0, false)
		if who.is_inside_tree():
			Sfx.play("impact_heavy", at, 3.0, 0.6)
			Sfx.play("bulwark_clank", at + Vector3(0, 1.0, 0), 1.0, 0.6 + 0.05 * i)
			ImpactFx.burst(who.get_parent(), at + Vector3(0, 0.3, 0), Vector3.UP, StrikeKit.HOT, 16)
			who.get_tree().call_group("camera_rig", "add_trauma", 0.35)
	return m


func _snap() -> PatternMove:
	var m := PatternMove.new("snap", Enums.Element.NEUTRAL)
	m.opening = SNAP_JAM
	m.shot({"tell": 0.95, "shape": "cone", "r": SNAP_RADIUS, "ang": SNAP_ANGLE, "blow": 2.9,
		"aim": func(s):
			s.pos = _flat(global_position)
			s.dir = _dir_to_target(),
		"fx": func(s):
			var at: Vector3 = s.pos + s.dir * 4.2
			Sfx.play("bulwark_clank", at + Vector3(0, 1.0, 0), 4.0, 0.85)
			Sfx.play("lev_crash", at, -4.0, 1.15)
			ImpactFx.burst(get_parent(), at + Vector3(0, 0.8, 0), Vector3.UP, StrikeKit.HOT, 14)
			get_tree().call_group("camera_rig", "add_trauma", 0.35)})
	return m


## A low bar of light turning about it, one arm each way: the way it turns is drawn as a red wedge first. Two arms, two jumps.
func _sweep() -> PatternMove:
	var m := PatternMove.new("sweep", Enums.Element.FIRE)
	var st := {"a": 0.0, "way": 1.0 if rng.randf() < 0.5 else -1.0}
	for arm in 2:
		m.shot({"tell": 1.3, "shape": "turn", "len": SWEEP_LEN, "w": BEAM_W, "rate": SWEEP_RATE * st.way, "live": TAU / SWEEP_RATE, "low": true, "blow": 1.7,
			"status": Enums.Status.BURN, "beam": _beam,
			"aim": func(s):
				if arm == 0:   # it starts a quarter turn from you
					var d := _dir_to_target()
					st.a = atan2(d.x, d.z) - PI * 0.5 * st.way
				s.pos = _flat(global_position)
				s.dir = Vector3(sin(st.a), 0, cos(st.a)) * (1.0 if arm == 0 else -1.0),
			"fx": func(s):
				if arm == 0:
					Sfx.play("prism_beam", s.pos + Vector3(0, 1.0, 0), 3.0, 0.7)})
	return m


## What a sweep's arm looks like: along -z, `length` long.
func _beam(parent: Node3D, length: float) -> void:
	StrikeKit.hot_beam(parent, Vector3(0, 0.45, 0), Vector3(0, 0.45, -length), BEAM_W)


## Its core blows off through the deck: spokes of vents marching out, then the spokes between them.
func _vents() -> PatternMove:
	var m := PatternMove.new("vents", Enums.Element.FIRE)
	var st := {"pos": Vector3.ZERO, "a": 0.0}
	for wave in 2:
		for i in 5:
			for k in SPOKES:
				m.shot({"at": 1.0 * wave + 0.17 * i, "tell": 1.0, "r": 1.7 + 0.12 * i, "blow": 1.8,
					"aim": func(s):
						if wave == 0 and i == 0 and k == 0:
							st.pos = _flat(global_position)
							var d := _dir_to_target()
							st.a = atan2(d.x, d.z)
						var a: float = st.a + TAU * (k + 0.5 * wave) / SPOKES
						s.pos = st.pos + Vector3(sin(a), 0, cos(a)) * (3.4 + 3.3 * i)
						if s.pos != _clamp_in_arena(s.pos, 0.6):
							s.skip = true,   # beyond the wall: no vent there
					"fx": func(s):
						if k == 0:
							Sfx.play("steam_hiss", s.pos, 0.0, 0.8 + 0.06 * i)
						ImpactFx.burst(get_parent(), s.pos + Vector3(0, 0.3, 0), Vector3.UP, StrikeKit.HOT, 7)})
	return m


## Current down the hall's rails: every second lane, then the ones between, wall to wall. In phase 3 a third time, across.
func _rails(waves: int, warn: float) -> PatternMove:
	var m := PatternMove.new("rails", Enums.Element.THUNDER)
	var n := Vector3.RIGHT if rng.randf() < 0.5 else Vector3.BACK
	var first := rng.randi_range(0, 1)
	for w in waves:
		if w == 2:
			n = Vector3(n.z, 0, n.x)
		var along := Vector3(n.z, 0, n.x)
		var h := Vector3(arena_half.x, 0, arena_half.y)
		var deep := absf(h.dot(n))
		var span := absf(h.dot(along))
		var wide := deep * 2.0 / RAILS
		for k in RAILS:
			if k % 2 != (first + w) % 2:
				continue
			m.shot({"at": 1.25 * w, "tell": warn, "shape": "line", "len": span * 2.0, "w": wide - 0.2, "blow": 2.3, "live": 0.2,
				"pos": center + n * ((k + 0.5) * wide - deep) - along * span, "dir": along,
				"fx": func(s):
					if k <= 1:
						Sfx.play("shock_zap", center, 3.0, 0.75)
						get_tree().call_group("camera_rig", "add_trauma", 0.2)
					_arc(s.pos, s.pos + s.dir * s.len)})
	return m


## Lightning from a to b for a moment, just over the deck.
func _arc(a: Vector3, b: Vector3) -> void:
	var fx := MeshInstance3D.new()
	fx.mesh = FxKit.ribbon(FxKit.bolt_points(a + Vector3(0, 0.5, 0), b + Vector3(0, 0.5, 0), 14, 1.1), 0.5)
	fx.material_override = EnvMaterials.flat(CURRENT, CURRENT, 3.0)
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(fx)
	get_tree().create_timer(0.16, false).timeout.connect(fx.queue_free)


func _dir_to_target() -> Vector3:
	var d := _flat(target.global_position) - _flat(global_position) if is_instance_valid(target) else forward()
	d.y = 0.0
	return d.normalized() if d.length() > 0.1 else Vector3.FORWARD


## Gliding or dashing, its legs run too (the gait reads the velocity; nothing else does).
func move_set_pos(p: Vector3) -> void:
	var step := _flat(p) - _flat(global_position)
	velocity = step.normalized() * minf(step.length() * 60.0, 12.0) if step.length() > 0.005 else Vector3.ZERO
	super.move_set_pos(p)


# --- The arena ----------------------------------------------------------------------------------------------

func _phase_began() -> void:
	_beat_t = 0.0


## Every second plate of the hall (a checkerboard's one colour) is wired, in two sets half a cycle apart; the second set sleeps until phase 2. The other
## colour is never live.
func _wire_floor() -> void:
	if not panels.is_empty() or not is_inside_tree():
		return
	var nx := roundi(arena_half.x * 2.0 / PANEL)
	var nz := roundi(arena_half.y * 2.0 / PANEL)
	for ix in nx:
		for iz in nz:
			if (ix + iz) % 2 == 0:
				continue
			var at := center + Vector3((ix - (nx - 1) * 0.5) * PANEL, 0, (iz - (nz - 1) * 0.5) * PANEL)
			var h := FloorHazard.make(FloorHazard.Kind.SHOCK, at, Vector2.ONE * PANEL_LIVE, 0.0, mode)
			h.lab = true
			h.phase_offset = (h.shock_off() + FloorHazard.SHOCK_WARN + FloorHazard.SHOCK_LIVE) * 0.5 * (ix % 2)
			h.active = ix % 2 == 0
			h.ready.connect(h.set_physics_process.bind(false))   # _run_floor drives it, at the room's pace
			move_add_piece(h)
			panels.append(h)


## The current runs whatever Klaxon does, at half pace while it is toppled: hit it from a dark plate, and step to the next one. A sleeping plate keeps
## time, and wakes at the start of its rest, so its first warning is a whole one.
func _run_floor(delta: float) -> void:
	_wire_floor()
	for h in panels:
		if not is_instance_valid(h) or not h.is_inside_tree():
			continue
		if h.active:
			h.advance(delta * room_pace())
			continue
		h._t += delta * room_pace()
		if phase >= 2 and h._clock() < h.shock_off() * 0.5:
			h.set_active(true)


## Phase 3's Knell: with the first toll the rails light, and strike between two rings.
func _tolled(k: int) -> void:
	if phase >= 3 and k == 1:
		var m := _rails(1, Tuning.KB_KNELL_GAP * 0.94)
		m.silent = true
		moves.start(m, self, target, 1.0, false)


func _tick_arena(delta: float) -> void:
	_run_floor(delta)
	if phase < 3 or is_open() or stage not in [Stage.IDLE, Stage.MOVE]:
		_beat_t = 0.0
		return
	_beat_t += delta
	if _beat_t >= Tuning.KB_METRONOME:
		_beat_t = 0.0
		_strike_time()


## One beat of the bell: the deck arcs where you stand, a moment after it sounds. Its own hammer, not the room: a stuck or toppled Klaxon can't beat it.
func _strike_time() -> void:
	beats += 1
	var m := PatternMove.new("beat", Enums.Element.NEUTRAL)
	m.silent = true
	m.shot({"tell": 0.95, "r": BEAT_R, "blow": 1.5,
		"aim": func(s):
			s.pos = _clamp_in_arena(target.global_position if is_instance_valid(target) else center, 0.5),
		"fx": func(s):
			Sfx.play("shock_zap", s.pos, -5.0, 1.1)
			WaveRing.pulse(get_parent(), s.pos, 0.3, BEAT_R, 0.25, CURRENT, 0.6)})
	moves.start(m, self, target, 1.0, false)
	if is_inside_tree():
		Sfx.play("bell_hit", global_position + Vector3(0, 2.5, 0), -2.0, 0.9 if beats % 2 == 0 else 0.8)


func clear_arena() -> void:
	super.clear_arena()
	for h in panels:
		if is_instance_valid(h):
			h.queue_free()
	panels.clear()
