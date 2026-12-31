class_name HallBell
extends Node3D
## One of the great bells round Tolmarrow's hall (step 668): it hangs off a bracket on the wall, over the edge of the floor. The boss builds them and
## says when they toll (Tolmarrow `_tick_bells`). A blow of yours sounds one too (melee, shots, spells: ShotBreak, as the Peal's), and with the
## crab beside it that shakes HIM: the word STRIKE hangs under it while it would.

signal struck(index: int)

const SIZE := 1.3          # its lip's radius
const LIP := 1.45          # m the lip hangs over the floor
const COOLDOWN := 0.45
const WORD := "STRIKE"

var index := 0
var rest := 0.0            # s until it can shake him again
var offered := false       # he is beside it and it would work (Tolmarrow sets it)
var _swing: Node3D
var _mat: ShaderMaterial
var _light: OmniLight3D
var _label: Label3D
var _since := 99.0
var _lit := 0.0
var _warn := 0.0           # s to its toll
var _warn_len := 1.0


## Faces into the hall: its bracket stands `back` m behind it (+Z).
static func make(p_index: int, at: Vector3, into: Vector3, back: float) -> HallBell:
	var b := HallBell.new()
	b.index = p_index
	b.position = at
	b.rotation.y = atan2(-into.x, -into.z)
	b._build(back)
	return b


func _build(back: float) -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	var wood := BellKit.wood()
	var top := LIP + SIZE * 1.75
	BellKit.box(self, Vector3(0.42, top + 0.7, 0.36), wood, Vector3(0, (top + 0.7) * 0.5, back - 0.2))
	BellKit.box(self, Vector3(0.34, 0.34, back + 0.7), wood, Vector3(0, top + 0.28, back * 0.5 - 0.35))
	BellKit.box(self, Vector3(0.2, 1.7, 0.2), wood, Vector3(0, top - 0.35, back - 0.75), Vector3(0.75, 0, 0))
	_swing = Node3D.new()
	_swing.position.y = top + 0.12
	add_child(_swing)
	_mat = BellKit.own_bronze()
	BellKit.part(_swing, BellKit.bell(), _mat, Vector3(0, -SIZE * 1.8, 0), Vector3.ONE * SIZE)
	BellKit.ring(_swing, 0.16, 0.05, BellKit.bronze(), Vector3(0, -0.2, 0), Vector3(PI / 2, 0, 0))
	var ball := SphereMesh.new()
	ball.radius = 0.22
	ball.height = 0.44
	BellKit.part(_swing, ball, BellKit.bronze(), Vector3(0, -SIZE * 1.85, 0))
	_label = Interactable.label(self, WORD, Color(0.75, 0.95, 1.0), LIP - 0.45, 64)
	_label.visible = false
	_light = OmniLight3D.new()
	_light.light_energy = 0.0
	_light.omni_range = 6.0
	_light.position = Vector3(0, LIP, -0.6)
	add_child(_light)


## It begins to swing: it tolls in `seconds`.
func swing_up(seconds: float) -> void:
	_warn = seconds
	_warn_len = seconds
	if is_inside_tree():
		Sfx.play("bell_hit", global_position + Vector3(0, LIP + 1.0, 0), -8.0, 0.7)


## It sounds. `loud`: he struck it himself.
func toll(loud := false) -> void:
	_warn = 0.0
	_since = 0.0
	_lit = 1.0
	if is_inside_tree():
		Sfx.play("bell_toll", global_position + Vector3(0, LIP + 1.0, 0), 2.0 if loud else -4.0, 1.05 if loud else 1.3)


## Your blow: a clear note and blue light, which hurts nobody. `shook`: he was beside it.
func answer(shook: bool) -> void:
	_since = 0.0
	_lit = 1.0
	if is_inside_tree():
		Sfx.play("peal_bell", global_position + Vector3(0, LIP + 1.0, 0), 4.0 if shook else -2.0, 0.75)
		WaveRing.pulse(get_parent(), global_position, 0.8, 7.0 if shook else 3.0, 0.5, BellKit.AETHER, 0.5 if shook else 0.25)


func _process(delta: float) -> void:
	_since += delta
	_lit = maxf(_lit - delta * 1.4, 0.0)
	var warning := _warn > 0.0
	_warn = maxf(_warn - delta, 0.0)
	var k := 1.0 - _warn / _warn_len if warning else 0.0
	# Across the wall while it warns, wider and wider; struck, it swings out and dies away.
	_swing.rotation.z = sin(k * TAU * 1.5) * 0.5 * k if warning else 0.0
	_swing.rotation.x = 0.0 if warning else sin(_since * 5.5) * 0.4 * exp(-_since * 1.3)
	var offer := offered and not warning
	_label.visible = offer
	_light.light_color = SignalPalette.map_signal(GroundFx.DANGER) if warning else BellKit.AETHER
	_light.light_energy = 2.4 * k if warning else maxf(_lit * 2.2, 1.5 + 0.7 * sin(Sim.ms() * 0.006) if offer else 0.0)
	_mat.set_shader_parameter(&"glow", maxf(_lit * 2.4, 1.6 if offer else 0.15 if rest <= 0.0 else 0.0))


# --- Struck by anything (ShotBreak, PlayerController._hit_breakables) ---------------------------------------------

func surface_distance(p: Vector3) -> float:
	return maxf(Vector2(p.x - global_position.x, p.z - global_position.z).length() - SIZE, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	var c := global_position
	var q := Geometry3D.get_closest_point_to_segment(Vector3(c.x, from.y, c.z), from, to)
	return Vector2(q.x - c.x, q.z - c.z).length() <= SIZE + pad and q.y < 4.0


func break_note() -> String:
	return "Clang!"


## Any blow: a combo's quick second hit is the same strike.
func strike() -> bool:
	if _since >= COOLDOWN:
		struck.emit(index)
	return true
