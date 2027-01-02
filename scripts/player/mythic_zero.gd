class_name MythicZero
extends MythicSet
## Step 742: Specimen Zero's six (docs/PLAN-boss-mythics.md section 5). Run hot for as long as you dare, then vent.

const HEAT := &"bm_red_heat"
const LOCK := &"bm_locked_on"
const TIP := &"bm_left_in"
const PRISM := &"bm_prisms"
const SWEEP := &"bm_sweep"
const LEASH := &"bm_off_leash"
const AMBER := Color(1.0, 0.8, 0.4)
const LOOK_STEP := 0.1      # s between looks at what you aim at

var heat := 0              ## Red Heat: Burns counted
var hot := 0.0             ## ... and seconds left running hot
var punches := 0           ## Off the Leash: punches in the run
var _idle := 0.0           # s since the last punch
var _aim: Combatant        # Locked On: whom you aim at
var _aim_t := 0.0
var _look := 0.0
var beaming := false       ## Sweep: the beam is out
var _beam_fx: MeshInstance3D
var _beat := 0.0


func reset() -> void:
	heat = 0
	hot = 0.0
	punches = 0
	_aim = null
	_aim_t = 0.0
	_stop_beam()


func tick(delta: float) -> void:
	if (heat > 0 or hot > 0.0) and not on(HEAT):
		heat = 0
		hot = 0.0
	hot = maxf(hot - delta, 0.0)
	_idle += delta
	if punches > 0 and (_idle > num(LEASH, "gap") or not on(LEASH)):
		punches = 0
	_lock(delta)
	_tips(delta)
	_beam(delta)
	_beat -= delta
	if _beat <= 0.0:
		_beat = 1.0
		for s in pc.myth.of(LEASH):
			for e in SpellShapes.enemies(pc):
				if s.covers(e):
					pc.myth._hurt(e, s.power_of * num(LEASH, "puddle"))
					pc.inflict(e, Enums.Status.SHOCK, 0.0, false, false)


func struck(enemy: Combatant, dmg: float, clean: bool, pull: Dictionary) -> void:
	if on(TIP):
		_strike_tip(enemy, dmg, clean)
	elif on(PRISM) and clean and not pull.is_empty():
		if pull.get("charged", false):
			if pc.myth._once(PRISM):
				var s := pc.myth._lay(PRISM, enemy.global_position)
				Sfx.play("finish_pierce", s.global_position + Vector3(0, 1, 0), -8.0, 1.5, true)
		else:
			_split(enemy, dmg)
	elif on(LEASH) and clean:
		_idle = 0.0
		if pc._finishing and punches >= _most_punches() and pc.myth._once(LEASH):
			var s := pc.myth._lay(LEASH, enemy.global_position)
			s.power_of = dmg
			Sfx.play("thunder", s.global_position, -14.0, 1.6, true)
		elif pc.myth._once(&"punch"):
			punches = mini(punches + 1, _most_punches())


func bonus(_enemy: Combatant) -> float:
	return num(HEAT) if hot > 0.0 else 0.0


func meters() -> Array:
	var out: Array = []
	if on(HEAT):
		var need := int(num(HEAT, "need"))
		out.append({"key": HEAT, "name": BossMythics.display_name(HEAT), "icon": "heat", "n": need if hot > 0.0 else heat, "of": need,
			"text": "HOT %.0f" % ceilf(hot) if hot > 0.0 else ""})
	if on(LOCK):
		out.append({"key": LOCK, "name": BossMythics.display_name(LOCK), "icon": "lock_on", "n": emitters(), "of": int(num(LOCK, "most"))})
	if on(LEASH):
		out.append({"key": LEASH, "name": BossMythics.display_name(LEASH), "icon": "leash", "n": punches, "of": _most_punches(), "text": "+%d%%" % roundi(haste() * 100.0)})
	return out


# --- Red Heat ----------------------------------------------------------------------------------

func inflicted(_enemy: Combatant, kind: Enums.Status) -> void:
	if kind != Enums.Status.BURN or not on(HEAT) or hot > 0.0:
		return
	heat += 1
	if heat >= int(num(HEAT, "need")):
		heat = 0
		hot = num(HEAT, "secs")
		pc.popup_text("Running hot", AMBER)
		Sfx.play("finish_fire", pc.global_position + Vector3(0, 1, 0), -7.0, 1.2, true)


func soften(_damage: float) -> float:
	return 1.0 + num(HEAT, "taken") if hot > 0.0 else 1.0


## Your guard vents the coat early: coolant all round, which can react with what burns there.
func guard_raised() -> void:
	if hot <= 0.0 or not pc.is_inside_tree():
		return
	hot = 0.0
	var r := num(HEAT, "radius")
	var at := pc.global_position
	pc.myth._ring(at, r, MythicPlay.SILVER)
	for i in 6:
		pc.myth._splash(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0) * r * 0.6, 1.0, 4.0)
	Sfx.play("geyser_burst", at, -6.0, 1.3, true)
	pc.popup_text("Vent", MythicPlay.SILVER)
	for e in pc.myth._within(at, r):
		pc.myth._hurt(e, pc.stats.strength * num(HEAT, "vent"))
		pc.inflict(e, Enums.Status.CHILL, pc.stats.strength * num(HEAT, "vent"))


# --- Locked On ---------------------------------------------------------------------------------

func emitters() -> int:
	return pc.myth.marks_of(LOCK).reduce(func(n, m): return n + m.n, 0)


func _lock(delta: float) -> void:
	if not on(LOCK) or not pc.is_inside_tree() or not pc.is_aiming_gun():
		_aim = null
		_aim_t = 0.0
		return
	_aim_t += delta
	_look -= delta
	if _look > 0.0:
		return
	_look = LOOK_STEP
	look_at(pc.aim_target().get("enemy"))


## You have `enemy` in the sights now.
func look_at(enemy: Combatant) -> void:
	if enemy != _aim:
		_aim = enemy
		_aim_t = 0.0
	if _aim == null or _aim_t < num(LOCK, "lock") or emitters() >= int(num(LOCK, "most")):
		return
	_aim_t = 0.0
	var m := MythicMark.put(pc.myth, enemy, LOCK)
	m.left = num(LOCK, "secs")
	m.count(m.n + 1)
	Sfx.play("finish_star", enemy.global_position + Vector3(0, 1, 0), -12.0, 1.2 + 0.15 * emitters(), true)


func fired(pull: Dictionary) -> void:
	if not pull.get("charged", false) or not on(LOCK):
		return
	var from := pc.global_position + Vector3(0, 1.7, 0)
	var i := 0
	for m: MythicMark in pc.myth.marks_of(LOCK):
		if m.alive():
			for k in m.n:
				var side := pc.global_basis.x * (0.5 if i % 2 == 0 else -0.5)
				FinisherFx.streak(pc.get_parent(), from + side, m.on.global_position + Vector3(0, 1.0, 0), AMBER, 0.12, 0.25)
				i += 1
			pc.myth._hurt(m.on, pc.myth.shell(m.on) * maxi(pc.weapon.pellets, 1) * Tuning.CHARGE_MULT * num(LOCK) * m.n)
		pc.myth.drop_mark(m)
	if i > 0:
		Sfx.play("finish_pierce", from, -5.0, 1.3, true)


# --- Left In -----------------------------------------------------------------------------------

func _strike_tip(enemy: Combatant, dmg: float, clean: bool) -> void:
	for m: MythicMark in pc.myth.marks_of(TIP):
		if m.on == enemy and m.swing != pc._swing_no:
			m.stored += dmg * num(TIP)
			if enemy.is_dead():
				_burst_tip(m)
		return   # one at a time, whoever wears it
	if pc._charged_blow and clean and not enemy.is_dead() and pc.myth._once(TIP):
		var m := MythicMark.put(pc.myth, enemy, TIP)
		m.swing = pc._swing_no
		m.left = num(TIP, "secs")
		m.count(1)
		Sfx.play("finish_spike", enemy.global_position + Vector3(0, 1, 0), -8.0, 0.8, true)


func _tips(_delta: float) -> void:
	for m: MythicMark in pc.myth.marks_of(TIP):
		if m.left <= 0.0 or not m.alive():
			_burst_tip(m)


func _burst_tip(m: MythicMark) -> void:
	var sum := m.stored
	var there := is_instance_valid(m.on) and m.on.is_inside_tree()
	var at: Vector3 = m.on.global_position if there else Vector3.ZERO
	pc.myth.drop_mark(m)
	if sum <= 0.0 or not there or not on(TIP) or not pc.is_inside_tree():
		return
	var r := num(TIP, "radius")
	pc.myth._ring(at, r, AMBER)
	FinisherFx.flash(pc.get_parent(), at + Vector3(0, 1, 0), AMBER, 1.8, 0.16)
	Sfx.play("finish_burst", at, -4.0, 1.2, true)
	for e in pc.myth._within(at, r):
		pc.myth._hurt(e, sum)


# --- Prisms ------------------------------------------------------------------------------------

## A shot that reached `enemy` past one of your prisms goes on from there: to the two nearest others, or back into a lone one.
func _split(enemy: Combatant, dmg: float) -> void:
	var a := Vector2(pc.global_position.x, pc.global_position.z)
	var b := Vector2(enemy.global_position.x, enemy.global_position.z)
	for s: MythicSpot in pc.myth.of(PRISM):
		var c := Vector2(s.global_position.x, s.global_position.z)
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > s.radius + maxf(enemy.hit_radius(), 0.0):
			continue
		if not pc.myth._once(&"split"):
			return
		var from := s.global_position + Vector3(0, 1.2, 0)
		var others: Array = SpellShapes.enemies(pc).filter(func(e): return e != enemy and MythicPlay._flat(e.global_position, s.global_position) <= num(PRISM, "reach"))
		others.sort_custom(func(x, y): return x.global_position.distance_squared_to(s.global_position) < y.global_position.distance_squared_to(s.global_position))
		var share := num(PRISM) if not others.is_empty() else num(PRISM, "lone")
		for e: Combatant in (others.slice(0, 2) if not others.is_empty() else [enemy]):
			FinisherFx.streak(pc.get_parent(), from, e.global_position + Vector3(0, 1.0, 0), MythicPlay.SILVER, 0.08, 0.22)
			pc.myth._hurt(e, dmg * share)
		FinisherFx.flash(pc.get_parent(), from, MythicPlay.SILVER, 0.7, 0.1)
		Sfx.play("finish_ricochet", from, -10.0, 1.4, true)
		return


# --- Sweep -------------------------------------------------------------------------------------

## The fire button is held, `secs` long. True while the beam burns (the hold is no charge then).
func hold(secs: float) -> bool:
	if not on(SWEEP) or pc.is_jolted():
		_stop_beam()
		return false
	if not beaming and secs >= num(SWEEP, "hold") and pc._swing_cd <= 0.0:
		beaming = true
		Sfx.play("finish_fire", pc.global_position + Vector3(0, 1, 0), -4.0, 0.8, true)
	return beaming


## The button came up. True if that ended a beam: it vents.
func let_go() -> bool:
	if not beaming:
		return false
	_stop_beam()
	if not on(SWEEP) or not pc.is_inside_tree():
		return false
	pc._start_swing(num(SWEEP, "vent"))
	var r := num(SWEEP, "radius")
	var at := pc.global_position
	pc.myth._ring(at, r, AMBER)
	for i in 6:
		pc.myth._splash(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0) * r * 0.6, 1.0, 3.5)
	Sfx.play("geyser_burst", at, -6.0, 1.1, true)
	for e in pc.myth._within(at, r):
		pc.myth._hurt(e, pc.myth.shell(e) * maxi(pc.weapon.pellets, 1) * num(SWEEP, "scald"))
	return true


## The most you turn by in a second while it burns (radians), or INF.
func turn_cap() -> float:
	return deg_to_rad(num(SWEEP, "turn")) if beaming else INF


func _stop_beam() -> void:
	beaming = false
	if is_instance_valid(_beam_fx):
		_beam_fx.queue_free()
	_beam_fx = null


func _beam(delta: float) -> void:
	if not beaming:
		return
	if not on(SWEEP) or pc.is_dead() or pc.guarding or not pc.is_inside_tree():
		_stop_beam()
		return
	var mid := Vector3(0, 0.9, 0)
	var from := pc.global_position + mid
	var dir := pc.forward()
	var reach := num(SWEEP, "reach")
	var wall := Projectile.first_wall(pc.get_world_3d(), from, from + dir * reach)
	if wall != Vector3.INF:
		reach = MythicPlay._flat(wall, from)
	_draw_beam(reach)
	if pc._swing_cd <= 0.0:   # the gun itself fires, at its own pace: everything that rides its shots rides the beam
		pc.shoot()


func _draw_beam(reach: float) -> void:
	if not is_instance_valid(_beam_fx):
		_beam_fx = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.16
		c.bottom_radius = 0.1
		c.height = 1.0
		c.radial_segments = 8
		_beam_fx.mesh = c
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.93, 0.7, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_fx.material_override = m
		_beam_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pc.drawn().add_child(_beam_fx)
	var flicker := 1.0 + 0.18 * sin(Sim.ms() * 0.045)
	var out := maxf(reach - 0.8, 0.1)
	_beam_fx.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(flicker, out, flicker)), Vector3(0, 0.9, -0.8 - out * 0.5))


# --- Off the Leash -----------------------------------------------------------------------------

func _most_punches() -> int:
	return roundi(num(LEASH, "cap") / maxf(num(LEASH), 0.001))


func haste() -> float:
	return punches * num(LEASH) if on(LEASH) else 0.0


func taken(guarded: bool) -> void:
	if guarded or punches == 0:
		return
	punches = 0
	pc.popup_text("Back on the leash", Color(0.8, 0.8, 0.8))
