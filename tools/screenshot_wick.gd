extends SceneTree
## Pictures of the Wickgulper's fight in its cave (step 477), one file a shot, from the camera the fight uses (as screenshot_lode.gd):
##   $GODOT --path . --fixed-fps 60 --script res://tools/screenshot_wick.gd -- <out dir> [shot...]
## The real boss, cave and light; the player only stands there. SEED picks the cave. SHOTS: what is set up, and when it is taken.

## shot: [phase, boss spot, player spot (from the lampstead), move ("" none), seconds in, a burning seed's spot or null, the lure gone]
const SHOTS := {
	"cave": [1, Vector3(-5, 0, -4), Vector3(4, 0, 4), "", 0.6, null, false],
	"lane": [1, Vector3(-6, 0, -4), Vector3(5, 0, 4), "lunge", 0.85, Vector3(4, 0, -5), false],
	"run": [1, Vector3(-6, 0, -4), Vector3(5, 0, 4), "lunge", 1.3, Vector3(4, 0, -5), false],
	"choke": [1, Vector3(-6, 0, -4), Vector3(4, 0, -1), "lunge", 2.6, Vector3(4, 0, -5), false],
	"gulp": [1, Vector3(-3, 0, -5), Vector3(3.0, 0, -3.5), "gulp", 1.3, null, false],
	"flop": [1, Vector3(-3, 0, -5), Vector3(1.5, 0, -2.0), "flop", 1.0, null, false],
	"flat": [1, Vector3(-3, 0, -5), Vector3(2.5, 0, -1.0), "flop", 2.1, null, false],
	"prowl": [2, Vector3(-4, 0, -6), Vector3(3, 0, 3), "prowl", 2.2, null, false],
	"lure": [2, Vector3(-3, 0, -5), Vector3(3, 0, 0), "", 1.6, null, true],
	"toppled": [2, Vector3(-3, 0, -5), Vector3(2, 0, -2), "topple", 1.8, null, false],
}

var out := ""
var list: Array = []
var deep: DeepDungeon
var boss: Wickgulper
var hero: PlayerController
var rig: CameraRig
var stage: Node3D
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
	WorldLook.apply_deep(look.env, look.sun, DeepBiome.at(20))
	PlayerInput.ensure(0)
	deep = DeepDungeon.new()
	var n := OS.get_environment("SEED")
	deep.prepare(20, Enums.Mode.NORMAL, int(n) if n != "" else 12, false, DeepChart.COLOSSUS, DeepBiome.at(20))
	stage.add_child(deep)
	deep.seg.beetle.place_at(deep.seg.road.get_baked_length())
	deep.seg.beetle.state = Glimmerwick.State.DONE
	rig = CameraRig.new()
	stage.add_child(rig)


## The nearest open floor to `v` metres from the lampstead.
func _spot(v: Vector3, room: float) -> Vector3:
	var mid := deep.stead.global_position
	for r in 40:
		for i in 12:
			var p := mid + v + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0) * r * 0.4
			if deep.clearance(p) > room:
				return p
	return mid + v


func _arrange(s: Array) -> void:
	for n in [boss, hero]:
		if is_instance_valid(n):
			n.free()
	for n in deep.get_children():
		if n is DeepThrown or n is DeepFall:
			n.free()
	hero = PlayerController.new()
	hero.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	stage.add_child(hero)
	hero.set_physics_process(false)
	hero.max_hp = 1.0e7
	hero.hp = hero.max_hp
	hero.global_position = _spot(s[2], 0.8)
	hero.snap_visual()
	boss = SliceContent.make_enemy("Wickgulper") as Wickgulper
	boss.setup("Wickgulper", 60, Enums.Variant.NORMAL, 5)
	deep.add_child(boss)
	boss.global_position = _spot(s[1], Tuning.WG_BODY + 0.2)
	var d := hero.global_position - boss.global_position
	boss.rotation.y = atan2(-d.x, -d.z)
	hero.rotation.y = atan2(d.x, d.z)
	boss.target = hero
	boss._attack_timer = 999.0
	if s[5] != null:
		var t := deep.throw(hero, DeepShop.SEED)
		t.to = deep.to_local(_spot(s[5], 1.0))
	rig.target = hero
	rig.global_position = hero.global_position
	rig.frame_room(deep.stead.global_position, Vector2.ONE * Tuning.CAMERA_COLOSSUS, 1.0)


func _play(s: Array) -> void:
	boss._attack_timer = 999.0
	boss.phase = s[0]
	if s[6]:
		boss._break_lure()
	match s[3]:
		"": pass
		"topple": boss._topple()
		_: boss.use(s[3])


func _process(_delta: float) -> bool:
	warm += 1
	if warm == 1:
		_build()
	if warm < 60:
		return false
	if is_instance_valid(boss):      # the trip itself isn't running: hide what the dark hides
		deep.seg.light.veil(deep._veil.tick(1.0 / 60.0, [boss], deep.seg.light))
	if at < 0 or wait <= 0:
		if at >= 0:
			root.get_texture().get_image().save_png("%s/%s.png" % [out, list[at]])
			print("saved ", list[at], "  ", boss.bar_state_text())
		at += 1
		if at >= list.size():
			return true
		_arrange(SHOTS[list[at]])
		wait = 90 + roundi(float(SHOTS[list[at]][4]) * 60.0)
	wait -= 1
	if wait == roundi(float(SHOTS[list[at]][4]) * 60.0):
		_play(SHOTS[list[at]])
	return false
