class_name Distortion
extends RefCounted
## A Distorted dungeon run (GDD 22 "Distorted dungeons", plan row B13). The camp's Distortion Engine
## rolls one for a dungeon you have cleared, on Hard or higher: a few modifiers (at most one per
## family), one or two player curses, and a distortion value that sets the rewards. You see the roll
## before you commit and may reroll it once for shards. The engine only arms it: you still walk to
## the dungeon through its field, and the dungeon is built distorted (the field keeps story mode).
##
## Not saved: quitting and reloading gives a normal run. Curses last the whole run (never lifted
## mid-run) and only while you are inside the dungeon.
##
## Each modifier is a row in MODS, so later steps only add rows and a hook (B13b did: boss twists,
## hazard spread and mixing, darkness, reshuffled waves, a roaming Rampager, the lasting Weaken). Every modifier has a readable cue: a trait on the
## nameplate, the boss room's extra foe, an event at every spot, or the run panel's line.

## Modifier families: a roll takes at most one of each.
const FAMILIES: Array[StringName] = [&"empower", &"spawns", &"hazards", &"events", &"boss"]

## id -> {family, name, line, value, optional trait / needs}. `needs` names a dungeon feature
## (DUNGEONS) the modifier works on; a dungeon without it never rolls it.
const MODS := {
	&"hastened": {"family": &"empower", "name": "Hastened packs", "value": 3,
		"line": "Every enemy is Hasted: quicker steps and wind-ups.", "trait": EliteTraits.Trait.HASTED},
	&"shielded": {"family": &"empower", "name": "Shielded packs", "value": 2,
		"line": "Every enemy carries a shield that halves damage until it breaks.", "trait": EliteTraits.Trait.SHIELDED},
	&"volatile": {"family": &"empower", "name": "Volatile packs", "value": 2,
		"line": "Every enemy bursts a second after it falls: step away.", "trait": EliteTraits.Trait.VOLATILE},
	&"warded": {"family": &"empower", "name": "Warded packs", "value": 2,
		"line": "Every enemy resists the elements.", "trait": EliteTraits.Trait.WARDED},
	&"elite_surge": {"family": &"spawns", "name": "Elite surge", "value": 2,
		"line": "Elite and Super Elite odds doubled again."},
	&"elite_leads": {"family": &"spawns", "name": "Elite vanguard", "value": 2,
		"line": "An Elite leads every ambush wave."},
	&"roaming_rampager": {"family": &"spawns", "name": "Roaming Rampager", "value": 3,
		"line": "A Rampager prowls the dungeon, tearing into whatever it meets."},
	&"quick_hazards": {"family": &"hazards", "name": "Restless floor", "value": 1, "needs": &"hazards",
		"line": "Floor hazards rest a third less between pulses. Their warnings stay as long."},
	&"hazard_spread": {"family": &"hazards", "name": "Creeping floor", "value": 2, "needs": &"hazards",
		"line": "Corridor hazards grow a copy next door now and then. Every copy warns like the first."},
	&"hazard_mix": {"family": &"hazards", "name": "Borrowed floor", "value": 2, "needs": &"hazards",
		"line": "Another dungeon's hazards are mixed into the corridors."},
	&"darkness": {"family": &"events", "name": "Lanternlight", "value": 2,
		"line": "The dungeon is dark: you see by your lantern's reach. Warnings still glow red."},
	&"reshuffle": {"family": &"events", "name": "Shuffled halls", "value": 1,
		"line": "The rooms' waves are dealt between rooms again: no room is what it was."},
	&"event_every_spot": {"family": &"events", "name": "Restless halls", "value": 1, "needs": &"events",
		"line": "Something happens at every event spot."},
	&"boss_super": {"family": &"boss", "name": "Champion's court", "value": 3,
		"line": "A Super Elite waits in the boss room."},
	&"boss_guard": {"family": &"boss", "name": "Honour guard", "value": 2,
		"line": "Two Elites guard the boss."},
	&"boss_phase2": {"family": &"boss", "name": "Roused boss", "value": 3, "needs": &"boss_twists",
		"line": "The boss starts in its second phase, its arena already changed."},
	&"boss_borrow": {"family": &"boss", "name": "Borrowed fury", "value": 2, "needs": &"boss_twists",
		"line": "The boss starts with a move from a later phase. Its tell is the same."},
}

## Player curses: fixed for the run, priced into the reward. None switches off a build type
## (GDD 22 rule): no reflect, no "can't leech", no "spells cost double".
const CURSES := {
	&"frail_mending": {"name": "Frail mending", "value": 2, "line": "Healing on you is 25% weaker."},
	&"blood_disks": {"name": "Blood price", "value": 1, "line": "Each disk costs 5% of your max HP."},
	&"thin_guard": {"name": "Thin guard", "value": 2, "line": "Your guard lets 45% through, not 30%."},
	&"dim_mind": {"name": "Dim mind", "value": 1, "line": "Your MP comes back half as fast."},
	&"lasting_weaken": {"name": "Lingering weakness", "value": 2,
		"line": "A trace of Weaken never leaves you: no cure or rest clears it (-8% damage dealt)."},
}
## What each curse does (PlayerController reads these through `curse_value`).
const HEAL_MULT := 0.75
const DISK_HP_COST := 0.05
const GUARD_THROUGH := 0.45
const MP_REGEN_MULT := 0.5
## B13b: the Weaken residue's damage multiplier lives in Tuning.

## What each dungeon offers the roll, and its boss's Aether Core element. `boss_twists`: the boss
## can start in phase 2 or borrow a move (the Spire Leviathan, the Gloam Matriarch).
## `mix`: the hazard kinds another dungeon's Borrowed floor drops in (this dungeon's own set).
const DUNGEONS := {
	&"drowned_spire": {"hazards": true, "events": false, "boss_twists": true, "element": Enums.Element.WATER,
		"mix": [FloorHazard.Kind.SHOCK, FloorHazard.Kind.GEYSER, FloorHazard.Kind.MIRE]},
	&"blightroot_hollow": {"hazards": true, "events": true, "boss_twists": true, "element": Enums.Element.DARK,
		"mix": [FloorHazard.Kind.POISON, FloorHazard.Kind.TOXIC, FloorHazard.Kind.ROOTS]},
	# Step 233 (R3-13): the Crucible. Events and the boss twist come with R3-14 and R3-16.
	&"crucible": {"hazards": true, "events": false, "boss_twists": false, "element": Enums.Element.THUNDER,
		"mix": [FloorHazard.Kind.SHOCK, FloorHazard.Kind.COOLANT, FloorHazard.Kind.CONVEYOR]},
}

var dungeon_id: StringName
## The second floor it went on to (step 452, `for_floor`), &"" in the dungeon itself. The roll stays the dungeon's: its Aether Core, its own hazards.
var floor_id: StringName = &""
var mode: Enums.Mode = Enums.Mode.HARD
var mods: Array[StringName] = []
var curses: Array[StringName] = []
var rerolled := false


## Whether `mode` may be distorted at all (Hard or higher).
static func mode_ok(m: Enums.Mode) -> bool:
	return m >= Enums.Mode.HARD


## How many modifiers and curses a roll on `m` gets.
static func mod_count(m: Enums.Mode) -> int:
	return Tuning.DISTORT_MODS[m]


static func curse_count(m: Enums.Mode) -> int:
	return Tuning.DISTORT_CURSES[m]


## Rolls a fresh distortion for a dungeon on a mode.
static func roll(rng: RandomNumberGenerator, p_dungeon: StringName, m: Enums.Mode) -> Distortion:
	var d := Distortion.new()
	d.dungeon_id = p_dungeon
	d.mode = m
	d._fill(rng)
	return d


## Rolls again (once per arming). Returns false when the reroll is spent.
func reroll(rng: RandomNumberGenerator) -> bool:
	if rerolled:
		return false
	_fill(rng)
	rerolled = true
	return true


func _fill(rng: RandomNumberGenerator) -> void:
	mods.clear()
	curses.clear()
	var feats: Dictionary = DUNGEONS.get(dungeon_id, {})
	var fams: Array = FAMILIES.duplicate()
	_shuffle(fams, rng)
	for fam in fams:
		if mods.size() >= mod_count(mode):
			break
		var pool: Array[StringName] = []
		for id in MODS:
			var m: Dictionary = MODS[id]
			if m.family == fam and (not m.has("needs") or feats.get(m.needs, false)):
				pool.append(id)
		if not pool.is_empty():
			mods.append(pool[rng.randi() % pool.size()])
	var cpool: Array = CURSES.keys()
	_shuffle(cpool, rng)
	for i in mini(curse_count(mode), cpool.size()):
		curses.append(cpool[i])


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## The same run a floor further down (UnderTrip.go_down): the same modifiers and curses. A second floor has no event spots, so Restless halls becomes
## Shuffled halls there (the same family and value).
func for_floor(id: StringName) -> Distortion:
	var d := Distortion.new()
	d.dungeon_id = dungeon_id
	d.floor_id = id
	d.mode = mode
	for m in mods:
		d.mods.append(&"reshuffle" if m == &"event_every_spot" else m)
	d.curses = curses.duplicate()
	d.rerolled = true
	return d


## The records id of the place it is for.
func place() -> StringName:
	return floor_id if floor_id != &"" else dungeon_id


func has(id: StringName) -> bool:
	return mods.has(id) or curses.has(id)


## The distortion value: the mode's base plus every modifier and curse. Rewards follow it.
func value() -> int:
	var v: int = Tuning.DISTORT_MODE_VALUE[mode]
	for id in mods:
		v += int(MODS[id].value)
	for id in curses:
		v += int(CURSES[id].value)
	return v


## Shards, XP and gold from every enemy in the run.
func reward_mult() -> float:
	return 1.0 + Tuning.DISTORT_REWARD_PER_POINT * value()


## Elite and Super Elite odds multiplier (capped by VariantRoller).
func variant_boost() -> float:
	return Tuning.DISTORT_ELITE_BOOST * (2.0 if has(&"elite_surge") else 1.0)


## The boss's chance to drop an Aether Core of its element.
func core_chance() -> float:
	return minf(Tuning.DISTORT_CORE_BASE + Tuning.DISTORT_CORE_PER_POINT * value(), Tuning.DISTORT_CORE_CAP)


func core_element() -> Enums.Element:
	return DUNGEONS.get(dungeon_id, {}).get("element", Enums.Element.NEUTRAL)


## The empowerment trait every non-boss enemy gains, or -1.
func pack_trait() -> int:
	for id in mods:
		if MODS[id].has("trait"):
			return int(MODS[id].trait)
	return -1


## Hazard rest windows scale by this (warnings never shorten, GDD 14).
func hazard_rest_mult() -> float:
	return Tuning.DISTORT_HAZARD_REST if has(&"quick_hazards") else 1.0


## The boss twist this run gives the boss: &"phase2", &"borrow" or &"".
func boss_twist() -> StringName:
	if has(&"boss_phase2"):
		return &"phase2"
	if has(&"boss_borrow"):
		return &"borrow"
	return &""


## The hazard kinds Borrowed floor mixes in: the *other* known dungeon's set, or [] without it.
func mix_kinds() -> Array:
	if not has(&"hazard_mix"):
		return []
	for id in DUNGEONS:
		if id != dungeon_id:
			return DUNGEONS[id].mix
	return []


## A curse's number, or `fallback` when the run lacks it.
func curse_value(id: StringName, fallback: float) -> float:
	if not curses.has(id):
		return fallback
	match id:
		&"frail_mending":
			return HEAL_MULT
		&"blood_disks":
			return DISK_HP_COST
		&"thin_guard":
			return GUARD_THROUGH
		&"dim_mind":
			return MP_REGEN_MULT
		&"lasting_weaken":
			return Tuning.DISTORT_WEAKEN_RESIDUE
	return fallback


## Makes a spawned enemy fit the run: the pack trait (bosses and mini-bosses keep theirs) and the
## reward multiplier. Called by every dungeon spawn path.
func empower(e: Enemy) -> void:
	if e == null:
		return
	e.reward_mult *= reward_mult()
	if e is SpireLeviathan:
		(e as SpireLeviathan).twist = boss_twist()
	elif e is GloamMatriarch:
		(e as GloamMatriarch).twist = boss_twist()
	elif e is Knellborn:
		(e as Knellborn).twist = boss_twist()
	var t := pack_trait()
	if t >= 0 and e.boss_rank == "":
		e.gain_trait(t)
		e.refresh_plate()


## The rows a page or the run panel shows: "Name: line".
func lines() -> Array[String]:
	var out: Array[String] = []
	for id in mods:
		out.append("%s: %s" % [MODS[id].name, MODS[id].line])
	for id in curses:
		out.append("Curse, %s: %s" % [CURSES[id].name, CURSES[id].line])
	return out


## One short line for the HUD's run panel.
func short_line() -> String:
	var names: Array[String] = []
	for id in mods:
		names.append(MODS[id].name)
	for id in curses:
		names.append(CURSES[id].name)
	return "Distortion %d · %s" % [value(), ", ".join(names)]


## The ascendancy feat key a clear records (B7 reads it), and the best value kept per dungeon.
static func feat_key(p_dungeon: StringName) -> StringName:
	return StringName("distorted_" + String(p_dungeon))


static func best_key(p_dungeon: StringName) -> StringName:
	return StringName("distort_best_" + String(p_dungeon))


static func core_id(el: Enums.Element) -> StringName:
	return StringName("aether_core_" + String(Enums.Element.keys()[el]).to_lower())


static func core_name(el: Enums.Element) -> String:
	return "%s Aether Core" % String(Enums.Element.keys()[el]).capitalize()
