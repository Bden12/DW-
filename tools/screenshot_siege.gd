extends SceneTree
## The sieges' models in the game's outdoor light (steps 413-415).
##   render.sh screenshot_siege <view> out.png [prim]
## Views: wards (rows: tier 1, tier 2, both forks), ward:<id> (one ward's states, close), choke.
## `prim` draws the primitives they replaced (before / after).

var view := "wards"
var out_path := "user://siege.png"
var frames := 0
var holder: Node3D
var cam: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	view = args[0] if args.size() > 0 else view
	out_path = args[1] if args.size() > 1 else out_path
	SiegeKit.use_art = not args.has("prim")
	holder = Node3D.new()
	root.add_child(holder)
	var look := WorldLook.build(holder)
	WorldLook.apply(look.env, look.sun, 1.0)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(120, 120)
	ground.mesh = pl
	ground.material_override = EnvMaterials.flat(Color(0.3, 0.33, 0.18))
	holder.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 40.0
	holder.add_child(cam)
	cam.current = true


func _look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func _ward(id: StringName, tier: int, fork: StringName, at: Vector3) -> Ward:
	var pl := WardPlinth.new()
	pl.position = at
	holder.add_child(pl)
	var w := Ward.new()
	w.id = id
	w.tier = tier
	w.fork = fork
	w.position = at + Vector3(0, 0.25, 0)
	holder.add_child(w)
	return w


func _states(id: StringName) -> Array:
	var f := WardDef.forks(id).keys()
	return [[1, &""], [2, &""], [3, f[0]], [3, f[1]]]


func _build() -> void:
	if view == "wards" or view == "choke":
		for x in WardDef.ORDER.size():
			var st := _states(WardDef.ORDER[x])
			for z in (4 if view == "wards" else 1):
				var w := _ward(WardDef.ORDER[x], st[z][0], st[z][1], Vector3((x - 2.5) * 4.6, 0, (z - 1.5) * 4.8))
				if view == "choke":
					w.choke(5.0)
		_look(Vector3(0, 21, 21), Vector3(0, 0, 0.6))
		if view == "choke":
			_look(Vector3(0, 9, 5), Vector3(0, 0.5, -7.2))
	elif view.begins_with("ward:"):
		var id := StringName(view.get_slice(":", 1))
		var st := _states(id)
		for i in 4:
			_ward(id, st[i][0], st[i][1], Vector3((i - 1.5) * 4.4, 0, 0))
		_look(Vector3(0, 8.0, 13.5), Vector3(0, 1.3, 0))


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		_build()
	if frames == 40:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		quit()
	return false
