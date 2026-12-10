class_name FieldEffect
extends Node3D
## A field (GDD 17 A): a circle on the ground an enemy places during a fight. It warns first (a
## red circle fills for `warn` seconds, harmless), then holds a status on whoever stands in it for
## `duration` seconds, then fades. Debuff fields work on players only; buff fields (banners) on
## enemies only. Floor hazards stay players-only (GDD 14 rule 3).
##
## Look: everything an enemy places has a red rim. A debuff field has a dark fill with the status
## icon in the middle; a buff field a gold fill.
##
## Limits (place() enforces them): at most MAX_PER_PLAYER enemy fields alive per player, at most
## MAX_PER_CASTER per caster, and two fields of the same kind never overlap: the second is set
## down beside the first (or not at all if there's no room).

signal armed(field: FieldEffect)
signal ended(field: FieldEffect)

enum Phase { WARN, ACTIVE, FADE }

const MAX_PER_PLAYER := 3
const MAX_PER_CASTER := 2
## Standing in a stacking debuff field adds a stack this often (the first on stepping in).
const STACK_EVERY := 1.0
const FADE_TIME := 0.45
const RIM := Color(1.0, 0.12, 0.08)
const DEBUFF_FILL := Color(0.08, 0.02, 0.03)
const BUFF_FILL := Color(1.0, 0.78, 0.3)
const GROUP := &"enemy_fields"

var kind: Enums.Status = Enums.Status.CHILL
## More statuses it holds alongside `kind` (a war banner: Rallied and Fortified; a Torpor sigil:
## Numb and a Chill stack a second). Same side as `kind`; the icon shows `kind`.
var also: Array = []
var radius: float = 2.5
var warn: float = 1.0
var duration: float = 6.0
## For a damage-over-time status (Poison, Burn): the hit its damage per second is a share of.
var hit_damage: float = 0.0
## Who placed it (an Enemy); it counts toward that caster's limit.
var caster: Node
## Set once it has met a field it reacts with (GroupTactics): it reacts only once.
var reacting := false
var phase: Phase = Phase.WARN
var _t: float = 0.0
## "<Combatant instance id>:<status>" -> seconds until its next stack.
var _next_stack := {}
var _fill: MeshInstance3D
var _warn_fill: MeshInstance3D
var _rim: MeshInstance3D
var _icon: Sprite3D
## What it lies on when that isn't flat: a field area's heightfield (height_at). In a dungeon the
## floor is flat and the circle is a plain disc.
var _area: Node
var _warn_k := -1.0


## Places a field at `at` (moved beside a same-kind field it would overlap). Returns null if a
## limit stops it.
static func place(parent: Node, p_caster: Node, at: Vector3, p_kind: Enums.Status, p_radius: float = 2.5,
		p_warn: float = 1.0, p_duration: float = 6.0, p_hit_damage: float = 0.0) -> FieldEffect:
	if parent == null or not parent.is_inside_tree():
		return null
	var tree := parent.get_tree()
	var live := live_fields(tree)
	var players := maxi(tree.get_nodes_in_group("players").size(), 1)
	if live.size() >= MAX_PER_PLAYER * players:
		return null
	if p_caster and live.filter(func(f): return f.caster == p_caster).size() >= MAX_PER_CASTER:
		return null
	var spot: Variant = clear_spot(live, at, p_kind, p_radius)
	if spot == null:
		return null
	var f := FieldEffect.new()
	f.kind = p_kind
	f.radius = p_radius
	f.warn = clampf(p_warn, 0.8, 1.2)
	f.duration = clampf(p_duration, 4.0, 10.0)
	f.hit_damage = p_hit_damage
	f.caster = p_caster
	# Placed before it enters the tree, so it builds its circle on the ground where it lies.
	var world := Vector3(spot.x, at.y + 0.04, spot.z)
	f.position = (parent as Node3D).to_local(world) if parent is Node3D else world
	parent.add_child(f)
	Sfx.play("field_place", f.global_position + Vector3(0, 0.3, 0), -8.0)
	return f


## The fields still on the ground (not fading out).
static func live_fields(tree: SceneTree) -> Array:
	var out: Array = []
	for f in tree.get_nodes_in_group(GROUP):
		if f is FieldEffect and f.phase != Phase.FADE and not f.is_queued_for_deletion():
			out.append(f)
	return out


## Where a field of `p_kind` can go near `at` without overlapping one of the same kind: `at`
## itself, else the first spot just beside the one in the way. null if there's no room.
static func clear_spot(live: Array, at: Vector3, p_kind: Enums.Status, p_radius: float) -> Variant:
	var same := live.filter(func(f): return f.kind == p_kind)
	var candidates: Array = [at]
	for f in same:
		var away: Vector3 = at - f.global_position
		away.y = 0.0
		var base := atan2(away.z, away.x) if away.length() > 0.05 else 0.0
		for i in 8:   # straight out first, then swinging either way round it
			var a := base + PI / 4.0 * ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0)
			candidates.append(f.global_position + Vector3(cos(a), 0, sin(a)) * (f.radius + p_radius + 0.2))
	for c in candidates:
		var ok := true
		for f in same:
			if Vector2(c.x - f.global_position.x, c.z - f.global_position.z).length() < f.radius + p_radius:
				ok = false
				break
		if ok:
			return c
	return null


func is_buff() -> bool:
	return StatusEffects.is_buff(kind)


## Whether `p` is inside (ignores height).
func covers(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() <= radius


## Ends it early (a broken banner, the caster's order lifted): it fades at once.
func end() -> void:
	if phase != Phase.FADE:
		phase = Phase.FADE
		_t = 0.0
		ended.emit(self)


func _ready() -> void:
	add_to_group(GROUP)
	_area = _find_area()
	if _area:
		global_position.y = _ground(global_position.x, global_position.z)
	var buff := is_buff()
	# The warning: a red circle that fills from the centre, as every enemy telegraph does.
	add_child(_disc(radius, Color(RIM, 0.22), 0.0))
	_warn_fill = _disc(radius, Color(RIM.lightened(0.15), 0.55), 0.008)
	_set_warn(0.01)
	add_child(_warn_fill)
	# What it is once armed: dark (bad for you) or gold (good for them), always red-rimmed.
	_fill = _disc(radius, Color(BUFF_FILL if buff else DEBUFF_FILL, 0.0), 0.012)
	add_child(_fill)
	_rim = _ring(radius, 0.14, RIM)
	add_child(_rim)
	_icon = _make_icon()
	add_child(_icon)


func _process(delta: float) -> void:
	advance(delta)


## Runs the field (separate from _process so the tests can drive it). `targets`: who it may
## work on (null = everyone in the players or enemies group).
func advance(delta: float, targets: Variant = null) -> void:
	_t += delta
	match phase:
		Phase.WARN:
			var k := clampf(_t / warn, 0.01, 1.0)
			_set_warn(k)
			if _t >= warn:
				phase = Phase.ACTIVE
				_t = 0.0
				_warn_fill.visible = false
				_set_fill_alpha(0.78 if not is_buff() else 0.42)
				Sfx.play("field_arm", global_position + Vector3(0, 0.3, 0), -5.0, 1.15 if is_buff() else 1.0)
				armed.emit(self)
		Phase.ACTIVE:
			_pulse()
			_affect(delta, targets)
			GroupTactics.check_reactions(self)
			if _t >= duration:
				end()
		Phase.FADE:
			var k := clampf(1.0 - _t / FADE_TIME, 0.0, 1.0)
			_set_fill_alpha((0.78 if not is_buff() else 0.42) * k)
			(_rim.material_override as StandardMaterial3D).albedo_color.a = k
			_icon.modulate.a = k
			if _t >= FADE_TIME:
				queue_free()


## Holds the status on everyone it works on who's inside: a refresh each frame, and for a
## stacking status one more stack every STACK_EVERY seconds you stay.
func _affect(delta: float, targets: Variant) -> void:
	var group := &"enemies" if is_buff() else &"players"
	var list: Array = targets if targets != null else get_tree().get_nodes_in_group(group)
	var kinds: Array = [kind] + also
	for n in list:
		var c := n as Combatant
		if c == null or c.is_dead() or (c.team == 0) == is_buff():
			continue   # debuffs work on players only, buffs on enemies only
		var inside := covers(c.global_position if c.is_inside_tree() else c.position)
		for k in kinds:
			var key := "%d:%d" % [c.get_instance_id(), k]
			if not inside:
				_next_stack.erase(key)
				continue
			var stacking := int(StatusEffects.cfg(k).get("stacks", 1)) > 1
			var due: float = _next_stack.get(key, 0.0) - delta
			if due <= 0.0:
				c.apply_status(k, hit_damage, stacking)
				due = STACK_EVERY
			elif not c.statuses.has(k):
				c.apply_status(k, hit_damage, false)   # back on after a jolt or Chill turning to Numb
			else:   # quietly keep it topped up while you stand in it
				c.statuses.apply(k, hit_damage, c.stats.get_res(StatusEffects.cfg(k).get("res", Enums.Element.NEUTRAL)), false)
			_next_stack[key] = due


func _pulse() -> void:
	var a := 0.75 + 0.25 * sin(_t * 5.0)
	(_rim.material_override as StandardMaterial3D).albedo_color = Color(RIM, a)


func _set_fill_alpha(a: float) -> void:
	var m := _fill.material_override as StandardMaterial3D
	m.albedo_color.a = a


# --- Looks ------------------------------------------------------------------------------------

func _material(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _disc(r: float, c: Color, y: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if _area:
		m.mesh = _ground_disc(r, y)
	else:
		var cyl := CylinderMesh.new()
		cyl.top_radius = r
		cyl.bottom_radius = r
		cyl.height = 0.02
		cyl.radial_segments = 48
		m.mesh = cyl
		m.position.y = y
	m.material_override = _material(c)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The warning filling from the centre: a scaled disc on flat floors; on uneven ground the disc
## is rebuilt at the new size, so it keeps lying on the ground as it grows.
func _set_warn(k: float) -> void:
	if _area == null:
		_warn_fill.scale = Vector3(k, 1, k)
	elif absf(k - _warn_k) > 0.03 or k >= 1.0:
		_warn_k = k
		_warn_fill.mesh = _ground_disc(maxf(radius * k, 0.02), 0.008)


## A flat ring at the edge (the red rim), following the ground on uneven terrain.
func _ring(r: float, w: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 64
	for i in steps:
		var a0 := TAU * i / steps
		var a1 := TAU * (i + 1) / steps
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		for v in [o0 * r, o1 * r, o1 * (r - w), o0 * r, o1 * (r - w), o0 * (r - w)]:
			st.add_vertex(_on_ground(v, 0.02))
	m.mesh = st.commit()
	m.material_override = _material(c)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A disc as rings of triangles whose points sit `lift` above the ground under them.
func _ground_disc(r: float, lift: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rings := clampi(int(r * 2.0), 2, 12)
	var steps := 48
	for k in rings:
		var r0 := r * k / rings
		var r1 := r * (k + 1) / rings
		for i in steps:
			var a0 := TAU * i / steps
			var a1 := TAU * (i + 1) / steps
			var o0 := Vector3(cos(a0), 0, sin(a0))
			var o1 := Vector3(cos(a1), 0, sin(a1))
			for v in [o0 * r1, o1 * r1, o1 * r0, o0 * r1, o1 * r0, o0 * r0]:
				st.add_vertex(_on_ground(v, lift))
	return st.commit()


## A point given relative to the centre, lifted onto the ground (flat floors: just `lift`).
func _on_ground(v: Vector3, lift: float) -> Vector3:
	if _area == null or not is_inside_tree():
		return Vector3(v.x, lift, v.z)
	var gx := global_position.x + v.x
	var gz := global_position.z + v.z
	return Vector3(v.x, _ground(gx, gz) - global_position.y + lift + 0.03, v.z)


## The ground's height (water counts as level 0, as everywhere in the field).
func _ground(x: float, z: float) -> float:
	return maxf(float(_area.call("height_at", x, z)), 0.0)


func _find_area() -> Node:
	var n := get_parent()
	while n != null:
		if n.has_method("height_at"):
			return n
		n = n.get_parent()
	return null


## The status icon lying in the middle, drawn by the same UiIcon as the HUD row.
func _make_icon() -> Sprite3D:
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var col := Color(1.0, 0.82, 0.35) if is_buff() else Color(1.0, 0.4, 0.34)
	var icon := UiIcon.make(UiIcon.status_kind(kind), col, 96.0, 0, false)
	vp.add_child(icon)
	add_child(vp)
	var sp := Sprite3D.new()
	sp.texture = vp.get_texture()
	sp.pixel_size = minf(radius * 0.7, 1.4) / 96.0
	sp.rotation.x = -PI / 2
	sp.position.y = 0.03
	sp.shaded = false
	sp.transparent = true
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sp
