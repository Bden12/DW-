class_name CompendiumGuide
extends RefCounted
## The Compendium's "Check-up and field guide" (step 547): the questions a player asks mid-game rather than the rules. What in
## your save is waiting to be used, what to do about a common problem, what to bring where, how boss fights work, what the marks on
## the screen mean, where to get a thing, and the book's own words. Also the spells, Challenge Runs and coats, which stand in other
## sections. Numbers come from Tuning and the systems' own helpers; nothing names a boss or a region the player hasn't met.

const B := preload("res://scripts/ui/compendium_bb.gd")
const T := preload("res://scripts/ui/compendium_text.gd")

## Carried shards worth a walk to the bank: what a knock-out would take is at least this many.
const RISK := 50
## The bag counts as nearly full from this share.
const FULL := 0.9


static func entries(c: Dictionary) -> Array:
	return [_checkup(c), _problems(c), _bring(c), _bosses(c), _screen(c), _where(c)]


static func _e(title: String, icon: String, body: String, subtitle: String, extra: Dictionary = {}) -> Dictionary:
	return Compendium.entry(title, icon, body, subtitle, extra)


static func _s(n: int) -> String:
	return "" if n == 1 else "s"


# --- Your check-up ------------------------------------------------------------------------------------

## Everything in this save that is earned but not used yet, the free and permanent things first: [what, where].
static func waiting(c: Dictionary) -> Array:
	var p: PlayerProgress = c.p
	var eq := p.equipment
	var out: Array = []
	for evo in SliceContent.evolutions():
		if EvolutionService.can_evolve(evo, p, c.stats):
			out.append(["You can evolve into %s. It is for good, so read both paths first" % SliceContent.form(evo.to_form).display_name, "Evolution Shrine"])
	for f in FormTraits.pending(p):
		out.append(["Pick a minor trait for %s. It is free, and for good" % SliceContent.form(f).display_name, "Evolution Shrine"])
	var goals := Goals.claimable(p).size()
	if goals > 0:
		out.append(["Claim %d finished goal%s" % [goals, _s(goals)], "Shardkeeper, Ledger of goals"])
	var jobs := Jobs.ready(p)
	if jobs > 0:
		out.append(["Collect the pay for %d finished job%s" % [jobs, _s(jobs)], "Job board"])
	for f in Ascendancy.forms(p):
		if Ascendancy.tree_for(f).nodes.keys().any(func(id): return Ascendancy.buy_blocker(p, f, id) == ""):
			var pts := Ascendancy.points_left(p, f)
			out.append(["Spend %d ascendancy point%s in %s's tree" % [pts, _s(pts), SliceContent.form(f).display_name], "Shardkeeper, Passive trees"])
	var nodes := 0
	for f in PassiveTrees.lineage(p.form_id):
		nodes += _affordable(p, PassiveTrees.for_form(f))
	if nodes > 0:
		out.append(["You can afford a passive node (%d to choose from)" % nodes, "Shardkeeper, Passive trees"])
	var new_spells := SliceContent.LEARNED_SPELLS.filter(func(id): return SpellGrants.known(p).has(id))
	if not new_spells.is_empty() and not p.spell_picks.any(func(id): return id in SliceContent.LEARNED_SPELLS):
		out.append(["You know %d learned spells and carry none of them" % new_spells.size(), "Equipment, Spells"])
	var elem := 0
	for el in ElementTrees.ORDER:
		elem += _affordable(p, ElementTrees.tree(el))
	if elem > 0:
		out.append(["You can afford an element node (%d to choose from)" % elem, "Shardkeeper, Element trees"])
	var sockets := empty_sockets(p)
	if sockets > 0:
		out.append(["Fill %d empty socket%s on what you wear: you hold chips that fit" % [sockets, _s(sockets)], "Equipment"])
	for slot in [[ArmorDef.Slot.CORE, eq.core, "core"], [ArmorDef.Slot.BOARD, eq.board, "board"]]:
		if slot[1] == null and p.inventory.armor(slot[0]).any(func(g): return Equipment.blocker(g, p) == ""):
			out.append(["You wear no %s, and there is one in your bag" % slot[2], "Equipment"])
	var better := better_weapon(p)
	if better != null:
		out.append(["%s has more ATK than the %s in your hand (%d against %d)" % [better.full_name(), better.weapon.family, roundi(better.shown_atk()), roundi(eq.weapon.shown_atk())], "Equipment, Weapons"])
	var relics := RelicDef.owned_list(SliceContent.relics(), p)
	if eq.relic == null and not RelicDef.usable(relics, (c.w as WeaponDef).type).is_empty():
		out.append(["Relic slot 1 is empty, and you own a %s relic" % Enums.WEAPON_TYPE_NAMES[(c.w as WeaponDef).type], "Equipment"])
	elif eq.relic != null and not eq.relic.active_for(c.w):
		out.append(["%s does nothing with the weapon in your hand" % eq.relic.display_name, "Equipment"])
	if eq.relic2 == null and RelicDef.slot2_open(p) and not RelicDef.universal(relics).is_empty():
		out.append(["Relic slot 2 is empty, and you own a relic for it", "Equipment"])
	var chests := BuildTargets.chests(p)
	if chests > 0:
		out.append(["Open %d targeted chest%s: you choose the theme" % [chests, _s(chests)], "Forge"])
	var caches := BuildTargets.caches(p)
	if caches > 0:
		out.append(["Open %d themed Fault cache%s: you choose the theme" % [caches, _s(caches)], "Forge"])
	if Shardkeeper.ko_loss(p.shards_carried) >= RISK:
		out.append(["Bank your %d carried shards: a knock-out would take %d" % [p.shards_carried, Shardkeeper.ko_loss(p.shards_carried)], "Shardkeeper"])
	if p.inventory.gear.size() >= p.inventory.capacity * FULL:
		out.append(["Clear out your bag: %d of %d places are taken" % [p.inventory.gear.size(), p.inventory.capacity], "Equipment"])
	if healing_disks(p) == 0:
		out.append(["You carry no healing disks", "Disk Shop"])
	return out


static func _affordable(p: PlayerProgress, t: PassiveTree) -> int:
	return t.nodes.keys().filter(func(id): return t.buy_blocker(p, id) == "").size() if t != null else 0


## Empty sockets on worn gear that a chip in the bag could fill, counting each chip once.
static func empty_sockets(p: PlayerProgress) -> int:
	var left := p.inventory.chip_counts.duplicate()
	var n := 0
	for g: GearItem in p.equipment.pieces():
		for i in g.chip_slots:
			if g.chips[i] != null:
				continue
			for id in left:
				if int(left[id]) > 0 and g.can_socket(p.inventory.chip_defs[id], i):
					left[id] = int(left[id]) - 1
					n += 1
					break
	return n


## The strongest weapon in the bag of the family you hold, if you can wield it and it beats yours; else null.
static func better_weapon(p: PlayerProgress) -> GearItem:
	var mine := p.equipment.weapon
	if mine == null:
		return null
	var best := mine
	for g in p.inventory.weapons():
		if g.weapon.family == mine.weapon.family and Equipment.blocker(g, p) == "" and roundi(g.shown_atk()) > roundi(best.shown_atk()):
			best = g
	return best if best != mine else null


static func healing_disks(p: PlayerProgress) -> int:
	var n := 0
	for id in p.inventory.disk_ids():
		if UiIcon.disk_kind(p.inventory.disk_defs[id]) == "disk_hp":
			n += p.inventory.disk_count(id)
	return n


static func _checkup(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var todo := waiting(c)
	var b := B.p("What your save has earned and not used yet. Look here before you leave camp, or whenever you feel stuck: most of it makes you stronger at once.")
	if todo.is_empty():
		b += B.p(B.good("✓ Nothing is waiting.") + " Everything you have earned is in use.")
	else:
		b += B.table(["Waiting for you", "Where"], todo)
	b += B.h("Your defenses") + B.table(["Against", "How you stand"], [
		["Blows", "your DEF stops %s of each" % B.pct(1.0 - DamageCalc.mitigation((c.stats as StatBlock).defense))],
		["Telegraphed blows, spells", "your SPI stops %s of each" % B.pct(1.0 - DamageCalc.mitigation((c.stats as StatBlock).spirit))],
		["Your weakest element", Compendium._worst_res(c.stats)]])
	var next: Array = []
	var step := QuestLog.current(p)
	next.append("The story: %s." % step[1] if not step.is_empty() else "The story so far is told.")
	if int(p.mode) + 1 < Enums.MODE_NAMES.size() and p.mode_unlocked((int(p.mode) + 1) as Enums.Mode):
		var up := int(p.mode) + 1
		next.append("%s is open at the Mode Stone: enemies have %s HP and gear drops up to %s." % [Enums.MODE_NAMES[up], B.mult(Tuning.MODE_ENEMY_HP[up]), Enums.GRADE_NAMES[Tuning.MODE_TOP_GRADE[up]]])
	var tech := StatHelp.tech_info(p.tech, (c.w as WeaponDef).type)
	if tech.next_at >= 0:
		next.append("Your next weapon grade: %s, at %d %s tech. You have %d." % [tech.next_grade, tech.next_at, Enums.WEAPON_TYPE_NAMES[(c.w as WeaponDef).type], floori(tech.level)])
	b += B.example(next, "WHAT COMES NEXT")
	return _e("Your check-up", "flag", b, "YOUR SAVE", {"tag": "%d waiting" % todo.size() if not todo.is_empty() else "✓"})


# --- Common problems ----------------------------------------------------------------------------------

static func _problems(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var w: WeaponDef = c.w
	var e: Dictionary = c.ref
	var type: String = Enums.WEAPON_TYPE_NAMES[w.type]
	var b := B.p("Find your trouble on the left. The first thing to try comes first.")
	b += B.h("In a fight") + B.table(["Trouble", "What helps"], [
		["I keep getting knocked out", "Hold %s: a guarded blow does only %s. Put on a core and a board of the best grade you can wear, take an HP Disk before you are low, and thin out a pack from its edge." % [T.key("block"), B.pct(Tuning.GUARD_DAMAGE_MULT)]],
		["It hits me through my guard", "Blows warned in %s on the ground go through. Step out of them, or press %s just as they land where the enemy's page says they can be parried. SPI cuts them, not DEF." % [T.colour_word("telegraph"), T.key("block")]],
		["Enemies take forever", "Look at your weapon first: grade, then Prime level, then empty sockets. Finish your combos, and hold %s for a charged blow (%s)." % [T.key("attack"), B.mult(Tuning.CHARGE_MULT)]],
		["The pack never thins out", "Something is healing or shielding it. Kill the Mender or Warden first, then the commander: when it falls its squad staggers for %s." % B.secs(Tuning.BROKEN_STAGGER)],
		["One Elite is too much", "Walk away. An enemy in the open gives up when you go far enough from its home, though it heals."],
		["A status keeps getting me", "Its page names the element. RES of that element shortens it; a Purge Disk takes a stack off each, a Cure Disk takes all."],
		["I'm out of MP", "Land weapon hits: they give back up to %s of your form's MP a second. It also refills by itself once nothing has hit you for %s." % [B.pct(Tuning.MP_PER_HIT_SEC), B.secs(Tuning.MP_REGEN_DELAY)]]])
	b += B.h("With your gear") + B.table(["Trouble", "What helps"], [
		["I can't wield a weapon", "It needs tech with its type. Every hit with that type raises it, %s as fast with your form's own weapons and %s as fast while it is far behind your best type." % [B.mult(Tuning.SPECIALTY_MULT), B.mult(Tuning.CATCHUP_TECH_MULT)]],
		["I can't wear armor", "Armor asks for a level, not tech."],
		["My relic says inactive", "A slot 1 relic works with one weapon type. Change the weapon or the relic; slot 2 relics work with all of them."],
		["My bag is full", "Mark pieces to sell or dismantle on the Equipment page, or set the loot filter to do it as you pick up. Lock what you want to keep."],
		["I spent it wrong", "Tree nodes give back %s, or everything with a respec stone. Chips come out free. Only evolving and a minor trait are for good." % B.pct(Tuning.TREE_REFUND)]])
	b += B.h("Finding your way") + B.table(["Trouble", "What helps"], [
		["I don't know where to go", "The Quest log on the menu says the next step and how to get there. %s opens the map: go for the dark parts." % T.key("map")],
		["A gate won't open", "Look for a lever, a key, or a guard that holds one. Side rooms count."],
		["I want to go back to camp", "A Gate Disk opens a way home from anywhere but a sealed fight."],
		["I was knocked out", "You wake at the last shrine you used, or in camp. It costs %s of the shards you carry, never your gear." % B.pct(Tuning.KO_SHARD_LOSS)]])
	var blow := Compendium.blow_on_you(c, e)
	var hit := Compendium.your_hit(c, e)
	b += B.example(["A %s of level %d can hit you %d times before you fall; guarding, %d times." % [Compendium.REF_KIND, e.level, ceili((c.stats as StatBlock).hp / maxf(blow, 1.0)), ceili((c.stats as StatBlock).hp / maxf(blow * Tuning.GUARD_DAMAGE_MULT, 1.0))],
		"You need %d hits for it, with %d %s tech." % [ceili(e.hp / maxf(hit, 1.0)), p.tech.display(w.type), type]])
	return _e("Common problems", "new", b, "TROUBLE", {"names_buttons": true})


# --- What to bring, region by region ------------------------------------------------------------------------

## The regular kinds a region throws at you: its own list, and whatever its packs and events hold.
static func region_kinds(d: RegionDef) -> Array:
	var out: Array = {"gloamfen": Encounter.REGION2_KINDS, "aetherworks": Encounter.REGION3_KINDS, "skyreach": Encounter.REGION4_KINDS}.get(d.key, []).duplicate()
	if out.is_empty():
		return Encounter.ROLES.keys().filter(func(k): return not (k in Encounter.REGION2_KINDS or k in Encounter.REGION3_KINDS or k in Encounter.REGION4_KINDS))
	for id in Encounter.set_ids(d.key):
		for k in Encounter.kinds_of(id):
			if not k in out:
				out.append(k)
	return out


## Element -> how many of the region's kinds hit with it, the most common first. Neutral is left out: nothing resists it.
static func region_elements(d: RegionDef) -> Array:
	var n := {}
	for k in region_kinds(d):
		var el: int = SliceContent.enemy_data(k).element
		if el != Enums.Element.NEUTRAL:
			n[el] = int(n.get(el, 0)) + 1
	var out: Array = n.keys().map(func(el): return [el, n[el]])
	out.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	return out


static func _statuses_of(el: int) -> String:
	return ", ".join(Tuning.STATUSES.keys().filter(func(st): return Tuning.STATUSES[st].res == el and not Tuning.STATUSES[st].get("buff", false)).map(func(st): return Enums.STATUS_NAMES[st]))


static func _armor_against(el: int) -> String:
	var fams: Array = SliceContent.ARMOR_FAMILIES.filter(func(f): return SliceContent.armor(f).base.resistances[el] > 0.0)
	return ", ".join(fams) if not fams.is_empty() else "chips only"


## What to hit with there: the rules its machines and experiments follow, and the affinities that lean one way.
static func region_weakness(d: RegionDef) -> Array:
	var out: Array = []
	var kinds := region_kinds(d)
	if kinds.any(func(k): return EnemyProfiles.is_robot(k)):
		out.append(["Robots", "Blunt and Crush weapons chip their plates %s as fast. Full stacks of Shock stop them for %s. Poison and Bleed last half as long." % [B.mult(Tuning.ROBOT.plate_weak), B.secs(Tuning.ROBOT.short_circuit)]])
	if kinds.any(func(k): return EnemyProfiles.is_experiment(k)):
		out.append(["Lab experiments", "Burn lasts %s as long on them." % B.mult(Tuning.EXPERIMENT_BURN_MULT)])
	var weights: Array = d.recipes.get("affinity", Tuning.AFFINITY_WEIGHTS.default)
	var low: float = weights.min()
	for i in weights.size():
		if weights[i] > low:
			out.append(["%s enemies" % Affinity.name_of(i + 1), "More common here than other colours. Weak to %s." % ChipDef.ELEMENT_NAMES[Affinity.DATA[i + 1].weak]])
	return out


static func _bring(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var s: StatBlock = c.stats
	var b := B.p("What the enemies of each open region hit with, so you can dress for it. Resist chips and armor cut the damage and the status alike. Most enemies resist nothing themselves: the exceptions are listed, and any enemy with a colour is weak to one element (see Affinities).")
	var shut := 0
	var worst := ["", INF]
	for d in RegionDef.all():
		if not d.listed:
			continue
		if not d.is_open(p):
			shut += 1
			continue
		b += B.h(d.name)
		var els := region_elements(d)
		b += B.table(["They hit with", "Kinds", "It can bring", "Your RES", "Armor against it"], els.map(func(x): return [ChipDef.ELEMENT_NAMES[x[0]], str(x[1]),
			_statuses_of(x[0]), "%+d, %s" % [roundi(s.resistances[x[0]]), B.res_word(s.resistances[x[0]])], _armor_against(x[0])]))
		var weak := region_weakness(d)
		if not weak.is_empty():
			b += B.table(["What to hit with", ""], weak)
		if not els.is_empty() and s.resistances[els[0][0]] < worst[1]:
			worst = ["%s in %s" % [ChipDef.ELEMENT_NAMES[els[0][0]], d.name], s.resistances[els[0][0]]]
	if shut > 0:
		b += B.note("%d more region%s will be added here when the way opens." % [shut, _s(shut)])
	b += B.h("Before any dungeon") + B.p("Bank your shards. Fill your HP Disks, and carry a Gate Disk. Look through your check-up. Save a loadout for each region, with armor that carries its Resist chips, so changing is quick.")
	b += B.example(["Your softest spot: %s, at %+d RES." % [worst[0], roundi(worst[1])], "A Beta Resist chip there: %s." % ChipDef.make(ChipDef.Family.RESIST, 1, region_elements(RegionDef.all()[0])[0][0]).describe()])
	return _e("What to bring where", "map", b, "REGION BY REGION")


# --- Boss fights ---------------------------------------------------------------------------------------------

## How each shape of a boss's extra attack is answered.
const HARD_ANSWER := {HardStrike.Shape.RINGS: "jump each ring", HardStrike.Shape.CHASE: "keep moving", HardStrike.Shape.LANES: "step between two lanes",
	HardStrike.Shape.WEDGE: "stand in the blue slice"}


static func boss_place(kind: String) -> String:
	var id := StringName(kind.to_snake_case().replace(" ", "_"))
	if Jobs.BOSSES.has(id):
		return String(Jobs.BOSSES[id][1]).trim_prefix("the ")
	return {"Tolmarrow": SunkenBelfry.NAME, "Bellwether": WetherBarrow.NAME, "Klaxon": StrikeFloor.NAME, "Vesper": Nadir.NAME}.get(kind, "?")


static func _bosses(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Every boss is a conversation: it warns you, it attacks, and then one of its own moves leaves it open. Stay alive through the first two and hit hard in the third.")
	b += B.table(["Part of the fight", "What to know"], [
		["The tell", "%s on the ground is where the blow will land, and a pose or a sound says which blow it is." % T.colour_word("telegraph").capitalize()],
		["The opening", "When its bar says STRIKE NOW it takes about half again as much damage. Save charged blows, spells and buffs for this."],
		["The gold bar under its HP", "The break gauge, which most bosses have. Your damage fills it, most of all during an opening. Full, the boss is toppled for about %s: no attacks, more damage. Each topple after that needs %s as much." % [B.secs(SpireLeviathan.TOPPLE_TIME), B.mult(SpireLeviathan.BREAK_GROWTH)]],
		["A part that breaks", "Most bosses carry one: a crown, a sac, a bell. Breaking it takes a move away or weakens one, and often pays a goal or an extra drop. Its page says how, once you have won."],
		["Phases", "The fight changes as its HP falls, for the great ones at about 65% and 30%, and the room may change with it. Back off for a moment and read the new move first."],
		["Stuns and slows", "Stagger, Numb, Bind and Blind don't work on bosses. Damage over time, Exposed and reactions do, and reactions fill the gauge."],
		["From Hard up", "It waits less between moves (%s of the time) and adds an attack of its own. The answer to that depends on its shape: %s." % [" / ".join(Tuning.BOSS_GAP.slice(1).map(func(v): return B.pct(v))),
			"; ".join(HARD_ANSWER.keys().map(func(k): return "%s, %s" % [{HardStrike.Shape.RINGS: "rings", HardStrike.Shape.CHASE: "blasts under you", HardStrike.Shape.LANES: "lanes", HardStrike.Shape.WEDGE: "the whole floor"}[k], HARD_ANSWER[k]]))]]])
	var hard := p.mode_unlocked(Enums.Mode.HARD)
	var rows: Array = []
	var unmet := 0
	var left := 0
	for kind in SliceContent.BOSSES:
		if not Records.met(p, kind):
			unmet += 1
			continue
		var key := BossUniques.boss_for_kind(kind)
		var all := BossUniques.of_boss(key).size() if key != &"" else 0
		var miss := BossUniques.missing(p, key).size() if key != &"" else 0
		left += miss
		var extra: Dictionary = HardMove.DATA.get(kind, {})
		var row: Array = [kind, boss_place(kind), ChipDef.ELEMENT_NAMES[SliceContent.enemy_data(kind).element], str(Bestiary.defeated(p, kind)),
			"%d of %d" % [all - miss, all] if all > 0 else "-"]
		if hard:
			row.append("%s: %s" % [String(extra.name).trim_suffix("!"), HARD_ANSWER[extra.shape]] if not extra.is_empty() else "-")
		rows.append(row)
	if not rows.is_empty():
		b += B.h("Bosses you have met") + B.table(["Boss", "Where", "Hits with", "Beaten", "Uniques"] + (["Extra attack, Hard and up"] if hard else []), rows)
	if unmet > 0:
		b += B.note("%d more boss%s will be listed once you have met %s." % [unmet, "" if unmet == 1 else "es", "it" if unmet == 1 else "them"])
	b += B.example(["Uniques still to find from bosses you have met: %d. A miss raises that boss's next chance by %s, so it is never wasted." % [left, B.pct(Tuning.BOSS_UNIQUE_PITY)]])
	return _e("How boss fights work", "enemy", b, "BOSSES")


# --- Reading the screen ----------------------------------------------------------------------------------------

## The squares on the map, by Interactable.map_icon: [colour in words, what it is]. A new icon in Minimap.ICON_COLORS needs a row here.
const MAP_ICONS := {
	"chest": ["gold", "a chest you haven't opened. One may be a mimic"],
	"shrine": ["cyan", "a shrine: heals you, and is where you wake"],
	"door": ["lilac", "a dungeon's entrance, a stair or a locked door"],
	"shop": ["green", "a shop or a device in camp"],
	"portal": ["teal", "a portal, there or back"],
	"lever": ["orange", "a lever, a rope or a plate that works something"],
	"waystone": ["blue", "a waystone"],
	"npc": ["cream", "someone to talk to"],
	"valve": ["green, with a dark cross", "a valve that still has to be turned"],
}


static func swatch(c: Color) -> String:
	return "[color=#%s]■[/color] " % B.hx(c)


static func _screen(c: Dictionary) -> Dictionary:
	var red := T.colour_word("telegraph")
	var b := B.p("%s opens the whole map; the small one stays in the corner. Only places you have walked near are drawn." % T.key("map"))
	b += B.h("On the map") + B.table(["Square", "What it is"], Minimap.ICON_COLORS.keys().map(func(k): return [swatch(Minimap.ICON_COLORS[k]) + String(MAP_ICONS[k][0]).capitalize().replace(", With A Dark Cross", ", dark cross"), String(MAP_ICONS[k][1])]))
	b += B.table(["Other marks", "What it is"], [
		["Arrow", "you, and the way you face"],
		["%s dot" % red.capitalize(), "an enemy. A large one is a boss, or a champion with a name"],
		["! in a dark circle", "an event you haven't done"],
		["✓ in a dark circle", "an event you have finished"],
		["Trail of small orange dots", "the tracks of something you are hunting; the freshest are the brightest"],
		["Gold gateway", "a dungeon's door you have seen. Far off, it waits at the small map's edge"],
		["Lantern in a ring of light", "the Glimmerwick, in the Lantern Deep, and how far its light reaches"],
		["White star on blue", "in a siege: the Wardheart has an offer for you"],
		["Outlined tile with a pattern", "a hazard on the floor. Each kind has its own pattern"],
		["%s line, crosshair" % red.capitalize(), "in a siege: a lane the walkers follow, and what the Wardheart wants you to attack"],
		["N, E, S, W", "the compass. North is always up on the big map; the small one turns with the camera"]])
	b += B.h("Round the screen") + B.table(["Where", "What it says"], [
		["Top left", "HP, MP and XP; the statuses on you; what you hold. A status icon empties as it runs out, blinks in its last second, and shows its stacks as pips."],
		["The thin bar by your weapon", "how far your tech is from the next grade"],
		["Top right", "the map, your gold and carried shards, a run's clock, and one line with your next goal. Pin another goal in the Ledger."],
		["Top middle", "a boss's HP, the gold break gauge under it, and STRIKE NOW when it is open"],
		["Bottom middle", "your four quick slots. Disks share one wait, and the slots count it down."],
		["Bottom left", "messages: what you picked up, and what just happened"]])
	b += B.h("Over an enemy") + B.table(["What you see", "What it means"], [
		["A word before the name", "%s: its rank. Each is tougher than the last and pays more (%s)." % [", ".join(Enums.VARIANT_NAMES.slice(1)), " / ".join(range(1, 4).map(func(i): return B.mult(Tuning.VARIANT_MULTS[i].reward)))]],
		["%s, and an icon" % " / ".join(range(1, Affinity.NAMES.size()).map(func(k): return Affinity.name_of(k))), "its affinity: the element it hits with, and the status its blows carry"],
		["A second line", "an Elite's traits (see Elite traits)"],
		["A pale strip on its bar", "a barrier you must break before its HP drops"]])
	b += B.h("Numbers and light") + B.table(["What you see", "What it means"], [
		["A big number with !", "a critical hit"],
		["A small number with a shield", "it was blocked"],
		["%s on the ground" % red.capitalize(), "danger: be somewhere else when it fills"],
		["Blue on the ground", "safe or friendly"],
		["A beam of light over loot", "gear, in the colour of its rarity"]])
	b += B.note("Options has a colorblind mode, larger text, an HP bar over your own head, and switches for the damage numbers and the goal line.")
	return _e("Reading the map and screen", "controls", b, "MARKS AND COLOURS", {"names_buttons": true})


# --- Where to get it ----------------------------------------------------------------------------------------------

## Titles of the goals you can see and haven't claimed that pay `key`.
static func goals_paying(p: PlayerProgress, key: String) -> Array:
	return Goals.all().filter(func(g): return g.reward.has(key) and Goals.is_visible(p, g) and not Goals.is_claimed(p, g)).map(func(g): return g.title)


static func _where(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var ranks := " / ".join(range(1, 4).map(func(i): return B.mult(Tuning.VARIANT_MULTS[i].reward)))
	var b := B.p("Say what you want, then go where it is. Every material is on one page: Forge, shops and money, What each material is for.")
	b += B.h("To grow") + B.table(["I want", "Go"], [
		["Levels", "XP grows with an enemy's level and rank: Rares, Elites and Super Elites pay %s, and an enemy with a colour %s." % [ranks, B.mult(Tuning.AFFINITY_REWARD)]],
		["Tech", "Hit things with one weapon type. A blow the enemy blocks teaches only %s. The highest-level enemies you can handle teach the most." % B.pct(Tuning.BLOCKED_TECH_MULT)],
		["Shards", "The Ledger of goals first, then the job board, then Elites. Dismantling gives some too."],
		["Gold", "Sell what you don't need. Dismantling gives none: it pays in Weapon Parts and shards."],
		["A respec stone", _from_goals(p, "respec")]])
	b += B.h("Gear") + B.table(["I want", "Go"], [
		["One weapon family or armor", "The Arms Dealer and the Armory sell every one, up to %s as harder modes open, and roll the rarity when you pay. The Curio Trader shows a new theme each time you come back to camp. A targeted chest lets you choose it." % Enums.GRADE_NAMES[Tuning.SHOP_TOP_GRADE]],
		["A targeted chest", _from_goals(p, "chest") + " Every %dth job adds one." % Jobs.CHEST_EVERY],
		["A better grade", "A harder mode: %s." % ", ".join(Enums.Mode.values().map(func(m): return "%s up to %s" % [Enums.MODE_NAMES[m], Enums.GRADE_NAMES[Tuning.MODE_TOP_GRADE[m]]]))],
		["A perk or a granted spell", "Drops, targeted chests, the Curio Trader, and every piece from the Arms Dealer and the Armory."],
		["A Prime weapon", "A lucky weapon drop, more often on harder modes, or the first Spire Leviathan clear: that one is of the kind of weapon in your hands."],
		["Chips", "Drops, or the Chip Shop for plain ones. Fuse two at the Shardkeeper for one you can't find."],
		["Resistance", "Enemies with a colour drop gear and chips that resist their own element."]])
	b += B.h("Relics and supplies") + B.table(["I want", "Go"], [
		["A slot 1 relic", "Goals pay them. The relic list on the Equipment page says how to earn each one you lack."],
		["A slot 2 relic", "Goals and boss uniques. The slot opens with your first Spire Leviathan clear."],
		["Disks", "The Disk Shop. You can hold %d of each." % p.inventory.disk_max(&"hp_disk_a")],
		["Sapstones", "Sap left over from a gate siege, or the Forge's stock for gold."],
		["Weapon Parts", "Dismantle any weapon. Higher grades and rarities give more."],
		["Prime Hearts", "A main boss, one a kill: the first time you beat it, then whenever you break its part."],
		["A new look", "Goals, jobs and Challenge Runs (see Coats and trophies)."]])
	var rel := RelicDef.owned_list(SliceContent.relics(), p).size()
	b += B.example(["You own %d of %d relics, %d targeted chest%s and %d respec stone%s." % [rel, SliceContent.relics().size(), BuildTargets.chests(p), _s(BuildTargets.chests(p)), PassiveTree.respec_stones(p), _s(PassiveTree.respec_stones(p))]])
	return _e("Where to get it", "bag", b, "I WANT...")


static func _from_goals(p: PlayerProgress, key: String) -> String:
	var g := goals_paying(p, key)
	return "Goals: %s." % ", ".join(g) if not g.is_empty() else "Goals pay them; you have claimed every one you can see."


# --- Words ------------------------------------------------------------------------------------------------------

## [word, what it means, the section and the page that tell the rest], A to Z (tested). No numbers: those are on the pages.
## They are the rows of CompendiumSearch until you type.
const WORDS := [
	["Affinity", "An enemy's colour: its element, its status and its weakness.", "elements", "Affinities"],
	["Affix", "A bonus stat rolled on a dropped piece.", "gear", "Affixes"],
	["Ascend", "To give a finished piece a power and a name with a Blightseed. It can shatter.", "craft", "Blightwell: ascending"],
	["Ascendancy", "A small elite tree for an evolved form, paid for with Ordeals and feats.", "builds", "Ascendancy and feats"],
	["Attune", "To win a gate waystone for the Realm Portal: in most regions by winning its siege, in the Skyreach by a touch.", "world", "What a field holds"],
	["Board", "The second armor slot: a module that shifts your stats.", "gear", "Armor"],
	["Break gauge", "The gold bar under a boss's HP. Full, the boss topples.", "guide", "How boss fights work"],
	["Charged blow", "Hold attack, then let go.", "damage", "Combos, charge and finishers"],
	["Chip", "A small part you put in a socket. It comes out free.", "gear", "Chips"],
	["Commander", "An enemy that gives its pack orders.", "modifiers", "Packs, commanders and plays"],
	["Core", "The body armor slot. An Aether Core is a material for element trees.", "gear", "Armor"],
	["Distorted run", "A dungeon with rules changed for the worse and pay for the better.", "endgame", "Distorted dungeons"],
	["Feat", "A deed that earns an ascendancy point.", "builds", "Ascendancy and feats"],
	["Finisher", "The last and strongest blow of a combo.", "damage", "Combos, charge and finishers"],
	["Form", "The creature you are now. Evolving changes it for good.", "builds", "Forms and evolution"],
	["Glass", "Gear with a big upside that makes you take more damage.", "gear", "Glass gear"],
	["Grade", "The Greek letter: how strong a piece is at its base.", "gear", "Item rarity and grades"],
	["Keystone", "The large node at a tree's end. It changes how you play.", "builds", "How passive trees work"],
	["Masterwork", "Raising any piece's own stats for gold at the Forge.", "craft", "Forge: reroll and masterwork"],
	["Mastery perk", "A weapon perk opened by tech, not by luck.", "weapons", "How weapon perks work"],
	["Notable", "A middle-sized tree node with an effect.", "builds", "How passive trees work"],
	["Opening", "The moment after a boss's move when it takes more damage.", "guide", "How boss fights work"],
	["Ordeal", "A challenge at a landmark in a field. Winning one opens your keystones.", "builds", "Ordeals"],
	["Overload", "The endless ladder above Nightmare. Also a reaction of the same name.", "endgame", "Overload"],
	["Parry", "A guard pressed just as the blow lands.", "damage", "Guard and parry"],
	["Prime", "A rare weapon the Forge can raise level by level.", "gear", "Prime gear"],
	["Prime Heart", "A main boss drops one the first time, then whenever you break its part. Four of a Prime weapon's levels need one.", "craft", "Forge: Prime upgrades"],
	["Rarity", "The colour and pips: how good a piece's rolls are.", "gear", "Item rarity and grades"],
	["Reaction", "What two different statuses do when they meet on an enemy.", "status", "Reactions"],
	["Relic", "A worn item that changes what your attacks do.", "gear", "Relics for one weapon type"],
	["RES", "Resistance to one element.", "stats", "RES: resistance"],
	["Sapstone", "A stone made from siege sap. It changes a piece of gear: a reroll at the Forge, a stir at the Blightwell.", "craft", "What each material is for"],
	["Specialty", "The weapons your form learns fastest.", "builds", "Forms and evolution"],
	["Tech", "Your skill with one weapon type.", "stats", "Tech levels"],
	["Tell", "The warning before a blow.", "guide", "How boss fights work"],
	["Topple", "What a full break gauge does to a boss.", "guide", "How boss fights work"],
	["Trigger chip", "A chip that acts at a moment: a crit, a kill, a parry.", "gear", "Trigger chips"],
	["Unique", "A relic only one boss drops, or the power a Mythic carries.", "gear", "Boss uniques"],
	["Ward", "A post you build in a siege. A Warden's ward is a shield on its commander.", "world", "The gate siege"],
	["Wayside", "A small thing to do in a field's open ground, under a thin blue beam.", "world", "What a field holds"],
	["Weapon Parts", "What a dismantled weapon leaves. They raise a Prime weapon.", "craft", "Prices and dismantling"],
]


# --- Spells ----------------------------------------------------------------------------

static func spell_ids() -> Array:
	var out: Array = []
	for f in SliceContent.FORM_IDS:
		for id in SliceContent.form(f).spells:
			if not id in out:
				out.append(id)
	out.append_array(SliceContent.LEARNED_SPELLS)
	out.append_array(SliceContent.UTILITY_SPELLS)
	return out


static func spell_text(s: SpellDef) -> String:
	return _spell_does(s) + ("" if Reactions.partners(s.status).is_empty() else " What %s reacts with is on its page, under Statuses." % Enums.STATUS_NAMES[s.status])


static func _spell_does(s: SpellDef) -> String:
	if s.blurb != "":
		return s.blurb
	var burn := "" if s.status == Enums.Status.NONE or s.status_chance <= 0.0 else " %s chance of %s." % [B.pct(s.status_chance), Enums.STATUS_NAMES[s.status]]
	match s.shape:
		SpellDef.Shape.PROJECTILE:
			return "A bolt that flies up to %s m. Power %s.%s" % [B.num(s.range), B.mult(s.mult), burn]
		SpellDef.Shape.BURST:
			return "A blast that hits everything within %s m. Power %s.%s" % [B.num(s.radius), B.mult(s.mult), burn]
		SpellDef.Shape.HEAL:
			return "Heals you. More WIS, cast tech and max HP heal more."
	return "Power %s.%s" % [B.mult(s.mult), burn]


## The Spells section (step 554): the rules, every spell's costs side by side, then what each does, by where it comes from.
static func spell_entries(c: Dictionary) -> Array:
	var ids := spell_ids()
	var b := B.p("Every spell in the game, with what it costs you. You carry two at a time, picked on the Equipment page. What each one does is on the pages below.")
	b += B.table(["Spell", "MP for you", "Cast", "Cooldown", "Comes from"], ids.map(func(id):
		var s := SliceContent.spell(id)
		return [s.display_name, B.num(Compendium.spell_cost(c, s)), B.secs(s.cast_time), B.secs(s.cooldown), _source_word(id)]))
	var formed: Array = ids.filter(func(id): return _source_word(id) == "a form")
	var fb := B.p("A form brings its own spells. Evolving adds the new form's and takes none away: your two slots may fill with the new ones, and the old ones stay under Equipment, Spells.")
	fb += B.table(["Spell", "Who has it", "What it does"], formed.map(func(id): return [SliceContent.spell(id).display_name, _who(id), spell_text(SliceContent.spell(id))]))
	var lb := B.p("The first clear of a region's main dungeon teaches you two spells for good, whatever your form.")
	lb += B.table(["Spell", "Taught by", "What it does"], SliceContent.LEARNED_SPELLS.map(func(id): return [SliceContent.spell(id).display_name, SpellGrants.taught_by(id), spell_text(SliceContent.spell(id))]))
	return [Compendium.spell_rules_entry(c), _e("Every spell at a glance", "book", b, "SPELLBOOK")] + Compendium.grouped("What they do", [
		_e("Spells from your form", "evolve", fb, "SPELLBOOK"), _e("Learned spells", "spell", lb, "SPELLBOOK"), CompendiumPages._spell_gear_entry(c)])


static func _who(id: StringName) -> String:
	if SpellGrants.INNATE.has(id):
		return "every form"
	return ", ".join(SliceContent.FORM_IDS.filter(func(f): return id in SliceContent.form(f).spells).map(func(f): return SliceContent.form(f).display_name))


static func _source_word(id: StringName) -> String:
	if SpellGrants.INNATE.has(id) or _who(id) != "":
		return "a form"
	return "a dungeon" if SpellGrants.taught_by(id) != "" else "armor"


# --- Challenge Runs and coats -----------------------------------------------------------------

static func challenge_body(_c: Dictionary) -> String:
	var b := B.p("Challenge Runs start from the title screen: a fresh Cindrel, a finish line, and rules you choose. A run has a save of its own, so your story is never touched. Its record book outlives both.")
	b += B.table(["Challenge", "Burden", "Its rules"], ChallengeRules.PRESETS.map(func(r): return [r.name, str(ChallengeRules.burden(r.rules)),
		", ".join(r.rules.keys().map(func(id): return ChallengeRules.line(id, r.rules[id]))) if not r.rules.is_empty() else "No rules, but the clock runs through menus too"])
		+ [["Custom Run", "the sum", "Any of the rules below, mixed as you like"]])
	b += B.h("Every rule") + B.table(["Rule", "Burden", "What it does"], ChallengeRules.ALL.keys().map(func(id):
		var r: Dictionary = ChallengeRules.ALL[id]
		return [r.name, str(r.burden[0]) if r.burden.min() == r.burden.max() else "%d to %d" % [r.burden.min(), r.burden.max()], r.desc]))
	b += B.h("The finish lines") + B.table(["Run to", "You win when", "Splits"], ChallengeRules.FINISHES.map(func(f): return [ChallengeRules.FINISH[f].name, "%s falls" % ChallengeRules.FINISH[f].boss, str(ChallengeRules.splits(f).size())]))
	b += B.p("The clock starts when you first move and never counts loading. Two runs share a record only with the same finish line, rules and clock.")
	var done := ChallengeRecords.finished()
	return b + B.example(["You have finished %d run%s. Finishing one pays a coat; a heavy burden pays another." % [done, _s(done)]])


static func coats_body(c: Dictionary) -> String:
	var p: PlayerProgress = c.p
	var b := B.p("A coat changes the colour of your fur and nothing else. It fits every form. Wear one from the Equipment page, Coat.")
	b += B.table(["Coat", "How to earn it", ""], Coats.ALL.keys().map(func(id):
		var how := Coats.how(p, id)
		return [swatch(Coats.ALL[id][1]) + String(Coats.ALL[id][0]), how if how != "" else "A goal you haven't met yet",
			"worn" if Coats.worn(p) == id else ("yours" if Coats.owns(p, id) else "")]))
	b += B.h("Trophies") + B.p("The plinth by the camp stairs shows a boss you have beaten; use it to pick which. Clearing a region's dungeon hangs its banner on the north wall.")
	return b + B.example(["Coats: %d of %d. Trophies: %d of %d." % [Coats.owned_count(p), Coats.ALL.size(), Trophies.count(p), Trophies.BOSSES.size()]])
