extends SceneTree
## Movie Maker clip of weapons swinging in the field at a chosen grade (step 138: the Omega aura).
##   tools/sh/record_swings.sh out.mp4 [family ...]   (WEAPONS default: Longblade Warhammer Spear; GRADE=6)
## Each family gets SECS seconds of combo swings, turning a little between combos.
var arena: Node
var frames := 0
var families: Array = []
var grade := 6
const SECS := 4.0
const FPS := 30


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	families = args if args.size() > 0 else ["Longblade", "Warhammer", "Spear"]
	if OS.get_environment("GRADE") != "":
		grade = int(OS.get_environment("GRADE"))
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_events = []
	arena.forced_field_hunt = 0
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var p: PlayerController = arena.player
	if frames == 1:
		arena.travel_to_region(p, SaltmereFlats.ID)
		return false
	p.hp = p.max_hp
	var start := 20
	var per := int(SECS * FPS)
	if frames == start:
		var f: SaltmereFlats = arena.field
		p.global_position = f.layout.center(12, 5) + Vector3(0, 0.1, 0)
		p.snap_visual()
		arena.rig.global_position = p.global_position
		arena.rig.distance = 5.5
		for t in p.progress.tech.values:
			p.progress.tech.values[t] = 99999.0
	if frames < start:
		return false
	var i := (frames - start) / per
	if i >= families.size():
		return true
	var local := (frames - start) % per
	if local == 0:
		p.equip_weapon(GearItem.of_weapon(SliceContent.weapon(families[i], grade as Enums.Grade)))
		p.rotation.y = -PI / 2
	if local > 10 and local % 9 == 0:
		p.attack_once()
	if local % 40 == 39:
		p.rotation.y += 0.7   # turn between combos so the motes trail
	return false
