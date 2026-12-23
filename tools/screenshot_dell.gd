extends SceneTree
## Renders Firstlight Dell, the opening's intro zone (step 448, PLAN-first-ten T1), and saves a PNG:
##   crater   the star's crater at night, as you come up out of it
##   clearing the meadow by the tarn, where the first fights are
##   road     the lantern road to the camp at first light
##   wide     crater and meadow from farther back
##   top      the whole dell from high above
##   walk     no picture: walks from the bottom of the crater to the road with the real controls, exit 1 if it can't
##   DAWN=0..1 overrides the light. tools/sh/render.sh screenshot_dell <view> out.png

const SHOTS := {   # view: [cell column, row, camera distance (0: the game's own), pitch (0: the game's own)]
	"crater": [7, 15.75, 0.0, 0.0], "clearing": [8, 8, 0.0, 0.0], "road": [8, 4.4, 0.0, 0.0],
	"wide": [7, 13.5, 36.0, 44.0], "top": [7, 10, 105.0, 65.0], "walk": [7, 16, 0.0, 0.0]}

var arena: Node
var dell: FirstlightDell
var frames := 0
var view := "crater"
var out_path := "user://dell.png"
var _way: Array[Vector3] = []
var _walked := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out_path = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	var p: PlayerController = arena.player
	if frames == 2:
		arena.remove_child(arena.camp)
		arena.region = FirstlightDell.ID
		dell = FirstlightDell.new()
		arena.field = dell
		arena.add_child(dell)
		var s: Array = SHOTS[view]
		var at := dell.layout.center(s[0], 0)
		at.z = FirstlightDell.TOP_Z + float(s[1]) * TileLayout.CELL
		at.y = dell.ground_y(at.x, at.z) + 0.1
		arena._place(p, at)
		arena.set_process(false)   # it would put the region's light back every frame
		arena.hud.visible = false
		if s[2] > 0.0:
			arena.rig.distance = s[2]
			arena.rig.pitch_degrees = s[3]
			p.visible = view != "top"
		var t := dell.dawn_at(at)
		if OS.get_environment("DAWN") != "":
			t = float(OS.get_environment("DAWN"))
		WorldLook.apply_dell(arena._env, arena._sun, t)
		print("dell %s: dawn %.2f, counts %s" % [view, t, dell.counts])
	if view == "walk" and frames > 20:
		return _walk(p, delta)
	if frames == 150:
		print("player y %.2f, ground %.2f, on floor %s" % [p.global_position.y,
			dell.ground_y(p.global_position.x, p.global_position.z), p.is_on_floor()])
		root.get_viewport().get_texture().get_image().save_png(out_path)
		return true
	return false


func _walk(p: PlayerController, delta: float) -> bool:
	if _way.is_empty() and _walked == 0.0:
		_way = dell.nav_path(dell.star_at, dell.exit_at)
	_walked += delta
	while not _way.is_empty() and Vector2(_way[0].x - p.global_position.x, _way[0].z - p.global_position.z).length() < 1.2:
		_way.remove_at(0)
	var to := (_way[0] - p.global_position) if not _way.is_empty() else Vector3.ZERO
	for d in [["left", -to.x], ["right", to.x], ["up", -to.z], ["down", to.z]]:
		var act := PlayerInput.action(0, d[0])
		if d[1] > 0.5:
			Input.action_press(act)
		else:
			Input.action_release(act)
	if _way.is_empty() or _walked > 60.0:
		print("walk: %s in %.1f s, at %s" % ["reached the road" if _way.is_empty() else "STUCK", _walked, p.global_position])
		quit(0 if _way.is_empty() else 1)
		return true
	return false
