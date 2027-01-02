class_name CompendiumPages
extends RefCounted
## The later sections of the Compendium (step 107): modifiers and modes, weapons, chips / relics /
## tech / disks, enemies, hazards and everything else. Built from the same real data as the rest.

const B := preload("res://scripts/ui/compendium_bb.gd")
const T := preload("res://scripts/ui/compendium_text.gd")

static func _e(title: String, icon: String, body: String, subtitle: String = "", extra: Dictionary = {}) -> Dictionary:
	return Compendium.entry(title, icon, body, subtitle, extra)


# --- New players ------------------------------------------------------------------------------------

## Step 450 (PLAN-first-ten T4): the first section, for someone in their first hour. Seven pages of at most
## START_WORDS words each (tested), buttons named from the player's own bindings on the device in hand.
const START_WORDS := 80

static func start_entries(_c: Dictionary) -> Array:
	var out: Array = []
	for i in T.START_PAGES.size():
		var pg: Array = T.START_PAGES[i]
		out.append(_e("%d  %s" % [i + 1, pg[1]], pg[2], T.start_body(pg[0]), "START HERE" if i == 0 else "NEW PLAYERS",
			{"names_buttons": true, "id": "start_page"}))
	return out


# --- Modifiers and modes ----------------------------------------------------------------------------

## Step 353 (C1, playtest 4 "it should have tables"): every modifier in one table, with its number
## on your mode, before the pages that explain each.
static func modifier_overview(c: Dictionary) -> Dictionary:
	var cur: Enums.Mode = c.mode
	var o := VariantRoller.odds(cur)
	var em: Dictionary = Tuning.VARIANT_MULTS[Enums.Variant.ELITE]
	var rows := [
		["Rank", "%s Rare, %s Elite, %s Super Elite per spawn" % [B.pct(o[0]), B.pct(o[1]), B.pct(o[2])],
			"Rolled for every enemy: bigger, tougher, more reward. An Elite has %s HP and pays %s." % [B.mult(em.hp), B.mult(em.reward)]],
		["Elite traits", "%d on an Elite, %d on a Super Elite" % [em.traits, Tuning.VARIANT_MULTS[Enums.Variant.SUPER_ELITE].traits],
			"Extra powers: %s." % ", ".join(EliteTraits.NAMES)],
		["Affinity", "%s of normal enemies" % B.pct(Affinity.chance(Enums.Variant.NORMAL, cur)),
			"An elemental colour: a status on its blows, resists its own element, weak to another; pays %s." % B.mult(Tuning.AFFINITY_REWARD)],
		["Prime weapon", "%s per weapon drop" % B.pct(Tuning.PRIME_CHANCE[cur]),
			"+%s attack and Forge upgrades to +%d." % [B.pct(Tuning.PRIME_ATK_BONUS), Tuning.PRIME_MAX_LEVEL]],
		["Rarity", "%s to %s" % [Enums.RARITY_NAMES[0], Enums.RARITY_NAMES[-1]], "Sets an item's chip slots, affixes and stat roll."],
		["Grade", "best that drops: %s" % _top_grade_text(cur), "Sets an item's base numbers; follows the enemy's level."],
		["Mode", "%s: HP %s, damage %s" % [Enums.MODE_NAMES[cur], B.mult(Tuning.MODE_ENEMY_HP[cur]), B.mult(Tuning.MODE_ENEMY_DMG[cur])],
			"Multiplies enemy HP and damage; from Hard enemies stand above your level."],
		["Distortion", ("%d modifiers, %d curses" % [Tuning.DISTORT_MODS[cur], Tuning.DISTORT_CURSES[cur]]) if Distortion.mode_ok(cur) else "from Hard",
			"Bends a cleared dungeon for bigger rewards."]]
	var body := B.p("Everything that changes an enemy or a drop, on one page, with its number on %s. Ranks and modes have pages below; Prime, rarity and grades are under Armor, chips and relics." % Enums.MODE_NAMES[cur])
	body += B.table(["Modifier", "On " + Enums.MODE_NAMES[cur], "What it does"], rows)
	var nor := Compendium.enemy_numbers(Compendium.REF_KIND, c.enemy_level, cur)
	var eli := Compendium.enemy_numbers(Compendium.REF_KIND, c.enemy_level, cur, Enums.Variant.ELITE)
	body += B.example(["A %s Lv %d: normal %s HP, Elite %s HP: %d and %d hits at your damage." % [Compendium.REF_KIND, c.enemy_level, B.num(nor.hp), B.num(eli.hp),
		ceili(nor.hp / maxf(Compendium.your_hit(c, nor), 1.0)), ceili(eli.hp / maxf(Compendium.your_hit(c, eli), 1.0))]])
	return _e("At a glance", "book", body, "OVERVIEW")


static func modifier_entries(c: Dictionary) -> Array:
	var out: Array = [modifier_overview(c)]
	var cur: Enums.Mode = c.mode
	# Variants.
	var rows := []
	var orows := []
	for v in Enums.Variant.values():
		var m: Dictionary = Tuning.VARIANT_MULTS[v]
		var odds: Array = []
		for md in Enums.Mode.values():
			var o := VariantRoller.odds(md)
			odds.append(B.pct(o[v - 1]) if v > 0 else "-")
		rows.append([Enums.VARIANT_NAMES[v], B.mult(Tuning.VARIANT_SIZE[v]), B.mult(m.hp * Difficulty.rank_hp_mult(v, cur)), B.mult(m.dmg * Difficulty.elite_dmg_mult(v, cur)), B.mult(m.def), B.mult(m.reward),
			B.mult(m.cd), str(m.traits)])
		orows.append([Enums.VARIANT_NAMES[v]] + odds)
	var body := B.p("Every enemy that spawns rolls a rank. Higher ranks are bigger, tougher, hit harder, act sooner and pay much more. Their name shows the rank, and so does their size.")
	body += B.table(["Rank", "Size", "HP", "Dmg", "DEF", "Reward", "Pace", "Traits"], rows)
	body += B.note("Pace is how fast its attacks come round again. On Nightmare, Elites and Super Elites hit at %s of their usual damage, because the mode raises it so far. Rewards are XP, shards and gold. Elites and Super Elites also drop better items: see Item rarity and grades." % B.pct(Tuning.ELITE_MODE_DMG[-1]))
	body += B.h("Chance to roll each rank, per spawn")
	body += B.table(["Rank"] + Enums.MODE_NAMES.map(func(n): return n), orows)
	var ref := Compendium.enemy_numbers(Compendium.REF_KIND, c.enemy_level, cur, Enums.Variant.ELITE)
	var nor := Compendium.enemy_numbers(Compendium.REF_KIND, c.enemy_level, cur)
	body += B.example(["%s Lv %d on %s: normal %s HP; an Elite has %s HP and its blow is %s." % [Compendium.REF_KIND, c.enemy_level, Enums.MODE_NAMES[cur],
		B.num(nor.hp), B.num(ref.hp), B.num(ref.blow)],
		"At your damage that is %d hits for a normal one and %d for an Elite." % [ceili(nor.hp / maxf(Compendium.your_hit(c, nor), 1.0)), ceili(ref.hp / maxf(Compendium.your_hit(c, ref), 1.0))]])
	out.append(_e("Rare, Elite and Super Elite", "enemy", body, "RANKS"))
	# Elite traits.
	var tb := B.p("Elites carry %d trait, Super Elites %d, all different. Super Elites also call %d adds once at half health." % [
		Tuning.VARIANT_MULTS[Enums.Variant.ELITE].traits, Tuning.VARIANT_MULTS[Enums.Variant.SUPER_ELITE].traits, EliteTraits.SUPER_SUMMON_COUNT])
	var nums := {
		EliteTraits.Trait.SHIELDED: "%s of max HP, damage %s while it holds" % [B.pct(EliteTraits.SHIELD_HP_SHARE), B.mult(EliteTraits.SHIELD_DAMAGE_TAKEN)],
		EliteTraits.Trait.HASTED: "speed %s" % B.mult(EliteTraits.HASTE_MULT),
		EliteTraits.Trait.VAMPIRIC: "heals %s of damage dealt" % B.pct(EliteTraits.VAMPIRIC_SHARE),
		EliteTraits.Trait.FRENZIED: "below %s HP: damage %s, speed %s" % [B.pct(EliteTraits.FRENZY_HP), B.mult(EliteTraits.FRENZY_DMG), B.mult(EliteTraits.FRENZY_SPEED)],
		EliteTraits.Trait.WARDED: "+%d to every resistance" % int(EliteTraits.WARDED_RES)}
	var trows := []
	for t in EliteTraits.Trait.values():
		trows.append([EliteTraits.NAMES[t], nums.get(t, "see its text"), T.ELITE_TRAIT_TEXT[t]])
	tb += B.table(["Trait", "Value", "What it does"], trows)
	out.append(_e("Elite traits", "evolve", tb, "ELITES"))
	# Affinity chance.
	var ab := B.p("Any enemy can be born with an elemental affinity. It is a separate roll from its rank. The chances:")
	ab += B.table(["Mode", "Normal / Rare", "Elite", "Super Elite"], Enums.Mode.values().map(func(m): return [Enums.MODE_NAMES[m], B.pct(Affinity.chance(Enums.Variant.NORMAL, m)), B.pct(Affinity.chance(Enums.Variant.ELITE, m)), B.pct(Affinity.chance(Enums.Variant.SUPER_ELITE, m))]))
	ab += B.p("The colours: " + ", ".join(Affinity.DATA.keys().map(func(k): return "%s (%s, %s)" % [Affinity.name_of(k), ChipDef.ELEMENT_NAMES[Affinity.DATA[k].element], Enums.STATUS_NAMES[Affinity.DATA[k].status]])) + ". Swamp regions lean toward Venom. Full rules: see Affinities.")
	ab += B.example(["On %s a normal enemy is born with an affinity %s of the time." % [Enums.MODE_NAMES[cur], B.pct(Affinity.chance(Enums.Variant.NORMAL, cur))]])
	out.append(_e("Affinity chance", "spell", ab, "COLOURS"))
	# Modes.
	var mrows := []
	for md in Enums.Mode.values():
		var o := VariantRoller.odds(md)
		mrows.append([Enums.MODE_NAMES[md], Difficulty.level_text(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, md), B.mult(Tuning.MODE_ENEMY_HP[md]), B.mult(Tuning.MODE_ENEMY_DMG[md]),
			B.pct(o[0]), B.pct(o[1]), B.pct(o[2])])
	var mb := B.p("On Normal every zone keeps its own enemy levels. From Hard, enemies stand above your level, locked when you arrive in a region and never under the zone's floor. A mode also multiplies enemy HP and damage, and lifts the best grade that drops. Your level, tech, gear and records carry across modes. The Mode Stone in camp switches modes.")
	mb += B.table(["Mode", "Enemy level", "HP", "Damage", "Rare", "Elite", "Super"], mrows)
	mb += B.h("Drops, traps and fights")
	var drow2 := []
	for md in Enums.Mode.values():
		drow2.append([Enums.MODE_NAMES[md], _top_grade_text(md), B.pct(Tuning.PRIME_CHANCE[md]), _chip_text(md), B.pct(Tuning.GLASS_PERK_CHANCE[md]), B.pct(Affinity.chance(Enums.Variant.NORMAL, md)),
			"%d" % roundi(Encounter.budget(md))])
	mb += B.table(["Mode", "Best grade", "Prime", "Chip drops", "Glass", "Affinity", "Waves"], drow2)
	var frows := []
	for md in Enums.Mode.values():
		frows.append([Enums.MODE_NAMES[md], B.mult(GateSiege.walker_speed_mult(md)), B.mult(SpireLeviathan.gap_mult(md)), _hard_move_text(md), str(SpireLeviathan.max_mires(md)),
			B.mult(FloorHazard.dead_mult(md)), B.mult(FloorHazard.share_mult(md))])
	mb += B.table(["Mode", "Siege walkers", "Boss gaps", "Extra boss attack", "Mire patches", "Hazard rest time", "Hazard damage"], frows)
	mb += B.note("Hard and up add a hidden room behind a cracked wall in the Spire, and a heavier extra enemy in every wave. Every boss gains an extra attack there. Warnings before hazards and boss attacks never get shorter. XP, shards and gold follow the enemy's level, not the mode.")
	mb += B.example(["You are playing on %s. The Spire's enemies are %s, and the best grade that drops is %s." % [Enums.MODE_NAMES[cur],
		Difficulty.level_text(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, cur), _top_grade_text(cur)]])
	mb += B.note("Glass is the share of gear drops with a glass perk (and of chip drops that are glass). From Hard, the Distortion Engine in camp can bend a dungeon you have cleared: see Distorted dungeons.")
	out.append(_e("Difficulty modes: compared", "mode", mb, "MODES"))
	for md in Enums.Mode.values():
		out.append(_mode_entry(c, md))
	return out


## The modifier pages in reading order, with packs beside the ranks they come with (step 554).
static func rank_entries(c: Dictionary) -> Array:
	var all := modifier_entries(c)
	return [all[0]] + Compendium.grouped("Ranks and packs", all.slice(1, 4) + [_more(c, "packs")]) + Compendium.grouped("Difficulty modes", all.slice(4))


static func _prime_entry(c: Dictionary) -> Dictionary:
	var pb := B.p("A Prime weapon is a rare drop with bands of light across its steel, one more for each effect it has learned, +%s attack and upgrade levels +0 to +%d at the Forge. Upgrading never fails." % [B.pct(Tuning.PRIME_ATK_BONUS), Tuning.PRIME_MAX_LEVEL])
	pb += B.table(["Mode"] + Enums.MODE_NAMES.map(func(n): return n), [["Chance per weapon drop"] + Tuning.PRIME_CHANCE.map(func(v): return B.pct(v))])
	var lvl := []
	for l in range(0, Tuning.PRIME_MAX_LEVEL + 1):
		var cost := ""
		if l > 0:
			cost = "%d Weapon Parts%s" % [PrimeUpgrade.parts_needed(l), " + a Prime Heart" if PrimeUpgrade.needs_material(l) else ""]
		lvl.append(["+%d" % l, B.mult(PrimeUpgrade.atk_mult(l)), cost, "yes" if l in Tuning.PRIME_EFFECT_LEVELS else ""])
	pb += B.table(["Level", "ATK", "Cost to reach it", "New effect"], lvl)
	pb += B.p("Effects: at +%d, +%d and +%d. Every %s attack fires the family's effect: a Slash wave, a Blunt quake, a Pierce spike, a Crush aftershock, a piercing shot (a Rifle: a harder one), a wider Blast, a Force palm, a falling star for Cast. At +%d crit damage rises %s. At +%d the effect grows." % [
		Tuning.PRIME_EFFECT_LEVELS[0], Tuning.PRIME_EFFECT_LEVELS[1], Tuning.PRIME_EFFECT_LEVELS[2], "4th" if Tuning.PRIME_EVERY_N == 4 else str(Tuning.PRIME_EVERY_N),
		Tuning.PRIME_EFFECT_LEVELS[1], "+" + B.pct(Tuning.PRIME_CRIT_DMG), Tuning.PRIME_EFFECT_LEVELS[2]])
	pb += B.p("The whole weapon shines when its next attack carries the effect, so you can save that blow for when it counts. A Prime on the ground has a pale four-pointed star under it.")
	pb += B.p("Choice: each of those levels offers two effects for the weapon's type, and the Forge lists them under the weapon. When you reach one you pick, and the first pick is free; switching later costs %s gold (at +%d / +%d / +%d). Weapons that were Prime before keep the effects above until you switch. The +%d \"grows\" effect needs the +%d attack effect, so swapping that one out swaps the +%d one too." % [
		"%d / %d / %d" % Tuning.PRIME_SWITCH_FEE, Tuning.PRIME_EFFECT_LEVELS[0], Tuning.PRIME_EFFECT_LEVELS[1], Tuning.PRIME_EFFECT_LEVELS[2], Tuning.PRIME_EFFECT_LEVELS[2], Tuning.PRIME_EFFECT_LEVELS[0], Tuning.PRIME_EFFECT_LEVELS[2]])
	var item: GearItem = c.item
	pb += B.example(["Your weapon: %s." % ("Prime +%d, ATK ×%.2f" % [item.prime_level, PrimeUpgrade.atk_mult(item.prime_level)] if item.prime else "not Prime. The first Leviathan clear always gives one, of the kind of weapon in your hands")])
	pb += B.h("Prime Imprint") + B.p("The Forge can use up a Prime weapon to lift another of the same type, for a Prime Heart: one that isn't Prime, or a Prime of a lower level. Its level and effect picks move over and its chips come back. Its Masterwork can come too, for the gold between what those Mks cost on the two weapons. Affixes and the rest are lost. An ascended weapon can neither give nor take one.")
	return _e("Prime gear", "upgrade", pb, "RARE UPGRADES")


static func _rarity_entry(_c: Dictionary) -> Dictionary:
	var rb := B.p("Every drop has a rarity (how special it is) and a grade (how strong its base is). Rarity sets sockets and affixes; grade sets the numbers.")
	var rrows := []
	var total := 0.0
	for wv in Tuning.RARITY_WEIGHTS:
		total += wv
	for r in Enums.Rarity.values():
		rrows.append([Enums.RARITY_NAMES[r], "%.1f%%" % (Tuning.RARITY_WEIGHTS[r] / total * 100.0) if r != Enums.Rarity.MYTHIC else "%.1f%% (not on Normal)" % (Tuning.RARITY_WEIGHTS[r] / total * 100.0),
			"%d–%d" % [Tuning.CHIP_SLOTS[r][0], Tuning.CHIP_SLOTS[r][1]], str(Tuning.AFFIX_COUNT[r]), "%s – %s" % [B.mult(Tuning.STAT_ROLL[r][0]), B.mult(Tuning.STAT_ROLL[r][1])]])
	rb += B.table(["Rarity", "Base chance", "Chip slots", "Affixes", "Stat roll"], rrows)
	var grows := []
	for g in Enums.Grade.values():
		grows.append([Enums.GRADE_NAMES[g], str(Tuning.GRADE_BASE_ATK[g]), str(Tuning.GRADE_TECH_REQ[g]), "Lv %d" % Tuning.ARMOR_LEVEL_REQ[g], B.mult(Tuning.ARMOR_GRADE_MULT[g]),
			"Lv %d+" % (g * Tuning.GRADE_LEVEL_STEP), "%d / %d" % [Tuning.PRICE_WEAPON[g], Tuning.PRICE_ARMOR[g]]])
	rb += B.table(["Grade", "ATK", "Tech", "Wear at", "Armor", "Drops", "Price"], grows)
	rb += B.note("ATK is the weapon's base at that grade; Tech is the weapon tech needed to wield it; Wear at is the level for armor; Armor is the stat multiplier; Drops is the enemy level where it starts to drop, in a mode that allows it; Price is weapon / armor in gold.")
	rb += B.p("A drop's grade is the enemy's level ÷ %d, plus the mode's bonus (%s), and %s of the time one grade lower. Each mode has a best grade: %s. Alpha, Beta and Gamma are the first three; Delta, Epsilon, Zeta and Omega follow." % [
		Tuning.GRADE_LEVEL_STEP, "/".join(Tuning.GRADE_MODE_BONUS.map(func(v): return "+%d" % v)) + " by mode", B.pct(Tuning.GRADE_DOWNSHIFT_CHANCE),
		", ".join(Enums.Mode.values().map(func(md): return "%s %s" % [Enums.MODE_NAMES[md], _top_grade_text(md)]))])
	var drows := []
	for k in Tuning.DROP_TABLE:
		var d: Dictionary = Tuning.DROP_TABLE[k]
		var better: Array = []
		for r in d.mults:
			better.append("%s %s" % [Enums.RARITY_NAMES[r], B.mult(d.mults[r])])
		drows.append([{"wayside": "Hop trail's chest", "wayside_tall": "Tallest leaning ruin's chest", "event": "An event's prize", "event_rich": "A harder event's prize", "field_chest": "Chest in a field",
		"gate_1": "Gate chest, 1-2 lamps", "gate_3": "Gate chest, 3-4 lamps", "gate_5": "Gate chest, all 5 lamps"}.get(String(k), String(k).replace("_", " ").capitalize()), B.pct(d.chance), str(d.rolls), Enums.RARITY_NAMES[d.floor] + " or better",
			", ".join(better) if not better.is_empty() else "-"])
	rb += B.h("Drops by source") + B.table(["Source", "Item chance", "Rolls", "At least", "Better odds"], drows)
	rb += B.note("A pity bonus adds %s to the Legendary weight after every drop that is not Legendary or better, and resets when one drops." % B.pct(Tuning.PITY_PER_MISS))
	return _e("Item rarity and grades", "gold", rb, "LOOT")


static func _chip_text(md: Enums.Mode) -> String:
	var better: float = LootFactory.CHIP_BETTER_CHANCE
	match md:
		Enums.Mode.NORMAL: return "Alpha"
		Enums.Mode.HARD: return "Alpha, %s Beta" % B.pct(better)
		Enums.Mode.VERY_HARD: return "Beta, %s Gamma" % B.pct(better)
	return "Gamma"


## The best weapon and armor grade a mode drops (step 276).
static func _top_grade_text(md: Enums.Mode) -> String:
	var top: String = Enums.GRADE_NAMES[Tuning.MODE_TOP_GRADE[md]]
	return top if md != Enums.Mode.NIGHTMARE else "%s (Omega %s)" % [top, B.pct(Tuning.OMEGA_CHANCE)]


static func _mode_entry(c: Dictionary, md: Enums.Mode) -> Dictionary:
	var p: PlayerProgress = c.p
	var o := VariantRoller.odds(md)
	var open := p.mode_unlocked(md)
	var unlock := "Open from the start."
	match md:
		Enums.Mode.HARD: unlock = "Beat the Zenith Sovereign (the Orrery Citadel, Skyreach Isles) on Normal."
		Enums.Mode.VERY_HARD: unlock = "Beat the Zenith Sovereign on Hard."
		Enums.Mode.NIGHTMARE: unlock = "Beat the Zenith Sovereign on Very Hard."
	var body := B.table(["Rule", "On this mode"], [
		["Status", ("Unlocked" if open else "Locked: ") + ("" if open else unlock)],
		["Unlock", unlock],
		["Enemy level", Difficulty.level_text(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, md) + " in the Spire"],
		["Enemy HP and damage", "%s HP, %s damage (bosses too)" % [B.mult(Tuning.MODE_ENEMY_HP[md]), B.mult(Tuning.MODE_ENEMY_DMG[md])]],
		["Rare / Elite / Super", "%s / %s / %s per spawn" % [B.pct(o[0]), B.pct(o[1]), B.pct(o[2])]],
		["Affinity chance", B.pct(Affinity.chance(Enums.Variant.NORMAL, md))],
		["Best item grade", "%s; Mythic items %s" % [_top_grade_text(md), "cannot drop" if md == Enums.Mode.NORMAL else "can drop"]],
		["Prime weapon chance", B.pct(Tuning.PRIME_CHANCE[md]) + " per weapon drop"],
		["Chip drops", _chip_text(md)],
		["Siege walkers", B.mult(GateSiege.walker_speed_mult(md))],
		["Bosses", "wait %s between attacks; extra attack: %s" % [B.mult(SpireLeviathan.gap_mult(md)), _hard_move_text(md)]],
		["Leviathan", "%d mire patches" % SpireLeviathan.max_mires(md)],
		["Floor hazards", "rest time %s, damage %s" % [B.mult(FloorHazard.dead_mult(md)), B.mult(FloorHazard.share_mult(md))]]], true)
	var e := Compendium.enemy_numbers(Compendium.REF_KIND, Difficulty.enemy_level(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, p.level, md), md)
	body += B.example(["A %s there is Lv %d with %s HP; its blow is %s raw." % [Compendium.REF_KIND, e.level, B.num(e.hp), B.num(e.blow)],
		"Your hit would be %s: %d hits to kill." % [B.num(Compendium.your_hit(c, e)), ceili(e.hp / maxf(Compendium.your_hit(c, e), 1.0))]], "AT YOUR LEVEL")
	return _e(Enums.MODE_NAMES[md], "mode" if open else "lock", body, "MODE", {"tag": "CURRENT" if p.mode == md else ("" if open else "LOCKED"),
		"color": [UiStyle.TEXT, UiStyle.GOLD, UiStyle.LOSS, UiStyle.DANGER][md]})


## Step 388: a boss's extra attack on mode `md`, in a few words.
static func _hard_move_text(md: int) -> String:
	var n := HardMove.strikes(md)
	return "none" if n == 0 else "%d %s in a row" % [n, "strike" if n == 1 else "strikes"]


# --- Weapons ---------------------------------------------------------------------------------------

## Step 353 (C1): every weapon family side by side. Yours is marked in words, not colour alone.
static func weapon_overview(c: Dictionary) -> Dictionary:
	var cur: WeaponDef = c.w
	var rows := []
	for f in SliceContent.FAMILIES:
		var w := SliceContent.weapon(f)
		var extra: Array = []
		if w.stun_chance > 0.0:
			extra.append("stagger %s" % B.pct(w.stun_chance))
		if w.status != Enums.Status.NONE:
			extra.append("%s %s" % [Enums.STATUS_NAMES[w.status], B.pct(w.status_chance)])
		if w.dodge_chance() > 0.0:
			extra.append("dodge %s" % B.pct(w.dodge_chance()))
		if w.pellets > 1:
			extra.append("%d pellets" % w.pellets)
		if w.blast_radius > 0.0:
			extra.append("burst %.1f m" % w.blast_radius)
		rows.append([f + ("  ◄ yours" if f == cur.family else ""), Enums.WEAPON_TYPE_NAMES[w.type] + (" (ranged)" if w.ranged else ""),
			Tuning.archetype_label(f), "%d hit%s, last %s" % [w.combo.size(), "" if w.combo.size() == 1 else "s", B.mult(w.combo[-1])],
			"%.2f s" % w.swing_time, "%s, %s" % [B.pct(w.crit_chance), B.mult(w.crit_mult)], ", ".join(extra) if not extra.is_empty() else "-"])
	var body := B.p("Every weapon family side by side. Each has its own page below with its grades, perks, finisher and Prime choices.")
	body += B.table(["Family", "Type", "Weight", "Combo", "Swing", "Crit", "Extra"], rows)
	body += B.note("Combo is the hits in a chain and the finisher's multiplier; Swing is one swing at 0 SPD; Crit is chance and multiplier; Extra is stagger, the status it applies, passive dodge and shot shape.")
	body += B.example(["Your %s: ATK %s, %d-hit combo, %s tech %s." % [cur.family, B.num(c.atk), cur.combo.size(), Enums.WEAPON_TYPE_NAMES[cur.type], B.num(c.tech)]])
	return _e("At a glance", "book", body, "OVERVIEW")


static func weapon_entries(c: Dictionary) -> Array:
	var out: Array = [weapon_overview(c)]
	var cur: WeaponDef = c.w
	for f in SliceContent.FAMILIES:
		var w := SliceContent.weapon(f)
		var info: Dictionary = T.FAMILY_TEXT.get(f, {})
		var body := B.p(String(info.get("play", "")))
		var combo := " → ".join(w.combo.map(func(v): return B.mult(v)))
		var rows := [
			["Type", Enums.WEAPON_TYPE_NAMES[w.type] + (" (ranged)" if w.ranged else "")],
			["Weight", "%s: %s speed bonus" % [Tuning.archetype_label(f), B.pct(Tuning.archetype_spd(f))]],
			["Base ATK", "grade base %s%s" % [B.mult(w.atk_mod), "" if w.ranged else ", %s melee" % B.mult(Tuning.MELEE_ATK_BONUS)]],
			["Combo", "%d hit%s: %s" % [w.combo.size(), "" if w.combo.size() == 1 else "s", combo]],
			["Swing time", B.secs(w.swing_time) if w.swing_time < 1.0 else "%.2f s" % w.swing_time],
			["Reach", "%.1f m" % w.reach],
			["Crit", "%s chance, %s damage" % [B.pct(w.crit_chance), B.mult(w.crit_mult)]],
			["Finisher", String(info.get("finisher", ""))]]
		if w.stun_chance > 0.0:
			rows.append(["Stagger", "%s per hit, %s" % [B.pct(w.stun_chance), B.secs(w.stun_time)]])
		if w.status != Enums.Status.NONE:
			rows.append(["Applies", "%s, %s per %s" % [Enums.STATUS_NAMES[w.status], B.pct(w.status_chance), "critical hit" if w.status_on_crit else "hit"]])
		if w.dodge_chance() > 0.0:
			rows.append(["Passive dodge", B.pct(w.dodge_chance()) + (" at Alpha, +%s per grade" % B.pct(Tuning.RAPIER_DODGE_PER_GRADE) if f == "Rapier" else "")])
		if w.pellets > 1:
			rows.append(["Pellets", str(w.pellets)])
		if w.blast_radius > 0.0:
			rows.append(["Burst radius", "%.1f m" % w.blast_radius])
		if w.damage_scale != 1.0:
			rows.append(["Hit scale", B.mult(w.damage_scale)])
		body += B.table(["Stat", "Value"], rows, true)
		var grows := []
		for g in Enums.Grade.values():
			var wg := SliceContent.weapon(f, g)
			grows.append([Enums.GRADE_NAMES[g], B.num(wg.atk()), str(wg.tech_required()), B.num(Tuning.PRICE_WEAPON[g])])
		body += B.h("Grades") + B.table(["Grade", "ATK", "Tech needed (%s)" % Enums.WEAPON_TYPE_NAMES[w.type], "Price"], grows)
		var tech: float = (c.p as PlayerProgress).tech.get_tech(w.type)
		var unlocked := 0
		for g in Enums.Grade.values():
			if tech >= Tuning.GRADE_TECH_REQ[g]:
				unlocked = g
		body += _weapon_build(c, f, w)
		body += B.example(["Your %s tech is %s: you can wield %s grade or lower." % [Enums.WEAPON_TYPE_NAMES[w.type], B.num(tech), Enums.GRADE_NAMES[unlocked]]])
		out.append(_e(f, weapon_icon(w), body, Enums.WEAPON_TYPE_NAMES[w.type].to_upper(), {"tag": "YOURS" if f == cur.family else "", "group": Enums.WEAPON_TYPE_NAMES[w.type]}))
	# The types one after another: a few families were added after their type's others.
	var sorted: Array = [out[0]]
	for t in Enums.WEAPON_TYPE_NAMES:
		sorted.append_array(out.slice(1).filter(func(e): return e.group == t))
	return sorted


## Step 184: everything a build can hang on one weapon family, on its own page.
static func _weapon_build(c: Dictionary, f: String, w: WeaponDef) -> String:
	var p: PlayerProgress = c.p
	var b := B.h("Building on it")
	var rows: Array = []
	var ms := WeaponPerks.mastery(f)
	for i in ms.size():
		rows.append([WeaponPerks.display_name(ms[i]), "Mastery, %s tech %d" % [Enums.WEAPON_TYPE_NAMES[w.type], Tuning.MASTERY_TECH[i]], WeaponPerks.describe(ms[i])])
	for id in WeaponPerks.pool(f):
		rows.append([WeaponPerks.display_name(id), "Rolled on drops", WeaponPerks.describe(id)])
	for id in DeepGear.ROWS:   # step 676
		if DeepGear.ROWS[id].family == f:
			rows.append([DeepGear.display_name(id), "The %s, only in the Lantern Deep" % DeepGear.piece_name(id), DeepGear.describe(id)])
	for id in BossMythics.ROWS:   # step 735
		if BossMythics.ROWS[id].family == f:
			rows.append([BossMythics.display_name(id), "The %s, only from the %s" % [BossMythics.piece_name(id), BossMythics.BOSS_NAMES[BossMythics.ROWS[id].boss]], BossMythics.describe(id)])
	if not rows.is_empty():
		b += B.table(["Perk", "How", "Effect"], rows)
	if PrimeEffects.has_options(w.type):
		var pr: Array = []
		for tier in Tuning.PRIME_EFFECT_LEVELS.size():
			pr.append(["+%d" % Tuning.PRIME_EFFECT_LEVELS[tier], PrimeEffects.text(w.type, tier, 0, w.family), PrimeEffects.text(w.type, tier, 1, w.family)])
		b += B.table(["Prime level", "Choice A", "Choice B"], pr)
	var rel: Array = SliceContent.relics().filter(func(r): return r.slot != 2 and r.works_with(w.type))
	if not rel.is_empty():
		b += B.table(["Slot 1 relic", "Effect"], rel.map(func(r): return [r.display_name, r.description]))
	if w.status != Enums.Status.NONE:
		var partners: Array = []
		for pair in Reactions.PAIRS:
			if pair[2] == w.status or pair[3] == w.status:
				partners.append("%s (with %s)" % [pair[1], Enums.STATUS_NAMES[pair[3] if pair[2] == w.status else pair[2]]])
		if not partners.is_empty():
			b += B.p("Its %s sets up these reactions: %s. An Element chip, a tree notable or a second weapon can bring the other half." % [Enums.STATUS_NAMES[w.status], ", ".join(partners)])
	var tech: float = p.tech.get_tech(w.type)
	var next := -1
	for t in Tuning.MASTERY_TECH:
		if tech < t:
			next = t
			break
	b += B.p("Mastery: %s." % ("all perks open" if next < 0 else "the next perk opens at %s tech %d (you have %s)" % [Enums.WEAPON_TYPE_NAMES[w.type], next, B.num(tech)]))
	return b


static func weapon_icon(w: WeaponDef) -> String:
	return ["slash", "slash", "blunt", "blunt", "shot", "shot", "blunt", "cast"][clampi(w.type, 0, 7)]


# --- Chips, relics, tech, disks -------------------------------------------------------------------------

## Everything you wear and what goes in it (step 554: the Forge, shops, disks and tech have sections of their own).
static func gear_entries(c: Dictionary) -> Array:
	return (Compendium.grouped("What makes a piece good", [_rarity_entry(c), _affix_entry(c), _prime_entry(c), _glass_entry(c)])
		+ Compendium.grouped("Armor", [_armor_entry(c)] + armor_perk_entries(c) + [deep_gear_entry(c)])
		+ Compendium.grouped("Boss Mythics", mythic_entries(c))
		+ Compendium.grouped("Chips", chip_entries(c)) + Compendium.grouped("Relics", relic_entries(c)))


## The Forge, the Blightwell, chests, shards and money.
static func craft_entries(c: Dictionary) -> Array:
	return (Compendium.grouped("Forge and Blightwell", [_more(c, "forge"), _forge_entry(c), _corruption_entry(c), _ascend_entry(c)])
		+ Compendium.grouped("Shops and money", [_chest_entry(c), _more(c, "shardkeeper"), _price_entry(c)]))


static func supply_entries(c: Dictionary) -> Array:
	return Compendium.grouped("Disks", disk_entries(c)) + Compendium.grouped("Tools", [_more(c, "tools")])


## Chips on three pages (step 554): the stat chips, the trigger chips, and the rules for both.
static func chip_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var rows := []
	var whats := []
	for f in ChipDef.Family.values():
		if f == ChipDef.Family.TRIGGER:
			whats.append(["Trigger", ChipHelp.WHAT[f]])
			continue
		var vals := []
		for g in Tuning.CHIP_GRADES:
			var ch := ChipDef.make(f, g, Enums.Element.FIRE)
			vals.append(ch._describe_base().replace("weapon only: hits deal Fire damage", "element damage"))
		rows.append([ChipDef.FAMILY_NAMES[f]] + vals)
		whats.append([ChipDef.FAMILY_NAMES[f], ChipHelp.WHAT[f]])
	var cb := B.p("Chips are small parts socketed into weapons and armor. Every chip has a family and a grade (Alpha, Beta, Gamma, Delta). Stat chips add a SHARE (a percentage) of what you already have, so they grow with your build; only Resist chips add a flat number. Trigger chips do something when their moment comes. Rarer gear has more sockets; taking a chip out is free and returns it to your bag.")
	cb += B.table(["Family", "Alpha", "Beta", "Gamma", "Delta"], rows)
	cb += B.h("What each does") + B.table(["Family", "What it does"], whats)
	var chiprows := []   # step 152 (GDD 22): the trigger chips, with their Alpha text; fusion-only ones are marked
	for k in Tuning.TRIGGER_CHIPS:
		var tc := ChipDef.make(ChipDef.Family.TRIGGER, 0, Enums.Element.NEUTRAL, k)
		chiprows.append([tc.trig_data().name, tc.slot_kind().capitalize(), tc._describe_base() + ("" if tc.trig_data().drop else " (fusion only)")])
	var tb := B.p("A trigger chip acts at a moment: a crit, a kill, a parry, a hit you take. Weapons take the offensive ones, armor the defensive ones. Higher grades work more often or hit harder.")
	tb += B.table(["Chip", "Goes in", "At Alpha"], chiprows)
	var sb := B.table(["Rule", "Detail"], [
		["Sockets", ", ".join(Enums.Rarity.values().map(func(r): return "%s %d–%d" % [Enums.RARITY_NAMES[r], Tuning.CHIP_SLOTS[r][0], Tuning.CHIP_SLOTS[r][1]]))],
		["Special sockets", "Gear above Epsilon can drop with one special socket (%s). %s. The boost belongs to the socket: any chip you put there gets it, and caps still hold." % [
			", ".join(Tuning.SOCKET_MOD_CHANCE.keys().map(func(gr): return "%s %s" % [Enums.GRADE_NAMES[gr], B.pct(Tuning.SOCKET_MOD_CHANCE[gr])])),
			"; ".join(Tuning.SOCKET_MODS.keys().map(func(id): return "%s: %s" % [SocketMods.display_name(id), SocketMods.describe(id)]))]],
		["One element chip", "A weapon holds one Element chip. It cannot go in armor."],
		["Fusion", "At the Shardkeeper two chips become one trigger chip: %s. The grade is the lower of the two; it costs %d / %d / %d / %d shards by that grade." % ["; ".join(Tuning.CHIP_RECIPES.map(func(r): return "%s + %s → %s" % [String(r[0]).capitalize(), String(r[1]).capitalize(), "that element's crit chip" if String(r[2]).ends_with("*") else Tuning.TRIGGER_CHIPS[r[2]].name])), Tuning.CHIP_FUSE_SHARDS[0], Tuning.CHIP_FUSE_SHARDS[1], Tuning.CHIP_FUSE_SHARDS[2], Tuning.CHIP_FUSE_SHARDS[3]]],
		["Chips in armor", "%s Ward, Resist, Leech and trigger chips are full in any armor." % " ".join(Tuning.ARMOR_CHIP_HOME.keys().map(func(k): return ChipHelp.home_line(ChipDef.FAMILY_KEYS.find(k))))],
		["Trigger drops", "%s of chip drops are trigger chips. Weapons take the offensive ones, armor the defensive ones." % B.pct(Tuning.TRIGGER_DROP_SHARE)],
		["Haste cap", "Haste from chips and gear together stops at %s (the Scout Board's own haste adds on top)." % B.pct(Tuning.CHIP_HASTE_CAP)],
		["Glass chips", "From Hard, some %s chips drop as glass: about twice the bonus, and you take more damage. See Glass gear." % ", ".join(Tuning.GLASS_CHIP_VALUES.keys().map(func(k): return String(k).capitalize()))],
		["Same chip twice", "Equal chips stack in your bag and can be upgraded."],
		["Upgrading", "Alpha → Beta: %d shards and %d copies; Beta → Gamma: %d shards and %d copies (Shardkeeper)." % [Tuning.CHIP_UPGRADE_SHARDS[0], Tuning.CHIP_UPGRADE_DUPES, Tuning.CHIP_UPGRADE_SHARDS[1], Tuning.CHIP_UPGRADE_DUPES]],
		["Delta chips", "Gamma → Delta: %d shards and %d copies, once Aether Faults are open. Delta chips never drop and no shop sells them. A trigger chip that already works every time at Gamma lasts %d%% longer at Delta instead." % [Tuning.CHIP_UPGRADE_SHARDS[2], Tuning.CHIP_UPGRADE_DUPES, roundi((Tuning.LONG_AT_DELTA[3] - 1.0) * 100)]],
		["Chip levels", "A Delta chip goes up to +%d at the Shardkeeper, worn or in the bag. Each level adds %s of its Delta value (a chip that always works lasts longer). Each Aether Fault closed inside the clock pays one attempt of its tier: %s when the tier is at least twice the level you want, %s less for each tier short. A failure costs only the attempt. A levelled chip can't be fused." % [
			Tuning.CHIP_LEVEL_TOP, B.pct(Tuning.CHIP_LEVEL_SHARE), B.pct(Tuning.CHIP_LEVEL_CHANCE), B.pct(Tuning.CHIP_LEVEL_SHORT)]],
		["Prices", "Alpha %d gold, Beta %d, Gamma %d" % [Tuning.PRICE_CHIP[0], Tuning.PRICE_CHIP[1], Tuning.PRICE_CHIP[2]]],
		["Grafts", "Older chips may carry one (%s): a small passive from a Sapstone. It stays, but no new ones are made." % ", ".join(Sapstones.ORDER.map(func(k): return Sapstones.GRAFTS[k].name))]], true)
	var worn := 0
	for g in p.equipment.pieces():
		worn += g.chip_count()
	cb += B.example(["You have %d chip%s socketed in your gear and %d loose in the bag." % [worn, "" if worn == 1 else "s", p.inventory.chip_counts.values().reduce(func(a, b): return a + b, 0)]])
	return [_e("Chips", "chip", cb, "SOCKETS"), _e("Trigger chips", "chip", tb, "SOCKETS"), _e("Sockets, fusion and upgrades", "chip", sb, "RULES")]


## Relics on two pages (step 554): slot 1 by weapon type, slot 2 for any weapon. A boss's uniques have their own page,
## which keeps the ones you haven't found secret.
static func relic_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var rb := B.p("Relics are chosen by hand, in two slots. Slot 1 reshapes one weapon type (waves, rings, splits, echoes) and works only with that type; each weapon remembers the relic you gave it, and the game never swaps it for you. The relics of a type are trade-offs, not upgrades. Slot 2 holds a universal trigger relic (on parry, on kill, on a spell hit...) that works with any weapon; it opens after your first Spire Leviathan clear. Mark up to %d favourite weapons on the weapons page (%s) and swap between them in play (%s); you cannot swap mid-swing." % [p.fav_weapons.size(), T.menu_key("F", "L3"), T.key("weapon_swap")])
	var name_of := func(r): return r.display_name + (" ◄ worn" if (p.equipment.relic != null and p.equipment.relic.id == r.id)
		or (p.equipment.relic2 != null and p.equipment.relic2.id == r.id) else "")
	var all := SliceContent.relics()
	for t in Enums.WeaponType.values():
		var mine: Array = all.filter(func(r): return r.slot != 2 and r.boss == &"" and r.works_with(t))
		if not mine.is_empty():
			rb += B.h(Enums.WEAPON_TYPE_NAMES[t]) + B.table(["Relic", "Effect"], mine.map(func(r): return [name_of.call(r), r.description]))
	var cr: RelicDef = p.equipment.relic
	rb += B.example(["Slot 1: %s." % (cr.display_name if cr else "no relic"),
		"Slot 2: %s." % (p.equipment.relic2.display_name if p.equipment.relic2 else ("no relic" if RelicDef.slot2_open(p) else "locked, " + "it opens after your first Spire Leviathan clear")),
		"Your %s is a %s weapon." % [(c.w as WeaponDef).family, Enums.WEAPON_TYPE_NAMES[(c.w as WeaponDef).type]]])
	var ub := B.p("These work with any weapon and go in slot 2, which opens with your first Spire Leviathan clear. Bosses drop more of them: see Boss uniques.")
	ub += B.table(["Relic", "Effect"], all.filter(func(r): return r.slot == 2 and r.boss == &"").map(func(r): return [name_of.call(r), r.description]))
	return [_e("Relics for one weapon type", "relic", rb, "SLOT 1", {"names_buttons": true}), _e("Relics for any weapon", "relic", ub, "SLOT 2"), _uniques_entry(c)]


## Armor perks, cores and boards on a page each (step 554).
static func armor_perk_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var pb := B.p("Every armor piece that drops rolls one perk from its family's list. A perk changes how the piece plays, not just its numbers; the item's name and page say which it has. Shop armor has none. Perks on your core and your board both work. From Hard a drop may roll a glass perk instead (see Glass gear), and the Forge can reroll a perk. Stirring at the Blightwell may turn it into a glass one.")
	var out: Array = []
	for board in [false, true]:
		var b := pb if not board else B.p("The same rules as for cores: a dropped board rolls one perk from its family's list.")
		for fam in SliceContent.ARMOR_FAMILIES:
			if (SliceContent.armor(fam).slot == ArmorDef.Slot.BOARD) == board:
				b += B.h(fam)
				if ArmorLinks.has(fam):   # step 724: what the family does without a perk
					var plain := GearItem.of_armor(SliceContent.armor(fam))
					b += B.p("%s: %s %s" % ["Link, on every one" if board else "Signature, on every one", ArmorLinks.text(plain),
						"%s rolls on the piece make it stronger, at most twice as strong." % ArmorLinks.STAT[ArmorLinks.key_stat(fam)]])
				b += B.table(["Perk", "Effect"], ArmorPerks.pool(fam).map(func(id):
					return [ArmorPerks.display_name(id) + (" ◄ worn" if p.equipment.has_perk(id) else ""), ArmorPerks.describe(id)]))
		out.append(_e("Board perks" if board else "Core perks", "board" if board else "core", b, "ARMOR EFFECTS"))
	return out


## Step 735: the gear only one boss drops: how it drops, then a page a piece, which marks the one you hunt.
static func mythic_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var md: Enums.Mode = c.get("mode", Enums.Mode.NORMAL)
	var t := Tuning.BOSS_MYTHIC_DROP
	var all := BossMythics.ROWS.size()
	var b := B.p("Mythic gear that one boss drops and nothing else does: no shop, chest, cache, Fault reward or reroll. Each piece is a family you know with a power of its own in place of the rolled perk. The power is fixed: the Forge and the Blightwell can change the affixes, never the power.")
	b += B.table(["", "Hard", "Very Hard", "Nightmare"], [
		["A kill drops one"] + t.chance.slice(1).map(func(v): return B.pct(v)),
		["With its part broken"] + t.chance.slice(1).map(func(v): return B.pct(v * t.part)),
		["For each miss on that boss"] + [1, 2, 3].map(func(_i): return "+" + B.pct(t.miss))])
	b += B.p("Normal never drops one. Overload counts as Nightmare. A Fault's Warden gives %s of these odds." % B.pct(t.fault))
	b += B.p("Open a piece below to mark it: it is then %d times as likely as each other piece of that boss. You can't get one twice until you have found all of that boss's, except the one you marked." % t.mark)
	b += B.h("Take it home") + B.p("Beat a piece's own boss with it on and it rises to that mode's best grade, for certain and for nothing: %s. Its affixes grow with it; its roll, chips and power stay. If you can't use it at the next grade yet, the rise waits until you can." % BossMythics.home_text())
	var rows := []
	for boss in BossMythics.bosses():
		var mark: StringName = p.mythic_marks.get(boss, &"")
		rows.append([BossMythics.BOSS_NAMES[boss], "%d of %d" % [BossMythics.found_of(p, boss), BossMythics.of_boss(boss).size()],
			BossMythics.piece_name(mark) if mark != &"" else "none", str(int(p.mythic_misses.get(boss, 0))), B.pct(BossMythics.chance(p, boss, md))])
	b += B.h("Your hunt") + B.table(["Boss", "Found", "Marked", "Misses", "Chance now"], rows)
	b += B.note("Chance now is on %s, with your misses counted and its part whole." % Enums.MODE_NAMES[md])
	var out: Array = [_e("How boss Mythics drop", "core", b, "COLLECTION %d/%d" % [p.mythics_found.size(), all])]
	for id: StringName in BossMythics.ROWS:
		out.append(_mythic_entry(c, id))
	return out


static func _mythic_entry(c: Dictionary, id: StringName) -> Dictionary:
	var p: PlayerProgress = c.p
	var row: Dictionary = BossMythics.ROWS[id]
	var boss: String = BossMythics.BOSS_NAMES[row.boss]
	var marked: bool = p.mythic_marks.get(row.boss, &"") == id
	var have := p.mythics_found.has(id)
	var b := B.p("A %s only the %s drops, on Hard and up. Always Mythic." % [row.family, boss]) + B.h(row.power) + B.p(BossMythics.describe(id))
	b += B.p("Found." if have else "Not found yet.")
	b += B.p("Beat the %s with it on and it rises to that mode's best grade: %s." % [boss, BossMythics.home_text()])
	if BossMythics.owed_text(p, id) != "":
		b += B.p(BossMythics.owed_text(p, id))
	b += B.p(("Marked: %d times as likely as each other piece of the %s. Press to take the mark off." if marked
		else "Press to mark it: %d times as likely as each other piece of the %s.") % [Tuning.BOSS_MYTHIC_DROP.mark, boss])
	return _e(row.name, weapon_icon(SliceContent.weapon(row.family)) if row.weapon else ("core" if SliceContent.armor(row.family).slot == ArmorDef.Slot.CORE else "board"),
		b, boss.to_upper(), {"tag": ("MARKED" if marked else "") + (" · " if marked and have else "") + ("found" if have else ""),
			"action": func(): BossMythics.toggle_mark(p, id)})


## Step 676: the seven pieces only the Lantern Deep gives, what each does and where it drops.
static func deep_gear_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var own := {}
	for g: GearItem in p.all_gear():
		own[g.perk] = true
	var o: Dictionary = Tuning.DEEP_GEAR_DROP.odds
	var b := B.p("Seven pieces that drop only in the Lantern Deep: no shop, chest elsewhere, Fault, cache or reroll ever gives one. Each is a family you know with a perk of its own in place of the rolled one. The perk is fixed: the Forge and the Blightwell can change the affixes, never the perk. It is strong in the Deep and modest elsewhere.")
	b += B.table(["Piece", "Perk"], DeepGear.ROWS.keys().map(func(id):
		return [DeepGear.piece_name(id) + (" ◄ yours" if own.has(id) else "") + ", a " + DeepGear.ROWS[id].family, "%s: %s" % [DeepGear.display_name(id), DeepGear.describe(id)]]))
	b += B.h("Where they drop") + B.table(["From", "Chance at depth 1", "At depth 12"], [["The chest at a held lampstead", &"stead"], ["Any other chest down there", &"cache"],
		["Elites", &"elite"], ["Super Elites", &"super"], ["The Lode Warden", &"warden"], ["One of its light bearers, once a fight", &"bearer"], ["The Wickgulper", &"colossus"]].map(func(r):
			return [r[0], B.pct(o[r[1]]) if not r[1] in [&"warden", &"bearer", &"colossus"] else "-", B.pct(DeepGear.chance(r[1], 12)) if r[1] != &"colossus" else "%s at depth 20" % B.pct(DeepGear.chance(r[1], 20))]))
	b += B.p("The odds grow with depth, up to twice as good. Each lampstead you hold without finding a piece adds %s to the next one's chest, and the %dth is certain. Pieces you don't own turn up more often, always %s or better, and the loot filter never dismantles one." % [
		B.pct(Tuning.DEEP_GEAR_DROP.dry), Tuning.DEEP_GEAR_DROP.sure, Enums.RARITY_NAMES[Enums.Rarity.RARE]])
	b += B.note("Light made by this gear is lent. It holds off the Hush for %d s in all, then gutters out until you have stood in a lamp's light for %d s." % [roundi(Tuning.DEEP_GEAR_LIGHT.lent), roundi(Tuning.DEEP_GEAR_LIGHT.lent / Tuning.DEEP_GEAR_LIGHT.repay)])
	b += B.example(["Held lampsteads since your last piece: %d. The next lampstead's chest at depth %d: %s." % [p.deep_dry, maxi(p.deep_best, 1), B.pct(DeepGear.chance(&"stead", maxi(p.deep_best, 1), p.deep_dry + 1))]])
	return _e("Lantern Deep gear", "core", b, "ONLY IN THE DEEP")


## Weapon perks, a page for each weapon type (step 554): 23 families on one page ran to 39 screens.
static func weapon_perk_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var wb := B.p("Weapons have two kinds of perk. MASTERY perks are fixed per family and unlock as your tech with that weapon type rises (%s). You pick which one is active on each weapon; a weapon has one slot, and an Epic or better drop has a %s chance of a second. A ROLLED perk comes with every weapon that drops (shop weapons have none) and shows after its name; from Hard it may be a glass perk instead, and the Forge can reroll it. Press %s on the weapons page to choose your mastery perk." % [" / ".join(Tuning.MASTERY_TECH.map(func(t): return str(t))), B.pct(Tuning.MASTERY_SECOND_CHANCE), T.menu_key("P", "Select")])
	wb += B.p("The pages below list every perk by weapon type. A weapon's own page has the same list for that weapon alone.")
	wb += B.table(["Mastery perk", "Opens at"], range(Tuning.MASTERY_TECH.size()).map(func(i): return ["No. %d" % (i + 1), "%d tech with the weapon's type" % Tuning.MASTERY_TECH[i]]))
	var out: Array = [_e("How weapon perks work", "book", wb, "WEAPON EFFECTS", {"names_buttons": true})]
	for t in Enums.WeaponType.values():
		var b := ""
		var icon := "slash"
		for fam in SliceContent.FAMILIES:
			var w := SliceContent.weapon(fam)
			if w.type != t:
				continue
			icon = weapon_icon(w)
			var tech: float = p.tech.get_tech(t)
			var held: bool = c.w.family == fam
			var rows := []
			var ms := WeaponPerks.mastery(fam)
			for i in ms.size():
				rows.append([WeaponPerks.display_name(ms[i]) + (" ◄ active" if held and p.equipment.weapon.active_mastery(tech).has(ms[i]) else ""),
					"%d tech" % Tuning.MASTERY_TECH[i], WeaponPerks.describe(ms[i])])
			for id in WeaponPerks.pool(fam):
				rows.append([WeaponPerks.display_name(id) + (" ◄ worn" if held and p.equipment.weapon.perk == id else ""), "Rolled", WeaponPerks.describe(id)])
			b += B.h(fam) + B.table(["Perk", "How", "Effect"], rows)
		if b != "":
			out.append(_e("%s perks" % Enums.WEAPON_TYPE_NAMES[t], icon, b, "WEAPON EFFECTS"))
	return out


static func tech_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var tb := B.p("Tech is your skill with each weapon type, from 0 to %d. Every hit you land adds some to the type you swung. It raises your hits and opens better weapons." % int(Tuning.TECH_CAP))
	tb += B.formula("gain per hit = %s × curve × specialty × level band × enemy level × mode × weapon speed" % str(Tuning.TECH_PER_HIT))
	tb += B.p("Weapon speed evens out the pace: a second of swinging earns about the same with any weapon. A Longblade hit is x1, a quicker weapon earns less per hit and a slower one more, from %s to %s. Spells and Bell Shards are not changed." % [B.mult(Tuning.TECH_SPEED_MIN), B.mult(Tuning.TECH_SPEED_MAX)])
	tb += B.table(["Tech", "Curve", "Hit bonus"], [0, 150, 400, 800, 1300, 1900, 2600].map(func(t): return [str(t), B.mult(TechProgress.curve_factor(t)), B.mult(DamageCalc.tech_mult(t))]))
	tb += B.table(["Factor", "Value"], [
		["Weapon your form specialises in", B.mult(Tuning.SPECIALTY_MULT)],
		["Blocked hit", B.mult(Tuning.BLOCKED_TECH_MULT)],
		["Catch-up (type below %s of your best)" % B.pct(Tuning.CATCHUP_FRACTION), B.mult(Tuning.CATCHUP_TECH_MULT)],
		["Enemy level, while under %d tech" % int(Tuning.TECH_LATE_BELOW), ", ".join(Tuning.TECH_LATE_BANDS.map(func(b): return "over Lv %d: %s" % [b[0], B.mult(b[1])]))],
		["Mode", ", ".join(range(Enums.MODE_NAMES.size()).map(func(m): return "%s %s" % [Enums.MODE_NAMES[m], B.mult(Tuning.MODE_TECH_MULT[m])]))],
		["Enemy level vs yours", "%s per level, %s to %s" % [B.pct(Tuning.TECH_ENEMY_LV_STEP), B.mult(Tuning.TECH_ENEMY_LV_MIN), B.mult(Tuning.TECH_ENEMY_LV_MAX)]],
		["Your level band", ", ".join(Tuning.TECH_LEVEL_BANDS.map(func(b): return "to Lv %s: %s" % [b[0] if b[0] < 999 else Tuning.LEVEL_CAP, B.mult(b[1])]))]], true)
	var trows := []
	for t in Enums.WeaponType.values():
		trows.append([Enums.WEAPON_TYPE_NAMES[t], StatHelp.tech_line(p.tech, t).trim_prefix(Enums.WEAPON_TYPE_NAMES[t] + " ")])
	tb += B.h("Your tech") + B.table(["Type", "Your tech and next unlock"], trows)
	return _e("Tech levels", "upgrade", tb, "SKILL")


## The disks, then what the Lantern Deep sells.
static func disk_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var out: Array = []
	var dr := []
	for id in SliceContent.DISK_IDS:
		var d := SliceContent.disk(id)
		dr.append([d.display_name, d.description, "%d gold" % d.price, str(p.inventory.disk_count(id))])
	var db := B.p("Disks are one-use items on quick slots (keys %s, or D-pad down + %s on a pad). Choose them under Equipment, Quick slots. After using one there is a pause of %s before the next disk of any kind (%s after an HP Disk, %s after a Gate Disk)." % [", ".join(["disk1", "disk2", "disk3", "disk4"].map(func(a): return PlayerInput.describe(a, "key"))), PlayerInput.pad_text("B"), B.secs(Tuning.DISK_COOLDOWN_DEFAULT), B.secs(Tuning.disk_cooldown(&"hp_disk_a")), B.secs(Tuning.disk_cooldown(&"gate_disk"))])
	db += B.table(["Disk", "Effect", "Price", "You have"], dr)
	db += B.note("The bag holds at most %d of each disk; more are lost. There are %d quick slots." % [Inventory.DISK_MAX, Tuning.QUICK_SLOTS])
	out.append(_e("Disks", "disk", db, "CONSUMABLES"))
	for id in SliceContent.DISK_IDS:   # step 378: a row each, under the glyph the quick slots show
		var d := SliceContent.disk(id)
		out.append(_e(d.display_name, UiIcon.disk_kind(d), B.p(d.description) + B.p(T.DISK_TEXT.get(id, ""))
			+ B.p("Price: %d gold  ·  you have %d" % [d.price, p.inventory.disk_count(id)]), "DISK"))
	for id in DeepShop.THROWN:   # step 409: what Marrow sells to throw
		var d := SliceContent.disk(id)
		out.append(_e(d.display_name, UiIcon.disk_kind(d), B.p(d.description + ".") + B.p(T.DISK_TEXT.get(id, ""))
			+ B.p("Price: %d deepglass  ·  you have %d of %d" % [Tuning.DEEP_STOCK[id].price, p.inventory.disk_count(id), DeepShop.carry(p, id)]), "LANTERN DEEP"))
	out.append(_e("Glowmoss", "moss", B.p("What the Glimmerwick eats. Each trip down the Lantern Deep costs some: more for a deeper cave, and one more for every cave you hold that it walks through from the nearest great lamp.")
		+ B.p("Found in %s once you have been down: blooms, the Spire's chests, Rare and stronger enemies. Marrow sells it for %d deepglass  ·  you have %d of %d" % [SaltmereFlats.NAME, Tuning.DEEP_MOSS.price, p.deep_moss, DeepShop.moss_cap(p)]), "LANTERN DEEP"))
	return out


static func _armor_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var ar := []
	for fam in SliceContent.ARMOR_FAMILIES:
		var a := SliceContent.armor(fam)
		var res := []
		for e in range(1, 6):
			if a.base.resistances[e] != 0.0:
				res.append("%s %+d" % [ChipDef.ELEMENT_NAMES[e], roundi(a.base.resistances[e])])
		var stats := []
		for st in Enums.Stat.values():
			if a.base.get_stat(st) != 0.0:
				stats.append("%+d %s" % [roundi(a.base.get_stat(st)), GearItem.STAT_SHORT[st]])
		if a.bonus != &"":
			stats.append(a.bonus_text())
		ar.append([fam, a.slot_name(), ", ".join(stats), ", ".join(res) if not res.is_empty() else "-"])
	var arb := B.p("Armor comes in two slots: a Core (body) and a Board (a module). Its stats, at Alpha, multiply with its grade; each grade needs a level to wear.")
	arb += B.table(["Armor", "Slot", "Stats at Alpha", "Resistance"], ar)
	if ArmorPool.open(p) == ArmorPool.ORIGINAL:
		arb += B.note("You find %s for now. The others turn up after your first Spire Leviathan clear." % ", ".join(ArmorPool.ORIGINAL))
	else:
		arb += B.table(["Region", "Armor it drops more often"], RegionDef.all().map(func(d): return [d.name, ", ".join(ArmorPool.favourites(d))]))
	arb += B.table(["Grade", "Stats", "Level to wear"], Enums.Grade.values().map(func(g): return [Enums.GRADE_NAMES[g], B.mult(Tuning.ARMOR_GRADE_MULT[g]), "Lv %d" % Tuning.ARMOR_LEVEL_REQ[g]]))
	return _e("Armor", "core", arb, "CORE AND BOARD")


static func _price_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var sb := B.p("Selling gives gold: %s of the grade's price%s, times the rarity (%s for Common … Mythic) and ×3 for a Prime. Dismantling a weapon gives no gold: it gives Weapon Parts, shards and sometimes disks. Parts take no bag slots and raise Prime weapons at the Forge. A Prime you dismantle also gives back its Prime Hearts and %s of the Parts put into it." % [
		B.pct(Tuning.SELL_RATIO), (" (%s from %s up)" % [B.pct(Tuning.SELL_RATIO_HIGH), Enums.GRADE_NAMES[Tuning.SELL_HIGH_GRADE]]) if Tuning.SELL_RATIO_HIGH != Tuning.SELL_RATIO else "",
		"/".join(Tuning.SELL_RARITY_VALUE.map(func(v): return B.mult(v))), B.pct(Tuning.PRIME_REFUND)])
	var dd := []
	for g in Enums.Grade.values():
		dd.append([Enums.GRADE_NAMES[g], str(Tuning.PRICE_WEAPON[g]), str(roundi(Tuning.PRICE_WEAPON[g] * Tuning.sell_ratio(g))), str(Tuning.PARTS_BY_GRADE[g]), str(Tuning.DISMANTLE_SHARDS[g])])
	sb += B.table(["Grade", "Weapon price", "Sells for", "Weapon Parts (× rarity)", "Shards (× rarity)"], dd)
	sb += B.table(["Rule", "Detail"], [
		["Disks", "Every dismantle has a %s chance of 1–2 random disks (never the Gate Disk)." % B.pct(Tuning.DISMANTLE_DISK_CHANCE)],
		["Rarity", "Weapon Parts and shards times %s for Common … Mythic" % "/".join(Tuning.RARITY_VALUE.map(func(v): return B.mult(v)))],
		["Warning", "Delta or better, Epic or better, or any Prime asks twice first."],
		["Equipped and locked", "Equipped or locked gear cannot be sold or dismantled."],
		["Curio Trader", "sells themed Rare or better gear at %s the usual price" % B.mult(Tuning.CURIO_PREMIUM)]], true)
	return _e("Prices and dismantling", "gold", sb, "MONEY")


## Affixes (step 152 made them shares): what a rolled affix can be and how big, from LootFactory's rules.
static func _affix_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Drops carry bonus affixes; rarity sets how many (see Item rarity and grades). An affix is one of three things:")
	b += B.table(["Affix", "Chance", "Size at Alpha", "What it does"], [
		["Stat share", "60%", "+%s HP or MP, +%s of another stat" % [B.pct(Tuning.AFFIX_PCT_BASE.hp), B.pct(Tuning.AFFIX_PCT_BASE.stat)], "a share of that stat, so it grows with your level and the rest of your build"],
		["Resistance", "30%", "+%d to one element" % roundi(Tuning.AFFIX_STAT_BASE.res), "cuts that element's damage and the time its status lasts"],
		["Crit", "10%", "+" + B.pct(Tuning.AFFIX_STAT_BASE.crit), "crit chance"]])
	b += B.table(["Grade"] + Enums.GRADE_NAMES.map(func(g): return g), [
		["Stat share ×"] + Tuning.AFFIX_PCT_GRADE_MULT.map(func(v): return B.mult(v)),
		["Resistance ×"] + Tuning.ARMOR_GRADE_MULT.map(func(v): return B.mult(v))])
	b += B.p("Each affix rolls %s to %s of its size. On armor, a stat or resistance affix leans to the family's own stats and element %s of the time, so a piece sharpens its archetype. All the shares on your gear and trees are added together, then multiply your flat stats once." % [B.mult(Tuning.AFFIX_ROLL[0]), B.mult(Tuning.AFFIX_ROLL[1]), B.pct(Tuning.AFFIX_FAMILY_LEAN)])
	b += B.note("Gear from before shares came in had flat affixes; they turned into shares of the same worth when the save loaded. The Forge can reroll one affix (see Forge: reroll and masterwork).")
	var sp := p.equipment.stat_pct()
	b += B.example(["Your gear's shares now: " + ", ".join(Enums.Stat.values().filter(func(st): return sp.get_stat(st) != 0.0).map(func(st): return "%s +%s" % [GearItem.STAT_SHORT[st], B.pct(sp.get_stat(st))])) if Enums.Stat.values().any(func(st): return sp.get_stat(st) != 0.0) else "Your gear carries no stat shares yet."])
	return _e("Affixes", "stats", b, "BONUS ROLLS")


## Glass chips and perks (step 169).
static func _glass_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Glass gear is a trade: a big upside, and you take more damage from everything while you wear it. Glass chips and glass perks drop from Hard up; on any mode stirring a piece at the Blightwell can twist its perk into glass. Every downside adds up.")
	var prow := []
	for id in Tuning.GLASS_PERKS:
		prow.append([GlassPerks.display_name(id), String(Tuning.GLASS_PERKS[id].slot).capitalize(), GlassPerks.describe(id).trim_prefix("GLASS: ")])
	b += B.h("Glass perks") + B.table(["Perk", "On", "Effect"], prow)
	var crow := []
	for k in Tuning.GLASS_CHIP_VALUES:
		var f: int = ChipDef.FAMILY_KEYS.find(k)
		var vals := []
		for g in Tuning.CHIP_GRADES:
			var ch := ChipDef.make(f, g)
			ch.glass = true
			vals.append(ch._describe_base().replace("; GLASS: you take", ", take"))
		crow.append([ChipDef.FAMILY_NAMES[f]] + vals)
	b += B.h("Glass chips") + B.table(["Family", "Alpha", "Beta", "Gamma", "Delta"], crow)
	b += B.table(["Mode"] + Enums.MODE_NAMES.map(func(n): return n), [
		["Chip drops that are glass"] + Tuning.GLASS_CHIP_CHANCE.map(func(v): return B.pct(v)),
		["Gear drops with a glass perk"] + Tuning.GLASS_PERK_CHANCE.map(func(v): return B.pct(v))])
	b += B.example(["Your glass gear makes you take %s damage." % B.mult(1.0 + p.equipment.glass_taken())])
	return _e("Glass gear", "chip", b, "TRADE-OFFS")


## Utility spells granted by armor (step 155).
static func _spell_gear_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Some armor grants a utility spell while you wear it. You put it in one of your two spell slots under Equipment, Spells; take the armor off and that slot falls back to a spell of your form. Shop armor never grants one.")
	var rows := []
	for id in SliceContent.UTILITY_SPELLS:
		var fams := SpellGrants.POOLS.keys().filter(func(f): return SpellGrants.POOLS[f].has(id))
		rows.append([SliceContent.spell(id).display_name, SpellGrants.describe(id).trim_prefix(SliceContent.spell(id).display_name + " - "), ", ".join(fams)])
	b += B.table(["Spell", "Effect", "Found on"], rows)
	var mine := p.equipment.granted_spells()
	b += B.example(["Your gear grants: %s." % (", ".join(mine.map(func(id): return SliceContent.spell(id).display_name)) if not mine.is_empty() else "nothing yet")])
	return _e("Spells from gear", "spell", b, "GRANTED")


## Step 206 (grind pass): the boss uniques collection: what each boss can drop, what you've found, today's chance.
static func _uniques_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var md: Enums.Mode = c.get("mode", Enums.Mode.NORMAL)
	var b := B.p("Every boss guards a few unique relics (slot 2). A kill drops one you don't have yet with a small chance (%s by mode, half for mini-bosses); each miss on that boss raises the next chance by %s until one drops. Once you have all of a boss's uniques it stops rolling." % [
		" / ".join(Tuning.BOSS_UNIQUE_CHANCE.map(func(v): return B.pct(v))), B.pct(Tuning.BOSS_UNIQUE_PITY)])
	var rows := []
	var found := 0
	var total := 0
	for boss in BossUniques.bosses():
		var is_mini := BossUniques.MINI.has(boss)
		var ch := BossUniques.chance(p, boss, md, is_mini)
		for r in BossUniques.of_boss(boss):
			total += 1
			var have := p.relics_found.has(r.id)
			if have:
				found += 1
			rows.append([r.boss_name, (r.display_name + " (found)") if have else "??? (not found)", r.description,
				"found" if have else B.pct(ch)])
	b += B.table(["Boss", "Unique", "Effect", "Chance now"], rows)
	b += B.note("Chance now is on %s, with your misses counted." % Enums.MODE_NAMES[md])
	b += B.example(["You have found %d of %d boss uniques." % [found, total]])
	return _e("Boss uniques", "relic", b, "COLLECTION %d/%d" % [found, total])


## The Forge's reroll, masterwork and stock (steps 165, 205).
static func _forge_entry(_c: Dictionary) -> Dictionary:
	var b := B.p("At the Forge you can change ONE rolled perk or ONE affix on a piece of gear; everything else on it stays as it is. Pay first, see the new roll next to the old one, then keep either. The price is spent either way. Pay Sapstones (%s) and gold. Every reroll of the same item costs %s more of the base, up to %s." % [
		"%d for Alpha, %d for Beta, %d for Gamma and up" % Tuning.SAPSTONE_COST, B.pct(Tuning.REROLL_STEP), B.mult(Tuning.REROLL_MAX_MULT)])
	b += B.table(["Grade"] + Enums.GRADE_NAMES.map(func(g): return g), [
		["Reroll gold (first)"] + Tuning.REROLL_GOLD.map(func(v): return str(v))])
	# Step 205: masterwork and the Forge's stock.
	b += B.h("Masterwork") + B.p("Any piece, worn or in the bag, goes up one Mk at a time to Mk %d. Each Mk adds %s to the piece's own ATK or armor stats (Mk %d: %s). It costs gold alone, ×%s more each Mk. Nothing can fail; the Mks leave with the piece if you sell or dismantle it, and never change its price. A Prime Imprint can carry them to another weapon." % [
		Tuning.MASTERWORK_MAX, B.pct(Tuning.MASTERWORK_PER_LEVEL), Tuning.MASTERWORK_MAX, B.pct(Tuning.MASTERWORK_PER_LEVEL * Tuning.MASTERWORK_MAX),
		str(Tuning.MASTERWORK_GOLD_GROWTH)])
	var mrow := ["Weapon, Mk 0 → %d" % Tuning.MASTERWORK_MAX]
	for g in Enums.Grade.values():
		var probe := GearItem.of_weapon(SliceContent.weapon("Longblade", g))
		mrow.append(str(Masterwork.cost_to_max(probe)))
	b += B.table(["Gold"] + Enums.GRADE_NAMES.map(func(g): return g), [mrow])
	b += B.p("Forge stock: Sapstones, %d gold each." % Tuning.FORGE_SAPSTONE_PRICE)
	b += B.note("The Forge also upgrades Prime weapons and switches their effects (see Prime gear), and opens targeted chests.")
	b += B.h("Aetherforge") + B.p("Once an Aether Fault can be opened, the Forge turns %d Faultglass into +%s on a Mythic's own ATK or armor stats, not its affixes or chips. It never fails, works once per piece, and an ascended piece is closed to it. A Fault of tier %d or higher closed inside the clock pays one Faultglass; a shatter gives them back." % [
		Tuning.AETHERFORGE_COST, B.pct(Tuning.AETHERFORGE_BONUS), Tuning.AETHERFORGE_TIER])
	b += B.h("Pure Cut") + B.p("A Pure Cut sets a Mythic's stat roll and every affix to the top of their range, once per piece. It stays pure: a reroll or reforge changes which affix, always at top size, and it never twists. The first Fault of tier %d or higher closed inside the clock pays one for certain, later ones %s of the time. A shatter does not give it back." % [
		Tuning.PURE_CUT_TIER, B.pct(Tuning.PURE_CUT_CHANCE)])
	return _e("Forge: reroll and masterwork", "upgrade", b, "CRAFTING")


## The Blightwell's corruption (steps 169, 398).
static func _corruption_entry(_c: Dictionary) -> Dictionary:
	var b := B.p("The Blightwell stands on the Services street in camp, across from the Forge. It offers two gambles. Stirring an item is the light one, once per item, for gold and Sapstones, as many as a reroll takes. It never destroys, shatters or locks the item. A reroll or a twist uses up the piece's one stir; if nothing happens, it may try again. A stirred piece can still take a Blightseed.")
	b += B.table(["Outcome", "Chance", "What happens"], [
		["Reroll", B.pct(Tuning.CORRUPT_ODDS.reroll), "one random perk or affix changes"],
		["Twist", B.pct(Tuning.CORRUPT_ODDS.twist), "the perk becomes a glass perk: a big upside, and you take more damage"],
		["Nothing", B.pct(Tuning.CORRUPT_ODDS.none), "the price is spent and nothing changes"]])
	b += B.table(["Grade"] + Enums.GRADE_NAMES.map(func(g): return g), [
		["Gold"] + Tuning.CORRUPT_GOLD.map(func(v): return str(v))])
	b += B.note("The glass perks a twist can give are in Glass gear. Sapstones come from the gate siege or the Forge's stock.")
	b += B.note("The second gamble, with a Blightseed, can ascend an item or shatter it: see Blightwell: ascending.")
	return _e("Blightwell: stirring", "corrupt", b, "CRAFTING")


## Full corruption, the implicits and where Blightseeds come from (step 406).
static func _ascend_entry(_c: Dictionary) -> Dictionary:
	var b := B.p("A Blightseed corrupts one unequipped piece, %s or better. Each try costs a seed. Only ascending or shattering ends it; after anything else you can plant another. Ascending gives a power, a new name, and closes the piece to the Forge; its chips still come and go. A shatter gives back what a dismantle would: the chips, the Prime Hearts, a quarter of the Weapon Parts put into it and the Faultglass, not the gold or a Pure Cut." % Enums.RARITY_NAMES[Tuning.ASCEND_MIN_RARITY])
	var rows: Array = []
	for k in [["ascend", "a power and a name; closed to the Forge"], ["reforge", "every affix is rerolled"], ["twist", "one affix rises, one falls"],
			["none", "nothing changes"], ["shatter", "the item is destroyed"]]:
		rows.append([String(k[0]).capitalize(), B.pct(Tuning.ASCEND_ODDS[k[0]]), B.pct(Tuning.ASCEND_ODDS_PRIME[k[0]]), k[1]])
	b += B.table(["Outcome", "Chance", "Prime +10", "What happens"], rows)
	b += B.table(["Power", "On", "What it does"], Tuning.IMPLICITS.keys().map(func(id):
		var d: Dictionary = Tuning.IMPLICITS[id]
		return [d.name, "Prime +10" if d.get("prime", false) else String(d.slot), Implicits.describe(id)]))
	b += B.p("A Mythic drop carries one of these as its unique, at %s strength. Ascending adds a different one." % B.pct(Tuning.UNIQUE_STRENGTH))
	b += B.table(["Seed", "Dropped by"], BlightSeeds.TYPES.map(func(t):
		return [BlightSeeds.name_of(t), ", ".join(BlightSeeds.sources(t).map(func(x): return String(x).capitalize()))]))
	b += B.note("Seeds drop from bosses of level %d or more, from Hard up. The Blightwell trades %d seeds for one of your choice, except the Prism, which fits anything." % [Tuning.SEED_MIN_LEVEL, Tuning.SEED_TRADE])
	return _e("Blightwell: ascending", "corrupt", b, "CRAFTING")


## Targeted goal chests and the Curio Trader (step 165).
static func _chest_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Three ways to hunt for a build on purpose. All roll gear inside a THEME: a status (every piece carries a perk that applies it), a weapon type or family, or an armor family. Themed gear is always %s or better and always has a perk." % Enums.RARITY_NAMES[Tuning.TARGET_CHEST_MIN_RARITY])
	b += B.table(["", "Detail"], [
		["Targeted chests", "Some Ledger goals reward one. Open it at the Forge and choose the theme; the gear lands in your bag."],
		["Curio Trader", "A stall on camp's Services street. Every time you come back to camp it shows a new theme: %d pieces at %s the usual price, each with a %s chance to be Epic." % [Tuning.CURIO_STOCK, B.mult(Tuning.CURIO_PREMIUM), B.pct(Tuning.CURIO_EPIC_CHANCE)]],
		["Themed Fault cache", "Every %dth Aether Fault of tier %d or higher closed inside the clock pays one. Open it at the Forge: a Mythic in your theme, always %s. See Aether Faults." % [Tuning.FAULT_CACHE_EVERY, Tuning.AETHERFORGE_TIER, Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE]]],
		["Chest grade", "The best you can use (tech for weapons, level for armor), up to the top grade of your hardest open mode, now %s." % Enums.GRADE_NAMES[BuildTargets.chest_top(p)]],
		["Trader grade", "Alpha at first, Beta once Hard is open, Gamma once Very Hard is."],
		["Themes", "Statuses: %s. A weapon type or an armor family; a chest may also pick one weapon family." % ", ".join(BuildTargets.statuses().map(func(t): return Enums.STATUS_NAMES[t.status]))]], true)
	b += B.example(["You have %d targeted chest%s to open." % [BuildTargets.chests(p), "" if BuildTargets.chests(p) == 1 else "s"]])
	return _e("Chests and the Curio Trader", "gold", b, "TARGETING")


# --- Trees, traits and ascendancy (step 176) ---------------------------------------------------------

const _FORMS := SliceContent.FORM_IDS


static func build_entries(c: Dictionary) -> Array:
	return ([_guide_entry(c), _forms_entry(c), _traits_entry(c)] + Compendium.grouped("Passive trees", passive_entries(c))
		+ Compendium.grouped("Element trees", tree_entries(c)) + Compendium.grouped("Ascendancy", ascendancy_entries(c)))


## Step 184: the whole build on one page: every layer, where it is changed, what it costs, how to undo it.
static func _guide_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var w: WeaponDef = c.w
	var b := B.p("A build is the sum of many small choices, and most of them can be changed later. Start from the weapon family you enjoy: its type is the tech you grow, its status is the start of a reaction, and its perks and relics shape how it plays. Then pick pieces that reward the same moment (a crit, a kill, a parry, a status on the enemy) so they feed each other.")
	b += B.table(["Layer", "Where", "Costs", "Can you change it?"], [
		["Form", "Evolution Shrine (camp, or a rested shrine)", "meet its requirements", "No: evolving is for good. Earlier forms' trees and traits stay."],
		["Minor trait", "Evolution Shrine", "free, once per form", "No"],
		["Weapon and favourites", "Equipment, weapons page (%s marks a favourite, %s swaps)" % [T.menu_key("F", "L3"), T.key("weapon_swap")], "drops, shops", "Any time outside a swing"],
		["Mastery perk", "Weapons page (%s)" % T.menu_key("P", "Select"), "tech with the type", "Any time"],
		["Rolled perk, affix", "Comes with the drop", "-", "Forge reroll, or stirring at the Blightwell"],
		["Chips", "Equipment, Socket chips", "drops, Chip Shop, fusion", "Free to take out"],
		["Relics", "Equipment, two slots", "goals, drops", "Any time; slot 2 after the first Leviathan clear"],
		["Spells", "Equipment, Spells", "form spells, learned spells, armor grants", "Any time"],
		["Prime effects", "Forge", "first pick free", "Switch for %d / %d / %d gold" % Tuning.PRIME_SWITCH_FEE],
		["Passive tree", "Shardkeeper", "shards", "Refund %s, or a respec stone for all" % B.pct(Tuning.TREE_REFUND)],
		["Element trees", "Shardkeeper", "shards and Aether Cores", "Refund (all cores back), or a respec stone"],
		["Ascendancy", "Shardkeeper, Passive trees", "points from Ordeals and feats", "A respec stone"]])
	b += B.h("Habits that pay") + B.p("Hit with one weapon type to raise its tech; types far behind your best catch up %s faster. Bank shards at the Shardkeeper before a risky run: a knock-out costs %s of what you carry. Claim the Ledger's goals: they pay relics, respec stones and targeted chests, not just shards. Lock gear you mean to keep so it can't be sold or dismantled by mistake. Raise the mode when fights get easy: the grade of drops and Glass gear climb with it, and Distorted dungeons open from Hard." % [B.mult(Tuning.CATCHUP_TECH_MULT), B.pct(Tuning.KO_SHARD_LOSS)])
	var item: GearItem = c.item
	var el: Array = item.hit_element()
	b += B.example(["%s Lv %d on %s, holding a %s (%s, applies %s)." % [(c.form as CreatureFormDef).display_name, c.level, Enums.MODE_NAMES[c.mode], w.family, Enums.WEAPON_TYPE_NAMES[w.type], Enums.STATUS_NAMES[w.status] if w.status != Enums.Status.NONE else "no status"],
		"Element on hits: %s. Relics: %s / %s." % ["none" if el[0] == Enums.Element.NEUTRAL else ChipDef.ELEMENT_NAMES[el[0]], p.equipment.relic.display_name if p.equipment.relic else "none", p.equipment.relic2.display_name if p.equipment.relic2 else "none"],
		"Passive nodes: %d. Ascendancy points: %d of %d. Shards banked: %d." % [PassiveTrees.lineage(p.form_id).reduce(func(a, f): return a + PassiveTree.held(p, f).size(), 0), Ascendancy.earned(p), Ascendancy.MAX_POINTS, p.shards_banked]])
	return _e("How to build your character", "book", b, "GUIDE", {"names_buttons": true})


## Step 184: the forms, their numbers, and how to reach each.
static func _forms_entry(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("You are a creature, not a class. Each form has its own stats, growth per level, specialty weapons (tech grows faster with them), resistances and spells. Evolving is permanent; the evolution page at the Evolution Shrine shows each requirement and whether you meet it.")
	var rows: Array = []
	for id in SliceContent.FORM_IDS:
		var f := SliceContent.form(id)
		var st := f.stats_at(1)
		var res: Array = []
		for e in range(1, 6):
			if f.base_stats.resistances[e] != 0.0:
				res.append("%s %+d" % [ChipDef.ELEMENT_NAMES[e], roundi(f.base_stats.resistances[e])])
		rows.append([f.display_name + (" ◄ you" if id == p.form_id else ""), f.arms_name,
			"HP %s, STR %s, DEF %s, SPD %s" % [B.num(st.hp), B.num(st.strength), B.num(st.defense), B.num(st.speed)],
			"+%s HP, +%s STR a level" % [B.num(f.growth.hp), B.num(f.growth.strength)], ", ".join(res),
			", ".join(f.spells.map(func(sp): return SliceContent.spell(sp).display_name))])
	b += B.table(["Form", "Specialty", "At Lv 1", "Growth", "Resistance", "Spells"], rows)
	for id in SliceContent.FORM_IDS:
		b += B.p("%s: %s %s: %s." % [SliceContent.form(id).display_name, SliceContent.form(id).blurb, SliceContent.form(id).arms_name, SliceContent.form(id).arms_text()])
	b += B.h("Evolutions")
	var s: StatBlock = c.stats
	for evo in SliceContent.evolutions():
		var req: Array = []
		for r in evo.requirements:
			req.append([r.describe(), "met" if EvolutionService.is_met(r, p, s) else ""])
		b += B.h("%s → %s" % [SliceContent.form(evo.from_form).display_name, SliceContent.form(evo.to_form).display_name]) + B.table(["Requirement", "You"], req)
	return _e("Forms and evolution", "evolve", b, "FORMS")


## Notables and keystones of a tree, by name (small nodes are plain stat shares).
static func _big_nodes(t: PassiveTree) -> Array:
	var rows: Array = []
	for n in t.nodes.values():
		if n.kind == PassiveTree.NOTABLE or n.kind == PassiveTree.KEY:
			rows.append([n.name, "Keystone" if n.kind == PassiveTree.KEY else "Notable", PassiveTree.effect_text(n)])
	return rows


## The rules, then a page for each form's tree (step 554).
static func passive_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var b := B.p("Each form has a passive tree, bought at the Shardkeeper with shards. You buy a node next to one you own; every node you own in a tree adds %s of its base price to the next one. Small nodes add a share of a stat; notables add an effect; a keystone changes how you play, needs any one Ordeal won and %d shards spent in its tree first, and you may own one per tree. Earlier forms' trees stay active after you evolve." % [B.pct(Tuning.TREE_CLIMB), Tuning.TREE_RING_SPEND])
	b += B.table(["Node", "Base price"], [
		["Small", "%d shards" % int(Tuning.TREE_COST[&"small"])], ["Notable", "%d shards" % int(Tuning.TREE_COST[&"notable"])], ["Keystone", "%d shards" % int(Tuning.TREE_COST[&"key"])]])
	b += B.p("Giving a node up returns %s of what you paid, as long as no other node depends on it. A respec stone (from goals) gives back a whole tree in full." % B.pct(Tuning.TREE_REFUND))
	b += B.p("The pages below list each form's notables and keystones.")
	var mine: Array = PassiveTrees.lineage(p.form_id).map(func(f): return "%s %d node%s" % [SliceContent.form(f).display_name, PassiveTree.held(p, f).size(), "" if PassiveTree.held(p, f).size() == 1 else "s"])
	b += B.example(["Your trees: %s. Respec stones: %d." % [", ".join(mine), PassiveTree.respec_stones(p)]])
	var out: Array = [_e("How passive trees work", "book", b, "SHARDS")]
	for f in _FORMS:
		var t := PassiveTrees.for_form(f)
		out.append(_e("%s's tree" % SliceContent.form(f).display_name, "stats", B.h(t.display_name) + B.table(["Node", "Kind", "Effect"], _big_nodes(t)), "PASSIVE TREE",
			{"tag": "YOU" if f == p.form_id else ""}))
	return out


static func tree_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var core_kinds: Array = [["small", "small nodes"], ["notable", "notables"], ["key", "keystones"]].filter(func(k): return int(Tuning.ETREE_CORES[StringName(k[0])]) > 0).map(func(k): return k[1])
	var b := B.p("Five element trees, one per element, at the Shardkeeper. Their nodes cost shards, and %s also cost Aether Cores of that element. The keystones are big, loud bursts. The first tree you buy into is your PRIMARY and goes all the way; a second tree is SECONDARY and stops at tier %d; a third stays shut. Prices climb like the passive trees, and a keystone needs %d shards spent in its tree." % [
		" and ".join(core_kinds) if core_kinds.size() < 3 else "all of them", Tuning.ETREE_SECONDARY_TIER, Tuning.ETREE_RING_SPEND])
	b += B.table(["Node", "Shards", "Aether Cores"], [
		["Small", str(int(Tuning.ETREE_COST[&"small"])), str(Tuning.ETREE_CORES[&"small"])],
		["Notable", str(int(Tuning.ETREE_COST[&"notable"])), str(Tuning.ETREE_CORES[&"notable"])],
		["Keystone", str(int(Tuning.ETREE_COST[&"key"])), str(Tuning.ETREE_CORES[&"key"])]])
	var dun: Array = Distortion.DUNGEONS.keys().map(func(d): return ElementTrees.NAMES[Distortion.DUNGEONS[d].element])
	b += B.p("Aether Cores drop only from the boss of a Distorted dungeon (see Distorted dungeons), each of that dungeon's element: %s. A refund gives back all the cores and %s of the shards; a respec stone gives back everything." % [", ".join(dun), B.pct(Tuning.TREE_REFUND)])
	var none: Array = ElementTrees.ORDER.filter(func(el): return not Distortion.DUNGEONS.values().any(func(d): return d.element == el)).map(func(el): return ElementTrees.NAMES[el])
	if not none.is_empty() and not core_kinds.is_empty():
		b += B.p("No dungeon gives a core of %s, so those trees stop at the nodes that ask for none. Think of that before you choose your first tree." % " or ".join(none))
	var prim := ElementTree.primary(p)
	b += B.example(["Your Aether Cores: " + ", ".join(ElementTrees.ORDER.map(func(el): return "%s %d" % [ElementTrees.NAMES[el], ElementTree.cores(p, el)])) + ".",
		"Primary tree: %s." % ("none yet" if prim == &"" else PassiveTrees.for_form(prim).display_name)])
	var out: Array = [_e("How element trees work", "book", b, "CORES")]
	for el in ElementTrees.ORDER:
		var t := ElementTrees.tree(el)
		out.append(_e(t.display_name, "spell", B.table(["Node", "Kind", "Effect"], _big_nodes(t)), "ELEMENT TREE"))
	return out


static func _traits_entry(_c: Dictionary) -> Dictionary:
	var b := B.p("Every form has a signature trait that is always on. Each evolved form also has minor traits: you pick one at the Evolution Shrine, once and for good. Earlier forms' traits stay active after you evolve.")
	var rows: Array = []
	for f in _FORMS:
		var sig := FormTraits.signature(f)
		rows.append([SliceContent.form(f).display_name, sig.name, sig.text])
		for m in FormTraits.minors(f):
			rows.append(["  minor", m.name, m.text])
	b += B.table(["Form", "Trait", "Effect"], rows)
	return _e("Form traits", "evolve", b, "FORMS")


## Step 571: what an Ordeal is, where each stands and what it pays.
static func _ordeals_entry(p: PlayerProgress) -> Dictionary:
	var b := B.p("An Ordeal is a challenge at a landmark in a region's open field, two or three minutes long. Step up to its door and it tells you what it tests before you go in. Falling, running out of time or walking out costs nothing: you are back at the door at once, with the health, disks and shards you came with, and you may try as often as you like.")
	b += B.p("Win any one Ordeal and the keystones of every form's passive tree can be bought. Each Ordeal also pays %d ascendancy point%s, and its harder version, on Hard mode and up, %d more." % [Tuning.ORDEAL_POINTS, "" if Tuning.ORDEAL_POINTS == 1 else "s", Tuning.ORDEAL_HARD_POINTS])
	for o in Ordeals.LIST:
		b += B.h(o.name) + B.table(["Ordeal", "What to know"], [["Where", o.region + ": " + o.where], ["Tests", o.tests], ["How", o.how], ["On Hard", o.hard_how],
			["You", "won, Hard too" if Ordeals.won(p, o.id, true) else ("won" if Ordeals.won(p, o.id) else "not won yet")]])
	return _e("Ordeals", "flag", b, "WON, NOT BOUGHT", {"tag": "WON" if Ordeals.any_won(p) else ""})


static func ascendancy_entries(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var b := B.p("Ascendancy is an elite sub-tree for each evolved form, on the Shardkeeper's Passive trees page. Its points come from Ordeals and feats, never from shards, and at most %d count. Each node is a notable; the capstone joins the three arms. A respec stone gives an ascendancy's points back." % Ascendancy.MAX_POINTS)
	var feats: Array = []
	for ft in Ascendancy.FEATS:
		feats.append([ft.title, ft.desc, "done" if Ascendancy.feat_done(p, ft) else ""])
	b += B.h("Feats") + B.table(["Feat", "How", ""], feats)
	if p.old_feat_points > 0:
		b += B.p("You keep %d point%s from bosses you beat before the Ordeals came." % [p.old_feat_points, "" if p.old_feat_points == 1 else "s"])
	b += B.example(["You have earned %d of %d ascendancy points." % [Ascendancy.earned(p), Ascendancy.MAX_POINTS]])
	var out: Array = [_ordeals_entry(p), _e("Ascendancy and feats", "book", b, "FEATS")]
	for f in _FORMS:
		var t := Ascendancy.tree_for(f)
		if t == null:   # Cindrel has none
			continue
		var rows := _big_nodes(t)
		if not rows.is_empty():
			rows[-1][1] = "Capstone"
		out.append(_e("%s: %s" % [SliceContent.form(f).display_name, t.display_name], "upgrade", B.table(["Node", "Kind", "Effect"], rows), "ASCENDANCY",
			{"tag": "YOU" if f == p.form_id else ""}))
	return out


# --- Enemies ----------------------------------------------------------------------------------------

static func all_kinds() -> Array:
	var kinds: Array = SliceContent.ENEMIES.keys()
	kinds.append_array(SliceContent.BOSSES.keys())
	return kinds


static func kind_count() -> int:
	return all_kinds().size()


static func met_count(p: PlayerProgress) -> int:
	var n := 0
	for k in all_kinds():
		if Records.met(p, k):
			n += 1
	return n


static func enemy_entries(c: Dictionary) -> Array:
	var out: Array = []
	var p: PlayerProgress = c.p
	var unmet := 0
	for kind in all_kinds():
		if not Records.met(p, kind):
			unmet += 1
			continue
		var e := _enemy_entry(c, kind)
		e["group"] = "Bosses" if SliceContent.BOSSES.has(kind) else "Enemies"
		out.append(e)
	if not out.is_empty():
		out.push_front(enemy_overview(c))
	if unmet > 0:
		out.append(_e("? ? ?", "lock", B.p("%d kind%s you have not met yet. Find them in the fields and dungeons; each is added here the first time you see it, with its numbers and how to answer it." % [unmet, "" if unmet == 1 else "s"]),
			"UNKNOWN", {"tag": "× %d" % unmet, "disabled": true, "group": "Not met yet"}))
	return out


## Step 353 (C1): every kind you have met side by side, at your level on your mode (normal rank).
static func enemy_overview(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var cur: Enums.Mode = c.mode
	var level := Difficulty.enemy_level(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, p.level, cur)
	var rows := []
	var tough := ""
	var most := 0
	for kind in all_kinds():
		if not Records.met(p, kind):
			continue
		var d: Dictionary = SliceContent.enemy_data(kind)
		var boss: bool = d.get("boss", "") != ""
		var e := Compendium.enemy_numbers(kind, level, cur)
		var hits := ceili(e.hp / maxf(Compendium.your_hit(c, e), 1.0))
		if hits > most:
			most = hits
			tough = kind
		rows.append([kind, ("Boss" if d.get("boss", "") == "boss" else "Mini-boss") if boss else Encounter.role(kind).capitalize(),
			ChipDef.ELEMENT_NAMES[d.element], B.num(e.hp), B.num(Compendium.blow_on_you(c, e)), "%d" % hits, str(Bestiary.defeated(p, kind))])
	var body := B.p("Every kind you have met, side by side: a normal one at your level on %s (Lv %d). Each has its own page below with its tell and the answer." % [Enums.MODE_NAMES[cur], level])
	body += B.table(["Kind", "Role", "Element", "HP", "Blow", "Hits", "Kills"], rows)
	body += B.note("Blow: what its basic blow does to you after your Defense. Hits: how many of yours it takes. Kills: how many you have defeated. Rare, Elite and Super Elite ranks are on each kind's page.")
	if tough != "":
		body += B.example(["The toughest you have met is the %s: %d of your hits." % [tough, most]])
	return _e("At a glance", "book", body, "OVERVIEW")


## Step 457 (GDD 21 G2): how many you have defeated, and the lore that opened.
static func _bestiary(p: PlayerProgress, kind: String) -> String:
	var n := Bestiary.defeated(p, kind)
	var count := "Defeated: [b]%d[/b]" % n
	var supers := Bestiary.supers(p, kind)
	if supers > 0:
		count += "  ·  Super Elites: [b]%d[/b]" % supers
	if not Bestiary.has_lore(kind):
		return B.p(count)
	var out := B.h("Lore") + count + "\n"
	var steps := Bestiary.steps(kind)
	for i in steps.size():
		if n >= steps[i]:
			out += "• %s\n" % BestiaryText.LORE[kind][i]
		else:
			out += B.dim("• Locked: defeat %d more." % (steps[i] - n)) + "\n"
	return out + "\n"


static func _enemy_entry(c: Dictionary, kind: String) -> Dictionary:
	var p: PlayerProgress = c.p
	var cur: Enums.Mode = c.mode
	var info: Dictionary = T.ENEMY_TEXT.get(kind, {})
	var d: Dictionary = SliceContent.enemy_data(kind)
	var boss: bool = d.get("boss", "") != ""
	var beaten := Records.beaten(p, kind)
	var level := Difficulty.enemy_level(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, p.level, cur)
	var rows := []
	var variants := [Enums.Variant.NORMAL] if boss else Enums.Variant.values()
	for v in variants:
		var e := Compendium.enemy_numbers(kind, level, cur, v)
		var hit := Compendium.your_hit(c, e)
		rows.append([Enums.VARIANT_NAMES[v], B.num(e.hp), B.num(e.def), "%s (%s on you)" % [B.num(e.blow), B.num(Compendium.blow_on_you(c, e))], "%d hits" % ceili(e.hp / maxf(hit, 1.0))])
	var body := B.p(String(info.get("what", ""))) + _bestiary(p, kind) + _model_line(p, kind)
	var elem: Enums.Element = d.element
	body += B.table(["Stat", "Value"], [
		["Kind", ("Boss" if d.get("boss", "") == "boss" else ("Mini-boss" if boss else Encounter.role(kind).capitalize()))],
		["Hits with", ChipDef.ELEMENT_NAMES[elem] + (" (your %s RES %+d cuts it)" % [ChipDef.ELEMENT_NAMES[elem], roundi((c.stats as StatBlock).resistances[elem])] if elem != Enums.Element.NEUTRAL else "")],
		["Its resistances", "none of its own. Affinity variants take ×%s of their own element and ×%s of their weakness." % ["%.2f" % DamageCalc.elem_mult(Affinity.RES_OWN), "%.2f" % DamageCalc.elem_mult(Affinity.RES_WEAK)]],
		["Speed", "%.1f m/s" % float(d.speed)],
		["Rewards", "%s × the rank's reward" % B.mult(float(d.get("reward", 1.0)))]], true)
	body += B.h("At your level on %s (Lv %d)" % [Enums.MODE_NAMES[cur], level])
	body += B.table(["Rank", "HP", "DEF", "Basic blow", "Your hits to kill"], rows)
	if boss and not beaten:
		body += B.h("Its tells")
		body += B.p("Every move is warned in red before it lands. Learn them by playing; its phases are written here once you have beaten it.")
		body += B.note("Hidden until you win: its phases, specials and how to answer them.")
	else:
		body += B.h("Its special")
		body += B.p(String(info.get("special", "")))
		body += B.h("The tell, and the answer")
		body += B.p("Tell: %s" % String(info.get("tell", "")))
		body += B.p("Answer: %s" % String(info.get("answer", "")))
		if T.WAITING_TEXT.has(kind):   # step 580
			body += B.h("While it waits for its turn") + B.p(String(T.WAITING_TEXT[kind]))
			body += B.note("Spoil it and the enemy is caught out: it sprawls, Exposed, for %s." % B.secs(Tuning.JOB_OPEN))
		if boss and T.BOSS_TEXT.has(kind):
			body += B.h("Phases") + B.p(String(T.BOSS_TEXT[kind].phases))
			var calls := boss_calls(kind, cur) if boss else ""
			if calls != "":
				body += B.h("What it brings on %s" % Enums.MODE_NAMES[cur]) + B.p(calls)
	if p.studied.has(kind):   # step 227 (R3-09): a lab terminal taught you this kind
		body += B.h("Studied: its weakness") + B.p(LabStudy.line(kind))
		body += B.note("You studied it at a lab terminal: you deal +%d%% damage to it for good." % roundi(LabStudy.BONUS * 100.0))
	var hit1 := Compendium.your_hit(c, Compendium.enemy_numbers(kind, level, cur))
	body += B.example(["Your hit: %s. A normal one has %s HP: %d hits." % [B.num(hit1), B.num(rows[0][1].to_float()), ceili(rows[0][1].to_float() / maxf(hit1, 1.0))]])
	var extra := {"tag": "Lv %d" % level}
	if BestiaryView.can_view(p, kind):
		extra["stage"] = kind
	if c.get("menu") != null and BestiaryView.can_view(p, kind):
		extra["action"] = func(): open_model(c, kind)
	return _e(kind, "enemy", body, "BOSS" if boss else Encounter.role(kind).to_upper(), extra)


## The helpers a boss fight brings on `mode`, with their number there (step 713); "" when it fights alone.
static func boss_calls(kind: String, mode: int) -> String:
	match kind:
		"Sluiceguard":
			var n := clampi(1 + mode, 1, DrownedSpire.SLUICE_SPOTS.size())
			var elites: int = DrownedSpire.SLUICE_ELITE_COUNT[mode]
			return "%s with a Warden or a Mender and a Rare%s. Kill the Warden or Mender first." % ["One Sluiceguard," if n == 1 else "%d Sluiceguards, each" % n,
				("; an Elite comes as well" if elites == 1 else "; %d Elites come as well" % elites) if elites > 0 else ""]
		"Thornwarden":
			return "It roars as the fight begins, and %d Elites burrow up round it. The room is clear only once they have fallen too." % Tuning.THORNWARDEN_ELITES[mode]
		"Patient Nine":
			return "%d Elites at %s of its health and %d Super Elite%s at %s. Nothing hurts it until they fall." % [Tuning.PN_GATE1[mode], B.pct(Tuning.PN_GATE_AT[0]),
				Tuning.PN_GATE2[mode], "" if Tuning.PN_GATE2[mode] == 1 else "s", B.pct(Tuning.PN_GATE_AT[1])]
		"Custodian":
			return "At half health it calls %d Elites, and nothing hurts it until they fall. It vents the moment the last one does: be beside it." % Tuning.CUSTODIAN_GATE[mode]
		"Specimen Zero":
			return "At %s of its health a blue shell shuts round it and %d Elites come. It heals until they fall, so be quick. At %s the shell returns with %d Elites: it hangs dazed while the hall's lasers fire, and once the last one falls it lies open for %s." % [
				B.pct(Tuning.SZ_GATE1_AT), Tuning.SZ_GATE1[mode], B.pct(Tuning.SZ_GATE2_AT), Tuning.SZ_GATE2[mode], B.secs(Tuning.SZ_STUN_OPEN)]
		"Spire Leviathan":
			return "%s it sends a water tornado after you for %s. It is slow: keep moving and it never catches you." % ["After every topple" if Tuning.LEVIATHAN_TORNADO_EVERY_TOPPLE[mode] else "After its first topple", B.secs(WaterTornado.LIFE)]
	return ""


static func _model_line(p: PlayerProgress, kind: String) -> String:
	return B.note("Select it to turn it and watch it move." if BestiaryView.can_view(p, kind) else "Its model opens here once you have beaten it.")


## The bestiary's viewer (PLAN-bestiary row B2): the creature on the plate, its lore on the card.
static func open_model(c: Dictionary, kind: String) -> void:
	var p: PlayerProgress = c.p
	var info: Dictionary = T.ENEMY_TEXT.get(kind, {})
	var body := B.p(String(info.get("what", ""))) + _bestiary(p, kind)
	(c.menu as MenuScreen).push(kind, func(): return [_e(kind, "enemy", body, "BESTIARY")],
		"", true, func(_entries: Array, _at: int): return BestiaryView.new(kind))


# --- Hazards ------------------------------------------------------------------------------------------

## One glyph per FloorHazard.Kind; a kind added later falls back to a safe glyph instead of crashing the book.
const HAZARD_ICONS := {FloorHazard.Kind.SHOCK: "st_shock", FloorHazard.Kind.GEYSER: "st_chill", FloorHazard.Kind.MIRE: "st_bind",
	FloorHazard.Kind.POISON: "st_poison", FloorHazard.Kind.TOXIC: "st_poison", FloorHazard.Kind.ROOTS: "st_bind",
	FloorHazard.Kind.COOLANT: "st_chill", FloorHazard.Kind.CONVEYOR: "st_bind", FloorHazard.Kind.SAND: "st_bind"}


static func hazard_entries(c: Dictionary) -> Array:
	var out: Array = []
	var p: PlayerProgress = c.p
	var cur: Enums.Mode = c.mode
	var hp: float = (c.stats as StatBlock).hp
	var unmet := 0
	for k in FloorHazard.Kind.values():
		if not p.met_hazards.has(int(k)):
			unmet += 1
			continue
		var t: Dictionary = T.HAZARD_TEXT[k]
		var body := B.h("How it warns") + B.p(t.warn) + B.h("What it does") + B.p(t.does)
		var rows := []
		var mult := FloorHazard.share_mult(cur)
		match k:
			FloorHazard.Kind.SHOCK:
				rows = [["Cycle", "%s rest, %s warning, %s live" % [B.secs(FloorHazard.SHOCK_OFF * FloorHazard.dead_mult(cur)), B.secs(FloorHazard.SHOCK_WARN), B.secs(FloorHazard.SHOCK_LIVE)]],
					["Zap", "every %s: %s of max HP (%s)" % [B.secs(FloorHazard.SHOCK_TICK), B.pct(FloorHazard.SHOCK_DAMAGE * mult), B.num(hp * FloorHazard.SHOCK_DAMAGE * mult)]]]
			FloorHazard.Kind.GEYSER:
				rows = [["Cycle", "every %s, %s warning" % [B.secs(FloorHazard.GEYSER_PERIOD * FloorHazard.dead_mult(cur)), B.secs(FloorHazard.GEYSER_WARN)]],
					["Blast", "%.1f m radius: %s of max HP (%s), thrown %s m" % [FloorHazard.GEYSER_RADIUS, B.pct(FloorHazard.GEYSER_DAMAGE * mult), B.num(hp * FloorHazard.GEYSER_DAMAGE * mult), B.num(FloorHazard.GEYSER_THROW)]]]
			FloorHazard.Kind.COOLANT:
				rows = [["Cycle", "every %s, %s warning" % [B.secs(FloorHazard.GEYSER_PERIOD * FloorHazard.dead_mult(cur)), B.secs(FloorHazard.GEYSER_WARN)]],
					["Blast", "%.1f m radius: %s of max HP (%s) and Chill" % [FloorHazard.GEYSER_RADIUS, B.pct(FloorHazard.COOLANT_DAMAGE * mult), B.num(hp * FloorHazard.COOLANT_DAMAGE * mult)]]]
			FloorHazard.Kind.CONVEYOR:
				rows = [["Lane", "carries you at %s m/s" % B.num(FloorHazard.CONVEYOR_SPEED)]]
			FloorHazard.Kind.SAND:
				rows = [["Sink", "full in %s standing or crawling (under %s m/s); drains at %s of the meter a second while you move on" % [B.secs(Tuning.SAND_SINK_TIME), B.num(Tuning.SAND_MOVE_SPEED), B.pct(Tuning.SAND_BLEED)]],
					["Slow", "you move at %s speed" % B.pct(Tuning.SAND_SLOW)]]
			FloorHazard.Kind.MIRE:
				rows = [["Slow", "you move at %s speed" % B.pct(FloorHazard.MIRE_SLOW)]]
			FloorHazard.Kind.TOXIC:
				rows = [["Pool", "%s bubbling before the poison starts; you move at %s speed" % [B.secs(FloorHazard.TOXIC_WARN), B.pct(FloorHazard.MIRE_SLOW)]],
					["Poison", "%s of max HP per second, refreshed while you stand in it" % B.pct(FloorHazard.TOXIC_DPS * mult)]]
			FloorHazard.Kind.ROOTS:
				rows = [["Trap", "%s warning ring, then they snap shut; re-arms after %s" % [B.secs(FloorHazard.ROOTS_WARN), B.secs(FloorHazard.ROOTS_REARM * FloorHazard.dead_mult(cur))]],
					["Bind", "%.1f m radius: you cannot move for %s (cut by Ground resistance)" % [FloorHazard.ROOTS_RADIUS, B.secs(FloorHazard.ROOTS_BIND)]]]
			FloorHazard.Kind.POISON:
				rows = [["Trap", "%s hiss, then a %s cloud of %.1f m, re-arms after %s" % [B.secs(FloorHazard.POISON_HISS), B.secs(FloorHazard.POISON_CLOUD), FloorHazard.POISON_RADIUS, B.secs(FloorHazard.POISON_REARM * FloorHazard.dead_mult(cur))]],
					["Poison", "%s of max HP per second while poisoned" % B.pct(FloorHazard.POISON_DPS * mult)]]
		body += B.table(["Part", "What it does"], rows, true)
		body += B.example(["On %s: damage ×%s, rest time ×%s. The warning never shrinks." % [Enums.MODE_NAMES[cur], "%.2f" % mult, "%.1f" % FloorHazard.dead_mult(cur)],
			"Your max HP is %s." % B.num(hp)])
		var hicon: String = HAZARD_ICONS.get(k, "st_poison")
		out.append(_e(t.title, hicon, body, String(t.element).to_upper()))
	if p.met_hazards.has(Records.LASER_MET):
		var lt: Dictionary = T.LASER_TEXT
		var lm := FloorHazard.share_mult(cur)
		var lbody := B.h("How it warns") + B.p(lt.warn) + B.h("What it does") + B.p(lt.does)
		lbody += B.table(["Beam", "What it does"], [["Gate and sweeper", "%s of max HP (%s) and Burn" % [B.pct(LaserHazard.GATE_SHARE * lm), B.num(hp * LaserHazard.GATE_SHARE * lm)]],
			["Room sweeps", "%s of max HP (%s) and Burn, one beam at a time" % [B.pct(LaserHazard.SWEEP_SHARE * lm), B.num(hp * LaserHazard.SWEEP_SHARE * lm)]]], true)
		lbody += B.h("Laser runs") + B.p(lt.run)
		lbody += B.table(["Part", "What it does"], [["Purge wall", "%s m/s (you run %s), wakes %s m behind you" % [B.num(Tuning.LASER_RUN_WALL_SPEED), B.num(PlayerController.BASE_MOVE_SPEED), B.num(Tuning.LASER_RUN_WALL_GAP)]],
			["Caught", "%s of max HP (%s) and Burn, thrown %s m ahead; it holds %s s" % [B.pct(Tuning.LASER_RUN_WALL_SHARE * lm), B.num(hp * Tuning.LASER_RUN_WALL_SHARE * lm), B.num(Tuning.LASER_RUN_THROW), B.num(Tuning.LASER_RUN_HIT_AGAIN)]]], true)
		out.append(_e(lt.title, "st_burn", lbody, String(lt.element).to_upper()))
	else:
		unmet += 1
	if unmet > 0:
		out.append(_e("? ? ?", "lock", B.p("%d hazard%s you have not met yet. Each is added here the first time you walk near it." % [unmet, "" if unmet == 1 else "s"]), "UNKNOWN", {"tag": "× %d" % unmet, "disabled": true}))
	return out


# --- The camp, the world and the rest ------------------------------------------------------------------------------------

static func _more(c: Dictionary, id: String) -> Dictionary:
	return _e(T.MORE_TITLES[id][0], T.MORE_TITLES[id][1], more_body(id, c), "GUIDE", {"names_buttons": true} if id in ["tools", "kit"] else {})


## Camp, regions and goals.
static func world_entries(c: Dictionary) -> Array:
	return ["camp", "world", "field", "dungeon", "ledger", "siege"].map(func(id): return _more(c, id))


static func more_entries(c: Dictionary) -> Array:
	return (Compendium.grouped("The game", ["controls", "saving", "kit"].map(func(id): return _more(c, id)))
		+ Compendium.grouped("For fun", ["challenge", "coats"].map(func(id): return _more(c, id))))


static func more_body(id: String, c: Dictionary) -> String:
	match id:
		"guard":
			var b := B.p("Hold the guard button to raise a shield. Guardable hits (blows and shots, not red-telegraphed specials) are cut to %s. Press it just before a blow lands and you parry: no damage, and the attacker is stunned if it is close (%s), or takes a small counter if it is far off or a boss." % [
				B.pct(Tuning.GUARD_DAMAGE_MULT), B.secs(Tuning.PARRY_STUN)])
			b += B.p("A parry readies the next at once; only a press that catches nothing makes you wait. Parries no more than %s apart count up, and the third is a [b]counterburst[/b]: regular enemies near you stagger and are left Exposed, ready for your own blows. A hit that gets through ends the count." % B.secs(Tuning.PARRY_CHAIN_SECS))
			b += B.p("A %s circle can be parried too: when a white ring and four arrowheads close on your feet, with a tick, press now. Floor hazards can't be parried and never show it." % CompendiumText.colour_word("telegraph"))
			b += B.table(["Number", "Value"], [
				["Guarded hit", "takes %s of its damage" % B.pct(Tuning.GUARD_DAMAGE_MULT)],
				["Parry window", "%s after the press; %s wait after one that caught nothing" % [B.secs(Tuning.PARRY_WINDOW), B.secs(Tuning.PARRY_COOLDOWN)]],
				["After your own blow", "once a finisher, a charged blow or a heavy weapon's blow has landed you can guard at once; your next blow still waits for the swing to end"],
				["Counterburst", "on the third: %s m round you, %s stagger, Exposed" % [B.num(Tuning.PARRY_BURST_RADIUS), B.secs(Tuning.PARRY_BURST_STAGGER)]],
				["Against a boss", "never staggered: the small counter, and its break gauge shakes"],
				["Parry stun", "%s within %s m" % [B.secs(Tuning.PARRY_STUN), B.num(Tuning.PARRY_STUN_RANGE)]],
				["Parry counter", "%s your STR, unblockable" % B.mult(Tuning.PARRY_COUNTER)],
				["Move while guarding", B.pct(Tuning.GUARD_MOVE_MULT) + " speed"],
				["Parry signs", "a ring closing on your feet for a red circle; a white ◆ over a slow, heavy hitter just before its blow lands: press as you see it"],
				["Guard-break", "Hold guard past %s and brutes may break it: a clear tell, unblockable, parryable" % B.secs(Tuning.GUARD_HOLD)]], true)
			b += B.example(["A %s blow of %s on you becomes %s when you guard it, or 0 on a parry." % [Compendium.REF_KIND, B.num(Compendium.blow_on_you(c, c.ref)), B.num(Compendium.blow_on_you(c, c.ref) * Tuning.GUARD_DAMAGE_MULT)]])
			return b
		"packs":
			var b := B.p("Enemies come in packs. Waking one wakes the pack. Each pack member takes a role (striker, flanker, brute, shooter, pinner). Commanderless packs pick a play every few seconds: surround, flank, pin, collapse when you are low. Every play starts with a shared tell (an exclamation) lasting %s, during which nobody starts a blow." % B.secs(Tuning.PLAY_TELL))
			b += B.table(["Rule", "Value"], [
				["Commander chance", B.pct(Tuning.COMMANDER_CHANCE) + " of field packs"],
				["Underlings", "Warden %s / Mender %s" % [B.pct(Tuning.UNDERLING_ODDS.Warden), B.pct(Tuning.UNDERLING_ODDS.Mender)]],
				["Elite in the ranks", "%s of field packs with a commander bring one for certain, in every region after the first" % B.pct(Tuning.LED_PACK_ELITE)],
				["Time between two blows on you", "at least %s (%s), so each can be parried; now and then two land together on purpose" % [" / ".join(Tuning.CONTACT_GAP.map(func(v): return "%.2f s" % v)), " / ".join(Enums.MODE_NAMES)]],
				["Melee attackers at once", str(EnemyProfiles.MELEE_TOKENS)],
				["Ranged attackers at once", str(EnemyProfiles.RANGED_TOKENS)],
				["Telegraphed specials at once", "%d (a third waits its turn)" % EnemyProfiles.SPECIAL_TOKENS],
				["Orders last", B.secs(Tuning.ORDER_TIME)],
				["Commander falls", "the squad staggers for %s" % B.secs(Tuning.BROKEN_STAGGER)],
				["Mender", "heals %s of max HP every %s within %s m" % [B.pct(Tuning.MENDER_HEAL), B.secs(Tuning.MENDER_PULSE), B.num(Tuning.MENDER_RADIUS)]]], true)
			b += B.h("What the others do while one attacks") + B.p("They don't just stand there. In a group of %d or more some block your open side and some raise a fence of light. Most kinds also have a trick of their own: it is on the enemy's page, with how to spoil it. An enemy whose trick you spoil sprawls, Exposed, for %s." % [Tuning.JOB_CROWD, B.secs(Tuning.JOB_OPEN)])
			b += B.p("A fence warns for %s and stands for %s. Jump it, walk round it, or break it with %d blows. Running through costs %s of your HP (more on Hard and up) and slows you for a moment. There is always a way out." % [B.secs(Tuning.FENCE_WARN), B.secs(Tuning.FENCE_TIME), Tuning.FENCE_BLOWS, B.pct(Tuning.FENCE_SHARE)])
			return b
		"forge":
			var b := B.p("The Forge raises a Prime weapon from +0 to +%d. Each level costs Weapon Parts, from dismantling any weapon, and at some levels a Prime Heart, from a main boss. It never fails." % Tuning.PRIME_MAX_LEVEL)
			b += B.table(["A weapon gives, by grade"] + Enums.GRADE_NAMES.map(func(g): return g), [["Parts"] + Tuning.PARTS_BY_GRADE.map(func(v): return str(v))])
			b += B.table(["and by rarity"] + Enums.RARITY_NAMES.map(func(r): return r), [["Parts ×"] + Tuning.RARITY_VALUE.map(func(v): return B.mult(v))])
			b += B.note("A Prime Heart is needed at levels %s." % ", ".join(Tuning.PRIME_MATERIAL_LEVELS.map(func(v): return "+%d" % v)))
			b += B.p("The Forge does more: it switches a Prime weapon's effects (see Prime gear), rerolls one perk or affix on any piece, masterworks any piece, crafts lab schematics, sells Sapstones, and opens targeted chests. See Forge: reroll and masterwork, and Chests and the Curio Trader. Late on it also imprints a Prime, Aetherforges and Pure Cuts: see The road to a top weapon, under The endgame, for the whole order.")
			return b
		"shardkeeper":
			var rows := []
			for k in [&"small", &"notable", &"key"]:
				rows.append([String(k).capitalize(), "%d shards" % int(Tuning.TREE_COST[k])])
			var b := B.p("Shards are the currency of growth. You carry the ones you pick up; a knock-out costs %s of them. Bank them at the Shardkeeper to keep them safe, and spend them there on passive tree nodes, element tree nodes (with Aether Cores), chip upgrades and chip fusion. The Shardkeeper also keeps the Ledger of goals, which pays shards, disks, relics, respec stones and targeted chests." % B.pct(Tuning.KO_SHARD_LOSS))
			b += B.p("The trees, their prices and refunds are under Forms, trees and traits.")
			return b
		"levels":
			var rows := []
			for lv in [1, 5, 10, 20, 40, 60, 99]:
				rows.append([str(lv), str(Leveling.xp_to_next(lv)) if lv < Tuning.LEVEL_CAP else "max"])
			var b := B.p("You gain XP from kills and level up at %d × level^%s XP. The cap is %d. Each level adds growth to every stat." % [int(Tuning.XP_BASE), "%.1f" % Tuning.XP_EXP, Tuning.LEVEL_CAP])
			b += B.table(["Level", "XP to next"], rows)
			var f: CreatureFormDef = c.form
			b += B.table(["Stat per level", "+"], Enums.Stat.values().map(func(st): return [GearItem.STAT_SHORT[st], B.num(f.growth.get_stat(st))]))
			b += B.example(["%s Lv %d needs %d XP to the next level." % [f.display_name, c.level, Leveling.xp_to_next(c.level)]])
			return b
		"siege":
			return _siege_body()
		"saving":
			return B.p("The game saves by itself in camp and at shrines, and from Save game on the pause menu's first page. A run in progress is not saved: loading starts you in camp. A knock-out costs %s of the shards you carry (banked ones are safe), and you wake at the last shrine you used, or in camp." % B.pct(Tuning.KO_SHARD_LOSS))
		"camp":
			var b := B.p("The Frontier Camp is home between trips. It never holds a fight. Everything you build with lives here:")
			b += B.table(["Station", "What it is for"], [
				["Quest log and scouts", "The story, on the pause menu and with the Shardkeeper. The Realm Portal marks where to go next."],
				["Realm Portal", "Takes you to a region's field, or to a gate waystone you have attuned. Regions open as you clear the last one."],
				["Lantern Deep shaft", "Opens the Deep Chart. Boarded up until you have gone down under the Drowned Spire once."],
				["Shardkeeper", "Bank shards; passive, element and ascendancy trees; chip upgrades and fusion; the Ledger of goals."],
				["Forge", "Prime upgrades, imprints and effect switches, rerolls, masterwork, schematics, targeted chests; late on, the Aetherforge and Pure Cuts."],
				["Blightwell", "Two gambles. Stirring costs gold and Sapstones and never breaks a piece. A Blightseed may ascend a piece, or shatter it."],
				["Evolution Shrine", "Evolve when you meet a path's requirements; pick a minor trait."],
				["Mode Stone", "Switch difficulty mode. Hard opens when the Zenith Sovereign falls; each mode after when it falls on the one before, and Overload after Nightmare."],
				["Distortion Engine", "From Hard: arm a Distorted run of a dungeon you have cleared."],
				["Aether Fault gate", "Timed endgame runs, and the weekly Fault. Opens when the Zenith Sovereign falls on Nightmare."],
				["The Long Wager", "An endless arena with a pot to win or lose. Opens when the Zenith Sovereign falls, on any mode."],
				["Job board", "%d small jobs at a time for banked shards; every %dth adds a targeted chest." % [Jobs.SLOTS, Jobs.CHEST_EVERY]],
				["Records plaque", "Your best time and rank in each dungeon, your Faults and your deepest lampstead."],
				["Trophy plinth", "Shows a boss you have beaten; pick which one."],
				["Arms Dealer, Armory", "A gamble for gold: pick the weapon or armor, and its rarity rolls when you pay. %s." % ", ".join(Shop.odds_lines())],
				["Chip Shop, Disk Shop", "Stat chips and disks."],
				["Curio Trader", "Themed Rare or better gear, a new theme every return to camp."]], true)
			b += B.note("A device that sleeps says what wakes it. What the late ones pay, and why, is under The endgame.")
			return b
		"world":
			var rows: Array = []
			var below: Array[String] = []
			for d in RegionDef.all():
				if not d.listed:
					continue
				var fb := d.field_band_for(Enums.Mode.NORMAL)
				var db := d.dungeon_band_for(Enums.Mode.NORMAL)
				var duns: Array = d.dungeons.map(func(dd):
					var band := d.dungeon_band_for_key(dd.key, Enums.Mode.NORMAL)
					return "%s, Lv %d–%d" % [dd.name, band.x, band.y])
				if duns.is_empty():
					duns = ["%s, Lv %d–%d" % [d.dungeon_name if d.dungeon_name != "" else DrownedSpire.NAME, db.x, db.y]]
				if d.lower != null:
					below.append("%s under %s" % [d.lower.name, d.dungeon_name if d.dungeon_name != "" else DrownedSpire.NAME])
				rows.append([d.name, "Lv %d–%d" % [fb.x, fb.y], "\n".join(duns),
					"open" if d.is_open(c.p) else d.unlock_text])
			var b := B.p("Every region is a field (an outdoor valley) leading to a dungeon at its far end. Your map uncovers cell by cell as you walk.")
			b += B.table(["Region", "Field", "Dungeons", "Opens"], rows)
			if RegionDef.by_key("skyreach").is_open(c.p):
				b += B.p("The Orrery Citadel's gate stands on the Skyreach's middle isle. It opens when you bring back all three Royal seals: each of the other three dungeons there keeps one.")
			b += B.p("From Hard up each region has a second floor as well: %s. See Second floors." % ", ".join(below))
			return b
		"field":
			return _field_body(c)
		"dungeon":
			return _dungeon_body(c)
		"ledger":
			var b := B.p("The Shardkeeper keeps a Ledger of small goals. Claim a finished one there for its reward. Many pay more than shards: relics, respec stones and targeted chests. Some goals stay hidden until you meet them.")
			var rows: Array = []
			var hidden := 0
			for g in Goals.all():
				if not Goals.is_visible(c.p, g):
					hidden += 1
					continue
				rows.append([g.title + (" ✓" if Goals.is_claimed(c.p, g) else (" (claim it)" if Goals.is_done(c.p, g) else "")), g.desc, Goals.reward_text(g)])
			b += B.table(["Goal", "How", "Reward"], rows)
			if hidden > 0:
				b += B.note("%d more goal%s hidden until you meet them." % [hidden, "" if hidden == 1 else "s"])
			return b
		"tools":
			var b := B.p("The Skyreach Isles give you two tools. They share the Tool button (%s); %s switches between them. Both work only on things made for them, and neither costs MP." % [T.key("tool"), T.key("tool_next")])
			b += B.table(["Tool", "Won in", "What it does"], [
				["Starhook", "the trial in the Skyreach's field", "Zips you to a star anchor up to %s m away. While you hang (%s) press it again to chain to the next one, or jump to let go. It also pulls light things toward you, like a Sentinel's shell, from %s m." % [B.num(Tuning.HOOK_RANGE), B.secs(Tuning.HOOK_HANG), B.num(Tuning.HOOK_PULL_RANGE)]],
				["Sunlens", "the Dawn Sanctum", "Hold it to aim a beam of up to %s m. It bounces off mirrors (some dials and shields take only reflected light), lights sun dials, burns thornglass and shows hidden anchors. On an enemy it Blinds and does no damage." % B.num(Tuning.LENS_RANGE)]])
			b += B.note("An arrow at the edge of the screen points to an anchor in reach that you can't see. A fall between islands puts you back on the last ledge.")
			var own: Array = c.p.tools_owned.map(func(id): return String(id).capitalize())
			return b + B.example(["You have: %s." % (", ".join(own) if not own.is_empty() else "no tools yet")])
		"kit":
			var b := B.p("Late on you find far more gear than you can wear. These keep the bag in order; all of them are on the Equipment page.")
			b += B.table(["Tool", "What it does"], [
				["Loadouts", "%d saved sets: weapon, core, board, both relics and both spells. Chips stay in the gear they sit in." % Loadouts.SLOTS],
				["Favourite weapons", "Up to %d weapons to swap between with one key, in a fight too." % c.p.fav_weapons.size()],
				["Lock", "A locked piece can't be sold, dismantled, destroyed or given a Blightseed."],
				["Loot filter", "Your own rules, read from the top: the first that fits a drop decides. A rule dismantles gear as you pick it up, recolours it on the ground, or keeps it, by weapon type, core or board, rarity, grade, chip slots and bonuses. Up to %d rules, and one setting by rarity and grade for everything else. A rule never dismantles a Legendary, a Mythic or a Prime. It is under Options too." % LootRules.MAX],
				["Full item card", "%s on a piece opens its whole card: every number, perk and chip, and how it compares with what you wear." % T.menu_key("V", "RT")],
				["Mark to sell or dismantle", "Mark many pieces, then sell or dismantle them in one go."]], true)
			b += B.p("Before you sell: spare weapons dismantle into Weapon Parts for a Prime, and a spare Prime of the right type can be imprinted onto a better weapon.")
			return b + B.example(["Bag: %d of %d. It grows by %d with each mode you open. Loot filter: %s." % [c.p.inventory.gear.size(), c.p.inventory.capacity, Tuning.BAG_PER_MODE, LootFilter.summary()]])
		"coats":
			return CompendiumGuide.coats_body(c)
		"challenge":
			return CompendiumGuide.challenge_body(c)
		"controls":
			return GameMenus.controls_text()
	return ""


# --- What fields, dungeons and sieges hold (step 713) ---------------------------------------------------

static func _region_open(c: Dictionary, key: String) -> bool:
	return RegionDef.by_key(key).is_open(c.p)


static func _event_rows(kinds: Array, title_of: Callable, text: Dictionary) -> Array:
	return kinds.map(func(k): return [T.cap(title_of.call(k)), text[k][0], T.cap(text[k][1])])


static func _field_body(c: Dictionary) -> String:
	var b := B.p("Between the camp's portal and the dungeon's gate. None of it is needed to go on, and all of it pays.") + B.table(["Thing", "What it gives"], [
		["Waystone", "Win the siege it starts: the Realm Portal can then set you down at that gate. (The Skyreach has no siege: touch it.)"],
		["Aether bloom", "Shards, once a trip: more the stronger the enemies round it."],
		["Field events", "A ! on the map once you are near. Each trip rolls a different few, and most end in a piece of gear that is Rare or better: see below."],
		["Waysides", "Small things to do in open ground, %d to %d a trip, each under a thin blue beam. No enemies, and nothing lost if you walk past. They are not on the map." % [Tuning.WAYSIDE_MIN, Tuning.WAYSIDE_MAX]],
		["Ordeal", "One in each region: a challenge you may try as often as you like (see Ordeals)."],
		["Bounty post", "An opt-in Elite that grows a trait every so often while it lives: kill it early and safe, or late for more pay."],
		["Exploring", "Uncovering more of the map pays shards and gold at milestones; the last places a chest by the portal."],
		["Gate chest", "In Saltmere for now. Each event you win on the way lights one of five lamps by the gate. With 3 the chest there is more often Epic than not; with 5 it is Epic or better and you pick the kind. A knock-out, going home or arriving by waystone means no lamps."],
		["Gate siege", "Hold the gate with wards; leftover sap becomes Sapstones (see The gate siege)."]], true)
	var kinds: Array = FieldEventKit.TITLES.keys().filter(func(k): return not k in GroundsEvents.KINDS)
	if _region_open(c, "aetherworks"):
		kinds.append_array(GroundsEvents.KINDS)
	b += B.h("Field events") + B.table(["Event", "What to do", "Pays"], _event_rows(kinds, FieldEventKit.title_of, T.FIELD_EVENT_TEXT))
	b += B.h("Waysides") + B.table(["Wayside", "What to do"], Wayside.KINDS.map(func(k): return T.WAYSIDE_TEXT[k]))
	b += B.note("All of them pay shards. %s of the time a finished field event sends out a blue light: follow it to one more wayside." % B.pct(Tuning.WAYSIDE_CHAIN_CHANCE))
	var own: Array = [[SaltmereFlats.NAME, "The Broken Aqueduct, a jump course over the river beside its bridge. A chest waits at the end."]]
	if _region_open(c, "gloamfen"):
		own.append(["Gloamfen", "Three Bloom Idols, each behind a jump course. Light all three and planks rise to the dungeon's gate. By the west shore a giant lily leaf takes you for a ride across the water: steer, hop the roots and catch the lights. Hit two roots in a row and you fall in."])
	if _region_open(c, "aetherworks"):
		own.append(["Aetherworks", "Three power relays, each at the end of a laser run. Lighting all three powers the doors, and each wakes its district's guards. Tripwires and Sentries raise an alarm: at three marks robots drop in, and quiet lowers it. The Proving Range is a fight against the clock, if you want one."])
		own.append(["Lab terminals", "Read them. One may hold an armor schematic, a hint, or a study: you deal %s more damage to that kind for good." % B.pct(LabStudy.BONUS)])
	if _region_open(c, "skyreach"):
		own.append(["Skyreach", "The Starhook's trial comes first. Star murals on the walls work as lab terminals do. The Orrery Citadel's gate on the middle isle asks for three Royal seals."])
	return b + B.h("In one region only") + B.table(["Where", "What is there"], own, true)


static func _dungeon_body(c: Dictionary) -> String:
	var p: PlayerProgress = c.p
	var b := B.p("What stands in the rooms, and what to do with it.") + B.table(["Thing", "What it gives"], [
		["Shrines", "Restore HP and MP, cure statuses, and become your return point after a knock-out. Rest, then use it again to open evolution."],
		["Secret walls", "Faint cracks that glint blue; any hit breaks them. Each dungeon hides a few rooms."],
		["Trials", "A sealed room with a clock: clear every wave in time for a rich chest."],
		["Urns", "Smash for coins and the odd item. One may be a mimic: it breathes and drips."],
		["Hazards", "The floor warns in red before it hurts (see Hazards)."],
		["Levers, keys, gates", "Open the way on; keys drop from guards or sit in side rooms."],
		["Valves", "Hold the interact button by a valve: a short turn switches off its hazards or drains a stage of the Vat. Walking away stops the turn."],
		["Bloom plates", "Step on every plate before the time runs out; the plates sink as you go. A missed set resets."],
		["Rot bulbs", "Hit one with anything (a blow, a shot, a spell): after a red-ringed fuse it bursts and rots the vine wall beside it. Stay out of its ring."],
		["Jump courses", "Pads over a pool: some sink, some crack, a spore vent lifts you. A ring under you shows where you will land. A fall returns you to the last solid pad."],
		["Dungeon events", "A mark on the map shows them. Every dungeon rolls a few each run, on any difficulty; what you have not met lately comes up first."],
		["Walled-off rooms", "One or two open each run as you walk past. No mark and no crack gives them away. When a wall shudders, stand back and look in."]], true)
	var kinds: Array = []
	for key in ["saltmere", "gloamfen", "aetherworks", "skyreach"]:
		if _region_open(c, key):
			for k in DungeonEventKit.kinds_for(key):
				if not k in kinds:
					kinds.append(k)
	b += B.h("Dungeon events") + B.table(["Event", "What to do", "Pays"], _event_rows(kinds, DungeonEventKit.title_of, T.DUNGEON_EVENT_TEXT))
	b += B.h("Walled-off rooms") + B.table(["Room", "What to do"], DungeonEventKit.SEALED_KINDS.map(func(k): return T.SEALED_TEXT[k]))
	if _region_open(c, "aetherworks"):
		var runs: Array = [
			["Trial of the Grid", "A power floor fires in patterns. Be on a lit tile when it does, jump the laser bar, then run along the lit trail to the main fuse. A mistake costs one of your %d fuses, never health." % GridTrial.FUSES],
			["Trial of the Swarm", "Hit a tank as it glows and swells, and its whole line bursts empty. A dull tank lets one creature out and is wasted; %d wasted tanks end the try. Be quick through three rounds and the brood-mother comes out." % SwarmTrial.BOIL]]
		if p.quests_done.has(SkyreachField.SEAL_DAWN):   # a secret of the sanctum: told once its boss has fallen, and not where
			runs.append(["Flare run", "Hidden in the Dawn Sanctum. Stand on the sun-plate and the dawn follows you down a long hall. Rest in a pillar's shade before it falls, pass the flares on their beat, and turn a mirror to hold the light back."])
		b += B.h("Runs and trials you can repeat") + B.p("They start when you stand on the plate. Losing costs you nothing but the try. Any finish opens the chest, and a better one makes it a rich one: Bronze, Silver or Gold.")
		b += B.table(["Run", "What to do"], runs, true)
	return b


static func _siege_body() -> String:
	var b := B.p("The gate siege is a defence fight at the field's gate. Rot-touched walkers follow their lanes to the Wardheart, and you build wards on plinths to stop them, with sap you earn. When one gets through, a band on your screen names the lane. Lose the Wardheart and you can try again at once.")
	b += B.table(["Part of the siege", "What to know"], [
		["Waves", "They overlap: the next comes out a little after the last, or at once if you call it at the Wardheart for bonus sap. A sap-swollen walker pays extra if it doesn't get through."],
		["Deals", "After every second wave the Wardheart may offer boons, each with a drawback. Take one or none; it lasts until the siege ends. A star on the map leads you to an open offer."],
		["Leftover sap", "Becomes Sapstones, for rerolls at the Forge and stirring at the Blightwell."],
		["Harder modes", "Walkers are %s faster on Hard, up to %s on Nightmare." % [B.pct(GateSiege.HARD_SPEED - 1.0), B.pct(GateSiege.NIGHTMARE_SPEED - 1.0)]]], true)
	b += B.h("Wards") + B.table(["Ward", "What it does", "Top level, one of"], WardDef.ORDER.map(func(id):
		var d: Dictionary = WardDef.DATA[id]
		return [d.name, d.desc, " ".join(WardDef.forks(id).values().map(func(f): return "%s: %s" % [f.name, f.desc]))]))
	b += B.note("A ward costs %s sap for each level. Selling one gives back %s of it." % [" / ".join(WardDef.COST.map(func(v): return str(v))), B.pct(WardDef.SELL_SHARE)])
	b += B.h("The heart, the last stage") + B.p("A heart rises by the gate and attacks your wards as well as you. Only one side of it lies open at a time, marked with gold on the ground: stand there, because blows from anywhere else do %s. After %s or so that side moves on, so move with it. The first blow on a side that has just opened fills its break gauge faster." % [B.pct(RotHeart.CLOSED_MULT), B.secs(RotHeart.SIDE_TIME)])
	b += B.p("Full, the gauge leaves it wide open for %s, and a root or a cable sweeps the ground round it: jump it, or walk ahead of it. Break its sacs to weaken its bursts, and pop the pods that grow on your wards. On Normal this last stage can't lose you the siege." % B.secs(RotHeart.OPEN_TIME))
	b += B.h("In each region") + B.table(["Siege", "Its own tricks"], [
		["Saltmere Flats", "The plain siege: learn the wards here."],
		["Gloamfen, the Blight Siege", "One lane floods before a wave, burrowing columns surface mid-lane, and leeches latch onto wards. The Blightheart ties itself to a ward and chokes it until you cut the knot."],
		["Aetherworks, the Lockdown Siege", "Drop pods land walkers mid-lane; a purple ring warns first. A switch beside each lane raises a laser fence that holds walkers for a few seconds (it blocks you too). The Door Core fires sweeping beams, and a Reboot pulse stands wrecks up again unless you break its relay coil."]], true)
	var deals := SiegeOffers.new()
	return b + B.h("The Wardheart's deals") + B.table(["Deal", "You get", "It costs you"], SiegeOffers.ORDER.map(func(id): return [SiegeOffers.deal_name(id), deals.boon_text(id), deals.price_text(id)]))
