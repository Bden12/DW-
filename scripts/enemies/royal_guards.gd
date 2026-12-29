class_name RoyalGuards
extends RefCounted
## Step 305 (PLAN-region4 R4-09, GDD 08): the moves of the three Royal guards, kept out of enemy.gd.
## Enemy owns the state (`guard` dictionary) and calls `tick` every physics frame and the special
## starters from `_start_special`. Every move is telegraphed (a red AttackTelegraph for its tell).
##   Dawn Lion  `lion_pounce`: a red circle on you, a leap onto it (_begin_travel), a long recovery.
##              Passive glare (`glare_tick`): standing in its sunlit cone 1.5 s heats you (Burn).
##   Tidemoth   `gravity_ring`: red ring under it, then a pull toward the centre, a pulse at the
##              centre and a push out.
##   Starstag   `constellation`: star nodes round you; the lines between them go live in sequence.
## Edge rule (PLAN-region4): nothing here drags or pushes a player off an isle. `safe_step` checks
## the ground `edge_pad` m beyond the next step and the pull or push simply stops there.

const SHIMMER := Color(1.0, 0.82, 0.35)
const MOON := Color(0.7, 0.62, 0.95)
const STAR := Color(0.88, 0.94, 1.0)


# --- Shared ---------------------------------------------------------------------------------------

## Whether there is ground under `p` (a ray down). Tests set `Enemy.ground_probe`.
static func has_ground(e: Enemy, p: Vector3) -> bool:
	if e.ground_probe.is_valid():
		return bool(e.ground_probe.call(p))
	if not e.is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -6.0, 0))
	q.exclude = [e.get_rid()]
	return not e.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## True when moving `who` along `dir` (flat) at `speed` keeps it `pad` m clear of an edge.
static func safe_step(e: Enemy, who: Node3D, dir: Vector3, speed: float, pad: float) -> bool:
	var d := Vector3(dir.x, 0, dir.z)
	if d.length() < 0.01:
		return true
	var p := who.global_position + d.normalized() * (speed * 0.25 + pad)
	return has_ground(e, p)


## A flat translucent disc that fades after `secs` (the moon swirl, a live line).
static func _flat(parent: Node, at: Vector3, size: Vector3, rot_y: float, color: Color, secs: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	parent.add_child(m)
	m.global_position = at
	m.rotation.y = rot_y
	var tw := m.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, secs)
	tw.tween_callback(m.queue_free)
	return m


static func _damage(e: Enemy, pc: Combatant, mult: float, elem: Enums.Element) -> void:
	e._deal(pc, DamageCalc.unblockable(e.stats.strength * e.dmg_mult * mult, pc.stats.spirit,
		pc.stats.get_res(e._special_elem(elem))), false)


## Drops every move in progress (a stun, or a death).
static func cancel(e: Enemy) -> void:
	var c: Dictionary = e.guard.get("const", {})
	for n in c.get("nodes", []):
		if is_instance_valid(n):
			n.queue_free()
	for t in c.get("tells", []):
		if is_instance_valid(t):
			t.queue_free()
	e.guard.erase("const")
	e.guard.erase("ring")


## Called every physics frame while the profile has guard moves.
static func tick(e: Enemy, delta: float) -> void:
	if e.is_dead():
		cancel(e)
		return
	if e.profile.has("glare_range"):
		glare_tick(e, delta)
	if e.guard.has("ring"):
		_ring_tick(e, delta)
	if e.guard.has("const"):
		_const_tick(e, delta)


# --- Dawn Lion ------------------------------------------------------------------------------------

## The glare: you inside its sunlit cone (glare_range m, glare_half degrees either side of where it
## faces, with a clear line) heat up; at glare_time s you Burn. Out of the cone the heat fades
## (glare_decay x as fast). A shimmer on you and a hum say so before the Burn lands.
static func glare_tick(e: Enemy, delta: float) -> void:
	if e._dormant() or e._state == Enemy.State.DAZED or not e.is_inside_tree():
		return
	var heat: Dictionary = e.guard.get_or_add("heat", {})
	var fwd := e.forward()
	fwd.y = 0.0
	fwd = fwd.normalized()
	var rng_m := float(e.profile.glare_range) * e.scale.x
	var half := deg_to_rad(float(e.profile.glare_half))
	for pc in e._players_where(func(_p): return true):
		var id: int = pc.get_instance_id()
		var d: Vector3 = pc.global_position - e.global_position
		d.y = 0.0
		var inside: bool = d.length() <= rng_m and (d.length() < 0.6 or fwd.angle_to(d.normalized()) <= half) \
			and e._clear_line(pc)
		var t: float = float(heat.get(id, 0.0))
		if inside:
			var before := t
			t += delta
			if before < 0.3 and t >= 0.3:
				Sfx.play("glare_hum", pc.global_position + Vector3(0, 1.0, 0), -6.0)
			if int(before / 0.35) != int(t / 0.35) and t >= 0.3:
				ImpactFx.burst(e.get_parent(), pc.global_position + Vector3(0, 0.15, 0), Vector3.UP, SHIMMER, 4)
			if t >= float(e.profile.glare_time):
				t = 0.0
				pc.apply_status(Enums.Status.BURN, 0.0, true)
				Enemy.glare_burns += 1
				Sfx.play("glare_burn", pc.global_position + Vector3(0, 1.0, 0), -2.0)
		else:
			t = maxf(t - delta * float(e.profile.glare_decay), 0.0)
		heat[id] = t


## Pounce: it crouches while a red circle fills on you (stopped short of walls and any edge), then
## leaps onto it. The landing hurts the circle (Fire, unblockable) and Burns; a long recovery follows.
static func lion_pounce(e: Enemy, tell: float) -> void:
	var from := e.global_position
	var to: Vector3 = e._circle_spot(tell) - from
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.01 else e.forward()
	var reach := minf(to.length(), float(e.profile.pounce_range) * e.scale.x)
	var wall := e._wall_ahead(from, dir, reach)
	if not wall.is_empty():
		var w: Vector3 = wall.position
		reach = maxf(Vector2(w.x - from.x, w.z - from.z).length() - 0.8, 0.0)
	while reach > 0.5 and not has_ground(e, from + dir * reach):   # never leap off an isle
		reach -= 0.5
	var land := from + dir * reach
	land.y = e.target.global_position.y
	tell = e._book_tell(tell, land)
	if tell < 0.0:
		return
	var flight := minf(float(e.profile.pounce_flight), tell * 0.5)
	var rad := float(e.profile.pounce_radius) * e.scale.x
	e.face(dir, 1.0, 1000.0)
	var t := AttackTelegraph.circle(e.get_parent(), land, rad, tell)
	var e_ref: WeakRef = weakref(e)   # it can die, and be freed, before the circle fills
	t.landed.connect(func(center: Vector3, radius: float):
		var lion := e_ref.get_ref() as Enemy
		if lion != null:
			_on_pounce(lion, center, radius))
	e.animate("dl_crouch", tell - flight)
	Sfx.play("lion_roar", from + Vector3(0, 0.9, 0), -2.0, e.size_pitch())
	e._timer = maxf(tell - flight, 0.05)
	e._queued = func():
		Enemy.lion_pounces += 1
		e._begin_travel(dir, reach, maxf(reach, 0.1) / flight, "dl_leap", 0.0, Callable(), Enemy.State.RECOVER,
			float(e.profile.pounce_recover) * e._recover_mult(), "dl_land")


static func _on_pounce(e: Enemy, center: Vector3, radius: float) -> void:
	if not e.is_inside_tree() or e.is_dead() or e._state == Enemy.State.DAZED:
		return
	e.get_tree().call_group("camera_rig", "add_trauma", 0.4)
	Sfx.play("lion_pounce", center + Vector3(0, 0.3, 0))
	ImpactFx.burst(e.get_parent(), center + Vector3(0, 0.2, 0), Vector3.UP, SHIMMER, 10)
	for pc in e._players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, center, radius, p.telegraph_margin())):
		_damage(e, pc, float(e.profile.pounce_mult), Enums.Element.FIRE)
		if not pc.is_dead():
			pc.apply_status(Enums.Status.BURN, 0.0, true)


# --- Tidemoth -------------------------------------------------------------------------------------

## The gravity ring: a red ring fills under it (the tell), then for pull_time s everyone in the ring
## is drawn toward its centre (pull_speed, stopping pull_stop m from it), then a pulse hurts the
## centre (core_radius) and a push throws everyone in the ring outward for push_time s.
## Pulls and pushes stop at an edge (safe_step), so the ring never takes you off an isle.
static func gravity_ring(e: Enemy, tell: float) -> void:
	var c := e.global_position
	c.y = e.target.global_position.y if is_instance_valid(e.target) else c.y
	var r := float(e.profile.ring_radius) * e.scale.x
	var pulse := tell + float(e.profile.pull_time)
	tell = e._book(tell, [[pulse, pulse + 0.03]], [[0.0, tell, c, 1], [tell, pulse, c, 1]])
	if tell < 0.0:
		return
	e.face(e.to_dir_or_forward(e.target), 1.0, 1000.0)
	AttackTelegraph.circle(e.get_parent(), c, r, tell)
	e.animate("td_pulse", tell)
	Sfx.play("moth_hum", c + Vector3(0, 1.0, 0), -2.0, e.size_pitch())
	e._state = Enemy.State.SPECIAL
	e._timer = tell
	e._stop()
	e._queued = func():
		if e.is_dead() or not e.is_inside_tree():
			return
		Enemy.moth_rings += 1
		e.guard["ring"] = {"c": c, "r": r, "phase": "pull", "left": float(e.profile.pull_time), "swirl": 0.0}
		var inner := AttackTelegraph.circle(e.get_parent(), c, float(e.profile.core_radius) * e.scale.x, float(e.profile.pull_time))
		e.guard["ring"]["inner"] = inner
		_flat(e.get_parent(), c + Vector3(0, 0.06, 0), Vector3(r * 2.0, 0.02, r * 2.0), 0.0, MOON,
			float(e.profile.pull_time) + float(e.profile.push_time))
		e.animate("td_pull", float(e.profile.pull_time))
		e._state = Enemy.State.SPECIAL
		e._timer = float(e.profile.pull_time) + float(e.profile.push_time)
		e._queued = func():
			e._state = Enemy.State.RECOVER
			e._timer = float(e.profile.ring_recover) * e._recover_mult()
			e.animate("td_rest", e._timer)


static func _ring_tick(e: Enemy, delta: float) -> void:
	var g: Dictionary = e.guard.ring
	g.left -= delta
	var pad := float(e.profile.edge_pad)
	var inside := e._players_where(func(p):
		var d: Vector3 = p.global_position - g.c
		d.y = 0.0
		return d.length() <= g.r)
	if g.phase == "pull":
		var stop := float(e.profile.pull_stop)
		for pc in inside:
			var d: Vector3 = g.c - pc.global_position
			d.y = 0.0
			if d.length() > stop and pc.has_method("shove") and safe_step(e, pc, d, float(e.profile.pull_speed), pad):
				pc.shove(d.normalized() * float(e.profile.pull_speed))
		if g.left <= 0.0:
			g.phase = "push"
			g.left = float(e.profile.push_time)
			Sfx.play("moth_pulse", g.c + Vector3(0, 0.4, 0))
			e.get_tree().call_group("camera_rig", "add_trauma", 0.3)
			ImpactFx.burst(e.get_parent(), g.c + Vector3(0, 0.3, 0), Vector3.UP, MOON, 12)
			var core := float(e.profile.core_radius) * e.scale.x
			for pc in e._players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, g.c, core, p.telegraph_margin())):
				_damage(e, pc, float(e.profile.core_mult), Enums.Element.WATER)
	else:
		for pc in inside:
			var d: Vector3 = pc.global_position - g.c
			d.y = 0.0
			var dir := d.normalized() if d.length() > 0.1 else Vector3.RIGHT
			if pc.has_method("shove") and safe_step(e, pc, dir, float(e.profile.push_speed), pad):
				pc.shove(dir * float(e.profile.push_speed))
		if g.left <= 0.0:
			e.guard.erase("ring")


# --- Starstag -------------------------------------------------------------------------------------

## The constellation: node_count star nodes grow round you (node_radius m out, pulled in from any
## edge), then the lines between them go live one after another: each line shows a red lane for
## line_tell s, goes live for line_live s (a low line: jump it) and hurts whoever is on it (Thunder
## + Shock, once). Break a node (blow, shot, hook) and the lines to it go dark.
static func constellation(e: Enemy, tell: float) -> void:
	var around: Vector3 = e.target.global_position
	var n := int(e.profile.node_count) + (1 if e.extra_star else 0)   # its dim star came up (step 580)
	var beat := float(e.profile.line_tell) + float(e.profile.line_live)
	var hits: Array = []
	for i in n:   # each line as it goes live
		var live := tell + beat * i + float(e.profile.line_tell)
		hits.append([live, live + 0.03 * (i + 1)])
	tell = e._book(tell, hits, [[tell, tell + beat * n, Vector3.INF, 1]])
	if tell < 0.0:
		return
	e.extra_star = false
	var a0 := e.rng.randf() * TAU
	var nodes: Array = []
	for i in n:
		var ang := a0 + TAU * float(i) / float(n)
		var r := float(e.profile.node_radius)
		var p := around
		while r > 1.5:
			p = around + Vector3(cos(ang), 0, sin(ang)) * r
			var wall := e._wall_ahead(around, p - around, r)
			if wall.is_empty() and has_ground(e, p) and has_ground(e, p + (p - around).normalized() * float(e.profile.edge_pad)):
				break
			r -= 0.75
		if r <= 1.5:
			continue
		var node := StarNode.new()
		e.get_parent().add_child(node)
		node.global_position = Vector3(p.x, around.y, p.z)
		nodes.append(node)
	e.face(e.to_dir_or_forward(e.target), 1.0, 1000.0)
	e.animate("ss_link", tell)
	Sfx.play("stag_call", e.global_position + Vector3(0, 1.2, 0), -2.0, e.size_pitch())
	e._state = Enemy.State.SPECIAL
	e._stop()
	if nodes.size() < 2:
		for nd in nodes:
			nd.queue_free()
		e._timer = tell * 0.5
		return
	var pairs: Array = []
	for i in nodes.size():
		var j := (i + 1) % nodes.size()
		if nodes.size() == 2 and i == 1:
			break
		pairs.append([i, j])
	var lt := float(e.profile.line_tell)
	var ll := float(e.profile.line_live)
	e._timer = tell + pairs.size() * (lt + ll)
	e.guard["const"] = {"nodes": nodes, "pairs": pairs, "i": 0, "phase": "plant", "left": tell, "tells": [], "hit": []}
	e._queued = func():
		cancel_nodes_later(e)
		e._state = Enemy.State.RECOVER
		e._timer = float(e.profile.line_recover) * e._recover_mult()
		e.animate("ss_rest", e._timer)


## After the last line the nodes fade (unless broken already).
static func cancel_nodes_later(e: Enemy) -> void:
	var c: Dictionary = e.guard.get("const", {})
	e.guard.erase("const")
	for n in c.get("nodes", []):
		if is_instance_valid(n):
			n.get_tree().create_timer(1.2).timeout.connect(n.queue_free)


static func _line_ends(c: Dictionary, k: int) -> Array:
	var pr: Array = c.pairs[k]
	var a = c.nodes[pr[0]]   # untyped: a broken node may already be freed
	var b = c.nodes[pr[1]]
	if not is_instance_valid(a) or not is_instance_valid(b) or a.is_broken or b.is_broken:
		return []
	return [a.tip(), b.tip()]


static func _const_tick(e: Enemy, delta: float) -> void:
	var c: Dictionary = e.guard["const"]
	c.left -= delta
	if c.left > 0.0:
		return
	var lt := float(e.profile.line_tell)
	var ll := float(e.profile.line_live)
	match c.phase:
		"plant":
			c.phase = "tell"
			_begin_line(e, c, lt)
		"tell":
			c.phase = "live"
			c.left = ll
			var ends := _line_ends(c, c.i)
			if not ends.is_empty():
				var a: Vector3 = ends[0]
				var b: Vector3 = ends[1]
				var d := b - a
				d.y = 0.0
				var dir := d.normalized()
				Sfx.play("constellation_zap", a, -2.0)
				_flat(e.get_parent(), (a + b) * 0.5 + Vector3(0, 0.35, 0), Vector3(float(e.profile.line_width), 0.12, d.length()),
					atan2(-dir.x, -dir.z) + PI, STAR, ll + 0.2)
				for pc in e._players_where(func(p): return AttackTelegraph.point_in_line(p.global_position, a, dir, d.length(),
						float(e.profile.line_width), p.telegraph_margin()) and not _airborne(p, a.y)):
					_damage(e, pc, float(e.profile.line_mult), Enums.Element.THUNDER)
					if not pc.is_dead():
						Enemy.shock_player(pc, 1)
		"live":
			c.i += 1
			if c.i >= c.pairs.size():
				c.left = 1e9   # the move's own timer ends it
				c.phase = "done"
			else:
				c.phase = "tell"
				_begin_line(e, c, lt)


static func _begin_line(e: Enemy, c: Dictionary, lt: float) -> void:
	c.left = lt
	var ends := _line_ends(c, c.i)
	if ends.is_empty():
		return
	var a: Vector3 = ends[0]
	var b: Vector3 = ends[1]
	var d := b - a
	d.y = 0.0
	c.tells.append(AttackTelegraph.line(e.get_parent(), a, d.normalized(), d.length(), float(e.profile.line_width), lt))
	Sfx.play("star_node_charge", a, -4.0)


## A low line passes under a jump: standing higher than 0.6 m above the line's floor clears it.
static func _airborne(p: Node3D, floor_y: float) -> bool:
	return p.global_position.y - (floor_y - StarNode.HEIGHT) > 0.6
