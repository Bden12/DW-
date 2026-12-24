class_name SkyMurals
extends RefCounted
## Step 346 (PLAN-region4 R4-25 placement): where the star murals hang. A mural is a LabTerminal with entry kind "mural":
## reading it studies one region 4 kind (+10% damage to it, LabStudy). Each kind has a mural where the player meets it:
##   Skyreach field  Cloudmaw, Zenith Marshal (by the hub waystone), Skyrake, Comet Toad (by the landing stone)
##   Dawn Sanctum    Dawn Lion, Aurorawing (shrine room q); Prism Sentry (mirror room C: hints the mirror order)
##   Moonwell        Tidemoth (shrine room q), Voidstalker (shrine room z), Starshell Sentinel (beside the plate it explains)
##   Starfall        Starstag (shrine room Q), Starmote (shrine room U)
## Step 532: HINTS are murals that teach a crossing and study nothing, on the floor just before it.
## Dungeon murals are `[room char, local offset from the room centre, entry]`; `all_kinds()` is held to SKY_KINDS by a test.

static func _e(kind: String, text: String) -> Dictionary:
	return {"kind": "mural", "target": kind, "text": text}


## The field's four: offsets from the hub waystone (first two) and the landing stone (last two).
static func field() -> Array:
	return [
		[Vector3(-3.5, 0, 2.5), _e("Cloudmaw", "A mural of a mouth rising out of the cloud.")],
		[Vector3(3.5, 0, 2.5), _e("Zenith Marshal", "A mural of a banner held over a warband.")],
		[Vector3(-3.0, 0, 2.0), _e("Skyrake", "A mural of a bird folding into a dive.")],
		[Vector3(3.0, 0, 2.0), _e("Comet Toad", "A mural of a toad falling in a trail of fire.")],
	]


const DAWN := [
	["q", Vector3(-3.0, 0, 0), {"kind": "mural", "target": "Dawn Lion", "text": "A mural of a lion crowned in sunlight."}],
	["q", Vector3(-3.0, 0, 4.0), {"kind": "mural", "target": "Aurorawing", "text": "A mural of a bird trailing curtains of light."}],
	["C", Vector3(-9.0, 0, 8.0), {"kind": "mural", "target": "Prism Sentry",
		"text": "A mural of a sun-eye, a mirror turned east, a mirror turned north, then a dial. First east, then north."}],
]
const MOONWELL := [
	["q", Vector3(-3.0, 0, 0), {"kind": "mural", "target": "Tidemoth", "text": "A mural of a moth ringed in circles of pull."}],
	["z", Vector3(-3.0, 0, 0), {"kind": "mural", "target": "Voidstalker", "text": "A mural of a shape rising on a moonlit road."}],
	["p", Vector3(-6.0, 0, -4.0), {"kind": "mural", "target": "Starshell Sentinel",
		"text": "A mural of a moon turned half round: turn the plate and every bridge changes places, the solid ones fading as the faded ones return."}],
]
const STARFALL := [
	["Q", Vector3(-4.0, 0, 0), {"kind": "mural", "target": "Starstag", "text": "A mural of a stag wearing a crown of stars."}],
	["U", Vector3(-4.0, 0, 0), {"kind": "mural", "target": "Starmote", "text": "A mural of small stars flaring one after another."}],
]

## `[map cell, offset from its centre, entry]`: the Moonwell's ledge before the veil chasm, the Starfall's first islet.
const HINTS := {
	&"moonwell_sanctum": [[Vector2i(15, 26), Vector3(1.7, 0, 0), {"kind": "star_hint",
		"text": "A mural of a gap with a star asleep in the middle of it. A beam of sunlight touches the star, it wakes, and a hook flies to it."}]],
	&"starfall_sanctum": [[Vector2i(28, 16), Vector3(-0.5, 0, 0.5), {"kind": "star_hint",
		"text": "A mural of a star striking the far bank. A hook flies to the crater while it still burns, and the thrower follows."}]],
}


static func hints(id: StringName) -> Array:
	return HINTS.get(id, [])


static func for_dungeon(id: StringName) -> Array:
	match id:
		&"dawn_sanctum": return DAWN
		&"moonwell_sanctum": return MOONWELL
		&"starfall_sanctum": return STARFALL
	return []


static func all_kinds() -> Array:
	var out: Array = []
	for row in field() + DAWN + MOONWELL + STARFALL:
		out.append(String(row[2]["target"]) if row[0] is String else String(row[1]["target"]))
	return out


static func _make(entry: Dictionary, at: Vector3, keep: Array) -> LabTerminal:
	var t := LabTerminal.new()
	t.entry = entry
	t.title = "Star mural"
	t.position = at
	keep.append(at)
	return t


## The field's murals: by the hub waystone `hub` and the landing stone `landing`.
static func place(field_node: SkyreachField, rows: Array, hub: Vector3, landing: Vector3, keep: Array) -> Array[LabTerminal]:
	var out: Array[LabTerminal] = []
	for i in rows.size():
		var base := hub if i < 2 else landing
		var t := _make(rows[i][1], base + rows[i][0], keep)
		field_node.add_child(t)
		t.read_log.connect(func(term, _p): field_node.mural_read.emit(term.entry))
		out.append(t)
	return out


## A dungeon's murals, in its rooms. Call after the layout exists; returns them.
static func place_in(d: DungeonBase, rows: Array) -> Array[LabTerminal]:
	var out: Array[LabTerminal] = []
	for row in rows:
		var at: Vector3 = d.layout.room_center(String(row[0])) + (row[1] as Vector3)
		var t := _make(row[2], at, [])
		d.add_child(t)
		t.read_log.connect(func(term, _p): d.mural_read.emit(term.entry))
		out.append(t)
	for row in hints(d.dungeon_id):
		var t := _make(row[2], d.layout.center_v(row[0]) + (row[1] as Vector3), [])
		d.add_child(t)
		t.read_log.connect(func(term, _p): d.mural_read.emit(term.entry))
		out.append(t)
	return out
