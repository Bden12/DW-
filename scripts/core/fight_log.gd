class_name FightLog
extends Node
## Step 603: how fights really go, one JSON line a fight in user://fight_log.jsonl on this computer. Off unless SWITCH is there, a file
## the owner has on their own PC (owner, 29 Dec 2026: "only run it on my PC"); no build or menu makes it. Nothing is sent anywhere and
## nothing that names the player is written. It only looks: no dice, no change to a fight, so a seeded bot run is the same with it.
## The balance bot is watched by this same log (tools/balance_run.gd --fight-log), so a person and a bot are measured alike and
## tools/fight_fit.py can give the bot the person's hands.
##
## A row: v, at (date), game, who, place, mode, level, weapon, hp (max), secs, foes {kind: n met}, boss {kind, left}, fell, run (challenge),
##   taken {plain, mark, guarded, floor, status}: shares of max HP; hits; disks; heal_at [HP share when one was drunk];
##   blows {parried, guarded, hit, clear}: every blow aimed at the player that landed within reach, and what met it;
##   lead [s from the guard's press to the blow]; swung (blows it was mid-swing for); swings; gap [s from ready to the next swing];
##   marks {out, parried, guarded, hit, none}: red marks that opened on the player; react [s until it ran for the edge it left by].

const PATH := "user://fight_log.jsonl"
const SWITCH := "user://fight_log.on"   # an empty file: this PC keeps the log
const VERSION := 1
const FULL := 4000000        # bytes: a file past this starts over, the old one kept beside it as .old
const QUIET := 5.0           # s without a blow either way: the fight is over
const REACH := 5.0           # a blow booked from further off than this won't land
const SETTLE := 0.15         # s after a blow's time before its answer is read
const LEAD_MOST := 1.2       # a press longer before the blow than this was for something else
const GAP_MOST := 0.8        # a longer wait between swings was a choice
const RUNNING := 1.0         # m/s towards the edge that counts as running for it
const LISTS := ["heal_at", "lead", "gap", "react"]

var path := PATH
var who := "player"
var arena: Node
var player: PlayerController
var rows := 0                # fights written since it started
var _t := 0.0
var _fight := {}
var _touched := 0.0
var _blows := {}             # id -> {kind, first, last, near, swung}
var _marks := {}             # telegraph id -> {shown, lands, g, path: [[t, velocity]], at}
var _hits: Array = []        # [t, by, guarded, telegraphed]
var _press := -9.0           # when the guard last went up
var _caught := -9.0          # ... the press of the last parry
var _parries := 0
var _guarding := false
var _cd := 0.0
var _ready_at := -1.0
var _disks := 0
var _share := 1.0


## Only where the switch is, and only a game somebody plays: not a tool or a test (they run a script of their own as the tree, or have
## no screen).
static func wanted(a: Node, switch: String = SWITCH) -> bool:
	return FileAccess.file_exists(switch) and a.use_save and DisplayServer.get_name() != "headless" and a.get_tree().get_script() == null


func start(a: Node, by: String = "player", file: String = PATH) -> void:
	arena = a
	who = by
	path = file
	process_physics_priority = 1000   # after everyone has moved
	_trim()   # the player is met on the first look: a tool adds this before the scene is ready


func _follow(p: PlayerController) -> void:
	player = p
	_parries = p.parries
	_disks = _drunk()
	_share = p.hp / maxf(p.max_hp, 1.0)
	p.damaged.connect(_on_damaged)
	p.weapon_hit.connect(_on_weapon_hit)
	p.died.connect(func(_w): fell())


func _physics_process(delta: float) -> void:
	if is_instance_valid(arena) and is_instance_valid(arena.player):
		look(delta)


## One look round. The clock is the fights' own: it stops with a pause.
func look(delta: float) -> void:
	_t += delta
	if arena.player != player:
		_follow(arena.player)
	if not _fight.is_empty() and (_t - _touched > QUIET or place() != _fight.place):
		_close()
	_look_hands()
	_look_blows()
	_look_winds()
	_look_marks()
	_settle()
	_hits = _hits.filter(func(h): return h[0] > _t - 2.0)
	_share = player.hp / maxf(player.max_hp, 1.0)


func _exit_tree() -> void:
	if not _fight.is_empty():
		_close()


# --- A fight -----------------------------------------------------------------------------------------

## Where: "dell", "wager", "fault", "deep", "ordeal", "<region>:field", "<dungeon>:<sealed room or open>"; "" in camp.
func place() -> String:
	for k in ["dell", "wager", "fault", "deep", "ordeal"]:
		if arena.call("in_" + k):
			return k
	var z: String = arena.zone_at(player.global_position)
	if z == "camp":
		return ""
	if z == "dungeon" and is_instance_valid(arena.dungeon):
		for r in arena.dungeon.rooms + arena.dungeon.secret_rooms:
			if r.is_sealed():
				return "%s:%s" % [arena.dungeon.dungeon_id, r.room_id]
		return "%s:open" % arena.dungeon.dungeon_id
	return "%s:field" % arena.region


func _touch() -> void:
	_touched = _t
	if not _fight.is_empty():
		return
	var w: WeaponDef = player.weapon
	_fight = {"v": VERSION, "at": Time.get_datetime_string_from_system(false, true), "game": str(ProjectSettings.get_setting("application/config/version", "")),
		"who": who, "place": place(), "mode": int(arena.mode), "level": arena.progress.level, "weapon": w.family if w != null else "", "hp": roundi(player.max_hp),
		"secs": _t, "foes": {}, "boss": {}, "fell": false, "run": arena.progress.challenge != null,
		"taken": {"plain": 0.0, "mark": 0.0, "guarded": 0.0, "floor": 0.0, "status": 0.0}, "hits": 0, "disks": 0, "heal_at": [],
		"blows": {"parried": 0, "guarded": 0, "hit": 0, "clear": 0}, "lead": [], "swung": 0, "swings": 0, "gap": [],
		"marks": {"out": 0, "parried": 0, "guarded": 0, "hit": 0, "none": 0}, "react": []}


func _close() -> void:
	var f := _fight
	_fight = {}
	if f.place == "":
		return   # sparring in camp
	f.secs = snappedf(maxf(_touched - f.secs, 0.0), 0.1)
	for k in f.taken:
		f.taken[k] = snappedf(f.taken[k], 0.001)
	for k in LISTS:
		f[k] = f[k].map(func(x): return snappedf(x, 0.001))
	if f.boss.has("node"):
		var b = f.boss.node.get_ref()
		f.boss = {"kind": f.boss.kind, "left": snappedf(b.hp / maxf(b.max_hp, 1.0), 0.01) if b != null else 0.0}
	f.foes = f.foes.values().reduce(func(sum, kind):
		sum[kind] = sum.get(kind, 0) + 1
		return sum, {})
	rows += 1
	_write(JSON.stringify(f))


func _met(e: Enemy) -> void:
	_touch()
	_fight.foes[e.get_instance_id()] = e.kind
	if e.boss_rank != "":
		_fight.boss = {"kind": e.kind, "node": weakref(e)}


func _on_weapon_hit(target: Combatant, _r: Dictionary, _tech: float) -> void:
	if target is Enemy:
		_met(target)


## Knocked out: the fight ends here.
func fell() -> void:
	_touch()
	_fight.fell = true
	_close()


func _on_damaged(_w, r: Dictionary) -> void:
	if r.get("heal", false) or r.get("damage", 0) <= 0:
		return
	_touch()
	var kind := "plain"
	if r.get("hazard", false):
		kind = "floor"
	elif r.get("dot", false):
		kind = "status"
	elif r.get("guarded", false):
		kind = "guarded"
	elif r.get("telegraphed", false) and not r.get("guardable", false):
		kind = "mark"
	_fight.taken[kind] += float(r.damage) / maxf(player.max_hp, 1.0)
	if kind in ["floor", "status"]:
		return
	_fight.hits += 1
	_hits.append([_t, r.get("by", ""), r.get("guarded", false), kind == "mark"])


# --- What the hands do -------------------------------------------------------------------------------

func _look_hands() -> void:
	if player.guarding and not _guarding:
		_press = _t
	_guarding = player.guarding
	if player.parries != _parries:
		_parries = player.parries
		_caught = _press
		_touch()
	var cd: float = player._swing_cd
	if cd > _cd + 0.02 and not player.guarding:
		if not _fight.is_empty():
			_fight.swings += 1
			if _ready_at >= 0.0 and _t - _ready_at <= GAP_MOST:
				_fight.gap.append(_t - _ready_at)
		for b in _blows.values():
			if b.near and b.first > _t and b.first - _t < cd:
				b.swung = true
		_ready_at = -1.0
	elif cd <= 0.0 and _cd > 0.0:
		_ready_at = _t
	if player.guarding or player._cast_lock > 0.0 or player.is_jolted():
		_ready_at = -1.0
	_cd = cd
	var drunk := _drunk()
	if drunk > _disks and player.hp / maxf(player.max_hp, 1.0) > _share:
		_touch()
		_fight.disks += 1
		_fight.heal_at.append(_share)
	_disks = drunk


func _drunk() -> int:
	return arena.progress.kills.get(&"disk_used", 0)


# --- Blows -------------------------------------------------------------------------------------------

## What regular enemies booked on the player (a booking with a red shape is a mark's business).
func _look_blows() -> void:
	var now := GroupTactics.now()
	for b in GroupTactics._booked.get(player.get_instance_id(), []):
		var e = b.who.get_ref()
		if b.hits.is_empty() or not b.shapes.is_empty() or not e is Enemy:
			continue
		_blow("%d:%d" % [b.team, e.get_instance_id()], e, b.hits[0][0] - now, b.hits[b.hits.size() - 1][1] - now, b.flying or b.sure)


## A boss's plain blow, off its wind-up: bosses book nothing.
func _look_winds() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.boss_rank != "" and e._state == Enemy.State.WINDUP and e.target == player and not e.is_dead():
			var span: Array = e._blow_span(e._timer)
			_blow("%d:wind" % e.get_instance_id(), e, span[0], span[1], false)


func _blow(id: String, e: Enemy, first: float, last: float, sure: bool) -> void:
	if not _blows.has(id):
		if last < 0.0:
			return
		_blows[id] = {"kind": e.kind, "who": weakref(e), "near": false, "swung": false, "first": 0.0, "last": 0.0, "seen": 0.0}
	var b: Dictionary = _blows[id]
	if first > 0.0:   # its reach is read as it lands
		b.near = sure or _flat(e.global_position, player.global_position).length() <= REACH + (e.hit_radius() if e.boss_rank != "" else 0.0)
	b.first = _t + first
	b.last = _t + last
	b.seen = _t


func _settle() -> void:
	for id in _blows.keys():
		var b: Dictionary = _blows[id]
		if b.seen < _t and b.seen < b.first - 0.05:   # called off
			_blows.erase(id)
			continue
		if _t < b.last + SETTLE:
			continue
		_blows.erase(id)
		if not b.near:
			continue
		var hit := _hits.filter(func(h): return h[1] == b.kind and not h[3] and h[0] > b.first - 0.1 and h[0] <= b.last + SETTLE)
		var how := "clear"
		if _parried(b.first):
			how = "parried"
		elif not hit.is_empty():
			how = "guarded" if hit.all(func(h): return h[2]) else "hit"
		_touch()
		var e = b.who.get_ref()
		if e != null:
			_met(e)
		_fight.blows[how] += 1
		_fight.swung += int(b.swung)
		if b.first - _press < LEAD_MOST and b.first - _press > -SETTLE:
			_fight.lead.append(b.first - _press)


## Did the last press that caught something catch a blow landing at `at`? One press can catch several.
func _parried(at: float) -> bool:
	return at - _caught > -0.1 and at - _caught < Tuning.PARRY_WINDOW + 0.1


# --- Red marks ---------------------------------------------------------------------------------------

func _look_marks() -> void:
	var live := {}
	for t in get_tree().get_nodes_in_group(AttackTelegraph.GROUP):
		if not t is AttackTelegraph or not t.is_danger() or absf(t.global_position.y - player.global_position.y) > 4.0:
			continue
		var id: int = t.get_instance_id()
		live[id] = true
		var g: Dictionary = t.outline()
		var on := AttackTelegraph.inside(g, player.global_position, player.telegraph_margin())
		if not _marks.has(id):
			_marks[id] = {"shown": _t, "mine": on, "path": []}
		var m: Dictionary = _marks[id]
		m.lands = _t + t.duration - t._t
		if not m.mine:
			continue
		m.path.append([_t, Vector3(player.velocity.x, 0, player.velocity.z)])
		if not on:
			_touch()
			_fight.marks.out += 1
			var r := reaction(m.path, m.shown)
			if r >= 0.0:
				_fight.react.append(r)
			m.mine = false
	for id in _marks.keys():
		var m: Dictionary = _marks[id]
		if live.has(id) and _t < m.lands:
			continue
		if not m.mine or not live.has(id) and _t < m.lands - 0.1:   # left, never on it, or called off
			if not live.has(id):
				_marks.erase(id)
			continue
		if _t < m.lands + SETTLE:
			continue
		m.mine = false
		var hit := _hits.filter(func(h): return h[0] > m.lands - 0.1 and h[0] <= m.lands + SETTLE)
		_touch()
		_fight.marks["parried" if _parried(m.lands) else ("none" if hit.is_empty() else ("guarded" if hit.all(func(h): return h[2]) else "hit"))] += 1


## Seconds from `shown` until the run that left by this way began. -1: already running that way when it opened, so nothing to read.
static func reaction(steps: Array, shown: float) -> float:
	if steps.size() < 2:
		return -1.0
	var out: Vector3 = steps[steps.size() - 1][1]
	if out.length() < RUNNING:
		return -1.0   # carried or thrown out, or the mark moved off
	out = out.normalized()
	for i in range(steps.size() - 1, -1, -1):
		if (steps[i][1] as Vector3).dot(out) < RUNNING:
			return steps[i][0] - shown
	return -1.0


static func _flat(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0, b.z - a.z)


# --- The file ----------------------------------------------------------------------------------------

func _trim() -> void:
	var f := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if f == null or f.get_length() < FULL:
		return
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".old"))


## Written fight by fight, so a crash loses one. A file that can't be written is no reason to bother the player.
func _write(line: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(line)
	f.close()
