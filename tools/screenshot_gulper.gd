extends SceneTree
## Pictures of the Wickgulper's fight in its lair (step 474; as screenshot_lode.gd), one file a shot, from the camera the fight uses:
##   python tools/sh/quiet_window.py $GODOT --path . --audio-driver Dummy --fixed-fps 60 --script res://tools/screenshot_gulper.gd -- <out dir> [shot...]
## The real boss, hall and light; the player only stands there. SHOTS: what is set up, and when it is taken.

## shot: [phase, boss spot, player spot, move ("" none), seconds in, where the player steps to once the lane is locked]
const SHOTS := {
	"lair": [1, Vector3(0, 0, -5), Vector3(0, 0, 7), "", 0.6],
	"gulp": [1, Vector3(-4, 0, 4), Vector3(8.0, 0, -5.5), "gulp", 0.95],
	"choke": [1, Vector3(-4, 0, 4), Vector3(2.0, 0, -3.0), "gulp", 2.9],
	"seed": [1, Vector3(3, 0, -5), Vector3(4, 0, 6), "seed", 0.95],
	"lunge": [1, Vector3(6, 0, -3), Vector3(-2.0, 0, 3.0), "lunge", 0.8],
	"stuck": [1, Vector3(6, 0, -3), Vector3(-3.0, 0, 3.0), "lunge", 2.6, Vector3(-8, 0, 0)],
	"snap": [1, Vector3(0, 0, -3), Vector3(1.0, 0, 3.0), "snap", 0.8],
	"lamps": [1, Vector3(0, 0, -5), Vector3(-1.0, 0, 4.5), "lamps", 1.55, Vector3(4, 0, 6)],
	"roar": [1, Vector3(0, 0, -4), Vector3(2.0, 0, 5.0), "roar", 0.8],
	"dark": [2, Vector3(0, 0, -4), Vector3(-9.0, 0, 5.0), "lamps", 1.6],
	"wakes": [2, Vector3(0, 0, -4), Vector3(9.0, 0, -4.0), "", 3.4],
	"toppled": [2, Vector3(0, 0, -2), Vector3(2.0, 0, 4.0), "topple", 1.6],
	"won": [2, Vector3(0, 0, -2), Vector3(2.0, 0, 5.0), "die", 4.0],
}

var out := ""
var list: Array = []
var stage: Node3D
var seg: DeepSegment
var hall: GulperLair
var boss: Wickgulper
var hero: PlayerController
var rig: CameraRig
var at := -1
var wait := 0
var warm := 0
var played := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	list = args.slice(1) if args.size() > 1 else SHOTS.keys()


func _build() -> void:
	stage = Node3D.new()
	root.add_child(stage)
	var depth := maxi(int(OS.get_environment("DEPTH")), 20)
	var biome := DeepBiome.at(depth)
	var look := WorldLook.build(stage)
	WorldLook.apply(look.env, look.sun, 0.0)
	WorldLook.apply_deep(look.env, look.sun, biome)
	PlayerInput.ensure(0)
	seg = DeepSegment.new()
	seg.map = DeepMap.make(12, depth, DeepChart.COLOSSUS)
	seg.biome = biome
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
	hall = GulperLair.new()
	hall.light = seg.light
	hall.beetle = seg.beetle
	hall.position = seg.place(seg.map.lair)
	stage.add_child(hall)
	hero = PlayerController.new()
	hero.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	stage.add_child(hero)
	hero.set_physics_process(false)
	hero.max_hp = 1.0e7
	hero.hp = hero.max_hp
	hero.global_position = hall.position + s[2]
	hero.snap_visual()
	boss = SliceContent.make_enemy("Wickgulper") as Wickgulper
	boss.setup("Wickgulper", 30, Enums.Variant.NORMAL, 5)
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
		boss.phase = 2
		hall.drink(boss)
	match s[3]:
		"": pass
		"topple": boss._topple()
		"roar": boss._advance_phase()
		"seed":
			var t := DeepThrown.new()
			t.id = DeepShop.SEED
			t.light = seg.light
			t.from = hero.global_position + Vector3(0, 1, 0)
			t.to = hall.position + Vector3(-5, 0, 0)
			t.radius = 6.0
			t.burn = 25.0
			stage.add_child(t)
			t._land()
			boss.use("gulp")
		"die":
			boss.hp = 0.0
			boss._on_died()
		_: boss.use(s[3])


## Timed by game time, not frames, so it holds without --fixed-fps and a slow renderer needs only a dozen frames a shot.
func _process(_delta: float) -> bool:
	warm += 1
	if warm == 1:
		Engine.max_physics_steps_per_frame = 5
		_build()
	if warm < 8:
		return false
	var now := Engine.get_physics_frames()
	if at < 0 or (played and now >= wait):
		if at >= 0:
			root.get_texture().get_image().save_png("%s/%s.png" % [out, list[at]])
			print("saved ", list[at], "  ", boss.bar_state_text() if is_instance_valid(boss) else "gone")
		at += 1
		if at >= list.size():
			return true
		_arrange(SHOTS[list[at]])
		played = false
		wait = now + 40
	elif played and SHOTS[list[at]].size() > 5 and now >= wait - roundi((float(SHOTS[list[at]][4]) - 0.9) * 60.0):
		hero.global_position = hall.position + SHOTS[list[at]][5]
		hero.snap_visual()
	elif not played and now >= wait:
		played = true
		_play(SHOTS[list[at]])
		wait = now + roundi(float(SHOTS[list[at]][4]) * 60.0)
	return false
