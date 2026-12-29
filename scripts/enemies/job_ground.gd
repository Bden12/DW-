class_name JobGround
extends Node3D
## A patch of ground a waiting enemy's job leaves (step 580): mud, thorns, water, sap, cloud, sparks, a slack tide, a slipstream.
## Round (`radius`), or a lane from its place along `dir` (`length` > 0, `radius` half its width). It counts as in your way
## (GroupTactics.obstacles) if it slows or hurts, and goes first when the way out closes. Red shows only on what hurts.

const GROUP := &"job_grounds"
const FADE := 0.4
## slow: the player's pace in it. both: enemies too. prick: a small hit, once a GAP (ZoneFence's share). shock: a stack of Shock
## each SHOCK_EVERY s. spring: a jump off it goes that much faster. shots: the pace of every shot fired while it is up.
const LOOKS := {
	"mud": {"slow": 0.75, "rim": Color(0.42, 0.3, 0.16), "fill": Color(0.3, 0.2, 0.1, 0.75)},
	"thorns": {"slow": 0.65, "prick": true, "rim": GroundFx.DANGER, "fill": Color(0.24, 0.26, 0.1, 0.7)},
	"water": {"rim": Color(0.55, 0.8, 0.9), "fill": Color(0.2, 0.45, 0.6, 0.55)},
	"sap": {"slow": 0.7, "both": true, "rim": Color(0.72, 0.5, 0.14), "fill": Color(0.42, 0.25, 0.05, 0.7)},
	"cloud": {"spring": 1.2247, "rim": Color(0.95, 0.96, 1.0), "fill": Color(0.85, 0.88, 1.0, 0.55)},   # half as high again
	"spark": {"shock": true, "rim": GroundFx.DANGER, "fill": Color(1.0, 0.85, 0.3, 0.35)},
	"slack": {"shots": 0.5, "rim": Color(0.75, 0.8, 1.0), "fill": Color(0.6, 0.65, 0.95, 0.16)},
	"stream": {"rim": Color(0.6, 1.0, 0.85), "fill": Color(0.55, 0.95, 0.85, 0.3)},
}
const GAP := 1.0
const SHOCK_EVERY := 0.8
const STREAM := [1.3, 0.75]      # with it, against it
const LOW := 0.55                # feet above this are clear of it

static var live: Array = []      # those that change shots or jumps, so a shot in a plain fight asks nobody

var look := "mud"
var radius := 1.0
var length := 0.0
var dir := Vector3.FORWARD
var life := 4.0
var mode: Enums.Mode = Enums.Mode.NORMAL
var pricks := 0
var _t := 0.0
var _next := {}
var _fill: MeshInstance3D


static func put(parent: Node, at: Vector3, p_look: String, r: float, secs: float, p_mode: Enums.Mode = Enums.Mode.NORMAL,
		p_dir: Vector3 = Vector3.ZERO, p_length: float = 0.0) -> JobGround:
	var g := JobGround.new()
	g.look = p_look
	g.radius = r
	g.life = secs
	g.mode = p_mode
	g.length = p_length
	g.dir = Vector3(p_dir.x, 0, p_dir.z).normalized() if p_length > 0.0 else Vector3.FORWARD
	parent.add_child(g)
	WorldPos.place(g, at)
	g._build()
	return g


static func all(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group(GROUP).filter(func(g): return not g.fading() and not g.is_queued_for_deletion())


## The one of `p_look` that `p` stands in, or null.
static func at(tree: SceneTree, p: Vector3, p_look: String) -> JobGround:
	for g in tree.get_nodes_in_group(GROUP):
		if g.look == p_look and not g.fading() and g.covers(p):
			return g
	return null


## How much faster a jump off this spot goes.
static func spring(p: Vector3) -> float:
	for g in live:
		if is_instance_valid(g) and g.data().has("spring") and not g.fading() and g.covers(p):
			return g.data().spring
	return 1.0


## The slack tides a shot fired now will meet: [centre, radius, pace] each. It keeps them, so it lands when it was booked to.
static func tides() -> Array:
	var out: Array = []
	for g in live:
		if is_instance_valid(g) and g.data().has("shots") and not g.fading():
			out.append([g.global_position, g.radius, g.data().shots])
	return out


static func tide_pace(list: Array, p: Vector3) -> float:
	for s in list:
		if Vector2(p.x - s[0].x, p.z - s[0].z).length() < s[1]:
			return s[2]
	return 1.0


## The longer a shot from `from` to `to` at `speed` takes because of them.
static func tide_delay(from: Vector3, to: Vector3, speed: float) -> float:
	var out := 0.0
	var far := Vector2(to.x - from.x, to.z - from.z).length()
	for s in tides():
		var inside := 0
		for i in 20:
			var p := from.lerp(to, (i + 0.5) / 20.0)
			inside += 1 if Vector2(p.x - s[0].x, p.z - s[0].z).length() < s[1] else 0
		out += far * inside / 20.0 / speed * (1.0 / s[2] - 1.0)
	return out


func data() -> Dictionary:
	return LOOKS[look]


func fading() -> bool:
	return _t >= life


func in_the_way() -> bool:
	return data().has("slow") or data().has("shock")


func covers(p: Vector3, margin: float = 0.0) -> bool:
	if length > 0.0:
		return AttackTelegraph.point_in_line(p, WorldPos.of(self), dir, length, radius * 2.0, margin)
	return AttackTelegraph.point_in_circle(p, WorldPos.of(self), radius, margin)


func drop() -> void:
	_t = maxf(_t, life)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(GROUP)
	if data().has("shots") or data().has("spring"):
		live.append(self)


func _exit_tree() -> void:
	live.erase(self)


func _physics_process(delta: float) -> void:
	advance(delta, get_tree().get_nodes_in_group("players"), get_tree().get_nodes_in_group("enemies"))


## Its clock and whoever stands in it (tests call it).
func advance(delta: float, players: Array, enemies: Array) -> void:
	_t += delta
	if fading():
		GroundFx.set_param(_fill, &"fade", clampf(1.0 - (_t - life) / FADE, 0.0, 1.0))
		if _t >= life + FADE:
			queue_free()
		return
	var d := data()
	for p in players:
		if p is PlayerController and not p.is_dead() and covers(p.global_position) and p.global_position.y < WorldPos.of(self).y + LOW:
			_on_player(p, d, delta)
	for n in enemies:
		var who := n as Enemy
		if who == null or who.is_dead() or not covers(who.global_position):
			continue
		if d.get("both", false):
			who.hurry(d.slow, 0.2)
		if look == "stream":
			who.hurry(_with(who.velocity), 0.2)
		if look == "water" and who.statuses.has(Enums.Status.BURN):
			who.statuses.active.erase(Enums.Status.BURN)
			who.popup_text("Doused", Color(0.6, 0.85, 1.0))
		if look == "sap" and who.statuses.has(Enums.Status.BURN):
			ignite(enemies)
			return


func _on_player(p: PlayerController, d: Dictionary, delta: float) -> void:
	if d.has("slow"):
		p.apply_terrain(d.slow)
	if look == "stream":
		p.apply_terrain(_with(p.velocity))
	var id := p.get_instance_id()
	_next[id] = float(_next.get(id, 0.0)) - delta
	if _next[id] > 0.0:
		return
	if d.get("prick", false):
		_next[id] = GAP
		pricks += 1
		p.receive({"damage": FloorHazard.damage_for(p, Tuning.FENCE_SHARE * FloorHazard.share_mult(mode, OverloadLadder.of(self)), Enums.Element.NEUTRAL),
			"crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true, "by": "Thorn bed"})
	elif d.get("shock", false):
		_next[id] = SHOCK_EVERY
		Enemy.shock_player(p, 1)


func _with(v: Vector3) -> float:
	var along := Vector3(v.x, 0, v.z).normalized().dot(dir)
	return STREAM[0] if along > 0.5 else (STREAM[1] if along < -0.5 else 1.0)


## Fire on sap: it goes up at once, and whoever stands in it is caught out.
func ignite(enemies: Array) -> void:
	drop()
	Sfx.play("elem_pyre", global_position, -3.0)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Vector3.UP, Color(1.0, 0.6, 0.2), 16)
	for n in enemies:
		if n is Enemy and not n.is_dead() and covers(n.global_position):
			n.caught_out()


# --- Its look ---------------------------------------------------------------------------------------

func _build() -> void:
	var d := data()
	var size := Vector2(radius, length) if length > 0.0 else Vector2(radius, radius)
	var shape := GroundFx.Shape.LINE if length > 0.0 else GroundFx.Shape.CIRCLE
	_fill = GroundFx.decal(shape, GroundFx.Mode.CRAWL, size, d.rim, d.fill, 0.07 if look in ["thorns", "spark"] else 0.05, 0.035, _on_hills() if length <= 0.0 else null)
	GroundFx.set_param(_fill, &"noise_amount", 0.6)
	GroundFx.set_param(_fill, &"noise_scale", 1.4)
	add_child(_fill)
	if length > 0.0:
		_fill.rotation.y = atan2(-dir.x, -dir.z)
	match look:
		"thorns": _spikes(Color(0.34, 0.27, 0.14), 22, 0.05, 0.5)
		"cloud": _puffs()


## The disc laid over uneven ground, where the field has a heightmap; null on a flat floor.
func _on_hills() -> Mesh:
	var area := get_parent()
	while area != null and not area.has_method("height_at"):
		area = area.get_parent()
	if area == null or not is_inside_tree():
		return null
	var base := global_position
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rings := clampi(ceili(radius * 1.5), 2, 8)
	for k in rings:
		for i in 32:
			var o0 := Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0)) * radius
			var o1 := Vector3(cos(TAU * (i + 1) / 32.0), 0, sin(TAU * (i + 1) / 32.0)) * radius
			var a := float(k) / rings
			var b := float(k + 1) / rings
			for v in [o0 * b, o1 * b, o1 * a, o0 * b, o1 * a, o0 * a]:
				st.add_vertex(Vector3(v.x, maxf(float(area.height_at(base.x + v.x, base.z + v.z)), 0.0) - base.y, v.z))
	return st.commit()


func _spikes(color: Color, count: int, wide: float, high: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 5
	cone.rings = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = count
	for i in count:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius * 0.85
		var h := high * rng.randf_range(0.6, 1.2)
		var tilt := Basis(Vector3(cos(ang), 0, sin(ang)).cross(Vector3.UP).normalized(), rng.randf_range(-0.6, 0.6))
		mm.set_instance_transform(i, Transform3D(ZoneFence._sized(tilt, Vector3(wide, h, wide)), Vector3(cos(ang) * r, h * 0.4, sin(ang) * r)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = EnvMaterials.flat(color)
	add_child(m)


func _puffs() -> void:
	for i in 5:
		var m := KindJob.orb(Color(0.92, 0.94, 1.0), radius * (0.34 if i else 0.45), 0.25)
		m.position = Vector3(cos(i * 1.6), 0.0, sin(i * 1.6)) * (radius * 0.5 if i else 0.0) + Vector3(0, 0.08, 0)
		m.scale.y = 0.5
		add_child(m)
