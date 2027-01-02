class_name MythicSpot
extends Node3D
## Step 735: something a boss Mythic leaves on the ground for its player: a well, a lit tile, a brine pool, a spout pup. MythicPlay lays it,
## counts it down and does what it does; this is its place and its look. Yours, so never red: a pale blue, silver or gold rim.

const FADE := 0.3
const PUP_SCALE := 0.45

var player: PlayerController
var power := &""
var radius := 1.0
var left := 0.0
var age := 0.0
var beat := 0.0        # a pup's next spit
var power_of := 0.0    ## the blow it came from (step 742: pools and puddles hurt for a share of it)
var _disc: MeshInstance3D
var _pup: Node3D
var _ended := false


static func lay(p: PlayerController, what: StringName, at: Vector3, r: float, secs: float) -> MythicSpot:
	var s := MythicSpot.new()
	s.player = p
	s.power = what
	s.radius = r
	s.left = secs
	p.get_parent().add_child(s)
	s.global_position = at
	s._look()
	return s


func _process(_delta: float) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		end()
	elif not _ended and _disc != null and left < 1.5:   # the last moment and a half blinks
		GroundFx.set_param(_disc, &"fade", 0.55 + 0.45 * absf(sin(left * 9.0)))


## Whether any of `c` is on it.
func covers(c: Combatant) -> bool:
	return c.hit_radius() >= 0.0 and Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length() <= radius + c.hit_radius()


func turn(to: Vector3) -> void:
	if _pup != null and to.length() > 0.01:
		_pup.rotation.y = atan2(-to.x, -to.z)


func end() -> void:
	if _ended:
		return
	_ended = true
	if not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.set_parallel(true)
	if _disc != null:
		tw.tween_method(func(v: float): GroundFx.set_param(_disc, &"fade", v), 1.0, 0.0, FADE)
	if _pup != null:
		tw.tween_property(_pup, "position:y", -1.0, FADE)
	tw.chain().tween_callback(queue_free)


func _look() -> void:
	match power:
		MythicPlay.TILES:
			_disc = GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.FILL, Vector2(radius, radius) * 0.9, MythicPlay.GOLD, Color(1.0, 0.93, 0.65, 0.35), 0.12, 0.05)
			add_child(GroundFx.sparks(Vector3(radius * 0.7, 0.1, radius * 0.7), 6))
		MythicPlay.BRINE:
			_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(radius, radius), MythicPlay.SILVER, Color(0.45, 0.75, 0.85, 0.35), 0.1, 0.05)
			add_child(GroundFx.bubbles(radius * 0.8, 10))
		MythicPlay.PUPS:
			_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(0.9, 0.9), MythicPlay.PALE, Color(0.1, 0.3, 0.5, 0.6), 0.14, 0.05)
			_raise_pup()
		MythicGloam.PADS:
			_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.FILL, Vector2(radius, radius), MythicPlay.GOLD, Color(0.3, 0.55, 0.25, 0.7), 0.1, 0.05)
			_veins()
		MythicGloam.GLOOM:
			_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(radius, radius), MythicPlay.SILVER, Color(0.25, 0.16, 0.42, 0.75), 0.1, 0.05)
			add_child(GroundFx.bubbles(radius * 0.7, 8))
		MythicZero.LEASH:
			_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(radius, radius), MythicPlay.GOLD, Color(0.75, 0.8, 0.55, 0.3), 0.08, 0.05)
			add_child(GroundFx.sparks(Vector3(radius * 0.7, 0.1, radius * 0.7), 8))
		MythicZero.PRISM:
			_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.FILL, Vector2(radius, radius) * 0.6, MythicPlay.SILVER, Color(0.8, 0.85, 0.95, 0.2), 0.1, 0.05)
			_hang_prism()
		_:
			_disc = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CRAWL, Vector2(radius, radius), MythicPlay.PALE, Color(0.05, 0.16, 0.32, 0.75), 0.16, 0.05)
			add_child(GroundFx.bubbles(radius * 0.6, 8))
	add_child(_disc)


## A small silver-blue one of the Leviathan's own pups.
## A pad's ribs, out from its middle.
func _veins() -> void:
	for i in 7:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.03, radius * 0.8)
		mi.mesh = b
		mi.material_override = _stuff(MythicPlay.GOLD, 0.3)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var a := TAU * (i + 0.5) / 7.0 * 0.92
		mi.position = Vector3(sin(a), 0.0, cos(a)) * radius * 0.45 + Vector3(0, 0.05, 0)
		mi.rotation.y = a


func _hang_prism() -> void:
	_pup = Node3D.new()
	add_child(_pup)
	var mi := MeshInstance3D.new()
	var c := PrismMesh.new()
	c.size = Vector3(0.6, 0.8, 0.45)
	mi.mesh = c
	mi.material_override = _stuff(Color(0.9, 0.94, 1.0), 0.6)
	_pup.add_child(mi)
	mi.position.y = 1.4
	_pup.create_tween().set_loops().tween_property(mi, "rotation:y", TAU, 5.0).from(0.0)


static func _stuff(c: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = glow
	m.roughness = 0.3
	return m


func _raise_pup() -> void:
	_pup = Node3D.new()
	_pup.scale = Vector3.ONE * PUP_SCALE
	add_child(_pup)
	var art := ModelLibrary.pup_parts(Color(0.62, 0.8, 0.92), Enums.Element.WATER)
	if art.is_empty():   # no imported art (a fresh checkout before its first import)
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.position.y = 1.6
		_pup.add_child(ball)
	else:
		for joint in ["Hips", "Tail0"]:
			_pup.add_child(art[joint])
			art[joint].position.y = 2.0
		art.Hips.rotation.x = -0.18
		art.Hips.add_child(art.Head)
		art.Head.position = ModelLibrary.PUP_JAW
	_pup.position.y = -1.0
	_pup.create_tween().tween_property(_pup, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
