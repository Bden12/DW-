class_name Vesper
extends Knellborn
## Vesper, the Folded Bell (step 445, PLAN-knellborn row K4; GDD 18): the Knellborn under the Orrery Citadel, a great night bat that hung its piece of the
## bell over itself to sleep in; with its wings shut it is the bell. Starlight, no element. A 30 x 30 hall with a sky chart let into the floor.
## Its rule: WHATEVER IT RINGS SOUNDS AGAIN, in the same places, a beat later, with its own full warning (`passes()`: twice, and three times in phase 3).
##   WING CUT (close)  a wide red cone, then the same cone again; both wings spent: a short opening
##   RESOUND     its signature: four blasts that follow you, then the same four spots in the same order, wider: the long opening
##   STARFALL, GRAVITY WELL, ORBIT  the Sovereign's own, and the first two ring twice as well
## A low comet runs the chart's silver circle from the start (step 663). While it is open the circle's comets come to Vesper and run round IT, on a ring
## where you stand to hit it: walk on ahead of them, step out or jump. Phase 2 "Lights Out": the hall goes dark (`dark`, read by TestArena) and there
## are two. Phase 3 "The Third Echo": everything rings three times, and the outer circle has its comets too.

const PHASES := ["", "The Tolling", "Lights Out", "The Third Echo"]
const ROTATION := [[], ["cut", "starfall", "resound", "orbit", "cut", "resound", "knell"],
	["orbit", "cut", "resound", "echo", "well", "starfall", "resound", "echo"],
	["resound", "well", "cut", "echo", "starfall", "resound", "orbit", "echo", "knell"]]
const CUT_RADIUS := 8.4
const CUT_ANGLE := 130.0
const CUT_SPENT := 2.8
const MARKS := 4
const RESOUND_SPENT := 4.2
const COMET_RINGS := [8.0, 12.0]        # the inlaid circles they run on (NadirDressing._boss_hall)
const COMET_SPEED := [4.4, -5.0]        # m/s
const COMET_BLOW := 1.3
const COMET_WAKE := 1.1                 # s a comet shows before it can hurt
const ROUND_R := 3.6                    # the ring round it while it is open: where you stand to hit it
const ROUND_BEHIND := PI * 0.75         # they come in this far behind you, so standing still they reach you once in its shortest long opening
const ROUND_MIN := 2.5                  # s: a shorter opening isn't worth their coming
const SIZE := 2.1

## How far the lights are out, 0..1 (TestArena dims the hall by it and lights your lantern).
var dark := 0.0
## {ring, a: angle on the chart, node, wake, close: its node for the ring round it (the inner circle's only), b: angle there, come: 0 chart .. 1 there}
var comets: Array[Dictionary] = []
## They are round Vesper now.
var circling := false
var _round_at := Vector3.ZERO
var _round_ring: Node3D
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
	stars.leaves_craters = false   # their blue would lie under the red of the next pass
	moves.start(stars, self, target, 1.0, false)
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
	if phase >= 2:
		_send_comets(0, 2)
	if phase >= 3:
		_send_comets(1, 2)


## Fills circle `ring` up to `count` comets, each across from the one before.
func _send_comets(ring: int, count: int) -> void:
	var there := comets.filter(func(c): return c.ring == ring)
	for i in range(there.size(), count):
		var c := {"ring": ring, "a": there[0].a + PI * i if i > 0 else 0.7 * ring, "wake": COMET_WAKE, "node": _comet_node(COMET_RINGS[ring], ring),
			"close": _comet_node(ROUND_R, ring) if ring == 0 else null, "b": 0.0, "come": 0.0}
		if i > 0:
			c.b = there[0].b + PI
		there.append(c)
		comets.append(c)
	_pose_comets()


func _comet_node(r: float, ring: int) -> Node3D:
	var n := Node3D.new()
	ThreeRings.comet(n, r, signf(COMET_SPEED[ring]))
	n.visible = false
	move_add_piece(n)
	return n


## Where a comet is: on its circle, on the ring round it, or on its way between the two.
func comet_at(c: Dictionary) -> Vector3:
	var chart := center + ThreeRings.at(COMET_RINGS[c.ring], c.a)
	if c.come <= 0.0:
		return chart
	var there := _clamp_in_arena(_round_at + ThreeRings.at(ROUND_R, c.b), 0.6)
	return chart.lerp(there, smoothstep(0.0, 1.0, c.come))


func _pose_comets() -> void:
	for c in comets:
		var near: bool = c.close != null and circling
		for n in [c.node, c.close]:
			if not is_instance_valid(n):
				continue
			n.visible = (n == c.close) == near
			n.position = comet_at(c)
			n.rotation.y = -(c.b if near else c.a)


## They come to Vesper as a long opening or a topple begins, ROUND_BEHIND round from you, and go back to the chart as it ends.
func _circle_round() -> void:
	if circling:
		if is_open():
			return
		circling = false
	elif stage == Stage.TOPPLED or moves.running.any(func(m): return m.is_open() and m.opening_left >= ROUND_MIN):
		circling = true
		_round_at = _flat(global_position)
		var d := _dir_to_target()
		var from := atan2(d.x, -d.z) - ROUND_BEHIND * signf(COMET_SPEED[0])
		var mine := comets.filter(func(c): return c.ring == 0)
		for i in mine.size():
			mine[i].b = from + TAU * i / mine.size()
		if not is_instance_valid(_round_ring):
			_round_ring = Node3D.new()
			BellKit.ring(_round_ring, ROUND_R, 0.05, NadirKit.star(1.0), Vector3(0, 0.04, 0))
			move_add_piece(_round_ring)
		_round_ring.position = _round_at
	else:
		return
	if is_instance_valid(_round_ring):
		_round_ring.visible = circling
	for c in comets:
		if c.ring == 0:
			c.wake = COMET_WAKE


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


## The comets run the whole fight, at half pace while it is toppled. Coming to it or going back they can't hurt, for COMET_WAKE s.
func _tick_comets(delta: float) -> void:
	for id in _comet_cd.keys():
		_comet_cd[id] -= delta
		if _comet_cd[id] <= 0.0:
			_comet_cd.erase(id)
	_send_comets(0, 1)
	_circle_round()
	for c in comets:
		if not is_instance_valid(c.node):
			continue
		var near: bool = c.ring == 0 and circling
		var step: float = COMET_SPEED[c.ring] * delta * room_pace()
		c.wake = maxf(c.wake - delta, 0.0)
		c.come = move_toward(c.come, 1.0 if near else 0.0, delta / COMET_WAKE)
		if not near:
			c.a = fposmod(c.a + step / COMET_RINGS[c.ring], TAU)
		else:   # already under way as they come in, so walking on never runs into one
			c.b = fposmod(c.b + step / ROUND_R, TAU)
		if c.wake > 0.0:
			continue
		var at := comet_at(c)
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
	circling = false
	for c in comets:
		for n in [c.node, c.close]:
			if is_instance_valid(n):
				n.queue_free()
	comets.clear()
	if is_instance_valid(_round_ring):
		_round_ring.queue_free()
