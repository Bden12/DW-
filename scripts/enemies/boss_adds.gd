class_name BossAdds
extends Node
## Boss adds (playtest 3 E1; GDD 18 "adds only when they gate something or carry a mechanic").
## A small shared helper: a boss calls its elites in round it; this node tracks them.
##   var adds := BossAdds.call_in(boss, ["Gloomtoad", "Sporewing"], 3)
##   adds.all_dead.connect(...)   # once, when every one has come out and died
## - Kinds are cycled in order; the count is the boss's to choose (usually a Tuning array per Enums.Mode).
## - `hp_mult` scales each add's hit points (a gate that calls a dozen can ask for lighter ones).
## - Each add is an Elite (or `variant`: ELITE / SUPER_ELITE, rolling EliteTraits) at the boss's level
##   and mode, standing in a ring round the boss, entering through SpawnStyle (`style`, default "burrow":
##   a tell, a punish window; never a teleport). SpawnStyle snaps to a free spot on the floor.
## - They join the boss's `room_*` group, so the boss's room is not clear while one lives or is still
##   emerging (AmbushRoom.alive counts both).
## - `alive()` counts the living plus those still emerging; `all_dead` fires once when it reaches 0
##   after at least one add came out. `emitted` fires per add as it arrives (for HUD, tests, bots).
## - `spots` pins where they come out (else the ring); `pays` false = no XP, currency or loot (repeating waves can't be farmed).
## - `dismiss()` takes them all away, those still emerging too (the boss fell, or the room resets).
## The node frees itself after all_dead. The boss decides what the adds gate (a shield, a gate, a phase).

signal emitted(add: Enemy)
signal all_dead

const RING := 5.0

var boss: Enemy
var adds: Array[Enemy] = []
var _owed := 0
var _done := false
var _group: StringName = &""
var _hp_mult := 1.0
var _pays := true
var _spawners: Array = []


## Calls `count` adds round `boss`. Returns the tracker (already in the tree beside the boss).
static func call_in(p_boss: Enemy, kinds: Array, count: int, variant: int = Enums.Variant.ELITE,
		style: String = "burrow", ring: float = RING, hp_mult: float = 1.0,
		spots: Array = [], pays: bool = true) -> BossAdds:
	var t := BossAdds.new()
	t.boss = p_boss
	t._hp_mult = hp_mult
	t._pays = pays
	t._owed = maxi(count, 0)
	for g in p_boss.get_groups():
		if String(g).begins_with("room_"):
			t._group = g
	p_boss.get_parent().add_child(t)
	var rng := p_boss.rng
	var spin := rng.randf() * TAU
	for i in t._owed:
		var a := spin + TAU * i / maxf(count, 1)
		var at := p_boss.global_position + Vector3(cos(a), 0, sin(a)) * ring
		if i < spots.size():
			at = spots[i]
		var kind: String = kinds[i % kinds.size()]
		var s := SpawnStyle.start(p_boss.get_parent(), style, at, t._maker(kind, variant, rng.randi() | 1),
			1, t._group)
		s.extra_tell = rng.randf() * 0.3
		t._spawners.append(s)
	return t


func alive() -> int:
	var n := 0
	for e in adds:
		if is_instance_valid(e) and not e.is_dead() and not e.is_queued_for_deletion():
			n += 1
	return n + _owed


func dismiss() -> void:
	_done = true
	for s in _spawners:
		if is_instance_valid(s):
			s.queue_free()
	for e in adds:
		if is_instance_valid(e) and not e.is_dead():
			if is_instance_valid(boss) and boss.is_dead() and is_inside_tree() and e.is_inside_tree():
				ImpactFx.burst(get_parent(), e.global_position + Vector3(0, 0.8, 0), Vector3.UP, Color(0.75, 0.85, 1.0), 8)
			e.queue_free()
	_owed = 0
	queue_free()


func _maker(kind: String, variant: int, seed_value: int) -> Callable:
	return func(at: Vector3) -> Enemy:
		_owed -= 1
		var e := SliceContent.make_enemy(kind)
		e.overload = boss.overload
		e.setup(kind, boss.level, variant, seed_value, boss.mode)
		if _hp_mult != 1.0:
			e.stats.hp *= _hp_mult   # a gate with many adds asks for fewer hit points each (E5)
			e.set_stats(e.stats)
		var share := Tuning.by_mode(Tuning.BOSS_ADD_DMG, boss.kind, boss.mode)   # step 703: the boss is the danger in its own room
		e.dmg_mult *= share
		e.blow_cap_share = share   # or Normal's raise (Enemy.raised_blow) gives a capped blow most of it back
		if not _pays:
			e.reward_mult = 0.0
		if _group != &"":
			e.add_to_group(_group)
		e.can_leash = false
		boss.get_parent().add_child(e)
		e.global_position = Vector3(at.x, maxf(at.y, 0.1), at.z)
		adds.append(e)
		emitted.emit(e)
		return e


func _physics_process(_delta: float) -> void:
	if not _done and not adds.is_empty() and alive() == 0:
		_done = true
		all_dead.emit()
		queue_free()
