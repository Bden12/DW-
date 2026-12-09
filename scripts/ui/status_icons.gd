class_name StatusIcons
extends RefCounted
## Status icons drawn in code (GDD 15 §A): one simple, bold glyph per status on a transparent
## 64 px square, used by the HUD row, the middle of a field and the marks over a buffed enemy.
## The glyph is light; whatever shows it adds the rim (red = debuff on you, blue = buff on you,
## gold = an enemy's buff).

const SIZE := 64
## Glyph colour per status.
const TINT := {
	Enums.Status.BURN: Color(1.0, 0.55, 0.2), Enums.Status.BLEED: Color(0.95, 0.25, 0.3),
	Enums.Status.POISON: Color(0.6, 1.0, 0.35), Enums.Status.CHILL: Color(0.85, 0.97, 1.0),
	Enums.Status.NUMB: Color(0.75, 0.85, 1.0), Enums.Status.SHOCK: Color(1.0, 0.95, 0.4),
	Enums.Status.WEAKEN: Color(0.85, 0.7, 1.0), Enums.Status.EXPOSED: Color(1.0, 0.6, 0.5),
	Enums.Status.BIND: Color(0.7, 0.9, 0.5), Enums.Status.BLIND: Color(0.6, 0.6, 0.7),
	Enums.Status.RALLIED: Color(1.0, 0.82, 0.3), Enums.Status.FORTIFIED: Color(1.0, 0.82, 0.3),
	Enums.Status.HASTENED: Color(1.0, 0.82, 0.3),
}

static var _cache := {}


static func texture(kind: Enums.Status) -> ImageTexture:
	if _cache.has(kind):
		return _cache[kind]
	var t := ImageTexture.create_from_image(image(kind))
	_cache[kind] = t
	return t


static func image(kind: Enums.Status) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c: Color = TINT.get(kind, Color.WHITE)
	match kind:
		Enums.Status.BURN:   # a flame: a teardrop pointing up, a hot core
			_poly(img, [Vector2(32, 6), Vector2(46, 30), Vector2(48, 44), Vector2(40, 56), Vector2(24, 56),
				Vector2(16, 44), Vector2(18, 30), Vector2(26, 38)], c)
			_poly(img, [Vector2(32, 30), Vector2(39, 44), Vector2(36, 54), Vector2(28, 54), Vector2(25, 44)], Color(1, 0.95, 0.6))
		Enums.Status.BLEED, Enums.Status.POISON:   # a drop (poison gets bubbles)
			_disc(img, Vector2(32, 40), 14.0, c)
			_poly(img, [Vector2(32, 6), Vector2(45.5, 36), Vector2(18.5, 36)], c)
			if kind == Enums.Status.POISON:
				_disc(img, Vector2(27, 40), 4.0, Color(0.2, 0.45, 0.1))
				_disc(img, Vector2(37, 46), 3.0, Color(0.2, 0.45, 0.1))
		Enums.Status.CHILL:   # a snowflake: three crossed bars with tips
			for a: float in [0.0, PI / 3.0, 2.0 * PI / 3.0]:
				var d := Vector2(cos(a), sin(a)) * 24.0
				_line(img, Vector2(32, 32) - d, Vector2(32, 32) + d, 3.5, c)
				for sg: float in [-1.0, 1.0]:
					var tip := Vector2(32, 32) + d * 0.62 * sg
					_line(img, tip, tip + d.rotated(0.8) * 0.3 * sg, 2.5, c)
					_line(img, tip, tip + d.rotated(-0.8) * 0.3 * sg, 2.5, c)
		Enums.Status.NUMB:   # an hourglass: everything slows
			_poly(img, [Vector2(16, 8), Vector2(48, 8), Vector2(34, 32), Vector2(48, 56), Vector2(16, 56), Vector2(30, 32)], c)
			_poly(img, [Vector2(22, 12), Vector2(42, 12), Vector2(32, 26)], Color(0.25, 0.3, 0.45))
			_line(img, Vector2(12, 7), Vector2(52, 7), 3.0, c)
			_line(img, Vector2(12, 57), Vector2(52, 57), 3.0, c)
		Enums.Status.SHOCK:   # a lightning bolt
			_poly(img, [Vector2(38, 4), Vector2(16, 36), Vector2(30, 36), Vector2(24, 60), Vector2(48, 26),
				Vector2(34, 26)], c)
		Enums.Status.WEAKEN:   # a fist with an arrow down
			_rect(img, Rect2(14, 10, 22, 18), c)
			_rect(img, Rect2(14, 6, 5, 6), c)
			_rect(img, Rect2(20, 6, 5, 6), c)
			_rect(img, Rect2(26, 6, 5, 6), c)
			_line(img, Vector2(46, 10), Vector2(46, 48), 4.0, c)
			_poly(img, [Vector2(36, 42), Vector2(56, 42), Vector2(46, 58)], c)
		Enums.Status.EXPOSED:   # a cracked shield
			_poly(img, [Vector2(12, 10), Vector2(52, 10), Vector2(50, 36), Vector2(32, 58), Vector2(14, 36)], c)
			_line(img, Vector2(34, 10), Vector2(28, 26), 3.0, Color(0.2, 0.05, 0.05))
			_line(img, Vector2(28, 26), Vector2(37, 36), 3.0, Color(0.2, 0.05, 0.05))
			_line(img, Vector2(37, 36), Vector2(31, 52), 3.0, Color(0.2, 0.05, 0.05))
		Enums.Status.BIND:   # two chain links
			_ring(img, Vector2(23, 32), 12.0, 4.0, c)
			_ring(img, Vector2(41, 32), 12.0, 4.0, c)
		Enums.Status.RALLIED:   # a banner on a pole
			_line(img, Vector2(18, 6), Vector2(18, 60), 4.0, c)
			_poly(img, [Vector2(20, 8), Vector2(54, 14), Vector2(44, 22), Vector2(54, 30), Vector2(20, 34)], c)
		Enums.Status.FORTIFIED:   # a whole shield with a boss
			_poly(img, [Vector2(12, 8), Vector2(52, 8), Vector2(50, 36), Vector2(32, 58), Vector2(14, 36)], c)
			_disc(img, Vector2(32, 28), 7.0, Color(0.55, 0.38, 0.08))
		Enums.Status.HASTENED:   # three chevrons
			for i in 3:
				var x := 12.0 + i * 13.0
				_line(img, Vector2(x, 14), Vector2(x + 14, 32), 4.0, c)
				_line(img, Vector2(x + 14, 32), Vector2(x, 50), 4.0, c)
		_:
			_disc(img, Vector2(32, 32), 18.0, c)
	return img


# --- A tiny rasteriser (anti-aliased by 2×2 supersampling of the coverage test) ---------------

static func _plot(img: Image, x: int, y: int, c: Color, cover: float) -> void:
	if cover <= 0.0 or x < 0 or y < 0 or x >= SIZE or y >= SIZE:
		return
	var under := img.get_pixel(x, y)
	var a := c.a * cover
	var out_a := a + under.a * (1.0 - a)
	if out_a <= 0.0:
		return
	var rgb := (Color(c.r, c.g, c.b) * a + Color(under.r, under.g, under.b) * under.a * (1.0 - a)) / out_a
	img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, out_a))


## Fills the pixels inside `box` (the shape's bounds) where `inside` holds.
static func _fill(img: Image, inside: Callable, c: Color, box: Rect2) -> void:
	box = box.grow(1.0).intersection(Rect2(0, 0, SIZE, SIZE))
	for y in range(int(box.position.y), int(ceil(box.end.y))):
		for x in range(int(box.position.x), int(ceil(box.end.x))):
			var n := 0
			for sub: Vector2 in [Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
				if inside.call(Vector2(x, y) + sub):
					n += 1
			_plot(img, x, y, c, n / 4.0)


static func _disc(img: Image, center: Vector2, r: float, c: Color) -> void:
	_fill(img, func(p: Vector2): return p.distance_to(center) <= r, c, Rect2(center - Vector2(r, r), Vector2(r, r) * 2.0))


static func _ring(img: Image, center: Vector2, r: float, w: float, c: Color) -> void:
	var o := r + w
	_fill(img, func(p: Vector2): return absf(p.distance_to(center) - r) <= w * 0.5, c, Rect2(center - Vector2(o, o), Vector2(o, o) * 2.0))


static func _rect(img: Image, r: Rect2, c: Color) -> void:
	_fill(img, func(p: Vector2): return r.has_point(p), c, r)


static func _line(img: Image, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	_fill(img, func(p: Vector2): return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= w * 0.5, c,
		Rect2(a, Vector2.ZERO).expand(b).grow(w))


static func _poly(img: Image, pts: Array, c: Color) -> void:
	if pts.size() < 3:
		return
	var poly := PackedVector2Array(pts)
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	_fill(img, func(p: Vector2): return Geometry2D.is_point_in_polygon(p, poly), c, box)
