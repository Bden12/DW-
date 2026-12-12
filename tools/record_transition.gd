extends SceneTree
## Movie Maker shot of the area cover: camp, then through the Realm Portal into Saltmere Flats,
## then home again.  tools/sh/record_transition.sh out.mp4
var arena: Node
var frames := 0


func _initialize() -> void:
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var p: PlayerController = arena.player
	if frames > 1:
		p.hp = p.max_hp
	if frames == 30:
		ScreenTransition.run(arena, p, "Saltmere Flats",
			func(): arena.travel_to_region(p, SaltmereFlats.ID))
	if frames == 150:
		ScreenTransition.run(arena, p, "Frontier Camp", func(): arena.go_to_hub(p))
	return frames >= 270
