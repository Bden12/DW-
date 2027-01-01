class_name ToolFilm
extends TitleFilm
## The film of winning a tool (step 558, GDD 21 V1): the Starhook at its altar, the Sunlens from the Solarch. Each says what you won,
## then shows what it is for, one use a shot, with the button to press: played by your own creature, in your coat, with your weapon.
##   ToolFilmHook   the Starhook: zip, chain, pull
##   ToolFilmLens   the Sunlens: light, burn, bounce, reveal, blind
## What it shows is the game's own: the flight is Starhook.arc_point, the beam is SunLens.trace and LightBeam, the dials, mirrors, glass and
## stars are the real ones, and the marks on the glass are HookFx's and AimReticle's. A rule changed there changes here.
## The beats are consts, read by tools/audio/tool_score.py: bake the sound track again after moving one.

const NIGHT_SKY := {"zenith": Color(0.012, 0.018, 0.075), "horizon": Color(0.13, 0.18, 0.4), "cloud": Color(0.11, 0.13, 0.29), "stars": 1.8,
	"ridge": 0.0, "lift": 1.1, "glow_at_horizon": 0.0, "moon": 1.0, "moon_size": 0.1, "moon_dir": Vector3(0.55, 0.3, -1.0), "moon_tint": Color.WHITE}

## Who plays: {form: CreatureFormDef, coat: Color, weapon: WeaponDef}. Set before setup.
var who := {}
var tool_id: StringName
var me: Actor
var tall := 1.75                   # how high your form stands
var card := {}                     # the name card: {from, to, over, name, under}
var captions: Array = []           # [{from, to, act, word, line, presses: [times], held: [from, to]}]
var last_card := {}                # the closing words: {from, lines: [[act, words], ...]}
var tint := HookFx.COL
var prop: Node3D                   # the tool itself, in your off hand
var in_hand := false               # it is shown there
var aloft := 0.0                   # 1: held up, and never lower than your head (short arms: it hangs in its own light)
var marks: Array = []              # [{from, to, at: Callable -> Vector3, pull}]: the game's own mark on what a press would take

var _track: Array = []             # where you are, leg by leg (`go`)
var _face := Vector3.FORWARD


## Who is playing now, from the player in the world.
static func who_is(p: PlayerController) -> Dictionary:
	return {"form": p.form, "coat": Coats.color(p.progress), "weapon": p.weapon, "armor": [p.progress.equipment.core, p.progress.equipment.board]}


func _cast_forms(from: CreatureFormDef, to: CreatureFormDef, coat: Color) -> void:
	super(from, to, coat)
	var form: CreatureFormDef = who.get("form", null) if who.get("form", null) != null else SliceContent.pyrefang()
	me = cast(form, who.get("coat", Color.WHITE))
	tall = form.body_height
	wear_armor()
	var w: WeaponDef = who.get("weapon", null)
	if w != null:
		var held := ModelLibrary.weapon_shape(w)
		me.model.hold(held)
		if MoveSets.of(w.family).get("dual", false):
			me.model.hold_off(ModelLibrary.weapon_shape(w))
	prop = ToolProp.of(tool_id, 1.0)
	add_child(prop)


# --- You ----------------------------------------------------------------------------------------------

func hand(side := "l") -> Vector3:
	var h := me.model.find_child("hand_" + side, true, false) as Node3D
	return h.global_position if h != null and h.is_inside_tree() else me.position + Vector3(0, tall * 0.7, 0)


## Your weapon's last blow, its contact `after` seconds from now (a gun fires instead). Returns the name of the move.
func strike(after: float) -> String:
	var w: WeaponDef = who.get("weapon", null)
	var set_ := MoveSets.of(w.family if w != null else "")
	var fires: bool = w != null and MoveSets.FAMILIES.get(w.family, {}).has("shot")
	var move: String = set_.shot if fires else set_.finisher
	var share := CreatureModel.contact_time(move, 1.0)
	me.act(move, 0.4 if share <= 0.05 else clampf(after / share, 0.35, 1.4))
	return move


func shoots() -> bool:
	var w: WeaponDef = who.get("weapon", null)
	return w != null and MoveSets.FAMILIES.get(w.family, {}).has("shot")


## Where you are between `t0` and `t1`. how: "run" (legs carry you), "fly" (the Starhook's own arc), "fall" (let go: down, faster and
## faster) or "stand" (`b` is then what you face).
func go(t0: float, t1: float, a: Vector3, b: Vector3, how := "run") -> void:
	_track.append({"t0": t0, "t1": t1, "a": a, "b": b, "how": how})


func _follow() -> void:
	var leg := {}
	for l in _track:
		if l.t0 <= t:
			leg = l
	if leg.is_empty():
		return
	var u := clampf(inverse_lerp(leg.t0, leg.t1, t), 0.0, 1.0)
	var way: Vector3 = leg.b - leg.a
	var flat := Vector3(way.x, 0, way.z)
	if flat.length() > 0.05:
		_face = flat.normalized()
	var at: Vector3 = leg.a
	var speed := 0.0
	match leg.how:
		"run":
			at = leg.a.lerp(leg.b, u)
			speed = flat.length() / maxf(leg.t1 - leg.t0, 0.01) if u < 1.0 else 0.0
		"fly":
			at = Starhook.arc_point(leg.a, leg.b, u)
		"fall":
			at = Vector3(lerpf(leg.a.x, leg.b.x, u), lerpf(leg.a.y, leg.b.y, u * u), lerpf(leg.a.z, leg.b.z, u))
	put(me, at, _face, speed)


## Holds it up to the sky for `secs`.
func raise_it(secs: float) -> void:
	me.act("tool_raise", secs)
	over(0.42, func(u: float): aloft = smoothstep(0.4, 1.0, u))


## The tool in the hand, upright, its size to yours.
func _carry() -> void:
	prop.visible = in_hand
	if in_hand:
		var k := tall / 1.75
		var at := hand() + Vector3(0, 0.3 * k, 0)
		at.y = lerpf(at.y, maxf(at.y, me.position.y + tall * 1.2 + 0.12), aloft)
		prop.global_transform = Transform3D(Basis(Vector3.UP, atan2(-_face.x, -_face.z)).scaled(Vector3.ONE * k), at)


# --- The Skyreach Isles by night ----------------------------------------------------------------------

## Moonlight from `from`, a cool edge from `back`.
static func night(from: Vector3, back: Vector3, bright := 1.3, edge := 1.5, sky := {}) -> Dictionary:
	var s := NIGHT_SKY.duplicate()
	s.merge(sky, true)
	return {"sky": s, "key": [Color(0.78, 0.85, 1.0), from, bright], "rim": [Color(0.55, 0.7, 1.0), back, edge],
		"fog": [Color(0.09, 0.12, 0.27), 0.0085], "air": [Color(0.42, 0.47, 0.7), 0.5], "shadow": 60.0}


## A floating isle, its top at `at`, about 7.5 m across at size 1, with grass. `woods` [[x, z, size], ...] from its middle: a tree each, and a
## crystal at its foot. They are placed by hand, clear of every camera that looks across the isle.
func isle(parent: Node3D, at: Vector3, size: float, woods := []) -> void:
	many(parent, SkyKit.mesh(&"isle_rock"), null, [Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * 0.8, size)), at)])
	var r := 3.1 * size
	var green := []
	for i in int(150 * size * size):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * r
		green.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.5, 1.05)), at + Vector3(cos(a) * d, 0, sin(a) * d)))
	grass(parent, SkyreachField.THEME.tuft, green)
	for i in woods.size():
		var spot := at + Vector3(woods[i][0], 0, woods[i][1])
		var s: float = woods[i][2]
		many(parent, SkyKit.mesh(SkyKit.TREES[i % 2]), null, [Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), spot)])
		many(parent, SkyKit.mesh(&"vein_crystal"), null, [Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s * 0.4),
			spot + Vector3(-signf(woods[i][0]) * 0.9 * s, 0, 0.8 * s))])


## The cloud sea round `mid`, `low` m down, out to `far` m, with far isles standing in it and the aurora over them.
func cloud_sea(parent: Node3D, mid: Vector3, low := 15.0, far := 82.0, isles := 9) -> void:
	var banks := []
	for i in 230:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * far
		var s := _rng.randf_range(1.6, 3.4) * (0.8 + 0.8 * d / far)
		banks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * 0.75, s)),
			mid + Vector3(cos(a) * d, -low - _rng.randf_range(0.0, 3.0), sin(a) * d)))
	many(parent, SkyKit.mesh(&"cloud_bank"), null, banks, [], false)
	for i in isles:
		var a := TAU * (i + 0.3 + 0.4 * _rng.randf()) / isles
		var d := _rng.randf_range(38.0, 70.0)
		var s := _rng.randf_range(1.2, 2.6)
		var at := mid + Vector3(cos(a) * d, _rng.randf_range(-9.0, 4.0), sin(a) * d)
		many(parent, SkyKit.mesh(&"isle_rock"), null, [Transform3D(Basis(Vector3.UP, a).scaled(Vector3(s, s, s)), at)], [], false)
		many(parent, SkyKit.mesh(SkyKit.TREES[i % 2]), null, [Transform3D(Basis(Vector3.UP, a), at), Transform3D(Basis(Vector3.UP, a + 2.0).scaled(Vector3.ONE * 0.8),
			at + Vector3(2.0 * s, 0, 0.6 * s))], [], false)
	var veil := []
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		veil.append(Transform3D(Basis(Vector3.UP, -a + PI * 0.5 + 0.25 * (i % 2)).scaled(Vector3.ONE * 1.5), mid + Vector3(sin(a) * 76.0, 10.0 + 4.0 * (i % 2), -cos(a) * 76.0)))
	many(parent, SkyKit.mesh(&"aurora_curtain"), null, veil, [], false)


## A star to hook, the game's own.
func star(parent: Node3D, at: Vector3, hidden := false) -> StarAnchor:
	var a := StarAnchor.new()
	a.hidden_until_lens = hidden
	a.position = at
	parent.add_child(a)
	var l := OmniLight3D.new()
	l.light_color = HookFx.COL
	l.light_energy = 0.0 if hidden else 1.6
	l.omni_range = 6.0
	a.add_child(l)
	a.set_meta(&"lamp", l)
	return a


## Motes of the tool's own light thrown out from `at` (EvolutionStage.spray is fire).
func spark(at: Vector3, amount: int, speed: float) -> void:
	var p := GroundFx._particles(amount, 0.9, 0.09, true)
	p.one_shot = true
	p.explosiveness = 0.95
	var pm: ParticleProcessMaterial = p.process_material
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.3
	pm.initial_velocity_max = speed
	pm.damping_min = speed * 0.7
	pm.damping_max = speed
	pm.gravity = Vector3(0, -1.5, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.5
	pm.color_ramp = GroundFx._ramp([Color(1, 1, 1, 1), Color(tint, 0.95), Color(tint, 0.0)])
	_add(p, at)
	p.emitting = true


## Takes the words off a prop: a film speaks on the glass.
static func hush_labels(n: Node) -> void:
	for l in n.find_children("*", "Label3D", true, false):
		l.queue_free()


# --- On the glass (ToolFilmPlayer draws it) ------------------------------------------------------------

## The game's own marks for what the tool would take now.
func draw_marks(on: Control) -> void:
	for m in marks:
		if t < m.from or t > m.to:
			continue
		var at: Variant = on_glass(on, m.at.call())
		if at != null:
			HookFx.paint_mark(on, at, m.pull, HookFx.COL, clampf((t - m.from) / 0.3, 0.0, 1.0), t)


## Where a point of the world is on the glass, or null behind the camera.
func on_glass(on: Control, at: Vector3) -> Variant:
	if camera == null or camera.is_position_behind(at):
		return null
	var px := Vector2((camera.get_viewport() as SubViewport).size)
	return camera.unproject_position(at) * on.size / px


## The player's own Core and Board, as they walk into the film.
func wear_armor() -> void:
	var worn: Array = who.get("armor", [null, null])
	ArmorShapes.dress(me.model, worn[0], worn[1])
