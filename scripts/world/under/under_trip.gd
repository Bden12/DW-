class_name UnderTrip
extends RefCounted
## Going down to a dungeon's second floor and what its boss pays (step 427, docs/PLAN-knellborn.md). The scene (TestArena) owns the dungeon
## slot; it calls in here at four points: an enemy tracked, a dungeon made, a boss dead, and a Bell Shard picked up.

const KEY := "below"   # RegionDef.dungeon(KEY): the region's `lower`
## Where the stair opens in each upper hall, off its return portal, clear of what the boss's arena is made of. Unlisted: beside the portal.
const STAIR_AT := {&"drowned_spire": Vector3(-6.3, 0, -9.0),   # between the two west wells, across from the Lode Shaft
	&"blightroot_hollow": Vector3(-8.0, 0, -9.0),   # between the two west pillars, off the drained mere's edge
	&"crucible": Vector3(-8.0, 0, -9.0),   # west of the arena's middle: Zero's channels, rails and prisms are gone with it
	&"orrery_citadel": Vector3(-8.5, 0, -0.5)}   # on the disc's rim: outside the Star ring's band, inside the edge
const PHASE_LINES := {
	"Tolmarrow": ["", "", "High water! The walls are drowned: keep to the middle. Rings come in pairs now.",
		"The Drowned Peal! Its rolls leave deep water behind, and the storm comes down while it tolls."],
	"Bellwether": ["", "", "The Rot! The ground sours where it treads and where it has run: don't be led in circles.",
		"The Lost Flock! Its ghosts run with it now, wall to wall: find the gap between them."],
	"Klaxon": ["", "", "Live Floor! Twice as many plates carry current now. The others are safe, and stay safe.",
		"The Hammer Never Stops! Its tail beats time whatever else it does: listen, and move on the beat."],
	"Vesper": ["", "", "Lights Out! Two comets run now, and they circle it while it is open: jump them. What it rings still sounds twice.",
		"The Third Echo! Everything rings three times now, wider each time: don't go back too soon."],
}


## The floor under the dungeon in play, if this run may go down: Hard or up, and the floor is built.
static func below(arena) -> DungeonDef:
	var def: RegionDef = arena.current_def()
	var d: DungeonBase = arena.dungeon
	if def == null or def.lower == null or def.lower.dungeon_script == null or not is_instance_valid(d) or d is UnderFloor:
		return null
	if d.mode < Enums.Mode.HARD or d.dungeon_id != def.records_id:
		return null
	return def.lower


# --- The stair ----------------------------------------------------------------------------------------------------------

## The dungeon's own boss is down: the stair opens beside the portal.
static func open_stair(arena) -> UnderStair:
	var dd := below(arena)
	if dd == null:
		return null
	var d: DungeonBase = arena.dungeon
	var s := UnderStair.new()
	s.floor_name = "the %s" % dd.name
	s.position = (d.portal.position if is_instance_valid(d.portal) else Vector3.ZERO) \
		+ (STAIR_AT.get(d.dungeon_id, Vector3(-7.5, 0, -1.0)) as Vector3)
	d.add_child(s)
	s.used.connect(func(p): ask_down(arena, p))
	var tw := s.create_tween()   # after the boss's own lines; gone with the stair
	tw.tween_interval(6.5)
	tw.tween_callback(func():
		if is_instance_valid(arena.hud):
			arena.hud.message("The floor has given way, and a bell rings under it. A stair leads down to the %s." % dd.name, 9.0))
	return s


static func ask_down(arena, p: PlayerController) -> void:
	var dd := below(arena)
	if dd == null or arena.menu.is_open() or p.is_dead():
		return
	arena.menu.footer = Callable()
	arena.menu.ask("Go down to the %s?" % dd.name,
		"%s counts as cleared, and what still lies here comes with you. Below, enemies stand %d levels higher, the ways are locked by puzzles, and a Knellborn waits: bring healing.%s A shrine stands at the foot of the stair; the Gate Disk won't open down there." % [
			"The " + arena.dungeon_title(), Tuning.KB_FLOOR_LEVELS, carried(arena.dungeon)],
		"Yes, go down", "Not yet", func():
			if below(arena) == null or p.is_dead():
				return
			ScreenTransition.run(arena, p, dd.name, func(): go_down(arena, p)))


## What the run takes down with it, for the question at the stair.
static func carried(d: DungeonBase) -> String:
	if d.overload > 0:
		return " Overload %d goes down with you, and the floor keeps its own best level and caches." % d.overload
	if d.distortion != null:
		return " The distortion goes down with you, curses and all, and pays again."
	return ""


## The upper floor's clear is written, its loot swept up, and the lower one built in its place.
static func go_down(arena, p: PlayerController) -> void:
	var dd := below(arena)
	if dd == null:
		return
	var upper: DungeonBase = arena.dungeon
	var left := Pickup.sweep(arena.get_children(), p, upper.layout.bounds())
	arena._finish_dungeon()
	arena.hud.banner("")
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if upper.is_ancestor_of(e):
			e.remove_from_group("enemies")
	arena.remove_child(upper)
	upper.queue_free()
	arena.dungeon = null
	arena._clear_loose()
	arena.dungeon_key = KEY
	arena.carry_level = upper.entry_level
	# Step 452: a Distorted or Overload run goes on as one (`_make_dungeon` takes them up, and their mode with them).
	if upper.distortion != null:
		arena.distortion = upper.distortion.for_floor(dd.records_id)
	if upper.overload > 0:
		arena.overload_armed = {"id": dd.records_id, "level": upper.overload}
	arena._make_dungeon()
	arena._mark_events()
	arena.enter_dungeon(p)
	arena.dungeon.run.checkpoint = &"shrine"   # a fall never costs the way down
	arena.autosave()
	arena.hud.message("Three chimes open the great door. Ring them in any order." + ("" if left.is_empty()
		else " Bag full: left behind %s." % ", ".join(left)), 8.0)


## A lower floor just built: its own lines and its way out.
static func made(arena, d: UnderFloor) -> void:
	d.said.connect(func(text): if is_instance_valid(arena.hud): arena.hud.message(text, 5.0))


static func ask_leave(arena, p: PlayerController) -> void:
	if arena.menu.is_open() or p.is_dead() or arena.dungeon.rooms.any(func(r): return r.is_sealed()):
		return
	arena.menu.footer = Callable()
	arena.menu.ask("Leave the %s?" % arena.dungeon_title(),
		"A long climb leads up to camp. This run ends here: the way down opens again when the dungeon above is cleared again.",
		"Yes, leave", "No, stay", func():
			if arena.dungeon is UnderFloor and not p.is_dead():
				arena._home_with_cover(p, "You climb back to camp.", 4.0))


# --- The Knellborn ------------------------------------------------------------------------------------------------------

static func track(arena, k: Knellborn) -> void:
	k.echoes = Knellborn.echoes_for(k.kind, arena.progress.kills)
	if arena.in_fault() and (arena.dungeon as FaultDungeon).fault.week != FaultWeekly.NONE:   # step 452: the same for everyone, whoever they have beaten
		k.echoes = Knellborn.KINDS.filter(func(o): return o != k.kind)
	if arena.dungeon is UnderFloor:
		k.set_arena(arena.dungeon.boss_centre(), arena.dungeon.boss_half())
	var say := func(text: String, s: float): if is_instance_valid(arena.hud): arena.hud.message(text, s)
	k.phase_changed.connect(func(ph):
		arena._stinger(&"boss_phase")
		if PHASE_LINES.has(k.kind):
			say.call(PHASE_LINES[k.kind][ph], 5.0))
	k.knell_began.connect(func(share): say.call("The Knell! Jump the rings, and break its shell before the third toll. If you can't, be above %d%% HP when it lands." % roundi(share * 100.0), 6.0))
	k.knell_over.connect(func(broken): say.call("The bell cracks! It topples: strike!" if broken else "The third toll lands. Heal!", 4.0))
	k.bell_broke.connect(func(): say.call("A piece of the bell breaks away! Its shell will be thinner in every Knell.", 5.0))
	k.echo_played.connect(func(other): say.call("It rings with %s's voice!" % other, 3.0))


## Every death passes here once the kind's own rewards are settled. `drops` may grow.
static func after_kill(arena, e: Enemy, drops: Array, at: Vector3) -> void:
	if e is Knellborn:
		_pay(arena, e, drops, at)
	elif e.boss_rank == "boss" and is_instance_valid(arena.dungeon) and is_instance_valid(arena.dungeon.portal):
		open_stair(arena)


## A Knellborn's purse: a Bell Shard, one more shard and one more roll for a broken bell and for each sibling it rang with, Epic or better the first time.
static func _pay(arena, k: Knellborn, drops: Array, at: Vector3) -> void:
	var p: PlayerProgress = arena.progress
	p.add_kill(Knellborn.kill_key(k.kind))
	if k.bell_broken:
		p.add_kill(StringName("%s_bell" % Knellborn.kill_key(k.kind)))
	if k.knells_broken > 0:
		p.add_kill(&"knell_broken")
	var all := ""
	if whole(p):
		p.add_kill(WHOLE)   # its goal is done: The Whole Bell is yours
		all = " Four pieces ring as one: The Whole Bell is yours, a trigger relic."
	var under: UnderFloor = arena.dungeon as UnderFloor if is_instance_valid(arena.dungeon) else null
	if under != null and DungeonRun.is_first_clear(p, under.dungeon_id) and not drops.is_empty():
		drops[0] = LootRoller.bump(arena.rng, drops[0], Enums.Rarity.EPIC)
	if k.reward_mult > 0.0:
		var more := (1 if k.bell_broken else 0) + k.echoes.size()
		for i in 1 + more:
			arena.drop_item(at, shard(k.level))
		for i in more:
			drops.append_array(arena.loot.roll_drops(arena.rng, "chest", k.level, arena._run_mode(), k.overload).slice(0, 1))
	if under != null:
		under.open_portal()
		arena.hud.boss = null
		arena.hud.message("%s falls silent. Its piece of the bell is yours to ring. A portal opens.%s" % [k.kind, all], 7.0 if all == "" else 11.0)


const WHOLE := &"whole_bell"


## All four Knellborn beaten, and the relic not yet given.
static func whole(p: PlayerProgress) -> bool:
	return int(p.kills.get(WHOLE, 0)) == 0 and Knellborn.KINDS.all(func(k): return int(p.kills.get(Knellborn.kill_key(k), 0)) > 0)


# --- Bell Shards --------------------------------------------------------------------------------------------------------

static func shard(level: int) -> Dictionary:
	return {"type": "bell_shard", "item": &"bell_shard", "level": level, "name": "Bell Shard", "color": Color(0.7, 0.92, 1.0)}


## Adds a shard's worth of blows to `tech` and returns the gain. Step 487: the Skyreach's bigger late bonus is for blows you land, so a
## shard keeps the first band's.
static func shard_tech(tech: TechProgress, type: Enums.WeaponType, specialist: bool, level: int, boss_level: int, mode: Enums.Mode) -> float:
	var got := 0.0
	for i in Tuning.KB_SHARD_HITS:
		got += tech.add_hit(type, specialist, level, boss_level, false, mode, Tuning.TECH_LATE_BANDS[0][1], 1.0, true)
	return got


## It rings in the weapon you hold as you pick it up: that type's tech rises as if you had landed KB_SHARD_HITS blows on the one that dropped it.
static func take_shard(arena, p: PlayerController, item: Dictionary) -> void:
	var t: Enums.WeaponType = p.weapon.type
	var got := shard_tech(p.progress.tech, t, p.form.is_specialist(p.weapon.family), p.progress.level, int(item.get("level", p.progress.level)), arena._run_mode())
	p.recompute_stats(false)
	p.popup_text("+%.1f %s tech" % [got, Enums.WEAPON_TYPE_NAMES[t]], Color(0.7, 0.92, 1.0))
	Sfx.play("bell_toll", p.global_position, -4.0, 1.6)
	arena.hud.message("The Bell Shard rings in your %s: +%.1f %s tech." % [p.weapon.family, got, Enums.WEAPON_TYPE_NAMES[t]] if got > 0.0
		else "The Bell Shard rings in your %s, already mastered." % p.weapon.family, 7.0)
