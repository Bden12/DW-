class_name BarrierShell
extends Node3D
## Step 187 (docs/PLAN-vfx.md V7): the barrier a chip or perk gives (PlayerController.barrier) made
## visible: a see-through aether-blue shell grows round the body while any barrier holds, flashes
## when a blow eats into it, and bursts into shards when it breaks. It watches the number rather
## than being told, so every source of barrier (chips, Tidewall, overflow) shows the same.
## A core defensive state reads in every environment, so the rim stays bright on any floor.

const LOOK := [Color(0.92, 0.97, 1.0), Color(0.4, 0.7, 1.0)]

var who: Node3D
var _shell: MeshInstance3D
var _last := 0.0
var _flash := 0.0
var _show := 0.0


func _ready() -> void:
	if who == null:
		who = get_parent() as Node3D
	set_process(FxKit.enabled)


func _process(delta: float) -> void:
	if who == null or not is_instance_valid(who):
		return
	var b := float(who.get("barrier"))
	if b > 0.0 and _shell == null:
		_build()
	if b < _last - 0.01:
		_flash = 1.0
		if b <= 0.0:
			_burst()
	_last = b
	_flash = maxf(_flash - delta * 5.0, 0.0)
	_show = move_toward(_show, 1.0 if b > 0.0 else 0.0, delta * (6.0 if b > 0.0 else 10.0))
	if _shell != null:
		_shell.visible = _show > 0.01
		var grow := 1.0 - pow(1.0 - _show, 3.0)
		_shell.scale = _size() * lerpf(0.6, 1.0, grow) * (1.0 + _flash * 0.06)
		_shell.set_instance_shader_parameter(&"alpha", 0.28 * _show + 0.5 * _flash)
		_shell.set_instance_shader_parameter(&"core_color", LOOK[0].lerp(Color.WHITE, _flash))


func _size() -> Vector3:
	var body := FxKit.body_of(who)
	return Vector3(body.y * 1.6 + 0.25, body.x * 0.62, body.y * 1.6 + 0.25)


func _build() -> void:
	_shell = FxKit.part(self, FxKit.shell(), FxKit.SOLID, LOOK[0], LOOK[1])
	_shell.position.y = FxKit.body_of(who).x * 0.5
	_shell.name = "Shell"


func _burst() -> void:
	if not is_inside_tree():
		return
	var body := FxKit.body_of(who)
	var root := FxKit.root_at(who.get_parent(), who.global_position, 0.8)
	var mid := Vector3(0, body.x * 0.5, 0)
	for i in 8:
		var d := Vector3(randf_range(-1, 1), randf_range(-0.2, 0.9), randf_range(-1, 1)).normalized()
		var s := FxKit.part(root, FxKit.shard(), FxKit.SOLID, LOOK[0], LOOK[1], mid + d * body.y * 1.2)
		s.look_at(root.to_global(s.position + d), Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT, true)
		s.scale = Vector3(1.4, 1.4, 0.6)
		FxKit.life(s, 0.05, 0.08, 0.3, 0.5, d * 0.9 + Vector3(0, -0.4, 0))
