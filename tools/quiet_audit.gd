extends SceneTree
## Where a field's main route has nothing to do (step 564; GDD 09 "Waysides"). Builds each field for a few
## trips, walks route() and lists every run of it with no pack, event, ambush, chest, bloom, NPC, jump course,
## puzzle or wayside within Tuning.WAYSIDE_SEEN m, siege ground left out; and the share of open ground
## WAYSIDE_OPEN m or more from any of them. "before" leaves the waysides out, "after" counts them.
##   $GODOT --headless --path . --script res://tools/quiet_audit.gd [-- saltmere gloamfen aetherworks skyreach] [trips=10]
## Exits 1 if any trip's route has a quiet run over Tuning.WAYSIDE_QUIET_MAX m with the waysides in.

const KEYS := ["saltmere", "gloamfen", "aetherworks", "skyreach"]
const OPEN_FAR := 25.0
const LIST_OVER := 25.0

var _over := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var keys: Array = []
	var trips := 10
	for a in OS.get_cmdline_user_args():
		if a.begins_with("trips="):
			trips = int(a.substr(6))
		else:
			keys.append(a)
	if keys.is_empty():
		keys = KEYS
	for key in keys:
		await _audit(key, trips)
	print("QUIET_AUDIT %d trips over %.0f m" % [_over, Tuning.WAYSIDE_QUIET_MAX])
	quit(1 if _over > 0 else 0)


func _audit(key: String, trips: int) -> void:
	var def := RegionDef.by_key(key)
	var rows := {"before": [], "after": []}
	var walked := 0.0
	var build_ms := 0.0
	for trip in trips:
		var f: FieldArea = def.field_script.new()
		f.def = def
		f.mode = Enums.Mode.NORMAL
		f.zone_min = def.field_band_for(f.mode).x
		f.zone_max = def.field_band_for(f.mode).y
		f.rng.seed = trip + 1
		f.forced_hunt = 0
		var t0 := Time.get_ticks_msec()
		root.add_child(f)
		build_ms += Time.get_ticks_msec() - t0
		await process_frame
		var samples := Wayside.route_samples(f)
		var siege := Wayside.siege_points(f)
		walked = samples[-1].d if not samples.is_empty() else 0.0
		for side in rows:
			var content := Wayside.activity_points(f, side == "after")
			var runs := Wayside.stretches(samples, Wayside.busy(samples, content, siege))
			rows[side].append({"runs": runs, "open": _open_far(f, content, siege)})
			if side == "after" and not runs.is_empty() and runs[0].length > Tuning.WAYSIDE_QUIET_MAX:
				_over += 1
				print("  %s trip %d: %.0f m quiet %s" % [key, trip + 1, runs[0].length, _where(f, samples, runs[0])])
		if trip == 0:
			print("== %s (%d trips)" % [key, trips])
			for side in rows:
				print("  %s, trip 1: quiet runs over %.0f m" % [side, LIST_OVER])
				for r in rows[side][0].runs:
					if r.length > LIST_OVER:
						print("    %5.0f m  %s" % [r.length, _where(f, samples, r)])
			var t1 := Time.get_ticks_usec()
			Wayside.plan(Wayside.Survey.of(f), hash([f.rng.seed, "wayside"]))
			print("  placing them: %d ms" % ((Time.get_ticks_usec() - t1) / 1000))
			var told: Array = []
			for w in f.waysides:
				told.append("%s %s" % [w.kind, f.layout.cell_of(w.points()[0])])
			print("  waysides, trip 1: %s" % ", ".join(told))
		f.queue_free()
		await process_frame
	print("  %s: route %.0f m; built in %.0f ms a trip" % [key, walked, build_ms / trips])
	for side in rows:
		var longest: Array = rows[side].map(func(r): return r.runs[0].length if not r.runs.is_empty() else 0.0)
		longest.sort()
		var over := 0
		var open := 0.0
		for r in rows[side]:
			over += r.runs.filter(func(x): return x.length > Tuning.WAYSIDE_QUIET_MAX).size()
			open += r.open
		print("  %-6s longest quiet run: worst %.0f m, median %.0f m; runs over %.0f m: %.1f a trip; open ground %.0f m or more from anything: %.0f%%" % [
			side, longest[-1], longest[longest.size() / 2], Tuning.WAYSIDE_QUIET_MAX, float(over) / trips, OPEN_FAR, 100.0 * open / trips])


func _where(f: FieldArea, samples: Array, run: Dictionary) -> String:
	return "cells %s to %s" % [f.layout.cell_of(samples[run.from].at), f.layout.cell_of(samples[run.to].at)]


## The share of open ground (walkable, no water or bridge, siege ground aside) OPEN_FAR m or more from anything.
func _open_far(f: FieldArea, content: Array, siege: Array) -> float:
	var total := 0
	var far := 0
	var l := f.layout
	for r in l.height:
		for c in l.width:
			if not f.walkable(c, r) or "~=k".contains(l.at(c, r)):
				continue
			var p := l.center(c, r)
			if Wayside.near_any(p, siege, Tuning.WAYSIDE_SIEGE_GROUND):
				continue
			total += 1
			if not Wayside.near_any(p, content, OPEN_FAR):
				far += 1
	return float(far) / maxi(total, 1)
