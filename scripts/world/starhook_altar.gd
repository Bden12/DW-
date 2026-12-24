class_name StarhookAltar
extends Interactable
## Where the Starhook is won (step 321, plan row R4-13): a pedestal at the trial's door. Taking the hook puts it on
## the Tool action (PlayerProgress.grant_tool); the three rooms beyond teach it.
signal taken(player: PlayerController)


func _ready() -> void:
	var stone := EnvMaterials.flat(Color(0.8, 0.79, 0.74))
	var base := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.7
	c.bottom_radius = 0.9
	c.height = 1.1
	base.mesh = c
	base.material_override = stone
	base.position.y = 0.55
	add_child(base)
	var hook := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.18
	t.outer_radius = 0.36
	hook.mesh = t
	hook.material_override = EnvMaterials.flat(Color(0.5, 0.7, 0.85), Color(0.6, 0.85, 1.0), 1.4, 0.3)
	hook.position.y = 1.6
	hook.name = "Hook"
	add_child(hook)
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.9, 1.0)
	light.light_energy = 1.0
	light.omni_range = 5.0
	light.position.y = 1.6
	add_child(light)
	label(self, "Starhook altar", Color(0.75, 0.92, 1.0), 2.6, 44)


func _owned(p: PlayerController) -> bool:
	return p != null and p.progress != null and p.progress.owns_tool(ToolItem.STARHOOK)


func prompt() -> String:
	return "take the Starhook"


func interact(p: PlayerController) -> void:
	if p == null or p.progress == null:
		return
	if _owned(p):
		p.notify.emit("The Starhook is already yours. The three rooms beyond teach it: zip, chain, pull.")
		return
	p.progress.grant_tool(ToolItem.STARHOOK)
	p.notify.emit("You take the Starhook! Press %s to zip to a star anchor ahead of you; tap again while hanging to chain. The trial rooms beyond teach the rest." % PlayerInput.prompt("tool"))
	var h := get_node_or_null("Hook")
	if h:
		h.visible = false
	taken.emit(p)
	used.emit(p)
