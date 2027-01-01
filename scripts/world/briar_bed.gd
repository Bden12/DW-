class_name BriarBed
extends Node3D
## What the Thornwarden's room does by itself (step 680, playtest 6 row B6; GDD 18 "The boss arena standard"): the Hollow's own hazards, on the
## room's clock from the start of the fight, also while he is open. The Hollow builds it (BlightrootHollow, room `B`); he finds it by TAG and drives it
## (`run`), so nothing moves when the fight is over or held. He fights without it too.
##   BRIAR  a red strip from wall to wall through where you stand, then thorns race down it. Step off it, or hop the front. The next one runs
##          the other way across. When he is open one comes through him, on the side you stand (`call_through`).
##   HEDGE  (from half health) a briar leaves root clumps standing in its wake: they stop you, shots and his charge, never a walker's way out
##          (GAP between them), and wither by themselves.
##   BULBS  three rot bulbs. A burst beside him rots his bark (`Thornwarden.bulb_burst`) and withers the clumps in its reach.
## Rules as every floor hazard's: the whole warning on every mode, players only, a share of max HP. A bound player isn't cut: his roots never feed the room.

const TAG := &"briar_bed"
const BULB_AT := [Vector3(-8.5, 0, -6.0), Vector3(8.5, 0, -6.0), Vector3(0, 0, 9.0)]
const BULB_HINT := "Rot bulb\nBurst it beside the warden"
const FRONT := 3.0               # m of thorns up at once: the live part
const LOW := LaserHazard.LOW_H   # feet higher than this are over it
const SPIKE_STEP := 0.45
const CLUMP_STEP := 4.4          # m from one root clump to the next
const CLUMP_R := 0.95
const CLUMP_H := 2.6
const CLUMP_WALL := 3.5          # they keep this far off the walls, so there is always a way round
const CLUMP_CLEAR := 2.4         # and off whoever stands there
const CLUMP_CLEAR_HIM := 5.0     # and off him: no hedge between you and an opening
const RED := Color(1.0, 0.1, 0.06, 0.42)

var half := Vector2(17.5, 17.5)
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var quiet := false                    # tests and pictures: none starts by itself
var briars: Array[Dictionary] = []    # {node, spikes, strip, mark, from, dir, len, t, run, live, hit, next, hedge}
var clumps: Array[Dictionary] = []    # {node, left}
var bulbs: Array[RotBulb] = []
var ran := 0                          # tests and the bot
var hits := 0
var raised := 0
var _next := Tuning.TW_BRIAR_FIRST
var _down := true                     # the next one runs north to south
var _flip := 1.0


static func build(parent: Node, at: Vector3, p_half: Vector2, p_mode: Enums.Mode) -> BriarBed:
	var b := BriarBed.new()
	b.half = p_half
	b.mode = p_mode
	b.position = Vector3(at.x, 0, at.z)
	b.add_to_group(TAG)
	parent.add_child(b)
	return b


func _ready() -> void:
	overload = OverloadLadder.of(self)
	for at: Vector3 in BULB_AT:
		var r := RotBulb.new()
		r.mode = mode
		r.hint = BULB_HINT
		r.position = at
		add_child(r)
		r.burst_done.connect(_bulb_burst)
		bulbs.append(r)


# --- The clock -------------------------------------------------------------------------------------------

## One step of `delta` s (his own; his fall slows it). `grown`: half health is past, briars leave a hedge. `busy` holds the next one back.
func run(delta: float, who: Enemy, aim: Vector3, grown := false, busy := false) -> void:
	_move(delta, who)
	_wither(delta)
	_next -= delta
	if quiet or _next > 0.0 or busy or not briars.is_empty() or red_on(aim) >= Tuning.TW_BRIAR_RED:
		return
	_flip = -_flip
	_send(_down, aim, _flip, grown)
	_down = not _down
	_next = Tuning.TW_BRIAR_WARN + 2.0 * maxf(half.x, half.y) / Tuning.TW_BRIAR_SPEED \
		+ float(Tuning.TW_BRIAR_REST[1 if grown else 0]) * FloorHazard.dead_mult(mode)


## He is open at `through`: one runs through him, along the way that passes nearest `aim` and in from the nearer wall. What still only warned gives way.
## One already running that will still be passing him (`reach` = how wide he stands) when the new one comes up is the opening's own: two that cross
## in a corner left no side to hit him from (step 695).
func call_through(through: Vector3, aim: Vector3, grown := false, reach := 0.0) -> void:
	for k in range(briars.size() - 1, -1, -1):
		if not briars[k].live:
			_end(k)
	if briars.any(func(b): return _passes(b, through, reach, Tuning.TW_BRIAR_WARN)):
		_next = Tuning.TW_BRIAR_WARN + float(Tuning.TW_BRIAR_REST[1 if grown else 0]) * 0.5
		return
	var off := aim - through
	var down := absf(off.x) <= absf(off.z)
	var at := through - global_position
	var side := at.z if down else at.x
	_send(down, through, 1.0 if side < 0.0 else -1.0, grown)
	_next = Tuning.TW_BRIAR_WARN + float(Tuning.TW_BRIAR_REST[1 if grown else 0]) * 0.5


## Will live briar `b` still be up within `reach` of `at`, `later` s from now?
func _passes(b: Dictionary, at: Vector3, reach: float, later: float) -> bool:
	var rel := at - (b.from as Vector3)
	var along := rel.dot(b.dir)
	var aside := Vector2(rel.x - b.dir.x * along, rel.z - b.dir.z * along).length()
	return aside <= reach + Tuning.TW_BRIAR_WIDTH * 0.5 and minf(b.run + Tuning.TW_BRIAR_SPEED * later, b.len + FRONT) - FRONT < minf(along + reach, b.len)


## Red marks on `p`: his own and his Elites'.
func red_on(p: Vector3) -> int:
	var n := 0
	for m in get_tree().get_nodes_in_group(AttackTelegraph.GROUP) if is_inside_tree() else []:
		if m is AttackTelegraph and not m.is_queued_for_deletion() and m.is_danger() and AttackTelegraph.inside(m.outline(), p, 0.0):
			n += 1
	return n


## What is on the floor for ArenaStandard: a strip that warns, or the part of it that is up.
func shapes() -> Array:
	var out := []
	for b in briars:
		var a: Vector3 = b.from
		var z: Vector3 = b.from + b.dir * b.len
		if b.live:
			a = b.from + b.dir * maxf(b.run - FRONT, 0.0)
			z = b.from + b.dir * minf(b.run, b.len)
		out.append({"key": b.node, "a": a, "b": z, "w": Tuning.TW_BRIAR_WIDTH, "live": b.live})
	return out


# --- Briars ------------------------------------------------------------------------------------------------

func _send(down: bool, through: Vector3, way: float, hedge: bool) -> void:
	var at := through - global_position
	var lim := (half.x if down else half.y) - Tuning.TW_BRIAR_WIDTH * 0.5
	var long := half.y if down else half.x
	var across := clampf(at.x if down else at.z, -lim, lim)
	var dir := Vector3(0, 0, way) if down else Vector3(way, 0, 0)
	var from := global_position + (Vector3(across, 0, 0) if down else Vector3(0, 0, across)) - dir * long
	var n := Node3D.new()
	n.position = from - global_position
	n.rotation.y = atan2(dir.x, dir.z)   # its +z runs down the strip
	add_child(n)
	var strip := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(Tuning.TW_BRIAR_WIDTH, 0.02, 1.0)
	strip.mesh = q
	strip.material_override = _red()
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.visible = false
	n.add_child(strip)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _spike()
	mm.instance_count = ceili(long * 2.0 / SPIKE_STEP) * 2
	mm.custom_aabb = AABB(Vector3(-2, -1, 0), Vector3(4, 3, long * 2.0))
	var spikes := MultiMeshInstance3D.new()
	spikes.multimesh = mm
	n.add_child(spikes)
	var mark := AttackTelegraph.line(get_parent(), from, dir, long * 2.0, Tuning.TW_BRIAR_WIDTH, Tuning.TW_BRIAR_WARN)
	mark.parry_cue = false
	mark.set_process(false)       # it fills at the room's pace
	briars.append({"node": n, "spikes": mm, "strip": strip, "mark": mark, "from": from, "dir": dir, "len": long * 2.0, "t": 0.0, "run": 0.0,
		"live": false, "hit": [], "hedge": hedge, "next": CLUMP_WALL})
	_pose(briars.back())
	ran += 1
	Sfx.play("roots_creak", from.lerp(through, 0.6), 0.0, 1.1)


func _move(delta: float, who: Enemy) -> void:
	for k in range(briars.size() - 1, -1, -1):
		var b := briars[k]
		b.t += delta
		if is_instance_valid(b.mark) and not b.mark.is_queued_for_deletion():
			b.mark._process(delta)
		if b.t < Tuning.TW_BRIAR_WARN:
			continue
		if not b.live:
			b.live = true
			Sfx.play("roots_snap", b.from + b.dir * 3.0, 1.0, 0.8)
		var was: float = b.run
		b.run += Tuning.TW_BRIAR_SPEED * delta
		for p: PlayerController in _players():
			if p in b.hit or p.global_position.y > global_position.y + LOW or p.statuses.has(Enums.Status.BIND):
				continue
			var tail := maxf(was - FRONT, 0.0)
			if AttackTelegraph.point_in_line(p.global_position, b.from + b.dir * tail, b.dir, minf(b.run, b.len) - tail, Tuning.TW_BRIAR_WIDTH, p.telegraph_margin()):
				b.hit.append(p)
				_hurt(p)
		while b.hedge and b.run - FRONT >= b.next and b.next <= b.len - CLUMP_WALL:
			_raise(b.from + b.dir * b.next, who)
			b.next += CLUMP_STEP
		if b.run >= b.len + FRONT:
			_end(k)
		else:
			_pose(b)


func _hurt(p: PlayerController) -> void:
	var dmg := FloorHazard.damage_for(p, Tuning.TW_BRIAR_SHARE * FloorHazard.share_mult(mode, overload), Enums.Element.GROUND)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	hits += 1


func _players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return p is PlayerController and not p.is_dead()) if is_inside_tree() else []


func _end(k: int) -> void:
	var b := briars[k]
	if is_instance_valid(b.mark):
		b.mark.queue_free()
	(b.node as Node3D).queue_free()
	briars.remove_at(k)


## The strip ahead of the front stays red; behind it the thorns stand for FRONT metres and sink.
func _pose(b: Dictionary) -> void:
	var left: float = b.len - b.run
	var strip: MeshInstance3D = b.strip
	strip.visible = b.live and left > 0.05
	if strip.visible:
		strip.scale.z = left
		strip.position = Vector3(0, 0.04, b.run + left * 0.5)
	var mm: MultiMesh = b.spikes
	for i in mm.instance_count:
		var z := (i / 2 + 0.5) * SPIKE_STEP
		var back: float = b.run - z      # how far the front is past it
		var up := smoothstep(0.0, 0.5, back) * (1.0 - smoothstep(FRONT - 0.7, FRONT, back)) if b.live else 0.0
		if up <= 0.0:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -1, z)))
			continue
		var s := 1.0 if i % 2 == 0 else -1.0
		var wob := sin(i * 12.9898) * 0.5
		var turn := Basis(Vector3.UP, wob * 2.0) * Basis(Vector3.BACK, -s * 0.35 + wob * 0.4) * Basis(Vector3.RIGHT, 0.45)
		mm.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(1.0, up * (1.0 + wob * 0.5), 1.0)), Vector3(s * (0.35 + 0.35 * absf(wob)), -0.05, z)))


static var _spike_mesh: Mesh
static var _red_mat: StandardMaterial3D
static var _clump_mesh: Mesh


## One thorn: a stem hooked over at the top.
static func _spike() -> Mesh:
	if _spike_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		RootPillar._tube(st, [Vector3(0, -0.1, 0), Vector3(0.05, 0.4, 0.02), Vector3(0.03, 0.75, 0.1)], [0.26, 0.21, 0.15], 6, false)
		st.generate_normals()
		st.set_material(EnvMaterials.bark(Color(0.36, 0.2, 0.13)))
		var mesh := st.commit()
		var tip := SurfaceTool.new()   # pale, so the front reads on the dark floor
		tip.begin(Mesh.PRIMITIVE_TRIANGLES)
		RootPillar._tube(tip, [Vector3(0.03, 0.75, 0.1), Vector3(0.02, 1.15, 0.28), Vector3(0, 1.4, 0.62)], [0.15, 0.1, 0.01], 6, false)
		tip.generate_normals()
		tip.set_material(EnvMaterials.flat(Color(0.86, 0.74, 0.5)))
		_spike_mesh = tip.commit(mesh)
	return _spike_mesh


static func _red() -> StandardMaterial3D:
	if _red_mat == null:
		_red_mat = StandardMaterial3D.new()
		_red_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_red_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_red_mat.albedo_color = Color(SignalPalette.map_signal(AttackTelegraph.DANGER), RED.a)
	return _red_mat


# --- The hedge -----------------------------------------------------------------------------------------------

func _raise(at: Vector3, who: Enemy) -> void:
	if clumps.size() >= Tuning.TW_HEDGE_MOST or (is_instance_valid(who) and _flat(at - who.global_position) < CLUMP_CLEAR_HIM):
		return
	for g in ["players", "enemies"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and _flat(at - n.global_position) < CLUMP_CLEAR:
				return
	if bulbs.any(func(r): return _flat(at - r.global_position) < CLUMP_CLEAR) or clumps.any(func(c): return _flat(at - c.node.global_position) < CLUMP_R * 4.0):
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = CLUMP_R
	cyl.height = CLUMP_H
	shape.shape = cyl
	shape.position.y = CLUMP_H * 0.5
	body.add_child(shape)
	var look := MeshInstance3D.new()
	look.mesh = _clump()
	look.rotation.y = raised * 1.7
	body.add_child(look)
	body.position = at - global_position
	add_child(body)
	if is_instance_valid(who):
		who.add_collision_exception_with(body)   # his own roots: he wades through, and only a charge tangles in them (Thornwarden)
	clumps.append({"node": body, "look": look, "left": Tuning.TW_HEDGE_LIFE, "age": 0.0})
	raised += 1
	_stand(clumps.back())


static func _clump() -> Mesh:
	if _clump_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 7:
			var a := TAU * i / 7.0
			var pts := []
			var radii := []
			for j in 8:
				var k := j / 7.0
				var b := a + k * (1.9 if i % 2 == 0 else -1.6)
				var out := CLUMP_R * (1.0 - 0.45 * sin(k * PI)) * (1.0 if k < 0.9 else 0.7)
				pts.append(Vector3(sin(b) * out, -0.2 + (CLUMP_H + 0.5 * sin(i * 2.1)) * k, cos(b) * out))
				radii.append(lerpf(0.27, 0.05, k))
				if j in [2, 4, 5]:   # a thorn, outward
					var p: Vector3 = pts.back()
					var o := Vector3(sin(b), 0.35, cos(b))
					RootPillar._tube(st, [p, p + o * 0.42], [0.09, 0.005], 4, false)
			RootPillar._tube(st, pts, radii, 6, true)
		st.generate_normals()
		st.set_material(EnvMaterials.bark(Color(0.3, 0.2, 0.13)))
		_clump_mesh = st.commit()
	return _clump_mesh


func _wither(delta: float) -> void:
	for k in range(clumps.size() - 1, -1, -1):
		var c := clumps[k]
		c.left -= delta
		c.age += delta
		_stand(c)
		if c.left <= 0.0:
			(c.node as Node3D).queue_free()
			clumps.remove_at(k)


func _stand(c: Dictionary) -> void:
	(c.look as Node3D).scale.y = clampf(minf(c.age / 0.25, c.left / 0.6), 0.03, 1.0)


## The clump his body would meet at `at` (m out: his radius), or -1.
func clump_at(at: Vector3, reach: float) -> int:
	for k in clumps.size():
		if _flat(at - clumps[k].node.global_position) <= CLUMP_R + reach:
			return k
	return -1


func smash_clump(k: int) -> void:
	var at: Vector3 = clumps[k].node.global_position
	(clumps[k].node as Node3D).queue_free()
	clumps.remove_at(k)
	Sfx.play("roots_snap", at, 4.0, 0.7)
	ImpactFx.burst(get_parent(), at + Vector3(0, 1.0, 0), Vector3.UP, Color(0.4, 0.28, 0.18), 14)


# --- The bulbs -----------------------------------------------------------------------------------------------

## The first whole bulb within `reach` of `at`, or null.
func bulb_at(at: Vector3, reach: float) -> RotBulb:
	for r in bulbs:
		if r.state != RotBulb.State.SPENT and _flat(at - r.global_position) <= reach:
			return r
	return null


func _bulb_burst(r: RotBulb) -> void:
	for c in clumps:
		if _flat(c.node.global_position - r.global_position) <= Tuning.ROT_BULB_REACH:
			c.left = minf(c.left, 0.5)
	for e in get_tree().get_nodes_in_group("enemies") if is_inside_tree() else []:
		if e is Thornwarden:
			e.bulb_burst(r)


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Asleep, its clock back at the start and the bulbs whole: the fight is over, or a new try begins.
func rest() -> void:
	for k in range(briars.size() - 1, -1, -1):
		_end(k)
	for c in clumps:
		(c.node as Node3D).queue_free()
	clumps.clear()
	for r in bulbs:
		if is_instance_valid(r):
			r.restore()
	_next = Tuning.TW_BRIAR_FIRST
	_down = true
	_flip = 1.0
