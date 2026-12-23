class_name DeepDungeon
extends DungeonBase
## A trip down the Lantern Deep (step 404, GDD 20): the Glimmerwick crawls its road and you keep to its light. It halts
## at each stop until the walls have been fought back, and docks at the lampstead for the last stand. The scene hosts it
## straight from camp, with no field, as it does an Aether Fault (TestArena.enter_deep).
## Rules: the Hush is DeepHush, where the light reaches DeepLight, the cave and its dressing DeepSegment.

signal said(text: String)
signal glass_found(amount: int, total: int)
## The lampstead is held: the trip is won, and `glass` is safe.
signal finished
## The beetle, fed at a held lampstead: the player wants to go on from here (step 413).
signal onward_requested(player: PlayerController)

const NAME := "The Lantern Deep"
const SLACK := 0.4             # metres past the edge that still count as lit
const HALL := Vector2(35.0, 30.0)      # the Lode Warden's hall, wall to wall
const EYES := 5.0              # the sight you keep out there (the Hush pass dims it)

var depth := 1
var cave := DeepChart.FIRST     # its id on the Deep Chart, and what the chart says it holds
var kind := DeepChart.ROAD
var map := {}                  # DeepMap: what this trip looks like
var seg: DeepSegment
var hush := DeepHush.new()
var glass := 0
var stops: Array[DeepStop] = []
var stead: DeepStop
var pouch: DeepPouch            # by a colossus cave's lampstead (step 477)
var hall: LodeHall              # the Lode Warden's, where the map has one (step 435)
var gate: DrownedGate           # the doors across the road, and what opens them (step 441; only where the map has them)
var gate_lamps: Array[GateLamp] = []
var flame: DeepFlame            # the one you carry, if you do
var _viewing := false
var done := false
var chest: Chest
var marrow: Marrow
var falls: Array[DeepFall] = []
var _owed := 0.0
var _pay_t := 0.0
var _beat := 0.0
var _pulse := 0.0
var _eyes: OmniLight3D
var _bad_from := -1.0            # metres of road at which a hazard cave warns you (step 460); -1: said, or no bad ground
var _veil := DeepVeil.new()      # which enemies the dark hides (step 451)


func _init() -> void:
	dungeon_id = &"deep"
	dungeon_name = NAME
	zone_min = Tuning.DEEP_LEVELS.x
	zone_max = Tuning.DEEP_LEVELS.y
	hard_extras = ["Gristlehop", "Siltmaw"]
	theme = DrownedSpire.DRESSING


## Before it enters the tree. `first`: the hand-made cave every player meets first; after it each trip is drawn from
## its seed.
func prepare(p_depth: int, p_mode: Enums.Mode, seed_value: int, first := false, p_kind := DeepChart.ROAD, biome := &"") -> void:
	depth = p_depth
	kind = p_kind
	overload = DeepChart.overload(p_depth)
	mode = p_mode
	rng.seed = seed_value
	map = DeepMap.first() if first else (DeepMap.gate() if p_kind == DeepChart.SHUT else DeepMap.make(seed_value, p_depth, p_kind))
	if biome != &"":
		map.biome = biome


func _build() -> void:
	if map.is_empty():
		map = DeepMap.first()
	seg = DeepSegment.new()
	seg.map = map
	add_child(seg)
	layout = seg.layout
	entrance_z = seg.spot(0.0, map.line).z
	if map.has("bad_from"):
		_bad_from = seg.road.get_closest_offset(seg.place(map.bad_from)) - 7.0
	for f in layout.floor_runs(false):
		_map_rect(f[0], f[1], "path")
	_map_rect(seg.place(map.get("hall", map.stead)), HALL if map.has("hall") else Vector2.ONE * 20.0, "room")
	_eyes = OmniLight3D.new()      # what you still make out round your feet in the dark; it closes with the Hush
	_eyes.light_color = Color(0.62, 0.66, 1.0)
	_eyes.light_energy = 0.0
	_eyes.light_specular = 0.2
	_eyes.omni_attenuation = 0.8
	add_child(_eyes)
	exit_door = DungeonDoor.new()
	exit_door.action_text = "climb out"
	exit_door.title = "Way up"
	exit_door.frame_color = DeepKit.TIMBER
	exit_door.glow_color = Color(0.5, 0.85, 1.0)
	exit_door.height = 3.2
	exit_door.depth = 1.6
	exit_door.position = entrance_point()
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	var fights := DeepFights.roll(map.seed, map.stops.size(), map.sections == ["first"], kind == DeepChart.DEN)
	for i in map.stops.size():
		var at := seg.road.sample_baked(seg.beetle.halts[i])
		stops.append(_stop(StringName("deep_%d" % i), at, 24.0, [] if i == gate_stop() else fights.stops[i], true))
	stead = _boss_hall() if map.has("hall") else _stop(&"deep_stead", seg.place(map.stead), 22.0, fights.stead, true)
	if kind == DeepChart.COLOSSUS:
		_put_colossus()
	for l in map.lurks:
		var on_lamp: bool = l.size() > 4      # wakes as that gate lamp catches, not as you come near
		triggers.append(_stop(StringName("deep_lurk_%d" % triggers.size()), seg.spot(l[0], l[1]), l[2] * 2.0, DeepFights.GATE_LAMP if on_lamp else DeepFights.lurk(l[3]), on_lamp))
	rooms.append_array(stops)
	rooms.append(stead)
	for s in stops:
		if stops.find(s) == gate_stop():
			continue
		s.cleared.connect(func(_r):
			said.emit("The walls go quiet. The Glimmerwick moves on: stay in its light.")
			_after(1.2, seg.beetle.go))
	stead.cleared.connect(func(_r): _win())
	seg.beetle.halted.connect(func(i: int):
		if i == gate_stop():
			_at_the_gate()
		else:
			stops[i].wake())
	if map.has("gate"):
		_build_gate()
	seg.beetle.arrived.connect(func():
		if kind == DeepChart.COLOSSUS:
			said.emit("Something has eaten this lamp, and it is still here. It hunts what burns: throw it a glowseed. There are %d in the pouch by the lampstead." % pouch.left
				if pouch.left > 0 else "Something has eaten this lamp, and it is still here. It hunts what burns: throw it a glowseed.")
		_after(3.2 if kind == DeepChart.COLOSSUS else 1.6, stead.wake))
	run_started.connect(seg.beetle.go)
	run_started.connect(func():
		for i in triggers.size():
			if (map.lurks[i] as Array).size() <= 4:      # not the ones a gate lamp wakes: those come up as it catches
				(triggers[i] as DeepStop).settle(seg.to_global(seg.road.get_closest_point(seg.to_local(triggers[i].global_position)))))
	for s in seg.seams:
		s.mined.connect(func(_s, n: int): _gain(DeepChart.glass(n, depth, kind == DeepChart.VEIN)))
	for crack in seg.cracks:
		crack.broken.connect(func(_w):
			wall_broken.emit()
			said.emit("The cracked seam gives way. Someone hid a cache here."))
	if map.has("marrow"):
		marrow = Marrow.new()
		marrow.light = seg.light
		marrow.position = seg.place(map.marrow)
		var to := seg.place(map.arrive) - marrow.position
		marrow.rotation.y = atan2(-to.x, -to.z)
		add_child(marrow)
	for c: Vector2 in map.chests:
		_put_chest(seg.place(c), 0.0)
	for h in seg.hazards:
		for n in DeepHazards.build(h, mode, overload):
			if n is FloorHazard:
				_floor_hazard(n)
			else:
				add_child(n)
				falls.append(n)
				var foot := (n as DeepFall).footprint()
				_map_rect(Vector3(foot.get_center().x, 0, foot.get_center().y), foot.size, (n as DeepFall).map_kind())


# --- The Drowned Gate (step 441) ----------------------------------------------------------------------

## Which of the beetle's halts is the one before the doors (-1: no doors here).
func gate_stop() -> int:
	return int(map.gate.stop) if map.has("gate") else -1


func _build_gate() -> void:
	gate = DrownedGate.new()
	gate.position = seg.place(map.gate.at)
	gate.deep_light = seg.light
	add_child(gate)
	gate.opened.connect(_gate_opened)
	_source(seg.beetle, Vector3.ZERO, 3.4)
	for i in (map.gate.lamps as Array).size():
		var l := GateLamp.new()
		l.light = seg.light
		l.position = seg.place(map.gate.lamps[i])
		l.has_flame = carrying
		add_child(l)
		gate_lamps.append(l)
		l.caught.connect(_lamp_caught.bind(i))
	for w in seg.waylamps:
		if w.lit:
			_source(w, Vector3.ZERO, w.talk_range)
		else:
			w.used.connect(func(_p): _source(w, Vector3.ZERO, w.talk_range))


func carrying() -> bool:
	return is_instance_valid(flame) and not flame.is_queued_for_deletion()


## `on` gives a flame to whoever carries none, until the doors are open.
func _source(on: Node3D, at: Vector3, reach: float) -> void:
	var s := FlameSource.new()
	s.position = at
	s.talk_range = reach
	s.free = func() -> bool: return not carrying() and not gate.is_open and not gate.moving and run.state == DungeonRun.State.RUNNING
	on.add_child(s)
	s.used.connect(take_flame)


func take_flame(p: PlayerController) -> void:
	if carrying():
		return
	flame = DeepFlame.new()
	flame.who = p
	flame.light = seg.light
	flame.low.connect(func(): said.emit("The flame is nearly out! Any lamp that burns will feed it."))
	flame.went_out.connect(func(): said.emit("The flame is out. Take another from the Glimmerwick, or from a lamp you have lit."))
	add_child(flame)
	said.emit("You carry a flame. It holds off the Hush, but it burns down: bring it to a dead gate lamp.")


func lamps_lit() -> int:
	return gate_lamps.filter(func(l: GateLamp) -> bool: return l.lit).size()


func _lamp_caught(l: GateLamp, i: int) -> void:
	_source(l, Vector3.ZERO, l.talk_range)
	gate.light()
	for k in (map.lurks as Array).size():
		if map.lurks[k].size() > 4 and int(map.lurks[k][4]) == i:
			triggers[k].wake()
	if lamps_lit() < gate_lamps.size():
		said.emit("It burns, and a lamp on the doors with it: %d of %d. This one will feed your flame, or give you a new one." % [lamps_lit(), gate_lamps.size()])
	else:
		said.emit("The last lamp burns. Go back to the doors.")
	_try_gate()


func _at_the_gate() -> void:
	if lamps_lit() < gate_lamps.size():
		said.emit("The Drowned Gate. Three lamps hold it shut, and all of them are dead. Take a flame from the Glimmerwick and carry it to them."
			if lamps_lit() == 0 else "The Drowned Gate. %d of its lamps still want a flame." % (gate_lamps.size() - lamps_lit()))
	_try_gate()


## Three lamps, the beetle before the doors, and you there to see it: they open.
func _try_gate() -> void:
	if gate == null or gate.is_open or gate.moving or lamps_lit() < gate_lamps.size() or seg.beetle.state != Glimmerwick.State.HALT:
		return
	var p := get_tree().get_first_node_in_group("players") as Node3D
	if p != null and p.global_position.distance_to(gate.global_position) < 17.0:
		if carrying():
			flame.queue_free()
		gate.open()


## While the beetle waits before the doors and you stand in the court, the camera draws back and down far enough to see them whole.
func _view_gate(p: Node3D) -> void:
	if gate == null:
		return
	var on := seg.beetle.halted_at() == gate_stop() and p.global_position.distance_to(gate.global_position) < Tuning.DEEP_GATE_VIEW.near \
		and p.global_position.z > gate.global_position.z and not (rooms + triggers).any(func(r: DeepStop) -> bool: return r.is_sealed())
	if on == _viewing:
		return
	_viewing = on
	if on:
		get_tree().call_group("camera_rig", "frame_room", gate.global_position + Vector3(0, 2.4, 4.0), Vector2.ONE * Tuning.DEEP_GATE_VIEW.back, 1.0, Tuning.DEEP_GATE_VIEW.pitch)
	else:
		get_tree().call_group("camera_rig", "clear_frame")


func _gate_opened() -> void:
	var s := stops[gate_stop()]
	s.logic.state = AmbushRoomState.State.CLEARED
	s.cleared.emit(s)
	said.emit("The Drowned Gate stands open. Whatever was shut in here has heard it.")
	_after(1.6, seg.beetle.go)


## The Lode Warden's hall in place of a last stand: bars rise behind you, its posts catch, and it comes up in the middle.
func _boss_hall() -> DeepStop:
	boss_title = "The Lode Warden"
	hall = LodeHall.new()
	hall.asleep = true
	hall.light = seg.light
	hall.beetle = seg.beetle
	hall.mode = mode
	hall.overload = overload
	hall.position = seg.place(map.hall)
	add_child(hall)
	var r := DeepStop.new()
	r.seals = true
	r.doors = {"s": [0.0]}
	r.door_width = TileLayout.CELL
	r = _stop(&"boss", hall.position, 0.0, [], true, r)
	r.sealed.connect(func(_r): hall.wake())
	seg.beetle.arrived.connect(func(): room_frame = Tuning.CAMERA_ROOM_FRAME_LODE)      # the hall alone: the stops keep theirs
	return r


## The Wickgulper alone in place of the last stand (step 477), as far from the beetle's dock as the cave lets it, and a dead miner's pouch.
func _put_colossus() -> void:
	boss_title = "The Wickgulper"
	var mid := stead.position
	var at := _clear_spot(mid, 9.0, 5.0, 2.4)
	stead.waves = [[{"kind": DeepFights.COLOSSUS, "count": 1, "at": at - mid, "style": "burrow"}]]
	stead.logic = AmbushRoomState.new(1)      # it was built for the last stand's waves
	pouch = DeepPouch.new()
	pouch.position = _clear_spot(seg.road.sample_baked(maxf(seg.road.get_baked_length() - 9.0, 0.0)), 4.0, 2.2, 0.9)
	add_child(pouch)
	pouch.taken.connect(func(n: int): said.emit("You take %d glowseed%s from the pouch." % [n, "" if n == 1 else "s"] if n > 0 else "You can carry no more glowseeds."))


## The clearest floor between `near` and `far` metres of `mid` (this node's space): `room` metres clear if there is any, else the best there is.
func _clear_spot(mid: Vector3, far: float, near: float, room: float) -> Vector3:
	var best := mid
	var most := -INF
	for ring in 4:
		var r := lerpf(far, near, ring / 3.0)
		for i in 16:
			var p := mid + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * r
			var c := _clearance(p, seg.road.sample_baked(seg.road.get_baked_length()))
			if seg.road.get_closest_point(p).distance_to(p) < 2.2:
				c -= 2.0
			if c > most:
				most = c
				best = p
		if most >= room:
			break
	return best


## The Wickgulper drinks from the lampstead and the beetle until `share` of their circles is left; 1.0 gives it back.
func drink(share: float, seconds := 1.4) -> void:
	for c: Dictionary in [seg.stead_circle, seg.beetle.circle]:
		if c.is_empty() or c.power <= 0.0 or is_equal_approx(c.power, share):
			continue
		if not is_inside_tree() or seconds <= 0.0:
			c.power = share
			continue
		create_tween().tween_method(func(v: float) -> void: c.power = v, float(c.power), share, seconds).set_trans(Tween.TRANS_SINE)
	if is_inside_tree() and seconds > 0.0:
		create_tween().tween_property(seg.beetle, "dim", share, seconds)
		for l in seg.stead_lamps:
			if l.light_energy > 0.0:
				create_tween().tween_property(l, "light_energy", DeepSegment.STEAD_ENERGY * share, seconds)


## Metres from `p` (world) to the nearest rock, the lampstead or the beetle: - is in one of them.
func clearance(p: Vector3) -> float:
	return _clearance(to_local(p), to_local(seg.beetle.global_position))


func _clearance(p: Vector3, beetle: Vector3) -> float:
	var stand := seg.place(map.stead)
	return minf(-seg.rock.edge_distance(p.x, p.z), minf(Vector2(p.x - stand.x, p.z - stand.z).length() - 1.3, Vector2(p.x - beetle.x, p.z - beetle.z).length() - 2.0))


## While it lives and you are near it the camera stands back, as in a boss's room.
func _view_colossus(p: Node3D) -> void:
	if kind != DeepChart.COLOSSUS:
		return
	var on := not done and stead.alive() > 0 and p.global_position.distance_to(stead.global_position) < 24.0
	if on == _viewing:
		return
	_viewing = on
	if on:
		get_tree().call_group("camera_rig", "frame_room", stead.global_position, Vector2.ONE * Tuning.CAMERA_COLOSSUS, 1.0)
	else:
		get_tree().call_group("camera_rig", "clear_frame")


func _stop(id: StringName, at: Vector3, width: float, waves: Array, sleeps: bool, r := DeepStop.new()) -> DeepStop:
	r.room_id = id
	r.size = Vector2.ONE * width if width > 0.0 else HALL
	r.waves = _hard_mix(waves) if width > 0.0 else [[{"kind": "Lode Warden", "count": 1, "at": Vector3(0, 0, -4.0), "style": "burrow"}]]
	r.zone_min = zone_min + depth - 1
	r.zone_max = zone_max
	r.entry_level = entry_level
	r.mode = mode
	r.rng.seed = rng.randi()
	r.open_at = open_at
	r.asleep = sleeps
	r.position = at
	add_child(r)
	_wire(r)
	return r


func _put_chest(at: Vector3, yaw: float) -> Chest:
	var c := Chest.new()
	c.position = at
	c.rotation.y = yaw
	add_child(c)
	chests.append(c)
	c.used.connect(func(p): chest_opened.emit(c, p))
	return c


func _after(seconds: float, what: Callable) -> void:
	var t := create_tween()      # the tween dies with the dungeon, so leaving early calls nothing
	t.tween_interval(seconds)
	t.tween_callback(what)


func _gain(n: int) -> void:
	glass += n
	glass_found.emit(n, glass)


func _win() -> void:
	done = true
	for h: Node in hazards + falls:      # held: the cave is quiet, and the walk to the last seams is yours
		h.set("active", false) if h is DeepFall else (h as FloorHazard).set_active(false)
	hush.clear()
	_gain(DeepChart.glass(Tuning.DEEP_TRIP_GLASS + int({DeepChart.DEN: Tuning.DEEP_DEPTH.den, DeepChart.HAZARD: Tuning.DEEP_DEPTH.bad, DeepChart.COLOSSUS: Tuning.DEEP_DEPTH.colossus}.get(kind, 0)), depth))
	chest = _put_chest(seg.place(map.end_chest), 0.5)
	if kind in [DeepChart.CACHE, DeepChart.HAZARD]:
		_put_chest(_beside_chest(), -0.4)
	open_portal()
	var on := DeepOnward.new()
	on.position = to_local(seg.beetle.global_position)
	add_child(on)
	on.used.connect(func(p): onward_requested.emit(p))
	finished.emit()


## Clear floor for a second chest near the first, away from the way up and the lampstead.
func _beside_chest() -> Vector3:
	var at := seg.place(map.end_chest)
	for i in 48:
		@warning_ignore("integer_division")
		var p := at + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12.0) * (2.4 + 0.5 * (i / 12))
		if open_at(to_global(p)) and p.distance_to(seg.place(map.portal)) > 3.2 and p.distance_to(seg.place(map.stead)) > 3.4:
			return p
	return at + Vector3(0, 0, 2.0)


# --- What Marrow sells ------------------------------------------------------------------------------

## His upgrades, as they stand for `p`: at the start of a trip, and again when one is bought (the lamp then swells).
func apply_ranks(p: PlayerProgress, swell := false) -> void:
	hush.rate = DeepShop.hush_rate(p)
	var wide := DeepShop.lamp_radius(p)
	if swell and not is_equal_approx(wide, seg.beetle.radius):
		create_tween().tween_property(seg.beetle, "radius", wide, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		seg.beetle.radius = wide


## Throws one of `p`'s glowseeds or blast caps where they aim, or straight ahead. The bag is the scene's to pay from.
func throw(p: PlayerController, id: StringName) -> DeepThrown:
	var t := DeepThrown.new()
	t.id = id
	t.light = seg.light
	t.from = to_local(p.global_position) + Vector3(0, 1.3, 0)
	t.to = to_local(_landing(p, id))
	if id == DeepShop.SEED:
		t.radius = Tuning.DEEP_SEED.radius
		t.burn = DeepShop.seed_burn(p.progress)
	else:
		t.radius = DeepShop.cap_radius(p.progress)
		t.blew.connect(_blast.bind(t.radius, p))
	add_child(t)
	return t


## Where a throw comes down: the reticle; or, for a cap, the enemy or cracked seam you face; or straight ahead. Never in rock.
func _landing(p: PlayerController, id: StringName) -> Vector3:
	var o := Vector3(p.global_position.x, global_position.y, p.global_position.z)
	var go := p.throw_aim()
	if go == Vector3.ZERO:
		go = p.forward() * Tuning.DEEP_THROW.y
		if id == DeepShop.CAP:
			var best := deg_to_rad(35.0)
			var marks: Array = get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool:
				return e is Combatant and not (e as Combatant).is_dead() and (e as Combatant).hit_radius() >= 0.0)
			marks.append_array(seg.cracks.filter(func(c: DeepCrackedSeam) -> bool: return not c.is_broken))
			for m: Node3D in marks:
				var to := m.global_position - o
				to.y = 0.0
				if to.length() > 0.5 and to.length() <= Tuning.DEEP_THROW.z and p.forward().angle_to(to.normalized()) < best:
					best = p.forward().angle_to(to.normalized())
					go = to
	go.y = 0.0
	var dir := go.normalized()
	var reach := clampf(go.length(), Tuning.DEEP_THROW.x, Tuning.DEEP_THROW.z)
	var at := o
	var d := 0.0
	while d < reach:
		d = minf(d + 0.25, reach)
		var next := o + dir * d
		var here := to_local(next)
		if seg.rock.edge_distance(here.x, here.z) > -0.7 or seg.cracks.any(func(c: DeepCrackedSeam) -> bool:
				return not c.is_broken and c.surface_distance(next) < 0.5):
			break
		at = next
	return at


## A cap goes off: cracked seams in reach break at once, enemies take the blow, you take nothing.
func _blast(at: Vector3, radius: float, p: PlayerController) -> void:
	Sfx.play("cap_blast", at)
	FinisherFx.flash(self, at + Vector3(0, 0.6, 0), DeepKit.WICK.lightened(0.4), radius * 0.8, 0.16)
	FinisherFx.afterburst(self, at, radius, DeepKit.WICK)
	FinisherFx.quake(self, at, radius * 0.8)
	for c in seg.cracks:
		if not c.is_broken and c.surface_distance(at) <= radius:
			c.hits = BreakableWall.HITS_TO_BREAK - 1
			c.strike()
	if not is_instance_valid(p) or p.is_dead():
		return
	p.jolt_camera(0.3 if p.global_position.distance_to(at) < 14.0 else 0.12)
	for e in get_tree().get_nodes_in_group("enemies"):
		var c := e as Combatant
		if c == null or c.is_dead() or c.hit_radius() < 0.0:
			continue
		if Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() <= radius + c.hit_radius():
			p.weapon_strike(c, DeepShop.cap_power(p.progress), false)


# --- The Hush ---------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("players") as PlayerController
	if p == null or run.state != DungeonRun.State.RUNNING:
		return
	_try_gate()
	_view_gate(p)
	_view_colossus(p)
	if p.is_dead() or done:
		hush.clear()
	var lit := done or p.is_dead() or seg.light.light_at(p.global_position) > -SLACK
	_owed += hush.tick(delta, lit)
	p.statuses.hold(Enums.Status.HUSH, hush.count())
	_pay_t += delta
	if _pay_t >= 1.0:
		_pay_t = 0.0
		if _owed > 0.0 and not p.is_dead():
			p.receive({"damage": FloorHazard.damage_for(p, _owed, Enums.Element.DARK), "crit": false, "blocked": false,
				"dot": true, "hazard": true})
		_owed = 0.0
	if _bad_from >= 0.0 and seg.beetle.along > _bad_from:
		_bad_from = -1.0
		said.emit("Bad ground ahead, right across the road. The Glimmerwick will not wait: cross when it goes quiet, and stay in the light.")
	_heart(delta, p)
	seg.light.veil(_veil.tick(delta, get_tree().get_nodes_in_group("enemies"), seg.light, done))


## The dark closing in: the screen's edge tightens and a heartbeat quickens, each beat on its own pulse.
func _heart(delta: float, p: PlayerController) -> void:
	var g := hush.grip()
	_pulse = maxf(_pulse - delta * 2.5, 0.0)
	seg.light.grip = g * (0.86 + 0.14 * _pulse)
	var dark := 0.0 if done else clampf(-seg.light.light_at(p.global_position), 0.0, 1.0)
	_eyes.global_position = p.global_position + Vector3(0, 3.0, 0)
	_eyes.light_energy = move_toward(_eyes.light_energy, EYES * dark, delta * EYES * 1.5)
	_eyes.omni_range = lerpf(10.0, 6.0, g)
	_eyes.visible = _eyes.light_energy > 0.01
	seg.light.eyes = Vector4(p.global_position.x, p.global_position.z, lerpf(7.0, 4.0, g), _eyes.light_energy / EYES)
	if g < 0.12:
		_beat = 0.0
		return
	_beat -= delta
	if _beat <= 0.0:
		_beat = lerpf(1.15, 0.55, g)
		_pulse = 1.0
		Sfx.play("hush_heart", p.global_position, lerpf(-10.0, -1.0, g), 1.0, true)


# --- Per dungeon ------------------------------------------------------------------------------------

func panel_text() -> String:
	var place: String = DeepBiome.NAMES[seg.biome]
	var out := "%s  ·  Depth %d\n" % [place, depth]
	if kind != DeepChart.ROAD:      # on a line of its own: the panel is 26 letters wide
		out += DeepChart.title(kind) + "\n"
	if done:
		out += "The lampstead is lit" if hall == null else "The hall is lit"
	elif seg.beetle.state == Glimmerwick.State.WAIT:
		out += "Follow the Glimmerwick"
	elif seg.beetle.state == Glimmerwick.State.DONE:
		out += "The Wickgulper" if kind == DeepChart.COLOSSUS else "Hold the lampstead" if hall == null else "The Lode Warden"
	elif gate != null and seg.beetle.state == Glimmerwick.State.HALT and seg.beetle.halted_at() == gate_stop():
		out += "The doors open" if gate.moving or gate.is_open else "Gate lamps %d / %d" % [lamps_lit(), gate_lamps.size()]
	else:
		var fought := stops.filter(func(s): return stops.find(s) != gate_stop())
		out += "Stops %d / %d" % [fought.filter(func(s): return s.is_cleared()).size(), fought.size()]
	if carrying():
		out += "\nFlame %d s" % ceili(flame.left)
	return out + "\nDeepglass %d" % glass


## Floor clear of the rock: where an enemy may come up.
func open_at(p: Vector3) -> bool:
	return seg.rock.edge_distance(p.x, p.z) < -1.1


func is_blocked(cell: Vector2i) -> bool:
	if layout.at(cell.x, cell.y) == "G":
		return gate != null and not gate.is_open
	if layout.at(cell.x, cell.y) != "k":
		return false
	var at := layout.center_v(cell)
	return seg.cracks.any(func(w: DeepCrackedSeam) -> bool: return not w.is_broken and w.position.distance_to(at) < 3.0 * TileLayout.CELL)


func surface_at(p: Vector3) -> String:
	for q in ([] if DeepBiome.is_dry(seg.biome) else map.pools):
		if seg.spot(q[0], q[1]).distance_to(Vector3(p.x, 0, p.z)) < float(q[2]) * 0.8:
			return "water"
	return "stone"


func entrance_point() -> Vector3:
	return seg.place(map.door)


func arrival_point() -> Vector3:
	return seg.place(map.arrive) + Vector3(0, 0.1, 0)


func checkpoint_position() -> Vector3:
	return arrival_point()


func open_portal() -> ReturnPortal:
	if portal != null:
		return portal
	portal = ReturnPortal.new()
	portal.title = "Way up"
	portal.position = seg.place(map.portal)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal
