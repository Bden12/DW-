extends SceneTree
## Renders the Lantern Deep's first segment from the game camera (step 402, GDD 20):
##   tools/sh/render.sh screenshot_deep out.png [view]        view: arrive gallery cavern hush stead dock over
##   FRAMES=<dir> SECONDS=8 ... also saves the walk as numbered frames, 30 per second of game time (for a clip; run Godot with --fixed-fps 30).
##   BIOME=crystal ... dresses it as another biome (step 422: workings crystal fossil).
##   view haz1, haz2...: the cave's hazards one by one, caught warning (POSE=idle|warn|lying).
##   SEED=12 DEPTH=1 ... a generated cave (step 408) instead of the hand-made one. Two more views for those: stop1, stop2...
##   (the beetle halted there) and plan (straight down on the whole map with the dark lifted).
## Stage only: the segment, the beetle, a player's model and a few things in the dark. No game scene, no save.

## view: [metres along the road, player offset from the beetle (right, behind), camera distance, [enemy, offset from the beetle]]
const VIEWS := {
	"arrive": [7.0, Vector2(2.6, 2.0), 14.0, []],
	"gallery": [20.0, Vector2(-2.8, 1.0), 14.0, [["Gristlehop", Vector3(-9.6, 0, 1.0)]]],
	"cavern": [33.0, Vector2(-3.4, 1.0), 16.0, [["Siltmaw", Vector3(-11.0, 0, -1.0)], ["Gristlehop", Vector3(-9.6, 0, 3.4)]]],
	"hush": [38.0, Vector2(-7.6, 9.6), 15.0, [["Gristlehop", Vector3(-13.0, 0, 6.0)], ["Rustcarapace", Vector3(-14.5, 0, 10.5)], ["Siltmaw", Vector3(-9.0, 0, 13.0)]]],
	"stead": [999.0, Vector2(3.4, 1.2), 17.0, [["Gristlehop", Vector3(-6.4, 0, 3.0)], ["Rustcarapace", Vector3(6.4, 0, -3.4)], ["Hexlantern", Vector3(-5.6, 0, -6.0)]]],
	"dock": [-10.5, Vector2(-3.3, 3.9), 16.0, [["Rustcarapace", Vector3(8.0, 0, -9.0)]]],
	"over": [33.0, Vector2(-3.4, 1.0), 64.0, []],
}

## The stand-in player: its model reads this speed for its steps.
class Walker extends Node3D:
	var velocity := Vector3.ZERO

var out_path := "user://deep.png"
var view := "gallery"
var seg: DeepSegment
var rig: CameraRig
var hero: Node3D
var frames := 0
var gpu: Array[float] = []
var clip_dir := ""
var clip_n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		view = args[1]
	clip_dir = OS.get_environment("FRAMES")
	if clip_dir != "":
		DirAccess.make_dir_recursive_absolute(clip_dir)


## On the first frame, once the tree runs `_ready` as nodes are added.
func _build() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var look := WorldLook.build(stage)
	WorldLook.apply(look.env, look.sun, 0.0)
	var deep := maxi(int(OS.get_environment("DEPTH")), 1)
	var biome := StringName(OS.get_environment("BIOME")) if OS.get_environment("BIOME") != "" else DeepBiome.at(deep)
	WorldLook.apply_deep(look.env, look.sun, biome)
	var t0 := Time.get_ticks_msec()
	seg = DeepSegment.new()
	seg.biome = biome
	if OS.get_environment("SEED") != "":
		seg.map = DeepMap.make(int(OS.get_environment("SEED")), deep, StringName(OS.get_environment("KIND")))
	stage.add_child(seg)
	for h in seg.hazards if not view.begins_with("warden") else []:
		for n in DeepHazards.build(h):
			seg.add_child(n)
			var pose := OS.get_environment("POSE") if OS.get_environment("POSE") != "" else "warn"
			if n is DeepFall:
				n.pose(pose, 0.8)
			elif pose != "live":
				var f := n as FloorHazard
				f.set_physics_process(false)
				f.phase_offset = 0.0
				f._t = 0.2 if pose == "idle" else {FloorHazard.Kind.SHOCK: FloorHazard.SHOCK_OFF + 0.6, FloorHazard.Kind.GEYSER: FloorHazard.GEYSER_PERIOD - 0.35}.get(f.kind, 0.2)
				if f.kind == FloorHazard.Kind.GEYSER and pose == "warn":
					f._warned = true
				elif f.kind == FloorHazard.Kind.POISON and pose == "warn":
					f._set_trap(FloorHazard.Trap.HISSING)
	print("hazards ", seg.hazards.map(func(h: Dictionary) -> String: return h.what))
	print("sections ", seg.map.sections, ", road ", int(seg.road.get_baked_length()), " m")
	print("segment built in ", Time.get_ticks_msec() - t0, " ms")
	PlayerInput.ensure(0)
	hero = Walker.new()
	stage.add_child(hero)
	var f := SliceContent.form(&"cindrel")
	var m := ModelLibrary.build(&"cindrel", f.color, f.element)
	hero.add_child(m)
	m.mover = hero
	m.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Longblade")))
	rig = CameraRig.new()
	rig.target = hero
	stage.add_child(rig)
	if view == "plan":
		look.env.ambient_light_color = Color(0.8, 0.85, 1.0)
		look.env.ambient_light_energy = 1.3
		look.env.volumetric_fog_enabled = false
		look.env.fog_enabled = false
		var cam := Camera3D.new()
		var b := seg.layout.bounds()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(b.size.y, b.size.x * 9.0 / 16.0)
		cam.position = Vector3(b.get_center().x, 90.0, b.get_center().y)
		cam.rotation.x = -PI / 2.0
		cam.far = 200.0
		stage.add_child(cam)
		cam.make_current()


func _setup() -> void:
	var b := seg.beetle
	var v: Array = VIEWS.get(view, [20.0, Vector2(2.8, 1.0), 16.0, []])
	if view.begins_with("stop"):
		v[0] = b.halts[int(view.trim_prefix("stop")) - 1]
	elif view == "plan":
		seg.light.mat.set_shader_parameter(&"strength", 0.0)
	if view.begins_with("haz"):
		v = [seg.road.get_closest_offset(seg.hazards[int(view.trim_prefix("haz")) - 1].at), Vector2.ZERO, 14.0, []]
	b.place_at(v[0] if v[0] >= 0.0 else b.road.get_baked_length() + v[0])   # below zero: metres before the lampstead
	if v[0] >= 999.0:
		b.state = Glimmerwick.State.DONE
		seg.light_stead()
	elif view.begins_with("stop"):
		b.state = Glimmerwick.State.HALT
	elif clip_dir != "":
		b.go()
	var off: Vector2 = v[1]
	hero.global_position = b.global_position + b.global_basis * Vector3(off.x, 0, off.y)
	if view.begins_with("haz"):
		var h: Vector3 = seg.hazards[int(view.trim_prefix("haz")) - 1].at
		hero.global_position = h.move_toward(b.global_position, 3.4)
	hero.rotation.y = b.rotation.y + (0.5 if off.x < 0.0 else -0.6)
	rig.distance = v[2]
	rig._current_distance = v[2]
	rig.global_position = hero.global_position
	if view.begins_with("warden"):      # the Lode Warden beside a stop's lamp (step 428)
		_warden(b)
	if view.begins_with("wick"):        # the Wickgulper (step 464)
		_wick(b)
	if view.begins_with("eyes"):
		_eyes(b)
	for e in v[3]:
		var d := SliceContent.enemy_data(e[0])
		var em := ModelLibrary.build(ModelLibrary.id_for(e[0]), d.color, d.element)
		seg.add_child(em)
		em.global_position = b.global_position + e[1]
		var to := hero.global_position - em.global_position
		em.rotation.y = atan2(-to.x, -to.z)


## wick: coming at you, mouth open, wick_side, wick_back, wick_fed: a glowseed gone down, wick_close: its face, wick_dark: all you see of it
## out of the light. Under a stop's lamp but for the last.
func _wick(b: Glimmerwick) -> void:
	b.place_at(b.halts[1])
	b.state = Glimmerwick.State.HALT
	var how: Array = {"wick": [Vector3(0.2, 0, -5.4), 12.0, 16.0, -0.55], "wick_side": [Vector3(0.4, 0, -4.6), -70.0, 16.0, -0.15], "wick_back": [Vector3(1.0, 0, -3.6), 155.0, 16.0, -0.15],
		"wick_fed": [Vector3(0.4, 0, -4.6), -48.0, 15.0, 0.0], "wick_close": [Vector3(0.2, 0, -5.0), 16.0, 8.5, -0.5], "wick_dark": [Vector3(0.4, 0, -6.4), 20.0, 16.0, -0.4]}[view]
	hero.global_position = b.global_position + Vector3(4.6, 0, 2.6)
	hero.rotation.y = 0.0
	rig.distance = how[2]
	rig._current_distance = how[2]
	var at := Node3D.new()
	seg.add_child(at)
	at.global_position = hero.global_position + how[0]
	at.rotation.y = PI + deg_to_rad(how[1])
	var w := ModelLibrary.build(&"wickgulper", Color("c4b9ac"), Enums.Element.DARK)
	w.scale = Vector3.ONE * 2.1
	at.add_child(w)
	(w.extra_joints["Jaw"] as Node3D).rotation.x = how[3]
	w.head.rotation.x = -how[3] * 0.25
	var fed := view == "wick_fed"
	for mi: MeshInstance3D in w.find_children("*sac*", "MeshInstance3D", true, false):
		var m := ShaderMaterial.new()
		var lure := String(mi.name).begins_with("Stalk")
		m.shader = load("res://scripts/visuals/shaders/%s.gdshader" % ("lode_lamp" if lure else "wick_throat"))
		if lure:
			m.set_shader_parameter(&"power", 1.9)
			var glow := OmniLight3D.new()
			glow.light_color = Glimmerwick.LAMP_COLOR
			glow.light_energy = 2.2
			glow.omni_range = 4.5
			glow.position = Vector3(0, 0.45, -0.88)
			w.extra_joints["Stalk"].add_child(glow)
		else:
			var noise := NoiseTexture2D.new()
			noise.seamless = true
			noise.noise = FastNoiseLite.new()
			(noise.noise as FastNoiseLite).frequency = 0.02
			m.set_shader_parameter(&"grain", noise)
			m.set_shader_parameter(&"power", 1.0 if fed else 0.0)
		mi.material_override = m
	if view == "wick_dark":
		b.radius = 3.4
		b.circle.radius = 3.4
		seg.light.veil([Vector4(at.global_position.x, at.global_position.z, 5.0, 1.0)] as Array[Vector4])
	var mid := Node3D.new()             # the camera looks between the two of you
	seg.add_child(mid)
	mid.global_position = hero.global_position.lerp(at.global_position, 0.75) + Vector3(0, 0.6, 0)
	rig.target = mid
	rig.global_position = mid.global_position


## eyes (step 451): the same three enemies in the light and out in the dark, one winding up (its red ring shows), and a fire that lights.
## eyes_off: the dark ones not hidden, to compare.
func _eyes(b: Glimmerwick) -> void:
	b.place_at(b.halts[1])
	b.state = Glimmerwick.State.HALT
	hero.global_position = b.global_position + Vector3(2.4, 0, -3.0)
	rig.distance = 16.0
	rig._current_distance = 16.0
	var veils: Array[Vector4] = []
	var kinds := ["Gristlehop", "Siltmaw", "Rustcarapace", "Hexlantern", "Mirebulb"]
	b.radius = 5.0
	for i in kinds.size() * 2:
		var d := SliceContent.enemy_data(kinds[i % kinds.size()])
		var em := ModelLibrary.build(ModelLibrary.id_for(kinds[i % kinds.size()]), d.color, d.element)
		var at := Node3D.new()      # the model turns itself, so the way it faces is its parent's
		seg.add_child(at)
		at.add_child(em)
		var dark := i >= kinds.size()
		at.global_position = b.global_position + Vector3(-4.2 + 2.4 * (i % kinds.size()), 0, -6.6 if dark else 3.5)
		at.rotation.y = PI
		if dark and view == "eyes":
			em.set_veil(1.0)
			veils.append(Vector4(em.global_position.x, em.global_position.z, maxf(float(d.get("hit", d.radius)), 0.6) * DeepVeil.WIDE + 0.5, 1.0))
		if dark and i == kinds.size() + 1:
			var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.FILL, Vector2(1.6, 1.6), Color(1.0, 0.12, 0.08), Color(1.0, 0.2, 0.15, 0.3), 0.12, 0.05)
			seg.add_child(ring)
			ring.global_position = em.global_position + Vector3(0, 0.05, 1.8)
			GroundFx.set_param(ring, &"progress", 0.6)
	seg.light.veil(veils)
	FinisherFx.ground_fire(seg, b.global_position + Vector3(-5.6, 0, 0.6), 1.6, 30.0)
	DeepLight.fire(self, b.global_position + Vector3(-5.6, 0, 0.6), 1.6, 30.0)


## warden: facing the camera, warden_side, warden_back, warden_rear: up on its hind legs over you, warden_dark: every lamp
## out but the ones it swallowed, warden_close: its face.
func _warden(b: Glimmerwick) -> void:
	b.place_at(b.halts[1])
	b.state = Glimmerwick.State.HALT
	var how: Array = {"warden": [Vector3(0.0, 0, -6.2), 20.0, 17.0], "warden_side": [Vector3(3.6, 0, -4.4), -62.0, 17.0], "warden_back": [Vector3(1.0, 0, -3.0), 160.0, 17.0],
		"warden_rear": [Vector3(0.2, 0, -5.6), 14.0, 15.0], "warden_dark": [Vector3(0.6, 0, -5.4), 24.0, 16.0], "warden_close": [Vector3(0.2, 0, -5.2), 24.0, 9.0]}[view]
	hero.global_position = b.global_position + Vector3(4.6, 0, 2.6)
	hero.rotation.y = 0.0
	rig.distance = how[2]
	rig._current_distance = how[2]
	var at := Node3D.new()
	seg.add_child(at)
	at.global_position = hero.global_position + how[0]
	at.rotation.y = PI + deg_to_rad(how[1])
	var w := ModelLibrary.build(&"lode_warden", Color("b8b4a4"), Enums.Element.GROUND)
	w.scale = Vector3.ONE * 2.4
	at.add_child(w)
	for mi: MeshInstance3D in w.find_children("*sac*", "MeshInstance3D", true, false):
		var organ := ShaderMaterial.new()
		organ.shader = load("res://scripts/visuals/shaders/lode_lamp.gdshader")
		organ.set_shader_parameter(&"power", 1.9 if view == "warden_dark" else 1.3)
		mi.material_override = organ
	var glow := OmniLight3D.new()
	glow.light_color = Glimmerwick.LAMP_COLOR
	glow.light_energy = 1.2
	glow.omni_range = 7.0
	glow.position = Vector3(0, 4.6, 0)
	at.add_child(glow)
	if view == "warden_rear":
		w.set_process(false)
		w.hips.rotation.x = 0.42
		w.hips.position.y += 0.3
		w.head.rotation.x = -0.35
		w.arms[0].rotation = Vector3(1.0, -0.2, 0.5)
		w.arms[1].rotation = Vector3(0.7, 0.2, -0.35)
	if view == "warden_dark":
		b.radius = 0.01
		b.lamp.visible = false
		for mi: MeshInstance3D in b.model.find_children("*sac*", "MeshInstance3D", true, false):
			(mi.material_override as ShaderMaterial).set_shader_parameter(&"power", 0.0)
		b.set_process(false)
		b.set_physics_process(false)
		b.circle.radius = 0.01
		seg.light.add_lamp(at, 7.5)
		glow.light_energy = 6.0
		glow.omni_range = 13.0
		glow.shadow_enabled = false
	var mid := Node3D.new()             # the camera looks between the two of you
	seg.add_child(mid)
	mid.global_position = hero.global_position.lerp(at.global_position, 0.75 if view != "warden_close" else 0.72) + Vector3(0, 0.6, 0)
	rig.target = mid
	rig.global_position = mid.global_position


func _process(delta: float) -> bool:
	frames += 1
	if frames == 1:
		_build()
	if frames == 2:
		_setup()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if frames > 40:
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	if frames < (400 if OS.get_environment("GPU") != "" else 100):      # GPU=1: a longer look, for a steadier time
		return false
	if clip_dir != "" and clip_n < int(float(OS.get_environment("SECONDS")) * 30.0):
		var b := seg.beetle
		var off: Vector2 = (VIEWS.get(view, [0, Vector2(2.8, 1.0)]) as Array)[1]
		var want := b.global_position + b.global_basis * Vector3(off.x, 0, off.y)
		var was := hero.global_position
		hero.global_position = was.lerp(want, 1.0 - exp(-3.0 * delta))
		(hero as Walker).velocity = (hero.global_position - was) / delta
		hero.rotation.y = lerp_angle(hero.rotation.y, b.rotation.y, 0.05)
		root.get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [clip_dir, clip_n], 0.93)
		clip_n += 1
		return false
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_path)
	gpu.sort()
	print("gpu ms, median ", snappedf(gpu[gpu.size() / 2], 0.001))
	print("saved ", out_path, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	return true
