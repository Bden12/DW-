class_name LinkPlay
extends RefCounted
## Step 724 (docs/PLAN-armor-links.md): the armor links in a fight, one for each player. The worn core's signature goes off (`signature`),
## the worn board answers. Numbers and words: ArmorLinks, Tuning.ARMOR_LINK.
## Step 732: a BLOW is one swing that lands, one pull of a trigger (however many pellets), one bolt or volley of a wand, or one cast, however many
## enemies it strikes. PlayerController brackets it with `begin` and `over`; `struck` notes what it hit in between. Echoes are outside, so they never count.

var pc: PlayerController
var loads := 0      ## Siege: signatures waiting for the next charged blow (0 .. LINK_PARRY)
var kept := 0.0    ## Siege: the share of a charge a raised guard saved
var resume := false   ## Siege: attack was held as the guard went up, so the charge goes on by itself after it
var blow_load := 0 ## the load the charged blow now in the air took with it
var bolt := {}     ## a wand's bolt (or its whole volley) landing now; empty otherwise
var _answer_cd := 0.0
var _guard_cd := 0.0
var blows := 0         ## Storm, Gloam: blows landed since the last one that went off
var dealt := 0.0       ## .. and what they dealt, all enemies together
var _linger: Array = []   ## Cinder, Gloam: [enemy, damage left, damage a second]
var _linger_t := 0.0
var ready := 0         ## Catalyst: signatures waiting for a reaction (0 .. LINK_PARRY)
var _boost := 0.0      ## Catalyst: what a reaction put on your next blow, shot or spell
var _boost_until := 0.0
var _boost_now := 0.0  ## the same, taken by the blow landing now
var _sage_cd := 0.0
var _hits: Array = []  ## [enemy, damage] of the blow landing now
var _open := false


func _init(p: PlayerController) -> void:
	pc = p


func reset() -> void:
	loads = 0
	kept = 0.0
	resume = false
	blow_load = 0
	blows = 0
	dealt = 0.0
	_linger.clear()
	ready = 0
	_boost = 0.0
	_boost_now = 0.0
	_hits.clear()


func tick(delta: float) -> void:
	_answer_cd = maxf(_answer_cd - delta, 0.0)
	_guard_cd = maxf(_guard_cd - delta, 0.0)
	_sage_cd = maxf(_sage_cd - delta, 0.0)
	if not _linger.is_empty():
		_tick_linger(delta)


## The worn piece of `family`, or null.
func worn(family: String) -> GearItem:
	if pc.progress == null or pc.progress.equipment == null:
		return null
	for g: GearItem in [pc.progress.equipment.core, pc.progress.equipment.board]:
		if g != null and g.armor.family == family:
			return g
	return null


# --- The cores ------------------------------------------------------------------------

func guarded(attacker: Combatant = null) -> void:
	if _guard_cd <= 0.0 and worn("Bark Plate") != null:
		_guard_cd = Tuning.LINK_CD
		_bark(1, attacker)


func parried(attacker: Combatant = null) -> void:
	if worn("Bark Plate") != null:
		_bark(int(Tuning.LINK_PARRY), attacker)
	elif worn("Tide Mail") != null:
		_tide(pc.global_position if pc.is_inside_tree() else Vector3.ZERO, int(Tuning.LINK_PARRY), attacker)


func _bark(times: int, attacker: Combatant = null) -> void:
	add_ward(ArmorLinks.value(worn("Bark Plate"), "v") * times)
	signature(times, [attacker])


## A charged blow has landed and spent what it had.
func charged_landed() -> void:
	if worn("Bloodrust Cage") != null:
		signature(1, _last.map(func(h): return h[0]))

var _blow_no := 0
var _last: Array = []  ## what the newest blow hit, as `_hits`


func begin() -> void:
	_hits = []
	_last = _hits
	_blow_no += 1
	_open = true
	_boost_now = 0.0


func struck(enemy: Combatant, result: Dictionary) -> void:
	if _open and not result.get("blocked", false):
		_hits.append([enemy, float(result.damage)])


## The blow is over. `pull`: the shot or wand throw it belongs to (each round and bolt ends by itself, but they are one blow); empty up close.
func over(heavy: bool, charged: bool, pull: Dictionary = {}) -> void:
	_open = false
	_boost_now = 0.0
	var hits := _hits
	_hits = []
	if hits.is_empty():
		return
	if not pull.is_empty() and pc.weapon != null and pull.has("seen"):   # sized by the shot, not by one pellet of it (as BuildEvents.nova)
		for h in hits:
			h[1] *= maxi(pc.weapon.pellets, 1)
	if worn("Cinder Coat") != null and heavy:
		if not pull.get("signed", false):
			signature(1, hits.map(func(h): return h[0]))
		_burn(hits)
	if not pull.get("signed", false):
		_count(hits)
	if not pull.is_empty():
		pull["signed"] = true


## A cast's first hit counts as one blow, whatever else it strikes. A Sage Board lets one set off the core's signature, every few seconds.
func spell_hit(enemy: Combatant, damage: float, cast: int) -> void:
	if worn("Sage Board") != null and _sage_cd <= 0.0 and enemy != null and not enemy.is_dead():
		_sage_cd = ArmorLinks.num("Sage Board", "cd")
		_last_cast = cast
		_by_spell(enemy, damage)
		return
	if cast != _last_cast:
		_last_cast = cast
		_count([[enemy, damage]])
	else:
		dealt += damage

var _last_cast := -1


## The core's signature, set off by a spell on `enemy`. The Tide gathers round it, not round you; the Cage asks no blood for it.
func _by_spell(enemy: Combatant, damage: float) -> void:
	var hits := [[enemy, damage]]
	var core: GearItem = pc.progress.equipment.core
	match core.armor.family if core != null else "":
		"Bark Plate":
			_bark(1, enemy)
		"Tide Mail":
			_tide(enemy.global_position, 1)
		"Cinder Coat":
			signature(1, [enemy])
			_burn(hits)
		"Storm Harness":
			signature(1, [enemy])
			_storm(hits, damage * ArmorLinks.num(core.armor.family, "every"))   # as if five like it had landed
		"Gloam Shroud":
			signature(1, [enemy])
			_poison(hits, damage * ArmorLinks.num(core.armor.family, "every"))
		"Bloodrust Cage":
			signature(1, [enemy])
			_afflict(hits, Enums.Status.BLEED, ArmorLinks.value(core, "bleed"))


## Storm and Gloam: every few blows. Sized by all of them together, so it never matters whether the last was a jab or a charged blow.
func _count(hits: Array) -> void:
	var fam := "Storm Harness" if worn("Storm Harness") != null else "Gloam Shroud"
	if worn(fam) == null:
		return
	blows += 1
	for h in hits:
		dealt += h[1]
	if blows < int(ArmorLinks.num(fam, "every")):
		return
	var sum := dealt
	blows = 0
	dealt = 0.0
	signature(1, hits.map(func(h): return h[0]))
	if fam == "Storm Harness":
		_storm(hits, sum)
	else:
		_poison(hits, sum)


func _burn(hits: Array) -> void:
	var share := ArmorLinks.value(worn("Cinder Coat"), "v")
	if pc.progress.equipment.has_perk(&"kindle"):
		share *= 1.0 + ArmorPerks.value(&"kindle")
	_say(hits, "Seared", Color(1.0, 0.65, 0.3))
	for h in hits:
		_leave(h[0], h[1] * share, ArmorLinks.num("Cinder Coat", "secs"))
	_afflict(hits, Enums.Status.BURN, Tuning.LINK_STATUS)


func _poison(hits: Array, sum: float) -> void:
	_say(hits, "Venom", Color(0.75, 0.95, 0.45))
	for h in hits:
		_leave(h[0], sum * ArmorLinks.value(worn("Gloam Shroud"), "v") / hits.size(), ArmorLinks.num("Gloam Shroud", "secs"))
	_afflict(hits, Enums.Status.POISON, Tuning.LINK_STATUS, true)


## A word on what is not searing (or full of venom) yet, so a new one shows and a renewed one doesn't clutter.
func _say(hits: Array, word: String, colour: Color) -> void:
	for h in hits:
		if is_instance_valid(h[0]) and not h[0].is_dead() and not _linger.any(func(l): return is_same(l[0], h[0])):
			h[0].popup_text(word, colour)


## `damage` on `enemy`, spread over `secs`. Not a status, so a reaction that uses up the Burn or Poison beside it can't take it away.
func _leave(enemy: Combatant, damage: float, secs: float) -> void:
	_linger.append([enemy, damage, damage / secs])


func _tick_linger(delta: float) -> void:
	_linger_t += delta
	if _linger_t < 1.0:
		return
	_linger_t -= 1.0
	var due := {}
	for l in _linger:
		if not is_instance_valid(l[0]) or l[0].is_dead():
			l[1] = 0.0
			continue
		var bite := minf(l[1], l[2])
		l[1] -= bite
		due[l[0]] = due.get(l[0], 0.0) + bite
	_linger = _linger.filter(func(l): return l[1] > 0.01)
	for c in due:   # one number a second, however many blows left some
		Reactions._hit(pc, c, due[c])


## The bolt: it strikes what the blow hit and leaps on to one other, and Shocks both.
func _storm(hits: Array, sum: float) -> void:
	var at: Combatant = hits[0][0]
	var dmg: float = sum * ArmorLinks.value(worn("Storm Harness"), "v")
	if not is_instance_valid(at):
		return
	var next := BuildEvents.nearest_other(pc, at, ArmorLinks.num("Storm Harness", "radius"))
	var from := at.global_position + Vector3(0, 5.0, 0) if at.is_inside_tree() else Vector3.ZERO
	for c: Combatant in [at, next]:
		if c == null or c.is_dead():
			continue
		if pc.is_inside_tree() and c.is_inside_tree():
			var to := c.global_position + Vector3(0, 0.9, 0)
			var knee := from.lerp(to, 0.5) + Vector3(0.7, 0, 0.3)   # a crooked bolt: its shape says lightning
			FinisherFx.streak(pc.get_parent(), from, knee, Color(0.7, 0.9, 1.0), 0.09, 0.25)
			FinisherFx.streak(pc.get_parent(), knee, to, Color(0.7, 0.9, 1.0), 0.09, 0.25)
			from = to
			if c == at:
				Sfx.play("finish_ricochet", to, -9.0, 1.3, true)
		pc.inflict(c, Enums.Status.SHOCK, hits[0][1], false)
		Reactions._hit(pc, c, dmg if c == at else dmg * ArmorLinks.num("Storm Harness", "leap"))


## Tide: what stands round `centre`, and the one you parried wherever it stands, is dragged to it, Chilled and caught: it takes more from you for a while (ArmorLinks.rules_for).
func _tide(centre: Vector3, times: int, attacker: Combatant = null) -> void:
	if not pc.is_inside_tree():
		signature(times)
		return
	var tide := worn("Tide Mail")
	var r := ArmorLinks.num("Tide Mail", "radius")
	var pull := ArmorLinks.num("Tide Mail", "pull")
	var secs := ArmorLinks.num("Tide Mail", "secs")
	if pc.progress.equipment.has_perk(&"undertow"):
		r += ArmorPerks.value(&"undertow", "radius")
		pull += ArmorPerks.value(&"undertow", "pull")
		secs += ArmorPerks.value(&"undertow", "secs")
	pc._show_ring_at(centre, r, Color(0.5, 0.75, 1.0))
	Sfx.play("whoosh_heavy", centre + Vector3(0, 1, 0), -8.0, 0.7, true)
	var held: Array = pc.get_tree().get_nodes_in_group("enemies").filter(func(c): return c is Enemy and not c.is_dead() and (c == attacker or c.global_position.distance_to(centre) <= r + c.hit_radius()))
	signature(times, held)
	for c: Enemy in held:
		if c.boss_rank == "":
			var to := centre - c.global_position
			to.y = 0.0
			c.move_and_collide(to.normalized() * minf(maxf(to.length() - 1.2 - c.hit_radius(), 0.0), pull))
		if not is_caught(c):
			c.popup_text("Caught +%s" % ArmorLinks._pc(ArmorLinks.value(tide, "v")), Color(0.6, 0.85, 1.0))
		c.set_meta(CAUGHT, Reactions.now() + secs)
		pc.inflict(c, Enums.Status.CHILL)


const CAUGHT := &"tide_until"

static func is_caught(c: Combatant) -> bool:
	return c != null and Reactions.now() < float(c.get_meta(CAUGHT, -1.0))


## A weaker status than the blow would give. A reaction it sets off is a whole one: only the damage over time is `share`.
func _afflict(hits: Array, status: Enums.Status, share: float, stack := false) -> void:
	for h in hits:
		if is_instance_valid(h[0]) and not h[0].is_dead():
			pc.inflict(h[0], status, h[1], stack, true, -1.0, share)


# --- The ward ------------------------------------------------------------------------

## The most ward the worn pieces hold, as a share of max HP: each brings its own room.
func ward_cap() -> float:
	var bark := worn("Bark Plate")
	return (ArmorLinks.value(bark, "cap") if bark != null else 0.0) + (ArmorLinks.num("Bulwark Board", "cap") if worn("Bulwark Board") != null else 0.0)


func add_ward(share: float) -> void:
	var cap := pc.max_hp * ward_cap()
	if pc.barrier < cap:   # gain_barrier would cut a bigger ward down to the cap
		pc.gain_barrier(pc.max_hp * share, cap)


# --- The boards -----------------------------------------------------------------------

## The worn core's signature went off on `foes`, before what it does to them; `times` is 2 for a parry. A board answers once every LINK_CD s; a parry
## always counts. Marking is free of that wait: whatever the signature touched is marked.
func signature(times: int, foes: Array = []) -> void:
	pc.build.fire(BuildEvents.SIGNATURE, {"times": times})
	if worn("Longsight Board") != null:
		_mark(foes)
	if _answer_cd > 0.0 and times < 2:
		return
	_answer_cd = Tuning.LINK_CD
	if worn("Bulwark Board") != null:
		add_ward(ArmorLinks.num("Bulwark Board", "v") * times)
	if worn("Siege Board") != null and loads < int(Tuning.LINK_PARRY):
		loads = mini(loads + times, int(Tuning.LINK_PARRY))
		pc.popup_text("Charge %d%%" % roundi(loads * ArmorLinks.num("Siege Board", "fill") * 100), Color(1.0, 0.85, 0.35))
	if worn("Scout Board") != null:
		if not pc.statuses.has(Enums.Status.HASTENED):   # shown as it starts, not on each renewal
			pc.popup_text("Swift: crits up", Color(0.7, 1.0, 0.85))
			ProcFx.surge(pc)
		pc.apply_status(Enums.Status.HASTENED, 0.0, false, ArmorLinks.num("Scout Board", "secs") * times)
	if worn("Catalyst Board") != null and ready < int(Tuning.LINK_PARRY):
		ready = mini(ready + times, int(Tuning.LINK_PARRY))
	if worn("Sage Board") != null:
		var v := maxf(ArmorLinks.value(worn("Sage Board"), "v") * times, float(pc._next_spell.get("Sage Board", {}).get("v", 0.0)))   # a parry's isn't cut down by the next one
		pc.ready_spell("Sage Board", v, ArmorLinks.num("Sage Board", "secs"))


# Longsight

const MARK := &"link_mark"

func _mark(foes: Array) -> void:
	for c in foes:
		if c == null or not is_instance_valid(c) or c.is_dead():
			continue
		if Reactions.now() >= float(c.get_meta(MARK, -1.0)):
			c.popup_text("> Marked <", Color(1.0, 0.85, 0.35))
		c.set_meta(MARK, Reactions.now() + ArmorLinks.num("Longsight Board", "secs"))


## A shot (a wand's bolt is one) at a marked enemy. Every pellet of a pull agrees: what counts is the mark it had as the first one landed.
func _shot_bonus(enemy: Combatant, pull: Dictionary) -> float:
	var board := worn("Longsight Board")
	if board == null or pull.is_empty() or enemy == null or pull.has("wave"):
		return 0.0
	var seen: Dictionary = pull.get_or_add("marks", {})
	var id := enemy.get_instance_id()
	if not seen.has(id):
		seen[id] = Reactions.now() < float(enemy.get_meta(MARK, -1.0))
	return ArmorLinks.value(board, "v") if seen[id] else 0.0


# Catalyst

## A reaction you set off: it turns one waiting signature into a harder next blow.
func reacted() -> void:
	var board := worn("Catalyst Board")
	if board == null or ready <= 0:
		return
	ready -= 1
	_boost = ArmorLinks.value(board, "v")
	_boost_until = Reactions.now() + ArmorLinks.num("Catalyst Board", "secs")
	ProcFx.surge(pc)
	pc.popup_text("Next blow +%d%%" % roundi(_boost * 100), Color(0.8, 1.0, 0.5))


## The boost, used up by asking (0 = none).
func take_boost() -> float:
	if _boost <= 0.0 or Reactions.now() > _boost_until:
		_boost = 0.0
		return 0.0
	var v := _boost
	_boost = 0.0
	if pc.is_inside_tree():
		ImpactFx.burst(pc.get_parent(), pc.global_position + Vector3(0, 1.0, 0), pc.forward(), Color(0.8, 1.0, 0.5), 10)
	return v


## All one blow strikes gets the same boost; one set off while it lands is for the next. Nothing outside a blow (an echo) takes it.
func _boost_for(pull: Dictionary) -> float:
	if not _open:
		return 0.0
	if not pull.is_empty():
		if not pull.has("boost"):
			pull["boost"] = take_boost()
		return pull.boost
	if _asked != _blow_no:
		_asked = _blow_no
		_boost_now = take_boost()
	return _boost_now

var _asked := -1


## The share of max HP Bulwark would spend of the ward now.
func _spendable() -> float:
	return minf(pc.barrier / maxf(pc.max_hp, 1.0), ArmorLinks.num("Bulwark Board", "spend")) if worn("Bulwark Board") != null else 0.0


## What the links add to a weapon blow (a share, beside the trees'). All a blow strikes gets the same: a shot and a wand's volley remember
## theirs in `pull`, any other blow spends once it is over (`spent`).
func blow_bonus(heavy: bool, charged: bool, pull: Dictionary, enemy: Combatant = null) -> float:
	return _shot_bonus(enemy, pull) + _boost_for(pull) + _heavy_bonus(heavy, charged, pull)


func _heavy_bonus(heavy: bool, charged: bool, pull: Dictionary) -> float:
	if not heavy:
		return 0.0
	if pull.has("link"):
		return pull.link
	var v := 0.0
	var ward := _spendable()
	if ward > 0.0:
		v += ward * ArmorLinks.value(worn("Bulwark Board"), "per")
	var siege := worn("Siege Board")
	if charged and siege != null:
		v += int(pull.get("load", blow_load)) * ArmorLinks.value(siege, "v")
	if not pull.is_empty():
		pull["link"] = v
		spent()
	return v


## A finisher or charged blow landed: Bulwark's ward is used up.
func spent() -> void:
	var ward := _spendable()
	if ward <= 0.0:
		return
	pc.spend_ward(ward * pc.max_hp)
	pc.popup_text("Ward spent +%d%%" % roundi(ward * ArmorLinks.value(worn("Bulwark Board"), "per") * 100), Color(0.6, 0.85, 1.0))
	if pc.is_inside_tree():
		ImpactFx.burst(pc.get_parent(), pc.global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(0.6, 0.85, 1.0), 12)


# --- Siege: the charge ----------------------------------------------------------------

func _filled() -> float:
	return loads * ArmorLinks.num("Siege Board", "fill")


## How full a charge starts on a fresh press. Never so full that a tap becomes a charged blow.
func start() -> float:
	return minf(_filled() + kept, Tuning.LINK_START_MAX) if worn("Siege Board") != null else 0.0


## The guard went up on a charge `share` full.
func keep(share: float) -> void:
	if worn("Siege Board") == null:
		return
	kept = clampf(share - _filled(), 0.0, 1.0)
	resume = true


## The guard is down and attack was held all along: how full the charge goes on.
func resumed() -> float:
	resume = false
	return minf(_filled() + kept, 1.0) if worn("Siege Board") != null else 0.0


## A charge was let go.
func launch() -> void:
	blow_load = loads if worn("Siege Board") != null else 0
	loads = 0
	kept = 0.0
	if blow_load > 0:
		pc.popup_text("Siege +%d%%" % roundi(blow_load * ArmorLinks.value(worn("Siege Board"), "v") * 100), Color(1.0, 0.85, 0.35))
