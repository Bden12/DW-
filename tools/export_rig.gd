extends SceneTree
## Writes each creature's joints (the pivots CreatureModel animates) to JSON for the Blender
## build script (tools/blender/build_creatures.py), so the meshes it makes sit on the same rig.
##   godot --headless --path . --script res://tools/export_rig.gd -- <out.json>
## Each joint: name (ModelLibrary.joint_names), parent joint name ("" = the model), and its
## transform in model space at rest (origin + basis columns), plus the procedural parts under
## it (shape, model-space transform, material slot) as a reference for the modelling.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "res://art/creatures/rig.json"
	ModelLibrary.use_art = false
	var all := {}
	for id in ModelLibrary.IDS + ModelLibrary.NPC_IDS:
		var inf: Array = load("res://tools/model_sheet.gd").info(id)
		var m := ModelLibrary.build(id, inf[1], inf[2])
		var joints := []
		var names := ModelLibrary.joint_names(m)
		for n: Node3D in names:
			var par := n.get_parent()
			while par != m and not names.has(par):
				par = par.get_parent()
			joints.append({
				"name": names[n],
				"parent": "" if par == m else names[par],
				"xform": _xf(ModelLibrary.rest_in_model(n, m)),
			})
		var parts := []
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var owner_joint := ""
			var p := mi.get_parent()
			while p != m:
				if names.has(p):
					owner_joint = names[p]
					break
				p = p.get_parent()
			var mat := mi.material_override
			parts.append({"joint": owner_joint, "mesh": mi.mesh.get_class(), "slot": mat.resource_name if mat else "",
				"xform": _xf(ModelLibrary.rest_in_model(mi, m))})
		var colors := {}
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var sm := mi.material_override as StandardMaterial3D
			if sm and sm.resource_name != "" and not colors.has(sm.resource_name):
				var c := sm.albedo_color.srgb_to_linear()
				colors[sm.resource_name] = [c.r, c.g, c.b, 1.0]
		var anchors := {}
		for hn in ["hand_r", "hand_l"]:
			var hnode := m.find_child(hn, true, false) as Node3D
			if hnode:
				anchors[hn] = _xf(ModelLibrary.rest_in_model(hnode, m))
		all[String(id)] = {"height": inf[0], "gait": m.gait, "flyer": m.flyer, "joints": joints,
			"anchors": anchors, "colors": colors, "parts": parts}
		m.free()
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "  "))
	print("rig written: ", out)
	quit()


static func _xf(t: Transform3D) -> Array:
	return [t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.y, t.basis.x.z,
		t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z]
