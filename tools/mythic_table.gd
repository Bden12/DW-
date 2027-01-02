extends "res://tools/power_table.gd"
## What each boss Mythic's power is worth (docs/PLAN-boss-mythics.md rule 7, row BM3): power_table's armor page, with the same piece of the same
## family worn bare, with each perk it could have rolled, and with its power. `v best` is against the best of those perks: the budget is 1.15 for
## a weapon, 1.10 for a core or board.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/mythic_table.gd -- armor only=<id> [stage=hard tier=expected kind=crit play=mix foe=guard|parry boss foes=5]
## A player steps on to a lit tile (Safe Tiles), as its owner would. A training enemy never dies, so kill powers and perks read as nothing.

const NONE := &"-"


func _process(delta: float) -> bool:
	for c: Dictionary in cells:
		var z: MythicZero = c.pc.myth.zero
		if c.pc.myth.wears(MythicZero.LOCK):   # its owner aims all the while
			c["aimed"] = float(c.get("aimed", 0.0)) + 1.0 / Engine.physics_ticks_per_second
			z._aim = c.enemy
			z._aim_t = c.aimed
			z.look_at(c.enemy)
			if z._aim_t == 0.0:
				c.aimed = 0.0
		if c.pc.myth.holds(MythicZero.SWEEP) and c.has("t0"):   # held for most of the fight: 1.5 s of plain fire, 6 s of beam, the vent
			var t := fmod(c.t0, 8.5)
			if t >= 1.5 and t < 7.5:
				z.hold(t)
				c.hold = 0.1
			elif z.beaming:
				z.let_go()
		c["t0"] = float(c.get("t0", 0.0)) + 1.0 / Engine.physics_ticks_per_second
		if not c.has("home"):
			c["home"] = c.at
		c.at = c.home
		for s: MythicSpot in c.pc.myth.of(&"bm_safe_tiles"):   # its near edge, still in reach of the enemy
			var to: Vector3 = (c.enemy.global_position - s.global_position) * Vector3(1, 0, 1)
			c.at = s.global_position + to.normalized() * (float(BossMythics.value(&"bm_safe_tiles", "radius")) - 0.15)
			c.at.y = c.home.y
			break
	return super(delta)


func _add_armor(world: Node3D, s: Dictionary, tier: StringName, _part: String, only: String) -> void:
	var id := StringName(only)
	var row: Dictionary = BossMythics.ROWS[id]
	var perks: Array = WeaponPerks.pool(row.family) if row.weapon else ArmorPerks.pool(row.family)
	for perk: StringName in [NONE] + perks + [id]:
		for i in seeds:
			if row.weapon:
				BuildStages.weapon_instead = row.family
			var p := BuildStages.make(s.key, tier, line, kind)
			if row.weapon:
				p.equipment.weapon.perk = &"" if perk == NONE else perk
			else:
				for a in PLAIN:
					BuildPresets.wear(p, a[0], a[1])
				BuildPresets.wear(p, row.family, &"" if perk == NONE or perk == id else perk)
				if perk == id:
					(p.equipment.core if SliceContent.armor(row.family).slot == ArmorDef.Slot.CORE else p.equipment.board).perk = id
			_add(world, s, tier, p)
			var c: Dictionary = cells[-1]
			c.pc.rng.seed = 369 + i
			c.pc.build.rng.seed = 369 + i
			c.set = perk
			c.pc.weapon_hit.connect(func(_e, _r, _g): c["hits"] = int(c.get("hits", 0)) + 1)
			if as_boss:
				for o in c.pack:
					o.boss_rank = "boss"


func _armor() -> void:
	var rows: Array = []
	for i in range(0, cells.size(), seeds):
		var got := cells.slice(i, i + seeds)
		rows.append([got[0].set, got.reduce(func(a, c): return a + c.pack.reduce(func(sum, o): return sum + POOL - o.hp, 0.0) / SECS, 0.0) / seeds,
			got.reduce(func(a, c): return a + float(c.get("lost", 0.0)), 0.0) / seeds * 60.0 / SECS * 100.0, got.reduce(func(a, c): return a + int(c.get("hits", 0)), 0) / seeds])
	var best := 0.0
	var mine: Array = rows[-1]
	for r in rows.slice(0, -1):
		best = maxf(best, r[1])
	for r in rows:
		print("  %-16s %8d  %4d%% of bare  lost %3d%%  hits %d" % [r[0], r[1], roundi(r[1] / rows[0][1] * 100.0), roundi(r[2]), r[3]])
	print("MYTHIC %s [%s play=%s%s foes=%d]: %d%% of bare, %d%% of its best rolled perk; HP lost a minute %d%% (bare %d%%)" % [mine[0], kind, play, " foe=" + foe if foe != "" else "", foes,
		roundi(mine[1] / rows[0][1] * 100.0), roundi(mine[1] / best * 100.0), roundi(mine[2]), roundi(rows[0][2])])
