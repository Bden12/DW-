class_name GridTrial
extends CrucibleTrial
## The Trial of the Grid (step 678; docs/PLAN-crucible-trials.md; GDD 09 "The Crucible"): a power floor that plays patterns at you.
##   Beat      some tiles light, the rest hatch over red for `show` s, then the floor fires for FIRE s: be on a lit tile. The current
##             climbs (a jump is no help) and the rim outside the grid is live too.
##   Rounds    ROUND_BEATS beats each, quicker and with fewer lit tiles. A low laser bar crosses every BAR_EVERY beats: jump it.
##   Finish    gather in the west columns; the lit band runs east along a trail, and the main fuse at its end shorts the floor out.
##   Fuses     a wrong step or a bar costs one of FUSES, never health. The last one lost ends the try. All kept is Gold.
## Beats are dealt fresh each try (`deal`), and only if the furthest lit tile you could stand on has one of the next within reach of
## a walker at WALK after REACT s to see it.

const COLS := 7
const ROWS := 5
const TILE := 3.0
const FIELD_AT := Vector3(-2.5, 0, 0)      # the grid's middle in the hall
const APRON := 35                          # the "tile" by the main fuse: safe only at the very end
const APRON_X := 12.4                      # its far edge
const FUSE_AT := Vector3(10.0, 0, 0)
const FUSE_REACH := 2.0
const FUSES := 3
const FIRE := 0.35
const EDGE := 0.25                         # how far over a lit tile's edge still counts
const GRACE := 1.0                         # one mistake costs one fuse
const WALK := 5.1
const REACT := 0.4
const INSET := 0.4
const ROUND_BEATS := [5, 6, 7]
const SHOW := [2.1, 1.75, 1.45]
const SHOW_MODE := [1.0, 0.94, 0.88, 0.83]
const FIRST_MORE := 0.8                    # the first beat of all is longer
const BREAK := 1.6                         # between rounds: every tile is safe
const BAR_EVERY := [[0, 3, 2], [0, 3, 2], [4, 3, 2], [4, 3, 2]]
const BAR_SPEED := 11.0                    # m/s: well over a run, so nobody who runs along with a bar stays in it longer than a jump lasts
const GATHER := 3.2
const RUN_SHOW := [1.2, 1.15, 1.1, 1.08]   # the run east: one column a step
const RUN_WIDE := 3                        # columns of the trail alight at once
const LAST_SHOW := 2.6
const LIT := Color(0.35, 0.8, 1.0)

const FLOOR_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float lit[36];
uniform float charge = 0.0;
uniform float fire = 0.0;
uniform float glow = 0.0;
uniform float gone = 0.0;
uniform float calm = 0.0;
uniform vec4 safe_col : source_color = vec4(0.35, 0.8, 1.0, 1.0);
uniform vec4 danger : source_color = vec4(1.0, 0.08, 0.05, 1.0);
uniform vec2 origin;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = (at.xz - origin) / 3.0;
	vec2 cell = floor(q);
	vec2 uv = fract(q) - 0.5;
	bool on_grid = cell.x >= 0.0 && cell.x < 7.0 && cell.y >= 0.0 && cell.y < 5.0;
	bool apron = !on_grid && at.x > origin.x + 21.0;
	float box = max(abs(uv.x), abs(uv.y));
	float l = 0.0;
	if (on_grid) { l = lit[int(cell.y) * 7 + int(cell.x)]; }
	else if (apron) { l = lit[35]; }
	vec3 col = safe_col.rgb;
	float a = 0.0;
	if (on_grid) { a = smoothstep(0.462, 0.485, box) * mix(0.3, 0.75, glow); }   // the seams, always there
	if (l > 0.5) {
		// Lit: a solid tile, a bright rim, and a square that closes in as the beat runs out.
		float rim = on_grid ? smoothstep(0.40, 0.43, box) : 0.0;
		float left = 0.40 * (1.0 - charge);
		float ring = on_grid ? smoothstep(0.035, 0.0, abs(box - left)) : 0.0;
		col = mix(safe_col.rgb, vec3(1.0), max(rim * 0.35, ring) + fire * 0.15);
		a = glow * (0.40 + 0.5 * max(rim, ring));
	} else if (glow > 0.0) {
		// About to be live: hatching that thickens until the floor fires, then arcs all over it.
		float stripe = fract((at.x + at.z) * 0.55);
		float hatch = step(stripe, 0.12 + 0.5 * charge) * (1.0 - calm);
		col = danger.rgb;
		a = max(a, hatch * glow * (0.16 + 0.36 * charge));
		if (fire > 0.0) {
			// Thin arcs that crawl; no flicker over the whole screen.
			float t = TIME * 5.0;
			float w1 = abs(sin(at.x * 1.1 + 1.4 * sin(at.z * 1.9 + t) + 0.5 * sin(at.z * 6.1 - t)));
			float w2 = abs(sin(at.z * 1.3 + 1.2 * sin(at.x * 1.7 - t) + 0.5 * sin(at.x * 5.3 + t)));
			float arc = max(smoothstep(0.09, 0.02, w1), smoothstep(0.07, 0.015, w2));
			col = mix(danger.rgb, vec3(1.0, 0.85, 0.65), arc);
			a = max(a, fire * (0.42 + 0.4 * arc));
		}
	}
	// Shorted out: the tiles die in a scatter.
	a *= 1.0 - gone * step(hash(cell + 3.0), gone * 1.2);
	ALBEDO = col;
	ALPHA = a;
}
"""


## A laser bar of the trial: it costs a fuse, not health.
class TrialBar extends LaserHazard:
	var trial: GridTrial

	func _hurt(p: PlayerController) -> void:
		hits += 1
		hurt.emit(p, 0.0)
		trial.strike(p)


var beats: Array = []              # {"lit": Array[int], "show": s, "round": 0-3 (3 = the run), "bar": bool a bar sets off}
var beat := 0
var phase := &"rest"               # rest, show, fire
var fuses := FUSES
var bar: TrialBar
var rng := Sim.dice()
var _t := 0.0
var _grace := 0.0
var _hit_this := false
var _glow := 0.0
var _flash := 0.0
var _gone := 0.0
var _mat: ShaderMaterial
var _lamp: OmniLight3D
var _core: StandardMaterial3D
var _fuse_shield: MeshInstance3D
var _pips: Array[MeshInstance3D] = []


func _init() -> void:
	title = "Trial of the Grid"
	hint = "Stand on the plate. Then stand only on lit tiles"
	hall = Vector2(35, 20)
	plate_at = FIELD_AT
	back_at = FIELD_AT + Vector3(0, 0, -3.0)
	chest_at = Vector3(14.0, 0, 0)
	tint = LIT
	frame_at = Vector3(0.5, 0, 1.0)
	frame_share = 0.62


# --- Tiles (pure) ------------------------------------------------------------------------------------------

static func tile_at(id: int) -> Vector3:
	if id == APRON:
		return FUSE_AT + Vector3(-0.8, 0, 0)
	return FIELD_AT + Vector3((id % COLS - (COLS - 1) * 0.5) * TILE, 0, (id / COLS - (ROWS - 1) * 0.5) * TILE)


static func west() -> float:
	return FIELD_AT.x - COLS * TILE * 0.5


static func east() -> float:
	return FIELD_AT.x + COLS * TILE * 0.5


## The tile's rectangle (x, z).
static func tile_rect(id: int) -> Rect2:
	if id == APRON:
		return Rect2(east(), -ROWS * TILE * 0.5, APRON_X - east(), ROWS * TILE)
	var c := tile_at(id)
	return Rect2(c.x - TILE * 0.5, c.z - TILE * 0.5, TILE, TILE)


static func on_any(local: Vector3, lit: Array) -> bool:
	for id in lit:
		if tile_rect(id).grow(EDGE).has_point(Vector2(local.x, local.z)):
			return true
	return false


## The furthest anyone standing on a tile of `from` has to walk to be well on one of `to`.
static func reach(from: Array, to: Array) -> float:
	var worst := 0.0
	for a in from:
		var near := INF
		for b in to:
			var dx := absi(int(a) % COLS - int(b) % COLS)
			var dz := absi(int(a) / COLS - int(b) / COLS)
			near = minf(near, Vector2(dx * TILE + INSET if dx > 0 else 0.0, dz * TILE + INSET if dz > 0 else 0.0).length())
		worst = maxf(worst, near)
	return worst


## How far a walker gets in a beat's show, once they have seen it.
static func stride(show: float) -> float:
	return maxf(show - REACT, 0.0) * WALK


static func pick(rule: Callable) -> Array:
	var out: Array = []
	for r in ROWS:
		for c in COLS:
			if rule.call(c, r):
				out.append(r * COLS + c)
	return out


## The patterns of a round, each one shape you can name at a glance.
static func patterns(round_i: int) -> Array:
	var out: Array = []
	match round_i:
		0:   # half the floor: a checkerboard, wide stripes, frame and heart
			for k in 2:
				out.append(pick(func(c, r): return (c + r) % 2 == k))
				out.append(pick(func(c, r): return (c / 2) % 2 == k))
				out.append(pick(func(_c, r): return r % 2 == k))
			out.append(pick(func(c, r): return c in [0, 6] or r in [0, 4]))
			out.append(pick(func(c, r): return c in [1, 2, 3, 4, 5] and r in [1, 2, 3]))
		1:   # a third: single columns, slants, crosses
			for k in 3:
				out.append(pick(func(c, _r): return c % 3 == k))
				out.append(pick(func(c, r): return (c + r) % 3 == k))
				out.append(pick(func(c, r): return (c - r + 6) % 3 == k))
			for k in 2:
				out.append(pick(func(c, r): return c % 2 == k and r % 2 == 1 - k or c % 4 == 1 + k and r == 2))
		_:   # a quarter: single tiles
			for k in 2:
				for j in 2:
					out.append(pick(func(c, r): return c % 2 == k and r % 2 == j))
			for k in 4:
				out.append(pick(func(c, r): return (c + 2 * r) % 4 == k))
	return out


func show_of(round_i: int) -> float:
	return float(SHOW[round_i]) * by_mode(SHOW_MODE)


func bar_every(round_i: int) -> int:
	return BAR_EVERY[clampi(int(mode), 0, 3)][round_i]


## Deals a try: three rounds, the gathering, the run east and the fuse.
func deal() -> Array:
	var out: Array = []
	var last: Array = [2 * COLS + 3]   # the plate's own tile
	for ri in 3:
		var show := show_of(ri)
		var pool := patterns(ri)
		if ri > 0:   # a round's break lights every tile: you may stand anywhere
			last = range(COLS * ROWS)
		for i in int(ROUND_BEATS[ri]):
			var s := show + (FIRST_MORE if ri == 0 and i == 0 else 0.0)
			var room := stride(s if i > 0 or ri == 0 else s + BREAK)
			var fit := pool.filter(func(p): return p != last and reach(last, p) <= room)
			# Rather a pattern that makes you move: of the ones in reach, those sharing least with the last.
			fit.sort_custom(func(a, b): return _shared(a, last) < _shared(b, last))
			var chosen: Array = fit[rng.randi_range(0, mini(fit.size() - 1, maxi(fit.size() / 2, 2)))] if not fit.is_empty() else last
			var every := bar_every(ri)
			out.append({"lit": chosen, "show": s, "round": ri, "bar": every > 0 and i % every == every - 1 - (1 if every > 2 else 0) and i < int(ROUND_BEATS[ri]) - 1})
			last = chosen
	out.append({"lit": pick(func(c, _r): return c < RUN_WIDE), "show": GATHER, "round": 3, "bar": false})
	# The trail: two rows wide, it sidesteps by one row at most, and each column also keeps the rows of the one before.
	var top := rng.randi_range(0, ROWS - 2)
	var tops := [top]
	for c in COLS - 1:
		top = clampi(top + (1 if rng.randf() < 0.5 else -1), 0, ROWS - 2)
		tops.append(top)
	for k in range(1, COLS - RUN_WIDE + 1):
		var step := pick(func(c, r): return c >= k and c < k + RUN_WIDE and (r in [tops[c], tops[c] + 1] or r in [tops[c - 1], tops[c - 1] + 1]))
		# Never less than the longest walk asks (the first step's, from three whole columns onto the trail, is the long one).
		out.append({"lit": step, "show": maxf(by_mode(RUN_SHOW), reach(out[-1].lit, step) / WALK + REACT), "round": 3, "bar": false})
	var end_lit: Array = pick(func(c, _r): return c == COLS - 1)
	end_lit.append(APRON)
	out.append({"lit": end_lit, "show": LAST_SHOW, "round": 3, "bar": false})
	return out


static func _shared(a: Array, b: Array) -> int:
	return a.filter(func(x): return x in b).size()


# --- Playing it -------------------------------------------------------------------------------------------

func _begin() -> void:
	beats = deal()
	beat = 0
	fuses = FUSES
	_grace = 0.0
	_gone = 0.0
	bar.set_active(false)
	_rest(1.2)
	sound("core_reboot", FIELD_AT, -2.0)
	said.emit("The grid wakes. Be on a lit tile each time the floor fires.")


func _rest(seconds: float) -> void:
	phase = &"rest"
	_t = seconds


func now() -> Dictionary:
	return beats[mini(beat, beats.size() - 1)] if not beats.is_empty() else {"lit": [], "show": 1.0, "round": 0, "bar": false}


## 1, 2, 3 as you play them; 4 is the run.
func round_no() -> int:
	return int(now().round) + 1


## The tiles that are safe to stand on now (a rest: all of them).
func safe() -> Array:
	return range(COLS * ROWS) if phase == &"rest" else now().lit


func fuse_open() -> bool:
	return state == State.RUNNING and beat >= beats.size() - 1 and phase != &"rest"


func _step(delta: float, pool: Array) -> void:
	_grace = maxf(_grace - delta, 0.0)
	_t -= delta
	match phase:
		&"rest":
			if _t <= 0.0:
				_show_beat()
		&"show":
			if _t <= 0.0:
				phase = &"fire"
				_t = FIRE
				_hit_this = false
				_flash = 1.0
				sound("shock_zap", FIELD_AT, -3.0, 0.85 + 0.08 * round_no())
		&"fire":
			if not _hit_this and not on_any(local_of(runner), now().lit):
				_hit_this = true
				strike(runner)
			if state == State.RUNNING and _t <= 0.0:
				_next_beat()
	if state != State.RUNNING:
		return
	if bar.active:
		bar.advance(delta, pool)
		if state != State.RUNNING:
			return
		if bar._t >= LaserHazard.SWEEP_WARN + bar.travel_time():
			bar.set_active(false)
	if fuse_open() and flat(local_of(runner) - FUSE_AT) <= FUSE_REACH:
		_short_out()


func _show_beat() -> void:
	phase = &"show"
	_t = float(now().show)
	sound("plate_step", FIELD_AT, -2.0, 0.8 + 0.12 * int(now().round) + 0.03 * beat)
	if now().bar:
		_send_bar()
	if beat == beats.size() - 1:
		sound("core_open", FUSE_AT, 0.0)


func _next_beat() -> void:
	if beat >= beats.size() - 1:   # the last one repeats until the fuse is reached
		_show_beat()
		return
	var was: int = now().round
	beat += 1
	if int(now().round) == was:
		_show_beat()
		return
	_rest(BREAK)
	if int(now().round) < 3:
		sound("core_surge", FIELD_AT, -2.0, 0.9 + 0.1 * int(now().round))
		said.emit("Round %d. Faster%s" % [round_no(), ", and jump the laser bar." if bar_every(int(now().round)) > 0 and bar_every(was) == 0 else "."])
	else:
		sound("run_klaxon", FIELD_AT, -4.0)
		said.emit("The grid overloads! West side first, then follow the light east to the main fuse.")


func _send_bar() -> void:
	bar.speed_mult = BAR_SPEED / LaserHazard.SWEEP_SPEED
	bar.phase_offset = 0.0
	bar.set_active(true)


## A wrong step or a bar.
func strike(p: PlayerController) -> void:
	if p != runner or state != State.RUNNING or _grace > 0.0:
		return
	_grace = GRACE
	fuses -= 1
	sound("shock_crackle", local_of(p), 2.0)
	if is_inside_tree() and p.is_inside_tree():
		p.jolt_camera(0.35)
		p.popup_text("fuse lost: %d left" % fuses, Color(1.0, 0.75, 0.4))
		WaveRing.pulse(self, p.global_position, 0.4, 2.0, 0.35, GroundFx.DANGER, 0.5)
	if fuses <= 0:
		lose("All three fuses are gone, and the grid throws you back.")


func _short_out() -> void:
	_flash = 1.0
	sound("power_down", FUSE_AT, 2.0, 0.7)
	sound("blast", FUSE_AT, -4.0, 1.2)
	if is_inside_tree():
		for i in 3:
			WaveRing.pulse(self, to_global(FUSE_AT), 0.6, 6.0 + 5.0 * i, 0.5 + 0.25 * i, LIT, 0.6)
	finish(clampi(fuses, 1, 3))
	_gone = 0.01


func _quiet() -> void:
	phase = &"rest"
	if bar != null:
		bar.set_active(false)


func status() -> String:
	var part := "to the main fuse!" if round_no() > 3 else "round %d of 3" % round_no()
	return "%s\nfuses %d of %d" % [part, fuses, FUSES]


func chest_hint() -> String:
	return "Reach the main fuse to open it"


# --- The bot (tests and tests/smoke_arena.gd) ----------------------------------------------------------

## Where a careful walker at `at` (local) heads now.
func guide(at: Vector3) -> Vector3:
	if fuse_open():
		return FUSE_AT + Vector3(-1.2, 0, 0)
	if phase == &"rest":
		return Vector3(west() + TILE, 0, clampf(at.z, -5, 5)) if round_no() == 4 else at
	if phase == &"fire":
		return at
	var best := at
	var near := INF
	for id in now().lit:
		var r := tile_rect(id).grow(-0.8)
		var q := Vector3(clampf(at.x, r.position.x, r.end.x), 0, clampf(at.z, r.position.y, r.end.y))
		if flat(q - at) < near:
			near = flat(q - at)
			best = q
	return best


## Whether to jump now, walking at `vel`: a bar will be at your feet as you reach the height that clears it.
func jump_now(at: Vector3, vel := Vector3.ZERO) -> bool:
	if not bar.active:
		return false
	for t in [0.09, 0.12, 0.15]:
		var pose := bar.pose_at(bar._t + t)
		if pose.live and bar.beam_hits(pose.beams[0], world(Vector3(at.x, 0, at.z) + vel * t)):
			return true
	return false


# --- Look ---------------------------------------------------------------------------------------------------

func _build() -> void:
	bar = TrialBar.new()
	bar.trial = self
	bar.kind = LaserHazard.Kind.SCAN
	bar.mode = mode
	bar.overload = overload
	bar.size = hall - Vector2(0.6, 0.6)
	bar.active = false
	bar.tag = &"grid_bar"
	add_child(bar)
	bar.set_physics_process(false)
	Sim.reseed(rng)
	var pm := PlaneMesh.new()
	pm.size = hall - Vector2(0.4, 0.4)
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLOOR_SHADER
	_mat.shader = sh
	_mat.render_priority = -1   # under the bar and the plate
	_mat.set_shader_parameter("origin", Vector2(west(), -ROWS * TILE * 0.5))
	_mat.set_shader_parameter("safe_col", SignalPalette.map_signal(LIT))
	_mat.set_shader_parameter("danger", SignalPalette.map_signal(GroundFx.DANGER))
	mesh_in(self, pm, _mat, Vector3(0, 0.03, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp = OmniLight3D.new()
	_lamp.light_color = LIT
	_lamp.omni_range = 16.0
	_lamp.light_energy = 0.0
	_lamp.position = FIELD_AT + Vector3(0, 4.0, 0)
	add_child(_lamp)
	# The main fuse: a squat column with a glowing core behind a shield, and the three fuses as lamps on its brow.
	var steel := LabKit.worn(LabKit.STEEL, 0.4)
	_core = glow_mat(Color(1.0, 0.78, 0.3))
	mesh_in(self, cylinder(0.75, 0.6, 0.5), steel, FUSE_AT + Vector3(0, 0.25, 0))
	mesh_in(self, cylinder(0.26, 0.26, 1.2), _core, FUSE_AT + Vector3(0, 1.1, 0))
	mesh_in(self, cylinder(0.55, 0.65, 0.4), steel, FUSE_AT + Vector3(0, 1.85, 0))
	for i in 3:
		var a := TAU * i / 3.0
		mesh_in(self, box(Vector3(0.12, 1.4, 0.12)), steel, FUSE_AT + Vector3(cos(a) * 0.48, 1.1, sin(a) * 0.48))
		var lamp := glow_mat(LIT)
		_pips.append(mesh_in(self, box(Vector3(0.2, 0.2, 0.2)), lamp, FUSE_AT + Vector3(-0.35 + 0.35 * i, 2.12, 0.3)))
	_fuse_shield = mesh_in(self, cylinder(1.0, 1.0, 2.0), glow_mat(Color(LIT, 0.22)), FUSE_AT + Vector3(0, 1.0, 0))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.75
	shape.height = 2.0
	cs.shape = shape
	cs.position.y = 1.0
	body.add_child(cs)
	body.position = FUSE_AT
	add_child(body)


func _dress(delta: float) -> void:
	if _mat == null:
		return
	var running := state == State.RUNNING
	_glow = move_toward(_glow, 1.0 if running else (0.0 if _gone <= 0.0 else _glow), delta * 3.0)
	_flash = move_toward(_flash, 0.0, delta * 3.5)
	if _gone > 0.0 and not running:
		_gone = minf(_gone + delta * 0.8, 1.0)
		if _gone >= 1.0:
			_gone = 0.0
			_glow = 0.0
	var on := PackedFloat32Array()
	on.resize(36)
	if running:
		for id in safe():
			on[id] = 1.0
	_mat.set_shader_parameter("lit", on)
	_mat.set_shader_parameter("glow", _glow)
	_mat.set_shader_parameter("gone", _gone)
	_mat.set_shader_parameter("calm", 1.0 if phase == &"rest" else 0.0)
	_mat.set_shader_parameter("charge", clampf(1.0 - _t / float(now().show), 0.0, 1.0) if phase == &"show" else (1.0 if phase == &"fire" else 0.0))
	_mat.set_shader_parameter("fire", 1.0 if running and phase == &"fire" else 0.0)
	_lamp.light_energy = _glow * (0.5 + 0.3 * round_no()) + _flash * 2.0
	_fuse_shield.visible = not fuse_open()
	_core.albedo_color = Color(1.0, 0.78, 0.3) * (1.0 + (0.35 * sin(_clock * 14.0) if fuse_open() else 0.0)) if state != State.DONE or running else Color(0.25, 0.22, 0.18)
	for i in _pips.size():
		(_pips[i].material_override as StandardMaterial3D).albedo_color = LIT if not running or i < fuses else Color(0.12, 0.13, 0.15)
