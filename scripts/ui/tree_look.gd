class_name TreeLook
extends RefCounted
## Step 701 (GDD 16 "The passive tree page"): what each passive and element tree looks like on `TreeMap`: its plate's material and motif
## (`tree_plate.gdshader`), how its links are cut, its emblem, and the colour of what you own there. That colour means "yours" and nothing
## else: every other state is BONE, told apart by shape. These trees receive light and keep still; the ascendancy (AscendancyLook)
## is the page that gives light off: no glow, sparks, moving texture or second ring here.
## A new form needs a row in DATA, a plate in the shader and an emblem in `draw_mark`.

const BONE := Color(0.80, 0.77, 0.72)
const FACE := Color(0.030, 0.032, 0.040)   ## an empty socket, a groove's floor

## plate: the shader's material; ground: its colour; own: what is yours; link: how a link is cut (TreeMap.link_path).
const DATA := {
	&"cindrel": {"plate": 0, "ground": Color(0.130, 0.105, 0.092), "own": Color(1.0, 0.80, 0.52), "link": "soft"},
	&"pyrefang": {"plate": 1, "ground": Color(0.125, 0.075, 0.066), "own": Color(1.0, 0.50, 0.12), "link": "claw"},
	&"magmaul": {"plate": 2, "ground": Color(0.108, 0.092, 0.088), "own": Color(1.0, 0.36, 0.10), "link": "crack"},
	&"flarelock": {"plate": 3, "ground": Color(0.055, 0.092, 0.102), "own": Color(1.0, 0.68, 0.28), "link": "arc"},
	&"ashveil": {"plate": 4, "ground": Color(0.082, 0.066, 0.120), "own": Color(0.80, 0.66, 1.0), "link": "brush"},
	&"el_fire": {"plate": 5, "ground": Color(0.105, 0.068, 0.052), "own": Color(1.0, 0.55, 0.20), "link": "seam"},
	&"el_water": {"plate": 6, "ground": Color(0.052, 0.082, 0.112), "own": Color(0.45, 0.80, 1.0), "link": "wave"},
	&"el_thunder": {"plate": 7, "ground": Color(0.092, 0.096, 0.108), "own": Color(0.90, 0.80, 0.28), "link": "bolt"},
	&"el_dark": {"plate": 8, "ground": Color(0.066, 0.052, 0.088), "own": Color(0.76, 0.56, 1.0), "link": "thread"},
	&"el_ground": {"plate": 9, "ground": Color(0.083, 0.069, 0.052), "own": Color(0.96, 0.84, 0.62), "link": "square"},
}


static func of(id: StringName) -> Dictionary:
	return DATA.get(id, DATA[&"cindrel"])


static func own(id: StringName) -> Color:
	return of(id).own


## The UiIcon kind that draws a tree's emblem.
static func icon(id: StringName) -> String:
	return "tree_" + String(id)


# --- What a node does, as an icon -----------------------------------------------------------------

const STAT_ICON := {Enums.Stat.HP: "heart", Enums.Stat.MP: "disk_mp", Enums.Stat.STR: "weapon", Enums.Stat.DEF: "board",
	Enums.Stat.SPI: "spell", Enums.Stat.WIS: "book", Enums.Stat.SPD: "st_hastened"}
const EFFECT_ICON := {"mp": "disk_mp", "heal": "heart", "hp": "heart", "barrier": "ord_ward", "damage_buff": "upgrade", "dmg_stack": "upgrade",
	"nova": "hazard", "detonate": "hazard", "timed_mod": "blunt", "push": "ord_press", "focus": "search", "crit_window": "shot", "next_spell": "spell"}
const MOD_ICON := {&"hit_dmg": "weapon", &"crit_chance": "shot", &"crit_dmg": "shot", &"dmg_taken": "board", &"dodge": "st_hastened", &"guard_block": "board",
	&"parry_window": "ord_hold", &"charge_speed": "blunt", &"charge_ready": "blunt", &"charge_cost": "blunt", &"spell_cost": "disk_mp", &"spell_dmg": "spell", &"spell_crit": "spell",
	&"ember_trail": "st_burn", &"burst_radius": "hazard", &"react_cd": "clock", &"react_dmg": "hazard", &"aim_speed": "search", &"blast_width": "hazard",
	&"healing": "heart", &"hit_mp": "disk_mp", &"blood_cast": "st_bleed", &"no_hold_guard": "board", &"combo_cap": "slash"}
const BURST_OF := {&"pyre": "fire", &"tide": "water", &"storm": "thunder", &"maw": "dark", &"quake": "ground"}
const TRIGGER_ICON := {&"kill": "enemy", &"parry": "ord_hold", &"guard": "board", &"charged": "blunt", &"finisher": "slash", &"crit": "shot", &"spell_cast": "spell",
	&"spell_hit": "spell", &"dodge": "st_hastened", &"run": "st_hastened", &"shot_hit": "shot"}


## A small node shows its stat; a notable or keystone the status it deals in, else what it gives, else what sets it off.
static func glyph(n: Dictionary) -> String:
	if n.kind == PassiveTree.SMALL or (n.rule is Dictionary and n.rule.is_empty()):
		for st in n.pct:
			return STAT_ICON.get(st, "stats")
		return "stats"
	var r: Dictionary = n.rule[0] if n.rule is Array else n.rule
	var fx: Dictionary = r.get("effect", {})
	var st := int(fx.get("status", r.get("status", (r.get("per", {}) as Dictionary).get("status", 0))))
	if st > 0:
		return UiIcon.status_kind(st)
	if str(fx.get("kind", "")) == "element_burst":
		return "tree_el_" + str(BURST_OF.get(fx.get("burst", &""), "fire"))
	if EFFECT_ICON.has(str(fx.get("kind", ""))):
		return EFFECT_ICON[str(fx.kind)]
	for key in [[MOD_ICON, r.get("mod", &"")], [TRIGGER_ICON, r.get("trigger", &"")]]:
		if key[0].has(key[1]):
			return key[0][key[1]]
	return "offer"


# --- Emblems --------------------------------------------------------------------------------------

## A tree's emblem, `k` its half size. A form's is the mark of its ascendancy's capstone, so the two pages are one family's.
static func draw_mark(ci: CanvasItem, id: StringName, at: Vector2, k: float, col: Color) -> void:
	match id:
		&"cindrel":     # a flame's leaf over a hearth stone
			_leaf(ci, at + Vector2(0, k * 0.62), k * 1.6, k * 0.62, 0.16, col)
			ci.draw_line(at + Vector2(-k * 0.7, k * 0.9), at + Vector2(k * 0.7, k * 0.9), col, k * 0.2, true)
		&"magmaul":     # a mountain with its top open
			_fill(ci, PackedVector2Array([at + Vector2(-k * 1.05, k * 0.8), at + Vector2(-k * 0.36, -k * 0.28), at + Vector2(-k * 0.12, -k * 0.08), at + Vector2(k * 0.1, -k * 0.3),
				at + Vector2(k * 0.36, -k * 0.24), at + Vector2(k * 1.05, k * 0.8)]), col)
			for b in [[Vector2(-0.34, -0.72), 0.15], [Vector2(0.05, -0.92), 0.2], [Vector2(0.44, -0.66), 0.13]]:
				ci.draw_circle(at + b[0] * k, b[1] * k, col)
		&"flarelock":   # a burst in the sights
			for n in 8:
				var d := Vector2.from_angle(TAU * n / 8.0)
				ci.draw_line(at + d * k * 0.34, at + d * k * (1.0 if n % 2 == 0 else 0.7), col, maxf(1.5, k * 0.125), true)
			ci.draw_circle(at, k * 0.2, col)
		&"ashveil":     # an open eye, a flame for its pupil
			var lids := PackedVector2Array()
			for n in 17:
				var t := n / 16.0 * 2.0 - 1.0
				lids.append(at + Vector2(t * k * 1.1, -(1.0 - t * t) * k * 0.62))
			for n in range(15, -1, -1):
				var t := n / 16.0 * 2.0 - 1.0
				lids.append(at + Vector2(t * k * 1.1, (1.0 - t * t) * k * 0.62))
			ci.draw_polyline(lids, col, maxf(1.5, k * 0.105), true)
			_fill(ci, PackedVector2Array([at + Vector2(0, -k * 0.52), at + Vector2(k * 0.24, k * 0.06), at + Vector2(k * 0.14, k * 0.36), at + Vector2(-k * 0.14, k * 0.36), at + Vector2(-k * 0.24, k * 0.06)]), col)
		&"el_fire":     # three flames, the middle one tall
			_leaf(ci, at + Vector2(0, k * 0.9), k * 1.85, k * 0.5, 0.08, col)
			_leaf(ci, at + Vector2(-k * 0.55, k * 0.9), k * 1.05, k * 0.34, -0.25, col)
			_leaf(ci, at + Vector2(k * 0.55, k * 0.9), k * 1.05, k * 0.34, 0.25, col)
		&"el_water":    # a wave curling over
			var curl := PackedVector2Array()
			for n in 30:
				var t := n / 29.0
				curl.append(at + Vector2(k * 0.12, -k * 0.12) + Vector2.from_angle(PI * 0.5 + t * TAU * 1.08) * k * lerpf(0.86, 0.14, t))
			ci.draw_polyline(curl, col, maxf(1.6, k * 0.19), true)
			ci.draw_line(at + Vector2(-k, k * 0.76), at + Vector2(k, k * 0.76), col, maxf(1.6, k * 0.19), true)
		&"el_thunder":  # a bolt
			_fill(ci, PackedVector2Array([at + Vector2(k * 0.30, -k), at + Vector2(-k * 0.55, k * 0.14), at + Vector2(-k * 0.04, k * 0.14), at + Vector2(-k * 0.30, k), at + Vector2(k * 0.55, -k * 0.22), at + Vector2(k * 0.04, -k * 0.22)]), col)
		&"el_dark":     # a jaw: three fangs over two
			for n in 5:
				var above := n < 3
				var x: float = (n - 1.0) * k * 0.62 if above else (n - 3.5) * k * 0.62
				var gum: float = -k * (0.86 - 0.16 * absf(n - 1.0)) if above else k * 0.82
				var tip: float = k * 0.24 if above else -k * 0.20
				_fill(ci, PackedVector2Array([at + Vector2(x - k * 0.28, gum), at + Vector2(x + k * 0.28, gum), at + Vector2(x, tip)]), col)
		&"el_ground":   # steps of stone, split
			for n in 3:
				var w: float = k * [1.0, 0.72, 0.42][n]
				var y: float = k * (0.52 - 0.56 * n)
				ci.draw_rect(Rect2(at + Vector2(-w, y - k * 0.2), Vector2(w - k * 0.07, k * 0.42)), col)
				ci.draw_rect(Rect2(at + Vector2(k * 0.07, y - k * 0.2), Vector2(w - k * 0.07, k * 0.42)), col)
		_:              # three claw cuts
			for n in 3:
				var x := (n - 1) * k * 0.55
				var tall := k * (1.0 if n == 1 else 0.8)
				var side := Vector2(k * 0.17, k * 0.05)
				_fill(ci, PackedVector2Array([at + Vector2(x + k * 0.32, -tall), at + Vector2(x, 0) + side, at + Vector2(x - k * 0.32, tall), at + Vector2(x, 0) - side]), col)


static func _leaf(ci: CanvasItem, foot: Vector2, h: float, w: float, lean: float, col: Color) -> void:
	var p := PackedVector2Array()
	for side in [1.0, -1.0]:
		for n in 12:
			var t := n / 12.0 if side > 0.0 else 1.0 - n / 12.0
			p.append(foot + Vector2(lean * h * t * t + side * w * sqrt(t) * (1.0 - t) * 2.2, -h * t))
	_fill(ci, p, col)


## A filled shape with a soft edge.
static func _fill(ci: CanvasItem, poly: PackedVector2Array, col: Color) -> void:
	ci.draw_colored_polygon(poly, col)
	var ring := poly.duplicate()
	ring.append(poly[0])
	ci.draw_polyline(ring, col, 1.0, true)
