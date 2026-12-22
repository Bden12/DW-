class_name AuroraCurtain
extends Node3D
## An aurora curtain (step 304, PLAN-region4 R4-07): a wall of light an Aurorawing draws across the arena.
## It is a line on the ground (start, dir, length) with a tall pale ribbon over it. It only stands after its
## red warning line has filled (`Enemy._aurora` draws that first), so it never hurts unwarned. Touching it
## (within `width` m of the line) Chills a player and costs `share` of max HP, cut by the element's resistance
## and at most once per `gap` s each; it hurts players only (GDD 14), never enemies. It lasts `time` s and
## flickers for the last FADE s before it goes. Group `aurora_curtains`.
## API: `place(...)`, `advance(delta, players)` (the clock; tests call it), `covers(p)`.

const GROUP := &"aurora_curtains"
const FADE := 0.8
const HEIGHT := 2.6
## Pale cyan-white light with a red foot: the red marks the part that hurts (art README 4, palette).
const LIGHT := Color(0.78, 0.97, 0.92, 0.38)
const FOOT := Color(1.0, 0.12, 0.08, 0.85)

var start := Vector3.ZERO
var dir := Vector3.FORWARD
var length := 10.0
var width := 0.9
var time := 6.0
var share := 0.04
var gap := 0.9
var chill_time := 2.5
var element: Enums.Element = Enums.Element.WATER
var mode: Enums.Mode = Enums.Mode.NORMAL
var age := 0.0
var touches := 0
var _next := {}
var _ribbon: MeshInstance3D
var _foot: MeshInstance3D
var _mat: StandardMaterial3D


## Stands a curtain from `from` along `d` (flat) for `len` m. `owner_kind` is only for tests.
static func place(parent: Node, from: Vector3, d: Vector3, p_len: float, p_width: float, p_time: float,
		p_share: float, p_gap: float, p_chill: float, p_element: Enums.Element, p_mode: Enums.Mode) -> AuroraCurtain:
	var c := AuroraCurtain.new()
	c.start = Vector3(from.x, from.y, from.z)
	c.dir = Vector3(d.x, 0, d.z).normalized()
	c.length = p_len
	c.width = p_width
	c.time = p_time
	c.share = p_share
	c.gap = p_gap
	c.chill_time = p_chill
	c.element = p_element
	c.mode = p_mode
	parent.add_child(c)
	c.global_position = from
	return c


func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build()
	Sfx.play("aurora_chime", global_position + dir * length * 0.5 + Vector3(0, 1.0, 0), -4.0)


func _physics_process(delta: float) -> void:
	advance(delta, get_tree().get_nodes_in_group("players") if is_inside_tree() else [])


## Moves it on by `delta`: hurts whoever touches it, flickers near the end, frees itself at `time`.
func advance(delta: float, players: Array) -> void:
	age += delta
	for p in players:
		var pc := p as PlayerController
		if pc == null or pc.is_dead():
			continue
		if covers(FloorHazard._pos(pc), pc.telegraph_margin()):
			_touch(pc)
	if _mat:
		var left := time - age
		var a := 0.38 if left > FADE else 0.38 * (0.5 + 0.5 * sin(age * 38.0)) * clampf(left / FADE, 0.0, 1.0)
		_mat.albedo_color.a = maxf(a, 0.0)
	if age >= time:
		queue_free()


func covers(p: Vector3, margin: float = 0.0) -> bool:
	return AttackTelegraph.point_in_line(p, start, dir, length, width, margin)


func is_live() -> bool:
	return age < time and not is_queued_for_deletion()


func _touch(pc: PlayerController) -> void:
	var id := pc.get_instance_id()
	if age < float(_next.get(id, 0.0)):
		return
	_next[id] = age + gap
	touches += 1
	pc.apply_status(Enums.Status.CHILL, 0.0, false, chill_time)
	var dmg := FloorHazard.damage_for(pc, share * FloorHazard.share_mult(mode, OverloadLadder.of(self)), element)
	pc.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})


func _build() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = LIGHT
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.emission_enabled = true
	_mat.emission = Color(0.7, 1.0, 0.9)
	_mat.emission_energy_multiplier = 0.9
	var q := QuadMesh.new()
	q.size = Vector2(length, HEIGHT)
	_ribbon = MeshInstance3D.new()
	_ribbon.mesh = q
	_ribbon.material_override = _mat
	_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbon)
	_ribbon.position = dir * length * 0.5 + Vector3(0, HEIGHT * 0.5, 0)
	_ribbon.rotation.y = atan2(-dir.z, dir.x)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = FOOT
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var b := BoxMesh.new()
	b.size = Vector3(length, 0.05, width)
	_foot = MeshInstance3D.new()
	_foot.mesh = b
	_foot.material_override = fm
	_foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foot)
	_foot.position = dir * length * 0.5 + Vector3(0, 0.06, 0)
	_foot.rotation.y = _ribbon.rotation.y
