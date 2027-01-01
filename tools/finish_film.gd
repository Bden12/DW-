extends SceneTree
## Plays one boss finisher (step 586, BossFinish) by itself and quits when it ends: for recording and judging it.
##   tools/sh/finish_film.sh <cindrel|pyrefang|magmaul|flarelock|ashveil> out.mp4 [sheet.png]
## BOSS=<kind, "Spire Leviathan"> WEAPON=<family> COAT=<html colour> CORE=<armor family>: against whom, with what.

var _time := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	GameSettings.values["music"] = 1.0     # in memory only: the recording has both tracks at full level
	GameSettings.values["effects"] = 1.0
	var family := OS.get_environment("WEAPON")
	var coat := OS.get_environment("COAT")
	var boss := OS.get_environment("BOSS")
	var film := BossFinishPlayer.new({"form": SliceContent.form(StringName(args[0]) if args.size() > 0 else &"cindrel"),
		"coat": Color.html(coat) if coat != "" else Color.WHITE, "weapon": SliceContent.weapon(family) if family != "" else null,
		"boss": boss if boss != "" else "Spire Leviathan",
		"armor": [GearItem.of_armor(SliceContent.armor(OS.get_environment("CORE"), Enums.Grade.OMEGA)), null] if OS.get_environment("CORE") != "" else []})
	film.finished.connect(func(): quit())
	RenderingServer.set_default_clear_color(Color.BLACK)
	root.add_child.call_deferred(film)


## A film that breaks must not leave a recording running for ever.
func _process(delta: float) -> bool:
	_time += delta
	return _time > 45.0
