class_name Minimap
extends Control
## Corner minimap (GDD 09, fixing the original's lack of a map). It uncovers as you explore:
## the map is cut into 5 m cells, and the cells around you are revealed as you walk (so a long
## corridor fills in step by step and a branch you skipped stays dark). Stepping into a room
## reveals the whole room. What you've seen stays revealed for the run. Map shapes marked
## "hidden" (secret rooms) aren't drawn at all until the level un-hides them. It turns with the camera so "up"
## is always the way the camera faces. Shows you (arrow), enemies (red), bosses (big red),
## chests, the shrine, locked doors, levers, stalls, the return portal and a Gate Siege's maws, lanes, plinths and Wardheart.
## Over them, big and upright (step 649): a dungeon's door once uncovered, the Glimmerwick with its light, and the
## Wardheart's open offer. Those that are off the small map are held at its edge with an arrow.
## `expanded` turns it into the full map (M / D-pad left): every explored area at once,
## north up, framed to fit.

const PX_PER_M := 2.6
## The reveal grid: 5 m cells, edges on x, z = 2.5 + 5k (the dungeon's TileLayout grid).
const CELL := 5.0
const GRID_OFFSET := 2.5
## Cells whose centre is within this of you are revealed (your cell and its neighbours, not the
## next corridor over).
const REVEAL_RADIUS := 6.5
## Map kinds revealed whole the moment you step inside.
const AREA_KINDS := ["room", "boss", "hidden", "camp"]
const KIND_COLORS := {"camp": Color(0.45, 0.55, 0.4), "path": Color(0.42, 0.44, 0.5),
	"room": Color(0.5, 0.52, 0.6), "boss": Color(0.6, 0.38, 0.42), "hidden": Color(0.55, 0.45, 0.25),
	"shock": Color(0.95, 0.8, 0.2), "vent": Color(0.35, 0.65, 0.95), "mire": Color(0.55, 0.65, 0.2),
	"poison": Color(0.6, 0.3, 0.85), "toxic": Color(0.5, 0.82, 0.42), "roots": Color(0.62, 0.45, 0.22),
	"laser": Color(1.0, 0.4, 0.15), "tripwire": Color(1.0, 0.8, 0.25), "coolant": Color(0.7, 0.92, 1.0),
	"conveyor": Color(0.7, 0.72, 0.78), "sand": Color(0.85, 0.74, 0.45),
	"purge": Color(1.0, 0.3, 0.2),   # step 295: a laser run's corridor
	# Step 306 (R4-11): the Moon set. Violet well, pale-blue bridge, aqua tide, soft-blue low-gravity zone.
	"well": Color(0.62, 0.4, 0.95), "moonbridge": Color(0.72, 0.82, 1.0), "tide": Color(0.45, 0.85, 0.95), "lowgrav": Color(0.55, 0.7, 0.95),
	# Step 314 (R4-12): the Star set and the sky. Gold star, amber constellation, pale cloud gap, cool-white updraft.
	"starfall": Color(1.0, 0.88, 0.45), "constellation": Color(0.95, 0.82, 0.4), "cloudgap": Color(0.78, 0.84, 0.92), "updraft": Color(0.7, 0.92, 1.0),
	# Step 313 (R4-10): the Sun set. Gold-white beam, amber glare, orange flare.
	"sunbeam": Color(1.0, 0.92, 0.55), "glare": Color(1.0, 0.7, 0.25), "flare": Color(1.0, 0.5, 0.2),
	# Step 422 (the Lantern Deep): what falls from the roof. Pale stone.
	"rockfall": Color(0.82, 0.78, 0.7),
	"breath": Color(0.74, 0.75, 0.68),      # step 446: the Basalt Organ's lane of wind
	# Field areas (step 15): open ground, the track, shore, water, bridges and groves.
	"field": Color(0.36, 0.46, 0.3), "track": Color(0.55, 0.5, 0.36), "shore": Color(0.55, 0.53, 0.4),
	"water": Color(0.16, 0.32, 0.48), "bridge": Color(0.6, 0.46, 0.3), "grove": Color(0.2, 0.32, 0.18),
	"chasm": Color(0.08, 0.08, 0.1)}
## How far inside the small map's edge a mark that lies off it is held: inside the compass ring's letters.
const PIN_INSET := 30.0
## The Glimmerwick's lamp on the map.
const WICK_COLOR := Color(1.0, 0.80, 0.56)

const HAZARD_KINDS := ["shock", "vent", "mire", "poison", "toxic", "roots", "laser", "tripwire", "coolant", "conveyor", "sand", "purge", "well", "moonbridge", "tide", "lowgrav", "sunbeam", "glare", "flare", "starfall", "constellation", "cloudgap", "updraft", "rockfall", "breath"]
## Hazards that carry a mark on their tile besides their colour (GDD 16: colour is never the only
## signal): a ring for the toxic pool's bubbles, a cross for grasping roots.
const HAZARD_MARKS := {"toxic": "ring", "roots": "cross", "laser": "dash", "tripwire": "dots", "coolant": "ring", "conveyor": "arrow", "sand": "dots", "purge": "bars", "well": "spiral", "moonbridge": "rungs", "tide": "waves", "lowgrav": "chevrons", "sunbeam": "rays", "glare": "sun", "flare": "burst", "starfall": "asterisk", "constellation": "linked", "cloudgap": "scallops", "updraft": "uparrow", "rockfall": "burst", "breath": "chevrons"}
const ICON_COLORS := {"chest": Color(1.0, 0.8, 0.3), "shrine": Color(0.4, 1.0, 1.0),
	"door": Color(0.6, 0.65, 1.0), "shop": Color(0.6, 0.9, 0.5), "portal": Color(0.5, 1.0, 0.9),
	"lever": Color(1.0, 0.55, 0.2), "waystone": Color(0.45, 0.7, 1.0), "npc": Color(0.95, 0.9, 0.7),
	"valve": Color(0.55, 0.9, 0.45)}

signal milestone_reached(index: int)

## Map shapes a player can stand on (FieldArea.MAP_KINDS): the exploration share counts only these.
const WALK_KINDS := ["field", "track", "shore", "bridge"]
## Field event spots (FieldArea.events dictionaries: at, fired, done): "!" once the spot is
## seen, a check mark when it is done. Shapes differ, so colour is never the only signal.
var event_marks: Array = []
## Set while a field is the place (its bounds): tracks this trip's exploration milestones.
var track_rect := Rect2()
var milestones := ExploreMilestones.new()
var _milestone_clock := 0.0

var player: Node3D
var rig: CameraRig
## Shared with the level: {"rect": Rect2, "kind": String, "seen": bool, "hidden": bool (optional)}
## "seen" turns true once any part of it has been revealed.
var rects: Array = []
var expanded := false
## When set, the full map frames only what you've seen inside it (the place you're in: the
## field and camp, or a dungeon, which lies far away), not every place at once.
var area := Rect2()
var _small_rect := Rect2()
## Revealed cells (Vector2i -> true).
var revealed := {}
## Each cell's pieces of map shapes: Vector2i -> [[Rect2 piece, kind, rect dict], ...]
var _pieces := {}
var _sig := -1


## Switches between the corner minimap and the full map in the middle of the screen.
func set_expanded(on: bool, screen: Vector2 = Vector2(1600, 900)) -> void:
	if on == expanded:
		return
	if on:
		_small_rect = Rect2(position, size)
		position = Vector2(screen.x * 0.08, screen.y * 0.04)
		size = Vector2(screen.x * 0.84, screen.y * 0.92)
	else:
		position = _small_rect.position
		size = _small_rect.size
	expanded = on


## The explored area's bounds in world (x, z).
func seen_bounds() -> Rect2:
	var b := Rect2()
	var first := true
	for k in revealed:
		var cr := cell_rect(k)
		if area.size != Vector2.ZERO and not area.encloses(cr):
			continue
		b = cr if first else b.merge(cr)
		first = false
	return b


static func cell_of(v: Vector2) -> Vector2i:
	return Vector2i(floori((v.x + GRID_OFFSET) / CELL), floori((v.y + GRID_OFFSET) / CELL))


static func cell_rect(k: Vector2i) -> Rect2:
	return Rect2(k.x * CELL - GRID_OFFSET, k.y * CELL - GRID_OFFSET, CELL, CELL)


## Cuts every visible map shape into per-cell pieces. Runs again whenever shapes are added or
## un-hidden. Camp shapes are revealed from the start.
func _rebuild() -> void:
	_pieces.clear()
	for r in rects:
		if r.get("hidden", false):
			continue
		var rr: Rect2 = r.rect
		var a := cell_of(rr.position + Vector2(0.01, 0.01))
		var b := cell_of(rr.end - Vector2(0.01, 0.01))
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				var k := Vector2i(x, y)
				var piece := rr.intersection(cell_rect(k))
				if piece.get_area() <= 0.001:
					continue
				_pieces.get_or_add(k, []).append([piece, r.kind, r])
				if r.kind == "camp":
					_reveal(k)


func _signature() -> int:
	var h := rects.size() * 1000
	for r in rects:
		if r.get("hidden", false):
			h += 1
	return h


func _reveal(k: Vector2i) -> void:
	if revealed.has(k) or not _pieces.has(k):
		return
	revealed[k] = true
	for piece in _pieces[k]:
		piece[2].seen = true


## Reveals everything (screenshots, debugging).
func reveal_all() -> void:
	if _signature() != _sig:
		_sig = _signature()
		_rebuild()
	for k in _pieces:
		_reveal(k)


## Reveals what you can see from `p` (world x, z): nearby cells, and the whole of any room
## you're standing in.
func reveal_around(p: Vector2) -> void:
	if _signature() != _sig:
		_sig = _signature()
		_rebuild()
	var c := cell_of(p)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var k := c + Vector2i(dx, dy)
			if cell_rect(k).get_center().distance_to(p) <= REVEAL_RADIUS:
				_reveal(k)
	for piece in _pieces.get(c, []):
		if AREA_KINDS.has(piece[1]) and piece[0].grow(0.01).has_point(p):
			var rr: Rect2 = piece[2].rect
			var a := cell_of(rr.position + Vector2(0.01, 0.01))
			var b := cell_of(rr.end - Vector2(0.01, 0.01))
			for y in range(a.y, b.y + 1):
				for x in range(a.x, b.x + 1):
					_reveal(Vector2i(x, y))


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	reveal_around(Vector2(player.global_position.x, player.global_position.z))
	if track_rect.size != Vector2.ZERO:
		_milestone_clock -= delta
		if _milestone_clock <= 0.0:
			_milestone_clock = 0.5
			check_milestones()
	queue_redraw()


## How much of the map has been revealed (0..1, by cells); used by tests. With `within`, only
## cells whose centre lies inside it count (e.g. one dungeon's bounds).
func explored_share(within := Rect2(), kinds: Array = []) -> float:
	if _signature() != _sig:
		_sig = _signature()
		_rebuild()
	if _pieces.is_empty():
		return 0.0
	if within.size == Vector2.ZERO and kinds.is_empty():
		return revealed.size() / float(_pieces.size())
	var total := 0
	var seen := 0
	for k in _pieces:
		if kinds.size() > 0 and not _pieces[k].any(func(pc): return kinds.has(pc[1])):
			continue
		if within.size == Vector2.ZERO or within.has_point(cell_rect(k).get_center()):
			total += 1
			if revealed.has(k):
				seen += 1
	return seen / float(maxi(total, 1))


## Step 68: this trip's share of the field's walkable map cells revealed, and the milestones it
## has crossed (each once; `milestone_reached` fires with its index).
func trip_share() -> float:
	return explored_share(track_rect, WALK_KINDS)


func check_milestones() -> void:
	for i in milestones.update(trip_share()):
		milestone_reached.emit(i)


## A new trip: forget what was uncovered of the field (the camp shapes stay revealed).
func start_trip(field_rect: Rect2) -> void:
	for k in revealed.keys():
		if field_rect.has_point(cell_rect(k).get_center()):
			revealed.erase(k)
	for r in rects:
		if field_rect.encloses(r.rect):
			r.seen = false
	track_rect = field_rect
	milestones.reset()


## The extra mark on a hazard tile (HAZARD_MARKS), in the tile's middle.
func _draw_hazard_mark(kind: String, whole: Rect2, col: Color) -> void:
	var mark: String = HAZARD_MARKS.get(kind, "")
	if mark == "":
		return
	var c := whole.get_center()
	var r := minf(minf(whole.size.x, whole.size.y) * 0.22, 1.6)
	if mark == "ring":
		draw_arc(c, r, 0.0, TAU, 14, col, 0.7)
	elif mark == "dash":   # a dashed line: a beam
		for i in 3:
			var x := (float(i) - 1.0) * r * 1.1
			draw_line(c + Vector2(x - r * 0.35, 0), c + Vector2(x + r * 0.35, 0), col, 0.8)
	elif mark == "dots":
		for i in 3:
			draw_circle(c + Vector2((float(i) - 1.0) * r * 0.9, 0), 0.35, col)
	elif mark == "bars":   # a laser run: upright bars, the purge wall's shape
		for i in 4:
			var x := (float(i) - 1.5) * r * 0.6
			draw_line(c + Vector2(x, -r), c + Vector2(x, r), col, 0.7)
	elif mark == "spiral":   # a gravity well: a curl drawn inwards
		draw_arc(c, r, 0.0, TAU * 0.8, 14, col, 0.7)
		draw_arc(c, r * 0.5, PI, PI + TAU * 0.8, 10, col, 0.7)
	elif mark == "waves":   # a tide ring: two swells
		for k in 2:
			var y := (float(k) - 0.5) * r * 0.9
			draw_polyline(PackedVector2Array([c + Vector2(-r, y), c + Vector2(-r * 0.4, y - r * 0.4),
				c + Vector2(r * 0.4, y + r * 0.4), c + Vector2(r, y)]), col, 0.7)
	elif mark == "rungs":   # a moonlight bridge: two rails and rungs
		draw_line(c + Vector2(-r, -r * 0.5), c + Vector2(r, -r * 0.5), col, 0.7)
		draw_line(c + Vector2(-r, r * 0.5), c + Vector2(r, r * 0.5), col, 0.7)
		for k in 3:
			var x := (float(k) - 1.0) * r * 0.7
			draw_line(c + Vector2(x, -r * 0.5), c + Vector2(x, r * 0.5), col, 0.7)
	elif mark == "chevrons":   # low gravity: things drift up
		for k in 2:
			var y := (float(k) - 0.5) * r * 1.1
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.6, y + r * 0.3), c + Vector2(0, y - r * 0.3),
				c + Vector2(r * 0.6, y + r * 0.3)]), col, 0.7)
	elif mark == "asterisk":   # a falling star: a plus and a cross
		for a in 4:
			var d := Vector2.from_angle(PI * 0.25 * a) * r
			draw_line(c - d, c + d, col, 0.7)
	elif mark == "linked":   # a constellation: three stars on a line
		draw_polyline(PackedVector2Array([c + Vector2(-r, r * 0.4), c + Vector2(0, -r * 0.5), c + Vector2(r, r * 0.3)]), col, 0.6)
		for q in [Vector2(-r, r * 0.4), Vector2(0, -r * 0.5), Vector2(r, r * 0.3)]:
			draw_circle(c + q, 0.5, col)
	elif mark == "scallops":   # a cloud gap: cloud bumps
		for k in 3:
			draw_arc(c + Vector2((float(k) - 1.0) * r * 0.7, 0), r * 0.4, PI, TAU, 8, col, 0.7)
	elif mark == "uparrow":   # an updraft: an arrow pointing up
		draw_line(c + Vector2(0, r), c + Vector2(0, -r), col, 0.7)
		draw_line(c + Vector2(0, -r), c + Vector2(-r * 0.5, -r * 0.2), col, 0.7)
		draw_line(c + Vector2(0, -r), c + Vector2(r * 0.5, -r * 0.2), col, 0.7)
	elif mark == "rays":   # a sunbeam: a line with a bounce
		draw_polyline(PackedVector2Array([c + Vector2(-r, r * 0.5), c + Vector2(0, -r * 0.4), c + Vector2(r, r * 0.5)]), col, 0.8)
	elif mark == "sun":   # a glare zone: a disc with ticks
		draw_arc(c, r * 0.45, 0.0, TAU, 12, col, 0.7)
		for k in 4:
			var a := float(k) * PI * 0.5 + PI * 0.25
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.7, c + Vector2(cos(a), sin(a)) * r, col, 0.7)
	elif mark == "burst":   # a solar flare: an eight-point star
		for k in 4:
			var a := float(k) * PI * 0.25
			draw_line(c - Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a), sin(a)) * r, col, 0.7)
	elif mark == "arrow":
		draw_line(c - Vector2(r, 0), c + Vector2(r, 0), col, 0.7)
		draw_line(c + Vector2(r, 0), c + Vector2(r * 0.4, -r * 0.5), col, 0.7)
		draw_line(c + Vector2(r, 0), c + Vector2(r * 0.4, r * 0.5), col, 0.7)
	else:
		draw_line(c - Vector2(r, r), c + Vector2(r, r), col, 0.7)
		draw_line(c - Vector2(r, -r), c + Vector2(r, -r), col, 0.7)


## The Gate Siege's marks (step 416), each a shape of its own: the lanes red lines, a maw a spiked mouth, a plinth a blue
## ring (filled once a ward stands on it, crossed out while it is choked), the Wardheart a blue diamond that flashes when
## it takes a leak. Like everything else here, only what lies in an uncovered cell is drawn.
func _draw_siege(origin: Vector2) -> void:
	var u := 1.0 if not expanded else 1.7
	for s in get_tree().get_nodes_in_group("gate_siege"):
		for line in siege_segments(s.map_lanes()):
			draw_line(line[0] - origin, line[1] - origin, Color(UiStyle.danger(), 0.65), 0.7 * u)
		for m in s.map_marks():
			if m.kind != "offer" and (m.kind == "target" or _revealed(m.at)):   # the order's pin shows before you have been there
				_draw_siege_mark(m, Vector2(m.at.x, m.at.z) - origin, u)


## The stretches of the lanes that may be drawn: both ends uncovered.
func siege_segments(lanes: Array) -> Array:
	var out := []
	for pts in lanes:
		for i in range(1, pts.size()):
			if _revealed(pts[i - 1]) and _revealed(pts[i]):
				out.append([Vector2(pts[i - 1].x, pts[i - 1].z), Vector2(pts[i].x, pts[i].z)])
	return out


func _draw_siege_mark(m: Dictionary, at: Vector2, u: float) -> void:
	var ink := Color(0.03, 0.05, 0.08, 0.9)
	match m.kind:
		"maw":
			var r := (2.7 if m.heart else 2.1) * u
			var star := PackedVector2Array()
			for i in 16:
				star.append(at + Vector2.from_angle(TAU * i / 16.0) * r * (1.0 if i % 2 == 0 else 0.62))
			draw_colored_polygon(star, UiStyle.danger())
			draw_circle(at, r * 0.38, ink)
			if m.heart:
				draw_arc(at, r * 1.25, 0.0, TAU, 20, UiStyle.danger(), 0.5 * u)
		"plinth":
			draw_circle(at, 1.5 * u, ink)
			draw_arc(at, 1.15 * u, 0.0, TAU, 16, UiStyle.safe(), 0.6 * u)
			if m.built:
				draw_circle(at, 0.7 * u, UiStyle.safe())
			if m.choked:
				for d in [Vector2(1, 1), Vector2(1, -1)]:
					draw_line(at - d * 1.2 * u, at + d * 1.2 * u, UiStyle.danger(), 0.6 * u)
		"target":   # step 500: attack here (a red crosshair, its own shape)
			draw_circle(at, 3.4 * u, ink)
			draw_arc(at, 2.4 * u, 0.0, TAU, 20, UiStyle.danger(), 0.7 * u)
			for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				draw_line(at + d * 1.2 * u, at + d * 3.6 * u, UiStyle.danger(), 0.7 * u)
		"wardheart":
			var hit: float = m.hit
			var r2 := (2.3 + hit) * u
			for q in [[r2 + 0.7 * u, ink], [r2, UiStyle.safe().lerp(Color.WHITE, hit)]]:
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -q[0]), at + Vector2(q[0] * 0.75, 0), at + Vector2(0, q[0]), at + Vector2(-q[0] * 0.75, 0)]), q[1])
			if hit > 0.0:
				draw_arc(at, r2 * 1.5, 0.0, TAU, 20, Color(UiStyle.danger(), hit), 0.7 * u)


func _draw_event_marks(origin: Vector2) -> void:
	for ev in event_marks:
		if not _revealed(ev.at):
			continue
		var at := Vector2(ev.at.x, ev.at.z) - origin
		var u := 1.0 if not expanded else 2.2
		draw_circle(at, 2.6 * u, Color(0.03, 0.05, 0.08, 0.9))
		if ev.get("failed", false):   # it got away: a grey cross, never the check mark (step 719)
			for k: float in [-1.0, 1.0]:
				draw_line(at + Vector2(-1.2, -1.2 * k) * u, at + Vector2(1.2, 1.2 * k) * u, UiStyle.DIM, 0.7 * u)
		elif ev.done:
			var col := UiStyle.safe()
			draw_polyline(PackedVector2Array([at + Vector2(-1.4, 0.1) * u, at + Vector2(-0.4, 1.2) * u,
				at + Vector2(1.5, -1.3) * u]), col, 0.7 * u)
		else:
			var col := Color(1.0, 0.8, 0.3)
			draw_line(at + Vector2(0, -1.6) * u, at + Vector2(0, 0.4) * u, col, 0.8 * u)
			draw_circle(at + Vector2(0, 1.3) * u, 0.45 * u, col)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.07, 0.94 if expanded else 0.72))
	if not is_instance_valid(player):
		return
	var center := size * 0.5
	var yaw: float = rig.rotation.y if is_instance_valid(rig) else 0.0
	var origin := Vector2(player.global_position.x, player.global_position.z)
	var zoom := PX_PER_M
	if expanded:
		# The whole explored map, north up, framed to fit.
		var b := seen_bounds().grow(6.0)
		origin = b.get_center()
		zoom = minf(size.x / maxf(b.size.x, 1.0), size.y / maxf(b.size.y, 1.0))
		yaw = 0.0
	# World (x, z) → map: relative to the player, scaled, turned so the camera's forward is up.
	draw_set_transform(center, yaw, Vector2(zoom, zoom))
	for k in revealed:
		for piece in _pieces.get(k, []):
			var rr: Rect2 = piece[0]
			var col: Color = KIND_COLORS.get(piece[1], Color.GRAY)
			if HAZARD_KINDS.has(piece[1]):
				# Floor hazards: a tinted tile with a bright edge, so they read as ground, not items.
				var whole: Rect2 = piece[2].rect
				draw_rect(Rect2(rr.position - origin, rr.size), Color(col, 0.4))
				draw_rect(Rect2(whole.position - origin, whole.size).grow(-0.4), col, false, 0.8)
				_draw_hazard_mark(piece[1], Rect2(whole.position - origin, whole.size), col)
			else:
				# A hair larger, so neighbouring pieces don't leave seams.
				draw_rect(Rect2(rr.position - origin, rr.size).grow(0.05), col)
	for n in get_tree().get_nodes_in_group("interactables"):
		var icon: String = n.map_icon()
		if icon == "" or is_dungeon_door(n) or not _revealed(n.global_position):
			continue
		var at := Vector2(n.global_position.x, n.global_position.z) - origin
		var half := 1.1 if not expanded else 2.2
		draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), ICON_COLORS.get(icon, Color.WHITE))
		if icon == "valve":   # a dark cross on the tile: a valve reads by shape, not only green (GDD 16)
			draw_rect(Rect2(at - Vector2(half, 0.3), Vector2(half * 2.0, 0.6)), Color(0.05, 0.1, 0.05))
			draw_rect(Rect2(at - Vector2(0.3, half), Vector2(0.6, half * 2.0)), Color(0.05, 0.1, 0.05))
	_draw_siege(origin)
	_draw_event_marks(origin)
	# A hunt's quarry: its trail, wherever you've explored (older prints fainter).
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Enemy) or e.is_dead() or e.trail.is_empty():
			continue
		var n: int = e.trail.size()
		for i in n:
			var tp: Vector3 = e.trail[i]
			if _revealed(tp):
				draw_circle(Vector2(tp.x, tp.z) - origin, 0.7 if not expanded else 1.4,
					Color(1.0, 0.55, 0.25, 0.25 + 0.6 * float(i + 1) / n))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead() or not _revealed(e.global_position) or (e is Enemy and e.veiled):
			continue
		var at := Vector2(e.global_position.x, e.global_position.z) - origin
		var big: bool = e is Enemy and (e.boss_rank != "" or e.title != "")
		draw_circle(at, 1.9 if big else 0.8, UiStyle.danger())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.75, 0.85), false, 2.0)
	_draw_compass(rig.rotation.y if is_instance_valid(rig) else 0.0)
	_draw_big_marks(origin, yaw, zoom)
	draw_set_transform(center, yaw, Vector2(zoom, zoom))
	_draw_player(origin)   # over the big marks: standing by the beetle, you still see yourself
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- The big marks (step 649) ---------------------------------------------------------------------

## A field's way into a dungeon. "Way out" doors, Ordeals and lifts are doors too and stay small squares.
static func is_dungeon_door(n: Node) -> bool:
	var field := n.get_parent() as FieldArea
	if field == null or not (n is DungeonDoor):
		return false
	return field.gate_door == n or (field is SkyreachField and (field as SkyreachField).sanctum_doors.values().has(n) and (field as SkyreachField).is_marked(n))


## The Orrery Citadel's own film has shown you where it is (step 673), uncovered ground or not.
static func _shown_to_you(n: Node) -> bool:
	var sky := n.get_parent() as SkyreachField
	return sky != null and sky.sanctum_doors.get("citadel") == n


## In the place you're in: a door revealed in the field must not pull its pin from inside a dungeon far away.
func _here(p: Vector3) -> bool:
	return area.size == Vector2.ZERO or area.has_point(Vector2(p.x, p.z))


## What gets a big mark now: {kind: "dungeon" | "wick" | "offer", at: Vector3, name: String, radius: float}.
## A door only once uncovered; the Glimmerwick always (your lifeline); the offer while it is on the table.
func big_marks() -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group("interactables"):
		if is_dungeon_door(n) and (_revealed(n.global_position) or _shown_to_you(n)) and _here(n.global_position):
			out.append({"kind": "dungeon", "at": n.global_position, "name": (n as DungeonDoor).title, "radius": 0.0})
	for s in get_tree().get_nodes_in_group("gate_siege"):
		for q in s.map_marks():
			if q.kind == "offer" and _here(q.at):
				out.append({"kind": "offer", "at": q.at, "name": "Offer: until wave %d" % q.wave, "radius": 0.0})
	for w: Glimmerwick in get_tree().get_nodes_in_group(Glimmerwick.GROUP):
		if _here(w.global_position):
			var c := w.circle
			out.append({"kind": "wick", "at": w.global_position, "name": "Glimmerwick",
				"radius": float(c.radius) * float(c.power) if not c.is_empty() else w.radius * w.dim})
	return out


## A world point (x, z) on the map, in the control's own pixels (the same turn and scale the map is drawn with).
static func to_map(world: Vector2, origin: Vector2, yaw: float, zoom: float, center: Vector2) -> Vector2:
	return center + (world - origin).rotated(yaw) * zoom


## Holds a point inside the map: {at, off: it lay outside, dir: from the middle towards it}.
static func pin_to_edge(at: Vector2, map_size: Vector2, inset: float = PIN_INSET) -> Dictionary:
	var half := map_size * 0.5 - Vector2(inset, inset)
	var d := at - map_size * 0.5
	if absf(d.x) <= half.x and absf(d.y) <= half.y:
		return {"at": at, "off": false, "dir": Vector2.ZERO}
	var k := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
	return {"at": map_size * 0.5 + d * k, "off": true, "dir": d.normalized()}


func _draw_big_marks(origin: Vector2, yaw: float, zoom: float) -> void:
	var u := 1.0 if not expanded else 1.6
	var font := ThemeDB.fallback_font
	for q in big_marks():
		var p := to_map(Vector2(q.at.x, q.at.z), origin, yaw, zoom, size * 0.5)
		if q.radius > 0.0:
			draw_circle(p, q.radius * zoom, Color(WICK_COLOR, 0.14))
			draw_arc(p, q.radius * zoom, 0.0, TAU, 40, Color(WICK_COLOR, 0.85), 1.5)
		var pin := pin_to_edge(p, size)
		var at: Vector2 = pin.at
		var col: Color = UiStyle.GOLD
		match q.kind:
			"dungeon":
				_draw_gate(at, u)
			"wick":
				col = WICK_COLOR
				_draw_lantern(at, u)
			"offer":
				col = UiStyle.safe()
				_draw_offer(at, u)
		if pin.off:
			var side := Vector2(-pin.dir.y, pin.dir.x)
			var tip: Vector2 = at + pin.dir * 19.0 * u
			var tri := PackedVector2Array([tip, at + pin.dir * 12.0 * u + side * 6.0 * u, at + pin.dir * 12.0 * u - side * 6.0 * u])
			draw_colored_polygon(tri, col)
			draw_polyline(tri + PackedVector2Array([tri[0]]), UiStyle.INK, 1.0)
		if expanded:
			var fs := UiStyle.px(17)
			var tw := font.get_string_size(q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var t := at + Vector2(-tw * 0.5, 14.0 * u + fs)
			draw_string_outline(font, t, q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, UiStyle.INK)
			draw_string(font, t, q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## A dungeon: a pointed gateway, gold on ink, with its dark opening.
func _draw_gate(at: Vector2, u: float) -> void:
	var shape := func(w: float, h: float, base: float) -> PackedVector2Array:
		return PackedVector2Array([at + Vector2(-w, base), at + Vector2(-w, -h * 0.25), at + Vector2(-w * 0.55, -h * 0.75),
			at + Vector2(0, -h), at + Vector2(w * 0.55, -h * 0.75), at + Vector2(w, -h * 0.25), at + Vector2(w, base)])
	draw_colored_polygon(shape.call(11.0 * u, 13.0 * u, 10.0 * u), UiStyle.INK)
	draw_colored_polygon(shape.call(9.0 * u, 11.0 * u, 8.0 * u), UiStyle.GOLD)
	draw_colored_polygon(shape.call(4.0 * u, 5.0 * u, 8.0 * u), UiStyle.INK)


## The Glimmerwick: a lantern (a ring to carry it by, a cap, the lit glass).
func _draw_lantern(at: Vector2, u: float) -> void:
	u *= 0.85
	draw_circle(at, 11.0 * u, Color(UiStyle.INK, 0.9))
	draw_arc(at + Vector2(0, -6.0) * u, 3.0 * u, PI, TAU, 10, WICK_COLOR, 1.5 * u)
	draw_rect(Rect2(at + Vector2(-6, -6) * u, Vector2(12, 3) * u), WICK_COLOR)
	draw_rect(Rect2(at + Vector2(-4, -3) * u, Vector2(8, 9) * u), WICK_COLOR)
	draw_circle(at + Vector2(0, 1.5) * u, 2.5 * u, Color.WHITE)
	draw_rect(Rect2(at + Vector2(-5, 6) * u, Vector2(10, 2) * u), WICK_COLOR)


## The Wardheart's offer: a blue four-point star.
func _draw_offer(at: Vector2, u: float) -> void:
	for q in [[13.0, UiStyle.INK], [11.0, UiStyle.safe()], [4.0, Color.WHITE]]:
		var star := PackedVector2Array()
		for i in 8:
			star.append(at + Vector2.from_angle(TAU * i / 8.0 - PI * 0.5) * float(q[0]) * u * (1.0 if i % 2 == 0 else 0.42))
		draw_colored_polygon(star, q[1])


func _draw_player(origin: Vector2) -> void:
	# The player: an arrow pointing where the creature faces.
	var f: Vector3 = -player.global_transform.basis.z
	var dir := Vector2(f.x, f.z).normalized()
	var side := Vector2(-dir.y, dir.x)
	var k := 1.0 if not expanded else 2.2
	var tip := Vector2(player.global_position.x, player.global_position.z) - origin
	draw_colored_polygon(PackedVector2Array([tip + dir * 2.2 * k, tip - dir * 1.2 * k + side * 1.3 * k,
		tip - dir * 1.2 * k - side * 1.3 * k]), Color(1.0, 0.75, 0.3))


## Compass (step 99, H4). North is world -z (the Spire lies north of the camp). The map turns by the
## camera yaw (draw_set_transform), so a world direction lands on screen at `d.rotated(yaw)`.
const COMPASS_DIRS := {"N": Vector2(0, -1), "E": Vector2(1, 0), "S": Vector2(0, 1), "W": Vector2(-1, 0)}


## Where a world direction (x, z) points on the map for a camera yaw (unit vector; up is (0, -1)).
static func compass_screen_dir(world_dir: Vector2, yaw: float) -> Vector2:
	return world_dir.normalized().rotated(yaw)


## The camera's heading as a world angle clockwise from north (0 = north, PI/2 = east).
static func heading_from_yaw(yaw: float) -> float:
	var f := Vector2(-sin(yaw), -cos(yaw))
	return fposmod(atan2(f.x, -f.y), TAU)


func _draw_compass(yaw: float) -> void:
	var font := ThemeDB.fallback_font
	if not expanded:
		# A ring on the edge; it turns with the map. N is bigger, bold and has a tick.
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 12.0
		for key in COMPASS_DIRS:
			var d := compass_screen_dir(COMPASS_DIRS[key], yaw)
			var north: bool = key == "N"
			var col: Color = UiStyle.north() if north else UiStyle.DIM
			var fs := UiStyle.px(17 if north else 11)
			if north:
				draw_line(c + d * (r + 3.0), c + d * (r + 11.0), col, 2.5)
			var tw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			var at := c + d * (r - 2.0) - Vector2(tw.x * 0.5, -fs * 0.35)
			draw_string(font, at, key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))
			draw_string(font, at + Vector2(-0.6, -0.6), key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			if north:
				draw_string(font, at + Vector2(0.6, -0.6), key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	else:
		# Full map is north up: a compass rose in the corner with the camera's facing as an arrow.
		var rc := Vector2(size.x - 64.0, 72.0)
		var rr := 34.0
		draw_circle(rc, rr + 12.0, Color(0.02, 0.04, 0.07, 0.85))
		draw_arc(rc, rr, 0.0, TAU, 40, Color(UiStyle.AQUA, 0.5), 1.5)
		for key in COMPASS_DIRS:
			var d: Vector2 = COMPASS_DIRS[key]
			var north: bool = key == "N"
			draw_line(rc + d * (rr - 8.0), rc + d * (rr + 2.0), UiStyle.north() if north else UiStyle.DIM, 2.0)
			var fs := UiStyle.px(20 if north else 13)
			var tw := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			draw_string(font, rc + d * (rr + 14.0) - Vector2(tw.x * 0.5, -fs * 0.35), key,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.north() if north else UiStyle.TEXT)
		var h := heading_from_yaw(rig.rotation.y if is_instance_valid(rig) else 0.0)
		var hd := Vector2(sin(h), -cos(h))
		var sd := Vector2(-hd.y, hd.x)
		draw_colored_polygon(PackedVector2Array([rc + hd * (rr - 6.0), rc - hd * 6.0 + sd * 5.0,
			rc - hd * 6.0 - sd * 5.0]), UiStyle.GOLD)


func _revealed(p: Vector3) -> bool:
	return revealed.has(cell_of(Vector2(p.x, p.z)))
