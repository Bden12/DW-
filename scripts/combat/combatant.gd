class_name Combatant
extends CharacterBody3D
## Anything that has stats and HP and can be hit: players and enemies.

signal died(who: Combatant)
signal damaged(who: Combatant, result: Dictionary)
## `amount` was healed, also what spilled over a full bar (a bell-wound counts all of it).
signal healed(amount: float)

var stats: StatBlock = StatBlock.new()
var statuses := StatusEffects.new()
var level: int = 1
var hp: float = 1.0
var max_hp: float = 1.0
var team: int = 0
## Temporary damage absorption (e.g. a Hexlantern ward). Absorbs before HP.
var barrier: float = 0.0
var body_mesh: MeshInstance3D
## The creature's look (stand-in or imported), hung under body_mesh. null = gray-box capsule.
var model: CreatureModel
## How far from its center this body can be hit, in world metres. 0 = its body radius × scale.
var hit_size: float = 0.0
## The collision capsule's radius (set by build_body), before the node's scale.
var body_radius: float = 0.5
var _flash_timer: float = 0.0
## Footstep loudness (the player's own steps are louder than the crowd's).
var step_volume_db := -17.0
var _body_height := 1.6
var _base_color: Color = Color.WHITE
## Nodes made by build_body (freed if the body is rebuilt, e.g. on evolution).
var _body_parts: Array[Node] = []


## Only a moving platform carries a creature (it sits on this layer too: JumpPlatform). Step 683: Godot hands whatever stands
## on a moving body that body's speed, and a creature pushed clear or put somewhere else moves metres in one tick, which reads
## as 100 m/s and more: a leech on another's back, or you on a leech's, was flung hundreds of metres up.
const CARRIER_LAYER := 1 << 8


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON   # moved in physics ticks (the world's default is off)
	platform_floor_layers = CARRIER_LAYER


## What is drawn on the body and animated every frame (effects, plates) hangs under this.
func drawn() -> DrawnFrame:
	return DrawnFrame.of(self)


func set_stats(s: StatBlock, refill: bool = true) -> void:
	var ratio := hp / max_hp if max_hp > 0.0 else 1.0
	stats = s
	max_hp = maxf(s.hp, 1.0)
	hp = max_hp if refill else max_hp * ratio


## How far from its center a blow, shot or blast can reach it: its body (tools/hitbox_audit.gd
## checks this against the model's mesh).
func hit_radius() -> float:
	return maxf(body_hit_radius(), Tuning.MIN_HIT_RADIUS)


## The body's own hit radius, without the floor (what a telegraphed area's margin follows).
func body_hit_radius() -> float:
	return hit_size if hit_size > 0.0 else body_radius * scale.x


## How far a telegraphed area reaches past its edge to catch you: a body that overlaps it by
## more than TELEGRAPH_OVERLAP metres is in it (0.3 for a 0.5 m body, as before step 32).
const TELEGRAPH_OVERLAP := 0.2


func telegraph_margin() -> float:
	return maxf(body_hit_radius() - TELEGRAPH_OVERLAP, 0.0)


func is_dead() -> bool:
	return hp <= 0.0


## Returns [damage that gets through, barrier left].
static func absorb(damage: float, p_barrier: float) -> Array:
	if p_barrier <= 0.0:
		return [damage, 0.0]
	if damage <= p_barrier:
		return [0.0, p_barrier - damage]
	return [damage - p_barrier, 0.0]


## Hook for subclasses to change incoming damage (e.g. Shielded elites).
func modify_incoming(damage: float, _result: Dictionary) -> float:
	return damage


## The HP a blow can't take this body below (step 360: a Royal can't be burst past a phase). 0 = it can die.
func hp_floor() -> float:
	return 0.0


## result is a DamageCalc.roll() dictionary.
func receive(result: Dictionary, _from: Node = null) -> void:
	if is_dead():
		return
	var scale := 1.0 if result.get("heal", false) else ChallengeRun.damage_mult()   # step 545: Glass Shard
	var dmg := modify_incoming(float(result.damage) * scale, result)
	# Statuses (GDD 17 A): Exposed and Fortified on this body, Weaken on whoever hit it.
	if not (result.get("dot", false) or result.get("heal", false) or result.get("hazard", false)):
		dmg *= statuses.taken_mult()
		if _from is Combatant:
			dmg *= (_from as Combatant).statuses.dealt_mult()
	var absorbed := false
	if barrier > 0.0 and not result.get("dot", false):
		var a := Combatant.absorb(dmg, barrier)
		absorbed = a[0] < dmg
		dmg = a[0]
		barrier = a[1]
		if barrier <= 0.0:
			_on_barrier_broken()
	result = result.duplicate()
	result.damage = roundi(dmg)
	hp = maxf(hp - result.damage, minf(hp, hp_floor()))
	if absorbed and result.damage == 0:
		popup_text("Warded", Color(1, 1, 1))
	elif not result.get("heal", false):
		DamageNumbers.show(self, result, _from)
	else:
		popup_text(str(result.damage), Color(1, 1, 1))
	if not result.get("dot", false) and is_inside_tree():
		_hit_sound(result)
	_flash_timer = 0.08
	if model and not result.get("dot", false):
		model.trigger("hit", -1.0, _from.global_position if _from is Node3D and _from.is_inside_tree() else null)
		model.impact(0.1)
	damaged.emit(self, result)
	if hp <= 0.0:
		died.emit(self)
		_on_died()


## Puts a status on this body (GDD 17 A), its duration cut by the matching resistance.
## `hit_damage` sets a damage over time; `add_stack` = false only refreshes it (a hazard or field
## you stand in every frame). Returns what happened (StatusEffects.apply).
## `seconds` > 0 gives it that base length instead of Tuning's (a Hollowstump's 1.2 s Bind).
func apply_status(kind: Enums.Status, hit_damage: float = 0.0, add_stack: bool = true, seconds: float = -1.0) -> String:
	if is_dead():
		return ""
	var c := StatusEffects.cfg(kind)
	var res := stats.get_res(c.get("res", Enums.Element.NEUTRAL))
	var before := statuses.stacks(kind)
	var ev := statuses.apply(kind, hit_damage, res, add_stack, seconds)
	var buff := StatusEffects.is_buff(kind)
	# Red: a debuff (danger). A buff: blue on a player, gold on an enemy.
	var col := Color(1.0, 0.45, 0.4)
	if buff:
		col = Color(0.55, 0.75, 1.0) if team == 0 else Color(1.0, 0.82, 0.35)
	match ev:
		"jolt":
			popup_text("Jolt!", Color(1.0, 0.95, 0.5))
			if is_inside_tree():
				_play_lagged("jolt", -4.0, 1.0, team == 0)
			_on_jolt(float(c.jolt))
		"numb":
			popup_text("Numb", Color(0.7, 0.9, 1.0))
			_status_sound(Enums.Status.NUMB, -6.0)
		"applied":
			popup_text(Enums.STATUS_NAMES[kind], col)
			_status_sound(kind, -8.0)
		"stacked":
			if statuses.stacks(kind) > before:   # a new stack (not a refresh) is heard too
				_status_sound(kind, -11.0)
	return ev


## A status is heard this long after the blow that set it: at the same instant the blow buries it (step 412).
const STATUS_LAG := 0.07
## Each debuff's own sound as it takes hold; the rest use the generic one. Shock is `status_spark`:
## `status_shock` is the bosses' lightning.
const STATUS_SFX := {
	Enums.Status.POISON: "status_poison", Enums.Status.CHILL: "status_chill",
	Enums.Status.NUMB: "status_numb", Enums.Status.BIND: "status_numb",
	Enums.Status.SHOCK: "status_spark", Enums.Status.WEAKEN: "status_weaken",
	Enums.Status.EXPOSED: "status_exposed", Enums.Status.SUNDERED: "status_exposed",
	Enums.Status.BURN: "status_burn", Enums.Status.BLEED: "status_bleed",
}


## The sound of a status taking hold: an enemy's buff is a brassy warning, yours a warm glass rise; a debuff has its own.
func _status_sound(kind: Enums.Status, volume_db: float) -> void:
	if not is_inside_tree():
		return
	if StatusEffects.is_buff(kind):
		_play_lagged("buff_on" if team != 0 else "buff_self", volume_db - 2.0, size_pitch() if team != 0 else 1.0, false)
	else:
		_play_lagged(STATUS_SFX.get(kind, "status_on"), volume_db + 2.0, 1.0, team == 0)


func _play_lagged(p_name: String, volume_db: float, pitch: float, own: bool) -> void:
	var at := global_position + Vector3(0, 1.0, 0)   # where the blow landed, even if the body is gone by then
	get_tree().create_timer(STATUS_LAG, false).timeout.connect(Sfx.play.bind(p_name, at, volume_db, pitch, own))


## Shock at full stacks: a short stagger (the player's swing is interrupted; an enemy reels).
func _on_jolt(_seconds: float) -> void:
	pass


func heal(amount: float) -> void:
	if is_dead():
		return
	var before := hp
	hp = minf(hp + amount, max_hp)
	healed.emit(amount)
	popup_text("+%d" % roundi(hp - before), Color(0.4, 1.0, 0.5))


## A latched Leechling's drain (Latch, step 127): damage over time that nothing blocks, so a
## guard or a barrier doesn't stop it (attacking shakes it off instead). Returns what it cost.
func latch_drain(amount: float, source: Node = null) -> float:
	if is_dead():
		return 0.0
	var before := hp
	receive({"damage": maxi(1, roundi(amount)), "crit": false, "blocked": false, "dot": true, "drain": true}, source)
	return before - hp


func _on_barrier_broken() -> void:
	pass


func _on_died() -> void:
	queue_free()


## Step 507: the player (instance id) whose statuses are on this body, credited when their damage over time kills it.
var dot_by := 0


## Damage over time this body put on `_enemy` killed it (the player's BuildEvents.DOT_KILL).
func dot_killed(_enemy: Combatant, _dots: Dictionary) -> void:
	pass


func _process(delta: float) -> void:
	var dots := statuses.dots() if dot_by != 0 else {}   # before the tick: the last stack can end on it
	var dot := statuses.tick(delta)
	_status_fx_timer -= delta
	if _status_fx_timer <= 0.0:
		_status_fx_timer = 0.25
		_sync_status_fx()
	if dot > 0.0 and not is_dead():
		receive({"damage": maxi(1, roundi(dot)), "crit": false, "blocked": false, "dot": true})
		if is_dead() and dot_by != 0:
			var by := instance_from_id(dot_by) as Combatant
			if by != null:
				by.dot_killed(self, dots)
	if body_mesh and _flash_timer > 0.0:
		_flash_timer -= delta
		if model:
			model.flash(_flash_timer > 0.0)
		else:
			var mat := body_mesh.material_override as StandardMaterial3D
			if mat:
				mat.albedo_color = Color.WHITE if _flash_timer > 0.0 else _base_color


## Status effects on the body (GDD 21 V4; step 187 adds StatusFx for the rest): one looping effect
## per status that has one, added while the status is active and removed when it ends (checked four
## times a second). At most StatusFx.MAX_DEBUFFS debuffs are drawn at once (StatusFx.PRIORITY).
var _status_fx := {}
var _status_fx_timer := 0.0


func _sync_status_fx() -> void:
	if self is Enemy and is_inside_tree():
		StatusFx.sync_primed(get_tree())   # step 569: the gem on whoever you could set off
	var active := []
	if not is_dead():
		for k in SpellFx.STATUS_LOOK.keys() + StatusFx.LOOK.keys():
			if statuses.has(k):
				active.append(k)
	var want := StatusFx.shown(active)
	for kind in _status_fx.keys():
		if not kind in want:
			var old_fx: Node3D = _status_fx[kind]
			if is_instance_valid(old_fx):
				if old_fx is GPUParticles3D:
					old_fx.queue_free()
				else:
					StatusFx.end(old_fx)
			_status_fx.erase(kind)
	for kind in want:
		var fx: Node3D = _status_fx.get(kind)
		if fx != null and is_instance_valid(fx):
			continue
		if StatusFx.has_look(kind) and FxKit.enabled:
			fx = StatusFx.make(kind, maxf(_body_height, 0.8), hit_radius())
		else:
			fx = SpellFx.status_effect(kind, maxf(_body_height, 0.8), hit_radius() * 1.05)
		if fx:
			drawn().add_child(fx)
			_status_fx[kind] = fx


## Footsteps (step 19): the model says a foot came down; the sound depends on the ground under
## it (whatever in the "surface_provider" group answers surface_at), bigger bodies step lower.
func _on_stepped(at: Vector3, weight: float) -> void:
	var surface := "dirt"
	var provider := get_tree().get_first_node_in_group("surface_provider") if is_inside_tree() else null
	if provider:
		surface = provider.surface_at(at)
	Sfx.play("step_" + surface, at, step_volume_db + 8.0 * log(maxf(weight, 0.05)) / log(10.0), size_pitch(),
			team == 0)


## Bigger creatures sound lower (body height and variant size).
func size_pitch() -> float:
	return clampf(sqrt(1.7 / maxf(_body_height, 0.3)), 0.65, 1.35) / sqrt(maxf(scale.x, 0.3))


## The sound of being hit (step 19): what hit you (result.sfx, set by the attacker; a projectile or
## spell thud otherwise), a clank when blocked, a ring on a crit, a deep boom on a kill.
func _hit_sound(result: Dictionary) -> void:
	var at := global_position + Vector3(0, 0.9, 0)
	if result.get("heal", false):
		return
	if result.get("blocked", false):
		Sfx.play("block", at, -3.0, size_pitch())
		return
	if team == 0:
		Sfx.play("hurt", at, -1.0, 1.0, true)
	else:
		var hit: String = result.get("sfx", "hit_shot")
		Sfx.play(hit, at, SfxHits.hit_db(hit), sqrt(size_pitch()) * float(result.get("sfx_pitch", 1.0)))
		# What was struck rings under the weapon's own sound; charged blows add a sub-thump.
		if result.has("sfx"):
			Sfx.play(SfxHits.material_sound(str(get("kind"))), at, SfxHits.material_db(hit), size_pitch())
			if result.get("heavy", false):
				Sfx.play("impact_heavy", at, -7.0, size_pitch())
	if result.get("crit", false):
		Sfx.play("crit_ring", at, -7.0)
	if is_dead() and team != 0:
		Sfx.play("kill", at, -3.0, size_pitch())


## Plays a one-shot pose on the model, if there is one (see CreatureModel.ACTIONS).
func animate(action: String, duration: float = -1.0) -> void:
	if model:
		model.trigger(action, duration)


## Leaves the model behind as a corpse that plays its death, then sinks away; call it as the
## combatant is removed. Nothing in it takes part in the game any more.
## The body left behind: the model, unhooked, falls and sinks away after `linger` s (an on-death
## effect keeps it longer, DeathEffects). No collision: it never blocks anyone. Returns it (null
## if there's no model).
func leave_corpse(linger: float = 1.1) -> Node3D:
	if model == null or not is_instance_valid(model) or not is_inside_tree() or get_parent() == null:
		return null
	var corpse := Node3D.new()
	corpse.name = "Corpse"
	get_parent().add_child(corpse)
	corpse.global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y), global_position)
	var m := model
	if m.stepped.is_connected(_on_stepped):
		m.stepped.disconnect(_on_stepped)
	m.reparent(corpse, true)
	m.mover = null
	m.flash(false)
	m.trigger("die")
	var tw := corpse.create_tween()
	if m.position.y > 0.3:   # a flyer drops out of the air
		tw.tween_property(m, "position:y", 0.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(linger)
	tw.tween_property(corpse, "position:y", corpse.position.y - 0.8, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(corpse.queue_free)
	corpse.set_meta("model", m)
	model = null
	return corpse


## Metres its popups start above the usual height: a body taller than they are would swallow them (step 427).
var popup_lift := 0.0


## `front` > 0 draws it that many metres nearer the camera, before the others; `hold` keeps it up that much longer
## (step 561: a reaction's name and pair, over the statuses it leaves).
func popup_text(text: String, color: Color, front := 0.0, hold := 0.0) -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.font_size = 56
	l.outline_size = 12
	l.pixel_size = 0.01
	# Opaque (alpha-cut) text renders reliably on every renderer; it shrinks away instead of fading.
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(randf_range(-0.7, 0.7), randf_range(2.0, 2.6) + popup_lift, randf_range(-0.3, 0.3))
	var cam := get_viewport().get_camera_3d()
	if front > 0.0 and cam != null:
		l.global_position += cam.global_position.direction_to(l.global_position) * -front
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 1.2, 0.7 + hold)
	tw.tween_property(l, "scale", Vector3.ONE * 0.05, 0.3).set_delay(0.45 + hold)
	tw.chain().tween_callback(l.queue_free)


## Gray-box body: a capsule with a "nose" so facing is readable.
func build_body(color: Color, radius: float, height: float) -> void:
	for n in _body_parts:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.free()
	_body_parts.clear()
	model = null
	_base_color = color
	body_radius = radius
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	body_mesh.material_override = mat
	body_mesh.position.y = height * 0.5
	body_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	drawn().add_child(body_mesh)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(radius * 0.6, radius * 0.4, radius * 0.9)
	nose.mesh = box
	var nm := StandardMaterial3D.new()
	nm.albedo_color = color.darkened(0.4)
	nose.material_override = nm
	nose.position = Vector3(0, height * 0.65, -radius)
	add_child(nose)
	var shape := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = radius
	cs.height = height
	shape.shape = cs
	shape.position.y = height * 0.5
	add_child(shape)
	_body_parts.assign([body_mesh, nose, shape])


## Swaps the gray-box capsule for a creature model (docs/art). The model hangs under body_mesh
## with its origin at the feet, so death tilts, evolve pops and flyer offsets still apply.
func attach_model(m: CreatureModel, height: float) -> void:
	if body_mesh == null or m == null:
		return
	if model and is_instance_valid(model):
		body_mesh.remove_child(model)
		model.free()
	body_mesh.mesh = null
	for n in _body_parts.duplicate():
		if n is MeshInstance3D and n != body_mesh:
			_body_parts.erase(n)
			remove_child(n)
			n.free()
	model = m
	m.mover = self
	m.position.y = -height * 0.5
	_body_height = height
	m.stepped.connect(_on_stepped)
	body_mesh.add_child(m)


## -Z is forward for every combatant.
func forward() -> Vector3:
	return -global_transform.basis.z


## Where the body is drawn this frame (the smoothed position, see DrawnFrame). The camera follows this.
func visual_position() -> Vector3:
	return drawn().drawn_position()


## After a teleport (respawn, travel, arriving in a scene): draw the model at the new spot at once.
func snap_visual() -> void:
	drawn().snap()
	if is_inside_tree():
		reset_physics_interpolation()   # Godot 4.4+: no native blend from the old spot


func face(dir: Vector3, delta: float, turn_speed: float = 14.0) -> void:
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, MoveFeel.smooth(turn_speed, delta))
