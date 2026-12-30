extends "res://tests/smoke_arena.gd"
## Balance readout (GDD 09 Balance pass, GDD 10): the whole smoke run (same bot, same checks), then
## a full Hard run of the Spire with the bot's best gear, printing one "BALANCE " JSON line that
## tools/balance_report.py turns into medians over several runs:
##   - time to kill per kind and rank (first hit to death), per area;
##   - damage taken per room as a share of the real max HP, all and untelegraphed;
##   - would-be knock-outs and HP disks used, for two players: the bot as it plays (never dodges)
##     and one who steps out of three-quarters of the telegraphs (GDD 09 target);
##   - player level entering each area, enemy levels met there;
##   - loot by rarity, grade and kind per area, plus gold, shards and XP gained.
##   tools/sh/render.sh is not needed: $GODOT --headless --path . --script res://tools/balance_run.gd -- --full
##   (without --full the smoke part stops in the Spire). `-- --spire` skips camp and field: it starts at the
##   gate as the last full run did (SmokeArena.SPIRE_ENTRY), plays the Normal Spire, then Hard.

## Step 431, the mortal player: `--person` gives the bot real HP and the skilled player's odds, rolled per blow (as tools/fault_ceiling.gd:
## main bosses land BOSS_CARE of them), HP disks below half, and counts a fall and stands up again where the game would send it to
## the shrine or camp. `--up 0.6` = the share of the time it swings (default 1: the old bot's pace, comparable with GDD 09's tables).
##   `--no-siege` ends a field run at the gate's waystone; `--boss-only` starts a sanctum run (`--at moon|star`) at the Royal's door;
##   `--overload N` arms that dungeon (`--spire` or `--region .. --at ..`; implies Nightmare); `--kit omega` = BuildStages.FINISHED;
##   `--wall N` ends the run at N falls in one room; `--no-hud` skips the HUD (faster); `--cap <s>` = game seconds. `tools/hard_pass.py` runs and reads sets of these.
## Step 573, shards by source: `src` in the output line. `--soft K` gives every enemy K of its HP, so a run that only counts pay is short.
## Step 598, a bot that plays: `--hands new|average|skilled` walks with the stick at the player's own speed, pays MP for its spells, and steps out,
## guards and parries with real buttons and a person's delay and mistakes (tools/human_hand.gd). Its HP is real and nothing is taken off
## the damage: no odds, no BOSS_CARE. `--seed N` plays the same run again, blow for blow. Both need --fixed-fps 60. tools/balance_batch.py runs sets of these.
## `--tell K`: every red mark fills in K times its time (0.5 = half the warning), to test that a bot answers warnings.
const HumanHand := preload("res://tools/human_hand.gd")
const JUMP_PATIENCE := 12.0
const HAND_CAST := 1.5      # s between two spells at most, MP allowing
const BOSS_CARE := 0.3
const PERSON_DISKS := 10
const PERSON_DISK_AT := 0.5
const BEAT := 2.5           # seconds of one attack-then-back-off beat
const FIGHT_GAP := 5.0      # a fight is over after this long without a blow either way
const MAIN_BOSSES := ["Spire Leviathan", "Gloam Matriarch", "Specimen Zero", "Solarch", "Lunarch", "Astrarch", "Zenith Sovereign"]
const ROYAL_MOVES := ["wells", "rings", "mirrors", "flights", "copy_strikes", "starfalls", "line_runs", "comet_runs", "kneels", "pins", "trickles", "topples"]

const HARD_MAX_FRAMES := 70000
## The disks a player carries into a run: the 3 you start with plus the one bought in camp.
const RUN_DISKS := 4
## A player drinks a disk below this share of max HP.
const DISK_AT := 0.35
## The skilled player (GDD 09 Balance model): steps out of 3/4 of the telegraphs, and of the
## blows and shots it could guard, parries a quarter, guards half and eats a quarter.
## A single blow of this share of max HP or more is printed with what caused it.
const BIG_BLOW := 0.35
const DODGE_TAKEN := 0.25
const PARRIED := 0.25
const GUARDED := 0.5
## Floor traps sit still and keep a rhythm, so the skilled player steps out of 85% of them.
const TRAP_TAKEN := 0.15

var _seen := {}            # enemy instance id -> record
var _kills: Array = []     # finished records
var _hits: Dictionary = {} # area -> {all, plain, hp}
var _area_level := {}      # area -> player level on first entry
var _area_tech := {}       # area -> {weapon type name: tech} on first entry (GDD 04 tech pace)
var _enemy_levels := {}    # area -> [min, max]
var _loot: Array = []      # {area, type, rarity, grade, sell (gear)}
var _pickups_seen := {}
var _sims := {}            # name -> {pool, disks, kos: [], disks_used}
var _econ := {}            # area -> {gold, shards, xp}
var _last_econ := {}
## Shards that fell, by source: enemies, siege (kills while a siege runs), floor (every other crystal on the floor: events, blooms, caches), goals
## (banked straight away: goals, jobs, talks), scrap (what dismantling every dropped weapon and armor would add).
var _src := {"enemies": 0, "siege": 0, "floor": 0, "goals": 0, "scrap": 0, "bodies": 0, "siege_bodies": 0}
var _last_bank := -1
var _src_beat := 0.0   # ... and it is printed every 20 s of play, for a run that stalls before its report
var _owed: Array = []   # [source, where]: kills whose crystals have not fallen yet (a frame at most)
var _soft := float(_flag_value("--soft")) if _flag_value("--soft") != "" else 1.0
var _last_level := 1
var _hard_done := false
var _hard_frames := 0
var _hard_dungeon: DrownedSpire
var _hard_record := {}
var _hard_time := {}
var _clock := 0.0
var _checkpoint: StringName = &""
var _normal_end := {}
var _person := OS.get_cmdline_user_args().has("--person")
var _up := float(_flag_value("--up")) if _flag_value("--up") != "" else 1.0
var _overload := int(_flag_value("--overload"))
var _dice := RandomNumberGenerator.new()
var _hands := _flag_value("--hands")
var _seed := _flag_value("--seed")
var _hand: HumanHand
var _notes: FightLog         # --fight-log <file>: the log a person's game keeps, of the bot
var _cast_slot := 0
var _jump_t := {}           # course:link -> s spent on it
var _track_sum := 0        # a running mark of where everyone stood: two runs of one seed must print the same
var _hp := 0.0
var _ward := 0.0
var _falls: Array = []     # {area, by, t}
var _disks_used := 0
var _fights: Array = []    # finished fights: {area, dur, low, took, skilled, kills, falls, top}
var _fight_rec := {}
var _bosses := {}          # main boss instance id -> its record (phases, moves, holds)
var _boss_nodes := {}
var _boss_started := false
var _run_clear := false
var _wall := int(_flag_value("--wall"))   # this many falls in one room end the run: it can't be beaten in one life
var _walled := ""
var _quiet := 0.0          # seconds at the gate with nothing left to fight (--no-siege)


func holds_bosses() -> bool:
	return false


func _initialize() -> void:
	if _flag_value("--extra") != "":   # step 570: how many more enemies a wave brings (0 = none, to compare)
		for place in Tuning.EXTRA_BODIES:
			Tuning.EXTRA_BODIES[place] = int(_flag_value("--extra"))
	if _hands != "" and HumanHand.known(_hands).is_empty():
		print("FAIL --hands: %s (known: %s, fitted, or a .json file)" % [_hands, HumanHand.SKILLS.keys()])
		quit(1)
		return
	if _seed != "":
		Sim.repeat(int(_seed))
	Sim.reseed(_dice)
	var tell := float(_flag_value("--tell")) if _flag_value("--tell") != "" else 1.0
	if tell != 1.0:   # what if every red mark filled this many times as long? A check that the bot sees warnings at all
		node_added.connect(func(n):
			if n is AttackTelegraph and n.is_danger():
				n.duration *= tell)
	if _hands != "":
		_person = true
		_hand = HumanHand.new(_hands, Sim.dice())
		node_added.connect(_hand.saw)
	immortal = not _person   # before the first frame: once max HP was the immortal bot's 1e9, wards (a share of it) swallow every blow
	super()
	if arena != null and _flag_value("--fight-log") != "":   # step 603: the bot is watched as a person is
		_notes = FightLog.new()
		arena.add_child(_notes)
		_notes.start(arena, "bot " + _hands, _flag_value("--fight-log"))
	if arena != null and _overload > 0:
		var id: StringName = DrownedSpire.ID
		if not spire_only:
			id = {"moon": SkyreachField.MOONWELL_ID, "star": SkyreachField.STARFALL_ID, "sun": SkyreachField.DAWN_ID}.get(region_at,
				RegionDef.by_key(region_key).records_id)
		arena.overload_armed = {"id": id, "level": _overload}


func _stage_entry(p: PlayerProgress) -> void:
	super(p)
	var kit := _flag_value("--kit")
	if kit != "":
		p.level = Tuning.LEVEL_CAP
		p.inventory.gear.clear()
		p.equipment = Equipment.new()
		p.tree_nodes.clear()
		p.ascendancy.clear()
		BuildStages.equip_finished(p, StringName(kit), StringName(_flag_value("--line")) if _flag_value("--line") != "" else &"pyrefang", &"crit")
		print("KIT %s" % kit)
	if _person:
		p.inventory.add_disk(SliceContent.disk(&"hp_disk_a"), PERSON_DISKS)


func _max_seconds() -> float:
	return float(_flag_value("--cap")) if _flag_value("--cap") != "" else super()


func _process(delta: float) -> bool:
	if arena == null:
		return true
	var player: PlayerController = arena.player
	Sim.advance(1.0 / 60.0)
	if (_hand != null or _seed != "") and frames > 2 and frames < 12 and Engine.time_scale == 1.0 and absf(delta - 1.0 / 60.0) > 0.0001:
		print("FAIL --hands and --seed need --fixed-fps 60 (a frame took %.4f s)" % delta)
		quit(1)
		return true
	_clock += delta
	if frames == 1:
		player.damaged.connect(_on_hit_taken)
		_reset_sims()
		if _person:
			player.damaged.connect(_person_blow)
			_hp = player.hp
		if OS.get_cmdline_user_args().has("--no-hud"):   # nobody is watching: a third of the run's time (no map share)
			arena.hud.process_mode = Node.PROCESS_MODE_DISABLED
			arena.hud.hide()
	if phase == "hard_run":
		_hard_frames += 1
		frames -= 1   # the smoke run's cap doesn't count the extra run (frames or game time)
		_game_time -= delta
		if _hard_frames > HARD_MAX_FRAMES:
			print("BALANCE hard run timed out at waypoint %d" % _wp)
			_hard_done = true
			next_phase("done")
	if _person:
		if _hand == null and _up < 1.0 and fmod(_clock, BEAT) >= BEAT * _up:
			player._swing_cd = maxf(player._swing_cd, 0.05)
		if (_hand.wants_heal(player) if _hand != null else player.hp < player.max_hp * PERSON_DISK_AT) and player._disk_cd <= 0.0 and not player.is_dead() and player.use_disk_id(&"hp_disk_a"):
			_disks_used += 1
	if _person and phase in ["field", "dungeon"] and player.max_hp > player.stats.hp * 3.0:
		print("FAIL the mortal bot has %d HP, its build %d" % [player.max_hp, player.stats.hp])
		quit(1)
		return true
	_steer(player)
	if _hand != null:
		_hand.begin()
	var out: bool = super(delta)
	if out:
		if _hand != null:
			_hand.let_go(player)
		return true
	if _hand != null:
		_hand.finish(player, self, delta)
	_mark_track(player)
	_hp = player.hp
	_ward = player.barrier
	_track(player)
	_track_fight()
	_track_bosses(delta)
	if _person:
		_count_chase(player, delta)
		_climb_out(player)
	if phase == "hard_run":
		_hard_run(player)
	return false


## Step 598: with hands the walk is the stick's, at the player's own speed.
func _step(player: Node3D, to: Vector3) -> void:
	if _hand == null:
		super(player, to)
		return
	_hand.stick = to.normalized() * clampf(to.length() / 0.4, 0.35, 1.0)


## ... and a fight is the buttons': the old bot's reach and its way round cover, but no free swings, turns or MP.
func _fight(player: PlayerController, target: Node3D) -> void:
	if _hand == null:
		super(player, target)
		return
	var to: Vector3 = target.global_position - player.global_position
	to.y = 0
	var want := 6.0 if player.weapon.ranged else (target as Combatant).hit_radius() + 1.3
	_fight_gap = Vector2(to.length(), want)
	var hp_now: float = (target as Combatant).hp
	if target != _fight_target or hp_now < _fight_hp - 0.5:
		_fight_target = target
		_fight_hp = hp_now
		_fight_clock = 0.0
	if to.length() <= want:
		_fight_clock += _last_delta
	if _fight_clock > 6.0:   # a person guards and steps out in between: twice the old bot's patience
		_fight_clock = 0.0
		_circle = 1.5
	if _circle > 0.0:
		_circle -= _last_delta
		_detour = maxf(_detour, 0.1)
		_walk_to(player, target.global_position)
	elif to.length() > want:
		_walk_to(player, target.global_position)
	else:
		_hand.face_at = target.global_position
		_hand.swing = true
		_hand.charge = player.weapon.family == "Double-Head Axe" and _hand.tally.swings % 2 == 1
	_cast_timer += _last_delta
	if _cast_timer > HAND_CAST and to.length() < 9.0:
		for i in PlayerInput.SPELL_ACTIONS.size():
			var slot := (_cast_slot + i) % PlayerInput.SPELL_ACTIONS.size()
			var sp := player.caster.spell_in(slot)
			if sp != null and player.caster.can_cast(sp):
				_hand.spell = slot
				_cast_slot = slot + 1
				_cast_timer = 0.0
				break


## Step 621: a balance run is about its fights, so a jump the hands can't make in JUMP_PATIENCE s is given to them.
func _jump_step(player: PlayerController, route: Array, i: int) -> int:
	if _hand != null:
		var id := "%d:%d" % [route[i].course.get_instance_id(), route[i].link]
		_jump_t[id] = float(_jump_t.get(id, 0.0)) + _last_delta
		if _jump_t[id] > JUMP_PATIENCE:
			print("JUMP given: link %d" % route[i].link)
			player.global_position = route[i].to + Vector3(0, 0.3, 0)
			player.velocity = Vector3.ZERO
			player.snap_visual()
			return i + 1
	return super(player, route, i)


func _mark_track(player: PlayerController) -> void:
	if _seed == "" or frames % 60 != 0:
		return
	var sum := hash([player.global_position.snapped(Vector3.ONE * 0.001), snappedf(player.hp, 0.01)])
	for e in get_nodes_in_group("enemies"):
		sum = hash([sum, e.global_position.snapped(Vector3.ONE * 0.001), snappedf(e.hp, 0.01)])
	_track_sum = hash([_track_sum, sum])
	if OS.get_environment("TRACK") == "1":
		print("TRACK %d %d %d %s hp %.2f" % [frames / 60, _track_sum, sum, player.global_position, player.hp])
		for e in get_nodes_in_group("enemies").filter(func(e): return e.global_position.distance_to(player.global_position) < 60.0):   # who parted first, and whether its dice or only its body did
			print("  E %s %s hp %.2f state %d dice %d" % [e.kind, e.global_position.snapped(Vector3.ONE * 0.001), e.hp, e._state, e.rng.state])


func next_phase(p: String) -> void:
	if p == "done" and spire_only and _normal_end.is_empty():
		# --spire: the Normal Spire is over; set Hard up (its own phase), then the Hard run.
		# --normal-only: report here instead (a run for the Normal rooms and boss alone, half the time).
		_normal_end = {"level": arena.progress.level, "xp": arena.progress.xp, "tech": _tech_now()}
		if OS.get_cmdline_user_args().has("--normal-only"):
			_hard_done = true
			_run_clear = arena.last_result.get("time", -1.0) > 0.0
		else:
			p = "hard"
	elif p == "done" and OS.get_cmdline_user_args().has("--normal-only"):
		_hard_done = true   # step 431: a region run has no Hard run of the Spire after it
		_run_clear = true
	elif p == "done" and not _hard_done:
		_hard_done = true
		p = "hard_run"
	if p == "dungeon" or p == "hard_run":
		_reset_sims()   # a fresh run: full HP, a full set of disks
	if p == "disks":
		# The Normal clear is over: remember the level it left the player at.
		_normal_end = {"level": arena.progress.level, "xp": arena.progress.xp, "tech": _tech_now()}
	super(p)
	if p == "hard" and not _normal_end.is_empty():
		# The checks in between (Super Elite, summons, volatile...) hand out XP a player wouldn't
		# get: start Hard at the level the Normal clear left you, with your best gear on.
		var player: PlayerController = arena.player
		arena.progress.level = _normal_end.level
		arena.progress.xp = _normal_end.xp
		_last_level = _normal_end.level
		_equip_best(player)
		_apply_build(player)
		player.recompute_stats(true)
		print("BALANCE Hard starts at Lv %d, %s" % [arena.progress.level, player.weapon_item.full_name()])


func _report() -> void:
	_close_fight()
	var out := {
		"build": String(BuildPresets.active), "stage": _flag_value("--stage"),
		"kills": _kills, "hits": _hits, "area_level": _area_level, "enemy_levels": _enemy_levels,
		"loot": _loot, "loot_sources": arena.loot.tally, "econ": _econ, "src": _src, "sims": _sims, "boss_time": boss_time, "hard_boss_time": _hard_time,
		"normal_run": run_record.get("time", -1.0), "hard_run": _hard_record.get("time", -1.0),
		"level_end": arena.progress.level, "normal_end_level": _normal_end.get("level", -1),
		"person": _person, "up": _up, "overload": _overload, "kit": _flag_value("--kit"), "line": _flag_value("--line"), "at": region_at if region_key != "" else "spire",
		"region": region_key, "mode": arena.mode, "falls": _falls, "disks_used": _disks_used, "fights": _fights, "bosses": _bosses.values(),
		"clear": _run_clear and _walled == "", "sunk": _sunk, "walled": _walled, "game_s": snappedf(_clock, 0.1), "real_hp": roundi(arena.player.stats.hp),
		"hands": _hands, "seed": _seed, "track": _track_sum, "hand": _hand.tally if _hand != null else {}, "leads": _hand.leads if _hand != null else [], "passed_by": passed_by,
		"reactions": Reactions.tally, "area_tech": _area_tech, "normal_end_tech": _normal_end.get("tech", {}), "tech_end": _tech_now(),
	}
	print("BALANCE " + JSON.stringify(out))
	super()


## Tech per weapon type that has any (rounded), keyed by the type's name.
func _tech_now() -> Dictionary:
	var out := {}
	for t in Enums.WeaponType.values():
		var v: float = arena.progress.tech.get_tech(t)
		if v > 0.0:
			out[Enums.WeaponType.keys()[t]] = snappedf(v, 0.1)
	return out


# --- What area are we in? --------------------------------------------------------------------------

func _area() -> String:
	match phase:
		"field":
			for t in arena.field.triggers + arena.field.event_triggers:
				if t.is_sealed():
					return "field:ambush"
			return "field"
		"dungeon":
			return "N:" + _room_in(_first_dungeon)
		"hard":
			return "H:hidden"
		"hard_run":
			return "H:" + _room_in(_hard_dungeon)
	return ""


func _room_in(d) -> String:
	if not is_instance_valid(d) or d.is_queued_for_deletion():
		return "open"
	for r in d.rooms + d.secret_rooms:
		if r.is_sealed():
			return String(r.room_id)
	return "open"


# --- The mortal player, fights and bosses (step 431) ------------------------------------------------

## Ends or starts a run where its flags say.
func _steer(player: PlayerController) -> void:
	if _walled != "" and phase == "dungeon":
		next_phase("done")
		return
	var args := OS.get_cmdline_user_args()
	if phase == "field" and args.has("--no-siege") and is_instance_valid(_field) and _field.siege != null \
			and _fwp < _field_route.size() and _field_route[_fwp].get("action", "") == "waystone" and _nearest_enemy(player, 22.0) == null:
		_quiet += _last_delta   # a trap sprung on the last steps has time to wake
		if _quiet > 8.0:
			_field_route = _field_route.slice(0, _fwp)   # what is left alive on the way is still hunted down
			if not _region_run():
				next_phase("done")
	if phase == "dungeon" and args.has("--boss-only") and not _boss_started and is_instance_valid(_first_dungeon) and not _route.is_empty():
		_boss_started = true
		_wp = _route.size() - 1
		player.global_position = _route[_wp].at + Vector3(0, 0.1, 0)
		player.snap_visual()
	if phase == "dungeon" and args.has("--boss-only") and not _bosses.is_empty() and _bosses.values()[0].t_dead > 0.0:
		next_phase("done")


func _main_boss() -> Enemy:
	for id in _boss_nodes:
		var e = _boss_nodes[id]
		if is_instance_valid(e) and not e.is_dead() and e.is_inside_tree() and _bosses[id].start >= 0.0:
			return e
	return null


## As fault_ceiling.gd's: the share of this blow the skilled player takes, rolled.
func _rolled(r: Dictionary) -> float:
	if _hand != null:
		return 1.0   # it was really there to be hit
	var share := 1.0
	if r.get("dot", false):
		share = DODGE_TAKEN
	elif r.get("hazard", false):
		share = 1.0 if _dice.randf() < TRAP_TAKEN else 0.0
	elif r.get("telegraphed", false):
		share = 1.0 if _dice.randf() < DODGE_TAKEN else 0.0
	elif r.get("guardable", false):
		var x := _dice.randf()
		if x < PARRIED:
			share = 0.0
		elif x < PARRIED + GUARDED:
			share = 1.0 if r.get("blocked", false) else Tuning.GUARD_DAMAGE_MULT
	if _main_boss() != null:
		if r.get("dot", false):
			return share * BOSS_CARE
		return share if _dice.randf() < BOSS_CARE else 0.0
	return share


## `damaged` fires after the HP is off and before the death check, so what a person would have avoided goes back here.
func _person_blow(_w, r: Dictionary) -> void:
	if r.get("heal", false):
		_hp = arena.player.hp
		return
	var p: PlayerController = arena.player
	var dmg := float(r.get("damage", 0))
	var share := _rolled(r)
	if share <= 0.0 and p.barrier < _ward:
		p.barrier = _ward
	var full := p.hp + dmg if p.hp > 0.0 else _hp
	p.hp = maxf(0.0, minf(full, p.max_hp) - dmg * share)
	_ward = p.barrier
	if _hand != null and r.get("guarded", false):
		_hand.tally.guarded += 1
	_note_fight()
	if not _fight_rec.is_empty():
		_fight_rec.took += dmg * share / p.max_hp
		_fight_rec.top = maxf(_fight_rec.top, dmg * share / p.max_hp)
		_fight_rec.low = minf(_fight_rec.low, p.hp / p.max_hp)
	if p.hp <= 0.0:
		var by: String = r.get("by", "trap" if r.get("hazard", false) else ("status" if r.get("dot", false) else "other"))
		if _notes != null:
			_notes.fell()   # it stands up again at once, so nobody dies
		_falls.append({"area": _area(), "by": by, "t": snappedf(_clock, 0.1), "blow": snappedf(dmg / p.max_hp, 0.01), "boss": _main_boss() != null})
		if not _fight_rec.is_empty():
			_fight_rec.falls += 1
		var b := _main_boss()
		if b != null:
			_bosses[b.get_instance_id()].falls += 1
		p.hp = p.max_hp
		p.statuses.active.clear()
		var room := _area()
		if _wall > 0 and phase == "dungeon" and room != "N:open" and _falls.filter(func(x): return x.area == room).size() >= _wall:
			_walled = room
	_hp = p.hp


## An enemy it can't get at (left over the far side of a jump course): after a minute as the nearest one with not a scratch taken,
## a person walks on. Bosses are never passed by.
const PASS_AFTER := 60.0
var _unhurt: Dictionary = {}   # instance id -> [hp, seconds chased]
var _sunk := 0   # times the Matriarch pressed the player under her floor
var passed_by := 0


func _passes_by(e: Node3D) -> bool:
	return _person and _unhurt.has(e.get_instance_id()) and _unhurt[e.get_instance_id()][1] >= PASS_AFTER


## The Matriarch's eruption can press a player standing on her spot down through the arena's floor (step 431, reported): put back on
## top and counted, or the bot is stuck under the floor for the rest of the fight.
func _climb_out(player: PlayerController) -> void:
	if _main_boss() is GloamMatriarch and player.global_position.y < -0.6:
		player.global_position.y = 0.1
		player.snap_visual()
		_sunk += 1

func _count_chase(player: PlayerController, delta: float) -> void:
	var e := _nearest_enemy(player, 22.0) as Enemy
	if e == null or _boss_nodes.has(e.get_instance_id()):
		return
	var id := e.get_instance_id()
	if not _unhurt.has(id) or _unhurt[id][0] != e.hp:
		_unhurt[id] = [e.hp, 0.0]
	_unhurt[id][1] += delta
	if _unhurt[id][1] >= PASS_AFTER:
		passed_by += 1
		print("passed by %s at %s: a minute's chase and not a scratch" % [e.kind, e.global_position])


## A blow either way: opens a fight or keeps it going.
func _note_fight() -> void:
	var area := _area()
	if area == "":
		return
	if _fight_rec.is_empty():
		_fight_rec = {"area": area, "from": _clock, "last": _clock, "low": arena.player.hp / arena.player.max_hp, "took": 0.0, "top": 0.0, "kills": 0, "falls": 0}
	elif not _fight_rec.area.contains("ambush"):
		_fight_rec.area = area
	_fight_rec.last = _clock


func _track_fight() -> void:
	if _fight_rec.is_empty() or _clock - _fight_rec.last < FIGHT_GAP:
		return
	_close_fight()


func _close_fight() -> void:
	if _fight_rec.is_empty():
		return
	_fight_rec["dur"] = snappedf(_fight_rec.last - _fight_rec.from, 0.1)
	for k in ["from", "last", "low", "took", "top"]:
		_fight_rec[k] = snappedf(_fight_rec[k], 0.001)
	_fights.append(_fight_rec)
	_fight_rec = {}


## Every main boss met: when it was first struck, how long each phase lasted, the moves it finished in each and how long it was held.
func _track_bosses(delta: float) -> void:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not e.kind in MAIN_BOSSES or _bosses.has(e.get_instance_id()):
			continue
		var rec := {"kind": e.kind, "lv": e.level, "hp": roundi(e.max_hp), "start": -1.0, "t_dead": -1.0, "phases": {}, "held": {}, "moves": {}, "falls": 0}
		_bosses[e.get_instance_id()] = rec
		_boss_nodes[e.get_instance_id()] = e
		e.damaged.connect(func(_w, r):
			if rec.start < 0.0 and float(r.get("damage", 0)) > 0.0:
				rec.start = _clock)
		e.died.connect(func(_w): rec.t_dead = _clock)
	for id in _bosses:
		var rec: Dictionary = _bosses[id]
		var e = _boss_nodes[id]
		if rec.start < 0.0 or rec.t_dead > 0.0 or not is_instance_valid(e) or e.is_dead() or e.get("phase") == null:
			continue
		var ph := str(e.phase)
		rec.phases[ph] = snappedf(rec.phases.get(ph, 0.0) + delta, 0.001)
		var pr = e.get("pressure")
		if pr is RoyalPressure and pr.holding():
			rec.held[ph] = snappedf(rec.held.get(ph, 0.0) + delta, 0.001)
		var now := {}
		for k in ROYAL_MOVES:
			if e.get(k) != null:
				now[k] = int(e.get(k))
		rec.moves[ph] = now   # running totals at the end of the phase


# --- Per-frame tracking ----------------------------------------------------------------------------

func _track(player: PlayerController) -> void:
	var area := _area()
	Reactions.tally_area = area   # reactions and statuses landed on enemies, per area
	if area == "":
		return
	if not _area_level.has(area):
		_area_level[area] = arena.progress.level
		_area_tech[area] = _tech_now()
	if arena.progress.level > _last_level:
		# A level up refills HP in the game, so it refills the simulated players too.
		_last_level = arena.progress.level
		for s in _sims.values():
			s.pool = 1.0
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		var id: int = e.get_instance_id()
		if _seen.has(id):
			continue
		var rec := {"kind": e.kind, "v": e.get("variant"), "lv": e.level, "area": area, "hp": e.max_hp,
			"first": -1.0, "t": -1.0, "hits": 0, "top": 0.0}
		_seen[id] = rec
		if _soft < 1.0:
			e.max_hp *= _soft
			e.hp = minf(e.hp, e.max_hp)
		var lv: Array = _enemy_levels.get(area, [999, 0])
		_enemy_levels[area] = [mini(lv[0], e.level), maxi(lv[1], e.level)]
		e.damaged.connect(func(_w, r):
			var dmg := float(r.get("damage", 0))
			if dmg > 0.0:
				_note_fight()
				rec.hits += 1   # hits to kill: every blow that did damage (step 45 C)
				rec.top = maxf(rec.top, dmg / maxf(rec.hp, 1.0))   # the biggest single blow, share of max HP
			if rec.first < 0.0 and dmg > 0.0:
				rec.first = _now())
		if e is SpireLeviathan:
			e.aimed_miss.connect(func(pl, r): if pl == arena.player: _on_hit_taken(pl, r, false))
		e.died.connect(func(_w):
			var at_siege: bool = phase == "field" and is_instance_valid(arena.field) and arena.field.siege != null and arena.field.siege.active()
			var before := _shards_seen()
			_shards_fell(&"siege" if at_siege else &"enemies")
			if e is Enemy and e.reward_mult > 0.0:
				_src["siege_bodies" if at_siege else "bodies"] += 1
				if _shards_seen() == before:   # a field's packs tell this tool before the arena: its crystals are still to come
					_owed.append([&"siege" if at_siege else &"enemies", e.global_position])
			if rec.first >= 0.0 and rec.t < 0.0:
				rec.t = snappedf(_now() - rec.first, 0.01)
				if not _fight_rec.is_empty():
					_fight_rec.kills += 1
				_kills.append(rec))
	var banked: int = arena.progress.shards_banked
	_src.goals += maxi(0, banked - _last_bank) if _last_bank >= 0 else 0
	_last_bank = banked
	_shards_fell(&"floor")
	if _clock - _src_beat > 20.0:
		_src_beat = _clock
		print("SRC %.0f %s" % [_clock, JSON.stringify(_src)])
	for n in arena.get_children():
		if n is Pickup and n.kind == Pickup.Kind.ITEM and not _pickups_seen.has(n.get_instance_id()):
			_pickups_seen[n.get_instance_id()] = true
			var l: Dictionary = n.loot
			var item = l.get("item")
			var row := {"area": area, "type": l.get("type", "?")}
			if item is GearItem:
				row.type = "weapon" if item.is_weapon() else "armor"
				row.rarity = int(item.rarity)
				row.grade = int(item.grade())
				_src.scrap += Dismantle.shards(item)
				row.sell = item.sell_price()   # step 198: what selling every dropped piece would add
			elif item is ChipDef:
				row.grade = int(item.grade)
			_loot.append(row)
	var p: PlayerProgress = arena.progress
	var now := {"gold": p.gold, "shards": p.shards_carried + p.shards_banked, "xp": _total_xp(p.level, p.xp)}
	if not _last_econ.is_empty():
		var key := area.get_slice(":", 0)
		var ec: Dictionary = _econ.get(key, {"gold": 0, "shards": 0, "xp": 0})
		for k in now:
			ec[k] += maxi(0, now[k] - _last_econ[k])
		_econ[key] = ec
	_last_econ = now
	# Shrines restore you: so do they for the simulated players.
	if phase in ["dungeon", "hard_run"]:
		var d = _first_dungeon if phase == "dungeon" else _hard_dungeon   # step 343: a sanctum is no DrownedSpire
		if is_instance_valid(d) and d.get("run") != null and d.run.checkpoint != _checkpoint:
			_checkpoint = d.run.checkpoint
			for s in _sims.values():
				s.pool = 1.0


## Counts the shard crystals that appeared since the last look, as `source`'s (a kill's fall before its own `died` reaches the tool).
func _shards_fell(source: StringName) -> void:
	for n in arena.get_children():
		if n is Pickup and n.kind == Pickup.Kind.SHARDS and not _pickups_seen.has(n.get_instance_id()):
			_pickups_seen[n.get_instance_id()] = true
			var whose := source
			if source == &"floor":
				for o in _owed:
					if Vector2(n.global_position.x - o[1].x, n.global_position.z - o[1].z).length() < 1.0:
						whose = o[0]
			_src[whose] += n.amount
	if source == &"floor":
		_owed.clear()


func _shards_seen() -> int:
	return _src.enemies + _src.siege + _src.floor


## Game time (summed frame deltas, as the smoke run's boss fight times are).
func _now() -> float:
	return _clock


func _total_xp(level: int, xp: int) -> int:
	var t := xp
	for l in range(1, level):
		t += Leveling.xp_to_next(l)
	return t


## landed = false: a boss blow aimed at the bot that it walked out of (SpireLeviathan.aimed_miss).
## The bot never dodges on purpose, so it counts for the dodger and the skilled player (who step out
## of their own share of telegraphs), not for the bot's own figures.
func _on_hit_taken(_w, r: Dictionary, landed: bool = true) -> void:
	if r.get("heal", false):
		return
	var area := _area()
	if area == "" or (_hand != null and not landed):
		return
	var real_hp: float = arena.player.stats.hp
	var dmg := float(r.get("damage", 0))
	# Hazards hit for a share of max HP, and the immortal bot's max HP is huge: rescale. So does
	# the poison a spore cloud leaves (its ticks come from max HP too); a real tick, one frame of
	# a hit's damage over time, never comes near a whole real max HP.
	if r.get("hazard", false) or (r.get("dot", false) and dmg > real_hp):
		dmg = dmg / arena.player.max_hp * real_hp
	var h: Dictionary = _hits.get(area, {"all": 0.0, "plain": 0.0, "skilled": 0.0, "hp": real_hp, "n": 0})
	var plain: bool = not r.get("telegraphed", false)
	var skill := _skilled_share(r, plain)
	if not landed:
		h.missed = h.get("missed", 0.0) + dmg / real_hp
		h.dodge = h.get("dodge", 0.0) + dmg / real_hp * (1.0 if plain else DODGE_TAKEN)
		h.skilled = h.get("skilled", 0.0) + dmg / real_hp * skill
		_hits[area] = h
		_sim_hit("dodger", dmg / real_hp * (1.0 if plain else DODGE_TAKEN), area, real_hp)
		_sim_hit("skilled", dmg / real_hp * skill, area, real_hp)
		return
	h.all += dmg / real_hp
	h.n += 1
	h.hp = real_hp
	if plain:
		h.plain += dmg / real_hp
	h.skilled = h.get("skilled", 0.0) + dmg / real_hp * skill
	if _hand != null:
		var w := "%s | %s" % [r.get("by", "-"), _hand.why(arena.player, r)]
		var whys: Dictionary = h.get("why", {})
		var seen: Array = whys.get(w, [0.0, 0])
		whys[w] = [snappedf(seen[0] + dmg / real_hp, 0.001), seen[1] + 1]
		if OS.get_environment("HANDLOG") == "1":
			var p: PlayerController = arena.player
			print("HIT %.1f %s %s %d%% at %s cd %.2f guard %s jolt %.2f slow %.2f stick %s | marks %s | beams %s" % [_clock, area, w, roundi(dmg / real_hp * 100.0),
				p.global_position.snapped(Vector3.ONE * 0.1), p._swing_cd, p.guarding, p._jolt_t, p.move_mult(), _hand.stick.snapped(Vector3.ONE * 0.1),
				_hand._marks.values().filter(func(m): return AttackTelegraph.inside(m.g, p.global_position, 1.0)).map(func(m): return [m.g.shape, m.how, snappedf(m.lands, 0.01), snappedf(m.room, 0.01), snappedf(_hand._clock - m.covered, 0.01), m["in"], m.has("gone")]),
				get_nodes_in_group("water_tornado").map(func(t): return snappedf(t.global_position.distance_to(p.global_position), 0.1))])
		h.why = whys
	if r.get("hazard", false):
		h.trap = h.get("trap", 0.0) + dmg / real_hp
	# Step 385: which kind the skilled player's damage comes from, and the biggest single blow.
	var by: String = r.get("by", "trap" if r.get("hazard", false) else ("status" if r.get("dot", false) else "other"))
	if by == "status":
		by = "drain" if r.get("drain", false) else _worst_status()
	var src: Dictionary = h.get("by", {})
	var row: Array = src.get(by, [0.0, 0, 0.0])   # skilled share, hits, biggest blow
	src[by] = [row[0] + dmg / real_hp * skill, row[1] + 1, maxf(row[2], dmg / real_hp)]
	h.by = src
	if dmg / real_hp >= BIG_BLOW and not r.get("hazard", false):   # step 390: what makes one room a run spike
		_print_big(area, by, dmg / real_hp, r)
	_hits[area] = h
	_sim_hit("bot", dmg / real_hp, area, real_hp)
	_sim_hit("dodger", dmg / real_hp * (1.0 if plain else DODGE_TAKEN), area, real_hp)
	_sim_hit("skilled", dmg / real_hp * skill, area, real_hp)


## Step 390: everything that feeds one very big blow: who threw it, its trait and buffs, and what the player had left to stop it.
func _print_big(area: String, by: String, share: float, r: Dictionary) -> void:
	var p: PlayerController = arena.player
	var e := p._last_attacker as Enemy if is_instance_valid(p._last_attacker) else null
	var who := "attacker gone"
	if e:
		who = "%s Lv %d %s traits [%s] STR %d dmg x%.2f" % [e.kind, e.level, Enums.Variant.keys()[e.variant], EliteTraits.describe(e.traits),
			roundi(e.stats.strength), e.dmg_mult]
	print("BIG BLOW %s: %s took %d%% of HP (telegraphed %s, crit %s, blocked %s) | last attacker %s | player DEF %d SPI %d, statuses %s" % [area, by,
		roundi(share * 100.0), r.get("telegraphed", false), r.get("crit", false), r.get("blocked", false), who, roundi(p.stats.defense),
		roundi(p.stats.spirit), p.statuses.active.keys().map(func(k): return Enums.Status.keys()[k])])


## Step 390: which status a tick of damage over time mostly comes from.
func _worst_status() -> String:
	var active: Dictionary = arena.player.statuses.active
	var worst := "status"
	var most := 0.0
	for k in active:
		var sum := 0.0
		for d in active[k].dps:
			sum += d
		if sum > most:
			most = sum
			worst = "status %s" % String(Enums.Status.keys()[k]).to_lower()
	return worst


## The share of a hit the skilled player still takes: traps and telegraphs are mostly stepped out of;
## blows and shots are parried (nothing), guarded (a passive block already cut it, so the guard
## adds nothing then) or eaten; anything else (spells, poison ticks) lands as it is.
func _skilled_share(r: Dictionary, plain: bool) -> float:
	if _hand != null:
		return 1.0   # it already dodged, guarded and parried what it could
	if r.get("hazard", false):
		return TRAP_TAKEN
	if not plain:
		return DODGE_TAKEN
	if not r.get("guardable", false):
		return 1.0
	var guard := 1.0 if r.get("blocked", false) else Tuning.GUARD_DAMAGE_MULT
	return GUARDED * guard + (1.0 - PARRIED - GUARDED)


# --- Simulated players: HP pool, disks, knock-outs -------------------------------------------------

func _reset_sims() -> void:
	for n in ["bot", "dodger", "skilled"]:
		_sims[n] = _sims.get(n, {"runs": []})
		var s: Dictionary = _sims[n]
		if s.has("pool"):
			s.runs.append({"kos": s.kos, "disks": s.disks_used})
		s.pool = 1.0
		s.disks = RUN_DISKS
		s.disks_used = 0
		s.kos = []


func _sim_hit(n: String, share: float, area: String, real_hp: float) -> void:
	var s: Dictionary = _sims[n]
	s.pool -= share
	if s.pool <= 0.0:
		s.kos.append(area)
		s.pool = 1.0   # back at the shrine with full HP
	elif s.pool < DISK_AT and s.disks > 0 and area.contains(":") and area.get_slice(":", 1) != "open":
		s.disks -= 1
		s.disks_used += 1
		s.pool = minf(1.0, s.pool + 450.0 / real_hp)


# --- The Hard run ----------------------------------------------------------------------------------

func _hard_run(player: PlayerController) -> void:
	if phase_frame == 0:
		return   # switched mid-frame: start on the next one
	if phase_frame == 1:
		if OS.get_environment("BALANCE_VERY_HARD") == "1":
			# P1: play the same run on Very Hard, as a player who has cleared Hard (about Lv 30).
			arena.progress.record_clear(DrownedSpire.ID, 900.0, Enums.Mode.HARD)
			arena.progress.level = maxi(arena.progress.level, 30)
			arena.set_mode(Enums.Mode.VERY_HARD)
		_clear_enemies()
		_hard_dungeon = arena.dungeon
		_route = _hard_dungeon.route()
		_wp = 0
		_boss_seen = null
		_portal_note = false
		_nav.clear()
		_equip_best(player)
		_apply_build(player)
		player.recompute_stats(true)
		arena.enter_dungeon(player)   # the gate leads to a place of its own now
		print("BALANCE hard run: Lv %d, %s, HP %d" % [arena.progress.level, player.weapon_item.full_name(), player.stats.hp])
		return
	var d := _hard_dungeon
	if not is_instance_valid(d) or d.is_queued_for_deletion():
		_hard_record = arena.last_result
		next_phase("done")
		return
	for r in d.rooms:
		if r.is_sealed() and r.room_id in [&"sluice", &"boss"]:
			_hard_time[r.room_id] = _hard_time.get(r.room_id, 0.0) + get_process_delta_time_safe()
			# The boss's openings (stranded, toppled): the balance report judges its damage per second
			# of the rest (step 47).
			if r.room_id == &"boss" and is_instance_valid(_boss_seen) and _boss_seen.is_open():
				_hard_time[&"boss_open"] = _hard_time.get(&"boss_open", 0.0) + get_process_delta_time_safe()
	if d.portal and _bag_full(player) and _junk(player) != null:
		player.progress.inventory.gear.erase(_junk(player))
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is SpireLeviathan:
			_boss_seen = e
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_fight(player, nearest)
		return
	for t in d.triggers:
		if t.logic.state == AmbushRoomState.State.SEALED and t.alive() > 0:
			for e in arena.get_tree().get_nodes_in_group(t.group_name()):
				if not e.is_dead():
					_fight(player, e)
					return
	var item := _nearest_item(player, 16.0)
	if item:
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		_walk_to(player, item.global_position)
		return
	if d.portal:
		_walk_to(player, d.portal.global_position)
		return
	if _wp >= _route.size():
		return
	var wp: Dictionary = _route[_wp]
	if wp.get("action", "") == "jump":
		_wp = _jump_step(player, _route, _wp)   # smoke_arena's, shared with the jump gallery's JumpBot
		return
	if wp.get("action", "") == "hook":
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		return
	if _flat_dist(player.global_position, wp.at) > 0.8:
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"trial":
			if d.trial.state not in [Trial.State.WON, Trial.State.LOST]:
				return
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"lever":
			d.floodgate_lever.interact(player)
		"shortcut":
			d.shortcut_lever.interact(player)
		"shrine":
			d.shrine.interact(player)
		"shrine2":
			d.shrine2.interact(player)
		"door":
			if not d.key_door.is_open:
				d.key_door.interact(player)
				if not d.key_door.is_open:
					return
		"boss":
			if not _boss_seen or not _boss_seen.is_dead():
				return
	_wp += 1


## On Hard the bot plays like a player who has looted the Normal run: its best weapon in each
## family it cycles through, and its best armor.
func _cycle_weapons(player: PlayerController) -> void:
	if phase != "hard_run":
		super(player)
		return
	if frames % 900 != 1:
		return
	var fam: String = ["Longblade", "Double-Head Axe", "Handcannon"][_weapon_cycle % 3]
	_weapon_cycle += 1
	var best: GearItem = null
	for g in player.progress.inventory.weapons():
		if g.weapon.family == fam and Equipment.blocker(g, player.progress) == "" and (best == null or g.atk() > best.atk()):
			best = g
	if best:
		player.equip_weapon(best)


func _equip_best(player: PlayerController) -> void:
	var p := player.progress
	var blade: GearItem = null
	for g in p.inventory.weapons():
		if g.weapon.family == "Longblade" and Equipment.blocker(g, p) == "" and (blade == null or g.atk() > blade.atk()):
			blade = g
	if blade:
		player.equip_weapon(blade)
	for slot in [ArmorDef.Slot.CORE, ArmorDef.Slot.BOARD]:
		var best: GearItem = null
		for g in p.inventory.armor(slot):
			if Equipment.blocker(g, p) == "" and (best == null or g.stat_bonus().defense > best.stat_bonus().defense):
				best = g
		if best and not p.equipment.is_equipped(best):
			player.toggle_armor(best)
