extends TestCase
## Step 537 (PLAN-steam S5): the game's new name, the fixed save folder, and the save carried over from the old folder. All in scratch folders.

const OLD := "user://test_537/old"
const NEW := "user://test_537/new"
const SAVE := NEW + "/save_0.json"
const OLD_SAVE := OLD + "/" + OldSave.OLD_SAVE
const R := OldSave.Result


func _wipe(dir: String) -> void:
	for f in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


func _fresh(with_old := true) -> void:
	_wipe(OLD)
	_wipe(NEW)
	DirAccess.make_dir_recursive_absolute(NEW)
	if with_old:
		DirAccess.make_dir_recursive_absolute(OLD)


func _p(level: int) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"pyrefang"
	p.level = level
	return p


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## An old folder as a player has it: a save at level 9, the one before it at 8, both settings files, and things that stay behind.
func _old_game() -> void:
	SaveService.save(_p(8), OLD_SAVE)
	SaveService.save(_p(9), OLD_SAVE)
	_put(OLD + "/settings.cfg", "[settings]\nshake=1\n")
	_put(OLD + "/controls.cfg", "[keyboard]\n")
	_put(OLD + "/smoke_save_1.json", "{}")


func _look(dir: String) -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at(dir):
		out[f] = [FileAccess.get_file_as_bytes(dir.path_join(f)), FileAccess.get_modified_time(dir.path_join(f))]
	return out


func _bring() -> R:
	return OldSave.bring(OLD, NEW)


func test_an_old_save_opens_under_the_new_name() -> void:
	_fresh()
	_old_game()
	var before := _look(OLD)
	eq(_bring(), R.COPIED)
	eq(SaveService.load_progress(SAVE).level, 9)
	eq(SaveService.load_progress(SAVE + SaveService.BACKUP).level, 8, "its backup")
	for f in OldSave.SETTINGS:
		eq(FileAccess.get_file_as_string(NEW.path_join(f)), FileAccess.get_file_as_string(OLD.path_join(f)), f)
	eq(Array(DirAccess.get_files_at(NEW)).size(), 5, "save, backup, two settings files and the note")
	check(_look(OLD) == before, "the old folder is as it was")
	check(SaveService.save(_p(10), SAVE), "and it saves on")
	SaveService.erase(SAVE)
	eq(_bring(), R.NOTHING, "a save the player erased doesn't come back")
	eq(SaveService.state(SAVE), SaveService.State.NONE)


func test_a_save_already_in_the_new_folder_is_never_written_over() -> void:
	_fresh()
	_old_game()
	SaveService.save(_p(3), SAVE)
	_put(NEW + "/settings.cfg", "mine")
	var mine := FileAccess.get_file_as_bytes(SAVE)
	eq(_bring(), R.NOTHING)
	eq(FileAccess.get_file_as_bytes(SAVE), mine)
	check(not FileAccess.file_exists(SAVE + SaveService.BACKUP), "nor given another game's backup")
	eq(FileAccess.get_file_as_string(NEW + "/settings.cfg"), "mine")
	check(FileAccess.file_exists(NEW + "/controls.cfg"), "settings it had none of still come")
	for only in ["{broken", ""]:   # a damaged save and a backup alone are the player's too
		_fresh()
		_old_game()
		SaveService.save(_p(2), SAVE)
		SaveService.save(_p(3), SAVE)
		if only == "":
			SaveService._remove(SAVE)
		else:
			_put(SAVE, only)
		_bring()
		eq(SaveService.load_progress(SAVE + SaveService.BACKUP).level, 2, "kept: '%s'" % only)
		eq(SaveService.state(SAVE), SaveService.State.BROKEN)


func test_no_old_folder_or_no_save_in_it() -> void:
	_fresh(false)
	eq(_bring(), R.NOTHING)
	eq(DirAccess.get_files_at(NEW).size(), 0)
	check(not DirAccess.dir_exists_absolute(OLD), "and none is made")
	_fresh()
	eq(_bring(), R.NOTHING, "an empty one")
	_put(OLD + "/settings.cfg", "x")
	eq(_bring(), R.NOTHING)
	check(FileAccess.file_exists(NEW + "/settings.cfg"), "settings alone still come")
	_old_game()
	eq(_bring(), R.COPIED, "a save that turns up later is found")


func test_a_copy_cut_short_is_taken_up_again() -> void:
	# What each stop leaves behind: half a file beside, then the settings, then the backup, then all but the note.
	for stop in 4:
		_fresh()
		_old_game()
		_put(NEW + "/settings.cfg.part", "[sett")
		_put(SAVE + SaveService.BACKUP + ".part", "{")
		if stop >= 1:
			OldSave._copy(OLD + "/settings.cfg", NEW + "/settings.cfg")
		if stop >= 2:
			OldSave._copy(OLD_SAVE + SaveService.BACKUP, SAVE + SaveService.BACKUP)
			_put(SAVE + ".part", "{\"version\": 1")
		if stop >= 3:
			OldSave._copy(OLD_SAVE, SAVE)
		_bring()
		eq(SaveService.load_progress(SAVE).level, 9, "stop %d" % stop)
		eq(SaveService.load_progress(SAVE + SaveService.BACKUP).level, 8, "stop %d" % stop)
		check(FileAccess.file_exists(NEW.path_join(OldSave.DONE)), "ticked off")


func test_an_old_folder_with_only_part_of_a_save() -> void:
	_fresh()   # the game stopped mid-swap: the backup is there and the new save waits beside it
	_old_game()
	SaveService._move(OLD_SAVE, OLD_SAVE + SaveService.TMP)
	var before := _look(OLD)
	eq(_bring(), R.COPIED)
	eq(SaveService.load_progress(SAVE).level, 9)
	check(_look(OLD) == before, "the old folder is as it was")
	_fresh()   # only the backup is left
	_old_game()
	SaveService._remove(OLD_SAVE)
	eq(_bring(), R.COPIED)
	eq(SaveService.state(SAVE), SaveService.State.BROKEN, "the title screen offers it")
	check(SaveService.restore(SAVE), "restored")
	eq(SaveService.load_progress(SAVE).level, 8)
	_fresh()   # a damaged save comes as it is, with its backup
	_old_game()
	_put(OLD_SAVE, "{half")
	eq(_bring(), R.COPIED)
	eq(SaveService.state(SAVE), SaveService.State.BROKEN)
	check(SaveService.restore(SAVE), "restored")


func test_a_copy_that_fails_says_so_and_is_tried_again() -> void:
	_fresh()
	_old_game()
	var block := ProjectSettings.globalize_path(SAVE + ".part")   # a folder in the way: the file can't be written
	DirAccess.make_dir_absolute(block)
	eq(_bring(), R.FAILED)
	check(OldSave.failed, "known to the title screen")
	check(not FileAccess.file_exists(NEW.path_join(OldSave.DONE)), "not ticked off")
	var ui := TitleUI.new()
	own(ui)
	check(ui._main_page().filter(func(r): return r.id == "new")[0].desc.contains("couldn't be copied"), "the title screen says so")
	DirAccess.remove_absolute(block)
	eq(_bring(), R.COPIED)
	check(not OldSave.failed, "all well")
	eq(SaveService.load_progress(SAVE).level, 9)
	_wipe(OLD)
	_wipe(NEW)


func test_the_name_and_the_fixed_folder() -> void:
	eq(ProjectSettings.get_setting("application/config/name"), "EvoShard")
	check(ProjectSettings.get_setting("application/config/use_custom_user_dir"), "the folder doesn't follow the name")
	eq(ProjectSettings.get_setting("application/config/custom_user_dir_name"), "Godot/app_userdata/EvoShard", "never change this: saves live there")
	check(OS.get_user_data_dir().ends_with("Godot/app_userdata/EvoShard"), OS.get_user_data_dir())
	check(OldSave.old_folder().ends_with("app_userdata/ShardFall"), OldSave.old_folder())
