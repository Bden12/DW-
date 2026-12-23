class_name PealBell
extends Node3D
## One bell of the Peal (step 427): it hangs in its frame, and any attack rings it (melee, shots, spells: ShotBreak, as a secret wall).
## Its size, its numeral and its note all tell it from the others, so colour is never the only cue (GDD 16).

signal struck(index: int)

const SIZES := [1.5, 1.22, 0.98, 0.78]
const NUMERALS := ["I", "II", "III", "IV"]
const NOTES := [0.75, 1.0, 1.26, 1.5]
const COOLDOWN := 0.45

var index := 0
var _swing: Node3D
var _mat: ShaderMaterial
var _label: Label3D
var _light: OmniLight3D
var _since := 99.0
var _lit := 0.0


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	var k: float = SIZES[index]
	var top := 0.55 + k * 1.75
	var wood := BellKit.wood()
	for s in [-1.0, 1.0]:
		BellKit.box(self, Vector3(0.24, top + 0.3, 0.24), wood, Vector3(s * (k + 0.45), (top + 0.3) * 0.5, 0))
		BellKit.box(self, Vector3(0.2, 0.2, 1.5), wood, Vector3(s * (k + 0.45), 0.1, 0))
		BellKit.box(self, Vector3(0.12, 1.1, 0.12), wood, Vector3(s * (k + 0.45), 0.55, 0.38), Vector3(-0.6, 0, 0))
	BellKit.box(self, Vector3(k * 2.0 + 1.3, 0.26, 0.3), wood, Vector3(0, top + 0.2, 0))
	_swing = Node3D.new()
	_swing.position.y = top + 0.1
	add_child(_swing)
	_mat = BellKit.own_bronze()
	BellKit.part(_swing, BellKit.bell(), _mat, Vector3(0, -k * 1.7, 0), Vector3.ONE * k)
	BellKit.ring(_swing, 0.12 * k, 0.035 * k, BellKit.bronze(), Vector3(0, -k * 0.12, 0), Vector3(PI / 2, 0, 0))
	BellKit.rod(_swing, Vector3(0, -k * 0.4, 0), Vector3(0, -k * 1.72, 0), 0.05 * k, BellKit.bronze())
	var ball := SphereMesh.new()
	ball.radius = 0.17 * k
	ball.height = 0.34 * k
	BellKit.part(_swing, ball, BellKit.bronze(), Vector3(0, -k * 1.74, 0))
	_label = Interactable.label(self, NUMERALS[index], Color(0.85, 0.8, 0.62), top + 0.95, 72)
	_light = OmniLight3D.new()
	_light.light_color = BellKit.AETHER
	_light.light_energy = 0.0
	_light.omni_range = 7.0
	_light.position.y = 1.4
	add_child(_light)
	var body := StaticBody3D.new()   # you walk round it, not through
	body.set_meta(Projectile.SHOTS_PASS, true)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = k * 0.8
	cyl.height = 2.4
	shape.shape = cyl
	shape.position.y = 1.2
	body.add_child(shape)
	add_child(body)


## It sounds: the note, a swing, a ring of light on the floor.
func ring(loud := 0.0) -> void:
	_since = 0.0
	_lit = 1.0
	if not is_inside_tree():
		return
	Sfx.play("peal_bell", global_position + Vector3(0, 1.4, 0), loud, NOTES[index])
	WaveRing.pulse(get_parent(), global_position, 0.6, 3.4, 0.6, BellKit.AETHER, 0.25)


func _process(delta: float) -> void:
	_since += delta
	_lit = maxf(_lit - delta * 1.5, 0.0)
	_swing.rotation.x = sin(_since * 6.5) * 0.32 * exp(-_since * 1.6)
	_mat.set_shader_parameter(&"glow", _lit * 2.6)
	_light.light_energy = _lit * 2.2
	_label.modulate = Color(0.85, 0.8, 0.62).lerp(Color(0.75, 0.95, 1.0), _lit)
	_label.scale = Vector3.ONE * (1.0 + 0.45 * _lit)


# --- Struck by anything (ShotBreak, PlayerController._hit_breakables) ---------------------------------------------

func surface_distance(p: Vector3) -> float:
	return maxf(Vector2(p.x - global_position.x, p.z - global_position.z).length() - SIZES[index], 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	var c := global_position + Vector3(0, 1.2, 0)
	var q := Geometry3D.get_closest_point_to_segment(Vector3(c.x, from.y, c.z), from, to)
	return Vector2(q.x - c.x, q.z - c.z).length() <= SIZES[index] + pad and q.y < 3.2


func break_note() -> String:
	return NUMERALS[index]


## Any blow: a combo's quick second hit is the same strike. Never "breaks" (the word over it is its numeral).
func strike() -> bool:
	if _since < COOLDOWN:
		return true
	struck.emit(index)
	return true
