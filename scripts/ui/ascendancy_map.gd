class_name AscendancyMap
extends TreeMap
## Step 674 (playtest 6 row A, GDD 16 "The ascendancy page"): a form's ascendancy as a picture that fills the screen: the form itself,
## huge, and its three arms pouring out of it to the capstone. A TreeMap (same entries, states and moves), so MenuScreen
## drives it as any page view; it is opened as a `full` page, which clears the panel and keeps only the title, the card and the hints.
## What each form looks like is AscendancyLook's. The map stays alive between rebuilds (`set_entries`), so a point just spent is
## seen: its power races down the link, the node takes light, and an arm or a capstone finished changes the whole picture.
##
## States by shape as well as colour: owned is filled and ringed twice, a + badge can be taken, a padlock badge is shut,
## and the ring with four ticks is where you stand.

const NODE_R := 29.0
const CAP_R := 54.0
const RUN_SECS := 0.55       ## a spent point's way down its link
const MOMENT_SECS := 1.5     ## the burst where it lands
const CAP_SECS := 2.6
const BUTTON_AT := Vector2(1400, 706)
const FULL_BUTTON := Vector2(328, 44)

var form: StringName
var look := {}
var progress: PlayerProgress   ## whose points the six sockets show
var points_left := 0
var points_earned := 0
var _links: Array = []        ## {"a": i, "b": i, "mats": [ShaderMaterial]}
var _glyph := {}              ## entry index -> UiIcon
var _halos := {}
var _view: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _key: DirectionalLight3D
var _beast: CreatureModel
var _back: ShaderMaterial
var _motes: ShaderMaterial
var _top: Control
var _flash: ColorRect
var _shown := {}              ## what the picture eases towards: power, arms, cap
var _moment := {}             ## {"i": entry, "t": seconds, "cap": bool, "links": [..]}
var _acting := 0.0
var _hid_world := false
var accept_text := "Take"


func _init(p_entries: Array = [], p_focus: int = 0, p_form: StringName = &"pyrefang") -> void:
	form = p_form
	look = AscendancyLook.of(form)
	super(p_entries, p_focus)
	custom_minimum_size = Vector2.ZERO
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build()
	resized.connect(_fit)
	_fit()
	super()


func _exit_tree() -> void:
	if _hid_world:
		get_viewport().disable_3d = false


func count_points(p: PlayerProgress) -> void:
	progress = p
	points_left = Ascendancy.points_left(p, form)
	points_earned = Ascendancy.earned(p)


# --- The picture --------------------------------------------------------------------------------

func _build() -> void:
	_back = _sheet(look.back)
	var under := Control.new()
	var over := Control.new()
	for c in [under, over]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	var index := {}
	for i in entries.size():
		if entries[i].has("map_id"):
			index[entries[i].map_id] = i
	var pts := AscendancyMap.spots(form, entries)
	for i in entries.size():
		for l in entries[i].get("map_links", []):
			if not index.has(l):
				continue
			var a := mini(i, index[l])
			var b := maxi(i, index[l])
			if _links.any(func(k): return k.a == a and k.b == b):
				continue
			var key := String(entries[b].map_id)
			if entries[b].map_kind == PassiveTree.KEY:
				key = String(entries[a].map_id) + ">"
			var line := AscendancyLook.path(pts[a], pts[b], look.bows.get(key, 0.0), look.get("crack", 0.0), _links.size())
			var mats := [_ribbon(under, line, look.under_wide, look.under, _links.size() + 20), _ribbon(over, line, look.wide, look.link, _links.size())]
			(mats[0] as ShaderMaterial).set_shader_parameter(&"gain", look.under_gain)
			_links.append({"a": a, "b": b, "mats": mats})
	_build_beast()
	_motes = _sheet("asc_motes")
	for k in look.motes:
		_motes.set_shader_parameter(k, look.motes[k])
	for i in entries.size():
		if entries[i].get("map_kind", BUTTON) != BUTTON:
			_halos[i] = _halo(pts[i], 150.0 if entries[i].map_kind == PassiveTree.KEY else 92.0)
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	for id in look.glyphs:
		if index.has(id):
			var g := UiIcon.make(look.glyphs[id], UiStyle.TEXT, 32, 0, false)
			g.position = pts[index[id]] - Vector2.ONE * 16.0
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(g)
			_glyph[index[id]] = g
	_flash = ColorRect.new()
	_flash.color = Color.BLACK
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flash.material = add
	add_child(_flash)
	_shown = _target()
	_apply_states()


func _sheet(file: String) -> ShaderMaterial:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = AscendancyLook.shader(file)
	r.material = m
	add_child(r)
	return m


func _ribbon(parent: Control, line: PackedVector2Array, wide: float, file: String, k: int) -> ShaderMaterial:
	var l := Line2D.new()
	l.points = line
	l.width = wide
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.texture = _white()
	l.texture_mode = Line2D.LINE_TEXTURE_STRETCH   # without a texture a Line2D has no UVs for the shader
	var n := 0.0
	for i in line.size() - 1:
		n += line[i].distance_to(line[i + 1])
	var m := ShaderMaterial.new()
	m.shader = AscendancyLook.shader(file)
	m.set_shader_parameter(&"len", n)
	m.set_shader_parameter(&"wide", wide)
	m.set_shader_parameter(&"seed", k * 2.7)
	l.material = m
	parent.add_child(l)
	return m


static var _blank: ImageTexture
static func _white() -> ImageTexture:
	if _blank == null:
		var im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_blank = ImageTexture.create_from_image(im)
	return _blank


func _halo(at: Vector2, r: float) -> ColorRect:
	var h := ColorRect.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size = Vector2.ONE * r * 2.0
	h.position = at - h.size * 0.5
	var m := ShaderMaterial.new()
	m.shader = AscendancyLook.shader("asc_halo")
	h.material = m
	add_child(h)
	return h


func _build_beast() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.handle_input_locally = false
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = look.air
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = e
	_view.add_child(we)
	for l in [[Vector3(-8, 100, 0), look.key, 3.0], [Vector3(-25, -120, 0), look.rim, 1.0], [Vector3(35, 40, 0), look.key, 0.9]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		_view.add_child(d)
		if _key == null:
			_key = d
	_pivot = Node3D.new()   # the model keeps its own rotation for its poses
	_pivot.rotation_degrees.y = look.yaw
	_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_pivot)
	var f := SliceContent.form(form)
	_beast = ModelLibrary.build(form, f.color, f.element, coat)
	_pivot.add_child(_beast)
	if look.has("hold"):
		_beast.hold(ModelLibrary.weapon_shape(SliceContent.weapon(look.hold, Enums.Grade.DELTA)))
		var held := _beast.find_child("Weapon", true, false)
		if form == &"ashveil" and held != null and held.has_meta("off_grip"):
			held.remove_meta("off_grip")   # as at the end of its film: one hand on the staff
	_hold_pose()
	for i in 40:   # settled before it is seen
		_beast._process(1.0 / 60.0)
	_cam = Camera3D.new()
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_cam)
	_cam.look_at_from_position(look.cam, look.look)
	var t := TextureRect.new()
	t.texture = _view.get_texture()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)


## Its coat, as worn (set before it enters the tree).
var coat := Color.WHITE


## The pose, held where the look says while the body goes on breathing: the action's clock stands far from its end.
func _hold_pose() -> void:
	_beast.trigger(look.pose, 100000.0)
	_beast._action_t = 100000.0 * float(look.at)


## The canvas can be wider or taller than 1600 x 900: the tree and the creature keep their places round its middle.
func _fit() -> void:
	var s := _room()
	var off := UiStyle.canvas_offset(s)
	for c in get_children():
		if c is Control and not (c is ColorRect and c.material is ShaderMaterial and c.anchor_right == 1.0) and not c is TextureRect:
			if c == _flash:
				c.size = s
			elif not _halos.values().has(c) and not _glyph.values().has(c):
				c.position = off
	var pts := AscendancyMap.spots(form, entries)
	for i in _halos:
		_halos[i].position = off + pts[i] - _halos[i].size * 0.5
	for i in _glyph:
		_glyph[i].position = off + pts[i] - Vector2.ONE * 16.0
	for m in [_back, _motes]:
		m.set_shader_parameter(&"room", s)
	if is_inside_tree():
		_view.size = Vector2i(get_tree().root.size).max(Vector2i(2, 2))
	var near := 0.1
	var px := 2.0 * near * tan(deg_to_rad(look.fov) * 0.5) / 900.0   # a canvas pixel on the near plane
	_cam.set_frustum(px * s.y, Vector2(look.shift * px, 0.0), near, 60.0)


func _room() -> Vector2:
	return size if size.x > 1.0 else UiStyle.DESIGN_SIZE


# --- Layout --------------------------------------------------------------------------------------

## Every entry's place on the 1600 x 900 canvas.
static func spots(p_form: StringName, list: Array) -> Array[Vector2]:
	var at: Dictionary = AscendancyLook.of(p_form).spots
	var out: Array[Vector2] = []
	var buttons := 0
	for e in list:
		if e.get("map_kind", BUTTON) == BUTTON:
			out.append(BUTTON_AT + Vector2(0, buttons * (FULL_BUTTON.y + 8.0)))
			buttons += 1
		else:
			out.append(at.get(e.map_id, Vector2.ZERO))
	return out


func _layout() -> void:
	var off := UiStyle.canvas_offset(_room())
	_points.assign(AscendancyMap.spots(form, entries).map(func(p): return p + off))


static func radius_of(e: Dictionary) -> float:
	return CAP_R if e.get("map_kind") == PassiveTree.KEY else (22.0 if e.get("map_kind") == PassiveTree.START else NODE_R)


func hit(at: Vector2) -> int:
	var pts := points()
	for i in entries.size():
		if entries[i].get("map_kind", BUTTON) == BUTTON:
			if Rect2(pts[i] - FULL_BUTTON * 0.5, FULL_BUTTON).has_point(at):
				return i
		elif at.distance_to(pts[i]) <= radius_of(entries[i]) + 10.0:
			return i
	return -1


# --- States and the moment a point is spent -------------------------------------------------------

func _is_on(i: int) -> bool:
	return entries[i].get("map_state", "") in [OWNED, START]


## The page was rebuilt (MenuScreen.refresh): the same nodes, perhaps one more of them yours.
func set_entries(list: Array, at: int) -> void:
	var was := entries
	entries = list
	focus = clampi(at, 0, maxi(list.size() - 1, 0))
	_layout()
	if progress != null:
		count_points(progress)
	var fresh := -1
	var lost := false
	for i in mini(was.size(), list.size()):
		var before: bool = was[i].get("map_state", "") == OWNED
		if _is_on(i) and entries[i].map_kind != PassiveTree.START and not before:
			fresh = i
		lost = lost or (before and not _is_on(i))
	_apply_states()
	if fresh >= 0:
		_spend(fresh)
	elif lost:
		_moment = {}


## 0 shut .. 1 owned, for each end of every link; the halos and the glyphs' tones.
func _apply_states() -> void:
	for l in _links:
		for m: ShaderMaterial in l.mats:
			m.set_shader_parameter(&"lit_a", 1.0 if _is_on(l.a) else 0.0)
			m.set_shader_parameter(&"lit_b", 1.0 if _is_on(l.b) else 0.0)
			m.set_shader_parameter(&"run", -1.0)
			m.set_shader_parameter(&"surge", 0.0)
	for i in _glyph:
		var bright: bool = entries[i].get("map_state") in [OWNED, BUY]
		_glyph[i].set_look(look.glyphs[entries[i].map_id], UiStyle.TEXT if bright else look.dim)


## How the whole picture stands: the share of points spent, each arm's own share, and the capstone.
func _target() -> Dictionary:
	var arms := [0.0, 0.0, 0.0]
	var owned := 0.0
	var cap := 0.0
	var n := 0
	for e in entries:
		if e.get("map_kind", BUTTON) == BUTTON or e.map_kind == PassiveTree.START:
			continue
		var on: bool = e.get("map_state") == OWNED
		if on:
			owned += 1.0
		if e.map_kind == PassiveTree.KEY:
			cap = 1.0 if on else 0.0
		else:
			if on:
				arms[mini(n / 3, 2)] += 1.0 / 3.0
			n += 1
	return {"power": owned / Ascendancy.MAX_POINTS, "arms": Vector3(arms[0], arms[1], arms[2]), "cap": cap}


func _spend(i: int) -> void:
	var cap: bool = entries[i].map_kind == PassiveTree.KEY
	var runs: Array = []
	for l in _links:
		if (l.a == i and _is_on(l.b)) or (l.b == i and _is_on(l.a)):
			runs.append(l)
			for m: ShaderMaterial in l.mats:
				m.set_shader_parameter(&"flip", 1.0 if l.a == i else 0.0)
				m.set_shader_parameter(&"run", 0.0)
	_moment = {"i": i, "t": 0.0, "cap": cap, "links": runs}
	Sfx.ui(AscendancyLook.sound(form, cap), -3.0 if cap else -6.0)
	if cap:
		_beast.trigger(look.moment, look.secs)
		_acting = look.secs


## True until the point just spent has arrived: its node is still dark.
func _on_its_way(i: int) -> bool:
	return not _moment.is_empty() and _moment.i == i and _moment.t < RUN_SECS


func _process(delta: float) -> void:
	super(delta)
	if _top == null:
		return
	if not _hid_world and _t > 0.05 and is_visible_in_tree():   # it covers the world, so the world isn't drawn
		_hid_world = true
		get_viewport().disable_3d = true
	if _acting > 0.0:
		_acting -= delta
		var there := clampf(minf(look.secs - _acting, _acting) / 0.5, 0.0, 1.0)   # a pose that moves its heart steps to keep it over the fire
		_pivot.position = look.get("step", Vector3.ZERO) * smoothstep(0.0, 1.0, there)
		if _acting <= 0.0:
			_hold_pose()
	var flare := 0.0
	if not _moment.is_empty():
		_moment.t += delta
		var t: float = _moment.t
		for l in _moment.links:
			for m: ShaderMaterial in l.mats:
				m.set_shader_parameter(&"run", t / RUN_SECS * 1.1 if t < RUN_SECS else -1.0)
		var secs: float = CAP_SECS if _moment.cap else MOMENT_SECS
		var after := clampf((t - RUN_SECS) / secs, 0.0, 1.0)
		if t >= RUN_SECS:
			flare = pow(1.0 - after, 2.0) * (1.0 if _moment.cap else 0.45)
		for l in _links:
			if _is_on(l.a) and _is_on(l.b):
				for m: ShaderMaterial in l.mats:
					m.set_shader_parameter(&"surge", flare)
		if after >= 1.0:
			_moment = {}
			flare = 0.0
	var to := _target()
	var k := MoveFeel.smooth(2.5, delta)
	if _moment.is_empty() or _moment.t >= RUN_SECS:
		_shown.power = lerpf(_shown.power, to.power, k)
		_shown.arms = (_shown.arms as Vector3).lerp(to.arms, k)
		_shown.cap = lerpf(_shown.cap, to.cap, k)
	_back.set_shader_parameter(&"power", _shown.power + flare * 0.5)
	_back.set_shader_parameter(&"arms", _shown.arms)
	_back.set_shader_parameter(&"cap", _shown.cap)
	_motes.set_shader_parameter(&"amount", look.motes.amount * (0.45 + 0.9 * _shown.power + 0.4 * _shown.cap))
	_key.light_energy = 1.5 + 1.9 * _shown.power + 0.5 * _shown.cap + flare * 2.0
	_flash.color = look.accent * (flare * flare * (0.30 if not _moment.is_empty() and _moment.cap else 0.06))
	_flash.color.a = 1.0
	_light_halos()
	_top.queue_redraw()


func _light_halos() -> void:
	for i in _halos:
		var st: String = entries[i].get("map_state", LOCKED)
		var a := 0.0
		if (st == OWNED or st == START) and not _on_its_way(i):
			a = 0.9 + 0.1 * sin(_t * 2.0 + i)
		elif st == BUY:
			a = 0.38 + 0.14 * sin(_t * 3.0 + i)
		if not _moment.is_empty() and _moment.i == i and _moment.t >= RUN_SECS:
			a += 1.6 * exp(-(_moment.t - RUN_SECS) * 4.0)
		var c: Color = look.accent.lerp(look.hot, 0.25)
		(_halos[i].material as ShaderMaterial).set_shader_parameter(&"tint", Color(c.r, c.g, c.b, a))


# --- Drawing on the glass ---------------------------------------------------------------------------

func _draw() -> void:
	pass   # the picture is made of children; `_top` draws what lies over it


func _poly(at: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	match look.shape:
		"block":     # a cut block
			for k in 6:
				p.append(at + Vector2.from_angle(TAU * k / 6.0) * r * 1.08)
		"plate":     # a rangefinder's plate: a square on its corner, the corners cut
			for k in 4:
				var d := Vector2.from_angle(PI * 0.5 * k)
				p.append(at + d * r * 1.22 + d.orthogonal() * r * 0.22)
				p.append(at + d * r * 1.22 - d.orthogonal() * r * 0.22)
		"eye":       # an eye stood on end, which is also a candle's flame
			for k in 24:
				var a := TAU * k / 24.0
				var x := cos(a)
				p.append(at + Vector2(signf(x) * pow(absf(x), 1.25) * r * 1.0, sin(a) * r * 1.34))
		_:
			for k in 40:
				p.append(at + Vector2.from_angle(TAU * k / 40.0) * r)
	return p


func _outline(poly: PackedVector2Array, col: Color, w: float) -> void:
	var ring := poly.duplicate()
	ring.append(poly[0])
	_top.draw_polyline(ring, col, w, true)


func _draw_top() -> void:
	var pts := AscendancyMap.spots(form, entries)
	_draw_points()
	for i in entries.size():
		var e: Dictionary = entries[i]
		if e.get("map_kind", BUTTON) == BUTTON:
			_draw_full_button(pts[i], e, i == focus)
		else:
			_draw_medal(pts[i], i, e)
	if not _moment.is_empty() and _moment.t >= RUN_SECS:
		_draw_burst(pts[_moment.i])
	_draw_names(pts)


func _draw_medal(at: Vector2, i: int, e: Dictionary) -> void:
	var st: String = e.get("map_state", LOCKED)
	var own := st == OWNED and not _on_its_way(i)
	var hot: Color = look.hot
	if e.map_kind == PassiveTree.START:
		if _acting > 0.0 and i != focus:
			return   # its heart is elsewhere for a moment
		_top.draw_circle(at, 10.0 + 1.5 * sin(_t * 2.4), hot)
		_top.draw_arc(at, 20.0, 0, TAU, 40, Color(hot, 0.8), 2.0, true)
		if i == focus:
			_draw_focus(at, 24.0)
		return
	var cap: bool = e.map_kind == PassiveTree.KEY
	var r := radius_of(e)
	var line: Color = hot if own else (look.accent if st == BUY else (look.accent.lerp(look.dim, 0.55) if st == POOR else look.dim.darkened(0.25)))
	if cap:
		_draw_crown(at, r, line, own)
	var poly := _poly(at, r)
	_top.draw_colored_polygon(poly, look.own if own else Color(look.dark, 0.96))
	if own and look.shape == "block":   # a lit gem's cut faces
		for k in 6:
			var p1 := poly[k]
			var p2 := poly[(k + 1) % 6]
			var up := -((p1 + p2) * 0.5 - at).normalized().dot(Vector2(0.55, 0.83))
			_top.draw_colored_polygon(PackedVector2Array([p1, p2, at.lerp(p2, 0.68), at.lerp(p1, 0.68)]), Color(1.0, 0.75, 0.35, 0.7 * up) if up > 0 else Color(0.25, 0.02, 0.0, -0.7 * up))
	_outline(poly, line, 4.0 if own or cap else (3.0 if st in [BUY, POOR] else 1.6))
	if own or cap:
		_outline(_poly(at, r - 7.0), Color(line, 0.6), 1.5)
	if cap:
		_draw_mark(at, r * 0.52, hot if own or st == BUY else look.dim)
	if i == focus:
		_draw_focus(at, r * (1.25 if look.shape in ["plate", "eye"] else 1.0) + (38.0 if cap else 9.0), cap)
	if st != OWNED:
		_draw_badge(at + Vector2(r, -r) * 0.78, st)


## `open`: four arcs in place of a whole ring, so a crown shows through.
func _draw_focus(at: Vector2, r: float, open := false) -> void:
	var k := r + sin(_t * 5.0) * 1.5
	if open:
		for n in 4:
			_top.draw_arc(at, k, PI * 0.5 * n - 0.34, PI * 0.5 * n + 0.34, 20, UiStyle.TEXT, 3.5, true)
	else:
		_top.draw_arc(at, k, 0, TAU, 72, UiStyle.TEXT, 3.0, true)
	for n in 4:
		var d := Vector2.from_angle(PI * 0.5 * n)
		_top.draw_line(at + d * (k + 2.0), at + d * (k + 10.0), UiStyle.TEXT, 3.0, true)


## + : take it. Padlock: shut. A hollow + : next to yours, but no point to spend.
func _draw_badge(at: Vector2, st: String) -> void:
	var on := st == BUY
	_top.draw_circle(at, 11.0, UiStyle.GOLD if on else Color(look.dark, 1.0))
	_top.draw_arc(at, 11.0, 0, TAU, 28, UiStyle.GOLD if st in [BUY, POOR] else look.dim.darkened(0.2), 1.6, true)
	if st in [BUY, POOR]:
		var c := UiStyle.INK if on else UiStyle.GOLD
		_top.draw_line(at - Vector2(5, 0), at + Vector2(5, 0), c, 2.6, true)
		_top.draw_line(at - Vector2(0, 5), at + Vector2(0, 5), c, 2.6, true)
	else:
		_top.draw_rect(Rect2(at + Vector2(-4.5, -1), Vector2(9, 6.5)), look.dim)
		_top.draw_arc(at + Vector2(0, -1), 3.0, PI, TAU, 12, look.dim, 1.6, true)


## What stands round the capstone, each form's own; it turns once the capstone is yours.
func _draw_crown(at: Vector2, r: float, col: Color, own: bool) -> void:
	var turn := _t * 0.25 if own else 0.0
	var big := 1.35 if own else 1.0
	match form:
		&"magmaul":     # slabs of the mountain, standing off when it opens
			for k in 6:
				var d := Vector2.from_angle(TAU * (k + 0.5) / 6.0)
				var o := d.orthogonal()
				var out := r + (12.0 if own else 6.0) + (sin(_t * 1.6 + k) * 2.0 if own else 0.0)
				var slab := PackedVector2Array([at + d * out + o * 25.0, at + d * (out + 17.0 * big) + o * 15.0, at + d * (out + 17.0 * big) - o * 18.0, at + d * out - o * 25.0])
				_top.draw_colored_polygon(slab, Color(0.10, 0.075, 0.07))
				_outline(slab, Color(col, 0.9), 2.0)
		&"flarelock":   # a rangefinder's ring, and the eight rays of a shell bursting
			_top.draw_arc(at, r + 24.0, 0, TAU, 90, Color(col, 0.55), 1.6, true)
			for k in 32:
				var d := Vector2.from_angle(TAU * k / 32.0 + turn)
				_top.draw_line(at + d * (r + 24.0), at + d * (r + (33.0 if k % 4 == 0 else 28.0)), Color(col, 0.7), 1.8, true)
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0 + PI / 8.0)
				var o := d.orthogonal() * (5.0 if k % 2 else 7.0) * big
				_top.draw_colored_polygon(PackedVector2Array([at + d * r + o, at + d * (r + (26.0 if k % 2 else 40.0) * big), at + d * r - o]), Color(col, 0.9))
		&"ashveil":     # lashes of candle flame round the eye
			for k in 14:
				var a := TAU * k / 14.0
				var d := Vector2.from_angle(a)
				var root := at + Vector2(signf(d.x) * pow(absf(d.x), 1.25) * r, d.y * r * 1.34)
				var sway := sin(_t * 2.2 + k * 1.7) * 3.0
				var h := (17.0 if k % 2 else 26.0) * big
				var o := d.orthogonal()
				var tip := root + d * h + o * sway
				var mid := root + d * h * 0.42
				_top.draw_colored_polygon(PackedVector2Array([root + d * 4.0, mid + o * 5.0, tip, mid - o * 5.0]), Color(col, 0.9))
		_:              # a crown of flame
			for k in 12:
				var d := Vector2.from_angle(TAU * k / 12.0 + turn)
				var o := d.orthogonal()
				var h := (30.0 if k % 3 == 0 else 17.0) * big + sin(_t * 6.0 + k * 2.1) * 2.0
				_top.draw_colored_polygon(PackedVector2Array([at + d * r + o * 11.0, at + d * (r + h) + o * 5.0, at + d * r - o * 11.0]), Color(col, 0.9))


## The capstone's mark.
func _draw_mark(at: Vector2, k: float, col: Color) -> void:
	match form:
		&"magmaul":     # a mountain with its top open
			_top.draw_colored_polygon(PackedVector2Array([at + Vector2(-k * 1.05, k * 0.8), at + Vector2(-k * 0.36, -k * 0.28), at + Vector2(-k * 0.12, -k * 0.08), at + Vector2(k * 0.1, -k * 0.3),
				at + Vector2(k * 0.36, -k * 0.24), at + Vector2(k * 1.05, k * 0.8)]), col)
			for b in [[Vector2(-0.34, -0.72), 0.15], [Vector2(0.05, -0.92), 0.2], [Vector2(0.44, -0.66), 0.13]]:
				_top.draw_circle(at + b[0] * k, b[1] * k, col)
		&"flarelock":   # a burst in the sights
			for n in 8:
				var d := Vector2.from_angle(TAU * n / 8.0)
				_top.draw_line(at + d * k * 0.34, at + d * k * (1.0 if n % 2 == 0 else 0.7), col, 3.6, true)
			_top.draw_circle(at, k * 0.2, col)
		&"ashveil":     # an open eye, a flame for its pupil
			var top := PackedVector2Array()
			for n in 17:
				var t := n / 16.0 * 2.0 - 1.0
				top.append(at + Vector2(t * k * 1.1, -(1.0 - t * t) * k * 0.62))
			for n in range(15, 0, -1):
				var t := n / 16.0 * 2.0 - 1.0
				top.append(at + Vector2(t * k * 1.1, (1.0 - t * t) * k * 0.62))
			_outline(top, col, 3.0)
			_top.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -k * 0.52), at + Vector2(k * 0.24, k * 0.06), at + Vector2(k * 0.14, k * 0.36), at + Vector2(-k * 0.14, k * 0.36), at + Vector2(-k * 0.24, k * 0.06)]), col)
		_:              # three claw cuts
			for n in 3:
				var x := (n - 1) * k * 0.55
				var tall := k * (1.0 if n == 1 else 0.8)
				var side := Vector2(k * 0.17, k * 0.05)
				_top.draw_colored_polygon(PackedVector2Array([at + Vector2(x + k * 0.32, -tall), at + Vector2(x, 0) + side, at + Vector2(x - k * 0.32, tall), at + Vector2(x, 0) - side]), col)


## Where a point lands: a ring in the node's own shape and what flies off it.
func _draw_burst(at: Vector2) -> void:
	var secs: float = CAP_SECS if _moment.cap else MOMENT_SECS
	var k := clampf((_moment.t - RUN_SECS) / secs, 0.0, 1.0)
	var g := 1.0 - pow(1.0 - k, 3.0)
	var a := pow(1.0 - k, 1.5)
	var from := CAP_R if _moment.cap else NODE_R
	var far := 560.0 if _moment.cap else 120.0
	for n in (3 if _moment.cap else 1):
		var late := clampf(g - n * 0.16, 0.0, 1.0)
		if late > 0.0:
			_outline(_poly(at, lerpf(from, far, late)), Color(look.hot, a * (1.0 - n * 0.25)), 7.0 * (1.0 - g) + 1.5)
	for n in (36 if _moment.cap else 14):
		var d := Vector2.from_angle(n * 2.399)
		var reach := from + (far * 0.8) * g * (0.45 + 0.55 * absf(sin(n * 7.3)))
		_top.draw_line(at + d * reach, at + d * (reach + 16.0 * (1.0 - k)), Color(look.hot, a), 3.0, true)


## The names. With bigger text they would run into each other, so then only the one in focus is written (the card says the rest).
func _draw_names(pts: Array[Vector2]) -> void:
	var f := UiStyle.font(0.2, 1)
	var all := UiStyle.text_scale() <= 1.0
	for i in entries.size():
		var e: Dictionary = entries[i]
		if e.get("map_kind", BUTTON) == BUTTON or (not all and i != focus) or (e.map_kind == PassiveTree.START and i != focus):
			continue
		var cap: bool = e.map_kind == PassiveTree.KEY
		var st: String = e.get("map_state", LOCKED)
		var fs := UiStyle.px(20 if cap else 16)
		var tall: float = {"eye": 1.34, "plate": 1.22}.get(look.shape, 1.0)
		var y: float = pts[i].y + radius_of(e) * tall + (54.0 if cap else 13.0) + fs
		_say(f, e.map_name, Vector2(pts[i].x, y), fs, look.hot if st in [OWNED, START] else (UiStyle.TEXT if st in [BUY, POOR] else look.dim), not all)
		if cap:
			_say(f, "CAPSTONE", Vector2(pts[i].x, y + fs), UiStyle.px(12), look.accent if st != LOCKED else look.dim, not all)


func _say(f: Font, s: String, at: Vector2, fs: int, col: Color, backed := false) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := clampf(at.x - w * 0.5, 8.0, maxf(1226.0 - w, 8.0))
	if backed:
		_top.draw_rect(Rect2(x - 6.0, at.y - fs, w + 12.0, fs * 1.3), Color(look.dark, 0.85))
	_top.draw_string_outline(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(look.dark, 0.9))
	_top.draw_string(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Six sockets: spent (filled dark, a dot), to spend (bright), not earned yet (hollow).
func _draw_points() -> void:
	var f := UiStyle.font(0.3, 1)
	var spent := points_earned - points_left
	var fs := mini(UiStyle.px(15), 24)
	_top.draw_string(f, Vector2(1236, 46), "%d to spend  ·  %d of %d earned" % [points_left, points_earned, Ascendancy.MAX_POINTS], HORIZONTAL_ALIGNMENT_LEFT, 350.0, fs, UiStyle.TEXT)
	for i in Ascendancy.MAX_POINTS:
		var at := Vector2(1254 + i * 36, 76)
		var poly := _poly(at, 11.0)
		var here := i < points_earned
		var free := i >= spent and here
		_top.draw_colored_polygon(poly, look.accent if free else Color(look.dark, 0.9))
		_outline(poly, look.hot if free else (look.accent if here else look.dim.darkened(0.35)), 2.0 if here else 1.2)
		if here and not free:
			_top.draw_circle(at, 4.0, look.accent)


func _draw_full_button(at: Vector2, e: Dictionary, lit: bool) -> void:
	var r := Rect2(at - FULL_BUTTON * 0.5, FULL_BUTTON)
	_top.draw_rect(r, Color(look.accent, 0.24) if lit else Color(look.dark, 0.85))
	_top.draw_rect(r, UiStyle.TEXT if lit else Color(look.accent, 0.35), false, 2.5 if lit else 1.0)
	var txt: String = e.text + ("  ·  " + e.tag if e.get("tag", "") != "" else "")
	var f := UiStyle.font(0.2, 1)
	var fs := mini(UiStyle.px(16), 26)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_top.draw_string(f, Vector2(at.x - w * 0.5, at.y + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, FULL_BUTTON.x - 10.0, fs, UiStyle.FAINT if e.get("disabled", false) else UiStyle.TEXT)
