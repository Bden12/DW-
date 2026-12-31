extends SceneTree
## Plays the opening of the Orrery Citadel (step 673, CitadelFilmPlayer) by itself and saves stills, to judge it:
##   tools/sh/render.sh citadel_film out_ 1.4 2.6 4.6      # out_1.4.png and so on
## Between stills nothing is drawn and the film runs in steps of 1/20 s, so a sheet takes well under a minute.
## With no times it plays through as in the game (for --write-movie). FORM=<cindrel|pyrefang|magmaul|flarelock|ashveil> plays it.

const STEP := 0.05
const DRAWN := 6    # frames drawn before a still: particles and shaders settle

var _film: CitadelFilmPlayer
var _out := ""
var _at: Array[float] = []
var _time := 0.0
var _held := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	for a in args.slice(1):
		_at.append(float(a))
	GameSettings.values["music"] = 1.0
	GameSettings.values["effects"] = 1.0
	var form := OS.get_environment("FORM")
	var f: CreatureFormDef = (load("res://scripts/content/slice_content.gd") as GDScript).call(form if form != "" else "pyrefang")
	_film = CitadelFilmPlayer.new({"form": f, "coat": Color.WHITE, "weapon": SliceContent.weapon("Longblade")})
	if _at.is_empty():
		_film.finished.connect(func(): quit())
	else:
		_film.process_mode = Node.PROCESS_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.add_child.call_deferred(_film)


func _process(delta: float) -> bool:
	_time += delta
	if _at.is_empty() or _film.stage == null:
		return _time > 45.0
	if _held == 0:
		while _film.stage.t < _at[0] - 0.001:
			_film._process(minf(STEP, _at[0] - _film.stage.t))
			for s in _film._sounds:
				s.stop()
	_held += 1
	if _held > DRAWN:
		root.get_texture().get_image().save_png("%s%s.png" % [_out, _at.pop_front()])
		_held = 0
	return _at.is_empty() or _time > 200.0
