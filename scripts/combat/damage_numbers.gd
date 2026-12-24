class_name DamageNumbers
extends RefCounted
## Floating damage numbers (GDD 21 R1/R4, GDD 16). A hierarchy: ordinary hits small and brief,
## crits big with a pop and a burst behind, blocks small and grey-blue with a shield glyph,
## damage to you off the enemy you're fighting. Hits from one swing on one target merge into one
## rising total. The player's setting (GameSettings "numbers") filters them.

enum Kind { NORMAL, CRIT, BLOCK, DOT, HURT }
enum Mode { ALL, BIG, OFF }

const MERGE_WINDOW := 0.5          # s between hits that still join the same number
const BIG_SHARE := 0.12            # a hit this share of max HP counts as big
const SIZE := {Kind.NORMAL: 48, Kind.CRIT: 110, Kind.BLOCK: 42, Kind.DOT: 40, Kind.HURT: 58}
const OUTLINE := {Kind.NORMAL: 16, Kind.CRIT: 26, Kind.BLOCK: 16, Kind.DOT: 14, Kind.HURT: 18}
const LIFE := {Kind.NORMAL: 0.5, Kind.CRIT: 0.95, Kind.BLOCK: 0.5, Kind.DOT: 0.45, Kind.HURT: 0.7}
const COLOR := {
	Kind.NORMAL: Color(1, 1, 1), Kind.CRIT: Color(1.0, 0.85, 0.2), Kind.BLOCK: Color(0.62, 0.72, 0.84),
	Kind.DOT: Color(1.0, 0.55, 0.2), Kind.HURT: Color(1.0, 0.4, 0.4),
}

## Live merged numbers: key -> {label, total, last, tween}.
static var _live: Dictionary = {}
static var _shield: ImageTexture
static var _burst: ImageTexture


## A number's colour: damage over time and damage to you follow the colourblind palette.
static func color_of(kind: Kind) -> Color:
	match kind:
		Kind.DOT:
			return SignalPalette.get_color("dot")
		Kind.HURT:
			return SignalPalette.get_color("hurt")
	return COLOR[kind]


static func kind_of(result: Dictionary, to_player: bool) -> Kind:
	if result.get("dot", false):
		return Kind.DOT
	if result.get("blocked", false):
		return Kind.BLOCK
	if to_player:
		return Kind.HURT
	return Kind.CRIT if result.get("crit", false) else Kind.NORMAL


## Does the setting let this hit show? Big = a crit, or at least BIG_SHARE of max HP.
static func should_show(mode: int, crit: bool, amount: float, max_hp: float) -> bool:
	match mode:
		Mode.ALL:
			return true
		Mode.BIG:
			return crit or amount >= max_hp * BIG_SHARE
	return false


## Adds `amount` to the running total in `state` ({total, last}) if it is inside the merge window
## of the last hit, else starts a new total. Returns true if it merged.
static func merge(state: Dictionary, amount: int, now: float) -> bool:
	if state.has("last") and now - float(state.last) <= MERGE_WINDOW:
		state.total = int(state.total) + amount
		state.last = now
		return true
	state.total = amount
	state.last = now
	return false


## Shows one damage number on `who` (never for heals or zero-damage text; the caller decides).
static func show(who: Combatant, result: Dictionary, source: Node) -> void:
	GameSettings.ensure_loaded()
	var amount: int = result.damage
	var kind := kind_of(result, who.team == 0)
	var crit: bool = result.get("crit", false) and kind != Kind.BLOCK
	if not should_show(int(GameSettings.get_value("numbers")), crit, float(amount), who.max_hp):
		return
	if not who.is_inside_tree() or who.get_parent() == null:
		return
	var key := "%d:%d:%d" % [who.get_instance_id(), source.get_instance_id() if source else 0, kind]
	var now := Time.get_ticks_msec() / 1000.0
	var st: Dictionary = _live.get(key, {})
	if kind == Kind.CRIT or not (st.has("label") and is_instance_valid(st.label)):
		st = {}
	var merged := merge(st, amount, now)
	if kind == Kind.CRIT:
		merged = false
	var l: Label3D = st.get("label") if merged else null
	var text := str(st.total) + ("!" if kind == Kind.CRIT else "")
	if l == null:
		l = _spawn(who, kind, source)
		st.label = l
		if kind != Kind.CRIT:
			_live[key] = st
	l.text = text
	if st.has("tween") and st.tween is Tween:
		(st.tween as Tween).kill()
	st.tween = _animate(l, kind, merged)


static func _spawn(who: Combatant, kind: Kind, source: Node) -> Label3D:
	var l := Label3D.new()
	l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # tweened every frame
	l.modulate = color_of(kind)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = SIZE[kind]
	l.outline_size = OUTLINE[kind]
	l.outline_modulate = Color(0.05, 0.03, 0.08, 1.0)   # a near-black rim, readable on any ground
	l.no_depth_test = true                               # never hidden behind the enemy or a wall
	l.render_priority = 10
	l.outline_render_priority = 9                        # the rim goes under the number, and over everything else
	l.pixel_size = 0.01
	# Never alpha-cut: without a depth test, about half of the numbers then had their rim drawn over them and came out solid
	# black, whatever the priorities (step 518).
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	who.get_parent().add_child(l)
	var at := who.global_position + Vector3(randf_range(-0.5, 0.5), randf_range(2.0, 2.5), randf_range(-0.3, 0.3))
	if kind == Kind.HURT:
		# Off the enemy you're fighting: behind the player, away from whoever hit them, and higher.
		var away := Vector3.ZERO
		if source is Node3D and is_instance_valid(source):
			away = who.global_position - (source as Node3D).global_position
			away.y = 0.0
		if away.length() < 0.1:
			away = Vector3.BACK
		at = who.global_position + away.normalized() * 0.9 + Vector3(0, randf_range(2.6, 3.0), 0)
	l.global_position = at
	var cam := who.get_viewport().get_camera_3d() if who.get_viewport() else null
	if kind == Kind.CRIT:
		_decorate(l, cam, _burst_texture(), color_of(kind), 1.6, 0.0)
	elif kind == Kind.BLOCK:
		_decorate(l, cam, _shield_texture(), color_of(kind), 0.5, -1.0)
	return l


## A sprite that follows the number: `side` -1 sits left of it, 0 behind it.
static func _decorate(l: Label3D, cam: Camera3D, tex: Texture2D, col: Color, world_size: float, side: float) -> void:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.double_sided = true
	sp.transparent = true
	sp.pixel_size = world_size / float(tex.get_width())
	sp.modulate = col
	if side == 0.0:
		sp.modulate.a = 0.55
	l.add_child(sp)
	if side == 0.0 and cam:
		# Just behind the number, away from the camera, so the burst never covers it.
		sp.position = l.to_local(l.global_position + cam.global_basis.z * -0.15)
	elif cam:
		sp.position = l.to_local(l.global_position + cam.global_basis.x * -0.42)


static func _animate(l: Label3D, kind: Kind, merged: bool) -> Tween:
	var life: float = LIFE[kind]
	var tw := l.create_tween()
	tw.set_parallel(true)
	var y := l.global_position.y
	if kind == Kind.CRIT:
		l.scale = Vector3.ONE * 0.4
		tw.tween_property(l, "scale", Vector3.ONE * 1.25, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.chain().tween_property(l, "scale", Vector3.ONE, 0.1)
	elif merged:
		l.scale = Vector3.ONE * 1.25   # a small tick as the total grows
		tw.tween_property(l, "scale", Vector3.ONE, 0.1)
	tw.tween_property(l, "global_position:y", y + (1.0 if kind == Kind.CRIT else 0.8), life)
	tw.tween_property(l, "scale", Vector3.ONE * 0.05, life * 0.35).set_delay(life * 0.65)
	tw.chain().tween_callback(l.queue_free)
	return tw


## A small heater shield, drawn once (the same outline UiIcon's shield wall uses).
static func _shield_texture() -> ImageTexture:
	if _shield == null:
		var n := 48
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var poly := UiIcon.shield_polygon(Vector2(n, n) * 0.5, n * 0.45)
		for y in n:
			for x in n:
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
					img.set_pixel(x, y, Color.WHITE)
		_shield = ImageTexture.create_from_image(img)
	return _shield


## An eight-point star that fades toward its tips, drawn once.
static func _burst_texture() -> ImageTexture:
	if _burst == null:
		var n := 96
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5) / (n * 0.5)
				var r := d.length()
				var spike := 0.55 + 0.45 * absf(cos(atan2(d.y, d.x) * 4.0))
				var a := clampf(1.0 - r / spike, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_burst = ImageTexture.create_from_image(img)
	return _burst
