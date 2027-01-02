class_name MythicPlay
extends RefCounted
## Step 735 (docs/PLAN-boss-mythics.md): the boss Mythics' powers in a fight, one of these for each player (`pc.myth`). PlayerController
## tells it what happened (a blow struck, a hit taken, a ward broken); words and numbers are BossMythics and Tuning.BOSS_MYTHIC.
## What a power makes deals its damage through Reactions._hit and puts on only the status its text names: it never counts as a hit, a crit,
## a kill or a finisher, so it sets nothing off, this power included.

const NINTH := &"bm_ninth_wave"
const WARD := &"bm_breakwater"
const WELLS := &"bm_three_wells"
const TILES := &"bm_safe_tiles"
const BRINE := &"bm_high_dry"
const PUPS := &"bm_spout_brood"
const PALE := Color(0.72, 0.9, 1.0)
const SILVER := Color(0.85, 0.92, 1.0)
const GOLD := Color(1.0, 0.9, 0.55)
const FAR := 60.0          # a spot this far from you was left behind (a portal, a door)

var pc: PlayerController
var wave := 0              ## Ninth Wave: blows counted
var ward_whole := 0.0      ## Breakwater: what the ward you hold was worth when whole
var spots: Array[MythicSpot] = []   ## every well, tile, pool and pup of yours, oldest first
var _once_at := {}         # power -> the swing that last set it off
var _settle_t := 0.0       # until it next looks for a rise you can take (step 741)
var _cast_t := 0.0         # a charged spell is on its way: its first hit is the big blow


## Step 742: the other bosses' powers, a script a boss, and what they leave on enemies.
var gloam: MythicGloam
var zero: MythicZero
var sets: Array[MythicSet] = []
var marks: Array[MythicMark] = []


func _init(p: PlayerController) -> void:
	pc = p
	gloam = MythicGloam.new(p)
	zero = MythicZero.new(p)
	sets = [gloam, zero]


func wears(id: StringName) -> bool:
	return pc._perk(id)


func holds(id: StringName) -> bool:
	return pc.weapon != null and pc.weapon_item != null and pc.weapon_item.perk == id


func num(id: StringName, key: String = "v") -> float:
	return BossMythics.value(id, key)


## Knocked out, or somewhere new: nothing of yours stays.
func reset() -> void:
	wave = 0
	ward_whole = 0.0
	_cast_t = 0.0
	for s in spots:
		s.end()
	spots.clear()
	for m in marks.duplicate():
		drop_mark(m)
	for s in sets:
		s.reset()


func tick(delta: float) -> void:
	_cast_t = maxf(_cast_t - delta, 0.0)
	_settle_t -= delta
	if _settle_t <= 0.0:
		_settle_t = 1.0
		settle()
	if wave > 0 and not wears(NINTH):
		wave = 0
	if pc.barrier <= 0.0:
		ward_whole = 0.0
	for s: MythicSpot in spots.duplicate():
		s.left -= delta
		s.age += delta
		if s.left <= 0.0 or not (holds(s.power) or wears(s.power)) or pc.is_dead() or s.global_position.distance_to(pc.global_position) > FAR:
			_drop(s)
		elif s.power == PUPS:
			_pup(s, delta)
	for m in marks.duplicate():
		m.left -= delta
		if m.power != MythicZero.TIP and (m.left <= 0.0 or not m.alive() or not (holds(m.power) or wears(m.power))):   # a tip bursts as it goes
			drop_mark(m)
	for s in sets:
		s.tick(delta)


## Step 741: the rises your worn pieces are owed and can now take (BossMythics.settle), shown and told.
func settle() -> void:
	if pc.progress == null or pc.progress.mythic_rises.is_empty() or pc.is_dead():
		return
	for g: GearItem in BossMythics.settle(pc.progress):
		pc.regraded(g)
		pc.notify.emit("%s rose to %s!" % [BossMythics.piece_name(g.perk), Enums.GRADE_NAMES[g.grade()]])


# --- What the player tells it -----------------------------------------------------------

## One blow of yours struck `enemy`. A blocked one still opens a well or a pool and still calls the wells up (for the less it did), but
## doesn't spend the ninth wave or a tile: those wait for a blow that lands clean.
func struck(enemy: Combatant, result: Dictionary) -> void:
	if pc.links.bolt.has("wave"):   # a relic's wave is no blow of its own
		return
	var clean: bool = not result.get("blocked", false)
	var pull := _pull()
	var dmg := float(result.get("damage", 0)) * (maxi(pc.weapon.pellets, 1) if not pc._shot.is_empty() else 1)   # the whole shot, not one pellet
	if clean and _is_big(pull):
		_break_wave(dmg)
	if pc.is_inside_tree() and enemy.is_inside_tree():
		for s in sets:
			s.struck(enemy, dmg, clean, pull)
	if pc.weapon_item == null or not pc.is_inside_tree() or not enemy.is_inside_tree():
		return
	match pc.weapon_item.perk:
		WELLS:
			if pc._finishing and _once(WELLS):
				_spout(dmg)
			elif pc._charged_blow and _once(WELLS):
				_lay(WELLS, enemy.global_position)
				Sfx.play("pup_splash", enemy.global_position, -6.0, 0.8, true)
		TILES:
			if _once(TILES) and clean:   # asked first: an echo or aftershock of this swing is not another blow
				_strike_from_tile(enemy, dmg)
		BRINE:
			if int(pull.get("n", 0)) % int(num(BRINE, "every")) == 0 and pull.has("n") and _once(BRINE):
				_lay(BRINE, enemy.global_position)
				Sfx.play("pup_splash", enemy.global_position, -5.0, 1.0, true)
		PUPS:
			if enemy.is_dead():
				_lay(PUPS, enemy.global_position)


## A charged blow went off up close, hit or miss, after all it struck.
func charge_swung() -> void:
	for s in sets:
		s.charge_swung()
	if not holds(TILES):
		return
	for s in of(TILES):
		_drop(s)
	var most := int(num(TILES, "most"))
	for i in most:   # to both sides and behind: the enemy stands in front
		_lay(TILES, _open_spot(pc.forward().rotated(Vector3.UP, TAU * (i + 0.5) / most), num(TILES, "out")))
	Sfx.play("finish_star", pc.global_position, -9.0, 1.2, true)


## A lobbed shell has burst at `at`, after all it struck.
func shell_landed(at: Vector3, radius: float, pull: Dictionary) -> void:
	if not pull.get("charged", false) or not holds(PUPS):
		return
	if of(PUPS).any(func(s): return s.age > 0.0 and _flat(s.global_position, at) <= radius):   # not one this very shell left
		_burst_pups()
	elif pull.get("seen", {}).is_empty():
		_lay(PUPS, at)


func spell_charged() -> void:
	_cast_t = 3.0


func spell_struck(result: Dictionary) -> void:
	if _cast_t > 0.0:
		_cast_t = 0.0
		_break_wave(float(result.get("damage", 0)))


## The share your shots gain on `enemy` (Brinelock's pool).
func hit_bonus(enemy: Combatant) -> float:
	var sum := spell_bonus(enemy)
	if not holds(BRINE) or not enemy.is_inside_tree():
		return sum
	return sum + num(BRINE) if of(BRINE).any(func(s): return s.covers(enemy)) else 0.0


func taken(guarded := false) -> void:
	_count(1)
	for s in sets:
		s.taken(guarded)


func parried() -> void:
	_count(int(num(NINTH, "parry")))


# Step 742: passed on to each boss's set (MythicSet says what each is).

func spell_bonus(enemy: Combatant) -> float:
	return sets.reduce(func(sum, s): return sum + s.bonus(enemy), 0.0)


func fired(pull: Dictionary) -> void:
	for s in sets:
		s.fired(pull)


func inflicted(enemy: Combatant, kind: Enums.Status) -> void:
	for s in sets:
		s.inflicted(enemy, kind)


func reacted(enemy: Combatant) -> void:
	for s in sets:
		s.reacted(enemy)


func reaction_bonus() -> float:
	return sets.reduce(func(sum, s): return sum + s.reaction_bonus(), 0.0)


func guard_raised() -> void:
	for s in sets:
		s.guard_raised()


func dot_safe() -> bool:
	return sets.any(func(s): return s.dot_safe())


func haste() -> float:
	return sets.reduce(func(sum, s): return sum + s.haste(), 0.0)


## An enemy's blow as it reaches you, cut or swollen by what you wear.
func soften(result: Dictionary) -> Dictionary:
	var k := 1.0
	for s in sets:
		k *= s.soften(float(result.get("damage", 0)))
	if k == 1.0:
		return result
	result = result.duplicate()
	result.damage = maxi(1, roundi(result.damage * k))
	return result


func ward_gained() -> void:
	ward_whole = maxf(ward_whole, pc.barrier)


## Part of the ward was spent or ran out: what is left is the whole now.
func ward_cut() -> void:
	ward_whole = minf(ward_whole, pc.barrier)


## A blow took the last of your ward.
func ward_broke() -> void:
	var share := ward_whole / maxf(pc.max_hp, 1.0)
	ward_whole = 0.0
	if share <= 0.0 or not wears(WARD) or not pc.is_inside_tree():
		return
	var r := num(WARD, "radius")
	_ring(pc.global_position, r, PALE)
	Sfx.play("finish_star", pc.global_position + Vector3(0, 1, 0), -5.0, 0.7, true)
	pc.popup_text("Breakwater", PALE)
	for e in _within(pc.global_position, r):
		_hurt(e, pc.stats.strength * num(WARD) * share * 100.0)
		pc.inflict(e, Enums.Status.EXPOSED, 0.0, true, false, num(WARD, "secs"))


## What the HUD counts for you: [{key, name, icon, n, of}].
func meters() -> Array:
	var out: Array = []
	for s in sets:
		out.append_array(s.meters())
	if not wears(NINTH):
		return out
	return out + [{"key": NINTH, "name": BossMythics.display_name(NINTH), "icon": "wave", "n": wave, "of": int(num(NINTH, "need"))}]


# --- The powers ----------------------------------------------------------------------------

func _count(n: int) -> void:
	if not wears(NINTH):
		return
	var need := int(num(NINTH, "need"))
	if wave >= need:
		return
	wave = mini(wave + n, need)
	if wave >= need:
		pc.popup_text("The ninth wave", PALE)
		Sfx.play("finish_star", pc.global_position + Vector3(0, 1, 0), -8.0, 0.8, true)


func _break_wave(dmg: float) -> void:
	if wave < int(num(NINTH, "need")) or not wears(NINTH) or not pc.is_inside_tree():
		return
	wave = 0
	var r := num(NINTH, "radius")
	var at := pc.global_position
	_ring(at, r, PALE)
	for i in 8:
		_splash(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * r * 0.6, 1.2, 5.0)
	Sfx.play("geyser_burst", at, -4.0, 0.9, true)
	var hit := _within(at, r)
	for e in hit:
		_hurt(e, dmg * num(NINTH))
		pc.inflict(e, Enums.Status.CHILL, 0.0, true, false)
	var cap := pc.max_hp * num(NINTH, "cap")
	if not hit.is_empty() and pc.barrier < cap:   # gain_barrier would cut a bigger ward down to the cap
		pc.gain_barrier(pc.max_hp * num(NINTH, "ward") * hit.size(), cap)


func _spout(dmg: float) -> void:
	for s in of(WELLS):
		FinisherFx.streak(pc.get_parent(), s.global_position, s.global_position + Vector3(0, 4.5, 0), PALE, 0.35, 0.35)
		_splash(s.global_position, s.radius, 9.0)
		Sfx.play("geyser_burst", s.global_position, -8.0, 1.2, true)
		for e in SpellShapes.enemies(pc):
			if s.covers(e):
				_hurt(e, dmg * num(WELLS))


func _strike_from_tile(enemy: Combatant, dmg: float) -> void:
	for s in of(TILES):
		if _flat(s.global_position, pc.global_position) > s.radius:
			continue
		_drop(s)
		var to := enemy.global_position
		var pts := FxKit.bolt_points(to + Vector3(0, 9, 0), to + Vector3(0, 0.3, 0))
		for i in pts.size() - 1:
			FinisherFx.streak(pc.get_parent(), pts[i], pts[i + 1], GOLD, 0.14, 0.25)
		FinisherFx.flash(pc.get_parent(), to + Vector3(0, 1, 0), SILVER, 1.6, 0.12)
		Sfx.play("thunder", to, -8.0, 1.25, true)
		_hurt(enemy, dmg * num(TILES))
		pc.inflict(enemy, Enums.Status.SHOCK, dmg * num(TILES), true, false)
		return


func _pup(s: MythicSpot, delta: float) -> void:
	s.beat -= delta
	if s.beat > 0.0:
		return
	var best: Combatant = null
	var best_d := num(PUPS, "reach")
	for e in SpellShapes.enemies(pc):
		var d := _flat(e.global_position, s.global_position) - e.hit_radius()
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	s.beat = num(PUPS, "gap")
	var to := best.global_position - s.global_position
	to.y = 0.0
	s.turn(to)
	var from := s.global_position + Vector3(0, 0.9, 0)
	Projectile.fire(pc.get_parent(), from, to, 18.0, num(PUPS, "reach") + 2.0,
		func(t: Combatant): _hurt(t, shell(t) * num(PUPS)), PALE, false, 0.16)
	Sfx.play("pup_spit", from, -14.0, 1.35, true)


func _burst_pups() -> void:
	for s in of(PUPS):
		var r := num(PUPS, "radius")
		_ring(s.global_position, r, PALE)
		_splash(s.global_position, r * 0.7, 7.0)
		Sfx.play("pup_splash", s.global_position, -4.0, 0.9, true)
		for e in _within(s.global_position, r):
			_hurt(e, shell(e) * Tuning.CHARGE_MULT * num(PUPS, "burst"))
		_drop(s)


## What a plain shell of yours would do to `e`, before luck and crits.
func shell(e: Combatant) -> float:
	if pc.weapon_item == null or pc.weapon == null:
		return 0.0
	var elem: Array = pc.weapon_item.hit_element()
	return DamageCalc.physical(pc.weapon_item.shown_atk(), pc.stats.strength, pc.progress.tech.get_tech(pc.weapon.type),
		pc.weapon.damage_scale * (1.0 + elem[1]) * (1.0 + pc.progress.equipment.power()), e.stats.defense, e.stats.get_res(elem[0]))


# --- Parts ------------------------------------------------------------------------------------

## The pull of a gun's trigger, or a wand's bolt, that is landing now ({} = a blow up close).
func _pull() -> Dictionary:
	return pc._shot if not pc._shot.is_empty() else pc.links.bolt


## A finisher or a charged blow; a gun's every BOSS_MYTHIC_SHOT-th shot too.
func _is_big(pull: Dictionary) -> bool:
	return pc._finishing or pc._charged_blow or (pull.has("n") and int(pull.n) % Tuning.BOSS_MYTHIC_SHOT == 0)


## True the first time `power` asks in one blow, however many enemies, pellets or bolts it lands.
func _once(power: StringName) -> bool:
	var pull := _pull()
	if not pull.is_empty():
		if pull.has(power):
			return false
		pull[power] = true
		return true
	if int(_once_at.get(power, -1)) == pc._swing_no:
		return false
	_once_at[power] = pc._swing_no
	return true


func of(power: StringName) -> Array:
	return spots.filter(func(s): return s.power == power)


func _lay(power: StringName, at: Vector3) -> MythicSpot:
	var mine := of(power)
	if mine.size() >= int(num(power, "most")):
		_drop(mine[0])   # the oldest makes room
	var s := MythicSpot.lay(pc, power, Vector3(at.x, pc._ground_y(at), at.z), num(power, "radius"), num(power, "secs"))
	s.beat = num(power, "first")
	spots.append(s)
	return s


func _drop(s: MythicSpot) -> void:
	spots.erase(s)
	s.end()


func marks_of(power: StringName) -> Array:
	return marks.filter(func(m): return m.power == power)


func drop_mark(m: MythicMark) -> void:
	marks.erase(m)
	if is_instance_valid(m):
		m.queue_free()


func _hurt(e: Combatant, dmg: float) -> void:
	if e != null and is_instance_valid(e):
		Reactions._hit(pc, e, dmg)


func _within(at: Vector3, r: float) -> Array:
	return SpellShapes.enemies(pc).filter(func(e): return _flat(e.global_position, at) <= r + e.hit_radius())


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A spot `dist` metres out along `dir`, short of any wall that way.
func _open_spot(dir: Vector3, dist: float) -> Vector3:
	var from := pc.global_position + Vector3(0, 0.8, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * (dist + 0.6))
	q.collide_with_areas = false
	q.exclude = [pc.get_rid()]
	for i in 4:
		var hit := pc.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		if hit.collider is StaticBody3D:
			dist = maxf(from.distance_to(hit.position) - 0.6, 0.0)
			break
		q.exclude = q.exclude + [hit.rid]   # someone stands there
	return pc.global_position + dir * dist


func _ring(at: Vector3, r: float, c: Color) -> void:
	pc._show_ring_at(at, r, c)


func _splash(at: Vector3, r: float, speed: float) -> void:
	var p := GroundFx.spray(r, speed, 16)
	pc.get_parent().add_child(p)
	p.global_position = at
	p.restart()
	p.finished.connect(p.queue_free)
