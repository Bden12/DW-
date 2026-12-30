extends "res://tools/benchmark.gd"
## Step 622: what the sun's shadows cost and whether a change shows. Loads a benchmark scenario, lets it settle, stops time, and then
## draws the very same frame with things switched: draw calls and triangles of the shadow passes, and a picture of each.
##   $GODOT --path . --rendering-driver vulkan --resolution 1600x900 --script res://tools/shadow_view.gd -- <scenario>[,..] out=<dir> [vary=who|shapes|find] [frames=<n to settle, 60>]
## vary=who (default): who casts them (everything, no creatures, no scenery in MultiMeshes, no other scenery, none).
## vary=shapes: with and without ModelLibrary's shadow shapes, and a second "with" to show how much two frames differ by themselves.

var _dir := "/tmp"
var _vary := "who"
var _step := -1
var _n := 0
var _off_now: Array = []


func _initialize() -> void:
	super._initialize()
	sample_frames = 1 << 30
	warmup = 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_dir = a.substr(4)
		elif a.begins_with("vary="):
			_vary = a.substr(5)
		elif a.begins_with("frames="):
			warmup = int(a.substr(7))
			sample_frames = 1 << 30


func _process(delta: float) -> bool:
	if _step < 0:
		super._process(delta)
		root.disable_3d = true      # nothing to look at yet: a software renderer settles many times faster
		arena.rig.yaw = 0.0
		if _f == SETTLE + warmup:
			Engine.time_scale = 0.0
			arena.process_mode = Node.PROCESS_MODE_DISABLED
			root.disable_3d = false
			_step = 0
			_n = 0
			_switch(0)
		return false
	_n += 1
	if _n < 5:
		return false
	_read(_step)
	_step += 1
	_n = 0
	if _step >= _names().size():
		_switch(-1)
		arena.process_mode = Node.PROCESS_MODE_INHERIT
		Engine.time_scale = 1.0
		_step = -1
		_i += 1
		_f = 0
		if _i >= scenarios.size():
			OS.kill(OS.get_process_id())   # the pictures are saved; closing the software renderer down can hang for minutes
		return false
	_switch(_step)
	return false


## vary=find: which kinds (a creature's id, or the script that built the thing) draw other triangles through their shapes than by themselves.
var _groups := {}

func _group_all() -> void:
	_groups.clear()
	for s in root.find_children("*", "GeometryInstance3D", true, false):
		if not s is ShadowShape:
			continue
		var key := "?"
		var p: Node = s.get_parent()
		while p:
			if p is CreatureModel:
				key = "creature %s" % (p as CreatureModel).id
				break
			if key == "?" and p.get_script():
				key = (p.get_script() as Script).resource_path.get_file()
			p = p.get_parent()
		_groups.get_or_add(key, []).append(s)


func _names() -> Array:
	if _vary == "find":
		if _groups.is_empty():
			_group_all()
		return ["shapes"] + _groups.keys()
	return ["all", "no creatures", "no multimeshes", "no other scenery", "none"] if _vary == "who" else ["shapes", "old", "shapes again"]


func _switch(which: int) -> void:
	for g in _off_now:
		if is_instance_valid(g[0]):
			g[0].cast_shadow = g[1]
	_off_now.clear()
	if _vary == "find":
		ShadowShape.show_all(root, true)
		if which > 0:
			for s in _groups[_names()[which]]:
				ShadowShape.swap(s, false)
		return
	if _vary == "shapes":
		ShadowShape.show_all(root, which != 1)
		return
	if which <= 0:
		return
	for g: GeometryInstance3D in arena.find_children("*", "GeometryInstance3D", true, false):
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var kind := 3
		var p: Node = g
		while p and p != arena:
			if p is CreatureModel:
				kind = 1
				break
			p = p.get_parent()
		if kind != 1 and g is MultiMeshInstance3D:
			kind = 2
		if which == 4 or which == kind:
			_off_now.append([g, g.cast_shadow])
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _read(which: int) -> void:
	var v := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var sh := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	var dc := RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	var pr := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	print("SHADOW %-12s %-18s seen %5d draws %7d tris | shadows %5d draws %7d tris" % [scenarios[_i], _names()[which],
		RenderingServer.viewport_get_render_info(_vp_rid, v, dc), RenderingServer.viewport_get_render_info(_vp_rid, v, pr),
		RenderingServer.viewport_get_render_info(_vp_rid, sh, dc), RenderingServer.viewport_get_render_info(_vp_rid, sh, pr)])
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if _vary != "find":
		img.save_png(_dir.path_join("%s_%s.png" % [scenarios[_i], String(_names()[which]).replace(" ", "_")]))
