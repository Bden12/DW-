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


## Specimen Zero (step 258, R3-17; `-- boss=zero`): every blow is unblockable, cut by spirit and Fire resistance
## (SpecimenZero._physical). D12 asks about a third of max HP a hit from the sweep or the slam. Staged on the
## Aetherworks entry fixture at the Crucible's top (the bot's level: Normal band 38-52, Hard 53-67) against the boss
## room's +3.
const ZERO_MOVES := [["sweep (low or tall turn)", "sweep"], ["slam (circle)", "slam"], ["lunge lane", "lane"],
	["short arc (array broken)", "arc"]]


## The Solarch (step 329, R4-16; `-- boss=solarch`): its three blows through its own `move_deal` maths (strength x dmg x blow x
## SOL_DMG_MULT, +SOL_FIRE_BONUS on a player with no Fire resistance), on the Skyreach entry fixture at the top of the Sun
## sanctum's band against the court's +3. Specimen Zero's numbers are printed beside them (boss=zero) for the 1.3x check.
const SOLARCH_MOVES := [["corona beam (one pass)", Tuning.RK_CORONA_BLOW], ["sunfall pounce (circle)", Tuning.RK_POUNCE_BLOW],
	["glare (outside shade)", Tuning.RK_GLARE_BLOW], ["molten ring (a tick)", Tuning.RK_POUNCE_RING_BLOW]]


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("boss=hard"):
		_hard_moves()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=knellborn"):
		_knellborn()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=warden"):
		_warden()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=gulper"):
		_gulper()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=solarch"):
		_solarch()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=lunarch"):
		_lunarch()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=sovereign"):
		_sovereign()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=astrarch"):
		_astrarch()
		quit(0)
		return
	if OS.get_cmdline_user_args().has("boss=zero"):
		_zero()
		quit(0)
		return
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


## The Lode Warden (step 435; `-- boss=warden`): each blow at depth 12, on the kits the two later regions are entered with, at the level that
## goes with depth 12 (the lighter kit is well behind it by then). Target: a quarter to a half of max HP, and two blows of one move never the whole of it.
func _warden() -> void:
	for at: Array in [["gloamfen", 24], ["aetherworks", 41]]:
		for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
			var p := SaveService.load_progress("res://tests/fixtures/%s_entry.json" % at[0])
			p.level = at[1] + (10 if m == Enums.Mode.HARD else 0)
			var pc := PlayerController.new()
			pc.setup(p, SliceContent.form(p.form_id))
			pc.recompute_stats(true)
			var lv := _deep_level(12, p.level, m) + 3
			var boss := LodeWarden.new()
			boss.overload = DeepChart.overload(12)      # as the hall adds it
			boss.setup("Lode Warden", lv, Enums.Variant.NORMAL, 7, m)
			var line := PackedStringArray()
			for k: String in Tuning.LW_BLOWS:
				line.append("%s %.0f%%" % [k, boss.blow_on(pc, Tuning.LW_BLOWS[k], Enums.Element.GROUND) / pc.stats.hp * 100.0])
			print("%s kit, %s: Lv %d (HP %d) vs Lv %d (HP %d): %s" % [at[0], Enums.MODE_NAMES[m], p.level, pc.stats.hp, lv, boss.max_hp, ", ".join(line)])
			boss.free()
			pc.free()


func _deep_level(depth: int, lv: int, m: Enums.Mode) -> int:
	var b := DeepChart.band(depth, m)
	return Difficulty.enemy_level(b.x, b.y, lv, m)


## The Wickgulper (step 474; `-- boss=gulper`): each blow at depths 20 and 40, on the later regions' kits. Target: as the Lode Warden's.
func _gulper() -> void:
	for at: Array in [["aetherworks", 48, 20], ["skyreach", 58, 20], ["skyreach", 60, 40]]:
		for m in [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]:
			var p := SaveService.load_progress("res://tests/fixtures/%s_entry.json" % at[0])
			p.level = at[1]
			var pc := PlayerController.new()
			pc.setup(p, SliceContent.form(p.form_id))
			pc.recompute_stats(true)
			var lv := _deep_level(at[2], p.level, m) + 3
			var boss := Wickgulper.new()
			boss.overload = DeepChart.overload(at[2])
			boss.setup("Wickgulper", lv, Enums.Variant.NORMAL, 7, m)
			var line := PackedStringArray()
			for k: String in Tuning.WG_BLOWS:
				line.append("%s %.0f%%" % [k, boss.blow_on(pc, Tuning.WG_BLOWS[k], Enums.Element.DARK) / pc.stats.hp * 100.0])
			print("%s kit, depth %d, %s: Lv %d (HP %d) vs Lv %d (HP %d): %s" % [at[0], at[2], Enums.MODE_NAMES[m], p.level, pc.stats.hp, lv, boss.max_hp, ", ".join(line)])
			boss.free()
			pc.free()


func _zero() -> void:
	var p := SaveService.load_progress("res://tests/fixtures/aetherworks_entry.json")
	if not p:
		print("(no aetherworks entry fixture)")
		return
	var def := RegionDef.by_key("aetherworks")
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var band := def.dungeon_band_for(m)
		var lv := band.y + Difficulty.mode_shift(band.x, band.y, m)   # the player at the top of the band as the mode meets it
		var boss_lv := Difficulty.enemy_level(band.x, band.y, lv, m) + 3
		var keep := p.level
		p.level = lv
		var pc := PlayerController.new()
		pc.setup(p, SliceContent.form(p.form_id))
		pc.recompute_stats(true)
		_chips(pc)
		var boss := SpecimenZero.new()
		boss.setup("Specimen Zero", boss_lv, Enums.Variant.NORMAL, 7, m)
		var hp: float = pc.stats.hp
		print("\n== Specimen Zero, %s: player Lv %d (HP %d, SPI %d, Fire res %.2f), boss Lv %d (STR %d, dmg x%.2f, HP %d)" % [
			Enums.MODE_NAMES[m], lv, hp, pc.stats.spirit, pc.stats.get_res(Enums.Element.FIRE), boss_lv,
			boss.stats.strength, boss.dmg_mult, boss.max_hp])
		for mv in ZERO_MOVES:
			var d: float = boss._physical(float(SpecimenZero.BLOWS[mv[1]])).call(pc)
			print("  %-26s %5.0f  %4.0f%% of max HP%s" % [mv[0], d, d / hp * 100.0, "  (+ Burn in Meltdown)" if mv[1] != "arc" else ""])
		boss.free()
		pc.free()
		p.level = keep


## The Lunarch (step 330, R4-18; `-- boss=lunarch`): every blow is a kit share of its strength, cut by spirit and Water
## resistance (`Lunarch.move_deal`). Staged on the Skyreach entry fixture at the Moonwell's band top against the boss
## room's +3; the Royal's bar is Specimen Zero's blows x1.3 (HP and strength), so compare with `boss=zero`.
const LUNARCH_MOVES := [["gravity well (core push)", Tuning.RK_WELL_BLOW], ["tide ring", Tuning.RK_TIDE_BLOW],
	["mirror copy lane", 1.5]]


func _lunarch() -> void:
	var p := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	if not p:
		print("(no skyreach entry fixture)")
		return
	var def := RegionDef.by_key("skyreach")
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var band := def.dungeon_band_for_key("moon", m)   # step 343: was the citadel's band
		var lv := _stage_lv(band, m)   # step 343: `lv=` stages a measured arrival level
		var boss_lv := Difficulty.enemy_level(band.x, band.y, lv, m) + 3
		var keep := p.level
		p.level = lv
		var pc := PlayerController.new()
		pc.setup(p, SliceContent.form(p.form_id))
		pc.recompute_stats(true)
		_chips(pc)
		var boss := Lunarch.new()
		boss.setup("Lunarch", boss_lv, Enums.Variant.NORMAL, 7, m)
		var hp: float = pc.stats.hp
		print("\n== Lunarch, %s: player Lv %d (HP %d, SPI %d, Water res %.2f), boss Lv %d (STR %d, dmg x%.2f, HP %d)" % [
			Enums.MODE_NAMES[m], lv, hp, pc.stats.spirit, pc.stats.get_res(Enums.Element.WATER), boss_lv,
			boss.stats.strength, boss.dmg_mult, boss.max_hp])
		for mv in LUNARCH_MOVES:
			var d: float = DamageCalc.unblockable(boss.stats.strength * boss.dmg_mult * float(mv[1]) * Tuning.LUNARCH_DMG_MULT,
				pc.stats.spirit, pc.stats.get_res(Enums.Element.WATER))
			print("  %-26s %5.0f  %4.0f%% of max HP" % [mv[0], d, d / hp * 100.0])
		boss.free()
		pc.free()
		p.level = keep


## The Astrarch (step 331, R4-20; `-- boss=astrarch`): every blow is unblockable, cut by spirit and Thunder resistance
## (Astrarch._physical). Staged on the Skyreach entry fixture at the Starfall band's top, against the boss room's +3, and
## printed beside Specimen Zero's biggest blows for the same player (the Royals are at least 1.3x Zero).
const ASTRARCH_MOVES := [["a line of the room", Tuning.AS_RIM_BLOW], ["starfall (a ring)", Tuning.RK_STARFALL_BLOW], ["constellation line", Tuning.RK_LINES_BLOW],
	["comet charge (lane)", Tuning.RK_COMET_BLOW]]


## The Zenith Sovereign (step 334, R4-22; `-- boss=sovereign`): blows through ZenithSovereign.move_deal's formula (unblockable,
## cut by spirit and the element's resistance, x Tuning.ZS_DMG_MULT), staged on the Skyreach entry fixture at the citadel's band,
## beside Specimen Zero's slam and the Astrarch's biggest blow for the same player. HP is printed against Zero's (3x asked).
const SOVEREIGN_MOVES := [["zenith lance (a pillar)", Tuning.ZS_LANCE_BLOW, Enums.Element.NEUTRAL], ["orbit (a sphere)", Tuning.ZS_ORBIT_BLOW, Enums.Element.NEUTRAL],
	["crown pull", Tuning.ZS_PULL_BLOW, Enums.Element.NEUTRAL], ["corona beam (borrowed)", Tuning.RK_CORONA_BLOW, Enums.Element.FIRE],
	["sunfall pounce (borrowed)", Tuning.RK_POUNCE_BLOW, Enums.Element.FIRE], ["gravity well core (borrowed)", Tuning.RK_WELL_BLOW, Enums.Element.WATER],
	["tide ring (borrowed)", Tuning.RK_TIDE_BLOW, Enums.Element.WATER], ["starfall (borrowed)", Tuning.RK_STARFALL_BLOW, Enums.Element.THUNDER],
	["constellation line (borrowed)", Tuning.RK_LINES_BLOW, Enums.Element.THUNDER],
	["comet charge (Conjunction only)", Tuning.RK_COMET_BLOW, Enums.Element.THUNDER]]
## Step 342 (R4-23): the Conjunction's pairs, both blows landing together (each x Tuning.ZS_CONJ_MULT): none may one-shot.
const SOVEREIGN_PAIRS := [["sun+moon: well core + corona", 5, 3], ["moon+star: tide + starfall", 6, 7], ["sun+star: line + comet", 8, 9]]


func _sovereign() -> void:
	var p := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	if not p:
		print("(no skyreach entry fixture)")
		return
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:   # step 343: the whole ladder
		var band := _sky_band("citadel", m)   # step 343: was the base band, under SKYREACH_LEVEL_BONUS
		var lv := _stage_lv(band, m)   # step 343: `lv=` stages a measured arrival level
		var boss_lv := Difficulty.enemy_level(band.x, band.y, lv, m) + 3
		var keep := p.level
		p.level = lv
		var pc := PlayerController.new()
		pc.setup(p, SliceContent.form(p.form_id))
		pc.recompute_stats(true)
		_chips(pc)
		var boss := ZenithSovereign.new()
		boss.setup("Zenith Sovereign", boss_lv, Enums.Variant.NORMAL, 7, m)
		var zero := SpecimenZero.new()
		zero.setup("Specimen Zero", boss_lv, Enums.Variant.NORMAL, 7, m)
		var hp: float = pc.stats.hp
		print("\n== Zenith Sovereign, %s: player Lv %d (HP %d, SPI %d), boss Lv %d (STR %d, dmg x%.2f, HP %d = x%.2f of Specimen Zero's %d)" % [
			Enums.MODE_NAMES[m], lv, hp, pc.stats.spirit, boss_lv, boss.stats.strength, boss.dmg_mult, boss.max_hp, boss.max_hp / zero.max_hp, zero.max_hp])
		for mv in SOVEREIGN_MOVES:
			var d: float = DamageCalc.unblockable(boss.stats.strength * boss.dmg_mult * float(mv[1]) * Tuning.ZS_DMG_MULT, pc.stats.spirit, pc.stats.get_res(mv[2]))
			print("  %-30s %5.0f  %4.0f%% of max HP" % [mv[0], d, d / hp * 100.0])
		for pr in SOVEREIGN_PAIRS:
			var sum := 0.0
			for i in [pr[1], pr[2]]:
				var mv: Array = SOVEREIGN_MOVES[i]
				sum += DamageCalc.unblockable(boss.stats.strength * boss.dmg_mult * float(mv[1]) * Tuning.ZS_DMG_MULT * Tuning.ZS_CONJ_MULT,
					pc.stats.spirit, pc.stats.get_res(mv[2]))
			print("  pair %-28s %5.0f  %4.0f%% of max HP%s" % [pr[0], sum, sum / hp * 100.0, "  ONE-SHOT" if sum >= hp else ""])
		var zs: float = zero._physical(float(SpecimenZero.BLOWS.slam)).call(pc)
		print("  (Specimen Zero's slam, same player: %.0f = %.0f%% of max HP)" % [zs, zs / hp * 100.0])
		boss.free()
		zero.free()
		pc.free()
		p.level = keep


func _astrarch() -> void:
	var p := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	if not p:
		print("(no skyreach entry fixture)")
		return
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
		var band := _sky_band("star", m)   # step 343: was the base band, under SKYREACH_LEVEL_BONUS
		var lv := _stage_lv(band, m)   # step 343: `lv=` stages a measured arrival level
		var boss_lv := Difficulty.enemy_level(band.x, band.y, lv, m) + 3
		var keep := p.level
		p.level = lv
		var pc := PlayerController.new()
		pc.setup(p, SliceContent.form(p.form_id))
		pc.recompute_stats(true)
		_chips(pc)
		var boss := Astrarch.new()
		boss.setup("Astrarch", boss_lv, Enums.Variant.NORMAL, 7, m)
		var zero := SpecimenZero.new()
		zero.setup("Specimen Zero", boss_lv, Enums.Variant.NORMAL, 7, m)
		var hp: float = pc.stats.hp
		print("\n== Astrarch, %s: player Lv %d (HP %d, SPI %d, Thunder res %.2f), boss Lv %d (STR %d, dmg x%.2f, HP %d = x%.2f of Specimen Zero's %d)" % [
			Enums.MODE_NAMES[m], lv, hp, pc.stats.spirit, pc.stats.get_res(Enums.Element.THUNDER), boss_lv,
			boss.stats.strength, boss.dmg_mult, boss.max_hp, boss.max_hp / zero.max_hp, zero.max_hp])
		for mv in ASTRARCH_MOVES:
			var d: float = boss._physical(float(mv[1])).call(pc)
			print("  %-26s %5.0f  %4.0f%% of max HP" % [mv[0], d, d / hp * 100.0])
		var zs: float = zero._physical(float(SpecimenZero.BLOWS.slam)).call(pc)
		var zt: float = boss._physical(float(SpecimenZero.BLOWS.slam)).call(pc)
		print("  (Specimen Zero's slam, same player: %.0f = %.0f%% of max HP; the same share from the Astrarch: x%.2f)" % [zs, zs / hp * 100.0, zt / zs])
		boss.free()
		zero.free()
		pc.free()
		p.level = keep


func _solarch() -> void:
	var p := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	if not p:
		print("(no skyreach entry fixture)")
		return
	var def := RegionDef.by_key("skyreach")
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var band := def.dungeon_band_for_key("sun", m)
		var lv := _stage_lv(band, m)   # step 343: `lv=` stages a measured arrival level
		var boss_lv := Difficulty.enemy_level(band.x, band.y, lv, m) + 3
		var keep := p.level
		p.level = lv
		var pc := PlayerController.new()
		pc.setup(p, SliceContent.form(p.form_id))
		pc.recompute_stats(true)
		_chips(pc)
		var boss := Solarch.new()
		boss.setup("Solarch", boss_lv, Enums.Variant.NORMAL, 7, m)
		var hp: float = pc.stats.hp
		var res: float = pc.stats.get_res(Enums.Element.FIRE)
		print("\n== Solarch, %s: player Lv %d (HP %d, SPI %d, Fire res %.2f), boss Lv %d (STR %d, dmg x%.2f, HP %d)" % [
			Enums.MODE_NAMES[m], lv, hp, pc.stats.spirit, res, boss_lv, boss.stats.strength, boss.dmg_mult, boss.max_hp])
		for mv in SOLARCH_MOVES:
			var raw: float = boss.stats.strength * boss.dmg_mult * float(mv[1]) * Tuning.SOL_DMG_MULT * (1.0 + (Tuning.SOL_FIRE_BONUS if res <= 0.0 else 0.0))
			var d := DamageCalc.unblockable(raw, pc.stats.spirit, res)
			print("  %-26s %5.0f  %4.0f%% of max HP" % [mv[0], d, d / hp * 100.0])
		boss.free()
		pc.free()
		p.level = keep


## Step 343 (R4-27): a Skyreach dungeon's band as the game meets it on mode m (the region's level bonus included).
func _sky_band(k: String, m: Enums.Mode) -> Vector2i:
	return RegionDef.by_key("skyreach").dungeon_band_for_key(k, m)


## Step 343 (R4-27): the staged player's level on mode m: the band's top by default, or `lv=N` (a measured Normal
## arrival level) moved up by the mode's shift as every band is. The boss stays where the game puts it (enemy_level + 3).
func _stage_lv(band: Vector2i, m: Enums.Mode) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lv="):
			return int(a.substr(3)) + Difficulty.mode_shift(band.x, band.y, m)
	return band.y + Difficulty.mode_shift(band.x, band.y, m)


## Step 343 (R4-27), the gear-check table: `chips=N` gives the staged player N Beta resistance chips (the Normal grade,
## Tuning.SKY_SHOP_GRADE) in each of Fire, Water and Thunder, the three Skyreach elements; 0 by default.
func _chips(pc: PlayerController) -> void:
	var n := 0
	var res0 := OS.get_cmdline_user_args().has("res0")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("chips="):
			n = int(a.substr(6))
	for e in [Enums.Element.FIRE, Enums.Element.WATER, Enums.Element.THUNDER]:
		if res0:   # `res0`: none of the form's own resistances (Cindrel's line is Fire 150, Water -50), gear only
			pc.stats.resistances[e] = 0.0
		pc.stats.resistances[e] += n * float(Tuning.CHIP_VALUES.resist[Tuning.SKY_SHOP_GRADE])


## Step 388 (`-- boss=hard`): one strike of every boss's extra attack (HardMove), Hard to Nightmare, as a share of the player's max HP:
## the Skyreach entry build at Lv 66 / 74 / 82 against a boss at the mode's lead + 3. A one-shot is marked.
func _hard_moves() -> void:
	var p := SaveService.load_progress("res://tests/fixtures/skyreach_entry.json")
	print("%-18s %s" % ["one strike", "Hard  Very Hard  Nightmare"])
	for kind in HardMove.DATA:
		var row := "%-18s" % kind
		for m in [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
			p.level = [0, 66, 74, 82][m]
			var pc := PlayerController.new()
			pc.setup(p, SliceContent.form(p.form_id))
			pc.recompute_stats(true)
			_chips(pc)
			var boss: Enemy = SliceContent.make_enemy(kind)
			boss.setup(kind, p.level + int(Tuning.MODE_LEVEL_LEAD[m]) + 3, Enums.Variant.NORMAL, 7, m)
			var scale: float = {"Solarch": Tuning.SOL_DMG_MULT, "Lunarch": Tuning.LUNARCH_DMG_MULT, "Astrarch": Tuning.AS_DMG_MULT,
				"Zenith Sovereign": Tuning.ZS_DMG_MULT}.get(kind, float(HardMove.DATA[kind].get("dmg", 1.0)))
			var el: int = HardMove.DATA[kind].element
			var res: float = pc.stats.get_res(el)
			var d := DamageCalc.unblockable(boss.stats.strength * boss.dmg_mult * Tuning.HARD_MOVE_BLOW * scale, pc.stats.spirit, res)
			row += "  %3.0f%%%s" % [d / pc.stats.hp * 100.0, " ONE-SHOT" if d >= pc.stats.hp else ""]
			boss.free()
			pc.free()
		print(row)


## The Knellborn (step 427; `-- boss=knellborn`): each blow through `blow_on`, on the measured kits (BuildStages) that start Hard, Very Hard and
## Nightmare, at the level their floor meets them. Target: a third to a half of max HP for a big blow, a tenth to a fifth for a ring.
const KNELL_MOVES := {"Tolmarrow": [["ring (each)", Tuning.KB_RING_BLOW], ["roll (each lane)", Tuning.KB_ROLL_BLOW], ["claw slam", 2.9], ["brine rain (each)", 1.9],
	["tide cross (each arm)", 2.4], ["storm (off a safe tile)", 3.2]],
	"Bellwether": [["ring (each)", Tuning.KB_RING_BLOW], ["charge (each lane)", Tuning.KB_ROLL_BLOW], ["horn hook", 2.9], ["rot rain (each)", 1.5],
	["roots (each)", 2.2], ["rot tide", 2.6], ["ghost ram / flock", 1.9]],
	"Klaxon": [["ring (each)", Tuning.KB_RING_BLOW], ["hammer (each)", Tuning.KB_HAMMER_BLOW], ["pincer snap", 2.9], ["low sweep (each arm)", 1.7],
	["vents (each)", 1.8], ["rails (each)", 2.3], ["beat (each)", 1.5]],
	"Vesper": [["ring (each)", Tuning.KB_RING_BLOW], ["resound, a mark", Tuning.KB_RESOUND_BLOW[0]], ["it again", Tuning.KB_RESOUND_BLOW[1]],
	["both", Tuning.KB_RESOUND_BLOW[0] + Tuning.KB_RESOUND_BLOW[1]], ["wing cut", 2.6], ["cut again", 1.6], ["star / well again", 1.7], ["comet", Vesper.COMET_BLOW]]}
const KNELL_ZONE := {"Tolmarrow": [DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX], "Bellwether": [BlightrootHollow.ZONE_MIN, BlightrootHollow.ZONE_MAX],
	"Klaxon": [Crucible.ZONE_MIN, Crucible.ZONE_MAX], "Vesper": [SkyreachField.CITADEL_BAND.x + Tuning.SKYREACH_LEVEL_BONUS[1], SkyreachField.CITADEL_BAND.y + Tuning.SKYREACH_LEVEL_BONUS[1]]}


func _knellborn() -> void:
	for kind in KNELL_MOVES:
		for key in [&"hard", &"very_hard", &"nightmare"]:
			for tier in BuildStages.TIERS:
				var s := BuildStages.stage(key)
				var p := PlayerProgress.new()
				p.level = s.level
				p.mode = s.mode
				BuildStages.equip_kit(p, BuildStages.KITS[key][tier], BuildStages.form_at(key), &"crit", true)
				var pc := PlayerController.new()
				pc.setup(p, SliceContent.form(p.form_id))
				pc.recompute_stats(true)
				var lv := Difficulty.enemy_level(KNELL_ZONE[kind][0], KNELL_ZONE[kind][1], p.level, s.mode) + Tuning.KB_FLOOR_LEVELS + 3
				var boss: Knellborn = SliceContent.make_enemy(kind)
				boss.setup(kind, lv, Enums.Variant.NORMAL, 7, s.mode)
				var hp: float = pc.stats.hp
				var line := PackedStringArray()
				for mv in KNELL_MOVES[kind]:
					line.append("%s %.0f%%" % [mv[0], boss.blow_on(pc, mv[1], boss.element) / hp * 100.0])
				print("%s %s:%s Lv %d (HP %d) vs Lv %d (HP %d): %s" % [kind, key, tier, p.level, hp, lv, boss.max_hp, ", ".join(line)])
				boss.free()
				pc.free()
