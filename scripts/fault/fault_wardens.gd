class_name FaultWardens
## Who can end an Aether Fault (step 426; GDD 11, docs/PLAN-faults-2.md section 3): one row a boss, by the dungeon it rules, so a
## Fault only brings bosses you have beaten. `FaultMap.make` draws one, `FaultDungeon` builds its hall, `TestArena` pays it.
## A Warden pays its Prime Heart by the story bosses' rule (`Materials.heart_due`, step 727; a Knellborn's Bell Shards: one, and one for its part), its uniques and its Blightseeds; never a seal, a story flag, a first
## clear or a dungeon record.
##   kind, title   what it is; hall: its arena in cells (x, z), its own dungeon's size; door: the hall's column the way in
##   opens on (clear of what the boss builds on the south wall); start: where it waits, from the hall's middle (its own START)
##   hp            its share of its own HP, so every Warden takes about as long to fell as the Leviathan (measured, GDD 09)
##   gauges        the fields that are shares of its HP, so they shrink with it
##   twists        the boss twists it takes (`twist`, GDD 22)
##   core          the material it drops; part: the field that says its part broke; counter: the kill counter for that

const HEART := {"item": Tuning.PRIME_MATERIAL, "name": "Prime Heart", "color": Color(0.4, 0.9, 1.0)}   # every main boss's (step 706)
const BELL_SHARD := {"item": &"bell_shard"}   # a Knellborn's "core": UnderTrip.shard makes it, on the Warden's level

const DATA := {
	&"drowned_spire": {"kind": "Spire Leviathan", "title": "Spire Leviathan", "hall": Vector2i(6, 6), "door": 3, "start": Vector3.ZERO,
		"hp": 1.0, "gauges": [], "twists": [&"phase2", &"borrow"], "light": Color(0.45, 0.6, 1.0),
		"core": HEART,
		"part": "crown_broken", "counter": &"crown_broken", "falls": "The Spire Leviathan sinks into the dark water."},
	&"blightroot_hollow": {"kind": "Gloam Matriarch", "title": "Gloam Matriarch", "hall": Vector2i(7, 7), "door": 4, "start": GloamMatriarch.START,
		"hp": 0.78, "gauges": ["break_max", "sac_max", "sac_hp"], "twists": [&"phase2", &"borrow"], "light": Color(0.6, 0.85, 0.45),
		"core": HEART,
		"part": "sac_broken", "counter": &"sac_burst", "falls": "The Gloam Matriarch sinks into the mud."},
	&"crucible": {"kind": "Specimen Zero", "title": "Specimen Zero", "hall": Vector2i(7, 6), "door": 4, "start": SpecimenZero.START,
		"hp": 0.88, "gauges": ["break_max", "array_max", "array_hp"], "twists": [&"phase2"], "light": Color(0.45, 0.6, 1.0),
		"core": HEART,
		"part": "is_array_broken", "counter": &"array_broken", "falls": "Specimen Zero collapses in its harness."},
	&"dawn_sanctum": {"kind": "Solarch", "title": "Solarch", "hall": Vector2i(9, 9), "door": 3, "start": Solarch.START,
		"hp": 0.33, "gauges": ["break_max", "mane_max", "mane_hp"], "twists": [&"phase2"], "light": Color(1.0, 0.92, 0.7),
		"core": HEART,
		"part": "is_mane_broken", "counter": &"mane_broken", "falls": "The Solarch's corona gutters out."},
	&"starfall_sanctum": {"kind": "Astrarch", "title": "Astrarch", "hall": Vector2i(9, 8), "door": 4, "start": Astrarch.START,
		"hp": 0.28, "gauges": ["break_max", "crown_max", "crown_hp"], "twists": [&"phase2"], "light": Color(0.7, 0.72, 1.0),
		"core": HEART,
		"part": "crown_broken", "counter": &"astrarch_crown", "falls": "The Astrarch falls, and its stars go out."},
	# Step 452 (PLAN-knellborn row K5): the four of the second floors, once felled there (`felled`). Each carries its own arena.
	&"sunken_belfry": {"kind": "Tolmarrow", "title": "Tolmarrow", "hall": Vector2i(6, 6), "door": 3, "start": Vector3(0, 0, -6),
		"hp": 0.26, "gauges": ["break_max", "bell_max", "bell_hp"], "twists": [&"phase2", &"borrow"], "light": Color(0.42, 0.7, 1.0),
		"core": BELL_SHARD, "part": "bell_broken", "counter": &"tolmarrow_bell", "falls": "Tolmarrow falls silent."},
	&"wether_barrow": {"kind": "Bellwether", "title": "Bellwether", "hall": Vector2i(6, 6), "door": 3, "start": Vector3(0, 0, -6),
		"hp": 0.27, "gauges": ["break_max", "bell_max", "bell_hp"], "twists": [&"phase2", &"borrow"], "light": Color(0.68, 0.72, 0.95),
		"core": BELL_SHARD, "part": "bell_broken", "counter": &"bellwether_bell", "falls": "Bellwether falls silent."},
	&"strike_floor": {"kind": "Klaxon", "title": "Klaxon", "hall": Vector2i(6, 6), "door": 3, "start": Vector3(0, 0, -6),
		"hp": 0.28, "gauges": ["break_max", "bell_max", "bell_hp"], "twists": [&"phase2", &"borrow"], "light": Color(0.7, 0.8, 1.0),
		"core": BELL_SHARD, "part": "bell_broken", "counter": &"klaxon_bell", "falls": "Klaxon falls silent."},
	&"nadir": {"kind": "Vesper", "title": "Vesper", "hall": Vector2i(6, 6), "door": 3, "start": Vector3(0, 0, -6),
		"hp": 0.29, "gauges": ["break_max", "bell_max", "bell_hp"], "twists": [&"phase2", &"borrow"], "light": Color(0.8, 0.84, 1.0),
		"core": BELL_SHARD, "part": "bell_broken", "counter": &"vesper_bell", "falls": "Vesper falls silent."},
}
const FALLBACK := &"drowned_spire"


## Whether this boss's breakable part is broken, in its own dungeon or in a Fault (step 735).
static func part_broken(e: Enemy) -> bool:
	return DATA.values().any(func(row): return row.kind == e.kind and e.get(row.part) == true)


## The Wardens a Fault may bring, from the dungeons cleared, without `last` (the one met before) while another is left.
static func pool(sources: Array[StringName], last: StringName = &"") -> Array[StringName]:
	var out: Array[StringName] = []
	for id in DATA:   # the table's order, so the same dungeons always give the same pool
		if id in sources:
			out.append(id)
	if out.is_empty():
		out.append(FALLBACK)
	if out.size() > 1:
		out.erase(last)
	return out


## The second floors whose Knellborn this player has felled there: their Wardens join the pool beside the cleared dungeons'.
static func felled(p: PlayerProgress) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in DATA:
		if DATA[id].kind in Knellborn.KINDS and int(p.kills.get(Knellborn.kill_key(DATA[id].kind), 0)) > 0:
			out.append(id)
	return out


static func all() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(DATA.keys())
	return out


static func row(id: StringName) -> Dictionary:
	return DATA.get(id, DATA[FALLBACK])


## As it spawns: the Fault's twist, its share of HP (gauges and parts with it), no elite gates, and a shorter hold on each phase.
static func ready_for_fault(e: Enemy, id: StringName, twist: StringName) -> void:
	var r := row(id)
	if e.kind != r.kind:
		return   # guards and drones come as they are
	e.set("twist", twist)
	if e is SpecimenZero:
		(e as SpecimenZero).gates = false
	var hold: RoyalPressure = e.get("pressure")
	if hold != null:
		hold.hold_moves = Tuning.FAULT_HOLD_MOVES
	if r.hp != 1.0:
		e.stats.hp *= r.hp
		e.set_stats(e.stats)
		for g in r.gauges:
			e.set(g, float(e.get(g)) * r.hp)
