class_name WagerArena
extends Node3D
## The Long Wager's arena (GDD 23, the first playable): one sealed square, endless waves, four vents
## and whatever modifiers the run carries. The rules are WagerRun's; this node spawns each wave, scales
## it, runs the modifiers and hears the wave end. The scene (TestArena) handles the way in and out,
## the menus, the save and the pay.

signal enemy_spawned(e: Enemy)
signal wave_started(n: int)
signal wave_cleared(paid: int)
signal said(text: String, seconds: float)

const CENTER := Vector3(0, 0, 2000)
const HALF := 15.0
const ARRIVAL := Vector3(0, 0.1, 5.0)
const GROUP := &"room_wager"
const VENTS := [Vector3(-7.5, 0, -7.5), Vector3(7.5, 0, -7.5), Vector3(7.5, 0, 7.5), Vector3(-7.5, 0, 7.5)]
const WALL := Color(0.32, 0.31, 0.36)
const FLOOR := Color(0.27, 0.28, 0.32)
const MOSS := Color(0.2, 0.25, 0.24)

var run: WagerRun
var player: PlayerController
var table: WagerTable
var effects := {}                      # modifier id -> WagerEffect
var vents: Array[FloorHazard] = []
var rng := Sim.dice()
var recipe := ""
var _queue: Array = []
var _drip := 0.0
var _hunter_wait := 0.0


func _ready() -> void:
	Sim.reseed(rng)
	child_entered_tree.connect(func(n): if n is Enemy: _catch.call_deferred(n))
	var floor_mat := EnvMaterials.flagstone(FLOOR, MOSS, 0.25)
	var wall_mat := EnvMaterials.stone_wall(WALL, MOSS, WagerTable.COLOR, LevelGeometry.WALL_HEIGHT, 0.05)
	var length := HALF * 2.0 + 2.0
	LevelGeometry.floor_rect(self, Vector3.ZERO, Vector2.ONE * length, FLOOR, floor_mat)
	for out: Vector3 in [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]:
		var across := Vector3(absf(out.z), 0, absf(out.x)) * length + Vector3(absf(out.x), 0, absf(out.z))
		var at := out * (HALF + 0.5)
		LevelGeometry.box(self, at + Vector3(0, LevelGeometry.WALL_HEIGHT * 0.5, 0),
			across + Vector3(0, LevelGeometry.WALL_HEIGHT, 0), WALL, wall_mat)
		_barrier(at + Vector3(0, 7.0, 0), across + Vector3(0, 9.0, 0))
	_corner_lights()
	for i in VENTS.size():
		var h := FloorHazard.make(FloorHazard.Kind.GEYSER, VENTS[i], Vector2.ZERO, i * 0.8, run.mode)
		add_child(h)
		h.set_active(false)
		vents.append(h)
	table = WagerTable.new()
	table.in_arena = true
	add_child(table)
	table.show_table(false)


## Keeps a high jump inside; nothing to see.
func _barrier(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	add_child(b)
	b.position = at


func _corner_lights() -> void:
	var gold := EnvMaterials.flat(WagerTable.COLOR, WagerTable.COLOR, 2.0)
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		var at := corner * (HALF + 0.5) + Vector3(0, LevelGeometry.WALL_HEIGHT, 0)
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.4
		s.height = 0.8
		m.mesh = s
		m.material_override = gold
		m.position = at + Vector3(0, 0.4, 0)
		add_child(m)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.84, 0.6)
		l.light_energy = 1.6
		l.omni_range = 16.0
		l.position = at - corner * 2.0 + Vector3(0, 1.6, 0)
		add_child(l)


func bounds() -> Rect2:
	return Rect2(global_position.x - HALF, global_position.z - HALF, HALF * 2.0, HALF * 2.0)


## The minimap's shapes: the floor and its vents.
func map_rects() -> Array:
	var out := [{"rect": bounds(), "kind": "room", "seen": true}]
	for v in vents:
		var r := FloorHazard.GEYSER_RADIUS
		out.append({"rect": Rect2(v.global_position.x - r, v.global_position.z - r, r * 2.0, r * 2.0), "kind": v.map_kind(), "seen": true})
	return out


# --- The run ----------------------------------------------------------------------------------

func begin() -> void:
	player.disks_left = Tuning.WAGER_DISKS
	run.start()
	_start_wave()


## Take an offer and push on.
func push(id: StringName) -> bool:
	if not run.push(id):
		return false
	var fx: WagerEffect = effects.get(id)
	if fx == null:
		fx = WagerMods.make_effect(id)
		fx.arena = self
		effects[id] = fx
		add_child(fx)
	fx.rank = run.rank(id)
	_start_wave()
	return true


func _start_wave() -> void:
	table.show_table(false)
	recipe = WagerWaves.pick(rng, recipe)
	_queue = WagerWaves.build(recipe, rng, run.wave, run.mode)
	_drip = 1.0
	_hunter_wait = 0.0
	for v in vents:
		v.set_active(true)
	for id in effects:
		effects[id].begin_wave()
	wave_started.emit(run.wave)


func _finish_wave() -> void:
	var paid := run.clear_wave()
	_stop_dangers()
	player.statuses.clear_debuffs()
	for w in get_tree().get_nodes_in_group("robot_wrecks"):   # nothing gets up again at a break
		w.queue_free()
	player.heal(player.max_hp * Tuning.WAGER_BREAK_HEAL)
	table.show_table(true)
	table.show_prize(run.prize.item if run.prize != null else null)
	_step_off_table()
	wave_cleared.emit(paid)


## The table rises in the middle: whoever stands there is set down beside it.
func _step_off_table() -> void:
	var rel := player.global_position - global_position
	rel.y = 0.0
	if rel.length() < 2.0:
		var out := rel.normalized() if rel.length() > 0.1 else Vector3(0, 0, 1)
		player.global_position = global_position + out * 2.2 + Vector3(0, 0.1, 0)
		player.snap_visual()


func _stop_dangers() -> void:
	for v in vents:
		v.set_active(false)
	for id in effects:
		effects[id].end_wave()


## The run is over (cashed out or fallen): nothing in here acts any more and the player is as before.
func release() -> void:
	_queue.clear()
	_stop_dangers()
	for e in get_tree().get_nodes_in_group(GROUP):
		e.remove_from_group("enemies")
	if is_instance_valid(player):
		player.disks_left = -1
		player.statuses.run_weaken = 1.0


func _physics_process(delta: float) -> void:
	if run.state != WagerRun.State.FIGHT or not is_instance_valid(player) or player.is_dead():
		return
	_hunter_wait = maxf(_hunter_wait - delta, 0.0)
	_drip -= delta
	if not _queue.is_empty():
		if _drip <= 0.0 and alive() < Tuning.WAGER_ALIVE:
			_drip = Tuning.WAGER_DRIP
			_arrive(_queue.pop_front())
	elif _drip <= -0.5 and alive() == 0:
		_finish_wave()
		return
	_keep_inside()


# --- Bodies -----------------------------------------------------------------------------------

func living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in get_tree().get_nodes_in_group(GROUP):
		if e is Enemy and not e.is_dead() and not e.is_queued_for_deletion():
			out.append(e)
	return out


## Everyone standing, and everyone on their way in.
func alive() -> int:
	var n := living().size()
	for s in get_tree().get_nodes_in_group("emerging"):
		if s.room == GROUP:
			n += s.owed()
	return n


## Enemies left in this wave, the ones not yet arrived included.
func left() -> int:
	return alive() + _queue.size()


func _arrive(entry: Dictionary) -> void:
	var style: String = entry.style
	var spot := free_spot(4.0)
	if style == "burrow":   # it comes up beside you
		spot = clamp_inside(player.global_position + Vector3(3, 0, 0).rotated(Vector3.UP, rng.randf() * TAU))
	SpawnStyle.start(self, style, spot, _maker(entry), 1, GROUP)


func _maker(entry: Dictionary) -> Callable:
	return func(spot: Vector3) -> Enemy:
		var v: int = entry.get("variant", VariantRoller.roll(rng, run.mode, 0))
		var aff: int = entry.get("affinity", Affinity.roll(rng, v, run.mode))
		var e := SliceContent.make_enemy(entry.kind)
		e.setup(entry.kind, WagerRun.enemy_level(player.progress.level, run.mode), v, rng.randi() | 1, run.mode, aff)
		add_enemy(e, spot)
		return e


## Puts an enemy into the wave: scaled for its depth, counted, and told to the scene.
func add_enemy(e: Enemy, spot: Vector3) -> void:
	adopt(e)
	add_child(e)
	e.global_position = Vector3(spot.x, maxf(spot.y, 0.1), spot.z)
	e.snap_visual()
	enemy_spawned.emit(e)


## An enemy that got here by another way than a wave (a robot that rebooted, a split): it counts too.
func _catch(e: Variant) -> void:
	if is_instance_valid(e) and not e.has_meta(&"wagered") and not e.is_dead():
		adopt(e)
		enemy_spawned.emit(e)


## Scales and counts one enemy, and any it calls in later.
func adopt(e: Enemy) -> void:
	if e.has_meta(&"wagered"):
		return
	e.set_meta(&"wagered", true)
	e.add_to_group(GROUP)
	e.can_leash = false
	var hp := WagerRun.hp_mult(run.wave)
	e.stats.hp *= hp
	e.set_stats(e.stats, not e.is_inside_tree())   # one already standing keeps its share of HP
	e.shield *= hp
	e.dmg_mult *= WagerRun.dmg_mult(run.wave)
	e.summoned.connect(adopt)
	e.died.connect(func(who): _on_died(who as Enemy))


func _on_died(e: Enemy) -> void:
	if run.state == WagerRun.State.FIGHT:
		for id in effects:
			effects[id].enemy_died(e)


## A push or a leap can carry a body past a wall: it is set back inside.
func _keep_inside() -> void:
	for e in living():
		var rel := e.global_position - global_position
		if absf(rel.x) > HALF + 0.6 or absf(rel.z) > HALF + 0.6 or rel.y < -2.0:
			e.global_position = clamp_inside(Vector3(e.global_position.x, global_position.y + 0.1, e.global_position.z))
			e.snap_visual()


# --- Places -----------------------------------------------------------------------------------

func clamp_inside(p: Vector3, inset: float = 1.5) -> Vector3:
	var c := global_position
	var h := HALF - inset
	return Vector3(clampf(p.x, c.x - h, c.x + h), p.y, clampf(p.z, c.z - h, c.z + h))


## A world spot on open floor at least `away` metres from the player and clear of the vents (the
## farthest one tried when none is).
func free_spot(away: float, inset: float = 2.5) -> Vector3:
	var best := global_position
	var best_d := -1.0
	for _i in 16:
		var p := global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (HALF - inset)
		if VENTS.any(func(v): return p.distance_to(global_position + v) < FloorHazard.GEYSER_RADIUS + 1.6):
			continue
		var d := p.distance_to(player.global_position) if is_instance_valid(player) else away
		if d >= away:
			return p
		if d > best_d:
			best_d = d
			best = p
	return best


## A world spot on the arena's rim, `angle` round it.
func rim_spot(angle: float, inset: float = 1.5) -> Vector3:
	var d := Vector3(cos(angle), 0, sin(angle))
	return global_position + d * ((HALF - inset) / maxf(absf(d.x), absf(d.z)))


# --- Hurting the player -------------------------------------------------------------------------

## A modifier's hit: a share of max HP cut by the element's resistance, never the killing blow from
## above WAGER_SAFE_HP. A Hunter's hit keeps every Hunter off you for WAGER_HUNTER_GAP. True if it landed.
func hurt(p: PlayerController, share: float, element: Enums.Element, hunter := false) -> bool:
	if run.state != WagerRun.State.FIGHT or p.is_dead() or (hunter and _hunter_wait > 0.0):
		return false
	var dmg := FloorHazard.damage_for(p, share * FloorHazard.share_mult(run.mode), element)
	if p.hp > p.max_hp * Tuning.WAGER_SAFE_HP:
		dmg = minf(dmg, p.hp - 1.0)
	p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	if hunter:
		_hunter_wait = Tuning.WAGER_HUNTER_GAP
	return true


# --- The run panel ------------------------------------------------------------------------------

func panel_text() -> String:
	var title := "The Long Wager" if run.mode == Enums.Mode.NORMAL else "The Long Wager (%s)" % Enums.MODE_NAMES[run.mode]
	var out := PackedStringArray([title])
	if run.state == WagerRun.State.FIGHT:
		out.append("Wave %d  ·  %d left" % [run.wave, left()])
		out.append("At risk: %s marks" % WagerRun.marks(run.pot))
	elif run.state == WagerRun.State.OVER:
		out.append("The wager is over")
	else:
		out.append("Wave %d cleared" % run.wave)
		out.append("Pot: %s marks" % WagerRun.marks(run.pot))
	if run.prize != null:   # step 736: what the next waves are worth besides marks
		out.append("Prize: %s" % run.prize.title())
		if run.prize.next_text() != "":
			out.append("   %s" % run.prize.next_text())
	if run.relic != &"":
		out.append("Relic: %s" % run.relic_text())
	out.append("Disk uses left: %d" % maxi(player.disks_left, 0))
	for id in effects:
		var s: String = effects[id].status()
		out.append("%s%s" % [WagerMods.title(id, run.rank(id)), "" if s == "" else ": " + s])
	return "\n".join(out)
