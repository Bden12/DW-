extends RefCounted
## Jobs that face you (step 580): Dare, Stare, Press, Brace, PlantShield, Spotlight. See KindJob.


## It hops in to just out of its bite's reach, thumps the ground at you and hops back. Hit it before it goes. With a `nip`, turning
## your back on it earns a small bite. Without one it is the bluff of a kind whose own job has nothing to work on.
class Dare extends KindJob:
	const COMES := 1.8
	const SHOWS := 0.9
	const DARES := 3
	var _shows := 1
	var at := Vector3.ZERO
	var lands := 0.0

	func ready_to() -> bool:
		return not e.profile.get("rooted", false) and not e.buried and flat_to(pc.global_position).length() < 8.0

	func step(to: Vector3, dist: float, dt: float) -> bool:
		t += dt
		e.face(to, dt, e._turn())
		var dir := to.normalized() if dist > 0.01 else e.forward()
		match stage:
			0:
				var spot := e._reach() + 0.8
				if absf(dist - spot) > 0.4:
					e._move_dir(dir * signf(dist - spot), 1.15)
					return t < COMES
				e._stop()
				beat = true
				e.animate("jb_dare", SHOWS)
				say("leech_chitter", -4.0, 0.8)
				stage = 1
				t = 0.0
			1:
				e._stop()
				if t >= SHOWS and not _nips(dir, dist):
					if not _ignored(dir, dist) or _shows >= DARES:
						_away(dir)
						return false
					if t >= SHOWS * (_shows + 1):   # you still have your back to it: it goes on until there is room for a bite
						_shows += 1
						e.animate("jb_dare", SHOWS)
						say("leech_chitter", -4.0, 0.9)
			2:
				e._stop()
				if not locked:   # booked, not shown: turn round and it thinks better of it
					if not _ignored(dir, dist):
						_away(dir)
						return false
					if t >= lands - Tuning.JOB_NIP_TELL:
						locked = true
						at = pc.global_position
						show_blow(at, 0.9, lands - t)
						e.animate(EnemyMoves.basic(e.kind, "windup", "windup"), lands - t + 0.1)
				if t >= lands:
					e.animate(EnemyMoves.basic(e.kind, "strike", "strike"), 0.35)
					Sfx.play("whoosh", at + Vector3(0, 0.8, 0), -13.0, 1.2)
					blow(e, at, 0.9, float(data.nip))
					if e.job == self:   # not parried
						_away(dir)
					return false
		return true

	func _ignored(dir: Vector3, dist: float) -> bool:
		return data.has("nip") and dist <= e._reach() + 1.4 and pc.forward().dot(-dir) <= 0.2

	func _nips(dir: Vector3, dist: float) -> bool:
		if not _ignored(dir, dist):
			return false
		lands = book_blow(e, pc.global_position, Tuning.JOB_NIP_TELL)
		if lands < 0.0:
			return false
		stage = 2
		t = 0.0
		return true

	func _away(dir: Vector3) -> void:
		var back := 2.2 if e._wall_ahead(e.global_position, -dir, 2.6).is_empty() and RoyalGuards.has_ground(e, e.global_position - dir * 2.8) else 0.4
		e.end_job()
		e._begin_travel(-dir, back, back / 0.4, "gh_hop_back", 0.0, Callable(), Enemy.State.MOVE, 0.0)
		e.face(dir, 1.0, 1000.0)


## The Dawn Lion sits, locks eyes with you and creeps in whenever you look away. Face it for LOOK s and it looks down first.
class Stare extends KindJob:
	const LOOK := 1.2
	const TELL := Tuning.JOB_NIP_TELL + 0.15
	const MOST := 6.0
	var faced := 0.0
	var at := Vector3.ZERO
	var lands := 0.0
	var _creeps := false

	func ready_to() -> bool:
		var d := flat_to(pc.global_position).length()
		return d > 3.0 and d < 9.0

	func start() -> bool:
		e.animate("jb_stare", MOST)
		say("lion_roar", -12.0, 0.75)
		return true

	func step(to: Vector3, dist: float, dt: float) -> bool:
		t += dt
		e.face(to, dt, e._turn())
		if stage == 1 and not locked and (dist > e._reach() + 0.9 or pc.forward().dot(-to.normalized()) > 0.6):
			stage = 0   # booked, not shown: you looked up, or walked off
			t = maxf(MOST - 2.0, 0.0)
			GroupTactics.release(e)
		if stage == 1:
			e._stop()
			if not locked and t >= lands - TELL:
				locked = true
				at = pc.global_position
				show_blow(at, 1.1, lands - t)
				e.animate(EnemyMoves.basic(e.kind, "windup", "windup"), lands - t + 0.1)
			if t >= lands:
				e.animate(EnemyMoves.basic(e.kind, "strike", "strike"), 0.35)
				blow(e, at, 1.1, float(data.nip))
				return false
			return true
		if pc.forward().dot(-to.normalized()) > 0.6:
			faced += dt
			e._stop()
			if faced >= LOOK:
				e.caught_out(Tuning.JOB_OPEN, "Backs down!")
				return false
			return t < MOST
		faced = maxf(faced - dt * 0.5, 0.0)
		if dist <= e._reach() + 0.3:
			e._stop()
			lands = book_blow(e, pc.global_position, TELL)
			if lands < 0.0:
				return t < MOST
			stage = 1
			t = 0.0
			return true
		e._move_dir(to.normalized(), 0.5)
		return t < MOST


## It shuts its claw and leans on you, FAR m at most. Hold your guard against it for HELD s and it slips, its front wide open.
class Press extends KindJob:
	const MOST := 4.0
	const FAR := 2.0
	const HELD := 0.5
	var pushed := 0.0
	var held := 0.0

	func ready_to() -> bool:
		return flat_to(pc.global_position).length() < 6.5

	func start() -> bool:
		e.animate("jb_press", MOST)
		say("stump_creak", -5.0, 0.9)
		return true

	func step(to: Vector3, dist: float, dt: float) -> bool:
		t += dt
		e.face(to, dt, e._turn())
		var touch := e.body_hit_radius() + pc.body_hit_radius() + 0.5
		if dist > touch:
			held = 0.0
			e._move_dir(to.normalized(), 0.9)
			return t < MOST
		if t < POSE:
			e._stop()
			return true
		if pc.guarding:
			held += dt
			e._stop()
			if held >= HELD:
				e._claw_up = true
				e.caught_out(1.6, "It slips!")
				return false
			return t < MOST
		held = 0.0
		var dir := to.normalized()
		# It leans only while no blow is about to land: a parry is never spoiled by a shove.
		if pushed >= FAR or not GroupTactics.quiet(pc, 0.4) or push_room(e, pc, dir, 0.5) <= 0.0:
			e._stop()
			return t < MOST and pushed < FAR
		if pushed == 0.0:
			GroupTactics.job_count.push += 1
			Sfx.play("bulwark_clank", e.global_position + Vector3(0, 0.8, 0), -8.0, 0.8)
		pushed += Tuning.PRESS_PACE * dt
		pc.shove(dir * Tuning.PRESS_PACE)
		e._move_dir(dir, Tuning.PRESS_PACE / maxf(e._speed(), 0.1))
		return t < MOST

	## Its claw takes what comes from the front.
	func struck(result: Dictionary, _from: Node) -> void:
		if not result.get("guarded", false):
			e.caught_out()


## It digs its shell in: your shots stop at it, so its friends behind are covered. It doesn't turn, and its back is open.
class Brace extends KindJob:
	const MOST := 5.0
	var fwd := Vector3.FORWARD

	func ready_to() -> bool:
		var d := flat_to(pc.global_position).length()
		return d < 9.0 and friends(9.0).any(func(f): return GroupTactics._flat(f.global_position - pc.global_position) > d + 0.8)

	func start() -> bool:
		e.animate("jb_brace", MOST)
		say("impact_shell", -5.0, 0.8)
		return true

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		if stage == 0:
			e.face(to, dt, 10.0)
			if t >= 0.4:
				stage = 1
				fwd = e.forward()
				KindJob.covers.append(self)
		return t < MOST

	func stop() -> void:
		KindJob.covers.erase(self)

	func struck(_result: Dictionary, from: Node) -> void:
		if stage == 1 and from is Node3D and flat_to(WorldPos.of(from)).normalized().dot(fwd) < -0.2:
			e.caught_out()

	func standing() -> bool:
		return is_instance_valid(e) and e.job == self

	func stops(from: Vector3, to: Vector3) -> bool:
		if flat_to(from).normalized().dot(fwd) < 0.1:
			return false
		var q := Geometry3D.get_closest_point_to_segment(Vector3(e.global_position.x, from.y, e.global_position.z), from, to)
		return Vector2(q.x - e.global_position.x, q.z - e.global_position.z).length() < e.body_hit_radius() + 0.35

	func shot_at(at: Vector3) -> void:
		Sfx.play("impact_shell", at, -8.0, 1.3)


## The Bulwark unlocks its shield arm and leaves it standing as cover, and is open itself until it takes it back.
class PlantShield extends KindJob:
	const MOST := 5.5
	const HALF := 0.95
	var fwd := Vector3.FORWARD
	var at := Vector3.ZERO
	var slab: JobProp

	func ready_to() -> bool:
		var d := flat_to(pc.global_position).length()
		return d > 2.5 and d < 11.0 and friends(10.0).any(func(f): return GroupTactics._flat(f.global_position - pc.global_position) > d)

	func start() -> bool:
		beat = true
		e.animate("jb_plant", POSE)
		say("bulwark_clank", -3.0, 0.8)
		return true

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		if stage == 0:
			e._stop()
			e.face(to, dt, 8.0)
			if t >= POSE:
				stage = 1
				beat = false
				_stand()
		else:
			e._open_t = 0.3   # shield and plates are down, every way
			if t < POSE + 1.0 and RoyalGuards.has_ground(e, e.global_position - fwd):
				e._move_dir(-fwd, 0.6)
			else:
				e._stop()
		return t < MOST

	func _stand() -> void:
		fwd = e.forward()
		fwd.y = 0.0
		at = e.global_position + fwd * (e.body_hit_radius() + 0.35)
		slab = JobProp.put(e.get_parent(), at, "", pc, 3, 0.7, 1.7, MOST)
		slab.sound = "strike_metal"
		slab.break_sound = "plate_off"
		slab.popped = func():
			if is_instance_valid(e) and e.job == self:
				e.caught_out()
		nodes.append(slab)
		KindJob.covers.append(self)
		Sfx.play("impact_heavy", at, -4.0, 0.9)
		var arm: Node3D = e.model.arms[0] if e.model != null and not e.model.arms.is_empty() else null
		if arm != null:
			var copy := arm.duplicate(0) as Node3D
			slab.look.add_child(copy)
			copy.global_transform = arm.global_transform
			arm.visible = false

	func stop() -> void:
		KindJob.covers.erase(self)
		if is_instance_valid(e):
			e._open_t = 0.0
			if e.model != null and not e.model.arms.is_empty():
				e.model.arms[0].visible = true

	func standing() -> bool:
		return is_instance_valid(slab) and slab.live

	func stops(from: Vector3, to: Vector3) -> bool:
		if (from - at).dot(fwd) < 0.0:
			return false
		var side := fwd.cross(Vector3.UP) * HALF * e.scale.x
		return Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), Vector2(to.x, to.z),
			Vector2(at.x - side.x, at.z - side.z), Vector2(at.x + side.x, at.z + side.z)) != null

	func shot_at(_at: Vector3) -> void:
		slab.strike()


## Between shots a pale beam sweeps after you. HOLDS s on you and the pack is quicker for a while. Step out, put one of them in
## the way, or hit the Sentry's soft back. The Prism Sentry's runs on through sun mirrors, and one turned on the pack calls its next job off.
class Spotlight extends KindJob:
	const MOST := 5.0
	const HOLDS := 1.5
	const TURN := 0.75
	const FAR := 14.0
	var yaw := 0.0
	var lit := 0.0
	var beams: Array = []

	func ready_to() -> bool:
		return e._special_cd > 2.2 and not friends(FAR).is_empty() and e._clear_line(pc)

	func start() -> bool:
		var to := flat_to(pc.global_position)
		yaw = GroupTactics.bearing(to) + 0.7 * (1.0 if e.rng.randf() < 0.5 else -1.0)
		for i in 4 if data.get("mirrors", false) else 1:
			beams.append(cord(Color(0.95, 0.95, 0.8), 0.9))
			beams[i].visible = false
		e.animate("jb_scan", MOST)
		say("sentry_ping", -5.0, 0.8)
		return true

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		var d := GroupTactics.toward(yaw)
		e.face(d, dt, e._turn())
		if t < 0.4:
			return true
		yaw += clampf(wrapf(GroupTactics.bearing(to) - yaw, -PI, PI), -TURN * dt, TURN * dt)
		var eye := e.global_position + Vector3(0, 0.12, 0)
		var pts: Array = [eye, eye + d * FAR]
		var friends_lit: Array = []
		if data.get("mirrors", false):
			var out := SunLens.trace(e.get_world_3d(), eye + Vector3(0, 0.9, 0), d, e.get_tree().get_nodes_in_group("mirror_posts").map(func(m): return m.mirror), [], friends(FAR), FAR)
			pts = Array(out.points).map(func(p): return Vector3(p.x, eye.y, p.z))
			if int(out.bounces) > 0:
				friends_lit = out.hits.filter(func(h): return h is Enemy)
		else:
			var wall := Projectile.first_wall(e.get_world_3d(), eye + Vector3(0, 0.9, 0), eye + Vector3(0, 0.9, 0) + d * FAR)
			if wall != Vector3.INF:
				pts[1] = Vector3(wall.x, eye.y, wall.z)
		var on := false
		for i in pts.size() - 1:
			if i < beams.size():
				lay(beams[i], pts[i], pts[i + 1], 0.3 + 0.25 * lit / HOLDS, 0.03)
			on = on or _shines_on(pts[i], pts[i + 1])
		for f in friends_lit:
			f.end_job()
			f._job_cd = maxf(f._job_cd, GroupTactics.now() + Tuning.KIND_JOB_CD[0])
		lit = clampf(lit + (dt if on else -dt * 0.7), 0.0, HOLDS)
		if lit >= HOLDS:
			Sfx.play("sentry_lock", pc.global_position, -6.0, 1.3)
			pc.popup_text("Spotted!", Color(1.0, 0.95, 0.6))
			for f in friends(FAR):
				f.hurry(Tuning.SPOTTED_PACE, 3.0)
			return false
		return t < MOST

	func _shines_on(a: Vector3, b: Vector3) -> bool:
		var p := Vector3(pc.global_position.x, a.y, pc.global_position.z)
		var q := Geometry3D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) > pc.hit_radius() + 0.15:
			return false
		return not friends(FAR).any(func(f):   # one of them is in its light
			var g := Vector3(f.global_position.x, a.y, f.global_position.z)
			return a.distance_to(g) < a.distance_to(p) and Geometry3D.get_closest_point_to_segment(g, a, p).distance_to(g) < f.body_hit_radius())

	func struck(_result: Dictionary, from: Node) -> void:
		if from is Node3D and not e.plates_cover(WorldPos.of(from)):
			e.caught_out()
