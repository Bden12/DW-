extends SceneTree
## A gallery of the ground effects on the Drowned Spire's floor, seen from the game camera, frozen
## in one state so each look can be judged side by side (GDD 14 "How hazards look and sound").
##   tools/sh/render.sh hazard_gallery out.png <idle|warn|live> [hazards|swamp|ground|lab|moon|sun|star] [colorblind 0-3]
## lab (plan row R3-02): laser gate, low sweeper, scan bar, tripwire, coolant vent, conveyor, lab shock floor.
## moon (plan row R4-11): gravity well, moonlight bridge, tide ring, low-gravity zone.
## star (plan row R4-12): falling star, constellation lines, cloud gap, updraft.
## hazards: shock panel, geyser vent, mire, spore trap. swamp (step 123): toxic pool, grasping roots,
## spore trap, mire. ground: attack telegraphs (circle, line,
## cone), an enemy field (warning in "warn", armed otherwise) and a spore cloud.
## The gameplay clocks are set and frozen; only the looks keep moving. The rooms are switched off
## so nothing drops in.

var arena
var frames := 0
var time := 0.0
var out_path := "user://gallery.png"
var state := "idle"
var set_name := "hazards"
var placed := false
var items: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		state = args[1]
	if args.size() > 2:
		set_name = args[2]
	if args.size() > 3:    # the Colorblind mode, 0-3 (SignalPalette)
		GameSettings.ensure_loaded()
		GameSettings.set_value("colorblind", int(args[3]))
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	if arena.dungeon == null:
		if arena.player:
			arena.travel_to_region(arena.player, SaltmereFlats.ID)
		frames = 0
		return time > 60.0
	var d: DrownedSpire = arena.dungeon
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	var c := d.layout.room_center("C")
	if frames == 3:
		for r in d.rooms:
			r.process_mode = Node.PROCESS_MODE_DISABLED
		player.global_position = c + Vector3(0, 0.1, 4.2)
		for h in arena.get_tree().get_nodes_in_group("hazards"):
			if h.global_position.distance_to(c) < 16.0:
				h.queue_free()   # the room's own corner panels
		player.rotation.y = 0.0
		arena.rig.yaw = 0.0
	if frames == 20 and not placed:
		placed = true
		if set_name == "ground":
			_place_ground(d, c)
		elif set_name == "lab":
			_place_lab(d, c)
		elif set_name == "moon":
			_place_moon(d, c)
		elif set_name == "star":
			_place_star(d, c)
		elif set_name == "sun":
			_place_sun(d, c)
		else:
			_place_hazards(d, c)
	if placed:
		_hold()
	if frames == 20 + 75:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return time > 90.0


func _place_hazards(d: Node, c: Vector3) -> void:
	var spots := [c + Vector3(-3.2, 0, 0.6), c + Vector3(3.2, 0, 0.6), c + Vector3(-3.2, 0, 8.0), c + Vector3(3.2, 0, 8.0)]
	var kinds := [FloorHazard.Kind.SHOCK, FloorHazard.Kind.GEYSER, FloorHazard.Kind.MIRE, FloorHazard.Kind.POISON]
	if set_name == "swamp":
		kinds = [FloorHazard.Kind.TOXIC, FloorHazard.Kind.ROOTS, FloorHazard.Kind.MIRE, FloorHazard.Kind.POISON]
	for i in 4:
		var sz := Vector2(5, 5) if i != 2 else Vector2(5, 4)
		if kinds[i] == FloorHazard.Kind.ROOTS:
			sz = Vector2(3, 3)
		var h := FloorHazard.make(kinds[i], spots[i], sz)
		d.add_child(h)
		h.set_physics_process(false)
		items.append(h)
	if set_name == "swamp":
		_pose_swamp()
		return
	var shock: FloorHazard = items[0]
	var vent: FloorHazard = items[1]
	var trap: FloorHazard = items[3]
	match state:
		"idle":
			shock._t = 1.0
			vent._t = 1.0
		"warn":
			shock._t = shock.shock_off() + FloorHazard.SHOCK_WARN * 0.6
			vent._t = vent.geyser_period() - FloorHazard.GEYSER_WARN * 0.45
			trap._set_trap(FloorHazard.Trap.HISSING)
			trap._trap_t = FloorHazard.POISON_HISS * 0.55
		_:
			shock._t = shock.shock_off() + FloorHazard.SHOCK_WARN + 0.4
			trap._set_trap(FloorHazard.Trap.CLOUD)
			trap._trap_t = 1.0


## The swamp set: toxic pool (0), roots (1), mire (2), spore trap (3).
func _pose_swamp() -> void:
	var toxic: FloorHazard = items[0]
	var roots: FloorHazard = items[1]
	var trap: FloorHazard = items[3]
	match state:
		"warn":
			toxic._grace = FloorHazard.TOXIC_WARN * 0.6
			roots._set_trap(FloorHazard.Trap.HISSING)
			roots._trap_t = FloorHazard.ROOTS_WARN * 0.6
			trap._set_trap(FloorHazard.Trap.HISSING)
			trap._trap_t = FloorHazard.POISON_HISS * 0.55
		"live":
			toxic._grace = FloorHazard.TOXIC_WARN + 1.0
			roots._set_trap(FloorHazard.Trap.CLOUD)
			roots._trap_t = 0.1
			trap._set_trap(FloorHazard.Trap.CLOUD)
			trap._trap_t = 1.0
		"off":
			for h in items:
				h.set_active(false)


func _hold() -> void:
	if set_name != "hazards":
		return
	var vent: FloorHazard = items[1]
	var mire: FloorHazard = items[2]
	if state == "live":
		# Burst the vent so the picture lands about a fifth of a second into the spout.
		if frames == 20 + 75 - 1:
			vent._t = vent.geyser_period() + 0.01
			vent._spout()
		if frames % 25 == 0:
			mire.ripple_at(mire.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))


func _place_ground(d: Node, c: Vector3) -> void:
	var circ := AttackTelegraph.circle(d, c + Vector3(-4.2, 0, 7.0), 2.0, 10.0)
	var line := AttackTelegraph.line(d, c + Vector3(0, 0, 9.0), Vector3.FORWARD, 7.5, 1.6, 10.0)
	var cone := AttackTelegraph.cone(d, c + Vector3(4.2, 0, 9.0), Vector3.FORWARD, 4.0, 70.0, 10.0)
	for t in [circ, line, cone]:
		t._t = 6.0   # 60% filled
		t.set_process(false)
		GroundFx.set_param(t._fill, &"progress", 0.6)
	var field := FieldEffect.new()
	field.kind = Enums.Status.CHILL
	field.radius = 2.2
	field.warn = 1.0
	field.duration = 99.0
	d.add_child(field)
	field.global_position = c + Vector3(-3.5, 0, 2.0)
	field.set_process(false)
	field.advance(0.5 if state == "warn" else 1.2, [])
	var cloud := FloorHazard.spore_cloud(c + Vector3(3.5, 0, 2.0))
	d.add_child(cloud)
	cloud.set_physics_process(false)


## The lab set (plan row R3-02): front row = lab shock floor (-3.2), coolant vent (3.2); middle = a laser
## gate across the room and a tripwire; back row = conveyor, a low sweeper and a scan bar (idle/warn/live).
func _place_lab(d: Node, c: Vector3) -> void:
	var shock := FloorHazard.make(FloorHazard.Kind.SHOCK, c + Vector3(-3.2, 0, 0.6), Vector2(5, 5))
	shock.lab = true
	var vent := FloorHazard.make(FloorHazard.Kind.COOLANT, c + Vector3(3.2, 0, 0.6), Vector2(5, 5))
	var belt := FloorHazard.make(FloorHazard.Kind.CONVEYOR, c + Vector3(-3.2, 0, 8.0), Vector2(5, 3))
	for h in [shock, vent, belt]:
		d.add_child(h)
		h.set_physics_process(false)
		items.append(h)
	var gate := LaserHazard.gate(c + Vector3(-6, 0, 3.6), 0.0, 12.0)
	var wire := LaserHazard.tripwire(c + Vector3(-6, 0, 5.2), 0.0, 12.0)
	var sweep := LaserHazard.sweeper(c + Vector3(3.2, 0, 8.0), true, true, 0.4, 3.5)
	var scan := LaserHazard.security(LaserHazard.Kind.SCAN, c + Vector3(0, 0, 4.5), Vector2(14, 5))
	for l in [gate, wire, sweep, scan]:
		d.add_child(l)
		l.set_physics_process(false)
		items.append(l)
	scan.set_active(true)
	match state:
		"idle":
			shock._t = 1.0
			vent._t = 1.0
			gate._t = 0.5
			scan._t = 0.0
		"warn":
			shock._t = shock.shock_off() + FloorHazard.SHOCK_WARN * 0.6
			vent._t = vent.geyser_period() - FloorHazard.GEYSER_WARN * 0.45
			gate._t = gate.gate_dead() + 0.35
			scan._t = 0.6
		_:
			shock._t = shock.shock_off() + FloorHazard.SHOCK_WARN + 0.4
			gate._t = gate.gate_dead() + LaserHazard.GATE_WARN + 0.3
			scan._t = LaserHazard.SWEEP_WARN + 1.0
	sweep._t = 1.0 if state != "live" else 2.0
	for l in [gate, wire, sweep, scan]:
		l.advance(0.0, [])


## The Moon set (plan row R4-11): well (0), bridge (1), tide ring (2), low-gravity zone (3), frozen in `state`.
func _place_moon(d: Node, c: Vector3) -> void:
	var well := MoonHazard.well(c + Vector3(-5.0, 0, 2.0))
	var bridge := MoonHazard.bridge(c + Vector3(5.0, 0, 1.0), Vector2(2.5, 5.0))
	var tide := MoonHazard.tide(c + Vector3(-4.5, 0, 11.0))
	var low := MoonHazard.low_gravity(c + Vector3(5.0, 0, 9.0), Vector2(6, 5))
	for h in [well, bridge, tide, low]:
		d.add_child(h)
		h.pose(state)
		items.append(h)


## The Star set (plan row R4-12): falling star (0), constellation of low lines (1), cloud gap (2), updraft (3), frozen in `state`.
func _place_star(d: Node, c: Vector3) -> void:
	var star := StarHazard.star(c + Vector3(-5.0, 0, 2.0))
	var lines := StarHazard.lines([c + Vector3(2.0, 0, 0.0), c + Vector3(7.0, 0, 1.0), c + Vector3(5.0, 0, 5.0)], true)
	var gap := StarHazard.gap(c + Vector3(-4.5, 0, 10.0), Vector2(5, 3))
	var up := StarHazard.updraft(c + Vector3(5.0, 0, 10.0))
	for h in [star, lines, gap, up]:
		d.add_child(h)
		h.pose(state)
		items.append(h)


## The Sun set (plan row R4-10): sunbeam off a mirror (0), glare zone with a shade patch (1), solar flare (2), frozen in `state`.
func _place_sun(d: Node, c: Vector3) -> void:
	var mirror := SunMirror.new()
	mirror.position = c + Vector3(6.0, 0, 3.0)
	mirror.rotation.y = deg_to_rad(135.0)   # faces (-x, +z): the +X beam bounces toward +Z
	d.add_child(mirror)
	var beam := SunHazard.beam(c + Vector3(-6.0, 0, 3.0), deg_to_rad(-90.0))
	beam.mirrors_override = [mirror]
	var shades: Array[Rect2] = [Rect2(Vector2(c.x + 1.0, c.z + 8.0), Vector2(3.0, 3.0))]
	var glare := SunHazard.glare(c + Vector3(0.0, 0, 10.0), Vector2(9, 6), shades)
	var flare := SunHazard.flare(c + Vector3(-4.5, 0, 14.5))
	for h in [beam, glare, flare]:
		d.add_child(h)
		h.pose(state)
		items.append(h)
