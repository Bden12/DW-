class_name Encounter
extends RefCounted
## Encounter recipes (GDD 17 G, step 41): fights authored as data, not code. A recipe names its
## kinds (each has a role, and the role a cost), how they arrive (wave entries in AmbushRoom's
## format: {kind, count, style, at, variant, affinity}), an optional commander, an optional forced
## affinity, and extras that Hard adds while the budget allows.
##
## Budget: a recipe is authored for Normal, every wave at most BUDGET[Normal] (≈ 11) points. On Hard
## and up each wave grows by the budgets' ratio (11 → 15): extras are added in turn while the wave
## still fits, so a small fight stays small and a big one gets one or two more bodies.
## Costs (GDD 17 G): swarm 0.5, skirmisher or emerger 1, ranged, caster or mimic 1.5, brute or
## support 2, commander 3, underling 1.5 (the Warden or Mender every commander brings, step 67);
## an Elite counts three times.
##
## Recipes and where region 1 uses them (SaltmereFlats, DrownedSpire):
##   warband        Warcaller + its underling + 3 Gristlehops + Rustcarapace + Stormwing  last field pack; Ambush C
##                  (step 67: one Stormwing fewer, to pay for the underling: 11 points)
##   burrow_ambush  4 Siltmaws come up under you, then a Gristlehop drops   field event; Spire path 1
##   swarm          a Gullrake flock and a Hexlantern warding it            the chasm bridge
##   kill_zone      3 Reedlashes and a Mirebulb, mire round them            the marsh crossing
##   treasure_trap  a Tidepot among real urns; 2 Siltmaws when it wakes     the Spire's dead end
##   colour_pack    a whole pack in one affinity (one of three line-ups)    random field event
##                  or, 35% of the time, a clash of two colours whose fields react (GDD 17 H)
## plus the smaller field fights (skirmish, crossfire, guard), the Elite event, the rockslide, the
## lake's trip zone and the pass. "commander": "roll" (also the Elite pack and the colour pack since
## step 67; swarm, burrow_ambush and treasure_trap stay "never") puts a Warcaller at the head of the first
## wave Tuning.COMMANDER_CHANCE of the time (ambush waves and events, GDD 17 C).
##
## Step 45 (C): every fight about 30% bigger than step 41's (rounded, at least one more body), the
## budget with it (8 → 11). Per-spawn variant odds are unchanged, so Rares and Elites rise with
## the crowd; the Elite-led pack grew the same. Attack tokens (EnemyProfiles) still cap how many
## strike at once, so a bigger crowd means more to manage, not more simultaneous hits.

const ROLES := {
	"Gristlehop": "skirmisher", "Rustcarapace": "brute", "Mirebulb": "caster", "Stormwing": "ranged",
	"Hexlantern": "support", "Warcaller": "commander", "Siltmaw": "emerger",
	"Brinecrab Sentinel": "brute", "Gullrake": "swarm", "Tidepot": "mimic", "Reedlash": "ranged",
	"Warden": "underling", "Mender": "underling",
	"Gloomtoad": "brute", "Leechling": "swarm",   # step 127: new kinds (region 2)
	"Sporewing": "ranged", "Hollowstump": "mimic", "Bogmarshal": "commander",   # step 125: evolved kinds (region 2)
}
const COST := {
	"swarm": 0.5, "skirmisher": 1.0, "emerger": 1.0, "ranged": 1.5, "caster": 1.5, "mimic": 1.5,
	"brute": 2.0, "support": 2.0, "commander": 3.0, "underling": 1.5,
}
const ELITE_MULT := 3.0
## Points a wave may cost, by mode (Normal, Hard, Very Hard).
const BUDGET := [11.0, 15.0, 17.0]

const RECIPES := {
	"warband": {"name": "Warband", "commander": "always",
		"waves": [[{"kind": "Warcaller", "count": 1, "variant": Enums.Variant.NORMAL},
			{"kind": "Gristlehop", "count": 3}, {"kind": "Rustcarapace", "count": 1},
			{"kind": "Stormwing", "count": 1}]],
		"extras": ["Gristlehop", "Mirebulb"]},
	"burrow_ambush": {"name": "Burrow ambush", "commander": "never",
		"waves": [[{"kind": "Siltmaw", "count": 4, "style": "burrow"}],
			[{"kind": "Gristlehop", "count": 1}]],
		"extras": ["Siltmaw", "Gristlehop"]},
	"swarm": {"name": "Swarm", "commander": "never",
		"waves": [[{"kind": "Gullrake", "count": 7}, {"kind": "Hexlantern", "count": 1}]],
		"extras": ["Gullrake", "Gullrake", "Stormwing"]},
	"kill_zone": {"name": "Kill zone", "commander": "never", "hazard": "mire",
		"waves": [[{"kind": "Reedlash", "count": 3}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Mirebulb", "Reedlash"]},
	"treasure_trap": {"name": "Treasure trap", "commander": "never", "mimic": "Tidepot",
		"waves": [[{"kind": "Siltmaw", "count": 2, "style": "burrow"}]],
		"extras": ["Siltmaw"]},
	"colour_pack": {"name": "Colour pack", "commander": "roll", "affinity": "pack", "clash_chance": 0.35,
		"pools": [
			[[{"kind": "Gristlehop", "count": 3}, {"kind": "Rustcarapace", "count": 1}, {"kind": "Mirebulb", "count": 1}]],
			[[{"kind": "Siltmaw", "count": 1}, {"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1},
				{"kind": "Hexlantern", "count": 1}]],
			[[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Stormwing", "count": 1}, {"kind": "Gristlehop", "count": 3}]],
		],
		"extras": ["Gristlehop", "Mirebulb"]},
	# The smaller field fights, so no two in a row ask the same question.
	"skirmish": {"name": "Skirmish", "commander": "roll",
		"waves": [[{"kind": "Gristlehop", "count": 3}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Gristlehop"]},
	"crossfire": {"name": "Crossfire", "commander": "roll",
		"waves": [[{"kind": "Rustcarapace", "count": 1}, {"kind": "Stormwing", "count": 2}, {"kind": "Mirebulb", "count": 1}]],
		"extras": ["Stormwing", "Gristlehop"]},
	"guard": {"name": "Guard", "commander": "roll",
		"waves": [[{"kind": "Brinecrab Sentinel", "count": 1}, {"kind": "Gristlehop", "count": 2},
			{"kind": "Stormwing", "count": 1}]],
		"extras": ["Gristlehop", "Stormwing"]},
	"elite": {"name": "Elite pack", "commander": "roll",
		"waves": [[{"kind": "Rustcarapace", "count": 1, "variant": Enums.Variant.ELITE},
			{"kind": "Gristlehop", "count": 3}]],
		"extras": ["Gristlehop"]},
	"rockslide": {"name": "Rockslide", "commander": "roll",
		"waves": [[{"kind": "Gristlehop", "count": 2}, {"kind": "Stormwing", "count": 1}],
			[{"kind": "Gristlehop", "count": 2}, {"kind": "Gullrake", "count": 3}]],
		"extras": ["Gristlehop", "Stormwing"]},
	"rise": {"name": "Rising", "commander": "never",
		"waves": [[{"kind": "Mirebulb", "count": 2, "style": "rise"}, {"kind": "Gristlehop", "count": 2, "style": "burrow"}]],
		"extras": ["Siltmaw"]},
	"pass": {"name": "Pass ambush", "commander": "roll",
		"waves": [[{"kind": "Stormwing", "count": 2}, {"kind": "Gristlehop", "count": 2}]],
		"extras": ["Gristlehop", "Gullrake"]},
}


static func role(kind: String) -> String:
	return ROLES.get(kind, "skirmisher")


static func cost_of(kind: String, variant: int = Enums.Variant.NORMAL) -> float:
	var c: float = COST[role(kind)]
	return c * (ELITE_MULT if variant == Enums.Variant.ELITE else 1.0)


static func wave_cost(wave: Array) -> float:
	var total := 0.0
	for entry in wave:
		total += cost_of(entry.kind, entry.get("variant", Enums.Variant.NORMAL)) * int(entry.get("count", 1))
	return total


static func budget(mode: int) -> float:
	return BUDGET[clampi(mode, 0, BUDGET.size() - 1)]


## A recipe's waves for one fight: a deep copy, a line-up picked from its pools, a commander
## rolled (or always there), its forced colour put on every entry, grown for Hard.
static func waves(id: String, rng: RandomNumberGenerator, mode: int,
		weights: Array = Tuning.AFFINITY_WEIGHTS.saltmere) -> Array:
	var r: Dictionary = RECIPES[id]
	var src: Array = r.waves if r.has("waves") else r.pools[rng.randi_range(0, r.pools.size() - 1)]
	var out: Array = []
	for w in src:
		var copy: Array = []
		for entry in w:
			copy.append((entry as Dictionary).duplicate())
		out.append(copy)
	var led: bool = r.get("commander", "never") == "always"
	var rolled := false
	if r.get("commander", "never") == "roll" and rng.randf() < Tuning.COMMANDER_CHANCE:
		out[0].push_front({"kind": "Warcaller", "count": 1, "variant": Enums.Variant.NORMAL})
		led = true
		rolled = true
	if led:   # step 67: every commander comes with one underling, right behind it in the wave
		add_underling(out[0], rng)
	if rolled:
		trim_to_budget(out[0], mode)
	out = fill(out, mode, r.get("extras", []))
	if r.get("affinity", "") == "pack":
		# Now and then a clash (GDD 17 H): two colours whose fields react, taking turns down the
		# line-up, so their pools meet and flash over (fire + poison) or boil off (fire + frost).
		if rng.randf() < float(r.get("clash_chance", 0.0)):
			var pair: Array = CLASHES[rng.randi_range(0, CLASHES.size() - 1)]
			var i := 0
			for w in out:
				for entry in w:
					entry["affinity"] = pair[i % 2]
					i += 1
			return out
		var k := Affinity.pick(rng, weights)
		for w in out:
			for entry in w:
				entry["affinity"] = k
	return out


## Two colours whose fields react (GroupTactics.REACTIONS): a colour pack's clash.
const CLASHES := [[Affinity.Kind.EMBER, Affinity.Kind.VENOM], [Affinity.Kind.EMBER, Affinity.Kind.FROST]]


## Grows each wave for Hard and up: extras in turn while the wave stays within its own cost ×
## the budgets' ratio. Boss and mini-boss waves (an entry pinned with "at" and a fixed variant)
## are left alone.
static func fill(src: Array, mode: int, extras: Array) -> Array:
	if mode <= Enums.Mode.NORMAL or extras.is_empty():
		return src
	var ratio := budget(mode) / budget(Enums.Mode.NORMAL)
	var out: Array = []
	var next := 0
	for w in src:
		var copy: Array = (w as Array).duplicate()
		if copy.any(func(e): return e.has("at") and e.get("variant", -1) == Enums.Variant.NORMAL):
			out.append(copy)
			continue
		var target := wave_cost(copy) * ratio
		var cost := wave_cost(copy)
		var added := true
		while added:   # the next extra in turn that still fits; stop when none does
			added = false
			for k in extras.size():
				var kind: String = extras[(next + k) % extras.size()]
				if cost + cost_of(kind) <= target + 0.01:
					copy.append({"kind": kind, "count": 1})
					cost += cost_of(kind)
					next += k + 1
					added = true
					break
		out.append(copy)
	return out


## Puts one underling right behind the wave's Warcaller (none if it has no Warcaller or already has one).
static func add_underling(wave: Array, rng: RandomNumberGenerator) -> void:
	var at := -1
	for i in wave.size():
		if EnemyProfiles.is_commander(wave[i].kind):
			at = i + 1
		elif role(wave[i].kind) == "underling":
			return
	if at >= 0:
		wave.insert(at, {"kind": underling(rng), "count": 1, "variant": Enums.Variant.NORMAL})


## A rolled commander and its underling ride on a recipe authored without them (4.5 points): the
## filler at the back of the wave gives way until it fits the budget (the Elite pack loses its
## Gristlehops; Elites and pinned entries stay).
static func trim_to_budget(wave: Array, mode: int) -> void:
	while wave_cost(wave) > budget(mode) + 0.5:
		var at := -1
		for i in wave.size():
			var e: Dictionary = wave[i]
			if not EnemyProfiles.is_commander(e.kind) and role(e.kind) != "underling" and not e.has("at") \
					and e.get("variant", Enums.Variant.NORMAL) == Enums.Variant.NORMAL:
				at = i
		if at < 0:
			return
		if int(wave[at].get("count", 1)) > 1:
			wave[at].count = int(wave[at].count) - 1
		else:
			wave.remove_at(at)


## The underling a commander brings: a Warden or a Mender by Tuning.UNDERLING_ODDS.
static func underling(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in Tuning.UNDERLING_ODDS:
		total += float(Tuning.UNDERLING_ODDS[k])
	var roll := rng.randf() * total
	for k in Tuning.UNDERLING_ODDS:
		roll -= float(Tuning.UNDERLING_ODDS[k])
		if roll <= 0.0:
			return k
	return "Warden"


## A field pack's line-up: the first wave flattened to kind names (the commander, if any, is
## left to FieldArea._pack, which stands it off the squad). Returns {kinds, commander, affinity,
## variants}.
static func pack(id: String, rng: RandomNumberGenerator, mode: int,
		weights: Array = Tuning.AFFINITY_WEIGHTS.saltmere) -> Dictionary:
	var w: Array = waves(id, rng, mode, weights)[0]
	var kinds: Array = []
	var variants: Array = []
	var lead := false
	var under := ""
	var aff := -1
	for entry in w:
		if EnemyProfiles.is_commander(entry.kind):
			lead = true
			continue
		if role(entry.kind) == "underling":
			under = entry.kind
			continue
		for _i in int(entry.get("count", 1)):
			kinds.append(entry.kind)
			variants.append(entry.get("variant", -1))
		aff = entry.get("affinity", aff)
	return {"kinds": kinds, "commander": lead, "underling": under, "affinity": aff, "variants": variants}
