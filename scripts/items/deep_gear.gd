class_name DeepGear
extends RefCounted
## Step 676 (playtest 6 row G; GDD 20 "Deep gear"): seven pieces found only in the Lantern Deep. Each is an existing family with a
## fixed perk of its own in place of the rolled one, so a piece IS Deep gear when `GearItem.perk` is an id from ROWS: nothing else is
## saved. The ids are never in WeaponPerks.pool or ArmorPerks.pool, which is what keeps them out of shops, rerolls, caches, Faults and
## chests elsewhere; TestArena._deep_find is the one place that makes them. Numbers: Tuning.DEEP_GEAR, DEEP_GEAR_DROP, DEEP_GEAR_LIGHT.

const SOURCE := &"deep_gear"
const ROWS := {
	&"deep_afterglow": {"family": "Scout Board", "weapon": false, "name": "Wickbearer Board", "perk": "Afterglow"},
	&"deep_embrace": {"family": "Bulwark Board", "weapon": false, "name": "Duskward Board", "perk": "Dark Embrace"},
	&"deep_lamplighter": {"family": "Bark Plate", "weapon": false, "name": "Lampwright Plate", "perk": "Lamplighter"},
	&"deep_tithe": {"family": "Tide Mail", "weapon": false, "name": "Hushglass Mail", "perk": "Dark Tithe"},
	&"deep_lampwake": {"family": "Longblade", "weapon": true, "name": "Lantern Longblade", "perk": "Lampwake"},
	&"deep_brand": {"family": "Warhammer", "weapon": true, "name": "Lantern Warhammer", "perk": "Brand of Light"},
	&"deep_tracer": {"family": "Rifle", "weapon": true, "name": "Lantern Rifle", "perk": "Tracer"},
}
const LIT := &"deep_brand_until"      # on an enemy: Reactions.now() at which its brand goes out


static func has(id: StringName) -> bool:
	return ROWS.has(id)


static func is_deep(g: GearItem) -> bool:
	return g != null and has(g.perk)


## A saved id this piece can carry.
static func valid(is_weapon: bool, family: String, id: StringName) -> bool:
	return has(id) and ROWS[id].weapon == is_weapon and ROWS[id].family == family


static func piece_name(id: StringName) -> String:
	return ROWS[id].name


static func display_name(id: StringName) -> String:
	return ROWS[id].perk if has(id) else ""


static func value(id: StringName, key: String = "v") -> float:
	return float(Tuning.DEEP_GEAR.get(id, {}).get(key, 0.0))


static func describe(id: StringName) -> String:
	var lent := " It holds off the Hush for %s s in all, then needs a lamp." % str(Tuning.DEEP_GEAR_LIGHT.lent).trim_suffix(".0")
	var n := func(key: String) -> String: return str(snappedf(value(id, key), 0.1)).trim_suffix(".0")
	var pct := func(key: String) -> String: return str(snappedf(value(id, key) * 100.0, 0.1)).trim_suffix(".0") + "%"
	match id:
		&"deep_afterglow":
			return "In the Deep: a kill lights a %s m circle round you for %s s.%s Anywhere: a kill gives +%s damage for %s s." % [
				n.call("radius"), n.call("secs"), lent, pct.call("v"), n.call("buff")]
		&"deep_embrace":
			return "In the Deep: +%s weapon and spell damage per stack of the Hush on you. Anywhere: +%s while another harmful status is on you." % [
				pct.call("stack"), pct.call("v")]
		&"deep_lamplighter":
			return "In the Deep: the Glimmerwick's light reaches %s m further. Anywhere: enemies within %s m hurt you %s less." % [
				n.call("reach"), n.call("within"), pct.call("v")]
		&"deep_tithe":
			return "In the Deep: %s of the HP the Hush takes comes back as a ward once you stand in light. Anywhere: %s of other damage over time, once it stops. At most %s of your HP." % [
				pct.call("hush"), pct.call("v"), pct.call("cap")]
		&"deep_lampwake":
			return "In the Deep: a combo finisher leaves a %s m circle of light for %s s, one at a time.%s Anywhere: a finisher gives +%s damage for %s s." % [
				n.call("radius"), n.call("secs"), lent, pct.call("v"), n.call("buff")]
		&"deep_brand":
			return "A charged blow brands an enemy with light for %s s: +%s damage from you. In the Deep it can't hide, and it takes +%s while it stands in the dark." % [
				n.call("secs"), pct.call("v"), pct.call("dark")]
		&"deep_tracer":
			return "In the Deep: the enemy you shoot carries a %s m circle of light for %s s, and shots from beyond %s m hit %s harder.%s Anywhere: %s harder." % [
				n.call("radius"), n.call("secs"), n.call("beyond"), pct.call("dark"), lent.replace("It holds", "The light holds"), pct.call("v")]
	return ""


## The perk as BuildEvents rules, under `source`. Lamplighter's reach is DeepDungeon's, Dark Tithe is PlayerController._tick_tithe.
static func rules(id: StringName, source: StringName = SOURCE) -> Array:
	var B := BuildEvents
	var out: Array = []
	match id:
		&"deep_afterglow":
			for t in [B.KILL, B.DOT_KILL]:
				out.append({"trigger": t, "effect": {"kind": "damage_buff", "v": value(id), "secs": value(id, "buff")}})
				out.append({"trigger": t, "effect": {"kind": "deep_light", "key": id, "at": "self", "radius": value(id, "radius"), "secs": value(id, "secs")}})
		&"deep_embrace":
			for m in [B.MOD_HIT_DMG, B.MOD_SPELL_DMG]:
				out.append({"mod": m, "v": value(id, "stack"), "per_own": Enums.Status.HUSH})
				out.append({"mod": m, "v": value(id), "conds": [{"k": "self_harmed"}]})
		&"deep_lamplighter":
			out = [{"mod": B.MOD_DMG_TAKEN, "v": -value(id), "conds": [{"k": "blow"}, {"k": "enemy_within", "v": value(id, "within")}]}]
		&"deep_lampwake":
			out = [{"trigger": B.FINISHER, "effect": {"kind": "damage_buff", "v": value(id), "secs": value(id, "buff")}},
				{"trigger": B.FINISHER, "effect": {"kind": "deep_light", "key": id, "at": "enemy", "radius": value(id, "radius"), "secs": value(id, "secs")}}]
		&"deep_brand":
			out = [{"trigger": B.CHARGED, "effect": {"kind": "deep_brand", "secs": value(id, "secs")}}]
			for m in [B.MOD_HIT_DMG, B.MOD_SPELL_DMG]:
				out.append({"mod": m, "v": value(id), "conds": [{"k": "branded"}]})
				out.append({"mod": m, "v": value(id, "dark") - value(id), "conds": [{"k": "branded"}, {"k": "enemy_in_dark"}]})
		&"deep_tracer":
			var far := {"k": "enemy_beyond", "v": value(id, "beyond")}
			out = [{"trigger": B.SHOT_HIT, "effect": {"kind": "deep_light", "key": id, "at": "carried", "radius": value(id, "radius"), "secs": value(id, "secs")}},
				{"mod": B.MOD_HIT_DMG, "v": value(id), "conds": [{"k": "gun"}, far]},
				{"mod": B.MOD_HIT_DMG, "v": value(id, "dark") - value(id), "conds": [{"k": "gun"}, far, {"k": "in_deep"}]}]
	for r in out:
		r["source"] = source
	return out


## A charged blow's brand: a small lantern glow on the enemy while it lasts, in the Deep and out of it.
static func brand(e: Combatant, secs: float) -> void:
	var fresh := not is_branded(e)
	e.set_meta(LIT, Reactions.now() + secs)
	if fresh and e.is_inside_tree():
		var glow := OmniLight3D.new()
		glow.light_color = DeepKit.WICK
		glow.light_energy = 1.6
		glow.omni_range = 3.0
		glow.light_specular = 0.2
		glow.position.y = 1.2
		e.add_child(glow)
		_dim(e, glow)


static func _dim(e: Combatant, glow: OmniLight3D) -> void:
	var left := float(e.get_meta(LIT, 0.0)) - Reactions.now()
	var t := glow.create_tween()
	t.tween_interval(maxf(left, 0.01))
	t.tween_callback(func():
		if is_branded(e):      # branded again meanwhile
			_dim(e, glow)
		else:
			glow.queue_free())


static func is_branded(e: Combatant) -> bool:
	return e != null and float(e.get_meta(LIT, 0.0)) > Reactions.now()


# --- Drops --------------------------------------------------------------------------------------------

## The chance `source` (a key of Tuning.DEEP_GEAR_DROP.odds) gives a piece at `depth`. `dry`: held trips since the last piece, this
## one counted, which only the lampstead's own chest looks at.
static func chance(source: StringName, depth: int, dry := 0) -> float:
	var c := Tuning.DEEP_GEAR_DROP
	var out: float = float(c.odds.get(source, 0.0)) * minf(1.0 + float(c.depth) * (depth - 1), float(c.depth_max))
	if source == &"stead":
		if dry >= int(c.sure):
			return 1.0
		out += float(c.dry) * maxi(dry - 1, 0)
	return minf(out, 1.0)


## Which piece: one you own none of is likelier.
static func pick(rng: RandomNumberGenerator, p: PlayerProgress) -> StringName:
	var own := {}
	if p != null:
		for g: GearItem in p.all_gear():
			own[g.perk] = true
	var w := {}
	var total := 0
	for id in ROWS:
		w[id] = 1 if own.has(id) else int(Tuning.DEEP_GEAR_DROP.fresh)
		total += w[id]
	var r := rng.randi() % total
	for id in w:
		r -= w[id]
		if r < 0:
			return id
	return ROWS.keys()[0]


## A finished piece from a drop roll. The perk goes on last: finish_gear may have rolled a glass one.
static func make(rng: RandomNumberGenerator, id: StringName, drop: Dictionary) -> GearItem:
	var row: Dictionary = ROWS[id]
	var g := GearItem.of_weapon(SliceContent.weapon(row.family, drop.grade)) if row.weapon else GearItem.of_armor(SliceContent.armor(row.family, drop.grade))
	g = LootFactory.finish_gear(rng, g, drop)
	g.perk = id
	return g


## Rare or better, at the grade the depth's level and mode give.
static func roll_drop(rng: RandomNumberGenerator, loot: LootRoller, level: int, mode: Enums.Mode, overload: int) -> Dictionary:
	var rarity := loot.roll_rarity(rng, mode, overload, Enums.Rarity.RARE)
	return {"rarity": rarity, "grade": LootRoller.grade_for(rng, level, mode, overload), "prime": rng.randf() < Tuning.PRIME_CHANCE[mode],
		"chip_slots": LootRoller.chip_slots(rng, rarity), "stat_roll": LootRoller.stat_roll(rng, rarity), "affixes": Tuning.AFFIX_COUNT[rarity]}
