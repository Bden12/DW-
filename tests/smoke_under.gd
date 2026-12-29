class_name SmokeUnder
extends RefCounted
## The bot's run of a second floor (step 427; `--at below`, started by smoke_arena.gd): the upper boss's hall with the boss
## down, the stair and its question, then the floor's own route() to the Knellborn and out by the portal. One phase for all four floors:
## a floor's route says what to do ("do" steps are Callables on the floor), so this names no floor.

var bot            # smoke_arena.gd's SceneTree
var floor_: UnderFloor
var stair_seen := false
var stage := "stair"
var kinds := {}
var shrines := {}
var retries := 0
var boss_seen := false
var boss := {"t": 0.0, "phase": 0, "open": 0.0, "topples": 0, "knells": 0, "broken": 0, "bell": false}
var tech_before := {}
var fell := false
var after := 0.0
var out := false
var record := {}
var hazard_hits := 0
var chimes_seen := 0
var levels_ok := true
var elites := 0
var last := {"secrets": 0, "chests": 0, "cleared": false, "id": &"", "kind": ""}   # the floor as the bot left it


var _hopping := false   # the jump key is held
var _hop_t := 0.0


func start(p_bot, player: PlayerController) -> void:
	bot = p_bot
	var arena = bot.arena
	above(arena, player)
	arena.enter_dungeon(player)
	var up: DungeonBase = arena.dungeon
	up.run.start()
	up.open_portal()
	UnderTrip.open_stair(arena)


## Region 4 has no dungeon of its own until a door is chosen (step 445): the Citadel, with its seals.
static func above(arena, player: PlayerController) -> void:
	if arena.current_def().key != SkyreachField.KEY:
		return
	player.progress.grant_tool(ToolItem.STARHOOK)
	player.progress.grant_tool(ToolItem.SUNLENS)
	for flag in [SkyreachField.TRIAL_FLAG, SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL]:
		arena.progress.quests_done[flag] = true
	arena.dungeon_key = "citadel"
	arena.build_dungeon()


func step(player: PlayerController, delta: float) -> void:
	var arena = bot.arena
	if stage == "stair":
		_take_stair(player)
		return
	if stage == "home":
		if arena.zone == "camp" and not is_instance_valid(arena.dungeon):
			out = true
			record = arena.last_result
			stage = "done"
			finish()
		return
	if fell and stage == "floor" and arena.zone == "camp":   # the loot lay in the portal's way and it stepped through (step 434)
		print("  the portal took the bot home while it was looting")
		stage = "home"
		return
	if stage == "done" or not is_instance_valid(floor_) or not floor_.is_inside_tree():
		return
	_watch(player, delta)
	bot._cycle_weapons(player)
	bot._stall_check(player)
	if fell:
		_go_home(player, delta)
		return
	var wp: Dictionary = bot._route[mini(bot._wp, bot._route.size() - 1)]
	var foe = bot._nearest_enemy(player, 22.0)
	if foe and wp.get("action", "") != "jump":
		_chase("enemy %s at %s" % [foe.kind, foe.global_position], foe.global_position)
		bot._fight(player, foe)
		return
	for r in floor_.rooms + floor_.triggers:
		if r.logic.state == AmbushRoomState.State.SEALED and (r.alive() > 0 or r.contains(player.global_position)) \
				and (not r.seals or r.contains(player.global_position)):
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead() and not (e is Enemy and e.buried):
					_chase("room %s: %s" % [r.room_id, e.kind], e.global_position)
					bot._fight(player, e)
					return
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):   # only a buried one left: near it, so it comes up (step 596)
				if not e.is_dead():
					_chase("room %s: buried %s" % [r.room_id, e.kind], e.global_position)
					var gap: float = bot._flat_dist(player.global_position, e.global_position)
					if gap > 3.0 or gap < 1.5:   # a stalker can't grab from nearer: step off it, as the dungeons' own phases do
						bot._walk_to(player, e.global_position + Vector3(2.2, 0, 0))
					return
			return   # the next wave is on its way
	if bot._wp >= bot._route.size():
		return
	_chase("waypoint %d %s" % [bot._wp, wp.get("action", "do" if wp.has("do") else "")], wp.at)
	if wp.get("action", "") == "jump":
		var was: int = bot._wp
		bot._wp = bot._jump_step(player, bot._route, bot._wp)
		if bot._wp < was:   # a fall: back to the isle it stands on, its wheel first
			while bot._wp > 0 and not bot._route[bot._wp].get("leg", false):
				bot._wp -= 1
		return
	if wp.has("retry") and wp.retry.call():
		bot._wp -= 1
		retries += 1
		return
	if wp.get("straight", false):   # slab by slab over the Grave Lanterns, or behind a lamb: straight there, never by the grid's cell middles
		var to: Vector3 = wp.at - player.global_position
		to.y = 0.0
		var there: bool = wp.do.call(player) if wp.has("do") else to.length() < 0.3
		_hop(player, not there and wp.has("do") and to.length() > 0.5)
		if there:
			bot._wp += 1
			return
		player.global_position += to.limit_length(6.0 * delta)
		player.velocity = to.normalized() * 6.0 + Vector3(0, player.velocity.y, 0)   # a jump goes on
		return
	if bot._flat_dist(player.global_position, wp.at) > bot._near():
		bot._walk_to(player, wp.at)
		return
	if wp.has("do") and not wp.do.call(player):
		return
	if _act(player, wp):
		bot._wp += 1


## Behind a lamb it walks straight, so a hurdle of the pen can stand in the way: over it, as a player goes (step 445).
func _hop(player: PlayerController, wanted: bool) -> void:
	var act := PlayerInput.action(player.player_id, "jump")
	_hop_t += player.get_physics_process_delta_time()
	if wanted and not _hopping and player.is_on_wall() and player.is_on_floor():
		Input.action_press(act)
		_hop_t = 0.0
		_hopping = true
	elif _hopping and (not wanted or _hop_t > 0.4):
		Input.action_release(act)
		_hopping = false


## The waypoint's named action; true once it is over.
func _act(player: PlayerController, wp: Dictionary) -> bool:
	match wp.get("action", ""):
		"chests":
			for c in floor_.chests:
				if not c.opened and bot._flat_dist(c.global_position, wp.at) < 9.0:
					player.global_position = c.global_position + Vector3(-1.4, 0.1, 0)
					c.interact(player)
					return false
		"secret":
			var w: BreakableWall = floor_.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return false
		"shrine":
			[floor_.shrine, floor_.shrine2][wp.shrine].interact(player)
			shrines[wp.shrine] = true
	return true


func _chase(what: String, at: Vector3) -> void:
	bot._chasing = what
	bot._chasing_at = at


func _take_stair(player: PlayerController) -> void:
	var arena = bot.arena
	if arena.dungeon is UnderFloor:
		floor_ = arena.dungeon
		bot._route = floor_.route()
		bot._wp = 0
		stage = "floor"
		floor_.hazard_hit.connect(func(_h, _p, _a): hazard_hits += 1)
		for t in Enums.WeaponType.values():
			tech_before[t] = player.progress.tech.get_tech(t)
		return
	for n in arena.get_tree().get_nodes_in_group("interactables"):
		if n is UnderStair and not stair_seen:
			stair_seen = true
			player.global_position = n.global_position + Vector3(2.8, 0.1, 0)
			player.snap_visual()
			n.interact(player)
			return


## The Knellborn is down: its drops picked up (at most 25 s), then the portal.
func _go_home(player: PlayerController, delta: float) -> void:
	after += delta
	last = {"secrets": floor_.secrets_found, "chests": floor_.chests.filter(func(c): return c.opened).size(), "id": floor_.dungeon_id,
		"cleared": (floor_.rooms + floor_.triggers).all(func(r): return r.is_cleared()), "kind": floor_.KIND}
	var item = bot._nearest_item(player, 20.0)
	if after < 2.0:
		return
	if item and after < 25.0:
		bot._walk_to(player, item.global_position)
		return
	stage = "home"
	player.global_position = floor_.portal.global_position + Vector3(0, 0.1, 4.0)
	bot.arena._on_portal_used(player)


func _watch(player: PlayerController, delta: float) -> void:
	chimes_seen = maxi(chimes_seen, floor_.boss_gate.have)
	for e in bot.arena.get_tree().get_nodes_in_group("enemies"):
		if not e is Enemy or e.is_dead() or not e.is_inside_tree():
			continue
		if not kinds.has(e.get_instance_id()):
			kinds[e.get_instance_id()] = e.kind
			elites += 1 if e.variant == Enums.Variant.ELITE else 0
			levels_ok = levels_ok and e.level >= floor_.zone_min
		if e is Knellborn:
			if not boss_seen:
				boss_seen = true
				e.knell_over.connect(func(b): boss.broken += 1 if b else 0)
				e.knell_began.connect(func(_s): boss.knells += 1)
				e.bell_broke.connect(func(): boss.bell = true)
				e.died.connect(func(_w): fell = true)
			boss.t += delta
			boss.phase = maxi(boss.phase, e.phase)
			boss.open += delta if e.is_open() else 0.0


func finish() -> void:
	var p: PlayerProgress = bot.arena.progress
	var key: String = bot.region_key + " below"
	var gained := 0.0
	for w in tech_before:
		gained += p.tech.get_tech(w) - tech_before[w]
	var n := {}
	for k in kinds.values():
		n[k] = true
	var checks := {
		"%s: the stair opened and led down to the second floor" % key: stair_seen,
		"%s: all three chimes rung and the great door open" % key: chimes_seen == 3,
		"%s: both shrines rested at" % key: shrines.size() == 2,
		"%s: both secrets found, %d chests opened" % [key, last.chests]: last.secrets == 2 and last.chests >= 5,
		"%s: every room and path ambush cleared (%d kinds, %d Elites)" % [key, n.size(), elites]: last.cleared and n.size() >= 7 and elites >= 3,
		"%s: nothing stood below the floor's own band" % key: levels_ok,
		"%s: the Knellborn fought %.0f s through phase %d: %.0f s open, %d Knells (%d broken), bell broken %s" % [key, boss.t, boss.phase,
			boss.open, boss.knells, boss.broken, boss.bell]: boss_seen and boss.phase == 3 and boss.open > 5.0 and boss.knells >= 2,
		"%s: it fell, and the portal led home with the clear written (%s)" % [key, record]: fell and out and p.dungeon_records.has(last.id),
		"%s: the dungeon above counts as cleared" % key: p.dungeon_records.has(RegionDef.by_key(bot.region_key).records_id),
		"%s: its kill is counted" % key: int(p.kills.get(Knellborn.kill_key(last.kind), 0)) == 1,
		"%s: weapon tech rose by %.1f on the way" % [key, gained]: gained > 0.0,
	}
	var ok := true
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("region %s: Lv %d, falls %d, rope tries %d, hazard hits %d" % [key, p.level, bot._jump_bot.fell if bot._jump_bot else 0, retries, hazard_hits])
	bot.quit(0 if ok else 1)
