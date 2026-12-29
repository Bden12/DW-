class_name BossFinishPlayer
extends EvolutionSequence
## Plays the finisher film of a boss you have just felled (step 586, BossFinish) over the world, which stands still behind it: the killing blow
## goes white and the film comes up out of it. Two presses skip it, but none count for the first MASHING seconds: you were in a fight a
## moment ago and are still pressing. TestArena decides when (`_show_finish`), by the Boss finishers option (`wanted`).

const WHITE := Color(1.0, 0.95, 0.86)
const WHITE_IN := 0.14
const MASHING := 1.3

enum When { ALWAYS, FIRST, OFF }

var who := {}


func _init(p_who := {}) -> void:
	super()
	who = p_who
	_opens = WHITE


## `player` has just ended a boss of this kind: over the arena, freeing itself.
static func play(arena: Node, player: PlayerController, kind: String) -> ToolFilmPlayer.Screen:
	var p_who := ToolFilm.who_is(player)
	p_who["boss"] = kind
	var s := ToolFilmPlayer.Screen.new(BossFinishPlayer.new(p_who))
	s.shade = WHITE
	s.darken = WHITE_IN
	arena.add_child(s)
	return s


## Whether the option asks for a film; `kills` is how many of this boss you have felled, this one included.
static func wanted(kills: int) -> bool:
	match int(GameSettings.get_value("finishers")):
		When.ALWAYS: return true
		When.FIRST: return kills <= 1
	return false


func _make_stage() -> EvolutionStage:
	var form: CreatureFormDef = who.get("form", null)
	var f := BossFinish.film_for(form.id if form != null else &"cindrel")
	f.who = who
	return f


func _words() -> Array:
	return (stage as BossFinish).words()


func press(event: InputEvent) -> void:
	if stage != null and stage.t >= MASHING:
		super(event)
