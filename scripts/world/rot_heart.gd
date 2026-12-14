class_name RotHeart
extends Combatant
## The Rotbloom's heart (GDD 19, step 10): the siege's last stage, a stationary mini-boss that rises at
## the largest maw. GDD 18 rules: every blow has a readable red tell and can be stepped out of; a break
## gauge fills as you hurt it and, full, it opens (takes more damage, stops attacking); a part that
## breaks (its three spore sacs, which are its attackers); two phases. It keeps sending runners down
## the lanes (the siege spawns them through `send_runners`) until it dies. Hard gives it one more move.
## Numbers are untuned: HP_MULT, the gaps and the blow sizes are for the balance pass.

signal opened
signal closed
signal sac_broken(left: int)
signal phase_changed(phase: int)

enum Stage { RISING, GUARDED, OPEN }

const HP_MULT := 16.0           # of a Rustcarapace of the same level
const RISE_TIME := 2.2
const OPEN_TIME := 6.0
const OPEN_MULT := 1.5          # damage taken while open
const BREAK_SHARE := 0.10       # of max HP fills the gauge the first time...
const BREAK_GROWTH := 1.25      # ...and this much more each time after
const SAC_BREAK_FILL := 0.35    # a broken sac fills this share of the gauge
const SAC_HP_SHARE := 0.05      # of the heart's max HP
const ATTACK_GAP := [3.2, 2.4]  # by phase
const RUNNER_GAP := [11.0, 8.0]
const RUNNER_COUNT := [3, 4]
const HARD_GAP := 0.85
const BURST_TELL := 1.35
const BURST_RADIUS := 3.4
const LASH_TELL := 1.5
const LASH_LENGTH := 15.0
const LASH_WIDTH := 2.6
const RING_TELL := 1.8
const RING_RADIUS := 6.5
const REACH := 24.0             # it only attacks what is this close
const NAME := "Rotbloom Heart"

var kind := NAME
var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var stage: Stage = Stage.RISING
var phase := 1
var break_gauge := 0.0
var break_max := 1.0
var opens := 0
var sacs: Array[RotSac] = []
var dmg_mult := 1.0
## The siege supplies this: send_runners(count) sends a pack down the next lane.
var send_runners := Callable()

var _timer := RISE_TIME
var _gap := 2.5
var _runner_cd := 6.0
var _move := 0
var _t := 0.0
var _glow: StandardMaterial3D


## Builds the heart at `at` for `p_level`. `ref` (a regular kind's profile) sets the stat scale.
func setup(at: Vector3, p_level: int, p_mode: Enums.Mode, seed_value: int = 1) -> void:
	rng.seed = seed_value
	mode = p_mode
	team = 1
	level = p_level
	add_to_group("enemies")
	var d: Dictionary = SliceContent.enemy_data("Rustcarapace")
	var s := StatBlock.make(d.stats[0], d.stats[1], d.stats[2], d.stats[3], d.stats[4], d.stats[5], d.stats[6])
	var g := StatBlock.make(d.growth[0], d.growth[1], d.growth[2], d.growth[3], d.growth[4], d.growth[5], d.growth[6])
	var at_lv := StatBlock.at_level(s, g, level)
	at_lv.hp *= HP_MULT * Difficulty.mode_hp_mult(mode)
	dmg_mult = Difficulty.mode_dmg_mult(mode)
	set_stats(at_lv)
	position = at
	hit_size = 2.3
	break_max = max_hp * BREAK_SHARE
	build_body(Color(0.2, 0.28, 0.1), 1.6, 3.2)
	var sm := SphereMesh.new()
	sm.radius = 1.9
	sm.height = 3.6
	body_mesh.mesh = sm
	body_mesh.position.y = 1.6
	_glow = EnvMaterials.flat(Color(0.28, 0.14, 0.1), Color(0.9, 0.25, 0.12), 0.8, 0.6).duplicate()
	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.9
	cm.height = 1.8
	core.mesh = cm
	core.material_override = _glow
	core.position = Vector3(0, 0, 0)
	body_mesh.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.3, 0.2)
	light.light_energy = 1.6
	light.omni_range = 9.0
	light.position.y = 3.0
	add_child(light)
	# Three spore sacs round it: the part that breaks.
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var sac := RotSac.new()
		sac.setup(self, max_hp * SAC_HP_SHARE, level)
		sac.position = Vector3(cos(a), 0, sin(a)) * 2.9
		add_child(sac)
		sac.broken.connect(_on_sac_broken)
		sacs.append(sac)
	body_mesh.position.y = -2.6


func _ready() -> void:
	# It rises out of the ground.
	if body_mesh:
		create_tween().tween_property(body_mesh, "position:y", 1.6, RISE_TIME).set_ease(Tween.EASE_OUT)
	Sfx.play("heart_rise", global_position + Vector3(0, 1.0, 0), 0.0, 1.0)


func sacs_left() -> int:
	var n := 0
	for s in sacs:
		if is_instance_valid(s) and not s.is_dead():
			n += 1
	return n


func is_open() -> bool:
	return stage == Stage.OPEN


func break_fraction() -> float:
	return clampf(break_gauge / break_max, 0.0, 1.0)


## A ward's "share of max HP" is taken of this, not of the heart's whole (huge) pool: wards help.
func ward_ref_hp() -> float:
	return max_hp * 0.04


func hit_radius() -> float:
	return -1000.0 if stage == Stage.RISING else super()


func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * OPEN_MULT if stage == Stage.OPEN and not result.get("dot", false) else d


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or stage == Stage.RISING:
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken > 0.0 and not is_dead():
		_add_break(taken)
		if phase == 1 and hp <= max_hp * 0.5:
			_enter_phase(2)


func stun(_seconds: float, _say: String = "Stunned!") -> void:
	_add_break(break_max * 0.15)


func can_be_stunned() -> bool:
	return false


func _add_break(amount: float) -> void:
	if stage != Stage.GUARDED:
		return
	break_gauge += amount
	if break_gauge >= break_max:
		_open()


func _open() -> void:
	stage = Stage.OPEN
	opens += 1
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_timer = OPEN_TIME
	popup_text("Open!", Color(1.0, 0.85, 0.35))
	if is_inside_tree():
		Sfx.play("heart_open", global_position + Vector3(0, 1.5, 0), 0.0, 1.0)
	opened.emit()


func _on_sac_broken(_sac: RotSac) -> void:
	var left := sacs_left()
	sac_broken.emit(left)
	if is_dead():
		return
	if stage == Stage.GUARDED:
		_add_break(break_max * SAC_BREAK_FILL)
	if left == 0 and stage == Stage.GUARDED:
		_open()   # every sac gone: the heart is laid bare at once


func _enter_phase(p: int) -> void:
	phase = p
	phase_changed.emit(p)
	popup_text("It thrashes!", Color(1.0, 0.5, 0.3))
	# The sacs grow back, for the second half of the fight.
	for i in sacs.size():
		if not is_instance_valid(sacs[i]) or sacs[i].is_dead():
			var a := TAU * i / 3.0 + 0.5
			var sac := RotSac.new()
			sac.setup(self, max_hp * SAC_HP_SHARE, level)
			sac.position = Vector3(cos(a), 0, sin(a)) * 2.9
			add_child(sac)
			sac.broken.connect(_on_sac_broken)
			sacs[i] = sac


func _on_died() -> void:
	for s in sacs:
		if is_instance_valid(s) and not s.is_dead():
			s.hp = 0.0
			s.queue_free()
	remove_from_group("enemies")
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(body_mesh, "scale", Vector3(1, 0.05, 1), 1.6)
	tw.tween_callback(queue_free)


# --- Behaviour ----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead():
		return
	_t += delta
	if _glow:
		_glow.emission_energy_multiplier = (2.2 if stage == Stage.OPEN else 0.8) + 0.4 * sin(_t * 3.0)
	match stage:
		Stage.RISING:
			_timer -= delta
			if _timer <= 0.0:
				stage = Stage.GUARDED
		Stage.OPEN:
			_timer -= delta
			if _timer <= 0.0:
				stage = Stage.GUARDED
				_gap = 1.5
				closed.emit()
		Stage.GUARDED:
			_gap -= delta
			_runner_cd -= delta
			if _gap <= 0.0:
				_attack()
			if _runner_cd <= 0.0:
				_runner_cd = float(RUNNER_GAP[phase - 1]) * _hard()
				if send_runners.is_valid():
					send_runners.call(int(RUNNER_COUNT[phase - 1]))


func _hard() -> float:
	return HARD_GAP if mode >= Enums.Mode.HARD else 1.0


func _moves() -> Array:
	var m := ["burst", "lash"]
	if mode >= Enums.Mode.HARD:
		m.append("ring")   # Hard: one more move (GDD 19)
	return m


func _nearest_player() -> Combatant:
	var best: Combatant = null
	var bd := REACH
	var players: Array = get_tree().get_nodes_in_group("players") if is_inside_tree() else []
	for p in players:
		var c := p as Combatant
		if c and not c.is_dead():
			var d := Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length()
			if d < bd:
				bd = d
				best = c
	return best


func _attack() -> void:
	var target := _nearest_player()
	_gap = float(ATTACK_GAP[phase - 1]) * _hard()
	if target == null:
		return
	var moves := _moves()
	var m: String = moves[_move % moves.size()]
	_move += 1
	var at := target.global_position
	match m:
		"burst":
			# A spore burst on where you stand; thrown by a sac still standing (two in phase 2).
			var n := 1 if phase == 1 else 2
			for i in n:
				var c := at + (Vector3.ZERO if i == 0 else Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)))
				var t := AttackTelegraph.circle(get_parent(), c, BURST_RADIUS, BURST_TELL)
				t.landed.connect(func(ctr: Vector3, r: float):
					_play("rot_burst", ctr, 1.0)
					_blast(func(p): return AttackTelegraph.point_in_circle(p.global_position, ctr, r, p.telegraph_margin()), 1.5))
		"lash":
			var origin := global_position
			var dir := at - origin
			dir.y = 0.0
			var t := AttackTelegraph.line(get_parent(), origin, dir, LASH_LENGTH, LASH_WIDTH, LASH_TELL)
			t.landed.connect(func(_s: Vector3, _l: float):
				_play("rot_lash", origin + dir.normalized() * 6.0, 1.0)
				_blast(func(p): return AttackTelegraph.point_in_line(p.global_position, origin, dir, LASH_LENGTH,
					LASH_WIDTH, p.telegraph_margin()), 1.8))
		"ring":
			var origin2 := global_position
			var t := AttackTelegraph.circle(get_parent(), origin2, RING_RADIUS, RING_TELL)
			t.landed.connect(func(ctr: Vector3, r: float):
				_play("rot_burst", ctr, 0.7)
				_blast(func(p): return AttackTelegraph.point_in_circle(p.global_position, ctr, r, p.telegraph_margin()), 1.7))
	_play("rot_tell", global_position + Vector3(0, 1.5, 0), 1.0)


func _play(name: String, at: Vector3, pitch: float) -> void:
	if is_inside_tree():
		Sfx.play(name, at, -2.0, pitch)


func _blast(pred: Callable, mult: float) -> void:
	if not is_inside_tree() or is_dead():
		return
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as Combatant
		if pc == null or pc.is_dead() or not pred.call(pc):
			continue
		var expected := DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.DARK))
		var result := DamageCalc.roll(rng, expected, false, pc.stats.speed, stats.speed)
		result["telegraphed"] = true
		pc.receive(result, self)
