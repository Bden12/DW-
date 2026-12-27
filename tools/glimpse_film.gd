extends SceneTree
## Plays the first look at Gloamfen (step 550, GloamfenGlimpse) by itself and saves stills, to judge it:
##   tools/sh/render.sh glimpse_film out_ 1.5 3.4 5.0      # out_1.5.png and so on

var _film: GloamfenGlimpse
var _out := "user://glimpse_"
var _at: Array[float] = []
var _time := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	for a in args.slice(1):
		_at.append(float(a))
	if _at.is_empty():
		_at = [1.5, 3.4, 5.0]
	_start.call_deferred()


func _start() -> void:
	_film = GloamfenGlimpse.play(root, Callable())
	_film.finished.connect(func(): quit())
	RenderingServer.frame_post_draw.connect(_drawn)


func _drawn() -> void:
	if is_instance_valid(_film) and not _at.is_empty() and _film.t >= _at[0]:
		root.get_texture().get_image().save_png("%s%s.png" % [_out, _at.pop_front()])


## A film that breaks must not run for ever.
func _process(delta: float) -> bool:
	_time += delta
	return _time > 40.0
