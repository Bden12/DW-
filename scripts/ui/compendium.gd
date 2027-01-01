class_name Compendium
extends RefCounted
## The Compendium (step 107, playtest M8): a book of every rule in the game, built on MenuScreen
## (section list on the left, a rich detail card on the right). One builder serves the pause menu
## (field, dungeon, camp) and the title screen, so both show the same pages. Every number is read
## from the real code (Tuning, DamageCalc, StatusEffects, Affinity, WeaponDef, ...); prose lives in
## CompendiumText, markup helpers in CompendiumBB, the later sections in CompendiumPages.
## Worked examples use the player's own numbers (`context`), against a reference enemy.

const B := preload("res://scripts/ui/compendium_bb.gd")
const T := preload("res://scripts/ui/compendium_text.gd")

## The reference enemy for worked examples: the first thing you meet in the field.
const REF_KIND := "Gristlehop"


# --- Opening it ---------------------------------------------------------------------------------

## Pushes the Compendium onto an open menu (from the bag / pause page).
static func push(menu: MenuScreen, p: PlayerProgress) -> void:
	menu.push("Compendium", func(): return root(menu, p), "Every number and rule in the game, with your own figures.", true, Callable(), CompendiumBook.look())


## Opens it as a menu of its own (the title screen): no hero column, no footer.
static func open_alone(menu: MenuScreen, p: PlayerProgress) -> void:
	menu.hero = null
	menu.footer = Callable()
	menu.pauses_tree = false
	menu.open("Compendium", func(): return root(menu, p), "Every number and rule in the game, with your own figures.", true)
	menu.dress(CompendiumBook.look())


## A fresh player for the title screen when there is no save.
static func sample_progress() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	return p


## The saved player (or a fresh one) for the title screen.
static func progress_for_title(save_path: String = SaveService.DEFAULT_PATH) -> PlayerProgress:
	if SaveService.exists(save_path):
		var p := SaveService.load_progress(save_path)
		if p != null:
			return p
	return sample_progress()


# --- The player's numbers --------------------------------------------------------------------------

## Step 512: a spell's MP cost, the part of your weapon's ATK it uses, and its hit, before Focus and other bonuses.
static func spell_cost(c: Dictionary, s: SpellDef) -> float:
	return roundf((c.form as CreatureFormDef).stats_at(c.level).mp * s.mp_share)


static func spell_atk(c: Dictionary) -> float:
	return float(c.atk) * SpellCaster.atk_share(c.w as WeaponDef)


static func spell_hit(c: Dictionary, s: SpellDef, spi: float, res: float = 0.0) -> float:
	return DamageCalc.player_spell(s.mult, (c.stats as StatBlock).wisdom, spell_atk(c), 1.0, (c.p as PlayerProgress).tech.get_tech(Enums.WeaponType.CAST), spi, res)


## Everything the worked examples need, from a PlayerProgress (no node required).
static func context(p: PlayerProgress) -> Dictionary:
	var form := SliceContent.form(p.form_id)
	var eq := p.equipment
	var item: GearItem = eq.weapon
	if item == null:
		item = GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.COMMON, 1)
	var w: WeaponDef = item.weapon
	var gear := eq.stat_bonus()
	var stats := eq.total_stats(form.stats_at(p.level), PassiveTree.stat_pct(p))
	var level := Difficulty.enemy_level(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, p.level, p.mode)
	var c := {
		"p": p, "form": form, "level": p.level, "mode": p.mode, "item": item, "w": w, "gear": gear, "stats": stats,
		"atk": item.shown_atk(), "tech": p.tech.get_tech(w.type),
		"crit": w.crit_chance + eq.crit_bonus(), "crit_mult": w.crit_mult + PrimeUpgrade.crit_dmg_bonus(item),
		"leech": eq.leech(), "dodge": w.dodge_chance(), "enemy_level": level,
	}
	c["ref"] = enemy_numbers(REF_KIND, level, p.mode)
	return c


## An enemy's numbers at a level, mode and variant, from the same formulas Enemy.setup uses.
static func enemy_numbers(kind: String, level: int, mode: Enums.Mode, variant: Enums.Variant = Enums.Variant.NORMAL,
		affinity: int = Affinity.Kind.NONE) -> Dictionary:
	var d: Dictionary = SliceContent.enemy_data(kind)
	var s := StatBlock.make(d.stats[0], d.stats[1], d.stats[2], d.stats[3], d.stats[4], d.stats[5], d.stats[6])
	var g := StatBlock.make(d.growth[0], d.growth[1], d.growth[2], d.growth[3], d.growth[4], d.growth[5], d.growth[6])
	var at := StatBlock.at_level(s, g, level)
	var m := VariantRoller.mults(variant)
	var boss: bool = d.get("boss", "") != ""
	at.hp *= m.hp * Difficulty.mode_hp_mult(mode) * Difficulty.early_boss_mult(kind, mode) * Tuning.by_mode(Tuning.BOSS_HP, kind, mode)
	if not boss and Encounter.ROLES.has(kind):
		at.hp *= float(Tuning.KIND_HP.get(kind, Tuning.ROLE_HP.get(Encounter.role(kind), 1.0)))
	at.hp *= Difficulty.rank_hp_mult(variant, mode)
	at.defense *= m.def
	at.spirit *= m.def
	if kind == "Spire Leviathan":
		at.hp *= Tuning.LEVIATHAN_HP_MULT
		at.defense *= Tuning.LEVIATHAN_DEF_MULT
	elif kind == "Gloam Matriarch":
		at.hp *= Tuning.MATRIARCH_HP_MULT
	elif kind == "Lode Warden":
		at.hp *= Tuning.LW_HP_MULT
	elif kind == "Wickgulper":
		at.hp *= Tuning.WG_HP_MULT
	var dmg: float = m.dmg * Difficulty.mode_dmg_mult(mode) * Difficulty.elite_dmg_mult(variant, mode)
	if not boss:
		dmg *= Tuning.regular_dmg(level)
	else:
		dmg *= Tuning.by_mode(Tuning.BOSS_OWN_DMG, kind, mode)   # step 703
		if kind == "Spire Leviathan":
			dmg *= Tuning.LEVIATHAN_MODE_DMG[mode]
		elif kind == "Gloam Matriarch":
			dmg *= Tuning.MATRIARCH_DMG_MULT[mode]
	var plain := 1.0 if boss or variant == Enums.Variant.SUPER_ELITE else Tuning.blow_mult(false, level, int(mode))   # step 651
	if affinity != Affinity.Kind.NONE:
		Affinity.apply_res(affinity, at.resistances)
	return {"kind": kind, "level": level, "hp": at.hp, "str": at.strength, "def": at.defense, "spi": at.spirit,
		"wis": at.wisdom, "spd": at.speed, "res": at.resistances, "dmg": dmg, "boss": boss, "plain": plain,
		"element": d.element, "role": d.role, "blow": at.strength * dmg * plain}


## Step 517: which of your stats your weapon's blows use, and which of the enemy's they meet: STR against DEF, WIS against SPI for a casting weapon.
static func blow_stats(c: Dictionary, e: Dictionary) -> Dictionary:
	var s: StatBlock = c.stats
	if (c.w as WeaponDef).uses_wisdom():
		return {"stat": "WIS", "value": s.wisdom, "foe": "SPI", "foe_name": "Spirit", "foe_value": e.spi}
	return {"stat": "STR", "value": s.strength, "foe": "DEF", "foe_name": "Defense", "foe_value": e.def}


## Your expected weapon hit (before variance and crit) on an enemy, at multiplier `mult`.
static func your_hit(c: Dictionary, e: Dictionary, mult: float = 1.0) -> float:
	var w: WeaponDef = c.w
	var elem: Array = (c.item as GearItem).hit_element()
	var b := blow_stats(c, e)
	return DamageCalc.physical(c.atk, b.value, c.tech, mult * w.damage_scale * (1.0 + elem[1]),
		b.foe_value, (e.res as Array)[elem[0]] if elem[0] != Enums.Element.NEUTRAL else 0.0)


## What one basic enemy blow does to you after your Defense.
static func blow_on_you(c: Dictionary, e: Dictionary) -> float:
	return DamageCalc.physical(0.0, e.blow, 0.0, 1.0, (c.stats as StatBlock).defense, 0.0)


# --- Pages ---------------------------------------------------------------------------------------

## The front page: the search first, then the sections under their headings (step 554).
static func root(menu: MenuScreen, p: PlayerProgress) -> Array:
	var c := context(p)
	c["menu"] = menu   # an enemy page opens its model viewer on it
	if menu != null and not menu._stack.is_empty():
		menu._stack[-1]["find"] = func(): CompendiumSearch.open(c)
	var out: Array = [CompendiumSearch.root_row(c)]
	for s in T.SECTIONS:
		var id: String = s.id
		var items := section_entries(id, c)
		c.get_or_add("pages", {})[id] = items.map(CompendiumSearch.words_of)   # what the search reads
		var tag := str(items.size())
		var blurb: String = s.blurb
		if id == "enemies":
			var lore := Bestiary.lore_total(p)
			tag = "%d / %d met" % [CompendiumPages.met_count(p), CompendiumPages.kind_count()]
			blurb += " Lore lines opened: %d / %d." % [lore[0], lore[1]]
		var list := ""
		var group := ""
		for e in items:
			if e.get("group", "") != group:
				group = e.get("group", "")
				list += ("\n" if list != "" else "") + B.dim(group) + "\n"
			list += "• " + String(e.text).strip_edges() + "\n"
		out.append({"id": id, "text": s.title, "icon": s.icon, "tag": tag, "subtitle": "SECTION", "rich": true, "group": s.get("group", ""),
			"desc": B.p(blurb) + B.h("In this section") + list,
			"action": func(): open_section(c, id)})
	return with_headings(out)


## Step 597: the page of status `kind`, straight from a card (its Reactions key). Back returns to the card.
static func open_status(menu: MenuScreen, p: PlayerProgress, kind: int) -> void:
	var c := context(p)
	c["menu"] = menu
	open_section(c, "status", Enums.STATUS_NAMES[kind])


## Opens a section on `c.menu`, on the page called `title` when one is named (a search result, a glossary word).
static func open_section(c: Dictionary, id: String, title: String = "") -> void:
	var menu: MenuScreen = c.menu
	var s: Dictionary = T.section(id)
	var extra: Dictionary = {} if menu._stack[-1].has("book") else CompendiumBook.look()   # from a gear card: no book under it
	extra["find"] = func(): CompendiumSearch.open(c)
	menu.push(s.title, func(): return section_rows(id, c), s.blurb, true, Callable(), extra)
	if title != "":
		menu.go_to_row(row_of(section_rows(id, c), title))


## The pages of one section as list rows, with a heading over each group.
static func section_rows(id: String, c: Dictionary) -> Array:
	return with_headings(section_entries(id, c))


static func with_headings(entries: Array) -> Array:
	var out: Array = []
	var group := ""
	for e in entries:
		if e.get("group", "") != group:
			group = e.get("group", "")
			if group != "":
				out.append({"header": true, "text": group, "icon": e.icon})
		out.append(e)
	return out


## The row a page stands on, headings counted.
static func row_of(rows: Array, title: String) -> int:
	for i in rows.size():
		if not rows[i].get("header", false) and rows[i].text == title:
			return i
	return 0


static func grouped(group: String, entries: Array) -> Array:
	for e in entries:
		e["group"] = group
	return entries


## The pages of one section, in order. A page's "group" is the heading it stands under.
static func section_entries(id: String, c: Dictionary) -> Array:
	match id:
		"start": return CompendiumPages.start_entries(c)
		"guide": return CompendiumGuide.entries(c)
		"stats": return stat_entries(c) + grouped("Growing", [CompendiumPages._more(c, "levels"), CompendiumPages.tech_entry(c)])
		"builds": return CompendiumPages.build_entries(c)
		"spells": return CompendiumGuide.spell_entries(c)
		"damage": return damage_entries(c)
		"elements": return element_entries(c)
		"status": return status_entries(c)
		"weapons": return CompendiumPages.weapon_entries(c) + grouped("Weapon perks", CompendiumPages.weapon_perk_entries(c))
		"gear": return CompendiumPages.gear_entries(c)
		"supplies": return CompendiumPages.supply_entries(c)
		"craft": return [CompendiumEndgame.materials_entry(c)] + CompendiumPages.craft_entries(c)
		"world": return CompendiumPages.world_entries(c)
		"enemies": return CompendiumPages.enemy_entries(c)
		"modifiers": return CompendiumPages.rank_entries(c)
		"hazards": return CompendiumPages.hazard_entries(c)
		"endgame": return CompendiumEndgame.entries(c)
		"more": return CompendiumPages.more_entries(c)
	return []


static func entry(title: String, icon: String, body: String, subtitle: String = "", extra: Dictionary = {}) -> Dictionary:
	var e := {"text": title, "icon": icon, "subtitle": subtitle, "desc": body, "rich": true}
	e.merge(extra, true)
	return e


# --- Stats ---------------------------------------------------------------------------------------

static func stat_entries(c: Dictionary) -> Array:
	var out: Array = [stat_overview(c)]
	for id in T.STAT_IDS:
		var parts := T.stat_body(id).split(T.REF)
		var body: String = parts[0] + stat_example(id, c)
		if parts.size() > 1:
			body += B.h("Reference") + parts[1]
		out.append(entry(T.STAT_TITLES[id], T.STAT_ICONS[id], body, "STAT" if id in ["ATK", "HP", "MP", "STR", "DEF", "SPI", "WIS", "SPD"] else "DERIVED",
			{"tag": stat_value(id, c)}))
	return out


## Step 353 (C1, playtest 4 "it should have tables"): every stat in one table first, with your
## number and what it does, so the section can be compared at a glance. Each stat keeps its own page.
static func stat_overview(c: Dictionary) -> Dictionary:
	var rows := []
	for id in T.STAT_IDS:
		var v := stat_value(id, c)
		rows.append([id, v if v != "" else "per element", T.stat_line(id)])
	var e: Dictionary = c.ref
	var hit := your_hit(c, e)
	var body := B.p("Every stat on one page, with your number now. Each has its own page below with the rule and a worked example.")
	body += B.table(["Stat", "Yours", "What it does"], rows)
	body += B.example(["Your expected hit on a %s Lv %d: %s, so %d hits to kill it." % [REF_KIND, e.level, B.num(hit), ceili(e.hp / maxf(hit, 1.0))],
		"Its basic blow lands on you for %s of your %s HP." % [B.num(blow_on_you(c, e)), B.num((c.stats as StatBlock).hp)]])
	return entry("At a glance", "book", body, "OVERVIEW")


## The short value shown on the row (your current number).
static func stat_value(id: String, c: Dictionary) -> String:
	var s: StatBlock = c.stats
	match id:
		"ATK": return B.num(c.atk)
		"HP": return B.num(s.hp)
		"MP": return B.num(s.mp)
		"STR": return B.num(s.strength)
		"DEF": return B.num(s.defense)
		"SPI": return B.num(s.spirit)
		"WIS": return B.num(s.wisdom)
		"SPD": return B.num(s.speed)
		"CRIT": return B.pct(c.crit)
		"CRIT DMG": return B.mult(c.crit_mult)
		"LEECH": return B.pct(c.leech)
		"DODGE": return B.pct(c.dodge)
		"BLOCK": return B.pct(DamageCalc.block_chance(s.speed, (c.ref as Dictionary).spd))
		"STUN": return B.pct((c.w as WeaponDef).stun_chance)
		"RES": return ""
		"TECH": return B.num(c.tech)
	return ""


## The worked example for a stat, with the player's current numbers against the reference enemy.
static func stat_example(id: String, c: Dictionary) -> String:
	var s: StatBlock = c.stats
	var w: WeaponDef = c.w
	var item: GearItem = c.item
	var e: Dictionary = c.ref
	var tm := DamageCalc.tech_mult(c.tech)
	var hit := your_hit(c, e)
	var vs := "a %s at Lv %d (DEF %s)" % [REF_KIND, e.level, B.num(e.def)]
	var lines: Array = []
	match id:
		"ATK":
			var base: int = Tuning.GRADE_BASE_ATK[w.grade]
			lines.append("%s: base %d × family %s × melee %s × roll %s × Prime %s × %s" % [item.display_name(), base, B.mult(w.atk_mod),
				"1" if w.ranged else B.mult(Tuning.MELEE_ATK_BONUS), B.mult(item.stat_roll),
				B.mult(PrimeUpgrade.atk_mult(item.prime_level)) if item.prime else "1", B.mult(Tuning.WEAPON_DAMAGE_MULT)])
			lines.append("= ATK %.1f" % c.atk)
		"HP":
			var f: CreatureFormDef = c.form
			lines.append("%s Lv %d: base %s + growth %s × %d levels + gear %s, then the %% from gear and passive trees on top" % [f.display_name, c.level, B.num(f.base_stats.hp),
				B.num(f.growth.hp), c.level - 1, B.num((c.gear as StatBlock).hp)])
			lines.append("= %s HP" % B.num(s.hp))
		"MP":
			var bolt := SliceContent.spell(&"ember_bolt")
			var cost := spell_cost(c, bolt)
			lines.append("%s MP lets you cast %s %d times (%s MP each)." % [B.num(s.mp), bolt.display_name, floori(s.mp / cost), B.num(cost)])
			lines.append("Landing weapon hits gives back about %.1f MP a second." % ((c.form as CreatureFormDef).stats_at(c.level).mp * Tuning.MP_PER_HIT_SEC))
			lines.append("Refill: %s MP per second after %s unhurt." % ["%.1f" % (s.mp * Tuning.MP_REGEN_PER_SEC), B.secs(Tuning.MP_REGEN_DELAY)])
		"STR" when w.uses_wisdom():
			lines.append("Your %s hits with WIS, so your %s STR adds nothing to it." % [w.family, B.num(s.strength)])
		"STR":
			var without := DamageCalc.physical(c.atk, 0.0, c.tech, w.damage_scale, e.def, 0.0)
			lines.append("(ATK %.1f + STR %s) × tech %s × Defense %s = %s per hit vs %s" % [c.atk, B.num(s.strength), B.mult(tm),
				B.mult(DamageCalc.mitigation(e.def)), B.num(hit), vs])
			lines.append("Without your %s STR the same hit would deal %s." % [B.num(s.strength), B.num(without)])
		"DEF":
			lines.append("DEF %s: you take %s of each blow (it blocks %s)." % [B.num(s.defense), B.pct(DamageCalc.mitigation(s.defense)), B.pct(1.0 - DamageCalc.mitigation(s.defense))])
			lines.append("%s's basic blow is %s raw: it lands for %s." % [REF_KIND, B.num(e.blow), B.num(blow_on_you(c, e))])
		"SPI":
			var u := DamageCalc.unblockable(e.blow * 1.5, s.spirit, 0.0)
			lines.append("SPI %s: telegraphed blows and spells do %s of their damage." % [B.num(s.spirit), B.pct(DamageCalc.mitigation(s.spirit))])
			lines.append("A telegraphed blow of %s raw lands for %s." % [B.num(e.blow * 1.5), B.num(u)])
		"WIS":
			var bolt := SliceContent.spell(&"ember_bolt")
			var mend := SliceContent.spell(&"minor_mend")
			var cast_tech: float = (c.p as PlayerProgress).tech.get_tech(Enums.WeaponType.CAST)
			var dmg := spell_hit(c, bolt, e.spi, e.res[bolt.element])
			lines.append("%s: (WIS %s + weapon %s) × power %s × cast tech %s × Spirit %s = %s vs %s" % [bolt.display_name, B.num(s.wisdom), B.num(spell_atk(c)), B.mult(bolt.mult),
				B.mult(DamageCalc.tech_mult(cast_tech)), B.mult(DamageCalc.mitigation(e.spi)), B.num(dmg), vs])
			lines.append("%s heals %s HP." % [mend.display_name, B.num(SpellCaster.heal_amount(mend, s.wisdom, cast_tech, s.hp))])
		"SPD":
			var mv := 6.0 * (1.0 + s.speed / 1000.0) * (1.0 + Tuning.archetype_spd(w.family) * Tuning.ARCHETYPE_MOVE_SHARE)
			lines.append("Run speed 6.0 × (1 + %s/1000) × weapon %s = %.2f m/s" % [B.num(s.speed), B.mult(1.0 + Tuning.archetype_spd(w.family) * Tuning.ARCHETYPE_MOVE_SHARE), mv])
			lines.append("%s swing: %.2f s ÷ (1 + %s/2000) ÷ weapon %s = %.2f s per swing." % [w.family, w.swing_time, B.num(s.speed),
				B.mult(1.0 + Tuning.archetype_spd(w.family)), w.swing_time / (1.0 + s.speed / 2000.0) / (1.0 + Tuning.archetype_spd(w.family))])
		"CRIT":
			var gear_crit := (c.p as PlayerProgress).equipment.crit_bonus()
			lines.append("%s's own %s + chips and affixes %s = %s: about one hit in %d." % [w.family, B.pct(w.crit_chance), B.pct(gear_crit), B.pct(c.crit),
				roundi(1.0 / maxf(c.crit, 0.001))])
		"CRIT DMG":
			lines.append("A normal hit of %s becomes %s on a crit (%s)." % [B.num(hit), B.num(hit * c.crit_mult), B.mult(c.crit_mult)])
			if item.prime and item.prime_level >= 6 and PrimeEffects.chosen(item, 1) == 0:
				lines.append("Includes your Prime +%s." % B.pct(Tuning.PRIME_CRIT_DMG))
		"LEECH":
			if c.leech > 0.0:
				lines.append("Leech %s: a hit of %s heals you for %.1f." % [B.pct(c.leech), B.num(hit), hit * c.leech])
			else:
				lines.append("You have no leech. A %s gives %s of every hit back." % [ChipDef.make(ChipDef.Family.LEECH, 2).display_name(), B.pct(Tuning.CHIP_VALUES.leech[2])])
		"DODGE":
			if c.dodge > 0.0:
				lines.append("%s: %s of enemy hits miss you outright." % [w.family, B.pct(c.dodge)])
			else:
				lines.append("%s has no passive dodge. Light weapons give %s, the Rapier %s or more." % [w.family, B.pct(Tuning.LIGHT_DODGE), B.pct(Tuning.RAPIER_DODGE_BASE)])
		"BLOCK":
			lines.append("Your SPD %s vs a %s's %s: %s of its blows are auto-blocked, each for %s." % [B.num(s.speed), REF_KIND, B.num(e.spd),
				B.pct(DamageCalc.block_chance(s.speed, e.spd)), B.pct(Tuning.BLOCKED_DAMAGE_MULT)])
		"STUN":
			if w.stun_chance > 0.0:
				lines.append("%s: %s per hit (up to %s on a finisher or charged blow), stunning %s. Elites: %s." % [w.family, B.pct(w.stun_chance),
					B.pct(minf(w.stun_chance * 2.0, 1.0)), B.secs(w.stun_time), B.pct(w.stun_chance * Tuning.STUN_ELITE_MULT)])
			else:
				lines.append("%s does not stagger. Axes, hammers, the Lance and Breakers do." % w.family)
		"RES":
			var rows := []
			for el in range(1, 6):
				var r: float = s.resistances[el]
				rows.append([ChipDef.ELEMENT_NAMES[el], "%+d" % roundi(r), B.res_word(r), B.mult(StatusEffects.duration_mult(r)) + " status time"])
			return B.example(["Resistance cuts the damage and the matching status of that element."]) + B.table(["Element", "Your RES", "Damage taken", "Status"], rows)
		"TECH":
			var rows := []
			for t in Enums.WeaponType.values():
				var info := StatHelp.tech_info((c.p as PlayerProgress).tech, t)
				var star := " ◄ your weapon" if t == w.type else ""
				rows.append([Enums.WEAPON_TYPE_NAMES[t] + star, B.num(info.level), B.mult(DamageCalc.tech_mult(info.level)),
					"every grade open" if info.next_at < 0 else "%s weapons at %d" % [info.next_grade, info.next_at]])
			return B.example(["Your %s tech is %s: hits ×%.3f." % [Enums.WEAPON_TYPE_NAMES[w.type], B.num(c.tech), tm]]) + B.table(["Type", "Tech", "Hit bonus", "Next unlock"], rows)
	return B.example(lines)


# --- Damage --------------------------------------------------------------------------------------

static func damage_entries(c: Dictionary) -> Array:
	var out: Array = []
	var w: WeaponDef = c.w
	var s: StatBlock = c.stats
	var e: Dictionary = c.ref
	var item: GearItem = c.item
	var mult := 1.0
	var hit := your_hit(c, e, mult)
	var vs := "a %s Lv %d" % [REF_KIND, e.level]
	var blow := blow_stats(c, e)
	# 1: one hit.
	var body := B.p("Every weapon hit is the same chain of steps. Each step is a multiplier on the one before it.")
	body += B.table(["Step", "Rule", "Your number"], [
		["1  Base", "weapon ATK + %s" % blow.stat, "%s + %s = %s" % [B.num(c.atk), B.num(blow.value), B.num(c.atk + blow.value)]],
		["2  Tech", "× (1 + tech / %d)" % int(Tuning.TECH_DIVISOR), "%s (tech %s)" % [B.mult(DamageCalc.tech_mult(c.tech)), B.num(c.tech)]],
		["3  Move", "× combo / charge multiplier × weapon scale", "%s × %s" % [B.mult(mult), B.mult(w.damage_scale)]],
		["4  Element chip", "× (1 + chip bonus)", B.mult(1.0 + (item.hit_element()[1] as float))],
		["5  %s" % blow.foe_name, "× %d / (%d + enemy %s)" % [int(Tuning.DEF_K), int(Tuning.DEF_K), blow.foe], "%s (%s %s)" % [B.mult(DamageCalc.mitigation(blow.foe_value)), blow.foe, B.num(blow.foe_value)]],
		["6  Element", "× %d / (%d + enemy RES)" % [int(Tuning.RES_K), int(Tuning.RES_K)], B.mult(DamageCalc.elem_mult(0.0)) + " (no resistance)"],
		["7  Variance", "× a random %s to %s" % [B.mult(Tuning.VARIANCE_MIN), B.mult(Tuning.VARIANCE_MAX)], "differs per hit"],
		["8  Block or crit", "blocked %s, else crit × weapon multiplier" % B.mult(Tuning.BLOCKED_DAMAGE_MULT), "crit %s × %s" % [B.pct(c.crit), B.mult(c.crit_mult)]],
		["9  Statuses", "Weaken %s on you, Exposed %s on them, Fortified %s" % [B.mult(Tuning.STATUSES[Enums.Status.WEAKEN].dealt),
			B.mult(Tuning.STATUSES[Enums.Status.EXPOSED].taken), B.mult(Tuning.STATUSES[Enums.Status.FORTIFIED].taken)], "if active"],
	])
	body += B.example([
		"(%s + %s) × %s × %s × %s = %s expected hit on %s" % [B.num(c.atk), B.num(blow.value), B.mult(DamageCalc.tech_mult(c.tech)), B.mult(mult),
			B.mult(DamageCalc.mitigation(blow.foe_value)), B.num(hit), vs],
		"Range %s to %s with variance; a crit lands for about %s." % [B.num(hit * Tuning.VARIANCE_MIN), B.num(hit * Tuning.VARIANCE_MAX), B.num(hit * c.crit_mult)],
		"It takes %d hits to kill (%s HP)." % [ceili(e.hp / maxf(hit, 1.0)), B.num(e.hp)]])
	body += B.note("Where each thing comes from: ATK from the weapon (grade, rarity, Prime), STR from level, armor, affixes and the trees, tech from hitting things with that weapon type, and the enemy's DEF and RES from its kind, variant, affinity and mode.")
	out.append(entry("One weapon hit, step by step", "weapon", body, "THE CHAIN"))
	# 2: combos.
	var combo := []
	for i in w.combo.size():
		combo.append(["Hit %d%s" % [i + 1, " (finisher)" if i == w.combo.size() - 1 and w.combo.size() > 1 else ""], B.mult(w.combo[i]), B.num(your_hit(c, e, w.combo[i]))])
	var cb := B.p("Melee weapons chain a combo: each hit has its own multiplier, and the last hit is the finisher, which also fires an effect by weapon type. Holding attack for %s and letting go is a charged blow, %s. Ranged weapons fire one multiplier per shot; every %s shot is a special round." % [
		B.secs(Tuning.CHARGE_TIME), B.mult(Tuning.CHARGE_MULT), "third" if Tuning.SPECIAL_SHOT_EVERY == 3 else str(Tuning.SPECIAL_SHOT_EVERY)])
	cb += B.h("Your combo: %s" % w.family) + B.table(["Hit", "Multiplier", "Expected vs " + vs], combo)
	cb += B.example(["A charged blow: %s %s = %s." % [B.num(hit), B.mult(Tuning.CHARGE_MULT), B.num(your_hit(c, e, Tuning.CHARGE_MULT))]])
	cb += B.h("Finisher effects") + B.table(["Type", "Effect", "Power"], [
		["Slash", "crescent wave flies on", B.mult(Tuning.FINISH_WAVE_POWER)],
		["Pierce", "spike down the line (%s m)" % B.num(Tuning.FINISH_SPIKE_RANGE), B.mult(Tuning.FINISH_SPIKE_POWER)],
		["Blunt, Crush", "ground quake (%s m)" % "%.1f" % Tuning.FINISH_QUAKE_RADIUS, B.mult(Tuning.FINISH_QUAKE_POWER)],
		["Force", "pressure cone (%s m)" % "%.1f" % Tuning.FINISH_PALM_RANGE, B.mult(Tuning.FINISH_PALM_POWER)]])
	cb += B.note("Finisher effects grow with the weapon's grade: %s at Alpha, +%s per grade, up to %s." % [B.mult(Tuning.FINISH_SCALE_BASE), B.pct(Tuning.FINISH_SCALE_PER_GRADE), B.mult(Tuning.FINISH_SCALE_MAX)])
	out.append(entry("Combos, charge and finishers", "slash", cb, "MULTIPLIERS"))
	# 3: gear in the formula.
	var gb := B.p("Gear never has its own step: it feeds the numbers the chain already uses.")
	gb += B.table(["Source", "What it changes", "Where it enters"], [
		["Weapon grade and rarity", "ATK", "Step 1"],
		["Prime weapon", "ATK ×%s, then +%s per level; crit damage +%s at +6" % ["%.2f" % (1.0 + Tuning.PRIME_ATK_BONUS), B.pct(Tuning.PRIME_ATK_PER_LEVEL), B.pct(Tuning.PRIME_CRIT_DMG)], "Steps 1 and 8"],
		["Armor, affixes, passive and element trees", "STR, HP, DEF and the rest: flat stats first, then every % share added together on top", "Step 1"],
		["Power chip, Glass Edge, trigger-chip buffs", "weapon damage × (1 + their shares added together)", "Step 3"],
		["Focus chip, Glass Mind", "spell damage and healing × (1 + share)", "Spell damage"],
		["Keen chip, crit affixes, Glass Fury", "crit chance", "Step 8"],
		["Element chip", "hit element, and +%s to +%s damage" % [B.pct(Tuning.CHIP_VALUES.element[1]), B.pct(Tuning.CHIP_VALUES.element[3])], "Steps 4 and 6"],
		["Leech chip", "heals you after the hit", "After step 8"],
		["Weapon and armor perks, trigger chips, tree notables", "an effect when their moment comes (a hit, a crit, a kill, a parry...)", "After the hit"],
		["Relic", "an extra effect from your attacks (wave, ring, echo, split) at a share of the hit", "After the hit"],
		["Glass gear", "its upside above, and you take more damage from everything", "What hits you"],
		["Weapon tech", "× 1 + tech / %d" % int(Tuning.TECH_DIVISOR), "Step 2"],
		["Enemy affinity", "its own element +%d RES, its weakness %d RES" % [int(Affinity.RES_OWN), int(Affinity.RES_WEAK)], "Step 6"]])
	var pp: PlayerProgress = c.p
	gb += B.example(["Gear adds %s weapon damage and %s spell power right now; your STR carries +%s from shares." % [B.pct(pp.equipment.power()), B.pct(pp.equipment.focus()), B.pct(pp.equipment.stat_pct().strength + PassiveTree.stat_pct(pp).strength)],
		"Your hit now: %s expected, with %s chip damage." % [B.num(hit), "no element" if item.hit_element()[1] == 0.0 else B.pct(item.hit_element()[1])]])
	out.append(entry("Gear in the formula", "chip", gb, "WHERE GEAR ENTERS"))
	# 4: enemy to you.
	var eb := B.p("Enemies use the same pieces, aimed at you.")
	eb += B.formula("blow = enemy STR × mode × variant × regular share, then × %d / (%d + your DEF)" % [int(Tuning.DEF_K), int(Tuning.DEF_K)])
	eb += B.formula("telegraphed specials and spells use your SPI instead of DEF")
	eb += B.table(["Multiplier", "Value"], [
		["Regular enemies (not bosses)", B.mult(Tuning.REGULAR_DMG)],
		["Regular enemies from Lv %d, rising to Lv %d" % [Tuning.REGULAR_DMG_CLIMB[0][0], Tuning.REGULAR_DMG_CLIMB[-1][0]], "up to %s" % B.mult(Tuning.regular_dmg(Tuning.REGULAR_DMG_CLIMB[-1][0]))],
		["Normal / Hard / Very Hard / Nightmare", " / ".join(Tuning.MODE_ENEMY_DMG.map(func(v): return B.mult(v)))],
		["Rare / Elite / Super Elite", " / ".join(range(1, 4).map(func(i): return B.mult(Tuning.VARIANT_MULTS[i].dmg * Difficulty.elite_dmg_mult(i, c.mode))))],
		["%s, regular enemies and Elites, rising from Lv %d to Lv %d" % [Enums.MODE_NAMES[c.mode], Tuning.BLOW_FROM[0], Tuning.BLOW_FROM[1]], "blows up to %s, red specials up to %s" % [B.mult(Tuning.BLOW_PLAIN[c.mode]), B.mult(Tuning.BLOW_RED[c.mode])]],
		["The same from Lv %d" % Tuning.BLOW_LATE_FROM[1], "blows %s, red specials %s" % [B.mult(Tuning.BLOW_PLAIN_LATE[c.mode]), B.mult(Tuning.BLOW_RED_LATE[c.mode])]],
		["The most one blow is raised to by the two rows above, on Normal", "%s of your max HP" % B.pct(Tuning.BLOW_CAP)],
		["Guard (you hold block)", "takes %s" % B.pct(Tuning.GUARD_DAMAGE_MULT)],
		["Auto-block", "takes %s" % B.pct(Tuning.BLOCKED_DAMAGE_MULT)],
		["Glass chips and perks you wear", "× (1 + their downsides added together); yours: %s" % B.mult(1.0 + (c.p as PlayerProgress).equipment.glass_taken())]])
	eb += B.example(["%s's basic blow: STR %s × %s = %s raw, %s after your DEF %s." % [REF_KIND, B.num(e.str), B.num(e.dmg * e.plain), B.num(e.blow), B.num(blow_on_you(c, e)), B.num(s.defense)],
		"Your passive dodge (%s) can make it miss outright first." % B.pct(c.dodge)])
	out.append(entry("What hits you", "core", eb, "INCOMING"))
	out.append(CompendiumPages._more(c, "guard"))
	return out


## Spells: the formula, with your own spells against the reference enemy.
static func spell_rules_entry(c: Dictionary) -> Dictionary:
	var s: StatBlock = c.stats
	var e: Dictionary = c.ref
	var vs := "%s Lv %d" % [REF_KIND, e.level]
	var bolt := SliceContent.spell(&"ember_bolt")
	var cast_tech: float = (c.p as PlayerProgress).tech.get_tech(Enums.WeaponType.CAST)
	var sb := B.p("Spells use your WIS and your weapon's ATK, cast tech and the target's Spirit. They cannot be auto-blocked. They cost a share of your form's own MP, so the price grows with your level and MP on gear buys more casts.")
	sb += B.formula("(WIS + weapon ATK) × spell power × (1 + cast tech / %d) × %d / (%d + target SPI) × element" % [int(Tuning.TECH_DIVISOR), int(Tuning.DEF_K), int(Tuning.DEF_K)])
	var rows := []
	for sid in (c.form as CreatureFormDef).spells:
		var sp := SliceContent.spell(sid)
		rows.append([sp.display_name, B.mult(sp.mult) if sp.mult > 0.0 else "-", B.num(spell_cost(c, sp)), B.secs(sp.cast_time), B.num(spell_hit(c, sp, e.spi)) if sp.shape != SpellDef.Shape.HEAL else "heals %s" % B.num(SpellCaster.heal_amount(sp, s.wisdom, cast_tech, s.hp))])
	sb += B.table(["Spell", "Power", "MP", "Cast", "Your hit vs " + vs], rows)
	sb += B.example(["%s: (%s + %s) × %s × %s × %s = %s." % [bolt.display_name, B.num(s.wisdom), B.num(spell_atk(c)), B.mult(bolt.mult), B.mult(DamageCalc.tech_mult(cast_tech)), B.mult(DamageCalc.mitigation(e.spi)),
		B.num(spell_hit(c, bolt, e.spi))]])
	return entry("How spells work", "cast", sb, "MAGIC")


# --- Types, elements, resistances -----------------------------------------------------------------

static func element_entries(c: Dictionary) -> Array:
	var out: Array = []
	var s: StatBlock = c.stats
	# Weapon types.
	var rows := []
	for t in Enums.WeaponType.values():
		var fams := []
		for f in SliceContent.FAMILIES:
			if SliceContent.weapon(f).type == t:
				fams.append(f)
		rows.append([Enums.WEAPON_TYPE_NAMES[t], ", ".join(fams) if not fams.is_empty() else "spells only", B.num(c.p.tech.get_tech(t))])
	var body := B.p("A weapon has a type. The type decides which tech you build, what its finisher does, and what your relics work with. It is not an element: a Slash weapon is neutral until a chip changes it.")
	body += B.table(["Type", "Families", "Your tech"], rows)
	var tb := []
	for t in Enums.WeaponType.values():
		tb.append([Enums.WEAPON_TYPE_NAMES[t], T.TYPE_TEXT.get(t, "")])
	body += B.table(["Type", "What it means"], tb)
	body += B.example(["Your creature specialises in %s: %s. Hits with these raise tech %s as fast." % [(c.form as CreatureFormDef).arms_name, (c.form as CreatureFormDef).arms_text(), B.mult(Tuning.SPECIALTY_MULT)]])
	out.append(entry("Weapon types", "slash", body, "TYPES"))
	# Elements.
	for el in range(0, 6):
		var name: String = ChipDef.ELEMENT_NAMES[el]
		var b := B.p(T.ELEMENT_TEXT[el])
		if el == 0:
			b += B.note("Neutral has no resistance: every enemy takes ×1 and nothing is ever weak to it.")
		else:
			var st_names := []
			for st in Tuning.STATUSES:
				if Tuning.STATUSES[st].res == el:
					st_names.append(Enums.STATUS_NAMES[st])
			var aff := []
			for k in Affinity.DATA:
				var d: Dictionary = Affinity.DATA[k]
				if d.element == el:
					aff.append("%s (resists it, weak to %s)" % [Affinity.name_of(k), ChipDef.ELEMENT_NAMES[d.weak]])
				elif d.weak == el:
					aff.append("%s is weak to it" % Affinity.name_of(k))
			b += B.table(["Rule", "For " + name], [
				["Your resistance", "%+d  →  %s" % [roundi(s.resistances[el]), B.res_word(s.resistances[el])]],
				["Status it cuts short", ", ".join(st_names) if not st_names.is_empty() else "none"],
				["Resist chip", " / ".join(range(Tuning.CHIP_GRADES).map(func(g): return ChipDef.make(ChipDef.Family.RESIST, g, el).describe()))],
				["Element chip", "your weapon deals %s (+%s / +%s / +%s damage at Beta / Gamma / Delta)" % [name, B.pct(Tuning.CHIP_VALUES.element[1]), B.pct(Tuning.CHIP_VALUES.element[2]), B.pct(Tuning.CHIP_VALUES.element[3])]],
				["Affinities", "; ".join(aff) if not aff.is_empty() else "none"]], false)
		out.append(entry(name, "shard" if el == 0 else "spell", b, "ELEMENT", {"tag": "%+d" % roundi(s.resistances[el]) if el > 0 else ""}))
	# Affinities.
	var ab := B.p("Some enemies spawn with an elemental affinity: a colour variant with its own element, a status on every blow that lands, a field where its special lands, a resistance to its own element and a weakness to another. They look the part: a tinted body, a rim light and an aura. They pay %s rewards, and their drops lean to the matching resistance." % B.mult(Tuning.AFFINITY_REWARD))
	var rowsa := []
	for k in Affinity.DATA:
		var d: Dictionary = Affinity.DATA[k]
		rowsa.append([Affinity.name_of(k), ChipDef.ELEMENT_NAMES[d.element], Enums.STATUS_NAMES[d.status],
			"resists: %s" % B.res_word(Affinity.RES_OWN), "weak to %s: %s" % [ChipDef.ELEMENT_NAMES[d.weak], B.res_word(Affinity.RES_WEAK)]])
	ab += B.table(["Affinity", "Element", "Status", "Own element", "Weakness"], rowsa)
	ab += B.h("Chance to spawn with one")
	ab += B.table(["Mode", "Normal enemy", "Elite", "Super Elite"], Enums.Mode.values().map(func(m): return [Enums.MODE_NAMES[m], B.pct(Affinity.chance(Enums.Variant.NORMAL, m)), B.pct(Affinity.chance(Enums.Variant.ELITE, m)), B.pct(Affinity.chance(Enums.Variant.SUPER_ELITE, m))]))
	ab += B.note("Blocking is the answer to an affinity's blows: its status rides only on blows that really land (not blocked, guarded or parried).")
	out.append(entry("Affinities", "evolve", ab, "COLOUR VARIANTS"))
	# Weak / resist / immune.
	var wb := B.p("Resistance (RES) is one number per element, on you and on enemies. It is a curve, not a cap, so you can always add more.")
	wb += B.formula("damage × %d / (%d + RES)" % [int(Tuning.RES_K), int(Tuning.RES_K)])
	var rr := []
	for r in [-200, -100, 0, 50, 100, 200, 300, 400]:
		var word := "weak: double damage" if r <= int(Tuning.RES_FLOOR) else ("weak" if r < 0 else ("normal" if r == 0 else ("resist" if r < 300 else "strong resist")))
		rr.append(["%+d" % r, B.mult(DamageCalc.elem_mult(r)), word])
	wb += B.table(["RES", "Damage", "Called"], rr)
	wb += B.p("There is no full immunity: the floor is %d (a weakness cannot go lower than ×%s), and no number reaches ×0. A Warded elite (+%d to every element) takes ×%s." % [
		int(Tuning.RES_FLOOR), "%.2f" % DamageCalc.elem_mult(Tuning.RES_FLOOR), int(EliteTraits.WARDED_RES), "%.2f" % DamageCalc.elem_mult(EliteTraits.WARDED_RES)])
	wb += B.p("The same curve shortens statuses: %s to %s of their normal time." % [B.mult(Tuning.STATUS_RES_MIN), B.mult(Tuning.STATUS_RES_MAX)])
	wb += B.example(["Your strongest resistance: %s." % _best_res(s), "Your weakest: %s." % _worst_res(s)])
	out.append(entry("Weak, resist and immune", "lock", wb, "THE CURVE"))
	return out


static func _best_res(s: StatBlock) -> String:
	var best := 1
	for e in range(1, 6):
		if s.resistances[e] > s.resistances[best]:
			best = e
	return "%s %+d (%s)" % [ChipDef.ELEMENT_NAMES[best], roundi(s.resistances[best]), B.res_word(s.resistances[best])]


static func _worst_res(s: StatBlock) -> String:
	var worst := 1
	for e in range(1, 6):
		if s.resistances[e] < s.resistances[worst]:
			worst = e
	return "%s %+d (%s)" % [ChipDef.ELEMENT_NAMES[worst], roundi(s.resistances[worst]), B.res_word(s.resistances[worst])]


# --- Status effects --------------------------------------------------------------------------------

## Step 353 (C1): every status in one table, with how long it lasts on you.
static func status_overview(c: Dictionary) -> Dictionary:
	var s: StatBlock = c.stats
	var rows := []
	var burn := ""
	for st in Tuning.STATUSES:
		var cfg: Dictionary = Tuning.STATUSES[st]
		var el: int = cfg.res
		var m := StatusEffects.duration_mult(s.resistances[el]) if el != Enums.Element.NEUTRAL else 1.0
		var cut := "%s RES: %s on you" % [ChipDef.ELEMENT_NAMES[el], B.secs(cfg.duration * m)] if el != Enums.Element.NEUTRAL else "nothing"
		if st == Enums.Status.BURN:
			burn = "Burn lasts %s on you (%s with your Fire RES %+d)." % [B.secs(cfg.duration * m), B.mult(m), roundi(s.resistances[el])]
		rows.append([Enums.STATUS_NAMES[st], "enemy buff" if cfg.get("buff", false) else "debuff", B.secs(cfg.duration),
			String((T.STATUS_TEXT.get(st, {}) as Dictionary).get("what", "")), cut])
	var body := B.p("Every status on one page. Debuffs land on you or on enemies; enemy buffs are what commanders and elites give their side. Each has its own page below with where it comes from and how to cure it.")
	body += B.table(["Status", "Kind", "Lasts", "What it does", "Shortened by"], rows)
	body += B.example([burn if burn != "" else "Resistance to a status's element shortens it on you."])
	return entry("At a glance", "book", body, "OVERVIEW")


static func status_entries(c: Dictionary) -> Array:
	var out: Array = [status_overview(c)]
	var s: StatBlock = c.stats
	for st in Tuning.STATUSES:
		var cfg: Dictionary = Tuning.STATUSES[st]
		var text: Dictionary = T.STATUS_TEXT.get(st, {})
		var name: String = Enums.STATUS_NAMES[st]
		var rows := [["Lasts", B.secs(cfg.duration)]]
		if cfg.has("share"):
			rows.append(["Damage over time", "%s of the hit that caused it, every second%s" % [B.pct(cfg.share), " (per stack)" if cfg.has("stacks") else ""]])
		if cfg.get("stacks", 1) > 1:
			rows.append(["Stacks", "%d%s" % [cfg.stacks, ", each with its own timer" if cfg.get("own_timers", false) else ", refreshing the time"]])
		if cfg.has("becomes"):
			rows.append(["At full stacks", "turns into %s" % Enums.STATUS_NAMES[cfg.becomes]])
		if cfg.has("jolt"):
			rows.append(["At full stacks", "a %s stagger and the stacks reset" % B.secs(cfg.jolt)])
		for key in ["move", "attack_speed", "dealt", "taken"]:
			if cfg.has(key):
				var label: String = {"move": "Movement", "attack_speed": "Attack speed", "dealt": "Damage dealt", "taken": "Damage taken"}[key]
				rows.append([label, B.mult(cfg[key])])
		if cfg.get("root", false):
			rows.append(["Effect", "cannot move"])
		var el: int = cfg.res
		if el != Enums.Element.NEUTRAL:
			rows.append(["Shortened by", "%s resistance (yours: %+d, so ×%s of its time)" % [ChipDef.ELEMENT_NAMES[el], roundi(s.resistances[el]), "%.2f" % StatusEffects.duration_mult(s.resistances[el])]])
		else:
			rows.append(["Shortened by", "nothing"])
		var buff: bool = cfg.get("buff", false)
		var b := B.p(text.get("what", ""))
		b += B.table(["Rule", "Value"], rows, true)
		var with := Reactions.partners(st)
		if not with.is_empty():   # step 597: the cards' Reactions key opens this page
			b += B.h("Reacts with") + B.p("On an enemy, landing the other status uses both up and sets the reaction off.")
			b += B.table(["Status", "Reaction", "Damage", "Leaves"], with.map(func(w): return [Enums.STATUS_NAMES[w[0]], Reactions.title(w[1]),
				B.mult(Tuning.REACTIONS[w[1]].mult), ", ".join(Reactions.LEAVES[w[1]].map(func(l): return Enums.STATUS_NAMES[l]))]))
		b += B.h("Where it comes from") + B.p(text.get("from", ""))
		var mine := _weapons_with(st)
		if mine != "":
			b += B.p("Your weapons that leave it: %s." % mine)
		b += B.h("How to cure it") + B.p(text.get("cure", ""))
		out.append(entry(name, UiIcon.status_kind(st), b, "ENEMY BUFF" if buff else "DEBUFF", {"tag": B.secs(cfg.duration)}))
	out.append_array(grouped("Reactions", reaction_entries()))
	return out


## The weapon families whose blows apply `st`, with their chance, and the Element chip that does (step 713).
static func _weapons_with(st: int) -> String:
	var out: Array = []
	for f in SliceContent.FAMILIES:
		var w := SliceContent.weapon(f)
		if w.status == st:
			out.append("%s (%s%s)" % [f, B.pct(w.status_chance), " of crits" if w.status_on_crit else ""])
	for el in Tuning.ELEMENT_STATUS:
		if Tuning.ELEMENT_STATUS[el] == st:
			out.append("any weapon with a %s Element chip (%s)" % [ChipDef.ELEMENT_NAMES[el], B.pct(Tuning.ELEMENT_STATUS_CHANCE)])
	return ", ".join(out)


## Step 150 (GDD 22): the reactions, after the statuses. Numbers come from Tuning.REACTIONS.
static func reaction_entries() -> Array:
	var out: Array = []
	out.append(entry("Reactions", UiIcon.status_kind(Enums.Status.BURN),
		B.p("The first status on an enemy is its aura. Landing a second, different one consumes both and sets off a reaction: Burn, Bleed, Chill, Shock, Poison, Weaken and Exposed all react with each other. Order does not matter. If the enemy holds several, the reaction highest in this table goes off. Each enemy can react once every %s. Bosses and mini-bosses take a reaction's damage (it fills their break gauge) but never its stagger, Numb, Bind or Blind. Reactions are yours only: hazards and enemy fields never set them off, and a status a reaction creates cannot set off another." % B.secs(Tuning.REACTION_CD))
		+ B.p("Every reaction also bursts: each other enemy within %s m of its target takes %s of its damage, and Sunder staggers and Conduct Numbs them too (a boss takes the damage only). The burst never applies a status that could set off another reaction." % [B.num(Tuning.REACTION_BURST_RADIUS), B.pct(Tuning.REACTION_BURST_SHARE)])
		+ B.p("Every weapon family applies one status at a low chance (see its page). An Element chip also makes your hits apply that element's status: Fire Burn, Water Chill, Thunder Shock, Dark Poison, Ground Weaken (%s per hit)." % B.pct(Tuning.ELEMENT_STATUS_CHANCE))
		+ B.table(["Reaction", "Pair", "Damage", "Leaves"], Reactions.PAIRS.map(func(p): return [p[1],
			"%s + %s" % [Enums.STATUS_NAMES[p[2]], Enums.STATUS_NAMES[p[3]]], B.mult(Tuning.REACTIONS[p[0]].mult),
			", ".join(Reactions.LEAVES[p[0]].map(func(st): return Enums.STATUS_NAMES[st]))])),
		"REACTION"))
	for p in Reactions.PAIRS:
		var cfg: Dictionary = Tuning.REACTIONS[p[0]]
		var rows := [["Pair", "%s + %s" % [Enums.STATUS_NAMES[p[2]], Enums.STATUS_NAMES[p[3]]]],
			["Damage", "%s of the hit that set it off" % B.mult(cfg.mult)],
			["Leaves", ", ".join(Reactions.LEAVES[p[0]].map(func(st): return Enums.STATUS_NAMES[st]))],
			["Shape", String(T.REACTION_TEXT[p[0]].shape)]]
		out.append(entry(p[1], UiIcon.status_kind(p[2]),
			B.p(String(T.REACTION_TEXT[p[0]].what)) + B.table(["Rule", "Value"], rows, true), "REACTION"))
	return out
