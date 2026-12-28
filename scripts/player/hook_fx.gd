class_name HookFx
extends Node
## How the Starhook looks in the hand (step 386; GDD 03 "Tools"). Two things the tool never had:
##   the LINE   aether-blue, thrown from the hand to the star in THROW s, taut while you fly and hang, and a short yank when the
##              pull takes something;
##   the MARK   four arcs closing round the anchor a press would take now (four chevrons pointing home round a thing the pull
##              would take), with the Tool button's name; past the
##              screen's edge, an arrow on the edge. It asks PlayerController.hook_target(), the same question the press asks,
##              so what is marked is what you get. Blue, and the shape says hook or pull (colour is never the only signal).

const COL := Color(0.55, 0.85, 1.0)
const THROW := 0.08
const YANK := 0.24
const ASK_EVERY := 3          # physics ticks between two looks for a target (it casts rays)
const EDGE := 48.0

var player: PlayerController
var target: Dictionary = {}

var _line: LightBeam
var _layer: CanvasLayer
var _mark: Control
var _t := 0.0
var _out := 0.0               # how far the line has run out, 0..1
var _anchor: StarAnchor
var _yank_from := Vector3.INF
var _yank_t := 0.0
var _ask := 0
var _shown := 0.0             # the mark's ease in, 0..1
var _node_id := 0


func _ready() -> void:
	_line = LightBeam.make(COL, 0.025, 0.085)
	add_child(_line)
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	_mark = Control.new()
	_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_draw_mark)
	_layer.add_child(_mark)


func hand() -> Vector3:
	return player.visual_position() + Vector3(0, 1.05, 0) + player.forward() * 0.3


## The pull took something at `from`: the line is there at once and reels in.
func yank(from: Vector3) -> void:
	_yank_from = from
	_yank_t = YANK


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	_ask -= 1
	if _ask > 0:
		return
	_ask = ASK_EVERY
	target = player.hook_target()
	var id: int = target.node.get_instance_id() if not target.is_empty() else 0
	if id != _node_id:
		_node_id = id
		_shown = 0.0   # a new target: the arcs close on it afresh


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_t += delta
	_draw_line(delta)
	_shown = move_toward(_shown, 1.0, delta / 0.14)
	_mark.visible = not target.is_empty() and is_instance_valid(target.node) and player.camera_rig != null
	if _mark.visible:
		_mark.queue_redraw()


func _draw_line(delta: float) -> void:
	var a := player.hook_anchor() if player.is_hooked() else null
	if a != _anchor:
		_anchor = a
		_out = 0.0
	if a != null:
		_out = minf(_out + delta / THROW, 1.0)
		_line.strength = 1.0
		var from := hand()
		_line.set_path(PackedVector3Array([from, from.lerp(a.global_position, _out)]), 0.5 + 0.5 * sin(_t * 18.0))
		return
	if _yank_t > 0.0:
		_yank_t -= delta
		var k := clampf(_yank_t / YANK, 0.0, 1.0)
		_line.strength = k
		var from := hand()
		_line.set_path(PackedVector3Array([from, from.lerp(_yank_from, k * k * (3.0 - 2.0 * k))]), k)
		return
	_line.clear()


func _draw_mark() -> void:
	var cam: Camera3D = player.camera_rig.camera
	if cam == null or target.is_empty() or not is_instance_valid(target.node):
		return
	var node: Node3D = target.node
	var world: Vector3 = target.at if not (node is StarAnchor) else node.global_position
	var col := UiStyle.safe() if SignalPalette.active() else COL
	var e := 1.0 - pow(1.0 - _shown, 3.0)
	var spot := place(cam.unproject_position(world), cam.is_position_behind(world), _mark.size)
	var at: Vector2 = spot.at
	if spot.off:   # the camera looks down on you: an anchor a long throw ahead is often past the screen's edge
		_draw_edge(at, spot.dir, col, e)
		return
	paint_mark(_mark, at, target.pull, col, _shown, _t)


## The mark itself, `shown` 0..1 closed on its target: arcs or chevrons and the Tool's key. The tool films draw it too (step 558).
static func paint_mark(on: Control, at: Vector2, pull: bool, col: Color, shown: float, t: float) -> void:
	var e := 1.0 - pow(1.0 - shown, 3.0)
	var r := lerpf(40.0, 21.0, e) + 1.5 * sin(t * 4.0)
	var spin := t * 0.7
	for pass_i in 2:
		var c := Color(0.02, 0.05, 0.1, 0.6 * e) if pass_i == 0 else Color(col, e)
		var w := 5.0 if pass_i == 0 else 2.5
		for k in 4:
			var a := spin + k * PI * 0.5
			if pull:   # chevrons pointing in: it comes to you
				var d := Vector2.from_angle(PI * 0.25 + k * PI * 0.5)
				var s := d.orthogonal()
				var tip := at + d * (r - 4.0)
				on.draw_polyline(PackedVector2Array([tip + d * 8.0 + s * 7.0, tip, tip + d * 8.0 - s * 7.0]), c, w, true)
			else:             # arcs round the star: you go to it
				on.draw_arc(at, r, a, a + PI * 0.3, 10, c, w, true)
	_label(on, at + Vector2(0, r + 22.0), pull, e)


## Where the mark goes for a target seen at `p`: on it, or, past the screen's edge, on the edge toward it (`dir` points out).
static func place(p: Vector2, behind: bool, size: Vector2) -> Dictionary:
	var mid := size * 0.5
	var box := Rect2(Vector2.ZERO, size).grow(-EDGE)
	if box.has_point(p) and not behind:
		return {"at": p, "off": false, "dir": Vector2.ZERO}
	var d := (mid - p) if behind else (p - mid)   # behind the camera the picture is mirrored through its middle
	if d.length() < 1.0:
		d = Vector2.DOWN
	var k := minf(box.size.x * 0.5 / maxf(absf(d.x), 0.001), box.size.y * 0.5 / maxf(absf(d.y), 0.001))
	return {"at": mid + d * k, "off": true, "dir": d.normalized()}


## Past the edge: an arrow pointing the way, with the same words.
func _draw_edge(at: Vector2, dir: Vector2, col: Color, e: float) -> void:
	var s := dir.orthogonal()
	var tip := at + dir * (14.0 + 3.0 * sin(_t * 5.0))
	for pass_i in 2:
		var c := Color(0.02, 0.05, 0.1, 0.7 * e) if pass_i == 0 else Color(col, e)
		var w := 8.0 if pass_i == 0 else 4.0
		for back in [0.0, 11.0]:
			var q: Vector2 = tip - dir * back
			_mark.draw_polyline(PackedVector2Array([q - dir * 13.0 + s * 15.0, q, q - dir * 13.0 - s * 15.0]), c, w, true)
	_label(_mark, at - dir * 30.0 + Vector2(0, 6.0), target.pull, e)


static func _label(on: Control, at: Vector2, pull: bool, e: float) -> void:
	var key := PlayerInput.short_name("tool", "pad" if PlayerInput.using_pad() else "key")
	var font := on.get_theme_default_font()
	var text := "%s  %s" % [key, "Pull" if pull else "Hook"]
	var size := 15
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var tp := at + Vector2(-wide * 0.5, 0.0)
	on.draw_string_outline(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0.02, 0.05, 0.1, 0.8 * e))
	on.draw_string(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.92, 0.97, 1.0, e))
