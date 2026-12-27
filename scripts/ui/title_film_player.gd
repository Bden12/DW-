class_name TitleFilmPlayer
extends EvolutionSequence
## Plays a title film (step 551, GDD 15 "Title films") over the title screen, the way an evolution film plays over a menu: same viewport,
## bars and sound track. It opens from black and closes on white (the picture fades out under the logo as it comes back); the first press
## ends it, since nothing is lost by leaving.

signal leaving               ## the closing fade begins: whatever lies under the film shows from here on

const FILMS: Array[StringName] = [&"duel", &"run", &"below"]

var film: StringName
var _sheet: ColorRect        # a natural end: white over everything, which is what fades away
var _cut_short := false


func _init(p_film: StringName = &"duel") -> void:
	super()
	film = p_film


static func title_film(id: StringName) -> TitleFilm:
	match id:
		&"run": return TitleRun.new()
		&"below": return TitleBelow.new()
	return TitleDuel.new()


func _make_stage() -> EvolutionStage:
	return title_film(film)


func _ready() -> void:
	super()
	_sheet = ColorRect.new()
	_sheet.color = Color(stage.flash_color, 0.0)
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)


func _process(delta: float) -> void:
	super(delta)
	if not _cut_short:
		_sheet.color.a = smoothstep(stage.length - FADE_OUT - 0.45, stage.length - FADE_OUT - 0.05, stage.t)


## True once the closing fade has begun.
func closing() -> bool:
	return _left >= 0.0 or _done


func _close() -> void:
	super()
	if not _cut_short:     # the last picture would show through the white as it thins
		_sheet.color.a = 1.0
		for c in get_children():
			if c is CanvasItem and c != _sheet:
				c.visible = false
	leaving.emit()


## Any key, button or click ends the film.
func press(_event: InputEvent = null) -> void:
	if _left >= 0.0 or _done:
		return
	_cut_short = true
	for p in _sounds:
		create_tween().tween_property(p, "volume_db", HUSH_DB, FADE_OUT)
	_close()
