extends SceneTree
## Where a weapon really goes in each swing (docs/art/README.md §7, Weapon move sets): steps the
## model through every melee action and measures the weapon itself, not the keyed numbers.
##   $GODOT --headless --path . --script res://tools/swing_trace.gd -- <out.json> [form] [family ...]
## Prints a line per action; tools/swing_plot.py draws the JSON (top, side and front views).

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var form := StringName(args[1]) if args.size() > 1 else &"pyrefang"
	var fams: Array = Array(args.slice(2))
	if fams.is_empty():
		fams = MoveSets.FAMILIES.keys().filter(func(f): return not MoveSets.FAMILIES[f].has("shot"))
	var out := {}
	print("%-16s %-10s %6s %6s %6s %6s %6s %6s %6s" % ["family", "action", "side", "elev", "reach", "low", "edge", "speed", "sweep"])
	for fam in fams:
		out[fam] = {}
		var s := MoveSets.of(fam)
		var done := {}
		for a in s.combo + [s.finisher, s.charge]:
			if done.has(a):
				continue
			done[a] = true
			var tr := SwingPath.trace(form, fam, a, s.windup if a == s.charge and a != s.finisher else "")
			out[fam][a] = tr
			var m := SwingPath.measure(tr)
			print("%-16s %-10s %6.0f %6.0f %6.2f %6.2f %6.2f %6.2f %6.0f" % [fam, a, m.side, m.elev, m.reach, m.low, m.edge, m.speed, m.sweep])
	if args.size() > 0:
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
	quit()
