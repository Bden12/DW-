class_name Bounty
extends RefCounted
## The Bounty Elite (GDD 09 Field events, step 72): an opt-in contract. A bounty post by the portal
## home offers three tiers; the quarry is a named Elite that roams like the hunt's, and while it
## lives it GROWS: every GROW_EVERY seconds it gains the next trait (named on its plate, with a
## countdown) up to MAX_TRAITS, and pays more for each. Waiting is never a tax: you choose to
## strike while it is weak, or let it grow for the bigger pay. Once per trip, never on a hunt trip.

const MAX_TRAITS := 3
const GROW_EVERY := 60.0
const WARN_AT := 10.0
## Reward multiplier on the Elite's own rewards, by traits carried now.
const PAY := [1.0, 1.5, 2.0, 3.0]
## Committing to every trait up front pays a little more than growing into it.
const MYTHIC_BONUS := 1.25
const SHARDS_BASE := 40
const SHARDS_PER_TRAIT := 25
const POST_FROM := 4.5

## [id, name, description, traits it starts with]
const TIERS := [
	{"id": "patient", "text": "Patient", "start": 1,
		"desc": "Starts with 1 trait and grows to 3 in 2 minutes. Pay rises with each."},
	{"id": "hardened", "text": "Hardened", "start": 2,
		"desc": "Starts with 2 traits and gets its third in 1 minute."},
	{"id": "mythic", "text": "Mythic", "start": 3,
		"desc": "Already has all 3 traits. Does not grow. Pays %d%% more." % int((MYTHIC_BONUS - 1.0) * 100.0)},
]

var field: FieldArea
var target: Enemy
var tier := ""
var queue: Array = []        ## traits it has yet to gain, in order
var next_in := 0.0
var base_reward := 1.0
var bonus := 1.0
var warned := false
var shard: AetherBloom
var done := false


static func tier_of(id: String) -> Dictionary:
	for t in TIERS:
		if t.id == id:
			return t
	return TIERS[0]


## Pay multiplier for `n` traits.
static func pay_for(n: int, mythic: bool = false) -> float:
	return PAY[clampi(n, 0, MAX_TRAITS)] * (MYTHIC_BONUS if mythic else 1.0)


static func shards_for(n: int) -> int:
	return SHARDS_BASE + SHARDS_PER_TRAIT * n


func accept(f: FieldArea, id: String) -> Enemy:
	field = f
	tier = id
	var def := tier_of(id)
	target = f.spawn_quarry(Enums.Variant.ELITE, 1.0)
	if target == null:
		return null
	# The Elite's own rolled trait counts as the first; the rest are shuffled behind it.
	var order: Array = target.traits.duplicate()
	var pool: Array = EliteTraits.Trait.values()
	pool.erase(order[0])
	while not pool.is_empty():
		order.append(pool.pop_at(f.rng.randi() % pool.size()))
	base_reward = target.reward_mult
	bonus = MYTHIC_BONUS if id == "mythic" else 1.0
	for i in range(1, def.start):
		target.gain_trait(order[i])
		target.refresh_plate()
	queue = order.slice(def.start, MAX_TRAITS)
	next_in = GROW_EVERY
	_pay()
	_note()
	target.died.connect(func(_w): _down())
	f.field_event.emit(&"bounty",
		"Bounty taken: %s. %s" % [target.title, "It is not growing." if queue.is_empty()
			else "It gains %s in %d s." % [EliteTraits.NAMES[queue[0]], int(next_in)]],
		target.position)
	return target


func _pay() -> void:
	target.reward_mult = base_reward * pay_for(target.traits.size()) * bonus


func _note() -> void:
	if target == null:
		return
	if queue.is_empty():
		target.plate_note = "Bounty · full strength"
	else:
		target.plate_note = "Bounty · next: %s in %d:%02d" % [EliteTraits.NAMES[queue[0]],
			floori(next_in / 60.0), int(ceil(next_in)) % 60]
	target.refresh_plate()


func tick(delta: float) -> void:
	if done or target == null or target.is_dead() or queue.is_empty():
		return
	next_in -= delta
	if next_in <= WARN_AT and not warned:
		warned = true
		field.field_event.emit(&"bounty_warn", "%s is about to turn %s." % [target.title,
			EliteTraits.NAMES[queue[0]]], target.position)
	if next_in <= 0.0:
		var t: int = queue.pop_front()
		target.gain_trait(t)
		target.refresh_plate()
		_pay()
		next_in = GROW_EVERY
		warned = false
		field.field_event.emit(&"bounty_grow", "%s turns %s! Its bounty is worth more now." % [
			target.title, EliteTraits.NAMES[t]], target.position)
	_note()


func _down() -> void:
	if done:
		return
	done = true
	var at := target.global_position if target.is_inside_tree() else target.position
	at.y = 0.0
	var b := field._bloom(at, shards_for(target.traits.size()))
	field.blooms.erase(b)
	shard = b
	var traits := target.traits.size()   # step 720: the grown one gives the better piece
	FieldEventKit._reward_chest(field, {"at": at}, field.settle(at + Vector3(1.8, 0, 0.8), at), "event_rich" if traits >= 2 else "event")
	field.field_event.emit(&"bounty_done", "Bounty claimed: %s (%d traits). Its heart-shard lies where it fell." % [
		target.title, target.traits.size()], at)
