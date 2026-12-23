extends SceneTree
## The sieges' models in the game's outdoor light (steps 413-415).
##   render.sh screenshot_siege <view> out.png [prim]
##        heart, heart_open (guarded / its crown open; arg `blight`: region 2's), core, core_open (region 3's), lockdown (its pieces), loot,
##        field[:gloamfen|:aetherworks]:<lane> (that lane's maw in the real field).
## Views: wards (rows: tier 1, tier 2, both forks), ward:<id> (one ward's states, close), choke.
## `prim` draws the primitives they replaced (before / after).

var view := "wards"
var out_path := "user://siege.png"
var frames := 0
var shot_at := 40
var blight := false
var rising: RotHeart
var holder: Node3D
var cam: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	view = args[0] if args.size() > 0 else view
	out_path = args[1] if args.size() > 1 else out_path
	SiegeKit.use_art = not args.has("prim")
	blight = args.has("blight")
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


	elif view in ["heart", "heart_open", "core", "core_open"]:
		var h := RotHeart.new()
		h.blight = blight
		h.core = view.begins_with("core")
		h.setup(Vector3.ZERO, 5, Enums.Mode.NORMAL, 5)
		holder.add_child(h)
		h.stage = RotHeart.Stage.OPEN if view.ends_with("open") else RotHeart.Stage.GUARDED
		h._timer = 100.0
		h._gap = 100.0
		h._runner_cd = 100.0
		shot_at = 100000
		rising = h
		_look(Vector3(6.5, 9.5, 12.5), Vector3(0, 1.8, 0))
	elif view == "loot":   # sap pods and the two caches (a leaked lane's, a clean one's)
		for i in 2:
			var c := RotCache.new()
			c.clean = i == 1
			c.position = Vector3(1.4 + i * 3.6, 0, 0)
			holder.add_child(c)
			var sp := SapPod.new()
			sp.position = Vector3(-4.6 + i * 2.8, 0, 0.3 * i)
			holder.add_child(sp)
		_look(Vector3(0.4, 6.0, 8.0), Vector3(0.4, 0.4, 0))
	elif view == "lockdown":   # region 3's pieces side by side: a pod falling and down, the fence up, its switch, the coil, a cache
		var s := GateSiege.new()
		s.set_process(false)
		holder.add_child(s)
		s._pod_mesh(Vector3(-6.4, 0, 0)).position.y = 1.4
		var down := s._pod_mesh(Vector3(-2.2, 0, 0.6))
		down.position.y = 0.0
		s._open_pod(down)
		var f := LaneFence.new()
		f.setup(0, Vector3(4.6, 0, -1.6), Vector3.BACK)
		holder.add_child(f)
		f.raise()
		var sw := FenceSwitch.new()
		sw.fence = f
		sw.position = Vector3(1.6, 0, 1.8)
		holder.add_child(sw)
		var h := RotHeart.new()
		h.setup(Vector3(200, 0, 0), 5, Enums.Mode.NORMAL, 5)
		var coil := RotSac.new()
		coil.art_key = "door_core/coil"
		coil.setup(h, 100.0, 5)
		h.free()   # it only lent the coil its stats
		coil.heart = null
		coil.position = Vector3(4.6, 0, 1.8)
		holder.add_child(coil)
		var c := RotCache.new()
		c.lab = true
		c.position = Vector3(7.6, 0, 1.8)
		holder.add_child(c)
		var sp := SapPod.new()
		sp.lab = true
		sp.position = Vector3(10.4, 0, 1.8)
		holder.add_child(sp)
		_look(Vector3(2.0, 11.0, 15.0), Vector3(2.0, 0.8, 0))
	elif view.begins_with("field"):   # the real field: field[:gloamfen|aetherworks][:lane index]
		var f: FieldArea = GloamfenField.new() if view.contains("gloamfen") else (AetherworksField.new() if view.contains("aetherworks") else SaltmereFlats.new())
		f.rng.seed = 7
		f.build()
		holder.add_child(f)
		var s: GateSiege = f.siege
		s.wave = 1
		s.state = GateSiege.State.HEART   # every lane lit
		s.set_process(false)
		s._t = 0.2
		s._animate_lanes()
		var li := int(view.get_slice(":", view.get_slice_count(":") - 1))
		var at := s.maws[li]
		var on := s.lanes[li].point_at(9.0)
		shot_at = 60
		_look(at.lerp(on, 0.5) + Vector3(0, 15, 13), at.lerp(on, 0.5))


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		_build()
	if rising != null and rising.body_mesh.position.y > 1.599:   # it has come up: give its petals a moment
		shot_at = frames + 200
		rising = null
	if frames == shot_at:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		quit()
	return false
