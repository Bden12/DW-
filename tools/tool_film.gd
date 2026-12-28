extends SceneTree
## Plays the film of a tool (step 558) by itself and quits when it ends: for recording and judging it.
##   tools/sh/tool_film.sh <starhook|sunlens> out.mp4 [sheet.png]
## FORM=<cindrel|pyrefang|magmaul|flarelock|ashveil> WEAPON=<family> COAT=<html colour>: who plays it.

var _time := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	GameSettings.values["music"] = 1.0     # in memory only: the recording has both tracks at full level
	GameSettings.values["effects"] = 1.0
	var form := OS.get_environment("FORM")
	var f: CreatureFormDef = (load("res://scripts/content/slice_content.gd") as GDScript).call(form if form != "" else "pyrefang")
	var family := OS.get_environment("WEAPON")
	var coat := OS.get_environment("COAT")
	var film := ToolFilmPlayer.new(StringName(args[0]) if args.size() > 0 else ToolItem.STARHOOK,
		{"form": f, "coat": Color.html(coat) if coat != "" else Color.WHITE, "weapon": SliceContent.weapon(family if family != "" else "Longblade")})
	film.finished.connect(func(): quit())
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.add_child.call_deferred(film)


## A film that breaks must not leave a recording running for ever.
func _process(delta: float) -> bool:
	_time += delta
	return _time > 45.0
