class_name AimReticle
extends Control
## The gun aim reticle (GDD 03 Player feel, GDD 16): drawn in screen space over the world point a
## shot will reach while the Aim button is held. Straight guns: a crosshair on the first thing the
## line hits, closing into a ring with four ticks over an enemy. Lobbed and burst rounds: a ring on
## the ground at the blast radius, with ticks pointing in when an enemy stands in it. The shape
## changes, not only the colour; blue (aether), never red (red means danger).

const AETHER := Color(0.45, 0.75, 1.0)
const LOCKED := Color(0.86, 1.0, 1.0)
const EDGE := 70.0   # px: how near the screen edge a crosshair may sit
const SHADOW := Color(0.02, 0.05, 0.1, 0.7)
const SUN := Color(1.0, 0.9, 0.5)       # the Sunlens beam: sunlight gold, never red

var player: PlayerController
## What is drawn this frame (PlayerController.aim_target); empty while not aiming.
var _t: Dictionary = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var on := is_instance_valid(player) and player.is_aiming() and player.camera_rig != null
	if not on:
		if visible:
			visible = false
		return
	visible = true
	_t = player.aim_target()
	queue_redraw()


func _screen(world: Vector3) -> Variant:
	var cam: Camera3D = player.camera_rig.camera
	if cam == null or cam.is_position_behind(world):
		return null
	return cam.unproject_position(world)


func _draw() -> void:
	if _t.is_empty() or not is_instance_valid(player):
		return
	if _t.has("beam"):
		_beam()
		return
	var at: Variant = _screen(_t.point)
	if at == null:
		return
	var locked: bool = _t.enemy != null
	if _t.ring:
		at = _screen(_t.ground)   # a ground ring is centred on the ground, not at chest height
		if at == null:
			return
	if not _t.ring:
		# A far crosshair stays on screen (the line still points the way).
		at = (at as Vector2).clamp(Vector2(EDGE, EDGE), size - Vector2(EDGE, EDGE))
	var col := LOCKED if locked else (UiStyle.safe() if SignalPalette.active() else AETHER)
	var muzzle: Variant = _screen(_t.from)
	if muzzle != null:
		_dotted(muzzle, at, Color(col, 0.4))
	if _t.ring:
		_ground_ring(at, col, locked)
	else:
		_crosshair(at, col, locked)


## The Sunlens (step 303, R4-03): a sun mark where the beam ends (a circle with eight rays, a different shape from the
## gun crosshair); filled when something rests on the beam, and an arc round it fills as that thing lights, burns or fades.
func _beam() -> void:
	var end: Variant = _screen(_t.beam[_t.beam.size() - 1])
	if end == null:
		return
	# Step 386: the light itself is drawn in the world (LensFx); here only the mark where it ends.
	sun_mark(self, end, _t.lit, _t.get("progress", -1.0))


## The sun mark at `at`: `lit` when something rests on the beam, `done` 0..1 how far along that thing is (below 0: nothing to fill).
## The Sunlens' film draws it too (step 558).
static func sun_mark(on: Control, at: Vector2, lit: bool, done: float) -> void:
	for pass_i in 2:
		var c := SHADOW if pass_i == 0 else SUN
		var w := 4.0 if pass_i == 0 else 2.0
		on.draw_arc(at, 8.0, 0.0, TAU, 20, c, w, true)
		for k in 8:
			var d := Vector2.from_angle(k * PI * 0.25)
			on.draw_line(at + d * 12.0, at + d * 18.0, c, w)
	if lit:
		on.draw_circle(at, 6.0, SUN)
	if done >= 0.0:
		on.draw_arc(at, 24.0, 0.0, TAU, 40, Color(SHADOW, 0.5), 6.0, true)
		on.draw_arc(at, 24.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(done, 0.0, 1.0), 40, SUN, 4.0, true)


func _crosshair(at: Vector2, col: Color, locked: bool) -> void:
	for pass_i in 2:
		var c := SHADOW if pass_i == 0 else col
		var w := 4.0 if pass_i == 0 else 2.0
		if locked:
			draw_arc(at, 13.0, 0.0, TAU, 28, c, w, true)
			for k in 4:
				var d := Vector2.from_angle(k * PI * 0.5 + PI * 0.25)
				draw_line(at + d * 13.0, at + d * 21.0, c, w)
		else:
			for k in 4:
				var d := Vector2.from_angle(k * PI * 0.5)
				draw_line(at + d * 6.0, at + d * 14.0, c, w)
	draw_circle(at, 2.0, col)


func _ground_ring(at: Vector2, col: Color, locked: bool) -> void:
	var pts := PackedVector2Array()
	var n := 40
	var center: Vector3 = _t.ground
	for i in n:
		var a := TAU * i / n
		var s: Variant = _screen(center + Vector3(cos(a), 0.0, sin(a)) * float(_t.radius))
		if s == null:
			return
		pts.append(s)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_colored_polygon(pts, Color(col, 0.14))
	draw_polyline(loop, SHADOW, 5.0, true)
	draw_polyline(loop, col, 2.5, true)
	if locked:
		# Ticks at four points of the rim pointing in: the shell will catch something.
		for k in 4:
			@warning_ignore("integer_division")
			var p: Vector2 = pts[k * n / 4]
			var inward := (at - p).normalized()
			draw_line(p, p + inward * 24.0, SHADOW, 5.0)
			draw_line(p, p + inward * 24.0, col, 2.5)
		draw_arc(at, 14.0, 0.0, TAU, 24, col, 3.0, true)
	else:
		draw_line(at - Vector2(7, 0), at + Vector2(7, 0), col, 2.0)
		draw_line(at - Vector2(0, 7), at + Vector2(0, 7), col, 2.0)
	draw_circle(at, 2.0, col)


func _dotted(a: Vector2, b: Vector2, c: Color) -> void:
	var length := a.distance_to(b)
	var step := 16.0
	var d := (b - a) / maxf(length, 0.001)
	var x := 22.0
	while x < length - 18.0:
		draw_line(a + d * x, a + d * (x + 6.0), c, 2.0)
		x += step
