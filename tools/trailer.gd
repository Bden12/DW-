extends SceneTree
## Records one shot of the gameplay trailer with Godot's Movie Maker (tools/sh/trailer.sh runs
## every shot and cuts them together). The player is driven by a small autopilot: run to the
## nearest enemy, swing, cast now and then; HP is kept full so the shot never ends in a KO.
##   vista   — a slow orbit over the south meadows and the river (HUD off)
##   chasm   — running the track over the first meadow's trestle bridge
##   fight   — into the south bank pack: combos, spells, hitstop
##   parry   — a Gristlehop's bite parried, then the counter
##   hammer  — another pack, with the Warhammer's heavy swings
##   ambush  — the Drowned Spire's first ambush room sealing and its wave, with the axe
##   shock   — the shock panels flickering through their warning
##   boss    — the Spire Leviathan's arena: lightning and the boss bar
##   title   — the title screen's logo over the live backdrop (the end card)
## Usage (Movie Maker, Vulkan, xvfb): see tools/sh/trailer.sh.
##   godot --path . --write-movie out.avi --fixed-fps 30 --script res://tools/trailer.gd -- <shot> <seconds>
## Prints "REC <frame>" for the frame the shot starts on: the frames before it are the load.

const FPS := 30
const LEAD := 45   # frames between the setup and the start of the shot (things settle)

var arena: Node
var title: TitleScreen
var shot := "vista"
var seconds := 5.0
var frames := 0
var setup_at := -1
var rec_at := -1
var _cast_hold := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		shot = args[0]
	if args.size() > 1:
		seconds = float(args[1])
	if shot == "title":
		title = load("res://scenes/title.tscn").instantiate()
		title.save_path = "user://trailer_no_save.json"
		title.live = false
		root.add_child(title)
		return
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	arena.forced_field_hunt = 0
	arena.forced_field_events = []
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	if shot == "title":
		if frames == 2:
			rec_at = 40
			print("REC ", rec_at)
		return frames >= 40 + int(seconds * FPS)
	if frames == 1:
		arena.travel_to_region(arena.player, SaltmereFlats.ID)
		return false
	if arena.field == null or arena.dungeon == null:
		return frames > 3000
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if setup_at < 0:
		setup_at = frames
		_setup(player)
		if shot != "boss":
			rec_at = setup_at + LEAD
			print("REC ", rec_at)
	var t := float(frames - setup_at) / FPS
	if rec_at < 0 and _boss_up():
		rec_at = frames + 10
		print("REC ", rec_at)
	_act(player, t, delta)
	return rec_at > 0 and frames >= rec_at + int(seconds * FPS) or frames > 3000


## The boss shot starts once the Leviathan has risen; its lightning is called a moment later.
func _boss_up() -> bool:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is SpireLeviathan and not e.is_emerging():
			return true
	return false


func _setup(player: PlayerController) -> void:
	var f: SaltmereFlats = arena.field
	var l := f.layout
	var rig: CameraRig = arena.rig
	arena.hud.visible = false
	var at := Vector3.ZERO
	match shot:
		"vista":
			at = l.center(30, 21)
			rig.distance = 46.0
			rig.pitch_degrees = 36.0
			rig.yaw = deg_to_rad(10.0)
			arena.apply_look(1.0)
		"chasm":
			_route = f.nav_path(l.center(22, 39), l.center(9, 31))
			var best := 0
			for i in _route.size():
				if _route[i].distance_to(l.center(15, 31)) < _route[best].distance_to(l.center(15, 31)):
					best = i
			# Start a few metres back from the bridge.
			_ri = best
			while _ri > 0 and _route[_ri].distance_to(_route[best]) < 9.0:
				_ri -= 1
			at = _route[_ri]
			rig.distance = 15.0
			rig.pitch_degrees = 42.0
		"fight":
			at = l.center(20, 21) + Vector3(-6.5, 0, 1.5)
			rig.distance = 11.0
			rig.pitch_degrees = 48.0
		"parry":
			at = l.center(20, 21) + Vector3(-2.5, 0, 0.5)
			rig.distance = 8.0
			rig.pitch_degrees = 42.0
		"hammer":
			at = l.center(30, 21) + Vector3(-5.0, 0, 3.0)
			rig.distance = 11.0
			rig.pitch_degrees = 48.0
			player.equip_weapon(GearItem.of_weapon(SliceContent.weapon("Warhammer"), Enums.Rarity.EPIC, 3))
		"ambush", "boss":
			var room: AmbushRoom = arena.dungeon.rooms[1 if shot == "ambush" else 4]
			at = room.global_position + Vector3(0, 0, room.size.y / 2.0 - 3.0)
			for g in player.progress.inventory.weapons():
				if g.weapon.family == "Double-Head Axe":
					player.equip_weapon(g)
					break
			if shot == "boss":
				player.max_hp = 1e6   # the boss shot is about the boss, not a level-1 KO
		"shock":
			at = arena.dungeon.layout.center_v(Vector2i(20, 18))
			player.rotation.y = -PI / 2
			rig.distance = 13.0
	player.global_position = at + Vector3(0, 0.1, 0)
	rig.global_position = player.global_position


var _route: Array[Vector3] = []
var _ri := 0
var _parry_enemy: Enemy
var _parried_at := -1.0


func _act(player: PlayerController, t: float, delta: float) -> void:
	var rig: CameraRig = arena.rig
	match shot:
		"vista":
			rig.yaw += deg_to_rad(4.5) * delta
			rig.distance = 46.0 - t * 1.2
		"chasm":
			while _ri < _route.size() - 1 and Vector2(_route[_ri].x - player.global_position.x, _route[_ri].z - player.global_position.z).length() < 1.2:
				_ri += 1
			_steer(player, _route[_ri] - player.global_position)
		"fight", "hammer", "ambush":
			if t > 0.6:
				_autopilot(player)
		"boss":
			# Frame the player and the Leviathan together, from a low side angle, instead of the
			# room overview: the rig looks at the point between them.
			rig.clear_frame()
			rig.target = null
			rig.distance = 17.0
			rig.pitch_degrees = 38.0
			rig.yaw = deg_to_rad(-30.0) + t * deg_to_rad(3.0)
			var focus := player.global_position
			for e in arena.get_tree().get_nodes_in_group("enemies"):
				if e is SpireLeviathan:
					focus = player.global_position.lerp(e.global_position, 0.45)
			rig.global_position = rig.global_position.lerp(focus, clampf(4.0 * delta, 0.0, 1.0))
			if OS.get_environment("TRAILER_DEBUG") != "" and frames % 30 == 0:
				print("DBG rig ", rig.global_position, " player ", player.global_position, " focus ", focus, " cam ", rig.camera.global_position, " cur ", rig.get_viewport().get_camera_3d() == rig.camera)
			if rec_at > 0:
				if frames == rec_at + 20:
					for e in arena.get_tree().get_nodes_in_group("enemies"):
						if e is SpireLeviathan:
							e.target = player
							e._lightning()
				_autopilot(player)
		"parry":
			_parry(player, t)
		"shock":
			if t > 1.0:
				_steer(player, Vector3(-1, 0, 0) if fmod(t, 4.0) < 2.0 else Vector3(1, 0, 0))


## Hold the move actions so the player heads along a world direction (relative to the camera).
func _steer(player: PlayerController, world: Vector3) -> void:
	world.y = 0.0
	var v := Vector2.ZERO
	if world.length() > 0.05:
		var local := world.normalized().rotated(Vector3.UP, -arena.rig.rotation.y)
		v = Vector2(local.x, local.z)
	for pair in [["left", -v.x], ["right", v.x], ["up", -v.y], ["down", v.y]]:
		var a := PlayerInput.action(0, pair[0])
		if pair[1] > 0.0:
			Input.action_press(a, pair[1])
		else:
			Input.action_release(a)


## Run at the nearest enemy, swing when in reach, cast when a few steps away.
func _autopilot(player: PlayerController) -> void:
	var spell := PlayerInput.action(0, "spell")
	if _cast_hold > 0:
		_cast_hold -= 1
		if _cast_hold == 0:
			Input.action_release(spell)
	var nearest: Enemy = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not (e is Enemy) or e.is_dead() or e.is_emerging():
			continue
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	if nearest == null:
		_steer(player, Vector3.ZERO)
		return
	if nearest.global_position.distance_to(player.global_position) < 14.0:
		nearest.wake()   # does nothing once it is awake
	var to := nearest.global_position - player.global_position
	to.y = 0.0
	var reach := 5.0 if shot == "boss" else 2.0
	if to.length() > 5.5 and to.length() < 12.0 and _cast_hold == 0 and player.caster.slots.size() > 0 and randf() < 0.04:
		player.rotation.y = atan2(-to.x, -to.z)
		Input.action_press(spell)
		_cast_hold = 2
	if to.length() > reach:
		_steer(player, to)
	else:
		_steer(player, Vector3.ZERO)
		player.rotation.y = atan2(-to.x, -to.z)
		if player._swing_cd <= 0.0:
			player.attack_once()


func _parry(player: PlayerController, t: float) -> void:
	var f: SaltmereFlats = arena.field
	var act := PlayerInput.action(0, "block")
	if _parry_enemy == null:
		for c in f.pack_enemies:
			if is_instance_valid(c) and c.kind == "Gristlehop":
				_parry_enemy = c
		if _parry_enemy == null:
			_parry_enemy = f.pack_enemies[0]
		_parry_enemy.max_hp = 1e6
		_parry_enemy.wake()
		_parry_enemy.global_position = player.global_position + Vector3(1.6, 0, -0.4)
		_parry_enemy._home = _parry_enemy.global_position
		player.rotation.y = atan2(-1.6, 0.4)
	var e := _parry_enemy
	if _parried_at < 0.0:
		e.hp = e.max_hp
		if not player.guarding and e._state == Enemy.State.WINDUP and e._timer < 0.1:
			player._press_age = 0.0
			player._window_age = 9.0
			Input.action_press(act)
		if player.parries > 0:
			_parried_at = t
		elif player.guarding and not player.parry_open():
			Input.action_release(act)
	else:
		Input.action_release(act)
		if t - _parried_at > 0.3:
			e.max_hp = 400.0
			e.hp = minf(e.hp, 400.0)
			var to := e.global_position - player.global_position
			player.rotation.y = atan2(-to.x, -to.z)
			if player._swing_cd <= 0.0 and not e.is_dead():
				player.attack_once()
