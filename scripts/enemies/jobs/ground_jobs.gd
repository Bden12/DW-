extends RefCounted
## Jobs that shape the ground (step 580): Gust, Churn, Thorns, Pour, Slack, DimStar. See KindJob and JobGround.


## It rears and beats a wind down a lane: FAR m along it, towards open ground. Guard into it and the wind throws it back. The
## Sporewing's carries poison clouds along; the Aurorawing's stays as a slipstream that quickens whoever runs with it.
class Gust extends KindJob:
	const LONG := 9.0
	const WIDE := 2.4
	const FAR := 2.5
	var tell := 1.0
	var from := Vector3.ZERO
	var dir := Vector3.FORWARD

	func ready_to() -> bool:
		var to := flat_to(pc.global_position)
		return to.length() > 2.0 and to.length() < LONG - 1.0 and e._clear_line(pc) and push_room(e, pc, to, FAR) >= 1.0

	func start() -> bool:
		tell = book_push(1.0)
		if tell < 0.0:
			return false
		lead = tell
		from = e.global_position
		dir = flat_to(pc.global_position).normalized()
		nodes.append(AttackTelegraph.line(e.get_parent(), Vector3(from.x, pc.global_position.y, from.z), dir, LONG, WIDE, tell, WHITE))
		beat = true
		e.animate("jb_gust", tell)
		say("whoosh_heavy", -8.0, 0.7)
		return true

	func step(_to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		e.face(dir, dt, 12.0)
		if t < tell:
			return true
		_blow()
		return false

	func _blow() -> void:
		Sfx.play("whoosh_heavy", from + dir * 2.0 + Vector3(0, 1, 0), -1.0, 0.85)
		_streaks()
		var back := false
		for p in e._players_where(func(q): return AttackTelegraph.point_in_line(q.global_position, from, dir, LONG, WIDE, q.telegraph_margin())):
			if p.guarding:
				back = true
			elif not data.get("stream", false):
				push(e, p, dir, FAR)
		if data.get("clouds", false):
			for f in FieldEffect.live_fields(e.get_tree()):
				if f.kind == Enums.Status.POISON and AttackTelegraph.point_in_line(f.global_position, from, dir, LONG, WIDE, f.radius):
					var go: Vector3 = dir * (-3.0 if back else 3.0)
					if RoyalGuards.has_ground(e, f.global_position + go):
						f.create_tween().tween_property(f, "global_position", f.global_position + go, 0.6).set_ease(Tween.EASE_OUT)
		if back:
			e._knock = -dir * 1.6 if RoyalGuards.has_ground(e, e.global_position - dir * 2.4) else Vector3.ZERO
			e.caught_out(Tuning.JOB_OPEN, "Blown back!")
		elif data.get("stream", false):
			JobGround.put(e.get_parent(), Vector3(from.x, pc.global_position.y, from.z), "stream", WIDE * 0.5, 2.5, e.mode, dir, LONG)

	## White streaks that run down the lane.
	func _streaks() -> void:
		var side := dir.cross(Vector3.UP)
		for i in 9:
			var m := RoyalGuards._flat(e.get_parent(), from + dir * e.rng.randf_range(0.5, 3.0) + side * e.rng.randf_range(-1.0, 1.0) * WIDE * 0.5 + Vector3(0, e.rng.randf_range(0.3, 1.5), 0),
				Vector3(0.05, 0.02, e.rng.randf_range(1.2, 2.4)), atan2(-dir.x, -dir.z), WHITE, 0.45)
			m.create_tween().tween_property(m, "global_position", m.global_position + dir * 5.0, 0.45).set_ease(Tween.EASE_OUT)


## Under the ground with its fin showing it rings you and leaves soft mud (the Cloudmaw: puffs of cloud you can jump off).
## Strike the fin, or land a jump on it, and it flips onto its back.
class Churn extends KindJob:
	const MOST := 4.0
	const EVERY := 0.8
	var fin: JobProp
	var _drop := 0.4
	var _in_air := false

	func ready_to() -> bool:
		return e.buried and flat_to(pc.global_position).length() < 8.0

	func start() -> bool:
		fin = JobProp.put(e.get_parent(), e.global_position, "", pc, 1, 0.55, 1.0, MOST + 1.0)
		fin.sound = "strike_wood"
		fin.break_sound = "mud_surface"
		var m := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.75, 0.6, 0.1)
		prism.left_to_right = 0.85
		m.mesh = prism
		m.material_override = EnvMaterials.flat(Color(0.82, 0.86, 1.0) if data.ground == "cloud" else Color(0.55, 0.4, 0.24))
		m.rotation.y = PI * 0.5
		m.position.y = 0.3
		fin.look.add_child(m)
		fin.popped = _flip
		nodes.append(fin)
		say("mud_surge", -8.0, 1.2)
		return true

	func step(to: Vector3, dist: float, dt: float) -> bool:
		t += dt
		e.face(to, dt, e._turn())
		e._ripple_step(dt)
		e._circle(to, dist, 3.0, float(e.profile.under_speed) / maxf(e.move_speed, 0.1))
		if not is_instance_valid(fin):
			return false
		fin.global_position = e.global_position
		var v := Vector3(e.velocity.x, 0, e.velocity.z)
		if v.length() > 0.2:
			fin.rotation.y = atan2(-v.x, -v.z)
		_drop -= dt
		if _drop <= 0.0:
			_drop = EVERY
			JobGround.put(e.get_parent(), e.global_position, data.ground, 0.9, 4.0, e.mode)
		var down := pc.is_on_floor()
		if _in_air and down and dist < 1.4:
			_flip()
			return false
		_in_air = not down
		return t < MOST

	func _flip() -> void:
		if not is_instance_valid(e) or e.is_dead() or e.job != self:
			return
		e.dig_up("Flipped!")


## It shakes a seed head over its shoulder: thorns on its blind side, where you would go round it. They prick and slow. One blow
## clears them; catch it while it shakes and nothing falls.
class Thorns extends KindJob:
	const SHAKES := 1.0
	const LAST := 6.0
	const WIDE := 1.4

	func ready_to() -> bool:
		return flat_to(pc.global_position).length() < 9.0 and room_at(e.global_position, _spot())

	func _spot() -> Vector3:
		return e.global_position - flat_to(pc.global_position).normalized() * (e.body_hit_radius() + WIDE + 0.3)

	func start() -> bool:
		beat = true
		e.animate("jb_shake", SHAKES)
		say("roots_creak", -5.0, 1.3)
		return true

	func step(_to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		if t < SHAKES:
			return true
		var at := _spot()
		if room_at(e.global_position, at) and GroupTactics._flat(at - pc.global_position) > WIDE + 0.5:
			var bed := JobGround.put(e.get_parent(), at, "thorns", WIDE, LAST, e.mode)
			var cut := JobProp.put(e.get_parent(), at, "", pc, 1, WIDE * 0.7, 0.8, LAST)
			cut.break_sound = "roots_snap"
			cut.popped = func():
				if is_instance_valid(bed):
					bed.drop()
			Sfx.play("root_burst", at, -9.0, 1.5)
		return false


## It tips its urn: a puddle. The Tidepot's water puts out Burn on its friends but carries your Shock; the Hollowstump's sap slows
## all who cross it, and goes up at the first flame.
class Pour extends KindJob:
	const TIPS := 1.0
	const LAST := 8.0
	const WIDE := 2.1

	func ready_to() -> bool:
		var d := flat_to(pc.global_position).length()
		return d > 2.5 and d < 10.0 and room_at(e.global_position, _spot()) \
			and JobGround.all(e.get_tree()).filter(func(g): return g.look == data.ground).size() < 2

	func _spot() -> Vector3:
		return e.global_position + flat_to(pc.global_position).normalized() * (e.body_hit_radius() + WIDE * 0.6)

	func start() -> bool:
		beat = true
		e.animate("jb_tip", TIPS + 0.4)
		say("pot_gurgle", -4.0, 0.8 if data.ground == "sap" else 1.0)
		return true

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		e.face(to, dt, e._turn())
		if stage == 0 and t >= TIPS:
			stage = 1
			var at := _spot()
			if room_at(e.global_position, at):
				JobGround.put(e.get_parent(), at, data.ground, WIDE, LAST, e.mode)
				if data.ground == "water":
					WaterSplash.splash(e.get_parent(), at, 1.0)
				Sfx.play("slam_water", at, -10.0, 0.8 if data.ground == "sap" else 1.2)
		return t < TIPS + 0.4


## A wide pale ring under it: every shot fired while it is up crosses it at half speed, theirs too.
class Slack extends KindJob:
	const WIDE := 4.2
	const MOST := 5.0
	const SHOWS := 1.2

	func ready_to() -> bool:
		return flat_to(pc.global_position).length() < 10.0 and not JobGround.all(e.get_tree()).any(func(g): return g.look == "slack")

	func start() -> bool:
		lead = SHOWS
		beat = true
		e.animate("jb_slack", SHOWS + 0.2)
		say("moon_hum", -5.0, 1.0)
		return true

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e.face(to, dt, e._turn())
		e._stop()
		if t < SHOWS:
			return true
		var ring := JobGround.put(e.get_parent(), Vector3(e.global_position.x, pc.global_position.y, e.global_position.z) + to * 0.35, "slack", WIDE, MOST, e.mode)
		Sfx.play("moon_tide", ring.global_position, -8.0, 1.2)
		return false


## It sets one faint star beside you. Break it before it is bright and the light runs back up its antlers; left alone, its next
## constellation has one more star.
class DimStar extends KindJob:
	const SETS := 0.9
	const LAST := 5.0

	func ready_to() -> bool:
		return not e.extra_star and flat_to(pc.global_position).length() < 12.0 and _spot() != Vector3.INF

	func _spot() -> Vector3:
		var away := GroupTactics.bearing(-flat_to(pc.global_position))
		for turn in [1.4, -1.4, 2.2, -2.2]:
			var p := pc.global_position + GroupTactics.toward(away + turn) * 3.2
			if room_at(pc.global_position, p):
				return p
		return Vector3.INF

	func start() -> bool:
		beat = true
		e.animate("jb_star", SETS)
		say("star_node_charge", -5.0, 0.8)
		return true

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		e.face(to, dt, e._turn())
		if t < SETS:
			return true
		var at := _spot()
		if at == Vector3.INF:
			return false
		var star := JobProp.put(e.get_parent(), at, "star", pc, 1, 0.5, 1.2, LAST)
		star.grows = true
		star.break_sound = "star_node_break"
		var core := orb(Color(0.85, 0.92, 1.0), 0.24, 1.0)
		core.position.y = 0.7
		star.look.add_child(core)
		for i in 3:
			var ray := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = [Vector3(1.0, 0.06, 0.06), Vector3(0.06, 1.0, 0.06), Vector3(0.06, 0.06, 1.0)][i]
			ray.mesh = b
			ray.material_override = core.material_override
			ray.position.y = 0.7
			star.look.add_child(ray)
		star.popped = func():
			if is_instance_valid(e) and not e.is_dead():
				e.caught_out()
		star.ripe = func():
			if is_instance_valid(e) and not e.is_dead():
				e.extra_star = true
				e.popup_text("+1 star", Color(0.85, 0.92, 1.0))
				Sfx.play("zenith_chime", e.global_position + Vector3(0, 1.2, 0), -8.0, 1.4)
		return false
