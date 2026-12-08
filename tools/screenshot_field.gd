extends SceneTree
## Renders Saltmere Flats (step 15) and saves a PNG:
##   meadow — the lower meadow north of camp, a pack ambling about
##   bridge — the bridge over the Saltmere river
##   pass   — the narrow pass, Stormwings dropping off the cliffs
##   gate   — the Spire's gate: the towers, braziers and the waystone
##   bloom  — the west shore: an aether bloom and the chest by the water
##   scout  — talking to Scout Tamsin by the camp gate
##   aerial — the whole field from high above (camera pulled far back)
##   map    — the full map after walking camp → bridge → the east bank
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
			"meadow": at = l.center(13, 15)
			"bridge": at = l.center(15, 13) + Vector3(0, 0, 1.0)
			"pass": at = l.center(15, 6)
			"gate":
				at = l.center(15, 1) + Vector3(3, 0, 1)
				f.waystone.interact(player)
			"bloom": at = l.center(7, 10) + Vector3(1, 0, 0)
			"scout":
				at = l.center(14, 19) + Vector3(-1.5, 0, 0.5)
				player.rotation.y = -PI / 2
				f.npcs[0].interact(player)
			"aerial":
				at = l.center(15, 12)
				arena.rig.distance = 105.0
				arena.rig.pitch_degrees = 62.0
				arena.apply_look(1.0)
				arena._env.fog_enabled = false
			"fullmap":
				at = l.center(15, 12)
				arena.hud.minimap.reveal_all()
				arena.hud.minimap.set_expanded(true)
			"map":
				var stops := [l.center(15, 24), l.center(15, 13), l.center(15, 10), l.center(22, 9), l.center(24, 7)]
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
