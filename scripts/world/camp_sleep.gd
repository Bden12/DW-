class_name CampSleep
extends RefCounted
## The quiet camp (step 454, PLAN-first-ten T6): a device you can't use yet stands dark and still, off the map, with a
## line that says when it wakes, as the Lantern Deep's shaft does. FrontierCamp.apply_progress asks each time the camp
## is entered. A camp with no progress (a test, a render) sleeps, as the shaft stays shut.

const CLEAR_LINE := "Asleep. It wakes when a dungeon is cleared"
const MASTER_LINE := "Asleep. It wakes when the Zenith Sovereign falls"
const NIGHTMARE_LINE := "Asleep. It wakes when the Sovereign falls on Nightmare"
const DARK := Color(0.13, 0.15, 0.19)   # what a glow turns to when its light is out
const FX := [&"EngineFx", &"WellFx"]    # the aether round a device (DistortFx)
const LIT := &"camp_sleep_lit"          # where a mesh keeps the material it wakes to


static func any_clear(p: PlayerProgress) -> bool:
	return p != null and not p.dungeon_records.is_empty()


## The Mode Stone: a mode above Normal is open. (Saves from before the mode chain have modes without the kill.)
static func modes_open(p: PlayerProgress) -> bool:
	return p != null and (p.wager_open() or not p.modes_unlocked.is_empty())


static func wager_open(p: PlayerProgress) -> bool:
	return p != null and p.wager_open()


static func faults_open(p: PlayerProgress) -> bool:
	return p != null and FaultRun.key_of(p) > 0


## Puts `device` to sleep with `line`, or wakes it. True if that woke it just now.
static func set_awake(device: Interactable, awake: bool, line: String) -> bool:
	var woke := awake and device.asleep()
	device.sleep_line = "" if awake else line
	if not device is Vendor:   # a stall's own process also drives its keeper
		device.set_process(awake)
	elif (device as Vendor).moving:   # its turning piece runs on a tween bound to it
		(device as Vendor).moving.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	_dim(device, awake)
	return woke


static func _dim(node: Node, awake: bool) -> void:
	for c in node.get_children():
		if c is CreatureModel:
			continue
		if c is HoloSign:
			(c as HoloSign).set_asleep(not awake)
			continue
		if c.name in FX:
			(c as Node3D).visible = awake
			continue
		if c is Light3D:
			(c as Light3D).visible = awake
		elif c is MeshInstance3D:
			_dim_mesh(c, awake)
		_dim(c, awake)


## Swaps the glowing materials for dark ones. They are shared between nodes (EnvMaterials, PropKit), so never edited.
static func _dim_mesh(m: MeshInstance3D, awake: bool) -> void:
	if awake:
		if m.has_meta(LIT):
			var lit: Dictionary = m.get_meta(LIT)
			for k in lit:
				if k < 0:
					m.material_override = lit[k]
				else:
					m.set_surface_override_material(k, lit[k])
			m.remove_meta(LIT)
		return
	if m.has_meta(LIT):
		return
	var kept := {}
	if m.material_override != null:
		if _glows(m.material_override):
			kept[-1] = m.material_override
			m.material_override = _dark(m.material_override)
	elif m.mesh != null:
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if _glows(mat):
				kept[i] = m.get_surface_override_material(i)
				m.set_surface_override_material(i, _dark(mat))
	if not kept.is_empty():
		m.set_meta(LIT, kept)


static func _glows(m: Material) -> bool:
	return m is StandardMaterial3D and (m as StandardMaterial3D).emission_enabled


static func _dark(m: StandardMaterial3D) -> Material:
	return EnvMaterials.flat(Color(m.albedo_color, 1.0).lerp(DARK, 0.85), Color.BLACK, 0.0, 0.5, 0.1)
