extends SceneTree
## Step 628 (PLAN-environments): the same sixteen places of Saltmere, photographed the same way every time, with what each
## picture draws. Take a set before a look change and one after; the dice are fixed, so only the change differs.
##   tools/sh/render.sh saltmere_tour <outdir, absolute> [name,name,..]      (default: all; about 10 s a picture)
## LOOK=old draws the field as it was before step 628. LOOK=check builds its batches whole, then cuts them in squares while the world stands still, and prints how many pixels changed (none may).
## FIELD=<region id> does the same in another field: spots p0,p1.. (its packs, seen wide), or by cell x23_35 (as you play it),
## w23_35 (wide), e23_35 (beside two enemies), r23_35 (red warnings).
## `warn` draws four red warnings on the first meadow: circle, line, cone and two that overlap.
## The counts are printed as SHOT lines in .logs/render_saltmere_tour.log.
const SPOTS := {   # name: [column, row, metres back, pitch, yaw]
	"arrival": [22, 37, 14.0, 55.0, 0.0], "canyon": [22, 33, 14.0, 55.0, 0.0], "meadow": [19, 31, 14.0, 55.0, 0.0],
	"chasm": [15, 31, 14.0, 55.0, 0.0], "marsh": [9, 25, 14.0, 55.0, 0.0], "bank_west": [16, 21, 14.0, 55.0, 0.0],
	"bank_east": [33, 21, 14.0, 55.0, 0.0], "bridge": [39, 19, 14.0, 55.0, 0.0], "north": [31, 14, 14.0, 55.0, 0.0],
	"lake": [12, 11, 14.0, 55.0, 0.0], "pass": [12, 5, 14.0, 55.0, 0.0], "yard": [22, 3, 14.0, 55.0, 0.0],
	"wide_south": [18, 31, 48.0, 38.0, 0.0], "wide_bank": [30, 21, 48.0, 38.0, 25.0], "wide_north": [24, 13, 48.0, 38.0, 0.0],
	"grove": [24, 32, 14.0, 55.0, 0.0], "clifftop": [18, 31, 26.0, 40.0, 0.0], "shore": [8, 19, 14.0, 55.0, 0.0],
	"enemy": [22, 33, 7.5, 40.0, 0.0], "warn": [18, 31, 14.0, 55.0, 0.0],
}
const SEED := 628
const SETTLE := 8     # frames with nothing drawn: a software renderer runs these many times faster
const DRAW := 5       # frames drawn before the picture (shadows and counts are a frame or two behind)

var arena: Node
var out := ""
var names: PackedStringArray
var i := -1
var n := 0
var extra: Array[Node] = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	names = a[1].split(",") if a.size() > 1 else PackedStringArray(SPOTS.keys())
	Sim.repeat(SEED)
	FieldArea.cut_batches = OS.get_environment("LOOK") != "check"
	FieldArea.rich_look = OS.get_environment("LOOK") == ""
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	root.add_child(arena)
	root.disable_3d = true


func _process(delta: float) -> bool:
	Sim.advance(delta)
	n += 1
	if i < 0:
		if n == 1:
			var def := RegionDef.by_id(StringName(OS.get_environment("FIELD")) if OS.get_environment("FIELD") != "" else SaltmereFlats.ID)
			if def.unlock_after != &"":     # open the way there (no save)
				arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}
			arena.travel_to_region(arena.player, def.id)
		elif is_instance_valid(arena.field):
			_next()
		return false
	arena.player.hp = arena.player.max_hp
	if n == SETTLE:
		if names[i] == "warn" or (names[i][0] == "r" and names[i].contains("_")):   # placed as the world stops, three quarters full
			_warnings(arena.player.global_position)
			for t: AttackTelegraph in extra:
				t._process(0.72)
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		Engine.time_scale = 0.0
		root.disable_3d = false
	if n < SETTLE + DRAW:
		return false
	var v := root.get_viewport_rid()
	var got := []
	for ty in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		got.append(RenderingServer.viewport_get_render_info(v, ty, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		got.append(RenderingServer.viewport_get_render_info(v, ty, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	print("SHOT %-11s seen %4d draws %4dk tris, shadows %4d draws %4dk tris, all %4d draws %4dk tris" % [names[i],
		got[0], got[1] / 1000, got[2], got[3] / 1000, got[0] + got[2], (got[1] + got[3]) / 1000])
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, names[i]])
	if OS.get_environment("LOOK") == "check":
		if _whole == null:
			_whole = img
			img.save_png("%s/%s_whole.png" % [out, names[i]])
			_cut(true)
			n = SETTLE
			return false
		var a := _whole.get_data()
		var b := img.get_data()
		var off := 0
		var most := 0
		for k in a.size():
			if a[k] != b[k]:
				off += 1
				most = maxi(most, absi(a[k] - b[k]))
		print("CHECK %s: %d of %d colour bytes changed, by %d of 255 at most" % [names[i], off, a.size(), most])
		_whole = null
		_cut(false)
	arena.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 1.0
	root.disable_3d = true
	_next()
	return false


var _whole: Image = null
var _parts: Array[Node] = []
var _wholes: Array[Node] = []


## The field's batches in squares (true) or whole again.
func _cut(on: bool) -> void:
	for p in _parts:
		p.queue_free()
	_parts.clear()
	if _wholes.is_empty():
		_wholes.assign(arena.field.get_children().filter(func(c): return c is MultiMeshInstance3D and c.has_meta(&"batch")))
	for w: MultiMeshInstance3D in _wholes:
		w.visible = not on
		if not on:
			continue
		var mm := w.multimesh
		var e := {"mesh": mm.mesh, "mat": w.material_override, "xf": [], "col": []}
		for k in mm.instance_count:
			e.xf.append(mm.get_instance_transform(k))
			e.col.append(mm.get_instance_color(k).linear_to_srgb() if mm.use_colors else Color.WHITE)
		FieldArea.cut_batches = true
		for q: Dictionary in arena.field._squares(e):
			var had: int = arena.field.get_child_count()
			arena.field._flush_batch("", q)
			var made: MultiMeshInstance3D = arena.field.get_child(had)
			made.cast_shadow = w.cast_shadow
			made.transform = w.transform
			_parts.append(made)


func _next() -> void:
	i += 1
	n = 0
	for e in extra:
		if is_instance_valid(e):
			e.queue_free()
	extra.clear()
	if i >= names.size():
		print("VRAM textures %.1f MB, meshes %.1f MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0])
		OS.kill(OS.get_process_id())   # the pictures are saved; closing the software renderer down can hang for minutes
		return
	var s: Array = SPOTS.get(names[i], [])
	if s.is_empty():     # another field: `p0`, `p1`.. are its packs, seen wide
		if names[i].contains("_"):     # any cell of any field: `x23_35` as you play it, `w23_35` wide, `e` with two enemies, `r` with warnings
			var at_cell := names[i].substr(1).split("_")
			s = [int(at_cell[0]), int(at_cell[1])] + {"x": [14.0, 55.0, 0.0], "r": [14.0, 55.0, 0.0], "w": [48.0, 38.0, 0.0], "e": [7.5, 40.0, 0.0]}[names[i][0]]
		else:
			var c: Vector2i = arena.field.layout.find("p")[int(names[i].substr(1))]
			s = [c.x, c.y, 48.0, 38.0, 0.0]
	var at: Vector3 = arena.field.layout.center(s[0], s[1])
	var rig: CameraRig = arena.rig
	arena.player.global_position = at + Vector3(0, 0.1, 0)
	rig.distance = s[2]
	rig.pitch_degrees = s[3]
	rig.yaw = deg_to_rad(s[4])
	rig.global_position = arena.player.global_position
	rig._current_distance = s[2]
	arena.apply_look(1.0)
	arena.hud.visible = false
	for e in get_nodes_in_group("enemies"):   # the packs stand still, so nothing walks into the picture
		e.process_mode = Node.PROCESS_MODE_DISABLED
	if names[i] == "enemy" or (names[i][0] == "e" and names[i].contains("_")):
		for k in 2:
			var e: Enemy = arena.spawn_test_enemy(["Rustcarapace", "Gristlehop"][k], 0)
			e.global_position = at + Vector3(-2.4 + k * 4.8, 0.1, -0.6)
			extra.append(e)


func _warnings(at: Vector3) -> void:
	extra.append(AttackTelegraph.circle(arena, at + Vector3(-6, 0, -3), 2.0, 1.0))
	extra.append(AttackTelegraph.line(arena, at + Vector3(-7, 0, 2.6), Vector3.RIGHT, 9.0, 1.6, 1.0))
	extra.append(AttackTelegraph.cone(arena, at + Vector3(1.5, 0, -1), Vector3.FORWARD, 4.5, 90.0, 1.0))
	extra.append(AttackTelegraph.circle(arena, at + Vector3(5.5, 0, 1.0), 2.0, 1.0))
	extra.append(AttackTelegraph.circle(arena, at + Vector3(7.5, 0, -0.5), 2.4, 1.0))
