extends SceneTree
## Step 683: a latched leech could leave its host hundreds of metres up. Latches and releases Splicerlings on a player who
## stands, walks, jumps, lands, is launched, teleported and crowded, by every way off (shaken, stunned, struck, seat lost, killed),
## and logs the highest point and the fastest climb after each release. Seeded, so a run repeats.
## Several at once (one core each): for s in 1 2 3 4; do $GODOT --headless --path . --fixed-fps 60 --script res://tools/leech_release.gd -- seed=$s & done
## The one that shows the bug is a free fight (Combatant.CARRIER_LAYER is the fix): -- seed=$s n=0 fight=150 stack
##   fight=<seconds of a free fight; counts who is flung>  stack (four stood-on-another cases placed by hand)
##   n=<releases> (default 120)  hold=<longest seconds latched> (default 4)  longer=<most seconds of clinging added at once, as fall speed only>  all (print every release)

const WAYS := ["shake", "stun", "struck", "seat", "kill"]
const DOES := ["stand", "walk", "jump", "launch", "teleport", "crowd", "corner"]
const HIGH := 4.0        # m above the floor: nothing a leech does goes there
const WATCH := 90        # ticks watched after a release

var pc: PlayerController
var foes: Array = []
var rng := RandomNumberGenerator.new()
var n := 120
var hold := 4.0
var longer := 0.0          # most seconds of clinging added at once: the fall speed they build up, without the wait
var stack := false
var fight := 0.0           # seconds of a free fight
var say_all := false
var seed_n := 1
var bad := 0
var peaks := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="): seed_n = int(a.substr(5))
		elif a.begins_with("n="): n = int(a.substr(2))
		elif a.begins_with("hold="): hold = float(a.substr(5))
		elif a.begins_with("longer="): longer = float(a.substr(7))
		elif a.begins_with("fight="): fight = float(a.substr(6))
		elif a == "stack": stack = true
		elif a == "all": say_all = true
	_play.call_deferred()


func _box(size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	root.add_child(b)
	b.position = at


func _leech(at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup("Splicerling", 30, Enums.Variant.NORMAL, rng.randi())
	root.add_child(e)
	e.global_position = at
	e.target = pc
	return e


func _tick(k: int = 1) -> void:
	for i in k:
		await physics_frame
		Sim.advance(1.0 / 60.0)
		pc.hp = pc.max_hp


func _play() -> void:
	rng.seed = seed_n
	Sim.repeat(seed_n)
	_box(Vector3(24, 1, 24), Vector3(0, -0.5, 0))
	for w in [Vector3(12, 4, 0), Vector3(-12, 4, 0)]:
		_box(Vector3(1, 9, 24), w)
	for w in [Vector3(0, 4, 12), Vector3(0, 4, -12)]:
		_box(Vector3(24, 9, 1), w)
	pc = PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = Vector3(0, 0.1, 0)
	await _tick(5)
	if stack:
		await _stacked()
	if fight > 0.0:
		await _fight()
	for i in n:
		await _one(i)
	print("seed %d: %d releases, %d above %.0f m" % [seed_n, n, bad, HIGH])
	for k in peaks:
		print("  %-18s highest %.2f m, fastest climb %.1f m/s" % [k, peaks[k][0], peaks[k][1]])
	quit(0)


## Nothing is placed by hand: six leeches and two Gristlehops hunt a player who walks, jumps, is knocked about and shakes them
## off, until the time is up. Counts every enemy (and the player) seen above HIGH + 2 m, and puts it back.
func _fight() -> void:
	pc.global_position = Vector3(0, 0.1, 0)
	pc.velocity = Vector3.ZERO
	await _tick(5)
	for i in 8:
		var e := _leech(Vector3(cos(i * 0.8), 0, sin(i * 0.8)) * 6.0) if i < 6 else Enemy.new()
		if i >= 6:
			e.setup("Gristlehop", 30, Enums.Variant.NORMAL, i)
			root.add_child(e)
			e.global_position = Vector3(i - 7, 0, 7)
			e.target = pc
		foes.append(e)
	var before := Enemy.latches
	var flung := 0
	var you := 0
	var top := 0.0
	var acts := ["left", "right", "up", "down"]
	var act := ""
	for t in int(fight * 60.0):
		if t % 40 == 0:
			if act != "":
				Input.action_release(PlayerInput.action(pc.player_id, act))
			act = acts[rng.randi() % 4]
			Input.action_press(PlayerInput.action(pc.player_id, act))
			match rng.randi() % 4 if pc.is_on_floor() else 9:
				0: pc.launch(Tuning.JUMP_SPEED)
				1: pc.launch_arc(9.0, Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)), 0.5)
		if t % 25 == 0:
			Latch.shake(pc)
		await _tick()
		for e in foes + [pc]:
			e.hp = e.max_hp
			top = maxf(top, e.global_position.y)
			if e.global_position.y > HIGH + 2.0 and not (e != pc and e.is_latched()):
				if e == pc: you += 1
				else: flung += 1
				print("  flung: %s at %.1f s, y %.1f vy %.1f, state %d" % ["player" if e == pc else e.kind, t / 60.0, e.global_position.y, e.velocity.y, e._state if e != pc else -1])
				e.global_position = Vector3(rng.randf_range(-6, 6), 0.1, rng.randf_range(-6, 6))
				e.velocity = Vector3.ZERO
	Input.action_release(PlayerInput.action(pc.player_id, act))
	print("fight seed %d: %.0f s, %d latches, %d enemies flung, player flung %d, highest %.1f" % [seed_n, fight, Enemy.latches - before, flung, you, top])
	for e in foes:
		e.free()
	foes.clear()


## One leech standing on another's back while the lower one clamps on, or on the player's head while they jump.
func _stacked() -> void:
	for case in ["on a leech that latches", "on a leech that is shaken off", "on the player, who jumps", "on the player, who is moved up"]:
		pc.global_position = Vector3(0, 0.1, 0)
		pc.velocity = Vector3.ZERO
		await _tick(5)
		var low := _leech(Vector3(2.5, 0, 0))
		var top := _leech(Vector3(2.5, 0.9, 0))
		top._unstacked = true
		if case.begins_with("on the player"):
			low.global_position = Vector3(8, 0, 0)
			top.global_position = Vector3(0, 2.2, 0)
		for e in [low, top]:
			e.stun(3.0)
		await _tick(20)
		var from := top.global_position
		var on := top.is_on_floor()
		match case:
			"on a leech that latches": low._attach(pc)
			"on a leech that is shaken off":
				low._attach(pc)
				await _tick(3)
				top.global_position = low.global_position + Vector3(0, 0.6, 0)
				low.shake(9)
			"on the player, who jumps": pc.launch(Tuning.JUMP_SPEED)
			"on the player, who is moved up": pc.global_position.y += 1.0
		var high := 0.0
		var you := 0.0
		var climb := -INF
		for t in 240:
			await _tick()
			you = maxf(you, pc.global_position.y)
			high = maxf(high, top.global_position.y)
			climb = maxf(climb, top.velocity.y)
		print("%s: stood at %s (floor %s), highest %.1f m (you %.1f), fastest climb %.1f m/s" % [case, from, on, high, you, climb])
		low.free()
		top.free()


func _one(i: int) -> void:
	var way: String = WAYS[i % WAYS.size()]
	var does: String = DOES[(i / WAYS.size()) % DOES.size()]
	pc.global_position = Vector3(11.0, 0.1, 11.0) if does == "corner" else Vector3(rng.randf_range(-6, 6), 0.1, rng.randf_range(-6, 6))
	pc.velocity = Vector3.ZERO
	pc.snap_visual()
	var many := 6 if does == "crowd" else rng.randi_range(1, 3)
	for k in many:
		var a := TAU * k / many
		foes.append(_leech((pc.global_position + Vector3(cos(a), 0, sin(a)) * 1.4).clamp(Vector3(-11, 0, -11), Vector3(11, 9, 11))))
	await _tick(4)
	for e in foes:
		if not e.is_latched():
			e._attach(pc)
	var secs := rng.randf_range(0.1, hold)
	if does == "walk":
		Input.action_press(PlayerInput.action(pc.player_id, "right"))
	await _tick(int(secs * 60.0))
	match does:
		"jump":
			pc.launch(Tuning.JUMP_SPEED)
			await _tick(rng.randi_range(1, 50))   # going up, coming down or just landed
		"launch":
			pc.launch_arc(9.0, Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3)), 0.5)
			await _tick(rng.randi_range(1, 60))
		"teleport":
			pc.global_position = Vector3(rng.randf_range(-6, 6), 0.1, rng.randf_range(-6, 6))
			pc.snap_visual()
			await _tick(rng.randi_range(0, 2))
	var loose: Array = foes.filter(func(e): return is_instance_valid(e) and e.is_latched())
	var fall := 0.0
	var extra := rng.randf_range(0.0, longer)
	for e in loose:
		if e.velocity.y < 0.0:   # it still gathers speed while it clings
			e.velocity.y -= Enemy.GRAVITY * extra
		fall = minf(fall, e.velocity.y)
		match way:
			"shake": e.shake(9)
			"stun": e.stun(0.9)
			"struck": e.receive({"damage": 1.0}, pc)
			"seat": pc.set_meta(Latch.META, [])
			"kill": e.receive({"damage": 1.0e7}, pc)
	var top := 0.0
	var climb := -INF
	var you := 0.0
	var trail := []
	for t in WATCH:
		await _tick()
		you = maxf(you, pc.global_position.y)
		for e in foes:
			if is_instance_valid(e):
				if e.global_position.y > maxf(top, HIGH) and trail.size() < 8:
					trail.append("t%d y%.2f vy%.1f st%d %s plat%s" % [t, e.global_position.y, e.velocity.y, e._state, "floor" if e.is_on_floor() else "air", e.get_platform_velocity()])
				top = maxf(top, e.global_position.y)
				climb = maxf(climb, e.velocity.y)
	Input.action_release(PlayerInput.action(pc.player_id, "right"))
	var key := "%s/%s" % [way, does]
	var was: Array = peaks.get(key, [0.0, -INF])
	peaks[key] = [maxf(was[0], top), maxf(was[1], climb)]
	if top > HIGH:
		bad += 1
	if top > HIGH or say_all:
		print("#%d %s: %d on, held %.1f s, vy at release %.1f, highest %.2f (you %.2f), climb %.1f %s" % [i, key, loose.size(), secs, fall, top, you, climb, trail])
	for e in foes:
		if is_instance_valid(e):
			e.free()
	foes.clear()
	pc.remove_meta(Latch.META)
