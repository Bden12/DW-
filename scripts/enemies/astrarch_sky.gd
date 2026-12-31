class_name AstrarchSky
extends RefCounted
## The Astrarch's room (step 666; GDD 18 "The boss arena standard"): AS_RIM_STARS stars stand along the hall's walls and fire lines at each other
## across the whole floor, on their own clock, from phase 1 and through every opening. The stag casts none of it.
##   A stroke is one or two lines, warned AS_RIM_WARN s, live RK_LINES_LIVE s, frozen where the stars were when it was warned. It goes past the stag
##   where you stand to hit it (you step round it, not away) or, every other time while you keep off, past you.
##   Each phase draws a harder figure (FIGURES): the spear (one line through you and the stag), the fork (two lines out of one star, one of
##   them on you), the cross (two that meet on you). Every second stroke is tall from phase 2: step off it; the low ones can be jumped.
##   An opening pulls the next stroke forward, so it is live inside it; a topple only stretches the rest between strokes (Tuning.BOSS_TOPPLE_PACE).
##   It waits for the stag's own Lines, a roar and the extra attack (its blue slice must stay clear).
##   A lit star can be pulled with the Starhook: its lines go dark, it falls on the stag, and it stays out for AS_RIM_DARK s.
##   No third red shape is laid on you: `reds_on` counts them, and the stag holds its circles, trickle and next move back by it too.
## It lives on the boss and not in the sanctum, so an Aether Fault's hall has it as well. Numbers: Tuning.AS_RIM_*.

signal woke

const FIGURES := [[], ["spear", "spear", "spear"], ["fork", "spear", "fork"], ["cross", "fork", "cross", "spear"]]
const INSET := 1.0             # m from the wall
const STAR_Y := 1.3
const FORK_GAP := 3.6          # m between the fork's lines where they pass you
const AWAY := 8.0              # m from the stag at which you count as keeping off
const DULL := Color(0.55, 0.68, 0.95)
const TURN_COST := 8.0         # m of missing its mark a line pays to keep its angle: a cross must look like one
const MOST_RED := 2
const NEAR := 2.5               # m round you it looks at before it sends a line: you may be stepping that way

var boss: Astrarch
var strokes: Array[ConstellationLines] = []
var fired := 0                 # strokes begun
var broken := 0                # lines a pulled star broke
var stars: Array[RimStar] = []
var _root: Node3D
var _rest := Tuning.AS_RIM_FIRST
var _was_open := false
var _step := 0
var _phase := 0
var _drawn: Array[Node3D] = [] # the figure so far, pale on the floor


func _init(p_boss: Astrarch) -> void:
	boss = p_boss


# --- The clock ---------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if boss.is_dead() or not boss.is_inside_tree():
		return
	_ensure()
	for m in strokes:
		m.tick(delta)
		if m.is_done():
			_leave_mark(m)
	strokes = strokes.filter(func(m): return not m.is_done())
	_run_clock(delta)
	_pose(delta)


func _run_clock(delta: float) -> void:
	if boss.phase != _phase:
		_phase = boss.phase
		_step = 0
		_wipe()
	var open := boss.is_open()
	if open and not _was_open:
		_rest = 0.0
	elif not strokes.is_empty():
		_was_open = open
		return
	_was_open = open
	_rest -= delta * (Tuning.BOSS_TOPPLE_PACE if boss.stage == Astrarch.Stage.TOPPLED else 1.0)
	if _rest <= 0.0 and not _must_wait():
		_rest = _pause() if _fire() else 0.25


func _pause() -> float:
	if boss.is_open() and boss.stage != Astrarch.Stage.TOPPLED:
		return Tuning.AS_RIM_OPEN_REST
	return SpireLeviathan.mode_gap(Tuning.AS_RIM_REST[boss.phase], boss.mode)


func _must_wait() -> bool:
	return boss.stage == Astrarch.Stage.ROAR or (boss.hard != null and boss.hard.running()) \
		or boss.moves.running.any(func(m): return m is ConstellationLines)


# --- A stroke ------------------------------------------------------------------------------------------------

func star_at(i: int) -> Vector3:
	var a := -PI * 0.5 + TAU * i / Tuning.AS_RIM_STARS + boss.rim_angle
	var d := Vector2(cos(a), sin(a))
	var half := Astrarch.HALF - Vector2.ONE * INSET
	var r := minf(half.x / maxf(absf(d.x), 0.0001), half.y / maxf(absf(d.y), 0.0001))
	return boss.center + Vector3(d.x * r, 0, d.y * r)


func _fire() -> bool:
	var list: Array = FIGURES[boss.phase]
	if _step % list.size() == 0:
		_wipe()
	var pairs := _figure(list[_step % list.size()])
	if pairs.is_empty():
		return false
	var m := ConstellationLines.new()
	m.id = "rim_lines"
	m.silent = true
	m.pairs = pairs
	m.at_once = pairs.size()
	m.first_low = boss.phase == 1 or _step % 2 == 0
	m.tell_time = Tuning.AS_RIM_WARN
	m.blow = Tuning.AS_RIM_BLOW
	m.node_points = func(): return range(Tuning.AS_RIM_STARS).map(star_at)
	m.start(boss, boss.target, 1.0, false)
	strokes.append(m)
	_step += 1
	fired += 1
	if fired == 1:
		woke.emit()
	return true


## The star pairs of a figure, aimed now: past the spot by the stag where you'd hit it, or past you if you keep off.
func _figure(kind: String) -> Array:
	var me := _flat(boss.global_position)
	var you := _flat(boss.target.global_position) if is_instance_valid(boss.target) else me + Vector3(0, 0, 4)
	var d := you - me
	var toward := d.normalized() if d.length() > 0.1 else Vector3.BACK
	var across := Vector3(-toward.z, 0, toward.x)
	var spot := me + toward * minf(d.length(), boss.hit_radius() + 1.0)
	if not boss.is_open() and _step % 2 == 1 and d.length() > AWAY:
		spot = you
	var room := MOST_RED - reds_on(boss.target, NEAR)
	var out: Array = []
	match kind:
		"fork":
			var side := 1.0 if Sim.share() < 0.5 else -1.0
			room -= _add(out, spot, toward, room)
			if not out.is_empty():
				_add(out, spot + across * side * FORK_GAP, toward, room, out[0][0])
		"cross":
			room -= _add(out, spot, (toward + across).normalized(), room)
			_add(out, spot, (toward - across).normalized(), room)
		_:
			_add(out, spot, toward, room)
	return out


## Adds the pair of lit-able stars whose line best runs through `through` along `dir` (out of star `from`, if given). With no `room` for another red
## shape on you, the best that misses you. Returns how many red shapes on you it adds.
func _add(out: Array, through: Vector3, dir: Vector3, room: int, from: int = -1) -> int:
	var pts := range(Tuning.AS_RIM_STARS).map(star_at)
	var best := []
	var least := INF
	for i in pts.size():
		if _dark(i) or (from >= 0 and i != from):
			continue
		for j in pts.size():
			if j == i or (from < 0 and j < i) or _dark(j) or out.any(func(p): return (p[0] == i and p[1] == j) or (p[0] == j and p[1] == i)):
				continue
			var v: Vector3 = pts[j] - pts[i]
			if v.length() < Tuning.AS_RIM_SHORTEST or (room <= 0 and _covers(pts[i], pts[j], NEAR)):
				continue
			var cost := ConstellationLines._seg_dist(through, pts[i], pts[j]) + TURN_COST * (1.0 - absf(v.normalized().dot(dir)))
			if cost < least:
				least = cost
				best = [i, j]
	if best.is_empty():
		return 0
	out.append(best)
	return 1 if _covers(pts[best[0]], pts[best[1]]) else 0


func _covers(a: Vector3, b: Vector3, reach := 0.5) -> bool:
	return is_instance_valid(boss.target) and ConstellationLines._seg_dist(boss.target.global_position, a, b) <= Tuning.RK_LINES_WIDTH * 0.5 + reach


func _dark(i: int) -> bool:
	return i < stars.size() and stars[i].dark > 0.0


# --- What is red ------------------------------------------------------------------------------------------------

## The lines on the floor now: [{key, a, b, w, live}].
func lines() -> Array:
	var out := []
	for m in strokes:
		for g in m.groups:
			if g.state in [1, 2]:
				for i in g.segs.size():
					out.append({"key": "%d/%s" % [m.get_instance_id(), g.segs[i][0]], "a": g.segs[i][0], "b": g.segs[i][1], "w": m.width, "live": g.state == 2})
	return out


## Red shapes over `p` now, or within `reach` m of it: the stag's, its guards' and the room's. A line counts from its warning to its end;
## the rings of one volley touch and deal one blow between them, so they count once.
func reds_on(p: Node3D, reach := 0.4) -> int:
	if not is_instance_valid(p) or boss.get_parent() == null:
		return 0
	var n := 0
	var counted := {}
	for m in strokes + boss.moves.running:
		if m is ConstellationLines:
			for g in m.groups:
				for t in g.warn:
					counted[t] = true
				if g.state in [1, 2]:
					for sg in g.segs:
						if ConstellationLines._seg_dist(p.global_position, sg[0], sg[1]) <= m.width * 0.5 + reach:
							n += 1
		elif m is StarfallMove and m.beat in [BossMove.Beat.TELL, BossMove.Beat.ACTIVE]:
			for t in m._decals:
				counted[t] = true
			n += int(m.points.any(func(at): return AttackTelegraph.point_in_circle(p.global_position, at, m.radius, reach)))
	for c in boss.get_parent().get_children():
		if c is AttackTelegraph and not counted.has(c) and not c.is_queued_for_deletion() and c.is_danger() \
				and AttackTelegraph.inside(c.outline(), p.global_position, reach):
			n += 1
	return n


## Room for one more red shape on every player (`reach`: counting those within so many m, for what lands where a runner is heading).
func has_room(reach := 0.4) -> bool:
	return boss.move_players().all(func(p): return reds_on(p, reach) < MOST_RED)


# --- The stars ------------------------------------------------------------------------------------------------------

func _ensure() -> void:
	if is_instance_valid(_root):
		return
	_root = Node3D.new()
	_root.name = "RimStars"
	boss.get_parent().add_child(_root)
	stars.clear()
	for i in Tuning.AS_RIM_STARS:
		var s := RimStar.new()
		s.index = i
		s.on_pulled = _pulled
		_root.add_child(s)
		stars.append(s)
	_pose(0.0)


func _pose(delta: float) -> void:
	var lit := {}
	for m in strokes:
		for g in m.groups:
			if g.state in [1, 2]:
				for pr in m.pairs:
					lit[pr[0]] = true
					lit[pr[1]] = true
	for s in stars:
		if is_instance_valid(s):
			if not lit.has(s.index) or delta <= 0.0:
				s.position = star_at(s.index) + Vector3(0, STAR_Y, 0)   # a lit star waits at its line's end
			s.show_state(lit.has(s.index), delta)


## The Starhook took a lit star: its lines go dark and it falls on the stag.
func _pulled(s: RimStar, p: Node3D) -> void:
	for m in strokes:
		for i in range(m.pairs.size() - 1, -1, -1):
			if s.index in m.pairs[i]:
				m.break_line(i)
				broken += 1
		if m.pairs.is_empty():
			m.cancel()
	strokes = strokes.filter(func(m): return not m.is_done())
	boss.rim_star_pulled(p, s.global_position)


## A stroke that has fired stays on the floor as a thin pale line until its figure is done.
func _leave_mark(m: ConstellationLines) -> void:
	for g in m.groups:
		for sg in g.segs:
			var d: Vector3 = sg[1] - sg[0]
			var line := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.16, 0.03, d.length())
			line.mesh = bm
			line.material_override = SkyKit.material("glyph")
			_root.add_child(line)
			line.look_at_from_position((sg[0] + sg[1]) * 0.5 + Vector3(0, 0.05, 0), sg[1] + Vector3(0, 0.05, 0), Vector3.UP)
			_drawn.append(line)


func _wipe() -> void:
	for n in _drawn:
		if is_instance_valid(n):
			n.queue_free()
	_drawn.clear()


func clear() -> void:
	for m in strokes:
		m.cancel()
	strokes.clear()
	_drawn.clear()
	stars.clear()
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


## One star on the wall: small and blue at rest, grown, turning and hot while its line is warned or live, gone while it is out.
class RimStar extends Node3D:
	var index := 0
	var dark := 0.0
	var on_pulled := Callable()
	var _lit := false
	var _mat: StandardMaterial3D

	func _ready() -> void:
		_mat = StandardMaterial3D.new()
		_mat.emission_enabled = true
		for size in [Vector3(0.34, 1.5, 0.34), Vector3(1.5, 0.34, 0.34), Vector3(0.34, 0.34, 1.5)]:   # three crossed spikes: a star from every side
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 4
			s.rings = 1
			m.mesh = s
			m.scale = size
			m.material_override = _mat
			add_child(m)
		_paint()

	func show_state(lit: bool, delta: float) -> void:
		dark = maxf(dark - delta, 0.0)
		visible = dark <= 0.0
		if lit != _lit:
			_lit = lit
			_paint()
		if lit:
			rotation.y += delta * 5.0
		if is_in_group(ShellPlate.GROUP) != can_hook_pull():
			if can_hook_pull():
				add_to_group(ShellPlate.GROUP)
			else:
				remove_from_group(ShellPlate.GROUP)

	func _paint() -> void:
		scale = Vector3.ONE * (1.5 if _lit else 0.8)
		_mat.albedo_color = Color(1.0, 0.85, 0.5) if _lit else AstrarchSky.DULL
		_mat.emission = Color(1.0, 0.7, 0.3) if _lit else AstrarchSky.DULL
		_mat.emission_energy_multiplier = 2.6 if _lit else 0.5

	## Only while it is lit, so a press by a wall still hooks a crater at any other time.
	func can_hook_pull() -> bool:
		return _lit and dark <= 0.0

	func hook_pulled(p: Node3D) -> bool:
		if not can_hook_pull():
			return false
		dark = Tuning.AS_RIM_DARK
		if on_pulled.is_valid():
			on_pulled.call(self, p)
		return true
