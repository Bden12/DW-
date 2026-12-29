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
##   Jobs       who has no slot blocks your open side, lands a shot beside you or raises a fence, and
##              always leaves a way out (step 566)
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
	KindJob.note_fall(fallen)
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
	hit_rng.seed = Sim.roll()   # never an instance id: it changes from run to run (step 603)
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
	_jobs.clear()
	KindJob.clear()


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


# --- Jobs for waiting enemies (step 566) --------------------------------------------------
## An enemy that waits for a slot does something that shapes the fight instead of standing on you:
##   block  stands in the widest empty side round you, so a crowd spreads out instead of stacking
##   herd   a shooter lands a shot beside you, on the side away from whoever attacks next
##   fence  a zoner raises a ZoneFence FENCE_DIST m off
## Handed out here, by `pack_roles`, every JOB_EVERY s per player. Nobody has one in a boss fight or a siege, while a pack play or
## a squad order runs, or on a lane. The jobs always leave WAY_OUT degrees round you free in one piece: checked before one is given
## and on every look after; when an ordinary attack takes that room, blockers step away first, then a fence falls.
## A blocker keeps asking for its slot all the while (Enemy._wait_turn), so a job never costs it its place in the queue.

const BLOCK_ROLES := ["flanker", "brute", "striker"]
const BLOCK_PATTERNS := ["skirmish", "brute", "guard"]
## Half the width a blocker closes, and how far out something still counts as in your way.
const BLOCK_HALF := 1.0
const WAY_REACH := 7.5
## target id -> {next, who: {enemy id -> {angle, until}}, herd, fence}
static var _jobs := {}
## How often each job was taken (tools/parry_audit.gd).
## `kind`: how often each job of a kind's own was begun (step 580); cut: ended by its enemy's turn; spoiled: caught out.
static var job_count := {"block": 0, "herd": 0, "fence": 0, "kind": {}, "cut": 0, "spoiled": 0, "helped": 0, "push": 0, "hurt": 0, "stopped": 0}
## Tests and tools: the jobs of a kind's own alone.
static var kind_jobs_on := true
## Tools: false turns every job off, to measure a crowd without them.
static var jobs_on := true


static func bearing(v: Vector3) -> float:
	return atan2(v.z, v.x)


static func toward(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))


## The arc [bearing, half width] (radians) that something `half` m wide each way at `at` closes, seen from `from`.
static func arc_of(from: Vector3, at: Vector3, half: float) -> Array:
	return [bearing(at - from), asin(clampf(half / maxf(_flat(at - from), 0.01), 0.0, 1.0))]


## The same for a straight line on the ground.
static func arc_of_line(from: Vector3, a: Vector3, b: Vector3) -> Array:
	var t := bearing(a - from)
	var turn := wrapf(bearing(b - from) - t, -PI, PI)
	return [t + turn * 0.5, absf(turn) * 0.5]


## The widest free stretch round a point with these arcs closed: [its width, its middle's bearing], in radians.
static func widest_gap(arcs: Array) -> Array:
	if arcs.is_empty():
		return [TAU, 0.0]
	var spans: Array = arcs.map(func(a):
		var s := fposmod(a[0] - a[1], TAU)
		return [s, s + a[1] * 2.0])
	spans.sort_custom(func(a, b): return a[0] < b[0])
	var reach := -INF
	for s in spans:
		reach = maxf(reach, s[1] - TAU)
	var best := [0.0, 0.0]
	for s in spans:
		if s[0] - reach > best[0]:
			best = [s[0] - reach, reach + (s[0] - reach) * 0.5]
		reach = maxf(reach, s[1])
	return best


static func leaves_way_out(arcs: Array) -> bool:
	return widest_gap(arcs)[0] >= deg_to_rad(Tuning.WAY_OUT)


## What lies round `pc` besides blockers: fences, red shapes, debuff fields and an Aurorawing's curtains. One that already covers the player isn't in the
## way: they step out of it on whichever side is free.
static func obstacles(pc: PlayerController) -> Array:
	var out: Array = []
	if not pc.is_inside_tree():
		return out
	var at := pc.global_position
	for f in ZoneFence.live(pc.get_tree()):
		if minf(_flat(f.a - at), minf(_flat(f.b - at), _flat(f.middle() - at))) < WAY_REACH:
			out.append(arc_of_line(at, f.a, f.b))
	for l in lines(pc.get_tree()):
		var off := _flat(Geometry3D.get_closest_point_to_segment(Vector3(at.x, 0, at.z), l[0], l[1]) - at)
		if off > l[2] + pc.telegraph_margin() and off < WAY_REACH:
			out.append(arc_of_line(at, l[0], l[1]))
	for c in circles(pc.get_tree()):
		var d := _flat(c[0] - at)
		if d > c[1] + pc.telegraph_margin() and d < WAY_REACH + c[1]:
			out.append(arc_of(at, c[0], c[1]))
	for j in laid(pc):
		if _flat(j.global_position - at) > j.radius:
			out.append(arc_of(at, j.global_position, j.radius))
	return out


static func _is_red(t: Node) -> bool:
	return t is AttackTelegraph and not t.is_queued_for_deletion() and t.color.is_equal_approx(SignalPalette.map_signal(AttackTelegraph.DANGER))


## Every live red line (a fence's own warning is its fence) and curtain, on the ground: [from, to, half its width].
static func lines(tree: SceneTree) -> Array:
	var out: Array = []
	for t in tree.get_nodes_in_group(AttackTelegraph.GROUP):
		if _is_red(t) and t.shape == AttackTelegraph.Shape.LINE and not t.has_meta(&"fence"):
			out.append(_strip(t.global_position, t.direction, t.length, t.width))
	for c in tree.get_nodes_in_group(AuroraCurtain.GROUP):
		if c.is_live():
			out.append(_strip(c.start, c.dir, c.length, c.width))
	return out


static func _strip(from: Vector3, dir: Vector3, length: float, width: float) -> Array:
	var a := Vector3(from.x, 0, from.z)
	return [a, a + dir * length, width * 0.5]


## Every live red circle and debuff field: [centre, radius].
static func circles(tree: SceneTree) -> Array:
	var out: Array = []
	for t in tree.get_nodes_in_group(AttackTelegraph.GROUP):
		if _is_red(t) and t.shape == AttackTelegraph.Shape.CIRCLE:
			out.append([t.global_position, t.radius])
	for f in FieldEffect.live_fields(tree):
		if not f.is_buff():
			out.append([f.global_position, f.radius])
	return out


## The job `me` has now ({} for none): {angle}, the bearing from its target it blocks.
static func job_of(me: Enemy) -> Dictionary:
	if me.target == null or not is_instance_valid(me.target):
		return {}
	return _jobs.get(me.target.get_instance_id(), {}).get("who", {}).get(me.get_instance_id(), {})


## Called by every enemy on the move, like tick(): the first one after the timer looks for the whole crowd on its target.
static func tick_jobs(me: Enemy, now: float) -> void:
	var pc := me.target as PlayerController
	if pc == null or not jobs_on or not me.is_inside_tree():
		return
	var id := pc.get_instance_id()
	if not _jobs.has(id):
		_jobs[id] = {"next": now, "who": {}, "herd": now + me.rng.randf_range(2.0, 4.0), "fence": now + me.rng.randf_range(3.0, 6.0)}
	var st: Dictionary = _jobs[id]
	if now >= st.get("mind", 0.0):   # an attack may close the last side between two looks
		st["mind"] = now + Tuning.WAY_EVERY
		_mind_way_out(st, pc)
	if now < st.next:
		return
	st.next = now + Tuning.JOB_EVERY
	var crowd := crowd_on(pc)
	if crowd.any(func(e): return e.boss_rank != "") or siege_runs(pc):
		st.who = {}
		for f in ZoneFence.on(pc):
			f.drop()
		_end_kind_jobs(crowd)
		return
	var play: Dictionary = _packs.get(id, {})
	if crowd.size() < Tuning.JOB_CROWD or not play.is_empty() and str(play.play) != "" and now < float(play.until):
		st.who = {}
		_end_kind_jobs(crowd)
		return
	_give_blocks(st, crowd, pc, now)
	if now >= float(st.get("kind", 0.0)) and kind_jobs_on and KindJob.give(crowd, st, pc, now, me.rng):
		st["kind"] = now + me.rng.randf_range(Tuning.KIND_JOB_GAP[0], Tuning.KIND_JOB_GAP[1])
	if now >= st.herd:
		st.herd = now + (me.rng.randf_range(Tuning.HERD_CD[0], Tuning.HERD_CD[1]) if _give_herd(crowd, st, pc, me.rng) else 0.5)
	if now >= st.fence:
		st.fence = now + (me.rng.randf_range(Tuning.FENCE_CD[0], Tuning.FENCE_CD[1]) if _give_fence(crowd, st, pc) else 1.0)


static func _end_kind_jobs(crowd: Array) -> void:
	for e in crowd:
		e.end_job()


## No blow lands on `target` within `secs` (a job leans on it only then).
static func quiet(target: Object, secs: float) -> bool:
	for b in _booked.get(target.get_instance_id(), []):
		for h in b.hits:
			if h[1] > _clock - 0.15 and h[0] < _clock + secs:
				return false
	return true


## Slow or painful ground a job left near `pc` (step 580), oldest first.
static func laid(pc: PlayerController) -> Array:
	return JobGround.all(pc.get_tree()).filter(func(j): return j.in_the_way() and _flat(j.global_position - pc.global_position) < WAY_REACH)


## Everyone awake who fights `pc`, squads and bosses included.
static func crowd_on(pc: PlayerController) -> Array:
	return pc.get_tree().get_nodes_in_group("enemies").filter(func(n):
		var e := n as Enemy
		return e != null and not e.is_dead() and not e._dormant() and e.target == pc \
			and _flat(e.global_position - pc.global_position) < (Tuning.PLAY_RANGE if e.boss_rank == "" else 40.0))


static func siege_runs(pc: PlayerController) -> bool:
	return pc.get_tree().get_nodes_in_group("gate_siege").any(func(s): return s.active())


## Free for a job of any sort.
static func _idle(e: Enemy) -> bool:
	return e._state == Enemy.State.MOVE and e._books() and e.lane == null and e.role != "commander" and e.title == "" \
		and not e.rampager and not (e.squad != null and e.squad.order != "") and not e._returning


static func can_block(e: Enemy) -> bool:
	return _idle(e) and e.profile.get("pattern", "") in BLOCK_PATTERNS \
		and (e.profile.get("pack_roles", []) as Array).any(func(r): return r in BLOCK_ROLES) \
		and e.want_rank("melee") >= 0 and not EnemyProfiles.has_token(e.target, e, "melee")


## A shooter or a zoner between two shots of its own: it has no slot, and none of its own shots is due.
static func _between_shots(e: Enemy, what: String) -> bool:
	return _idle(e) and what in e.profile.get("pack_roles", []) and not e.buried and not EnemyProfiles.has_token(e.target, e, "ranged") \
		and not EnemyProfiles.has_token(e.target, e, "special") and (e._bolt_cd > 0.4 or not e.profile.has("bolt_cd") or e.want_rank("ranged") >= 0) \
		and _flat(e.global_position - e.target.global_position) < 13.0 and e._clear_line(e.target)


static func _block_arc(at: Vector3, angle: float, e: Enemy) -> Array:
	return arc_of(at, at + toward(angle) * e.wait_ring(), BLOCK_HALF)


## The arcs of the blockers: where they are going, and where they stand if they are close.
static func _blocked(st: Dictionary, pc: PlayerController) -> Array:
	var out: Array = []
	for id in st.who:
		var e := instance_from_id(id) as Enemy
		if e == null:
			continue
		out.append(_block_arc(pc.global_position, st.who[id].angle, e))
		if _flat(e.global_position - pc.global_position) < WAY_REACH:
			out.append(arc_of(pc.global_position, e.global_position, BLOCK_HALF))
	return out


## The way out, on every look: blockers go first (the last one given), then the oldest fence.
static func _mind_way_out(st: Dictionary, pc: PlayerController) -> void:
	var ground := laid(pc)
	if st.who.is_empty() and ground.is_empty() and ZoneFence.on(pc).is_empty():
		return
	for id in st.who.keys():
		var e = instance_from_id(id) if is_instance_id_valid(id) else null
		if e == null or not is_instance_valid(e) or not can_block(e):
			st.who.erase(id)
	while not leaves_way_out(obstacles(pc) + _blocked(st, pc)):
		if not st.who.is_empty():
			st.who.erase(st.who.keys().back())
			continue
		if not ground.is_empty():
			ground.pop_front().drop()
			continue
		var up := ZoneFence.on(pc)
		if up.is_empty():
			return   # the attacks alone close it: no job adds to that
		up[0].drop()


static func _give_blocks(st: Dictionary, crowd: Array, pc: PlayerController, now: float) -> void:
	var at := pc.global_position
	for id in st.who.keys():
		if now > st.who[id].until:
			st.who.erase(id)
	var waiting: Array = crowd.filter(func(e): return can_block(e) and not st.who.has(e.get_instance_id()))
	while st.who.size() < Tuning.JOB_BLOCKERS and not waiting.is_empty():
		var best: Enemy = null
		var where := 0.0
		var far := INF
		for e in waiting:   # who has the shortest way to the widest side the others leave empty
			var side := widest_gap(_sides(st, crowd, at, e))
			var d := _flat(at + toward(side[1]) * e.wait_ring() - e.global_position)
			if side[0] >= deg_to_rad(Tuning.WAY_OUT) and d < far:
				best = e
				where = side[1]
				far = d
		if best == null:
			return
		waiting.erase(best)
		if not leaves_way_out(obstacles(pc) + _blocked(st, pc) + [_block_arc(at, where, best), arc_of(at, best.global_position, BLOCK_HALF)]) \
				or not best._wall_ahead(at, toward(where), best.wait_ring()).is_empty():
			continue
		st.who[best.get_instance_id()] = {"angle": where, "until": now + Tuning.JOB_KEEP}
		job_count.block += 1


## The sides the rest of the crowd holds (a blocker: the side it is going to).
static func _sides(st: Dictionary, crowd: Array, at: Vector3, but: Enemy) -> Array:
	var out: Array = []
	for e in crowd:
		if e == but or _flat(e.global_position - at) > WAY_REACH:
			continue
		var job: Dictionary = st.who.get(e.get_instance_id(), {})
		out.append(arc_of(at, e.global_position, BLOCK_HALF) if job.is_empty() else _block_arc(at, job.angle, e))
	return out


## Who attacks `pc` next: the first contact booked, else whoever holds a slot, else the nearest.
static func attacker(crowd: Array, pc: PlayerController) -> Enemy:
	var first := INF
	var out: Enemy = null
	for b in _booked.get(pc.get_instance_id(), []):
		var e := b.who.get_ref() as Enemy
		if e != null and not e.is_dead() and not b.hits.is_empty() and b.hits[0][0] >= _clock and b.hits[0][0] < first:
			first = b.hits[0][0]
			out = e
	if out != null:
		return out
	for e in crowd:
		var d := _flat(e.global_position - pc.global_position) + (0.0 if EnemyProfiles.has_token(pc, e, "melee") else 100.0)
		if d < first:
			first = d
			out = e
	return out


## Where a herding shot may land round `at`, or Vector3.INF. `away`: the bearing away from the attacker.
static func herd_spot(pc: PlayerController, away: float, taken: Array) -> Vector3:
	var out := Tuning.HERD_CLEAR + Tuning.HERD_RADIUS + pc.telegraph_margin()
	for turn in [0.0, 0.5, -0.5, 0.9, -0.9]:
		var spot := pc.global_position + toward(away + turn) * out
		if circles(pc.get_tree()).all(func(c): return _flat(c[0] - spot) >= c[1] + Tuning.HERD_RADIUS + Tuning.HERD_CLEAR) \
				and leaves_way_out(taken + [arc_of(pc.global_position, spot, Tuning.HERD_RADIUS)]) \
				and ZoneFence.on_floor(pc, pc.global_position, [spot]):
			return spot
	return Vector3.INF


static func _give_herd(crowd: Array, st: Dictionary, pc: PlayerController, rng: RandomNumberGenerator) -> bool:
	var next := attacker(crowd, pc)
	var free: Array = crowd.filter(func(e): return e != next and _between_shots(e, "herder"))
	# Real attacks come first: a shot that shapes the fight never takes the room of one that has waited long.
	if free.is_empty() or next == null or crowd.any(func(e): return e.want_rank("special") == 2):
		return false
	var spot := herd_spot(pc, bearing(pc.global_position - next.global_position), obstacles(pc) + _blocked(st, pc))
	if spot == Vector3.INF:
		return false
	return free[rng.randi_range(0, free.size() - 1)].herd_shot(spot)


static func _give_fence(crowd: Array, st: Dictionary, pc: PlayerController) -> bool:
	var free: Array = crowd.filter(func(e): return _between_shots(e, "zoner"))
	if free.is_empty() or ZoneFence.on(pc).size() >= Tuning.FENCE_MAX[clampi(free[0].mode, 0, 3)]:
		return false
	var side: float = widest_gap(_sides(st, crowd, pc.global_position, null))[1]
	var line := ZoneFence.spot_for(pc, side, obstacles(pc) + _blocked(st, pc))
	if line.is_empty():
		return false
	free.sort_custom(func(a, b): return _flat(a.global_position - pc.global_position) < _flat(b.global_position - pc.global_position))
	free[0].raise_fence(line)
	job_count.fence += 1
	return true
