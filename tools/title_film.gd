extends SceneTree
## Plays one of the title screen's films (step 551) by itself and quits when it ends: for recording and judging it.
##   tools/sh/title_film.sh <duel|run|below> out.mp4 [sheet.png]
## T0=<s>: skip ahead to that second first (the recording then starts there; no sound to judge).

var _time := 0.0
var _film: TitleFilmPlayer


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	GameSettings.values["music"] = 1.0     # in memory only: the recording has both tracks at full level
	GameSettings.values["effects"] = 1.0
	_film = TitleFilmPlayer.new(StringName(args[0]) if args.size() > 0 else &"duel")
	_film.finished.connect(func(): quit())
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.add_child.call_deferred(_film)


## A film that breaks must not leave a recording running for ever.
func _process(delta: float) -> bool:
	_time += delta
	return _time > 45.0
