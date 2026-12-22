class_name FaultRooms
## What each dungeon lends an Aether Fault (GDD 11, step 401): its fights (Encounter recipes that need nothing from the
## ground they were written for), its hazards, its colours and its look. Hand-written: a dungeon's own hazards are laid
## in its `_build`, so there is nothing to read them from. A new dungeon joins Faults with one row here.

## Hazard ids are FaultDungeon.lay's. `path` lies in the passage before the room ("" = none).
const DATA := {
	&"drowned_spire": {"room": ["geyser", "shock"], "path": "shock",
		"recipes": ["skirmish", "crossfire", "guard", "swarm", "elite", "warband", "burrow_ambush"]},
	&"blightroot_hollow": {"room": ["spore", "roots"], "path": "toxic",
		"recipes": ["fen_skirmish", "fen_crossfire", "fen_guard", "fen_elite", "fen_warband", "fen_rockslide"]},
	&"crucible": {"room": ["coolant", "shock"], "path": "coolant",
		"recipes": ["aw_skirmish", "aw_crossfire", "aw_guard", "aw_elite", "aw_warband", "aw_rockslide"]},
	&"dawn_sanctum": {"room": ["flare", "flare"], "path": "flare",
		"recipes": ["sky_skirmish", "sky_guard", "sky_elite", "sky_burrow_ambush"]},
	&"starfall_sanctum": {"room": ["star", "star"], "path": "star",
		"recipes": ["sky_swarm", "sky_crossfire", "sky_warband", "sky_skirmish"]},
}


## The dungeons this player's Faults are stitched from: the cleared ones, in DATA's order.
static func open_for(p: PlayerProgress) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in DATA:
		if p.dungeon_records.has(id):
			out.append(id)
	return out


static func affinity(id: StringName) -> Array:
	match id:
		&"drowned_spire": return Tuning.AFFINITY_WEIGHTS.saltmere
		&"blightroot_hollow": return Tuning.AFFINITY_WEIGHTS.swamp
	return Tuning.AFFINITY_WEIGHTS.default


## A dungeon's look for a map that isn't its own: its room letters mean nothing here, so what hangs on them goes.
static func theme(id: StringName) -> Dictionary:
	var src: Dictionary = DrownedSpire.DRESSING
	match id:
		&"blightroot_hollow": src = BlightrootHollow.DRESSING
		&"crucible": src = Crucible.DRESSING
		&"dawn_sanctum": src = DawnSanctum.DRESSING
		&"starfall_sanctum": src = StarfallSanctum.DRESSING
	var out := src.duplicate()
	out["room_themes"] = {}
	if id == &"crucible":
		var kinds := ["hall", "lab", "tanks", "power", "control"]
		for i in FaultMap.ROOM_LETTERS.length():
			out.room_themes[FaultMap.ROOM_LETTERS[i]] = kinds[i % kinds.size()]
	out["signatures"] = {}
	out["room_lights"] = {FaultMap.WARDEN: Color(0.45, 0.6, 1.0)}
	out["bare_rooms"] = FaultMap.WARDEN
	return out
