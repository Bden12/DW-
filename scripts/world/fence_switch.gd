class_name FenceSwitch
extends Interactable
## A lane's security switch in the Lockdown Siege (R3-10, step 230): a console beside the lane that raises its
## `LaneFence`. Amber when ready, dim while the fence is up or recharging.

var fence: LaneFence
var _lamp: StandardMaterial3D


func _ready() -> void:
	talk_range = 2.8
	_lamp = EnvMaterials.flat(Color(0.5, 0.35, 0.1), LaneFence.BEAM, 1.6).duplicate()
	if SiegeKit.place(self, "fence_switch/base") != null:
		SiegeKit.place(self, "fence_switch/lamp", SiegeKit.AMBER, false).material_override = _lamp
		if fence != null:   # it faces its lane
			var d := fence.position - position
			rotation.y = atan2(d.x, d.z)
		return
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 1.1, 0.7)
	base.mesh = bm
	base.material_override = EnvMaterials.flat(Color(0.3, 0.36, 0.33))
	base.position.y = 0.55
	add_child(base)
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	lamp.mesh = sm
	lamp.material_override = _lamp
	lamp.position = Vector3(0, 1.3, 0)
	add_child(lamp)


func _process(_delta: float) -> void:
	if _lamp and fence:
		_lamp.emission_energy_multiplier = 1.8 if fence.ready_to_raise() else 0.2


func prompt() -> String:
	if fence == null:
		return ""
	if fence.ready_to_raise():
		return "raise the lane %d fence (holds walkers %d s)" % [fence.lane_i + 1, int(LaneFence.HOLD_TIME)]
	return "lane %d fence: %s" % [fence.lane_i + 1, fence.status()]


func interact(p: PlayerController) -> void:
	if fence != null and fence.raise():
		p.popup_text("Fence up", Color(1.0, 0.8, 0.4))
	used.emit(p)
