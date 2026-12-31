extends SceneTree
## Step 654 (plan row BL5): the studio half of the Solarch design sheet: black shapes and a few poses of each take. Not production.
##   RES=640x360 tools/sh/render.sh solarch_takes <dir> <glb dir>   (glb dir: what concepts/solarch_takes.py wrote)

const TAKES := ["now", "a", "b", "c"]
const COLOURS := {"belly": Color("c4b48c"), "accent": Color("c48b26"), "main": Color("ac7c30"), "dark": Color("3a2812"), "metal": Color("c8943a")}
const VIEW := Vector3(0, 1.28, 1)        # the court camera looks down at about 52 degrees
const POSES := [["whole", "", 0.0, 215.0], ["roar", "so_roar", 0.8, 215.0, 1.6], ["pounce", "so_leap", 0.35, 235.0, 0.7], ["behind", "", 0.0, 20.0], ["pant", "so_pant", 1.2, 215.0, 2.5]]
const FLOOR := Color("adaeb4")
const DT := 1.0 / 60.0

var vp: SubViewport
var stage: Node3D
var cam: Camera3D
var bg: Environment
var out_dir := ""


## A take as the game would dress it: the Solarch's own rig and materials, the take's meshes and colours.
static func build(take: String, dir: String) -> CreatureModel:
	var row := SliceContent.enemy_data("Solarch")
	if take == "now":
		return ModelLibrary.build(&"solarch", row.color, row.element)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file("%s/take_%s.glb" % [dir, take], st) != OK:
		push_error("no take " + take)
	var packed := PackedScene.new()
	packed.pack(doc.generate_scene(st))
	var m := CreatureModel.new()
	m.id = &"solarch"
	var b := ModelLibrary.new()
	b._begin(m, row.color, row.element)
	b._r_solarch()
	b._dress(packed)
	b._hide(&"solarch")
	for slot in COLOURS:
		var c: Color = (COLOURS[slot] as Color).srgb_to_linear() * (1.0 / ModelLibrary.HIDE_HEADROOM)
		(b.get(slot) as StandardMaterial3D).albedo_color = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)).linear_to_srgb()
	(b.metal as StandardMaterial3D).metallic = 0.4
	return m


static func break_mane(m: Node, broken: bool) -> void:
	for n in m.find_children("*mane*", "", true, false):
		(n as Node3D).visible = not broken


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	vp = SubViewport.new()
	vp.size = Vector2i(300, 300)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env := WorldEnvironment.new()
	bg = Environment.new()
	env.environment = bg
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = FLOOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.88)
	env.environment.ambient_light_energy = 0.6
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -40, 0)
	sun.light_energy = 1.2
	stage.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	cam.current = true
	_run(args[1])


func _run(dir: String) -> void:
	for i in 10:
		await process_frame
	for take in TAKES:
		for p in POSES:
			await _shot(build(take, dir), p, VIEW, false, "%s_%s" % [take, p[0]])
		await _shot(build(take, dir), POSES[0], VIEW, true, "%s_sil_game" % take)
		await _shot(build(take, dir), ["", "", 0.0, 90.0], Vector3(0, 0.05, 1), true, "%s_sil_side" % take)
	var g := SliceContent.enemy_data("Dawn Lion")
	for v in [["game", 215.0, VIEW], ["side", 90.0, Vector3(0, 0.05, 1)]]:
		await _shot(ModelLibrary.build(&"dawn_lion", g.color, g.element), ["", "", 0.0, v[1]], v[2], true, "guard_sil_" + v[0])
	quit()


func _shot(m: CreatureModel, pose: Array, from: Vector3, black: bool, path: String) -> void:
	var stand := Node3D.new()              # the model sets its own turn, so what carries it is turned
	stand.rotation.y = deg_to_rad(pose[3])
	stand.add_child(m)
	stage.add_child(stand)
	m.set_process(false)
	for i in 30:
		m._process(DT)
	if pose[1] != "":
		m.trigger(pose[1], pose[4])
		for i in int(float(pose[2]) / DT):
			m._process(DT)
	if black:
		break_mane(m, true)
	cam.size = 3.9
	bg.background_color = Color.MAGENTA if black else FLOOR
	cam.position = Vector3(0, 1.1, 0) + from.normalized() * 20.0
	cam.look_at(Vector3(0, 1.1, 0))
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if black:
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				img.set_pixel(x, y, Color.WHITE if c.r > 0.7 and c.b > 0.7 and c.g < 0.4 else Color.BLACK)
	img.save_png("%s/%s.png" % [out_dir, path])
	stand.queue_free()
	await process_frame
