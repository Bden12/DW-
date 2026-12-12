extends SceneTree
## The Spire Leviathan's blows, worked out from the damage formula instead of counted in a bot run:
## each move's hit as a share of the player's real max HP, at the level the Normal and Hard runs meet
## it. Pair it with the boss room's figure in a balance pass (GDD 09): the bot never steps out of a
## telegraph, so it measures how much lands, and this shows how big each blow is.
##
##   $GODOT --headless --path . --script res://tools/boss_hits.gd [-- save=user://bot_spire_entry.json]
##
## Stages: the Spire entry player (a full bot run writes it) at the level it fights the boss on
## Normal (Lv 11, boss Lv 15) and on Hard (Lv 20, boss Lv 24).

const KIND := "Spire Leviathan"
## [move, SpireLeviathan.BLOWS key, element, blocked by defence (else by spirit)]
const MOVES := [
	["snap (cone)", "snap", Enums.Element.WATER, true],
	["breach (well)", "breach", Enums.Element.WATER, false],
	["brine volley (each)", "volley", Enums.Element.WATER, false],
	["chain bolt (each)", "bolt", Enums.Element.THUNDER, false],
	["tide sweep", "sweep", Enums.Element.WATER, false],
	["lunge", "lunge", Enums.Element.WATER, false],
	["storm (off a safe tile)", "storm", Enums.Element.THUNDER, false],
	["geyser chase (each)", "chase", Enums.Element.WATER, false],
	["tide cross (each arm)", "cross", Enums.Element.WATER, false],
	["wall pipe beam", "pipe", Enums.Element.WATER, false],
	["water tornado (per tick)", "tornado", Enums.Element.WATER, false],
]


func _initialize() -> void:
	var path := "user://bot_spire_entry.json"
	if not SaveService.exists(path):
		path = "res://tests/fixtures/spire_entry.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("save="):
			path = a.substr(5)
	var saved := SaveService.load_progress(path)
	if not saved:
		print("(no %s: run a full bot run first)" % path)
		quit(1)
		return
	_stage("Normal", saved, 11, 15, Enums.Mode.NORMAL)
	_stage("Hard", saved, 20, 24, Enums.Mode.HARD)
	quit(0)


func _stage(label: String, p: PlayerProgress, lv: int, boss_lv: int, mode: int) -> void:
	var keep := p.level
	p.level = lv
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	pc.recompute_stats(true)
	var boss := SpireLeviathan.new()
	boss.setup(KIND, boss_lv, Enums.Variant.NORMAL, 7, mode)
	var hp: float = pc.stats.hp
	print("\n== %s: player Lv %d (HP %d, DEF %d, SPI %d), boss Lv %d (STR %d, dmg x%.2f, HP %d)" % [label, lv,
		hp, pc.stats.defense, pc.stats.spirit, boss_lv, boss.stats.strength, boss.dmg_mult, boss.max_hp])
	for m in MOVES:
		var raw: float = boss.stats.strength * boss.dmg_mult * float(SpireLeviathan.BLOWS[m[1]])
		var d: float = DamageCalc.physical(0.0, raw, 0.0, 1.0, pc.stats.defense, pc.stats.get_res(m[2])) if m[3] \
			else DamageCalc.unblockable(raw, pc.stats.spirit, pc.stats.get_res(m[2]))
		print("  %-24s %5.0f  %4.0f%% of max HP" % [m[0], d, d / hp * 100.0])
	boss.free()
	pc.free()
	p.level = keep
