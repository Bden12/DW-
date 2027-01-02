class_name MythicGloam
extends MythicSet
## Step 742: the Gloam Matriarch's six (docs/PLAN-boss-mythics.md section 5). Let the rot build up, then choose when it goes off.

const SAC := &"bm_borrowed_sac"
const PADS := &"bm_lily_pads"
const CLUTCH := &"bm_egg_clutch"
const LASH := &"bm_lash"
const WEAVE := &"bm_venom_weave"
const GLOOM := &"bm_spreading_gloom"
const SPAWN := Color(0.72, 0.92, 0.5)    # pale frogspawn green
const PULL_SPEED := 24.0
const PULL_SECS := 0.45

var sac := 0               ## Borrowed Sac: Poisons counted
var ready_t := 0.0         ## Lash: seconds left to land the finisher in
var _spent := -1           # the swing that finisher was
var _to: Combatant         # the big one your tongue has hold of
var _pull_t := 0.0
var _beat := 0.0
var _hatching := false


func reset() -> void:
	sac = 0
	ready_t = 0.0
	_to = null
	_pull_t = 0.0


func tick(delta: float) -> void:
	ready_t = maxf(ready_t - delta, 0.0)
	if sac > 0 and not on(SAC):
		sac = 0
	_haul(delta)
	_beat -= delta
	if _beat <= 0.0:
		_beat = 1.0
		_seep()


func struck(enemy: Combatant, dmg: float, clean: bool, pull: Dictionary) -> void:
	if ready_t > 0.0 and pc._finishing and clean:
		ready_t = 0.0
		_spent = pc._swing_no
	if on(CLUTCH):
		if pc._charged_blow and clean:
			hatch(enemy, dmg)
		elif pc._finishing and not enemy.is_dead():
			_lay_egg(enemy)
	elif on(WEAVE) and pull.has("weave") and clean:
		pc.inflict(enemy, Enums.Status.POISON, dmg)   # the gun's own round, so this Poison is yours like any other
	elif on(GLOOM) and pc._finishing and pc.myth._once(GLOOM):
		var s := pc.myth._lay(GLOOM, enemy.global_position)
		s.power_of = dmg
		Sfx.play("pup_splash", s.global_position, -8.0, 0.7, true)


func bonus(_enemy: Combatant) -> float:
	return num(LASH) if on(LASH) and pc._finishing and (ready_t > 0.0 or _spent == pc._swing_no) else 0.0


# --- Borrowed Sac ------------------------------------------------------------------------------

func inflicted(_enemy: Combatant, kind: Enums.Status) -> void:
	if kind != Enums.Status.POISON or not on(SAC) or sac >= int(num(SAC, "need")):
		return
	sac += 1
	if sac >= int(num(SAC, "need")):
		pc.popup_text("The sac is full", SPAWN)
		Sfx.play("pup_splash", pc.global_position + Vector3(0, 1, 0), -8.0, 1.2, true)


func soften(damage: float) -> float:
	if not on(SAC) or sac < int(num(SAC, "need")) or damage <= pc.max_hp * num(SAC, "over") or not pc.is_inside_tree():
		return 1.0
	sac = 0
	var r := num(SAC, "radius")
	pc.myth._ring(pc.global_position, r, SPAWN)
	for i in 6:
		pc.myth._splash(pc.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0) * r * 0.55, 1.1, 5.0)
	Sfx.play("pup_splash", pc.global_position + Vector3(0, 1, 0), -2.0, 0.7, true)
	pc.popup_text("Borrowed Sac", SPAWN)
	for e in pc.myth._within(pc.global_position, r):
		for i in int(StatusEffects.cfg(Enums.Status.POISON).get("stacks", 1)):
			pc.inflict(e, Enums.Status.POISON, pc.stats.strength * Tuning.REACTION_STR_BASIS, true, false)
	return 1.0 - num(SAC)


func meters() -> Array:
	return [{"key": SAC, "name": BossMythics.display_name(SAC), "icon": "sac", "n": sac, "of": int(num(SAC, "need"))}] if on(SAC) else []


# --- Lily Pads ---------------------------------------------------------------------------------

## The reaction's enemy leaves a pad, on your side of it if it is a big one.
func reacted(enemy: Combatant) -> void:
	if not on(PADS) or not enemy.is_inside_tree():
		return
	var to := (pc.global_position - enemy.global_position) * Vector3(1, 0, 1)
	var out := minf(maxf(enemy.hit_radius(), 0.0), to.length())
	var s := pc.myth._lay(PADS, enemy.global_position + to.normalized() * out)
	Sfx.play("pup_splash", s.global_position, -9.0, 1.1, true)


func _on_pad() -> bool:
	return on(PADS) and pc.is_inside_tree() and pc.myth.of(PADS).any(func(s): return MythicPlay._flat(s.global_position, pc.global_position) <= s.radius)


func reaction_bonus() -> float:
	return num(PADS) if _on_pad() else 0.0


func dot_safe() -> bool:
	return _on_pad()


# --- Egg Clutch --------------------------------------------------------------------------------

func _lay_egg(enemy: Combatant) -> void:
	var m := MythicMark.put(pc.myth, enemy, CLUTCH)
	if m.swing == pc._swing_no:   # an echo of this finisher is not another
		return
	if not enemy.died.is_connected(_host_died):
		enemy.died.connect(_host_died, CONNECT_ONE_SHOT)
	m.swing = pc._swing_no
	m.left = num(CLUTCH, "secs")
	m.count(mini(m.n + 1, int(num(CLUTCH, "most"))))
	Sfx.play("pup_spit", enemy.global_position, -12.0, 0.8 + 0.1 * m.n, true)


## Its death hatches them: each for a blow like the one that felled it.
func _host_died(who: Combatant) -> void:
	hatch(who, pc.myth.shell(who) * (Tuning.CHARGE_MULT if pc._charged_blow else 1.0))


## Every egg on `enemy` bursts for a share of `dmg`. What a burst kills hatches nothing.
func hatch(enemy: Combatant, dmg: float) -> void:
	if _hatching or not pc.is_inside_tree() or not enemy.is_inside_tree():
		return
	for m: MythicMark in pc.myth.marks_of(CLUTCH):
		if m.on != enemy or m.n == 0:
			continue
		var eggs := m.n
		pc.myth.drop_mark(m)
		if not on(CLUTCH):
			return
		_hatching = true
		var at := enemy.global_position
		var r := num(CLUTCH, "radius")
		pc.myth._ring(at, r, SPAWN)
		pc.myth._splash(at, r * 0.6, 4.0 + eggs)
		Sfx.play("pup_splash", at, -4.0, 1.25 - 0.1 * eggs, true)
		for e in pc.myth._within(at, r):
			pc.myth._hurt(e, dmg * num(CLUTCH) * eggs)
			pc.inflict(e, Enums.Status.POISON, dmg * num(CLUTCH), true, false)
		_hatching = false
		return


# --- Lash --------------------------------------------------------------------------------------

func charge_swung() -> void:
	if not on(LASH):
		return
	var from := pc.global_position
	var dir := pc.forward()
	var reach := num(LASH, "reach")
	var mid := Vector3(0, 0.9, 0)
	var wall := Projectile.first_wall(pc.get_world_3d(), from + mid, from + mid + dir * reach)
	if wall != Vector3.INF:
		reach = MythicPlay._flat(wall, from)
	FinisherFx.streak(pc.get_parent(), from + mid, from + mid + dir * reach, SPAWN, 0.28, 0.3)
	FinisherFx.flash(pc.get_parent(), from + mid + dir * reach, SPAWN, 0.8, 0.14)
	Sfx.play("whoosh", from + mid, -4.0, 0.7, true)
	var big: Combatant = null
	var big_gap := INF
	var any := false
	for e in SpellShapes.enemies(pc):
		var to := (e.global_position - from) * Vector3(1, 0, 1)
		var along := to.dot(dir)
		var r := e.hit_radius()
		if along < 0.0 or along - r > reach or (to - dir * along).length() > num(LASH, "width") * 0.5 + r:
			continue
		any = true
		var gap := to.length() - r - num(LASH, "stand")
		if to.length() - r > pc.weapon.reach * 1.15:   # the blow itself didn't get that far
			pc.myth._hurt(e, pc.myth.shell(e) * Tuning.CHARGE_MULT * num(LASH, "hit"))
		if e.is_dead():
			continue
		var en := e as Enemy
		if en != null and en.boss_rank == "" and en.variant < Enums.Variant.ELITE:
			en.knock(-to, maxf(gap, 0.0))
		elif gap < big_gap:
			big_gap = gap
			big = e
	if any:
		ready_t = num(LASH, "secs")
	if big != null and big_gap > 0.3:
		_to = big
		_pull_t = PULL_SECS


## The tongue has hold of something that won't come: you go to it. An attack, not an escape: you are hit all the way.
func _haul(delta: float) -> void:
	if _pull_t <= 0.0:
		return
	_pull_t -= delta
	if not is_instance_valid(_to) or _to.is_dead() or not on(LASH) or pc.is_dead() or pc.guarding or pc.is_jolted() or pc.statuses.has(Enums.Status.BIND):
		_pull_t = 0.0
		return
	var to := (_to.global_position - pc.global_position) * Vector3(1, 0, 1)
	var gap := to.length() - _to.hit_radius() - num(LASH, "stand")
	if gap <= 0.05:
		_pull_t = 0.0
		return
	if pc.move_and_collide(to.normalized() * minf(gap, PULL_SPEED * delta)) != null:
		_pull_t = 0.0


# --- Venom Weave -------------------------------------------------------------------------------

## Every third pull goes out as drops all round: how many (0 = the usual cone).
func drops(pull: Dictionary) -> int:
	if not on(WEAVE) or int(pull.n) % int(num(WEAVE, "every")) != 1:   # not the third: that one is the family's own
		return 0
	pull["weave"] = true
	return int(num(WEAVE, "drops"))


## One drop of a ring is all an enemy takes, however wide it stands.
func first_drop(pull: Dictionary, enemy: Combatant) -> bool:
	var wet: Dictionary = pull.get_or_add("wet", {})
	if wet.has(enemy):
		return false
	wet[enemy] = true
	return true


# --- Spreading Gloom ---------------------------------------------------------------------------

## Once a second, every pool hurts what stands in it. Pools that touch are one, and the more there are the more it hurts.
func _seep() -> void:
	if not pc.is_inside_tree():
		return
	var pools := pc.myth.of(GLOOM)
	if pools.is_empty():
		return
	var rates: Array = Tuning.BOSS_MYTHIC[GLOOM].rates
	var done := {}
	for group: Array in groups(pools):
		var dmg := 0.0
		for s in group:
			dmg = maxf(dmg, s.power_of)
		dmg *= float(rates[mini(group.size(), rates.size()) - 1])
		for e in SpellShapes.enemies(pc):
			if not done.has(e) and group.any(func(s): return s.covers(e)):
				done[e] = true
				pc.myth._hurt(e, dmg)


## The pools in groups that touch.
static func groups(pools: Array) -> Array:
	var out: Array = []
	var rest := pools.duplicate()
	while not rest.is_empty():
		var g: Array = [rest.pop_back()]
		var i := 0
		while i < g.size():
			for s in rest.duplicate():
				if MythicPlay._flat(s.global_position, g[i].global_position) <= s.radius + g[i].radius:
					g.append(s)
					rest.erase(s)
			i += 1
		out.append(g)
	return out
