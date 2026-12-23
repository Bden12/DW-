class_name UnseenBridge
extends Node3D
## The Unseen Bridge (step 445, docs/PLAN-knellborn.md): forty-five metres of open void, crossed on slabs of star-glass nobody can see. Ring the bell on
## a ledge and its echo runs out over the drop, lighting each slab as it passes; then they are gone again, and only the one under your feet shows.
## Three stretches between ledges: the way; the way quicker, and gone sooner; and one where the echo comes back FOLDED: it shows the way mirrored over the
## silver line down the middle. The bells ring as often as you like. A fall costs a share of max HP and puts you back on the last ledge.
## Nothing else gives the way away: the landing marker shows no ground here (`HIDDEN`). The way is new every run; `open_all` lights it for good.
## Local space: the void's south edge, middle; the way runs north (-z). Row 0 is the southernmost of a stretch.

signal said(text: String)
signal rung(leg: int)
signal fell(player: PlayerController)

const SLAB := 2.5
const COLS := 8                                  # 20 m across
const ROWS := 6                                  # a stretch: 15 m
const LEDGE := 5.0
const LEGS := 3
const LEG_LENGTH := ROWS * SLAB + LEDGE
const ECHO_SPEED := [9.0, 13.0, 10.0]            # m/s the echo runs
const GLOW := [3.0, 1.7, 2.8]                    # s a slab shows after it passed
const FALL_Y := -2.5
const HIDDEN := &"unseen_ground"                 # LandingMarker shows nothing over a body with this

var mode: Enums.Mode = Enums.Mode.NORMAL
var paths: Array = []                            # one Array[Vector2i] (col, row) a stretch, south to north
var bells: Array[EchoBell] = []
var done := false
var falls := 0
var _slabs := {}                                 # Vector3i(leg, col, row) -> {mat, node}
var _ghosts := {}                                # the folded echo's: same keys, no footing
var _light := {}                                 # mat -> [seconds left, of]
var _echo := {}                                  # {leg, r}
var _ring: WaveRing
var _last := {}                                  # player id -> the last ledge stood on
var _feet := {}                                  # player id -> the slab under them


## Three safe ways: north a row at a time, sideways a little in each; neighbours always share an edge. The third takes smaller steps: it is read mirrored.
static func compose(rng: RandomNumberGenerator) -> Array:
	var out := []
	for leg in LEGS:
		var way: Array[Vector2i] = []
		var col := rng.randi_range(1, COLS - 2)
		var last := 0
		for row in ROWS:
			way.append(Vector2i(col, row))
			if row == ROWS - 1:
				break
			var go: int = [-3, -2, -1, 1, 2, 3][rng.randi() % 6] if leg < 2 else [-2, -1, 1, 2][rng.randi() % 4]
			if signi(go) == -signi(last) and rng.randf() < 0.5:
				go = -go
			if col + go < 0 or col + go > COLS - 1:
				go = -go
			for i in absi(go):
				col += signi(go)
				way.append(Vector2i(col, row))
			last = go
		out.append(way)
	return out


static func fold(cell: Vector2i) -> Vector2i:
	return Vector2i(COLS - 1 - cell.x, cell.y)


static func centre(leg: int, cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5 - COLS * 0.5) * SLAB, 0, -leg * LEG_LENGTH - (cell.y + 0.5) * SLAB)


## The middle of ledge `i`: 0 is the one you start from, 3 the far one.
static func ledge(i: int) -> Vector3:
	return Vector3(0, 0, LEDGE * 0.5 - i * LEG_LENGTH)


## The slab's cell under local `p`, or (-1, -1).
static func cell_at(leg: int, p: Vector3) -> Vector2i:
	var c := Vector2i(floori(p.x / SLAB + COLS * 0.5), floori((-p.z - leg * LEG_LENGTH) / SLAB))
	return c if c.x >= 0 and c.x < COLS and c.y >= 0 and c.y < ROWS else Vector2i(-1, -1)


## Which stretch local `p` is over (-1: a ledge, or past the ends).
static func leg_at(p: Vector3) -> int:
	for leg in LEGS:
		if p.z < -leg * LEG_LENGTH and p.z > -leg * LEG_LENGTH - ROWS * SLAB:
			return leg
	return -1


func _ready() -> void:
	for leg in LEGS:
		for c in paths[leg]:
			_slab(leg, c, true)
		if leg == 2:
			for c in paths[leg]:
				_slab(leg, fold(c), false)
	for leg in LEGS:
		var b := EchoBell.new()
		b.leg = leg
		b.position = ledge(leg) + Vector3(4.0, 0, 0.6)
		add_child(b)
		b.used.connect(func(_p): ring(leg))
		bells.append(b)
	_dress()
	_ring = WaveRing.make(NadirKit.STARLIGHT, NadirKit.STARLIGHT, 0.5, 0.5)
	add_child(_ring)
	_ring.visible = false


func _slab(leg: int, c: Vector2i, solid: bool) -> void:
	var n := Node3D.new()
	n.position = centre(leg, c)
	add_child(n)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tone := NadirKit.STARLIGHT if solid and leg < 2 else Color(0.8, 0.78, 1.0)
	mat.albedo_color = Color(tone, 0.0)
	var edge := SLAB * 0.5 - 0.08
	for i in 4:                                    # a bright rim, and a fainter pane in it
		var side := i < 2
		var s := -1.0 if i % 2 == 0 else 1.0
		BellKit.box(n, Vector3(0.12 if side else edge * 2.0, 0.08, edge * 2.0 if side else 0.12), mat, Vector3(s * edge if side else 0.0, 0.0, 0.0 if side else s * edge))
	var pane := mat.duplicate()
	BellKit.box(n, Vector3(edge * 2.0, 0.04, edge * 2.0), pane, Vector3(0, -0.02, 0))
	n.visible = false
	for m in n.get_children():
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_slabs if solid else _ghosts)[Vector3i(leg, c.x, c.y)] = {"node": n, "mat": mat, "pane": pane, "left": 0.0, "of": 1.0}
	if not solid:
		return
	var body := StaticBody3D.new()
	body.set_meta(HIDDEN, true)
	body.set_meta(Projectile.SHOTS_PASS, true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SLAB, 0.4, SLAB)
	shape.shape = box
	body.add_child(shape)
	body.position = centre(leg, c) + Vector3(0, -0.2, 0)
	add_child(body)


## The void's walls going down into the dark, the silver line the third echo folds over, and bobs hung beside the ledges.
func _dress() -> void:
	var half := COLS * SLAB * 0.5
	for leg in LEGS:
		var mid := -leg * LEG_LENGTH - ROWS * SLAB * 0.5
		for s in [-1.0, 1.0]:
			BellKit.box(self, Vector3(0.6, 9.0, ROWS * SLAB), NadirKit.stone(0.55), Vector3(s * (half + 0.3), -4.5, mid))
			BellKit.box(self, Vector3(half * 2.0, 9.0, 0.6), NadirKit.stone(0.7), Vector3(0, -4.62, mid + s * (ROWS * SLAB * 0.5 + 0.3)))
			BellKit.box(self, Vector3(half * 2.0, 0.1, 0.24), NadirKit.silver(), Vector3(0, 0.01, mid + s * (ROWS * SLAB * 0.5 + 0.14)))
			NadirKit.bob(self, Vector3(s * (half - 0.7), -0.4 + 0.5 * leg, mid + 4.0 * s), 0.9, 7.0)
	var z := -2.0 * LEG_LENGTH
	BellKit.box(self, Vector3(0.09, 0.05, ROWS * SLAB), NadirKit.star(1.1), Vector3(0, -0.03, z - ROWS * SLAB * 0.5))
	BarrowKit.sign_text(self, "The echo is folded", Color(0.85, 0.9, 1.0), 2.9, 56).position = ledge(2) + Vector3(0, 2.9, 0)


func ring(leg: int) -> void:
	if done or not _echo.is_empty():
		return
	_echo = {"leg": leg, "r": 0.0}
	if is_inside_tree():
		Sfx.play("peal_bell", bells[leg].global_position + Vector3(0, 2, 0), -1.0, [1.5, 1.7, 1.3][leg])
	said.emit(["The echo finds the glass over the drop. Remember where it rang.", "Quicker, and sooner gone. Ring again if you need to.",
		"It comes back folded: the way it shows lies mirrored over the silver line."][leg])
	rung.emit(leg)


## The chime past it is rung: every slab stays lit.
func open_all() -> void:
	done = true
	_echo = {}
	_ring.visible = false
	for b in bells:
		b.enabled = false
	for s in _ghosts.values():
		s.node.visible = false
	for s in _slabs.values():
		_paint(s, 0.8)


func _paint(s: Dictionary, a: float) -> void:
	s.node.visible = a > 0.01
	(s.mat as StandardMaterial3D).albedo_color.a = a
	(s.pane as StandardMaterial3D).albedo_color.a = a * 0.3


func _physics_process(delta: float) -> void:
	advance(delta, get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead()))


func _local(p: Node3D) -> Vector3:
	return to_local(p.global_position) if is_inside_tree() else p.position


func advance(delta: float, who: Array) -> void:
	_watch(who)
	if done:
		return
	_run_echo(delta)
	var feet := _feet.values()
	for set_ in [_slabs, _ghosts]:
		for k in set_:
			var s: Dictionary = set_[k]
			if s.left > 0.0:
				s.left = maxf(s.left - delta, 0.0)
			elif not s.node.visible and not feet.has(k):
				continue
			var a := clampf(s.left / 0.7, 0.0, 1.0)
			if set_ == _slabs and feet.has(k):
				a = maxf(a, 0.55)
			_paint(s, a)


## Lights each slab as the ring passes over it. The folded one shows the mirror image, never the slabs themselves.
func _run_echo(delta: float) -> void:
	if _echo.is_empty():
		return
	var leg: int = _echo.leg
	var from := ledge(leg)
	var was: float = _echo.r
	_echo.r += ECHO_SPEED[leg] * delta
	_ring.visible = true
	_ring.position = from + Vector3(0, 0.05, 0)
	_ring.pose(_echo.r, clampf(1.0 - _echo.r / 24.0, 0.0, 0.8))
	var shown: Dictionary = _ghosts if leg == 2 else _slabs
	for k in shown:
		if k.x != leg:
			continue
		var d: float = centre(leg, Vector2i(k.y, k.z)).distance_to(from)
		if d > was and d <= _echo.r:
			shown[k].left = GLOW[leg]
			if is_inside_tree() and k.y % 2 == 0:
				Sfx.play("plate_step", to_global(centre(leg, Vector2i(k.y, k.z))), -13.0, 2.0)
	if _echo.r > 24.0:
		_echo = {}
		_ring.visible = false


## Where everyone stands; and whoever has gone over the edge comes back to their last ledge.
func _watch(who: Array) -> void:
	_feet.clear()
	for p in who:
		var l := _local(p)
		if absf(l.x) > COLS * SLAB * 0.5 + 0.6 or l.z > LEDGE + 1.0 or l.z < -LEGS * LEG_LENGTH - 1.0:
			continue
		var leg := leg_at(l)
		var id: int = p.get_instance_id()
		if leg < 0 and l.y > -0.3:
			_last[id] = clampi(roundi((LEDGE * 0.5 - l.z) / LEG_LENGTH), 0, LEGS)
		elif leg >= 0 and absf(l.y) < 0.3:
			var c := cell_at(leg, l)
			_feet[id] = Vector3i(leg, c.x, c.y)
		if l.y < FALL_Y:
			_catch(p, int(_last.get(id, 0)))


func _catch(p: PlayerController, i: int) -> void:
	falls += 1
	NadirKit.hurt(p, Tuning.KB_NADIR_FALL, Enums.Element.NEUTRAL, mode)
	var at := ledge(i)
	FallReturn.put(p, to_global(at) if is_inside_tree() else at)
	fell.emit(p)


## Whether local `p` has something under it.
func holds(p: Vector3) -> bool:
	var leg := leg_at(p)
	if leg < 0:
		return true
	var c := cell_at(leg, p)
	return _slabs.has(Vector3i(leg, c.x, c.y))
