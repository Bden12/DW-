extends SceneTree
## Plays the opening (step 455, PLAN-first-ten T2) as a new game does, with the real controls, and checks how it ends.
##   walk   the lines, the fall, up out of the crater, down the road, into camp   (headless; exit 1 on any failure)
##   skip   the same new game, skipped from the pause menu's row
##   again  a computer that has seen it: a button moves the beats on, the menu button skips from the story lines
##   shots  a PNG of each moment into the folder given: tools/sh/render.sh opening_bot shots <dir>
## Its save and settings are scratch files: the player's own are never touched.

const SAVE := "user://opening_bot.save"
const SETTINGS := "user://opening_bot.cfg"
const SHOTS := [["lines", 0, 6.4], ["fall_a", 1, 0.9], ["fall_b", 1, 1.8], ["fall_c", 1, 2.45], ["land", 2, 0.45], ["rise", 2, 1.2], ["settle", 2, 2.2], ["walk", 3, 1.5]]   # name, beat, s into it

var arena: Node
var mode := "walk"
var out := ""
var t := 0.0
var frames := 0
var fails := 0
var way: Array[Vector3] = []
var in_control := -1.0
var fell := false
var shot := 0
var _stuck := 0.0
var _last := Vector3.ZERO


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1:
		out = args[1]
	for f in [SAVE, SETTINGS]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	GameSettings.ensure_loaded()
	GameSettings.path = SETTINGS
	GameSettings.values["opening_seen"] = mode == "again"
	IntroSequence.pending = true
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	root.add_child(arena)


func ok(cond: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if cond else "FAIL", what])
	fails += 0 if cond else 1


func _process(delta: float) -> bool:
	frames += 1
	if frames < 3:
		return false
	t += delta
	var p: PlayerController = arena.player
	if frames == 3:
		ok(arena.in_dell() and arena.field is FirstlightDell, "a new game starts in the dell")
		ok(not p.visible and not arena.hud.visible, "nothing shows before the star lands")
		ok(not arena.autosave() and not FileAccess.file_exists(SAVE), "nothing is saved there")
	if mode == "again" and frames == 10:
		ok(arena.opening._skip_hint != null and arena.opening._skip_hint.text.begins_with(Opening.button("menu")), "the lines offer to skip, by the button's name")
		_press("menu")
	if mode == "walk" and frames == 10:
		ok(arena.opening._skip_hint == null, "a first game doesn't offer it there")
	if mode == "shots":
		if shot < SHOTS.size() and arena.opening.beat == SHOTS[shot][1] and arena.opening._t >= SHOTS[shot][2]:
			root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, SHOTS[shot][0]])
			print("shot %s at %.2f s, beat %d" % [SHOTS[shot][0], t, arena.opening.beat])
			shot += 1
		return shot >= SHOTS.size()
	if not arena.in_dell():
		return _arrived(p)
	if t > 120.0:
		ok(false, "the camp is reached (stuck at %s)" % p.global_position)
		quit(1)
		return true
	if arena.opening.beat != Opening.Beat.WALK:
		return false
	if in_control < 0.0:
		in_control = t
		ok(t < 25.0, "you have control after %.1f s without pressing anything" % t)
		ok(p.is_physics_processing() and arena.hud.visible and arena.rig.is_processing(), "controls, HUD and camera are back")
		way = arena.field.nav_path(arena.field.star_at, arena.field.exit_at)
		if mode == "skip":
			arena._on_menu_requested(p)
			var texts: Array = GameMenus._bag_root(arena.menu, p, arena).map(func(e): return e.text)
			ok(arena.menu.is_open() and "Skip the opening" in texts, "the pause menu offers to skip it")
			arena.opening.skip()
			return false
	if not fell and p.is_on_floor():   # a knock-out loses nothing and wakes you at the star
		fell = true
		p.hp = 0.0
		arena._on_player_died(p)
		return false
	if arena._respawning:
		return false
	_walk(p, delta)
	return false


func _walk(p: PlayerController, delta: float) -> void:
	while way.size() > 1 and Vector2(way[0].x - p.global_position.x, way[0].z - p.global_position.z).length() < 1.2:
		way.remove_at(0)
	var to := way[0] - p.global_position
	for d in [["left", -to.x], ["right", to.x], ["up", -to.z], ["down", to.z]]:
		_hold(d[0], d[1] > 0.4)
	# No headway for 0.6 s: a ledge. Jump it, as the hint says.
	_stuck += delta
	if p.global_position.distance_to(_last) > 1.0:
		_last = p.global_position
		_stuck = 0.0
	_hold("jump", _stuck > 0.6)
	if _stuck > 1.1:
		_stuck = 0.0
		print("jumped at %.1f m from the star" % Vector2(p.global_position.x, p.global_position.z - arena.field.star_at.z).length())


func _press(act: String) -> void:
	for e in InputMap.action_get_events(PlayerInput.action(0, act)):
		if e is InputEventKey:
			var k: InputEventKey = e.duplicate()
			k.pressed = true
			root.push_input(k)
			return
	ok(false, "%s has a key" % act)


func _hold(act: String, on: bool) -> void:
	var a := PlayerInput.action(0, act)
	if on and not Input.is_action_pressed(a):
		Input.action_press(a)
	elif not on and Input.is_action_pressed(a):
		Input.action_release(a)


func _arrived(p: PlayerController) -> bool:
	for a in ["left", "right", "up", "down", "jump"]:
		_hold(a, false)
	ok(arena.region == &"" and arena.zone == "camp" and arena.camp.is_inside_tree(), "you are in camp (%.1f s in)" % t)
	ok(arena.field == null and p.global_position.distance_to(arena.CAMP_SPAWN) < 1.5, "at the camp's usual spot, the dell gone")
	var eq: Equipment = arena.progress.equipment
	ok(eq.core != null and eq.board != null, "wearing a core and a board")
	ok(p.max_hp >= p.form.stats_at(1).hp + 20.0 and is_equal_approx(p.hp, p.max_hp), "their stats count, at full health (%.0f)" % p.max_hp)
	ok(arena.progress.quests_done.has(&"first_camp"), "reaching the camp is remembered")
	ok(arena._sun.rotation_degrees.is_equal_approx(WorldLook.SUN_ANGLE), "the approved daylight is back")
	ok(GameSettings.get_value("opening_seen"), "the next new game may skip it")
	ok(FileAccess.file_exists(SAVE), "the first save is written")
	var back := SaveService.load_progress(SAVE)
	ok(back != null and back.equipment.core != null and back.equipment.board != null, "the save keeps the armor")
	ok(p.is_physics_processing() and p.visible and arena.hud.visible, "you can play on")
	print("opening %s: %d failed" % [mode, fails])
	quit(1 if fails > 0 else 0)
	return true
