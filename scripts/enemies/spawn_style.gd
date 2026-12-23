class_name SpawnStyle
extends Node3D
## Emergence (GDD 17 D): enemies arriving out of the world in a way that fits them and the place.
## Every style has a tell of at least 0.6 s with a sound of its own, comes out at a free spot
## within 1 m (never inside a player), and leaves a punish window: the enemy can be hit for a
## moment before it can act (Enemy.emerge).
##   drop     a purple circle (dust from above), then it lands (the old drop-in)
##   burrow   the ground ripples toward the spot and a cracked red circle fills (0.8 s); it bursts
##            up and bumps anyone still on it aside (small damage: it warned you)
##   rise     spines break the surface inside a red circle (1.0 s); it climbs out slowly
##   hatch    a cluster of pods that pulse faster as you come near; released (by its room), they
##            shake and crack, and a small swarm spills out
##   unfold   a prop (a chest) that breathes, with a faint sound now and then; come close and it
##            twitches (the tell), then unfolds into the enemy, which drops what the chest held.
##            disguise "urn" (step 40, the Tidepot): one of the urns around it (Urn), which
##            gurgles and drips brine from its lip; strike it first and it comes out reeling
##            (STRUCK_PUNISH: a sharp eye is paid)
##            disguise "rack" (step 221, the Bulwark): one of a row of switched-off robots in a charging
##            rack (rack_look). This one's optic glows a faint amber and flickers: read it. Come close
##            and it boots (the tell: shaking, the optic brightening), then steps out of the rack.
##   swarm    a vent rattles and glows, then lets its enemies out one every 0.3 s
## The node stands in for the enemies still to come: it is in the "emerging" group, and
## AmbushRoom.alive() counts what it still owes to its room (`room`), so a wave isn't over while
## something is still climbing out.

signal emerged(enemy: Enemy)

const STYLES := ["drop", "burrow", "rise", "hatch", "unfold", "swarm"]
## Seconds from the first sign to the enemy coming out (at least 0.6 s each, GDD 17 D).
const TELL := {"drop": 0.8, "burrow": 1.2, "rise": 1.0, "hatch": 0.9, "unfold": 1.0, "swarm": 0.9}
## The burrow's ripple runs this long before its red circle starts to fill (for 0.8 s).
const RIPPLE := 0.4
## How long it can be hit before it can act. A drop-in lands ready (as before).
const PUNISH := {"drop": 0.0, "burrow": 0.55, "rise": 0.8, "hatch": 0.5, "unfold": 0.7, "swarm": 0.5}
const SOUND := {"burrow": "burrow_rumble", "rise": "rise_crack", "hatch": "hatch_crack",
	"unfold": "mimic_breath", "swarm": "vent_rattle"}
const RADIUS := {"drop": 0.9, "burrow": 1.0, "rise": 1.0, "hatch": 1.1, "unfold": 0.9, "swarm": 0.8}
## A swarm vent lets one out this often.
const STREAM_GAP := 0.3
## It comes out within this of its spot, as far from players as it can.
const FREE := 1.0
const PLAYER_CLEAR := 0.9
const FAR_FREE := 3   # times FREE, when nothing nearer is open ground
const BODY := 0.4     # the open space a body needs round it
## A burrow bursting under you: a share of max HP and a shove aside.
const BUMP_SHARE := 0.04
const BUMP_SPEED := 7.0
## A mimic wakes when a player comes this close (about where you'd open a chest).
const WAKE := 2.4
## A mimic breathes audibly (faintly) to players this close, every BREATH_EVERY seconds.
const BREATH_NEAR := 10.0
const BREATH_EVERY := 3.5
## An urn mimic struck while it waits comes out with this long a punish window.
const STRUCK_PUNISH := 1.5
## A drop of brine runs down its side this often (s).
const DRIP_EVERY := 1.4
## Pods start pulsing faster from this close.
const NEST_NEAR := 9.0
const EARTH := Color(0.36, 0.29, 0.2)
const BONE := Color(0.74, 0.7, 0.6)
const POD := Color(0.5, 0.56, 0.32)
const EMBER := Color(1.0, 0.45, 0.2)

enum Phase { WAIT, TELL, OUT, DONE }

var style := "drop"
## make.call(at: Vector3) -> Enemy: builds the enemy, adds it to the tree and places it at `at`.
var make: Callable
var count := 1
## The room group the enemies fill (AmbushRoom.group_name()), or &"".
var room: StringName = &""
## Unfold: called with the spot where the mimic died, to drop what the chest held.
var loot: Callable
## Added to the tell (so a wave doesn't all arrive on the same beat).
var extra_tell := 0.0
## Whoever called them (a commander's horn): if it dies before they come out, nothing comes.
var by: WeakRef
## Unfold: what it looks like while it waits, "chest" or "urn".
var disguise := "chest"
var _drip: MeshInstance3D
var _struck := false
var _phase := Phase.TELL
var _t := 0.0
var _left := 0
var _gap := 0.0
## A swarm's own pace (0 = the default STREAM_GAP) and the random +/- on each gap (the siege's column).
var stream_gap := 0.0
var stream_jitter := 0.0
var stream_rng: RandomNumberGenerator
var _sounded := false
var _breath := 0.0
var _breath_sound := 1.0
var _disc: MeshInstance3D
var _fill: MeshInstance3D
var _bits: Array[Node3D] = []
var _prop: Node3D
var _lid: Node3D
var _glow: StandardMaterial3D
var _ripple_dir := Vector3.FORWARD


## Starts an emergence at `at` now (its tell, then the enemy).
static func start(parent: Node, p_style: String, at: Vector3, p_make: Callable, p_count: int = 1,
		p_room: StringName = &"") -> SpawnStyle:
	var s := _new(p_style, p_make, p_count, p_room)
	s._phase = Phase.TELL
	s._left = p_count
	parent.add_child(s)
	WorldPos.place(s, Vector3(at.x, ground_y(parent, at), at.z))
	return s


## Something that waits where it stands: a pod cluster (hatch: until release()) or a mimic
## (unfold: until a player comes close).
static func lurk(parent: Node, p_style: String, at: Vector3, p_make: Callable = Callable(),
		p_count: int = 1, p_room: StringName = &"", p_disguise: String = "chest") -> SpawnStyle:
	var s := _new(p_style, p_make, p_count, p_room)
	s.disguise = p_disguise
	s._phase = Phase.WAIT
	parent.add_child(s)
	WorldPos.place(s, Vector3(at.x, ground_y(parent, at), at.z))
	return s


static func _new(p_style: String, p_make: Callable, p_count: int, p_room: StringName) -> SpawnStyle:
	var s := SpawnStyle.new()
	s.style = p_style if STYLES.has(p_style) else "drop"
	s.make = p_make
	s.count = maxi(p_count, 1)
	s.room = p_room
	return s


## The ground under a point: the field's heightfield if there is one above `node`, else 0.
static func ground_y(node: Node, at: Vector3) -> float:
	var n := node
	while n:
		if n.has_method("height_at"):
			return maxf(n.height_at(at.x, at.z), 0.0)
		n = n.get_parent()
	return 0.0


## A swarm vent's hole in the floor (a prop that stays; the swarm's tell lights it up).
static func vent_prop(parent: Node, at: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	WorldPos.place(root, Vector3(at.x, ground_y(parent, at), at.z))
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5
	tm.outer_radius = 0.8
	ring.mesh = tm
	ring.scale = Vector3(1, 0.45, 1)
	ring.position.y = 0.05
	ring.material_override = _lit(Color(0.3, 0.29, 0.28))
	root.add_child(ring)
	var hole := _disc_mesh(0.55, Color(0.03, 0.03, 0.03), 0.03, false)
	root.add_child(hole)
	return root


## Releases a waiting pod cluster: it shakes, cracks, and `p_count` spill out.
func release(p_make: Callable = make, p_count: int = count, p_room: StringName = room) -> void:
	if _phase != Phase.WAIT:
		return
	make = p_make
	count = maxi(p_count, 1)
	room = p_room
	_left = count
	_t = 0.0
	_phase = Phase.TELL


## How many enemies it still owes (0 while it only waits, and once it is done).
func owed() -> int:
	if is_queued_for_deletion() or _phase == Phase.WAIT or _phase == Phase.DONE:
		return 0
	return _left


func is_waiting() -> bool:
	return _phase == Phase.WAIT


func tell_time() -> float:
	return TELL[style] + extra_tell


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every rendered frame in _process: interpolating would smear it
	add_to_group("emerging")
	var r: float = RADIUS[style]
	match style:
		"drop":
			_circle(r, AttackTelegraph.SPAWN)
		"burrow":
			_circle(r, AttackTelegraph.DANGER)
			for i in 5:   # cracks radiating out of the middle
				var c := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.05, 0.02, r * randf_range(0.5, 0.95))
				c.mesh = bm
				c.material_override = _flat(Color(0.12, 0.05, 0.03))
				var pivot := Node3D.new()
				pivot.rotation.y = TAU * i / 5.0 + randf_range(-0.3, 0.3)
				c.position = Vector3(0, 0.07, -bm.size.z * 0.5)
				pivot.add_child(c)
				pivot.scale = Vector3(1, 1, 0.01)
				add_child(pivot)
				_bits.append(pivot)
			var a := randf() * TAU
			_ripple_dir = Vector3(cos(a), 0, sin(a))
			for i in 3:   # the ripple: mounds of earth running toward the spot
				var m := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.28 - i * 0.05
				sm.height = 0.22 - i * 0.04
				m.mesh = sm
				m.material_override = _lit(EARTH)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(m)
				_bits.append(m)
		"rise":
			_circle(r, AttackTelegraph.DANGER)
			for i in 6:   # spines breaking the surface
				var m := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.0
				cm.bottom_radius = 0.06
				cm.height = 0.6
				m.mesh = cm
				m.material_override = _lit(BONE)
				var a := TAU * i / 6.0 + randf_range(-0.4, 0.4)
				m.position = Vector3(cos(a) * r * randf_range(0.25, 0.7), -0.4, sin(a) * r * randf_range(0.25, 0.7))
				m.rotation = Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
				add_child(m)
				_bits.append(m)
		"hatch":
			_prop = Node3D.new()
			add_child(_prop)
			_prop.add_child(_disc_mesh(r, Color(0.15, 0.14, 0.08), 0.03, false))
			_glow = _lit(POD)
			_glow.emission_enabled = true
			_glow.emission = Color(0.75, 0.95, 0.35)
			_glow.emission_energy_multiplier = 0.3
			for i in 3:
				var m := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.32
				sm.height = 0.8
				m.mesh = sm
				m.material_override = _glow
				var a := TAU * i / 3.0
				m.position = Vector3(cos(a) * 0.38, 0.36, sin(a) * 0.38)
				m.rotation = Vector3(cos(a) * 0.25, 0, -sin(a) * 0.25)
				_prop.add_child(m)
				_bits.append(m)
		"unfold":
			if disguise == "urn":
				_urn_prop()
				return
			if disguise == "rack":
				_rack_prop()
				return
			# Looks just like a chest (Chest), but it breathes.
			_prop = Node3D.new()
			add_child(_prop)
			_lid = Chest.build_look(_prop)
		"swarm":
			_glow = _flat(Color(EMBER, 0.0))
			_disc = _disc_mesh(0.62, Color.WHITE, 0.06, true)
			_disc.material_override = _glow
			add_child(_disc)
			for i in 6:   # grit jumping in the vent
				var m := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3.ONE * 0.09
				m.mesh = bm
				m.material_override = _lit(Color(0.4, 0.38, 0.35))
				var a := TAU * i / 6.0
				m.position = Vector3(cos(a) * 0.35, 0.08, sin(a) * 0.35)
				add_child(m)
				_bits.append(m)


func _process(delta: float) -> void:
	match _phase:
		Phase.WAIT:
			_lurking(delta)
		Phase.TELL:
			if by != null:
				var who := by.get_ref() as Enemy
				if who == null or who.is_dead():
					_fizzle()
					return
			if not _sounded:
				_sounded = true
				if SOUND.has(style) and style != "hatch":   # pods make their sound as they crack
					var sound: String = "pot_gurgle" if disguise == "urn" else ("sentry_ping" if disguise == "rack" else SOUND[style])
					Sfx.play(sound, global_position, 0.0 if style != "unfold" else -4.0,
						1.0 if style != "unfold" else 1.35)
			_t += delta
			_show_tell(clampf(_t / tell_time(), 0.0, 1.0))
			if _t >= tell_time():
				_phase = Phase.OUT
				_gap = 0.0
				_burst()
		Phase.OUT:
			_gap -= delta
			if style == "swarm":
				_glow.albedo_color.a = 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.03)
				if _gap <= 0.0 and _left > 0:
					_gap = STREAM_GAP if stream_gap <= 0.0 else stream_gap
					if stream_jitter > 0.0:
						var r := stream_rng if stream_rng else RandomNumberGenerator.new()
						_gap = maxf(_gap + r.randf_range(-stream_jitter, stream_jitter), 0.1)
					_come_out(global_position)
			else:
				while _left > 0:
					var a := TAU * (count - _left) / float(count) + 0.4
					var off := Vector3(cos(a), 0, sin(a)) * (0.0 if count == 1 else 0.8)
					_come_out(global_position + off)
			if _left <= 0:
				_finish()


## A dormant robot standing in its charging rack (a box look, the Bulwark's silhouette): a cradle, a
## slab body, a shield plate and a low head with an optic. `awake` lights the optic faintly amber; the
## dormant ones stay dark grey. The optic is the node "Optic" (the dungeon places the dormant ones).
static func rack_look(parent: Node3D, awake: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "RackLook"
	parent.add_child(root)
	var steel := Color(0.3, 0.36, 0.33)
	var dark := Color(0.16, 0.18, 0.18)
	_box(root, Vector3(0, 0.08, 0), Vector3(1.5, 0.16, 1.1), dark)                  # cradle base
	_box(root, Vector3(-0.7, 1.2, 0.3), Vector3(0.12, 2.3, 0.14), dark)             # rack uprights
	_box(root, Vector3(0.7, 1.2, 0.3), Vector3(0.12, 2.3, 0.14), dark)
	_box(root, Vector3(0, 2.3, 0.3), Vector3(1.5, 0.12, 0.14), dark)
	_box(root, Vector3(0, 0.55, 0), Vector3(0.8, 0.8, 0.5), steel)                  # legs and pelvis
	_box(root, Vector3(0, 1.2, 0), Vector3(1.1, 0.7, 0.7), steel)                   # torso
	_box(root, Vector3(0, 1.1, -0.45), Vector3(1.0, 1.3, 0.12), Color(0.34, 0.42, 0.36))   # the shield slab
	_box(root, Vector3(0, 1.72, -0.1), Vector3(0.5, 0.3, 0.45), steel)              # head
	var optic := _box(root, Vector3(0, 1.74, -0.34), Vector3(0.38, 0.06, 0.04),
		Color(1.0, 0.62, 0.15) if awake else Color(0.2, 0.22, 0.22))
	optic.name = "Optic"
	if awake:
		var mat := optic.material_override as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.6, 0.15)
		mat.emission_energy_multiplier = 0.4
	return root


func _rack_prop() -> void:
	_prop = Node3D.new()
	add_child(_prop)
	rack_look(_prop, true)
	_lid = _prop.get_node("RackLook/Optic")


## Unfold, disguise "urn": one of the urns around it (Urn), but it breathes and drips.
func _urn_prop() -> void:
	add_to_group("breakables")
	_prop = Node3D.new()
	add_child(_prop)
	Urn.build_look(_prop, get_instance_id())
	_lid = _prop.get_node("UrnLook/Lip")
	_drip = MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.03
	dm.height = 0.08
	_drip.mesh = dm
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.75, 0.9, 1.0, 0.85)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.metallic_specular = 1.0
	wet.roughness = 0.05
	_drip.material_override = wet
	_drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prop.add_child(_drip)


## Waiting: pods pulse (faster the nearer you are); a mimic breathes and wakes when you come close.
func _lurking(delta: float) -> void:
	var near := _nearest_player_dist()
	if style == "hatch":
		var closeness := clampf(1.0 - near / NEST_NEAR, 0.0, 1.0)
		_breath += delta * lerpf(1.2, 7.0, closeness)
		var k := 0.5 + 0.5 * sin(_breath)
		_glow.emission_energy_multiplier = 0.2 + 1.2 * k * (0.3 + 0.7 * closeness)
		for b in _bits:
			b.scale = Vector3.ONE * (1.0 + 0.06 * k)
	elif style == "unfold":
		_breath += delta
		var k := sin(_breath * 1.7)
		_prop.scale = Vector3(1.0 - 0.01 * k, 1.0 + 0.03 * k, 1.0 - 0.01 * k)
		if disguise == "urn":
			_lid.rotation.x = 0.03 * maxf(k, 0.0)
			# A drop of brine runs from the lip down its belly to the floor, over and over.
			var u := fmod(_breath / DRIP_EVERY, 1.0)
			var r := Urn.RADIUS * sin(clampf(u * 1.6, 0.0, 1.0) * PI * 0.5 + 0.25)
			_drip.position = Vector3(0.12 + r * 0.55, lerpf(0.98, 0.04, u), 0.1 + r * 0.6)
			_drip.visible = u < 0.95
		elif disguise == "rack":
			# Not breathing: a faint, irregular flicker of the optic (the one awake rack among the dormant).
			var optic := (_lid as MeshInstance3D).material_override as StandardMaterial3D
			optic.emission_energy_multiplier = 0.25 + 0.3 * maxf(sin(_breath * 3.1) * sin(_breath * 0.9), 0.0)
			_prop.scale = Vector3.ONE
		else:
			_lid.rotation.x = -0.05 - 0.05 * maxf(k, 0.0)
		_breath_sound -= delta
		if _breath_sound <= 0.0 and near < BREATH_NEAR:
			_breath_sound = BREATH_EVERY
			if disguise == "urn":
				Sfx.play("pot_gurgle", global_position + Vector3(0, 0.8, 0), -14.0)
			elif disguise == "rack":
				Sfx.play("step_metal", global_position + Vector3(0, 1.0, 0), -20.0, 0.6)   # a faint servo creak
			else:
				Sfx.play("mimic_breath", global_position, -14.0)
		if near < WAKE:
			_wake()


## Unfold: it stops pretending (you came close, or struck it).
func _wake() -> void:
	if _phase != Phase.WAIT:
		return
	_left = count
	_t = 0.0
	_phase = Phase.TELL
	remove_from_group("breakables")


## An urn mimic takes a melee blow (PlayerController._hit_breakables) like the urns around it:
## it doesn't break, it wakes, and comes out reeling for longer.
func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - Urn.RADIUS, 0.0)


func strike() -> bool:
	if _phase != Phase.WAIT:
		return false
	_struck = true
	Sfx.play("strike_wood", global_position + Vector3(0, 0.6, 0), -6.0)
	_wake()
	return true


func break_note() -> String:
	return "It moves!"


func _show_tell(k: float) -> void:
	match style:
		"drop", "rise":
			GroundFx.set_param(_fill, &"progress", k)
			if style == "rise":
				for i in _bits.size():
					var b := _bits[i]
					var u := clampf(k * 1.4 - i * 0.07, 0.0, 1.0)
					b.position.y = lerpf(-0.4, 0.12, u) + 0.03 * sin(_t * 30.0 + i)
		"burrow":
			var kc := clampf((_t - RIPPLE) / (tell_time() - RIPPLE), 0.0, 1.0)
			_disc.visible = _t >= RIPPLE * 0.5
			GroundFx.set_param(_fill, &"progress", kc)
			for i in 5:
				_bits[i].scale = Vector3(1, 1, maxf(kc, 0.01))
			var travel := clampf(_t / (RIPPLE + 0.5), 0.0, 1.0)
			for i in 3:
				var m := _bits[5 + i]
				var along := clampf(travel - i * 0.12, 0.0, 1.0)
				m.position = _ripple_dir * lerpf(3.5, 0.0, along) + Vector3(0, 0.02 + 0.06 * absf(sin(_t * 14.0 + i)), 0)
				m.visible = along < 1.0
		"hatch":
			var shake := 0.04 + 0.08 * k
			_prop.position = Vector3(randf_range(-shake, shake), 0, randf_range(-shake, shake))
			_breath += get_process_delta_time() * lerpf(8.0, 20.0, k)
			_glow.emission_energy_multiplier = 0.8 + 1.4 * (0.5 + 0.5 * sin(_breath))
			for b in _bits:
				b.scale = Vector3.ONE * (1.0 + 0.15 * k)
		"unfold":
			var shake := 0.03 + 0.05 * k
			_prop.position = Vector3(randf_range(-shake, shake), 0, randf_range(-shake, shake))
			if disguise == "urn":
				_lid.position.y = 0.78 + 0.08 * absf(sin(_t * 18.0)) * (0.4 + k)
				if _drip:
					_drip.visible = false
			elif disguise == "rack":
				var optic := (_lid as MeshInstance3D).material_override as StandardMaterial3D
				optic.emission_energy_multiplier = 0.5 + 2.5 * k
			else:
				_lid.rotation.x = -0.35 * absf(sin(_t * 18.0)) * (0.4 + k)
		"swarm":
			_glow.albedo_color.a = 0.15 + 0.6 * k * (0.75 + 0.25 * sin(_t * 40.0))
			for i in _bits.size():
				var b := _bits[i]
				b.position.y = 0.08 + absf(sin(_t * (22.0 + i * 3.0) + i)) * 0.18 * (0.3 + k)


## The moment it comes out: dust, the burst under your feet, cracking shells.
func _burst() -> void:
	var at := global_position
	var p := get_parent()
	match style:
		"burrow":
			Sfx.play("burrow_burst", at)
			ImpactFx.burst(p, at + Vector3(0, 0.2, 0), Vector3.UP, EARTH.lightened(0.2), 10)
			for pl in get_tree().get_nodes_in_group("players"):
				var pc := pl as Combatant
				if pc == null or pc.is_dead():
					continue
				var d := Vector3(pc.global_position.x - at.x, 0, pc.global_position.z - at.z)
				if d.length() <= RADIUS.burrow + pc.telegraph_margin():
					var dir := d.normalized() if d.length() > 0.05 else _ripple_dir
					if pc.has_method("shove"):
						pc.shove(dir * BUMP_SPEED)
					pc.receive({"damage": maxi(1, roundi(pc.max_hp * BUMP_SHARE)), "crit": false,
						"blocked": false, "hazard": true})
		"rise":
			ImpactFx.burst(p, at + Vector3(0, 0.15, 0), Vector3.UP, BONE, 6)
		"hatch":
			Sfx.play("hatch_crack", at)
			ImpactFx.burst(p, at + Vector3(0, 0.4, 0), Vector3.UP, POD.lightened(0.3), 10)
			_prop.visible = false
		"unfold":
			if disguise == "urn":
				Sfx.play("water_jet", at + Vector3(0, 0.5, 0), -8.0, 1.3)
				ImpactFx.burst(p, at + Vector3(0, 0.6, 0), Vector3.UP, Color(0.75, 0.9, 1.0), 8)
			elif disguise == "rack":
				Sfx.play("bulwark_clank", at, -4.0, 1.2)
				ImpactFx.burst(p, at + Vector3(0, 0.8, 0), Vector3.UP, Color(0.8, 0.8, 0.7), 8)
			else:
				Sfx.play("burrow_burst", at, -6.0, 1.5)
				ImpactFx.burst(p, at + Vector3(0, 0.4, 0), Vector3.UP, Color(0.75, 0.55, 0.2), 8)
			_prop.visible = false


func _come_out(want: Vector3) -> void:
	_left -= 1
	if not make.is_valid():
		return
	var at := _free_spot(want)
	at.y = ground_y(get_parent(), at) + 0.1
	var e: Enemy = make.call(at)
	if e == null or not is_instance_valid(e):
		return
	if PUNISH[style] > 0.0:
		e.emerge("rack" if style == "unfold" and disguise == "rack" else style, STRUCK_PUNISH if _struck else PUNISH[style])
	if loot.is_valid():
		var l := loot
		e.died.connect(func(who): l.call(who.global_position))
	emerged.emit(e)


## Within FREE of `want`, as clear of players as it can be (never inside one), and on open ground: step 443, beside a
## corridor's wall a spot a metre aside lay inside the wall, and the enemy was pushed out of the world and fell for ever.
## Only where nothing within FREE will do does it look further (up to FAR_FREE).
func _free_spot(want: Vector3) -> Vector3:
	if _clearance(want) >= PLAYER_CLEAR and standable(want):
		return want
	var best := want
	var best_d := -1.0
	for seen in [true, false]:   # on the players' side of any wall first
		for r in range(1, FAR_FREE + 1):
			for i in 12:
				var a := TAU * i / 12.0
				var p := want + Vector3(cos(a), 0, sin(a)) * FREE * r
				var d := _clearance(p)
				if d > best_d and standable(p) and (not seen or _in_sight(p)):
					best_d = d
					best = p
			if best_d >= 0.0:
				return best
	# No open ground anywhere near (a scene without a floor): only keep clear of the players.
	best_d = _clearance(want)
	if best_d >= PLAYER_CLEAR:
		return want
	for i in 12:
		var a := TAU * i / 12.0
		var p := want + Vector3(cos(a), 0, sin(a)) * FREE
		if _clearance(p) > best_d:
			best_d = _clearance(p)
			best = p
	return best


## True where a body can stand: ground just below, and no wall, pillar or prop in the way (people, enemies and this
## emergence's own prop don't count).
func standable(at: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var p := Vector3(at.x, ground_y(get_parent(), at), at.z)
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 1.0, 0))
	ray.exclude = _bodies()
	if space.intersect_ray(ray).is_empty():
		return false
	var body := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = BODY
	body.shape = ball
	body.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
	body.exclude = ray.exclude
	return space.intersect_shape(body, 1).is_empty()


## No wall between the spot and the nearest player (so nothing comes out in the corridor next door).
func _in_sight(at: Vector3) -> bool:
	var near: Node3D = null
	for pl in get_tree().get_nodes_in_group("players"):
		if not pl.is_dead() and (near == null or at.distance_to(pl.global_position) < at.distance_to(near.global_position)):
			near = pl
	if near == null:
		return true
	var ray := PhysicsRayQueryParameters3D.create(near.global_position + Vector3(0, 1.0, 0),
		Vector3(at.x, near.global_position.y + 1.0, at.z))
	ray.exclude = _bodies()
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Everyone's bodies, and this emergence's own prop: none of them is ground or wall.
func _bodies() -> Array[RID]:
	var out: Array[RID] = []
	for group in ["players", "enemies"]:
		for c in get_tree().get_nodes_in_group(group):
			if c is CollisionObject3D:
				out.append(c.get_rid())
	for c in find_children("*", "CollisionObject3D", true, false):
		out.append((c as CollisionObject3D).get_rid())
	return out


func _clearance(p: Vector3) -> float:
	var best := INF
	if not is_inside_tree():
		return best
	for pl in get_tree().get_nodes_in_group("players"):
		var pc := pl as Combatant
		if pc and not pc.is_dead():
			best = minf(best, Vector2(p.x - pc.global_position.x, p.z - pc.global_position.z).length())
	return best


func _nearest_player_dist() -> float:
	return _clearance(global_position)


func _finish() -> void:
	_phase = Phase.DONE
	remove_from_group("emerging")
	_fade_out()


## Whoever called it fell before it came out: the tell sinks away and nothing comes.
func _fizzle() -> void:
	_left = 0
	_finish()


func _fade_out() -> void:
	if not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1, 0.01, 1) if style != "swarm" else Vector3.ONE, 0.4)
	tw.tween_callback(queue_free)


# --- Meshes -------------------------------------------------------------------------------------

func _circle(r: float, color: Color) -> void:
	# The shared ground look (GroundFx), in the spawn colour: fills to the rim as it comes.
	_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.FILL, Vector2(r, r), color,
			Color(color.lightened(0.1), 0.32), 0.1, 0.05)
	_fill = _disc
	add_child(_disc)


static func _disc_mesh(r: float, c: Color, y: float, see_through: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.02
	m.mesh = cyl
	m.material_override = _flat(c) if see_through else _lit(c)
	m.position.y = y
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _flat(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


static func _lit(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.9
	return mat


static func _box(parent: Node3D, at: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = _lit(c)
	m.position = at
	parent.add_child(m)
	return m
