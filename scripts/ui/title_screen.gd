class_name TitleScreen
extends Node3D
## The title screen: what you see when the game starts (scenes/title.tscn, after scenes/boot.tscn's loading screen).
## Built the way the best action-RPG title screens are (docs/gdd/15-title-screen.md):
## - The backdrop is the game itself, live: Saltmere Flats under the approved outdoor light
##   (WorldLook), packs ambling about, aether motes drifting up, and your own creature (the
##   save's form and weapon) standing on the bank while the camera drifts slowly around it.
## - An attract screen first (the logo and "Press any button"), then the menu slides in.
## - Continue is first and focused when there is a save, with a card showing where you left off.
##   New game over a save asks first, in red (danger). Options, Credits, Quit.
## - Every move, pick and back has a sound (SfxSynth ui_*), and an original synthesised theme
##   (TitleTheme) fades in.
## The UI lives in TitleUI; this script builds the world and runs the flow.
## Step 497: the building is a list of steps. Live, one runs a frame behind the loading screen (boot.gd started it);
## with live = false they all run in _ready, so tests, bots and tools find the title ready at once.

const GAME_SCENE := "res://scenes/test_arena.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"
const Screen := preload("res://scripts/ui/loading_screen.gd")
## Where the loading bar stands when this scene takes over from boot.gd.
const BOOT_SHARE := 0.45
## Milliseconds of sound loading between two drawn frames.
const SOUND_BUDGET := 12.0
## Milliseconds of effect warm-up between two drawn frames (one creature at least).
const WARM_BUDGET := 30
## Frames drawn under the loading screen once all is built: the first view of the world is slow to draw.
const SETTLE_FRAMES := 3
## Where the hero stands (a cell of Saltmere Flats' map) and which way the shot looks (yaw,
## radians; 0 = north).
const HERO_CELL := Vector2i(26, 21)
const SHOT_YAW := 0.55
## The camera: how far behind and above the hero, and how far it sways round over a minute.
## How far the hero is turned from facing the camera (toward the menu side, the valley).
const HERO_TURN := -0.75
const CAM_DISTANCE := 8.4
const CAM_HEIGHT := 2.1
const CAM_SWAY := 0.2
const CAM_SWAY_PERIOD := 70.0

## Set by the game when it returns here (Quit to title): skip the attract screen.
static var skip_attract := false

var save_path := SaveService.DEFAULT_PATH
var run_path := ChallengeRun.SAVE   # step 545: the Challenge Run in progress
## Tests and screenshot tools: false = no music thread, no scene change.
var live := true
var summary: Dictionary = {}
## Step 486: what became of the save (SaveService.state), and the backup's summary when the save itself is damaged.
var save_state := SaveService.State.NONE
var backup: Dictionary = {}
var field: SaltmereFlats
var hero: CreatureModel
var camera: Camera3D
var ui: TitleUI
var music: AudioStreamPlayer
var _env: Environment
var _sun: DirectionalLight3D
var _t := 0.0
var _hero_pos := Vector3.ZERO
var _next_flourish := 9.0
var _music_task := -1
var _music_stream: AudioStream
var _leaving := false
## True while the loading screen is still up.
var loading := false
var _steps: Array = []   # [bar fraction once done, label, Callable returning true when finished]
var _step := 0
var _sounds: Array = []
var _sound_at := 0
var _warm_kinds: Array = []
var _warm_at := -1
var _settle := 0
var _screen: CanvasLayer
var _game_asked := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # as in the game (TestArena)
	add_to_group("surface_provider")
	if live and save_path == SaveService.DEFAULT_PATH:   # step 537: before the settings and the save are read
		OldSave.bring()
	GameSettings.ensure_loaded()
	GameSettings.apply()
	Sfx.instance()
	_sounds = SfxSynth.prewarm_list()
	_steps = [
		[0.65, "Loading sounds", _load_sounds],
		[0.66, "Loading sounds", _read_save],
		[0.75, "Shaping the land", _warm_ground],
		[0.83, "Shaping the land", _warm_cliffs],
		[0.89, "Planting the moor", _build_world],
		[0.97, "Readying the creatures", _warm_combos],
		[1.0, "Almost there", _build_front],
	]
	if not live:
		while _run_step():
			pass
		return
	loading = true
	_screen = Screen.show_on(get_tree())
	_screen.set_progress(BOOT_SHARE, _steps[0][1])


## Runs the step that is due; false once none is left.
func _run_step() -> bool:
	if _step >= _steps.size():
		return false
	if _steps[_step][2].call():
		_step += 1
	return _step < _steps.size()


## One frame of loading: a step (or a slice of one), then the settling frames, then the screen goes.
func _load_on() -> void:
	if _step < _steps.size():
		var from: float = _steps[_step - 1][0] if _step > 0 else BOOT_SHARE
		var to: float = _steps[_step][0]
		var label: String = _steps[_step][1]
		if _step == 0:
			to = lerpf(from, to, float(_sound_at) / _sounds.size())
		_run_step()
		# The label names what is about to run: a long step stands still under its own name.
		_screen.set_progress(to, _steps[_step][1] if _step < _steps.size() else label)
		return
	_settle += 1
	if _settle >= SETTLE_FRAMES:
		loading = false
		_screen.close()
		ui.films = true
		# The game's scene loads quietly while the title is up, so Continue and New Game don't wait for it.
		_game_asked = ResourceLoader.load_threaded_request(GAME_SCENE) == OK


# --- The loading steps ------------------------------------------------------------------------

func _load_sounds() -> bool:
	_sound_at = SfxSynth.prewarm_some(_sounds, _sound_at, SOUND_BUDGET if live else INF)
	return _sound_at >= _sounds.size()


func _read_save() -> bool:
	summary = SaveService.summary(save_path)
	save_state = SaveService.state(save_path)
	if save_state == SaveService.State.BROKEN:
		backup = SaveService.summary(save_path + SaveService.BACKUP)
	var look := WorldLook.build(self)
	_env = look.env
	_sun = look.sun
	WorldLook.apply(_env, _sun, 1.0)
	# The title looks up at the horizon, so the sky the ambient light comes from is drawn here.
	_env.background_mode = Environment.BG_SKY
	_env.fog_sky_affect = 0.55
	return true


## The valley's two slow parts fill FieldArea's caches, each on a frame of its own, from a throwaway copy:
## painting the ground's mask (about 0.7 s the first time) and raising the cliffs' terrain (about 0.5 s).
func _warm_ground() -> bool:
	var f := _scratch_field()
	f._ground_mat()
	f.free()
	return true


func _warm_cliffs() -> bool:
	var f := _scratch_field()
	f._build_cliffs()
	f.free()
	return true


func _scratch_field() -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.layout = TileLayout.new(f.map_rows(), f.origin_col(), f.bottom_z(), "")
	f.layout.open_south = ""
	return f


func _build_world() -> bool:
	_build_field()
	return true


## Step 578: what a combo's kill needs of each kind of creature (its body cut into pieces) and of the ground marks,
## made now rather than on the kill, a few per drawn frame. Kept for the whole run; tests and tools skip it.
func _warm_combos() -> bool:
	if not live or not FxKit.enabled:
		return true
	if _warm_at < 0:
		ComboFx.warm_art()
		_warm_kinds = ComboFx.warm_list()
		_warm_at = 0
	var began := Time.get_ticks_msec()
	while _warm_at < _warm_kinds.size():
		ComboFx.warm_kind(_warm_kinds[_warm_at])
		_warm_at += 1
		if Time.get_ticks_msec() - began >= WARM_BUDGET:
			break
	return _warm_at >= _warm_kinds.size()


func _build_front() -> bool:
	_build_hero()
	_build_camera()
	_build_motes()
	ui = TitleUI.new()
	ui.summary = summary
	ui.run_summary = SaveService.summary(run_path)
	ui.save_state = save_state
	ui.backup = backup
	ui.restore = func() -> bool: return SaveService.restore(save_path)
	add_child(ui)
	ui.continue_chosen.connect(func(): start_game(false))
	ui.new_game_chosen.connect(func(): start_game(true))
	ui.quit_chosen.connect(quit_game)
	ui.run_chosen.connect(start_run)
	ui.begin(skip_attract)
	skip_attract = false
	if live:
		_start_music()
	return true


func _process(delta: float) -> void:
	if loading:
		_load_on()
	_t += delta
	_place_camera()
	if is_instance_valid(hero):
		# Now and then the hero flexes its aether: a cast pose (the core flares).
		_next_flourish -= delta
		if _next_flourish <= 0.0:
			_next_flourish = randf_range(10.0, 16.0)
			hero.trigger("cast")
	if _music_task >= 0 and WorkerThreadPool.is_task_completed(_music_task):
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1
		_play_music()


## Footsteps of the packs wandering the backdrop ask the ground they walk on.
func surface_at(p: Vector3) -> String:
	return field.surface_at(p) if is_instance_valid(field) else "grass"


# --- The world ------------------------------------------------------------------------------

func _build_field() -> void:
	field = SaltmereFlats.new()
	field.rng.seed = 20261209   # the same valley, packs and blooms every launch
	add_child(field)
	field.enemy_spawned.connect(_quiet_enemy)
	_hero_pos = field.layout.center(HERO_CELL.x, HERO_CELL.y)
	_hero_pos.y = maxf(field.height_at(_hero_pos.x, _hero_pos.z), 0.0)


## Wandering packs are scenery here: no nameplates.
func _quiet_enemy(e: Enemy) -> void:
	if is_instance_valid(e) and is_instance_valid(e._plate):
		e._plate.visible = false


## The hero: the save's creature with its equipped weapon (a fresh Cindrel without a save).
func _build_hero() -> void:
	var progress: PlayerProgress = null
	if not summary.is_empty():
		progress = SaveService.load_progress(save_path)
	elif not backup.is_empty():
		progress = SaveService.load_progress(save_path + SaveService.BACKUP)
	if progress == null:
		progress = PlayerProgress.new()
		progress.form_id = &"cindrel"
		SliceContent.starter_kit(progress)
	var f := SliceContent.form(progress.form_id)
	if f == null:
		f = SliceContent.form(&"cindrel")
	hero = ModelLibrary.build(f.id, f.color, f.element, Coats.color(progress))
	# The model leans and turns itself as it animates, so it is turned through a pivot:
	# three-quarters toward the camera, looking out toward the menu side of the valley.
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.global_position = _hero_pos
	pivot.rotation.y = SHOT_YAW + PI + HERO_TURN
	pivot.add_child(hero)
	ArmorShapes.dress(hero, progress.equipment.core, progress.equipment.board)
	var g: GearItem = progress.equipment.weapon
	if g and g.weapon:
		hero.hold(ModelLibrary.item_shape(g))
		if MoveSets.of(g.weapon.family).get("dual", false):
			hero.hold_off(ModelLibrary.item_shape(g))


## Hides the field's small props (rocks, crystals, ruins, bushes) that would stand between the
## camera and the hero anywhere along its sway: the foreground stays clear.
func _clear_foreground() -> void:
	var corridor: Array = []
	for i in 9:
		var yaw := SHOT_YAW + lerpf(-CAM_SWAY, CAM_SWAY, i / 8.0)
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var cam := _hero_pos - fwd * CAM_DISTANCE * 1.05
		for k in 6:
			corridor.append(cam.lerp(_hero_pos, k / 5.0))
	var stack: Array = [field]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var g := n as GeometryInstance3D
		if g == null or g is MultiMeshInstance3D or not g.visible:
			continue
		var box := g.global_transform * g.get_aabb()
		if box.size.x > 8.0 or box.size.z > 8.0:
			continue   # the ground, cliffs, water: not props
		var c := box.get_center()
		for p in corridor:
			if Vector2(c.x - p.x, c.z - p.z).length() < 2.6:
				g.visible = false
				break


func _build_camera() -> void:
	_clear_foreground()
	camera = Camera3D.new()
	camera.fov = 48.0
	camera.far = 600.0
	add_child(camera)
	camera.current = true
	_place_camera()


## The slow drift: the camera sways round the hero and breathes in and out a little.
func _place_camera() -> void:
	if camera == null:
		return
	var yaw := SHOT_YAW + sin(_t * TAU / CAM_SWAY_PERIOD) * CAM_SWAY
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var breathe := 1.0 + 0.04 * sin(_t * TAU / 23.0)
	camera.global_position = _hero_pos - fwd * CAM_DISTANCE * breathe + Vector3.UP * CAM_HEIGHT
	# Aim a little left of and above the hero: it stands right of centre, the valley behind it.
	camera.look_at(_hero_pos + Vector3.UP * 1.45 - right * 0.9, Vector3.UP)


## Aether motes: specks of soft aqua light drifting up through the shot, caught by the glow.
func _build_motes() -> void:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 16, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(12, 2.5, 12)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.4
	pm.gravity = Vector3(0.05, 0.06, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color(1, 1, 1, 1))
	fade.add_point(0.75, Color(1, 1, 1, 0.8))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.5, 0.95, 1.0)
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = g
	m.albedo_texture = dot
	m.emission_enabled = true
	m.emission = Color(0.4, 0.9, 1.0)
	m.emission_energy_multiplier = 3.0
	m.disable_receive_shadows = true
	quad.material = m
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = _hero_pos + Vector3(0, 1.5, 0)


# --- Music ----------------------------------------------------------------------------------

func _start_music() -> void:
	GameSettings.bus(&"Music")
	GameSettings.apply_bus(&"Music")
	music = AudioStreamPlayer.new()
	music.bus = &"Music"
	music.volume_db = -40.0
	add_child(music)
	if ResourceLoader.exists(MusicPlayer.CAMP):
		# The camp's track is the title music too; the synthesised TitleTheme is the fallback.
		var track = load(MusicPlayer.CAMP)
		if track is AudioStreamOggVorbis:
			track.loop = true
		_music_stream = track
		_play_music()
		return
	_music_task = WorkerThreadPool.add_task(func(): _music_stream = TitleTheme.stream())


func _play_music() -> void:
	if _music_stream == null or not is_instance_valid(music) or _leaving:
		return
	music.stream = _music_stream
	music.play()
	create_tween().tween_property(music, "volume_db", -6.0, 4.0).set_trans(Tween.TRANS_SINE)


# --- Leaving ----------------------------------------------------------------------------------

## Step 545: into a Challenge Run. A new one replaces the run in progress; the story save is never opened.
func start_run(run: ChallengeRun) -> void:
	if _leaving:
		return
	if run != null:
		var had := ChallengeRun.from_dict(ui.run_summary.get("challenge", {}))
		if had != null:
			ChallengeRecords.fall(had)
		SaveService.erase(run_path)
	ChallengeRun.launch = run
	ChallengeRun.entering = true
	start_game(false)


## Into the game: a fresh start erases the save first. The music and picture fade out together.
func start_game(fresh: bool) -> void:
	if _leaving:
		return
	_leaving = true
	if fresh:
		if save_state == SaveService.State.BROKEN:
			SaveService.set_aside(save_path)
		SaveService.erase(save_path)
	# The camp track carries on into the game: the player outlives this scene and the camp's
	# MusicPlayer adopts it. Any other music (the synth fallback) fades out.
	var carry: bool = live and is_instance_valid(music) and music.playing \
		and music.stream is AudioStreamOggVorbis
	var fades: bool = is_instance_valid(music) and music.playing and not carry
	ui.fade_out(1.1, "Loading...")
	if not fades and not live:
		return   # nothing to run: a tween with no steps is an engine error
	var tw := create_tween().set_parallel(true)
	if fades:
		tw.tween_property(music, "volume_db", -40.0, 1.1)
	if live:
		tw.chain().tween_callback(func():
			if carry and is_instance_valid(music):
				music.reparent(get_tree().root)
				MusicPlayer.carried = music
			IntroSequence.pending = true
			# Building the game takes a second or more: the loading screen covers it, drawn before it starts.
			_screen = Screen.show_on(get_tree())
			_screen.set_progress(1.0, "Entering the world")
			_screen.hold_until_next_scene(get_tree())
			get_tree().create_timer(0.05).timeout.connect(_change_to_game))


func _change_to_game() -> void:
	var scene: PackedScene = null
	if _game_asked:
		_game_asked = false
		scene = ResourceLoader.load_threaded_get(GAME_SCENE) as PackedScene   # waits if it is still loading
	if scene != null:
		get_tree().change_scene_to_packed(scene)
	else:
		get_tree().change_scene_to_file(GAME_SCENE)


func quit_game() -> void:
	if _leaving:
		return
	_leaving = true
	ui.fade_out(0.6, "")
	if live:
		get_tree().create_timer(0.65).timeout.connect(func(): get_tree().quit())


func _exit_tree() -> void:
	if _game_asked:
		_game_asked = false
		ResourceLoader.load_threaded_get(GAME_SCENE)   # never leave a load running behind
	if _music_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_music_task)
		_music_task = -1
