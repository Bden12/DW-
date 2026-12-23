class_name RobotWreck
extends Node3D
## Step 219 (plan row R3-04): what a robot leaves behind. A dark heap with a sparking core. Any blow on
## the core scraps it for good (it is in the "breakables" group, so melee, rounds and blasts reach it, as
## they do a cracked wall). While a living enemy that `reboots` (the Overseer, R3-06) stands within
## Tuning.ROBOT.reboot_range, a countdown runs; at zero the robot stands up again at half its HP. The
## timer stops while no such enemy is near. A robot reboots at most `max_reboots` times. Not a Combatant:
## it takes no damage, builds no pack and counts for no kill.

const RADIUS := 0.7
const SPARK := Color(1.0, 0.72, 0.25)   # amber: a rogue robot's colour, never blue

var kind := ""
var level := 1
var variant: Enums.Variant = Enums.Variant.NORMAL
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var affinity := 0
var reboots := 0          # how many times this body has already restarted
var countdown := -1.0     # seconds to reboot while an Overseer is near; -1 = not running
var self_reboot := false  # a repair-arm Prototype's wreck stands up once with no Overseer near (step 225)
var scrapped := false
var rebooted := false
var _core: MeshInstance3D
var _spark_t := 0.0


## Leaves a wreck where robot `e` fell, if it is a plain (non-boss) robot. Returns it, or null.
static func leave(e: Enemy) -> RobotWreck:
	if not RobotRules.is_robot(e) or e.boss_rank != "" or not e.is_inside_tree() or e.get_parent() == null \
			or e.has_meta(&"no_wreck"):
		return null
	var w := RobotWreck.new()
	w.kind = e.kind
	w.level = e.level
	w.variant = e.variant
	w.mode = e.mode
	w.overload = e.overload
	w.affinity = e.affinity
	w.reboots = int(e.get_meta(&"reboots", 0))
	w.self_reboot = e.module != null and e.module.id == &"repair_arm" and not e.module.broken   # step 225
	e.get_parent().add_child(w)
	w.global_position = e.global_position
	return w


## Whether any live rebooting enemy is within the wreck's reboot range.
func overseer_near() -> bool:
	if not is_inside_tree():
		return false
	var r := float(Tuning.ROBOT.reboot_range)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead() and e.profile.get("reboots", false) \
				and e.global_position.distance_to(global_position) <= r:
			return true
	return false


func _ready() -> void:
	add_to_group("breakables")
	add_to_group(ShotBreak.GROUP)
	add_to_group("robot_wrecks")
	var heap := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 0.35, 0.8)
	heap.mesh = bm
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.16, 0.17, 0.18)
	dark.metallic = 0.6
	dark.roughness = 0.5
	heap.material_override = dark
	heap.position = Vector3(0, 0.18, 0)
	heap.rotation.y = 0.5
	add_child(heap)
	_core = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	_core.mesh = sm
	var glow := StandardMaterial3D.new()
	glow.albedo_color = SPARK
	glow.emission_enabled = true
	glow.emission = SPARK
	glow.emission_energy_multiplier = 2.0
	_core.material_override = glow
	_core.position = Vector3(0.1, 0.45, 0)
	add_child(_core)


func _process(delta: float) -> void:
	if scrapped or rebooted:
		return
	_spark_t -= delta
	if _spark_t <= 0.0:   # a sparking core: a small burst now and then (faster while it counts down)
		_spark_t = 0.5 if countdown >= 0.0 else 1.6
		ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.45, 0), Vector3.UP, SPARK, 3)
	if reboots >= int(Tuning.ROBOT.max_reboots):
		return
	if not (overseer_near() or (self_reboot and reboots == 0)):
		countdown = -1.0
		return
	if countdown < 0.0:
		countdown = float(Tuning.ROBOT.wreck_secs)
	countdown -= delta
	if countdown <= 0.0:
		reboot()


## The robot stands up again at half HP (the new body remembers how many times it has).
func reboot() -> Enemy:
	if scrapped or rebooted or not is_inside_tree():
		return null
	rebooted = true
	var e := Enemy.new()
	e.overload = overload
	e.setup(kind, level, variant, 0, mode, affinity)
	e.set_meta(&"reboots", reboots + 1)
	get_parent().add_child(e)
	e.global_position = global_position
	e.hp = maxf(1.0, e.max_hp * float(Tuning.ROBOT.reboot_hp))
	e.popup_text("Rebooted", SPARK)
	Sfx.play("react_conduct", global_position + Vector3(0, 0.8, 0), -4.0, 0.8)
	remove_from_group("breakables")
	remove_from_group(ShotBreak.GROUP)
	queue_free()
	return e


# --- Breakable interface (PlayerController._hit_breakables, ShotBreak) ------------------------------

func surface_distance(from: Vector3) -> float:
	return maxf(Vector2(from.x - global_position.x, from.z - global_position.z).length() - RADIUS, 0.0)


func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var c := Vector2(global_position.x, global_position.z)
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(c) <= RADIUS + pad


## A blow on the core scraps it: no reboot, ever.
func strike() -> bool:
	if scrapped or rebooted:
		return false
	scrapped = true
	remove_from_group("breakables")
	remove_from_group(ShotBreak.GROUP)
	Sfx.play("break_metal", global_position + Vector3(0, 0.4, 0), -2.0, 1.1)
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.45, 0), Vector3.UP, SPARK, 12)
	queue_free()
	return true


func break_note() -> String:
	return "Scrapped"
