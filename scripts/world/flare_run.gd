class_name FlareRun
extends Node3D
## The flare run (playtest 6 row R, step 672; docs/PLAN-flare-run.md; GDD 09 "The Dawn Sanctum"): the hall behind the Dawn
## Sanctum's secret wall X. Local space: it runs along +x from the doorway (x = 0) to the chest, WIDTH m across, middle z = 0.
##   Sun-plate   stand on it for PLATE_HOLD s: the dawn comes up in the doorway and a front of light follows you.
##   Light       everything behind the front is a SunHazard GLARE, by the rule the sanctum teaches: GLARE_HEAT s heats you,
##               then it burns each second; shade cools you twice as fast.
##   Pillars     one past each broken wall; its shade lies away from the sun. Stood in while lit, it falls PILLAR_STANDS s later.
##   Flares      one in every gap, all on one beat, phased so a runner who never stops finds each has just burst; more in the
##               corners. None reaches a shade.
##   Mirrors     turned in passing (once a run), one holds the front still for MIRROR_HOLD s.
##   Burns       LOST_AT burns of any kind and the light sets you down by the plate. A run with none is clean.
## Any finish unseals the chest; a clean one makes it the rich one, until it is opened. The run steps its own hazards in
## `advance(delta, players)`, so a test plays it by hand.

signal started
signal finished(grade: int, seconds: float, clean: bool)
signal lost
signal said(text: String)

enum State { READY, RUNNING, DONE }

const ID := &"dawn_flare_run"    # its best time, in PlayerProgress.laser_run_best
const TITLE := "Flare run"
const LENGTH := 70.0
const WIDTH := 15.0
const PLATE_AT := Vector3(9.0, 0, 0)
const BACK_AT := Vector3(5.5, 0, 0)       # where a lost run sets you down: beside the plate, not on it
const PLATE_R := 1.4
const PLATE_HOLD := 0.5
const FINISH_X := 64.5
const CHEST_AT := Vector3(67.5, 0, 0)
const FRONT_SPEED := 4.0
const LOST_AT := 3
## The broken walls: each stands in the middle of a map cell (`walled`), its gap one cell wide at z = side * GAP_Z.
const WALLS_X := [17.5, 27.5, 37.5, 47.5, 57.5]
const SIDES := [-1.0, 1.0, -1.0, 1.0, -1.0]
const GAP_Z := 5.0
const GAP_HALF := 2.5
const WALL_THICK := 0.8
const WALL_SEEN := 1.3           # drawn low so the camera looks over it; the body is as high as any wall
const PILLAR_DX := 2.9           # past its broken wall
const PILLAR_R := 0.7
const PILLAR_H := 3.0            # the body; what you see is lower, under the secret room's roof (it would name the secret from outside)
const PILLAR_SEEN := 2.0
const SIGN_Y := 1.9
const SHADE_DX := Vector2(3.6, 7.4)
const SHADE_HALF := 1.7
const PILLAR_STANDS := 2.0
## On the far wall, past the first and third gaps: the near wall would hide them from the camera.
const MIRRORS := [{"at": Vector3(20.0, 0, -6.4), "yaw": 180.0}, {"at": Vector3(40.0, 0, -6.4), "yaw": 180.0}]
const MIRROR_HOLD := 2.5
## The corner flares: past wall i, x and z of the strike (clear of every shade and of the mirrors).
const CORNERS := [[0, 5.0, 5.0], [1, 5.0, 5.0], [1, 5.0, -5.0], [2, 5.0, 5.0], [3, 5.0, 5.0], [3, 5.0, -5.0]]
const REST_MULT := 0.45          # the flares' beat: 2.75 s on Normal
const RUN_SPEED := 6.0           # PlayerController.BASE_MOVE_SPEED: whom the beat is written for
const BURST_LEAD := 0.45         # a gap's burst is over this long before that runner steps into its circle
const SILVER := 18.0
const GOLD := 13.5
const PAY := [0, 10, 20, 40]     # shards and gold by grade, once a trip (a better run pays the difference)

const FLOOR_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float front = -10.0;
uniform float glow = 0.0;
uniform float beat = 0.0;
uniform vec4 danger : source_color = vec4(1.0, 0.08, 0.05, 1.0);
uniform vec4 shades[5];
uniform float standing[5];
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float lit = step(at.x, front) * glow;
	// Sunlight: long rays running away from the doorway, brightest at the front.
	float rays = 0.5 + 0.5 * sin(at.z * 2.3 + sin(at.x * 0.15) * 1.5);
	float near = smoothstep(9.0, 0.0, front - at.x);
	vec3 col = mix(vec3(1.0, 0.62, 0.2), vec3(1.0, 0.86, 0.5), near);
	float a = lit * (0.34 + 0.1 * rays + 0.22 * near);
	// The band ahead of the front: red bars across the hall where the light falls next.
	float ahead = (at.x - front) / 2.0;
	if (ahead > 0.0 && ahead < 1.0) {
		float bars = step(0.5, fract(at.z * 0.8));
		col = danger.rgb;
		a = glow * bars * (0.5 + 0.4 * beat) * (1.0 - 0.6 * ahead);
	}
	for (int i = 0; i < 5; i++) {
		vec2 d = abs(at.xz - shades[i].xy) - shades[i].zw;
		float m = max(d.x, d.y);
		if (m < 0.0 && standing[i] > 0.0) {
			float rim = step(-0.12, m);
			col = mix(vec3(0.03, 0.06, 0.16), vec3(0.55, 0.75, 1.0), rim);
			a = mix(mix(0.22, 0.66, lit), 0.75, rim) * min(1.0, standing[i]);
		}
	}
	ALBEDO = col;
	ALPHA = a;
}
"""


## The chest at the end: shut in light until a run is finished.
class RunChest extends Chest:
	var run: FlareRun
	var sealed := true

	func needs_button() -> bool:
		return not sealed

	func prompt() -> String:
		if sealed:
			return "Sealed in light. Outrun the dawn from the sun-plate to open it"
		return "open the chest" if loot_table == "hidden_chest" else "open the chest (a clean run first makes it a rich one)"

	func interact(p: PlayerController) -> void:
		if not sealed:
			super.interact(p)


## A mirror beside the way: one turn a run throws the light back.
class RunMirror extends MirrorPost:
	var run: FlareRun
	var spent := false

	func needs_button() -> bool:
		return run.state == FlareRun.State.RUNNING

	func prompt() -> String:
		if run.state != FlareRun.State.RUNNING:
			return "During the run, turn this to hold the light back"
		return "" if spent else "hold back the light"

	func interact(p: PlayerController) -> void:
		if run.state == FlareRun.State.RUNNING and not spent:
			spent = true
			super.interact(p)
			run.hold_light(self)


var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var best := 0.0                  # the record from earlier trips (0 = none)
var state: State = State.READY
var runner: PlayerController
var elapsed := 0.0
var front := 0.0
var hold := 0.0                  # a mirror's hold still to run, s
var burns := 0
var losses := 0
var finishes := 0
var last_grade := 0
var last_clean := false
var dawn: SunHazard              # the lit ground behind the front
var flares: Array[SunHazard] = []
var gap_flares: Array[SunHazard] = []
var mirrors: Array[RunMirror] = []
var chest: RunChest
var pillars: Array = []          # {"body", "stone", "up": bool, "left": s until it falls (-1 = unused)}

var _on_plate := 0.0
var _armed := true
var _paid := 0
var _glow := 0.0
var _clock := 0.0
var _floor_mat: ShaderMaterial
var _curtain: MeshInstance3D
var _curtain_mat: StandardMaterial3D
var _sun: MeshInstance3D
var _lamp: OmniLight3D
var _heat_ring: MeshInstance3D
var _plate_ring: MeshInstance3D
var _cage: Node3D
var _sign: Label3D


func _ready() -> void:
	add_to_group("flare_runs")
	_build_hall()
	_build_hazards()
	_build_look()
	_quiet()


# --- Shape (pure, for the map, the tests and the bot) ---------------------------------------------------

## Whether a broken wall stands across the map cell whose middle is `local`.
static func walled(local: Vector3) -> bool:
	for i in WALLS_X.size():
		if absf(local.x - WALLS_X[i]) < 1.0 and absf(local.z - SIDES[i] * GAP_Z) > GAP_HALF:
			return true
	return false


## Pillar `i`'s shade, local (x, z).
static func shade_rect(i: int) -> Rect2:
	return Rect2(WALLS_X[i] + SHADE_DX.x, -SHADE_HALF, SHADE_DX.y - SHADE_DX.x, SHADE_HALF * 2.0)


static func pillar_at(i: int) -> Vector3:
	return Vector3(WALLS_X[i] + PILLAR_DX, 0, 0)


## The line a runner takes, local: plate, the middle of every gap, the finish.
static func line() -> Array[Vector3]:
	var out: Array[Vector3] = [PLATE_AT]
	for i in WALLS_X.size():
		out.append(Vector3(WALLS_X[i], 0, SIDES[i] * GAP_Z))
	out.append(Vector3(FINISH_X + 0.5, 0, 0))
	return out


## When a runner at RUN_SPEED who never stops stands in the middle of gap `i`, s after the start.
static func arrival(i: int) -> float:
	var pts := line()
	var d := 0.0
	for k in i + 1:
		d += pts[k].distance_to(pts[k + 1])
	return d / RUN_SPEED


# --- Playing it -------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	advance(delta)


func local_of(p: Node3D) -> Vector3:
	return to_local(p.global_position) if is_inside_tree() and p.is_inside_tree() else p.position - position


func inside(local: Vector3) -> bool:
	return local.x > -1.5 and local.x < LENGTH + 1.0 and absf(local.z) < WIDTH * 0.5 + 1.0


func advance(delta: float, players = null) -> void:
	_clock += delta
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	if state != State.RUNNING:
		_watch_plate(delta, pool)
		return
	if not is_instance_valid(runner) or runner.is_dead() or not inside(local_of(runner)):
		cancel()
		return
	elapsed += delta
	if hold > 0.0:
		hold = maxf(hold - delta, 0.0)
	else:
		front = minf(front + FRONT_SPEED * delta, FINISH_X - 1.5)
	dawn.size = Vector2(maxf(front, 0.01), WIDTH)
	dawn.position = Vector3(front * 0.5, 0, 0)
	_step_pillars(delta, pool)
	dawn.advance(delta, pool)
	for f in flares:
		f.advance(delta, pool)
	if burns >= LOST_AT:
		_lose()
	elif not runner.is_dead() and local_of(runner).x >= FINISH_X:
		_finish()


## Standing on the plate starts it. After a run it wakes again only once nobody stands on it.
func _watch_plate(delta: float, pool: Array) -> void:
	var who: PlayerController = null
	for p in pool:
		if p is PlayerController and not p.is_dead() and _flat(local_of(p) - PLATE_AT) <= PLATE_R and absf(local_of(p).y) < 2.0:
			who = p
	if who == null:
		_armed = true
		_on_plate = 0.0
	elif _armed:
		_on_plate += delta
		if _on_plate >= PLATE_HOLD:
			start(who)


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


func start(p: PlayerController) -> void:
	if state == State.RUNNING:
		return
	runner = p
	state = State.RUNNING
	elapsed = 0.0
	front = 0.0
	hold = 0.0
	burns = 0
	_on_plate = 0.0
	_armed = false
	for i in pillars.size():
		_raise(i)
	for m in mirrors:
		m.spent = false
	dawn.size = Vector2(0.01, WIDTH)
	dawn.position = Vector3.ZERO
	dawn.restart()
	_share_shade()
	for i in gap_flares.size():
		gap_flares[i].restart(beat_offset(i))
	for i in CORNERS.size():   # a corner bursts half a beat after the gap you came through
		var f := flares[gap_flares.size() + i]
		f.restart(beat_offset(int(CORNERS[i][0])) - f.period() * 0.5)
	_sound("lion_roar", PLATE_AT, -8.0, 0.6)
	_sound("sun_flare", Vector3(0, 1.5, 0), 0.0, 0.6)
	said.emit("The dawn comes up behind you. Run! Light burns, shade is safe.")
	started.emit()


## How far into its cycle gap flare `i` begins, so that its burst is over BURST_LEAD before the runner steps into its circle.
func beat_offset(i: int) -> float:
	var f := gap_flares[i]
	var enters := arrival(i) - SunHazard.FLARE_RADIUS / RUN_SPEED
	var burst := enters - BURST_LEAD - SunHazard.FLARE_LIVE
	return f.period() - SunHazard.FLARE_LIVE - burst


func hold_light(m: RunMirror) -> void:
	hold = MIRROR_HOLD
	_sound("sun_beam", m.position, 0.0, 0.8)
	if is_inside_tree():
		var beam := LightBeam.make(LightBeam.SUN, 0.12, 0.45)
		add_child(beam)
		beam.set_path(PackedVector3Array([m.global_position + Vector3(0, 1.2, 0), to_global(Vector3(front, 1.2, m.position.z * 0.4))]))
		var tw := beam.create_tween()
		tw.tween_interval(MIRROR_HOLD)
		tw.tween_callback(beam.queue_free)


func _burned(p: PlayerController, _amount: float) -> void:
	if p == runner and state == State.RUNNING:
		burns += 1


## Walked out, or knocked out: the hall goes quiet and waits.
func cancel() -> void:
	state = State.DONE if finishes > 0 else State.READY
	_quiet()


func _lose() -> void:
	losses += 1
	var p := runner
	cancel()
	var back := position + BACK_AT if not is_inside_tree() else to_global(BACK_AT)
	if is_inside_tree() and p.is_inside_tree():
		FallReturn.put(p, back)
	else:
		p.position = back
	_armed = true
	said.emit("The light carries you back. Stand on the sun-plate to try again.")
	lost.emit()


func _finish() -> void:
	state = State.DONE
	finishes += 1
	last_clean = burns == 0
	last_grade = grade_for(elapsed)
	_quiet()
	if not chest.opened:
		if chest.sealed or last_clean:
			chest.loot_table = "hidden_chest" if last_clean else "chest"
		chest.sealed = false
	_sound("power_down", CHEST_AT, -4.0, 1.4)
	_sound("moon_chime", CHEST_AT, 0.0, 1.5)
	var line_text := ""
	if chest.opened:
		line_text = "Clean. Not one burn." if last_clean else "You outran the dawn."
	elif last_clean:
		line_text = "Not one burn: a rich chest."
	elif chest.loot_table == "hidden_chest":
		line_text = "You outran the dawn. The chest is still the rich one."
	else:
		line_text = "The chest opens. Run again without a burn first and it becomes a rich one."
	said.emit(line_text)
	finished.emit(last_grade, elapsed, last_clean)


static func grade_for(seconds: float) -> int:
	return 3 if seconds <= GOLD else (2 if seconds <= SILVER else 1)


## What this trip still owes for its best grade so far (shards, and as much gold).
func take_pay() -> int:
	var owed := maxi(int(PAY[last_grade]) - _paid, 0)
	_paid += owed
	return owed


func is_record() -> bool:
	return finishes > 0 and (best <= 0.0 or elapsed < best)


func banner_text() -> String:
	return "%s: %s  %.1f s%s%s" % [TITLE.to_upper(), LaserRun.GRADE_NAMES[last_grade].to_upper(), elapsed,
		"  CLEAN" if last_clean else "", "  NEW BEST" if is_record() else ""]


## The HUD line while it runs ("" otherwise).
func timer_text() -> String:
	if state != State.RUNNING:
		return ""
	return "%s  %.1f s\n%s" % [TITLE, elapsed, "clean" if burns == 0 else "burns %d of %d" % [burns, LOST_AT]]


## Everything that hurts goes to sleep and the light fades; the pillars stand again at the next start.
func _quiet() -> void:
	dawn.set_active(false)
	for f in flares:
		f.set_active(false)


# --- Pillars ----------------------------------------------------------------------------------------------

func _step_pillars(delta: float, pool: Array) -> void:
	for i in pillars.size():
		var pl: Dictionary = pillars[i]
		if not pl.up:
			continue
		if pl.left < 0.0:
			if front < WALLS_X[i] + SHADE_DX.x:
				continue   # no light on it yet: nothing to shelter from
			for p in pool:
				var at := local_of(p)
				if p is PlayerController and not p.is_dead() and shade_rect(i).has_point(Vector2(at.x, at.z)):
					pl.left = PILLAR_STANDS
					_sound("slab_crack", pillar_at(i), 0.0, 1.3)
					break
			continue
		pl.left -= delta
		if pl.left <= 0.0:
			_fell(i)


func _fell(i: int) -> void:
	var pl: Dictionary = pillars[i]
	pl.up = false
	(pl.body as StaticBody3D).collision_layer = 0
	_share_shade()
	_sound("slab_crack", pillar_at(i), 3.0, 0.6)
	if is_inside_tree():
		WaveRing.pulse(self, pillar_at(i), 0.8, 3.0, 0.5, Color(0.75, 0.7, 0.62), 0.5)


func _raise(i: int) -> void:
	var pl: Dictionary = pillars[i]
	pl.up = true
	pl.left = -1.0
	(pl.body as StaticBody3D).collision_layer = pl.layer
	var stone: Node3D = pl.stone
	stone.position = Vector3.ZERO
	stone.rotation = Vector3.ZERO
	stone.visible = true


func pillars_up() -> int:
	return pillars.filter(func(p): return p.up).size()


## Hands the glare the shade of the pillars still standing (world rectangles, as SunHazard reads them).
func _share_shade() -> void:
	var o := global_position if is_inside_tree() else position
	dawn.shades.clear()
	for i in pillars.size():
		if pillars[i].up:
			var r := shade_rect(i)
			dawn.shades.append(Rect2(r.position + Vector2(o.x, o.z), r.size))


# --- The bot (tests and tests/smoke_arena.gd) ----------------------------------------------------------

## Where a careful runner at `at` (local) heads now: down the line, stopping short of a gap whose flare would catch them.
func guide(at: Vector3, speed: float = RUN_SPEED) -> Vector3:
	var pts := line()
	for i in WALLS_X.size():
		var gap := pts[i + 1]
		var after := gap + (pts[i + 2] - gap).normalized() * 3.0
		if at.x > gap.x + 1.0:
			continue
		var dist := _flat(at - gap)
		var f := gap_flares[i]
		if dist < SunHazard.FLARE_RADIUS:   # in the circle: through and out
			return after
		var short := gap + (pts[i] - gap).normalized() * (SunHazard.FLARE_RADIUS + 0.5)
		var through := (dist + SunHazard.FLARE_RADIUS + 0.3) / speed
		if dist > SunHazard.FLARE_RADIUS + 0.8:
			return short if at.x < short.x - 0.3 else gap
		if f.look() == &"live" or f.seconds_until_live() < through:
			return at
		return gap
	return pts[pts.size() - 1]


# --- Building -----------------------------------------------------------------------------------------------

func _build_hall() -> void:
	var th: Dictionary = DawnSanctum.DRESSING
	var stone := EnvMaterials.stone_wall(th.wall, th.moss, th.vein, WALL_SEEN, 0.04, 0)
	for i in WALLS_X.size():
		var z0: float = -WIDTH * 0.5 if SIDES[i] > 0.0 else -GAP_Z + GAP_HALF
		var z1: float = GAP_Z - GAP_HALF if SIDES[i] > 0.0 else WIDTH * 0.5
		_block(Vector3(WALLS_X[i], 0, (z0 + z1) * 0.5), Vector3(WALL_THICK, WALL_SEEN, z1 - z0), stone)
		# A taller broken end beside the gap, so the way through reads from two walls off.
		_mesh(self, _box(Vector3(WALL_THICK + 0.3, 2.3, 0.9)), stone, Vector3(WALLS_X[i], 1.15, SIDES[i] * (GAP_Z - GAP_HALF - 0.45)))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = PILLAR_R
		cyl.height = PILLAR_H
		cs.shape = cyl
		cs.position.y = PILLAR_H * 0.5
		body.add_child(cs)
		body.position = pillar_at(i)
		add_child(body)
		var look := Node3D.new()
		body.add_child(look)
		var col := CylinderMesh.new()
		col.top_radius = PILLAR_R * 0.86
		col.bottom_radius = PILLAR_R
		col.height = PILLAR_SEEN
		_mesh(look, col, stone, Vector3(0, PILLAR_SEEN * 0.5, 0))
		_mesh(look, _box(Vector3(1.8, 0.3, 1.8)), stone, Vector3(0, PILLAR_SEEN + 0.15, 0))
		pillars.append({"body": body, "stone": look, "up": true, "left": -1.0, "layer": body.collision_layer})
	for m in MIRRORS:
		var post := RunMirror.new()
		post.run = self
		post.mirror_name = "sun mirror"
		post.start_yaw = m.yaw
		post.position = m.at
		add_child(post)
		for c in post.get_children():
			if c is Label3D:
				c.position.y = SIGN_Y
		mirrors.append(post)
	chest = RunChest.new()
	chest.run = self
	chest.loot_table = "chest"
	chest.position = CHEST_AT
	chest.rotation.y = -PI / 2
	add_child(chest)
	_sign = Interactable.label(self, "Flare run\nStand on the sun-plate, then outrun the dawn", Color(1.0, 0.85, 0.3), SIGN_Y, 44)
	_sign.position += Vector3(PLATE_AT.x, 0, -5.0)


func _build_hazards() -> void:
	dawn = SunHazard.glare(Vector3.ZERO, Vector2(0.01, WIDTH), [], mode, overload)
	dawn.visible = false   # the hall draws its own light (FLOOR_SHADER)
	_adopt(dawn)
	_share_shade()
	for i in WALLS_X.size():
		var f := SunHazard.flare(Vector3(WALLS_X[i], 0, SIDES[i] * GAP_Z), 0.0, mode, overload)
		gap_flares.append(f)
		flares.append(f)
	for c in CORNERS:
		flares.append(SunHazard.flare(Vector3(WALLS_X[c[0]] + c[1], 0, c[2]), 0.0, mode, overload))
	for f in flares:
		f.rest_mult = REST_MULT
		_adopt(f)


## A hazard the run steps itself.
func _adopt(h: SunHazard) -> void:
	add_child(h)
	h.set_physics_process(false)
	h.hurt.connect(_burned)


func _build_look() -> void:
	var gold := SunHazard.GOLD
	var pm := PlaneMesh.new()
	pm.size = Vector2(LENGTH, WIDTH)
	pm.center_offset = Vector3(LENGTH * 0.5, 0, 0)
	_floor_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLOOR_SHADER
	_floor_mat.shader = sh
	_floor_mat.render_priority = -1   # under the flares' rings
	_floor_mat.set_shader_parameter("danger", SignalPalette.map_signal(GroundFx.DANGER))
	var rects: Array = []
	for i in WALLS_X.size():
		var r := shade_rect(i)
		rects.append(Vector4(r.get_center().x, r.get_center().y, r.size.x * 0.5, r.size.y * 0.5))
	_floor_mat.set_shader_parameter("shades", rects)
	_mesh(self, pm, _floor_mat, Vector3(0, 0.03, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The front: a low bank of light as wide as the hall.
	_curtain_mat = _light_mat(Color(gold, 0.0))
	_curtain = _mesh(self, _box(Vector3(0.5, 2.2, WIDTH)), _curtain_mat, Vector3(0, 1.1, 0))
	_curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ball := SphereMesh.new()
	ball.radius = 1.3
	ball.height = 2.6
	_sun = _mesh(self, ball, _light_mat(gold), Vector3(0.4, -1.5, 0))
	_sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.8, 0.5)
	_lamp.omni_range = 13.0
	_lamp.light_energy = 0.0
	add_child(_lamp)
	# The plate, and the line the run ends at.
	var amber := Color(1.0, 0.74, 0.28)
	var plate := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(PLATE_R, 0), amber, Color(amber, 0.4), 0.16, 0.05)
	plate.position += PLATE_AT
	add_child(plate)
	_plate_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(PLATE_R, 0), gold, Color(gold, 0.0), 0.12, 0.07)
	_plate_ring.position += PLATE_AT
	add_child(_plate_ring)
	var safe := SignalPalette.get_color("safe")
	var goal := GroundFx.decal(GroundFx.Shape.RECT, GroundFx.Mode.STAIN, Vector2(0.35, WIDTH * 0.5 - 0.3), safe, Color(safe, 0.5), 0.1, 0.05)
	goal.position += Vector3(FINISH_X, 0, 0)
	add_child(goal)
	_heat_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(1.1, 0), GroundFx.DANGER, Color(GroundFx.DANGER, 0.0), 0.16, 0.08)
	add_child(_heat_ring)
	_cage = Node3D.new()
	_cage.position = CHEST_AT
	add_child(_cage)
	var bar := _light_mat(Color(gold, 0.75))
	for i in 10:
		var a := TAU * i / 10.0
		_mesh(_cage, _box(Vector3(0.07, 1.7, 0.07)), bar, Vector3(cos(a) * 1.15, 0.85, sin(a) * 1.15))
	_draw_now(0.0)


static func _light_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


## A wall `look.y` tall to the eye and as high as any wall to the body.
func _block(at: Vector3, look: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(look.x, PILLAR_H, look.z)
	cs.shape = shape
	cs.position.y = PILLAR_H * 0.5
	body.add_child(cs)
	body.position = at
	add_child(body)
	_mesh(body, _box(look), mat, Vector3(0, look.y * 0.5, 0))


func _process(delta: float) -> void:
	_draw_now(delta)


func _draw_now(delta: float) -> void:
	var running := state == State.RUNNING
	_glow = move_toward(_glow, 1.0 if running else 0.0, delta * (4.0 if running else 1.6))
	_floor_mat.set_shader_parameter("front", front)
	_floor_mat.set_shader_parameter("glow", _glow)
	_floor_mat.set_shader_parameter("beat", 0.5 + 0.5 * sin(_clock * 11.0))
	var up: Array = []
	for i in pillars.size():
		var pl: Dictionary = pillars[i]
		var stone: Node3D = pl.stone
		if pl.up and pl.left >= 0.0 and running:   # trembling, harder and harder
			var k: float = 1.0 - pl.left / PILLAR_STANDS
			stone.position = Vector3(sin(_clock * 80.0), 0, cos(_clock * 67.0)) * 0.09 * k
			up.append(0.55 + 0.45 * sin(_clock * lerpf(10.0, 30.0, k)))
		else:
			if not pl.up and stone.visible:
				stone.position.y = move_toward(stone.position.y, -PILLAR_H - 0.5, delta * 7.0)
				stone.rotation.z = move_toward(stone.rotation.z, 0.25, delta * 0.5)
				stone.visible = stone.position.y > -PILLAR_H - 0.4
			up.append(1.0 if pl.up else 0.0)
	_floor_mat.set_shader_parameter("standing", up)
	_curtain.position.x = front
	_curtain.visible = _glow > 0.01
	# Held by a mirror it pales and flickers.
	_curtain_mat.albedo_color = Color(SunHazard.GOLD, _glow * (0.42 if hold <= 0.0 else 0.2 + 0.1 * sin(_clock * 30.0)))
	_sun.position.y = lerpf(-1.5, 2.2, smoothstep(0.0, 1.0, _glow))
	_sun.visible = _glow > 0.01
	_lamp.position = Vector3(front - 1.0, 3.2, 0)
	_lamp.light_energy = 1.8 * _glow
	_plate_ring.visible = _on_plate > 0.0 and not running
	GroundFx.set_param(_plate_ring, &"progress", clampf(_on_plate / PLATE_HOLD, 0.0, 1.0))
	_cage.visible = chest.sealed
	_sign.visible = not running
	# The heat you carry: a red ring that closes round your feet, as the glare's patch does.
	var heat := dawn.heat_of(runner) if running and is_instance_valid(runner) else 0.0
	_heat_ring.visible = heat > 0.05
	if _heat_ring.visible:
		_heat_ring.position = local_of(runner.drawn()) + Vector3(0, 0.08, 0)
		GroundFx.set_param(_heat_ring, &"progress", clampf(heat / SunHazard.GLARE_HEAT, 0.0, 1.0))


func _sound(sound: String, at: Vector3, db: float, pitch: float = 1.0) -> void:
	if is_inside_tree():
		Sfx.play(sound, to_global(at) + Vector3(0, 0.4, 0), db, pitch)
