class_name SmokeBosses
extends RefCounted
## One boss fight on its own (step 596): `check.sh --region <key> --at <boss>`. The bot starts just inside the boss's room, from
## the region's entry fixture at the dungeon's top level, and the run ends when the room is cleared: a couple of minutes, where
## the whole dungeon takes up to twenty. The fight itself is played by the dungeon's own phase in smoke_arena.gd.
## Specimen Zero (`--at boss`), the Zenith Sovereign (`--at orrery`) and the second floors' Knellborn (`--at below`) have
## starts of their own.

## start point: its region, the room it stands in, `key` where the region has several dungeons, and which of the dungeon's own
## checks (parts of their names) judge the fight.
const STARTS := {
	"sluiceguard": {"region": "saltmere", "room": &"sluice", "kind": "Sluiceguard", "checks": []},
	"leviathan": {"region": "saltmere", "room": &"boss", "kind": "SpireLeviathan", "checks": []},
	"thornwarden": {"region": "gloamfen", "room": &"thornwarden", "kind": "Thornwarden", "checks": ["the Thornwarden fought", "the Thornwarden's room fought too"]},
	"matriarch": {"region": "gloamfen", "room": &"boss", "kind": "GloamMatriarch",
		"checks": ["the Gloam Matriarch fought", "the Bog Flood", "the gloom:"]},
	"nine": {"region": "aetherworks", "room": &"patient9", "kind": "PatientNine", "checks": ["Patient Nine fought", "Patient Nine's wall lasers fired"]},
	"custodian": {"region": "aetherworks", "room": &"custodian", "kind": "Custodian", "checks": ["the Custodian fought", "the Custodian's gantry fought too"]},
	"solarch": {"region": "skyreach", "key": "sun", "room": &"boss", "kind": "Solarch", "checks": ["it beamed", "the mirrors turned"]},
	"lunarch": {"region": "skyreach", "key": "moon", "room": &"boss", "kind": "Lunarch", "checks": ["the Lunarch"]},
	"astrarch": {"region": "skyreach", "key": "star", "room": &"boss", "kind": "Astrarch",
		"checks": ["the Astrarch fought", "all three phases"]},
}
const CAP := 900.0   # game seconds

var bot                  # smoke_arena.gd's SceneTree
var start: Dictionary
var room: AmbushRoom
var met := false
var t := 0.0             # game seconds since the start
var _over := 0.0


static func has(at: String) -> bool:
	return STARTS.has(at)


func begin(p_bot, player: PlayerController) -> bool:
	bot = p_bot
	start = STARTS[bot.region_at]
	if start.region != bot.region_key:
		print("FAIL --at %s belongs to --region %s" % [bot.region_at, start.region])
		return false
	var arena = bot.arena
	if OS.get_cmdline_user_args().has("--hard"):   # step 666: the same fight on Hard, run by hand (not a check.sh option)
		arena.progress.unlock_mode(Enums.Mode.HARD)   # step 664: the entry saves haven't, and set_mode then quietly stays on Normal
		arena.set_mode(Enums.Mode.HARD)
		bot._hook_region()
	if start.has("key"):   # a Skyreach sanctum: the tools and seals a player has by then
		player.progress.grant_tool(ToolItem.STARHOOK)
		player.progress.grant_tool(ToolItem.SUNLENS)
		arena.progress.quests_done[SkyreachField.TRIAL_FLAG] = true
		arena.dungeon_key = start.key
		arena.build_dungeon()
		bot._hook_region()
	arena.enter_dungeon(player)
	var d: DungeonBase = arena.dungeon
	if arena.zone != "dungeon" or d == null:
		return false
	for r in d.rooms:
		if r.room_id == start.room:
			room = r
	if room == null:
		return false
	player.progress.level = maxi(player.progress.level, d.zone_max)
	player.recompute_stats(true)
	player.global_position = _way_in(d)
	player.snap_visual()
	bot._route = [{"at": WorldPos.of(room) * Vector3(1, 0, 1)}]
	bot._wp = 0
	return room.contains(player.global_position)


## A few steps inside the room, on the side the dungeon's own route comes from.
func _way_in(d: DungeonBase) -> Vector3:
	var mid := WorldPos.of(room) * Vector3(1, 0, 1)
	var from := mid + Vector3(0, 0, 30)
	for wp in d.route():
		if not wp.has("at"):
			continue
		if room.contains(wp.at):
			break
		from = wp.at
	var dir := (from - mid) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.1 else Vector3(0, 0, 1)
	var out := mid
	for i in 40:   # walk out from the middle while it is still floor well inside the room
		var next := out + dir * 0.5
		var c := d.layout.cell_of(next)
		if not room.contains(next, 3.0) or not d.layout.is_floor(c.x, c.y):
			break
		out = next
	return out + Vector3(0, 0.1, 0)


## Before the dungeon's phase each frame: true once the fight is over.
func step(delta: float) -> bool:
	t += delta
	for e in bot.arena.get_tree().get_nodes_in_group(room.group_name()):
		var s: Script = e.get_script()
		met = met or (s != null and s.get_global_name() == StringName(start.kind))
	if bot._wp >= bot._route.size():   # between two waves nobody stands: the phase must not call that the route's end
		bot._wp = 0
	if room.is_cleared():
		_over += delta
	return _over > 0.5


func report(own: Dictionary) -> Dictionary:
	print("boss %s: %.0f s, player Lv %d, room %s" % [bot.region_at, t, bot.arena.progress.level, room.logic.state if room else "-"])
	if OS.get_cmdline_user_args().has("--hard"):
		print("boss %s: mode %s" % [bot.region_at, Enums.MODE_NAMES[bot.arena.mode]])
	var out := {"%s: started in its room from the entry fixture" % bot.region_at: bot.region_spawn_ok,
		"%s: it was met and fell" % bot.region_at: met and room != null and room.is_cleared()}
	for k in own:
		if start.checks.any(func(part): return String(k).contains(part)):
			out[k] = own[k]
	return out
