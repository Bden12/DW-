extends "res://tools/balance_run.gd"
## Step 687: the Crucible's Trial of the Swarm alone, played by the balance bot's hands (real HP, guard, parry, disks), with a build that fits the mode.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/swarm_hands.gd -- --no-hud --hands skilled --seed 1 --region aetherworks --at dungeon
##       --normal-only [--stage hard --lv 74 | --stage very_hard --lv 91 | --stage nightmare --lv 99]
## Prints one SWARM line: grade (1 Bronze to 3 Gold, 0 = never won), tries lost, falls, damage as a share of max HP, disks.
var _at_plate := false
var _said := false


func _steer(player: PlayerController) -> void:
	if phase != "dungeon" or not (_first_dungeon is Crucible) or _route.is_empty():
		super(player)
		return
	var s: SwarmTrial = (_first_dungeon as Crucible).swarm
	if not _at_plate:
		_at_plate = true
		_wp = range(_route.size()).filter(func(i): return _route[i].get("action", "") == "swarm")[0]
		player.global_position = _route[_wp].at + Vector3(0, 0.1, 4.0)
		player.snap_visual()
	elif (s.finishes > 0 or s.losses >= 4 or _falls.size() >= 6) and not _said:
		_said = true
		var took := 0.0
		for a in _hits:
			took += _hits[a].all
		print("SWARM ", JSON.stringify({"mode": arena.mode, "lv": player.progress.level, "grade": s.last_grade if s.finishes > 0 else 0, "s": s.elapsed, "lost": s.losses,
			"wasted": s.wasted, "mothers": s.mothers, "falls": _falls.size(), "took": took, "disks": _disks_used}))
		quit(0)
