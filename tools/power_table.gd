extends SceneTree
## Step 369 (GDD 22 "Build progression"): how strong a player is as they enter each stage, for three tiers of build
## (BuildStages), against that stage's enemies. Every cell is a real fight: a PlayerController with the build's gear,
## trees, chips, perks and relics swings its weapon at a training enemy for SECS game seconds, so combos, crits, triggers,
## statuses, echoes and Prime waves all count. All cells fight at once; about half a minute.
##
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/power_table.gd [-- form=magmaul kind=crit play=charge
##       save=<path to a save> at=skyreach   (adds that save as a row at that stage, tier "save")
##       (always ends with BOSSES: nonstop seconds to kill every boss on every mode, thin / expected / strong)
##       csv=<out.csv>   write=fixtures     (writes tests/fixtures/<region>_entry.json from the expected tier)]
##
## Columns: dps = damage a second after the enemy's defence; regular / elite / boss = seconds to kill the stage's middle
## regular, an Elite of it, and the region's boss (nonstop hitting: a person takes longer); blows = plain blows of the
## middle regular you survive (no block, guard or heal). x thin = dps against the thin tier. `!` = outside
## BuildStages.TARGETS.
## play=charge: every swing is held into a fully charged blow (press, hold, release), what Magmaul's tree is
## built for (its default; the others default to play=swing).
## Not counted: spells, parries, kill triggers (the enemy never dies), and movement.

const SECS := 30.0
const KINDS := {
	"saltmere": ["Gullrake", "Gristlehop", "Siltmaw", "Stormwing", "Reedlash", "Mirebulb", "Hexlantern", "Tidepot", "Rustcarapace"],
	"gloamfen": Encounter.REGION2_KINDS, "aetherworks": Encounter.REGION3_KINDS, "skyreach": Encounter.REGION4_KINDS}
const BOSS := {"saltmere": "Spire Leviathan", "gloamfen": "Gloam Matriarch", "aetherworks": "Specimen Zero", "skyreach": "Solarch"}
const BOSS_LEAD := 3   # a region's boss stands this far over its floor
const POOL := 1.0e7    # the training enemy's HP: it never dies

var line := &"pyrefang"
var kind := &"crit"
var play := "swing"
var cells: Array = []


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var opt := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		opt[kv[0]] = kv[1] if kv.size() > 1 else ""
	line = StringName(opt.get("form", "pyrefang"))
	kind = StringName(opt.get("kind", "crit"))
	play = opt.get("play", "charge" if line == &"magmaul" else "swing")
	if opt.get("write", "") == "fixtures":
		_write_fixtures()
		quit(0)
		return
	seed(369)
	await process_frame
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	world.add_child(floor_body)
	for s in BuildStages.STAGES:
		for tier in BuildStages.TIERS:
			_add(world, s, tier, BuildStages.make(s.key, tier, line, kind))
	if opt.has("save"):
		var at := BuildStages.stage(StringName(opt.get("at", "skyreach")))
		var p := SaveService.load_progress(opt.save)
		if p == null or at.is_empty():
			print("FAIL no save at %s, or no stage %s" % [opt.save, opt.get("at", "skyreach")])
			quit(1)
			return
		_add(world, at, &"save", p)
	var t := 0.0
	while t < SECS:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		for c in cells:
			var pc: PlayerController = c.pc
			pc.global_position = c.at
			pc.look_at(c.enemy.global_position, Vector3.UP)
			pc.hp = pc.max_hp
			c.hold -= 1.0 / Engine.physics_ticks_per_second
			if pc._swing_cd > 0.0 or c.hold > 0.0:
				continue
			if play == "charge" and c.held:
				pc.charge_attack()
			else:
				pc.attack_once()
				c.hold = pc.charge_needed() if play == "charge" else 0.0
			c.held = not c.held
	_report(opt.get("csv", ""))
	quit(0)


func _add(world: Node3D, s: Dictionary, tier: StringName, p: PlayerProgress) -> void:
	var lv := BuildStages.enemy_level(s.key, p.level)
	var mid := _middle(s.region, lv, s.mode)
	var e := SliceContent.make_enemy(mid)
	e.setup(mid, lv, Enums.Variant.NORMAL, 3, s.mode)
	world.add_child(e)
	var at := Vector3(60.0 * cells.size(), 0.0, 0.0)
	e.global_position = at
	e.set_physics_process(false)
	var c := {"stage": s, "tier": tier, "p": p, "enemy": e, "elv": lv, "mid": mid, "hp": e.max_hp, "def": e.stats.defense,
		"blow": e.stats.strength * e.dmg_mult, "hold": 0.0, "held": false}
	e.max_hp = POOL
	e.hp = POOL
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(p.form_id))
	world.add_child(pc)
	pc.rng.seed = 369
	pc.build.rng.seed = 369
	c.pc = pc
	c.at = at + Vector3(0, 0, e.hit_radius() + pc.weapon.reach * 0.6)
	pc.global_position = c.at
	var b := SliceContent.make_enemy(BOSS[s.region])
	b.setup(BOSS[s.region], lv + BOSS_LEAD, Enums.Variant.NORMAL, 3, s.mode)
	c.boss_hp = b.max_hp
	c.boss_def = b.stats.defense
	b.free()
	cells.append(c)


## The region's middle regular at this level: the median by HP behind its defence.
func _middle(region: String, lv: int, mode: int) -> String:
	var list: Array = []
	for k in KINDS[region]:
		var e := SliceContent.make_enemy(k)
		e.setup(k, lv, Enums.Variant.NORMAL, 3, mode)
		list.append([e.max_hp / DamageCalc.mitigation(e.stats.defense), k])
		e.free()
	list.sort()
	return list[list.size() / 2][1]


func _report(csv: String) -> void:
	print("\nPOWER TABLE  %s line (%s), %s build, play=%s, %d s a fight" % [line, BuildStages.WEAPON[line], kind, play, int(SECS)])
	print("%-16s %-9s %3s %4s %6s %6s %5s %8s %7s %7s %6s %6s" % ["entering", "tier", "lv", "foe", "HP", "DEF", "atk", "dps", "regular", "elite", "boss", "blows"])
	var out := ["stage,tier,est,level,enemy_level,middle,hp,def,atk,str,dps,x_thin,regular_s,elite_s,boss_s,blows"]
	var off := 0
	var thin := {}
	for c in cells:
		var pc: PlayerController = c.pc
		var dps: float = (POOL - c.enemy.hp) / SECS
		var raw := dps / DamageCalc.mitigation(c.def)
		var st := pc.stats
		var em := VariantRoller.mults(Enums.Variant.ELITE)
		var reg: float = c.hp / dps
		var elite: float = c.hp * em.hp / (raw * DamageCalc.mitigation(c.def * em.def))
		var boss: float = c.boss_hp / (raw * DamageCalc.mitigation(c.boss_def))
		var hurt := DamageCalc.physical(0.0, c.blow, 0.0, 1.0, st.defense, 0.0) * (1.0 + pc.progress.equipment.glass_taken())
		var blows := pc.max_hp / hurt
		if c.tier == &"thin":
			thin[c.stage.key] = dps
		var x: float = dps / thin[c.stage.key]
		var why := BuildStages.judge(c.tier, reg, blows, x)
		off += 1 if why != "" else 0
		print("%-16s %-9s %3d %4d %6d %6d %5d %8d %6.1fs %6.1fs %5ds %6.1f  x%.1f%s%s" % [c.stage.name + ("*" if c.stage.est else ""), c.tier,
			pc.progress.level, c.elv, pc.max_hp, st.defense, pc.weapon_item.shown_atk(), dps, reg, elite, boss, blows, x,
			"  ! " if why != "" else "", why])
		out.append(",".join([c.stage.key, c.tier, c.stage.est, pc.progress.level, c.elv, c.mid, roundi(pc.max_hp), roundi(st.defense),
			roundi(pc.weapon_item.shown_atk()), roundi(st.strength), roundi(dps), snappedf(x, 0.01), snappedf(reg, 0.01),
			snappedf(elite, 0.1), roundi(boss), snappedf(blows, 0.1)].map(func(v): return str(v))))
	_boss_grid()
	print("* = an estimated stage (no measured arrival yet)\n%d off target" % off)
	if csv != "":
		var f := FileAccess.open(csv, FileAccess.WRITE)
		f.store_string("\n".join(out) + "\n")


## The bot's region starts: each keeps its story flags, records, disks and spare gear; level, form, trees, tech and worn
## gear become the stage's expected build. The Spire's fixture is a measured bot run and is left alone.
func _write_fixtures() -> void:
	for key in [&"gloamfen", &"aetherworks", &"skyreach"]:
		var path := RegionDef.by_key(String(key)).entry_fixture()
		var p := SaveService.load_progress(path)
		p.level = BuildStages.stage(key).level
		p.xp = 0
		p.inventory.gear.clear()
		p.equipment = Equipment.new()
		p.fav_weapons = [null, null, null, null]
		p.modes_unlocked = []   # a player on their first Normal run has no other mode open (step 341)
		p.tree_nodes.clear()
		p.ascendancy.clear()
		BuildStages.equip_kit(p, BuildStages.KITS[key][&"expected"], BuildStages.form_at(key, line), kind, true)
		print("%s %s" % ["wrote" if SaveService.save(p, path) else "FAILED", path])


## Step 385: every boss in every mode. Levels a region is met at (Hard's are the Hard start plus what the bot gained per dungeon; Very
## Hard's and Nightmare's are guesses); damage a second between two measured rows is interpolated by level.
const BOSSES := {"saltmere": ["Sluiceguard", "Spire Leviathan", "Tolmarrow", "Lode Warden", "Wickgulper"], "gloamfen": ["Thornwarden", "Gloam Matriarch", "Bellwether"],
	"aetherworks": ["Patient Nine", "Custodian", "Specimen Zero", "Klaxon"], "skyreach": ["Solarch", "Lunarch", "Astrarch", "Zenith Sovereign", "Vesper"]}
const MET_AT := {"saltmere": [8, 60, 87, 99], "gloamfen": [18, 66, 91, 99], "aetherworks": [44, 74, 95, 99], "skyreach": [54, 80, 98, 99]}


func _boss_grid() -> void:
	var raw := {}
	for tier in BuildStages.TIERS:
		raw[tier] = []
		for c in cells:
			if c.tier == tier:
				raw[tier].append([c.pc.progress.level, (POOL - c.enemy.hp) / SECS / DamageCalc.mitigation(c.def)])
	print("\nBOSSES: nonstop seconds to kill, thin / expected / strong (a boss's openings, dives and shields come on top)")
	print("%-18s %s" % ["", " ".join(Enums.MODE_NAMES.map(func(m): return "%-22s" % m))])
	for region in BOSSES:
		for b in BOSSES[region]:
			var cols: Array = []
			for m in 4:
				var plv: int = MET_AT[region][m]
				var r := RegionDef.by_key(region)
				var band := r.dungeon_band_for(m)
				var e := SliceContent.make_enemy(b)
				e.setup(b, Difficulty.enemy_level(band.x, band.y, plv, m) + BOSS_LEAD + (Tuning.KB_FLOOR_LEVELS if e is Knellborn else 0), Enums.Variant.NORMAL, 3, m)
				var ts: Array = BuildStages.TIERS.map(func(t): return "%d" % roundi(e.max_hp / (_at_level(raw[t], plv) * DamageCalc.mitigation(e.stats.defense))))
				cols.append("%-22s" % (" / ".join(ts)))
				e.free()
			print("%-18s %s" % [b, " ".join(cols)])


## Damage a second at player level `lv`, on a log line between the rows either side.
func _at_level(rows: Array, lv: float) -> float:
	for i in range(1, rows.size()):
		if lv <= rows[i][0]:
			var t := clampf((lv - rows[i - 1][0]) / float(rows[i][0] - rows[i - 1][0]), 0.0, 1.0)
			return exp(lerpf(log(rows[i - 1][1]), log(rows[i][1]), t))
	return rows[-1][1]
