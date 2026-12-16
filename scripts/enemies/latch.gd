class_name Latch
extends RefCounted
## Latching (step 127, GDD 08): a Leechling clings to a host and drains it until it is shaken off.
## The rules live here so any host can be latched onto, not only a player: the siege's Leechling
## columns will latch onto wards (GDD 19) with the same calls.
##
## A host is any Node3D that answers:
##   latch_drain(amount: float, source: Node) -> float   take the drain, return what it cost
##   is_dead() -> bool                                    (or latch_alive() -> bool)
## and may answer:
##   latch_anchor(slot: int) -> Vector3                    where slot i of its leeches sits
##   apply_terrain(mult: float)                            a drag on its walking (players do)
##
## Fair with a crowd (the advisor's rules, step 127):
##   - at most MAX leeches on one host; the rest wait;
##   - the drain falls off per slot (DRAIN_MULT), so three latched cost 1.75 × one;
##   - the drag on a player's walking is light and floors at SLOW_FLOOR (never rooted);
##   - shaking is counted per player attack (hit or miss), the same SHAKE_HITS for every leech
##     however many are latched, and one attack shakes them all.

const MAX := 3
const DRAIN_MULT := [1.0, 0.5, 0.25]
const SLOW_EACH := 0.08
const SLOW_FLOOR := 0.75
## Latched leeches sit on the host's back and shoulders, outside the arc of its blows.
const SLOTS := [Vector3(0.0, 1.25, 0.32), Vector3(-0.34, 1.35, 0.12), Vector3(0.34, 1.35, 0.12)]
const META := &"latched"


## The leeches clinging to `host`, oldest first (dead or freed ones dropped).
static func on(host: Object) -> Array:
	if host == null or not is_instance_valid(host):
		return []
	var list: Array = host.get_meta(META, [])
	var live := list.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	if live.size() != list.size():
		host.set_meta(META, live)
	return live


static func count(host: Object) -> int:
	return on(host).size()


static func has_room(host: Object) -> bool:
	return count(host) < MAX


## A host that can still be latched onto.
static func valid_host(host: Object) -> bool:
	if host == null or not is_instance_valid(host) or not host.has_method("latch_drain"):
		return false
	if host.has_method("latch_alive"):
		return host.latch_alive()
	return not (host.has_method("is_dead") and host.is_dead())


## Seats `leech` on `host`: its slot (0..MAX-1), or -1 when the host is full or not latchable.
static func attach(leech: Object, host: Object) -> int:
	if not valid_host(host) or not has_room(host):
		return -1
	var list := on(host)
	if leech in list:
		return list.find(leech)
	list.append(leech)
	host.set_meta(META, list)
	return list.size() - 1


## Frees `leech`'s seat; the ones behind it move up a slot (their drain share with them).
static func detach(leech: Object, host: Object) -> void:
	if host == null or not is_instance_valid(host):
		return
	var list: Array = host.get_meta(META, [])
	list.erase(leech)
	host.set_meta(META, list)


static func slot_of(leech: Object, host: Object) -> int:
	return on(host).find(leech)


## Where seat `slot` is: the host's own answer, or a spot on its back and shoulders.
static func anchor(host: Node3D, slot: int) -> Vector3:
	if host.has_method("latch_anchor"):
		return host.latch_anchor(slot)
	var s: Vector3 = SLOTS[clampi(slot, 0, SLOTS.size() - 1)]
	return host.global_position + host.global_transform.basis * s


## What seat `slot` pays out of a leech's full drain.
static func drain_share(slot: int) -> float:
	return float(DRAIN_MULT[clampi(slot, 0, DRAIN_MULT.size() - 1)])


## The drag on a player's walking with `n` leeches on it.
static func slow(n: int) -> float:
	return maxf(1.0 - SLOW_EACH * n, SLOW_FLOOR)


## The host attacked: each attack takes `points` (1; 2 for a finisher or a charged blow) off every
## leech on it, and the ones that run out are thrown off. Returns how many came off.
static func shake(host: Object, points: int = 1) -> int:
	var off := 0
	for leech in on(host).duplicate():
		if leech.has_method("shake") and leech.shake(points):
			off += 1
	return off
