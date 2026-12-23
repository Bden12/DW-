class_name Vesper
extends Knellborn
## Vesper, the Folded Bell (step 445, PLAN-knellborn row K4; GDD 18): the Knellborn under the Orrery Citadel, a great night bat that hung its piece of the
## bell over itself to sleep in; with its wings shut it is the bell. Starlight, no element. A 30 x 30 hall with a sky chart let into the floor.
## Its rule: WHATEVER IT RINGS SOUNDS AGAIN, in the same places, a beat later, with its own full warning (`passes()`: twice, and three times in phase 3).
##   WING CUT (close)  a wide red cone, then the same cone again; both wings spent: a short opening
##   RESOUND     its signature: four blasts that follow you, then the same four spots in the same order, wider: the long opening
##   STARFALL, GRAVITY WELL, ORBIT  the Sovereign's own, and the first two ring twice as well
## Phase 2 "Lights Out": the hall goes dark (`dark`, read by TestArena) and two low comets run the chart's silver circle. Phase 3 "The Third Echo":
## everything rings three times, and the outer circle has its comets too.

const PHASES := ["", "The Tolling", "Lights Out", "The Third Echo"]
const ROTATION := [[], ["cut", "starfall", "resound", "orbit", "cut", "resound", "knell"],
	["orbit", "cut", "resound", "echo", "well", "starfall", "resound", "echo"],
	["resound", "well", "cut", "echo", "starfall", "resound", "orbit", "echo", "knell"]]
const CUT_RADIUS := 8.4
const CUT_ANGLE := 130.0
const CUT_SPENT := 2.5
const MARKS := 4
const RESOUND_SPENT := 3.6
const COMET_RINGS := [8.0, 12.0]        # the inlaid circles they run on (NadirDressing._boss_hall)
const COMET_SPEED := [4.4, -5.0]        # m/s
const COMET_BLOW := 1.3
const COMET_WAKE := 1.1                 # s a comet shows before it can hurt
const SIZE := 2.3

## How far the lights are out, 0..1 (TestArena dims the hall by it and lights your lantern).
var dark := 0.0
var comets: Array[Dictionary] = []      # {ring, a, node, wake}
var craters: Array = []
var _comet_cd := {}


func _init() -> void:
	add_to_group(&"darkens")


func rotation_of(p: int) -> Array:
	return ROTATION[p]


func phase_name() -> String:
	return PHASES[phase]


func model_scale() -> float:
	return SIZE


func walk_speed() -> float:
	return 3.8


func keep_near() -> float:
	return 5.2


## How often a thing it rings sounds.
func passes() -> int:
	return 2 if phase < 3 else 3


func clip(move: String, beat: String) -> String:
	match [move, beat]:
		["cut", "tell"]: return "vs_spread"
		["cut", "strike"]: return "vs_cut"
		["cut", "recover"], ["starfall", "recover"]: return "vs_spent"
		["resound", "tell"]: return "vs_draw"
		["resound", "strike"]: return "vs_sing"
		["resound", "recover"]: return "vs_spent"
		# Tolmarrow's roll and Bellwether's Drive, as a bat does them: a stoop with the wings shut, and it hits the wall. Klaxon's hammer: feet first.
		["bell_roll", "tell"], ["drive", "tell"]: return "vs_tuck"
		["bell_roll", "strike"], ["drive", "strike"]: return "vs_dive"
		["bell_roll", "recover"], ["drive", "recover"]: return "vs_fallen"
		["hammerfall", "tell"]: return "vs_rear"
		["hammerfall", "strike"]: return "vs_drop"
		["hammerfall", "recover"]: return "vs_stuck"
		["", "ready"]: return "vs_ready"
		["", "roar"]: return "vs_roar"
		["", "knell"]: return "vs_fold"
		["", "toll"]: return "vs_toll"
		["", "topple"]: return "vs_fallen"
		["", "up"]: return "vs_up"
	return "vs_call" if beat == "tell" else ""


func open_text(m: BossMove) -> String:
	match m.id:
		"cut", "starfall": return "WINGS SPENT"
		"resound": return "VOICE SPENT"
		"hammerfall": return "CLAWS STUCK"
	return "DAZED ON THE WALL"


func make_move(which: String) -> BossMove:
	match which:
		"cut":
			# Out of its wings' reach it draws you in instead.
			if is_instance_valid(target) and _flat(target.global_position).distance_to(_flat(global_position)) > CUT_RADIUS + 2.0:
				return _well()
			return _cut()
		"resound": return Vesper.resound(self, passes())
		"starfall": return _starfall()
		"well": return _well()
		"orbit": return OrbitMove.new()
	return null


# --- Moves -------------------------------------------------------------------------------------------------

## The signature, for itself and for a sibling that rings back: MARKS blasts where you are, then the same marks in the same order, wider each time. A
## silver ring stays on every mark that will sound again.
static func resound(who: Knellborn, times: int) -> PatternMove:
	var m := PatternMove.new("resound", Enums.Element.NEUTRAL)
	m.opening = RESOUND_SPENT
	m.beat_each = true
	var held: WeakRef = weakref(m)   # its own closures must not keep it alive
	var at: Array[Vector3] = []
	var clock := 0.0
	for pass_ in times:
		var step: float = Tuning.KB_RESOUND_STEP if pass_ == 0 else Tuning.KB_RESOUND_BACK
		for i in MARKS:
			var r: float = Tuning.KB_RESOUND_R[pass_]
			m.shot({"at": clock, "tell": Tuning.KB_RESOUND_TELL, "r": r, "blow": Tuning.KB_RESOUND_BLOW[pass_],
				"aim": func(s):
					if pass_ == 0:
						at.append(who.move_clamp(who.target.global_position if is_instance_valid(who.target) else who.global_position))
					s.pos = _flat(at[i]),
				"fx": func(s):
					Sfx.play("bell_hit", s.pos + Vector3(0, 1.0, 0), 2.0 - 2.0 * pass_, 0.9 + 0.08 * i - 0.14 * pass_)
					WaveRing.pulse(who.get_parent(), s.pos, 0.3, s.r, 0.3, NadirKit.STARLIGHT, 0.7)
					ImpactFx.burst(who.get_parent(), s.pos + Vector3(0, 0.3, 0), Vector3.UP, NadirKit.STARLIGHT, 12)
					if pass_ < times - 1:
						var stays := Node3D.new()
						who.get_parent().add_child(stays)
						stays.position = s.pos
						BellKit.ring(stays, Tuning.KB_RESOUND_R[pass_ + 1], 0.05, NadirKit.star(1.0), Vector3(0, 0.04, 0))
						held.get_ref()._decal(stays)})
			clock += step
		clock += Tuning.KB_RESOUND_REST
	return m


func _cut() -> PatternMove:
	var m := PatternMove.new("cut", Enums.Element.NEUTRAL)
	m.opening = CUT_SPENT
	m.beat_each = true
	var st := {"pos": Vector3.ZERO, "dir": Vector3.FORWARD}
	for k in passes():
		m.shot({"at": 0.95 * k, "tell": 0.95, "shape": "cone", "r": CUT_RADIUS, "ang": CUT_ANGLE, "blow": 2.6 if k == 0 else 1.6,
			"aim": func(s):
				if k == 0:
					st.pos = _flat(global_position)
					st.dir = _dir_to_target()
				s.pos = st.pos
				s.dir = st.dir,
			"fx": func(s):
				var at: Vector3 = s.pos + s.dir * 4.4
				Sfx.play("whoosh_heavy", at + Vector3(0, 1.0, 0), 4.0 - 3.0 * k, 1.05 + 0.1 * k)
				if k > 0:
					Sfx.play("bell_hit", at, -2.0, 0.85)
				ImpactFx.burst(get_parent(), at + Vector3(0, 0.8, 0), s.dir, NadirKit.STARLIGHT, 14)
				get_tree().call_group("camera_rig", "add_trauma", 0.25)})
	return m


## The Astrarch's volley as the Sovereign throws it, and then every star's place again.
func _starfall() -> PatternMove:
	var stars := StarfallMove.new()
	stars.element = Enums.Element.NEUTRAL
	stars.kneel = 0.0
	stars.silent = true
	craters = craters.filter(func(c): return is_instance_valid(c))
	moves.start(stars, self, target, 1.0, false)
	stars.craters = craters
	var m := PatternMove.new("starfall", Enums.Element.NEUTRAL)
	m.opening = 2.2
	for k in passes() - 1:
		for i in stars.count:
			m.shot({"at": stars.tell_time + 0.25 + 1.15 * k, "tell": 1.1, "r": stars.radius, "blow": 1.5,
				"aim": func(s): s.pos = _flat(stars.points[i]),
				"fx": func(s):
					if i == 0:
						Sfx.play("bell_hit", s.pos + Vector3(0, 1.0, 0), 3.0, 0.8 - 0.1 * k)
					WaveRing.pulse(get_parent(), s.pos, 0.3, s.r, 0.3, NadirKit.STARLIGHT, 0.7)})
	return m


## The Lunarch's well; where it burst, it bursts again.
func _well() -> PatternMove:
	var well := GravityWell.new()
	well.element = Enums.Element.NEUTRAL
	well.silent = true
	moves.start(well, self, target, 1.0, false)
	var m := PatternMove.new("well", Enums.Element.NEUTRAL)
	for k in passes() - 1:
		m.shot({"at": well.tell_time + Tuning.RK_WELL_PULL + 0.3 + 1.2 * k, "tell": 1.1, "r": Tuning.RK_WELL_CORE + 1.6 + 1.2 * k, "blow": 1.7,
			"aim": func(s): s.pos = _flat(well.centre),
			"fx": func(s):
				Sfx.play("moon_well", s.pos, 1.0, 0.8 - 0.1 * k)
				WaveRing.pulse(get_parent(), s.pos, 0.4, s.r, 0.35, NadirKit.STARLIGHT, 0.8)})
	return m


func _dir_to_target() -> Vector3:
	var d := _flat(target.global_position) - _flat(global_position) if is_instance_valid(target) else forward()
	d.y = 0.0
	return d.normalized() if d.length() > 0.1 else Vector3.FORWARD


# --- The arena ----------------------------------------------------------------------------------------------

func _phase_began() -> void:
	if phase == 2:
		_send_comets(0)
	elif phase == 3:
		_send_comets(1)


func _send_comets(ring: int) -> void:
	if comets.any(func(c): return c.ring == ring):
		return
	for i in 2:
		var n := Node3D.new()
		ThreeRings.comet(n, COMET_RINGS[ring], signf(COMET_SPEED[ring]))
		move_add_piece(n)
		comets.append({"ring": ring, "a": PI * i + 0.7 * ring, "node": n, "wake": COMET_WAKE})
	_pose_comets()


func _pose_comets() -> void:
	for c in comets:
		if is_instance_valid(c.node):
			c.node.position = center + ThreeRings.at(COMET_RINGS[c.ring], c.a)
			c.node.rotation.y = -c.a


## Phase 3's Knell: between the first toll and the second, one mark where you stand, and it sounds again.
func _tolled(k: int) -> void:
	if phase < 3 or k != 1:
		return
	var m := PatternMove.new("tollmark", Enums.Element.NEUTRAL)
	m.silent = true
	var st := {"pos": Vector3.ZERO}
	for i in 2:
		m.shot({"at": 0.2 + 0.95 * i, "tell": 1.1, "r": 2.4 + 0.7 * i, "blow": 1.4,
			"aim": func(s):
				if i == 0:
					st.pos = _clamp_in_arena(target.global_position if is_instance_valid(target) else center, 0.5)
				s.pos = st.pos,
			"fx": func(s): WaveRing.pulse(get_parent(), s.pos, 0.3, s.r, 0.3, NadirKit.STARLIGHT, 0.7)})
	moves.start(m, self, target, 1.0, false)


func _tick_arena(delta: float) -> void:
	dark = move_toward(dark, 1.0 if phase >= 2 else 0.0, delta / 1.4)
	_tick_comets(delta)


## The comets run while it fights; while it is open they are gone, and they show for a moment before they can hurt again.
func _tick_comets(delta: float) -> void:
	for id in _comet_cd.keys():
		_comet_cd[id] -= delta
		if _comet_cd[id] <= 0.0:
			_comet_cd.erase(id)
	for c in comets:
		if not is_instance_valid(c.node):
			continue
		c.node.visible = not is_open()
		if is_open():
			c.wake = COMET_WAKE
			continue
		c.wake = maxf(c.wake - delta, 0.0)
		c.a = fposmod(c.a + COMET_SPEED[c.ring] / COMET_RINGS[c.ring] * delta, TAU)
		if c.wake > 0.0:
			continue
		var at := center + ThreeRings.at(COMET_RINGS[c.ring], c.a)
		for p in move_players():
			if _comet_cd.has(p.get_instance_id()) or p.global_position.y - center.y >= ThreeRings.COMET_HIGH \
					or _flat(p.global_position).distance_to(at) > ThreeRings.COMET_R:
				continue
			_comet_cd[p.get_instance_id()] = 1.2
			move_deal(p, COMET_BLOW, Enums.Element.NEUTRAL, false)
	_pose_comets()


func clear_arena() -> void:
	super.clear_arena()
	dark = 0.0
	for c in comets:
		if is_instance_valid(c.node):
			c.node.queue_free()
	comets.clear()
	for c in craters:
		if is_instance_valid(c):
			c.queue_free()
	craters.clear()
