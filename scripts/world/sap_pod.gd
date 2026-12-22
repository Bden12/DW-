class_name SapPod
extends Interactable
## A swollen pod of the Rotbloom's sap (GDD 19): gather it for sap. A small cluster stands by the
## gate to give the starting sap, and one grows along each lane between waves.

var amount := 15
var gathered := false
## Region 3: the lab's sap stands bottled in a rack.
var lab := false
var on_gather := Callable()


func _ready() -> void:
	talk_range = 2.2
	var model := SiegeKit.place(self, "sap_pod/jars" if lab else "sap_pod/pod")
	if model != null:
		model.rotation.y = position.x * 1.7 + position.z   # a cluster's pods each stand their own way
		return
	var skin := EnvMaterials.flat(Color(0.35, 0.5, 0.16), Color(0.5, 0.8, 0.2), 0.5, 0.5)
	for i in 3:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5 - 0.1 * i
		s.height = s.radius * 2.0
		m.mesh = s
		m.material_override = skin
		var a := TAU * i / 3.0
		m.position = Vector3(cos(a), 0, sin(a)) * 0.45 + Vector3(0, s.radius, 0)
		add_child(m)


func prompt() -> String:
	return "gather the sap" if not gathered else ""


func interact(p: PlayerController) -> void:
	if gathered:
		return
	gathered = true
	enabled = false
	if on_gather.is_valid():
		on_gather.call(amount)
	p.popup_text("+%d sap" % amount, Color(0.62, 0.92, 0.3))
	used.emit(p)
	queue_free()


func map_icon() -> String:
	return ""
