extends SceneTree
## The Rotbloom Heart close up (B5 part 2): guarded, then open.
##   render.sh screenshot_heart out.png   (writes out.png and out_open.png)

var heart: RotHeart
var frames := 0
var shot1 := 0
var out_path := "user://heart.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	var root3 := Node3D.new()
	root.add_child(root3)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	ground.mesh = pl
	ground.material_override = EnvMaterials.flat(Color(0.25, 0.3, 0.15))
	root3.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -40, 0)
	sun.light_color = Color(1.0, 0.88, 0.7)
	sun.shadow_enabled = true
	root3.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.55, 0.65)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.6, 0.75)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	heart = RotHeart.new()
	heart.setup(Vector3.ZERO, 3, Enums.Mode.NORMAL, 5)
	root3.add_child(heart)
	var cam := Camera3D.new()
	root3.add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(8, 4.5, 9), Vector3(0, 2.0, 0))


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		heart.stage = RotHeart.Stage.GUARDED
	if shot1 == 0 and heart.body_mesh.position.y > 1.59:
		shot1 = frames + 20
	if shot1 > 0 and frames == shot1:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		heart.stage = RotHeart.Stage.OPEN
		heart._timer = 100.0
	if shot1 > 0 and frames == shot1 + 150:
		root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_open.png"))
		quit()
	return false
