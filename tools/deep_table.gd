extends "res://tools/power_table.gd"
## Step 484: the Lantern Deep's balance on one page (GDD 20 "Balance pass"). The builds and their damage are power_table's own (real swings at
## a training enemy); the Deep's fights, bosses and economy are then worked out for them, depth by depth, on every mode.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/deep_table.gd -- fights        (and beside it -- economy)
## FIGHTS   foe = its level and Overload; regular / elite = seconds of nonstop hitting for the last stand's middle regular and its Elite;
##          stops = the same for everything the beetle's stops and the last stand send (a trip's fighting, one at a time); blow = a plain blow of
##          the hardest-hitting regular, share of max HP, no block.
## The "omega" rows read finished Omega / everything (ascended, Pure-cut, Aetherforged) instead.
## BOSSES   nonstop seconds to kill (openings and x1.5 while open not counted), and the biggest blow as a share of max HP.
## ECONOMY  deepglass and glowmoss, a trip at each depth: the seams of real caves, both kinds.

const ROWS := [      # mode, stage, tier, player level, depths
	[0, &"gloamfen", 13, [1, 3, 6, 9, 11]], [0, &"gloamfen", 24, [6, 9, 11, 12]], [0, &"aetherworks", 41, [6, 12, 16, 20]], [0, &"skyreach", 51, [12, 16, 20, 30]],
	[1, &"hard", 58, [1, 6, 12, 20, 30]], [1, &"hard", 74, [12, 20, 30]],
	[2, &"very_hard", 85, [1, 6, 12, 20, 30]],
	[3, &"nightmare", 99, [1, 6, 12, 20, 30, 40]], [3, &"omega", 99, [12, 20, 30, 40]]]


var _foes := {}       # what setup() gives an enemy, once per kind, variant, depth, level and mode
var _spare: Array = []


## `-- economy`: that page alone (no fights needed, seconds); `-- fights`: the other two.
func _go() -> void:
	var args := OS.get_cmdline_user_args()
	if "economy" in args:
		_packs()
		_economy()
		quit(0)
		return
	await super()


func _add(world: Node3D, s: Dictionary, tier: StringName, p: PlayerProgress) -> void:
	super(world, s, tier, p)
	if s.key == &"nightmare" and tier == &"strong":
		for id: StringName in [&"zeta", &"omega", &"aether"]:
			var fin := PlayerProgress.new()
			fin.level = Tuning.LEVEL_CAP
			fin.mode = Enums.Mode.NIGHTMARE
			BuildStages.equip_finished(fin, id, line, kind)
			super(world, s, id, fin)


func _cell(key: StringName, tier: StringName) -> Dictionary:
	for c in cells:
		if c.stage.key == key and c.tier == tier:
			return c
	return {}


## Raw damage a second (before defence) of a tier at a level: measured rows, on a log line between them.
func _raw(tier: StringName, lv: int) -> float:
	var rows := []
	for c in cells:
		if c.tier == tier:
			rows.append([c.pc.progress.level, (POOL - c.enemy.hp) / SECS / DamageCalc.mitigation(c.def)])
	return _at_level(rows, lv)


## The player of a row: the stage's own build, or the same build at another level (its trees and gear unchanged, its damage interpolated).
func _who(key: StringName, tier: StringName, lv: int) -> Dictionary:
	if key == &"omega":
		var o := _cell(&"nightmare", &"omega" if tier != &"strong" else &"aether")
		if o.is_empty():
			return {}
		return {"pc": o.pc, "raw": (POOL - o.enemy.hp) / SECS / DamageCalc.mitigation(o.def)}
	var c := _cell(key, tier)
	if lv == c.pc.progress.level:
		return {"pc": c.pc, "raw": _raw(tier, lv)}
	var p := BuildStages.make(key, tier, line, kind)
	p.level = lv
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	pc.recompute_stats(true)
	_spare.append(pc)
	return {"pc": pc, "raw": _raw(tier, lv)}


func _foe(k: String, depth: int, plv: int, mode: int, v := Enums.Variant.NORMAL, lead := 0) -> Enemy:
	var e := SliceContent.make_enemy(k)
	e.overload = DeepChart.overload(depth)
	var b := DeepChart.band(depth, mode)
	e.setup(k, Difficulty.enemy_level(b.x, b.y, plv, mode) + lead, v, 3, mode)
	return e


## [HP, defence, blow, level] of one.
func _nums(k: String, depth: int, plv: int, mode: int, v := Enums.Variant.NORMAL) -> Array:
	var key := [k, depth, plv, mode, v]
	if not _foes.has(key):
		var e := _foe(k, depth, plv, mode, v)
		_foes[key] = [e.max_hp, e.stats.defense, e.stats.strength * e.dmg_mult, e.level]
		e.free()
	return _foes[key]


func _secs(n: Array, raw: float) -> float:
	return n[0] / (raw * DamageCalc.mitigation(n[1]))


func _report(_csv: String) -> void:
	print("\nFIGHTS: expected / strong build")
	print("%-10s %-12s %4s %5s %-8s %-13s %-13s %-13s %-13s" % ["mode", "build", "lv", "depth", "foe", "regular s", "elite s", "a trip s", "blow %"])
	for r in ROWS:
		var who := [_who(r[1], &"expected", r[2]), _who(r[1], &"strong", r[2])].filter(func(w): return not w.is_empty())
		for depth: int in r[3]:
			var cols := [[], [], [], []]
			var lv := 0
			for w in who:
				var pc: PlayerController = w.pc
				var reg := _nums("Siltmaw", depth, r[2], r[0])
				var el := _nums("Siltmaw", depth, r[2], r[0], Enums.Variant.ELITE)
				lv = reg[3]
				cols[0].append("%.1f" % _secs(reg, w.raw))
				cols[1].append("%.0f" % _secs(el, w.raw))
				cols[2].append("%.0f" % _trip(depth, r[2], r[0], w.raw))
				var worst := 0.0
				for k in ["Siltmaw", "Gristlehop", "Rustcarapace", "Mirebulb"]:
					worst = maxf(worst, DamageCalc.physical(0.0, _nums(k, depth, r[2], r[0])[2], 0.0, 1.0, pc.stats.defense, 0.0) / pc.stats.hp)
				cols[3].append("%.0f" % (worst * 100.0))
			print("%-10s %-12s %4d %5d %-8s %-13s %-13s %-13s %-13s" % [Enums.MODE_NAMES[r[0]], r[1], r[2], depth, "%d O%d" % [lv, DeepChart.overload(depth)],
				" / ".join(cols[0]), " / ".join(cols[1]), " / ".join(cols[2]), " / ".join(cols[3])])
	_bosses()
	for pc in _spare:
		pc.free()


## Everything a cave's stops and last stand send, hit one at a time: the middle of six caves.
func _trip(depth: int, plv: int, mode: int, raw: float) -> float:
	var all := []
	for s in 6:
		var stops: int = DeepMap.make(484 + s * 77, depth).stops.size()
		var f := DeepFights.roll(484 + s * 77, stops)
		var t := 0.0
		for fight: Array in f.stops + [f.stead]:
			for wave: Array in fight:
				for en: Dictionary in wave:
					t += _secs(_nums(en.kind, depth, plv, mode, en.get("variant", Enums.Variant.NORMAL)), raw) * int(en.count)
		all.append(t)
	all.sort()
	return all[3]


func _bosses() -> void:
	print("\nBOSSES: nonstop s, and the biggest blow in % of max HP: expected / strong")
	for r in ROWS:
		var depths: Array = (r[3] as Array).filter(func(d): return d == 12 or d % 10 == 0 and d >= 20)
		var who := [_who(r[1], &"expected", r[2]), _who(r[1], &"strong", r[2])].filter(func(w): return not w.is_empty())
		for depth: int in depths:
			var k := "Lode Warden" if depth == 12 else "Wickgulper"
			var big: float = (Tuning.LW_BLOWS if depth == 12 else Tuning.WG_BLOWS).values().max()
			var t := []
			var b := []
			var lv := 0
			for w in who:
				var e := _foe(k, depth, r[2], r[0], Enums.Variant.NORMAL, BOSS_LEAD)
				lv = e.level
				t.append("%.0f" % _secs([e.max_hp, e.stats.defense], w.raw))
				b.append("%.0f" % (e.call("blow_on", w.pc, big, Enums.Element.DARK) / w.pc.stats.hp * 100.0))
				e.free()
			print("%-10s %-12s Lv %3d  depth %2d  %-12s %d O%d   %-12s s   %-9s %%" % [Enums.MODE_NAMES[r[0]], r[1], r[2], depth, k, lv, DeepChart.overload(depth),
				" / ".join(t), " / ".join(b)])


## Threat points (GDD 08) of every wave the Deep can send, and what a whole trip costs a skilled player: 0.9% of max HP x points squared.
func _packs() -> void:
	print("\nPACKS: threat points a wave (light 2-4.5, standard 4.5-8, heavy 8-11)")
	for list: Array in [["first stop", DeepFights.OPENERS], ["later stop", DeepFights.MIDS], ["last stand", DeepFights.STANDS], ["dark pocket", DeepFights.LURKS], ["gate lamp", [DeepFights.GATE_LAMP]]]:
		print("  %-12s %s" % [list[0], "   ".join((list[1] as Array).map(func(f): return " + ".join((f as Array).map(func(w): return "%.1f" % Encounter.wave_cost(w)))))])
	for stops in [2, 3, 4]:
		var all := []
		for s in 24:
			var f := DeepFights.roll(484 + s * 77, stops)
			var t := 0.0
			for fight: Array in f.stops + [f.stead]:
				for wave: Array in fight:
					t += 0.9 * pow(Encounter.wave_cost(wave), 2.0)
			all.append(t)
		all.sort()
		print("  a trip of %d stops: %d%% of max HP (%d-%d), pockets left alone" % [stops, all[12], all[0], all[-1]])


func _economy() -> void:
	print("\nECONOMY: deepglass a trip (middle of 8 caves): road seams + lampstead, then every seam; and the glowmoss to go there, pressing on")
	for depth in [1, 2, 3, 4, 5, 6, 8, 9, 11, 13, 16, 20, 30]:
		var road := []
		var full := []
		for s in 8:
			var seg := DeepSegment.new()
			seg.prepare(DeepMap.make(4840 + s * 31, depth))
			var a := 0
			var b := 0
			for pc: Array in seg.map.pieces:
				if not String(pc[0]).begins_with("seam"):
					continue
				var at := seg.spot(pc[1], pc[2])      # as DeepSegment builds it: rich out in a pocket
				var cell := seg.layout.cell_of(at)
				var rich: bool = DeepMap.POCKETS.contains(seg.layout.at(cell.x, cell.y)) or seg.road.get_closest_point(at).distance_to(at) > 14.0
				var worth := DeepChart.glass(Tuning.DEEP_SEAM_GLASS[int(rich)], depth)
				a += 0 if rich else worth
				b += worth
			var stead := DeepChart.glass(Tuning.DEEP_TRIP_GLASS, depth)
			road.append(a + stead)
			full.append(b + stead)
			seg.free()
		road.sort()
		full.sort()
		@warning_ignore("integer_division")
		var moss: int = Tuning.DEEP_MOSS.base + mini((depth - 1) / 2, int(Tuning.DEEP_MOSS.most))
		print("  depth %2d   %3d by the road, %3d with every seam   moss %d (= %d deepglass from Marrow)" % [depth, road[4], full[4], moss, moss * int(Tuning.DEEP_MOSS.price)])
	print("  every upgrade: %d x %d = %d deepglass" % [DeepShop.UPGRADES.size(), Tuning.DEEP_PRICES.reduce(func(x, y): return x + y), DeepShop.UPGRADES.size() * Tuning.DEEP_PRICES.reduce(func(x, y): return x + y)])
