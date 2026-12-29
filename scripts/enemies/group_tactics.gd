class_name GroupTactics
extends RefCounted
## Group instincts (GDD 17 H, step 42): how a mixed crowd fights together without a commander,
## and how the effects enemies leave on the ground play off each other. Everything here is
## telegraphed or slows a tell down; nothing here ever makes a tell shorter.
##
##   Beat       every attack books the moment it lands (Attack timing below, step 562), so two
##              enemies never land on one player closer together than a fresh parry can answer
##   Opening    a player who can't get away (Bound, Numb, jolted, Chill ×2) gives the crowd one
##              more melee slot: a setup from one kind is punished by another (hammer and anvil)
##   Crossfire  shooters spread round you instead of bunching, so stepping out of one line of fire
##              doesn't step you out of the other
##   Morale     an ally falling near a brute enrages it (Rallied); a hurt skirmisher or swarmer
##              whose pack is down to its last few falters (a free punish)
##   Reactions  two enemy fields that touch react: fire + poison flashes over (a telegraphed burst
##              that hurts everyone in it, enemies too: bait them), fire + frost boil off as steam
##              (both end)

## A tell is never held more than this much longer to keep the beat: an attack that would need more doesn't start.
const BEAT_MAX_HOLD := 0.6
## An enemy whose turn it is keeps it this long after each try, and never longer than TURN_MOST (then others go first as long again).
const TURN_KEEP := 0.6
const TURN_MOST := 3.0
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


# --- Attack timing: the contact schedule (step 562) ---------------------------------------
## Every regular enemy's attack books, before it starts, WHEN it will land on its target and how long its red shapes will lie there.
## Two rules, both per target:
##   - two enemies' contacts are at least gap(mode) apart (a fresh parry answers each), or land as one: a designed pair (an
##     X-dive, a pincer, a volley) is booked in one call, timed to one moment, so one parry answers both;
##   - at most SPECIAL_TOKENS shapes lie there at once, and no circle is laid within CIRCLE_APART m of another enemy's live one.
## An attack is a list of parts, one per enemy in it (its mates included), in seconds from now:
##   {who, hits: [[first, last], ...], shapes: [[shown, lands, centre or INF, how many], ...], sure}
## A string or a moving pattern (a trail) is one span from its first contact to its last. `sure`: its blow lands even if its enemy
## is stunned meanwhile (a circle that no longer needs it). If the attack fits only later, its tell is held longer, never shorter.
## See Enemy._book, and the enemy-kind skill for a new special.

## target instance id -> [{who (WeakRef), hits, shapes, sure, team, flying}], times on the game clock
static var _booked := {}
## target instance id -> {who (WeakRef), since, until}: the enemy whose turn it is, because it has gone too long without room (wait_for)
static var _turn := {}
static var _teams := 0
## The game's own clock: it stops with a pause and slows with a hitstop, as the tells do (the wall clock doesn't).
static var _clock := 0.0
static var _ticked := {}


## Every enemy calls this each physics tick; the clock moves on when one comes round again.
static func run_clock(me: Object, delta: float) -> void:
	var id := me.get_instance_id()
	if _ticked.has(id):
		_ticked.clear()
		_clock += delta
	_ticked[id] = true


static func now() -> float:
	return _clock


## The least time between two enemies' contacts on one target.
static func gap(mode: int) -> float:
	return Tuning.CONTACT_GAP[clampi(mode, 0, Tuning.CONTACT_GAP.size() - 1)]


## One enemy's part in an attack that lands `lands` s from now, its red shape up from this moment until `shape_until` (-1: it has none).
static func part(who: Object, lands: float, shape_until: float = -1.0, at: Vector3 = Vector3.INF, sure: bool = false) -> Dictionary:
	return {"who": who, "hits": [[lands, lands]], "shapes": [] if shape_until < 0.0 else [[0.0, shape_until, at, 1]], "sure": sure}


## Books an attack on `target`. Returns how much longer its tells must be held (0 mostly), or -1: it doesn't fit within `max_hold`
## (nothing is booked, and it must not start). A hold moves every contact and every shape's end; a shape shown at once still is.
## What its enemies had booked before is dropped, unless it still lands (`sure`: a shot in the air, a circle on the ground).
static func book(target: Object, parts: Array, mode: int, max_hold: float = BEAT_MAX_HOLD) -> float:
	if target == null:
		return 0.0
	var whos: Array = parts.map(func(p): return p.who)
	var turn: Dictionary = _turn.get(target.get_instance_id(), {})
	if not turn.is_empty() and turn.until > _clock and turn.who.get_ref() != null:
		if not turn.who.get_ref() in whos:
			return -1.0
	var others := _others(target, whos)
	var hold := _hold_for(others, parts, gap(mode) + Tuning.CONTACT_SLACK, max_hold)
	if hold < 0.0 or not _room_for(others, parts, hold):
		return -1.0
	if not turn.is_empty() and turn.who.get_ref() in whos:
		_turn.erase(target.get_instance_id())
	_teams += 1
	for p in parts:
		release(p.who)
	var list: Array = _booked[target.get_instance_id()]
	for p in parts:
		list.append({"who": weakref(p.who), "sure": p.get("sure", false), "team": _teams, "flying": false,
			"hits": p.hits.map(func(h): return [_clock + h[0] + hold, _clock + h[1] + hold]),
			"shapes": p.get("shapes", []).map(func(s): return [_clock + _shown(s, hold), _clock + s[1] + hold, s[2], s[3]])})
	return hold


static func _shown(shape: Array, hold: float) -> float:
	return shape[0] + (hold if shape[0] > 0.0 else 0.0)


## `me` has tried for too long: single shots and blows keep filling the room its string or its trail needs. Until it books (or stops
## trying, or TURN_MOST s) nobody else books on this target, so what is on its way lands and then it is `me`'s turn.
static func wait_for(target: Object, me: Object) -> void:
	var id := target.get_instance_id()
	var turn: Dictionary = _turn.get(id, {})
	if turn.is_empty() or turn.who.get_ref() == null or _clock > turn.since + TURN_MOST * 2.0 \
			or _clock > turn.until and turn.who.get_ref() != me:
		turn = {"who": weakref(me), "since": _clock, "until": 0.0}
		_turn[id] = turn
	if turn.who.get_ref() == me:
		turn.until = minf(_clock + TURN_KEEP, turn.since + TURN_MOST)


## Whether an attack fits just as it is, without a longer tell. Books nothing.
static func fits(target: Object, parts: Array, mode: int) -> bool:
	var others := _others(target, parts.map(func(p): return p.who))
	return _hold_for(others, parts, gap(mode) + Tuning.CONTACT_SLACK, 0.0) >= 0.0 and _room_for(others, parts, 0.0)


## Takes a circle nobody chose the moment of (a mine, a mote's flare) into account: it is never refused, the others mind it.
static func mark(target: Object, p: Dictionary) -> void:
	if target == null:
		return
	_teams += 1
	_others(target, [])
	_booked[target.get_instance_id()].append({"who": weakref(p.who), "sure": true, "team": _teams, "flying": false,
		"hits": p.hits.map(func(h): return [_clock + h[0], _clock + h[1]]),
		"shapes": p.shapes.map(func(s): return [_clock + s[0], _clock + s[1], s[2], s[3]])})


## What is booked on `target` that isn't over yet (what is over, or its enemy dead, is forgotten; a shot in the air stays), without
## what `mine` have booked and would now give up.
static func _others(target: Object, mine: Array) -> Array:
	var id := target.get_instance_id()
	var keep: Array = (_booked.get(id, []) as Array).filter(func(b):
		var o = b.who.get_ref()
		return (b.flying or o != null and not (o is Combatant and o.is_dead())) and _ends(b) > _clock - 1.0)
	_booked[id] = keep
	return keep.filter(func(b): return b.sure or not b.who.get_ref() in mine)


static func _ends(b: Dictionary) -> float:
	var t := 0.0
	for h in b.hits:
		t = maxf(t, h[1])
	for s in b.shapes:
		t = maxf(t, s[1])
	return t


## The smallest hold that keeps every contact `apart` s clear of the other enemies' (-1: more than `max_hold`). An enemy's own blows
## may follow each other as they like (a shot, then its dive), but a mate's part in a pair minds them.
static func _hold_for(others: Array, parts: Array, apart: float, max_hold: float) -> float:
	var hold := 0.0
	var moved := true
	while moved:
		moved = false
		for b in others:
			var by = b.who.get_ref()
			for p in parts:
				if by != null and by == p.who:
					continue
				for o in b.hits:
					for h in p.hits:
						if _clock + h[0] + hold < o[1] + apart - 0.0001 and _clock + h[1] + hold > o[0] - apart + 0.0001:
							hold = o[1] + apart - _clock - h[0]
							moved = true
							if hold > max_hold:
								return -1.0
	return hold


## Whether the attack's shapes fit among the live ones: the budget, and no circle on top of another's.
static func _room_for(others: Array, parts: Array, hold: float) -> bool:
	var mine: Array = []
	for p in parts:
		for s in p.get("shapes", []):
			mine.append([_clock + _shown(s, hold), _clock + s[1] + hold, s[2], s[3], p.who])
	if mine.is_empty():
		return true
	var all := mine.duplicate()
	for b in others:
		for o in b.shapes:
			all.append(o)
			for s in mine:
				if s[4] != b.who.get_ref() and _overlap(s, o) and s[2] != Vector3.INF and o[2] != Vector3.INF and _flat(s[2] - o[2]) < Tuning.CIRCLE_APART:
					return false
	for s in all:   # the most at once is at some shape's start
		var n := 0
		for o in all:
			if o[0] <= s[0] and s[0] < o[1]:
				n += int(o[3])
		if n > EnemyProfiles.SPECIAL_TOKENS and mine.any(func(m): return m[0] <= s[0] and s[0] < m[1]):
			return false
	return true


static func _overlap(a: Array, b: Array) -> bool:
	return a[0] < b[1] and b[0] < a[1]


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Whether a circle laid at `at` now, landing in `lands` s, would lie on top of another enemy's live one (its own pack move's: fine).
static func crowded(target: Object, me: Object, at: Vector3, lands: float) -> bool:
	var s := [_clock, _clock + lands]
	var ours: Array = booked_by(target, me).map(func(b): return b.team)
	return _others(target, [me]).any(func(b): return b.who.get_ref() != me and not b.team in ours and b.shapes.any(func(o):
		return _overlap(s, o) and o[2] != Vector3.INF and _flat(o[2] - at) < Tuning.CIRCLE_APART))


## `me` won't land what it booked (stunned, or it whiffed): the time is free again. `all`: even a circle that lands without it.
static func release(me: Object, all: bool = false) -> void:
	for id in _booked:
		_booked[id] = _booked[id].filter(func(b): return b.who.get_ref() != me or (b.sure and not all))


## Forgets one booking (a shot that was never fired).
static func unbook(target: Object, b: Dictionary) -> void:
	(_booked.get(target.get_instance_id(), []) as Array).erase(b)


## `me` gives up its part in the attack booked last (what it booked before, a shot in the air, still lands).
static func drop_part(me: Object) -> void:
	for id in _booked:
		var last := -1
		for b in booked_by(instance_from_id(id), me) if is_instance_id_valid(id) else []:
			last = maxi(last, b.team)
		_booked[id] = _booked[id].filter(func(b): return b.team != last or b.who.get_ref() != me)


## From here what `me` booked lands whatever happens to it: a mate's circle is down (at `at`), or its shot is in the air (`flying`).
static func make_sure(me: Object, at: Vector3 = Vector3.INF, flying: bool = false) -> void:
	for id in _booked:
		for b in _booked[id]:
			if b.who.get_ref() == me:
				b.sure = true
				b.flying = b.flying or flying
				if at != Vector3.INF:
					for s in b.shapes:
						s[2] = at


## What `me` has booked on `target` (tests and tools/parry_audit.gd).
static func booked_by(target: Object, me: Object) -> Array:
	return (_booked.get(target.get_instance_id(), []) as Array).filter(func(b): return b.who.get_ref() == me)


static func clear_bookings() -> void:
	_booked.clear()
	_turn.clear()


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
		# Fire boils the frost away: both end in a hiss and a cloud (good news for you). Its moment: step 569.
		Sfx.play("steam_burst", mid + Vector3(0, 0.4, 0), -3.0)
		if parent:
			GroundReactionFx.steam(parent, mid, maxf(f.radius, g.radius) + mid.distance_to(f.global_position))
		f.end()
		g.end()
		return null
	# Flashfire: the poison catches. A red circle over both fills, then everything in it burns,
	# enemies too (a reaction is nobody's: bait them into it).
	var r_all := maxf(f.radius, g.radius) + mid.distance_to(f.global_position)
	var raw := maxf(maxf(f.hit_damage, g.hit_damage) * FLASH_MULT, FLASH_MIN)
	Sfx.play("flash_ignite", mid + Vector3(0, 0.3, 0), -4.0)
	var t := AttackTelegraph.circle(parent, mid, r_all, REACT_WARN)
	t.set_meta(&"no_parry", true)
	var tree := f.get_tree()
	var hit_rng := RandomNumberGenerator.new()
	hit_rng.seed = f.get_instance_id()
	var fields := [weakref(f), weakref(g)]   # either can run out before the circle fills
	var ring: WeakRef = weakref(t)
	t.landed.connect(func(center: Vector3, radius: float):
		Sfx.play("flash_blast", center + Vector3(0, 0.5, 0), -2.0)
		var caught := flash_victims(tree, center, radius)
		var beasts := caught.filter(func(n): return n is Enemy)
		var known := {}   # step 569: before the damage, so one it kills can burn to ash
		for n: Enemy in beasts:
			known[n] = ComboFx.remember(n)
		for n in caught:
			var c := n as Combatant
			c.receive(blast_hit(c, DamageCalc.roll(hit_rng, DamageCalc.unblockable(raw, c.stats.spirit,
				c.stats.get_res(Enums.Element.FIRE)), false), "Flashfire"))
			if not c.is_dead():
				c.apply_status(Enums.Status.BURN, raw * 0.5)
		for ref in fields:
			var field := (ref as WeakRef).get_ref() as FieldEffect
			if field != null:
				field.end()
		var ground: Variant = ring.get_ref()
		if ground != null:
			GroundReactionFx.flashfire((ground as Node).get_parent(), center, radius, beasts, known))
	return t


## Step 390: a blast behind a red circle that belongs to nobody any more (a flashfire, a Volatile corpse): marked as telegraphed, named
## for the balance report, and never more than Tuning.BLAST_CAP of a player's HP. Enemies take it whole.
static func blast_hit(who: Combatant, result: Dictionary, by: String) -> Dictionary:
	result["telegraphed"] = true
	result["by"] = by
	if not who is Enemy:
		result.damage = mini(int(result.damage), maxi(1, roundi(who.stats.hp * Tuning.BLAST_CAP)))
	return result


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


# --- Pack plays (step 69) -----------------------------------------------------------------
## A commanderless pack (no squad, no boss) picks one play every Tuning.PLAY_CD seconds from the
## ones its living kinds can run. A play only moves people and gates blows: everyone shows "!"
## and holds their blows for PLAY_TELL (a shared tell), then every blow still goes through
## the attack tokens, the contact schedule and its own tell, so nothing is ever shortened or doubled up.
## Kinds join by `pack_roles` in EnemyProfiles.DATA (pinner, striker, brute, shooter, flanker).
##   pin_punish  a pinner (slows or roots) goes first, a striker waits for the opening
##   flank       two melee units take opposite sides of you
##   herd        shooters take the side you'd run to while a brute advances
##   collapse    below Tuning.PLAY_COLLAPSE_HP of your HP the pack closes its ring
## Pairings that live in a kind's own special (the Mirebulb ring + Gristlehop pounce, the Stormwing
## X-dive, the Gristlehop relay) stay there: folding them in would move their timing. They are
## listed with `native` so the table shows the whole picture; the director never picks them.
const PLAYS := {
	"pin_punish": {"needs": {"pinner": 1, "striker": 1}, "weight": 3.0},
	"flank": {"needs": {"flanker": 2}, "weight": 2.0},
	"herd": {"needs": {"shooter": 1, "brute": 1}, "weight": 2.0},
	"collapse": {"needs": {"flanker": 1, "n": 3}, "weight": 6.0, "max_hp": Tuning.PLAY_COLLAPSE_HP},
	"ring_pounce": {"native": true, "needs": {"pinner": 1, "striker": 1}},
	"x_dive": {"native": true, "needs": {"striker": 2}},
	"relay_pounce": {"native": true, "needs": {"striker": 2}},
}
## target id → {next, play, start, until, who: {enemy id → {spot, role}}}
static var _packs := {}


static func clear_packs() -> void:
	_packs.clear()


## Role counts of a pack: members is [{id, roles: [..]}]; "n" is how many there are.
static func count_roles(members: Array) -> Dictionary:
	var out := {"n": members.size()}
	for m in members:
		for r in m.roles:
			out[r] = int(out.get(r, 0)) + 1
	return out


## Whether a pack with these role counts (and a player at `hp_frac`) can run `play`.
static func can_run(play: String, roles: Dictionary, hp_frac: float) -> bool:
	var d: Dictionary = PLAYS.get(play, {})
	if d.is_empty() or d.get("native", false):
		return false
	if hp_frac > float(d.get("max_hp", 1.0)):
		return false
	for r in d.needs:
		if int(roles.get(r, 0)) < int(d.needs[r]):
			return false
	return true


## The plays this pack could run now.
static func runnable(roles: Dictionary, hp_frac: float) -> Array:
	return PLAYS.keys().filter(func(k): return can_run(k, roles, hp_frac))


## One play by weight ("" when the pack can't run any).
static func choose_play(roles: Dictionary, hp_frac: float, rng: RandomNumberGenerator) -> String:
	var ok := runnable(roles, hp_frac)
	if ok.is_empty():
		return ""
	var total := 0.0
	for k in ok:
		total += float(PLAYS[k].weight)
	var roll := rng.randf() * total
	for k in ok:
		roll -= float(PLAYS[k].weight)
		if roll <= 0.0:
			return k
	return ok[ok.size() - 1]


## Who stands where: members is [{id, roles, pos}]. Returns {id → {role, spot}}; a spot of
## Vector3.INF means "no place to be" (just obey the shared tell). Pure; the caller moves them.
static func assign(play: String, members: Array, target: Vector3, _rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	for m in members:
		out[m.id] = {"role": "", "spot": Vector3.INF}
	match play:
		"flank":
			var melee: Array = members.filter(func(m): return "flanker" in m.roles)
			melee.sort_custom(func(a, b): return (a.pos - target).length() < (b.pos - target).length())
			if melee.size() >= 2:
				var base: Vector3 = melee[0].pos - target
				base.y = 0.0
				var dir := base.normalized() if base.length() > 0.1 else Vector3.FORWARD
				var ring := _ring_of(melee[0])
				out[melee[0].id] = {"role": "flank", "spot": target + dir.rotated(Vector3.UP, deg_to_rad(Tuning.PLAY_FLANK_ANGLE)) * ring}
				out[melee[1].id] = {"role": "flank", "spot": target + dir.rotated(Vector3.UP, deg_to_rad(-Tuning.PLAY_FLANK_ANGLE)) * ring}
		"herd":
			var brutes: Array = members.filter(func(m): return "brute" in m.roles)
			if not brutes.is_empty():
				var away: Vector3 = target - brutes[0].pos
				away.y = 0.0
				away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
				out[brutes[0].id] = {"role": "advance", "spot": Vector3.INF}
				var shooters: Array = members.filter(func(m): return "shooter" in m.roles)
				for i in shooters.size():
					var swing := (float(i) - (shooters.size() - 1) * 0.5) * 0.5
					out[shooters[i].id] = {"role": "cut_off", "spot": target + away.rotated(Vector3.UP, swing) * 6.0}
		"pin_punish":
			for m in members:
				if "pinner" in m.roles:
					out[m.id] = {"role": "pin", "spot": Vector3.INF}
					break
			for m in members:
				if "striker" in m.roles and out[m.id].role == "":
					out[m.id] = {"role": "punish", "spot": Vector3.INF}
		"collapse":
			for m in members:
				out[m.id] = {"role": "collapse", "spot": Vector3.INF}
	return out


static func _ring_of(m: Dictionary) -> float:
	return float(m.get("ring", 3.5))


## Called every frame by an enemy in MOVE state: runs the pack's director for its target. Only the
## first caller after the timer acts; the rest just read the result through intent().
static func tick(me: Enemy, now: float) -> void:
	if me.squad != null or me.boss_rank != "" or me.target == null or not is_instance_valid(me.target):
		return
	var id := me.target.get_instance_id()
	var st: Dictionary = _packs.get(id, {})
	if st.is_empty():
		st = {"next": now + me.rng.randf_range(Tuning.PLAY_CD[0], Tuning.PLAY_CD[1]), "play": "", "start": 0.0, "until": 0.0, "who": {}}
		_packs[id] = st
	if now < float(st.next):
		return
	var members := pack_of(me)
	var hp_frac := 1.0
	var tc := me.target as Combatant
	if tc != null and tc.max_hp > 0.0:
		hp_frac = tc.hp / tc.max_hp
	st.next = now + me.rng.randf_range(Tuning.PLAY_CD[0], Tuning.PLAY_CD[1])
	st.play = ""
	st.who = {}
	var play := choose_play(count_roles(members), hp_frac, me.rng) if members.size() >= 2 else ""
	if play == "":
		return
	var data: Array = members.map(func(m): return {"id": m.id, "roles": m.roles, "pos": m.pos, "ring": m.ring})
	st.play = play
	st.start = now
	st.until = now + Tuning.PLAY_TELL + Tuning.PLAY_LEN
	st.who = assign(play, data, me.target.global_position, me.rng)
	var centre := Vector3.ZERO
	for m in members:
		centre += m.pos
		var e := instance_from_id(m.id) as Enemy
		if e != null:
			e.popup_text("!", Color(1.0, 0.45, 0.2))
			if st.who[m.id].role == "pin":
				e.ready_special()
	Sfx.play("war_drum", centre / members.size() + Vector3(0, 1, 0), -6.0, 1.35)


## Awake commanderless mates sharing `me`'s target within PLAY_RANGE: [{id, roles, pos, ring}].
static func pack_of(me: Enemy) -> Array:
	var out: Array = []
	if not me.is_inside_tree():
		return out
	for n in me.get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead() or e._dormant() or e.target != me.target or e.squad != null or e.boss_rank != "":
			continue
		if e.global_position.distance_to(me.global_position) > Tuning.PLAY_RANGE:
			continue
		out.append({"id": e.get_instance_id(), "roles": e.profile.get("pack_roles", []),
			"pos": e.global_position, "ring": float(e.profile.get("ring", 3.5))})
	return out


## What the running play asks of `me`: {} when none, else {play, role, spot, holding}.
static func intent(me: Enemy, now: float) -> Dictionary:
	if me.target == null or not is_instance_valid(me.target):
		return {}
	var st: Dictionary = _packs.get(me.target.get_instance_id(), {})
	if st.is_empty() or str(st.play) == "" or now >= float(st.until):
		return {}
	var mine: Dictionary = st.who.get(me.get_instance_id(), {})
	if mine.is_empty():
		return {}
	return {"play": st.play, "role": mine.role, "spot": mine.spot, "holding": now < float(st.start) + Tuning.PLAY_TELL}


## The shared tell: nobody begins a blow or special while it runs.
static func holding(me: Enemy, now: float) -> bool:
	var i := intent(me, now)
	return not i.is_empty() and bool(i.holding)


## Ring multiplier: a collapsing pack stands closer.
static func ring_mult(me: Enemy, now: float) -> float:
	var i := intent(me, now)
	return Tuning.PLAY_COLLAPSE_RING if not i.is_empty() and i.play == "collapse" and not i.holding else 1.0


## Anti-turtle: whether a brute or guard may break `target`'s guard now.
static func wants_guard_break(me: Enemy, dist: float, reach: float) -> bool:
	if me.boss_rank != "" or me.target == null or not ("guard_held" in me.target):
		return false
	return float(me.target.guard_held) > Tuning.GUARD_HOLD and dist < reach + 0.8
