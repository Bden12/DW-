extends SceneTree
## Step 390: how much of max HP the hardest telegraphed special of a regular enemy takes, by stage and variant, for the build a player brings
## (BuildStages expected). A telegraph is for walking out of, but none should kill from full HP. Seconds to run.
##   $GODOT --headless --path . --script res://tools/special_hits.gd
## Columns: the plain blow (x1.6 STR, the common special) of a Normal / Rare / Elite / Super Elite, then the Super Elite Frenzied.

const KIND := "Siltmaw"
const SPECIAL := 1.6


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	print("telegraphed special, share of max HP   normal  rare  elite  super  super+frenzy")
	for s in BuildStages.STAGES:
		var p := BuildStages.make(s.key, &"expected")
		var st: StatBlock = p.equipment.total_stats(SliceContent.form(p.form_id).stats_at(p.level), PassiveTree.stat_pct(p))
		var lv := BuildStages.enemy_level(s.key)
		var row := ""
		for v in Enums.Variant.values():
			row += "%6d%%" % roundi(_share(st, lv, v, s.mode, 1.0) * 100.0)
		row += "%8d%%" % roundi(_share(st, lv, Enums.Variant.SUPER_ELITE, s.mode, EliteTraits.FRENZY_DMG) * 100.0)
		print("%-18s Lv %3d foe %3d HP %5d SPI %4d %s" % [s.name, s.level, lv, st.hp, st.spirit, row])
	quit()


func _share(st: StatBlock, lv: int, v: int, mode: int, extra: float) -> float:
	var e := SliceContent.make_enemy(KIND)
	e.setup(KIND, lv, v, 1, mode)
	var dmg := e.raised_blow(DamageCalc.unblockable(e.stats.strength * e.dmg_mult * SPECIAL * extra, st.spirit, 0.0), true, st.hp)
	e.free()
	return dmg / st.hp
