class_name GroupTactics
extends RefCounted
## Group instincts (GDD 17 H, step 42): how a mixed crowd fights together without a commander,
## and how the effects enemies leave on the ground play off each other. Everything here is
## telegraphed or slows a tell down; nothing here ever makes a tell shorter.
##
##   Beat       blows from different enemies on one player land at least BEAT apart, so a crowd
##              attacks in a rhythm you can read (the later one holds its tell a little longer)
##   Opening    a player who can't get away (Bound, Numb, jolted, Chill ×2) gives the crowd one
##              more melee slot: a setup from one kind is punished by another (hammer and anvil)
##   Crossfire  shooters spread round you instead of bunching, so stepping out of one line of fire
##              doesn't step you out of the other
##   Morale     an ally falling near a brute enrages it (Rallied); a hurt skirmisher or swarmer
##              whose pack is down to its last few falters (a free punish)
##   Reactions  two enemy fields that touch react: fire + poison flashes over (a telegraphed burst
##              that hurts everyone in it, enemies too: bait them), fire + frost boil off as steam
##              (both end)

## The least time between two enemies' blows landing on one player.
const BEAT := 0.3
## A tell is never held more than this much longer to keep the beat (a crowd stays a crowd).
const BEAT_MAX_HOLD := 0.6
## Statuses that pin a player (an opening).
const PINNING := [Enums.Status.BIND, Enums.Status.NUMB]
const OPENING_CHILL := 2
## Shooters closer together than this (seen from the player) drift apart.
const CROSSFIRE_ANGLE := 60.0
const MORALE_RANGE := 10.0
## A skirmisher or swarmer below this share of its HP falters when an ally falls…
const FALTER_HP := 0.4
## …if no more than this many of its side are left near it.
const FALTER_LEFT := 2
const FALTER_TIME := 1.0
## Field reactions: the burst's warning, its reach past the two fields' middle, its damage (raw,
## scaled by the stronger field's hit damage) and the Burn it leaves.
const REACT_WARN := 0.8
const FLASH_MULT := 6.0
const FLASH_MIN := 12.0
const REACTIONS := {
	"flashfire": [Enums.Status.BURN, Enums.Status.POISON],
	"steam": [Enums.Status.BURN, Enums.Status.CHILL],
}


# --- Beat ---------------------------------------------------------------------------------

## target instance id → [[contact time, WeakRef to the enemy]...]
static var _beats := {}


## Books a blow landing `contact_in` seconds after `now` on `target`. Returns how much longer the
## tell must be held so it lands at least BEAT away from every other enemy's booked blow.
static func book_beat(target: Object, me: Object, now: float, contact_in: float) -> float:
	if target == null:
		return 0.0
	var id := target.get_instance_id()
	var list: Array = (_beats.get(id, []) as Array).filter(func(b):
		var o = b[1].get_ref()
		return o != null and o != me and b[0] > now - BEAT and not (o is Combatant and o.is_dead()))
	var want := now + contact_in
	var t := want
	for _i in 8:
		var moved := false
		for b in list:
			if absf(t - b[0]) < BEAT - 0.001:
				t = b[0] + BEAT
				moved = true
		if not moved:
			break
	var hold := clampf(t - want, 0.0, BEAT_MAX_HOLD)
	list.append([want + hold, weakref(me)])
	_beats[id] = list
	return hold


static func clear_beats() -> void:
	_beats.clear()


# --- Opening ------------------------------------------------------------------------------

## Whether `target` is pinned: it can't step out of a blow right now.
static func opening(target: Object) -> bool:
	var c := target as Combatant
	if c == null or c.is_dead():
		return false
	for s in PINNING:
		if c.statuses.has(s):
			return true
	if c.statuses.stacks(Enums.Status.CHILL) >= OPENING_CHILL:
		return true
	return c.get("_jolt_t") != null and float(c.get("_jolt_t")) > 0.0


# --- Crossfire ----------------------------------------------------------------------------

## Which way (round the target, on the ground) a shooter at `me` should drift to keep at least
## CROSSFIRE_ANGLE from the other shooters `others` (positions), seen from `target`. ZERO if it's
## already clear.
static func crossfire_drift(me: Vector3, target: Vector3, others: Array) -> Vector3:
	var mine := Vector2(me.x - target.x, me.z - target.z)
	if mine.length() < 0.1:
		return Vector3.ZERO
	var push := 0.0
	for o in others:
		var v := Vector2(o.x - target.x, o.z - target.z)
		if v.length() < 0.1:
			continue
		var diff := rad_to_deg(v.angle_to(mine))   # signed: + means I'm counter-clockwise of it
		if absf(diff) < CROSSFIRE_ANGLE:
			push += (1.0 if diff >= 0.0 else -1.0) * (CROSSFIRE_ANGLE - absf(diff))
	if absf(push) < 0.5:
		return Vector3.ZERO
	# The tangent going round the target in the push's direction (counter-clockwise for +).
	var radial := Vector3(mine.x, 0, mine.y).normalized()
	var ccw := Vector3(-radial.z, 0, radial.x)
	return ccw * signf(push)


# --- Morale -------------------------------------------------------------------------------

## What an ally falling does to each enemy near it: [[enemy, "enrage" or "falter"]...]. Pure
## (the caller acts on it), so the tests can read it.
static func morale(fallen: Enemy, near: Array) -> Array:
	var out: Array = []
	var left := near.filter(func(e): return e != fallen and not e.is_dead())
	var enraged := false
	for e in left:
		if e.global_position.distance_to(fallen.global_position) > MORALE_RANGE or e._dormant():
			continue
		var pat: String = e.profile.get("pattern", "")
		if pat in ["brute", "guard"] and not enraged:
			out.append([e, "enrage"])
			enraged = true   # one avenger is enough
		elif pat in ["skirmish", "flock"] and e.hp < e.max_hp * FALTER_HP and left.size() <= FALTER_LEFT:
			out.append([e, "falter"])
	return out


static func on_ally_down(fallen: Enemy) -> void:
	if not fallen.is_inside_tree() or fallen.boss_rank != "":
		return
	var near: Array = []
	for n in fallen.get_tree().get_nodes_in_group("enemies"):
		if n is Enemy and n.boss_rank == "" and n.global_position.distance_to(fallen.global_position) <= MORALE_RANGE * 1.5:
			near.append(n)
	for pair in morale(fallen, near):
		var e: Enemy = pair[0]
		if pair[1] == "enrage":
			e.enrage()
		else:
			e.falter()


# --- Field reactions ----------------------------------------------------------------------

## The reaction two field kinds make ("" for none).
static func reaction(a: Enums.Status, b: Enums.Status) -> String:
	for r in REACTIONS:
		var pair: Array = REACTIONS[r]
		if (a == pair[0] and b == pair[1]) or (a == pair[1] and b == pair[0]):
			return r
	return ""


## Looks for touching fields that react and sets each pair off. Called by an active field.
static func check_reactions(f: FieldEffect) -> void:
	if f.phase != FieldEffect.Phase.ACTIVE or f.reacting or not f.is_inside_tree():
		return
	for g in FieldEffect.live_fields(f.get_tree()):
		if g == f or g.reacting or g.phase != FieldEffect.Phase.ACTIVE:
			continue
		var r := reaction(f.kind, g.kind)
		if r == "":
			continue
		var gap := Vector2(f.global_position.x - g.global_position.x, f.global_position.z - g.global_position.z).length()
		if gap > f.radius + g.radius:
			continue
		react(r, f, g)
		return


static func react(r: String, f: FieldEffect, g: FieldEffect) -> AttackTelegraph:
	f.reacting = true
	g.reacting = true
	var mid := (f.global_position + g.global_position) * 0.5
	var parent := f.get_parent()
	if r == "steam":
		# Fire boils the frost away: both end in a hiss and a cloud (good news for you).
		Sfx.play("steam_hiss", mid + Vector3(0, 0.4, 0), -3.0)
		if parent:
			ImpactFx.burst(parent, mid + Vector3(0, 0.3, 0), Vector3.UP, Color(0.92, 0.94, 0.96), 14)
		f.end()
		g.end()
		return null
	# Flashfire: the poison catches. A red circle over both fills, then everything in it burns,
	# enemies too (a reaction is nobody's: bait them into it).
	var r_all := maxf(f.radius, g.radius) + mid.distance_to(f.global_position)
	var raw := maxf(maxf(f.hit_damage, g.hit_damage) * FLASH_MULT, FLASH_MIN)
	Sfx.play("flash_ignite", mid + Vector3(0, 0.3, 0), -4.0)
	var t := AttackTelegraph.circle(parent, mid, r_all, REACT_WARN)
	var tree := f.get_tree()
	var hit_rng := RandomNumberGenerator.new()
	hit_rng.seed = f.get_instance_id()
	t.landed.connect(func(center: Vector3, radius: float):
		Sfx.play("blast", center + Vector3(0, 0.5, 0), -2.0)
		for n in flash_victims(tree, center, radius):
			var c := n as Combatant
			c.receive(DamageCalc.roll(hit_rng, DamageCalc.unblockable(raw, c.stats.spirit,
				c.stats.get_res(Enums.Element.FIRE)), false))
			if not c.is_dead():
				c.apply_status(Enums.Status.BURN, raw * 0.5)
		if is_instance_valid(f):
			f.end()
		if is_instance_valid(g):
			g.end())
	return t


## Everyone a flashfire at `center` catches: players and enemies alike.
static func flash_victims(tree: SceneTree, center: Vector3, radius: float) -> Array:
	var out: Array = []
	for grp in [&"players", &"enemies"]:
		for n in tree.get_nodes_in_group(grp):
			var c := n as Combatant
			if c == null or c.is_dead():
				continue
			if c is Enemy and ((c as Enemy).buried or (c as Enemy)._dormant()):
				continue
			if AttackTelegraph.point_in_circle(c.global_position, center, radius, c.telegraph_margin()):
				out.append(c)
	return out
