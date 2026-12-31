class_name WashDown
extends Node3D
## What the Custodian's gantry does by itself (step 680, playtest 6 row B6; GDD 18 "The boss arena standard"): the lab's caretaker keeps its floor clean.
## The Crucible builds it (room `U`), the Custodian finds it by TAG and drives it (`run`), so nothing moves when the fight is over or held.
##   BOOM    an arm on rails crosses the gantry end to end with a curtain of coolant under it and one dry gap, whose lane is blue: walk through the gap.
##           Too tall to jump. When the Custodian is open the boom rushes to it, dry, and crosses it (`call_pass`), the gap one step from you.
##           It shuts for a Lockdown: the posts pen you in, and the gap might be outside.
##   PLATES  shock gratings, two that go live by turns, four from half health. One under or beside an open Custodian goes dark.
##   SHORT   the curtain soaks the Custodian. Soaked and on a live plate it short-circuits (`Custodian.on_short_circuit`: its break gauge) and blows it.
## Rules as every floor hazard's: the whole warning on every mode, players only, a share of max HP.

const TAG := &"wash_down"
## Clear of generator 3 (0, -4) and the service chute (8, 5), which stand on this floor. The last two wake at half health.
const PLATE_AT := [Vector3(-7.5, 0, -4.5), Vector3(0.5, 0, 5.5), Vector3(8.5, 0, -4.5), Vector3(-8.5, 0, 4.5)]
const PLATE := 4.6
const PARK := 0.9                # m from the end wall
const THICK := 1.2               # m of curtain that hurts
const RAIL_Y := 3.7
const LEAD := 3.0                # m of red floor ahead of it
const DROPS := 34                # streaks on each side of the gap
const COOL := Color(0.72, 0.92, 0.95)

enum Boom { PARKED, WARN, RUN }

var half := Vector2(15, 10)
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var quiet := false               # tests and pictures: no pass starts by itself
var plates: Array[FloorHazard] = []
var boom := Boom.PARKED
var x := 0.0                     # the boom, from the room's middle
var way := 1.0
var gap := 0.0                   # z of the dry gap
var passes := 0                  # tests and the bot
var hits := 0
var soaks := 0
var shorts := 0
var _wait: Array[float] = []     # s until each plate wakes
var _t := 0.0
var _next := Tuning.CU_BOOM_FIRST
var _from := 0.0                 # where this pass begins
var _hit: Array = []
var _soaked := false             # by this pass
var _clock := 0.0
var _arm: Node3D
var _curtain: Array[MeshInstance3D] = []
var _red: Array[MeshInstance3D] = []
var _lane: MeshInstance3D
var _drops: MultiMesh


static func build(parent: Node, at: Vector3, p_half: Vector2, p_mode: Enums.Mode) -> WashDown:
	var w := WashDown.new()
	w.half = p_half
	w.mode = p_mode
	w.position = Vector3(at.x, 0, at.z)
	w.add_to_group(TAG)
	parent.add_child(w)
	return w


func _ready() -> void:
	overload = OverloadLadder.of(self)
	for at: Vector3 in PLATE_AT:
		var h := FloorHazard.make(FloorHazard.Kind.SHOCK, at, Vector2.ONE * PLATE, 0.0, mode, overload)
		h.lab = true
		h.active = false
		h.ready.connect(h.set_physics_process.bind(false))   # `_run_plates` drives it, at the room's pace
		add_child(h)
		plates.append(h)
	x = -_end()
	_build_look()
	_sleep_plates()
	_pose()


func _end() -> float:
	return half.x - PARK


# --- The clock -------------------------------------------------------------------------------------------

## One step of `delta` s (the Custodian's own; a topple slows it).
func run(delta: float, who: Custodian, aim: Vector3) -> void:
	_clock += delta
	_run_plates(delta, who)
	var penned := is_instance_valid(who.ring) and not who.ring.over
	if (penned or who.locking) and not who.is_open() and boom != Boom.PARKED:
		_shut()
	match boom:
		Boom.PARKED:
			x = move_toward(x, _end() * (1.0 if x > 0.0 else -1.0), Tuning.CU_BOOM_RUSH * 0.4 * delta)
			_next -= delta
			if not quiet and _next <= 0.0 and absf(x) >= _end() - 0.01 and not penned and not who.locking \
					and not (who.hard != null and who.hard.running()) and red_on(aim) < Tuning.CU_BOOM_RED:
				_start(x, -signf(x), _beside((aim - global_position).z, Tuning.CU_BOOM_SHIFT))
		Boom.WARN:
			_t += delta
			x = move_toward(x, _from, Tuning.CU_BOOM_RUSH * delta)
			if _t >= Tuning.CU_BOOM_WARN:
				x = _from
				boom = Boom.RUN
				Sfx.play("steam_burst", global_position + Vector3(x, 1.5, gap), 0.0, 1.1)
		Boom.RUN:
			var was := x
			x += way * Tuning.CU_BOOM_SPEED * delta
			_wash(was, who)
			if absf(x) >= _end() and signf(x) == way:
				x = _end() * way
				_shut()
	_pose()


## `z` of a gap `shift` m from yours, toward the room's middle: a step or two away, and never against a wall.
func _beside(z: float, shift: float) -> float:
	var lim := half.y - Tuning.CU_BOOM_GAP * 0.5 - 0.5
	return clampf(z - (signf(z) if z != 0.0 else 1.0) * shift, -lim, lim)


func _start(from: float, p_way: float, p_gap: float) -> void:
	boom = Boom.WARN
	_t = 0.0
	_from = from
	way = p_way
	gap = p_gap
	_hit.clear()
	_soaked = false
	passes += 1
	Sfx.play("geyser_rumble", global_position + Vector3(from, 2.0, gap), 0.0, 1.2)


## The Custodian is open at `at`: the boom rushes there and crosses it, in from the side it is on if there is room.
func call_pass(at: Vector3, aim: Vector3, reach: float) -> void:
	var here := at - global_position
	var s := 1.0 if x >= here.x else -1.0
	var off := reach + Tuning.CU_BOOM_OPEN_AT
	if absf(here.x + s * off) > _end():
		s = -s
	_start(here.x + s * off, -s, _beside((aim - global_position).z, Tuning.CU_BOOM_OPEN_SHIFT))


func _shut() -> void:
	boom = Boom.PARKED
	_next = float(Tuning.CU_BOOM_REST[mode])


## Red marks on `p`: its own and its Elites', and a plate under you.
func red_on(p: Vector3) -> int:
	var n := plates.filter(func(h): return h.look() in ["warn", "live"] and _over(h, p, 0.0)).size()
	for m in get_tree().get_nodes_in_group(AttackTelegraph.GROUP) if is_inside_tree() else []:
		if m is AttackTelegraph and not m.is_queued_for_deletion() and m.is_danger() and AttackTelegraph.inside(m.outline(), p, 0.0):
			n += 1
	return n


## The curtain's two parts, as [middle z, length].
func _parts() -> Array:
	var g := Tuning.CU_BOOM_GAP * 0.5
	return [[(-half.y + gap - g) * 0.5, gap - g + half.y], [(half.y + gap + g) * 0.5, half.y - gap - g]]


## What is on the floor for ArenaStandard.
func shapes() -> Array:
	var out := []
	for i in 2 if boom != Boom.PARKED else 0:
		var p: Array = _parts()[i]
		out.append({"key": "boom%d" % passes, "at": global_position + Vector3(x if boom == Boom.RUN else _from, 0, p[0]), "half": Vector2(THICK * 0.5, p[1] * 0.5), "live": boom == Boom.RUN})
	for h in plates:
		if h.look() in ["warn", "live"]:
			out.append({"key": h, "at": h.global_position, "half": h.size * 0.5, "live": h.look() == "live"})
	return out


# --- The curtain -------------------------------------------------------------------------------------------

func _wash(was: float, who: Custodian) -> void:
	var lo := minf(was, x) - THICK * 0.5
	var hi := maxf(was, x) + THICK * 0.5
	for n in get_tree().get_nodes_in_group("players") if is_inside_tree() else []:
		var p := n as PlayerController
		if p == null or p.is_dead() or p in _hit:
			continue
		var at := p.global_position - global_position
		if at.x < lo or at.x > hi or absf(at.z - gap) <= Tuning.CU_BOOM_GAP * 0.5:
			continue
		_hit.append(p)
		hits += 1
		var dmg := FloorHazard.damage_for(p, Tuning.CU_BOOM_SHARE * FloorHazard.share_mult(mode, overload), Enums.Element.WATER)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		p.apply_status(Enums.Status.CHILL)
	var w := who.global_position - global_position
	if not _soaked and w.x >= lo and w.x <= hi and absf(w.z - gap) + who.body_radius > Tuning.CU_BOOM_GAP * 0.5:
		_soaked = true
		soaks += 1
		who.soak()


# --- The plates --------------------------------------------------------------------------------------------

func _run_plates(delta: float, who: Custodian) -> void:
	for i in plates.size():
		var h := plates[i]
		if not is_instance_valid(h) or not h.is_inside_tree():
			continue
		if h.active and who.is_open() and _over(h, who.global_position, who.hit_radius() + 1.0):
			_blow(i, 0.5)   # it is down beside this one: dark, so there is a place to hit it from
			continue
		if h.active:
			h.advance(delta)
			if h.look() == "live" and who.is_soaked() and not who.gated() and _over(h, who.global_position, 0.3):
				shorts += 1
				_blow(i, Tuning.CU_PLATE_BLOWN)
				who.short_out(h.global_position)
			continue
		if i >= 2 and not who.phase2:
			continue
		_wait[i] -= delta
		if _wait[i] <= 0.0:
			h._t = 0.0          # it wakes at the start of its rest: the first warning is a whole one
			h.set_active(true)


func _blow(i: int, seconds: float) -> void:
	plates[i].set_active(false)
	_wait[i] = seconds


static func _over(h: FloorHazard, p: Vector3, pad: float) -> bool:
	var d := (p - h.global_position).abs()
	return d.x <= h.size.x * 0.5 + pad and d.z <= h.size.y * 0.5 + pad


## All dark; the second of each pair is half a cycle behind the first.
func _sleep_plates() -> void:
	_wait.assign([0.0, 0.0, 0.0, 0.0])
	for i in plates.size():
		plates[i].set_active(false)
		_wait[i] = (plates[i].shock_off() + FloorHazard.SHOCK_WARN + FloorHazard.SHOCK_LIVE) * 0.5 * (i % 2)


## Asleep, its clocks back at the start: the fight is over, or a new try begins.
func rest() -> void:
	boom = Boom.PARKED
	x = -_end()
	_next = Tuning.CU_BOOM_FIRST
	if plates.all(func(h): return is_instance_valid(h)):
		_sleep_plates()
	_pose()


# --- The look ------------------------------------------------------------------------------------------------

func _build_look() -> void:
	var steel := EnvMaterials.flat(Color(0.34, 0.39, 0.4), Color.BLACK, 0.0, 0.5, 0.6)
	for s: float in [-1.0, 1.0]:
		_box(self, Vector3(0, RAIL_Y, s * (half.y - 0.15)), Vector3(half.x * 2.0, 0.16, 0.2), steel)
	_arm = Node3D.new()
	add_child(_arm)
	_box(_arm, Vector3(0, RAIL_Y, 0), Vector3(0.34, 0.26, half.y * 2.0 - 0.3), steel)
	for s: float in [-1.0, 1.0]:
		_box(_arm, Vector3(0, RAIL_Y, s * (half.y - 0.35)), Vector3(0.9, 0.5, 0.5), EnvMaterials.flat(Color(0.75, 0.6, 0.2)))
	for i in 2:
		_curtain.append(_box(_arm, Vector3.ZERO, Vector3(0.22, RAIL_Y - 0.1, 1.0), _glass(Color(COOL, 0.34))))
		_red.append(_box(_arm, Vector3.ZERO, Vector3(1.0, 0.02, 1.0), _glass(Color(SignalPalette.map_signal(AttackTelegraph.DANGER), 0.45))))
	_lane = _box(self, Vector3.ZERO, Vector3(1.0, 0.02, Tuning.CU_BOOM_GAP), _glass(Color(SignalPalette.map_signal(AttackTelegraph.BUFF), 0.26)))
	_drops = MultiMesh.new()
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 0.9, 0.05)
	streak.material = _glass(Color(0.95, 1.0, 1.0, 0.75))
	_drops.mesh = streak
	_drops.instance_count = DROPS * 2
	_drops.custom_aabb = AABB(Vector3(-1, 0, -half.y), Vector3(2, RAIL_Y, half.y * 2.0))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _drops
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arm.add_child(mm)


static func _glass(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


func _box(to: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m


func _pose() -> void:
	if _arm == null:
		return
	_arm.position.x = x
	var on := boom != Boom.PARKED
	_lane.visible = on
	if on:
		var tail := maxf(_end() - (x if boom == Boom.RUN else _from) * way, 0.05)      # the lane still ahead of it
		_lane.scale.x = tail
		_lane.position = Vector3((x if boom == Boom.RUN else _from) + way * tail * 0.5, 0.012, gap)   # under the gratings: a live plate in the lane is still red
	var parts := _parts()
	for i in 2:
		var z: float = parts[i][0]
		var long: float = maxf(parts[i][1], 0.02)
		_curtain[i].visible = boom == Boom.RUN
		_curtain[i].position = Vector3(0, (RAIL_Y - 0.1) * 0.5, z)
		_curtain[i].scale.z = long
		_red[i].visible = on
		var grow := clampf(_t / Tuning.CU_BOOM_WARN, 0.1, 1.0) if boom == Boom.WARN else 1.0
		var lead := (LEAD + THICK * 0.5) * grow
		_red[i].scale = Vector3(lead, 1.0, long)
		_red[i].position = Vector3((_from - x if boom == Boom.WARN else 0.0) + way * lead * 0.5, 0.045, z)
		for k in DROPS:
			var at := Vector3(0, -5, 0)
			if boom == Boom.RUN:
				var u := fposmod(sin((k + i * DROPS) * 78.233) * 437.5, 1.0)
				at = Vector3(0.35 * sin(k * 2.4), RAIL_Y - 0.5 - fposmod(_clock * 9.0 + u * 9.0, RAIL_Y - 0.9), z + (float(k) / (DROPS - 1) - 0.5) * long)
			_drops.set_instance_transform(k + i * DROPS, Transform3D(Basis.IDENTITY, at))
