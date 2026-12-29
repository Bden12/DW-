extends SceneTree
## Step 566: a crowd with a fence, from the game camera (GDD 17 H "Jobs"). Puts one of the region's crowds round the player in its
## field and lets it fight; saves the picture once a fence is up, and <out>_warn.png while its line still fills.
##   tools/sh/render.sh fence_shot <saltmere|gloamfen|aetherworks|skyreach> out.png     (PICK=<n>: another pack's ground)
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/fence_shot.gd -- saltmere -     (only says what happened)

const CROWDS := {
	"saltmere": ["Gristlehop", "Gristlehop", "Gristlehop", "Gristlehop", "Rustcarapace", "Rustcarapace", "Mirebulb", "Mirebulb"],
	"gloamfen": ["Gloomtoad", "Gloomtoad", "Gristlehop", "Gristlehop", "Gristlehop", "Mirebulb", "Mirebulb", "Hexlantern"],
	"aetherworks": ["Voltoad", "Voltoad", "Gristlehop", "Gristlehop", "Gristlehop", "Sentry", "Mirebulb", "Bulwark"],
	"skyreach": ["Comet Toad", "Comet Toad", "Comet Toad", "Starshell Sentinel", "Aurorawing", "Aurorawing", "Prism Sentry"],
}

var arena: Node
var key := "saltmere"
var out_path := "-"
var frames := 0
var at := Vector3.INF
var _t := 0
var _warned := false
var _up := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	key = args[0] if args.size() > 0 else key
	out_path = args[1] if args.size() > 1 else out_path
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	arena.forced_field_events = ["", "", "", "", "", "", "", "", ""]
	arena.rng.seed = 4
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		var def := RegionDef.by_key(key)
		if def.unlock_after != &"" and not arena.progress.dungeon_records.has(def.unlock_after):
			arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(arena.player, def.id)
		return false
	if not is_instance_valid(arena.field):
		frames = 2
		return false
	var pc: PlayerController = arena.player
	pc.hp = pc.max_hp
	if frames < 10:
		return false
	if at == Vector3.INF:
		var cells: Array = arena.field.layout.find("p")
		at = arena.field.layout.center_v(cells[int(OS.get_environment("PICK")) % cells.size()])
		at.y = arena.field.height_at(at.x, at.z) + 0.1
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		pc.set_down(at)
		return false
	_t += 1
	if _t == 5:
		var kinds: Array = CROWDS[key]
		for i in kinds.size():
			var e := SliceContent.make_enemy(kinds[i])
			e.setup(kinds[i], 5, Enums.Variant.NORMAL, 40 + i, Enums.Mode.NORMAL)
			e.can_leash = false
			arena.add_child(e)
			var p := at + GroupTactics.toward(TAU * i / kinds.size()) * (4.0 if i < 5 else 6.5)
			p.y = arena.field.height_at(p.x, p.z) + 0.1
			e.global_position = p
			e.target = pc
	var st: Dictionary = GroupTactics._jobs.get(pc.get_instance_id(), {})
	if _t == 90 and not st.is_empty():
		st.fence = GroupTactics.now()
	for f in ZoneFence.on(pc):
		if f.phase == ZoneFence.Phase.WARN and f._t > 0.6 and not _warned:
			_warned = true
			_save(out_path.replace(".png", "_warn.png"))
		if f.phase == ZoneFence.Phase.UP:
			_up += 1
	if _up == 40:
		print("FENCE %s: up as %s, %d blockers" % [key, ZoneFence.on(pc)[0].look, st.who.size()])
		_save(out_path)
		return true
	if _t > 900:
		print("FENCE %s: none in 15 s" % key)
		return true
	return false


func _save(path: String) -> void:
	if path != "-" and DisplayServer.get_name() != "headless":
		root.get_viewport().get_texture().get_image().save_png(path)
