class_name OrdealStarStair
extends OrdealLights
## Skyreach's Ordeal, the Star Stair (step 572; GDD 09 "The Star Stair"): three isles climbing north to a stopped orrery, and everything the
## three Ordeals before it taught, one after the other.
##   parry   an isle's guardian is sealed: it drinks no light. Parry its blows, some of them held a beat longer, and the seal comes off
##           notch by notch; a blow that lands on you puts one back.
##   combo   open, it takes the lanterns' light for `window` seconds: its combo cracks a layer. Too slow and the seal closes again.
##   cross   the way north rises out of the clouds, plates that crumble, sink and slide, to the next isle.
## The third guardian has two layers and seals itself between them. With it broken the orrery turns.
##   Hard    more parries, a shorter window, another layer on the second and third, plates that hold half as long.

const R := 8.0
const STEP := 34.0                 ## from one isle's middle to the next, north
const LAMP_AT := 4.6
const BED := -6.0
const K := JumpPlatform.Kind
const B := Enums.Status.BURN
const C := Enums.Status.CHILL
const S := Enums.Status.SHOCK
const GOLD := Color(1.0, 0.8, 0.4)
const NIGHT := Color(0.62, 0.86, 1.0)

## An isle: who stands on it, the parries that open it, its layers and its lanterns [west, east, north].
const ISLES := [
	{"kind": "Dawn Lion", "parries": 3, "layers": [&"shatter"], "lamps": [B, C], "name": "The Dawn Guardian"},
	{"kind": "Starstag", "parries": 4, "layers": [&"conduct"], "lamps": [S, C, B], "name": "The Moon Guardian"},
	{"kind": "Zenith Marshal", "parries": 4, "layers": [&"overload", &"shatter"], "lamps": [B, S, C], "name": "The Star Guardian"},
]
const HARD_ISLES := [
	{"kind": "Dawn Lion", "parries": 4, "layers": [&"shatter"], "lamps": [B, C], "name": "The Dawn Guardian"},
	{"kind": "Starstag", "parries": 4, "layers": [&"conduct", &"overload"], "lamps": [S, C, B], "name": "The Moon Guardian"},
	{"kind": "Zenith Marshal", "parries": 5, "layers": [&"overload", &"shatter", &"conduct"], "lamps": [B, S, C], "name": "The Star Guardian"},
]

var isle := 0                      ## the one you are on, or set out from
var crossing := false
var notches := 0                   ## parries still to land on the seal
var window := 0.0                  ## s it stays open yet
var course: JumpCourse
var _heard := 0
var _rest := 0.0
var _new := 0.0
var _lamps: Array = [[], [], []]   ## the lanterns of each isle
var _gates := {}                   ## "0n", "1s", ...: {shape, mesh}
var _marks: Array = []             ## each isle's floor star: its material
var _planets: Array = []           ## {node, mat, r, w}
var _arms: Array = []              ## the orrery's rings
var _orrery: Node3D
var _turn := 0.0
var _star_mat: StandardMaterial3D


func _init() -> void:
	id = &"skyreach"
	limit = Tuning.ORDEAL_STAIR_TIME


func table() -> Array:
	return HARD_ISLES if is_hard() else ISLES


func layers_all() -> int:
	return table().reduce(func(n, r): return n + r.layers.size(), 0)


func ring_radius() -> float:
	return R


func centre(i: int) -> Vector3:
	return arena_at + Vector3(0, 0, -STEP * i)


func arrival() -> Vector3:
	return arena_at + Vector3(0, 0.1, 5.0)


func view() -> Dictionary:
	if crossing:
		return {"at": centre(isle) + Vector3(0, 0, -STEP * 0.5), "wide": 25.0, "pitch": 48.0}
	return {"at": centre(isle) + Vector3(0, 0, -0.6), "wide": 19.0, "pitch": 43.0}


func _inside() -> bool:
	var d := player.global_position - arena_at
	return absf(d.y) < 30.0 and absf(d.x) < R + 22.0 and d.z < R + 6.0 and d.z > -STEP * 2.0 - R - 8.0


func map_rects() -> Array:
	var out := []
	for i in ISLES.size():
		var c := centre(i)
		out.append({"rect": Rect2(c.x - R, c.z - R, R * 2.0, R * 2.0), "kind": "room", "seen": true})
	return out


# --- The crossings -------------------------------------------------------------------------------------

## The way from isle `n` to the next, round isle `n`'s middle. A plate stands at either isle's lip.
static func make_crossing(n: int, hard := false) -> JumpCourse:
	var c := JumpCourse.new()
	c.pool = Rect2(-60, -90, 120, 150)
	c.pool_y = BED
	c.fall_kind = "pit"
	var from := c.add(_plate(K.STATIC, Vector3(0, 0, -R - 1.0), 3.0, hard))
	var to_at := Vector3(0, 0, -STEP + R + 1.0)
	var row := [from]
	if n == 0:   # east and up over two that crumble, west to a rest, and a slider down to the next isle
		row.append(c.add(_plate(K.CRUMBLE, Vector3(4.5, 0.4, -10.4), 2.4, hard)))
		row.append(c.add(_plate(K.CRUMBLE, Vector3(5.6, 1.1, -15.4), 2.4, hard)))
		row.append(c.add(_plate(K.STATIC, Vector3(0.6, 1.7, -17.0), 2.6, hard)))
		row.append(c.add(_slider(Vector3(-4.4, 1.2, -17.4), Vector3(-4.4, 1.2, -22.6))))
	else:        # west and up, three in a row that won't wait, a rest at the top, and a long hop down
		row.append(c.add(_plate(K.CRUMBLE, Vector3(-4.4, 0.6, -10.8), 2.4, hard)))
		row.append(c.add(_plate(K.SINKING, Vector3(-5.4, 1.2, -16.0), 2.6, hard)))
		row.append(c.add(_plate(K.CRUMBLE, Vector3(-0.6, 1.8, -18.4), 2.4, hard)))
		row.append(c.add(_plate(K.STATIC, Vector3(4.4, 2.4, -17.6), 2.6, hard)))
		row.append(c.add(_plate(K.CRUMBLE, Vector3(5.2, 1.4, -23.2), 2.4, hard)))
	row.append(c.add(_plate(K.STATIC, to_at, 3.0, hard)))
	for i in row.size() - 1:
		c.link(row[i], row[i + 1])
	return c


static func _plate(kind: JumpPlatform.Kind, at: Vector3, wide: float, hard: bool) -> JumpPlatform:
	var p := JumpPlatform.make(kind, at, Vector2(wide, wide), 0.4)
	if hard:
		p.crumble_delay = 0.55
	p.dress = _dress_plate
	return p


static func _slider(a: Vector3, b: Vector3) -> JumpPlatform:
	var p := JumpPlatform.make_log(a, b, Vector2(2.6, 2.6))
	p.dress = _dress_plate
	return p


## A slab of the old sky-folk's stone with a seam of gold; one that crumbles is split across, one that sinks or slides wears a blue star.
static func _dress_plate(p: JumpPlatform) -> void:
	var w := p.size.x
	var stone := SkyKit.material("stone")
	var shade := SkyKit.material("stone_shade")
	var root := p._mesh_root
	if p.kind == K.CRUMBLE:
		for s in [-1.0, 1.0]:
			BellKit.box(root, Vector3(w * 0.48, 0.34, w * 0.94), shade, Vector3(w * 0.255 * s, -0.18, 0.08 * s), Vector3(0, 0.05 * s, 0.03 * s))
		BellKit.box(root, Vector3(0.07, 0.3, w), SkyKit.material("vein"), Vector3(0, -0.19, 0), Vector3(0, 0.08, 0))
		p._cracks = BellKit.box(root, Vector3(w * 0.8, 0.03, 0.1), EnvMaterials.flat(Color(0.16, 0.13, 0.1)), Vector3(0, 0.005, 0), Vector3(0, 0.7, 0))
		BellKit.box(p._cracks, Vector3(0.1, 0.03, w * 0.7), EnvMaterials.flat(Color(0.16, 0.13, 0.1)), Vector3.ZERO)
	else:
		BellKit.box(root, Vector3(w, 0.4, w), stone, Vector3(0, -0.21, 0))
		var rim := SkyKit.material("vein" if p.kind == K.STATIC else "glyph")
		for s in [-1.0, 1.0]:
			BellKit.box(root, Vector3(w, 0.05, 0.09), rim, Vector3(0, 0.01, (w * 0.5 - 0.12) * s))
			BellKit.box(root, Vector3(0.09, 0.05, w), rim, Vector3((w * 0.5 - 0.12) * s, 0.01, 0))
		if p.kind != K.STATIC:
			BellKit.box(root, Vector3(0.7, 0.04, 0.7), rim, Vector3(0, 0.01, 0), Vector3(0, PI * 0.25, 0))
	var spire := SkyKit.mesh(&"isle_spire")
	if spire != null:
		BellKit.part(root, spire, null, Vector3(0, -0.4, 0), Vector3.ONE * w * 0.36)


# --- The try -------------------------------------------------------------------------------------------

func _begin() -> void:
	_begin_lights()
	_drop_course(true)
	crossing = false
	isle = 0
	for i in ISLES.size():
		_light_isle(i, 0.0)
		for l in _lamps[i]:
			l.sleep()
	for k in _gates:
		_gate(k, not k.ends_with("s"))
	_arrive(0)
	if tries <= 1:
		said.emit("The guardian is sealed. Parry its blows to open it, then give it both lights of its name.", 7.0)


func _arrive(i: int) -> void:
	isle = i
	crossing = false
	_rest = 1.5 if i == 0 else 0.8
	lanterns.assign(_lamps[i])
	for j in lanterns.size():
		lanterns[j].refill = Tuning.ORDEAL_STAIR_REFILL
		lanterns[j].turn_to(table()[i].lamps[j])
		lanterns[j].wake()
	if i > 0:
		_gate("%ds" % i, true)
		_drop_course()
		Sfx.play("moon_well", centre(i) + Vector3(0, 2, 0), -3.0, 1.1)
	looked.emit(view())


func _run(delta: float) -> void:
	_turn_orrery(delta, 0.05 + 0.12 * isle)
	if crossing:
		_new += delta
		for i in course.platforms.size():
			if not course.platforms[i].raised and _new > 0.12 * i:
				course.platforms[i].rise()
		var off := player.global_position - centre(isle + 1)
		if player.is_on_floor() and absf(off.y) < 0.6 and Vector2(off.x, off.z).length() < R - 0.6:
			_arrive(isle + 1)
		return
	_tend_lights(delta)
	if guards.is_empty():
		_rest -= delta
		if _rest <= 0.0:
			_rise()
		return
	_heard_parries()
	var g := guards[0]
	var off := g.global_position - centre(isle)
	off.y = 0.0
	if off.length() > R - 0.8 and g._state != Enemy.State.TRAVEL:
		var back := off.normalized() * (R - 0.8)
		g.global_position = Vector3(centre(isle).x + back.x, g.global_position.y, centre(isle).z + back.z)
	if not g.sealed and not g.is_done():
		window -= delta
		if window <= 0.0 and g._quiet <= 0.0:
			g.popup_text("The seal closes", Color(0.8, 0.86, 1.0), 0.0, 0.5)
			_seal(g)


func _rise() -> void:
	var row: Dictionary = table()[isle]
	var g := make_guardian(row)
	var at := Vector3(0, 0.05, -STEP * isle - 3.4)
	_add_guard(g, at)
	_seal(g)
	g.emerge("rise", 1.2)
	RewardFx.column(ring, arena_at + at, GOLD, 9.0, 1.2, 1.3)
	Sfx.play("aurora_chime", arena_at + at, 0.0, 0.7)
	g.popup_text(row.name, Color(1.0, 0.93, 0.7), 0.0, 1.0)


## A guardian that only strikes, one blow at a time and never quite evenly: `delay` holds some of them a beat longer.
func make_guardian(row: Dictionary) -> OrdealGuardian:
	var hard := 1 if is_hard() else 0
	var g := OrdealGuardian.make(row.kind, level, mode, row.layers, {"special_range": [98.0, 99.0], "special_cd": [90.0, 99.0], "glare_range": null,
		"string": null, "ring": 3.4, "reach": 2.3, "windup": 0.62, "recover": 0.75, "turn": 5.0, "delay_chance": [0.35, 0.5][hard], "delay": 0.42,
		"banner_aspect": null, "banner_cd": 999.0}, rng.randi())
	g.tint = Color(0.75, 0.68, 0.42)
	g.blow_share = Tuning.ORDEAL_STAIR_BLOW[hard]
	g.parry_reel = 0.55
	g.reel = 1.4
	g.pace = 1.25
	return g


func _seal(g: OrdealGuardian) -> void:
	notches = int(table()[isle].parries)
	_heard = player.parries
	g.notches = notches
	g.set_sealed(true)
	_held.clear()


func _heard_parries() -> void:
	var n := player.parries - _heard
	_heard = player.parries
	if n <= 0 or guards.is_empty() or not guards[0].sealed:
		return
	var g := guards[0]
	counts.parried += n
	notches = maxi(notches - n, 0)
	g.notches = notches
	RewardFx.burst(ring, g.global_position + Vector3(0, 1.4, 0), GOLD, 26, 6.0, 0.7)
	Sfx.play("bell_crack", g.global_position, -6.0, 1.5 - 0.12 * notches)
	if notches > 0:
		g.set_sealed(true)
		return
	window = Tuning.ORDEAL_STAIR_OPEN[1 if is_hard() else 0]
	hold = window
	g.set_sealed(false)
	for l in lanterns:
		l.wake()
	g.popup_text("Open!", Color(1.0, 0.9, 0.5), 0.0, 0.5)
	RewardFx.ring(ring, g.global_position + Vector3(0, 0.1, 0), GOLD, 6.0, 0.7)
	Sfx.play("core_open", g.global_position, -3.0, 1.3)
	get_tree().call_group("camera_rig", "add_trauma", 0.3)


## A blow that lands puts a notch back on the seal.
func _on_hurt(who: Combatant, result: Dictionary) -> void:
	super(who, result)
	if state != State.RUN or living().is_empty() or not guards[0].sealed or result.get("dot", false) or result.get("guarded", false) \
			or result.get("hazard", false) or result.get("heal", false) or int(result.get("damage", 0)) <= 0:
		return
	var full := int(table()[isle].parries)
	if notches < full:
		notches += 1
		guards[0].notches = notches
		guards[0].set_sealed(true)


func _on_cracked(g: OrdealGuardian, what: StringName) -> void:
	super(g, what)
	if not g.is_done():
		_seal(g)
		return
	_light_isle(isle, 1.0)
	player.heal(player.max_hp * Tuning.ORDEAL_STAIR_HEAL)
	for l in lanterns:
		l.sleep()
	if isle >= table().size() - 1:
		finish(true)
		return
	_open_way()


## The way north rises.
func _open_way() -> void:
	crossing = true
	_new = 0.0
	_gate("%dn" % isle, false)
	course = make_crossing(isle, is_hard())
	course.position = Vector3(0, 0, -STEP * isle)
	for p in course.platforms:
		p.raised = false
	ring.add_child(course)
	course._who = [player]
	Sfx.play("burrow_rumble", centre(isle) + Vector3(0, 0, -R), -4.0, 1.3)
	player.popup_text("The way rises", NIGHT)
	looked.emit(view())


func _drop_course(now := false) -> void:
	if course == null or not is_instance_valid(course):
		return
	var was := course
	course = null
	was.set_physics_process(false)
	was.remove_from_group("jump_courses")
	if now or not was.is_inside_tree():
		was.queue_free()
		return
	for i in was.platforms.size():
		was.platforms[i].set_physics_process(false)
		was.platforms[i]._set_solid(false)
		was.platforms[i].sink(0.1 + 0.05 * i)
	var tw := was.create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(was.queue_free)


func _clear(did_win_it: bool) -> void:
	_clear_lights()
	if did_win_it:
		_finale()
	elif is_inside_tree() and is_instance_valid(player):
		Sfx.play("wick_inhale", player.global_position + Vector3(0, 2, 0), -3.0, 0.8)


func release() -> void:
	super()
	_drop_course(true)


func hud_state() -> Dictionary:
	var out := super()
	out.pip = "star"
	out.goals = [cracks, layers_all()]
	var up := living()
	if state == State.SHOWN:
		out.line = "The orrery turns" if _did_win else _why
	elif crossing:
		out.line = "Cross to the next isle"
	elif up.is_empty():
		out.line = "Something wakes on the isle"
	elif up[0].sealed:
		out.count = "PARRY"
		out.chain = [int(table()[isle].parries) - notches, int(table()[isle].parries)]
		out.line = "Sealed: parry its blows to open it"
	else:
		var g: OrdealGuardian = up[0]
		out.line = _advice()
		if out.line == "" and g.pair().size() == 2:
			out.line = "Open for %d: strike it beside %s and %s" % [ceili(window), Enums.STATUS_NAMES[g.pair()[0]], Enums.STATUS_NAMES[g.pair()[1]]]
		out.hold = clampf(window / hold, 0.0, 1.0)
	return out


# --- The landmark --------------------------------------------------------------------------------------

func win_view() -> Array:
	return [centre(2) + Vector3(0, 5.0, -10.0), 26.0]


func solids() -> Array:
	return [[Vector3(-5.4, 0, 1.4), 0.8, 1.2], [Vector3(5.4, 0, 1.4), 0.8, 1.2]]


## An arch of white stone round a stopped star clock: three rings, three guardians' stars, none of them lit but the lowest.
func _build_landmark() -> void:
	var stone := SkyKit.material("stone")
	var shade := SkyKit.material("stone_shade")
	var gold := SkyKit.material("vein")
	for s in [-1.0, 1.0]:
		BellKit.box(self, Vector3(1.5, 0.7, 1.9), shade, Vector3(3.1 * s, 0.3, 0))
		for i in 6:
			BellKit.box(self, Vector3(1.15 - 0.05 * i, 0.82, 1.35 - 0.06 * i), stone if i % 2 == 0 else shade, Vector3((3.1 - 0.04 * i * i) * s, 1.0 + 0.82 * i, 0),
				Vector3(0, 0, 0.03 * i * s))
		BellKit.box(self, Vector3(0.08, 4.6, 0.1), gold, Vector3(3.0 * s, 3.1, 0.72))
		# a low plinth by the track with a star on it, lit: what the camera sees first
		BellKit.box(self, Vector3(1.3, 0.8, 1.3), stone, Vector3(5.4 * s, 0.4, 1.4), Vector3(0, 0.3 * s, 0))
		_star(self, Vector3(5.4 * s, 1.55, 1.4), 0.55, EnvMaterials.flat(GOLD.darkened(0.2), GOLD, 1.8))
		var l := OmniLight3D.new()
		l.light_color = GOLD
		l.light_energy = 1.5
		l.omni_range = 7.0
		l.position = Vector3(5.0 * s, 2.0, 2.4)
		add_child(l)
	var clock := Node3D.new()
	clock.position = Vector3(0, 6.5, 0)
	add_child(clock)
	for i in 3:
		var ring_n := Node3D.new()
		ring_n.rotation = Vector3(PI * 0.5 + 0.35 * (i - 1), 0.5 * (i - 1), 0)
		clock.add_child(ring_n)
		BellKit.ring(ring_n, 1.5 + 0.65 * i, 0.09, gold if i == 0 else stone, Vector3.ZERO)
	_star(clock, Vector3.ZERO, 0.6, EnvMaterials.flat(NIGHT.darkened(0.3), NIGHT, 1.6))
	door = DungeonDoor.new()
	door.action_text = "face the Ordeal"
	door.title = "Ordeal: The Star Stair"
	door.stone_frame = false
	door.width = 4.4
	door.height = 4.4
	door.depth = 1.4
	door.arch_spring = 0.5
	door.title_height = 9.6
	door.glow_color = Color(0.6, 0.75, 1.0)
	door.position = Vector3(0, 0, 0.4)
	add_child(door)
	door.talk_range = 1.8


## A star of three crossed blades of light.
static func _star(parent: Node3D, at: Vector3, r: float, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	var m := SphereMesh.new()
	m.radius = r * 0.5
	m.height = r
	m.radial_segments = 8
	m.rings = 4
	BellKit.part(n, m, mat, Vector3.ZERO)
	for i in 3:
		var p := PrismMesh.new()
		p.size = Vector3(r * 0.5, r * 1.3, r * 0.5)
		for s in [0.0, PI]:
			var holder := Node3D.new()
			n.add_child(holder)
			holder.rotation = [Vector3(s, 0, 0), Vector3(PI * 0.5 + s, 0, 0), Vector3(0, 0, PI * 0.5 + s)][i]
			BellKit.part(holder, p, mat, Vector3(0, r * 0.95, 0))
	return n


# --- The isles -----------------------------------------------------------------------------------------

func _build_ring() -> void:
	var stone := SkyKit.material("stone")
	var shade := SkyKit.material("stone_shade")
	var gold := SkyKit.material("vein")
	var deep := MeshInstance3D.new()   # the night below, as in the field
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 420)
	deep.mesh = pm
	deep.material_override = SkyKit.material("void")
	deep.position = Vector3(0, SkyreachField.VOID_DEPTH, -STEP)
	deep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.add_child(deep)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5723
	var rock := SkyKit.mesh(&"isle_rock")
	var trees := [SkyKit.mesh(&"star_tree_a"), SkyKit.mesh(&"star_tree_b"), SkyKit.mesh(&"star_sapling")]
	for i in ISLES.size():
		var at := Vector3(0, 0, -STEP * i)
		var gaps := []
		if i > 0:
			gaps.append(0.0)
		if i < ISLES.size() - 1:
			gaps.append(PI)
		_wall(at, R, gaps)
		BellKit.part(ring, OrdealTideBell._disc(R + 0.5, 0.8), SkyKit.material("turf"), at + Vector3(0, -0.45, 0))
		BellKit.part(ring, OrdealTideBell._disc(R - 0.5, 0.8), EnvMaterials.flagstone(Color(0.62, 0.63, 0.66), Color(0.42, 0.52, 0.36), 0.3), at + Vector3(0, -0.4, 0))
		BellKit.ring(ring, R - 0.5, 0.08, gold, at + Vector3(0, 0.02, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mark := EnvMaterials.flat(Color(0.5, 0.46, 0.34), GOLD, 0.0).duplicate() as StandardMaterial3D   # the star in its floor
		mark.emission_enabled = true
		mark.emission = GOLD
		for j in 8:
			var a := TAU * j / 8.0
			var long := 2.6 if j % 2 == 0 else 1.5
			BellKit.box(ring, Vector3(0.2, 0.03, long), mark, at + Vector3(sin(a), 0, cos(a)) * long * 0.5 + Vector3(0, 0.015, 0), Vector3(0, a, 0))
		_marks.append(mark)
		if rock != null:
			for j in 11:
				var a := TAU * j / 11.0
				BellKit.part(ring, rock, null, at + Vector3(sin(a), 0, cos(a)) * (R - 0.8) + Vector3(0, -0.6, 0), Vector3.ONE * dice.randf_range(1.0, 1.3), Vector3(0, dice.randf() * TAU, 0))
		for j in 5:   # trees on the rim, never on the camera's side or across the way
			var a: float = [1.75, 2.3, -1.75, -2.3, -2.02][j]
			if trees[j % 3] != null:
				BellKit.part(ring, trees[j % 3], null, at + Vector3(sin(a), 0, cos(a)) * (R + 0.4), Vector3.ONE * dice.randf_range(0.75, 1.0), Vector3(0, dice.randf() * TAU, 0))
		var spots := [Vector3(-LAMP_AT, 0, 0.6), Vector3(LAMP_AT, 0, 0.6), Vector3(0, 0, -LAMP_AT)]
		for j in ISLES[i].lamps.size():
			var l := OrdealLantern.make(ISLES[i].lamps[j], Tuning.ORDEAL_STAIR_REFILL)
			l.position = at + spots[j]
			l.hang = 2.9
			l.cage = gold
			ring.add_child(l)
			_lamps[i].append(l)
	for k in ["0n", "1s", "1n", "2s"]:
		_make_gate(k)
	var cloud := SkyKit.mesh(&"cloud_bank")
	if cloud != null:
		for i in 26:
			var side := -1.0 if i % 2 else 1.0
			BellKit.part(ring, cloud, null, Vector3(dice.randf_range(4.0, 40.0) * side, dice.randf_range(-17.0, -10.0), dice.randf_range(-STEP * 2.0 - 40.0, 16.0)),
				Vector3.ONE * dice.randf_range(1.0, 1.9), Vector3(0, dice.randf() * TAU, 0))
	var aurora := SkyKit.mesh(&"aurora_curtain")
	if aurora != null:
		for i in 4:
			BellKit.part(ring, aurora, null, Vector3(-30.0 + 20.0 * i, -14.0, -STEP * 2.0 - 26.0 - 5.0 * (i % 2)), Vector3.ONE * 1.7, Vector3(0, 0.3 * i, 0))
	_build_orrery(stone, shade, gold)
	_way_out(Vector3(0, 0, R - 0.9), stone, NIGHT)


## The orrery that has stopped: it hangs over the void behind the last isle, a sun and three rings, a planet for each guardian.
func _build_orrery(stone: Material, shade: Material, gold: Material) -> void:
	_orrery = Node3D.new()
	_orrery.position = Vector3(0, 5.0, -STEP * 2.0 - R - 9.0)
	_orrery.rotation.x = 0.5
	ring.add_child(_orrery)
	_star_mat = EnvMaterials.flat(Color(0.6, 0.52, 0.34), GOLD, 0.0).duplicate()
	_star_mat.emission_enabled = true
	_star_mat.emission = GOLD
	_star(_orrery, Vector3.ZERO, 2.0, _star_mat)
	for i in 3:
		var arm := Node3D.new()
		arm.rotation = Vector3(0.16 * (i - 1), 0, 0.12 * (1 - i))
		_orrery.add_child(arm)
		var spin := Node3D.new()
		arm.add_child(spin)
		var r := 3.6 + 2.3 * i
		BellKit.ring(spin, r, 0.14, gold if i == 1 else stone, Vector3.ZERO)
		for j in 10:
			var a := TAU * j / 10.0
			BellKit.box(spin, Vector3(0.24, 0.2, 0.5), shade, Vector3(sin(a) * r, 0, cos(a) * r), Vector3(0, a, 0))
		var mat := EnvMaterials.flat(Color(0.4, 0.42, 0.46), [GOLD, NIGHT, Color(0.85, 0.7, 1.0)][i], 0.0).duplicate() as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = [GOLD, NIGHT, Color(0.85, 0.7, 1.0)][i]
		var s := SphereMesh.new()
		s.radius = 0.75 + 0.1 * i
		s.height = s.radius * 2.0
		var a0: float = [0.9, -0.7, 0.2][i]
		BellKit.part(spin, s, mat, Vector3(sin(a0) * r, 0, cos(a0) * r))
		_planets.append(mat)
		_arms.append(spin)


func _make_gate(key: String) -> void:
	var i := int(key[0])
	var side := -1.0 if key.ends_with("n") else 1.0
	var body := StaticBody3D.new()
	body.set_meta(Projectile.SHOTS_PASS, true)
	body.position = Vector3(0, 0, -STEP * i + (R + 0.4) * side)
	ring.add_child(body)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(7.0, 12.0, 0.8)
	cs.shape = bs
	cs.position.y = 5.0
	body.add_child(cs)
	var bar := BellKit.box(body, Vector3(5.2, 0.12, 0.16), SkyKit.material("glyph"), Vector3(0, 0.35, 0))
	_gates[key] = {"shape": cs, "bar": bar}


func _gate(key: String, shut: bool) -> void:
	if _gates.has(key):
		_gates[key].shape.set_deferred("disabled", not shut)
		_gates[key].bar.visible = shut


func _light_isle(i: int, k: float) -> void:
	_marks[i].emission_energy_multiplier = 0.05 + 2.2 * k
	_planets[i].emission_energy_multiplier = 0.05 + 1.1 * k
	if i == 0 and k <= 0.0:
		_star_mat.emission_energy_multiplier = 0.1
	if k > 0.0 and is_inside_tree():
		RewardFx.column(ring, centre(i), GOLD, 14.0, 1.6, 1.8)
		RewardFx.ring(ring, centre(i) + Vector3(0, 0.1, 0), GOLD, R, 0.9)
		RewardFx.burst(ring, _orrery.global_position, GOLD, 40, 8.0, 1.5)
		Sfx.play("moon_well", centre(i) + Vector3(0, 2, 0), 0.0, 0.8 + 0.15 * i)


func _turn_orrery(delta: float, rate: float) -> void:
	_turn += delta * rate
	for i in _arms.size():
		_arms[i].rotation.y = _turn * [1.6, -1.0, 0.7][i]


## The last seal breaks and the orrery turns: the isles light one after another behind you, then the sun itself.
func _finale() -> void:
	if not is_inside_tree():
		return
	var tw := create_tween()
	for i in ISLES.size():
		tw.tween_callback(func():
			_light_isle(i, 1.5)
			RewardFx.burst(ring, _orrery.global_position + Vector3(0, 1, 0), [GOLD, NIGHT, Color(0.85, 0.7, 1.0)][i], 60, 11.0, 1.8))
		tw.tween_interval(0.3)
	tw.tween_callback(func():
		_star_mat.emission_energy_multiplier = 1.8
		RewardFx.column(ring, _orrery.global_position + Vector3(0, -10, 0), GOLD, 34.0, 2.4, 2.6)
		RewardFx.column(ring, player.global_position, NIGHT, 11.0, 1.5, 2.2)
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("aurora_chime", _orrery.global_position, 4.0, 0.7))
	var spin := create_tween()
	spin.tween_method(func(k: float): _turn_orrery(get_process_delta_time(), k), 0.3, 3.2, Tuning.ORDEAL_WIN_SHOW)
	Sfx.play("moon_well", centre(2) + Vector3(0, 3, 0), 3.0, 0.7)
