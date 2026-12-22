class_name CurseSign
extends Node3D
## Step 253 (docs/PLAN-vfx.md V9): the in-world sign that a Distorted run's curses hold. A slow
## violet rune ring turns under the player while any curse is active, with one notch-bead per
## curse (the count is the second cue, not the colour). It fades in on the way into the dungeon
## and out on every way out, because it watches `PlayerController.distortion`, which the scene
## clears when the curses lift. Small and low in alpha: a sign, not a spectacle.

const LOOK := [Color(0.92, 0.88, 1.0), Color(0.6, 0.45, 0.95)]

var who: Node3D
var _ring: MeshInstance3D
var _beads: Node3D
var _count := -1
var _show := 0.0


func _ready() -> void:
	if who == null:
		who = get_parent() as Node3D
	set_process(FxKit.enabled)


## How many curses hold the player right now (0 when none).
static func curse_count_of(d: Distortion) -> int:
	return d.curses.size() if d != null else 0


func _process(delta: float) -> void:
	if who == null or not is_instance_valid(who):
		return
	var n := curse_count_of(who.get("distortion"))
	if n != _count:
		_count = n
		if n > 0:
			_rebuild(n)
	_show = move_toward(_show, 1.0 if n > 0 else 0.0, delta * (2.0 if n > 0 else 3.0))
	visible = _show > 0.01
	if _ring == null or not visible:
		return
	var grow := 1.0 - pow(1.0 - _show, 3.0)
	_ring.scale = Vector3.ONE * lerpf(0.5, 1.0, grow) * (FxKit.body_of(who).y * 1.5 + 0.5)
	_ring.set_instance_shader_parameter(&"alpha", 0.55 * _show)
	_ring.rotation.y += delta * 0.5
	_beads.rotation.y -= delta * 0.7
	_beads.scale = _ring.scale


func _rebuild(n: int) -> void:
	if _ring == null:
		_ring = FxKit.part(self, FxKit.ring(), FxKit.RIBBON, LOOK[0], LOOK[1], Vector3(0, 0.07, 0))
		_beads = Node3D.new()
		_beads.position.y = 0.09
		add_child(_beads)
	for c in _beads.get_children():
		c.queue_free()
	for i in n:
		var a := TAU * i / float(n)
		var b := FxKit.part(_beads, FxKit.shard(), FxKit.SOLID, LOOK[0], LOOK[1], Vector3(cos(a), 0.0, sin(a)))
		b.scale = Vector3.ONE * 0.22
		b.look_at_from_position(b.position, b.position + Vector3(0, 1.0, 0), Vector3.RIGHT)
		b.set_instance_shader_parameter(&"alpha", 0.85)
