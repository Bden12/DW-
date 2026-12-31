extends SceneTree
## Pictures of the Lode Warden's fight in its hall (step 435), one file a shot, from the camera the fight uses:
##   python tools/sh/quiet_window.py $GODOT --path . --audio-driver Dummy --fixed-fps 60 --script res://tools/screenshot_lode.gd -- <out dir> [shot...]
## The real boss, hall and light; the player only stands there. SHOTS: what is set up, and when it is taken.

## shot: [phase, boss spot, player spot, move ("" none), seconds in, whether it already wears the iron]
const SHOTS := {
	"hall": [1, Vector3(0, 0, -4), Vector3(0, 0, 7), "", 0.6, false],
	"lane": [1, Vector3(4, 0, 2.5), Vector3(-5.0, 0, -4.0), "rush", 0.8, false],
	"stuck": [1, Vector3(4, 0, 2.5), Vector3(-5.0, 0, -4.0), "rush", 2.6, false],
	"rake": [1, Vector3(0, 0, -2), Vector3(1.5, 0, 4.5), "rake", 0.75, false],
	"slam": [1, Vector3(0, 0, -2), Vector3(-1.0, 0, 3.5), "slam", 1.02, false],
	"roof": [2, Vector3(0, 0, -2), Vector3(-1.0, 0, 5.5), "slam", 2.0, false],
	"pull": [2, Vector3(0, 0, -1), Vector3(2.0, 0, 6.5), "pull", 2.9, false],
	"iron": [2, Vector3(0, 0, -1), Vector3(2.0, 0, 6.5), "", 0.6, true],
	"throw": [2, Vector3(0, 0, -1), Vector3(2.0, 0, 8.5), "throw", 1.75, true],
	# Step 667: the hall's own hazards, the lamp it goes for, and what carries light into the dark.
	"cart": [1, Vector3(0, 0, -8), Vector3(1.0, 0, 3.0), "cart", 1.85, false],
	"wreck": [1, Vector3(3, 0, -2.6), Vector3(0.5, 0, 1.5), "wreck", 2.3, false],
	"drag": [2, Vector3(0, 0, -3), Vector3(1.0, 0, 2.5), "drag", 0.85, false],
	"snuff": [2, Vector3(-1, 0, -3), Vector3(5.0, 0, 7.5), "snuff", 1.2, false],
	"bearers": [3, Vector3(0, 0, -5), Vector3(1.5, 0, 4.0), "bearers", 3.4, false],
	"dropped": [3, Vector3(0, 0, -5), Vector3(1.5, 0, 4.0), "dropped", 2.2, false],
	"roofdark": [3, Vector3(0, 0, -4), Vector3(1.5, 0, 3.0), "roofdark", 1.0, false],
	"dark": [3, Vector3(0, 0, -3), Vector3(1.5, 0, 4.0), "", 2.6, false],
	"under": [3, Vector3(0, 0, -5), Vector3(1.5, 0, 6.0), "burrow", 2.4, false],
	"rise": [3, Vector3(0, 0, -5), Vector3(1.5, 0, 5.0), "burrow", 3.75, false],
	"half": [3, Vector3(0, 0, -2), Vector3(0.5, 0, 3.0), "burrow", 9.2, false],
	"toppled": [2, Vector3(0, 0, -1), Vector3(2.0, 0, 5.0), "topple", 1.6, false],
	"lit": [3, Vector3(0, 0, -2), Vector3(2.0, 0, 5.0), "die", 5.0, false],
}

const DRAWN := 25      # frames drawn before each picture, for the particles

var out := ""
var list: Array = []
var stage: Node3D
var seg: DeepSegment
var hall: LodeHall
var boss: LodeWarden
var hero: PlayerController
var rig: CameraRig
var at := -1
var wait := 0
var warm := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	list = args.slice(1) if args.size() > 1 else SHOTS.keys()


func _build() -> void:
	stage = Node3D.new()
	root.add_child(stage)
	var look := WorldLook.build(stage)
	WorldLook.apply(look.env, look.sun, 0.0)
	WorldLook.apply_deep(look.env, look.sun, DeepBiome.at(12))
	PlayerInput.ensure(0)
	seg = DeepSegment.new()
	seg.map = DeepMap.gate()
	stage.add_child(seg)
	seg.beetle.place_at(seg.road.get_baked_length())
	seg.beetle.state = Glimmerwick.State.DONE
	rig = CameraRig.new()
	stage.add_child(rig)


## A fresh hall, boss and player for every shot.
func _arrange(s: Array) -> void:
	for n in [boss, hall, hero]:
		if is_instance_valid(n):
			n.free()
	seg.beetle.dim = 1.0
	seg.beetle.circle.power = 1.0
	hall = LodeHall.new()
	hall.light = seg.light
	hall.beetle = seg.beetle
	hall.position = seg.place(seg.map.hall)
	stage.add_child(hall)
	hall.room.quiet = true
	hero = PlayerController.new()
	hero.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	stage.add_child(hero)
	hero.set_physics_process(false)
	hero.max_hp = 1.0e7
	hero.hp = hero.max_hp
	hero.global_position = hall.position + s[2]
	hero.snap_visual()
	boss = SliceContent.make_enemy("Lode Warden") as LodeWarden
	boss.setup("Lode Warden", 30, Enums.Variant.NORMAL, 5)
	stage.add_child(boss)
	boss.global_position = hall.position + s[1]
	var d: Vector3 = s[2] - s[1]
	boss.rotation.y = atan2(-d.x, -d.z)
	hero.rotation.y = atan2(d.x, d.z)
	boss.target = hero
	boss._attack_timer = 999.0
	rig.target = hero
	rig.global_position = hero.global_position
	rig.frame_room(hall.position, DeepDungeon.HALL, Tuning.CAMERA_ROOM_FRAME_LODE)


func _play(s: Array) -> void:
	boss._attack_timer = 999.0
	if s[0] >= 2:
		boss.phase = s[0]
		for i in (1 if s[0] == 2 else 3):
			boss._hide_lamp(i)
			boss.lamps -= 1
			hall.free_lamp(boss.lamp_point(i), hall.position + [Vector3(5, 0, 4), Vector3(-5, 0, 1), Vector3(8, 0, -3)][i])
	if s[0] >= 3:
		hall.drink(boss)
	if s[5]:
		for i in hall.irons.size():
			hall.fly_iron(i, boss.global_position, 0.1)
		boss.clap()
		boss.animate("lw_ready")
	match s[3]:
		"": pass
		"cart": hall.room._send_cart(0, boss, 1.0)
		"wreck":
			boss._topple()
			boss._stage_t = 8.0
			hall.room._send_cart(0, boss)
		"drag": hall.room._drag(boss)
		"bearers", "dropped", "roofdark":
			boss.call_bearers(2)
			hall.drop_light(hall.position + Vector3(4.5, 0, 6.0))
			if s[3] == "dropped":
				hall.drop_light(hall.position + Vector3(0.5, 0, 3.0))
			elif s[3] == "roofdark":
				hall.room._roof(hero.global_position)
				hall.room._send_cart(1, boss, 1.0)
		"topple": boss._topple()
		"die":
			boss.hp = 0.0
			boss._on_died()
		_: boss.use(s[3])


func _process(_delta: float) -> bool:
	warm += 1
	if warm == 1:
		_build()
	RenderingServer.render_loop_enabled = warm < 4 or at >= 0
	if warm < 60:
		return false
	if at < 0 or wait <= 0:
		if at >= 0:
			root.get_texture().get_image().save_png("%s/%s.png" % [out, list[at]])
			print("saved ", list[at], "  ", boss.bar_state_text() if is_instance_valid(boss) else "gone")
		at += 1
		if at >= list.size():
			return true
		_arrange(SHOTS[list[at]])
		wait = 90 + roundi(float(SHOTS[list[at]][4]) * 60.0)
	wait -= 1
	# Undrawn until the picture is near: drawing is all the time this takes without a GPU. Needs --fixed-fps 60.
	RenderingServer.render_loop_enabled = wait <= DRAWN
	if wait == roundi(float(SHOTS[list[at]][4]) * 60.0):
		_play(SHOTS[list[at]])
	return false
