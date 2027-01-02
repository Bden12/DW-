class_name BossFinish
extends TitleFilm
## The film of a felled boss (step 586, GDD 18 "Finishers", GDD 21): your own creature, in your coat, outpaces the very boss you just beat and
## ends it, each form in its own way:
##   FinishDance     Cindrel, Ember Dance: too quick to hit, then one cut
##   FinishHunt      Pyrefang, Red Hunt: rings round it, then the pack from three sides
##   FinishMountain  Magmaul, Mountainfall: takes its blow in one hand, throws it up, comes down with it
##   FinishBattery   Flarelock, Full Battery: over its back, four shells, and never looks round
##   FinishCandle    Ashveil, Last Candle: it only ever hits smoke; bound in script, burned, blown out
## Any boss can play its part: it is brought to one size on the set (`FOE_TALL`, `FOE_LONG`) and MOVES says how it roars, strikes and reels.
## The beats are consts, read by tools/audio/finish_score.py: bake the sound tracks again after moving one.
## You come from -x, the boss stands toward +x; the camera looks in from +z.

const FOE_TALL := 4.4              # metres on the set, at most
const FOE_LONG := 6.6              # nose to tail (or wing to wing), at most
## How each boss roars, strikes, strikes again and reels.
const MOVES := {
	"Spire Leviathan": ["lev_roar", "lev_snap", "lev_sweep", "lev_topple"],
	"Gloam Matriarch": ["gm_roar", "gm_lash", "gm_stomp", "gm_topple"],
	"Specimen Zero": ["sz_roar", "sz_sweep", "sz_slam", "sz_topple"],
	"Solarch": ["so_roar", "so_sweep", "so_land", "so_topple"],
	"Lunarch": ["td_pulse", "td_spit", "td_pulse", "lu_fold"],
	"Astrarch": ["as_roar", "as_stamp", "as_dash", "as_topple"],
	"Zenith Sovereign": ["zv_roar", "zv_strike", "zv_cast", "zv_topple"],
	"Tolmarrow": ["tm_roar", "tm_slam", "tm_flail", "tm_stuck"],
	"Bellwether": ["be_roar", "be_hook", "be_stomp", "be_topple"],
	"Klaxon": ["kx_roar", "kx_snap", "kx_fall", "kx_topple"],
	"Vesper": ["vs_roar", "vs_cut", "vs_dive", "vs_fallen"],
	"Lode Warden": ["lw_roar", "lw_rake", "lw_slam", "lw_topple"],
}
## Those that come up out of the ground (their pool is not on the set): how far they are sunk in it, as a share of their height.
const SUNK := {"Spire Leviathan": 0.3}
const ANY := ["evo_howl", "evo_slam", "evo_slam", "hit"]
enum Move { ROAR, STRIKE, STRIKE2, REEL }

const DUST := Color(0.13, 0.115, 0.11)

## Who plays: {form, coat, weapon} as ToolFilm.who_is, and {boss: its kind}. Set before setup.
var who := {}
var boss_kind := "Spire Leviathan"
var title := ""                    # what this finish is called
var me: Actor
var foe: Actor
var tall := 1.75                   # how high you stand
var foe_tall := 4.4                # how high it stands on the set
var foe_front := 2.0               # from its middle to its nose
var foe_tint := Color.WHITE        # its element's light
var foe_at := Vector3(2.4, 0, 0)   # where it stands; blows and shoves move it from there
var foe_turn := 5.0                # how fast it can turn after you (rad/s): always too slow
var foe_looks := true              # it keeps its eyes on you
var foe_burn := 0.0                # 0..1: white heat climbing it
var foe_shake := 0.0               # metres it trembles
var horizon := 0.3                 # the fire along the edge of the world

var _legs: Array = []              # [{who, t0, t1, a, b, high, face, ease}]: where a body goes (`walk`)
var _blows: Array = []             # [[time, reach]]: its lunges
var _foe_yaw := PI * 0.5
var _foe_size := 1.0
var _foe_low := 0.0                # metres it is sunk
var _rock: ShaderMaterial
var _chunks: Array = []            # {node, vel, spin}: what is left of it
var _wave := -1.0
var _embers: GPUParticles3D
var _column: GPUParticles3D        # the fire it goes up in


func _cast_forms(from: CreatureFormDef, to: CreatureFormDef, coat: Color) -> void:
	super(from, to, coat)
	name_at = 6.0
	flash_color = Color(1.0, 0.86, 0.62)
	stone.visible = true
	var form: CreatureFormDef = who.get("form", null) if who.get("form", null) != null else SliceContent.cindrel()
	me = cast(form, who.get("coat", Color.WHITE))
	tall = form.body_height
	_arm(form)
	wear_armor(me, who.get("armor", [null, null]))
	_cast_boss(who.get("boss", boss_kind))
	_rock = ShaderMaterial.new()
	_rock.shader = ROCK
	_rock.set_shader_parameter(&"rock", (SliceContent.enemy_data(boss_kind).color as Color).darkened(0.45))
	_embers = embers(80, Vector3(0.5, 0.45, 0), Vector3(8, 2.6, 5))
	_column = flames(Vector3.ZERO, 1.0, 130, 1.5, Vector3(0, 3.0, 0))


## The families this finish is made for: your own weapon if it is one of them, else the first.
func _arms() -> Array:
	return ["Longblade"]


func _arm(_form: CreatureFormDef) -> void:
	var fits := _arms()
	var w: WeaponDef = who.get("weapon", null)
	if w == null or not (w.family in fits):
		w = SliceContent.weapon(fits[0])
		who["weapon_art"] = ""   # a boss Mythic not made for this finish
	who["weapon"] = w
	var held := ModelLibrary.weapon_shape(w, who.get("weapon_art", ""))
	me.model.hold(held)
	me.set_meta(&"weapon", held)
	if MoveSets.of(w.family).get("dual", false):
		me.model.hold_off(ModelLibrary.weapon_shape(w, who.get("weapon_art", "")))


func _cast_boss(kind: String) -> void:
	boss_kind = kind if SliceContent.BOSSES.has(kind) else "Spire Leviathan"
	var d := SliceContent.enemy_data(boss_kind)
	foe_tint = ModelLibrary.glow_color(d.element)
	foe = beast(boss_kind)
	var box := box_of(foe.model)
	_foe_size = size_for(box)
	foe.scale = Vector3.ONE * _foe_size
	_foe_low = box.end.y * _foe_size * float(SUNK.get(boss_kind, 0.0))
	foe_tall = box.end.y * _foe_size - _foe_low
	foe_front = clampf(-box.position.z * _foe_size, 0.8, 3.2)
	foe.heat = ShaderMaterial.new()
	foe.heat.shader = HEAT
	foe.heat.set_shader_parameter(&"hi", foe_tall)
	for mi: MeshInstance3D in foe.model.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = foe.heat


## The box round a model as it stands, in its own space.
static func box_of(m: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var back := m.global_transform.affine_inverse()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := back * mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## How many times its model a boss is on the set: as big as fits both ways.
static func size_for(box: AABB) -> float:
	return minf(FOE_TALL / maxf(box.end.y, 0.5), FOE_LONG / maxf(maxf(box.size.x, box.size.z), 0.5))


# --- Moving about -------------------------------------------------------------------------------------

## `a` goes from `p` to `q` between `t0` and `t1`, `high` at the top of a leap. It looks where it goes, or along `face`.
func walk(a: Actor, t0: float, t1: float, p: Vector3, q: Vector3, high := 0.0, face := Vector3.ZERO, ease_kind := "") -> void:
	_legs.append({"who": a, "t0": t0, "t1": t1, "a": p, "b": q, "high": high, "face": face, "ease": ease_kind})


func _follow(a: Actor) -> void:
	var leg := {}
	for l in _legs:
		if l.who == a and (l.t0 <= t or leg.is_empty()):
			leg = l
	if leg.is_empty():
		return
	var span: float = maxf(leg.t1 - leg.t0, 0.001)
	var u := clampf((t - leg.t0) / span, 0.0, 1.0)
	var way: Vector3 = leg.b - leg.a
	way.y = 0.0
	var face: Vector3 = leg.face if leg.face != Vector3.ZERO else way
	if face.length() < 0.01:
		face = Vector3.RIGHT
	var k := u if leg.ease == "" else CreatureModel.ease_by(u, leg.ease)
	var runs: bool = leg.high == 0.0 and u > 0.0 and u < 1.0
	put(a, arc(leg.a, leg.b, leg.high, k), face, 0.0)
	a.velocity = way / span if runs else Vector3.ZERO


## The boss roars now.
func roar(secs: float) -> void:
	foe.act(_move(Move.ROAR), secs)


func _move(m: Move) -> String:
	return MOVES.get(boss_kind, ANY)[m]


## The boss strikes: it draws back, and the blow lands at `at`, `reach` metres out from where it stands.
func blow(at: float, m := Move.STRIKE, reach := 1.6, heavy := 0.55) -> void:
	var secs := 0.85
	var lead := CreatureModel.contact_time(_move(m), secs)
	if lead <= 0.0:
		lead = 0.3
	_blows.append([at, reach])
	cue(at - lead, func(): foe.act(_move(m), secs))
	cue(at, func():
		var way := Vector3(-sin(_foe_yaw), 0, -cos(_foe_yaw))
		var spot := heart_of(0.0) + way * (foe_front + 0.2)
		jolt(heavy)
		glint(spot + Vector3(0, 0.8, 0), foe_tint, 6.0, 8.0, 0.35)
		dust(Vector3(spot.x, 0.1, spot.z), 26, 5.0, DUST, 1.3, 1.3)
		spray(Vector3(spot.x, 0.2, spot.z), 30, 6.5, 75.0, 0.6))


## The boss takes one: it flinches and is knocked back `far`.
func hurt(at: Vector3, k := 0.5, far := 0.0, secs := 0.4) -> void:
	foe.act("hit", secs)
	foe.model.impact(0.12)
	jolt(k)
	glint(at, EMBER, 5.0 + 8.0 * k, 10.0, 0.4)
	spray(at, int(40 + 90 * k), 9.0, 180.0, 0.7)
	if far > 0.0:
		var from := foe_at
		var to := foe_at + (foe.position - me.position).normalized() * Vector3(far, 0, far)
		over(0.3, func(u: float): foe_at = from.lerp(to, 1.0 - pow(1.0 - u, 3.0)))


## The middle of the boss.
func heart_of(share := 0.55) -> Vector3:
	return foe.position + Vector3(0, _foe_low + foe_tall * share, 0)


# --- The end of it ------------------------------------------------------------------------------------

## It goes up: white, then only stones and fire.
func burst(k := 1.0) -> void:
	var at := heart_of(0.45)
	foe.visible = false
	flash(1.0)
	jolt(k)
	_wave = 0.3
	core.position = at
	spray(at, 170, 15.0, 120.0, 1.3)
	spray(at, 60, 9.0, 60.0, 1.8)
	dust(Vector3(at.x, 0.2, at.z), 48, 9.0, DUST, 2.4, 2.4)
	dust(at, 24, 5.0, Color(foe_tint.r, foe_tint.g, foe_tint.b).darkened(0.75), 2.0, 2.0)
	_column.position = Vector3(at.x, 0.2, at.z)
	_column.emitting = true
	over(0.8, func(u: float):
		if u >= 1.0:
			_column.emitting = false)
	for c: Dictionary in _chunks:
		var node: MeshInstance3D = c.node
		var out := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.1, 1.2), _rng.randf_range(-1, 0.55)).normalized()
		node.position = at + out * foe_tall * 0.25
		node.visible = true
		c["vel"] = out * _rng.randf_range(4.0, 11.0) + Vector3(0, 3.0, 0)


func _build_chunks(n := 22) -> void:
	for i in n:
		var r := rock(Vector3(0, -5, 0), _rng.randf_range(0.18, 0.62), _rock)
		r.visible = false
		_chunks.append({"node": r, "vel": Vector3.ZERO, "spin": Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * 7.0})


func _fly_chunks(dt: float) -> void:
	for c: Dictionary in _chunks:
		var node: MeshInstance3D = c.node
		if not node.visible or foe.visible:
			continue
		var vel: Vector3 = c.vel
		vel.y -= 12.0 * dt
		if node.position.y < 0.12 and vel.y < 0.0:
			vel = Vector3(vel.x * 0.45, -vel.y * 0.25, vel.z * 0.45)
		c["vel"] = vel
		node.position += vel * dt
		node.position.y = maxf(node.position.y, 0.05)
		node.rotation += (c.spin as Vector3) * dt * minf(vel.length() * 0.3, 1.5)
		node.set_instance_shader_parameter(&"glow", 1.7 * (1.0 - ramp(name_at, length - 0.6)) + 0.1)


# --- Every frame --------------------------------------------------------------------------------------

func _tick(dt: float) -> void:
	for a in _actors:
		if a != foe:
			_follow(a)
	_tick_foe(dt)
	_fly_chunks(dt)
	if _wave > 0.0:
		_wave += 11.0 * dt
	ground.set_shader_parameter(&"ring_wave", _wave if _wave < 32.0 else -1.0)
	_light(dt)


func _tick_foe(dt: float) -> void:
	if not foe.visible:
		return
	if foe_looks:
		var to := me.position - foe.position
		if Vector2(to.x, to.z).length() > 0.4:
			_foe_yaw = rotate_toward(_foe_yaw, atan2(-to.x, -to.z), foe_turn * dt)
	var way := Vector3(-sin(_foe_yaw), 0, -cos(_foe_yaw))
	var out := 0.0
	for b in _blows:
		out += -0.55 * (ramp(b[0] - 0.55, b[0] - 0.14) - ramp(b[0] - 0.14, b[0])) \
			+ b[1] * (ramp(b[0] - 0.14, b[0]) - ramp(b[0] + 0.28, b[0] + 0.85))
	var quiver := Vector3(sin(t * 71.0), 0, cos(t * 83.0)) * foe_shake
	foe.position = foe_at + way * out + quiver - Vector3(0, _foe_low, 0)
	foe.rotation.y = _foe_yaw
	foe.burn(foe_burn)
	foe.scale = Vector3.ONE * _foe_size * (1.0 + 0.05 * smoothstep(0.75, 1.0, foe_burn))


## The light of the set; a film leans on it with `mood`.
func _light(_dt: float) -> void:
	sky.set_shader_parameter(&"glow_at_horizon", horizon + 0.5 * beat(name_at, 1.4))
	core.omni_range = 11.0
	core.light_energy = 2.6 * foe_burn + 5.0 * beat(name_at - 0.1, 1.6)
	if foe.visible:
		core.position = heart_of(0.5) + Vector3(0, 0, foe_front * 0.6)


## Night over the arena, its edge lit in the boss's own colour. `from` is where the key comes from.
func arena(from: Vector3, bright := 1.5, edge := 2.2, back := Vector3(2.6, 2.4, -4.0)) -> Dictionary:
	var far := foe_tint.lerp(Color(0.2, 0.25, 0.4), 0.55).darkened(0.62)
	return {"sky": {"zenith": Color(0.012, 0.014, 0.032), "horizon": far, "cloud": far.lightened(0.08), "stars": 0.8, "ridge": 0.1, "lift": 1.0, "moon": 0.0,
			"glow_color": foe_tint.lerp(EMBER, 0.6)},
		"key": [Color(1.0, 0.86, 0.72), from, bright], "rim": [foe_tint.lerp(Color(0.75, 0.82, 1.0), 0.5), back, edge],
		"fog": [far.darkened(0.45), 0.018], "air": [Color(0.42, 0.46, 0.62), 0.34], "shadow": 26.0}


## A burning copy of you, left where you were: it holds `pose` and goes out over `secs`.
func echo() -> Actor:
	var form: CreatureFormDef = who.get("form", null) if who.get("form", null) != null else SliceContent.cindrel()
	var a := spirit(form, 0.0, 1.0)
	a.ghost.set_shader_parameter(&"alpha", 0.0)
	a.visible = false
	return a


func leave(a: Actor, pose: String, secs := 0.6, from := 1.0) -> void:
	a.position = me.position
	a.rotation = me.rotation
	a.velocity = Vector3.ZERO
	a.visible = true
	a.model.trigger(pose, 4.0)
	for i in 8:
		a.model._process(0.08)
	over(secs, func(u: float):
		a.ghost.set_shader_parameter(&"alpha", from * (1.0 - u))
		if u >= 1.0:
			a.visible = false)


## The streak a dash leaves: hot at the head, gone at once.
func dash(p: Vector3, q: Vector3, color := EMBER) -> void:
	var up := Vector3(0, tall * 0.45, 0)
	bolt(p + up, q + up, color, 0.34)
	bolt(p + up * 1.3, q + up * 1.3, Color(1.0, 0.85, 0.55), 0.08)
	bolt(p + up * 0.6, q + up * 0.6, color, 0.1)


## Your weapon's last blow, its contact `after` seconds from now (as ToolFilm.strike).
func strike(after: float, finisher := true) -> void:
	var set_ := MoveSets.of((who.weapon as WeaponDef).family)
	var move: String = set_.finisher if finisher else set_.combo[0]
	var share := CreatureModel.contact_time(move, 1.0)
	me.act(move, 0.45 if share <= 0.05 else clampf(after / share, 0.3, 1.4))


## The words of the closing card: [over it, the big ones, under it].
func words() -> Array:
	return ["%s FELLED" % boss_kind.to_upper(), title, (who.form as CreatureFormDef).display_name.to_upper() if who.get("form", null) != null else ""]


## The films by form.
static func film_for(form_id: StringName) -> BossFinish:
	match form_id:
		&"pyrefang": return FinishHunt.new()
		&"magmaul": return FinishMountain.new()
		&"flarelock": return FinishBattery.new()
		&"ashveil": return FinishCandle.new()
	return FinishDance.new()


## A line of fire drawn out both ways under the name.
func draw_mark(on: Control, at: Vector2, w: float, age: float) -> void:
	var k := CreatureModel.ease_by((age - 0.05) / 0.4, "out")
	if k <= 0.0:
		return
	var half := w * 0.6 * k
	for side in [-1.0, 1.0]:
		on.draw_polygon(PackedVector2Array([at + Vector2(0, 22), at + Vector2(half * side, 25), at + Vector2(0, 28)]),
			PackedColorArray([Color(1.0, 0.72, 0.3, 0.95), Color(1.0, 0.4, 0.08, 0.0), Color(1.0, 0.72, 0.3, 0.95)]))
