extends SceneTree
## Step 674: the ascendancy page of each form, without loading the arena (about 10 s a picture).
##   tools/sh/render.sh screenshot_ascendancy <out_dir> [form ...] [state ...]
## States: empty (no points), some (four of six spent, two left), full (the capstone and the first arm), spend (a point just landed),
## cap (the capstone a moment after it is taken), ask (the respec question), list. TEXT_SIZE=0..2 sets the Text size option.

const FORMS := ["pyrefang", "magmaul", "flarelock", "ashveil"]
const STATES := ["empty", "some", "full", "spend", "cap", "ask", "list"]

var out := "."
var jobs: Array = []
var menu: MenuScreen
var player: PlayerController
var frame := 0
var job: Array = []


func _initialize() -> void:
	var forms: Array = []
	var states: Array = []
	for a in OS.get_cmdline_user_args():
		if a in FORMS:
			forms.append(a)
		elif a in STATES:
			states.append(a)
		else:
			out = a
	for f in (forms if not forms.is_empty() else FORMS):
		for s in (states if not states.is_empty() else ["empty", "full"]):
			jobs.append([f, s])


func _open(form: StringName, state: String) -> void:
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.values["text_size"] = int(OS.get_environment("TEXT_SIZE"))
	player = PlayerController.new()
	var p := PlayerProgress.new()
	p.form_id = form
	p.old_feat_points = 0 if state == "empty" else 6
	p.items_held[PassiveTree.RESPEC_ITEM] = 1
	player.progress = p
	player.form = SliceContent.form(form)
	var ids: Array = Ascendancy.tree_for(form).nodes.keys().slice(1)
	var take: Array = {"empty": [], "full": [0, 1, 2, 9, 3, 4], "cap": [0, 1, 2], "spend": [0, 1, 2]}.get(state, [0, 1, 2, 3])
	for i in take:
		Ascendancy.buy(p, form, ids[i])
	menu = MenuScreen.new()
	root.add_child(menu)
	menu.open("Shardkeeper", func(): return [{"text": "x", "desc": ""}])
	menu.push("Passive trees", func(): return [{"text": "x", "desc": ""}])
	AscendancyPage.push_map(menu, player, form)
	menu._view.move_to(5 if state != "full" else 10)


func _process(_delta: float) -> bool:
	if menu == null:
		if jobs.is_empty():
			return true
		job = jobs.pop_front()
		_open(StringName(job[0]), job[1])
		frame = 0
	frame += 1
	var v := menu._view as AscendancyMap
	if frame == 4:
		match job[1]:
			"spend", "cap":   # straight to the action: recompute_stats needs a whole player
				Ascendancy.buy(player.progress, v.form, v.entries[10 if job[1] == "cap" else 4].map_id)
				v.move_to(10 if job[1] == "cap" else 4)
				menu.refresh()
			"ask":
				v.chosen.emit(11)
			"list":
				v.chosen.emit(12)
	if job[1] in ["spend", "cap"] and frame > 4 and frame < 12 and not v._moment.is_empty():
		v._moment.t = (0.35 if job[1] == "spend" else 0.85)
		v._acting = 1.2
		if job[1] == "cap":
			v._beast._action_t = v.look.secs * 0.45
	if frame == 12:
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, job[0], job[1]])
		menu.close()
		menu.queue_free()
		player.free()
		menu = null
	return false
