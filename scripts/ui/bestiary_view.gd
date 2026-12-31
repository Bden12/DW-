class_name BestiaryView
extends Control
## The bestiary's model viewer (GDD 21 G2, PLAN-bestiary row B2): one creature on the plate, turned, zoomed and
## shown idle, walking and attacking. A MenuScreen page view (`"view"` on a page): the card beside it keeps the lore.
##
## The creature stands still and the camera goes round it: a model that turns leans into the turn (CreatureModel).
## Left / right (or a mouse drag) turn it, up / down (or the wheel) zoom, accept shows the next move.

@warning_ignore("unused_signal")
signal focused(i: int)
@warning_ignore("unused_signal")
signal chosen(i: int)

const FOV := 30.0
const ZOOM_IN := 0.45
const ZOOM_OUT := 1.5
const TURN_SPEED := 2.4        ## rad/s on keys and stick
const ZOOM_SPEED := 0.9
const DRAG := 0.011            ## rad per pixel
const IDLE_TURN := 0.3         ## rad/s until the player takes over
const FRONT := PI - 0.55       ## a creature faces -Z: three-quarter front
const HOVER := 0.25            ## share of its radius a flyer or a hovering kind floats over the plate
const REST := 1.1              ## seconds between two showings of the attack
const WALK := 2.5              ## m/s for the bosses, whose data has no speed

## Kinds that never leave their spot: no Walk.
const ROOTED := ["Reedlash", "Sentry", "Prism Sentry", "Spout Pup", "Spire Leviathan"]
## Attack clips [[action, seconds], ...] of the kinds with no basic blow in `EnemyMoves.BASIC`.
const CLIPS := {
	"Gullrake": [["gr_rear", 0.7], ["gr_rake", 0.6]],
	"Skyrake": [["sk_rear", 0.95], ["sk_rake", 0.6]],
	"Sentry": [["sn_aim", 0.9], ["sn_lock", 0.8], ["sn_recoil", 0.7]],
	"Prism Sentry": [["pm_aim", 0.9], ["pm_lock", 0.8], ["pm_recoil", 0.7]],
	"Spire Leviathan": [["lev_snap", 1.3]],
	"Gloam Matriarch": [["gm_aim", 0.85], ["gm_bite", 0.6]],
	"Specimen Zero": [["sz_flare", 0.9], ["sz_sweep", 1.6]],
	"Solarch": [["so_crouch", 0.8], ["so_leap", 0.7], ["so_land", 0.6]],
	"Tolmarrow": [["tm_raise", 0.95], ["tm_slam", 0.4], ["tm_up", 0.5]],
	"Lode Warden": [["lw_cock", 0.9], ["lw_rake", 0.6]],
	"Wickgulper": [["wg_cock", 0.9], ["wg_snap", 0.5]],
	"Bellwether": [["be_rear", 0.95], ["be_hook", 0.4], ["be_up", 0.5]],
	"Klaxon": [["kx_open", 0.95], ["kx_snap", 0.4], ["kx_up", 0.5]],
	"Vesper": [["vs_spread", 0.95], ["vs_cut", 0.4], ["vs_up", 0.5]],
	"Astrarch": [["as_starfall", 1.2], ["as_stamp", 0.6], ["as_recover", 0.5]],
	"Zenith Sovereign": [["zv_raise", 1.0], ["zv_strike", 0.6], ["zv_ready", 0.5]],
	"Lunarch": [["td_pulse", 1.0], ["td_spit", 0.6]],
}

var focus := 0
var accept_text := "Next move"
var kind := ""
var poses: Array = []          ## "Idle", "Walk", "Attack": what this kind can show
var pose := 0
var yaw := FRONT
var zoom := 1.0
var model: Node3D              ## a CreatureModel, or the Spout Pup's parts
var _creature: CreatureModel
var _mover: CharacterBody3D    ## never in physics: its velocity is what the gait reads
var _rig: Node3D
var _cam: Camera3D
var _stage: SubViewportContainer
var _buttons: Array[Button] = []
var _taken := false            ## the player has turned it: it stops turning by itself
var _dragging := false
var _bounds := AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
var _floor := 0.0
var _clip: Array = []
var _step := 0
var _left := 0.0
## Step 692: beside the Compendium's list: it only turns. The keys move the list, and there are no pose buttons.
var embedded := false


static func can_view(p: PlayerProgress, p_kind: String) -> bool:
	return Records.beaten(p, p_kind) if SliceContent.BOSSES.has(p_kind) else Records.met(p, p_kind)


static func poses_of(p_kind: String) -> Array:
	if p_kind == "Spout Pup":
		return ["Idle"]
	return ["Idle", "Attack"] if p_kind in ROOTED else ["Idle", "Walk", "Attack"]


## The attack it shows: its own clip, else its basic wind-up and blow, else its shot.
static func attack_clip(p_kind: String) -> Array:
	if CLIPS.has(p_kind):
		return CLIPS[p_kind]
	var b: Dictionary = EnemyMoves.BASIC.get(p_kind, {})
	if b.has("strike"):
		return [[b.windup, 0.75], [b.strike, 0.5]]
	return [[b.get("shot", "shoot"), 0.7]]


func _init(p_kind: String = "Gristlehop", p_embedded := false) -> void:
	kind = p_kind
	embedded = p_embedded
	poses = poses_of(kind)
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0 if embedded else 640, 0)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	_stage = SubViewportContainer.new()
	_stage.stretch = true
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_stage)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	_stage.add_child(vp)
	_rig = Node3D.new()
	vp.add_child(_rig)
	MenuScreen.light_stage(vp, _rig)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_rig.add_child(_cam)
	_mover = CharacterBody3D.new()
	_mover.process_mode = Node.PROCESS_MODE_INHERIT
	vp.add_child(_mover)
	_build_model()
	vp.add_child(_plate())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.visible = not embedded
	col.add_child(row)
	for i in poses.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 40)
		b.add_theme_font_override("font", UiStyle.font(0.35, 1))
		UiStyle.font_size(b, 17)
		b.pressed.connect(func():
			Sfx.ui("ui_move", -10.0)
			show_pose(i))
		row.add_child(b)
		_buttons.append(b)
	_mark_buttons()


func _ready() -> void:
	_aim()


func _build_model() -> void:
	var d: Dictionary = SliceContent.enemy_data(kind)
	if kind == "Spout Pup":
		model = _pup()
	else:
		_creature = ModelLibrary.build(ModelLibrary.id_for(kind), d.color, d.element)
		_creature.mover = _mover
		model = _creature
	_mover.add_child(model)
	_bounds = bounds_of(model)
	# The plate goes under its feet, or a little below one that floats; the camera frames both.
	var floats: bool = _creature != null and _creature.flyer or _bounds.position.y > 0.12
	_floor = _bounds.position.y - (_radius() * HOVER if floats else 0.0)
	_bounds = _bounds.expand(Vector3(_bounds.get_center().x, _floor - _radius() * 0.05, _bounds.get_center().z))


## The Spout Pup is parts on its own script, not a CreatureModel: set up here as `SpoutPup._place` leaves it.
func _pup() -> Node3D:
	var root := Node3D.new()
	var art := ModelLibrary.pup_parts(Color(0.1, 0.36, 0.38), Enums.Element.WATER)
	if art.is_empty():
		return root
	var skull: Node3D = art.Hips
	var jaw: Node3D = art.Head
	var neck: Node3D = art.Tail0
	skull.position.y = 2.6
	skull.rotation.x = -0.18
	neck.position.y = 2.6
	jaw.position = ModelLibrary.PUP_JAW
	skull.add_child(jaw)
	root.add_child(skull)
	root.add_child(neck)
	return root


## The box round every visible mesh under `root`, in the space `root` stands in.
static func bounds_of(root: Node3D) -> AABB:
	var out := AABB()
	var any := false
	var todo: Array = [[root, root.transform]]
	while not todo.is_empty():
		var at: Array = todo.pop_back()
		var n: Node3D = at[0]
		if not n.visible:
			continue
		if n is MeshInstance3D and n.mesh != null:
			var box: AABB = at[1] * n.mesh.get_aabb()
			out = out.merge(box) if any else box
			any = true
		for c in n.get_children():
			if c is Node3D:
				todo.append([c, at[1] * (c as Node3D).transform])
	return out if any else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)


func _radius() -> float:
	return maxf(maxf(_bounds.size.x, _bounds.size.z) * 0.55, 0.3)


func _plate() -> MeshInstance3D:
	var r := _radius()
	var plate := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = r * 0.85
	disc.bottom_radius = r * 0.9
	disc.height = r * 0.05
	plate.mesh = disc
	var mat := MenuScreen.plate_material()   # seen from above here, not edge on: darker, or it outshines the creature
	mat.albedo_color = Color(0.03, 0.07, 0.1)
	mat.emission_energy_multiplier = 0.06
	mat.metallic_specular = 0.1
	plate.material_override = mat
	plate.position = Vector3(_bounds.get_center().x, _floor - r * 0.025, _bounds.get_center().z)
	return plate


## Far enough back that the whole creature fits, in both directions, with room for its attack.
func distance() -> float:
	var s := _stage.size
	var aspect := s.x / s.y if s.x > 1.0 and s.y > 1.0 else 1.0
	var t := tan(deg_to_rad(FOV * 0.5))
	return (maxf(_bounds.size.y * 0.5 / t, _radius() / (t * minf(aspect, 1.0))) * 1.12 + _radius() * 0.7) * zoom


func _aim() -> void:
	_rig.position = _bounds.get_center()
	_rig.rotation = Vector3(deg_to_rad(-9.0), yaw, 0)
	_cam.position = Vector3(0, 0, distance())


func turn(by: float) -> void:
	_taken = true
	yaw = wrapf(yaw + by, -PI, PI)


func zoom_by(k: float) -> void:
	zoom = clampf(zoom * k, ZOOM_IN, ZOOM_OUT)


func show_pose(i: int) -> void:
	pose = posmod(i, poses.size())
	_mover.velocity = Vector3.ZERO
	_clip = []
	if _creature != null:
		_creature.reset()
	match poses[pose]:
		"Walk":
			var speed := float(SliceContent.enemy_data(kind).get("speed", 0.0))
			_mover.velocity = Vector3(0, 0, -(speed if speed > 0.0 else WALK))
		"Attack":
			_clip = attack_clip(kind)
			_step = -1
			_left = 0.15
	_mark_buttons()


## The one showing has a mark as well as a colour.
func _mark_buttons() -> void:
	for i in _buttons.size():
		var on := i == pose
		var b := _buttons[i]
		b.text = ("▶ " if on else "") + String(poses[i])
		b.add_theme_color_override("font_color", UiStyle.TEXT if on else UiStyle.DIM)
		var box := UiStyle.panel(Color(0.08, 0.2, 0.26, 0.9) if on else Color(0.05, 0.08, 0.12, 0.85),
			Color(UiStyle.AQUA, 0.6 if on else 0.2), Color(0, 0, 0, 0), 8, 4)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, box)


func _process(delta: float) -> void:
	if is_visible_in_tree() and not embedded:
		var x := Input.get_axis("ui_left", "ui_right")
		if absf(x) > 0.2:
			turn(x * TURN_SPEED * delta)
		var y := Input.get_axis("ui_up", "ui_down")
		if absf(y) > 0.2:
			zoom_by(exp(y * ZOOM_SPEED * delta))
	if not _taken:
		yaw = wrapf(yaw + IDLE_TURN * delta, -PI, PI)
	_advance(delta)
	_aim()


## Plays the attack's actions one after another, rests, and starts over.
func _advance(delta: float) -> void:
	if _clip.is_empty() or _creature == null:
		return
	_left -= delta
	if _left > 0.0:
		return
	_step += 1
	if _step >= _clip.size():
		_step = -1
		_left = REST
		return
	_creature.trigger(_clip[_step][0], _clip[_step][1])
	_left = _clip[_step][1]


func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		if _dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			turn(-event.relative.x * DRAG)
			return true
		_dragging = false
		return false
	if event is InputEventMouseButton:
		var over := _stage.get_global_rect().has_point(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed and over
			return _dragging
		if over and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1)
			return true
		return false
	for a in ["ui_left", "ui_right", "ui_up", "ui_down"]:   # held: read each frame in _process
		if event.is_action(a):
			return true
	if event.is_action_pressed("ui_accept"):
		Sfx.ui("ui_move", -10.0)
		show_pose(pose + 1)
		return true
	return false


## What the menu's hint row says for this view.
func move_hints(pad: bool) -> Array:
	return [["D-PAD ◀ ▶", "Turn"], ["D-PAD ▲ ▼", "Zoom"]] if pad else [["← →", "Turn"], ["↑ ↓", "Zoom"]]
