extends SceneTree
## Step 360: what one plain blow of each regular kind takes from the player, as a share of max HP, worked out from the damage
## formula (no block, no crit, no dodge). Rows: the Skyreach entry fixture, and the owner's playtest character (Lv 66
## Magmaul: HP 2330, DEF 650, SPI 308). `-- lv=58` sets the enemy level.
##   $GODOT --headless --path . --script res://tools/mob_hits.gd [-- lv=54]

func _initialize() -> void:
	var lv := 54
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lv="):
			lv = int(a.substr(3))
	var p := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	var s := p.equipment.total_stats(SliceContent.form(p.form_id).stats_at(p.level), PassiveTree.stat_pct(p))
	var who := [["entry Lv %d" % p.level, s.hp, s.defense, s.spirit], ["owner Lv 66", 2330.0, 650.0, 308.0]]
	print("enemy Lv %d, Normal: a plain blow as %% of max HP (physical / spell or unblockable x1.6)" % lv)
	for w in who:
		print("%s: HP %d DEF %d SPI %d" % [w[0], w[1], w[2], w[3]])
	for kind in Encounter.REGION4_KINDS:
		var e := SliceContent.make_enemy(kind)
		e.setup(kind, lv, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL)
		var line := "%-20s STR %4d x%.2f" % [kind, e.stats.strength, e.dmg_mult]
		for w in who:
			var phys := DamageCalc.physical(0.0, e.stats.strength * e.dmg_mult, 0.0, 1.0, w[2], 0.0)
			var un := DamageCalc.unblockable(e.stats.strength * e.dmg_mult * 1.6, w[3], 0.0)
			line += "   %5.1f%% / %5.1f%%" % [phys / w[1] * 100.0, un / w[1] * 100.0]
		print(line)
		e.free()
	quit(0)
