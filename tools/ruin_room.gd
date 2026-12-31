extends SceneTree
## Step 671: how much room each field has for the leaning ruin's sizes, and how often each size stands (GDD 09 "Waysides").
##   $GODOT --headless --path . --script res://tools/ruin_room.gd -- <region> [trips]
## Prints, over the places placement tries, how many take each size, then the sizes met on that many trips a mode.

var frames := 0


func _process(_delta: float) -> bool:   # not _initialize: a field builds itself in _ready, which needs the tree running
	frames += 1
	if frames < 2:
		return false
	var args := OS.get_cmdline_user_args()
	var key := args[0]
	var trips := int(args[1]) if args.size() > 1 else 10
	var def := RegionDef.by_key(key)
	var places := [0, 0, 0]
	var tried := 0
	var met := []
	for mode in Enums.Mode.size():
		met.append([0, 0, 0])
	for sd in [5, 8]:
		var f: FieldArea = def.field_script.new()
		f.def = def
		f.zone_min = def.field_band_for(f.mode).x
		f.zone_max = def.field_band_for(f.mode).y
		f.rng.seed = sd
		f.forced_hunt = 0
		f.forced_waysides = [""]
		root.add_child(f)
		var s := Wayside.Survey.of(f)
		var bare := Wayside.busy(s.route, s.content, s.siege)
		for size in 3:
			WaysideRuin.forced_size = size
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for got in Wayside._pool(s, bare, [&"ruin"], rng):
				places[size] += 1 if got.layout.size == size else 0
				tried += 1 if size == 0 else 0
		WaysideRuin.forced_size = -1
		for mode in Enums.Mode.size():
			f.mode = mode
			for i in trips:
				for got in Wayside.plan(s, 900 + i):
					if got.kind == &"ruin":
						met[mode][got.layout.size] += 1
		f.free()
	print("%s: places that take a small, middle, tall one %s; met on %d trips a mode %s" % [key, places, trips * 2, met])
	return true
