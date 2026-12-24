extends SceneTree
## Plays one evolution film (step 502) by itself and quits when it ends: for recording and judging it.
##   tools/sh/evolution_film.sh <pyrefang|magmaul|flarelock|ashveil> out.mp4 [strip.png]
## By hand: $GODOT --path . --rendering-driver vulkan --write-movie x.avi --fixed-fps 30 --script res://tools/evolution_film.gd -- magmaul

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var to := SliceContent.form(StringName(args[0]) if args.size() > 0 else &"pyrefang")
	GameSettings.values["music"] = 1.0     # in memory only: the recording has both tracks at full level
	GameSettings.values["effects"] = 1.0
	var film := EvolutionSequence.new(SliceContent.cindrel(), to)
	film.finished.connect(func(): quit())
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.add_child.call_deferred(film)


var _time := 0.0

## A film that breaks must not leave a recording running for ever.
func _process(delta: float) -> bool:
	_time += delta
	return _time > 30.0
