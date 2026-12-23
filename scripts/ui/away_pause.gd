class_name AwayPause
extends Node
## Step 485 (PLAN-steam S9): stops the game when its window loses focus or the gamepad in use disconnects, and waits
## for a button (Options > Pause when away). Only while the world is running: a menu or a tip box has stopped it already.

const HOLD := 0.3   # s after coming back before a button counts, so the click that focuses the window doesn't resume
const TEXT := {
	"focus": ["Paused", "The game stopped because its window was no longer in front."],
	"pad": ["Gamepad disconnected", "Reconnect it, or carry on with the keyboard and mouse."],
}

## Whether something else that stops the world is open under the screen (it then stays stopped).
var held := Callable()
## Off when a tool or bot drives the game (it has its own SceneTree script): nobody is at the window.
var live := true

var _screen: CanvasLayer
var _title: Label
var _body: Label
var _focused := true
var _t := 0.0
var _pressed := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	live = get_tree().get_script() == null
	Input.joy_connection_changed.connect(_on_joy)
	set_process(false)
	set_process_input(false)


func _exit_tree() -> void:
	if is_paused():   # the scene is going: never leave the next one stopped
		get_tree().paused = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		_pressed = false
		if live:
			away("focus")
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
		_pressed = false
		_t = 0.0


func _on_joy(_device: int, connected: bool) -> void:
	if live and not connected and PlayerInput.using_pad():
		away("pad")


func is_paused() -> bool:
	return _screen != null


## Stops the world and says why. Returns whether it did.
func away(why: String) -> bool:
	if not is_inside_tree() or not GameSettings.get_value("away_pause"):
		return false
	if is_paused():
		if why == "pad":
			_say(why)
		return false
	if get_tree().paused:
		return false
	get_tree().paused = true
	_t = 0.0
	_pressed = false
	_build()
	_say(why)
	_to_front.call_deferred()
	set_process(true)
	set_process_input(true)
	return true


## The scene's last child takes input before everything else in it.
func _to_front() -> void:
	if get_parent() != null:
		get_parent().move_child(self, -1)


func resume() -> void:
	if not is_paused():
		return
	_screen.queue_free()
	_screen = null
	set_process(false)
	set_process_input(false)
	get_tree().paused = held.is_valid() and held.call()
	Sfx.ui("ui_confirm", -8.0)


func _process(delta: float) -> void:
	_t += delta


## A button resumes when it is let go, not when it goes down, so the same press never swings a weapon.
func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if not _focused or _t < HOLD:   # a gamepad still reaches a window that is behind another
		return
	PlayerInput.note_event(event)
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if event.is_pressed():
		_pressed = true
	elif _pressed:
		resume()


func _build() -> void:
	_screen = CanvasLayer.new()
	_screen.layer = 110   # over the menus, the tip boxes and the opening's titles
	add_child(_screen)
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.INK, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(mid)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.03, 0.045, 0.075, 0.98), Color(UiStyle.AQUA, 0.6), Color(0, 0, 0, 0), 12, 26))
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 560.0 + UiStyle.grown(560.0) * 0.5
	v.add_theme_constant_override("separation", UiStyle.px(14))
	p.add_child(v)
	_title = UiStyle.label(v, "", 28, UiStyle.TEXT, UiStyle.font(0.45, 1))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body = UiStyle.label(v, "", 21)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = v.custom_minimum_size.x
	var foot := UiStyle.label(v, "Press any button to carry on", 20, UiStyle.DIM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _say(why: String) -> void:
	_title.text = TEXT[why][0]
	_body.text = TEXT[why][1]
