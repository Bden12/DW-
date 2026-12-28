class_name ToolFilmHook
extends ToolFilm
## The Starhook (step 558): off its altar and into your hand; then a gap you could not jump, three stars in a row, and a shell torn off.

const REACH := 1.5         # your hand goes for it
const TAKE := 2.4          # it is yours: the name
const EDGE := 5.1          # the brink
const THROW := 6.5         # Tool
const GRAB := 7.2
const DROP := 7.75
const LAND := 8.15
const RUN := 8.6           # on across the next isle
const THROWS := [9.4, 10.5, 11.6]     # Tool, and again as you hang
const GRABS := [10.05, 11.15, 12.25]
const DROP2 := 12.7
const LAND2 := 13.1
const FOE := 13.7          # the Starshell Sentinel
const PULL := 15.1         # Tool
const TORN := 15.3
const HIT := 16.7          # your weapon's own blow
const POSE := 18.1
const END := 22.6

const BRINK := Vector3(0, 0, -0.2)
const STARS := [Vector3(0.8, 4.7, -10.8), Vector3(-2.6, 4.6, -26.2), Vector3(2.6, 5.8, -36.0), Vector3(0.0, 5.0, -45.4)]
const ISLE_B := Vector3(0.8, -0.3, -13.4)
const BRINK_B := Vector3(0.2, -0.3, -16.6)
const ISLE_C := Vector3(0, 0, -51.5)
const LANDING := Vector3(0, 0, -45.8)
const FOE_AT := Vector3(0, 0, -53.6)
const MOON_BEHIND := Vector3(1.0, 0.3, 0.55)     # where it stands when we look back at you
const FLOATS := Vector3(0, 1.62, -1.1)     # where the hook hangs over the altar

var _stars: Array[StarAnchor] = []
var _foe: Actor
var _line: LightBeam
var _to := Callable()              # what the line runs to, while it is out
var _out := 0.0                    # when it was thrown
var _altar: Node3D


func film_name() -> String:
	return "tool_starhook"


func _init() -> void:
	tool_id = ToolItem.STARHOOK


func _script() -> void:
	length = END
	tint = HookFx.COL
	cloud_sea(self, Vector3(0, 0, -24))
	_build_altar()
	_build_isles()
	_foe = beast("Starshell Sentinel", 1.15)
	put(_foe, FOE_AT, Vector3.BACK)
	_foe.visible = false
	_line = LightBeam.make(HookFx.COL, 0.025, 0.085)
	add_child(_line)
	var h := tall / 1.75

	card = {"from": TAKE + 0.1, "to": EDGE - 0.1, "over": "NEW TOOL", "name": "STARHOOK", "under": "The isles are not so far apart."}
	captions = [
		{"from": EDGE + 0.25, "to": RUN - 0.05, "act": "tool", "word": "HOOK", "line": "Zip across a gap to any star in reach.", "presses": [THROW]},
		{"from": RUN + 0.1, "to": FOE - 0.1, "act": "tool", "word": "CHAIN", "line": "Press again while you hang to reach the next star.", "presses": THROWS},
		{"from": FOE + 0.2, "to": POSE - 0.15, "act": "tool", "word": "PULL", "line": "Tear a Starshell's shell away, then strike.", "presses": [PULL]}]
	last_card = {"from": POSE + 0.5, "lines": [["tool", "STARHOOK"]], "under": "Look for the stars."}

	marks = [{"from": EDGE + 0.55, "to": THROW + 0.12, "at": func(): return STARS[0], "pull": false},
		{"from": THROWS[0] - 0.55, "to": THROWS[0] + 0.12, "at": func(): return STARS[1], "pull": false},
		{"from": GRABS[0] + 0.05, "to": THROWS[1] + 0.12, "at": func(): return STARS[2], "pull": false},
		{"from": GRABS[1] + 0.05, "to": THROWS[2] + 0.12, "at": func(): return STARS[3], "pull": false},
		{"from": FOE + 0.55, "to": PULL + 0.12, "at": func(): return FOE_AT + Vector3(0, 1.0, 0), "pull": true}]

	# Where you are.
	go(0.0, 1.3, Vector3(0, 0, 2.9), Vector3(0, 0, 0.35))
	go(1.3, EDGE, Vector3(0, 0, 0.35), Vector3(0, 0, -2))
	_track[-1].how = "stand"
	go(EDGE, EDGE + 0.6, BRINK + Vector3(0, 0, 2.6), BRINK)
	go(EDGE + 0.6, THROW + 0.2, BRINK, STARS[0], "stand")
	go(THROW + 0.2, GRAB, BRINK, _hang(0), "fly")
	go(GRAB, DROP, _hang(0), _hang(0), "fly")
	var down := Vector3(STARS[0].x, ISLE_B.y, STARS[0].z - 0.4)
	go(DROP, LAND, _hang(0), down, "fall")
	go(LAND, RUN, down, down + Vector3.FORWARD, "stand")
	go(RUN, THROWS[0] - 0.05, down, BRINK_B)
	go(THROWS[0] - 0.05, THROWS[0] + 0.15, BRINK_B, STARS[1], "stand")
	for i in 3:
		var from := BRINK_B if i == 0 else _hang(i)
		go(THROWS[i] + 0.15, GRABS[i], from, _hang(i + 1), "fly")
		go(GRABS[i], 99.0, _hang(i + 1), _hang(i + 1), "fly")
	go(DROP2, LAND2, _hang(3), LANDING, "fall")
	go(LAND2, 99.0, LANDING, FOE_AT, "stand")
	var close := FOE_AT + Vector3(0, 0, 2.5 if not shoots() else 4.6)
	go(HIT - 0.8, HIT - 0.3, LANDING, close)
	go(HIT - 0.3, POSE, close, FOE_AT, "stand")
	go(POSE, END + 1.0, BRINK, BRINK + Vector3(0.2, 0, -1.0), "stand")

	_shots_of(h, close)
	_happenings()


func _shots_of(h: float, close: Vector3) -> void:
	# 1. Up to the altar, over your shoulder.
	shot(0.0, REACH, [[0.0, Vector3(1.9, 1.3 * h, 6.4), Vector3(0.0, 1.45, -1.1), 38.0],
		[REACH, Vector3(1.25, 1.35 * h, 3.6), Vector3(0.0, 1.55, -1.1), 38.0]], {"hand": 0.012})
	# 2. The hook, and your eyes behind it.
	shot(REACH, TAKE, [[REACH, Vector3(0.75, 1.5, -2.75), Vector3(-0.05, 1.55, -0.9), 32.0],
		[TAKE, Vector3(0.6, 1.5, -2.5), Vector3(-0.05, 1.6, -0.8), 30.0]], {"hand": 0.006, "focus": 4.2})
	# 3. Yours. A big body gets a wider lens: further back, the camera is in the standing stones.
	var near := minf(h, 1.0)
	var lens := rad_to_deg(2.0 * atan(tan(deg_to_rad(24.0)) * h / near))
	shot(TAKE, EDGE, [[TAKE, Vector3(-2.3, 0.7, -2.1) * near, Vector3(0.0, 1.85 * h, 0.2), lens],
		[EDGE, Vector3(-3.0, 0.55, -3.3) * near, Vector3(0.0, 1.6 * h, 0.2), lens]], {"hand": 0.012, "ease": "out"})
	# 4. The gap, as the game shows it: from behind and above. It goes with you.
	shot(EDGE, THROW + 0.2, [[EDGE, Vector3(2.6, 4.2, 8.4), Vector3(1.5, 0.9, -5.2), 50.0],
		[THROW + 0.2, Vector3(2.3, 3.7, 7.0), Vector3(1.4, 1.1, -5.6), 50.0]], {"hand": 0.012})
	# 5. The flight, from out over the drop.
	shot(THROW + 0.2, RUN, [[THROW + 0.2, Vector3(9.8, 2.2, -4.2), Vector3(0.3, 2.3, -5.2), 47.0],
		[GRAB, Vector3(8.6, 2.0, -7.6), Vector3(0.8, 3.0, -9.4), 45.0],
		[LAND, Vector3(8.0, 1.5, -8.6), Vector3(0.8, 1.2, -11.4), 42.0],
		[RUN, Vector3(7.8, 1.5, -9.0), Vector3(0.8, 0.9, -12.0), 42.0]], {"hand": 0.02})
	# 6. Three in a row, behind you all the way.
	var chase := []      # the same slant all the way: over the shoulder, high enough to see the drop and the next star
	for k in [RUN, THROWS[0], GRABS[0], THROWS[1], GRABS[1], THROWS[2], GRABS[2]]:
		var at := _at(k)
		var next := _at(k + 0.55)
		chase.append([k, at + Vector3(2.9, 3.4, 6.2), at.lerp(next, 0.45) + Vector3(1.0, 0.45, -1.6), 50.0])
	shot(RUN, GRABS[2], chase, {"hand": 0.03})
	# 7. Down on the far isle.
	shot(GRABS[2], FOE, [[GRABS[2], Vector3(-4.8, 1.0, -51.2), Vector3(0.0, 3.5, -45.6), 52.0],
		[LAND2, Vector3(-3.8, 0.8, -50.0), Vector3(0.0, 1.1, -45.8), 46.0],
		[FOE, Vector3(-3.6, 0.8, -49.8), Vector3(0.0, 1.1, -45.8), 44.0]], {"hand": 0.02})
	# 8. It will not open for a blade.
	shot(FOE, PULL + 0.05, [[FOE, LANDING + Vector3(2.5, 2.5, 5.0), Vector3(0.0, 1.0, -51.4), 42.0],
		[PULL + 0.05, LANDING + Vector3(2.1, 2.1, 4.1), Vector3(0.0, 1.0, -51.4), 40.0]], {"hand": 0.012})
	# 9. Off it comes.
	shot(PULL + 0.05, HIT - 0.55, [[PULL + 0.05, Vector3(7.0, 1.6, -49.2), Vector3(0.0, 1.0, -50.2), 46.0],
		[HIT - 0.55, Vector3(6.0, 1.1, -47.6), Vector3(0.0, 1.0, -49.2), 46.0]], {"hand": 0.025})
	# 10. The blow it was there to stop.
	var mid := close.lerp(FOE_AT, 0.5)
	var wide := h * (1.3 if shoots() else 1.0)
	shot(HIT - 0.55, POSE, [[HIT - 0.55, mid + Vector3(-4.4, 1.0, 2.0) * wide, mid + Vector3(0, 1.1 * h, 0), 46.0],
		[POSE, mid + Vector3(-5.0, 1.2, 0.6) * wide, mid + Vector3(0, 1.0 * h, 0), 44.0]], {"hand": 0.02})
	# 11. Where to next?
	shot(POSE, END, [[POSE, BRINK + Vector3(-1.9, 0.7, -2.9) * h, BRINK + Vector3(0.35, 1.7, 0) * h, 46.0],
		[END, BRINK + Vector3(-2.9, 0.6, -3.5) * h, BRINK + Vector3(0.35, 1.55, 0) * h, 46.0]], {"hand": 0.01})


func _happenings() -> void:
	cue(0.0, func(): go_to("altar", night(Vector3(-4, 6, -3), Vector3(5, 3, -4), 1.2, 1.7)))
	cue(TAKE - 0.42, func(): raise_it(EDGE - TAKE + 0.35))
	cue(TAKE, func():
		in_hand = true
		_altar.visible = false
		flash(0.75)
		glint(hand() + Vector3(-0.8, 0.5, -1.0), HookFx.COL, 5.0, 9.0, 1.4)
		spark(hand() + Vector3(0, 0.3, 0), 26, 3.0))
	cue(TAKE, func(): sky.set_shader_parameter(&"moon_dir", MOON_BEHIND))
	cue(EDGE, func():
		in_hand = false
		aloft = 0.0
		me.model.reset()
		go_to("isles", night(Vector3(-5, 7, 4), Vector3(4, 4, -7))))
	cue(THROW - 0.16, func(): me.act("tool_throw", 0.45))
	cue(THROW + 0.03, func(): _throw(func(): return STARS[0]))
	cue(THROW + 0.2, func():
		me.act("tool_fly", GRAB - THROW - 0.1)
		_bite(0))
	cue(GRAB, func(): _hang_on(0, DROP - GRAB + 0.1))
	cue(DROP, func(): me.act("tool_drop", 0.8))
	cue(LAND, func(): _landed(me.position))
	for i in 3:
		cue(THROWS[i] - (0.12 if i == 0 else 0.0), func(): me.act("tool_throw", 0.3))
		cue(THROWS[i] + 0.03, func(): _throw(func(): return STARS[i + 1]))
		cue(THROWS[i] + 0.15, func():
			me.act("tool_fly", GRABS[i] - THROWS[i] - 0.05)
			_bite(i + 1))
		cue(GRABS[i], func(): _hang_on(i + 1, 0.6))
	cue(DROP2, func(): me.act("tool_drop", 0.8))
	cue(LAND2, func(): _landed(LANDING))
	cue(GRABS[2] + 0.1, func(): _foe.visible = true)
	cue(FOE, func():
		_foe.act("sh_crouch", 2.0)
		mood(night(Vector3(-5, 7, 4), Vector3(5, 3, -7), 1.4)))
	cue(PULL - 0.16, func(): me.act("tool_throw", 0.4))
	cue(PULL + 0.03, func(): _throw(func(): return _foe.position + Vector3(0, 1.05, 0)))
	cue(TORN, _tear)
	cue(HIT - 0.42, func(): strike(0.42))
	cue(HIT, func():
		var at := _foe.position + Vector3(0, 0.9, 0.7)
		if shoots():
			bolt(me.position + Vector3(0.2, tall * 0.62, -0.6), at, HookFx.COL, 0.1)
		else:
			slash(me.position + Vector3(0, tall * 0.58, 0), 0.0, -0.35, HookFx.COL, 1.9)
		jolt(0.65)
		flash(0.4)
		slow(0.12, 40.0)
		glint(at, HookFx.COL, 9.0, 9.0, 0.5)
		spark(at, 40, 7.0)
		_foe.act("hit", 0.7))
	cue(HIT + 0.22, func(): slow(1.0, 9.0))
	cue(HIT + 0.3, func(): _foe.act("die", 1.0))
	cue(POSE, func():
		slow(1.0, 60.0)
		_foe.visible = false
		in_hand = true
		me.model.reset()
		mood(night(Vector3(-6, 5, -4), Vector3(5, 3, 5), 1.35, 2.0, {"moon_dir": MOON_BEHIND})))
	cue(POSE + 0.35, func(): raise_it(9.0))
	cue(POSE + 0.75, func(): glint(hand() + Vector3(-0.8, 0.4, -1.0), HookFx.COL, 3.0, 8.0, 1.2))


func _tick(_dt: float) -> void:
	_follow()
	_carry()
	if t < TAKE:
		var u := smoothstep(TAKE - 0.22, TAKE, t)
		_altar.position = FLOATS + Vector3(0, 0.05 * sin(t * 2.0), 0).lerp(Vector3(0, 0.5, 0.9), u)
		_altar.rotation = Vector3(0.12, t * 0.9, 0.0)
	_draw_line()


# --- The hook ------------------------------------------------------------------------------------------

func _hang(i: int) -> Vector3:
	return STARS[i] - Vector3(0, maxf(Tuning.HOOK_HANG_DROP, tall * 1.12), 0)


## Where the track has you at `time`.
func _at(time: float) -> Vector3:
	var now := t
	t = time
	_follow()
	t = now
	return me.position


func _throw(at: Callable) -> void:
	_to = at
	_out = t


## The line runs out, holds while you fly, and is gone when you arrive. The hook itself is its far end.
func _draw_line() -> void:
	if not _to.is_valid():
		_line.clear()
		return
	var a := hand()
	var b: Vector3 = a.lerp(_to.call(), clampf((t - _out) / 0.13, 0.0, 1.0))
	if a.distance_to(b) < 0.25:
		_line.clear()
		return
	_line.set_path(PackedVector3Array([a, b]), 0.4 + 0.4 * sin(t * 30.0))
	prop.visible = true
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.y) > 0.9 else Vector3.UP).normalized()
	prop.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * 0.85), b - y * 0.1)


func _bite(i: int) -> void:
	_stars[i].grabbed()
	glint(STARS[i], HookFx.COL, 5.0, 8.0, 0.4)
	spark(STARS[i], 16, 4.0)


func _hang_on(i: int, secs: float) -> void:
	_to = Callable()
	me.act("tool_hang", secs)
	_stars[i].grabbed()
	jolt(0.18)


func _landed(at: Vector3) -> void:
	me.act("tool_land", 0.5)
	jolt(0.3)
	dust(at + Vector3(0, 0.08, 0), 18, 2.6, Color(0.3, 0.34, 0.5), 1.0, 1.1)


## The shell comes away in one piece and lands at your feet.
func _tear() -> void:
	_foe.act("sh_torn", 2.6)
	ShellPlate.bare(_foe.model, true)
	me.act("tool_yank", 0.6)
	var from := _foe.position + Vector3(0, 1.05, 0)
	glint(from, HookFx.COL, 7.0, 9.0, 0.5)
	spark(from, 34, 5.5)
	jolt(0.5)
	flash(0.3)
	var shell := _mesh(ShellPlate.shell_mesh(), ShellPlate.shell_material(), from)
	shell.scale = Vector3.ONE * 1.25
	_to = func(): return shell.position
	over(0.42, func(u: float):
		shell.position = arc(from, me.position + Vector3(0.7, 0.16, -1.1), 1.1, smoothstep(0.0, 1.0, u))
		shell.rotation = Vector3(u * 5.0, u * 7.0, 0.0)
		if u >= 1.0:
			_to = Callable()
			shell.rotation = Vector3(PI + 0.2, 1.1, 0.1)
			dust(shell.position, 10, 1.6, Color(0.3, 0.34, 0.5), 0.8, 0.9)
			jolt(0.25))


# --- The places ----------------------------------------------------------------------------------------

func _build_altar() -> void:
	var n := place("altar")
	isle(n, Vector3.ZERO, 1.9, [[-4.3, -3.6, 0.95], [4.4, -4.2, 1.0], [4.9, 3.8, 0.8]])
	var stone_ := EnvMaterials.flagstone(Color(0.72, 0.72, 0.74), Color(0.4, 0.48, 0.5), 0.25)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.5
	disc.bottom_radius = 1.7
	disc.height = 0.14
	_mesh(disc, stone_, Vector3(FLOATS.x, 0.06, FLOATS.z), n)
	var foot := CylinderMesh.new()
	foot.top_radius = 0.42
	foot.bottom_radius = 0.6
	foot.height = 0.95
	foot.radial_segments = 8
	_mesh(foot, stone_, Vector3(FLOATS.x, 0.5, FLOATS.z), n)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.33
	ring.outer_radius = 0.4
	_mesh(ring, EnvMaterials.flat(HookFx.COL, HookFx.COL, 1.8, 0.3), Vector3(FLOATS.x, 0.99, FLOATS.z), n)
	for side in [-1.0, 1.0]:
		many(n, SkyKit.mesh(&"star_anchor"), null, [Transform3D(Basis(Vector3.UP, side * 0.5).scaled(Vector3.ONE * 0.9), Vector3(side * 3.3, 0.0, -3.9))])
	_altar = ToolProp.hook(1.1)
	n.add_child(_altar)
	var l := OmniLight3D.new()
	l.light_color = HookFx.COL
	l.light_energy = 2.2
	l.light_cull_mask = 1       # not the hook itself, a hand from it (ToolProp.LAYER)
	l.omni_range = 5.0
	l.position = Vector3(0, 0.1, 0)
	_altar.add_child(l)


func _build_isles() -> void:
	var n := place("isles")
	isle(n, Vector3(0, 0, 3.4), 1.25, [[-3.0, 1.4, 0.75], [3.6, 3.0, 0.6]])
	isle(n, ISLE_B, 1.15, [[-3.0, 0.8, 0.8], [-2.5, -2.3, 0.65]])
	isle(n, ISLE_C, 2.1, [[-3.9, -5.0, 1.0], [4.0, -5.2, 0.95], [-6.0, -1.0, 0.85], [6.3, -2.0, 0.85]])
	for p in [Vector3(-11, -2.0, -20), Vector3(12, -3.4, -31), Vector3(-13, -1.2, -41)]:
		isle(n, p, _rng.randf_range(0.7, 1.0), [[0.8, -0.6, 0.7]])
	for at in STARS:
		_stars.append(star(n, at))
