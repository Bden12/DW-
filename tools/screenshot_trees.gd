extends SceneTree
## Step 701: the passive and element trees' pages, without loading the arena (a few seconds a picture).
##   tools/sh/render.sh screenshot_trees <out_dir> [tree ...] [state ...]
## Trees: cindrel pyrefang magmaul flarelock ashveil, el_fire el_water el_thunder el_dark el_ground.
## States: empty (nothing owned, little to spend), some (a few owned, some to buy), full (many owned, a keystone), poor (owned, no shards),
## secondary (an element tree held second), preview (read only), ask (the respec question), list, hub (the page that lists the trees),
## spend (a node just bought), view (from the pause menu). TEXT_SIZE=0..2 sets the Text size option, COLORBLIND=0..3 the colours.

const TREES := ["cindrel", "pyrefang", "magmaul", "flarelock", "ashveil", "el_fire", "el_water", "el_thunder", "el_dark", "el_ground"]
const STATES := ["empty", "some", "full", "poor", "secondary", "preview", "ask", "list", "hub", "spend", "view"]

var out := "."
var jobs: Array = []
var menu: MenuScreen
var player: PlayerController
var frame := 0
var job: Array = []


func _initialize() -> void:
	var trees: Array = []
	var states: Array = []
	for a in OS.get_cmdline_user_args():
		if a in TREES:
			trees.append(a)
		elif a in STATES:
			states.append(a)
		else:
			out = a
	for t in (trees if not trees.is_empty() else TREES):
		for s in (states if not states.is_empty() else ["some"]):
			jobs.append([t, s])


func _open(id: StringName, state: String) -> void:
	GameSettings.ensure_loaded()
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.values["text_size"] = int(OS.get_environment("TEXT_SIZE"))
	if OS.get_environment("COLORBLIND") != "":
		GameSettings.values["colorblind"] = int(OS.get_environment("COLORBLIND"))
	var element := ElementTree.is_element_form(id)
	player = PlayerController.new()
	var p := PlayerProgress.new()
	p.form_id = &"pyrefang" if element or id == &"cindrel" else id
	p.items_held[PassiveTree.RESPEC_ITEM] = 1
	p.keystones_kept = true
	player.progress = p
	player.form = SliceContent.form(p.form_id)
	var tree := PassiveTrees.for_form(id)
	_shards(p, 999999)
	for el in ElementTrees.ORDER:
		p.inventory.materials[Distortion.core_id(el)] = 99
	if state == "secondary":
		var lead := ElementTrees.tree(Enums.Element.WATER if id != &"el_water" else Enums.Element.FIRE)
		lead.buy(p, &"a1")
	var want: int = {"empty": 0, "full": 40, "some": 9 if not element else 3, "poor": 9 if not element else 3, "secondary": 2, "spend": 5 if not element else 3, "hub": 5}.get(state, 6 if not element else 3)
	_take(p, tree, want)
	_shards(p, {"empty": 60, "poor": 20, "full": 400}.get(state, 2400))
	for el in ElementTrees.ORDER:
		p.inventory.materials[Distortion.core_id(el)] = 0 if state == "poor" else 7
	menu = MenuScreen.new()
	root.add_child(menu)
	menu.open("Shardkeeper", func(): return [{"text": "x", "desc": ""}])
	if element:
		menu.push("Element trees", func(): return ElementTreesPage.list_page(menu, player))
	else:
		menu.push("Passive trees", func(): return GameMenus._trees_page(menu, player))
	if state == "hub":
		return
	if state == "view":
		var i := ElementTrees.ORDER.find((tree as ElementTree).element) if element else PassiveTrees.trees_for(p).map(func(t): return t.form_id).find(id)
		(GameMenus._element_trees_view_page(menu, player) if element else GameMenus._trees_view_page(menu, player))[i].action.call()
	elif state == "preview" and not element:
		GameMenus.push_tree_preview(menu, tree, SliceContent.form(id))
	else:
		GameMenus.push_tree_map(menu, player, tree)
	_look_at(TreeMap.BUY if state != "full" else TreeMap.OWNED)


func _shards(p: PlayerProgress, n: int) -> void:
	p.shards_carried = n
	p.shards_banked = 0


## Buys `n` nodes, working outward along one side first so a picture shows a build, not a blot.
func _take(p: PlayerProgress, tree: PassiveTree, n: int) -> void:
	var got := 0
	for pass_i in 40:
		for id in tree.nodes:
			if got >= n:
				return
			if tree.buy_blocker(p, id) == "" and tree.buy(p, id):
				got += 1


## Puts the cursor on a node in the wanted state (or short of its price), a big one if there is one.
func _look_at(state: String) -> void:
	var v: TreeMap = menu._view as TreeMap
	if v == null:
		return
	for want in [state, TreeMap.POOR]:
		for big in [true, false]:
			for i in v.entries.size():
				if v.entries[i].get("map_state", "") == want and (v.entries[i].map_kind != PassiveTree.SMALL) == big:
					v.move_to(i)
					return


func _process(_delta: float) -> bool:
	if menu == null:
		if jobs.is_empty():
			return true
		job = jobs.pop_front()
		_open(StringName(job[0]), job[1])
		frame = 0
	frame += 1
	var v := menu._view as TreeMap
	if frame == 4 and v != null:
		match job[1]:
			"spend":   # straight to the rule: recompute_stats needs a whole player
				var tree := PassiveTrees.for_form(StringName(job[0]))
				tree.buy(player.progress, v.entries[v.focus].map_id)
				menu.refresh()
			"ask", "list":
				for i in v.entries.size():
					if v.entries[i].map_kind == TreeMap.BUTTON and v.entries[i].text == ("Respec" if job[1] == "ask" else "List view"):
						v.chosen.emit(i)
						break
	if job[1] == "spend" and frame == 8 and v != null and not v._fill.is_empty():
		v._fill.t = 0.16   # halfway up its link
	if frame == (9 if job[1] == "spend" else 14):
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, job[0], job[1]])
		menu.close()
		menu.queue_free()
		player.free()
		menu = null
	return false
