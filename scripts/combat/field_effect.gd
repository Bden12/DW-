class_name FieldEffect
extends Node3D
## A field (GDD 17 §A): a circle or line on the ground an enemy places during a fight. Its red
## rim fills for the warning time (nothing happens yet), then it is active for its duration
## (statuses on whoever stands in it), then it fades. Hostile fields (dark fill, the status icon
## in the middle) touch players only; buff fields (gold fill) touch enemies only. Some carry an
## object you can break (a banner) to end them at once.
##
## Limits: at most MAX_PER_PLAYER fields count against one player at once, one caster has at
## most MAX_PER_CASTER alive, and two fields of the same kind never overlap (the second is
## moved beside the first). `spawn` returns null when a limit says no.

signal armed(field: FieldEffect)
signal ended(field: FieldEffect)
signal broken(field: FieldEffect)

enum Shape { CIRCLE, LINE }
enum Phase { WARNING, ACTIVE, FADING }

const MAX_PER_PLAYER := 3
const MAX_PER_CASTER := 2
const FADE := 0.4
const RIM := Color(1.0, 0.08, 0.05)
const HOSTILE_FILL := Color(0.1, 0.03, 0.05, 0.55)
const BUFF_FILL := Color(1.0, 0.78, 0.25, 0.32)

## Field kinds. side: "hostile" (players) or "buff" (enemies). apply: what standing in it does,
## each [status, stacks, every (s), aura (s; 0 = the status's own duration)]: the first as you
## step in, then every `every` seconds. A short aura ends soon after you step out. hp: hits that
## break its object (0 = nothing to break). width: a line field's width.
const KINDS := {
	"torpor": {"side": "hostile", "radius": 4.0, "warning": 1.0, "duration": 6.0, "icon": Enums.Status.NUMB,
		"apply": [[Enums.Status.NUMB, 1, 1.0, 0.0], [Enums.Status.CHILL, 1, 1.0, 0.0]]},
	"poison_pool": {"side": "hostile", "radius": 2.2, "warning": 0.8, "duration": 5.0, "icon": Enums.Status.POISON,
		"apply": [[Enums.Status.POISON, 1, 1.0, 0.0]]},
	"fire_pool": {"side": "hostile", "radius": 2.2, "warning": 0.8, "duration": 4.0, "icon": Enums.Status.BURN,
		"apply": [[Enums.Status.BURN, 1, 1.0, 0.0]]},
	"fire_trail": {"side": "hostile", "shape": Shape.LINE, "width": 1.4, "warning": 0.8, "duration": 3.0,
		"icon": Enums.Status.BURN, "apply": [[Enums.Status.BURN, 1, 1.0, 0.0]]},
	"frost_patch": {"side": "hostile", "radius": 2.0, "warning": 0.8, "duration": 4.0, "icon": Enums.Status.CHILL,
		"apply": [[Enums.Status.CHILL, 1, 1.0, 0.0]]},
	"shock_ring": {"side": "hostile", "radius": 3.0, "warning": 1.0, "duration": 4.0, "icon": Enums.Status.SHOCK,
		"apply": [[Enums.Status.SHOCK, 1, 1.0, 0.0]]},
	"weaken_dust": {"side": "hostile", "radius": 3.5, "warning": 1.0, "duration": 6.0, "icon": Enums.Status.WEAKEN,
		"apply": [[Enums.Status.WEAKEN, 1, 1.0, 0.0]]},
	"banner": {"side": "buff", "radius": 5.0, "warning": 1.0, "duration": 10.0, "icon": Enums.Status.RALLIED,
		"apply": [[Enums.Status.RALLIED, 1, 0.5, 1.0], [Enums.Status.FORTIFIED, 1, 0.5, 1.0]], "hp": 4},
}

var kind := ""
var side := "hostile"
var shape: Shape = Shape.CIRCLE
var radius := 2.0
var width := 1.4
var length := 0.0
var direction := Vector3.FORWARD
var warning := 1.0
var duration := 5.0
## What a hit would have done: DoT statuses take their share of this per second.
var power := 0.0
## Hits left on its object (0 = none).
var hp := 0
var phase: Phase = Phase.WARNING
var center := Vector3.ZERO
var _t := 0.0
var _caster: WeakRef
var _target: WeakRef
var _apply: Array = []
var _timers := {}          # "<instance id>:<entry>" -> seconds until the next application
var _mat: ShaderMaterial
var _icon: Sprite3D
var _object: Node3D

static var _all: Array = []   # WeakRefs to every field made


## Makes a field of `p_kind` at `at` (ground height) for `caster`, counted against `target` (a
## player) for the limits; null if a limit says no. A line field runs from `at` along `dir` for
## `p_length` metres. `p_power` is the hit-sized number its DoT statuses scale from.
static func spawn(parent: Node, p_kind: String, at: Vector3, caster: Node = null, target: Node = null,
		p_power: float = 0.0, dir: Vector3 = Vector3.FORWARD, p_length: float = 6.0) -> FieldEffect:
	if not KINDS.has(p_kind):
		return null
	if target != null and count_for_target(target) >= MAX_PER_PLAYER:
		return null
	if caster != null and count_for_caster(caster) >= MAX_PER_CASTER:
		return null
	var f := FieldEffect.new()
	f.setup(p_kind, at, caster, target, p_power, dir, p_length)
	if f.shape == Shape.CIRCLE:
		var same := alive().filter(func(o): return o.kind == p_kind and o.shape == Shape.CIRCLE) \
			.map(func(o): return [o.center, o.radius])
		f.center = place_beside(f.center, f.radius, same)
	_all.append(weakref(f))
	if parent:
		parent.add_child(f)
	return f


func setup(p_kind: String, at: Vector3, caster: Node, target: Node, p_power: float, dir: Vector3,
		p_length: float) -> void:
	var k: Dictionary = KINDS[p_kind]
	kind = p_kind
	side = k.side
	shape = k.get("shape", Shape.CIRCLE)
	radius = k.get("radius", 2.0)
	width = k.get("width", 1.4)
	length = p_length
	direction = Vector3(dir.x, 0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.01 else Vector3.FORWARD
	warning = k.warning
	duration = k.duration
	hp = k.get("hp", 0)
	_apply = k.apply
	power = p_power
	center = at
	_caster = weakref(caster) if caster else null
	_target = weakref(target) if target else null
	name = "Field_" + p_kind


## Every field still warning or active.
static func alive() -> Array:
	_all = _all.filter(func(w): return _ok(w.get_ref()))
	return _all.map(func(w): return w.get_ref()).filter(func(f): return f.phase != Phase.FADING)


static func _ok(f: Object) -> bool:
	return f != null and is_instance_valid(f) and not (f as Node).is_queued_for_deletion()


static func count_for_target(t: Node) -> int:
	return alive().filter(func(f): return f._target != null and f._target.get_ref() == t).size()


static func count_for_caster(c: Node) -> int:
	return alive().filter(func(f): return f._caster != null and f._caster.get_ref() == c).size()


## Ends every field `caster` placed (its commander fell, say).
static func end_all_from(caster: Node) -> void:
	for f in alive():
		if f._caster != null and f._caster.get_ref() == caster:
			f.end_now()


## Where a circle of `r` at `want` goes so it doesn't overlap `others` ([[center, radius], ...]):
## where it was asked for if that's clear, else the nearest clear spot beside them (rings of
## candidates further and further out).
static func place_beside(want: Vector3, r: float, others: Array) -> Vector3:
	var clear := func(p: Vector3) -> bool:
		for o in others:
			var c: Vector3 = o[0]
			if Vector2(p.x - c.x, p.z - c.z).length() < r + float(o[1]) + 0.2 - 0.001:
				return false
		return true
	if clear.call(want):
		return want
	for ring in range(1, 41):
		var d := ring * 0.5
		for i in 16:
			var a := TAU * i / 16.0
			var p := want + Vector3(cos(a), 0, sin(a)) * d
			if clear.call(p):
				return p
	return want


func caster() -> Node:
	return _caster.get_ref() if _caster else null


## Whether a point on the ground is inside.
func covers(p: Vector3) -> bool:
	if shape == Shape.LINE:
		return AttackTelegraph.point_in_line(p, center, direction, length, width)
	return AttackTelegraph.point_in_circle(p, center, radius)


## Who it touches: players for a hostile field, enemies for a buff field.
func affects(c: Combatant) -> bool:
	if c == null or c.is_dead():
		return false
	return (c.team == 0) == (side == "hostile")


## Ends it now (fades out).
func end_now() -> void:
	if phase == Phase.FADING:
		return
	phase = Phase.FADING
	_t = 0.0
	ended.emit(self)


## Breaks its object: one hit. True when that hit breaks it (and the field ends).
func strike() -> bool:
	if hp <= 0 or phase == Phase.FADING:
		return false
	hp -= 1
	if _object:
		_object.scale = Vector3.ONE * 0.85
		_object.create_tween().tween_property(_object, "scale", Vector3.ONE, 0.12)
	if is_inside_tree():
		Sfx.play("hit_blunt", center + Vector3(0, 1.2, 0), -6.0, 1.3)
	if hp > 0:
		return false
	broken.emit(self)
	if is_inside_tree():
		Sfx.play("kill", center + Vector3(0, 1.0, 0), -6.0, 1.4)
		ImpactFx.burst(get_parent(), center + Vector3(0, 1.4, 0), Vector3.UP, Enemy.BUFF_GOLD, 10)
	end_now()
	return true


## How far `p` is from its object's surface (the player's melee reach check).
func surface_distance(p: Vector3) -> float:
	return Vector2(p.x - center.x, p.z - center.z).length() - 0.35


# --- Time -----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var tree := get_tree()
	var who: Array = tree.get_nodes_in_group("players" if side == "hostile" else "enemies")
	advance(delta, who)


## Moves time on by `delta` with `who` as the combatants that might stand in it.
func advance(delta: float, who: Array) -> void:
	_t += delta
	match phase:
		Phase.WARNING:
			if _t >= warning:
				phase = Phase.ACTIVE
				_t = 0.0
				armed.emit(self)
				if is_inside_tree():
					Sfx.play("field_arm", center + Vector3(0, 0.5, 0), -5.0, 1.0 if side == "hostile" else 1.25)
				_touch(0.0, who)
		Phase.ACTIVE:
			_touch(delta, who)
			if _t >= duration:
				end_now()
		Phase.FADING:
			if _t >= FADE and is_inside_tree():
				queue_free()
	_update_look()


## Applies its statuses to whoever stands in it: as they step in, then every `every` seconds.
func _touch(delta: float, who: Array) -> void:
	for n in who:
		var c := n as Combatant
		if c == null or not affects(c):
			continue
		var id := c.get_instance_id()
		var inside := covers(c.global_position if c.is_inside_tree() else c.position)
		for i in _apply.size():
			var key := "%d:%d" % [id, i]
			if not inside:
				_timers.erase(key)
				continue
			var left: float = _timers.get(key, 0.0) - delta
			if left <= 0.0:
				var e: Array = _apply[i]
				c.apply_status(e[0], e[1], power, e[3] if e[3] > 0.0 else -1.0)
				left += float(e[2])
			_timers[key] = left


# --- Look -----------------------------------------------------------------------------------

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 rim : source_color;
uniform vec4 fill : source_color;
uniform vec4 warn : source_color;
uniform float progress = 0.0;   // warning fill, 0..1
uniform float on = 0.0;         // 1 once active
uniform float alpha = 1.0;
uniform int shape = 0;           // 0 circle, 1 line (fills along its length)
uniform vec2 half_size = vec2(2.0, 2.0);   // metres
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float edge;
	float grown;
	if (shape == 0) {
		float d = length(uv);
		if (d > 1.0) discard;
		edge = (1.0 - d) * half_size.x;
		grown = step(d, progress);
	} else {
		vec2 a = abs(uv);
		edge = min((1.0 - a.x) * half_size.x, (1.0 - a.y) * half_size.y);
		grown = step(1.0 - UV.y, progress);
	}
	float rim_k = 1.0 - smoothstep(0.1, 0.2, edge);
	float pulse = 0.85 + 0.15 * sin(TIME * 3.0 - edge * 2.5);
	vec4 body = mix(vec4(warn.rgb, warn.a * grown), vec4(fill.rgb, fill.a * pulse), on);
	vec4 c = mix(body, rim, rim_k);
	ALBEDO = c.rgb;
	ALPHA = c.a * alpha;
}
"""

static var _shader: Shader


func _ready() -> void:
	global_position = Vector3(center.x, center.y + 0.05, center.z)
	if shape == Shape.LINE:
		rotation.y = atan2(-direction.x, -direction.z)
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	if shape == Shape.LINE:
		pm.size = Vector2(width, length)
		plane.position = Vector3(0, 0, -length * 0.5)
	else:
		pm.size = Vector2(radius, radius) * 2.0
	plane.mesh = pm
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	var hostile := side == "hostile"
	_mat.set_shader_parameter("rim", Color(RIM, 0.9))
	_mat.set_shader_parameter("fill", HOSTILE_FILL if hostile else BUFF_FILL)
	_mat.set_shader_parameter("warn", Color(1.0, 0.15, 0.08, 0.45) if hostile else Color(BUFF_FILL, 0.4))
	_mat.set_shader_parameter("shape", 1 if shape == Shape.LINE else 0)
	_mat.set_shader_parameter("half_size", Vector2(width * 0.5, length * 0.5) if shape == Shape.LINE else Vector2(radius, radius))
	plane.material_override = _mat
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)
	var icon_kind: Enums.Status = KINDS[kind].icon
	_icon = Sprite3D.new()
	_icon.texture = StatusIcons.texture(icon_kind)
	_icon.pixel_size = clampf(minf(radius if shape == Shape.CIRCLE else width, 3.0) * 0.012, 0.012, 0.03)
	_icon.rotation.x = -PI / 2.0
	_icon.position = plane.position + Vector3(0, 0.02, 0)
	_icon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_icon.modulate = StatusIcons.TINT.get(icon_kind, Color.WHITE) if hostile else Enemy.BUFF_GOLD
	add_child(_icon)
	if hp > 0:
		_build_object()
	Sfx.play("field_plant", center + Vector3(0, 0.5, 0), -6.0)
	_update_look()


## A breakable object at its middle: a gold banner on a pole.
func _build_object() -> void:
	_object = Node3D.new()
	_object.name = "Banner"
	add_child(_object)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.35, 0.24, 0.14)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Enemy.BUFF_GOLD
	cloth.emission_enabled = true
	cloth.emission = Enemy.BUFF_GOLD
	cloth.emission_energy_multiplier = 0.25
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.07
	cyl.height = 2.6
	pole.mesh = cyl
	pole.material_override = wood
	pole.position.y = 1.3
	_object.add_child(pole)
	var flag := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.75, 1.0, 0.04)
	flag.mesh = box
	flag.material_override = cloth
	flag.position = Vector3(0.42, 2.0, 0)
	_object.add_child(flag)
	add_to_group("field_objects")


func _update_look() -> void:
	if _mat == null:
		return
	var a := 1.0
	match phase:
		Phase.WARNING:
			_mat.set_shader_parameter("progress", clampf(_t / maxf(warning, 0.01), 0.0, 1.0))
			_mat.set_shader_parameter("on", 0.0)
		Phase.ACTIVE:
			_mat.set_shader_parameter("on", 1.0)
		Phase.FADING:
			a = clampf(1.0 - _t / FADE, 0.0, 1.0)
	_mat.set_shader_parameter("alpha", a)
	if _icon:
		_icon.modulate.a = a * (0.45 if phase == Phase.WARNING else 0.9)
	if _object and phase == Phase.FADING:
		_object.scale = Vector3.ONE * maxf(a, 0.01)
