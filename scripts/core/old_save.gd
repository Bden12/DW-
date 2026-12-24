class_name OldSave
## Step 537 (PLAN-steam S5): the game was called ShardFall until December 2026, and Godot named the save folder after it. The folder is
## now fixed in project.godot (custom_user_dir_name), so the game's name can change without moving anyone's save.
## `bring` copies the save, its backup and the settings from the old folder, once. It only reads the old folder, and it never writes over
## a file that is already in the new one. Called before anything reads the save or the settings.

const OLD_NAME := "ShardFall"
const OLD_SAVE := "shardfall_save_0.json"
const SETTINGS := ["settings.cfg", "controls.cfg"]
## Written last, once the old save is dealt with: without it, a save the player erased would come back at the next launch.
const DONE := "old_save_copied.txt"
const PART := ".part"
enum Result {NOTHING, COPIED, FAILED}

## The old save is there but couldn't be copied: the title screen says so, and the next launch tries again.
static var failed := false


static func old_folder() -> String:
	var godot := "Godot" if OS.has_feature("windows") or OS.has_feature("macos") else "godot"
	return OS.get_data_dir().path_join(godot).path_join("app_userdata").path_join(OLD_NAME)


static func bring(from: String = old_folder(), to: String = "user://", save_name: String = SaveService.DEFAULT_PATH.get_file()) -> Result:
	failed = false
	if FileAccess.file_exists(to.path_join(DONE)) or not DirAccess.dir_exists_absolute(from):
		return Result.NOTHING
	var settings_ok := true
	for f: String in SETTINGS:
		settings_ok = _copy(from.path_join(f), to.path_join(f)) and settings_ok
	var old_save := _whole_save(from.path_join(OLD_SAVE))
	var old_backup := from.path_join(OLD_SAVE + SaveService.BACKUP)
	if old_save == "" and not FileAccess.file_exists(old_backup):
		return Result.NOTHING   # never played, or the save is still to come: look again next time
	var save := to.path_join(save_name)
	var backup := save + SaveService.BACKUP
	var out := Result.NOTHING
	if not SaveService.exists(save) and _is_free(old_backup, backup):
		# The backup goes first and the save last, so a copy that is cut short is taken up again: a save in place means all of it is.
		var backup_ok := _copy(old_backup, backup)
		failed = not _copy(old_save, save) or (old_save == "" and not backup_ok)
		if failed:
			push_warning("The save in %s couldn't be copied; it is still there." % from)
			return Result.FAILED
		out = Result.COPIED
	if settings_ok:
		var f := FileAccess.open(to.path_join(DONE), FileAccess.WRITE)
		if f != null:
			f.store_string("The game's old save folder has been dealt with, and is not read again. It is unchanged:\n%s\n" % from)
	return out


## The old save, or the whole new one beside it if the game stopped between the two halves of a swap (SaveService.exists would
## put that one in place, but nothing in the old folder may change). "" if there is neither.
static func _whole_save(path: String) -> String:
	if FileAccess.file_exists(path):
		return path
	return path + SaveService.TMP if SaveService._state_of(path + SaveService.TMP) == SaveService.State.OK else ""


## No backup in the new folder, or only the one a copy that was cut short left there.
static func _is_free(old_backup: String, backup: String) -> bool:
	return not FileAccess.file_exists(backup) or (FileAccess.file_exists(old_backup)
		and FileAccess.get_file_as_bytes(backup) == FileAccess.get_file_as_bytes(old_backup))


## True when there is nothing left to do: copied, nothing to copy, or a file is there already. Written beside, checked, then put in place.
static func _copy(from: String, to: String) -> bool:
	if from == "" or not FileAccess.file_exists(from) or FileAccess.file_exists(to):
		return true
	var src := FileAccess.open(from, FileAccess.READ)
	if src == null:
		return false
	var size := src.get_length()
	var data := src.get_buffer(size)
	src.close()
	if data.size() != size:
		return false
	var dst := FileAccess.open(to + PART, FileAccess.WRITE)
	if dst == null:
		return false
	dst.store_buffer(data)
	dst.close()
	if FileAccess.get_file_as_bytes(to + PART) == data and SaveService._move(to + PART, to):
		return true
	SaveService._remove(to + PART)
	return false
