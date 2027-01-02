class_name StolenCrown
extends Node3D
## The Stolen Crown over your head (step 736): the Wager's own crown, blue now that it is yours. Hangs on the drawn body; it blinks
## for its last two seconds and tumbles off when a blow knocks it away.

var who: PlayerController
var _t := 0.0


## The crown's shape, 0.7 m across: a band and five spikes. The enemy's (WagerCrown) is the same one in gold.
static func shape(mat: Material) -> Node3D:
	var out := Node3D.new()
	var band := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.26
	tor.outer_radius = 0.36
	band.mesh = tor
	band.material_override = mat
	out.add_child(band)
	for i in 5:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.09
		cone.height = 0.3
		spike.mesh = cone
		spike.material_override = mat
		spike.position = Vector3(0.31, 0.16, 0).rotated(Vector3.UP, TAU * i / 5.0)
		out.add_child(spike)
	return out


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := shape(EnvMaterials.flat(UiStyle.AQUA, UiStyle.AQUA, 1.4))
	c.scale = Vector3.ONE * 0.8
	add_child(c)
	_process(0.0)


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(who):
		return
	position.y = who.form.body_height + 0.35 + 0.04 * sin(_t * 2.2)
	rotation.y = _t * 1.5
	visible = who.wager_relics.crown_t > 2.0 or fmod(_t, 0.3) < 0.2


func knock_off() -> void:
	set_process(false)
	visible = true
	if not is_inside_tree():
		queue_free()
		return
	var host := who.get_parent()
	if host != null:
		reparent(host)
	Sfx.play("finish_ricochet", global_position, -6.0, 1.3, true)
	var fly := who.forward() * -1.4
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "global_position", global_position + fly + Vector3(0, 0.6, 0), 0.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", rotation + Vector3(5.0, 3.0, 4.0), 0.65)
	tw.tween_property(self, "global_position", global_position + fly * 1.8 + Vector3(0, -1.6, 0), 0.45).set_delay(0.2).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.2).set_delay(0.45)
	tw.chain().tween_callback(queue_free)
