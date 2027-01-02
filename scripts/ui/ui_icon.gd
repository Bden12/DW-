class_name UiIcon
extends Control
## A small vector icon drawn in code (no image files), on a rounded tile. `kind` picks the glyph
## (weapon types, armor, relic, chip, disk, gold, shard, ...), `color` tints it, and `pips`
## (0-5) draws rarity pips along the bottom edge, so rarity never rests on colour alone.

const KINDS := ["slash", "blunt", "shot", "cast", "weapon", "core", "board", "relic", "chip", "disk",
	"gold", "shard", "stats", "bag", "save", "quit", "back", "evolve", "mode", "spell", "upgrade", "corrupt",
	"disk_hp", "disk_mp", "disk_purge", "disk_cure", "disk_gate", "disk_seed", "disk_cap", "lamp", "moss", "bank", "new", "controls", "map", "quick", "material", "parts", "prime_heart", "sapstone", "scrap", "faultglass", "pure_cut", "blightseed", "aether_core", "chest", "respec", "lock", "none", "book", "enemy", "hazard", "clock", "heart", "dice", "flag", "search",
	"st_burn", "st_bleed", "st_poison", "st_chill", "st_numb", "st_shock", "st_weaken", "st_exposed",
	"st_bind", "st_blind", "st_rallied", "st_fortified", "st_hastened", "st_sundered", "st_hush",
	"ord_surround", "ord_press", "ord_shield_wall", "ord_pincer", "ord_volley", "ord_hold", "ord_ward"]

var kind := "none"
var color := UiStyle.AQUA
var pips := 0
var tile := true
var glow := 0.0
## Statuses: the share of the time that's left (1 = full). The spent part is shaded over, like a
## clock hand sweeping round from the top.
var sweep := 1.0


static func make(p_kind: String, p_color: Color = UiStyle.AQUA, p_size: float = 40.0, p_pips: int = 0, p_tile: bool = true) -> UiIcon:
	var i := UiIcon.new()
	i.kind = p_kind
	i.color = p_color
	i.pips = p_pips
	i.tile = p_tile
	i.custom_minimum_size = Vector2(p_size, p_size)
	i.size = Vector2(p_size, p_size)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


## The glyph for a status (Enums.Status), "st_<name>".
static func status_kind(status: int) -> String:
	return "st_" + String(Enums.STATUS_NAMES[status]).to_lower()


## Each disk kind has its own shape (never only its colour); "disk" alone is for disks in general and empty slots.
static func disk_kind(d: DiskDef) -> String:
	return "disk_" + String(DiskDef.Kind.keys()[d.kind]).to_lower()


func set_sweep(v: float) -> void:
	if absf(v - sweep) > 0.004:
		sweep = v
		queue_redraw()


func set_look(p_kind: String, p_color: Color, p_pips: int = 0) -> void:
	if p_kind == kind and p_color == color and p_pips == pips:
		return
	kind = p_kind
	color = p_color
	pips = p_pips
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := Vector2(size.x, size.y) * 0.5
	if tile:
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(color.darkened(0.75), 0.85)
		bg.border_color = Color(color, 0.55 + 0.45 * glow)
		bg.set_border_width_all(1)
		bg.set_corner_radius_all(int(s * 0.18))
		draw_style_box(bg, Rect2(Vector2.ZERO, size))
	var k := s * (0.34 if tile else 0.46)   # glyph half-size
	var w := maxf(1.5, s * 0.06)
	var col := color.lightened(0.15)
	if kind.begins_with("tree_"):   # step 701: a passive or element tree's emblem
		TreeLook.draw_mark(self, StringName(kind.trim_prefix("tree_")), c, k * 0.95, col)
	match kind:
		"slash", "weapon":
			draw_line(c + Vector2(-k, k), c + Vector2(k * 0.85, -k * 0.85), col, w * 1.6)
			draw_line(c + Vector2(-k * 0.75, k * 0.15), c + Vector2(-k * 0.15, k * 0.75), col, w * 1.3)
			draw_circle(c + Vector2(-k, k), w * 1.1, col)
		"blunt":
			draw_line(c + Vector2(-k * 0.8, k), c + Vector2(k * 0.3, -k * 0.1), col, w * 1.4)
			var head := PackedVector2Array([c + Vector2(-k * 0.05, -k * 0.95), c + Vector2(k * 0.95, -k * 0.05),
				c + Vector2(k * 0.55, k * 0.35), c + Vector2(-k * 0.45, -k * 0.55)])
			draw_colored_polygon(head, col)
		"shot":
			draw_arc(c, k * 0.75, 0, TAU, 24, col, w)
			for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				draw_line(c + d * k * 0.35, c + d * k * 1.05, col, w)
			draw_circle(c, w * 0.9, col)
		"cast", "spell":
			_star(c, k, k * 0.38, 4, col)
			_star(c + Vector2(k * 0.7, -k * 0.7), k * 0.3, k * 0.12, 4, col)
		"core":
			var sh := PackedVector2Array([c + Vector2(-k * 0.85, -k * 0.85), c + Vector2(k * 0.85, -k * 0.85),
				c + Vector2(k * 0.85, k * 0.1), c + Vector2(0, k), c + Vector2(-k * 0.85, k * 0.1)])
			draw_colored_polygon(sh, Color(col, 0.35))
			draw_polyline(sh + PackedVector2Array([sh[0]]), col, w)
			draw_line(c + Vector2(0, -k * 0.6), c + Vector2(0, k * 0.6), col, w)
		"board":
			draw_rect(Rect2(c + Vector2(-k * 0.9, -k * 0.55), Vector2(k * 1.8, k * 1.1)), Color(col, 0.35))
			draw_rect(Rect2(c + Vector2(-k * 0.9, -k * 0.55), Vector2(k * 1.8, k * 1.1)), col, false, w)
			for i in 3:
				var x := -k * 0.5 + i * k * 0.5
				draw_line(c + Vector2(x, -k * 0.3), c + Vector2(x, k * 0.3), col, w * 0.8)
		"hook":   # step 532, the Starhook: a line up to a barbed hook
			draw_line(c + Vector2(k * 0.35, -k), c + Vector2(k * 0.35, k * 0.25), col, w * 1.3)
			draw_arc(c + Vector2(-k * 0.15, k * 0.25), k * 0.5, 0.0, PI, 14, col, w * 1.3)
			draw_line(c + Vector2(-k * 0.65, k * 0.25), c + Vector2(-k * 0.3, k * 0.05), col, w * 1.3)
		"lens":   # step 532, the Sunlens: a glass with rays round it
			draw_arc(c, k * 0.5, 0, TAU, 24, col, w * 1.3)
			for i in 8:
				var ray := Vector2.from_angle(TAU * i / 8.0)
				draw_line(c + ray * k * 0.72, c + ray * k, col, w)
		"relic":
			draw_arc(c + Vector2(0, k * 0.2), k * 0.7, 0, TAU, 24, col, w * 1.3)
			_diamond(c + Vector2(0, -k * 0.55), k * 0.45, col)
		"chip":
			draw_rect(Rect2(c - Vector2(k, k) * 0.6, Vector2(k, k) * 1.2), Color(col, 0.35))
			draw_rect(Rect2(c - Vector2(k, k) * 0.6, Vector2(k, k) * 1.2), col, false, w)
			for i in 3:
				var o := -k * 0.4 + i * k * 0.4
				draw_line(c + Vector2(o, -k * 0.6), c + Vector2(o, -k), col, w * 0.8)
				draw_line(c + Vector2(o, k * 0.6), c + Vector2(o, k), col, w * 0.8)
		"disk", "quick":
			draw_circle(c, k * 0.95, Color(col, 0.35))
			draw_arc(c, k * 0.95, 0, TAU, 28, col, w)
			draw_arc(c, k * 0.3, 0, TAU, 16, col, w)
			draw_arc(c, k * 0.62, -0.9, 0.2, 8, Color(1, 1, 1, 0.6), w * 0.8)
		"disk_hp":   # a thick cross
			draw_rect(Rect2(c + Vector2(-k * 0.32, -k * 0.95), Vector2(k * 0.64, k * 1.9)), col)
			draw_rect(Rect2(c + Vector2(-k * 0.95, -k * 0.32), Vector2(k * 1.9, k * 0.64)), col)
		"disk_mp":   # a flask: a narrow neck over a full belly
			draw_line(c + Vector2(-k * 0.45, -k * 0.95), c + Vector2(k * 0.45, -k * 0.95), col, w * 1.2)
			draw_line(c + Vector2(-k * 0.25, -k * 0.95), c + Vector2(-k * 0.25, -k * 0.1), col, w)
			draw_line(c + Vector2(k * 0.25, -k * 0.95), c + Vector2(k * 0.25, -k * 0.1), col, w)
			draw_circle(c + Vector2(0, k * 0.4), k * 0.6, col)
		"disk_seed":   # step 409: a seed in a claw, light coming off it
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k * 0.62), c + Vector2(k * 0.42, 0), c + Vector2(0, k * 0.55), c + Vector2(-k * 0.42, 0)]), col)
			draw_arc(c + Vector2(0, k * 0.1), k * 0.72, 0.35, PI - 0.35, 12, col, w)
			for a in [-2.45, -PI / 2.0, -0.7]:
				draw_line(c + Vector2.from_angle(a) * k * 0.85, c + Vector2.from_angle(a) * k * 1.25, col, w)
		"lamp":   # step 409: a lantern, its flame showing
			draw_arc(c + Vector2(0, -k * 0.8), k * 0.3, PI, TAU, 10, col, w)
			draw_line(c + Vector2(-k * 0.55, -k * 0.72), c + Vector2(k * 0.55, -k * 0.72), col, w * 1.3)
			draw_polyline(PackedVector2Array([c + Vector2(-k * 0.45, -k * 0.66), c + Vector2(-k * 0.62, k * 0.7), c + Vector2(k * 0.62, k * 0.7), c + Vector2(k * 0.45, -k * 0.66)]), col, w)
			draw_line(c + Vector2(-k * 0.75, k * 0.86), c + Vector2(k * 0.75, k * 0.86), col, w * 1.6)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k * 0.4), c + Vector2(k * 0.24, k * 0.15), c + Vector2(0, k * 0.45), c + Vector2(-k * 0.24, k * 0.15)]), col)
		"wave":   # step 735: a breaking wave over flat water
			draw_arc(c + Vector2(-k * 0.05, k * 0.1), k * 0.75, PI, TAU * 0.93, 20, col, w * 1.5)
			draw_arc(c + Vector2(k * 0.3, -k * 0.05), k * 0.35, -PI * 0.35, PI * 0.8, 14, col, w * 1.3)
			draw_line(c + Vector2(-k, k * 0.75), c + Vector2(k, k * 0.75), col, w * 1.3)
		"sac":   # step 742: a swollen sac with its eggs
			draw_arc(c + Vector2(0, k * 0.12), k * 0.8, 0.0, TAU, 24, col, w * 1.4)
			for v in [Vector2(-0.3, 0.3), Vector2(0.28, 0.38), Vector2(0.02, -0.12)]:
				draw_circle(c + v * k, k * 0.22, col)
			draw_line(c + Vector2(0, -k * 0.68), c + Vector2(k * 0.2, -k), col, w * 1.3)
		"heat":   # a coil over its flame
			for y in [-0.75, -0.35, 0.05]:
				draw_arc(c + Vector2(0, k * y), k * 0.5, PI * 0.05, PI * 0.95, 10, col, w * 1.4)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, k * 0.1), c + Vector2(k * 0.4, k * 0.95), c + Vector2(-k * 0.4, k * 0.95)]), col)
		"lock_on":   # a sight closing on a dot
			draw_circle(c, k * 0.2, col)
			for a in 4:
				draw_arc(c, k * 0.75, TAU * a / 4.0 + 0.3, TAU * a / 4.0 + 1.27, 8, col, w * 1.5)
				draw_line(c + Vector2.from_angle(TAU * a / 4.0) * k * 0.55, c + Vector2.from_angle(TAU * a / 4.0) * k, col, w * 1.3)
		"leash":   # a broken ring and its chain
			draw_arc(c + Vector2(-k * 0.3, k * 0.25), k * 0.55, PI * 0.0, PI * 1.6, 16, col, w * 1.6)
			draw_arc(c + Vector2(k * 0.5, -k * 0.55), k * 0.3, 0.0, TAU, 12, col, w * 1.3)
			draw_line(c + Vector2(k * 0.12, -k * 0.2), c + Vector2(k * 0.28, -k * 0.34), col, w * 1.3)
		"moss":   # step 413: a tuft of glowmoss, three beads of light on stalks
			for v in [Vector2(-0.6, -0.15), Vector2(0, -0.6), Vector2(0.6, -0.05)]:
				draw_line(c + Vector2(v.x * 0.35, 0.75) * k, c + v * k, col, w)
				draw_circle(c + v * k, k * 0.27, col)
			draw_arc(c + Vector2(0, k * 0.95), k * 0.75, PI * 1.1, PI * 1.9, 12, col, w * 1.4)
		"disk_cap":   # step 409: a squat iron pot, its fuse lit
			draw_circle(c + Vector2(-k * 0.12, k * 0.3), k * 0.68, col)
			draw_line(c + Vector2(k * 0.28, -k * 0.25), c + Vector2(k * 0.62, -k * 0.66), col, w * 1.4)
			for a in [-2.0, -1.0, 0.0, 0.9]:
				var at := c + Vector2(k * 0.72, -k * 0.78)
				draw_line(at + Vector2.from_angle(a) * k * 0.14, at + Vector2.from_angle(a) * k * 0.44, col, w)
		"disk_purge":   # something driven out: four arrowheads flying from an empty middle
			for i in 4:
				var d := Vector2.from_angle(TAU * i / 4.0 + PI / 4.0)
				var side := d.orthogonal() * k * 0.42
				draw_colored_polygon(PackedVector2Array([c + d * k * 1.2, c + d * k * 0.55 + side, c + d * k * 0.55 - side]), col)
			draw_arc(c, k * 0.25, 0, TAU, 12, col, w)
		"disk_cure":   # a bandage across the tile, its pad marked with dots
			var along := Vector2(1, -1).normalized()
			var across := along.orthogonal() * k * 0.38
			var strip := PackedVector2Array([c - along * k * 1.2 + across, c + along * k * 1.2 + across,
				c + along * k * 1.2 - across, c - along * k * 1.2 - across])
			draw_colored_polygon(strip, Color(col, 0.4))
			draw_polyline(strip + PackedVector2Array([strip[0]]), col, w)
			for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				draw_circle(c + o * k * 0.22, w * 0.7, col)
		"disk_gate":   # an archway on a sill
			draw_arc(c + Vector2(0, -k * 0.2), k * 0.7, PI, TAU, 16, col, w * 1.5)
			draw_line(c + Vector2(-k * 0.7, -k * 0.2), c + Vector2(-k * 0.7, k * 0.85), col, w * 1.5)
			draw_line(c + Vector2(k * 0.7, -k * 0.2), c + Vector2(k * 0.7, k * 0.85), col, w * 1.5)
			draw_line(c + Vector2(-k, k * 0.9), c + Vector2(k, k * 0.9), col, w * 1.2)
			_diamond(c + Vector2(0, k * 0.15), k * 0.4, col)
		"gold":
			draw_circle(c, k * 0.9, col)
			draw_arc(c, k * 0.6, 0, TAU, 20, color.darkened(0.35), w)
		"shard", "material":
			_diamond(c, k, col)
			draw_line(c + Vector2(0, -k), c + Vector2(0, k), Color(1, 1, 1, 0.55), w * 0.6)
		"parts":   # step 707, Weapon Parts: a hexagonal nut
			var nut := PackedVector2Array()
			for i in 7:
				nut.append(c + Vector2.from_angle(TAU * i / 6.0) * k * 0.95)
			draw_colored_polygon(nut.slice(0, 6), Color(col, 0.35))
			draw_polyline(nut, col, w * 1.2)
			draw_arc(c, k * 0.42, 0, TAU, 20, col, w * 1.2)
		"prime_heart":   # a cut heart: facets run down to the point
			var hp := PackedVector2Array([c + Vector2(0, k * 0.95), c + Vector2(-k * 0.95, -k * 0.15), c + Vector2(-k * 0.5, -k * 0.85),
				c + Vector2(0, -k * 0.4), c + Vector2(k * 0.5, -k * 0.85), c + Vector2(k * 0.95, -k * 0.15)])
			draw_colored_polygon(hp, Color(col, 0.35))
			draw_polyline(hp + PackedVector2Array([hp[0]]), col, w * 1.2)
			draw_polyline(PackedVector2Array([hp[1], c + Vector2(-k * 0.35, 0), c + Vector2(k * 0.35, 0), hp[5]]), col, w * 0.8)
			for x in [-0.35, 0.35]:
				draw_line(c + Vector2(k * x, 0), hp[0], col, w * 0.8)
		"sapstone":   # a drop of hardened sap
			var drop := PackedVector2Array([c + Vector2(0, -k)])
			for i in 13:
				drop.append(c + Vector2(0, k * 0.3) + Vector2.from_angle(-0.5 + (PI + 1.0) * i / 12.0) * k * 0.66)
			draw_colored_polygon(drop, col)
			draw_arc(c + Vector2(0, k * 0.3), k * 0.38, PI * 0.55, PI, 8, Color(1, 1, 1, 0.65), w)
		"scrap":   # a torn plate with two rivet holes
			var plate := PackedVector2Array([c + Vector2(-k * 0.9, -k * 0.6), c + Vector2(k * 0.3, -k * 0.8), c + Vector2(k * 0.45, -k * 0.3), c + Vector2(k * 0.95, -k * 0.1),
				c + Vector2(k * 0.5, k * 0.25), c + Vector2(k * 0.6, k * 0.8), c + Vector2(-k * 0.75, k * 0.7)])
			draw_colored_polygon(plate, Color(col, 0.35))
			draw_polyline(plate + PackedVector2Array([plate[0]]), col, w * 1.2)
			draw_circle(c + Vector2(-k * 0.5, -k * 0.25), w * 1.1, col)
			draw_circle(c + Vector2(-k * 0.4, k * 0.35), w * 1.1, col)
		"faultglass":   # three splinters of glass
			for v in [[Vector2(-0.15, -1.0), Vector2(0.25, 0.35), Vector2(-0.35, 0.95)], [Vector2(0.5, -0.5), Vector2(0.95, 0.4), Vector2(0.4, 0.9)], [Vector2(-0.6, -0.35), Vector2(-0.5, 0.75), Vector2(-0.98, 0.3)]]:
				draw_colored_polygon(PackedVector2Array([c + v[0] * k, c + v[1] * k, c + v[2] * k]), col)
		"pure_cut":   # a brilliant seen from above
			var ring := PackedVector2Array()
			for i in 9:
				ring.append(c + Vector2.from_angle(TAU * i / 8.0 + PI / 8.0) * k * 0.95)
			draw_polyline(ring, col, w * 1.2)
			for i in 8:
				draw_line(ring[i], c + Vector2.from_angle(TAU * i / 8.0) * k * 0.45, col, w * 0.7)
				draw_line(c + Vector2.from_angle(TAU * i / 8.0) * k * 0.45, c + Vector2.from_angle(TAU * (i + 1) / 8.0) * k * 0.45, col, w)
		"blightseed":   # a seed with a hooked sprout
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k * 0.25), c + Vector2(k * 0.55, k * 0.3), c + Vector2(0, k), c + Vector2(-k * 0.55, k * 0.3)]), col)
			draw_arc(c + Vector2(k * 0.35, -k * 0.35), k * 0.38, PI * 0.9, PI * 1.9, 12, col, w * 1.3)
		"aether_core":   # an orb in a tilted ring
			draw_circle(c, k * 0.5, col)
			var orb := PackedVector2Array()
			for i in 25:
				orb.append(c + (Vector2.from_angle(TAU * i / 24.0) * Vector2(1.05, 0.38) * k).rotated(-0.5))
			draw_polyline(orb, col, w)
		"chest":   # a lidded chest, its clasp in the middle
			draw_rect(Rect2(c + Vector2(-k * 0.9, -k * 0.1), Vector2(k * 1.8, k * 0.9)), Color(col, 0.35))
			draw_rect(Rect2(c + Vector2(-k * 0.9, -k * 0.1), Vector2(k * 1.8, k * 0.9)), col, false, w)
			draw_polyline(PackedVector2Array([c + Vector2(-k * 0.9, -k * 0.1), c + Vector2(-k * 0.65, -k * 0.75), c + Vector2(k * 0.65, -k * 0.75), c + Vector2(k * 0.9, -k * 0.1)]), col, w)
			draw_rect(Rect2(c + Vector2(-k * 0.18, -k * 0.22), Vector2(k * 0.36, k * 0.42)), col)
		"respec":   # an arrow turning back on itself
			draw_arc(c, k * 0.72, -PI * 0.35, PI * 1.25, 24, col, w * 1.4)
			draw_colored_polygon(PackedVector2Array([c + Vector2(k * 0.05, -k * 0.95), c + Vector2(k * 0.75, -k * 0.85), c + Vector2(k * 0.4, -k * 0.25)]), col)
		"stats":
			for i in 3:
				var hgt: float = [0.8, 1.5, 1.15][i] * k
				draw_rect(Rect2(c + Vector2(-k * 0.85 + i * k * 0.65, k * 0.9 - hgt), Vector2(k * 0.45, hgt)), col)
		"bag":
			draw_rect(Rect2(c + Vector2(-k * 0.8, -k * 0.35), Vector2(k * 1.6, k * 1.3)), Color(col, 0.35))
			draw_rect(Rect2(c + Vector2(-k * 0.8, -k * 0.35), Vector2(k * 1.6, k * 1.3)), col, false, w)
			draw_arc(c + Vector2(0, -k * 0.35), k * 0.42, PI, TAU, 12, col, w)
		"save":
			draw_rect(Rect2(c - Vector2(k, k) * 0.85, Vector2(k, k) * 1.7), col, false, w)
			draw_rect(Rect2(c + Vector2(-k * 0.45, -k * 0.85), Vector2(k * 0.9, k * 0.6)), col)
		"quit", "back":
			var dir := -1.0
			draw_line(c + Vector2(k * 0.9, 0), c + Vector2(-k * 0.7, 0), col, w * 1.3)
			draw_line(c + Vector2(-k * 0.8, 0), c + Vector2(-k * 0.2, -k * 0.6 * -dir), col, w * 1.3)
			draw_line(c + Vector2(-k * 0.8, 0), c + Vector2(-k * 0.2, k * 0.6 * -dir), col, w * 1.3)
		"evolve", "upgrade":
			for i in 2:
				var y := k * 0.45 - i * k * 0.7
				draw_polyline(PackedVector2Array([c + Vector2(-k * 0.75, y + k * 0.45), c + Vector2(0, y - k * 0.25),
					c + Vector2(k * 0.75, y + k * 0.45)]), col, w * 1.4)
		"corrupt":   # a crystal cracked down the middle
			draw_polyline(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.65, -k * 0.15), c + Vector2(0, k),
				c + Vector2(-k * 0.65, -k * 0.15), c + Vector2(0, -k)]), col, w)
			draw_polyline(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.2, -k * 0.4), c + Vector2(-k * 0.2, -k * 0.05),
				c + Vector2(k * 0.16, k * 0.3), c + Vector2(0, k)]), col, w)
		"mode":
			var hexa := PackedVector2Array()
			for i in 7:
				hexa.append(c + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * k * 0.9)
			draw_polyline(hexa, col, w)
			draw_circle(c, k * 0.3, col)
		"bank":
			draw_rect(Rect2(c + Vector2(-k * 0.9, k * 0.55), Vector2(k * 1.8, k * 0.3)), col)
			for i in 3:
				draw_rect(Rect2(c + Vector2(-k * 0.7 + i * k * 0.55, -k * 0.2), Vector2(k * 0.25, k * 0.7)), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k, -k * 0.3), c + Vector2(0, -k), c + Vector2(k, -k * 0.3)]), col)
		"clock":   # step 545: a stopwatch, its button on top
			draw_arc(c + Vector2(0, k * 0.12), k * 0.82, 0, TAU, 28, col, w * 1.3)
			draw_line(c + Vector2(0, k * 0.12), c + Vector2(0, -k * 0.42), col, w * 1.3)
			draw_line(c + Vector2(0, k * 0.12), c + Vector2(k * 0.36, k * 0.3), col, w * 1.3)
			draw_line(c + Vector2(-k * 0.28, -k), c + Vector2(k * 0.28, -k), col, w * 1.8)
		"search":   # step 554: a magnifying glass
			draw_arc(c + Vector2(-k, -k) * 0.2, k * 0.65, 0, TAU, 28, col, w * 1.4)
			draw_line(c + Vector2(k, k) * 0.28, c + Vector2(k, k) * 0.95, col, w * 2.0)
		"heart":   # one life
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, k * 0.95), c + Vector2(-k * 0.95, -k * 0.1), c + Vector2(-k * 0.85, -k * 0.62),
				c + Vector2(-k * 0.45, -k * 0.82), c + Vector2(0, -k * 0.42), c + Vector2(k * 0.45, -k * 0.82), c + Vector2(k * 0.85, -k * 0.62), c + Vector2(k * 0.95, -k * 0.1)]), col)
		"dice":   # a die showing five
			draw_rect(Rect2(c - Vector2(k, k) * 0.85, Vector2(k, k) * 1.7), col, false, w * 1.3)
			for at in [Vector2.ZERO, Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(-0.45, 0.45), Vector2(0.45, 0.45)]:
				draw_circle(c + at * k, w * 1.0, col)
		"flag":   # a finish line's flag
			draw_line(c + Vector2(-k * 0.65, k), c + Vector2(-k * 0.65, -k), col, w * 1.4)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.65, -k), c + Vector2(k * 0.9, -k * 0.75), c + Vector2(k * 0.45, -k * 0.35),
				c + Vector2(k * 0.9, k * 0.1), c + Vector2(-k * 0.65, k * 0.05)]), col)
		"offer":   # step 649: a four-point star, the map's mark for the Wardheart's offer
			var star := PackedVector2Array()
			for i in 8:
				star.append(c + Vector2.from_angle(TAU * i / 8.0 - PI * 0.5) * k * (1.0 if i % 2 == 0 else 0.42))
			draw_colored_polygon(star, col)
			draw_circle(c, k * 0.2, Color.WHITE)
		"new":
			var tri := PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, k * 0.8), c + Vector2(-k, k * 0.8), c + Vector2(0, -k)])
			draw_polyline(tri, col, w)
			draw_line(c + Vector2(0, -k * 0.35), c + Vector2(0, k * 0.25), col, w * 1.2)
			draw_circle(c + Vector2(0, k * 0.55), w * 0.8, col)
		"controls":
			draw_rect(Rect2(c + Vector2(-k, -k * 0.5), Vector2(k * 2, k)), col, false, w)
			draw_line(c + Vector2(-k * 0.6, 0), c + Vector2(-k * 0.2, 0), col, w)
			draw_line(c + Vector2(-k * 0.4, -k * 0.2), c + Vector2(-k * 0.4, k * 0.2), col, w)
			draw_circle(c + Vector2(k * 0.4, -k * 0.12), w * 0.9, col)
			draw_circle(c + Vector2(k * 0.62, k * 0.12), w * 0.9, col)
		"map":
			var fold := PackedVector2Array([c + Vector2(-k, -k * 0.7), c + Vector2(-k * 0.33, -k * 0.9), c + Vector2(k * 0.33, -k * 0.7),
				c + Vector2(k, -k * 0.9), c + Vector2(k, k * 0.7), c + Vector2(k * 0.33, k * 0.9), c + Vector2(-k * 0.33, k * 0.7),
				c + Vector2(-k, k * 0.9), c + Vector2(-k, -k * 0.7)])
			draw_polyline(fold, col, w)
		"book":
			# An open book: two pages meeting at a spine, lines of text on each.
			var l_page := PackedVector2Array([c + Vector2(0, -k * 0.7), c + Vector2(-k, -k * 0.9), c + Vector2(-k, k * 0.6), c + Vector2(0, k * 0.8)])
			var r_page := PackedVector2Array([c + Vector2(0, -k * 0.7), c + Vector2(k, -k * 0.9), c + Vector2(k, k * 0.6), c + Vector2(0, k * 0.8)])
			draw_colored_polygon(l_page, Color(col, 0.3))
			draw_colored_polygon(r_page, Color(col, 0.3))
			draw_polyline(l_page + PackedVector2Array([l_page[0]]), col, w)
			draw_polyline(r_page + PackedVector2Array([r_page[0]]), col, w)
			for i in 3:
				var y := -k * 0.3 + i * k * 0.35
				draw_line(c + Vector2(-k * 0.8, y), c + Vector2(-k * 0.2, y + k * 0.05), col, w * 0.7)
				draw_line(c + Vector2(k * 0.2, y + k * 0.05), c + Vector2(k * 0.8, y), col, w * 0.7)
		"enemy":
			# A horned skull: a round head, two eye slits, two horns.
			draw_circle(c + Vector2(0, k * 0.1), k * 0.75, Color(col, 0.3))
			draw_arc(c + Vector2(0, k * 0.1), k * 0.75, 0, TAU, 20, col, w)
			draw_line(c + Vector2(-k * 0.55, -k * 0.5), c + Vector2(-k * 0.9, -k * 1.0), col, w * 1.2)
			draw_line(c + Vector2(k * 0.55, -k * 0.5), c + Vector2(k * 0.9, -k * 1.0), col, w * 1.2)
			draw_line(c + Vector2(-k * 0.45, -k * 0.05), c + Vector2(-k * 0.1, k * 0.15), col, w * 1.3)
			draw_line(c + Vector2(k * 0.45, -k * 0.05), c + Vector2(k * 0.1, k * 0.15), col, w * 1.3)
			draw_line(c + Vector2(-k * 0.3, k * 0.6), c + Vector2(k * 0.3, k * 0.6), col, w)
		"hazard":
			# A warning triangle with a bang.
			var tri2 := PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, k * 0.8), c + Vector2(-k, k * 0.8)])
			draw_colored_polygon(tri2, Color(col, 0.28))
			draw_polyline(tri2 + PackedVector2Array([tri2[0]]), col, w * 1.2)
			draw_line(c + Vector2(0, -k * 0.35), c + Vector2(0, k * 0.2), col, w * 1.4)
			draw_circle(c + Vector2(0, k * 0.52), w * 0.9, col)
		"lock":
			draw_rect(Rect2(c + Vector2(-k * 0.7, -k * 0.1), Vector2(k * 1.4, k)), col)
			draw_arc(c + Vector2(0, -k * 0.1), k * 0.45, PI, TAU, 12, col, w * 1.2)
		_:
			if kind.begins_with("st_"):
				_status_glyph(kind, c, k, w, col)
			elif kind.begins_with("ord_"):
				_order_glyph(kind, c, k, w, col)
	if sweep < 0.999:
		# The spent share of a status's time, shaded from twelve o'clock round.
		var pts := PackedVector2Array([c])
		var spent := (1.0 - sweep) * TAU
		for i in 25:
			pts.append(c + Vector2.from_angle(-PI / 2 + spent * i / 24.0) * s * 0.72)
		if spent > 0.02:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.5))
	if pips > 0:
		var r := maxf(1.6, s * 0.045)
		var total := (pips - 1) * r * 3.0
		for i in pips:
			draw_circle(Vector2(c.x - total * 0.5 + i * r * 3.0, size.y - r * 2.2), r, color.lightened(0.3))


## The shield outline (a heater: flat top, point below), also drawn as the block glyph on damage numbers.
static func shield_polygon(c: Vector2, k: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-k * 0.8, -k * 0.85), c + Vector2(k * 0.8, -k * 0.85),
		c + Vector2(k * 0.8, k * 0.1), c + Vector2(0, k), c + Vector2(-k * 0.8, k * 0.1)])


## Status glyphs (GDD 17 A): fire, blood, venom, frost, numbness, lightning, a broken blade,
## a cracked shield, chains; the enemy buffs are a banner, a shield and speed chevrons.
func _status_glyph(id: String, c: Vector2, k: float, w: float, col: Color) -> void:
	match id:
		"st_burn":
			var flame := PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.55, -k * 0.1), c + Vector2(k * 0.6, k * 0.45),
				c + Vector2(0, k * 0.95), c + Vector2(-k * 0.6, k * 0.45), c + Vector2(-k * 0.4, -k * 0.2), c + Vector2(-k * 0.1, k * 0.05)])
			draw_colored_polygon(flame, col)
			draw_circle(c + Vector2(0, k * 0.45), k * 0.25, Color(1, 1, 1, 0.55))
		"st_bleed", "st_poison":
			var drop := PackedVector2Array([c + Vector2(0, -k)])
			for i in 13:
				drop.append(c + Vector2(0, k * 0.3) + Vector2.from_angle(-PI * 0.15 + PI * 1.3 * i / 12.0) * k * 0.62)
			draw_colored_polygon(drop, col)
			if id == "st_poison":
				draw_circle(c + Vector2(-k * 0.2, k * 0.25), w * 0.9, Color(0, 0, 0, 0.55))
				draw_circle(c + Vector2(k * 0.22, k * 0.45), w * 0.7, Color(0, 0, 0, 0.55))
		"st_chill", "st_numb":
			for i in 3:
				var d := Vector2.from_angle(PI / 2 + PI * i / 3.0) * k
				draw_line(c - d, c + d, col, w * 1.2)
				for e in [-1.0, 1.0]:
					var tip: Vector2 = c + d * e * 0.62
					var side: Vector2 = d.orthogonal().normalized() * k * 0.22
					draw_line(tip, tip + d * e * 0.25 + side, col, w)
					draw_line(tip, tip + d * e * 0.25 - side, col, w)
			if id == "st_numb":
				draw_arc(c, k * 1.05, 0, TAU, 24, col, w * 0.8)
				draw_line(c + Vector2(-k * 0.75, k * 0.75), c + Vector2(k * 0.75, -k * 0.75), col, w * 1.3)
		"st_blind":   # step 303: an eye with a bar across it
			var eye := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				eye.append(c + Vector2(cos(a) * k * 0.95, -sin(a) * k * 0.5))
			for i in 13:
				var a2 := PI + PI * i / 12.0
				eye.append(c + Vector2(cos(a2) * k * 0.95, -sin(a2) * k * 0.5))
			draw_polyline(eye, col, w)
			draw_circle(c, k * 0.28, col)
			draw_line(c + Vector2(-k * 0.8, k * 0.8), c + Vector2(k * 0.8, -k * 0.8), col, w * 1.3)
		"st_shock":
			draw_colored_polygon(PackedVector2Array([c + Vector2(k * 0.2, -k), c + Vector2(-k * 0.55, k * 0.1),
				c + Vector2(-k * 0.05, k * 0.1), c + Vector2(-k * 0.25, k), c + Vector2(k * 0.55, -k * 0.15),
				c + Vector2(k * 0.05, -k * 0.15)]), col)
		"st_weaken":
			draw_line(c + Vector2(-k * 0.8, k * 0.8), c + Vector2(-k * 0.1, k * 0.1), col, w * 1.6)
			draw_line(c + Vector2(k * 0.15, -k * 0.15), c + Vector2(k * 0.8, -k * 0.8), col, w * 1.6)
			draw_line(c + Vector2(k * 0.2, k * 0.25), c + Vector2(k * 0.2, k * 0.95), col, w * 1.2)
			draw_line(c + Vector2(k * 0.2, k * 0.95), c + Vector2(-k * 0.1, k * 0.65), col, w * 1.2)
			draw_line(c + Vector2(k * 0.2, k * 0.95), c + Vector2(k * 0.5, k * 0.65), col, w * 1.2)
		"st_exposed", "st_fortified":
			var sh := PackedVector2Array([c + Vector2(-k * 0.8, -k * 0.8), c + Vector2(k * 0.8, -k * 0.8),
				c + Vector2(k * 0.8, k * 0.1), c + Vector2(0, k), c + Vector2(-k * 0.8, k * 0.1), c + Vector2(-k * 0.8, -k * 0.8)])
			draw_colored_polygon(sh, Color(col, 0.3 if id == "st_exposed" else 0.6))
			draw_polyline(sh, col, w)
			if id == "st_exposed":
				draw_polyline(PackedVector2Array([c + Vector2(-k * 0.1, -k * 0.8), c + Vector2(k * 0.15, -k * 0.25),
					c + Vector2(-k * 0.15, k * 0.15), c + Vector2(k * 0.1, k * 0.7)]), Color(0, 0, 0, 0.8), w * 1.2)
		"st_sundered":   # step 234: a shield split down the middle, an X slammed over it
			for sx in [-1.0, 1.0]:
				var half := PackedVector2Array([c + Vector2(sx * k * 0.12, -k * 0.85), c + Vector2(sx * k * 0.85, -k * 0.85),
					c + Vector2(sx * k * 0.85, k * 0.1), c + Vector2(sx * k * 0.12, k * 0.95)])
				draw_colored_polygon(half, Color(col, 0.35))
				draw_polyline(half, col, w)
			draw_line(c + Vector2(-k * 0.95, -k * 0.95), c + Vector2(k * 0.95, k * 0.95), col, w * 1.8)
			draw_line(c + Vector2(k * 0.95, -k * 0.95), c + Vector2(-k * 0.95, k * 0.95), col, w * 1.8)
		"st_hush":   # step 404: a lamp's flame going out, a bar of dark across it
			draw_polyline(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.55, -k * 0.05), c + Vector2(k * 0.35, k * 0.6),
				c + Vector2(-k * 0.35, k * 0.6), c + Vector2(-k * 0.55, -k * 0.05), c + Vector2(0, -k)]), col, w)
			draw_line(c + Vector2(-k * 0.95, k * 0.75), c + Vector2(k * 0.95, -k * 0.6), col, w * 1.8)
		"st_injury":   # step 264: a lasting injury, a bone snapped in two with a jag between
			draw_line(c + Vector2(-k * 0.9, k * 0.5), c + Vector2(-k * 0.15, k * 0.05), col, w * 2.2)
			draw_line(c + Vector2(k * 0.15, -k * 0.05), c + Vector2(k * 0.9, -k * 0.5), col, w * 2.2)
			for e in [Vector2(-k * 0.9, k * 0.5), Vector2(k * 0.9, -k * 0.5)]:
				draw_circle(c + e, k * 0.2, col)
			draw_polyline(PackedVector2Array([c + Vector2(-k * 0.05, -k * 0.6), c + Vector2(k * 0.12, -k * 0.2),
				c + Vector2(-k * 0.12, k * 0.2), c + Vector2(k * 0.05, k * 0.6)]), col, w)
		"st_bind":
			for i in 3:
				var at := c + Vector2(-k * 0.6 + i * k * 0.6, -k * 0.6 + i * k * 0.6)
				draw_arc(at, k * 0.38, 0, TAU, 16, col, w * 1.2)
		"st_rallied":
			draw_line(c + Vector2(-k * 0.6, k), c + Vector2(-k * 0.6, -k), col, w * 1.3)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.6, -k), c + Vector2(k * 0.85, -k * 0.65),
				c + Vector2(-k * 0.6, -k * 0.1)]), col)
		"st_hastened":
			for i in 2:
				var x := -k * 0.55 + i * k * 0.6
				draw_polyline(PackedVector2Array([c + Vector2(x, -k * 0.7), c + Vector2(x + k * 0.5, 0),
					c + Vector2(x, k * 0.7)]), col, w * 1.5)


## A commander's orders (GDD 17 C): a closing ring, pressing chevrons, a row of shields, two
## arrows meeting, a volley of arrows, and a turn-back arrow (fall back to the banner).
func _order_glyph(id: String, c: Vector2, k: float, w: float, col: Color) -> void:
	match id:
		"ord_surround":
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6.0) * k * 0.85
				draw_line(c + d, c + d * 0.62, col, w * 1.3)
			draw_circle(c, k * 0.22, col)
		"ord_press":
			for i in 2:
				var y := -k * 0.7 + i * k * 0.7
				draw_polyline(PackedVector2Array([c + Vector2(-k * 0.75, y), c + Vector2(0, y + k * 0.6),
					c + Vector2(k * 0.75, y)]), col, w * 1.5)
		"ord_shield_wall":
			for i in 3:
				var x := -k * 0.66 + i * k * 0.66
				draw_colored_polygon(PackedVector2Array([c + Vector2(x - k * 0.28, -k * 0.5), c + Vector2(x + k * 0.28, -k * 0.5),
					c + Vector2(x + k * 0.28, k * 0.2), c + Vector2(x, k * 0.6), c + Vector2(x - k * 0.28, k * 0.2)]), col)
		"ord_pincer":
			for e in [-1.0, 1.0]:
				draw_line(c + Vector2(k * e, 0), c + Vector2(k * 0.3 * e, 0), col, w * 1.4)
				draw_polyline(PackedVector2Array([c + Vector2(k * 0.6 * e, -k * 0.35), c + Vector2(k * 0.25 * e, 0),
					c + Vector2(k * 0.6 * e, k * 0.35)]), col, w * 1.4)
		"ord_volley":
			for i in 3:
				var o := Vector2(-k * 0.5 + i * k * 0.5, k * 0.25 - i * k * 0.1)
				draw_line(c + o + Vector2(-k * 0.35, k * 0.55), c + o + Vector2(k * 0.25, -k * 0.55), col, w)
				draw_colored_polygon(PackedVector2Array([c + o + Vector2(k * 0.3, -k * 0.65), c + o + Vector2(k * 0.05, -k * 0.4),
					c + o + Vector2(k * 0.33, -k * 0.33)]), col)
		"ord_ward":
			# One tall shield (the commander cannot be hurt), a notch cut in its face.
			draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.7, -k * 0.7), c + Vector2(k * 0.7, -k * 0.7),
				c + Vector2(k * 0.7, k * 0.1), c + Vector2(0, k * 0.85), c + Vector2(-k * 0.7, k * 0.1)]), col)
			draw_line(c + Vector2(0, -k * 0.4), c + Vector2(0, k * 0.4), Color(0.1, 0.08, 0.04, 0.9), w * 1.3)
			draw_line(c + Vector2(-k * 0.35, -k * 0.05), c + Vector2(k * 0.35, -k * 0.05), Color(0.1, 0.08, 0.04, 0.9), w * 1.3)
		"ord_hold":
			draw_arc(c + Vector2(0, k * 0.05), k * 0.6, -PI * 0.1, PI * 1.1, 16, col, w * 1.4)
			var e := c + Vector2(0, k * 0.05) + Vector2.from_angle(PI * 1.1) * k * 0.6
			draw_colored_polygon(PackedVector2Array([e + Vector2(-k * 0.3, -k * 0.1), e + Vector2(k * 0.3, -k * 0.1),
				e + Vector2(0, -k * 0.45)]), col)


func _star(at: Vector2, outer: float, inner: float, points: int, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := TAU * i / (points * 2) - PI / 2
		pts.append(at + Vector2.from_angle(a) * (outer if i % 2 == 0 else inner))
	draw_colored_polygon(pts, col)


func _diamond(at: Vector2, k: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k), at + Vector2(k * 0.62, 0), at + Vector2(0, k), at + Vector2(-k * 0.62, 0)]), col)
