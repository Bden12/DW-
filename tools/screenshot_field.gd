extends SceneTree
## Renders Saltmere Flats (step 15) and saves a PNG:
##   meadow — the south meadow north of camp, a pack ambling about
##   bridge — the main bridge over the Saltmere river
##   pass   — the narrow pass, Stormwings dropping off the cliffs
##   gate   — the Spire's gate: the towers, braziers and the waystone
##   bloom  — the marsh: an aether bloom among the reed pools
##   scout  — talking to Scout Tamsin by the camp gate
##   vista  — a long, low look north-west over the south meadows and the river
##   aerial — the whole field from high above (camera pulled far back)
##   map    — the full map after walking camp → the bridge → the north-east meadow
##   fullmap — the full map with everything revealed: camp, the field and the Spire
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_field.gd -- <view> out.png

var arena: Node
var frames := 0
var view := "meadow"
var out_path := "user://field.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out_path = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	var f: SaltmereFlats = arena.field
	var l := f.layout
	if frames == 3:
		var at := Vector3.ZERO
		match view:
			"meadow": at = l.center(20, 25)
			"bridge": at = l.center(22, 20) + Vector3(0, 0, 1.0)
			"pass": at = l.center(22, 6)
			"gate":
				at = l.center(23, 1) + Vector3(3, 0, 3)
				f.waystone.interact(player)
			"bloom": at = l.center(4, 22) + Vector3(1, 0, 0)
			"scout":
				at = l.center(23, 35) + Vector3(-1.5, 0, 0.5)
				player.rotation.y = -PI / 2
				f.npcs[0].interact(player)
			"aerial":
				at = l.center(22, 20)
				arena.rig.distance = 160.0
				arena.rig.pitch_degrees = 62.0
				arena.apply_look(1.0)
				arena._env.fog_enabled = false
			"debug":
				at = Vector3(float(OS.get_environment("DX")), 0, float(OS.get_environment("DZ")))
				arena.rig.distance = 22.0
				arena.rig.pitch_degrees = 80.0
				player.visible = false
			"vista":
				at = l.center(30, 25)
				arena.rig.distance = 48.0
				arena.rig.pitch_degrees = 38.0
				arena.rig.yaw = deg_to_rad(25.0)
				arena.apply_look(1.0)
			"fullmap":
				at = l.center(22, 20)
				arena.hud.minimap.reveal_all()
				arena.hud.minimap.set_expanded(true)
			"map":
				var stops := [l.center(22, 39), l.center(22, 20), l.center(22, 17), l.center(30, 13), l.center(36, 9)]
				for i in stops.size() - 1:
					for p in f.nav_path(stops[i], stops[i + 1]):
						arena.hud.minimap.reveal_around(Vector2(p.x, p.z))
				at = stops[-1]
				arena.hud.minimap.set_expanded(true)
		player.global_position = at + Vector3(0, 0.1, 0)
		arena.rig.global_position = player.global_position
	if view == "pass" and frames == 20:
		player.global_position = f.triggers[0].global_position + Vector3(0, 0.1, 0)
	var wait := 150 if view in ["pass"] else 75
	if frames == wait:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		return true
	return false
