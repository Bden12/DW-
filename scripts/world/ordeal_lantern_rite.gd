class_name OrdealLanternRite
extends OrdealLights
## Gloamfen's Ordeal, the Lantern Rite (step 572; GDD 09 "The Lantern Rite"): a root-woven islet in black water, four lanterns on bent
## stalks, a dead tree behind that remembers being lit. Husks climb out of the fen in shells no blade can mark. Each wears the names of two
## lights: lead it to one lantern and strike it there, then to the other before the first goes out, and the combo cracks a layer.
##   the test   reading which two lanterns, and moving a slow, leaping thing between them in time. Damage does nothing at all.
##   waves      one husk, two at once, two more, then the Elder in three layers; each crack of the Elder moves every light one lantern on.
##   Hard       two at once from the start, husks in two layers, the Elder in four, less time to hold a light, and the lights always move.
## The tree behind takes a bough of lights with every crack, and all of them at the end.

## A row a wave: a list of husks, each its layers (Reactions ids).
const WAVES := [
	[[&"shatter"]],
	[[&"blight"], [&"conduct"]],
	[[&"overload"], [&"shatter"]],
	[[&"conduct", &"blight", &"overload"]],
]
const HARD_WAVES := [
	[[&"shatter"], [&"blight"]],
	[[&"conduct", &"blight"], [&"overload"]],
	[[&"overload", &"shatter"], [&"blight", &"conduct"]],
	[[&"conduct", &"overload", &"blight", &"shatter"]],
]
## Round the islet from the north-west, clockwise. Burn stands opposite Shock, so an Overload is the long walk.
const ORDER := [Enums.Status.BURN, Enums.Status.CHILL, Enums.Status.SHOCK, Enums.Status.POISON]
const ISLET := 11.0
const LAMP_AT := 6.3
const KIND := "Gloomtoad"
const ROOT := Color(0.24, 0.2, 0.15)
const WISP := Color(0.8, 1.0, 0.5)

var wave := 0
var _rest := 0.0
var _boughs: Array = []      ## one a crack: {mat, light}
var _tree: Node3D


func _init() -> void:
	id = &"gloamfen"
	limit = Tuning.ORDEAL_RITE_TIME


func table() -> Array:
	return HARD_WAVES if is_hard() else WAVES


static func layers_in(t: Array) -> int:
	var n := 0
	for w in t:
		for h in w:
			n += h.size()
	return n


func ring_radius() -> float:
	return ISLET


func view() -> Dictionary:
	return {"at": arena_at + Vector3(0, 0, -1.0), "wide": 25.0, "pitch": 44.0}


# --- The try -----------------------------------------------------------------------------------------

func _begin() -> void:
	_begin_lights()
	wave = 0
	hold = Tuning.ORDEAL_LIGHT_SECS[1 if is_hard() else 0]
	for i in lanterns.size():
		lanterns[i].refill = Tuning.ORDEAL_LANTERN_REFILL[1 if is_hard() else 0]
		lanterns[i].turn_to(ORDER[i])
		lanterns[i].wake()
	for b in _boughs:
		_bough(b, 0.0)
	_rest = 1.8
	if tries <= 1:
		said.emit("No blow marks the husk. Strike it beside each of the two lanterns it is named for.", 7.0)


func _run(delta: float) -> void:
	_tend_lights(delta)
	if guards.is_empty():
		_rest -= delta
		if _rest <= 0.0:
			_rise()
	for g in guards:
		var off := g.global_position - arena_at
		off.y = 0.0
		if off.length() > ISLET - 0.8 and g._state != Enemy.State.TRAVEL:
			var back := off.normalized() * (ISLET - 0.8)
			g.global_position = Vector3(arena_at.x + back.x, g.global_position.y, arena_at.z + back.z)


func _rise() -> void:
	var husks: Array = table()[wave]
	for i in husks.size():
		var elder := wave == table().size() - 1
		var a := PI + (0.0 if husks.size() == 1 else (-0.75 + 1.5 * i))
		if player.global_position.z < arena_at.z - 2.0:   # never on top of you
			a += PI
		var g := make_husk(husks[i], elder)
		var at := Vector3(sin(a), 0, cos(a)) * (3.0 if elder else 4.5) + Vector3(0, 0.05, 0)
		_add_guard(g, at)
		g.emerge("rise", 1.0 if not elder else 1.8)
		RewardFx.burst(ring, arena_at + at + Vector3(0, 0.3, 0), WISP, 24, 5.0, 0.9)
		Sfx.play("burrow_rumble", arena_at + at, -2.0, 0.8 if elder else 1.1)
		if elder:
			Sfx.play("toad_croak", arena_at + at, 3.0, 0.55)
			get_tree().call_group("camera_rig", "add_trauma", 0.5)
			g.popup_text("The Elder Husk", Color(0.9, 1.0, 0.6), 0.0, 1.2)
			said.emit("The Elder. Each crack moves every light one lantern on.", 5.0)


## A husk: a great toad in a shell of bark. It wades after you, bites, and leaps at you when you run, so it can be led.
func make_husk(layers: Array, elder := false) -> OrdealGuardian:
	var hard := 1 if is_hard() else 0
	var g := OrdealGuardian.make(KIND, level, mode, layers, {"tongue_min": 99.0, "pool_max": 0, "special_cd": [3.8, 5.4],
		"special_range": [3.5, 12.0], "flop_radius": 1.9, "turn": 3.4, "windup": 0.6, "recover": 1.35, "flop_recover": 1.2}, rng.randi())
	g.tint = Color(0.62, 0.5, 0.3)
	g.blow_share = Tuning.ORDEAL_HUSK_BLOW[hard] * (1.2 if elder else 1.0)
	g.pace = 1.35
	if elder:
		g.scale *= 1.35
		g.reel = 1.4
	return g


func _on_cracked(g: OrdealGuardian, what: StringName) -> void:
	super(g, what)
	if cracks <= _boughs.size():
		_bough(_boughs[cracks - 1], 1.0)
	var last := wave == table().size() - 1
	if g.is_done():
		player.heal(player.max_hp * Tuning.ORDEAL_HUSK_HEAL)
		if living().filter(func(x): return x != g).is_empty():
			wave += 1
			_rest = 1.6
			if wave >= table().size():
				finish(true)
				return
	if last or is_hard():
		_turn_lights()


## Every light moves to the next lantern round, and they all burn again.
func _turn_lights() -> void:
	var was := lanterns.map(func(l): return l.status)
	for i in lanterns.size():
		lanterns[i].turn_to(was[(i + lanterns.size() - 1) % lanterns.size()])
		lanterns[i].wake()
		RewardFx.motes_to(ring, lanterns[(i + lanterns.size() - 1) % lanterns.size()].global_position + Vector3(0, 2.4, 0), lanterns[i], lanterns[i].color(), 6)
	Sfx.play("moon_well", arena_at + Vector3(0, 2, 0), -3.0, 1.3)


func _clear(did_win_it: bool) -> void:
	_clear_lights()
	if did_win_it:
		_finale()
	elif is_inside_tree() and is_instance_valid(player):
		Sfx.play("wick_inhale", player.global_position + Vector3(0, 2, 0), -3.0, 0.8)
		for l in lanterns:
			l.sleep()


func hud_state() -> Dictionary:
	var out := super()
	out.pip = "shell"
	out.goals = [cracks, layers_in(table())]
	out.line = _advice()
	if out.line == "":
		var names: Array[String] = []
		for g in living():
			if g.pair().size() == 2:
				names.append("%s and %s" % [Enums.STATUS_NAMES[g.pair()[0]], Enums.STATUS_NAMES[g.pair()[1]]])
		out.line = "Strike the husk beside " + ", or ".join(names) if not names.is_empty() else "Something stirs under the roots"
	if state == State.SHOWN:
		out.line = "The lanterns answer" if _did_win else _why
	return out


# --- The landmark ------------------------------------------------------------------------------------

func win_view() -> Array:
	return [arena_at + Vector3(0, 3.0, -7.0), 24.0]


func solids() -> Array:
	var out := []
	for s in [-1.0, 1.0]:   # the lantern by the track, the root's feet, the tree
		out.append_array([[Vector3(5.6 * s, 0, 1.6), 0.7, 2.5], [Vector3(4.5 * s, 0, 0.0), 1.1, 1.6], [Vector3(5.9 * s, 0, -2.2), 0.9, 4.0]])
	return out


## A gate of two roots grown into each other, four small lanterns hung in it, and a husk's empty shell beside the way in.
func _build_landmark() -> void:
	var bark := EnvMaterials.bark(ROOT)
	for s in [-1.0, 1.0]:
		var was := Vector3(3.3 * s, -0.3, 0)
		for i in 9:
			var k := (i + 1) / 9.0
			var p := Vector3(3.3 * s * (1.0 - k * k) + sin(k * 9.0) * 0.18, -0.3 + sin(k * PI * 0.5) * 6.6, sin(k * 5.0) * 0.35 * s)
			BellKit.rod(self, was, p, lerpf(0.72, 0.3, k), bark)
			was = p
		for r in 3:   # its feet in the mud
			BellKit.rod(self, Vector3(3.3 * s, 0.9, 0), Vector3(3.3 * s + (1.2 + r * 0.5) * s, -0.2, -1.2 + r * 1.3), 0.26, bark)
		var tree := _kit(&"swamp_tree_a" if s < 0.0 else &"swamp_tree_b", Vector3(5.9 * s, -0.1, -2.2), 1.25, 1.3 * s, self)
		if tree != null:
			tree.name = "Tree"
	for i in 4:
		var c: Color = OrdealGuardian.STATUS_COLOR[ORDER[i]]
		var x := -1.8 + 1.2 * i
		var y := 4.7 - absf(i - 1.5) * 0.45
		BellKit.rod(self, Vector3(x, y + 1.6, 0), Vector3(x, y, 0), 0.04, bark)
		var s := SphereMesh.new()
		s.radius = 0.27
		s.height = 0.68
		BellKit.part(self, s, EnvMaterials.flat(c.darkened(0.3), c, 1.1), Vector3(x, y - 0.25, 0))
	for x in [-5.6, 5.6]:   # and two that stand by the track, lit, at the height the camera sees
		BellKit.rod(self, Vector3(x, -0.2, 1.6), Vector3(x * 0.96, 2.5, 1.9), 0.16, bark)
		var c := Color(0.85, 1.0, 0.55)
		var s2 := SphereMesh.new()
		s2.radius = 0.42
		s2.height = 1.0
		BellKit.part(self, s2, EnvMaterials.flat(c.darkened(0.35), c, 1.8), Vector3(x * 0.96, 2.9, 1.9))
		var l := OmniLight3D.new()
		l.light_color = c
		l.light_energy = 1.6
		l.omni_range = 7.0
		l.position = Vector3(x * 0.9, 2.6, 2.6)
		add_child(l)
	door = DungeonDoor.new()
	door.action_text = "face the Ordeal"
	door.title = "Ordeal: The Lantern Rite"
	door.stone_frame = false
	door.width = 4.4
	door.height = 4.0
	door.depth = 1.6
	door.arch_spring = 0.6
	door.title_height = 8.0
	door.glow_color = Color(0.6, 0.95, 0.5)
	door.position = Vector3(0, 0, 0.5)
	add_child(door)
	door.talk_range = 1.8


static func _kit(piece: StringName, at: Vector3, k: float, turn: float, parent: Node3D) -> MeshInstance3D:
	var mesh := FieldKit.mesh(piece, GloamfenField.THEME)
	if mesh == null:
		return null
	return BellKit.part(parent, mesh, null, at, Vector3.ONE * k, Vector3(0, turn, 0))


# --- The islet ---------------------------------------------------------------------------------------

func _build_ring() -> void:
	var bark := EnvMaterials.bark(ROOT)
	var fen := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(240, 240)
	fen.mesh = pm
	fen.material_override = EnvMaterials.water(Color(0.05, 0.05, 0.08), Color(0.14, 0.17, 0.1))
	fen.position.y = -0.55
	ring.add_child(fen)
	BellKit.box(ring, Vector3(240, 0.4, 240), EnvMaterials.flat(Color(0.07, 0.07, 0.06)), Vector3(0, -2.4, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	BellKit.part(ring, OrdealTideBell._disc(ISLET + 1.3, 0.7), EnvMaterials.root_floor(Color(0.13, 0.11, 0.09), Color(0.2, 0.25, 0.12), Color(0.2, 0.16, 0.12), 0.8), Vector3(0, -0.5, 0))
	BellKit.part(ring, OrdealTideBell._disc(ISLET, 0.6), EnvMaterials.root_floor(Color(0.19, 0.16, 0.12), Color(0.24, 0.29, 0.14), Color(0.3, 0.24, 0.17), 0.45), Vector3(0, -0.3, 0))
	_wall(Vector3.ZERO, ISLET)
	for i in 26:   # a rim of roots, low on the south so nothing hides the fight
		var a := TAU * i / 26.0
		var b := TAU * (i + 1.35) / 26.0
		var south := cos(a) > 0.35
		BellKit.rod(ring, Vector3(sin(a) * (ISLET + 0.5), -0.15, cos(a) * (ISLET + 0.5)),
			Vector3(sin(b) * (ISLET + 0.8), 0.1 if south else 0.5 + 0.35 * (i % 3), cos(b) * (ISLET + 0.8)), 0.24 + 0.07 * (i % 3), bark)
	for i in 4:   # north-west, north-east, south-east, south-west
		var a := PI + PI * 0.25 - PI * 0.5 * i
		var l := OrdealLantern.make(ORDER[i], Tuning.ORDEAL_LANTERN_REFILL[0])
		var out := Vector3(sin(a), 0, cos(a))
		l.position = out * LAMP_AT
		l.stalk_from = out * (ISLET + 0.7 - LAMP_AT)
		ring.add_child(l)
		lanterns.append(l)
	_build_tree(bark)
	var dice := RandomNumberGenerator.new()
	dice.seed = 572
	var cap := FieldKit.mesh(&"glowcap", GloamfenField.THEME)
	for i in 30:
		var a := dice.randf() * TAU
		var far := dice.randf_range(15.0, 34.0)
		var at := Vector3(sin(a) * far, -0.6, cos(a) * far)
		if at.z > 9.0:   # the camera's side stays clear
			at.z = -at.z
		if i % 3 != 0:
			_kit([&"swamp_tree_a", &"swamp_tree_b", &"stump"][i % 3], at, dice.randf_range(1.0, 1.7), dice.randf() * TAU, ring)
		else:
			_kit(&"sunk_log", at, dice.randf_range(1.0, 1.5), dice.randf() * TAU, ring)
	if cap != null:
		for i in 22:
			var a := TAU * i / 22.0 + dice.randf_range(-0.1, 0.1)
			if cos(a) < 0.5:
				BellKit.part(ring, cap, null, Vector3(sin(a) * (ISLET + 0.2), -0.02, cos(a) * (ISLET + 0.2)), Vector3.ONE * dice.randf_range(0.9, 1.6), Vector3(0, dice.randf() * TAU, 0))
	_way_out(Vector3(0, 0, ISLET - 0.9), EnvMaterials.flagstone(Color(0.28, 0.29, 0.28), Color(0.2, 0.26, 0.12), 0.5))


## The dead tree: one bough of unlit lanterns for every layer there is to crack.
func _build_tree(bark: Material) -> void:
	_tree = Node3D.new()
	_tree.position = Vector3(0, -0.6, -(ISLET + 7.5))
	ring.add_child(_tree)
	var was := Vector3.ZERO
	for i in 8:   # a trunk that leans and turns
		var k := (i + 1) / 8.0
		var p := Vector3(sin(k * 3.4) * 0.8, k * 11.0, cos(k * 2.0) * 0.4 - 0.4)
		BellKit.rod(_tree, was, p, lerpf(2.1, 0.7, k), bark)
		was = p
	for i in 7:
		var a := TAU * i / 7.0
		BellKit.rod(_tree, Vector3(0, 1.4, 0), Vector3(sin(a) * 4.6, -0.2, cos(a) * 3.8), 0.6, bark)
	var n := layers_in(table())
	for i in n:
		var side := -1.0 if i % 2 else 1.0
		var up := 5.0 + 6.2 * i / maxf(n - 1, 1)
		var wide := 8.6 - 4.6 * i / maxf(n - 1, 1)
		var from := Vector3(sin(up / 11.0 * 3.4) * 0.8, up - 0.8, 0)
		var tip := Vector3(wide * side, up + 1.0, 1.4)
		BellKit.rod(_tree, from, from.lerp(tip, 0.55) + Vector3(0, 0.7, 0), 0.38, bark)
		BellKit.rod(_tree, from.lerp(tip, 0.55) + Vector3(0, 0.7, 0), tip, 0.2, bark)
		var mat := EnvMaterials.flat(Color(0.22, 0.24, 0.16), WISP, 0.0).duplicate() as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = WISP
		for j in 5:
			var k := 0.3 + 0.17 * j
			var at := from.lerp(tip, k) + Vector3(0, 0.55 * sin(k * PI) - 0.7 - 0.5 * (j % 2), 0.3)
			BellKit.rod(_tree, at + Vector3(0, 0.9, 0), at, 0.025, bark)
			var s := SphereMesh.new()
			s.radius = 0.24
			s.height = 0.62
			BellKit.part(_tree, s, mat, at - Vector3(0, 0.2, 0))
		var l := OmniLight3D.new()
		l.light_color = WISP
		l.light_energy = 0.0
		l.omni_range = 9.0
		l.position = from.lerp(tip, 0.7) + Vector3(0, 0, 2.0)
		_tree.add_child(l)
		_boughs.append({"mat": mat, "light": l})
	_boughs.reverse()   # from the crown down, so the last crack lights the widest


func _bough(b: Dictionary, k: float) -> void:
	b.mat.emission_energy_multiplier = 0.05 + 2.8 * k
	b.light.light_energy = 2.2 * k
	if k > 0.0 and is_inside_tree():
		RewardFx.burst(ring, b.light.global_position, WISP, 34, 5.0, 1.4)
		Sfx.play("aurora_chime", b.light.global_position, 0.0, 0.8 + 0.06 * cracks)


## The Elder breaks: every light flies to the tree, and the whole crown burns.
func _finale() -> void:
	if not is_inside_tree() or _tree == null:
		return
	var crown := _tree.global_position + Vector3(0, 8.0, 1.0)
	var mark := Node3D.new()
	ring.add_child(mark)
	mark.global_position = crown
	get_tree().create_timer(3.0, false).timeout.connect(mark.queue_free)
	for l in lanterns:
		RewardFx.motes_to(ring, l.global_position + Vector3(0, 2.5, 0), mark, l.color(), 14)
		RewardFx.column(ring, l.global_position, l.color(), 12.0, 1.5, 1.6)
	var tw := create_tween()
	for i in _boughs.size():
		tw.tween_callback(func():
			_bough(_boughs[i], 1.6)
			RewardFx.burst(ring, crown + Vector3(rng.randf_range(-5, 5), rng.randf_range(-2, 3), 0), Color(1.0, 0.95, 0.6), 40, 7.0, 1.8))
		tw.tween_interval(0.16)
	Sfx.play("moon_well", crown, 3.0, 0.8)
	RewardFx.column(ring, player.global_position, WISP, 11.0, 1.8, 2.6)
	RewardFx.ring(ring, arena_at, WISP, ISLET + 4.0, 1.6)
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
