class_name DeepFall
extends Node3D
## What comes off the roof of the Lantern Deep (step 422, GDD 14 and 20). The floor hazards' rulebook: it warns before it
## hurts, players only, a share of max HP, never the killing blow from above FLOOR_SAFE_HP, and Hard shortens only the quiet.
##   CRYSTAL  one great fang of quartz: grit sifts down, a red ring closes for 1.2 s, it lands and stands there a while.
##   ROCK     three boulders, one after another along a line: each has its own ring, so you walk out sideways.
##   PIPES    a run of basalt columns that slam up out of the floor instead (step 446): the same rings, and they throw you clear.
##   BREATH   is DeepBreath's.
## Where one has fallen before, the floor is scarred: you can read the spot while it is quiet. Map shape: "rockfall".

signal hurt(player: PlayerController, amount: float)

enum Kind { CRYSTAL, ROCK, PIPES, BREATH }

const REST := 3.0
const WARN := 1.2
const DROP := 0.42             # the last of the warning: it is in the air
const FROM := 13.0             # metres up
const LIE := 2.6               # it lies there this long, then sinks into its own dust
const SINK := 0.5
const RADIUS := {Kind.CRYSTAL: 2.2, Kind.ROCK: 1.6, Kind.PIPES: 1.6, Kind.BREATH: 1.6}
const SHARE := {Kind.CRYSTAL: 0.14, Kind.ROCK: 0.09, Kind.PIPES: 0.09, Kind.BREATH: 0.03}
const RISE := 0.12             # seconds a column takes to come up
const THROW := 9.0             # m/s it sends you off with
## What each sounds like, what lies about its spot, and what comes.
const WARN_SOUND := {Kind.CRYSTAL: "crystal_groan", Kind.ROCK: "roof_groan", Kind.PIPES: "pipe_groan", Kind.BREATH: "organ_draw"}
const LAND_SOUND := {Kind.CRYSTAL: "crystal_crash", Kind.ROCK: "rock_crash", Kind.PIPES: "pipe_slam", Kind.BREATH: "organ_blow"}
const BITS := {Kind.CRYSTAL: &"quartz_chips", Kind.ROCK: &"rubble", Kind.PIPES: &"pipe_rubble"}
const PIECE := {Kind.CRYSTAL: &"quartz_fang", Kind.ROCK: &"boulder", Kind.PIPES: &"pipe_fist"}
const ROLL := 0.45             # seconds between boulders
const STRIDE := 2.5            # and metres
const FLOOR_SAFE_HP := 0.15
const HEAD := 3.0              # it hits what stands under it, not what is a storey up
const NEAR := 45.0             # metres from the camera past which looks stop

var kind := Kind.CRYSTAL
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var phase_offset := 0.0
var rest_mult := 1.0
var active := true
var single := false
var hits := 0
var marks: Array[Vector3] = []    # where they land, from the middle; one ROLL apart
var _t := 0.0
var _warned: Array[bool] = []
var _looks: Array = []            # per mark: {"ring", "shade", "piece", "grit", "turn"}


## `along`: which way a rockfall runs.
static func make(p_kind: Kind, at: Vector3, along: float = 0.0, offset: float = 0.0, p_mode: Enums.Mode = Enums.Mode.NORMAL,
		p_overload: int = 0) -> DeepFall:
	var f := DeepFall.new()
	f.kind = p_kind
	f.position = Vector3(at.x, 0, at.z)
	f.phase_offset = offset
	f.mode = p_mode
	f.overload = p_overload
	var n := 1 if p_kind == Kind.CRYSTAL else 3
	for i in n:
		f.marks.append(Vector3(0, 0, (i - (n - 1) * 0.5) * STRIDE).rotated(Vector3.UP, along))
		f._warned.append(false)
	return f


## One that starts to warn `wait` s from now, comes down once, and goes (a boss's cave-in).
static func once(p_kind: Kind, at: Vector3, along: float, wait: float, p_mode: Enums.Mode, p_overload: int) -> DeepFall:
	var f := make(p_kind, at, along, 0.0, p_mode, p_overload)
	f.single = true
	f.phase_offset = maxf(f.rest() - 0.02 - wait, 0.0)
	return f


func _ready() -> void:
	add_to_group("hazards")
	overload = maxi(overload, OverloadLadder.of(self))
	_build()


func _physics_process(delta: float) -> void:
	advance(delta)
	if single and _t >= period() - phase_offset - 0.05:
		active = false
		queue_free()


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) < NEAR * NEAR:
		_animate()


# --- Timing -------------------------------------------------------------------------------------------

func rest() -> float:
	return REST * FloorHazard.dead_mult(mode) * rest_mult


## When mark `i` starts to warn, and when it lands, from the start of the cycle.
func warn_at(i: int) -> float:
	return rest() + i * ROLL


func land_at(i: int) -> float:
	return warn_at(i) + WARN


func period() -> float:
	return land_at(marks.size() - 1) + LIE + SINK


func clock() -> float:
	return fposmod(_t + phase_offset, period())


func look() -> StringName:
	var c := clock()
	for i in marks.size():
		if c >= warn_at(i) and c < land_at(i):
			return &"warn"
	return &"idle"


func advance(delta: float, players = null) -> void:
	if not active:
		return
	var before := clock()
	_t += delta
	var now := clock()
	for i in marks.size():
		if before < warn_at(i) and now >= warn_at(i):
			_warned[i] = true
			_sound(WARN_SOUND[kind], i, -4.0 if i == 0 else -9.0)
		elif before < land_at(i) and now >= land_at(i) and _warned[i]:      # never without having shown its ring
			_warned[i] = false
			_land(i, players)


func _land(i: int, players: Variant) -> void:
	var pool: Array = players if players != null else (get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	var at := (global_position if is_inside_tree() else position) + marks[i]
	for p in pool:
		if not (p is PlayerController) or p.is_dead():
			continue
		var feet: Vector3 = p.global_position if p.is_inside_tree() else p.position
		if Vector2(feet.x - at.x, feet.z - at.z).length() <= RADIUS[kind] and absf(feet.y - at.y) < HEAD:
			_hurt(p)
			if kind == Kind.PIPES:
				var off := Vector3(feet.x - at.x, 0, feet.z - at.z)
				p.shove((off.normalized() if off.length() > 0.1 else Vector3.RIGHT) * THROW)
		if p.is_inside_tree() and feet.distance_to(at) < 12.0:
			p.jolt_camera(0.22 if kind == Kind.CRYSTAL else 0.14)
	if not is_inside_tree():
		return
	_sound(LAND_SOUND[kind], i, 0.0)
	FinisherFx.quake(self, to_global(marks[i]), RADIUS[kind] * 0.6)


func _hurt(p: PlayerController) -> void:
	var dmg := FloorHazard.damage_for(p, SHARE[kind] * FloorHazard.share_mult(mode, overload), Enums.Element.GROUND)
	if p.hp > p.max_hp * FLOOR_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	hits += 1
	hurt.emit(p, dmg)


func _sound(id: String, i: int, db: float) -> void:
	if is_inside_tree():
		Sfx.play(id, to_global(marks[i] + Vector3(0, 0.6, 0)), db)


# --- Where it is ----------------------------------------------------------------------------------------

func covers(p: Vector3) -> bool:
	var at := global_position if is_inside_tree() else position
	return marks.any(func(m: Vector3) -> bool: return Vector2(p.x - at.x - m.x, p.z - at.z - m.z).length() <= RADIUS[kind])


func map_kind() -> String:
	return "rockfall"


func footprint() -> Rect2:
	var r := Rect2(Vector2(position.x + marks[0].x, position.z + marks[0].z), Vector2.ZERO)
	for m in marks:
		r = r.expand(Vector2(position.x + m.x, position.z + m.z))
	return r.grow(RADIUS[kind])


# --- Looks ----------------------------------------------------------------------------------------------

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(position.x * 10.0), int(position.z * 10.0)))
	var r: float = RADIUS[kind]
	for m in marks:
		var scar := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(r, r) * 0.9, Color.BLACK, Color(0.02, 0.018, 0.02, 0.55), 0.4, 0.014)
		GroundFx.set_param(scar, &"noise_amount", 0.8)
		GroundFx.set_param(scar, &"noise_scale", 2.2)
		var shade := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(r, r) * 0.75, Color.BLACK, Color(0.0, 0.0, 0.0, 0.75), 0.5, 0.02)
		var ring := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(r, r), GroundFx.DANGER, Color(GroundFx.DANGER, 0.14), 0.1, 0.03)
		var bits := _piece(BITS[kind], r * 0.55)
		bits.position.y = -0.05
		var piece := _piece(PIECE[kind], 0.85 if kind == Kind.ROCK else 1.0)
		var grit := GroundFx.dust(0.7)
		for n: Node3D in [scar, shade, ring, bits, piece, grit]:
			n.position += m
			add_child(n)
		_looks.append({"ring": ring, "shade": shade, "piece": piece, "grit": grit, "turn": rng.randf() * TAU, "k": piece.scale.x})
		grit.one_shot = false
		grit.explosiveness = 0.0
		var fall: ParticleProcessMaterial = grit.process_material
		fall.direction = Vector3.DOWN
		fall.spread = 6.0
		fall.gravity = Vector3(0, -9.0, 0)
		fall.scale_min = 0.12
		fall.scale_max = 0.3
		grit.lifetime = 0.9
		bits.rotation.y = rng.randf() * TAU
		grit.position.y = 4.5
		if kind == Kind.PIPES:      # dust jumps off the floor over them instead
			fall.direction = Vector3.UP
			fall.spread = 40.0
			grit.position.y = 0.1
	_animate()


static func _piece(id: StringName, k: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = DeepKit.mesh(id)
	m.scale = Vector3.ONE * k
	return m


func _animate() -> void:
	var c := clock()
	for i in _looks.size():
		var l: Dictionary = _looks[i]
		var up := land_at(i) - c      # seconds till it lands
		var warned := active and up > 0.0 and up <= WARN
		(l.ring as Node3D).visible = warned
		(l.shade as Node3D).visible = warned and kind != Kind.PIPES
		if (l.grit as GPUParticles3D).emitting != warned:
			(l.grit as GPUParticles3D).emitting = warned
		if warned:
			var u := 1.0 - up / WARN
			GroundFx.set_param(l.ring, &"progress", u)
			(l.shade as Node3D).scale = Vector3.ONE * lerpf(0.25, 1.0, u)
		var piece: MeshInstance3D = l.piece
		var lain := -up
		if kind == Kind.PIPES:
			_animate_pipes(piece, i, lain, l.turn)
			continue
		piece.visible = active and up <= DROP and lain < LIE + SINK
		if not piece.visible:
			continue
		var air := clampf(up / DROP, 0.0, 1.0)      # 1 as it lets go, 0 as it lands
		var y := FROM * (1.0 - (1.0 - air) * (1.0 - air))
		var gone := clampf((lain - LIE) / SINK, 0.0, 1.0)
		piece.position = marks[i] + Vector3(0, y - 2.4 * gone * gone, 0)
		piece.rotation = Vector3(0.0 if kind == Kind.CRYSTAL else air * 3.0, l.turn, 0.12 if kind == Kind.CRYSTAL else air * 1.7)


const DEEP_UNDER := 2.7

## Their tops tremble in the floor as the ring closes, slam up past where they stop, settle, and sink back.
func _animate_pipes(piece: MeshInstance3D, i: int, lain: float, turn: float) -> void:
	piece.visible = active and lain > -WARN and lain < LIE + SINK
	if not piece.visible:
		return
	var y := 0.0
	if lain < 0.0:
		var u := 1.0 + lain / WARN
		y = -DEEP_UNDER + (0.24 + 0.05 * sin(_t * 34.0)) * u + 0.10
	else:
		var k := clampf(lain / RISE, 0.0, 1.0)
		y = lerpf(-DEEP_UNDER, 0.0, k) + 0.22 * sin(clampf((lain - RISE * 0.7) / 0.28, 0.0, 1.0) * PI)
		var gone := clampf((lain - LIE) / SINK, 0.0, 1.0)
		y -= DEEP_UNDER * 1.1 * gone * gone
	piece.position = marks[i] + Vector3(0, y, 0)
	piece.rotation = Vector3(0, roundf(turn / (PI / 3.0)) * PI / 3.0, 0)      # square with the honeycomb


## For pictures: frozen `u` of the way through a warning (or "idle", or "lying").
func pose(state: String, u := 0.6) -> void:
	set_physics_process(false)
	phase_offset = 0.0
	_t = {"idle": 0.3, "warn": rest() + WARN * u, "lying": land_at(marks.size() - 1) + 0.4}.get(state, 0.3)
	_animate()
