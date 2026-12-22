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

const NAME := "The Lantern Deep"
const SLACK := 0.4             # metres past the edge that still count as lit
const EYES := 5.0              # the sight you keep out there (the Hush pass dims it)
const WAVES := [
	[[{"kind": "Siltmaw", "count": 1, "style": "burrow"}, {"kind": "Gristlehop", "count": 2, "style": "rise"}]],
	[[{"kind": "Gristlehop", "count": 3, "style": "rise"}],
		[{"kind": "Rustcarapace", "count": 1, "style": "burrow"}, {"kind": "Hexlantern", "count": 1, "style": "rise"}]],
]
const STEAD_WAVES := [
	[{"kind": "Siltmaw", "count": 3, "style": "burrow"}],
	[{"kind": "Gristlehop", "count": 3, "style": "rise"}, {"kind": "Hexlantern", "count": 1, "style": "rise"}],
	[{"kind": "Rustcarapace", "count": 1, "style": "burrow", "variant": Enums.Variant.ELITE},
		{"kind": "Siltmaw", "count": 2, "style": "burrow"}],
]
## Sleepers in the dark pockets, by their seams: [column, row, half-width in metres, wave].
const LURKERS := [
	[3.4, 4.5, 6.0, [{"kind": "Gristlehop", "count": 2, "style": "rise"}]],
	[18.6, 7.8, 6.0, [{"kind": "Siltmaw", "count": 2, "style": "burrow"}]],
]

var depth := 1
var seg: DeepSegment
var hush := DeepHush.new()
var glass := 0
var stops: Array[DeepStop] = []
var stead: DeepStop
var done := false
var chest: Chest
var _owed := 0.0
var _pay_t := 0.0
var _beat := 0.0
var _pulse := 0.0
var _eyes: OmniLight3D


func _init() -> void:
	dungeon_id = &"deep"
	dungeon_name = NAME
	zone_min = Tuning.DEEP_LEVELS.x
	zone_max = Tuning.DEEP_LEVELS.y
	hard_extras = ["Gristlehop", "Siltmaw"]
	theme = DrownedSpire.DRESSING


## Before it enters the tree.
func prepare(p_depth: int, p_mode: Enums.Mode, seed_value: int) -> void:
	depth = p_depth
	mode = p_mode
	rng.seed = seed_value


func _build() -> void:
	seg = DeepSegment.new()
	add_child(seg)
	layout = seg.layout
	entrance_z = seg.spot(0.0, 16.2).z
	for f in layout.floor_runs(false):
		_map_rect(f[0], f[1], "path")
	_map_rect(seg.spot(DeepSegment.STEAD.x, DeepSegment.STEAD.y), Vector2.ONE * 20.0, "room")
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
	for i in DeepSegment.STOPS.size():
		var at := seg.road.sample_baked(seg.beetle.halts[i])
		stops.append(_stop(StringName("deep_%d" % i), at, 24.0, WAVES[i], true))
	stead = _stop(&"deep_stead", seg.spot(DeepSegment.STEAD.x, DeepSegment.STEAD.y), 22.0, STEAD_WAVES, true)
	for l in LURKERS:
		triggers.append(_stop(StringName("deep_lurk_%d" % triggers.size()), seg.spot(l[0], l[1]), l[2] * 2.0, [l[3]], false))
	rooms.append_array(stops)
	rooms.append(stead)
	for s in stops:
		s.cleared.connect(func(_r):
			said.emit("The walls go quiet. The Glimmerwick moves on: stay in its light.")
			_after(1.2, seg.beetle.go))
	stead.cleared.connect(func(_r): _win())
	seg.beetle.halted.connect(func(i: int): stops[i].wake())
	seg.beetle.arrived.connect(func(): _after(1.6, stead.wake))
	run_started.connect(seg.beetle.go)
	for s in seg.seams:
		s.mined.connect(func(_s, n: int): _gain(n))
	seg.cracked.broken.connect(func(_w):
		wall_broken.emit()
		said.emit("The cracked seam gives way. Someone hid a cache here."))
	_put_chest(seg.spot(16.5, 2.6), 0.0)


func _stop(id: StringName, at: Vector3, width: float, waves: Array, sleeps: bool) -> DeepStop:
	var r := DeepStop.new()
	r.room_id = id
	r.size = Vector2.ONE * width
	r.waves = _hard_mix(waves)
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
	hush.clear()
	_gain(Tuning.DEEP_TRIP_GLASS)
	chest = _put_chest(seg.spot(8.4, 4.6), 0.5)
	open_portal()
	finished.emit()


# --- The Hush ---------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("players") as PlayerController
	if p == null or run.state != DungeonRun.State.RUNNING:
		return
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
	_heart(delta, p)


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
	var out := "%s  ·  Depth %d\n" % [NAME, depth]
	if done:
		out += "The lampstead is lit"
	elif seg.beetle.state == Glimmerwick.State.WAIT:
		out += "Follow the Glimmerwick"
	elif seg.beetle.state == Glimmerwick.State.DONE:
		out += "Hold the lampstead"
	else:
		out += "Stops %d / %d" % [stops.filter(func(s): return s.is_cleared()).size(), stops.size()]
	return out + "\nDeepglass %d" % glass


## Floor clear of the rock: where an enemy may come up.
func open_at(p: Vector3) -> bool:
	return seg.rock.edge_distance(p.x, p.z) < -1.1


func is_blocked(cell: Vector2i) -> bool:
	return layout.at(cell.x, cell.y) == "k" and cell.y < 4 and not seg.cracked.is_broken


func surface_at(p: Vector3) -> String:
	for q in DeepSegment.POOLS:
		if seg.spot(q[0], q[1]).distance_to(Vector3(p.x, 0, p.z)) < float(q[2]) * 0.8:
			return "water"
	return "stone"


func entrance_point() -> Vector3:
	return seg.spot(7.0, 17.85)


func arrival_point() -> Vector3:
	return seg.spot(7.35, 17.05) + Vector3(0, 0.1, 0)


func checkpoint_position() -> Vector3:
	return arrival_point()


func open_portal() -> ReturnPortal:
	if portal != null:
		return portal
	portal = ReturnPortal.new()
	portal.title = "Way up"
	portal.position = seg.spot(10.7, 4.7)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal
