class_name CitadelFilmPlayer
extends EvolutionSequence
## Plays the opening of the Orrery Citadel (step 673, CitadelFilm) over the world, which stands still behind it. Two presses skip it.
## TestArena decides when (`_open_citadel`).

var who := {}


func _init(p_who := {}) -> void:
	super()
	who = p_who


static func play(arena: Node, player: PlayerController) -> ToolFilmPlayer.Screen:
	var s := ToolFilmPlayer.Screen.new(CitadelFilmPlayer.new(ToolFilm.who_is(player)))
	arena.add_child(s)
	return s


func _make_stage() -> EvolutionStage:
	var f := CitadelFilm.new()
	f.who = who
	return f


## [over the name, the name, under it].
func _words() -> Array:
	return ["THREE SEALS OPEN", "THE ORRERY CITADEL", "THE ZENITH SOVEREIGN WAITS AT THE TOP"]
