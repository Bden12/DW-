class_name ImpactFeel
extends RefCounted
## Step 565 (revision 1, V1): what every status combo shares, so each one lands: a short hit pause, a camera
## kick, one soft light and a mark on the ground that stays a while. In a crowd only the first combo in GAP
## seconds gets the pause, the kick and the light, so it never stutters or strobes; every combo keeps its mark
## (the oldest goes past MARKS_MAX). Each combo says how big its own is.
##   ImpactFeel.strike(parent, at, {...})   on the combo's contact frame
##   ImpactFeel.mark(parent, at, radius, texture, tint)

const GAP := 0.5           # seconds (real time) between two pauses, kicks and lights
const SLOW := 0.05         # the world's speed during a pause, as PlayerController._hitstop
const PAUSE := 0.11        # seconds before Tuning.HITSTOP_SCALE
const PAUSE_MAX := 0.16    # seconds (real time): no single pause is longer than this, whatever multiplied it
const TRAUMA := 0.38       # CameraRig scales it by the shake setting
const LIGHT_UP := 0.05     # the light rises, then falls: a swell, never a strobe
const LIGHT_DOWN := 0.35
const MARK_SECS := 2.2     # the whole life of a ground mark, its fade included
const MARK_FADE := 0.9
const MARKS_MAX := 8

static var _last := -INF
static var _pauses := 0
static var _holding := {}       # the pauses still running, by number
static var _marks: Array = []   # weakrefs, oldest first


## The contact frame. opts: pause (s; 0 = none), trauma, light (Color), energy, reach (m). Returns true if this one got
## the pause, the kick and the light; false if another combo had them less than GAP ago.
static func strike(parent: Node, at: Vector3, opts := {}) -> bool:
	if parent == null or not parent.is_inside_tree():
		return false
	var now := Reactions.now()
	if now >= _last and now - _last < GAP:
		return false
	_last = now
	var tree := parent.get_tree()
	var hold := float(opts.get("pause", PAUSE))
	if hold > 0.0:
		pause(tree, hold)
	tree.call_group("camera_rig", "add_trauma", float(opts.get("trauma", TRAUMA)))
	_light(parent, at, opts.get("light", Color(0.8, 0.9, 1.0)), float(opts.get("energy", 3.0)), float(opts.get("reach", 7.0)))
	return true


## A hit pause: the whole world at SLOW for `seconds` (before Tuning.HITSTOP_SCALE), never past PAUSE_MAX. Weapon hits
## (PlayerController._hitstop) and combos share it. Pauses that overlap end with whichever ends last (step 613: a jab
## used to cut a Shatter's pause short), and time always comes back: the timers run through menus and slow-mo.
static func pause(tree: SceneTree, seconds: float) -> SceneTreeTimer:
	_pauses += 1
	_holding[_pauses] = true
	Engine.time_scale = SLOW
	var t := tree.create_timer(minf(seconds * Tuning.HITSTOP_SCALE, PAUSE_MAX), true, false, true)
	t.timeout.connect(_resume.bind(_pauses))
	return t


static func _resume(which: int) -> void:
	_holding.erase(which)
	if _holding.is_empty():
		Engine.time_scale = 1.0


## Tests start from a clean slate.
static func reset() -> void:
	_last = -INF
	_marks.clear()
	_holding.clear()
	Engine.time_scale = 1.0


static func _light(parent: Node, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 0.0
	l.omni_range = reach
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = at + Vector3(0, 1.4, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", energy, LIGHT_UP)
	tw.tween_property(l, "light_energy", 0.0, LIGHT_DOWN).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## A mark on the ground (a Decal, so it lies on slopes and steps): fades in fast, stays, fades out.
static func mark(parent: Node, at: Vector3, radius: float, texture: Texture2D, tint: Color,
		secs := MARK_SECS) -> Decal:
	if parent == null or not parent.is_inside_tree():
		return null
	_marks = _marks.filter(func(w): return w.get_ref() != null and not w.get_ref().is_queued_for_deletion())
	while _marks.size() >= MARKS_MAX:
		(_marks.pop_front().get_ref() as Node).queue_free()
	var d := Decal.new()
	d.size = Vector3(radius * 2.0, 1.2, radius * 2.0)
	d.texture_albedo = texture
	d.modulate = Color(tint, 0.0)
	d.normal_fade = 0.6           # the ground, not the sides of whoever stands in it
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	parent.add_child(d)
	d.global_position = at + Vector3(0, 0.05, 0)
	d.rotation.y = randf() * TAU
	var fade := minf(MARK_FADE, secs * 0.5)
	var tw := d.create_tween()
	tw.tween_property(d, "modulate:a", tint.a, 0.08)
	tw.tween_interval(maxf(secs - fade - 0.08, 0.0))
	tw.tween_property(d, "modulate:a", 0.0, fade)
	tw.tween_callback(d.queue_free)
	_marks.append(weakref(d))
	return d
