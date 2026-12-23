extends TestCase
## Step 486 (PLAN-steam S8): safe saves. A save is swapped in whole, the one before it is kept, a damaged one is offered its backup and
## never written over, and one from a newer game is left alone.

const S := "user://test_step486.json"
const St := SaveService.State


func _p(level: int) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"pyrefang"
	p.level = level
	return p


func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _clean() -> void:
	SaveService.erase(S)
	SaveService._remove(S + SaveService.BROKEN)


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func test_each_save_keeps_the_one_before_it() -> void:
	_clean()
	eq(SaveService.state(S), St.NONE)
	for lv in [5, 6, 7]:
		check(SaveService.save(_p(lv), S), "level %d" % lv)
	eq(SaveService.load_progress(S).level, 7)
	eq(SaveService.load_progress(S + SaveService.BACKUP).level, 6, "the one before")
	check(not FileAccess.file_exists(S + SaveService.TMP), "nothing half done is left")
	SaveService.erase(S)
	eq(SaveService.state(S), St.NONE, "erasing takes the backup too")


func test_a_cut_off_or_broken_save_comes_back_from_the_backup() -> void:
	var whole := JSON.stringify(SaveService.to_dict(_p(6)), "\t")
	for bad in ["", "{not json", "[]", "{}", '{"version": "x"}', whole.left(whole.length() / 2), whole.left(whole.length() - 1)]:
		_clean()
		SaveService.save(_p(5), S)
		SaveService.save(_p(6), S)
		_put(S, bad)
		eq(SaveService.state(S), St.BROKEN, bad.left(20))
		eq(SaveService.load_progress(S), null)
		check(SaveService.restore(S), "restored")
		eq(SaveService.load_progress(S).level, 5)
		eq(_text(S + SaveService.BROKEN), bad, "the damaged one is kept")
		check(SaveService.save(_p(8), S), "and it saves on")
		eq(SaveService.load_progress(S).level, 8)
	var zeros := FileAccess.open(S, FileAccess.WRITE)
	zeros.store_buffer(PackedByteArray([0, 0, 0, 0]))
	zeros.close()
	eq(SaveService.state(S), St.BROKEN, "the zeros a power cut leaves")
	_clean()


func test_saving_over_a_broken_save_never_makes_it_the_backup() -> void:
	_clean()
	SaveService.save(_p(5), S)
	SaveService.save(_p(6), S)
	_put(S, "{broken by something else")   # known to this run, but changed since
	SaveService._known.erase(S)            # (within the same second, the clock can't tell)
	check(SaveService.save(_p(7), S), "it saves")
	eq(SaveService.load_progress(S + SaveService.BACKUP).level, 5, "the good backup stays")
	eq(SaveService.load_progress(S).level, 7)
	_clean()


func test_a_stop_at_any_moment_of_the_swap() -> void:
	_clean()
	SaveService.save(_p(5), S)
	SaveService.save(_p(6), S)
	_put(S + SaveService.TMP, "{half wri")   # stopped while writing
	eq(SaveService.load_progress(S).level, 6, "the old one is untouched")
	check(SaveService.save(_p(7), S), "and the leftovers don't stop the next")
	# Stopped between the two moves: the save is now the backup, the new one is still beside it.
	SaveService._move(S, S + SaveService.TMP)
	eq(SaveService.state(S), St.OK)
	eq(SaveService.load_progress(S).level, 7, "the new one is put in place")
	# The save gone, only a backup left.
	SaveService._remove(S)
	eq(SaveService.state(S), St.BROKEN)
	check(SaveService.restore(S), "restored")
	eq(SaveService.load_progress(S).level, 6)
	_clean()


func test_a_newer_games_save_is_left_alone() -> void:
	_clean()
	SaveService.save(_p(5), S)
	SaveService.save(_p(6), S)
	var d := SaveService.to_dict(_p(9))
	d.version = SaveService.VERSION + 1
	var text := JSON.stringify(d)
	_put(S, text)
	SaveService._known.erase(S)
	eq(SaveService.state(S), St.NEWER)
	eq(SaveService.load_progress(S), null)
	eq(SaveService.summary(S), {})
	check(not SaveService.save(_p(7), S), "not saved over")
	check(not SaveService.restore(S), "nor swapped for the backup")
	eq(_text(S), text, "byte for byte")
	_clean()


func test_a_save_that_cant_be_written_says_so() -> void:
	check(not SaveService.save(_p(5), "user://no_such_folder_486/save.json"), "false, not a crash")


func test_the_title_says_what_happened() -> void:
	eq(TitleUI.main_ids(false, "restore")[0], "restore")
	eq(TitleUI.main_ids(false, "newer")[0], "newer")
	var ui := TitleUI.new()
	ui.save_state = St.BROKEN
	ui.backup = {"form": &"pyrefang", "level": 5}
	eq(ui._main_page()[0].text, "Restore Backup")
	check("backup (Pyrefang, Lv 5)" in ui._confirm_page()[0].desc, ui._confirm_page()[0].desc)
	ui.backup = {}
	var first: Dictionary = ui._main_page()[0]
	eq(first.id, "new")
	check("damaged" in first.desc, "no backup: New Game says why")
	ui.save_state = St.NEWER
	eq(ui._main_page()[0].id, "newer")
	check("Update" in ui._main_page()[0].desc, "says what to do")
	check("save will be erased" in ui._confirm_page()[0].desc, ui._confirm_page()[0].desc)
	ui.save_state = St.OK
	ui.summary = {"form": &"cindrel", "level": 7}
	eq(ui._main_page()[0].id, "continue")
	check("save (Cindrel, Lv 7)" in ui._confirm_page()[0].desc, ui._confirm_page()[0].desc)
	ui.free()
