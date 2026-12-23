class_name SunkenBelfry
extends UnderFloor
## The Sunken Belfry, the floor under the Drowned Spire (step 427, docs/PLAN-knellborn.md; Hard and up): a bell tower built downwards and long
## since flooded. Map and checks: tools/belfry_map.py (its docstring is the key).
##   entrance -> shrine (Q) -> the hall (H), a hub with four ways:
##     west   THE PEAL (P): a fight, then four bells whose phrase you strike back (BellPeal); chime C behind it
##     east   THE TIDE LOCKS (f): bronze and stone floats and the wheels that turn the tide (TideLocks); chime D, secret Z -> V, and a way back over the top
##     south  THE BELL ROPE (R): a fight, then a run over shock panels and geysers against a clock (BellRope); chime G
##     north  the great door (b, three chimes) -> shrine 2 (U) -> Tolmarrow's hall (M)

const ID := &"sunken_belfry"
const NAME := "Sunken Belfry"
const KIND := "Tolmarrow"
const MAP := [
	"################################################",
	"###################MMMMMM#######################",
	"###################MMMMMM#######################",
	"###################MMMMMM#######################",
	"###################MMMMMM#######################",
	"###################MMMMMM#######################",
	"###################MMMMMM#######################",
	"######################.#########################",
	"#####################UUU########################",
	"#####################UUU########################",
	"########CCC##########UUU#....v...2...v...#######",
	"########CCC###########.##.##############.#######",
	"########CCC###########b##d##############.#######",
	"#########p############.##.##############.#######",
	"#####PPPPPPPPP####HHHHHHHHH####ffffffff#.#######",
	"#####PPPPPPPPP####HHHHHHHHH####ffffffff#.#######",
	"#####PPPPPPPPP####HHHHHHHHH####ffffffffDDD#VVV##",
	"#####PPPPPPPPP.v..HHHHHHHHH.k..ffffffffDDDZVVV##",
	"#####PPPPPPPPP####HHHHHHHHH####ffffffffDDD#VVV##",
	"#####PPPPPPPPP####HHHHHHHHH####ffffffff#########",
	"#####PPPPPPPPP####HHHHHHHHH####ffffffff#########",
	"###################.##.#########################",
	"###################.##v#NNN#####################",
	"#########RRRRRRR###1##.YNNN#####################",
	"#########RRRRRRR###.##k#NNN#####################",
	"####..KK.RRRRRRR....##k#########################",
	"####J####RRRRRRR######.#########################",
	"####.####RRRRRRR#####QQQ########################",
	"####K################QQQ########################",
	"####K################QQQ########################",
	"####.####GGG##########.#########################",
	"####J.KKxGGG##########.#########################",
	"#########GGG##########.#########################",
	"######################E#########################",
	"################################################",
]
const ORIGIN_COL := 22
const BOTTOM_Z := 15.0
const ROOM_CHARS := "QHPCRGDUMNV"
const SECRETS := {"Y": "N", "Z": "V"}
const SECRET_MARKS := "YZ"
const URNS := {"N": [Vector3(4.5, 0, -4.5), Vector3(5.2, 0, -3.0), Vector3(-1.0, 0, 5.2)], "V": [Vector3(4.6, 0, 4.6), Vector3(3.2, 0, 5.1)]}
const HARD_EXTRAS := ["Gullrake", "Siltmaw", "Mirebulb", "Stormwing"]
## The Peal's four bells, off its middle: big to small, all on one screen from where you stand to listen, far enough apart that a sweep meets one at a time.
const BELLS := [Vector3(-8.4, 0, -2.6), Vector3(-3.1, 0, -5.4), Vector3(3.1, 0, -5.4), Vector3(8.4, 0, -2.6)]
const LISTEN := Vector3(0, 0, 3)   # the mark to listen from, off the same middle
const DRESSING := {
	"floor": Color(0.17, 0.21, 0.25), "room_floor": Color(0.2, 0.25, 0.29),
	"wall": Color(0.27, 0.31, 0.36), "trim": Color(0.33, 0.31, 0.24),
	"moss": Color(0.12, 0.25, 0.21), "vein": Color(0.35, 0.8, 1.0),
	"floor_style": "belfry", "wall_style": 3,
	"water_deep": Color(0.02, 0.07, 0.1), "water_shallow": Color(0.04, 0.15, 0.18),
	"puddle": Color(0.05, 0.12, 0.15), "weed": Color(0.1, 0.24, 0.19),
	"coral": [Color(0.6, 0.72, 0.7), Color(0.35, 0.6, 0.58), Color(0.72, 0.66, 0.5), Color(0.45, 0.5, 0.65)],
	"corner_props": ["belfry"],
	"room_light": Color(0.5, 0.72, 0.85), "room_light_energy": 1.0,
	"room_lights": {"Q": Color(1.0, 0.8, 0.55), "U": Color(1.0, 0.8, 0.55), "M": Color(0.42, 0.7, 1.0), "C": Color(0.5, 0.85, 1.0),
		"D": Color(0.5, 0.85, 1.0), "G": Color(0.5, 0.85, 1.0)},
	"bare_rooms": "M",
	"weed_share": 0.22, "sconce_share": 0.05, "rubble_share": 0.06, "ruin_share": 0.0,
	"room_themes": {}, "signatures": {},
}

var peal: BellPeal
var peal_gate: PuzzleGate
var locks: TideLocks
var back_gate: PuzzleGate
var rope: BellRope
var rope_gate: PuzzleGate
var hall: AmbushRoom
var peal_room: AmbushRoom
var rope_room: AmbushRoom
var run_hazards: Array[FloorHazard] = []


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = DrownedSpire.ZONE_MIN
	zone_max = DrownedSpire.ZONE_MAX
	entrance_z = BOTTOM_Z - 5.0
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	gap_marks = "f"
	secret_hint = "The brick here rings hollow..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.saltmere
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	boss_title = "Tolmarrow, the Drowned Bell"
	room_frame = Tuning.CAMERA_ROOM_FRAME_HOLLOW


static func make_layout(_p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""
	return l


func _build() -> void:
	if run == null:
		run = DungeonRun.new(ID, mode)
	layout = make_layout(mode)
	_build_geometry()
	_way_out("the %s" % NAME)
	_boss_gate("b")
	_build_hazards()
	hall = _hall("H", &"hall", [
		[{"kind": "Brinecrab Sentinel", "count": 2}, {"kind": "Gristlehop", "count": 4}, {"kind": "Hexlantern", "count": 1}],
		[{"kind": "Stormwing", "count": 2}, {"kind": "Gullrake", "count": 4}, {"kind": "Mirebulb", "count": 1}],
	], "Rustcarapace", [{"wave": 1, "down": 0.5, "style": "burrow", "entries": [{"kind": "Siltmaw", "count": 3}]}])
	peal_room = _hall("P", &"peal", [
		[{"kind": "Reedlash", "count": 3, "style": "rise"}, {"kind": "Mirebulb", "count": 2}],
		[{"kind": "Warcaller", "count": 1, "variant": Enums.Variant.NORMAL}, {"kind": "Gristlehop", "count": 3}, {"kind": "Stormwing", "count": 1}],
	], "Brinecrab Sentinel")
	rope_room = _hall("R", &"rope", [
		[{"kind": "Siltmaw", "count": 3, "style": "burrow"}, {"kind": "Gullrake", "count": 4}],
		[{"kind": "Rustcarapace", "count": 1}, {"kind": "Hexlantern", "count": 1}, {"kind": "Reedlash", "count": 2, "style": "rise"}],
	], "Stormwing")
	_path(&"path1", "1", [[{"kind": "Mirebulb", "count": 2, "style": "rise"}, {"kind": "Siltmaw", "count": 2, "style": "burrow"}, {"kind": "Gristlehop", "count": 2}]])
	_path(&"path2", "2", [[{"kind": "Stormwing", "count": 2}, {"kind": "Rustcarapace", "count": 1, "style": "burrow"}, {"kind": "Gristlehop", "count": 3, "style": "burrow"}]])
	shrine = _shrine(layout.room_center("Q") + Vector3(4.5, 0, 0), &"shrine")
	_plain("Q")
	shrine2 = _shrine(layout.room_center("U") + Vector3(4.5, 0, 0), &"shrine2")
	_plain("U")
	_build_peal()
	_build_locks()
	_build_rope()
	_plain("N")
	_chest(layout.room_center("N") + Vector3(2.0, 0, 0), "hidden_chest")
	_plain("V")
	_chest(layout.room_center("V") + Vector3(4.0, 0, -2.0), "hidden_chest")
	_chest(layout.room_center("V") + Vector3(4.0, 0, 1.6), "chest")
	_boss_hall("M", KIND)
	for room in URNS:
		_urns(String(room))
	_seal_secrets()
	rooms = [hall, peal_room, rope_room, boss_room]
	var bb := layout.bounds().grow(40.0)
	_water(Vector3(bb.get_center().x, -0.35, bb.get_center().y), bb.size)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))
	BelfryDressing.build(self, layout, _keep_clear(), hash(ID) + 1)


# --- Hazards: the Spire's shock panels and geysers, together from the start ----------------------------------------------

func _build_hazards() -> void:
	var i := 0
	for mark in ["k", "K"]:
		for cell in layout.find(mark):
			var h := _hazard(FloorHazard.Kind.SHOCK, layout.center_v(cell), Vector2.ONE * TileLayout.CELL, i * 0.9)
			if mark == "K":
				run_hazards.append(h)
			i += 1
	for mark in ["v", "J"]:
		for cell in layout.find(mark):
			var h := _hazard(FloorHazard.Kind.GEYSER, layout.center_v(cell), Vector2.ZERO, i * 1.1)
			if mark == "J":
				run_hazards.append(h)
			i += 1
	var hc := layout.room_center("H")
	for off in [Vector3(-13, 0, -8), Vector3(13, 0, -8), Vector3(-13, 0, 9), Vector3(13, 0, 9)]:
		_hazard(FloorHazard.Kind.GEYSER, hc + off, Vector2.ZERO, i * 0.8)
		i += 1
	var rc := layout.room_center("R")
	for off in [Vector3(-12.5, 0, -7.5), Vector3(12.5, 0, 7.5)]:
		_hazard(FloorHazard.Kind.SHOCK, rc + off, Vector2(5, 5), i * 1.1)
		i += 1


# --- The three puzzles --------------------------------------------------------------------------------------------------

func _puzzle_gate(ch: String, gate_name: String, hint: String) -> PuzzleGate:
	var g := PuzzleGate.new()
	g.width = 5.2
	g.key_name = gate_name
	g.hint = hint
	_place_across(g, layout.find(ch)[0])
	add_child(g)
	return g


func _build_peal() -> void:
	peal_gate = _puzzle_gate("p", "Peal gate", "Barred. The four bells know the way.")
	peal = BellPeal.new()
	peal.mode = mode
	peal.position = layout.room_center("P")
	for b in BELLS:
		peal.points.append(b)
	peal.phrases = BellPeal.compose(rng)
	add_child(peal)
	peal.said.connect(func(t): said.emit(t))
	peal_room.cleared.connect(func(_r): peal.wake())
	peal.solved.connect(func():
		peal_gate.open()
		said.emit("The Peal is answered. The gate behind the bells is open."))
	_plain("C")
	_chime(layout.room_center("C") + Vector3(0, 0, -2.5), "peal")
	_chest(layout.room_center("C") + Vector3(-4.8, 0, 2.0), "chest")


func _build_locks() -> void:
	back_gate = _puzzle_gate("d", "Lock gate", "Barred from the other side.")
	var r := _area(layout.room_rect("f"))
	locks = TideLocks.new()
	locks.pool_size = r.size
	locks.position = Vector3(r.position.x, 0, r.position.y)
	add_child(locks)
	_map_rect(Vector3(r.get_center().x, 0, r.get_center().y), r.size, "path")
	locks.said.connect(func(t): said.emit(t))
	_chest(locks.position + TideLocks.ISLES.chest + Vector3(1.0, 0, 0), "chest")
	_plain("D")
	_chime(layout.room_center("D") + Vector3(3.0, 0, 3.5), "tide", func():
		locks.open_all()
		back_gate.open())


func _build_rope() -> void:
	rope_gate = _puzzle_gate("x", "Grille", "A grille. The bell rope lifts it, for a while.")
	rope = BellRope.new()
	rope.gate = rope_gate
	rope.position = layout.room_center("R") + Vector3(-14.5, 0, 2.0)
	add_child(rope)
	rope.enabled = false
	rope_room.cleared.connect(func(_r): rope.enabled = true)
	rope.said.connect(func(t): said.emit(t))
	_plain("G")
	_chime(layout.room_center("G") + Vector3(3.0, 0, 0), "rope", func():
		rope.finish()
		for h in run_hazards:
			h.set_active(false))   # the way back is only a walk
	_chest(layout.room_center("G") + Vector3(2.0, 0, -5.0), "chest")


## A Distorted run leaves the rope's run alone (step 452): it is timed against its panels as they are, so they neither quicken nor grow copies.
func _apply_distortion() -> void:
	super._apply_distortion()
	for h in run_hazards:
		h.rest_mult = 1.0


func _can_spread(h: FloorHazard) -> bool:
	return not h in run_hazards and super._can_spread(h)


func status_text() -> String:
	return rope.status() if rope != null else ""


## Over the locks a step rings on stone or bronze; the rest is wet slate.
func surface_at(p: Vector3) -> String:
	if locks != null and locks.over(p):
		for f in locks.floats:
			if f[1] and locks.course.platforms[f[0]].holds(p):
				return "metal"
	return super.surface_at(p)


# --- Run ----------------------------------------------------------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	match layout.at(cell.x, cell.y):
		"f": return true   # the floats cross it
		"b": return not boss_gate.is_open
		"p": return not peal_gate.is_open
		"x": return not rope_gate.is_open
		"d": return not back_gate.is_open
		"Y", "Z":
			var w: BreakableWall = secret_walls.get(layout.at(cell.x, cell.y))
			return w == null or not w.is_broken
	return false


func _keep_clear() -> Array[Vector3]:
	var out := super._keep_clear()
	for n in peal.bells + [rope, peal_gate, back_gate, rope_gate]:
		out.append(peal.position + n.position if n is PealBell else n.position)
	return out


## The bot's way: a "do" step is a Callable(player) -> bool, true once done (tests/smoke_arena.gd `_under_phase`).
func route() -> Array:
	var out: Array = [
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("N") + Vector3(-1.0, 0, 1.5), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": layout.room_center("P") + LISTEN},
		{"at": layout.room_center("P") + LISTEN, "do": _bot_peal},
		{"at": chimes[0].position + Vector3(0, 0, 2.0), "do": func(p): return _bot_ring(p, 0)},
		{"at": layout.room_center("C") + Vector3(-2.5, 0, 2.0), "action": "chests"},
		{"at": layout.room_center("H") + Vector3(18, 0, 0)},
	]
	var legs := [["start", "north", true], ["north", "south", false], ["south", "middle", true], ["middle", "east", true], ["east", "far", false]]
	var wps := locks.course.bot_waypoints()
	for l in legs:
		var isle: Vector3 = locks.position + TideLocks.ISLES[l[0]]
		out.append({"at": isle, "leg": true, "do": func(_p):
			if locks.high != l[2]:
				locks.turn()
				return false
			return locks._cool <= 0.0})
		for k in locks.way_links["%s>%s" % [l[0], l[1]]]:
			out.append(wps[k])
	out.append_array([
		{"at": chimes[1].position + Vector3(-2.0, 0, 0), "do": func(p): return _bot_ring(p, 1)},
		{"at": secret_front("Z"), "action": "secret", "mark": "Z"},
		{"at": layout.room_center("V") + Vector3(2.4, 0, 0), "action": "chests"},
		{"at": layout.center_v(layout.find("2")[0])},
		{"at": layout.room_center("H") + Vector3(-12.5, 0, 14)},
		{"at": layout.room_center("R") + Vector3(6, 0, 0)},
		{"at": rope.position + Vector3(1.2, 0, 0), "do": func(p):
			if not rope.enabled:
				return false
			rope.interact(p)
			return true},
		{"at": layout.room_center("G"), "retry": func(): return rope.left <= 0.0 and not rope.done},
		{"at": chimes[2].position + Vector3(-2.0, 0, 0), "do": func(p): return _bot_ring(p, 2)},
		{"at": layout.room_center("G") + Vector3(0.5, 0, -4.5), "action": "chests"},
		{"at": layout.room_center("H")},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": boss_centre() + Vector3(0, 0, 4), "action": "end"},
	])
	return out


func _bot_ring(p: PlayerController, i: int) -> bool:
	chimes[i].interact(p)
	return chimes[i].is_rung


func _bot_peal(_p: PlayerController) -> bool:
	if peal.state == BellPeal.State.LISTENING and peal._t > 0.5:
		peal.bells[peal.phrases[peal.stage][peal.heard]].strike()
	return peal.state == BellPeal.State.SOLVED
