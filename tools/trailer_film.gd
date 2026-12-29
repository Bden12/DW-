extends SceneTree
## Records one of the game's own films clean for the trailer: no words, no bars, no score (its effects stay). tools/sh/trailer_films.sh
## runs them all; tools/trailer_cut.py cuts from them.
##   -- title <duel|run|below>   -- evo <pyrefang|magmaul|flarelock|ashveil>   -- tool <starhook|sunlens>
##   -- open duel   (the trailer's own opening, tools/trailer_opening.gd)
##   -- finish <cindrel|pyrefang|magmaul|flarelock|ashveil>      (BOSS=<kind> WEAPON=<family> FORM=<form>, as tools/finish_film.gd)

var _time := 0.0
var _film: EvolutionSequence


## The trailer's opening, in the same picture as the game's films. Silent: the cutter lays its sounds.
class OpeningPlayer:
	extends EvolutionSequence

	func _make_stage() -> EvolutionStage:
		return TrailerOpening.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if OS.get_environment("SPEED") != "":   # slower in the world, so every recorded frame is a real one (slowing a clip in the cut judders)
		Engine.time_scale = float(OS.get_environment("SPEED"))
	GameSettings.values["music"] = 0.0   # in memory only
	GameSettings.values["effects"] = 1.0
	var id := StringName(args[1])
	var env := func(key: String, other: String) -> String: return OS.get_environment(key) if OS.get_environment(key) != "" else other
	match args[0]:
		"open":
			_film = OpeningPlayer.new()
		"title":
			_film = TitleFilmPlayer.new(id)
		"evo":
			_film = EvolutionSequence.new(SliceContent.cindrel(), SliceContent.form(id))
		"tool":
			_film = ToolFilmPlayer.new(id, {"form": SliceContent.form(StringName(env.call("FORM", "pyrefang"))), "coat": Color.WHITE,
				"weapon": SliceContent.weapon(env.call("WEAPON", "Longblade"))})
		"finish":
			var family: String = env.call("WEAPON", "")
			_film = BossFinishPlayer.new({"form": SliceContent.form(id), "coat": Color.WHITE,
				"weapon": SliceContent.weapon(family) if family != "" else null, "boss": env.call("BOSS", "Spire Leviathan")})
	_film.finished.connect(func(): quit())
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.add_child.call_deferred(_film)


func _process(delta: float) -> bool:
	_time += delta
	if is_instance_valid(_film) and _film._glass:
		_film._glass.visible = false   # the bars and the words: the cutter has its own
	return _time > 45.0
