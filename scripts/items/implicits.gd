class_name Implicits
extends RefCounted
## Step 405 (docs/PLAN-top-tier.md, GDD 11): implicits, the powers above perks. Full corruption's Ascend puts one on a
## piece at full strength (`GearItem.implicit`) and names it; a Mythic drop rolls one at `Tuning.UNIQUE_STRENGTH`
## (`GearItem.unique`). One table serves both. Each is plain BuildEvents rules, source `SOURCE`, never raw stats.
## Numbers: `Tuning.IMPLICITS`. The id is saved; an id this build doesn't know loads as none.

const SOURCE := &"implicit"
## GDD 11 "Mythic names": what an ascended weapon's family is called.
const MYTHIC_NAMES := {
	"Longblade": "Oathblade", "Twinblades": "Sister Fangs", "Greatblade": "Mountainsplitter",
	"Double-Head Axe": "Twinmaw Cleaver", "Honed Axe": "Bloodmoon Edge", "Thin Axe": "Reedreaper",
	"Handcannon": "Thunderfist", "Rifle": "Farsight", "Scattergun": "Hailstorm",
	"Spear": "Heavenpin", "Rapier": "Whisperthorn", "Lance": "Sunderlance",
	"Warhammer": "Worldanvil", "Mace": "Penitent Star", "Flail": "Comet Chain",
	"Launcher": "Dawnbreaker", "Lobber": "Hailmother", "Burner": "Pyre Breath",
	"Gauntlets": "Titangrip", "Talons": "Nightrake", "Breakers": "Mountainfist",
	"Staff": "Hollow Moon", "Wand": "Wandering Star",
}


static func has(id: StringName) -> bool:
	return Tuning.IMPLICITS.has(id)


## Whether a saved id fits this piece as its implicit (or, with `as_unique`, as its Mythic unique).
static func valid(g: GearItem, id: StringName, as_unique: bool = false) -> bool:
	if not has(id):
		return false
	var d: Dictionary = Tuning.IMPLICITS[id]
	if d.slot != ("weapon" if g.is_weapon() else "armor"):
		return false
	return not d.get("prime", false) or (g.prime and not as_unique)


## What an Ascend can roll on `g`: its slot's implicits, plus the Prime ones at +10, never the unique it already has.
static func pool(g: GearItem) -> Array:
	var top := g.prime_level >= Tuning.PRIME_MAX_LEVEL
	return Tuning.IMPLICITS.keys().filter(func(id): return valid(g, id) and id != g.unique and (top or not Tuning.IMPLICITS[id].get("prime", false)))


static func roll(rng: RandomNumberGenerator, g: GearItem) -> StringName:
	var p := pool(g)
	return p[rng.randi() % p.size()]


static func roll_unique(rng: RandomNumberGenerator, g: GearItem) -> StringName:
	var p := Tuning.IMPLICITS.keys().filter(func(id): return valid(g, id, true))
	return p[rng.randi() % p.size()]


## "the Stormcaller".
static func epithet(id: StringName) -> String:
	return Tuning.IMPLICITS[id].name if has(id) else ""


## The rule text with its numbers at strength `k` (1.0 ascended, Tuning.UNIQUE_STRENGTH as a unique).
static func describe(id: StringName, k: float = 1.0) -> String:
	if not has(id):
		return ""
	var d: Dictionary = Tuning.IMPLICITS[id]
	var vals: Array = d.get("v", []).map(func(v): return "%s%%" % String.num(snappedf(float(v) * k * 100.0, 0.1), 1).trim_suffix(".0"))
	return String(d.text).format(vals)


## The BuildEvents rules of `id` at strength `k`. Every number that scales is in the entry's `v`, in order.
static func rules(id: StringName, k: float = 1.0) -> Array:
	if not has(id):
		return []
	var S := Enums.Status
	var v: Array = Tuning.IMPLICITS[id].get("v", []).map(func(x): return float(x) * k)
	var out: Array = []
	match id:
		&"stormcaller":
			out = [{"trigger": "hit", "every": 5, "conds": [{"k": "unblocked"}],
				"effect": {"kind": "arc", "v": v[0], "jumps": 2, "radius": 7.0}}]
		&"bloodletter":
			out = [{"trigger": "crit", "chance": v[0], "effect": {"kind": "apply_status", "status": S.BLEED}},
				{"mod": BuildEvents.MOD_STATUS_DMG, "status": S.BLEED, "v": v[1]}]
		&"unbroken":
			out = [{"trigger": "taken", "chance": 0.35, "conds": [{"k": "hp_below", "v": 0.35}],
				"effect": {"kind": "barrier", "v": v[0]}}]
		&"quaking":
			out = [{"trigger": "finisher", "effect": {"kind": "nova", "at": "enemy", "radius": 3.5, "mult": v[0]}},
				{"trigger": "finisher", "chance": v[1], "effect": {"kind": "nova", "at": "enemy", "radius": 3.5, "status": S.NUMB}}]
		&"hungering":
			out = [{"trigger": "kill", "effect": {"kind": "heal", "v": v[0]}}]
		&"swift":
			out = [{"trigger": "finisher", "chance": v[0], "effect": {"kind": "buff_self", "status": S.HASTENED, "secs": 3.0}}]
		&"echoing":
			out = [{"trigger": "crit", "effect": {"kind": "extra_strike", "v": v[0]}}]
		&"piercing":
			out = [{"mod": BuildEvents.MOD_HIT_DMG, "v": v[0], "conds": [{"k": "enemy_has", "status": S.EXPOSED}]}]
		&"searing":
			out = [{"trigger": "hit", "chance": v[0], "effect": {"kind": "apply_status", "status": S.BURN}},
				{"trigger": "finisher", "chance": v[1], "conds": [{"k": "enemy_has", "status": S.BURN}],
					"effect": {"kind": "detonate", "status": S.BURN}}]
		&"unmoved":
			out = [{"mod": BuildEvents.MOD_GUARD, "v": v[0]}]
		&"thorned":
			out = [{"trigger": "taken", "effect": {"kind": "reflect", "v": v[0]}}]
		&"wakeful":
			out = [{"trigger": "parry", "effect": {"kind": "mp", "v": v[0]}}]
		&"sheltered":
			out = [{"trigger": "disk", "effect": {"kind": "barrier", "v": v[0]}}]
	for r in out:
		r["source"] = SOURCE
		if r.has("trigger"):
			r["trigger"] = StringName(r.trigger)
	return out


## Every rule the worn pieces give.
static func rules_for(pieces: Array) -> Array:
	var out: Array = []
	for g in pieces:
		if g != null:
			out.append_array(rules((g as GearItem).implicit))
			out.append_array(rules((g as GearItem).unique, Tuning.UNIQUE_STRENGTH))
	return out


## "Every Nth attack" of the Prime effects: the Awakened make it sooner.
static func prime_every(g: GearItem) -> int:
	return Tuning.AWAKENED_EVERY_N if g != null and g.implicit == &"awakened" else Tuning.PRIME_EVERY_N
