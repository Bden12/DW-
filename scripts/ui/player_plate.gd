class_name PlayerPlate
extends Node3D
## The small HP (and MP) bar floating over a player's creature (GDD 16, playtest H2). Built on
## Nameplate's shared shader. Friendly colours come from UiStyle (blue/green = friendly), the
## quarter ticks and the "hp/max" number mean colour is never the only signal, and in co-op a
## "P2" tag labels the ally. The edge HUD bar stays. Setting "overhead_hp": Auto / Always / Off.

enum Mode { AUTO, ALWAYS, OFF }

const LOW_SHARE := 0.5     # Auto: below this share of HP the bar stays up
const LINGER := 4.0        # s after HP or MP last changed

var player: PlayerController
var _hp_bar: MeshInstance3D
var _mp_bar: MeshInstance3D
var _label: Label3D
var _seen_hp := -1.0
var _seen_mp := -1.0
var _changed_ms := -100000
var _alpha := 0.0


## The visibility rule (pure, so tests can pin it).
static func should_show(mode: int, hp: float, max_hp: float, since_changed: float, dead: bool = false) -> bool:
	if dead or mode == Mode.OFF:
		return false
	if mode == Mode.ALWAYS:
		return true
	return since_changed <= LINGER or hp < max_hp * LOW_SHARE


func attach(p: PlayerController) -> void:
	player = p
	name = "PlayerPlate"
	_hp_bar = Nameplate.build(self, SignalPalette.get_color("hp_ok"))
	_hp_bar.scale = Vector3(0.75, 0.9, 1.0)
	_mp_bar = Nameplate.build(self, UiStyle.MP)
	_mp_bar.scale = Vector3(0.75, 0.5, 1.0)
	_mp_bar.position.y = -0.1
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.shaded = false
	_label.pixel_size = 0.0035
	_label.font_size = 40
	_label.outline_size = 12
	_label.render_priority = 7
	_label.outline_render_priority = 6
	_label.modulate = UiStyle.TEXT
	_label.position.y = 0.2
	add_child(_label)
	p.drawn().add_child(self)
	_set_alpha(0.0)


func _mp_ratio() -> float:
	return player.caster.mp / maxf(player.caster.max_mp, 1.0) if player.caster.max_mp > 0.0 else -1.0


func _process(_delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	var mp := player.caster.mp if player.caster else 0.0
	if player.hp != _seen_hp or mp != _seen_mp:
		if _seen_hp >= 0.0:
			_changed_ms = Time.get_ticks_msec()
		_seen_hp = player.hp
		_seen_mp = mp
		Nameplate.set_fill(_hp_bar, player.hp / maxf(player.max_hp, 1.0))
		var r := _mp_ratio()
		_mp_bar.visible = r >= 0.0
		if r >= 0.0:
			Nameplate.set_fill(_mp_bar, r)
		var tag := "P%d " % (player.player_id + 1) if player.player_id > 0 or _coop() else ""
		_label.text = "%s%d/%d" % [tag, ceili(player.hp), ceili(player.max_hp)]
	var since := float(Time.get_ticks_msec() - _changed_ms) / 1000.0
	var want := should_show(int(GameSettings.get_value("overhead_hp")), player.hp, player.max_hp, since, player.is_dead())
	_set_alpha(move_toward(_alpha, 1.0 if want else 0.0, _delta * 3.0))
	position.y = (player.form.body_height if player.form else 1.6) + 1.0
	var cam := get_viewport().get_camera_3d()
	if cam:
		var k := Nameplate.scale_for(cam.global_position.distance_to(global_position)) / maxf(player.scale.x, 0.01)
		scale = Vector3.ONE * k


func _coop() -> bool:
	return get_tree().get_nodes_in_group("players").size() > 1


func _set_alpha(a: float) -> void:
	_alpha = a
	visible = a > 0.01
	Nameplate.set_alpha(_hp_bar, a)
	Nameplate.set_alpha(_mp_bar, a)
	_label.modulate.a = a
	_label.outline_modulate.a = a
