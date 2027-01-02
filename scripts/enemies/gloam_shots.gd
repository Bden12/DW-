class_name GloamShots
extends Node3D
## The Gloam Matriarch's slow shots (step 711; GDD 18 "The venom weave"): every glob in the air is a row in one node and an instance of one
## MultiMesh, so a volley builds nothing. A shot first BUDS where it will leave from (it swells, and a red streak on the floor points the way it
## will go: the tell), then flies straight and level at a walking player's pace until a pillar that stands or the arena's wall stops it.
##   - Where it is follows from its age (`place`), so it is drawn smoothly between physics steps and a bot can look ahead.
##   - It hits a body it touches, once: then nobody of hers can shoot that player again for GRACE s, and each further hit of one CAST does
##     FADE times the last, so no pattern adds up to a health bar.
##   - Jump over it (TOP), guard it or parry it; it is gone when it lands.
## What a hit does is the boss's business: `on_hit`. At most CAP at once: a cast that doesn't fit loses its last shots.

const GROUP := &"gloam_shots"
const CAP := 120
const RADIUS := 0.34                 # as drawn
const GRAZE := 0.12                  # how far a body may overlap it unharmed
const HEIGHT := 0.75                 # its middle above whatever it was fired over
const TOP := 0.95                    # feet this high above that are clear of it
const GRACE := 0.6
const FADE := 0.75
const MELT := 0.3                    # s it takes to shrink away at a wall
const STREAK := 2.6                  # m of floor the tell points along

var on_hit := Callable()             # (player: Combatant, mult: float, volley: int, from: Vector3)
var half := 17.5                     # the arena's half width; the node stands in its middle
var pillars := Callable()            # () -> Array of world points where a pillar stands
var pillar_half := 1.2
var fired := 0                       # counters (tests, the bot)
var landed := 0
var most := 0

var _shots: Array = []               # {o, d, v, at (when it leaves), bud, end (m), y, volley, cast}
var _hits := {}                      # cast -> {player id: times}
var _grace := {}                     # player id -> s left
var _clock := 0.0
var _volley := 0
var _cast := 0
var _globs: MultiMesh
var _marks: MultiMesh
var _pop_t := 0.0

static var last_volley := 0          # whose shot landed last (the bot's why)
static var _glob_mesh: SphereMesh
static var _mark_mesh: PlaneMesh
static var _glob_mat: ShaderMaterial
static var _mark_mat: ShaderMaterial


func _init() -> void:
	name = "GloamShots"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # posed every drawn frame from its own clock


func _ready() -> void:
	add_to_group(GROUP)
	_make_looks()
	_globs = _layer(_glob_mesh, _glob_mat)
	_marks = _layer(_mark_mesh, _mark_mat)


static func _make_looks() -> void:
	if _glob_mesh != null:
		return
	_glob_mesh = SphereMesh.new()
	_glob_mesh.radius = RADIUS
	_glob_mesh.height = RADIUS * 2.0
	_glob_mesh.radial_segments = 14
	_glob_mesh.rings = 7
	_mark_mesh = PlaneMesh.new()
	_mark_mesh.size = Vector2.ONE
	_glob_mat = _mat(GLOB_CODE)
	_mark_mat = _mat(MARK_CODE)


static func _mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _layer(mesh: Mesh, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 6, 40))
	add_child(n)
	(mat as ShaderMaterial).set_shader_parameter(&"danger", SignalPalette.map_signal(AttackTelegraph.DANGER))
	return mm


# --- Firing ---------------------------------------------------------------------------------------------

## A new pattern: its hits fade together.
func begin_cast() -> int:
	_cast += 1
	return _cast


## One volley: `shots` are [world place it buds at, direction (x, z)]. They bud after `wait` s, for `bud` s, then fly at `speed`. `floor_y`: what they skim
## over (the lily pads' tops in the flood).
func volley(shots: Array, speed: float, bud: float, wait: float = 0.0, cast: int = 0, floor_y: float = 0.0) -> int:
	_volley += 1
	var me := _here()
	var stand := _standing()
	for s in shots:
		if _shots.size() >= CAP:
			break
		var o := Vector2(s[0].x - me.x, s[0].z - me.z)
		var d: Vector2 = (s[1] as Vector2).normalized()
		if _buried(o, stand):
			continue
		_shots.append({"o": o, "d": d, "v": speed, "at": _clock + wait + bud, "bud": bud, "end": _reach(o, d, stand), "y": floor_y,
			"volley": _volley, "cast": cast, "out": false})
		fired += 1
	most = maxi(most, _shots.size())
	return _volley


func alive() -> int:
	return _shots.size()


## Shots of `cast` that have not left yet are gone (she was toppled out of it). 0: all of them.
func hush(cast: int = 0) -> void:
	_shots = _shots.filter(func(s): return s.at <= _clock or cast != 0 and s.cast != cast)


func clear() -> void:
	_shots.clear()
	_hits.clear()
	_grace.clear()


## A pillar fell (or stands again): what is in the air flies on past it, or not.
func rewall() -> void:
	var stand := _standing()
	for s in _shots:
		s.end = maxf(_reach(s.o, s.d, stand), _gone(s, _clock))


func _here() -> Vector3:
	return global_position if is_inside_tree() else position


func _standing() -> Array:
	var me := _here()
	return (pillars.call() if pillars.is_valid() else []).map(func(p): return Vector2(p.x - me.x, p.z - me.z))


func _buried(o: Vector2, stand: Array) -> bool:
	return maxf(absf(o.x), absf(o.y)) > half or stand.any(func(p): return maxf(absf(o.x - p.x), absf(o.y - p.y)) < pillar_half)


## Metres from `o` along `d` to the first pillar or wall.
func _reach(o: Vector2, d: Vector2, stand: Array) -> float:
	var best := 60.0
	for axis in 2:
		if absf(d[axis]) > 0.0001:
			best = minf(best, (signf(d[axis]) * half - o[axis]) / d[axis])
	for p in stand:
		var near := -INF
		var far := INF
		for axis in 2:
			var rel: float = p[axis] - o[axis]
			if absf(d[axis]) < 0.0001:
				if absf(rel) > pillar_half:
					near = INF
				continue
			var a := (rel - pillar_half) / d[axis]
			var b := (rel + pillar_half) / d[axis]
			near = maxf(near, minf(a, b))
			far = minf(far, maxf(a, b))
		if near <= far and near >= 0.0:
			best = minf(best, near)
	return maxf(best, 0.0)


# --- Flying ---------------------------------------------------------------------------------------------

func _gone(s: Dictionary, clock: float) -> float:
	return clampf((clock - float(s.at)) * float(s.v), 0.0, float(s.end))


## Where it is (world, its middle).
func place(s: Dictionary, clock: float = _clock) -> Vector3:
	var f: Vector2 = s.o + s.d * _gone(s, clock)
	return _here() + Vector3(f.x, float(s.y) + HEIGHT, f.y)


## How near its middle may come to this player's before it hits.
func reach_to(p: Combatant) -> float:
	return RADIUS + p.body_hit_radius() - GRAZE


## What a player can see of them, for a bot: [{at, vel (flat, m/s), wait (s until it leaves), left (s it flies then), volley}].
func seen() -> Array:
	var out: Array = []
	var me := _here()
	for s in _shots:
		if _clock < float(s.at) - float(s.bud):
			continue   # not even budding
		var gone := _gone(s, _clock)
		var f: Vector2 = s.o + s.d * gone
		out.append({"at": f + Vector2(me.x, me.z), "vel": s.d * float(s.v), "wait": maxf(float(s.at) - _clock, 0.0), "left": (float(s.end) - gone) / float(s.v),
			"volley": s.volley})
	return out


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	_pop_t -= delta
	for id in _grace.keys():
		_grace[id] -= delta
		if _grace[id] <= 0.0:
			_grace.erase(id)
	if _shots.is_empty():
		return
	var me := _here()
	var players: Array = []
	for p in get_tree().get_nodes_in_group("players") if is_inside_tree() else []:
		if p is Combatant and not p.is_dead():
			players.append([p, Vector2(p.global_position.x - me.x, p.global_position.z - me.z), p.global_position.y, reach_to(p)])
	var keep: Array = []
	var leaves := Vector3.INF
	for s in _shots:
		var age := _clock - float(s.at)
		if age < 0.0:
			keep.append(s)
			continue
		if not s.out:
			s.out = true
			leaves = place(s)
		if age * float(s.v) >= float(s.end):
			if age - float(s.end) / float(s.v) < MELT:
				keep.append(s)   # drawn shrinking; it hurts nobody
			continue
		var f: Vector2 = s.o + s.d * (age * float(s.v))
		var struck := false
		for q in players:
			if f.distance_squared_to(q[1]) > q[3] * q[3] or q[2] > float(s.y) + TOP or _grace.has(q[0].get_instance_id()):
				continue
			struck = true
			_land(s, q[0])
			break
		if not struck:
			keep.append(s)
	_shots = keep
	if leaves != Vector3.INF and _pop_t <= 0.0 and is_inside_tree():
		_pop_t = 0.16
		Sfx.play("toxic_bubble", leaves, -3.0, 1.35)


func _land(s: Dictionary, p: Combatant) -> void:
	var id := p.get_instance_id()
	landed += 1
	_grace[id] = GRACE
	last_volley = int(s.volley)
	var tally: Dictionary = _hits.get_or_add(s.cast, {})
	var n := int(tally.get(id, 0))
	tally[id] = n + 1
	var at := place(s)
	if is_inside_tree():
		ImpactFx.burst(get_parent(), at, Vector3(-s.d.x, 0.4, -s.d.y), Color(1.0, 0.55, 0.45), 6)
	if on_hit.is_valid():
		on_hit.call(p, pow(FADE, n), int(s.volley), at)


# --- Drawing --------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _globs == null:
		return
	# Between two physics steps, as DrawnFrame draws the bodies: one step behind, on the way to the last.
	var now := _clock - (1.0 - Engine.get_physics_interpolation_fraction()) * get_physics_process_delta_time()
	var n := 0
	var m := 0
	for s in _shots:
		var age := now - float(s.at)
		var k := clampf(1.0 + age / maxf(float(s.bud), 0.01), 0.0, 1.0)
		if k <= 0.0 or n >= CAP:
			continue
		var over := age - float(s.end) / float(s.v)
		var big := k * k * (3.0 - 2.0 * k) if age < 0.0 else clampf(1.0 - over / MELT, 0.0, 1.0)
		var d: Vector2 = s.d
		var at := place(s, now) - _here()
		var turn := Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y))
		var stretch := 1.0 if age < 0.0 else 1.25
		_globs.set_instance_transform(n, Transform3D(turn * Basis.from_scale(Vector3(big, big, big * stretch)), at))
		_globs.set_instance_custom_data(n, Color(k if age < 0.0 else 2.0, float(n % 7) / 7.0, 0, 0))
		n += 1
		var low := Vector3(at.x, float(s.y) + 0.06, at.z)
		if age < 0.0:   # budding: the streak it will fly along
			low += Vector3(d.x, 0, d.y) * STREAK * 0.5
			_marks.set_instance_transform(m, Transform3D(turn * Basis.from_scale(Vector3(0.62, 1.0, STREAK)), low))
			_marks.set_instance_custom_data(m, Color(k, 0, 0, 0))
		else:
			_marks.set_instance_transform(m, Transform3D(Basis.from_scale(Vector3(1, 1, 1) * RADIUS * 3.4 * maxf(big, 0.01)), low))
			_marks.set_instance_custom_data(m, Color(2.0, 0, 0, 0))
		m += 1
	_globs.visible_instance_count = n
	_marks.visible_instance_count = m


## A white-hot heart in a red shell with a dark rim: bright and dark both, so it reads on mud, on green rot light and without its colour.
const GLOB_CODE := "
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform vec4 danger : source_color = vec4(1.0, 0.08, 0.05, 1.0);
varying flat vec4 info;
void vertex() {
	info = INSTANCE_CUSTOM;
	float w = sin(VERTEX.y * 14.0 + TIME * 11.0 + info.y * 40.0) * 0.06 + sin(VERTEX.x * 12.0 - TIME * 9.0) * 0.05;
	VERTEX += NORMAL * w * 0.5;
}
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float bud = step(info.x, 1.5);
	float pulse = mix(1.0, 0.75 + 0.25 * sin(TIME * 22.0), bud);
	vec3 shell = danger.rgb * 1.25;
	vec3 heart = vec3(1.6, 1.35, 1.1) * pulse;
	vec3 c = mix(shell, heart, smoothstep(0.8, 0.97, f));
	ALBEDO = mix(vec3(0.05, 0.0, 0.02), c, smoothstep(0.18, 0.4, f));
}
"
## info.x: 0..1 budding (a streak with arrowheads running the way it will go), 2 in flight (a dark spot with a red ring under it).
const MARK_CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform vec4 danger : source_color = vec4(1.0, 0.08, 0.05, 1.0);
varying flat vec4 info;
void vertex() { info = INSTANCE_CUSTOM; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (info.x > 1.5) {
		float r = length(q);
		float ring = smoothstep(0.62, 0.72, r) * (1.0 - smoothstep(0.9, 1.0, r));
		float spot = 1.0 - smoothstep(0.45, 0.72, r);
		ALBEDO = mix(vec3(0.02, 0.0, 0.01), danger.rgb, ring);
		ALPHA = max(ring * 0.95, spot * 0.6);
	} else {
		float along = UV.y;
		float head = fract(along * 3.0 - abs(q.x) * 0.55 - TIME * 1.6);
		float arrow = smoothstep(0.45, 0.55, head) * (1.0 - smoothstep(0.85, 0.95, head));
		float edge = 1.0 - smoothstep(0.75, 1.0, abs(q.x));
		ALBEDO = danger.rgb;
		ALPHA = edge * (0.18 + 0.72 * arrow) * smoothstep(0.0, 0.25, info.x) * (1.0 - along * 0.75);
	}
}
"
