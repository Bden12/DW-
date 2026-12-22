class_name PowerRelay
extends Interactable
## A power relay (step 227, plan row R3-09; PLAN-region3 Puzzles 3 and "The Aetherworks Grounds"). Each district ends at one:
## clear its guard pack (`guards`), then interact and stay near for SPIN seconds (like a valve, but longer; walking out of
## reach stops it). Lit, it is steady blue (friendly) and emits `lit` so the field can wake the district's security and
## count it toward the blast-door console. Lit relays are kept per trip (the field holds them), never saved.
signal lit(relay: PowerRelay)

const SPIN := 3.0

var relay_name := "relay"
var district := ""
var guards: Array = []          # the guard pack's enemies: all must be down before it will start
var is_lit := false
var spinning := false
var spin_left := 0.0
var _who: Node3D
var _crystal: MeshInstance3D
var _mat: StandardMaterial3D
var _glow: OmniLight3D


func _ready() -> void:
	add_to_group("relays")
	talk_range = 3.0
	LevelGeometry.box(self, Vector3(0, 0.5, 0), Vector3(1.3, 1.0, 1.3), Color(0.3, 0.36, 0.33))
	LevelGeometry.box(self, Vector3(0, 1.9, 0), Vector3(0.5, 1.8, 0.5), Color(0.34, 0.4, 0.37))
	_crystal = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	_crystal.mesh = sm
	_crystal.position.y = 3.4
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	_crystal.material_override = _mat
	add_child(_crystal)
	_glow = OmniLight3D.new()
	_glow.position.y = 3.4
	_glow.omni_range = 9.0
	add_child(_glow)
	Interactable.label(self, "Power relay: %s" % relay_name, Color(0.7, 0.95, 0.9), 4.6, 40)
	_paint()


func _paint() -> void:
	if _mat == null:
		return
	var c := Color(0.3, 0.6, 1.0) if is_lit else (Color(1.0, 0.8, 0.3) if spinning else Color(0.55, 0.5, 0.35))
	_mat.albedo_color = c.darkened(0.4)
	_mat.emission = c
	_mat.emission_energy_multiplier = 2.2 if is_lit else (1.6 if spinning else 0.5)
	_glow.light_color = c
	_glow.light_energy = 1.6 if is_lit else (1.0 if spinning else 0.0)


func guards_down() -> bool:
	for e in guards:
		if is_instance_valid(e) and not e.is_dead():
			return false
	return true


func prompt() -> String:
	if is_lit:
		return ""
	if not guards_down():
		return "the relay's guards are still up"
	return "starting the relay..." if spinning else "start the relay"


func interact(p: PlayerController) -> void:
	if is_lit or spinning or not guards_down():
		return
	spinning = true
	spin_left = SPIN
	_who = p
	_paint()
	Sfx.play("valve_turn", global_position if is_inside_tree() else position, -2.0)
	used.emit(p)


func _physics_process(delta: float) -> void:
	if spinning:
		advance(delta, _who)


func _process(delta: float) -> void:
	_crystal.rotation.y += delta * (4.0 if spinning else (1.0 if is_lit else 0.0))   # turned every frame: no 60 Hz steps


## Moves the spin-up on; `p` is who stands at it: out of reach (or gone) cancels it.
func advance(delta: float, p: Node3D) -> void:
	if not spinning:
		return
	if p == null or not is_instance_valid(p) or not in_range(p):
		cancel()
		return
	spin_left -= delta
	if spin_left <= 0.0:
		spin_left = 0.0
		spinning = false
		is_lit = true
		_paint()
		Sfx.play("shock_zap", global_position if is_inside_tree() else position, -3.0)
		lit.emit(self)


func cancel() -> void:
	spinning = false
	spin_left = 0.0
	_paint()
