class_name OrdealLights
extends Ordeal
## What the Ordeals that ask for combos share (step 572): lanterns, the shelled guardians they are for, and the one rule between them:
## **whoever is struck beside a burning lantern takes its light**. A guardian that needs it holds it for `hold` seconds, and a second
## light within that time is the combo. The wrong light is wasted and puts out the one it held. A blow that lands on you there does it to you.

var lanterns: Array[OrdealLantern] = []
var guards: Array[OrdealGuardian] = []
var hold := 9.0
var cracks := 0
var counts := {"lit": 0, "wrong": 0, "cracks": 0, "faded": 0, "hurt": 0, "burnt": 0, "parried": 0}
var _held := {}              ## guardian -> the status it holds alone


func living() -> Array:
	return guards.filter(func(g): return is_instance_valid(g) and not g.is_dead() and not g.is_queued_for_deletion())


func lantern_at(p: Vector3, grow := 0.0) -> OrdealLantern:
	for l in lanterns:
		if l.burning() and l.covers(p, grow):
			return l
	return null


func _begin_lights() -> void:
	cracks = 0
	for k in counts:
		counts[k] = 0
	_held.clear()
	if not player.damaged.is_connected(_on_hurt):
		player.damaged.connect(_on_hurt)


func _add_guard(g: OrdealGuardian, at: Vector3) -> void:
	g.position = at
	ring.add_child(g)
	g.struck.connect(_on_guard_struck)
	g.cracked.connect(_on_cracked)
	guards.append(g)


func _on_guard_struck(g: OrdealGuardian) -> void:
	if state != State.RUN or g.is_done() or g.sealed or g._quiet > 0.0:
		return
	var l := lantern_at(g.global_position, g.hit_radius() * 0.4)
	if l == null:
		return
	l.spend()
	if g.light(player, l.status, hold):
		counts.lit += 1
		Sfx.play("ember_lay", g.global_position + Vector3(0, 1, 0), -3.0)
		return
	counts.wrong += 1
	g.statuses.active.clear()
	g.popup_text("Not %s!" % Enums.STATUS_NAMES[l.status], Color(1.0, 0.55, 0.4), 0.0, 0.4)
	Sfx.play("bell_crack", g.global_position + Vector3(0, 1, 0), -9.0, 1.3)


## Struck beside a lantern, you are the one who takes its light.
func _on_hurt(_who: Combatant, result: Dictionary) -> void:
	if state != State.RUN or result.get("dot", false) or result.get("heal", false) or result.get("hazard", false) or int(result.get("damage", 0)) <= 0:
		return
	counts.hurt += 1
	var l := lantern_at(player.global_position)
	if l == null or result.get("guarded", false):
		return
	counts.burnt += 1
	l.spend()
	player.apply_status(l.status, float(result.damage))


func _on_cracked(_g: OrdealGuardian, _id: StringName) -> void:
	cracks += 1
	counts.cracks += 1
	get_tree().call_group("camera_rig", "add_trauma", 0.35)


## Lanterns fill, and a light that ran out on a guardian says so.
func _tend_lights(delta: float) -> void:
	for l in lanterns:
		l.tick(delta)
	guards = guards.filter(func(g): return is_instance_valid(g) and not g.is_dead() and not g.is_queued_for_deletion())
	var now := {}
	for g in guards:
		var p := g.pair()
		for s in p:
			if g.statuses.has(s):
				now[g] = s
		if _held.has(g) and not now.has(g) and not g.sealed and g._quiet <= 0.0 and not g.is_done():
			counts.faded += 1
			g.popup_text("%s went out" % Enums.STATUS_NAMES[_held[g]], Color(0.7, 0.75, 0.8))
	_held = now


## Seconds left of the light `g` holds.
func light_left(g: OrdealGuardian) -> float:
	for s in g.pair():
		if g.statuses.has(s):
			return float(g.statuses.active[s].timers.max())
	return 0.0


## What to do next, in words: a light that is held comes first, the soonest to go out before the rest.
func _advice() -> String:
	var out := ""
	var least := INF
	for g in living():
		var need: int = g.lacks()
		if need >= 0 and light_left(g) < least:
			least = light_left(g)
			out = "Now strike it beside %s: %d" % [Enums.STATUS_NAMES[need], ceili(least)]
	return out


func _clear_lights() -> void:
	if is_instance_valid(player) and player.damaged.is_connected(_on_hurt):
		player.damaged.disconnect(_on_hurt)
	for t in get_tree().get_nodes_in_group("telegraphs") if is_inside_tree() else []:
		if t is Node3D and t.global_position.distance_to(arena_at) < ring_radius() * 3.0:
			t.queue_free()
	for g in living():
		GroupTactics.release(g, true)
		if g.is_inside_tree():
			RewardFx.burst(ring, g.global_position + Vector3(0, 1, 0), g.tint.lightened(0.3), 18, 4.0, 0.7)
		g.remove_from_group("enemies")
		g.queue_free()
	guards.clear()
	_held.clear()


## The invisible wall round a round floor. `gap`: headings (radians, 0 = south, PI = north) left open.
func _wall(at: Vector3, r: float, gaps: Array = [], floor_too := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.set_meta(Projectile.SHOTS_PASS, true)
	ring.add_child(body)
	if floor_too:
		var flat := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = r + 0.4
		c.height = 2.0
		flat.shape = c
		flat.position.y = -1.0
		body.add_child(flat)
	for i in 24:
		var a := TAU * i / 24.0
		if gaps.any(func(g): return absf(angle_difference(a, g)) < 0.32):
			continue
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(TAU * r / 24.0 + 0.8, 12.0, 0.8)
		cs.shape = s
		cs.position = Vector3(sin(a) * (r + 0.4), 5.0, cos(a) * (r + 0.4))
		cs.rotation.y = a
		body.add_child(cs)
	return body


## The low lit stone behind you that leads out.
func _way_out(at: Vector3, stone: Material, glow := Color(0.35, 0.8, 1.0)) -> void:
	way_out = OrdealTideBell.WayOut.new()
	way_out.talk_range = 1.4
	way_out.position = at
	ring.add_child(way_out)
	BellKit.box(way_out, Vector3(1.9, 0.35, 0.7), stone, Vector3(0, 0.12, 0.35))
	BellKit.box(way_out, Vector3(1.3, 0.06, 0.3), EnvMaterials.flat(Color(0.1, 0.2, 0.26), glow, 1.6), Vector3(0, 0.3, 0.35))
	way_out.used.connect(func(p): if state == State.RUN: leave_asked.emit(p))
