class_name OrdealLantern
extends Node3D
## A lantern of the Ordeals that ask for combos (step 572). It hangs over a ringed patch of floor with one status burning in it. Whoever is
## struck on that patch while it burns takes the status, you too, and the lantern goes dark and slowly fills again. Its name hangs
## over it, so its colour never says it alone. Nothing of it stands on the floor: a guardian is never caught on it.

const REACH := 3.0

var status: Enums.Status = Enums.Status.BURN
var refill := 6.0
var cage: Material                   ## what its frame is made of (none given: the fen's wood)
var hang := 2.7                      ## how high the bulb hangs
var stalk_from := Vector3.INF        ## where its stalk is rooted (in this node's space); INF: it floats
var dark := 0.0                      ## s until it burns again
var sleeping := false                ## not lit at all (yet)
var _bulb: Node3D
var _mat: StandardMaterial3D
var _rim_mat: StandardMaterial3D
var _fill: MeshInstance3D
var _fill_mat: StandardMaterial3D
var _light: OmniLight3D
var _name: Label3D


static func make(p_status: Enums.Status, p_refill: float) -> OrdealLantern:
	var l := OrdealLantern.new()
	l.status = p_status
	l.refill = p_refill
	return l


func color() -> Color:
	return OrdealGuardian.STATUS_COLOR[status]


func burning() -> bool:
	return dark <= 0.0 and not sleeping


## Is `p` (world) on its patch? `grow`: the body's own reach.
func covers(p: Vector3, grow := 0.0) -> bool:
	var me := global_position if is_inside_tree() else position
	return Vector2(p.x - me.x, p.z - me.z).length() <= REACH + grow


## Its light is taken.
func spend() -> void:
	dark = refill
	if is_inside_tree():
		RewardFx.burst(get_parent(), _bulb.global_position, color(), 30, 5.0, 0.8)
		RewardFx.ring(get_parent(), global_position + Vector3(0, 0.05, 0), color(), REACH + 1.0, 0.5)
		Sfx.play("lamp_burst", global_position + Vector3(0, 1.5, 0), -2.0)
	_paint()


func tick(delta: float) -> void:
	if dark <= 0.0 or sleeping:
		return
	dark = maxf(dark - delta, 0.0)
	if _fill != null:
		var k := 1.0 - dark / refill
		_fill.scale = Vector3(maxf(k, 0.02), 1, maxf(k, 0.02))
	if dark <= 0.0:
		_paint()
		if is_inside_tree():
			Sfx.play("flash_ignite", global_position + Vector3(0, 2, 0), -9.0, 1.2)
			RewardFx.ring(get_parent(), global_position, color(), REACH, 0.6)


func wake() -> void:
	dark = 0.0
	sleeping = false
	_paint()


func sleep() -> void:
	sleeping = true
	_paint()


## Another light burns in it now.
func turn_to(p_status: Enums.Status) -> void:
	status = p_status
	if _mat != null:
		_mat.albedo_color = color().darkened(0.3)
		_mat.emission = color()
		_rim_mat.albedo_color = color().darkened(0.4)
		_rim_mat.emission = color()
		_fill_mat.albedo_color = Color(color(), 0.09)
		_light.light_color = color()
		_name.text = String(Enums.STATUS_NAMES[status]).to_upper()
	_paint()


func _ready() -> void:
	var c := color()
	_mat = EnvMaterials.flat(c.darkened(0.3), c, 3.0).duplicate()
	_rim_mat = EnvMaterials.flat(c.darkened(0.4), c, 1.5).duplicate()
	BellKit.ring(self, REACH, 0.09, _rim_mat, Vector3(0, 0.03, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:   # four studs, so the patch reads as a place and not a red circle
		var a := TAU * i / 4.0 + PI * 0.25
		BellKit.box(self, Vector3(0.5, 0.12, 0.22), _rim_mat, Vector3(sin(a) * REACH, 0.05, cos(a) * REACH), Vector3(0, a, 0))
	_fill_mat = RewardFx._additive(Color(c, 0.09))
	var disc := CylinderMesh.new()
	disc.top_radius = REACH - 0.1
	disc.bottom_radius = REACH - 0.1
	disc.height = 0.02
	disc.radial_segments = 40
	_fill = BellKit.part(self, disc, _fill_mat, Vector3(0, 0.04, 0))
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bulb = Node3D.new()
	_bulb.position.y = hang
	add_child(_bulb)
	var s := SphereMesh.new()
	s.radius = 0.42
	s.height = 1.05
	BellKit.part(_bulb, s, _mat, Vector3.ZERO)
	if cage == null:
		cage = EnvMaterials.bark(Color(0.2, 0.17, 0.13))
	for i in 4:   # the husk's petals round the bulb
		var a := TAU * i / 4.0
		BellKit.box(_bulb, Vector3(0.1, 1.1, 0.22), cage, Vector3(sin(a) * 0.44, 0.12, cos(a) * 0.44), Vector3(-0.22 * cos(a), a, 0.22 * sin(a)))
	BellKit.box(_bulb, Vector3(0.5, 0.2, 0.5), cage, Vector3(0, 0.68, 0))
	if stalk_from != Vector3.INF:
		var was := stalk_from
		var top := Vector3(0, hang + 0.7, 0)
		var lift := maxf(hang, 2.0) + 1.6
		for i in 9:   # up from its root, over, and down to the bulb
			var k := (i + 1) / 9.0
			var p := stalk_from.lerp(top, k)
			p.y += sin(k * PI) * lift * 0.55
			BellKit.rod(self, was, p, lerpf(0.24, 0.08, k), cage)
			was = p
	_light = OmniLight3D.new()
	_light.light_color = c
	_light.omni_range = 6.5
	_light.position.y = hang - 0.6
	add_child(_light)
	_name = Label3D.new()
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.no_depth_test = true
	_name.font_size = 64
	_name.outline_size = 14
	_name.pixel_size = 0.0085
	_name.text = String(Enums.STATUS_NAMES[status]).to_upper()
	_name.position.y = hang + 1.35
	add_child(_name)
	_paint()


func _paint() -> void:
	if _mat == null:
		return
	var on := burning()
	_mat.emission_energy_multiplier = 3.0 if on else 0.08
	_rim_mat.emission_energy_multiplier = 1.5 if on else 0.1
	_light.light_energy = 2.2 if on else 0.0
	_name.modulate = color().lightened(0.35) if on else Color(0.5, 0.5, 0.5)
	_fill.visible = not sleeping
	_name.visible = not sleeping
	_fill.scale = Vector3.ONE if on else Vector3(0.02, 1, 0.02)
