class_name PrototypeModule
extends Node3D
## Step 225 (plan row R3-06, GDD 14 rule 6): a Prototype Elite's module. An Elite robot (Hard and above, or
## any Elite in an Overseer's warband) rolls one from MODULES. It is a breakable part on the body with a red
## rim: three melee blows (or rounds) break it, which removes the module's effect and pays one extra loot
## roll when the robot dies (`Enemy.module_broken`). It lives only while the robot does.
##   shield_emitter  the robot takes SHIELD_TAKEN of the damage while the module stands
##   overclock       the robot is Rallied (quicker recoveries) while it stands
##   mine_layer      every MINE_EVERY s it drops a mine at its feet: a red circle fills for MINE_FUSE s, then
##                   it blasts (Enemy._on_slam_landed, as a slam)
##   repair_arm      when it falls it leaves a wreck that stands up by itself once (6 s, half HP), whether or
##                   not an Overseer is near; breaking the arm first scraps that

const MODULES := [&"shield_emitter", &"overclock", &"mine_layer", &"repair_arm"]
const NAMES := {&"shield_emitter": "Shield emitter", &"overclock": "Overclock", &"mine_layer": "Mine layer",
	&"repair_arm": "Repair arm"}
const HITS := 3
const SHIELD_TAKEN := 0.6
const MINE_EVERY := 6.0
const MINE_FUSE := 1.4
const MINE_RADIUS := 1.5
const RIM := Color(1.0, 0.2, 0.1)

var id: StringName = &"shield_emitter"
var enemy: Enemy
var hits := 0
var broken := false
var _mine_t := MINE_EVERY * 0.6
var _mesh: MeshInstance3D


## Whether `e` may carry a module: a robot Elite (not a boss), on Hard or above, or in an Overseer's warband.
static func eligible(e: Enemy, warband: bool = false) -> bool:
	return RobotRules.is_robot(e) and e.boss_rank == "" and e.variant >= Enums.Variant.ELITE \
		and (warband or e.mode != Enums.Mode.NORMAL) and e.module == null and int(e.get_meta(&"reboots", 0)) == 0 \
		and not e.profile.get("commander", false) and not e.profile.get("underling", false)


## Rolls and attaches one if `e` is eligible. Returns it (or null).
static func maybe_attach(e: Enemy, rng: RandomNumberGenerator, warband: bool = false) -> PrototypeModule:
	if not eligible(e, warband):
		return null
	return attach(e, MODULES[rng.randi() % MODULES.size()])


static func attach(e: Enemy, module_id: StringName) -> PrototypeModule:
	var m := PrototypeModule.new()
	m.id = module_id
	m.enemy = e
	e.module = m
	e.add_child(m)
	if module_id == &"overclock":
		e.apply_status(Enums.Status.RALLIED, 0.0, false, 9999.0)
	return m


func display_name() -> String:
	return String(NAMES.get(id, id))


## Damage multiplier the robot takes while the module stands (the shield emitter).
func damage_taken_mult() -> float:
	return SHIELD_TAKEN if id == &"shield_emitter" and not broken else 1.0


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.26, 0.2)
	_mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.27, 0.28)
	mat.metallic = 0.6
	mat.roughness = 0.45
	mat.emission_enabled = true
	mat.emission = RIM
	mat.emission_energy_multiplier = 0.9
	_mesh.material_override = mat
	add_child(_mesh)
	var rim := MeshInstance3D.new()   # the red rim: a slightly larger, glowing frame behind it
	var rm := BoxMesh.new()
	rm.size = Vector3(0.42, 0.34, 0.1)
	rim.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = RIM
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.material_override = rmat
	rim.position.z = 0.07
	add_child(rim)
	position = Vector3(0, maxf(enemy.body_top * 0.65, 1.0), 0.35)


func _physics_process(delta: float) -> void:
	if broken or enemy == null or not is_instance_valid(enemy) or enemy.is_dead():
		return
	if id == &"mine_layer" and enemy.target != null and enemy._state == Enemy.State.MOVE and not enemy.is_asleep():
		_mine_t -= delta
		if _mine_t <= 0.0:
			if enemy._books() and not GroupTactics.fits(enemy.target, [_mine_part()], enemy.mode):
				_mine_t = 0.25   # another's blow lands just then: a moment later (step 562)
				return
			_mine_t = MINE_EVERY
			lay_mine()


## A mine at the robot's feet: a red circle that fills over MINE_FUSE s, then blasts like a slam.
func lay_mine() -> void:
	if enemy.get_parent() == null:
		return
	var t := AttackTelegraph.circle(enemy.get_parent(), enemy.global_position, MINE_RADIUS, MINE_FUSE)
	t.landed.connect(enemy._on_slam_landed)
	Sfx.play("pot_gurgle", enemy.global_position + Vector3(0, 0.2, 0), -8.0, 1.6)
	if enemy._books():
		GroupTactics.mark(enemy.target, _mine_part())


func _mine_part() -> Dictionary:
	return GroupTactics.part(enemy, MINE_FUSE, MINE_FUSE, enemy.global_position)


# --- Breakable interface ----------------------------------------------------------------------------

func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - 0.2, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var c := Vector2(global_position.x, global_position.z)
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(c) <= 0.25 + pad


func strike() -> bool:
	if broken:
		return false
	hits += 1
	Sfx.play("strike_metal", global_position, -6.0)
	if hits >= HITS:
		break_off()
		return true
	return false


## The module comes off: its effect ends and the robot pays an extra roll when it dies.
func break_off() -> void:
	if broken:
		return
	broken = true
	remove_from_group("breakables")
	remove_from_group(ShotBreak.GROUP)
	if enemy != null and is_instance_valid(enemy):
		enemy.module_broken = true
		enemy.popup_text(display_name() + " off", Color(1.0, 0.7, 0.3))
		if id == &"overclock":
			enemy.statuses.active.erase(Enums.Status.RALLIED)
		if is_inside_tree():
			ImpactFx.burst(enemy.get_parent(), global_position, Vector3.UP, Color(1.0, 0.6, 0.2), 10)
	Sfx.play("break_metal", global_position, -2.0, 1.15)
	visible = false


func break_note() -> String:
	return display_name() + " off"
