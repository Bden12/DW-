class_name MusicPlayer
extends Node
## Plays one looping music track at a time on the Music bus (GameSettings "music" volume),
## fading in and out. Tracks are the only sample files in the project (everything else is
## synthesised): see docs/audio/README.md, Music.

const CAMP := "res://assets/music/camp_the_last_chapter.ogg"
const SILENT_DB := -40.0
const LOUD_DB := -6.0

## A player handed over by the title screen so the song carries on into the game.
static var carried: AudioStreamPlayer

var track := ""
var _player: AudioStreamPlayer
var _tween: Tween


func _ready() -> void:
	GameSettings.bus(&"Music")
	GameSettings.apply_bus(&"Music")
	if is_instance_valid(MusicPlayer.carried) and MusicPlayer.carried.playing:
		_player = MusicPlayer.carried
		MusicPlayer.carried = null
		if _player.get_parent():
			_player.get_parent().remove_child(_player)
		add_child(_player)
		track = CAMP
		return
	_player = AudioStreamPlayer.new()
	_player.bus = &"Music"
	_player.volume_db = SILENT_DB
	add_child(_player)


## Starts a track (fading in); the same track again is a no-op. Missing files stay silent.
func play(path: String, fade: float = 2.5) -> void:
	if path == track and _player.playing:
		_fade(LOUD_DB, fade)
		return
	if not ResourceLoader.exists(path):
		return
	var s = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = true
	track = path
	_player.stream = s
	_player.volume_db = SILENT_DB
	_player.play()
	_fade(LOUD_DB, fade)


## Fades out and stops.
func stop(fade: float = 1.5) -> void:
	track = ""
	_fade(SILENT_DB, fade, true)


## Sets a player's volume only when it changes; true if it did. Every write makes Godot free the voice's old volume record
## two frames later, and its sound thread can still be reading that one: a rare crash inside the engine (step 607, 4.4 to
## 4.6). So whatever steers a volume every frame goes through here.
static func level(player: Node, db: float) -> bool:
	if is_equal_approx(player.volume_db, db):
		return false
	player.volume_db = db
	return true


func _fade(db: float, secs: float, then_stop: bool = false) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", db, secs).set_trans(Tween.TRANS_SINE)
	if then_stop:
		_tween.tween_callback(_player.stop)
