extends Node
## Step 497: the main scene (scenes/boot.tscn). Draws the loading screen, then loads the title screen and every
## script it pulls in on a thread, so the window keeps answering while Godot compiles the game. No game class is
## named here (see loading_screen.gd).

const Screen := preload("res://scripts/ui/loading_screen.gd")
const TITLE := "res://scenes/title.tscn"
## The share of the bar this stage fills; TitleScreen.BOOT_SHARE takes it from there.
const SHARE := 0.45

var _screen: CanvasLayer
var _frames := 0


func _ready() -> void:
	_screen = Screen.show_on(get_tree())


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < 3:
		return   # let the screen reach the window first
	if _frames == 3:
		ResourceLoader.load_threaded_request(TITLE)
		return
	var done: Array = []
	match ResourceLoader.load_threaded_get_status(TITLE, done):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_screen.set_progress(SHARE * float(done[0]), "Waking the world")
		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			_screen.set_progress(SHARE, "Waking the world")
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(TITLE))
		_:
			set_process(false)   # the thread failed: load it the plain way
			get_tree().change_scene_to_file(TITLE)
