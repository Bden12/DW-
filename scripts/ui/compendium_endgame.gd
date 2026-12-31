class_name CompendiumEndgame
extends RefCounted
## The Compendium's Endgame section (step 531): the road to a top weapon, what every late material is for, and each
## endgame activity: how it works, what it pays and why that pay is worth having. Numbers come from Tuning and the
## systems' own helpers, as everywhere in the book. A new activity needs a row in `activities` and its own page.

const B := preload("res://scripts/ui/compendium_bb.gd")
const WHY := "Why it's worth it"


static func entries(c: Dictionary) -> Array:
	return ([_glance(c)] + Compendium.grouped("Making a top weapon", [_road(c), _materials(c), _ladder(c), _chips(c), _seeds(c)])
		+ Compendium.grouped("What to do", [_faults(c), _weekly(c), _overload(c), _distorted(c), _distort_rolls(c), _floors(c), _deep(c), _wager(c), _between(c)]))


static func _e(title: String, icon: String, body: String, subtitle: String) -> Dictionary:
	return Compendium.entry(title, icon, body, subtitle)


static func _why(rows: Array) -> String:
	return B.h(WHY) + B.table(["You get", "Why you want it"], rows)


static func _slashed(list: Array, f: Callable) -> String:
	return " / ".join(list.map(f))


static func _int(v) -> String:
	return str(int(v))


## Two decimals, for steps smaller than B.pct shows.
static func _pct2(v: float) -> String:
	return "%.2f%%" % (v * 100.0)


## 9000 -> "9,000".
static func commas(n: int) -> String:
	var s := str(absi(n))
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return ("-" if n < 0 else "") + s


# --- At a glance --------------------------------------------------------------------------------------

## Every activity: {name, open, opens, pays, why}. The overview's table; `name` is also the title of its page.
static func activities(p: PlayerProgress) -> Array:
	var hard := p.mode_unlocked(Enums.Mode.HARD)
	return [
		{"name": "Distorted dungeons", "open": hard, "opens": "Hard mode", "pays": "Aether Cores, shards, ascendancy feats", "why": "the only way to fill the element trees"},
		{"name": "Second floors", "open": hard, "opens": "Hard mode", "pays": "Bell Shards, good gear, Blightseeds", "why": "weapon tech in lumps, which %s and %s weapons ask for" % [Enums.GRADE_NAMES[Enums.Grade.ZETA], Enums.GRADE_NAMES[Enums.Grade.OMEGA]]},
		{"name": "The Lantern Deep", "open": p.deep_open, "opens": "the Lode Shaft, once the Spire Leviathan falls", "pays": "deepglass, chests, its own gear, Blightseeds", "why": "an endless climb with a lamp that grows with you"},
		{"name": "The Long Wager", "open": p.wager_open(), "opens": "the Zenith Sovereign falls, any mode", "pays": "Wagermarks, a best wave", "why": "a test of your build; its marks have no shop yet"},
		{"name": "Overload", "open": p.overload_open, "opens": "the Zenith Sovereign falls on Nightmare", "pays": "sure Mythics, more Omega, a better Fault Key", "why": "the base your top weapon is built on"},
		{"name": "Aether Faults", "open": p.overload_open, "opens": "the Zenith Sovereign falls on Nightmare", "pays": "chip attempts, Faultglass, Pure Cuts, Omega caches", "why": "the finishing touches nothing else pays"},
		{"name": "The weekly Fault", "open": p.overload_open, "opens": "with Aether Faults", "pays": "%d more chip attempts, a Blightseed you choose" % Tuning.WEEKLY_TRIES, "why": "the one Blightseed you never have to farm"},
	]


static func _glance(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var acts := activities(p)
	var b := B.p("The endgame is one loop: harder places drop better gear, and what else they pay turns that gear into the best it can be. Nothing here is needed to finish the story, and each part has its own page below.")
	b += B.table(["Activity", "Opens with", "Pays", "Why bother"], acts.map(func(a): return [a.name, B.good("OPEN") if a.open else a.opens, a.pays, a.why]))
	b += B.h("If you want this, do that") + B.table(["You want", "Go to"], [
		["A Mythic to build on", "Overload %s, first clear of each dungeon; then Faults of tier %d and up" % [_caches(), Tuning.AETHERFORGE_TIER]],
		["More tech for a weapon type", "Second floors: Bell Shards"],
		["Spire Cores for a Prime weapon", "the Spire Leviathan, and break its crown for a second one"],
		["Stronger chips", "the Shardkeeper up to Delta, then timed Faults for chip levels"],
		["Blightseeds, to ascend", "bosses at level %d and up from Hard, and the weekly Fault" % Tuning.SEED_MIN_LEVEL],
		["Element trees", "Distorted dungeons: Aether Cores"],
		["Shards and gold", "Overload and Distorted runs, and the job board"]])
	var open := acts.filter(func(a): return a.open).map(func(a): return a.name)
	b += B.example(["Open for you: %s." % (", ".join(open) if not open.is_empty() else "none yet. Beat the Zenith Sovereign (the Orrery Citadel, Skyreach Isles) to open Hard"),
		"Next for %s: %s" % [_weapon_name(p), next_step(p)]])
	return _e("The endgame at a glance", "book", b, "OVERVIEW")


static func _caches() -> String:
	var a: Array = Tuning.OVERLOAD_CACHES.map(_int)
	var last: String = a.pop_back()
	return "%s and %s" % [", ".join(a), last]


static func _weapon_name(p: PlayerProgress) -> String:
	return p.equipment.weapon.full_name() if p.equipment.weapon != null else "your weapon"


# --- The road to a top weapon ---------------------------------------------------------------------------

## The steps in order: {"name", "done", "how", "now"}: `now` is where the weapon in hand stands on it.
static func road(p: PlayerProgress) -> Array:
	var g: GearItem = p.equipment.weapon
	if g == null:
		return []
	var cores := int(p.inventory.materials.get(Tuning.PRIME_MATERIAL, 0))
	var filled := g.chips.filter(func(ch): return ch != null).size()
	var delta := g.chips.filter(func(ch): return ch != null and ch.grade == Enums.Grade.DELTA).size()
	var held := BlightSeeds.count(p, Ascension.seed_type(g)) + BlightSeeds.count(p, BlightSeeds.PRISM)
	return [
		{"name": "Find a Mythic", "done": g.rarity == Enums.Rarity.MYTHIC, "now": Enums.RARITY_NAMES[g.rarity],
			"how": "From Hard up any drop can be Mythic. Sure ones: the first clear of a dungeon at Overload %s, and a themed Fault cache, always %s." % [_caches(), Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE]]},
		{"name": "Of a high grade", "done": g.grade() >= Enums.Grade.ZETA, "now": Enums.GRADE_NAMES[g.grade()],
			"how": "Grade sets the base ATK. Nightmare drops %s, and %s some of the time. You need %d and %d tech to hold them." % [Enums.GRADE_NAMES[Enums.Grade.ZETA], Enums.GRADE_NAMES[Enums.Grade.OMEGA],
				Tuning.GRADE_TECH_REQ[Enums.Grade.ZETA], Tuning.GRADE_TECH_REQ[Enums.Grade.OMEGA]]},
		{"name": "Make it Prime", "done": g.prime, "now": "Prime" if g.prime else "not Prime",
			"how": "A lucky drop is Prime already, and the first Spire Leviathan clear gives a Prime Longblade. If yours isn't, use a Prime weapon of the same type: Prime Imprint at the Forge moves its Prime level over for %d Spire Core. The old weapon is used up; its chips come back." % Tuning.PRIME_IMPRINT_CORES},
		{"name": "Raise it to +%d" % Tuning.PRIME_MAX_LEVEL, "done": g.prime and g.prime_level >= Tuning.PRIME_MAX_LEVEL, "now": "+%d" % g.prime_level,
			"how": "Feed it spare weapons, components of its family and %d Spire Cores (at %s). Each of %s also lets you pick an effect." % [Tuning.PRIME_MATERIAL_LEVELS.size(), _pluses(Tuning.PRIME_MATERIAL_LEVELS), _pluses(Tuning.PRIME_EFFECT_LEVELS)]
				+ (" You hold %d." % cores)},
		{"name": "Masterwork it", "done": g.masterwork >= Tuning.MASTERWORK_MAX, "now": "Mk %d" % g.masterwork,
			"how": "Gold only, but for a Sapstone at Mk %s. It never fails. Yours costs %s gold more to finish." % [" and ".join(Tuning.MASTERWORK_STONE_LEVELS.map(_int)), commas(Masterwork.cost_to_max(g))]},
		{"name": "Aetherforge it", "done": g.aetherforged, "now": "done" if g.aetherforged else "%d of %d Faultglass" % [mini(Aetherforge.glass(p), Tuning.AETHERFORGE_COST), Tuning.AETHERFORGE_COST],
			"how": "Mythic only. One Faultglass comes from each Fault of tier %d or higher closed inside the clock." % Tuning.AETHERFORGE_TIER},
		{"name": "Pure Cut it", "done": g.pure, "now": "pure" if g.pure else "%d held" % PureCut.count(p),
			"how": "Mythic only. Every roll goes to its top, for good. The first Fault of tier %d or higher closed in time pays one for certain. Reroll perks and affixes after this one: each new affix then comes at top size." % Tuning.PURE_CUT_TIER},
		{"name": "Fill its sockets", "done": filled == g.chips.size() and delta == filled and filled > 0, "now": "%d of %d filled, %d Delta" % [filled, g.chips.size(), delta],
			"how": "Chips come out free, so do this at any time. Aim for Delta chips, then raise their levels. A %s or %s drop may have a special socket: put your best chip there." % [Enums.GRADE_NAMES[Enums.Grade.ZETA], Enums.GRADE_NAMES[Enums.Grade.OMEGA]]},
		{"name": "Ascend it, last", "done": g.is_ascended(), "now": "ascended" if g.is_ascended() else "%d seed%s that fit" % [held, "" if held == 1 else "s"],
			"how": "A Blightseed at the Blightwell may give it a power and a new name, and may shatter it. An ascended piece is closed to the Forge, so everything above comes first."},
	]


static func _pluses(levels: Array) -> String:
	return ", ".join(levels.map(func(v): return "+%d" % v))


## The first step of the road the weapon in hand has not done, in one line.
static func next_step(p: PlayerProgress) -> String:
	var g: GearItem = p.equipment.weapon
	if g == null:
		return "pick up a weapon first."
	var ascended := g.is_ascended()
	for s in road(p):
		if s.done or (ascended and s.name != "Fill its sockets"):   # the Forge is closed to an ascended piece
			continue
		return "%s (now: %s)." % [s.name, s.now]
	return "nothing left at the Forge: it is finished. Its chips still come and go."


## [step, ATK, share of the first row] for this weapon's family and grade, each step on top of the last. Real items, real sums.
static func road_atk(w: WeaponDef) -> Array:
	var mid := func(r: int) -> float: return (float(Tuning.STAT_ROLL[r][0]) + float(Tuning.STAT_ROLL[r][1])) * 0.5
	var g := GearItem.of_weapon(w, Enums.Rarity.COMMON, 0, mid.call(Enums.Rarity.COMMON))
	var first := g.shown_atk()
	var out: Array = [["Common, an average roll", first, 1.0]]
	var add := func(n: String) -> void: out.append([n, g.shown_atk(), g.shown_atk() / maxf(first, 0.01)])
	g.rarity = Enums.Rarity.MYTHIC
	g.stat_roll = mid.call(Enums.Rarity.MYTHIC)
	add.call("Mythic, an average roll")
	g.prime = true
	add.call("Prime")
	g.prime_level = Tuning.PRIME_MAX_LEVEL
	add.call("Prime +%d" % Tuning.PRIME_MAX_LEVEL)
	g.masterwork = Tuning.MASTERWORK_MAX
	add.call("Masterwork Mk %d" % Tuning.MASTERWORK_MAX)
	g.aetherforged = true
	add.call("Aetherforged")
	g.pure = true
	g.stat_roll = float(Tuning.STAT_ROLL[Enums.Rarity.MYTHIC][1])
	add.call("Pure-cut")
	return out


## Of a string of tries, how often one ascends before it shatters.
static func ascend_odds(odds: Dictionary) -> float:
	return float(odds.ascend) / (float(odds.ascend) + float(odds.shatter))


static func _road(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var g: GearItem = p.equipment.weapon
	var b := B.p("The best weapon in the game is made, not found. Here is the whole road, in the order that wastes the least. Only the last step can fail. Everything happens at the Forge, but for chips (Equipment) and ascending (the Blightwell).")
	var steps := road(p)
	for i in steps.size():
		var s: Dictionary = steps[i]
		b += "[b]%d. %s[/b]  %s\n%s\n\n" % [i + 1, s.name, (B.good("✓ done") if s.done else B.dim("now: " + s.now)), s.how]
	if steps.is_empty():
		b += B.p("Pick up a weapon to see where it stands on the road.")
	var here := road_atk(c.w)
	var top := road_atk(SliceContent.weapon(c.w.family, Enums.Grade.OMEGA))
	b += B.h("What each step is worth") + B.table(["ATK of a %s" % c.w.family, Enums.GRADE_NAMES[c.w.grade] + " (yours)", Enums.GRADE_NAMES[Enums.Grade.OMEGA], "Against the first row"],
		range(here.size()).map(func(i): return [here[i][0], B.num(here[i][1]), B.num(top[i][1]), B.mult(here[i][2])]))
	b += B.note("Every step multiplies the one before, so the grade you start from matters most. Don't spend Faultglass, a Pure Cut or a seed on a grade you will outgrow.")
	var fodder := 0.0
	for l in range(1, Tuning.PRIME_MAX_LEVEL + 1):
		fodder += PrimeUpgrade.fodder_needed(l)
	b += B.h("The whole bill") + B.table(["Step", "Costs"], [
		["Prime +0 to +%d" % Tuning.PRIME_MAX_LEVEL, "%s fodder points, %d components of its family, %d Spire Cores" % [commas(roundi(fodder)), Tuning.PRIME_COMPONENT_COST.reduce(func(a, v): return a + v, 0), Tuning.PRIME_MATERIAL_LEVELS.size()]],
		["Masterwork to Mk %d" % Tuning.MASTERWORK_MAX, "%s gold at %s, and %d Sapstones" % [commas(Masterwork.cost_to_max(GearItem.of_weapon(c.w))), Enums.GRADE_NAMES[c.w.grade], Tuning.MASTERWORK_STONE_LEVELS.size()]],
		["Aetherforge", "%d Faultglass: %d timed Faults of tier %d or higher" % [Tuning.AETHERFORGE_COST, Tuning.AETHERFORGE_COST, Tuning.AETHERFORGE_TIER]],
		["Pure Cut", "one timed Fault of tier %d or higher for your first; then %s a Fault" % [Tuning.PURE_CUT_TIER, B.pct(Tuning.PURE_CUT_CHANCE)]],
		["Ascend", "one Blightseed a try"]])
	b += B.h("Before you plant a seed") + B.p("Get it to Prime +%d first. That halves the chance to shatter on every try, from %s to %s. Keep trying until it ends, and it ascends before it shatters %s of the time, against %s for any other piece." % [Tuning.PRIME_MAX_LEVEL,
		B.pct(Tuning.ASCEND_ODDS.shatter), B.pct(Tuning.ASCEND_ODDS_PRIME.shatter), B.pct(ascend_odds(Tuning.ASCEND_ODDS_PRIME)), B.pct(ascend_odds(Tuning.ASCEND_ODDS))])
	b += B.p("If it does shatter you get back its chips, Spire Cores, components, Sapstones and Faultglass. The gold, the fodder and the Pure Cut are gone. A Mythic already carries one power at %s strength; ascending adds a different one, and two powers come only to a Prime +%d." % [B.pct(Tuning.UNIQUE_STRENGTH), Tuning.PRIME_MAX_LEVEL])
	b += B.h("Armor") + B.p("Armor walks the same road without the Prime steps: Mythic, a high grade (%s needs level %d), masterwork, Aetherforge, Pure Cut, chips, then a Blightseed made for armor." % [Enums.GRADE_NAMES[Enums.Grade.OMEGA], Tuning.ARMOR_LEVEL_REQ[Enums.Grade.OMEGA]])
	if g != null:
		b += B.example(["%s: ATK %d now." % [g.full_name(), roundi(g.shown_atk())], "A %s %s at the end of the road: ATK %d, %s what you hold." % [c.w.family, Enums.GRADE_NAMES[Enums.Grade.OMEGA], roundi(top[-1][1]), B.mult(float(top[-1][1]) / maxf(g.shown_atk(), 0.01))], "Next step: %s" % next_step(p)])
	return _e("The road to a top weapon", "upgrade", b, "CRAFTING")


# --- Materials ------------------------------------------------------------------------------------------

## [name, from, used for, how many you have]
static func materials(p: PlayerProgress) -> Array:
	var comps := 0
	for fam in SliceContent.FAMILIES:
		comps += Dismantle.count(p, fam)
	var cores := 0
	for el in ElementTrees.ORDER:
		cores += ElementTree.cores(p, el)
	return [
		["Spire Core", "the Spire Leviathan, one more if you break its crown; also when it is a Fault's Warden", "Prime levels %s, and Prime Imprint" % _pluses(Tuning.PRIME_MATERIAL_LEVELS), str(int(p.inventory.materials.get(Tuning.PRIME_MATERIAL, 0)))],
		["Weapon components", "dismantling weapons; the Forge's stock", "Prime levels, and rerolls on weapons", str(comps)],
		["Sapstone", "leftover siege sap; the Forge's stock", "Masterwork Mk %s, rerolls, stirring, chip grafts" % " and ".join(Tuning.MASTERWORK_STONE_LEVELS.map(_int)), str(Sapstones.total(p))],
		["Faultglass", "a Fault of tier %d+ in time" % Tuning.AETHERFORGE_TIER, "Aetherforge: %d make a Mythic %s stronger" % [Tuning.AETHERFORGE_COST, B.pct(Tuning.AETHERFORGE_BONUS)], str(Aetherforge.glass(p))],
		["Pure Cut", "a Fault of tier %d+ in time" % Tuning.PURE_CUT_TIER, "sets every roll of a Mythic to its top", str(PureCut.count(p))],
		["Chip attempt", "any Fault in time; it remembers the tier", "a try at raising a Delta chip's level", str(ChipLevels.total(p))],
		["Blightseed", "bosses of level %d+ from Hard; the weekly Fault" % Tuning.SEED_MIN_LEVEL, "corrupts one piece at the Blightwell: it may ascend", str(BlightSeeds.total(p))],
		["Themed Fault cache", "every %dth timed Fault of tier %d+" % [Tuning.FAULT_CACHE_EVERY, Tuning.AETHERFORGE_TIER], "one Mythic %s in a theme you pick, at the Forge" % Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE], str(BuildTargets.caches(p))],
		["Targeted chest", "some Ledger goals; every %dth job" % Jobs.CHEST_EVERY, "gear in a theme you pick, at the Forge", str(BuildTargets.chests(p))],
		["Aether Core", "the boss of a Distorted dungeon", "element tree nodes, at the Shardkeeper", str(cores)],
		["Bell Shard", "the bosses of the second floors", "used as you pick it up: tech for the weapon type you hold", "-"],
		["Shards", "every enemy, goals, jobs, exploring", "trees, chip upgrades and fusion, schematics", commas(p.shards_banked)],
		["Gold", "every enemy, selling gear", "shops, rerolls, masterwork, stirring", commas(p.gold)],
		["Deepglass", "seams and lampsteads in the Lantern Deep", "Marrow's upgrades, glowseeds, blast caps, glowmoss", str(p.deepglass)],
		["Glowmoss", "elites, blooms and chests of the first region; Marrow", "feeds the lantern beetle: the price of a trip into the Deep", str(p.deep_moss)],
		["Lab Scrap", "the Aetherworks' robots", "crafting schematics at the Forge", str(int(p.inventory.materials.get(Tuning.LAB_SCRAP, 0)))],
		["Wagermarks", "the Long Wager", "nothing yet; they are kept for later", commas(p.wagermarks)],
		["Gloam, Zero, Sun, Moon, Star and Zenith Cores", "the later regions' bosses", "nothing yet; they are kept for later forms", "-"],
	]


static func _materials(c: Dictionary) -> Dictionary:
	var b := B.p("Every late material, where it comes from and what it is for. Keep them all: none takes room from your gear.")
	b += B.table(["Material", "From", "Used for", "You have"], materials(c.p))
	return _e("What each material is for", "material", b, "MATERIALS")


# --- Getting there ----------------------------------------------------------------------------------------

static func _ladder(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Each time the Zenith Sovereign falls, the next mode opens at the Mode Stone. A mode decides how good a drop can be, so climb as soon as you can clear a dungeon, and come back down when you can't. Beat it on Nightmare and Overload and the Aether Faults open.")
	var rows := []
	for m in Enums.Mode.values():
		var top: String = Enums.GRADE_NAMES[Tuning.MODE_TOP_GRADE[m]]
		if m == Enums.Mode.NIGHTMARE:
			top += ", %s %s" % [Enums.GRADE_NAMES[Enums.Grade.OMEGA], B.pct(Tuning.OMEGA_CHANCE)]
		rows.append([Enums.MODE_NAMES[m] + ("" if p.mode_unlocked(m) else " (locked)"), top, "no" if m == Enums.Mode.NORMAL else "yes", B.pct(Tuning.PRIME_CHANCE[m]), B.pct(Tuning.SEED_CHANCE[m]) if Tuning.SEED_CHANCE[m] > 0.0 else "-"])
	b += B.table(["Mode", "Best grade", "Mythics", "Prime, per weapon", "Blightseed, per boss"], rows)
	b += B.h("What a grade asks of you") + B.table(["Grade"] + Enums.GRADE_NAMES.map(func(n): return n), [
		["Weapon: tech in its type"] + Tuning.GRADE_TECH_REQ.map(_int), ["Armor: your level"] + Tuning.ARMOR_LEVEL_REQ.map(_int)])
	b += B.p("Tech is what holds most players back late on. It grows with every blow you land with a type, faster on harder modes. Two shortcuts: fight enemies of a high level, and carry a weapon of the type you want to raise when you pick up a Bell Shard.")
	var tech := float(c.tech)
	var need := 0
	for v in Tuning.GRADE_TECH_REQ:
		if v > tech:
			need = v
			break
	b += B.example(["Your %s tech is %d. %s" % [Enums.WEAPON_TYPE_NAMES[c.w.type], floori(tech), ("%s weapons open at %d." % [Enums.GRADE_NAMES[Tuning.GRADE_TECH_REQ.find(need)], need]) if need > 0 else "Every grade is open to you."]])
	return _e("Modes and gear grades", "mode", b, "THE CLIMB")


# --- Aether Faults ------------------------------------------------------------------------------------------

static func _faults(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("The gate on camp's north terrace opens a timed run: %d rooms taken from dungeons you have cleared, then a Warden, a boss you have beaten before. You have %s. A tier is as hard as the same level of Overload." % [Tuning.FAULT_ROOMS, FaultRun.clock(Tuning.fault_time())])
	b += B.table(["Rule", "How it works"], [
		["The meter", "Clearing rooms fills it; an Elite adds %s, a Super Elite %s, up to %s a room. Full, it opens the Warden's gate." % [B.pct(Tuning.FAULT_ELITE_METER), B.pct(Tuning.FAULT_SUPER_METER), B.pct(Tuning.FAULT_BONUS_CAP)]],
		["Falling", "costs time, not shards: %d s, then %d s, then %d s more" % [roundi(Tuning.FAULT_FALL_COST), roundi(Tuning.FAULT_FALL_COST * 2.0), roundi(Tuning.FAULT_FALL_COST * 3.0)]],
		["Out of time", "you may still finish and keep what drops, but your key stays where it is"],
		["Your Fault Key", "opens every tier up to its own. It is never used up."]])
	b += B.table(["Clock left at the end", "Key climbs", "Chests' worth of loot"], [
		["any", "1 tier", "1"], [B.pct(Tuning.FAULT_TIER_SHARES[0]) + " or more", "2 tiers", "2"], [B.pct(Tuning.FAULT_TIER_SHARES[1]) + " or more", "3 tiers", "3"]])
	b += B.h("What a Fault closed in time pays") + B.table(["Tier", "Pays"], [
		["Any", "one chip attempt of that tier"],
		["%d and up" % Tuning.AETHERFORGE_TIER, "one Faultglass as well, and every %dth such Fault a themed cache" % Tuning.FAULT_CACHE_EVERY],
		["%d and up" % Tuning.PURE_CUT_TIER, "a Pure Cut: the first for certain, then %s of the time" % B.pct(Tuning.PURE_CUT_CHANCE)]])
	b += _why([
		["Chip attempts", "They raise Delta chips, up to %s stronger each. No other place pays them." % B.pct(Tuning.CHIP_LEVEL_SHARE * Tuning.CHIP_LEVEL_TOP)],
		["Faultglass", "%d of them make a Mythic %s stronger. It never fails, and it works on armor too." % [Tuning.AETHERFORGE_COST, B.pct(Tuning.AETHERFORGE_BONUS)]],
		["Pure Cut", "It turns a poorly rolled Mythic into a perfect one, so any Mythic of the right family will do."],
		["Themed cache", "A Mythic %s, and you choose what kind. It is the surest way to the exact weapon or armor you want." % Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE]],
		["The Warden", "It drops its own boss material: farm Spire Cores or Bell Shards without the walk."]])
	b += B.h("Other ways to a better key") + B.table(["Way", "Key"], [
		["Clear a dungeon in Overload", "a tier for each Overload level"],
		["Clear a Distorted dungeon on Nightmare", "a third of its distortion points" if Tuning.FAULT_KEY_DISTORT == 3 else "its distortion points / %d" % Tuning.FAULT_KEY_DISTORT],
		["Beat the Wickgulper on Nightmare", "its depth's own Overload level"]])
	if p.overload_open:
		b += B.example(["Your key opens tier %d. %s" % [FaultRun.key_of(p), ("Best: tier %d in %s." % [p.fault_best, FaultRun.clock(p.fault_time)]) if p.fault_best > 0 else "None closed in time yet."],
			"Timed Faults of tier %d and up until your next themed cache: %d." % [Tuning.AETHERFORGE_TIER, FaultRun.to_next_cache(p)]])
	else:
		b += B.example(["The gate is asleep until the Zenith Sovereign falls on Nightmare."])
	return _e("Aether Faults", "hazard", b, "TIMED RUNS")


static func _weekly(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("One Fault a week is the same for everyone: the same rooms, the same enemies, the same Warden, whatever you have cleared. It turns over on Monday at 00:00 UTC. Open it from the Fault gate at any tier your key allows, as often as you like. Only the first close inside the clock pays the weekly reward.")
	b += _why([
		["%d extra chip attempts" % Tuning.WEEKLY_TRIES, "They are of the tier you closed, so do it at the highest tier you can finish in time."],
		["A Blightseed of your choice", "Seeds from bosses are a matter of luck and of type. This one is neither, though it can't be a %s. Take it at the Blightwell." % BlightSeeds.name_of(BlightSeeds.PRISM)],
		["A run code", "A few letters that hold your run. Copy it at the Fault gate or the records plaque and send it to a friend; Compare a code sets theirs beside yours. It catches typing mistakes, not cheating."]])
	b += B.p("Everything an ordinary Fault of that tier pays, it pays too. Your last %d weeks are kept at the records plaque." % FaultWeekly.KEEP)
	var best := FaultWeekly.best(p, FaultWeekly.now())
	b += B.example([("This week: tier %d in %s." % [int(best.tier), FaultRun.clock(float(best.time))]) if not best.is_empty() else ("This week's reward is still waiting." if p.overload_open else "It opens with the Aether Faults.")])
	return _e("The weekly Fault", "new", b, "ONCE A WEEK")


# --- Overload and Distorted ----------------------------------------------------------------------------------

## Overload (step 400): what a level does, from Difficulty's own formulas.
static func _overload(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Overload opens at the Mode Stone when the Zenith Sovereign falls on Nightmare. Pick a dungeon you have cleared and a level, then walk to it through its field. That one run is Nightmare with the level on top; the field and your mode stay as they are. There is no last level. You can start up to %d past your best clear in any dungeon." % Tuning.OVERLOAD_REACH)
	var rows := []
	for n in [1, 5, 10, 15, 20, 30, 50]:
		rows.append([str(n), B.mult(Difficulty.overload_hp_mult(n)), B.mult(Difficulty.overload_dmg_mult(n)), B.mult(Difficulty.overload_hazard_mult(n)),
			B.mult(Difficulty.overload_xp_mult(n)), B.mult(Difficulty.overload_shard_mult(n)), B.mult(Difficulty.overload_top_rarity_mult(n)), B.pct(Difficulty.overload_omega_chance(n))])
	b += B.table(["Level", "Enemy HP", "Damage", "Hazards", "XP", "Shards, gold", "Legendary, Mythic", "Omega"], rows)
	b += B.note("HP and damage come on top of Nightmare's own. Hazards take a share of your max HP, so theirs stops at %s. Warnings never get shorter. Omega is the chance that a drop worth it becomes one. Elites and Super Elites grow more common too, up to a limit." % B.mult(Tuning.OVERLOAD_HAZARD_CAP))
	b += _why([
		["A Mythic at levels %s" % _caches(), "The first clear of each dungeon at each level pays one, and a second floor counts as its own dungeon. They are the base of a top weapon."],
		["More Omega drops", "The best grade there is, from %s at level 1 up to %s." % [B.pct(Difficulty.overload_omega_chance(1)), B.pct(Tuning.OVERLOAD_OMEGA_CAP)]],
		["Shards and gold", "Delta chips, masterwork and rerolls eat both. This is the quickest way to earn them."],
		["Blightseeds", "Each level adds %s to a boss's chance of one, up to %s." % [_pct2(Tuning.SEED_OVERLOAD_STEP), B.pct(Tuning.SEED_CAP)]],
		["A better Fault Key", "Clearing level %d gives you a tier %d key at once: no need to climb the tiers below." % [Tuning.AETHERFORGE_TIER, Tuning.AETHERFORGE_TIER]]])
	b += B.note("Overload and a Distorted run can't be combined.")
	if p.overload_open:
		b += B.example(["Your best clear is Overload %d; you may start up to level %d." % [OverloadLadder.best_any(p), OverloadLadder.top_pick(p)]])
	return _e("Overload", "mode", b, "ENDLESS LADDER")


## Distorted dungeons (B13, B13b): every modifier and curse from Distortion's own tables.
static func _distorted(c: Dictionary) -> Dictionary:
	var cur: Enums.Mode = c.mode
	var b := B.p("The Distortion Engine in camp bends a dungeon you have already cleared, on Hard or higher. It rolls a few modifiers (at most one of each family) and player curses, and adds their points to the distortion value. You see the whole roll first, may reroll it once for %d carried shards, then arm it and walk to the dungeon through its field as usual. A Distorted run is not saved: quit and reload and the dungeon is normal again. Curses work only inside the dungeon and last the whole run." % Tuning.DISTORT_REROLL_SHARDS)
	b += B.table(["Mode"] + Enums.MODE_NAMES.map(func(n): return n), [
		["Modifiers"] + Tuning.DISTORT_MODS.map(func(v): return str(v) if v > 0 else "-"),
		["Curses"] + Tuning.DISTORT_CURSES.map(func(v): return str(v) if v > 0 else "-"),
		["Base points"] + Tuning.DISTORT_MODE_VALUE.map(func(v): return str(v) if v > 0 else "-")])
	b += B.table(["Reward", "Rule"], [
		["Shards, XP and gold", "+%s per point of distortion, from every enemy in the run" % B.pct(Tuning.DISTORT_REWARD_PER_POINT)],
		["Elites", "Elite and Super Elite odds %s (Elite surge doubles that)" % B.mult(Tuning.DISTORT_ELITE_BOOST)],
		["Aether Core", "the boss drops one of its dungeon's element: %s + %s per point, at most %s" % [B.pct(Tuning.DISTORT_CORE_BASE), B.pct(Tuning.DISTORT_CORE_PER_POINT), B.pct(Tuning.DISTORT_CORE_CAP)]],
		["Feats", "a Distorted clear of each dungeon is an ascendancy feat"]], true)
	b += B.table(["Dungeon", "Its Aether Core"], Distortion.DUNGEONS.keys().map(func(d): return [String(d).capitalize(), ElementTrees.NAMES[Distortion.DUNGEONS[d].element]]))
	b += _why([
		["Aether Cores", "Element trees can't be filled without them, and a finished one changes what your element does. Nothing else drops them."],
		["Ascendancy feats", "Each feat, like each Ordeal, is a point in your form's strongest tree, and points can't be bought."],
		["More Elites", "Elites drop better gear and pay more. With a build that can handle them this beats a plain run on the same mode."]])
	b += B.example([("On %s a roll has %d modifiers and %d curses; at the mode's %d base points alone rewards are %s and the core chance is %s." % [Enums.MODE_NAMES[cur], Tuning.DISTORT_MODS[cur], Tuning.DISTORT_CURSES[cur], Tuning.DISTORT_MODE_VALUE[cur],
		B.mult(1.0 + Tuning.DISTORT_REWARD_PER_POINT * Tuning.DISTORT_MODE_VALUE[cur]), B.pct(minf(Tuning.DISTORT_CORE_BASE + Tuning.DISTORT_CORE_PER_POINT * Tuning.DISTORT_MODE_VALUE[cur], Tuning.DISTORT_CORE_CAP))]) if Distortion.mode_ok(cur)
		else "On %s dungeons can't be distorted; switch to Hard or higher at the Mode Stone." % Enums.MODE_NAMES[cur]])
	return _e("Distorted dungeons", "mode", b, "MODIFIED RUNS")


static func _distort_rolls(_c: Dictionary) -> Dictionary:
	var mrows: Array = []
	for id in Distortion.MODS:
		var m: Dictionary = Distortion.MODS[id]
		mrows.append([m.name, String(m.family).capitalize(), "+%d" % int(m.value), m.line])
	var b := B.p("What a Distorted run can roll. Each adds its points to the run's distortion.")
	b += B.h("Modifiers") + B.table(["Modifier", "Family", "Points", "Effect"], mrows)
	var crows: Array = []
	for id in Distortion.CURSES:
		crows.append([Distortion.CURSES[id].name, "+%d" % int(Distortion.CURSES[id].value), Distortion.CURSES[id].line])
	b += B.h("Curses") + B.table(["Curse", "Points", "Effect"], crows)
	b += B.note("Hazard modifiers only roll in a dungeon with hazards, and boss twists only where the boss has them. Warnings never get shorter, and every modifier shows itself: a nameplate trait, the boss room's extra foe, or a line on the run panel.")
	return _e("Distortion modifiers", "mode", b, "MODIFIED RUNS")


# --- Second floors, the Deep, the Wager ----------------------------------------------------------------------

static func _floors(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("From Hard up, a region's last boss leaves a stair beside its portal. Below is a second floor with enemies %d levels higher, three puzzles and a Knellborn: a beast with a piece of a great bell grown into it. Each puzzle rings a chime, and three chimes open its door." % Tuning.KB_FLOOR_LEVELS)
	var rows: Array = []
	for d in RegionDef.all():
		if d.listed and d.lower != null:
			var kind := _knellborn_of(d.lower.records_id)
			rows.append([d.lower.name, "under " + (d.dungeon_name if d.dungeon_name != "" else DrownedSpire.NAME),
				kind + " ✓" if int(p.kills.get(Knellborn.kill_key(kind), 0)) > 0 else "not beaten yet", Records.line(p, d.lower.records_id)])
	b += B.table(["Floor", "Where", "Knellborn", "Your record"], rows)
	b += B.p("Watch for the Knell. The beast raises its bell and tolls %d times; break the shell round it before the last toll, or everyone loses a large share of their HP. Different statuses on it make the shell take more damage." % Tuning.KB_KNELL_TOLLS)
	b += _why([
		["Bell Shards", "Each one gives the weapon type you are holding as much tech as %d blows. Hold a weapon you want to level when you pick it up. Break the bell for a second shard." % Tuning.KB_SHARD_HITS],
		["Better odds each time", "Every Knellborn you have beaten may lend its voice to the others: a harder fight, and one more shard and one more drop for each voice."],
		["%s or better gear" % Enums.RARITY_NAMES[Enums.Rarity.EPIC], "For certain on the first clear of each floor."],
		["Blightseeds", "All four can drop them, and one of them carries the %s, which fits anything." % BlightSeeds.name_of(BlightSeeds.PRISM)],
		["The Whole Bell", "Beat all four and this trigger relic is yours. No other place gives it."],
		["Overload Mythics", "In Overload a second floor pays its own caches, beside the dungeon above it."],
		["New Fault Wardens", "A Knellborn you have beaten can guard a Fault, and pays Bell Shards there too."]])
	var beaten := Knellborn.KINDS.filter(func(k): return int(p.kills.get(Knellborn.kill_key(k), 0)) > 0).size()
	b += B.example(["Knellborn beaten: %d of %d." % [beaten, Knellborn.KINDS.size()]])
	return _e("Second floors", "map", b, "HARD AND UP")


static func _knellborn_of(floor_id: StringName) -> String:
	return String(FaultWardens.row(floor_id).kind)


static func _deep(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Under the Drowned Spire lies a dark mine. You go down behind the Glimmerwick, a lantern beetle, from the shaft in camp. Stay in its light: outside it the Hush settles on you and drains your HP. Hold the lampstead at the end of a cave and the road goes on. The cave falls quiet then, but past the lamps the Hush still drains you, at %s of its strength." % B.pct(Tuning.DEEP_HUSH_HELD))
	b += B.p("The Deep Chart shows the caves ahead. A trip costs glowmoss, more the deeper you go. The enemies climb one Overload level every %d depths, on top of your mode. At depth %d stands the Drowned Gate with the Lode Warden behind it; below that the Deep has no end." % [roundi(1.0 / float(Tuning.DEEP_DEPTH.overload)), DeepChart.LAST])
	var rows: Array = []
	for k in DeepChart.KINDS + [DeepChart.HAZARD, DeepChart.COLOSSUS]:
		rows.append([DeepChart.title(k), DeepChart.about(k)])
	b += B.table(["On the chart", "What it is"], rows)
	b += _why([
		["Deepglass", "Marrow, the lampwright at the foot of the shaft, trades it for a wider lamp, slower Hush and bigger packs. That is what lets you go deeper. Each depth pays %s more of it." % B.pct(Tuning.DEEP_DEPTH.glass)],
		["Chests on demand", "You pick the cave, so you can walk from cache to cache. Deep caves roll loot as Overload does, and that can start before you open Overload."],
		["Gear found nowhere else", "Two boards, two cores and three weapons with perks made for the dark. See Lantern Deep gear on the gear pages."],
		["Blightseeds", "The Lode Warden drops seeds for %s." % ", ".join(BlightSeeds.pool(&"lode_warden").map(func(t): return String(t).capitalize()))],
		["Fault Keys", "On Nightmare the Wickgulper, in one cave of every %dth depth below the Gate, drops a key worth its depth's Overload level." % DeepChart.COLOSSUS_EVERY],
		["A record", "Your deepest lampstead hangs on the records plaque in camp."]])
	b += B.note("Fall or leave early and you keep %s of the trip's deepglass." % B.pct(Tuning.DEEP_LOST_KEEP))
	var up: Array = []
	for id in DeepShop.UPGRADES:
		up.append([String(id).capitalize(), "%d of %d" % [DeepShop.rank(p, id), Tuning.DEEP_PRICES.size()], DeepShop.effect_text(p, id), ("%d deepglass" % DeepShop.price(p, id)) if DeepShop.price(p, id) > 0 else "best"])
	b += B.h("Marrow's upgrades") + B.table(["Upgrade", "Rank", "Now", "Next costs"], up)
	b += B.example([("Deepest lampstead held: %d. Glowmoss %d of %d, deepglass %d." % [p.deep_best, p.deep_moss, DeepShop.moss_cap(p), p.deepglass]) if p.deep_open else "Beat the Spire Leviathan, then go down the Lode Shaft behind its hall once: the shaft in camp opens after that."])
	return _e("The Lantern Deep", "evolve", b, "ENDLESS MINE")


static func _wager(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("An arena behind the table in camp. Clear a wave and its pay joins the pot. Then choose: cash out and keep it all, or take one of three burdens and fight on with the whole pot at risk. Fall in the middle of a wave and the pot is gone. You lose no shards and keep the XP.")
	b += B.table(["Rule", "Value"], [
		["A wave pays", "%d × the wave × (1 + your stakes) × the mode" % roundi(Tuning.WAGER_PAY)],
		["Stake of a burden", _slashed([0, 1, 2], func(i): return "%s +%s" % [String(WagerMods.SIZE_NAMES[i]).capitalize(), B.pct(Tuning.WAGER_STAKE[i])])],
		["Mode", _slashed(Enums.Mode.values(), func(m): return "%s %s" % [Enums.MODE_NAMES[m], B.mult(Tuning.WAGER_MODE_PAY[m])])],
		["Burdens carried", "%d at most; after that, the ones you have rank up" % Tuning.WAGER_SLOTS],
		["Your kit", "locked for the run, with %d disks to use. Favourite weapons still swap." % Tuning.WAGER_DISKS],
		["Harder each wave", "%d waves are worth one level of Overload" % roundi(Tuning.WAGER_WAVES_PER_LEVEL)]])
	b += B.h("Burdens") + B.table(["Burden", "Size", "What it does", "How to live with it"], WagerMods.ids().map(func(id):
		return [WagerMods.title(id), String(WagerMods.SIZE_NAMES[WagerMods.size_of(id)]).capitalize(), WagerMods.DATA[id].burden, WagerMods.DATA[id].out]))
	b += _why([
		["Wagermarks", "Nobody sells anything for them yet. They are kept, so none are wasted; for now the wager is about the wave you reach."],
		["XP without the walk", "A steady stream of enemies, and a fall costs you nothing but the pot."],
		["A yardstick", "Same arena, same start. If a change to your build is a good one, your best wave goes up."]])
	b += B.example([("Your best waves: %s. Wagermarks: %s." % [_slashed(Enums.Mode.values(), func(m): return "%s %d" % [Enums.MODE_NAMES[m], p.wager_best[m]]), commas(p.wagermarks)]) if p.wager_open() else "The table is asleep until the Zenith Sovereign falls once, on any mode."])
	return _e("The Long Wager", "gold", b, "ENDLESS WAVES")


# --- Chips and seeds ------------------------------------------------------------------------------------------

static func _chips(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Shops and drops stop at Gamma. Once the Aether Faults are open the Shardkeeper turns %d copies of a Gamma chip and %s shards into a Delta one. A Delta chip then takes up to %d levels, each worth %s more of its number." % [Tuning.CHIP_UPGRADE_DUPES, commas(Tuning.CHIP_UPGRADE_SHARDS[2]), Tuning.CHIP_LEVEL_TOP, B.pct(Tuning.CHIP_LEVEL_SHARE)])
	b += B.p("A level is a try, paid for with a chip attempt from a Fault you closed in time. The attempt remembers its tier: the higher the tier, the better the odds. A failed try costs the attempt, never the chip or a level.")
	var tiers := [1, 2, 4, 6, 8, 10]
	var rows: Array = []
	for lv in range(1, Tuning.CHIP_LEVEL_TOP + 1):
		rows.append(["To level %d" % lv] + tiers.map(func(t): return B.pct(ChipLevels.chance(lv, t)) if ChipLevels.chance(lv, t) > 0.0 else "-"))
	b += B.table(["Chance"] + tiers.map(func(t): return "Tier %d" % t), rows)
	b += B.p("From twice the level you want, more tier adds nothing: spend low attempts on low levels.")
	b += B.h("Special sockets") + B.table(["Socket", "What it does"], Tuning.SOCKET_MODS.keys().map(func(id): return [SocketMods.display_name(id), SocketMods.describe(id)]))
	b += B.p("A dropped %s piece has one %s of the time, %s %s. It stays with the piece, so move your best chip into it." % [Enums.GRADE_NAMES[Enums.Grade.ZETA], B.pct(Tuning.SOCKET_MOD_CHANCE[Enums.Grade.ZETA]), Enums.GRADE_NAMES[Enums.Grade.OMEGA], B.pct(Tuning.SOCKET_MOD_CHANCE[Enums.Grade.OMEGA])])
	b += _why([
		["Delta chips", "Chips move between gear for free. A better weapon never makes a good chip worthless, so shards spent here are never lost."],
		["Chip levels", "Level %d is %s on top of Delta. It counts in every socket, on armor as well." % [Tuning.CHIP_LEVEL_TOP, B.pct(Tuning.CHIP_LEVEL_SHARE * Tuning.CHIP_LEVEL_TOP)]]])
	b += B.example(["Delta chips you own: %d. Chip attempts: %d." % [ChipLevels.refs(p).size(), ChipLevels.total(p)]])
	return _e("Delta chips and chip levels", "chip", b, "CHIPS")


static func _seeds(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("A Blightseed is one try at ascending a piece of its own type. Bosses of level %d and up drop them from Hard on. The outcomes and the powers are on the page Blightwell: ascending." % Tuning.SEED_MIN_LEVEL)
	b += B.table(["Mode", "Chance per boss"], Enums.Mode.values().filter(func(m): return Tuning.SEED_CHANCE[m] > 0.0).map(func(m): return [Enums.MODE_NAMES[m], B.pct(Tuning.SEED_CHANCE[m])])
		+ [["Overload", "+%s a level, up to %s" % [_pct2(Tuning.SEED_OVERLOAD_STEP), B.pct(Tuning.SEED_CAP)]]])
	b += B.table(["Seed", "Fits", "Dropped by", "You have"], BlightSeeds.TYPES.map(func(t):
		return [BlightSeeds.name_of(t), "any piece" if t == BlightSeeds.PRISM else ("armor" if t == &"armor" else "%s weapons" % String(t).capitalize()),
			", ".join(BlightSeeds.sources(t).map(func(x): return String(x).capitalize())), str(BlightSeeds.count(p, t))]))
	b += B.p("Wrong type? The Blightwell takes any %d seeds for one you choose. A %s can't be traded for." % [Tuning.SEED_TRADE, BlightSeeds.name_of(BlightSeeds.PRISM)])
	b += _why([["An ascended piece", "A power no drop, chip or tree can give, and a name of its own. It is the last step because it ends all Forge work on the piece."],
		["A reforge or a twist", "Even a seed that doesn't ascend can reroll every affix, or raise one toward its top while another falls."]])
	var g: GearItem = p.equipment.weapon
	if g != null:
		var o := Ascension.odds(g)
		b += B.example([("%s is ascended already." % g.full_name()) if g.is_ascended() else "%s takes a %s: %s to ascend, %s to shatter, each try." % [g.full_name(), BlightSeeds.name_of(Ascension.seed_type(g)), B.pct(o.ascend), B.pct(o.shatter)]])
	return _e("Blightseeds", "corrupt", b, "ASCENDING")


# --- Between runs -----------------------------------------------------------------------------------------------

static func _between(c: Dictionary) -> Dictionary:
	var p: PlayerProgress = c.p
	var b := B.p("Small things that pay for what you do anyway.")
	b += B.table(["Thing", "How it works", WHY], [
		["Job board", "%d jobs at a time in camp: hunts, bosses, sieges. Collect a finished one and the next goes up. One free swap for each dungeon clear." % Jobs.SLOTS,
			"Banked shards, more with every mode you open, now %s. Every %dth job adds a targeted chest, and some bring a coat." % [B.mult(float(Jobs.tier(p))), Jobs.CHEST_EVERY]],
		["Ledger of goals", "The Shardkeeper's list. Harder goals show up as you go.", "Relics, respec stones and chests you can't buy."],
		["Boss uniques", "A small chance from every boss, better after each miss.", "Relics for the second slot. Many builds start from one; the list is on the Boss uniques page."],
		["Schematics", "Found at lab terminals and in secrets of the Aetherworks. The Forge makes one for %d Lab Scrap and %s shards." % [Tuning.SCHEMATIC_COST.scrap, commas(Tuning.SCHEMATIC_COST.shards)],
			"Armor with a perk you choose, always %s. Your best source of a sure perk until Mythics drop." % Enums.GRADE_NAMES[Tuning.SCHEMATIC_GRADE]],
		["Records", "Best times and ranks on the plaque in camp, S to D. Each harder mode allows %s more time." % B.pct(Records.MODE_SLACK - 1.0), "Bragging rights, and a clear sign that a build got faster."],
		["Trophies", "Each boss you beat can stand on the plinth in camp; regions hang their banners.", "Looks only."],
		["Bestiary", "Kills open three pages of lore for each kind.", "Looks only, though studying a kind at a lab terminal makes you hit it harder for good."]])
	b += B.example(["Jobs collected: %d. Boss uniques: %d of %d. Bosses beaten: %d of %d. Schematics: %d of %d." % [int(p.kills.get(Jobs.DONE, 0)), _uniques_found(p), _uniques_all(),
		Trophies.count(p), Trophies.BOSSES.size(), Schematics.known_ids(p).size(), Schematics.ids().size()]])
	return _e("Between runs", "stats", b, "STEADY PAY")


static func _uniques_all() -> int:
	return BossUniques.bosses().reduce(func(n, boss): return n + BossUniques.of_boss(boss).size(), 0)


static func _uniques_found(p: PlayerProgress) -> int:
	return BossUniques.bosses().reduce(func(n, boss): return n + BossUniques.of_boss(boss).filter(func(r): return p.relics_found.has(r.id)).size(), 0)
