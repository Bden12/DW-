extends RefCounted
## Jobs that help a friend, and the thief's (step 580): Bud, Ember, Mouthful, Nurse, Rescue, Snatch. See KindJob.


## It plants a bud by a friend. Ripe (LAST s), it wraps the nearest friend in petals that soak up one blow. Popped first, the burst
## catches out every enemy within BURST m.
class Bud extends KindJob:
	const PLANTS := 0.9
	const LAST := 5.0
	const BURST := 2.0
	const REACHES := 7.0
	var friend: Enemy

	func ready_to() -> bool:
		for f in friends(9.0):
			if not f.petals and f.boss_rank == "" and not f.buried and _spot(f) != Vector3.INF:
				friend = f
				return true
		return false

	## Beside the friend, on the player's side of it, so it can be got at.
	func _spot(f: Enemy) -> Vector3:
		var to := f.to_dir_or_forward(pc)
		for turn in [0.9, -0.9, 0.0]:
			var p: Vector3 = f.global_position + Vector3(to.x, 0, to.z).normalized().rotated(Vector3.UP, turn) * (f.body_hit_radius() + 0.9)
			if room_at(f.global_position, p):
				return p
		return Vector3.INF

	func start() -> bool:
		beat = true
		e.animate("jb_bud", PLANTS)
		say("cache_grow", -5.0, 1.2)
		return true

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		e.face(to, dt, e._turn())
		if t < PLANTS:
			return true
		var at := _spot(friend) if is_instance_valid(friend) and not friend.is_dead() else Vector3.INF
		if at == Vector3.INF:
			return false
		var bud := JobProp.put(e.get_parent(), at, "bud", pc, 1, 0.5, 1.0, LAST)
		bud.grows = true
		bud.sound = "strike_wood"
		bud.break_sound = "bulb_burst"
		_dress(bud.look)
		var tree := e.get_tree()
		var parent := e.get_parent()
		bud.popped = func():
			ImpactFx.burst(parent, at + Vector3(0, 0.5, 0), Vector3.UP, Color(0.95, 0.6, 0.75), 14)
			for n in tree.get_nodes_in_group("enemies"):
				if n is Enemy and not n.is_dead() and n.boss_rank == "" and not n.buried and GroupTactics._flat(n.global_position - at) <= BURST + n.body_hit_radius():
					n.caught_out()
		bud.ripe = func():
			var best: Enemy = null
			for n in tree.get_nodes_in_group("enemies"):
				if n is Enemy and not n.is_dead() and not n._dormant() and n.boss_rank == "" and not n.petals and not n.buried \
						and GroupTactics._flat(n.global_position - at) < REACHES and (best == null or n.global_position.distance_to(at) < best.global_position.distance_to(at)):
					best = n
			if best != null:
				best.wrap_in_petals()
		Sfx.play("bulb_swell", at, -4.0, 1.2)
		return false

	func _dress(look: Node3D) -> void:
		var core := orb(Color(0.95, 0.55, 0.7), 0.3, 0.5)
		core.position.y = 0.5
		core.scale.y = 1.35
		look.add_child(core)
		for i in 5:
			var leaf := orb(Color(0.35, 0.55, 0.25), 0.2, 0.0)
			leaf.scale = Vector3(0.45, 1.5, 0.9)
			leaf.position = Vector3(cos(TAU * i / 5.0) * 0.26, 0.3, sin(TAU * i / 5.0) * 0.26)
			leaf.rotation = Vector3(0, -TAU * i / 5.0, 0.35)
			look.add_child(leaf)


## It draws the ember from where a friend fell, DRAWS s, into a ward on its most hurt friend. Hit it, or stand on the spot.
class Ember extends KindJob:
	const DRAWS := 3.0
	const NEAR := 3.0
	const COMES := 4.0
	var at := Vector3.ZERO
	var thread: MeshInstance3D
	var coal: MeshInstance3D

	func ready_to() -> bool:
		var now := GroupTactics.now()
		for i in range(KindJob.fallen.size() - 1, -1, -1):
			var f: Dictionary = KindJob.fallen[i]
			if now - f.t < FALLEN_KEEP and now >= f.t and flat_to(f.at).length() < 11.0 and _hurt() != null \
					and GroupTactics._flat(f.at - pc.global_position) > 1.6:
				at = f.at
				return true
		return false

	func _hurt() -> Enemy:
		var best: Enemy = null
		for f in friends(12.0):
			if f.shield <= 0.0 and f.boss_rank == "" and (best == null or f.hp / f.max_hp < best.hp / best.max_hp):
				best = f
		return best

	func start() -> bool:
		KindJob.fallen = KindJob.fallen.filter(func(f): return f.at != at)
		lead = DRAWS + 1.0   # no bolts while it draws
		coal = orb(Color(1.0, 0.75, 0.45), 0.16, 1.6)
		e.get_parent().add_child(coal)
		coal.global_position = at + Vector3(0, 0.35, 0)
		nodes.append(coal)
		return true

	func step(_to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		var go := flat_to(at)
		e.face(go, dt, e._turn())
		if stage == 0:
			if go.length() > NEAR:
				e._move_dir(go.normalized(), 1.1)
				return t < COMES
			stage = 1
			t = 0.0
			thread = cord(Color(1.0, 0.8, 0.5), 1.4)
			e.animate("jb_gather", DRAWS)
			say("flame_take", -5.0, 0.9)
		e._stop()
		if GroupTactics._flat(at - pc.global_position) < 1.2:
			e.caught_out(Tuning.JOB_OPEN, "Snapped!")
			return false
		var hand := e.global_position + Vector3(0, 1.2, 0)
		coal.global_position = (at + Vector3(0, 0.35, 0)).lerp(hand, clampf(t / DRAWS, 0.0, 1.0) * 0.85)
		lay(thread, coal.global_position, hand, 0.05)
		if t < DRAWS:
			return true
		var best := _hurt()
		if best != null:
			best.shield = best.max_hp * Tuning.EMBER_WARD
			best._build_shield_mesh()
			best.popup_text("Ember ward", BUFF)
			Sfx.play("spell_ward", best.global_position, -6.0, 1.2)
			GroupTactics.job_count.helped += 1
		return false


## Its tongue takes a small waiting friend; cheeks full for HOLDS s, it spits the friend over your head to your far side. Hit it
## while they bulge and both are caught out. The Voltoad's and the Comet Toad's friend comes down hard: a red circle, a light blow.
class Mouthful extends KindJob:
	const TAKES := 0.45
	const HOLDS := 1.2
	const BEYOND := 3.2
	const BEYOND_HARD := 1.7     # a hard landing clips you if you stand still
	const HARD := 1.4            # the radius of a hard landing
	var mate: Enemy
	var _spits := HOLDS          # when it opens its mouth: later if a hard landing has to wait for a gap
	var _lands := -1.0           # when that landing is booked for; < 0: a soft one
	var _layer := 0

	func ready_to() -> bool:
		var d := flat_to(pc.global_position).length()
		if d < 2.0 or d > 9.0 or e._special_cd > 0.0 and e._special_cd < 1.0:
			return false
		for f in friends(5.5):
			if f.kind in SMALL and KindJob.waits(f, INF) and not f.buried:
				mate = f
				return true
		return false

	func start() -> bool:
		var go := flat_to(mate.global_position)
		GroupTactics.release(mate)
		e.face(go, 1.0, 1000.0)
		beat = true
		e.animate("gt_tongue", TAKES)
		say("toad_tongue", -3.0)
		var run := maxf(go.length() - 0.6, 0.1)
		mate._begin_travel(-go, run, run / TAKES, "", 0.0, Callable(), Enemy.State.SPECIAL, 30.0)
		return true

	func _mine() -> bool:
		return is_instance_valid(mate) and not mate.is_dead()

	func step(to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		if not _mine() or not mate._state in [Enemy.State.TRAVEL, Enemy.State.SPECIAL]:
			return false
		if stage == 0:
			if t >= TAKES:
				stage = 1
				t = 0.0
				_layer = mate.collision_layer
				_hide(true)
				e.animate("jb_cheeks", HOLDS + 1.2)
				say("wick_gulp", -3.0, 1.2)
				if data.has("land"):
					var flies := 1.5 if data.get("high", false) else 0.8
					_lands = book_blow(mate, pc.global_position, HOLDS + flies, true)
					if _lands >= 0.0:
						_spits = _lands - flies
			return true
		e.face(to, dt, e._turn())
		mate.global_position = e.global_position
		mate.velocity = Vector3.ZERO
		if t < _spits:
			return true
		_spit(to)
		return false

	func _spit(to: Vector3) -> void:
		var high: bool = data.get("high", false)
		var hard := _lands >= 0.0
		var lands := maxf(_lands - t, 0.3) if hard else (1.5 if high else 0.8)
		var spot := _landing(to.normalized(), BEYOND_HARD if hard else BEYOND)
		var far := flat_to(spot)
		var who := mate
		_hide(false)
		mate = null
		who.fly_over(pc)
		who._pass_mates(far.length())
		var run := maxf(far.length(), 0.1)
		who._begin_travel(far, run, run / lands, "jb_flung_high" if high else "jb_flung", 0.0, Callable(), Enemy.State.RECOVER, 0.6, "",
			func(): _landed(who, spot, hard))   # a lambda keeps this job alive until then; a bare method wouldn't
		if hard:
			AttackTelegraph.circle(e.get_parent(), spot, HARD, lands)
		e.animate("jb_spit", 0.5)
		say("pup_spit", -2.0, 0.8)

	func _landed(who: Enemy, spot: Vector3, hard: bool) -> void:
		who.touch_down()
		who._state = Enemy.State.RECOVER
		who._timer = 0.6
		Sfx.play("toad_flop", who.global_position, -5.0, 1.3)
		if not hard:
			return
		var spark: bool = data.get("spark", false)
		blow(who, spot, HARD, float(data.land), Enums.Element.THUNDER if spark else Enums.Element.NEUTRAL)
		if spark:
			JobGround.put(who.get_parent(), spot, "spark", HARD, 3.0, who.mode)

	## Past the player, or a little to either side of that; failing all, in front of the toad.
	func _landing(dir: Vector3, past: float) -> Vector3:
		for turn in [0.0, 0.7, -0.7, 1.3, -1.3]:
			var p := pc.global_position + dir.rotated(Vector3.UP, turn) * past
			if room_at(pc.global_position, p) and room_at(e.global_position, p):
				return Vector3(p.x, e.global_position.y, p.z)
		return e.global_position + dir * 1.2

	func _hide(on: bool) -> void:
		mate._in_air = on
		mate.drawn().visible = not on
		mate.collision_layer = 0 if on else _layer
		if not on:
			mate.snap_visual()

	func struck(_result: Dictionary, _from: Node) -> void:
		var out := mate if stage == 1 and _mine() else null
		var secs := float(data.get("caught", Tuning.JOB_OPEN))
		e.caught_out(secs)
		if out != null:
			out.caught_out(secs)

	func stop() -> void:
		if not _mine():
			return
		if stage == 1:
			_hide(false)
		GroupTactics.release(mate, true)   # swallowed for nothing: its landing won't come
		if mate._state in [Enemy.State.TRAVEL, Enemy.State.SPECIAL]:
			mate._travel = {}
			mate._state = Enemy.State.MOVE
			mate._timer = 0.0
		mate = null


## It sits on a hurt, bigger friend and heals it, NURSE_CAP of its health at most. Any blow that reaches the friend knocks it off.
## The Splicerling welds a robot's plate back on (cut short, the weld blows and one more plate goes); the Starmote circles as a
## halo, and killed there its flare goes off on its friend.
class Nurse extends KindJob:
	const COMES := 3.0
	const RIDES := 6.0
	const WELD := 3.0
	const META := &"nurses"
	const HEALED := &"nursed"
	var host: Enemy
	var _layer := 0
	var _mask := 0
	var _beat := 0.0

	func ready_to() -> bool:
		for f in friends(10.0):
			if not (f.kind in SMALL) and f.boss_rank == "" and not f.buried and not f._in_air and _needs(f) and KindJob.nurses(f).size() < 2:
				host = f
				return true
		return false

	func _welds(f: Enemy) -> bool:
		return data.get("weld", false) and RobotRules.is_robot(f)

	func _needs(f: Enemy) -> bool:
		if _welds(f) and RobotRules.plates_left(f) < int(RobotRules.plates(f).count):
			return true
		return f.hp < f.max_hp * 0.9 and float(f.get_meta(HEALED, 0.0)) < Tuning.NURSE_CAP

	func step(_to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		if not is_instance_valid(host) or host.is_dead() or host.buried or host._in_air:
			return false
		if stage == 0:
			var go := flat_to(host.global_position)
			e.face(go, dt, e._turn())
			if go.length() > host.body_hit_radius() + 0.9:
				e._move_dir(go.normalized(), 1.2)
				return t < COMES
			_climb_on()
		var seat := maxi(KindJob.nurses(host).find(e), 0)
		if data.get("halo", false):
			var a := t * 3.2 + seat * PI
			e.global_position = host.global_position + Vector3(cos(a), 0, sin(a)) * (host.body_hit_radius() + 0.35) + Vector3(0, 0.9 * host.scale.x, 0)
		else:
			e.global_position = Latch.anchor(host, seat + 1)
		e.velocity = Vector3.ZERO
		e.face(host.global_position - e.global_position, 1.0, 1000.0)
		_beat += dt
		if _welds(host):
			return _weld()
		if _beat >= 1.0:
			_beat = 0.0
			var share := minf(Tuning.NURSE_HEAL, Tuning.NURSE_CAP - float(host.get_meta(HEALED, 0.0)))
			host.set_meta(HEALED, float(host.get_meta(HEALED, 0.0)) + share)
			host.heal(minf(host.max_hp * share, host.max_hp - host.hp))
			e.animate("lt_drain", 0.4)
			Sfx.play("mend_pulse", host.global_position + Vector3(0, 1, 0), -9.0, 1.2)
			GroupTactics.job_count.helped += 1
		return t < RIDES and _needs(host)

	## While it is on its friend's back it is off yours: it gives its turn away until it is done (the only job that does).
	func _climb_on() -> void:
		stage = 1
		t = 0.0
		locked = true
		_layer = e.collision_layer
		_mask = e.collision_mask
		e.collision_layer = 0
		e.collision_mask = 0
		var list := KindJob.nurses(host)
		list.append(e)
		host.set_meta(META, list)
		e.animate("lt_cling", RIDES)
		say("leech_latch", -6.0, 1.3)

	func _weld() -> bool:
		if _beat >= 0.5:
			_beat = 0.0
			Sfx.play("shock_crackle", e.global_position, -10.0, 1.4)
			ImpactFx.burst(e.get_parent(), e.global_position, Vector3.UP, Color(0.6, 0.85, 1.0), 4)
		if t < WELD:
			return true
		var p := RobotRules.plates(host)
		p.hp = minf(float(p.hp) + float(p.per), float(p.per) * int(p.count))
		host.popup_text("Plate on", BUFF)
		Sfx.play("mend_pulse", host.global_position, -5.0)
		GroupTactics.job_count.helped += 1
		return false

	## The friend was struck: off it comes.
	func shaken() -> void:
		if stage != 1:
			return
		if _welds(host) and t < WELD:
			RobotRules.break_plates(host, 1)
			ImpactFx.burst(host.get_parent(), host.global_position + Vector3(0, 1, 0), Vector3.UP, Color(1.0, 0.8, 0.4), 10)
		e.caught_out()

	func died() -> void:
		if stage == 1 and data.get("halo", false) and is_instance_valid(host) and not host.is_dead():
			Sfx.play("star_flare", host.global_position, -3.0, 1.2)
			ImpactFx.burst(host.get_parent(), host.global_position + Vector3(0, 1, 0), Vector3.UP, Color(1.0, 0.95, 0.8), 14)
			host.caught_out()

	func stop() -> void:
		if stage != 1 or not is_instance_valid(e):
			return
		e.collision_layer = _layer
		e.collision_mask = _mask
		if not is_instance_valid(host):
			return
		var list := KindJob.nurses(host)
		list.erase(e)
		host.set_meta(META, list)
		if e.is_inside_tree() and host.is_inside_tree():
			var out := e.global_position - host.global_position
			out.y = 0.0
			out = out.normalized() if out.length() > 0.05 else -host.forward()
			var land := host.global_position + out * (host.body_hit_radius() + e.body_hit_radius() + 0.2)
			e.global_position = land if RoyalGuards.has_ground(e, land) else host.global_position
			e.snap_visual()


## A root loops round a friend you have opened and drags it away from you. One blow cuts it and pulls the stalker up. The
## Cablestalker's also wakes the friend sooner; the Voidstalker trades places with it, and arrives open.
class Rescue extends KindJob:
	const SHOWS := 0.9
	const FAR := 4.0
	var mate: Enemy
	var root: JobProp
	var line: MeshInstance3D

	func ready_to() -> bool:
		if not e.buried:
			return false
		for f in friends(11.0):
			if f._state == Enemy.State.DAZED and f._timer > SHOWS + 0.2 and f.boss_rank == "" and not f.profile.get("rooted", false) \
					and GroupTactics._flat(f.global_position - pc.global_position) < 4.5 and flat_to(f.global_position).length() > 2.0:
				mate = f
				return true
		return false

	func start() -> bool:
		var glow: Array = [Color(0.8, 0.85, 1.0), 1.6] if data.get("swap", false) else ([Color(1.0, 0.8, 0.35), 0.7] if data.has("wake") else [Color(0.34, 0.24, 0.14), 0.0])
		line = cord(glow[0], glow[1])
		root = JobProp.put(e.get_parent(), e.global_position, "", pc, 1, 0.4, 1.2, SHOWS + 1.0)
		root.break_sound = "cable_snap" if data.has("wake") else "roots_snap"
		root.popped = _cut
		nodes.append(root)
		say("stalk_creep", -4.0)
		return true

	func _cut() -> void:
		if is_instance_valid(e) and not e.is_dead() and e.job == self:
			e.dig_up("Pulled up!")

	func step(_to: Vector3, _dist: float, dt: float) -> bool:
		t += dt
		e._stop()
		if not is_instance_valid(mate) or mate.is_dead() or mate._state != Enemy.State.DAZED or not is_instance_valid(root):
			return false
		root.a = e.global_position
		root.b = mate.global_position
		root.global_position = root._near(pc.global_position)
		var from := root.a + Vector3(0, 0.2, 0)
		lay(line, from, from.lerp(root.b + Vector3(0, 0.5, 0), clampf(t / (SHOWS * 0.6), 0.0, 1.0)), 0.13)
		if t < SHOWS:
			return true
		GroupTactics.job_count.helped += 1
		if data.has("wake"):
			mate._timer = maxf(mate._timer - float(data.wake), 0.1)
			Sfx.play("shock_zap", mate.global_position, -5.0)
		if data.get("swap", false):
			_swap()
			return false
		var away := mate.global_position - pc.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else -flat_to(mate.global_position).normalized()
		for f in [FAR, 2.5, 1.2]:
			if room_at(mate.global_position, mate.global_position + away * f):
				mate._knock = away * f
				break
		Sfx.play("sand_drag", mate.global_position, -5.0)
		return false

	## Both run: the friend along the seam to where the stalker was, the stalker under the ground to where the friend lay.
	func _swap() -> void:
		var go := flat_to(mate.global_position)
		var who := e
		mate._knock = -go
		Sfx.play("void_pass", who.global_position, -4.0, 1.2)
		who.end_job()
		who._begin_travel(go, go.length(), go.length() / 0.4, "", 0.0, Callable(), Enemy.State.RECOVER, 0.9, "", func():
			who._set_buried(false)
			who._surface_t = 0.0
			who._state = Enemy.State.RECOVER
			who._timer = 0.9
			who.animate(EnemyMoves.basic(who.kind, "emerge", "rs_burst"), 0.6))


## One drops out of the flock, takes a loose shard or coin and makes off with it. Hit it and it drops what it took; left alone it
## lets go by itself. Skyrakes pass it on once.
class Snatch extends KindJob:
	const COMES := 4.0
	const KEEPS := 8.0
	const PASS := 0.6
	var loot: Pickup
	var passed := false
	var to_mate: Enemy

	func _has() -> bool:
		return is_instance_valid(loot) and not loot.is_queued_for_deletion() and not loot._collected

	func ready_to() -> bool:
		var best := 13.0
		for n in e.get_tree().get_nodes_in_group("pickups"):
			var p := n as Pickup
			if p == null or not p.kind in [Pickup.Kind.SHARDS, Pickup.Kind.GOLD] or p.is_queued_for_deletion() or p._popping or not p.is_physics_processing():
				continue
			var d := flat_to(p.global_position).length()
			if d < best and GroupTactics._flat(p.global_position - pc.global_position) > Tuning.PICKUP_MAGNET + 0.5:
				best = d
				loot = p
		return loot != null

	func start() -> bool:
		say("glim_chirr", -5.0, 1.3)
		return true

	func step(to: Vector3, dist: float, dt: float) -> bool:
		t += dt
		if not _has():
			return false
		match stage:
			0:
				var go := flat_to(loot.global_position)
				e.face(go, dt, e._turn())
				if go.length() > 0.5:
					e._move_dir(go.normalized(), 1.25)
					return t < COMES
				stage = 1
				t = 0.0
				loot.set_physics_process(false)
				e.animate("jb_carry", 0.5)
				e.popup_text("Thief!", Color(1.0, 0.85, 0.4))
				Sfx.play("hook_latch", e.global_position, -8.0, 1.6)
			1:
				loot.global_position = _above(e)
				var dir := to.normalized() if dist > 0.01 else e.forward()
				var away := dir.cross(Vector3.UP) * e._orbit_sign - dir * clampf((6.5 - dist) / 2.0, -1.0, 1.0)
				e.face(away, dt, e._turn())
				e._move_dir(away.normalized(), 0.95)
				if t > KEEPS:
					return false
				if data.get("relay", false) and not passed and t > 2.5:
					_find_mate()
			2:
				return _hand_over()
		return true

	func _find_mate() -> void:
		for f in friends(9.0):
			if f.kind == e.kind and KindJob.waits(f, INF):
				to_mate = f
				stage = 2
				t = 0.0
				say("glim_chirr", -4.0, 1.5)
				return

	func _hand_over() -> bool:
		e._stop()
		if is_instance_valid(to_mate) and not to_mate.is_dead():
			var k := clampf(t / PASS, 0.0, 1.0)
			loot.global_position = _above(e).lerp(_above(to_mate), k) + Vector3(0, sin(PI * k) * 0.8, 0)
			if k < 1.0:
				return true
			if KindJob.waits(to_mate, INF):
				var j := KindJob.make(to_mate) as Snatch
				j.loot = loot
				j.passed = true
				j.stage = 1
				loot = null
				to_mate.take_job(j)
				return false
		stage = 1
		t = 0.0
		passed = true
		return true

	func _above(who: Enemy) -> Vector3:
		return who.global_position + Vector3(0, who.body_mesh.position.y + 0.1, 0)

	func struck(_result: Dictionary, _from: Node) -> void:
		var other := to_mate if stage == 2 and is_instance_valid(to_mate) else null
		e.caught_out()
		if other != null:
			other.caught_out()

	func stop() -> void:
		if stage == 0 or not _has() or not is_instance_valid(e):
			return
		var at := WorldPos.of(e)
		WorldPos.place(loot, Vector3(at.x, at.y + 0.25, at.z))
		loot._age = 0.0
		loot._popping = false
		loot.set_physics_process(true)
