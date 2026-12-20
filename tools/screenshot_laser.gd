extends SceneTree
## Renders one gate laser on a bare floor at a chosen moment of its cycle (B5 laser telegraph before/after).
##   tools/sh/render.sh screenshot_laser out.png <warn_fraction|live>   e.g. 0.5, 0.95 or live

var frames := 0
var out_path := "user://laser.png"
var what := "0.5"
var gate: LaserHazard
var t_set := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		what = args[1]
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.22, 0.24, 0.26)
	floor_mesh.material_override = fm
	root.add_child(floor_mesh)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	root.add_child(sun)
	var g := LaserHazard.gate(Vector3(0, 0, 0), PI * 0.5, 8.0)
	root.add_child(g)
	var t := g.gate_dead() + (GATE_LIVE_AT if what == "live" else GATE_WARN_FRAC * float(what) * LaserHazard.GATE_WARN)
	gate = g
	t_set = t
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(5, 6, 6), Vector3(0, 0.3, 0))


const GATE_LIVE_AT := LaserHazard.GATE_WARN + 0.2
const GATE_WARN_FRAC := 1.0


func _process(_delta: float) -> bool:
	frames += 1
	gate._t = t_set   # physics ticks keep moving it: pin the moment before every frame is drawn
	gate.advance(0.0)
	gate._animate(0.0)
	if frames == 8:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return false
