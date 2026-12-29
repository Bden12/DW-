class_name GraveLanterns
extends Node3D
## The Grave Lanterns (step 434, docs/PLAN-knellborn.md): a plot of 18 x 10 grave slabs, most of them hollow and full of spores. Light a lantern and a
## ghost lamb trots the safe way to the next strip of whole ground, each slab glowing behind it for a moment; then it is dark again and you walk it from
## memory (light it again as often as you like). Three stretches: the lamb is quicker on the second, and on the third it comes from the far side to you.
## A hollow slab hisses, then bursts: a share of max HP and Poison. The way is new every run. Rung through (`open_all`), the whole plot is safe.
## Local space: the plot's west edge, middle; slabs run east (+x). Columns 0-1, 6, 11, 16-17 are whole ground.

signal said(text: String)
signal burst(col: int, row: int)
signal lit(leg: int)
signal hurt(player: PlayerController, amount: float)

const SLAB := 2.5
const COLS := 18
const ROWS := 10
const LEGS := [[2, 5], [7, 10], [12, 15]]        # first and last hollow column of each stretch
const LAMP_COL := [1, 6, 11]
const LAMB_SPEED := [8.0, 10.5, 9.0]
const GLOW := [2.6, 2.0, 2.8]                    # s a slab stays lit behind the lamb
const HISS := 0.45
const REST := 1.6
const REACH := 2.3
const EDGE := 0.3                                # a foot this near a slab's rim is still on its neighbour

var mode: Enums.Mode = Enums.Mode.NORMAL
var paths: Array = []          # one Array[Vector2i] a leg: the safe slabs, in walking order
var safe := {}                 # Vector2i -> true
var lamps: Array[GraveLantern] = []
var done := false
var bursts := 0
var _slabs: MultiMeshInstance3D
var _glow := {}                # Vector2i -> seconds of light left
var _hiss := {}                # Vector2i -> seconds (HISS down to 0 bursts, then REST)
var _run := {}                 # the lamb on its way: {leg, t}
var _lamb: Node3D
var _legs: Array = []
var _step := 0.0


## Three safe ways. In every column the way goes up or down a little, then on; neighbours always share an edge.
static func compose(rng: RandomNumberGenerator) -> Array:
	var out := []
	for leg in LEGS:
		var way: Array[Vector2i] = []
		var row := rng.randi_range(3, ROWS - 4)
		var last := 0
		for col in range(leg[0], leg[1] + 1):
			way.append(Vector2i(col, row))
			var go: int = [-3, -2, -1, 1, 2, 3][rng.randi() % 6]
			if signi(go) == -signi(last) and rng.randf() < 0.5:
				go = -go
			if row + go < 1 or row + go > ROWS - 2:
				go = -go
			go = clampi(row + go, 1, ROWS - 2) - row
			for i in absi(go):
				row += signi(go)
				way.append(Vector2i(col, row))
			last = go
		out.append(way)
	return out


static func centre(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * SLAB, 0, (cell.y + 0.5 - ROWS * 0.5) * SLAB)


static func cell_at(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / SLAB), floori(p.z / SLAB + ROWS * 0.5))


static func is_hollow_col(col: int) -> bool:
	return LEGS.any(func(l): return col >= l[0] and col <= l[1])


static func lamp_point(leg: int) -> Vector3:
	return Vector3((LAMP_COL[leg] + 0.5) * SLAB, 0, -SLAB * 0.5 if leg == 1 else SLAB * 0.5)


func _ready() -> void:
	for w in paths:
		for c in w:
			safe[c] = true
	_build_slabs()
	for i in LEGS.size():
		var l := GraveLantern.new()
		l.leg = i
		l.position = lamp_point(i)
		add_child(l)
		l.used.connect(func(_p): light(i))
		lamps.append(l)
	_lamb = Node3D.new()
	_lamb.visible = false
	add_child(_lamb)
	_legs = BarrowKit.lamb(_lamb, 1.3)[1]


func _build_slabs() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(SLAB - 0.16, 0.1, SLAB - 0.16)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	var cells: Array[Vector2i] = []
	for c in COLS:
		for r in ROWS:
			if is_hollow_col(c):
				cells.append(Vector2i(c, r))
	mm.instance_count = cells.size()
	_index.clear()
	for i in cells.size():
		_index[cells[i]] = i
		var j := hash(cells[i])
		var b := Basis.from_euler(Vector3(0.012 * ((j % 5) - 2), 0.03 * ((j / 7 % 5) - 2), 0.012 * ((j / 3 % 5) - 2)))
		mm.set_instance_transform(i, Transform3D(b, centre(cells[i]) + Vector3(0, 0.0, 0)))
		mm.set_instance_color(i, _tone(cells[i]))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.92
	_slabs = MultiMeshInstance3D.new()
	_slabs.multimesh = mm
	_slabs.material_override = m
	add_child(_slabs)


var _index := {}


## Every slab looks like every other: a safe one is not a shade apart.
static func _tone(c: Vector2i) -> Color:
	return Color(0.33, 0.33, 0.29) * (0.82 + 0.3 * float(absi(hash(c * 31)) % 100) / 100.0)


func _paint(c: Vector2i) -> void:
	if _slabs == null or not _index.has(c):
		return
	var col := _tone(c)
	if done:
		col = col.lerp(BarrowKit.GHOST, 0.25)
	elif float(_glow.get(c, 0.0)) > 0.0:
		col = col.lerp(Color(0.55, 0.9, 1.0) * 1.5, clampf(float(_glow[c]) / 0.7, 0.0, 1.0))
	_slabs.multimesh.set_instance_color(_index[c], col)


func light(leg: int) -> void:
	if done or not _run.is_empty():
		return
	_run = {"leg": leg, "t": 0.0, "at": -1}
	lamps[leg].burn = 1.0
	_lamb.visible = true
	if is_inside_tree():
		Sfx.play("peal_bell", lamps[leg].global_position + Vector3(0, 1.5, 0), -2.0, 1.4)
	said.emit(["The lamb knows the way. Watch where it steps.", "It hurries now. Watch its feet.", "It comes to you this time: walk its way backwards."][leg])
	lit.emit(leg)


func open_all() -> void:
	done = true
	_run = {}
	_glow.clear()
	_hiss.clear()
	if _lamb:
		_lamb.visible = false
	for l in lamps:
		l.enabled = false
		l.burn = 1.0
	for c in _index:
		_paint(c)


func _physics_process(delta: float) -> void:
	var who: Array = get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead())
	advance(delta, who)


func advance(delta: float, who: Array) -> void:
	if done:
		return
	_tick_lamb(delta)
	for c in _glow.keys():
		_glow[c] -= delta
		_paint(c)
		if _glow[c] <= 0.0:
			_glow.erase(c)
	for c in _hiss.keys():
		var was: float = _hiss[c]
		_hiss[c] = was - delta
		if was > 0.0 and _hiss[c] <= 0.0:
			_burst(c, who)
		elif _hiss[c] < -REST:
			_hiss.erase(c)
	for p in who:
		var c := stepped(_local(p))
		if c.x >= 0 and not _hiss.has(c):
			_hiss[c] = HISS
			if is_inside_tree():
				AttackTelegraph.circle(self, to_global(centre(c)), REACH, HISS).parry_cue = false   # a hazard: no parry answers it
				Sfx.play("spore_hiss", to_global(centre(c)), 0.0, 1.2)


func _local(p: Node3D) -> Vector3:
	return to_local(p.global_position) if is_inside_tree() else p.position


## The hollow slab a foot at `p` (local) presses, or (-1, -1): in the air, on whole ground, on the way, or only on a rim.
func stepped(p: Vector3) -> Vector2i:
	var none := Vector2i(-1, -1)
	var c := cell_at(p)
	if p.y > 0.35 or c.y < 0 or c.y >= ROWS or not is_hollow_col(c.x) or safe.has(c):
		return none
	var off := p - centre(c)
	return c if maxf(absf(off.x), absf(off.z)) <= SLAB * 0.5 - EDGE else none


func _tick_lamb(delta: float) -> void:
	if _run.is_empty():
		return
	var leg: int = _run.leg
	var way: Array = way_shown(leg)
	_run.t += delta
	var at: float = _run.t * LAMB_SPEED[leg] / SLAB
	var i := floori(at)
	while _run.at < mini(i, way.size() - 1):
		_run.at += 1
		var c: Vector2i = way[_run.at]
		_glow[c] = GLOW[leg]
		_paint(c)
		if is_inside_tree():
			Sfx.play("plate_step", to_global(centre(c)), -12.0, 1.7)
	if i >= way.size() - 1:
		if at >= way.size() + 1.0:
			_run = {}
			_lamb.visible = false
		return
	var a := centre(way[i])
	var b := centre(way[i + 1])
	_lamb.position = a.lerp(b, at - i) + Vector3(0, 0.3 * absf(sin((at - i) * PI)), 0)
	_lamb.rotation.y = lerp_angle(_lamb.rotation.y, atan2(a.x - b.x, a.z - b.z), MoveFeel.smooth(14.0, delta))
	_step += delta * 14.0
	for k in _legs.size():
		(_legs[k] as Node3D).rotation.x = sin(_step + (0.0 if k in [0, 3] else PI)) * 0.6


## The order the lamb walks a stretch: the third comes towards you.
func way_shown(leg: int) -> Array:
	var way: Array = (paths[leg] as Array).duplicate()
	if leg == 2:
		way.reverse()
	return way


func _burst(c: Vector2i, who: Array) -> void:
	bursts += 1
	burst.emit(c.x, c.y)
	if is_inside_tree():
		Sfx.play("spore_burst", to_global(centre(c)), 0.0)
		WaveRing.pulse(self, to_global(centre(c)), 0.4, REACH, 0.35, Color(0.6, 0.85, 0.3), 0.7)
		ImpactFx.burst(self, to_global(centre(c)) + Vector3(0, 0.3, 0), Vector3.UP, Color(0.6, 0.8, 0.3), 14)
	for p in who:
		var off := _local(p) - centre(c)
		if Vector2(off.x, off.z).length() > REACH or off.y > 1.6:
			continue
		var dmg := FloorHazard.damage_for(p, Tuning.KB_HOLLOW_SLAB * FloorHazard.share_mult(mode, 0), Enums.Element.DARK)
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
		p.apply_status(Enums.Status.POISON, dmg)
		hurt.emit(p, dmg)
