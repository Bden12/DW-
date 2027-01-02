class_name GameMenus
## The pages of the bag, the shops and the Shardkeeper, built on MenuScreen.
## Every page reads live state, so it is always up to date after an action.
## Entries carry icons, rarity colours (with pips), EQUIPPED badges, price tags and, for gear,
## the change to your stats against what you wear in that slot (GDD 16).

const SLOT_NAMES := ["Weapon", "Armor Core", "Armor Board"]
const WEAPON_ICONS := ["slash", "slash", "blunt", "blunt", "shot", "shot", "blunt", "cast"]   ## by Enums.WeaponType (Force is fists)


static func footer_for(player: PlayerController) -> Callable:
	return func():
		var p := player.progress
		return [["gold", str(p.gold)], ["shard", "%d  ·  %d banked" % [p.shards_carried, p.shards_banked]],
			["bag", "%d / %d" % [p.inventory.gear.size(), p.inventory.capacity]]]


## The icon kind for a piece of gear: its weapon type, or its armor slot.
static func gear_icon(g: GearItem) -> String:
	if g.is_weapon():
		return WEAPON_ICONS[g.weapon.type]
	return "core" if g.armor.slot == ArmorDef.Slot.CORE else "board"


## How a piece of gear would change your numbers against `worn` (null: nothing worn there).
## Keys are MenuScreen.STATS names ("ATK", "HP", ...) and GearItem.SHARES. Step 718: from your real totals (ShopCompare.sheet).
static func gear_delta(player: PlayerController, g: GearItem) -> Dictionary:
	var out := {}
	var eq := player.progress.equipment
	var a := ShopCompare.sheet(player.progress, player.form, eq.with(g))
	var b := ShopCompare.sheet(player.progress, player.form, eq)
	for k in MenuScreen.STATS + GearItem.SHARES:
		out[k] = a[k] - b[k]
	return out


## Step 718: the card's blocks, with a line where a perk or a built-in bonus does nothing with the weapon in your hand.
static func gear_sections(player: PlayerController, g: GearItem) -> Array:
	if g.is_weapon():
		return g.sections(player.progress.tech.get_tech(g.weapon.type))
	var out := g.sections()
	var w := player.weapon
	var idle := ArmorPerks.idle_with(g.perk, w)
	var no_ward := player.build != null and player.build.locked(BuildEvents.LOCK_NO_BARRIER)
	for sec in out:
		if idle != "" and sec.title == "Perk":
			sec.lines.append("✕ " + idle)
		if sec.get("link", false):   # step 724
			for why in ArmorLinks.idle(g, player.progress.equipment.core, w, no_ward):
				sec.lines.append("✕ " + why)
	if g.armor.bonus == &"aim_speed" and w != null and not (w.ranged and not w.uses_wisdom()):
		out[0].lines.append("✕ Aiming does nothing with your %s: it needs a gun." % w.family)
	return out


## What `g` would replace if you put it on.
static func worn_for(player: PlayerController, g: GearItem) -> GearItem:
	var eq := player.progress.equipment
	if g.is_weapon():
		return eq.weapon
	return eq.core if g.armor.slot == ArmorDef.Slot.CORE else eq.board


## The shared look of a gear entry: icon, rarity colour and pips, header, and the comparison.
static func gear_entry(player: PlayerController, g: GearItem, extra: Dictionary = {}) -> Dictionary:
	var eq := player.progress.equipment
	var worn := worn_for(player, g)
	var e := {"text": g.row_name(), "desc": "", "sections": gear_sections(player, g), "icon": gear_icon(g),
		"color": UiStyle.rarity_color(g.rarity), "pips": g.rarity + 1,
		"subtitle": "%s%s  ·  %s" % [UiStyle.RARITY_NAMES[g.rarity], "".join(g.layers().map(func(l): return "  ·  " + l)),
			(Enums.WEAPON_TYPE_NAMES[g.weapon.type] + " weapon" + ("  ·  Specialty" if player.form != null and player.form.is_specialist(g.weapon.family) else "")) if g.is_weapon() else g.armor.slot_name()],
		"equipped": eq.is_equipped(g), "locked": g.locked,
		"gear": g,   # step 686: the card shows its picture, marks and blocks (GearCard)
		"new_of": g,   # step 377: the row shows NEW until it has been highlighted (MenuScreen._see_new)
		"on_lock": func(): g.locked = not g.locked}
	# Gear with chips in it: the C key / pad R3 takes them all out (the menu asks first).
	if g.chip_count() > 0:
		e["chips_warn"] = ChipHelp.remove_all_warning(g)
		e["chips_off"] = func(): remove_all_chips(player, g)
	if g.is_weapon() and not g.applied().is_empty():
		e.merge(reacts_link(player, g.applied()[0][0]))
	if not eq.is_equipped(g):
		e["compare"] = gear_delta(player, g)
		e["compare_lines"] = ShopCompare.real_changes(player.progress, player.form, g, worn)
	e.merge(extra, true)
	# A long blocker ("needs Slash tech 150 (you have 0)") would squeeze the name off the row:
	# the row says LOCKED and the card spells it out.
	var tag: String = e.get("tag", "")
	if tag.begins_with("needs "):
		e["tag"] = "LOCKED"
		e["desc"] = "Locked: %s." % tag + ("\n\n" + String(e.desc) if e.desc != "" else "")
	return e


## Step 597: the card's Reactions key, for something that applies `kind`: {} if that reacts with nothing.
static func reacts_link(player: PlayerController, kind: int) -> Dictionary:
	if Reactions.partners(kind).is_empty():
		return {}
	return {"on_reacts": func(menu: MenuScreen): Compendium.open_status(menu, player.progress, kind)}


static func chip_reacts(player: PlayerController, c: ChipDef) -> Dictionary:
	return reacts_link(player, Tuning.ELEMENT_STATUS.get(c.element, Enums.Status.NONE)) if c != null and c.family == ChipDef.Family.ELEMENT else {}


# --- Sort headers (step 361) ------------------------------------------------------------

## A heading over a group of rows (MenuScreen "header"): the cursor steps over it. The name and the count
## say what the group is; the icon (and rarity pips) back up the colour.
static func header_row(name: String, count: int, icon: String, color: Color = UiStyle.AQUA, pips: int = 0) -> Dictionary:
	return {"header": true, "disabled": true, "text": name, "tag": str(count), "icon": icon, "color": color, "pips": pips, "desc": ""}


## Step 377: a row's tag with how many of `items` are NEW in front ("2 NEW  ·  7 / 60"), or as it was.
static func new_tag(items: Array, tag: String) -> String:
	var n := Inventory.new_count(items)
	return "%d NEW  ·  %s" % [n, tag] if n > 0 else tag


## The same on a row whose name needs the room: the slot's name gives way to `short` while anything is new.
static func short_new_tag(items: Array, tag: String, short: String) -> String:
	var n := Inventory.new_count(items)
	if n == 0:
		return tag
	return "%d NEW" % n + (" · " + short if short != "" else "")


## BagSort.groups as one flat list: each group's header row (a Dictionary), then its GearItems.
static func with_headers(items: Array) -> Array:
	var out: Array = []
	for gr in BagSort.groups(items):
		if gr.rarity >= 0:
			out.append(header_row(gr.name, gr.items.size(), "bag", UiStyle.rarity_color(gr.rarity), gr.rarity + 1))
		else:
			out.append(header_row(gr.name, gr.items.size(), gear_icon(gr.items[0]) if BagSort.mode() == BagSort.Mode.TYPE else "bag"))
		out.append_array(gr.items)
	return out


## The same for chips: header rows, then ChipDefs.
static func chips_with_headers(chips: Array) -> Array:
	var out: Array = []
	var by_grade := BagSort.chips_by_grade()
	for gr in BagSort.chip_groups(chips, by_grade):
		out.append(header_row(gr.name, gr.items.size(), "chip", UiStyle.AQUA, gr.items[0].grade + 1 if by_grade else 0))
		out.append_array(gr.items)
	return out


# --- Bag & equipment ------------------------------------------------------------------

## `scene` (optional) is the map, for the save entries; it needs autosave() and new_game().
## Step 688: the pages drawn as the Bag (MenuScreen "paper": the number of columns).
const PAPER := {"paper": 2}
const PAPER_LIST := {"paper": 1}
const PAPER_FORGE := {"paper": 1, "slots": false}   ## step 689: your creature and one panel
const PAPER_PAUSE := {"paper": 1, "slots": false, "stats": true}   ## step 690
const PAPER_MODES := {"paper": 1, "slots": false}
const PAPER_QUESTS := {"paper": 1, "slots": false, "who": &"keeper_shard", "who_name": "The Shardkeeper"}


static func open_bag(menu: MenuScreen, player: PlayerController, scene: Node = null) -> void:
	menu.hero = player
	menu.footer = footer_for(player)
	menu.open("Menu", func(): return _bag_root(menu, player, scene))
	menu.dress(PAPER_PAUSE, false)


## Step 458: someone tells you something, a page at a time, with their portrait beside it. `done` runs once the last page is
## answered; closing early leaves it to be told again.
static func talk(menu: MenuScreen, who: String, model: StringName, beat: Dictionary, done: Callable) -> void:
	var at := [0]
	menu.hero = null
	menu.footer = Callable()
	menu.speaker = model
	menu.open(who, func():
		var last: bool = at[0] >= beat.pages.size() - 1
		return [{"text": beat.reply if last else "Go on", "title": who, "icon": "shard", "desc": beat.pages[at[0]],
			"action": func():
				if last:
					menu.close()
					done.call()
				else:
					at[0] += 1
					menu.refresh()}])


## Steps 458 and 476: the story so far. The step you are on leads, then a row a step under each chapter you have opened, newest first.
static func quest_page(p: PlayerProgress) -> Array:
	var rows: Array = []
	var on := QuestLog.chapter(p)
	var open := range(QuestLog.CHAPTERS.size()).filter(func(c): return QuestLog.is_open(p, c))
	open.reverse()
	if on >= 0:   # the chapter you are in comes first, whichever it is
		open.erase(on)
		open.push_front(on)
	for c: int in open:
		if open.size() > 1:
			rows.append(header_row(QuestLog.CHAPTERS[c].title, QuestLog.CHAPTERS[c].steps.size(), "book"))
		rows.append_array(_chapter_rows(p, c))
		rows.append_array(_ordeal_rows(p, c))
	if not p.jobs.is_empty():   # step 467: what the camp's board has asked of you, to read anywhere
		rows.append(header_row("Jobs", p.jobs.size(), "map"))
		for j in p.jobs:
			rows.append(_job_row(p, j, "Collect the pay at the job board in camp."))
	return rows


## Step 571: a chapter's Ordeal, from the moment its scout has pointed you up the track. Never the goal line: nobody has to do it.
static func _ordeal_rows(p: PlayerProgress, c: int) -> Array:
	var rows: Array = []
	for o in Ordeals.LIST:
		if o.chapter != c or not QuestLog.is_past(p, 1 if c == 0 else 0, c) and not Ordeals.won(p, o.id):
			continue
		if Ordeals.won(p, o.id):
			rows.append({"text": "Ordeal: %s" % o.name, "icon": "book", "tag": "DONE", "tag_color": UiStyle.DIM,
				"desc": "You won it, and your keystones are open." + ("" if Ordeals.won(p, o.id, true) else " On Hard and up a harder version waits, for one more ascendancy point.")})
		else:
			rows.append({"text": "Ordeal: %s" % o.name, "icon": "map", "tag": "ANY TIME", "tag_color": UiStyle.AQUA,
				"desc": "It stands %s. %s Winning any one Ordeal opens the keystones of your passive trees and pays an ascendancy point; losing costs nothing." % [o.where, o.how]})
	return rows


static func _chapter_rows(p: PlayerProgress, c: int) -> Array:
	var rows: Array = []
	var now := QuestLog.step_in(p, c)
	var ahead := 0
	for i in QuestLog.CHAPTERS[c].steps.size():
		var s: Array = QuestLog.CHAPTERS[c].steps[i]
		if s == now:
			rows.push_front({"text": s[1], "icon": "map", "tag": "ANY TIME" if s[0] in QuestLog.ERRANDS and QuestLog.chapter(p) != c else "NOW",   # step 550
				"tag_color": UiStyle.AQUA, "desc": s[2]})
		elif QuestLog.is_past(p, i, c):
			rows.append({"text": s[1], "icon": "book", "tag": "DONE", "tag_color": UiStyle.DIM, "desc": s[3]})
		else:
			ahead += 1
	if ahead > 0:
		rows.append({"text": "? ? ?", "icon": "lock", "tag": "%d ahead" % ahead, "disabled": true, "desc": "The rest of the story."})
	return rows


# --- The trophy plinth (step 470) -----------------------------------------------------------

static func open_trophies(menu: MenuScreen, player: PlayerController, plinth: TrophyPlinth, saved: Callable) -> void:
	menu.hero = null
	menu.footer = footer_for(player)
	menu.open("Trophies", func(): return _trophies_page(menu, player.progress, plinth, saved),
		"%d of %d bosses beaten." % [Trophies.count(player.progress), Trophies.BOSSES.size()])


static func _trophies_page(menu: MenuScreen, p: PlayerProgress, plinth: TrophyPlinth, saved: Callable) -> Array:
	var rows: Array = []
	for id: StringName in Trophies.BOSSES:
		if not Trophies.beaten(p, id):
			continue
		var on := Trophies.shown(p) == id
		rows.append({"text": Trophies.BOSSES[id], "icon": "enemy", "tag": "SHOWN" if on else "SHOW", "tag_color": UiStyle.AQUA if on else UiStyle.DIM,
			"desc": "Beaten once." if int(p.kills.get(id, 0)) <= 1 else "Beaten %d times." % int(p.kills[id]),
			"action": func():
				p.trophy = id
				if is_instance_valid(plinth):
					plinth.refresh(p)
				saved.call()
				menu.flash("%s stands on the plinth." % Trophies.BOSSES[id])})
	var left := Trophies.BOSSES.size() - rows.size()
	if left > 0:
		rows.append({"text": "? ? ?", "icon": "lock", "tag": "%d to beat" % left, "disabled": true, "desc": "Bosses you haven't beaten yet."})
	return rows


# --- The job board (step 467) ---------------------------------------------------------------

static func open_jobs(menu: MenuScreen, player: PlayerController, board: JobBoard, saved: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	Sim.reseed(rng)
	menu.hero = null
	menu.footer = footer_for(player)
	menu.open("Job board", func(): return _jobs_page(menu, player.progress, board, saved, rng),
		"Small jobs, paid on the spot. Collect one and the next goes up.")


static func _job_row(p: PlayerProgress, j: Dictionary, hint: String) -> Dictionary:
	var r := Jobs.read(j.id)
	var done := Jobs.is_done(p, j)
	return {"text": r.title, "icon": "map", "tag": "DONE" if done else "%d / %d" % [Jobs.done_so_far(p, j), r.need],
		"tag_color": UiStyle.AQUA if done else UiStyle.DIM, "subtitle": "Pays %d shards" % j.pay,
		"desc": "%s\n\n%s" % [r.desc, hint]}


static func _jobs_page(menu: MenuScreen, p: PlayerProgress, board: JobBoard, saved: Callable, rng: RandomNumberGenerator) -> Array:
	var rows: Array = []
	for i in p.jobs.size():
		var j: Dictionary = p.jobs[i]
		var done := Jobs.is_done(p, j)
		var hint := "Select to collect." if done else ("Select to swap it for another." if p.job_swaps > 0
			else "Clear a dungeon to swap a job you don't like.")
		var row := _job_row(p, j, hint)
		if done:
			row.tag = "COLLECT"
		row["action"] = func():
			if Jobs.is_done(p, j):
				menu.flash("Paid: %s." % Jobs.collect(p, i, rng))
				saved.call()
			elif Jobs.swap(p, i, rng):
				menu.flash("Swapped. Clear a dungeon to swap again.")
				saved.call()
			else:
				menu.flash("Nothing else to ask of you yet." if p.job_swaps > 0 else "Clear a dungeon to swap a job.")
			if is_instance_valid(board):
				board.refresh(p)
		rows.append(row)
	if rows.is_empty():
		rows.append({"text": "Nothing pinned up", "icon": "lock", "disabled": true, "desc": "Come back once you have met more of what is out there."})
	var left := Jobs.CHEST_EVERY - int(p.kills.get(Jobs.DONE, 0)) % Jobs.CHEST_EVERY
	rows.append({"text": "Targeted chest", "icon": "bag", "tag": "in %d" % left if left > 1 else "NEXT JOB", "disabled": true,
		"desc": "Every fifth job also pays a targeted chest, opened at the Forge."})
	return rows


## Step 354 (playtest 4 M1, GDD 16 Pause menu): the first page is short. Equipment (everything about your
## build) comes first so the cursor lands there; the rest is the book, the controls and the save rows.
static func _bag_root(menu: MenuScreen, player: PlayerController, scene: Node = null) -> Array:
	var p := player.progress
	var out: Array = []
	var wagering: bool = scene != null and scene.has_method("in_wager") and scene.in_wager()
	if scene != null and scene.has_method("in_ordeal") and scene.in_ordeal():   # step 571: nor may you mend from the bag
		out.append({"text": "Equipment", "icon": "lock", "tag": "LOCKED", "disabled": true,
			"desc": "Your gear is locked until the Ordeal is over. Favourite weapons still swap with their key."})
	elif wagering:   # step 397 (GDD 23): the build you walked in with is the one you wager with
		out.append({"text": "Equipment", "icon": "lock", "tag": "LOCKED", "disabled": true,
			"desc": "Your gear is locked for the whole wager. Favourite weapons still swap with their key."})
	else:
		out.append({"id": "equipment", "text": "Equipment", "icon": "bag", "subtitle": "Level %d  ·  %s" % [p.level, player.form.display_name],
			"tag": new_tag(p.inventory.gear, "%d / %d" % [p.inventory.gear.size(), p.inventory.capacity]),
			"desc": "Your weapon, armor, relics, spells, chips, quick slots, stats and trees, and everything in the bag.",
			"action": func(): menu.push("Equipment", func(): return equipment_page(menu, player, scene), "", false, Callable(), PAPER_LIST)})
	out.append({"text": "Resume", "icon": "back", "desc": "Close the menu and carry on.", "action": func(): menu.close()})
	if p.challenge != null:   # step 545
		out.append(ChallengePages.pause_row(menu, p, scene))
	var step := QuestLog.current(p)   # step 458
	out.append({"text": "Quest log", "icon": "map", "tag": "" if not step.is_empty() else "DONE", "subtitle": step[1] if not step.is_empty() else "",
		"desc": "The story so far, and what to do next.",
		"action": func(): menu.push(QuestLog.page_title(p), func(): return quest_page(p), "", false, Callable(), PAPER_QUESTS)})
	out.append({"id": "compendium", "text": "Compendium", "icon": "book", "desc": "A book of every stat, rule, status, modifier, weapon and enemy you have met, with the real formulas and worked examples from your own numbers.",
		"action": func(): Compendium.push(menu, p)})
	out.append({"text": "Options", "icon": "controls", "desc": "Sound, display, camera, colours, the loot filter and your controls. Nothing here ends a run.",
		"action": func(): open_options(menu)})
	var opening: bool = scene != null and scene.has_method("in_dell") and scene.in_dell()
	if opening:   # step 455
		out.append({"text": "Skip the opening", "icon": "quit", "desc": "Goes straight to the camp, with the same first armor you would have won on the way.",
			"action": func(): menu.ask("Skip the opening?", "You arrive in camp with your first core and board on.", "Yes, go to the camp", "No, keep playing",
				func(): scene.opening.skip())})
	if scene and scene.has_method("in_fault") and scene.in_fault():   # step 401: the way out from deep inside
		out.append({"text": "Leave the Fault", "icon": "quit", "desc": "Ends the run and goes back to camp. Your key keeps its tier.",
			"action": func():
				menu.close()
				scene.ask_leave_fault(player)})
	if scene and scene.has_method("in_ordeal") and scene.in_ordeal():   # step 571
		out.append({"text": "Leave the Ordeal", "icon": "quit", "desc": "Ends this try and puts you back at its door, just as you went in. It costs nothing.",
			"action": func():
				menu.close()
				scene.leave_ordeal()})
	if scene and scene.has_method("in_deep") and scene.in_deep():   # step 404
		out.append({"text": "Leave the Deep", "icon": "quit", "desc": "Ends the trip and goes back to camp. You keep half the deepglass you gathered on it, or all of it once the lampstead is held.",
			"action": func():
				menu.close()
				scene.ask_leave_deep(player)})
	if scene:
		out.append({"text": "Controls", "icon": "controls", "desc": controls_text(), "rich": true})
		out.append({"text": "Save game", "icon": "save",
			"disabled": opening,
			"desc": "The game saves by itself when you reach the camp." if opening else "Saves your creature, gear, shards and records. (The game also saves by itself in camp and at shrines.) A run in progress isn't saved: loading starts you in camp.",
			"action": func(): menu.flash("Saved." if scene.autosave() else "Couldn't save.")})
		out.append({"text": "Quit to title", "icon": "quit", "desc": "Goes back to the title screen. Nothing is saved until you reach the camp, so the opening starts again." if opening
				else "Saves and goes back to the title screen. A dungeon run in progress ends: next time you start in camp." if not wagering
				else "Saves and goes back to the title screen. Between waves your pot is paid out; during a wave it is lost.",
			"action": func():
				menu.close()
				scene.quit_to_title()})
	if scene and p.challenge == null:
		out.append({"text": "New game...", "icon": "new", "danger": true, "desc": "Erase the save and start over as a fresh Cindrel.",
			"action": func(): menu.push("Start over?", func(): return [
				{"text": "No, keep my save", "icon": "back", "desc": "", "action": func(): menu.back()},
				{"text": "Yes, erase everything", "icon": "new", "danger": true, "desc": "This can't be undone.", "action": func():
					menu.close()
					scene.new_game()},
			], "Your save will be erased.")})
	return out


## Menu > Options (step 376, tabs from step 691): the title screen's options (OptionRows) in OptionsView.
## Left / right changes a value, Select steps it; either applies and saves at once.
static func open_options(menu: MenuScreen) -> void:
	var at := {"tab": 0}
	var go := func(i: int):
		at.tab = i
		menu.go_to_row(0)
		if menu._view is OptionsView:   # picked from a binding page: this view was made with the old tab
			menu._view.show_tab(i)
	_push_options(menu, "Options", func(): return options_page(menu, at.tab), at, go)
	menu._stack[-1]["go"] = go


static func _push_options(menu: MenuScreen, title: String, build: Callable, at: Dictionary, to_tab: Callable) -> void:
	var view := func(entries: Array, focus: int) -> Control:
		var v := OptionsView.new(OptionsView.PAUSE, entries, focus, at.tab)
		v.changed.connect(func(): menu.refresh())
		v.tabbed.connect(to_tab)
		return v
	menu.push(title, build, "", true, view, {"full": UiStyle.AQUA, "bare": true})


## The rows of one tab of Options (-1: every option, and Controls as a button).
static func options_page(menu: MenuScreen, tab: int = -1) -> Array:
	if tab == OptionsView.TAB_CONTROLS:
		return controls_page(menu)
	var out: Array = OptionsView.tab_options(tab).map(func(e): return OptionsView.option_row(e))
	if tab < 0:
		out.append({"text": "Controls", "desc": "Rebind the keyboard, mouse and gamepad.",
			"action": func(): menu.push("Controls", func(): return controls_page(menu))})
	return out


static func controls_page(menu: MenuScreen) -> Array:
	return OptionsView.control_rows(func(_id: String, heading: String, kind: String, extra: bool):
		var from: Dictionary = menu._stack[-1]
		_push_options(menu, heading.capitalize(), func(): return binds_page(menu, kind, extra), {"tab": OptionsView.TAB_CONTROLS},
			func(i: int):
				menu.back()
				if from.has("go"):
					from.go.call(i)))


static func binds_page(menu: MenuScreen, kind: String, extra: bool) -> Array:
	# The row waiting for input, kept on the menu so the rebuilt page can say so.
	var waiting := func() -> String: return menu.get_meta("capture", "") if menu.is_capturing() else ""
	var begin := func(act: String, k: String):
		var id := act + "|" + k
		menu.set_meta("capture", id)
		Sfx.ui("ui_confirm", -6.0)
		menu.capture(func(event: InputEvent) -> bool:
			var done := OptionRows.capture_input(id, event)
			return done == OptionRows.Capture.CANCELLED or done == OptionRows.Capture.BOUND)
	return OptionsView.bind_rows(kind, extra, waiting, begin)


## Menu > Equipment: what you wear and every page about your build (step 354).
static func equipment_page(menu: MenuScreen, player: PlayerController, scene: Node = null) -> Array:
	var p := player.progress
	var eq := p.equipment
	var out: Array = []
	var tline := StatHelp.tech_line(p.tech, eq.weapon.weapon.type)
	var held := gear_entry(player, eq.weapon, {"text": eq.weapon.row_name(), "tag": short_new_tag(p.inventory.weapons(), "WEAPON", ""), "equipped": false,
		"subtitle": tline, "action": func(): menu.push("Choose a weapon", func(): return _weapon_page(player, menu), "", false, Callable(), PAPER)})
	held.sections.append({"title": "Tech", "lines": [StatHelp.what("TECH")], "last": true})
	out.append(held)
	for slot in [ArmorDef.Slot.CORE, ArmorDef.Slot.BOARD]:
		var worn: GearItem = eq.core if slot == ArmorDef.Slot.CORE else eq.board
		var label: String = SLOT_NAMES[1 + slot]
		var go := func(): menu.push("Choose an %s" % label, func(): return _armor_page(player, slot), "", false, Callable(), PAPER)
		var slot_tag := short_new_tag(p.inventory.armor(slot), label.to_upper(), "CORE" if slot == ArmorDef.Slot.CORE else "BOARD")
		if worn:
			out.append(gear_entry(player, worn, {"id": ["core", "board"][slot], "tag": slot_tag, "equipped": false, "action": go}))
		else:
			out.append({"id": ["core", "board"][slot], "text": "(nothing worn)", "desc": "Nothing worn. Pick one from your bag.", "tag": slot_tag,
				"icon": "core" if slot == ArmorDef.Slot.CORE else "board", "action": go})
	var off1: bool = player.relic != null and not player.relic.active_for(player.weapon)   # a word besides the colour
	out.append({"text": ("(inactive) " if off1 else "") + player.relic.display_name if player.relic else "(no relic)",
		"tag": "RELIC 1 · INACTIVE" if off1 else "RELIC 1", "icon": "relic",
		"color": UiStyle.GOLD, "desc": _relic_desc(player, player.relic) if player.relic else "Reshapes the %s weapon in hand. You choose; each weapon remembers its own." % Enums.WEAPON_TYPE_NAMES[player.weapon.type],
		"action": func(): menu.push("Relic 1: %s weapons" % Enums.WEAPON_TYPE_NAMES[player.weapon.type], func(): return _relic_page(player))})
	var open2 := RelicDef.slot2_open(player.progress)
	out.append({"text": (player.relic2.display_name if player.relic2 else "(no relic)") if open2 else "Locked", "tag": "RELIC 2",
		"icon": "relic" if open2 else "lock", "color": UiStyle.GOLD,
		"desc": _relic_desc(player, player.relic2) if player.relic2 else ("Works with any weapon. Shared by all of them." if open2 else RelicDef.SLOT2_HINT),
		"disabled": not open2,
		"action": func(): menu.push("Relic 2: any weapon", func(): return _relic2_page(player))})
	out.append({"text": "Spells", "icon": "spell", "tag": " / ".join(player.caster.slots.map(func(s): return s.display_name)),
		"desc": "Pick the spell for each of your 2 slots; each has its own button. Spells worn gear grants show here while it is worn; taking the gear off puts a form spell back.",
		"action": func(): menu.push("Spells", func(): return _spell_page(menu, player))})
	out.append({"text": "Socket chips", "icon": "chip", "desc": "Put chips into the slots of your gear. Taking a chip out is free.",
		"action": func(): menu.push("Socket chips: choose a piece", func(): return _chip_piece_page(menu, player))})
	out.append({"text": "Quick slots", "icon": "quick", "desc": "Choose which disks sit on keys 1-4 (D-pad down + %s on a pad)." % PlayerInput.pad_text("B"),
		"action": func(): menu.push("Quick slots", func(): return _quick_page(menu, player))})
	out.append({"text": "Loadouts", "icon": "bag", "tag": "%d / %d" % [Loadouts.filled_count(p), Loadouts.SLOTS],
		"desc": "Save what you wear (weapon, armor, relics and spells) and put it all back on at once. Chips stay in their gear.",
		"action": func(): menu.push("Loadouts", func(): return _loadouts_page(menu, player))})
	out.append({"text": "Coat", "icon": "relic", "tag": Coats.ALL[Coats.worn(p)][0], "subtitle": "%d of %d earned" % [Coats.owned_count(p), Coats.ALL.size()],
		"desc": "The colour of your fur. Looks only. Goals and the job board pay in coats.",
		"action": func(): menu.push("Coats", func(): return coats_page(menu, player, p))})
	out.append({"text": "Stats", "icon": "stats", "desc": _stats_text(player), "rich": true,
		"subtitle": "Level %d  ·  %s" % [p.level, player.form.display_name],
		"action": func(): menu.push("Stats: what each number does", func(): return _stats_page(player))})
	out.append({"text": "Everything in the bag", "icon": "bag", "tag": new_tag(p.inventory.gear, "%d / %d" % [p.inventory.gear.size(), p.inventory.capacity]),
		"desc": "Look through all your weapons and armor.",
		"action": func(): menu.push("Bag", func(): return _bag_list(menu, player, scene), "", false, Callable(), PAPER)})
	var parts := Materials.count(p, Materials.PARTS)
	out.append({"text": "Materials", "icon": "parts", "tag": "%d Parts" % parts, "color": UiStyle.AQUA,
		"desc": "Everything you upgrade with: how much you have, what it is for and where more comes from. None of it takes bag space.",
		"action": func(): menu.push("Materials", func(): return _materials_page(menu, player), "", false, Callable(), PAPER)})
	out.append({"text": "Mark to sell or dismantle", "icon": "bag", "tag": "BULK",
		"desc": "Mark many bag items, then sell or dismantle them all with one confirm. Equipped and locked items can't be marked.",
		"action": func():
			_marks.clear()
			menu.push("Mark to sell or dismantle", func(): return _mark_page(menu, player))})
	out.append({"text": "Loot filter", "icon": "bag", "tag": LootFilter.summary(),
		"desc": "Rules for the gear you find: dismantle it as you pick it up, or give it a colour of your own on the ground, by weapon type, core or board, rarity, grade, chip slots and bonuses. Never relics, Primes, chips, keys or quest items.",
		"action": func(): menu.push("Loot filter", func(): return LootFilterPage.root(menu, player))})
	out.append({"text": "Passive trees", "icon": "stats", "tag": "VIEW · %d shards" % Shardkeeper.total(p), "tag_color": UiStyle.AQUA,
		"desc": "Look at the trees you have bought into and what each node does. %s" % TREES_AT_CAMP,
		"action": func(): menu.push("Passive trees", func(): return _trees_view_page(menu, player))})
	out.append({"text": "Element trees", "icon": "stats", "tag": "VIEW · %d cores" % ElementTreesPage.total_cores(p), "tag_color": UiStyle.AQUA,
		"desc": "Look at the five element trees and the nodes you own. %s" % TREES_AT_CAMP,
		"action": func(): menu.push("Element trees", func(): return _element_trees_view_page(menu, player))})
	return out


## Step 468 (GDD 21 G3): the coats, worn on the spot (the figure beside the list changes too).
static func coats_page(menu: MenuScreen, player: PlayerController, p: PlayerProgress) -> Array:
	return Coats.ALL.keys().map(func(id: StringName) -> Dictionary:
		var c: Array = Coats.ALL[id]
		var how := Coats.how(p, id)
		if not Coats.owns(p, id):
			return {"text": c[0] if how != "" else "? ? ?", "icon": "lock", "tag": "LOCKED", "disabled": true,
				"desc": how if how != "" else "It comes with a goal you haven't met yet."}
		var on: bool = Coats.worn(p) == id
		return {"text": c[0], "icon": "relic", "color": c[1], "tag": "WORN" if on else "WEAR", "tag_color": UiStyle.AQUA if on else UiStyle.DIM,
			"desc": "%s\n\n%s" % [c[3], how],
			"action": func():
				player.wear_coat(id)
				menu.flash("You are wearing %s." % c[0])})


const TREES_AT_CAMP := "Nodes are bought, given up and respecced at the Shardkeeper in camp."


## Step 354: a tree page from the pause menu only reads. Every row keeps its look (OWNED, prices, LOCKED) and
## card, loses its action, and the card says where to buy. The map's Respec / List view buttons go.
static func _view_only(rows: Array) -> Array:
	var out: Array = []
	for e in rows:
		if str(e.get("map_kind", "")) == TreeMap.BUTTON or String(e.get("text", "")).begins_with("Respec"):
			continue
		var r: Dictionary = e.duplicate()
		r.erase("action")
		r.erase("buy")
		r["disabled"] = true
		var said := String(r.get("desc", ""))
		r["desc"] = ((said.split("\n\nSelect to")[0] if not said.begins_with("Select to") else "") + "\n\n" + TREES_AT_CAMP).strip_edges()
		out.append(r)
	return out


static func _trees_view_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	for e in _trees_page(menu, player):
		if not e.has("action"):
			continue   # the respec stone count and ascendancy rows belong to the camp page
		var r: Dictionary = e.duplicate()
		var tree: PassiveTree = null
		for t in PassiveTrees.trees_for(player.progress):
			if t.display_name == r.text:
				tree = t
		if tree == null:
			continue
		r["action"] = func(): menu.push(tree.display_name, func(): return _view_only(_tree_map_entries(menu, player, tree)), "", true,
			_tree_view(player, tree, true), {"slim": true})
		out.append(r)
	if out.is_empty():
		out.append({"text": "(no trees yet)", "icon": "lock", "desc": TREES_AT_CAMP})
	return out


static func _element_trees_view_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var rows := ElementTreesPage.list_page(menu, player)   # one row per element, in ElementTrees.ORDER
	for i in ElementTrees.ORDER.size():
		var tree := ElementTrees.tree(ElementTrees.ORDER[i])
		var r: Dictionary = rows[i].duplicate()
		r["action"] = func(): menu.push(tree.display_name, func(): return _view_only(ElementTreesPage.map_entries(menu, player, tree)), "", true,
			_tree_view(player, tree, true), {"slim": true})
		out.append(r)
	return out


# --- Loadouts (step 382) ----------------------------------------------------------------

## What the loadout's row and card show: its pieces, and your stats' change if you wear it now.
static func _loadout_card(player: PlayerController, i: int) -> Dictionary:
	var p := player.progress
	var lo: Dictionary = Loadouts.get_slot(p, i)
	var what := Loadouts.plan(player, lo)
	var lines: Array[String] = []
	for s in 3:
		var n := Loadouts.piece_name(p, lo, s)
		var g = lo.gear[s]
		var why := ""
		if n != "" and (g == null or not p.inventory.gear.has(g)):
			why = "  (gone)"
		elif n != "" and Equipment.blocker(g, p) != "":
			why = "  (%s)" % Equipment.blocker(g, p)
		lines.append("%s: %s%s" % [Loadouts.GEAR_LABELS[s], n if n != "" else "nothing", why])
	for n in [1, 2]:
		var id: StringName = lo["relic" if n == 1 else "relic2"]
		lines.append("Relic %d: %s" % [n, Loadouts.relic_name(id) if id != &"" else "none"])
	lines.append("Spells: %s" % ", ".join(lo.spells.map(func(id): return Loadouts.spell_name(id))))
	var sections: Array = [{"title": "Wears", "lines": lines}]
	if not what.skipped.is_empty():
		sections.append({"title": "Would be skipped", "lines": what.skipped})
	var form := player.form.stats_at(p.level)
	var tree := PassiveTree.stat_pct(p)
	var after: Equipment = what.gear
	var a := after.total_stats(form, tree)
	var b := p.equipment.total_stats(form, tree)
	var cmp := {"ATK": after.weapon.shown_atk() - p.equipment.weapon.shown_atk()}
	for st in Enums.Stat.values():
		cmp[GearItem.STAT_SHORT[st]] = a.get_stat(st) - b.get_stat(st)
	var weapon = lo.gear[0]
	return {"icon": gear_icon(weapon) if weapon else "bag", "sections": sections, "compare": cmp, "desc": ""}


static func _loadouts_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	for i in Loadouts.SLOTS:
		var title := "Loadout %d" % (i + 1)
		if Loadouts.get_slot(player.progress, i) == null:
			out.append({"text": title, "icon": "bag", "tag": "EMPTY", "desc": "Select to save what you wear now.",
				"action": func():
					Loadouts.store(player, i)
					menu.flash("Saved what you wear as loadout %d." % (i + 1))})
			continue
		var e := _loadout_card(player, i)
		e.merge({"text": title, "tag": "SAVED",
			"action": func(): menu.push(title, func(): return _loadout_page(menu, player, i))})
		if Loadouts.is_worn(player, i):
			e["badge"] = "WORN"
		out.append(e)
	return out


static func _loadout_page(menu: MenuScreen, player: PlayerController, i: int) -> Array:
	var wear := _loadout_card(player, i)
	wear.merge({"text": "Wear it", "action": func():
		var skipped := Loadouts.apply(player, i)
		menu.flash("Loadout %d on.%s" % [i + 1, "" if skipped.is_empty() else " Skipped: %s." % ", ".join(skipped)])})
	if Loadouts.is_worn(player, i):
		wear["badge"] = "WORN"
	var over := _loadout_card(player, i)
	over.merge({"text": "Save what you wear now over it", "icon": "upgrade",
		"action": func():
			menu.ask("Overwrite loadout %d?" % (i + 1), "What it holds now is replaced by what you wear.", "Yes, overwrite it", "No, keep it", func():
				Loadouts.store(player, i)
				menu.flash("Saved what you wear as loadout %d." % (i + 1)))})
	over.erase("compare")
	return [wear, over]


static func _weapon_page(player: PlayerController, menu: MenuScreen = null) -> Array:
	var out: Array = []
	for g in with_headers(player.progress.inventory.weapons()):
		if g is Dictionary:
			out.append(g)
			continue
		var why := Equipment.blocker(g, player.progress)
		var slot := WeaponFavourites.slot_of(player.progress, g)
		var extra := {"on_sort": BagSort.cycle, "sort_name": BagSort.mode_name(), "tag": why, "tag_color": UiStyle.loss(), "disabled": why != "",
			"action": func(): if g != player.weapon_item: player.equip_weapon(g),
			"on_fav": func(): toggle_favourite(player, g),
			"on_perks": func(): menu.push("%s: mastery" % g.base_name(), func(): return _mastery_page(menu, player, g))}
		if slot >= 0:   # the number is the slot the swap key cycles in (text, not just colour)
			extra["badge"] = ("EQUIPPED  ·  " if g == player.weapon_item else "") + "FAV %d" % (slot + 1)
		out.append(gear_entry(player, g, extra))
	return out


## Marks or clears a favourite weapon slot and says what happened (C2).
static func toggle_favourite(player: PlayerController, g: GearItem) -> void:
	var r := WeaponFavourites.toggle(player.progress, g)
	if r == -2:
		player.notify.emit("All four favourite slots are taken: clear one first (F)")
	elif r == -1:
		player.notify.emit("%s removed from favourites" % g.display_name())
	else:
		player.notify.emit("%s is favourite %d" % [g.display_name(), r + 1])


static func _armor_page(player: PlayerController, slot: ArmorDef.Slot) -> Array:
	var out: Array = []
	var eq := player.progress.equipment
	for g in with_headers(player.progress.inventory.armor(slot)):
		if g is Dictionary:
			out.append(g)
			continue
		var why := Equipment.blocker(g, player.progress)
		out.append(gear_entry(player, g, {"on_sort": BagSort.cycle, "sort_name": BagSort.mode_name(), "tag": why, "tag_color": UiStyle.loss(),
			"desc": "Select again to take it off." if eq.is_equipped(g) else "",
			"disabled": why != "", "action": func(): player.toggle_armor(g)}))
	if out.is_empty():
		out.append({"text": "(nothing for this slot yet)", "icon": "lock", "desc": "Armor drops from enemies, or try your luck at the Armory."})
	return out


static func _relic_desc(player: PlayerController, r: RelicDef) -> String:
	if r == null:
		return ""
	if r.slot == 2:
		return "Any weapon: %s" % r.description
	var state := "active" if r.active_for(player.weapon) else "inactive with your %s weapon" % Enums.WEAPON_TYPE_NAMES[player.weapon.type]
	return "%s weapons (%s): %s\n(%s)" % [r.types_text(), r.families_text(), r.description, state]


## Step 155 (Builds B8): the spell picker. One row per spell on offer; choosing it fills the slot.
static func _spell_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var granted := player.progress.equipment.granted_spells()
	for slot in 2:
		var cur: SpellDef = player.caster.slots[slot] if slot < player.caster.slots.size() else null
		out.append({"text": "Slot %d: %s" % [slot + 1, cur.display_name if cur else "(empty)"], "icon": "spell",
			"desc": "Choose the spell for slot %d. %s casts it." % [slot + 1, PlayerInput.prompt(PlayerInput.SPELL_ACTIONS[slot])],
			"action": func(): menu.push("Slot %d spell" % (slot + 1), func(): return _spell_pick_page(menu, player, slot))})
	out.append({"text": "Granted by gear: %s" % (", ".join(granted.map(func(id): return SliceContent.spell(id).display_name)) if not granted.is_empty() else "none"),
		"icon": "spell", "desc": "Sage boards, other armor you find or buy, and some relics grant a spell while worn.", "disabled": true})
	var learned := SliceContent.LEARNED_SPELLS.filter(func(id): return SpellGrants.known(player.progress).has(id))
	out.append({"text": "Learned: %d of %d" % [learned.size(), SliceContent.LEARNED_SPELLS.size()], "icon": "spell", "disabled": true,
		"desc": "The first clear of each region's main dungeon teaches you two spells for good, in every form. Pick a slot to see them all."})
	return out


static func _spell_pick_page(menu: MenuScreen, player: PlayerController, slot: int) -> Array:
	var out: Array = []
	for id in player.spell_pool():
		var s := SliceContent.spell(id)
		var from := ["FORM", "One of your form's spells."] if player.form.spells.has(id) \
			else ["KNOWN", "Yours for good, in every form."] if SpellGrants.known(player.progress).has(id) else ["GEAR", "Granted by your worn gear."]
		out.append({"text": s.display_name, "icon": "spell", "tag": from[0],
			"subtitle": "%d MP" % roundi(player.caster.cost(s)), "desc": "%s\n%s" % [_spell_line(s, player), from[1]],
			"equipped": slot < player.caster.slots.size() and player.caster.slots[slot].id == id,
			"action": func():
				player.pick_spell(slot, id)
				menu.back()})
		out[-1].merge(reacts_link(player, _spell_status(s, player)))
	var locked := SliceContent.LEARNED_SPELLS.filter(func(id): return not player.spell_pool().has(id))
	if not locked.is_empty():
		out.append(header_row("Not learned yet", locked.size(), "lock"))
	for id in locked:
		var s := SliceContent.spell(id)
		out.append({"text": s.display_name, "icon": "spell", "disabled": true, "tag": "LOCKED", "subtitle": "%d MP" % roundi(player.caster.cost(s)),
			"desc": "%s\nTo learn: clear %s." % [_spell_line(s, player), SpellGrants.taught_by(id)]})
	return out


static func _spell_line(s: SpellDef, player: PlayerController) -> String:
	var line := "%s spell, power ×%.1f." % [Enums.Element.keys()[s.element].capitalize(), s.mult]
	if s.blurb != "":
		line = s.blurb
	elif s.shape == SpellDef.Shape.HEAL:
		line = "Heals you and takes a stack off each debuff."
	# Step 561: the status it leaves (a tree may swap it).
	var st := _spell_status(s, player)
	return line if Reactions.partners(st).is_empty() else "%s\nApplies %s." % [line, Reactions.applies_text(st, s.status_chance)]


static func _spell_status(s: SpellDef, player: PlayerController) -> int:
	return player.build.spell_status(s.status) if player.build != null else int(s.status)


## Slot 1: the relics for the weapon in hand (chosen by hand, remembered by the weapon); other types' are not offered.
static func _relic_page(player: PlayerController) -> Array:
	var out: Array = []
	player.refresh_relics()
	var t := player.weapon.type
	out.append({"text": "No relic", "icon": "relic", "equipped": player.relic == null,
		"desc": "Leave the slot empty for this weapon.", "action": func(): player.set_relic(null)})
	var mine := RelicDef.usable(player.relics, t)
	if not mine.is_empty():
		out.append(header_row("%s relics" % Enums.WEAPON_TYPE_NAMES[t], mine.size(), "relic", UiStyle.GOLD))
	for r in mine:
		out.append({"text": r.display_name, "desc": _relic_desc(player, r), "icon": "relic", "color": UiStyle.GOLD,
			"equipped": player.relic != null and r.id == player.relic.id, "subtitle": "%s relic" % Enums.WEAPON_TYPE_NAMES[t],
			"action": func(): player.set_relic(r)})
	# Rewards not won yet: listed with how to get them (a word, not just a grey-out).
	var locked := RelicDef.usable(SliceContent.relics(), t).filter(func(r): return not player.relics.any(func(o): return o.id == r.id))
	if not locked.is_empty():
		out.append(header_row("Locked", locked.size(), "lock"))
	for r in locked:
		out.append({"text": r.display_name, "icon": "relic", "disabled": true, "tag": "LOCKED",
			"subtitle": "%s relic" % Enums.WEAPON_TYPE_NAMES[t],
			"desc": "%s\nTo unlock: %s" % [r.description, r.unlock_text()]})
	return out


## Slot 2: universal trigger relics; locked until the first Leviathan clear.
static func _relic2_page(player: PlayerController) -> Array:
	var out: Array = []
	player.refresh_relics()
	if not RelicDef.slot2_open(player.progress):
		out.append({"text": "Slot locked", "icon": "lock", "disabled": true, "tag": "LOCKED", "desc": RelicDef.SLOT2_HINT})
		return out
	out.append({"text": "No relic", "icon": "relic", "equipped": player.relic2 == null,
		"desc": "Leave the slot empty.", "action": func(): player.set_relic2(null)})
	var mine := RelicDef.universal(player.relics)
	if not mine.is_empty():
		out.append(header_row("Any weapon relics", mine.size(), "relic", UiStyle.GOLD))
	for r in mine:
		out.append({"text": r.display_name, "desc": _relic_desc(player, r), "icon": "relic", "color": UiStyle.GOLD,
			"equipped": player.relic2 != null and r.id == player.relic2.id, "subtitle": "any weapon",
			"action": func(): player.set_relic2(r)})
	var locked := RelicDef.universal(SliceContent.relics()).filter(func(r): return not player.relics.any(func(o): return o.id == r.id))
	if not locked.is_empty():
		out.append(header_row("Locked", locked.size(), "lock"))
	for r in locked:
		out.append({"text": r.display_name, "icon": "relic", "disabled": true, "tag": "LOCKED", "subtitle": "any weapon",
			"desc": "%s\nTo unlock: %s" % [r.description, r.unlock_text()]})
	return out


## One entry per number, each with its one-line "what it does" (StatHelp) on highlight.
static func _stats_page(player: PlayerController) -> Array:
	var s := player.stats
	var eqp := player.progress.equipment
	var out: Array = []
	var add := func(key: String, value: String, icon: String = "stats"):
		out.append({"text": "%s   %s" % [key, value], "icon": icon, "subtitle": key, "desc": StatHelp.what(key)})
	add.call("ATK", "%d" % roundi(player.weapon_item.shown_atk()))
	for st in Enums.Stat.values():
		add.call(GearItem.STAT_SHORT[st], "%d" % roundi(s.get_stat(st)))
	add.call("CRIT", "%d%% x%.1f" % [roundi((player.weapon.crit_chance + eqp.crit_bonus()) * 100),
		player.weapon.crit_mult + PrimeUpgrade.crit_dmg_bonus(player.weapon_item)])
	add.call("LEECH", "%d%%" % roundi(eqp.leech() * 100))
	add.call("DODGE", "%d%%" % roundi(player.dodge_chance() * 100))   # step 241: weapon + tree
	if player.weapon.stun_chance > 0.0:
		add.call("STUN", "%d%% (%.1f s)" % [roundi(player.weapon.stun_chance * 100), player.weapon.stun_time])
	var res: Array[String] = []
	for e in range(1, s.resistances.size()):
		res.append("%s %+d" % [ChipDef.ELEMENT_NAMES[e], roundi(s.resistances[e])])
	add.call("RES", "see card")
	out[-1]["desc"] = StatHelp.what("RES") + "\n\n" + "   ".join(res)
	add.call("TECH", StatHelp.tech_line(player.progress.tech, player.weapon.type))
	return out


## Your numbers as a BBCode table: each stat, its value, and how much of it your gear gives.
static func _stats_text(player: PlayerController) -> String:
	var s := player.stats
	var gear := player.progress.equipment.stat_bonus()
	var dim := UiStyle.hex(UiStyle.FAINT)
	var out := "[table=3]"
	for st in Enums.Stat.values():
		var g := gear.get_stat(st)
		out += "[cell][color=#%s]%s[/color]   [/cell][cell][b]%d[/b]   [/cell][cell]%s[/cell]" % [dim, GearItem.STAT_SHORT[st],
			roundi(s.get_stat(st)), "" if absf(g) < 0.5 else "[color=#%s]gear %+d[/color]" % [UiStyle.hex(UiStyle.AQUA), roundi(g)]]
	out += "[/table]\n"
	var eqp := player.progress.equipment
	var shares: Array[String] = []
	for st in Enums.Stat.values():
		var sp := eqp.stat_pct().get_stat(st)
		if sp >= 0.0005:
			shares.append("%s +%d%%" % [GearItem.STAT_SHORT[st], roundi(sp * 100)])
	if eqp.power() > 0.0:
		shares.append("DMG +%d%%" % roundi(eqp.power() * 100))
	if eqp.focus() > 0.0:
		shares.append("SPELL +%d%%" % roundi(eqp.focus() * 100))
	if eqp.haste() > 0.0:
		shares.append("HASTE +%d%%" % roundi(eqp.haste() * 100))
	if not shares.is_empty():
		out += "[color=#%s]GEAR SHARES[/color]  %s\n" % [dim, "   ".join(shares)]
	var res: Array[String] = []
	for e in range(1, s.resistances.size()):
		res.append("%s %s" % [ChipDef.ELEMENT_NAMES[e], UiStyle.delta_bb(s.resistances[e])])
	out += "[color=#%s]RESISTANCES[/color]\n%s\n" % [dim, "   ".join(res)]
	out += "[color=#%s]CRIT[/color] %d%% ×%.1f    [color=#%s]LEECH[/color] %d%%" % [dim,
		roundi((player.weapon.crit_chance + player.progress.equipment.crit_bonus()) * 100),
		player.weapon.crit_mult + PrimeUpgrade.crit_dmg_bonus(player.weapon_item), dim,
		roundi(player.progress.equipment.leech() * 100)]
	out += "\n[color=#%s]TECH[/color] %s" % [dim, Hud.tech_line(player.progress.tech, player.weapon.type)]
	return out


## Every control, as a BBCode table (the bag's Controls page and the HUD's H overlay).
## `columns` 2 sets the rows in two side-by-side halves (step 387: the HUD's overlay with bigger text).
static func controls_text(columns: int = 1) -> String:
	var rows := []
	for r in PlayerInput.LABELS:
		if r[0] in ["disk1", "disk2", "disk3", "disk4", "left", "right", "up", "down"]:
			continue
		rows.append([r[1], PlayerInput.describe(r[0], "key"), PlayerInput.describe(r[0], "pad")])
	rows.insert(0, ["Move", "WASD / arrows", "Left stick"])
	rows.insert(rows.size() - 2, ["Turn camera (smooth)", "-", "Right stick"])
	rows.append(["Mark favourite weapon (weapons page)", "F", PlayerInput.pad_text("L3")])
	rows.append(["Pick disk slot", ", ".join(["disk1", "disk2", "disk3", "disk4"].map(func(a): return PlayerInput.describe(a, "key"))), "-"])
	rows.append(["This list", "H" if not PlayerInput.in_use("key", PlayerInput.key_spec(KEY_H)) else "Bag: Controls", "Bag: Controls"])
	rows.append(["Change any of these", "Menu or title: Options > Controls", ""])
	var dim := UiStyle.hex(UiStyle.FAINT)
	var head := "[cell][color=#%s]ACTION    [/color][/cell][cell][color=#%s]KEYBOARD    [/color][/cell][cell][color=#%s]PAD[/color][/cell]" % [dim, dim, dim]
	var half := ceili(rows.size() / float(columns))
	var out := "[table=%d]" % (3 * columns)
	for c in columns:
		out += head
	for i in half:
		for c in columns:
			var at := i + c * half
			var r: Array = rows[at] if at < rows.size() else ["", "", ""]
			var gap := "        " if c < columns - 1 else ""
			out += "[cell]%s    [/cell][cell][b]%s[/b]    [/cell][cell]%s%s[/cell]" % [r[0], r[1], r[2], gap]
	return out + "[/table]"


static func _bag_list(menu: MenuScreen, player: PlayerController, scene: Node = null) -> Array:
	var out: Array = []
	for g in with_headers(player.progress.inventory.gear):
		if g is Dictionary:
			out.append(g)
			continue
		out.append(gear_entry(player, g, {"on_sort": BagSort.cycle, "sort_name": BagSort.mode_name(),
			"action": func(): menu.push(g.full_name(), func(): return _bag_item_page(menu, player, g, scene))}))
	return out


# --- Mark mode (step 194) ---------------------------------------------------------------

static var _marks := BulkMark.new()
## Step 371: after marking an item the cursor moves to the next markable row (tap down a column) when on;
## off, it stays on the row you marked. Lasts the session.
static var mark_moves_down := false


## The bag with a mark per item. Select toggles a mark; rows at the top mark a whole rarity, show the
## payout and run Sell / Dismantle on every marked item behind one confirm. A marked row reads "[X]"
## and carries a MARKED badge (text, not just colour); equipped and locked rows say why they can't be marked.
## Step 371 (playtest 4 M3): the rows above the items never come and go as marks change (they grey out
## instead), so a mark keeps the cursor on the same row and the list where it was scrolled.
static func _mark_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var items: Array = p.inventory.gear
	var out: Array = []
	# Drop marks on items that left the bag.
	_marks.marked = _marks.marked.filter(func(g): return p.inventory.gear.has(g))
	var n: int = _marks.marked.size()
	var sell_n: int = _marks.sellable(p).size()
	var dis_n: int = _marks.dismantlable(p).size()
	var dis_text := _marks.dismantle_text(p)
	var pick := PlayerInput.prompt_text("ENTER", "A")
	out.append({"text": "%d marked" % n if n > 0 else "Nothing marked", "icon": "bag", "tag_color": UiStyle.GOLD,
		"tag": "%d gold or %d Parts" % [_marks.sell_gold(p), _marks.dismantle_preview(p).parts] if n > 0 else "",
		"desc": "Press %s on an item to mark or unmark it.\n\nSell: %d items for %d gold.\nDismantle: %d weapons for %s." % [pick, sell_n, _marks.sell_gold(p), dis_n, dis_text],
		"disabled": true})
	out.append({"text": "After marking: %s" % ("move down" if mark_moves_down else "stay"), "icon": "bag",
		"tag": "MOVE DOWN" if mark_moves_down else "STAY", "tag_color": UiStyle.AQUA,
		"desc": "Where the cursor goes when you mark or unmark an item. Stay keeps it on that item; move down steps to the next item you can mark, so you can tap %s down a column." % pick,
		"action": func(): mark_moves_down = not mark_moves_down})
	out.append({"text": "Unmark all", "icon": "lock", "tag": ("%d" % n) if n > 0 else "", "disabled": n == 0,
		"desc": "Unmarks all %d marked item%s. Nothing is sold or dismantled." % [n, "" if n == 1 else "s"] if n > 0 else "Nothing is marked.",
		"action": func():
			_marks.clear()
			menu.flash("Unmarked %d item%s." % [n, "" if n == 1 else "s"])})
	var chips := _marks.chips_back(_marks.sellable(p))
	out.append({"text": "Sell %d marked" % sell_n, "icon": "bag", "tag": "%d gold" % _marks.sell_gold(p), "tag_color": UiStyle.GOLD, "disabled": sell_n == 0,
		"desc": ("Sells every marked item for %d gold.%s" % [_marks.sell_gold(p), (" %d chips return to your bag." % chips) if chips > 0 else ""]) if sell_n > 0 else "Mark items to sell them here.",
		"action": func(): _ask_bulk(menu, true, p)})
	out.append({"text": "Dismantle %d marked" % dis_n, "icon": "parts", "tag": "weapons", "tag_color": UiStyle.AQUA, "disabled": dis_n == 0,
		"desc": ("Dismantles every marked weapon for %s. Armor and shop-bought gear stay. Each has a %d%% chance of 1-2 bonus disks." % [dis_text, roundi(Tuning.DISMANTLE_DISK_CHANCE * 100)]) if dis_n > 0 else "Mark weapons to dismantle them here. Armor and shop-bought gear can't be dismantled.",
		"action": func(): _ask_bulk(menu, false, p)})
	# One row per rarity in the bag, there whether or not anything is left to mark, so the rows don't shift.
	for r in UiStyle.RARITY_NAMES.size():
		if not items.any(func(g): return g.rarity == r):
			continue
		var avail := items.filter(func(g): return g.rarity == r and BulkMark.mark_blocker(p, g) == "" and not _marks.is_marked(g)).size()
		out.append({"text": "Mark all %s" % UiStyle.RARITY_NAMES[r], "icon": "bag", "color": UiStyle.rarity_color(r), "pips": r + 1,
			"tag": "+%d" % avail if avail > 0 else ("ALL MARKED" if _marks.marked.any(func(g): return g.rarity == r) else "NONE TO MARK"), "disabled": avail == 0,
			"desc": ("Marks the %d %s item%s here that aren't equipped or locked." % [avail, UiStyle.RARITY_NAMES[r], "" if avail == 1 else "s"]) if avail > 0
				else "Every %s item you can mark is marked (equipped and locked ones can't be)." % UiStyle.RARITY_NAMES[r],
			"action": func():
				var added := _marks.mark_rarity(p, items, r)
				menu.flash("Marked %d. %s" % [added, _marks.summary(p)])})
	for g in with_headers(items):
		if g is Dictionary:
			out.append(g)
			continue
		var why := BulkMark.mark_blocker(p, g)
		var on := _marks.is_marked(g)
		var e := gear_entry(player, g, {"text": ("[X] " if on else "[  ] ") + g.row_name(), "tag": why.to_upper() if why != "" else ("%d gold" % g.sell_price() + (" · %d Parts" % Dismantle.gains(g).parts if Dismantle.blocker(p, g) == "" else "")),
			"tag_color": UiStyle.loss() if why != "" else UiStyle.GOLD, "disabled": why != "",
			"on_sort": BagSort.cycle, "sort_name": BagSort.mode_name()})
		e.erase("compare")
		var held := Loadouts.badge(p, g)
		if on:
			e["badge"] = "MARKED" if held == "" else "MARKED  ·  " + held
		elif held != "" and not player.progress.equipment.is_equipped(g):
			e["badge"] = held
		e["action"] = func():
			if _marks.toggle(p, g):
				menu.flash("%s %s. %s" % ["Marked" if _marks.is_marked(g) else "Unmarked", g.full_name(), _marks.summary(p)])
				if mark_moves_down:
					menu.focus_next_actionable()
		out.append(e)
	if items.is_empty():
		out.append({"text": "(nothing in the bag)", "icon": "lock", "desc": "Your bag has no gear."})
	return out


## One question for the whole mark list. Items equipped or locked since marking are skipped.
static func _ask_bulk(menu: MenuScreen, sell: bool, p: PlayerProgress) -> void:
	var list: Array = _marks.sellable(p) if sell else _marks.dismantlable(p)
	var risky: int = 0 if sell else _marks.risky_count(p)
	var title := ("Sell %d items?" if sell else "Dismantle %d weapons?") % list.size()
	var body: String
	if sell:
		body = "You get %d gold." % _marks.sell_gold(p)
	else:
		body = "You get %s." % _marks.dismantle_text(p)
	var chips := _marks.chips_back(list)
	if chips > 0:
		body += " %d chips return to your bag." % chips
	var kept := list.filter(func(g): return Loadouts.badge(p, g) != "").size()
	if kept > 0:
		body += " %d of them %s in a loadout." % [kept, "is" if kept == 1 else "are"]
	if risky > 0:
		body += " %d of them %s high grade, high rarity or Prime: they are gone for good." % [risky, "is" if risky == 1 else "are"]
	menu.ask(title, body, "Yes, sell them" if sell else "Yes, dismantle them", "No, keep them", func():
		if sell:
			var r := _marks.sell_all(p)
			menu.flash("Sold %d items for %d gold.%s" % [r.count, r.gold, " Skipped %d." % r.skipped if r.skipped > 0 else ""])
		else:
			var r := _marks.dismantle_all(p)
			menu.flash("Dismantled %d weapons: %s.%s" % [r.count, Dismantle.text(r), " Skipped %d." % r.skipped if r.skipped > 0 else ""]))


## Step 706: every material you have met, by where it is spent: what it does, where more comes from, and what is next.
static func _materials_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var p := player.progress
	var at := ""
	for e in Materials.all(p):
		if not e.met:
			continue
		if e.group != at:
			at = e.group
			var g: String = at
			out.append(header_row("Spent at " + at if at != "The Lantern Deep" else at, Materials.all(p).filter(func(x): return x.met and x.group == g).size(), "material"))
		out.append(_material_row(menu, player, e))
	return out


static func _material_row(menu: MenuScreen, player: PlayerController, e: Dictionary) -> Dictionary:
	var lines := ["It %s." % e.use if not e.has("kinds") else "They %s." % e.use, "More from: %s." % e.from]
	if e.get("next", "") != "":
		lines.append("Next: %s." % e.next)
	# Step 707: a whole line each, with the source on it, so the page answers "where from" without choosing a row.
	var row := {"text": "%s  ×%d" % [e.name, e.n], "tag": String(e.from), "tag_color": UiStyle.DIM, "icon": Materials.icon(e.id), "color": UiStyle.AQUA if int(e.n) > 0 else UiStyle.DIM,
		"span": true, "desc": "\n\n".join(lines)}
	if e.has("kinds"):
		var kinds: Array = e.kinds
		row["action"] = func(): menu.push(e.name, func(): return kinds.map(func(k): return _material_row(menu, player, k)))
	return row


## Step 154: the mastery picker. One row per perk (per slot when the weapon has two): its tech gate,
## whether it is active, and the text. Picking one for a slot swaps it out of the other slot.
static func _mastery_page(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var tech := player.progress.tech.get_tech(g.weapon.type)
	var act := g.active_mastery(tech)
	var out: Array = []
	for s in g.mastery.size():
		for i in WeaponPerks.mastery(g.weapon.family).size():
			var id: StringName = WeaponPerks.mastery(g.weapon.family)[i]
			var open := tech >= WeaponPerks.unlock_tech(i)
			var tag := "ACTIVE" if (act.size() > s and act[s] == id) else ("" if open else "needs %d tech" % WeaponPerks.unlock_tech(i))
			out.append({"text": ("Slot %d: " % (s + 1) if g.mastery.size() > 1 else "") + WeaponPerks.display_name(id),
				"icon": "upgrade" if open else "lock", "tag": tag, "tag_color": UiStyle.GOLD if tag == "ACTIVE" else UiStyle.loss(),
				"disabled": not open, "desc": WeaponPerks.describe(id) + ("" if open else "\n\nUnlocks at %d %s tech (you have %d)." % [WeaponPerks.unlock_tech(i), Enums.WEAPON_TYPE_NAMES[g.weapon.type], floori(tech)]),
				"action": func():
					if g.pick_mastery(s, id, tech):
						player.recompute_stats()
						menu.flash("%s is active." % WeaponPerks.display_name(id))
						menu.refresh()})
	return out


## One bag item: Lock, Dismantle (weapons; shows what it would give) and Destroy (shop-bought gear). Each asks first.
static func _bag_item_page(menu: MenuScreen, player: PlayerController, g: GearItem, _scene: Node = null) -> Array:
	var p := player.progress
	var why := Dismantle.blocker(p, g)
	var gain := ""
	if g.is_weapon():
		gain = Dismantle.text(Dismantle.gains(g))
	var out: Array = []
	var d := gear_entry(player, g)
	d.erase("compare")
	out.append(d)
	out.append({"text": "Unlock" if g.locked else "Lock", "icon": "lock", "tag": "LOCKED" if g.locked else "",
		"desc": "A locked item can't be sold, dismantled or destroyed. Use it to keep a favourite safe.",
		"action": func():
			g.locked = not g.locked
			menu.flash("%s is now %s." % [g.full_name(), "locked" if g.locked else "unlocked"])})
	if g.is_weapon():
		out.append({"text": "Mastery perks", "icon": "upgrade", "tag": "%d slot%s" % [g.mastery.size(), "" if g.mastery.size() == 1 else "s"],
			"desc": "Pick which unlocked perk is active on this weapon. Perks unlock as your %s tech rises." % Enums.WEAPON_TYPE_NAMES[g.weapon.type],
			"action": func(): menu.push("%s: mastery" % g.base_name(), func(): return _mastery_page(menu, player, g))})
		var disk_note := " Each dismantle has a %d%% chance to also give 1-2 disks." % roundi(Tuning.DISMANTLE_DISK_CHANCE * 100)
		out.append({"text": "Dismantle", "icon": "upgrade", "tag": why.to_upper() if why != "" else gain, "tag_color": UiStyle.loss() if why != "" else UiStyle.GOLD,
			"disabled": why != "",
			"desc": "Break it down for %s. The weapon is destroyed; chips in it go back to the bag.%s%s" % [gain, disk_note,
				"\n\nThis is a strong weapon: you will be asked twice." if Dismantle.needs_warning(g) else ""],
			"action": func(): _ask_dismantle(menu, player, g)})
	if g.bought:
		var dwhy := Dismantle.destroy_blocker(p, g)
		out.append({"text": "Destroy", "icon": "none", "danger": true, "tag": dwhy.to_upper(), "tag_color": UiStyle.loss(),
			"disabled": dwhy != "",
			"desc": "Shop-bought gear can't be dismantled. Destroy it to clear the slot: you get nothing back, but its chips return to the bag.",
			"action": func(): _ask_destroy(menu, player, g)})
	return out


static func _sentences(parts: Array) -> String:
	return " ".join(parts.filter(func(s): return s != ""))


static func _ask_destroy(menu: MenuScreen, player: PlayerController, g: GearItem) -> void:
	var chips := Shop.chips_line(g)
	menu.ask("Destroy %s?" % g.full_name(), _sentences(["You get nothing back.", chips, Loadouts.note(player.progress, g)]), "Yes, destroy it", "No, keep it", func():
		var ok := Dismantle.destroy(player.progress, g)
		menu.back()   # the item is gone: back from its page to the list, cursor kept
		menu.flash("Destroyed %s." % g.full_name() if ok else "Can't destroy that."))


static func _ask_dismantle(menu: MenuScreen, player: PlayerController, g: GearItem) -> void:
	var gain := Dismantle.text(Dismantle.gains(g))
	var finish := func():
		var r := Dismantle.dismantle(player.progress, g)
		if not r.is_empty():
			menu.back()   # the item is gone: back from its page to the list, cursor kept
		if r.is_empty():
			menu.flash("Can't dismantle that.")
		else:
			var disks := ""
			if not r.disks.is_empty():
				disks = " Bonus: " + ", ".join(r.disks.map(func(id): return SliceContent.disk(id).display_name)) + "."
			menu.flash("Dismantled %s: %s.%s" % [g.full_name(), Dismantle.text(r), disks])
	var first := func():
		if Dismantle.needs_warning(g):
			menu.ask("Really dismantle %s?" % g.full_name(),
				"This is a %s%s weapon. It will be destroyed for good." % [UiStyle.RARITY_NAMES[g.rarity], " Prime" if g.prime else ""],
				"Yes, destroy it", "No, keep it", finish)
		else:
			finish.call()
	var chips := Shop.chips_line(g)
	menu.ask("Dismantle %s?" % g.full_name(), _sentences(["You get %s (and a %d%% chance of 1-2 disks)." % [gain, roundi(Tuning.DISMANTLE_DISK_CHANCE * 100)], chips, Loadouts.note(player.progress, g)]), "Yes, dismantle", "No, keep it", first)


# --- Chips ------------------------------------------------------------------------------

static func _chip_piece_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var eq := player.progress.equipment
	var worn: Array = eq.pieces()
	var rows: Array = [header_row("Worn", worn.size(), "bag")]
	rows.append_array(worn)
	rows.append_array(with_headers(player.progress.inventory.gear.filter(func(g): return not worn.has(g) and g.chip_slots > 0)))
	for g in rows:
		if g is Dictionary:
			out.append(g)
			continue
		var used: int = g.chips.filter(func(c): return c != null).size()
		var e := gear_entry(player, g, {"tag": "%d / %d" % [used, g.chip_slots], "disabled": g.chip_slots == 0,
			"on_sort": BagSort.cycle, "sort_name": BagSort.mode_name(),
			"action": func(): if g.chip_slots > 0: menu.push(g.full_name(), func(): return _chip_slot_page(menu, player, g))})
		e.erase("compare")
		out.append(e)
	return out


static func _chip_slot_page(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var out: Array = []
	for i in g.chip_slots:
		var c := g.worn_chip(i)
		var mod: StringName = g.socket_mod(i)
		out.append({"text": c.display_name() if c else "(empty)", "tag": "SLOT %d" % (i + 1) + ("" if mod == &"" else "  ·  " + String(Tuning.SOCKET_MODS[mod].name).to_upper()), "icon": "chip",
			"color": UiStyle.AQUA if c else UiStyle.FAINT, "desc": ChipHelp.socket_note(mod, c) + (ChipHelp.fit_note(g, c) + ChipHelp.tooltip(c) if c else "Empty slot."),
			"action": func(): menu.push("Slot %d of %s" % [i + 1, g.display_name()],
				func(): return _chip_pick_page(menu, player, g, i))})
		out[-1].merge(chip_reacts(player, c))
	var n := g.chip_count()
	out.append({"text": "Remove all chips", "icon": "back", "tag": "%d" % n, "disabled": n == 0,
		"desc": ChipHelp.remove_all_warning(g),
		"action": func(): menu.ask("Remove all chips from %s?" % g.full_name(), ChipHelp.remove_all_warning(g),
			"Yes, remove them", "No, keep them", func():
				remove_all_chips(player, g)
				menu.flash("Chips back in your bag."))})
	return out


## Takes every chip out of a piece and into the bag. Returns how many moved.
static func remove_all_chips(player: PlayerController, g: GearItem) -> int:
	var chips := g.unsocket_all()
	for c in chips:
		player.progress.inventory.add_chip(c)
	player.recompute_stats()
	return chips.size()


static func _chip_pick_page(menu: MenuScreen, player: PlayerController, g: GearItem, slot: int) -> Array:
	var inv := player.progress.inventory
	var out: Array = []
	var mod: StringName = g.socket_mod(slot)   # step 515: each chip is shown as it would work in this socket
	if g.chips[slot]:
		out.append({"text": "Take out %s" % g.chips[slot].display_name(), "icon": "back", "desc": "%s%s\nBack into the bag, free." % [ChipHelp.socket_note(mod, g.chips[slot]), ChipHelp.effect_line(g.worn_chip(slot))],
			"action": func():
				inv.add_chip(g.unsocket(slot))
				player.recompute_stats()
				menu.back()})
	for c in chips_with_headers(inv.chip_ids().map(func(i): return inv.chip_defs[i])):
		if c is Dictionary:
			out.append(c)
			continue
		var id: StringName = c.id()
		var ok: bool = g.can_socket(c, slot)
		out.append({"text": c.display_name(), "tag": ("half here  ·  " if g.chip_fit(c) < 1.0 else "") + "x%d" % inv.chip_count(id) if ok else "weapons only", "icon": "chip",
			"color": UiStyle.AQUA, "pips": c.grade + 1, "desc": ChipHelp.socket_note(mod, c) + ChipHelp.fit_note(g, c) + ChipHelp.tooltip(g.as_worn(c, slot)), "disabled": not ok,
			"on_reacts": chip_reacts(player, c).get("on_reacts"),
			"on_sort": BagSort.cycle_chips, "sort_name": BagSort.chip_mode_name(),
			"action": func():
				if not g.can_socket(c, slot):
					menu.flash("That chip can't go here.")
					return
				var old := g.socket(inv.take_chip(id), slot)
				if old:
					inv.add_chip(old)
				player.recompute_stats()
				menu.back()})
	if out.is_empty():
		out.append({"text": "(no chips in the bag)", "icon": "lock", "desc": "Buy chips at the Chip Shop or find them on enemies."})
	return out


# --- Quick slots ------------------------------------------------------------------------

static func _quick_page(menu: MenuScreen, player: PlayerController) -> Array:
	var inv := player.progress.inventory
	var out: Array = []
	for i in inv.quick_slots.size():
		var id: StringName = inv.quick_slots[i]
		var name: String = "(empty)" if id == &"" else inv.disk_defs[id].display_name
		out.append({"text": name, "tag": ("KEY %d" % (i + 1)) + ("" if id == &"" else "  ·  x%d" % inv.disk_count(id)),
			"icon": "disk" if id == &"" else UiIcon.disk_kind(inv.disk_defs[id]), "color": UiStyle.AQUA if id != &"" else UiStyle.FAINT, "desc": "Choose the disk for this slot.",
			"action": func(): menu.push("Quick slot %d" % (i + 1), func(): return _quick_pick(menu, player, i))})
	return out


static func _quick_pick(menu: MenuScreen, player: PlayerController, slot: int) -> Array:
	var inv := player.progress.inventory
	var out: Array = [{"text": "(empty)", "icon": "back", "desc": "", "action": func():
		inv.set_quick_slot(slot, &"")
		menu.back()}]
	for id in inv.disk_ids():
		var d: DiskDef = inv.disk_defs[id]
		if d.is_thrown() and inv.camp_quick.is_empty():
			continue      # step 409: only of use in the Lantern Deep, where they find their own slots
		out.append({"text": d.display_name, "tag": "x%d" % inv.disk_count(id), "icon": UiIcon.disk_kind(d), "color": UiStyle.AQUA, "desc": d.description,
			"action": func():
				inv.set_quick_slot(slot, id)
				menu.back()})
	return out


# --- Marrow, in the Lantern Deep (step 409, GDD 20) ---------------------------------------------------

const DEEP_WARES := {
	&"lamp": ["Wider lamp", "lamp", "Thicker wick, cleaner glass. The Glimmerwick's safe circle grows."],
	&"ward": ["Hush ward", "st_hush", "A charm of lamp-soot for your collar. The Hush builds on you more slowly."],
	&"pouch": ["Seed pouch", "disk_seed", "A damp pouch for glowseeds. You carry more, and they burn longer."],
	&"belt": ["Cap belt", "disk_cap", "Loops for blast caps. You carry more, and they blow wider and hit harder."],
	&"moss": ["Moss pack", "moss", "A bigger basket for the Glimmerwick's food. Longer trips need it."],
}


static func open_marrow(menu: MenuScreen, player: PlayerController, scene: Node, gift := false) -> void:
	menu.hero = player
	menu.footer = func():
		var p := player.progress
		return [["shard", "%d deepglass" % p.deepglass], ["moss", "%d / %d" % [p.deep_moss, DeepShop.moss_cap(p)]]] + DeepShop.THROWN.map(func(id: StringName) -> Array:
			var d := SliceContent.disk(id)
			return [UiIcon.disk_kind(d), "%d / %d" % [p.inventory.disk_count(id), DeepShop.carry(p, id)]])
	var stock := Tuning.DEEP_STOCK
	menu.open(Marrow.NAME, func(): return _marrow_page(menu, player, scene),
		"\"New, are you? Here: %d glowseeds, %d blast cap. Throw the first for light, the second at trouble.\"" % [
			stock[DeepShop.SEED].gift, stock[DeepShop.CAP].gift] if gift else "\"Glass for a light. Fair trade, down here.\"")


static func _marrow_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var p := player.progress
	var out: Array = []
	for id in DeepShop.UPGRADES:
		var ware: Array = DEEP_WARES[id]
		var why := DeepShop.upgrade_blocker(p, id)
		var next := DeepShop.next_text(p, id)
		var top := Tuning.DEEP_PRICES.size()
		out.append({"text": ware[0], "icon": ware[1], "color": UiStyle.AQUA, "subtitle": "Rank %d of %d" % [DeepShop.rank(p, id), top],
			"tag": "best" if next == "" else "%d deepglass" % DeepShop.price(p, id),
			"tag_color": UiStyle.AQUA if next == "" else (UiStyle.loss() if why != "" else UiStyle.GOLD), "disabled": why != "",
			"desc": "%s\n\nRank %d of %d: %s.%s" % [ware[2], DeepShop.rank(p, id), top, DeepShop.effect_text(p, id),
				"\nNext: %s.%s" % [next, " It %s." % why if why != "" else ""] if next != "" else " It can't be made better."],
			"action": func():
				if DeepShop.buy_upgrade(p, id):
					Sfx.play("lamp_work", player.global_position)
					menu.flash("%s: rank %d. Now it %s." % [ware[0], DeepShop.rank(p, id), _does(DeepShop.effect_text(p, id))])
					scene.deep_bought(true)})
	for id in DeepShop.THROWN:
		var d := SliceContent.disk(id)
		var why := DeepShop.stock_blocker(p, id)
		var cost: int = Tuning.DEEP_STOCK[id].price
		out.append({"text": d.display_name, "icon": UiIcon.disk_kind(d), "color": UiStyle.GOLD,
			"subtitle": "You have %d of %d" % [p.inventory.disk_count(id), DeepShop.carry(p, id)],
			"tag": "full" if why == "can't carry more" else "%d deepglass" % cost,
			"tag_color": UiStyle.AQUA if why == "can't carry more" else (UiStyle.loss() if why != "" else UiStyle.GOLD), "disabled": why != "",
			"desc": "%s.\n\nYou have %d and can carry %d.%s" % [d.description, p.inventory.disk_count(id), DeepShop.carry(p, id),
				" One more %s." % why if why.begins_with("needs") else ""],
			"action": func():
				if DeepShop.buy_stock(p, id):
					menu.flash("Bought a %s. You have %d." % [d.display_name, p.inventory.disk_count(id)])
					scene.deep_bought(false)})
	var short := DeepShop.moss_blocker(p)      # step 413: food for the beetle, and the chart
	out.append({"text": "Glowmoss", "icon": "moss", "color": UiStyle.GOLD, "subtitle": "You have %d of %d" % [p.deep_moss, DeepShop.moss_cap(p)],
		"tag": "full" if short == "can't carry more" else "%d deepglass" % Tuning.DEEP_MOSS.price,
		"tag_color": UiStyle.AQUA if short == "can't carry more" else (UiStyle.loss() if short != "" else UiStyle.GOLD), "disabled": short != "",
		"desc": "What the Glimmerwick eats. Every trip costs some, more the deeper you go.\n\nIt also grows in the sun: %s's blooms, the Spire's chests and its Rare and Elite enemies give it for nothing." % SaltmereFlats.NAME,
		"action": func():
			if DeepShop.buy_moss(p):
				menu.flash("Bought a tuft of glowmoss. You have %d." % p.deep_moss)
				scene.deep_bought(false)})
	out.append({"text": "The Deep Chart", "icon": "map", "tag": "deepest: %d" % p.deep_best if p.deep_best > 0 else "",
		"desc": "Every road Marrow knows of down here. You choose where to go when you set off from camp, or from a lampstead you have just held.",
		"action": func(): push_chart(menu, player, scene, 0, Callable(), true)})
	out.append({"text": "Quick slots", "icon": "quick", "tag": "not in a slot" if DeepShop.unslotted(p) else "",
		"tag_color": UiStyle.loss(),
		"desc": "What you throw is thrown from a quick slot. These choices last while you are down here: in camp your slots are as you left them.",
		"action": func(): menu.push("Quick slots", func(): return _quick_page(menu, player))})
	out.append({"text": "Ask about the Deep", "icon": "book", "desc": "Marrow has been down here a long time.",
		"action": func():
			var d: DeepDungeon = scene.dungeon as DeepDungeon
			if d != null and d.marrow != null:
				menu.flash("\"%s\"" % d.marrow.say())})
	out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
	return out


## "carry 4 glowseeds" is something you do, not the pouch.
static func _does(text: String) -> String:
	if text.begins_with("carry"):
		return "lets you " + text
	return "means " + text if text.begins_with("the ") else text


# --- The Deep Chart (step 413, GDD 20) ------------------------------------------------------------------

## `from`: the cave you have just held (0 from camp). `before`: what must happen first (the Spire's clear). `look`: only a look.
static func open_chart(menu: MenuScreen, player: PlayerController, scene: Node, from := 0, before := Callable()) -> void:
	menu.hero = player
	menu.footer = func():
		var p := player.progress
		return [["moss", "%d / %d glowmoss" % [p.deep_moss, DeepShop.moss_cap(p)]], ["shard", "%d deepglass" % p.deepglass]]
	menu.open("The Deep Chart", func(): return _chart_entries(player, scene, from, before, false), "", true, _chart_view(player, from, false))


static func push_chart(menu: MenuScreen, player: PlayerController, scene: Node, from := 0, before := Callable(), look := false) -> void:
	menu.push("The Deep Chart", func(): return _chart_entries(player, scene, from, before, look), "", true, _chart_view(player, from, look))


static func _chart_view(player: PlayerController, from: int, look: bool) -> Callable:
	return func(entries: Array, at: int) -> Control:
		var p := player.progress
		var v := DeepChartView.new(entries, at, p)
		v.here = from
		v.preview = look
		v.accept_text = "Go on" if from != 0 else "Set off"
		v.title_line = "%d held  ·  deepest %d" % [p.deep_held.size(), p.deep_best]
		return v


## A card for every cave you can make out: those you can set off for first, deepest first.
static func c_kind(chart: Dictionary, id: int) -> StringName:
	return chart[id].kind


static func _chart_entries(player: PlayerController, scene: Node, from: int, before: Callable, look: bool) -> Array:
	var p := player.progress
	var chart := DeepChart.of(p)
	var out: Array = []
	for id: int in chart:
		var st := DeepChart.state(p, id)
		var is_gate: bool = c_kind(chart, id) == DeepChart.SHUT
		if (st == DeepChart.State.DARK and not is_gate) or chart[id].depth > DeepChart.bottom(p):
			continue
		var c: Dictionary = chart[id]
		var why := DeepChart.blocker(p, id, from)
		var lines: Array[String] = [DeepChart.about(c.kind)]
		if st != DeepChart.State.DARK:
			var over := DeepChart.overload(c.depth)
			lines.append(DeepBiome.ABOUT[DeepBiome.at(c.depth, p.deep_seed)])
			lines.append("%s%s" % ["The gate, then the Lode Warden." if is_gate else "%d stops, then the Wickgulper." % DeepMap.stops_at(c.depth) if c.kind == DeepChart.COLOSSUS else "%d stops, then the lampstead." % DeepMap.stops_at(c.depth),
				" Enemies have %d%% more HP and hit %d%% harder than at depth 1." % [roundi((Difficulty.overload_hp_mult(over) - 1.0) * 100.0),
					roundi((Difficulty.overload_dmg_mult(over) - 1.0) * 100.0)] if over > 0 else ""])
			if st >= DeepChart.State.OPEN and not why.begins_with("no road"):
				var steps := 0 if from != 0 else DeepChart.walk(p, id)
				var cost := DeepChart.cost(p, id, from)
				lines.append("Costs %s." % ("nothing: the Glimmerwick has eaten" if cost == 0 else "%d glowmoss%s" % [cost,
					"" if steps == 0 else ", %d of it for the walk through caves you hold" % steps]))
			if why != "":
				lines.append(why.left(1).to_upper() + why.substr(1) + ".")
			elif st == DeepChart.State.HELD:
				lines.append("You have opened the gate and beaten what was behind it. Both are shut again, and it has eaten the lamps." if is_gate
					else "You have held this lampstead, but something has crawled into the hall again and lies in the dark there." if c.kind == DeepChart.COLOSSUS
					else "You have held this lampstead. The cave is as you left it, but the walls have filled again.")
		out.append({"text": DeepChart.title(c.kind), "chart_id": id, "chart_state": st, "icon": "lamp" if st == DeepChart.State.HELD else ("lock" if is_gate and st != DeepChart.State.OPEN else "map"),
			"color": UiStyle.GOLD if st == DeepChart.State.HELD else (UiStyle.AQUA if st == DeepChart.State.OPEN else UiStyle.DIM),
			"subtitle": "Depth %d  ·  %s" % [c.depth, "past the last road" if st == DeepChart.State.DARK else "%s  ·  %s" % [
				DeepBiome.NAMES[DeepBiome.at(c.depth, p.deep_seed)], ["", "farther on", "within reach", "held"][st]]],
			"desc": "\n\n".join(lines), "disabled": look or why != "",
			"action": func(): scene.travel_deep(id, from, before)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka := [DeepChart.blocker(p, a.chart_id, from) == "" and a.chart_state == DeepChart.State.OPEN, a.chart_state == DeepChart.State.OPEN, a.chart_id]
		var kb := [DeepChart.blocker(p, b.chart_id, from) == "" and b.chart_state == DeepChart.State.OPEN, b.chart_state == DeepChart.State.OPEN, b.chart_id]
		for i in 2:
			if ka[i] != kb[i]:
				return ka[i]
		return ka[2] > kb[2])
	return out


# --- Shops ------------------------------------------------------------------------------

## Step 693: who stands behind each counter; a field trader's shop gets the traveller.
const SHOP_KEEPERS := {&"disk_shop": &"keeper_disk", &"chip_shop": &"keeper_chip", &"armory": &"keeper_armory",
	&"arms_dealer": &"keeper_arms", &"curio": &"keeper_curio"}


static func open_shop(menu: MenuScreen, player: PlayerController, shop: Shop) -> void:
	menu.hero = player
	menu.footer = footer_for(player)
	menu.open(shop.display_name, func(): return [
		{"text": "Buy", "icon": "gold", "color": UiStyle.GOLD, "desc": "See what's for sale.",
			"action": func(): menu.push(shop.display_name + ": buy", func(): return _buy_page(menu, player, shop), shop.greeting)},
		{"text": "Sell gear", "icon": "bag", "desc": "Sell weapons and armor you aren't wearing (each shows what it sells for). Chips in them come back to you.",
			"action": func(): menu.push(shop.display_name + ": sell", func(): return _sell_page(menu, player))},
		{"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()},
	], shop.greeting)
	menu.dress({"who": SHOP_KEEPERS.get(shop.id, &"traveler"), "who_name": shop.display_name})


static func _buy_page(menu: MenuScreen, player: PlayerController, shop: Shop, group: String = "") -> Array:
	var out: Array = []
	# A big stock (the Arms Dealer: every family of every weapon type) is split by group first.
	if group == "" and shop.entries.size() > 24:
		var groups: Array = []
		for e in shop.entries:
			var gname: String = e.get("group", "")
			if gname != "" and not groups.has(gname):
				groups.append(gname)
		if groups.size() > 1:
			for gname in groups:
				var n := shop.entries.filter(func(x): return x.get("group", "") == gname).size()
				var arms := Enums.WEAPON_TYPE_NAMES.has(gname)   # the Arms Dealer's groups are weapon types
				out.append({"text": ("%s weapons  (%d)" if arms else "%s  (%d)") % [gname, n],
					"desc": "Your %s tech: %d." % [gname, player.progress.tech.display(Enums.WEAPON_TYPE_NAMES.find(gname))] if arms else "",
					"action": func(): menu.push("%s: %s" % [shop.display_name, gname],
						func(): return _buy_page(menu, player, shop, gname), shop.greeting)})
			return out
	for e in shop.entries:
		if group != "" and e.get("group", "") != group:
			continue
		if e.has("slot") and player.progress.curio_sold.has(e.slot):
			continue   # a Curio Trader piece that's gone
		var poor: bool = player.progress.gold < e.price
		var buy := func():
			var err := Shop.buy(player.progress, e)
			menu.flash("Bought %s." % e.name if err == "" else err)
		if e.get("gamble", false):
			buy = func(): _gamble(menu, player, e)
		if e.type != "gear":
			# Stackable goods ask how many first.
			buy = func():
				if Shop.max_buy(player.progress, e) < 1:
					menu.flash("Not enough gold (%d / %d)" % [player.progress.gold, e.price] if player.progress.gold < e.price else "You hold the most you can.")
				else:
					menu.push("Buy %s" % e.name, func(): return _qty_page(menu, player, e), "How many?")
		var row := {"text": e.name, "desc": e.desc, "tag": "%d gold" % e.price,
			"tag_color": UiStyle.loss() if poor else UiStyle.GOLD, "disabled": poor, "action": buy}
		match e.type:
			"gear":
				var sample: GearItem = e.make.call()
				row.erase("desc")   # the card's sections say it all
				row = gear_entry(player, sample, row)
				row.equipped = false
				row.erase("on_lock")   # a shop sample isn't yours to lock
				row.erase("chips_off")
				row.erase("chips_warn")
				row.compare = gear_delta(player, sample)
				row.compare_lines = ShopCompare.real_changes(player.progress, player.form, sample, worn_for(player, sample))
				if e.get("gamble", false):
					_unrolled(row, sample)
			"disk":
				row.merge({"icon": UiIcon.disk_kind(e.make.call()), "color": UiStyle.AQUA,
					"subtitle": "Disk  ·  you have %d" % player.progress.inventory.disk_count(e.make.call().id)})
			"chip":
				var c: ChipDef = e.make.call()
				row.merge({"icon": "chip", "color": UiStyle.AQUA, "pips": c.grade + 1, "subtitle": "Chip", "desc": ChipHelp.tooltip(c)})
			"material":
				row.merge({"icon": "sapstone", "color": UiStyle.AQUA, "subtitle": "You have %d" % Shop.owned(player.progress, e)})
		out.append(row)
	return out


## Step 731: a shelf row whose rarity is still to be rolled: no rarity colour or pips, and the odds where a real piece shows its roll.
static func _unrolled(row: Dictionary, sample: GearItem) -> void:
	row.merge({"unrolled": true, "color": UiStyle.TEXT, "pips": 0,
		"subtitle": String(row.subtitle).replace(UiStyle.RARITY_NAMES[sample.rarity], "Rarity ?"),
		"compare_label": "A plain Common, compared with what you wear"}, true)
	var secs: Array = row.sections.filter(func(s): return s.title != "Chips 0 / 1" and (s.title != "" or s == row.sections[0]))
	secs.insert(1, {"title": "Rarity: rolls when you buy", "lines": ["  ·  ".join(Shop.odds_lines()),
		"The numbers here are a plain Common's. Every piece rolls a perk and at least one chip slot; never Prime."]})
	row.sections = secs


## Pays for one try at `e` and shows what came of it. `state` is the result page's own {"g"}: with it, the page is already open.
static func _gamble(menu: MenuScreen, player: PlayerController, e: Dictionary, state: Dictionary = {}) -> void:
	var err := Shop.buy(player.progress, e)
	if err != "":
		menu.flash(err)
		return
	var g: GearItem = e.got
	g.is_new = true   # a surprise, like a drop
	if g.rarity > Enums.Rarity.COMMON:
		menu.play_forge(Enums.RARITY_NAMES[g.rarity].to_lower())
		Sfx.ui("chest", -12.0 + 3.0 * g.rarity)
	menu.flash("%s: %s!" % [UiStyle.RARITY_NAMES[g.rarity], g.base_name()])
	if state.is_empty():
		var fresh := {"g": g}
		menu.push("Bought: %s" % e.name, func(): return _gamble_page(menu, player, e, fresh))
	else:
		state.g = g
		menu.refresh()


## What a try gave: every row carries its card, so you can keep trying with the last piece in view. It is in the bag already.
static func _gamble_page(menu: MenuScreen, player: PlayerController, e: Dictionary, state: Dictionary) -> Array:
	var p := player.progress
	var g: GearItem = state.g
	var here := p.inventory.gear.has(g)   # false once sold
	var on := func(row: Dictionary) -> Dictionary:   # the piece's card under another row's name
		if not here:
			return row
		row["title"] = g.full_name()
		var card := gear_entry(player, g, row)
		card.pips = 0
		if not row.has("color"):
			card.color = UiStyle.TEXT
		return card
	var why := "BAG FULL" if p.inventory.is_full() else ("NOT ENOUGH GOLD" if p.gold < e.price else "")
	var out: Array = []
	if here:
		out.append(gear_entry(player, g, {"text": g.base_name(), "title": g.full_name(), "tag": UiStyle.RARITY_NAMES[g.rarity].to_upper(), "tag_color": UiStyle.rarity_color(g.rarity)}))
	out.append(on.call({"text": "Try again", "icon": "gold", "tag": why if why != "" else "%d gold" % e.price,
		"tag_color": UiStyle.loss() if why != "" else UiStyle.GOLD, "disabled": why != "",
		"desc": "Another %s. What you have stays in your bag." % e.name, "action": func(): _gamble(menu, player, e, state)}))
	if here:
		if not p.equipment.is_equipped(g):
			var cant := Equipment.blocker(g, p)
			out.append(on.call({"text": "Put it on", "icon": gear_icon(g), "tag": cant, "tag_color": UiStyle.loss(), "disabled": cant != "",
				"action": func():
					if g.is_weapon():
						player.equip_weapon(g)
					else:
						player.toggle_armor(g)
					menu.flash("%s is on." % g.base_name())}))
		var stuck := Shop.sell_blocker(p, g)
		var sell := func():
			menu.flash("Sold for %d gold." % Shop.sell(p, g))
			menu.refresh()
		out.append(on.call({"text": "Sell it back", "icon": "bag", "tag": stuck.to_upper() if stuck != "" else "%d gold" % g.sell_price(),
			"tag_color": UiStyle.loss() if stuck != "" else UiStyle.GOLD, "disabled": stuck != "",
			"action": sell if g.rarity < Enums.Rarity.EPIC and Shop.chips_returned(g) == 0 else func():
				menu.ask("Sell %s?" % g.base_name(), _sentences(["You get %d gold." % g.sell_price(), Shop.chips_line(g)]), "Yes, sell", "No, keep it", sell)}))
	out.append({"text": "Back to the shelves", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## The quantity picker for a stackable good: left / right is +-1, LB / RB (PgUp / PgDn) is +-10.
## The count lives in `_qty` per entry so a refresh keeps it.
static var _qty := {}


static func _qty_page(menu: MenuScreen, player: PlayerController, e: Dictionary) -> Array:
	var mx := Shop.max_buy(player.progress, e)
	var q := ShopCompare.clamp_qty(_qty.get(e.name, 1), mx)
	_qty[e.name] = q
	var total: int = q * e.price
	return [{"text": "Buy %d for %d gold" % [q, total], "icon": "gold", "color": UiStyle.GOLD,
		"subtitle": "You have %d  ·  most you can buy %d" % [Shop.owned(player.progress, e), mx],
		"desc": "%s\n\n◀ ▶ change by 1, %s by 10. %d gold each." % [e.desc, PlayerInput.prompt_text("PgUp PgDn", "LB RB"), e.price],
		"tag": "x%d" % q,
		"on_adjust": func(step: int):
			_qty[e.name] = ShopCompare.clamp_qty(q + step, mx),
		"action": func():
			var err := Shop.buy(player.progress, e, q)
			_qty.erase(e.name)
			menu.back()
			menu.flash("Bought %d %s." % [q, e.name] if err == "" else err)}]


static func _sell_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var p := player.progress
	for g in with_headers(p.inventory.gear):
		if g is Dictionary:
			out.append(g)
			continue
		var why := Shop.sell_blocker(p, g)
		var e := gear_entry(player, g, {"on_sort": BagSort.cycle, "sort_name": BagSort.mode_name(), "tag": why.to_upper() if why != "" else "%d gold" % g.sell_price(),
			"tag_color": UiStyle.loss() if why != "" else UiStyle.GOLD, "disabled": why != ""})
		e.erase("compare")
		if why != "":
			e["desc"] = "Equipped: %s before you can sell it." % why.to_lower()
		var sell := func():
			var gold := Shop.sell(p, g)
			menu.flash("Sold %s for %d gold." % [g.full_name(), gold] if gold > 0 else "Can't sell that.")
		var chips := Shop.chips_line(g)
		var held := Loadouts.note(p, g)
		if held != "" and not p.equipment.is_equipped(g):
			e["badge"] = Loadouts.badge(p, g)
		# Gear with chips in it, or in a loadout (step 382), asks first, so neither is a surprise.
		e["action"] = sell if chips == "" and held == "" else func():
				menu.ask("Sell %s?" % g.full_name(), _sentences(["You get %d gold." % g.sell_price(), chips, held]), "Yes, sell", "No, keep it", sell)
		out.append(e)
	if out.is_empty():
		out.append({"text": "(nothing to sell)", "icon": "lock", "desc": "Your bag has no gear."})
	return out


# --- Shardkeeper ------------------------------------------------------------------------

static func open_shardkeeper(menu: MenuScreen, player: PlayerController, scene: Node = null) -> void:
	menu.hero = player
	menu.footer = footer_for(player)
	var p := player.progress
	menu.open("Shardkeeper", func(): return [
		{"text": "Passive trees", "icon": "stats", "tag": "%d shards" % Shardkeeper.total(p), "tag_color": UiStyle.AQUA,
			"desc": "One tree for each form you have been. Spend shards on nodes next to ones you own; every node you own makes the next one dearer. Earlier forms' trees stay active.",
			"action": func(): menu.push("Passive trees", func(): return _trees_page(menu, player))},
		{"text": "Element trees", "icon": "stats", "tag": "%d cores" % ElementTreesPage.total_cores(p), "tag_color": UiStyle.AQUA,
			"desc": "Five trees of big, loud effects, bought with shards and Aether Cores. One is your primary and goes all the way; a second stops at its first tier.",
			"action": func(): menu.push("Element trees", func(): return ElementTreesPage.list_page(menu, player))},
		{"text": "Upgrade chips", "icon": "upgrade", "desc": "Combine %d copies of a chip and some shards into one chip a grade higher." % Tuning.CHIP_UPGRADE_DUPES,
			"action": func(): menu.push("Upgrade chips", func(): return _chip_upgrade_page(menu, player))},
		{"text": "Raise Delta chips", "icon": "upgrade", "tag": "%d attempts" % ChipLevels.total(p) if p.overload_open else "locked",
			"disabled": not p.overload_open,
			"desc": "Spend chip attempts to raise a Delta chip's level, up to +%d. Each Aether Fault closed inside the clock pays one. A failed attempt never harms the chip." % Tuning.CHIP_LEVEL_TOP \
				if p.overload_open else "Opens with Aether Faults: beat the Zenith Sovereign on Nightmare.",
			"action": func(): menu.push("Raise Delta chips", func(): return _chip_level_page(menu, player, scene))},
		{"text": "Fuse chips", "icon": "upgrade", "tag": "%d recipes" % Shardkeeper.fusions_available(p).size(),
			"desc": "Two different chips and some shards make one trigger chip (Keen + an Element chip: crits apply that element's status). The result has the lower grade of the two.",
			"action": func(): menu.push("Fuse chips", func(): return _chip_fusion_page(menu, player))},
		{"text": "Ledger of goals", "icon": "new", "desc": "Small goals and what the Shardkeeper pays for them. Some stay hidden until you meet them.",
			"tag": ("%d to claim" % Goals.claimable(p).size()) if not Goals.claimable(p).is_empty() else "",
			"tag_color": UiStyle.AQUA,
			"action": func(): menu.push("Ledger of goals", func(): return goals_page(menu, player))},
		{"text": "Bank carried shards", "icon": "bank", "tag": "%d" % p.shards_carried, "tag_color": UiStyle.AQUA,
			"desc": "Banked shards are safe: a knock-out costs %d%% of the shards you carry, never banked ones." % roundi(Tuning.KO_SHARD_LOSS * 100),
			"action": func():
				var n := Shardkeeper.bank(p)
				menu.flash("Banked %d shards." % n)},
		{"text": "Withdraw banked shards", "icon": "bank", "tag": "%d" % p.shards_banked, "tag_color": UiStyle.AQUA,
			"desc": "Take your banked shards back into your purse. Carried shards can be lost in a knock-out (%d%%)." % roundi(Tuning.KO_SHARD_LOSS * 100),
			"action": func():
				var n := Shardkeeper.withdraw(p)
				menu.flash("Withdrew %d shards." % n)},
		{"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()},
	], "\"Shards remember what they were. Let them remember you.\"")


## The goal ledger (GDD 21 §7): claimable first, then in progress, then hidden, then claimed.
static func goals_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var rows: Array = []
	var hidden := 0
	for g in Goals.all():
		if not Goals.is_visible(p, g):
			hidden += 1
			continue
		var done := Goals.is_done(p, g)
		var claimed := Goals.is_claimed(p, g)
		var tag := "CLAIMED" if claimed else ("CLAIM" if done else "%d / %d" % [mini(Goals.value(p, g), Goals.need(g)), Goals.need(g)])
		var pinned: bool = p.goal_pinned == g.id
		var pin_hint := "" if done else ("  Select to unpin it from the HUD." if pinned else "  Select to pin it to the HUD.")
		rows.append({"order": 2 if claimed else (0 if done else 1),
			"text": g.title, "icon": "new", "tag": tag,
			"tag_color": UiStyle.AQUA if done and not claimed else UiStyle.DIM,
			"desc": "%s  Reward: %s.%s" % [g.desc, Goals.reward_text(g), pin_hint],
			"badge": "PINNED" if pinned else "",
			"disabled": claimed,
			"action": func():
				if Goals.claim(p, g.id):
					menu.flash("Claimed: %s." % Goals.reward_text(g))
				elif not Goals.is_done(p, g):   # step 383: unfinished rows pin and unpin
					p.goal_pinned = &"" if p.goal_pinned == g.id else g.id
					menu.flash("Pinned to the HUD: %s." % g.title if p.goal_pinned == g.id else "Unpinned.")})
	rows.sort_custom(func(a, b): return a.order < b.order)
	if hidden > 0:
		rows.append({"text": "? ? ?", "icon": "new", "tag": "%d hidden" % hidden, "disabled": true,
			"desc": "Some goals only show once you have met them."})
	return rows


## Step 158 (B6, GDD 16 Passive trees): the trees you can buy into, oldest form first.
static func _trees_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	for t in PassiveTrees.trees_for(p):
		var tree: PassiveTree = t
		var held := tree.owned(p).size()
		var earlier := tree.form_id != p.form_id   # step 576: it keeps working and stays open to buy
		out.append({"text": tree.display_name, "icon": TreeLook.icon(tree.form_id), "icon_color": TreeLook.own(tree.form_id),
			"tag": "%d of %d nodes" % [held, tree.nodes.size() - 1], "tag_color": UiStyle.AQUA,
			"desc": "%s shards spent here. A keystone needs %s spent and an Ordeal won%s, and you may own one.%s" % [CompendiumEndgame.commas(tree.spent(p)), CompendiumEndgame.commas(tree.ring_spend), " (done)" if Ordeals.keystones_open(p) else "",
				"\n\nAn earlier form's tree: its nodes keep working, and you can still buy more here." if earlier else ""],
			"action": func(): push_tree_map(menu, player, tree)})
	var stones := PassiveTree.respec_stones(p)
	out.append({"text": "Respec stones", "icon": "lock", "tag": "%d" % stones, "tag_color": UiStyle.AQUA,
		"desc": "A respec stone gives back a whole tree in full (or an ascendancy's points). You earn them from goals; each tree's page spends one.", "disabled": true})
	out.append_array(AscendancyPage.tree_rows(menu, player))   # step 170 (B7)
	return out


## One tree as a list: nodes you own, then the ones you can buy now, then the rest. Each row's tag says what
## its action does, never colour alone (GDD 16): OWNED (select to give it up), a price, or the reason it's shut.
static func _tree_page(menu: MenuScreen, player: PlayerController, tree: PassiveTree) -> Array:
	var p := player.progress
	var rows: Array = []
	for id in tree.nodes:
		if tree.nodes[id].kind == PassiveTree.START:
			continue
		var e := _node_entry(menu, player, tree, id)
		e["order"] = e.order * 100 + rows.size()
		rows.append(e)
	rows.sort_custom(func(a, b): return a.order < b.order)   # order * 100 + index keeps ties in the tree's own order
	# Step 255: the other half of an owned either/or pair is its own row now; selecting it asks to swap (gold).
	var stones := PassiveTree.respec_stones(p)
	var why_not := tree.respec_blocker(p)
	rows.append({"text": "Respec this tree", "icon": "upgrade", "tag": "%d stones" % stones, "tag_color": UiStyle.AQUA,
		"desc": "Use a respec stone to take back every node here, %s shards in full.%s" % [CompendiumEndgame.commas(tree.spent(p)), "" if why_not == "" else "\n\nCan't: %s." % why_not],
		"disabled": why_not != "",
		"action": func():
			menu.ask("Respec %s?" % tree.display_name, "Uses one respec stone and refunds all %s shards." % CompendiumEndgame.commas(tree.spent(p)), "Yes, respec", "No, keep it",
				func():
					var back := tree.respec(p)
					player.recompute_stats()
					menu.flash("Refunded %d shards." % back))})
	return rows


## Step 255: one node's row, shared by the list page and the radial map so buying, giving up and the
## "can't because" text never drift apart. `order`: 0 owned, 1 can buy (or short of shards), 2 shut.
static func _node_entry(menu: MenuScreen, player: PlayerController, tree: PassiveTree, id: StringName) -> Dictionary:
	var p := player.progress
	var n: Dictionary = tree.nodes[id]
	var owned := tree.is_owned(p, id)
	var why := tree.buy_blocker(p, id)
	var kind_name: String = {PassiveTree.START: "Start", PassiveTree.SMALL: "Small", PassiveTree.NOTABLE: "Notable", PassiveTree.KEY: "Keystone"}[n.kind]
	var buyable := why == ""
	var tag: String
	var order := 2
	var state := TreeMap.LOCKED
	if n.kind == PassiveTree.START:
		tag = "START"
		order = 0
		state = TreeMap.START
	elif owned:
		tag = "OWNED"
		order = 0
		state = TreeMap.OWNED
	elif buyable or why == "not enough shards":
		tag = "%d shards" % tree.cost(p, id)
		order = 1
		state = TreeMap.BUY if buyable else TreeMap.POOR
	else:
		tag = "LOCKED"
	var lead := PassiveTree.effect_text(n)
	var desc := ""
	var buy := {}
	var map_cost := ""
	if state == TreeMap.BUY or state == TreeMap.POOR:   # M1: the price, large on the card and as a badge on the map
		buy = {"cost": "%s shards" % CompendiumEndgame.commas(tree.cost(p, id)), "have": "%s shards" % CompendiumEndgame.commas(Shardkeeper.total(p)), "ok": buyable, "what": "Buy"}
		map_cost = CompendiumEndgame.commas(tree.cost(p, id))
	var action := func():
		if owned:
			ask_give_up(menu, n.name, "%s of the %s shards you paid" % [CompendiumEndgame.commas(tree.refund_value(p, id)), CompendiumEndgame.commas(int(tree.owned(p)[id]))], func():
				var back := tree.refund(p, id)
				player.recompute_stats()
				menu.flash("Gave up %s: %s shards back." % [n.name, CompendiumEndgame.commas(back)]))
		elif tree.buy(p, id):
			player.recompute_stats()
			menu.flash("%s bought." % n.name)
		else:
			menu.flash("Can't buy that: %s." % tree.buy_blocker(p, id))
	var disabled := (not owned and not buyable) or (owned and tree.refund_blocker(p, id) != "")
	if n.kind == PassiveTree.START:
		lead = "Where the tree begins."
		desc = "Buy next to a node you own, and work outward to a keystone."
		disabled = true
	elif owned:
		var rb := tree.refund_blocker(p, id)
		desc += "\n\nSelect to give it up for %s shards (%d%% of what you paid)." % [CompendiumEndgame.commas(tree.refund_value(p, id)), roundi(Tuning.TREE_REFUND * 100)] \
			if rb == "" else "\n\nCan't give it up: %s." % rb
	else:
		var partner := StringName()
		for other in tree.hub_partners(id):
			if tree.is_owned(p, other):
				partner = other
		if partner != StringName():   # the other half of an either/or pair you own: select to trade it
			var sb := tree.swap_blocker(p, partner, id)
			var from_n: Dictionary = tree.nodes[partner]
			state = TreeMap.SWAP
			buy = {"cost": "%d gold" % Tuning.TREE_HUB_SWAP_FEE, "have": "%d gold" % p.gold, "ok": sb == "", "what": "Swap"}
			map_cost = "%s gold" % CompendiumEndgame.commas(Tuning.TREE_HUB_SWAP_FEE)
			tag = "%d gold" % Tuning.TREE_HUB_SWAP_FEE
			desc += "\n\nEither/or with %s, which you own. Select to swap them for %d gold; the shards you paid move with it.%s" % [
				from_n.name, Tuning.TREE_HUB_SWAP_FEE, "" if sb == "" else "\n\nCan't: %s." % sb]
			disabled = sb != ""
			action = func():
				menu.ask("Swap %s for %s?" % [from_n.name, n.name], "Costs %d gold. The shards you paid move with it." % Tuning.TREE_HUB_SWAP_FEE,
					"Yes, swap", "No, keep it", func():
						if tree.swap_hub(p, partner, id):
							player.recompute_stats()
							menu.flash("Swapped to %s." % n.name))
		elif not buyable and why != "not enough shards":   # that one the price above says, in red and in words
			desc += "\n\nCan't buy yet: %s." % why
	var entry := {"order": order, "text": ("%s  (%s)" % [n.name, kind_name.to_lower()]), "title": n.name, "subtitle": kind_name,
		"icon": TreeLook.icon(tree.form_id) if n.kind == PassiveTree.START else TreeLook.glyph(n), "lead": lead, "map_glyph": TreeLook.glyph(n), "map_hub": n.get("hub", &""), "map_branch": n.get("branch", ""),
		"pips": 3 if n.kind == PassiveTree.KEY else (2 if n.kind == PassiveTree.NOTABLE else 1),
		"tag": tag, "tag_color": UiStyle.AQUA if (owned or buyable or n.kind == PassiveTree.START) else (UiStyle.loss() if why == "not enough shards" else UiStyle.DIM),
		"desc": desc.strip_edges(), "disabled": disabled, "action": action,
		"map_cost": map_cost,
		"map_id": id, "map_name": n.name, "map_pos": n.pos, "map_kind": n.kind, "map_state": state, "map_links": n.links}
	if not buy.is_empty():
		entry["buy"] = buy
	return entry


## Step 255 (plan row T4, GDD 16): the radial map of one tree. Every node in tree order (start first), then
## the two buttons under the map: Respec this tree and the list view (sorted rows, the hub-swap rows too).
static func _tree_map_entries(menu: MenuScreen, player: PlayerController, tree: PassiveTree) -> Array:
	var p := player.progress
	var out: Array = [_node_entry(menu, player, tree, tree.start_id)]
	for id in tree.nodes:
		if id != tree.start_id:
			out.append(_node_entry(menu, player, tree, id))
	var stones := PassiveTree.respec_stones(p)
	var why_not := tree.respec_blocker(p)
	out.append({"text": "Respec", "icon": "upgrade", "tag": "%d stone%s" % [stones, "" if stones == 1 else "s"], "map_kind": TreeMap.BUTTON,
		"title": "Respec this tree",
		"desc": "Use a respec stone to take back every node here, %s shards in full.%s" % [CompendiumEndgame.commas(tree.spent(p)), "" if why_not == "" else "\n\nCan't: %s." % why_not],
		"disabled": why_not != "",
		"action": func():
			menu.ask("Respec %s?" % tree.display_name, "Uses one respec stone and refunds all %s shards." % CompendiumEndgame.commas(tree.spent(p)), "Yes, respec", "No, keep it",
				func():
					var back := tree.respec(p)
					player.recompute_stats()
					menu.flash("Refunded %d shards." % back))})
	out.append({"text": "List view", "icon": "stats", "map_kind": TreeMap.BUTTON,
		"desc": "The same tree as a list: owned nodes first, then the ones you can buy, then the shut ones.",
		"action": func(): menu.push(tree.display_name + ": list", func(): return _tree_page(menu, player, tree))})
	return out


## Step 701: giving a node up costs 30% of it, and the button that bought it is the one that sells it, so it asks first.
static func ask_give_up(menu: MenuScreen, name: String, back: String, yes: Callable) -> void:
	menu.ask("Give up %s?" % name, "You get %s back." % back, "Yes, give it up", "No, keep it", yes)


## Step 701: what the map's left column says (`TreeMap.facts`): how much of the tree is yours, what you have to spend, what the next node
## of each kind costs, and what a keystone still waits for (gone once it is met).
static func tree_facts(p: PlayerProgress, tree: PassiveTree, reads_only := false) -> Dictionary:
	var num := CompendiumEndgame.commas
	var element := tree as ElementTree
	var out := {"count": "%d of %d" % [tree.owned(p).size(), tree.nodes.size() - 1], "count_word": "NODES OWNED"}
	out["have"] = [["shard", num.call(Shardkeeper.total(p)), "SHARDS TO SPEND"]]
	if element != null:
		out.have.append(["core", num.call(ElementTree.cores(p, element.element)), "%s CORES" % String(ElementTrees.NAMES[element.element]).to_upper()])
		out["second"] = element.role(p) == "secondary"
		if not tree.owned(p).is_empty():
			out.count_word = "SECOND TREE" if out.second else "PRIMARY TREE"
	out["next"] = []
	for kind in [PassiveTree.SMALL, PassiveTree.NOTABLE, PassiveTree.KEY]:
		for id in tree.nodes:
			if tree.nodes[id].kind == kind and _still_open(p, tree, id):
				var cores: int = element.core_cost(id) if element != null else 0
				out.next.append([kind, num.call(tree.cost(p, id)) + ("" if cores == 0 else "  +  %d core%s" % [cores, "" if cores == 1 else "s"])])
				break
	out["complete"] = out.next.is_empty()
	out["gate"] = []
	if not out.next.any(func(n): return n[0] == PassiveTree.KEY):
		return _reads_only(out) if reads_only else out
	var short := tree.ring_spend - tree.spent(p)
	if short > 0 and not out.get("second", false):
		out.gate.append("%s more shards spent here" % num.call(short))
	if tree.needs_ordeal() and not Ordeals.keystones_open(p):
		out.gate.append("An Ordeal won")
	return _reads_only(out) if reads_only else out


static func _reads_only(facts: Dictionary) -> Dictionary:
	facts["note"] = "View only. Buy at the Shardkeeper in camp."
	facts.have = []
	return facts


## Could this node ever be bought as the tree stands: not yours, not the other half of a pair you hold, not a second keystone, not past a second
## element tree's stop.
static func _still_open(p: PlayerProgress, tree: PassiveTree, id: StringName) -> bool:
	var n: Dictionary = tree.nodes[id]
	if tree.is_owned(p, id) or (n.kind == PassiveTree.KEY and tree.keystone_owned(p) != &""):
		return false
	if tree is ElementTree:
		var el := tree as ElementTree
		return el.role(p) != "secondary" or int(n.tier) <= Tuning.ETREE_SECONDARY_TIER
	return not tree.hub_partners(id).any(func(o): return tree.is_owned(p, o))


## The `view` of a tree's map page.
static func _tree_view(player: PlayerController, tree: PassiveTree, reads_only := false) -> Callable:
	return func(entries: Array, at: int) -> Control:
		var v := TreeMap.new(entries, at, tree.form_id)
		v.facts = func(): return tree_facts(player.progress, tree, reads_only)
		v.reads_only = reads_only
		return v


## Opens one tree as its map page (the Passive trees and Element trees rows call this).
static func push_tree_map(menu: MenuScreen, player: PlayerController, tree: PassiveTree) -> void:
	var build := (func(): return ElementTreesPage.map_entries(menu, player, tree)) if tree is ElementTree else (func(): return _tree_map_entries(menu, player, tree))
	menu.push(tree.display_name, build, "", true, _tree_view(player, tree), {"slim": true})


static func _chip_fusion_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var inv := p.inventory
	var out: Array = []
	for f in Shardkeeper.fusions_available(p):
		var a: ChipDef = inv.chip_defs[f.a]
		var b: ChipDef = inv.chip_defs[f.b]
		var r: ChipDef = f.result
		out.append({"text": "%s + %s" % [a.display_name(), b.display_name()], "icon": "chip", "pips": r.grade + 1,
			"color": UiStyle.AQUA, "tag": "%d shards" % f.cost,
			"tag_color": UiStyle.AQUA if Shardkeeper.total(p) >= f.cost else UiStyle.loss(),
			"desc": "Makes: " + ChipHelp.tooltip(r),
			"disabled": Shardkeeper.total(p) < f.cost,
			"action": func():
				var res := Shardkeeper.fuse_chips(p, f.a, f.b)
				menu.flash("Made a %s!" % res.display_name() if res else "Needs the chips and %d shards." % f.cost)})
	if out.is_empty():
		out.append({"text": "(no recipes with the chips you hold)", "icon": "lock",
			"desc": "Recipes: Keen + an Element chip, Power + Keen, Leech + Ward."})
	return out


static func _chip_upgrade_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var inv := p.inventory
	var out: Array = []
	for c in chips_with_headers(inv.chip_ids().map(func(i): return inv.chip_defs[i])):
		if c is Dictionary:
			out.append(c)
			continue
		var id: StringName = c.id()
		var cost := Shardkeeper.chip_upgrade_cost(c)
		if cost.is_empty():
			out.append({"text": c.display_name(), "tag": "x%d · top grade" % inv.chip_count(id), "icon": "chip", "pips": c.grade + 1,
				"color": UiStyle.AQUA, "desc": ChipHelp.tooltip(c), "disabled": true,
				"on_sort": BagSort.cycle_chips, "sort_name": BagSort.chip_mode_name()})
			continue
		var lock := Shardkeeper.chip_upgrade_lock(p, c)
		var ok: bool = lock == "" and inv.chip_count(id) >= cost[1] and Shardkeeper.total(p) >= cost[0]
		out.append({"text": "%s  →  %s" % [c.display_name().replace(" Chip", ""), Enums.GRADE_NAMES[c.grade + 1]], "icon": "chip", "pips": c.grade + 1,
			"color": UiStyle.AQUA, "tag": "%d/%d · %d shards" % [inv.chip_count(id), cost[1], cost[0]] if lock == "" else "locked",
			"desc": ChipHelp.tooltip(c) + ("" if lock == "" else "\n\n" + lock),
			"disabled": not ok, "on_sort": BagSort.cycle_chips, "sort_name": BagSort.chip_mode_name(),
			"action": func():
				var up := Shardkeeper.upgrade_chip(p, id)
				menu.flash("Made a %s!" % up.display_name() if up else "Needs %d copies and %d shards." % [cost[1], cost[0]])})
	if out.is_empty():
		out.append({"text": "(no chips in the bag)", "icon": "lock", "desc": ""})
	return out


## Step 436: every Delta chip you wear or carry, and what its next level would do.
static func _chip_level_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var p := player.progress
	var out: Array = []
	for ref in ChipLevels.refs(p):
		var c := ChipLevels.chip_of(p, ref)
		var top := not ChipLevels.can_level(c)
		var where: String = "In %s" % (ref.gear as GearItem).display_name() if ref.has("gear") else "In the bag"
		out.append({"text": c.display_name().replace(" Chip", ""), "icon": "chip", "pips": c.grade + 1, "color": UiStyle.AQUA,
			"tag": "top level" if top else ("worn" if ref.has("gear") else "x%d" % p.inventory.chip_count(ref.id)), "disabled": top,
			"desc": "%s.\n%s" % [where, ChipHelp.tooltip(c)],
			"action": func(): menu.push("Raise a chip", func(): return _chip_attempt_page(menu, player, scene, ref))})
	if out.is_empty():
		out.append({"text": "(no Delta chips)", "icon": "lock", "disabled": true,
			"desc": "Make one under Upgrade chips: %d Gamma copies and %d shards." % [Tuning.CHIP_UPGRADE_DUPES, Tuning.CHIP_UPGRADE_SHARDS[2]]})
	return out


## The attempts held for one chip, the best for its next level first.
static func _chip_attempt_page(menu: MenuScreen, player: PlayerController, scene: Node, ref: Dictionary) -> Array:
	var p := player.progress
	var c := ChipLevels.chip_of(p, ref)
	var out: Array = []
	if not ChipLevels.can_level(c):
		return [{"text": c.display_name() if c != null else "(gone)", "icon": "chip", "tag": "top level", "disabled": true,
			"desc": ChipHelp.tooltip(c) if c != null else ""}]
	for t in ChipLevels.tiers_for(p, c):
		var tier: int = t
		var odds := ChipLevels.chance(c.level + 1, tier)
		out.append({"text": "Tier %d attempt" % tier, "icon": "upgrade", "disabled": odds <= 0.0,
			"tag": "x%d · %s%%" % [ChipLevels.attempts(p, tier), ChipDef.pct(odds)],
			"desc": "%s\n\nRaises it to +%d in %s%% of tries. If it fails, only the attempt is spent.\nA Fault of tier %d or higher gives the best odds for this level (%s%%)." % [
				ChipHelp.tooltip(c), c.level + 1, ChipDef.pct(odds), (c.level + 1) * 2, ChipDef.pct(Tuning.CHIP_LEVEL_CHANCE)],
			"action": func():
				var rng := RandomNumberGenerator.new()
				Sim.reseed(rng)
				var got := ChipLevels.try_level(p, ref, tier, rng)
				if got == "up":
					player.recompute_stats()
				if got != "" and scene != null and scene.has_method("autosave"):
					scene.autosave()   # at once: quitting can't take a roll back
				menu.flash("It holds: %s!" % ChipLevels.chip_of(p, ref).display_name() if got == "up" else "It didn't take. The chip is unharmed.")})
	if out.is_empty():
		out.append({"text": "(no chip attempts)", "icon": "lock", "disabled": true,
			"desc": "Close an Aether Fault inside the clock for one. It remembers the Fault's tier.\n\n" + ChipHelp.tooltip(c)})
	return out


# --- Evolution Shrine (GDD 02) ------------------------------------------------------------

static func open_evolution(menu: MenuScreen, player: PlayerController, all: Array) -> void:
	menu.hero = player
	menu.footer = footer_for(player)
	menu.open("Evolution Shrine", func(): return _evolution_page(menu, player, all),
		"You are %s (%s). Evolution is permanent%s" % [player.form.display_name, Enums.Stage.keys()[player.form.stage].capitalize(),
			": choosing one form closes the others." if EvolutionService.options(all, player.progress).size() > 1 else "."])
	if not EvolutionService.options(all, player.progress).is_empty():
		menu.dress({"stage": true}, false)


## Step 350: every branch is a row you can open, ready or not, so you can read a form before you work toward it.
static func _evolution_page(menu: MenuScreen, player: PlayerController, all: Array) -> Array:
	var p := player.progress
	var out: Array = []
	var opts := EvolutionService.options(all, p)
	if p.challenge != null and p.challenge.evolve_blocker() != "":   # step 545
		out.append({"text": p.challenge.evolve_blocker(), "icon": "lock", "disabled": true, "desc": "This Challenge Run is played as you are. You can still read about the forms."})
	for evo in opts:
		var f := SliceContent.form(evo.to_form)
		var st := _evo_state(player, evo)
		var tree := PassiveTrees.for_form(f.id)
		var blocks: Array[String] = ["[b]%s[/b]\n%s" % [f.archetype.to_upper(), f.blurb]]
		if tree != null:   # step 575: the tree and the checklist come first, so both show without scrolling
			blocks.append(_evo_tree_bb(tree))
		blocks.append(_evo_reqs_bb(player, evo, st.locked))
		blocks.append(f.playstyle)
		blocks.append("[color=#%s]Select for its traits, spells and the choice itself.[/color]" % UiStyle.hex(UiStyle.DIM))
		var row := {"text": f.display_name, "tag": st.tag, "tag_color": UiStyle.GOLD if st.ready else UiStyle.DIM,
			"icon": "evolve", "color": UiStyle.GOLD if st.ready else UiStyle.TEXT,
			"subtitle": _evo_subtitle(f),
			"desc": "\n\n".join(blocks), "rich": true,
			"compare": _evo_compare(player, f), "compare_label": "YOUR STATS IF YOU EVOLVE NOW",
			"model": f.id,
			"action": func(): _push_evolution_form(menu, player, all, evo, f)}
		if tree != null:
			row["on_tree"] = func(): push_tree_preview(menu, tree, f)
			row["names_buttons"] = true
		out.append(row)
	if opts.is_empty():
		out.append({"text": "No further evolutions in the slice", "icon": "lock",
			"desc": "%s's Apex forms come after the slice (GDD 02)." % player.form.display_name, "disabled": true})
	out.append_array(AscendancyPage.shrine_rows(menu, player))   # step 170 (B7): the minor-trait pick (also for older saves)
	out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
	return out


## Step 575: a tree in short: {hubs: ["A or B", ...], keys: [node, ...]}.
static func tree_summary(tree: PassiveTree) -> Dictionary:
	var hubs: Array[String] = []
	var keys: Array = []
	var seen := {}
	for id in tree.nodes:
		var n: Dictionary = tree.nodes[id]
		if n.kind == PassiveTree.KEY:
			keys.append(n)
		elif n.has("hub") and not seen.has(n.hub):
			seen[n.hub] = true
			var pair: Array[String] = [n.name]
			for other in tree.hub_partners(id):
				pair.append(tree.nodes[other].name)
			hubs.append(" or ".join(pair))
	return {"hubs": hubs, "keys": keys}


## Step 575: the shrine card's skill tree block: the key that opens the whole map, then the keystones' names.
static func _evo_tree_bb(tree: PassiveTree) -> String:
	var lines: Array[String] = ["[color=#%s]SKILL TREE  ·  %s[/color]" % [UiStyle.hex(UiStyle.AQUA), tree.display_name.to_upper()]]
	lines.append("[color=#%s][b]%s: see all %d nodes[/b][/color]" % [UiStyle.hex(UiStyle.GOLD), PlayerInput.prompt_text("T", "Y"), tree.nodes.size() - 1])
	lines.append("Keystones: %s" % ", ".join(tree_summary(tree).keys.map(func(n): return n.name)))
	return "\n".join(lines)


static func _evo_subtitle(f: CreatureFormDef) -> String:
	return "%s  ·  %s  ·  %s" % [Enums.Stage.keys()[f.stage].capitalize(), f.archetype, f.arms_name]


## Step 399: the weapons a form specialises in, and what that means for the one in your hand.
static func arms_change(player: PlayerController, f: CreatureFormDef) -> String:
	var head := "Specialty: %s (tech grows ×%s as fast with these): %s." % [f.arms_name,
		String.num(Tuning.SPECIALTY_MULT, 1).trim_suffix(".0"), f.arms_text()]
	if player.weapon == null:
		return head
	var fam: String = player.weapon.family
	var had := player.form.is_specialist(fam)
	var has := f.is_specialist(fam)
	var yours := "gains the specialty" if has and not had else ("loses the specialty" if had and not has \
		else ("keeps the specialty" if has else "is not one of them"))
	return "Your %s %s.\n%s" % [fam, yours, head]


## {ready, locked, tag}: the row's tag says it in words (READY, 2 / 4, closed for good), never colour alone.
static func _evo_state(player: PlayerController, evo: EvolutionDef) -> Dictionary:
	var p := player.progress
	var locked: bool = p.locked_forms.has(evo.to_form)
	var pr := EvolutionService.progress(evo, p, player.stats)
	var ready := not locked and EvolutionService.can_evolve(evo, p, player.stats)
	return {"ready": ready, "locked": locked, "tag": "closed for good" if locked else ("READY" if ready else "%d / %d" % [pr[0], pr[1]])}


## The requirement checklist as BBCode: a box and a word per line, so it reads without colour.
static func _evo_reqs_bb(player: PlayerController, evo: EvolutionDef, locked: bool) -> String:
	var p := player.progress
	var lines: Array[String] = ["[color=#%s]REQUIREMENTS[/color]" % UiStyle.hex(UiStyle.AQUA)]
	if locked:
		lines.append("You chose another path. This form is closed for this creature.")
	for r in evo.requirements:
		var met := EvolutionService.is_met(r, p, player.stats)
		lines.append("[color=#%s]%s  %s[/color]" % [UiStyle.hex(UiStyle.gain() if met else UiStyle.TEXT),
			"[lb]x]" if met else "[lb]  ]", ("???" if r.hidden else r.describe()).replace("[", "[lb]")])
	return "\n".join(lines)


## How your stats would move if you evolved now: the base-stat change between the two forms at your level,
## scaled by what your gear and trees add on top today (they are % shares of the base, GDD 22).
static func _evo_compare(player: PlayerController, f: CreatureFormDef) -> Dictionary:
	var lv := player.progress.level
	var now := player.form.stats_at(lv)
	var then := f.stats_at(lv)
	var out := {}
	for st in Enums.Stat.values():
		var b := now.get_stat(st)
		var ratio := player.stats.get_stat(st) / b if b > 0.0 else 1.0
		out[GearItem.STAT_SHORT[st]] = (then.get_stat(st) - b) * ratio
	return out


## One branch's own page: who it is, its tree (a read-only map), spells, traits, what it asks, and the Evolve row.
static func _push_evolution_form(menu: MenuScreen, player: PlayerController, all: Array, evo: EvolutionDef, f: CreatureFormDef) -> void:
	menu.push(f.display_name, func(): return _evolution_form_page(menu, player, all, evo, f), _evo_subtitle(f), false, Callable(),
		{"who": f.id, "who_name": f.display_name})


static func _evolution_form_page(menu: MenuScreen, player: PlayerController, all: Array, evo: EvolutionDef,
		f: CreatureFormDef) -> Array:
	var st := _evo_state(player, evo)
	var dim := UiStyle.hex(UiStyle.DIM)
	var aqua := UiStyle.hex(UiStyle.AQUA)
	var out: Array = []
	# Who it is: the archetype, how it plays, and what changes for you.
	var changes: Array[String] = []
	changes.append(arms_change(player, f))
	changes.append("Level, tech, gear, shards and every tree you own carry over.")
	if not st.locked:
		changes.append(_closes(player, all, evo))
	out.append({"text": "The %s" % f.archetype, "icon": "evolve", "color": UiStyle.GOLD, "subtitle": _evo_subtitle(f),
		"rich": true, "desc": "%s\n\n%s\n\n[color=#%s]WHAT CHANGES[/color]\n%s" % [f.blurb, f.playstyle, aqua, "\n".join(changes)],
		"compare": _evo_compare(player, f), "compare_label": "YOUR STATS IF YOU EVOLVE NOW"})
	# The skill tree: a summary here, every node on the map.
	var tree := PassiveTrees.for_form(f.id)
	if tree != null:
		var sum := tree_summary(tree)
		out.append({"text": "Skill tree", "icon": "stats", "tag": "%d nodes" % (tree.nodes.size() - 1), "tag_color": UiStyle.AQUA,
			"subtitle": "Opens once you evolve", "rich": true,
			"desc": "[color=#%s]HUBS (one of each pair)[/color]\n%s\n\n[color=#%s]KEYSTONES (own one; each has a drawback)[/color]\n%s\n\n[color=#%s]Select to open the map and read every node.[/color]" % [
				aqua, "\n".join(sum.hubs), aqua, "\n".join(sum.keys.map(func(n): return n.name)), dim],
			"action": func(): push_tree_preview(menu, tree, f)})
	# Spells: which are new and which you keep.
	var spells: Array[String] = []
	for id in f.spells:
		var sp := SliceContent.spell(id)
		spells.append("[b]%s[/b]  [color=#%s]%s[/color]\n%s" % [sp.display_name, dim,
			"(you have it)" if player.form.spells.has(id) else "(new)", sp.blurb])
	var kept: Array[String] = []   # step 575: nothing is given up
	for id in player.form.spells + SpellGrants.known(player.progress):
		var spell_name := SliceContent.spell(id).display_name
		if not f.spells.has(id) and not kept.has(spell_name):
			kept.append(spell_name)
	if not kept.is_empty():
		spells.append("[color=#%s]You keep: %s. Choose your two on the bag's Spells page.[/color]" % [UiStyle.hex(UiStyle.gain()), ", ".join(kept)])
	out.append({"text": "Spells", "icon": "spell", "tag": "%d" % f.spells.size(), "rich": true, "desc": "\n\n".join(spells)})
	# Traits: the signature is always on; the minor one is picked here after evolving.
	var sig := FormTraits.signature(f.id)
	var trait_lines: Array[String] = []
	if not sig.is_empty():
		trait_lines.append("[color=#%s]SIGNATURE (always on)[/color]\n[b]%s[/b]: %s" % [aqua, sig.name, sig.text])
	var minors := FormTraits.minors(f.id)
	if not minors.is_empty():
		var ml: Array[String] = []
		for m in minors:
			ml.append("[b]%s[/b]: %s" % [m.name, m.text])
		trait_lines.append("[color=#%s]MINOR (pick one here after evolving; permanent)[/color]\n%s" % [aqua, "\n".join(ml)])
	if not trait_lines.is_empty():
		out.append({"text": "Traits", "icon": "new", "tag": sig.get("name", ""), "rich": true, "desc": "\n\n".join(trait_lines)})
	# What it asks for, then the choice itself.
	out.append({"text": "Requirements", "icon": "book", "tag": st.tag, "tag_color": UiStyle.GOLD if st.ready else UiStyle.DIM,
		"rich": true, "desc": _evo_reqs_bb(player, evo, st.locked)})
	var why := "" if st.ready else ("This form is closed: you chose another path." if st.locked else "Not every requirement is met yet.")
	out.append({"text": "Evolve into %s" % f.display_name, "icon": "evolve", "color": UiStyle.GOLD if st.ready else UiStyle.TEXT,
		"tag": st.tag, "tag_color": UiStyle.GOLD if st.ready else UiStyle.DIM,
		"desc": "Permanent. Asks once more before it happens." if st.ready else why,
		"disabled": not st.ready,
		"action": func():
			menu.push("Become %s?" % f.display_name, func(): return _evolve_confirm(menu, player, all, evo, f),
				"This can't be undone.")})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## Step 350: another form's tree as a read-only map (nothing here buys, refunds or swaps), so a branch can be
## judged before choosing it. Same layout as the camp's map; the legend names the node shapes.
static func tree_preview_entries(tree: PassiveTree) -> Array:
	var out: Array = []
	var ids: Array = [tree.start_id]
	for id in tree.nodes:
		if id != tree.start_id:
			ids.append(id)
	for id in ids:
		var n: Dictionary = tree.nodes[id]
		var kind_name: String = {PassiveTree.START: "Start", PassiveTree.SMALL: "Small", PassiveTree.NOTABLE: "Notable", PassiveTree.KEY: "Keystone"}[n.kind]
		var lead := PassiveTree.effect_text(n)
		var desc := ""
		if n.kind == PassiveTree.START:
			lead = "Where the tree begins."
			desc = "You buy outward from here with shards, one node next to another."
		for other in tree.hub_partners(id):
			desc += "\n\nEither/or with %s: you own one of the pair (swap at camp for gold)." % tree.nodes[other].name
		if n.kind == PassiveTree.KEY:
			desc += "\n\nA keystone needs an Ordeal won and %d shards spent in this tree, and you may own one." % tree.ring_spend
		out.append({"text": n.name, "title": n.name, "subtitle": kind_name,
			"icon": TreeLook.icon(tree.form_id) if n.kind == PassiveTree.START else TreeLook.glyph(n), "lead": lead, "map_glyph": TreeLook.glyph(n), "map_hub": n.get("hub", &""), "map_branch": n.get("branch", ""),
			"pips": 3 if n.kind == PassiveTree.KEY else (2 if n.kind == PassiveTree.NOTABLE else 1),
			"tag": kind_name.to_upper(), "tag_color": UiStyle.DIM, "desc": desc.strip_edges(), "disabled": true,
			"map_id": id, "map_name": n.name, "map_pos": n.pos, "map_kind": n.kind,
			"map_state": TreeMap.START if n.kind == PassiveTree.START else TreeMap.PREVIEW, "map_links": n.links})
	return out


static func push_tree_preview(menu: MenuScreen, tree: PassiveTree, f: CreatureFormDef) -> void:
	menu.push(tree.display_name, func(): return tree_preview_entries(tree), "Preview: read every node before you choose.", true,
		func(entries: Array, at: int) -> Control:
			var v := TreeMap.new(entries, at, tree.form_id)
			v.preview = true
			v.facts = func(): return {"count": "%d nodes" % (tree.nodes.size() - 1), "count_word": "PREVIEW", "note": "It opens to buy once you evolve into %s." % f.display_name}
			return v, {"slim": true})


## What choosing this branch shuts: "Pyrefang, Magmaul and Flarelock will be closed for good." ("" if it is the only one).
static func _closes(player: PlayerController, all: Array, evo: EvolutionDef) -> String:
	var others: Array = []
	for e in EvolutionService.options(all, player.progress):
		if e.to_form != evo.to_form:
			others.append(SliceContent.form(e.to_form).display_name)
	if others.is_empty():
		return ""
	var last: String = others.pop_back()
	return "%s will be closed for good." % (last if others.is_empty() else "%s and %s" % [", ".join(others), last])


static func _evolve_confirm(menu: MenuScreen, player: PlayerController, all: Array, evo: EvolutionDef,
		f: CreatureFormDef) -> Array:
	return [
		{"text": "Not yet", "icon": "back", "desc": "Go back.", "action": func(): menu.back()},
		{"text": "Evolve into %s" % f.display_name, "icon": "evolve", "color": UiStyle.GOLD,
			"desc": ("Your level, tech, gear and shards carry over. %s" % _closes(player, all, evo)).strip_edges(),
			"action": func():
				var from_form := player.form
				if player.evolve(evo, all):
					menu.play_evolution(from_form, f, Coats.color(player.progress))
				else:
					menu.flash("The shrine stays quiet. Something is missing.")},
	]


# --- The Blightwell: corruption (steps 169, 398; GDD 06) --------------------------------------

## Once per item, never shatters. A device of its own in camp: the Forge's work is certain, this is the gamble.
## `scene` (optional) is the map: a full corruption is saved the moment it lands.
static func open_corruption(menu: MenuScreen, player: PlayerController, scene: Node = null) -> void:
	menu.hero = player
	menu.footer = func():
		var p := player.progress
		var out := [["gold", str(p.gold)]]
		out.append(["upgrade", Materials.amount(Sapstones.ID, Sapstones.count(p))])
		out.append(["corrupt", "%d seeds" % BlightSeeds.total(p)])
		return out
	menu.open("Blightwell", func(): return _well_root(menu, player, scene), "Two gambles. One never breaks the item. The other can.")


## Step 406: the two gambles apart, and the seed trade.
static func _well_root(menu: MenuScreen, player: PlayerController, scene: Node = null) -> Array:
	var p := player.progress
	return [
		{"text": "Stir an item", "icon": "corrupt", "tag": "never breaks it", "tag_color": UiStyle.AQUA,
			"desc": "Once per item, for gold and Sapstones: a perk or affix rerolls, the perk twists into GLASS (big upside, you take more damage), or nothing happens. It never breaks the item.",
			"action": func(): menu.push("Stir an item", func(): return _corrupt_items(menu, player))},
		{"text": "Corrupt with a Blightseed", "icon": "corrupt", "tag": "can SHATTER it", "tag_color": UiStyle.loss(),
			"desc": "%s or better, unequipped. One seed a try. It may ASCEND: a new power, a new name, and its shape is final. It may SHATTER and be gone. Anything else leaves it open to another seed." % Enums.RARITY_NAMES[Tuning.ASCEND_MIN_RARITY],
			"action": func(): menu.push("Corrupt with a Blightseed", func(): return _ascend_items(menu, player, scene))},
		{"text": "Blightseeds", "icon": "corrupt", "tag": "%d held" % BlightSeeds.total(p) if p.seed_picks == 0 else "choose %d free" % p.seed_picks,
			"desc": "The seeds you hold, who drops them, and trading %d for one of your choice." % Tuning.SEED_TRADE,
			"action": func(): menu.push("Blightseeds", func(): return _seed_page(menu, player, scene))},
		{"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()}]


static func _ascend_items(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var p := player.progress
	var out: Array = []
	for g in p.inventory.gear:
		var item: GearItem = g
		if item.rarity < Tuning.ASCEND_MIN_RARITY:
			continue
		var why := Ascension.blocker(p, item)
		var fe := gear_entry(player, item, {"tag": why if why != "" else BlightSeeds.name_of(Ascension.seed_for(p, item))})
		if why.begins_with("needs "):   # the row says which seed, not just LOCKED
			fe["tag"] = "no seed"
		fe.erase("compare")
		fe["disabled"] = why != ""
		fe["action"] = func(): menu.push("Corrupt %s?" % item.base_name(), func(): return _ascend_confirm(menu, player, item, scene))
		out.append(fe)
	if out.is_empty():
		out.append({"text": "(no %s or better gear)" % Enums.RARITY_NAMES[Tuning.ASCEND_MIN_RARITY], "icon": "lock", "disabled": true,
			"desc": "Only %s, Legendary and Mythic gear can take a Blightseed." % Enums.RARITY_NAMES[Tuning.ASCEND_MIN_RARITY]})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


static func _ascend_confirm(menu: MenuScreen, player: PlayerController, g: GearItem, scene: Node) -> Array:
	var p := player.progress
	var why := Ascension.blocker(p, g)
	var o := Ascension.odds(g)
	var seed := Ascension.seed_for(p, g)
	var back := Ascension.refund_text(g)
	if g.pure:
		back += "%s; not the Pure Cut" % ("" if back != "" else "nothing")
	var odds := "Ascend %d%%: a new power and name; no Forge work after that.\nReforge %d%%: every affix is rerolled.\nTwist %d%%: one affix rises, one falls.\nNothing %d%%.\nSHATTER %d%%: the item is gone. You get back %s." % [
		roundi(o.ascend * 100), roundi(o.reforge * 100), roundi(o.twist * 100), roundi(o.none * 100), roundi(o.shatter * 100),
		back if back != "" else "nothing (it holds no chips or upgrades)"]
	return [
		{"text": "Use a %s" % BlightSeeds.name_of(seed if seed != &"" else Ascension.seed_type(g)), "icon": "corrupt",
			"tag": why, "tag_color": UiStyle.loss(), "disabled": why != "", "desc": odds,
			"action": func():
				menu.ask("Corrupt %s?" % g.base_name(), _sentences(["This is your %s." % g.row_name(), "%d%% of the time it SHATTERS and is gone for good." % roundi(o.shatter * 100),
					"Once it ascends, the Forge can't change it again.", Loadouts.note(p, g)]), "Yes, plant the seed", "No, keep it", func():
					var rng := RandomNumberGenerator.new()
					Sim.reseed(rng)
					var r := Ascension.corrupt(rng, p, g)
					if r.is_empty():
						return
					if scene != null and scene.has_method("autosave"):
						scene.autosave()   # at once: quitting can't take a roll back
					menu.flash(r.text)
					menu.play_forge(r.kind)
					if r.kind in ["ascend", "shatter"]:
						menu.back())},
		{"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()}]


static func _seed_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var p := player.progress
	var out: Array = []
	for t in BlightSeeds.TYPES:
		var type: StringName = t
		var prism := type == BlightSeeds.PRISM
		var free := p.seed_picks > 0 and not prism   # step 439: the weekly Fault's seed
		var cost := BlightSeeds.trade_cost(p, type)
		var gives := ", ".join(cost.keys().map(func(k): return "%d %s" % [cost[k], BlightSeeds.name_of(k)]))
		out.append({"text": BlightSeeds.name_of(type), "icon": "corrupt", "tag": "x%d" % BlightSeeds.count(p, type), "disabled": cost.is_empty() and not free,
			"desc": "%s\nDropped by: %s (level %d or more, Hard and up).\n%s" % [
				"Works on any weapon or armor." if prism else ("Works on armor." if type == &"armor" else "Works on %s weapons." % String(type).capitalize()),
				", ".join(BlightSeeds.sources(type).map(func(b): return String(b).capitalize())), Tuning.SEED_MIN_LEVEL,
				"It can't be traded for." if prism else ("Free: you have %d from the weekly Fault." % p.seed_picks if free else ("Trade for one: gives %s." % gives if gives != "" else "Trade for one: needs %d other seeds." % Tuning.SEED_TRADE))],
			"action": func():
				if free:
					menu.ask("Take a %s?" % BlightSeeds.name_of(type), "It is the weekly Fault's, and costs nothing.", "Yes, take it", "No, not yet", func():
						if FaultWeekly.pick_seed(p, type):
							if scene != null and scene.has_method("autosave"):
								scene.autosave()
							menu.flash("One %s." % BlightSeeds.name_of(type)))
					return
				menu.ask("Trade for a %s?" % BlightSeeds.name_of(type), "You give %s." % gives, "Yes, trade", "No, keep them", func():
					if BlightSeeds.trade(p, type):
						if scene != null and scene.has_method("autosave"):
							scene.autosave()
						menu.flash("One %s." % BlightSeeds.name_of(type)))})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## Worn gear first, then the bag: what corruption can touch, and why not.
static func _corrupt_items(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	var pool: Array = p.all_gear()
	for g in pool:
		var item: GearItem = g
		var why := Corruption.blocker(p, item)
		var fe := gear_entry(player, item, {"tag": why if why != "" else "%d gold" % Corruption.gold_cost(item)})
		if why.begins_with("needs "):   # LOCKED is the player's own lock; the row says what is missing (step 705)
			fe["tag"] = "no gold" if why.ends_with("gold") else "%d / %d Sapstones" % [Sapstones.count(p), Sapstones.cost(item)]
		fe.erase("compare")
		fe["disabled"] = why != ""
		fe["action"] = func(): menu.push("Stir %s?" % item.base_name(), func(): return _corrupt_confirm(menu, player, item))
		out.append(fe)
	if out.is_empty():
		out.append({"text": "(no gear)", "icon": "lock", "disabled": true, "desc": "Nothing to stir."})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


static func _corrupt_confirm(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var p := player.progress
	var why := Corruption.blocker(p, g)
	var odds := "Odds: reroll %d%%, glass twist %d%%, nothing %d%%. It never destroys the item." % [
		roundi(Tuning.CORRUPT_ODDS.reroll * 100), roundi(Tuning.CORRUPT_ODDS.twist * 100), roundi(Tuning.CORRUPT_ODDS.none * 100)]
	return [
		{"text": "Stir for %d gold + %s" % [Corruption.gold_cost(g), Sapstones.words(Sapstones.cost(g))], "icon": "corrupt",
			"tag": why, "tag_color": UiStyle.loss(), "disabled": why != "",
			"desc": "%s\n\n%s\n%s" % [odds, Materials.price_line("Gold", p.gold, Corruption.gold_cost(g)), Materials.cost_line(p, Sapstones.ID, Sapstones.cost(g))],
			"action": func():
				if not Corruption.pay(p, g):
					menu.flash("Not yet: %s." % why)
					return
				var rng := RandomNumberGenerator.new()
				Sim.reseed(rng)
				var r := Corruption.resolve(rng, g)
				player.recompute_stats()
				menu.flash(r.text)
				menu.play_forge(r.kind)
				menu.back()},
		{"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()}]


# --- Forge: Prime upgrades (GDD 04) -------------------------------------------------------

static func open_forge(menu: MenuScreen, player: PlayerController) -> void:
	menu.hero = player
	menu.footer = func():
		return [["gold", str(player.progress.gold)],   # step 705: most of the Forge's work costs gold
			["parts", "%d Parts" % Materials.count(player.progress, Materials.PARTS)],
			["prime_heart", "%d Heart%s" % [Materials.count(player.progress, Materials.HEART), "" if Materials.count(player.progress, Materials.HEART) == 1 else "s"]],
			["sapstone", Materials.amount(Sapstones.ID, Sapstones.count(player.progress))]]   # no bag count: with it the line is wider than the panel
	menu.open("Forge", func(): return _forge_root(menu, player),
		"\"It remembers every edge.\"  Upgrades never fail.")
	menu.dress(PAPER_FORGE)


## Step 707: pick the piece first; everything the Forge can do to it is on its page. What you wear and your Primes stand
## here, the rest of the bag one page down. Then what the Forge opens, crafts and sells, once you have any of it.
static func _forge_root(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var p := player.progress
	var front := p.all_gear().filter(func(g): return p.equipment.is_equipped(g) or g.prime)
	front.sort_custom(func(a, b): return _forge_rank(p, a) < _forge_rank(p, b))
	for g in front:
		out.append(_forge_row(menu, player, g))
	var rest := p.all_gear().filter(func(g): return not front.has(g))
	if not rest.is_empty():
		out.append({"text": "Another piece from the bag", "icon": "bag", "tag": "%d" % rest.size(),
			"desc": "Work on a weapon or armor you are not wearing: reroll a perk or affix, or raise its Masterwork.",
			"action": func(): menu.push("Forge: choose a piece", func(): return p.all_gear().filter(func(g): return not front.has(g)).map(func(g): return _forge_row(menu, player, g)) + [_back_row(menu)])})
	if Materials.best_prime(p) == null:
		out.append({"text": "Raise a Prime weapon", "icon": "lock", "tag": "none yet", "disabled": true,
			"desc": "A Prime weapon can be raised to +%d, and learns an effect at +%s. The Spire Leviathan gives you one on your first clear, of the kind of weapon in your hands; after that they are rare drops (%s%% of weapons on Normal, more on harder modes)." % [
				Tuning.PRIME_MAX_LEVEL, ", +".join(Tuning.PRIME_EFFECT_LEVELS.map(func(v): return str(v))), str(snappedf(Tuning.PRIME_CHANCE[0] * 100.0, 0.1))]})
	var nchest := BuildTargets.chests(p)
	if nchest > 0:
		out.append({"text": "Targeted chests", "icon": "chest", "tag": "%d to open" % nchest,
			"desc": "Goal rewards. Open one, pick a theme (a status, a weapon family or an armor family) and it rolls Rare or better gear inside it, of the best grade you can use.",
			"action": func(): menu.push("Targeted chest: choose a kind", func(): return _forge_chest_kinds(menu, player))})
	var ncache := BuildTargets.caches(p)
	if ncache > 0:
		out.append({"text": "Themed Fault caches", "icon": "chest", "tag": "%d to open" % ncache,
			"desc": "Open one, pick a theme, and it holds a Mythic %s inside it. Every %dth timed Fault of tier %d or higher pays one; the next is %d away." % [
				Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE], Tuning.FAULT_CACHE_EVERY, Tuning.AETHERFORGE_TIER, FaultRun.to_next_cache(p)],
			"action": func(): menu.push("Fault cache: choose a kind", func(): return _forge_chest_kinds(menu, player, true))})
	# Step 223 (R3-18): the lab's schematics, once you have found one.
	var nsch := Schematics.known_ids(p).size()
	if nsch > 0:
		out.append({"text": "Schematics", "icon": "scrap", "tag": "%d known" % nsch,
			"desc": "Lab pieces you can craft for good: %d Lab Scrap and %d shards each. The perk is fixed; the rolls are random." % [
				Tuning.SCHEMATIC_COST.scrap, Tuning.SCHEMATIC_COST.shards],
			"action": func(): menu.push("Schematics", func(): return _forge_schematics(menu, player))})
	var stock := Shop.forge_stock()
	out.append({"text": "Buy Sapstones", "icon": "sapstone", "tag": "%d gold each" % Tuning.FORGE_SAPSTONE_PRICE, "tag_color": UiStyle.GOLD, "desc": stock.greeting,
		"action": func(): menu.push("Forge stock", func(): return _buy_page(menu, player, stock), stock.greeting)})
	out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
	return out


## The weapon in hand, then the other Primes, then worn armor.
static func _forge_rank(p: PlayerProgress, g: GearItem) -> int:
	return 0 if g == p.equipment.weapon else (1 if g.prime else 2)


static func _forge_row(menu: MenuScreen, player: PlayerController, g: GearItem) -> Dictionary:
	var open := _forge_open(player.progress, g)
	var fe := gear_entry(player, g, {"tag": "ascended" if g.is_ascended() else ("%d READY" % open if open > 0 else ""), "tag_color": UiStyle.gain() if open > 0 else UiStyle.DIM})
	fe.erase("compare")
	fe["disabled"] = g.is_ascended()
	fe["action"] = func(): menu.push(("Prime " if g.prime else "") + g.base_name(), func(): return _forge_piece(menu, player, g), "", false, Callable(), _on_anvil(g))
	return fe


static func _back_row(menu: MenuScreen) -> Dictionary:
	return {"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()}


## A weapon lies on the anvil while you work on it.
static func _on_anvil(g: GearItem) -> Dictionary:
	return {"paper": 2, "slots": false, "hold": g} if g.is_weapon() else {}


## How many kinds of work `p` could pay for on `g` right now.
static func _forge_open(p: PlayerProgress, g: GearItem) -> int:
	var n := 1 if Masterwork.blocker(p, g) == "" else 0
	if g.prime and PrimeUpgrade.blocker(g, p) == "":
		n += 1
	var t := Reroll.targets(g)
	return n + (1 if not t.is_empty() and Reroll.blocker(p, g, t[0]) == "" else 0)


## Step 707: one piece, and all the Forge can do to it, each with its price, what you have of it and where more comes from.
static func _forge_piece(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var p := player.progress
	var out: Array = []
	if g.prime:
		var next := g.prime_level + 1
		var top := next > Tuning.PRIME_MAX_LEVEL
		out.append(_work_row("Prime +%d" % g.prime_level if top else "Prime: raise to +%d" % next, "parts", "" if top else PrimeUpgrade.blocker(g, p), "max" if top else "%d Parts" % PrimeUpgrade.parts_needed(next),
			"Each level adds to its ATK, and +%s teach it an effect. Weapon Parts, and a Prime Heart at some levels. " % ", +".join(Tuning.PRIME_EFFECT_LEVELS.map(func(v): return str(v))) + _levels_move(g) + ("" if top else "\n\n" + Materials.cost_line(p, Materials.PARTS, PrimeUpgrade.parts_needed(next))
				+ ("\n" + Materials.cost_line(p, Materials.HEART, 1) if PrimeUpgrade.needs_material(next) else "")),
			func(): menu.push("Prime: %s" % g.display_name(), func(): return _forge_item(menu, player, g), "", false, Callable(), _on_anvil(g))))
	var mk := g.masterwork >= Tuning.MASTERWORK_MAX
	out.append(_work_row("Masterwork: Mk %d" % g.masterwork if mk else "Masterwork: Mk %d → %d" % [g.masterwork, g.masterwork + 1], "gold", "" if mk else Masterwork.blocker(p, g), "max" if mk else "%d gold" % Masterwork.gold_cost(g),
		"+%d%% to its own %s a Mk, up to Mk %d. Gold only, more each Mk. Lost if you sell or dismantle it%s." % [roundi(Tuning.MASTERWORK_PER_LEVEL * 100), "ATK" if g.is_weapon() else "armor stats", Tuning.MASTERWORK_MAX,
			"; a Prime Imprint can carry it to another weapon" if g.is_weapon() else ""] + ("" if mk else "\n\n" + Materials.price_line("Gold", p.gold, Masterwork.gold_cost(g))),
		func(): menu.push("Masterwork %s" % g.display_name(), func(): return _forge_masterwork_confirm(menu, player, g), "", false, Callable(), _on_anvil(g))))
	var targets := Reroll.targets(g)
	var bare := targets.is_empty()
	out.append(_work_row("Reroll a perk or affix", "sapstone", "nothing to reroll" if bare else Reroll.blocker(p, g, targets[0]), Sapstones.words(Sapstones.cost(g)),
		"It has no perk or affix. Gear you find or buy today rolls them; plain pieces from the old shops have none." if bare else "Change ONE of them; everything else stays. You see the new roll next to the old one and keep either.\n\n%s\n%s" % [
			Materials.cost_line(p, Sapstones.ID, Sapstones.cost(g)), Materials.price_line("Gold", p.gold, Reroll.gold_cost(g))],
		func(): menu.push("Reroll: %s" % g.display_name(), func(): return _forge_reroll_targets(menu, player, g), "", false, Callable(), _on_anvil(g)), bare))
	if g.is_weapon():
		var onto := PrimeUpgrade.imprint_targets(p, g).size() if g.prime else 0
		if onto > 0:
			out.append(_work_row("Imprint this Prime onto another weapon", "prime_heart", PrimeUpgrade.imprint_source_blocker(p, g), "%d to pick" % onto,
				"Use this one up to lift another %s weapon: its level and effect picks move over, and its Masterwork if you pay the gold.\n\n%s" % [Enums.WEAPON_TYPE_NAMES[g.weapon.type], Materials.cost_line(p, Materials.HEART, Tuning.PRIME_IMPRINT_HEARTS)],
				func(): menu.push("Imprint: the weapon to lift", func(): return _forge_imprint_to(menu, player, g)), PrimeUpgrade.imprint_source_blocker(p, g) != ""))
		var from := _imprint_sources(p, g)
		var held_back := PrimeUpgrade.imprint_held_back(p, g) if from.is_empty() else []
		if not held_back.is_empty():   # step 730: most often the one in your hand
			var src: GearItem = held_back[0].from
			out.append(_work_row("Lift it with your %s" % src.row_name(), "prime_heart", held_back[0].why, "",
				"Its level and effect picks can move to this weapon, for %s. It is used up, so it can't be worn or locked when you do." % Materials.amount(Materials.HEART, Tuning.PRIME_IMPRINT_HEARTS),
				func(): pass, true))
		if not from.is_empty():
			out.append(_work_row("Lift it with a Prime you have", "prime_heart", "", "%d to use up" % from.size(),
				"Use up another %s Prime: this weapon takes its level and effect picks, and its Masterwork if you pay the gold.\n\n%s" % [Enums.WEAPON_TYPE_NAMES[g.weapon.type], Materials.cost_line(p, Materials.HEART, Tuning.PRIME_IMPRINT_HEARTS)],
				func(): menu.push("Imprint: the Prime to use up", func(): return _imprint_sources(p, g).map(func(f): return _imprint_pick(menu, player, f, g, f, 1)) + [_back_row(menu)])))
	# Steps 410, 418: the Fault's two layers, for a Mythic.
	if p.overload_open and g.rarity >= Enums.Rarity.MYTHIC:
		for pure in [false, true]:
			var done := g.pure if pure else g.aetherforged
			var cut: bool = pure
			out.append(_work_row("Pure Cut" if pure else "Aetherforge", "pure_cut" if pure else "faultglass", "" if done else (PureCut.blocker(p, g) if pure else Aetherforge.blocker(p, g)),
				"done" if done else ("one Pure Cut" if pure else "%d Faultglass" % Tuning.AETHERFORGE_COST),
				"Sets its stat roll and every affix to the top of their range, once.\n\n%s" % Materials.cost_line(p, PureCut.CUT, 1) if pure else "+%d%% to its own %s, once. It never fails.\n\n%s" % [
					roundi(Tuning.AETHERFORGE_BONUS * 100), "ATK" if g.is_weapon() else "armor stats", Materials.cost_line(p, Aetherforge.GLASS, Tuning.AETHERFORGE_COST)],
				func(): menu.push("%s %s" % ["Pure-cut" if cut else "Aetherforge", g.base_name()], func(): return _forge_layer_confirm(menu, player, g, cut), "", false, Callable(), _on_anvil(g)), done))
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## One kind of work on a piece: what it is short of in words, else its price. It opens even when short: its page says more.
static func _work_row(text: String, icon: String, why: String, price: String, desc: String, go: Callable, off := false) -> Dictionary:
	return {"text": text, "icon": icon, "color": UiStyle.GOLD if why == "" and not off else UiStyle.AQUA, "tag": why if why != "" else price, "tag_color": UiStyle.loss() if why != "" else UiStyle.GOLD,
		"desc": desc, "disabled": off, "span": true, "action": go}


## Step 730: a better weapon doesn't mean starting again, and every page of a Prime says so.
static func _levels_move(g: GearItem) -> String:
	return "Its levels aren't stuck to it: a Prime Imprint moves them to another %s weapon for %s." % [Enums.WEAPON_TYPE_NAMES[g.weapon.type], Materials.amount(Materials.HEART, Tuning.PRIME_IMPRINT_HEARTS)]


## The Primes in the bag that could be used up to lift `to`.
static func _imprint_sources(p: PlayerProgress, to: GearItem) -> Array:
	return p.inventory.weapons().filter(func(f): return f.prime and PrimeUpgrade.imprint_source_blocker(p, f) == "" and PrimeUpgrade.imprint_targets(p, f).has(to))


static func _forge_masterwork_confirm(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var p := player.progress
	var why := Masterwork.blocker(p, g)
	return [
		{"text": Masterwork.next_text(g), "icon": "upgrade", "tag": why, "tag_color": UiStyle.loss(), "disabled": why != "",
			"desc": "To Mk %d from here: %d gold in all. You have %d gold." % [Tuning.MASTERWORK_MAX, Masterwork.cost_to_max(g), p.gold],
			"action": func():
				if not Masterwork.upgrade(p, g):
					menu.flash("Not yet: %s." % Masterwork.blocker(p, g))
					return
				player.recompute_stats()
				menu.flash("%s is now Mk %d." % [g.display_name(), g.masterwork])
				menu.refresh()},
		{"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()}]


## Step 420: the weapons of that type a Prime can move to, then the question.
static func _forge_imprint_to(menu: MenuScreen, player: PlayerController, from: GearItem) -> Array:
	var out := PrimeUpgrade.imprint_targets(player.progress, from).map(func(to): return _imprint_pick(menu, player, from, to, to, 2))
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## One Imprint, `from` onto `to`, as the row of `shown` (the one you pick). `backs`: pages to leave once it is done.
static func _imprint_pick(menu: MenuScreen, player: PlayerController, from: GearItem, to: GearItem, shown: GearItem, backs: int) -> Dictionary:
	var why := PrimeUpgrade.imprint_blocker(player.progress, from, to)
	var atk := roundi(to.shown_atk() * PrimeUpgrade.atk_mult(from.prime_level) / (PrimeUpgrade.atk_mult(to.prime_level) if to.prime else 1.0))
	var fe := gear_entry(player, shown, {"tag": "no Prime Heart" if why != "" else "ATK %d → %d" % [roundi(to.shown_atk()), atk]})
	fe.erase("compare")
	if why == "" and PrimeUpgrade.tech_warning(player.progress, to) != "":
		fe["tag"] = "%s · needs tech %d" % [fe.tag, to.weapon.tech_required()]
		fe["tag_color"] = UiStyle.loss()
	fe["disabled"] = why != ""
	fe["action"] = func():
		if from.masterwork > to.masterwork:   # step 706: its Mks can come too, for the gold between the two weapons
			menu.push("%s → %s" % [from.base_name(), to.base_name()], func(): return [true, false].map(func(c): return _imprint_row(menu, player, from, to, c, backs + 1)) + [_back_row(menu)])
		else:
			_ask_imprint(menu, player, from, to, false, backs)
	return fe


static func _imprint_row(menu: MenuScreen, player: PlayerController, from: GearItem, to: GearItem, carry: bool, backs: int) -> Dictionary:
	var p := player.progress
	var why := PrimeUpgrade.imprint_blocker(p, from, to, carry)
	var fee := PrimeUpgrade.carry_gold(from, to)
	return {"text": "Imprint, and bring Mk %d" % from.masterwork if carry else "Imprint without it", "icon": "upgrade",
		"tag": why if why != "" else ("%d gold" % fee if carry else "Mk %d is lost" % from.masterwork), "tag_color": UiStyle.loss() if why != "" or not carry else UiStyle.GOLD, "disabled": why != "",
		"desc": "%s\n%s" % [Materials.cost_line(p, Materials.HEART, Tuning.PRIME_IMPRINT_HEARTS), Materials.price_line("Gold", p.gold, fee) + " It is what Mk %d costs on the new weapon, less what it cost on the old one." % from.masterwork
			if carry else "%s keeps its own Mk %d." % [to.base_name(), to.masterwork]],
		"action": func(): _ask_imprint(menu, player, from, to, carry, backs)}


static func _ask_imprint(menu: MenuScreen, player: PlayerController, from: GearItem, to: GearItem, carry: bool, backs: int) -> void:
	var p := player.progress
	var gone: Array = (["Mk %d" % from.masterwork] if from.masterwork > 0 and not carry else []) + from.layers()
	var price := Materials.amount(Materials.HEART, Tuning.PRIME_IMPRINT_HEARTS) + (" and %d gold" % PrimeUpgrade.carry_gold(from, to) if carry else "")
	menu.ask("Imprint %s?" % to.base_name(), _sentences(["Your %s is used up for good." % from.row_name(), "Lost with it: %s." % ", ".join(gone) if not gone.is_empty() else "", Shop.chips_line(from),
		"%s becomes Prime +%d%s, for %s." % [to.base_name(), from.prime_level, " at Mk %d" % from.masterwork if carry else "", price], PrimeUpgrade.tech_warning(p, to), Loadouts.note(p, from)]),
		"Yes, imprint it", "No, keep both", func():
			if not PrimeUpgrade.imprint(p, from, to, carry):
				return
			player.recompute_stats()
			menu.play_forge("reroll")
			menu.flash("%s is Prime +%d%s." % [to.base_name(), to.prime_level, ", Mk %d" % to.masterwork if carry else ""])
			for i in backs:
				menu.back())


## Steps 410, 418: the Forge's two Mythic layers, Aetherforge (Faultglass) and Pure Cut (`pure`).
static func _forge_layer_confirm(menu: MenuScreen, player: PlayerController, g: GearItem, pure: bool) -> Array:
	var p := player.progress
	var why := PureCut.blocker(p, g) if pure else Aetherforge.blocker(p, g)
	var row := {"text": "Pure-cut: every roll to its top", "desc": _pure_text(p, g)} if pure else {
		"text": "Aetherforge: +%d%% %s" % [roundi(Tuning.AETHERFORGE_BONUS * 100), "ATK" if g.is_weapon() else "armor stats"],
		"desc": "Takes %d Faultglass; you have %d. It works on the piece's own stats, not its affixes or chips. Once per piece, for good." % [
			Tuning.AETHERFORGE_COST, Aetherforge.glass(p)] + "\n" + Materials.cost_line(p, Aetherforge.GLASS, Tuning.AETHERFORGE_COST)}
	row.merge({"icon": "upgrade", "tag": why, "tag_color": UiStyle.loss(), "disabled": why != "",
		"action": func():
			if not (PureCut.cut(p, g) if pure else Aetherforge.forge(p, g)):
				menu.flash("Not yet: %s." % (PureCut.blocker(p, g) if pure else Aetherforge.blocker(p, g)))
				return
			player.recompute_stats()
			player.refresh_weapon_look(g)
			menu.play_forge("reroll")
			menu.flash("%s is %s." % [g.base_name(), "Pure-cut" if pure else "Aetherforged"])
			menu.back()})
	return [row, {"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()}]


static func _pure_text(p: PlayerProgress, g: GearItem) -> String:
	var lines: Array[String] = ["Stat roll %d%% → %d%%" % [roundi(g.stat_roll * 100), roundi(maxf(g.stat_roll, Tuning.STAT_ROLL[g.rarity][1]) * 100)]]
	for a in g.affixes:
		lines.append("%s → %s" % [Reroll.affix_text(a), Reroll.affix_text(PureCut.topped(a, g.grade()))])
	return "%s\n\nTakes one Pure Cut; you have %d. Later rerolls keep every affix at its top. Once per piece, and a shatter does not give the Pure Cut back." % ["\n".join(lines), PureCut.count(p)]


## Step 223 (R3-18): the schematics page. Each row crafts its piece after a question; the blocker text is the tag.
static func _forge_schematics(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	for id in Schematics.known_ids(p):
		var why := Schematics.blocker(p, id)
		var d: Dictionary = Schematics.DATA[id]
		out.append({"text": Schematics.display_name(id), "icon": "upgrade", "tag": why if why != "" else "craft",
			"tag_color": UiStyle.loss() if why != "" else UiStyle.gain(), "disabled": why != "",
			"desc": "%s %s: %s %s. %s" % [d.hint, d.family, ArmorPerks.display_name(d.perk), ArmorPerks.describe(d.perk),
				"\n%s\n%s" % [Materials.cost_line(p, Tuning.LAB_SCRAP, Schematics.scrap_cost(id)), Materials.price_line("Shards", Shardkeeper.total(p), Schematics.shard_cost(id))]],
			"action": func(): menu.ask("Craft %s?" % Schematics.display_name(id),
				"Costs %d Lab Scrap and %d shards." % [Schematics.scrap_cost(id), Schematics.shard_cost(id)],
				"Yes, craft it", "No", func():
					var g := Schematics.craft(p, player.rng, id)
					menu.flash("Crafted %s." % g.display_name() if g != null else "Not yet: %s." % Schematics.blocker(p, id))
					menu.refresh())})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## Step 165 (B10): the perk and affixes of a piece, one to reroll.
static func _forge_reroll_targets(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var p := player.progress
	var out: Array = []
	for t in Reroll.targets(g):
		var target: Dictionary = t
		out.append({"text": Reroll.target_name(g, target), "icon": "stats",
			"tag": "%d gold" % Reroll.gold_cost(g), "tag_color": UiStyle.GOLD,
			"desc": "Reroll only this. Everything else on the item is locked.\n%s" % _reroll_cost_text(p, g),
			"action": func(): menu.push("Reroll", func(): return _forge_reroll_pay(menu, player, g, target, {}))})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


static func _reroll_cost_text(p: PlayerProgress, g: GearItem) -> String:
	var s := "Cost: %d gold + %s (you have %d)" % [Reroll.gold_cost(g), Sapstones.words(Sapstones.cost(g)), Sapstones.count(p)]
	return s + ". Rerolled %d× so far." % g.rerolls


## `state` holds the pending roll once paid ({"result": ..., "old": ...}); keeping either one ends the page.
static func _forge_reroll_pay(menu: MenuScreen, player: PlayerController, g: GearItem, t: Dictionary, state: Dictionary) -> Array:
	var p := player.progress
	var out: Array = []
	if state.has("result"):
		var old_txt := Reroll.result_text(g, state.old)
		var new_txt := Reroll.result_text(g, state.result)
		var both := "Now: %s\nNew: %s" % [old_txt, new_txt]
		out.append({"text": "Now: " + Reroll.result_name(g, state.old), "icon": "lock", "disabled": true,
			"desc": "What it has now.\n%s\n\n%s" % [old_txt, "Compare:\n" + both]})
		out.append({"text": "New: " + Reroll.result_name(g, state.result), "icon": "upgrade", "color": UiStyle.GOLD, "disabled": true,
			"desc": "What the roll gave.\n%s\n\n%s" % [new_txt, "Compare:\n" + both]})
		out.append({"text": "Keep the new roll", "icon": "upgrade", "color": UiStyle.GOLD,
			"desc": "Keep: %s\nGone for good: %s" % [Reroll.result_text(g, state.result), Reroll.result_text(g, state.old)],
			"action": func():
				Reroll.apply(g, t, state.result)
				player.recompute_stats()
				menu.flash("Kept: %s." % Reroll.result_text(g, state.result))
				menu.back()
				menu.back()})
		out.append({"text": "Keep the old one", "icon": "back",
			"desc": "Keep: %s\nThe price is spent either way." % Reroll.result_text(g, state.old),
			"action": func():
				menu.flash("Kept the old roll.")
				menu.back()
				menu.back()})
		return out
	var why := Reroll.blocker(p, g, t)
	out.append({"text": "Pay %s + %d gold" % [Sapstones.words(Sapstones.cost(g)), Reroll.gold_cost(g)], "icon": "upgrade", "tag": why, "tag_color": UiStyle.loss(), "disabled": why != "",
			"desc": "Rolls %s anew. You see the result before you choose.\n\n%s\n%s" % [Reroll.target_name(g, t), Materials.price_line("Gold", p.gold, Reroll.gold_cost(g)),
				Materials.cost_line(p, Sapstones.ID, Sapstones.cost(g))],
			"action": func():
				state.old = Reroll.current(g, t)
				if Reroll.pay(p, g, t):
					var rng := RandomNumberGenerator.new()
					Sim.reseed(rng)
					state.result = Reroll.roll_new(rng, g, t)
					menu.play_forge("reroll")
					menu.refresh()
				else:
					state.erase("old")
					menu.flash("Not yet: %s." % why)})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## `cache`: a themed Fault cache (step 410) instead of a goal chest; the same themes.
static func _forge_chest_kinds(menu: MenuScreen, player: PlayerController, cache := false) -> Array:
	var kinds := [["A status", "status", BuildTargets.statuses()], ["A weapon family", "wfam", BuildTargets.weapon_families()],
		["An armor family", "afam", BuildTargets.armor_families(player.progress)]]
	var out: Array = []
	for k in kinds:
		var themes: Array = k[2]
		out.append({"text": k[0], "icon": "bag", "desc": "Pick %s theme for the %s." % [String(k[0]).to_lower(), "cache" if cache else "chest"],
			"action": func(): menu.push(k[0], func(): return _forge_chest_themes(menu, player, themes, cache))})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


static func _forge_chest_themes(menu: MenuScreen, player: PlayerController, themes: Array, cache := false) -> Array:
	var p := player.progress
	var out: Array = []
	var why := BuildTargets.cache_blocker(p) if cache else BuildTargets.chest_blocker(p)
	for t in themes:
		var theme: Dictionary = t
		out.append({"text": theme.name, "icon": "bag", "tag": why, "tag_color": UiStyle.loss(), "disabled": why != "",
			"desc": "Opens one cache: a Mythic %s in this theme, with a perk." % Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE] if cache else "Opens one chest: Rare or better gear in this theme, with a perk. %s" % BuildTargets.chest_grade_text(p, theme),
			"action": func():
				var rng := RandomNumberGenerator.new()
				Sim.reseed(rng)
				var g := BuildTargets.open_cache(p, theme, rng) if cache else BuildTargets.open_chest(p, theme, rng)
				if g:
					menu.flash("The %s held %s." % ["cache" if cache else "chest", g.full_name()])
					menu.back()
					menu.back()
					menu.refresh()})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


static func _push_pick(menu: MenuScreen, player: PlayerController, g: GearItem, tier: int) -> void:
	menu.push("+%d: pick an effect" % Tuning.PRIME_EFFECT_LEVELS[tier], func(): return _forge_pick(menu, player, g, tier), "", false, Callable(), _on_anvil(g))


## Step 730: a tier's two effects side by side, the first time. Free; going back picks nothing and keeps it free.
static func _forge_pick(menu: MenuScreen, player: PlayerController, g: GearItem, tier: int) -> Array:
	var p := player.progress
	var out := []
	for opt in 2:
		var says := PrimeEffects.text(g.weapon.type, tier, opt, g.weapon.family)
		var why := PrimeEffects.blocker(g, tier, opt, p)
		var pick: int = opt
		out.append({"text": says, "icon": "stats", "color": UiStyle.GOLD, "tag": why if why != "" else "pick", "tag_color": UiStyle.loss() if why != "" else UiStyle.gain(),
			"disabled": why != "", "span": true, "desc": "Free now. Changing it later costs %d gold." % Tuning.PRIME_SWITCH_FEE[tier],
			"action": func():
				if PrimeEffects.choose(g, tier, pick, p):
					player.recompute_stats()
					menu.back()
					menu.flash("+%d effect: %s" % [Tuning.PRIME_EFFECT_LEVELS[tier], says])})
	out.append({"text": "Decide later", "icon": "back", "desc": "It stays free. Until you pick: %s." % PrimeEffects.text(g.weapon.type, tier, PrimeEffects.chosen(g, tier), g.weapon.family),
		"action": func(): menu.back()})
	return out


## A Prime weapon's page: the next level with its whole price (step 706: Weapon Parts, and a Prime Heart at four of them).
static func _forge_item(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var p := player.progress
	var out: Array = []
	var next := g.prime_level + 1
	var why := PrimeUpgrade.blocker(g, p)
	var info: Array[String] = []
	if next <= Tuning.PRIME_MAX_LEVEL:
		var need := PrimeUpgrade.parts_needed(next)
		info.append("ATK %d → %d." % [roundi(g.shown_atk()), roundi(g.shown_atk() * PrimeUpgrade.atk_mult(next) / PrimeUpgrade.atk_mult(g.prime_level))])
		info.append(Materials.cost_line(p, Materials.PARTS, need))
		if PrimeUpgrade.needs_material(next):
			info.append(Materials.cost_line(p, Materials.HEART, 1))
		var idx: int = Tuning.PRIME_EFFECT_LEVELS.find(next)
		if idx >= 0:
			info.append("Then you pick one: %s, or %s." % [PrimeEffects.text(g.weapon.type, idx, 0, g.weapon.family), PrimeEffects.text(g.weapon.type, idx, 1, g.weapon.family)])
		info.append(_levels_move(g))
		var have := Materials.count(p, Materials.PARTS)
		out.append({"header": true, "disabled": true, "text": "Weapon Parts %d / %d" % [have, need] + ("  ·  Prime Heart %d / 1" % Materials.count(p, Materials.HEART) if PrimeUpgrade.needs_material(next) else ""),
			"tag": "", "desc": "", "meter": [have, need]})
	out.append({"text": "Upgrade to +%d" % next if next <= Tuning.PRIME_MAX_LEVEL else "Prime +%d" % g.prime_level, "tag": why, "tag_color": UiStyle.loss(), "icon": "upgrade", "color": UiStyle.GOLD, "desc": "\n".join(info),
		"disabled": why != "", "span": true,
		"action": func():
			if PrimeUpgrade.upgrade(g, p):
				player.recompute_stats()
				var tier: int = Tuning.PRIME_EFFECT_LEVELS.find(g.prime_level)
				if tier >= 0 and PrimeEffects.unpicked(g, tier):   # step 730: a real choice, not one made for you
					_push_pick(menu, player, g, tier)
				menu.flash("%s is now +%d!" % [g.display_name().split(" +")[0], g.prime_level])
			else:
				menu.flash("Not yet: %s." % PrimeUpgrade.blocker(g, p))})
	# Step 160 (B9): each unlocked tier offers two effects; the first pick is free, a switch costs gold.
	for tier in Tuning.PRIME_EFFECT_LEVELS.size():
		if not PrimeEffects.unlocked(g, tier):
			continue
		if PrimeEffects.unpicked(g, tier):
			var t: int = tier
			out.append({"text": "+%d effect: pick one of two" % Tuning.PRIME_EFFECT_LEVELS[tier], "tag": "free", "tag_color": UiStyle.gain(), "icon": "stats", "color": UiStyle.GOLD, "span": true,
				"desc": "You haven't picked yet. Until you do: %s." % PrimeEffects.text(g.weapon.type, tier, PrimeEffects.chosen(g, tier), g.weapon.family),
				"action": func(): _push_pick(menu, player, g, t)})
			continue
		var cur := PrimeEffects.chosen(g, tier)
		var other := 1 - cur
		var why2 := PrimeEffects.blocker(g, tier, other, p)
		var fee := PrimeEffects.switch_fee(g, tier)
		var tg := "free" if fee == 0 else "%d gold" % fee
		out.append({"text": "+%d effect: %s" % [Tuning.PRIME_EFFECT_LEVELS[tier], PrimeEffects.text(g.weapon.type, tier, cur, g.weapon.family)],
			"tag": why2 if why2 != "" else tg, "tag_color": UiStyle.loss() if why2 != "" else UiStyle.GOLD, "icon": "stats",
			"desc": "Switch to: %s\nFee %s (the first pick of a tier is free)." % [PrimeEffects.text(g.weapon.type, tier, other, g.weapon.family), tg],
			"disabled": why2 != "", "span": true,
			"action": func():
				if PrimeEffects.choose(g, tier, other, p):
					player.recompute_stats()
					menu.flash("+%d effect: %s" % [Tuning.PRIME_EFFECT_LEVELS[tier], PrimeEffects.text(g.weapon.type, tier, other, g.weapon.family)])
					menu.refresh()
				else:
					menu.flash("Not yet: %s." % why2)})
	if next <= Tuning.PRIME_MAX_LEVEL:
		var spare := PrimeUpgrade.spares(p)
		out.append({"text": "Dismantle spare weapons", "icon": "bag", "span": true, "disabled": p.inventory.weapons().is_empty(),
			"tag": "%d plain ones: %d Parts" % [spare.size(), spare.reduce(func(a, w): return a + Dismantle.parts(w), 0)], "tag_color": UiStyle.AQUA,
			"desc": "Opens your bag's marking page with the plain spare weapons marked: not worn, locked, in a loadout, Prime, Epic or better, or Delta or better. Look them over, then dismantle them all at once. Nothing happens until you say so.",
			"action": func():
				_marks.clear()
				_marks.marked.append_array(spare)
				menu.push("Mark to sell or dismantle", func(): return _mark_page(menu, player))})
	return out


# --- Mode Stone (GDD 10) ------------------------------------------------------------------

static func open_modes(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	menu.hero = player
	menu.footer = footer_for(player)
	menu.open("Mode Stone", func(): return _modes_page(menu, player, scene),
		"Your level, tech, gear and records carry across modes.")
	menu.dress(PAPER_MODES)


static func _modes_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var p := player.progress
	var out: Array = []
	var notes := [
		"Enemies: %s. The Spire as you know it.",
		"Enemies: %s, more Rares and Elites, an extra enemy in every wave, drops up to Delta (Prime 1.5%%, Mythic possible) and a hidden room behind a cracked wall.",
		"Enemies: %s, the most Rares and Elites, faster siege walkers, a Leviathan that fights quicker with more mire, drops up to Epsilon, Gamma chips and Prime 3%%.",
		"Enemies: %s, hits ×2.8, Rares and Elites everywhere, the fastest siege walkers, a Leviathan with eight mires and little rest, harsher floor traps, drops up to Zeta and the rare Omega, Gamma chips and Prime 5%%.",
	]
	for m in Enums.Mode.values():
		var levels := Difficulty.level_text(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, m)
		var open: bool = p.mode_unlocked(m)
		var current: bool = scene.mode == m
		var why := ""
		if m == Enums.Mode.HARD and not p.mode_unlocked(m):
			why = "Sovereign on Normal"
		elif m == Enums.Mode.VERY_HARD and not p.mode_unlocked(m):
			why = "Sovereign on Hard"
		elif m == Enums.Mode.NIGHTMARE and not p.mode_unlocked(m):
			why = "Sovereign on Very Hard"
		out.append({"text": Enums.MODE_NAMES[m], "tag": why, "icon": "mode" if open else "lock", "badge": "CURRENT" if current else "",
			"color": [UiStyle.TEXT, UiStyle.GOLD, UiStyle.loss(), UiStyle.danger()][m],
			"subtitle": "Enemies: %s" % levels,
			"desc": notes[m] % levels + ("" if open else "\n\nOpens when the Zenith Sovereign falls on %s." % Enums.MODE_NAMES[m - 1]),
			"disabled": not open,
			"action": func():
				if current:
					menu.flash("Already on %s." % Enums.MODE_NAMES[m])
				elif scene.set_mode(m):
					menu.close()
				else:
					menu.flash("Not unlocked yet.")})
	var best := OverloadLadder.best_any(p)
	out.append({"text": "Overload", "icon": "mode" if p.overload_open else "lock", "color": UiStyle.danger(),
		"tag": ("best %d" % best if best > 0 else "") if p.overload_open else "Sovereign on Nightmare",
		"subtitle": "Past Nightmare, with no end", "disabled": not p.overload_open,
		"desc": "Pick a dungeon you have cleared and a level. That dungeon is Nightmare with every enemy harder still, and pays more for it. One run each time; the field and your mode stay as they are."
			+ ("" if p.overload_open else "\n\nOpens when the Zenith Sovereign falls on Nightmare."),
		"action": func():
			var st := {"dungeon": &"", "name": "", "level": 1}
			menu.push("Overload", func(): return _overload_page(menu, player, scene, st),
				"Harder at every level, with no end. Each dungeon keeps its own best.")})
	out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
	return out


## Overload (GDD 10, step 400): a cleared dungeon, then its level, then arm it, as the Distortion Engine does.
## `scene` needs arm_overload(id, n).
static func _overload_page(menu: MenuScreen, player: PlayerController, scene: Node, st: Dictionary) -> Array:
	var p := player.progress
	var out: Array = []
	var top := OverloadLadder.top_pick(p)
	if st.dungeon == &"":
		for e in OverloadLadder.dungeons(p):
			var had := OverloadLadder.best(p, e.id)
			out.append({"text": e.name, "icon": "map", "tag": "best %d" % had if had > 0 else "",
				"desc": "Choose a level for the %s." % e.name,
				"action": func():
					st.dungeon = e.id
					st.name = e.name
					st.level = clampi(had + 1, 1, top)
					menu.refresh()})
		if out.is_empty():
			out.append({"text": "No dungeon cleared yet", "icon": "lock", "disabled": true, "desc": "Clear a dungeon first."})
		out.append({"text": "Back", "icon": "quit", "desc": "", "action": func(): menu.back()})
		return out
	var n: int = st.level
	out.append({"text": "Start Overload %d" % n, "icon": "mode", "color": UiStyle.danger(), "badge": st.name.to_upper(),
		"desc": "%s\n\nReady this level, then walk to the dungeon through its field to enter." % OverloadLadder.describe(n),
		"action": func():
			if scene.arm_overload(st.dungeon, n):
				menu.close()
			else:
				menu.flash("Not open yet.")})
	for by in [1, 5, -1, -5]:
		var to := clampi(n + by, 1, top)
		out.append({"text": "%s by %d" % ["Raise" if by > 0 else "Lower", absi(by)], "icon": "mode",
			"tag": "Overload %d" % to if to != n else ("highest" if by > 0 else "lowest"), "disabled": to == n,
			"desc": "%s\n\nYou can start up to %d levels past your best clear in any dungeon (now %d)." % [
				OverloadLadder.describe(to), Tuning.OVERLOAD_REACH, top],
			"action": func():
				st.level = to
				menu.refresh()})
	out.append({"text": "Back", "icon": "quit", "desc": "", "action": func():
		st.dungeon = &""
		menu.refresh()})
	return out


# --- Distortion Engine (GDD 22, plan row B13) ------------------------------------------------

## The camp's Distortion Engine: pick a dungeon you have cleared and a mode (Hard or higher), see the
## roll (modifiers, curses, distortion value), reroll it once for shards, then arm it. Arming only
## readies it: you still walk to the dungeon through its field. `scene` needs distortable(),
## arm_distortion(d) and an rng.
static func open_distorter(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	var st := {"dungeon": &"", "mode": -1, "roll": null}
	menu.footer = footer_for(player)
	menu.open("Distortion Engine", func(): return _distort_page(menu, player, scene, st),
		"Distort a dungeon you have cleared: harder rolls pay more. Curses last the whole run.")


static func _distort_page(menu: MenuScreen, player: PlayerController, scene: Node, st: Dictionary) -> Array:
	var p := player.progress
	var out: Array = []
	if st.dungeon == &"":
		var list: Array = scene.distortable()
		for e in list:
			var best := int(p.kills.get(Distortion.best_key(e.id), 0))
			out.append({"text": e.name, "icon": "map", "tag": "best %d" % best if best > 0 else "",
				"desc": "Choose a mode for the %s." % e.name,
				"action": func():
					st.dungeon = e.id
					menu.refresh()})
		if list.is_empty():
			out.append({"text": "Nothing to distort yet", "icon": "lock", "disabled": true,
				"desc": "Clear a dungeon first: the Engine only bends places you have mastered."})
	elif st.roll == null:
		for m in Enums.Mode.values():
			if not Distortion.mode_ok(m):
				continue
			var open: bool = p.mode_unlocked(m) and p.dungeon_mode_cleared(m, st.dungeon)   # step 341: the chain and this dungeon
			out.append({"text": Enums.MODE_NAMES[m], "icon": "mode" if open else "lock",
				"tag": "" if open else "locked", "disabled": not open,
				"color": [UiStyle.TEXT, UiStyle.GOLD, UiStyle.loss(), UiStyle.danger()][m],
				"desc": "%d modifiers, %d curse%s." % [Distortion.mod_count(m), Distortion.curse_count(m),
					"" if Distortion.curse_count(m) == 1 else "s"],
				"action": func():
					st.mode = m
					st.roll = Distortion.roll(scene.rng, st.dungeon, m)
					menu.refresh()})
		out.append({"text": "Back", "icon": "quit", "desc": "", "action": func():
			st.dungeon = &""
			menu.refresh()})
	else:
		var d: Distortion = st.roll
		out.append({"text": "Distortion %d" % d.value(), "icon": "mode", "badge": Enums.MODE_NAMES[d.mode].to_upper(),
			"color": UiStyle.GOLD, "disabled": true,
			"desc": "Enemy shards, XP and gold ×%.2f. The boss drops an Aether Core %d%% of the time." % [
				d.reward_mult(), roundi(d.core_chance() * 100.0)]})
		for id in d.mods:
			out.append({"text": Distortion.MODS[id].name, "icon": "enemy", "disabled": true,
				"tag": "+%d" % int(Distortion.MODS[id].value), "desc": Distortion.MODS[id].line})
		for id in d.curses:
			out.append({"text": "Curse: " + Distortion.CURSES[id].name, "icon": "hazard", "disabled": true,
				"tag": "+%d" % int(Distortion.CURSES[id].value), "color": UiStyle.loss(), "desc": Distortion.CURSES[id].line})
		out.append({"text": "Arm it", "icon": "map", "desc": "Ready this roll. Walk to the dungeon through its field to enter.",
			"action": func():
				scene.arm_distortion(d)
				menu.close()})
		var cost := Tuning.DISTORT_REROLL_SHARDS
		out.append({"text": "Reroll", "icon": "shard", "tag": "spent" if d.rerolled else "%d shards" % cost,
			"disabled": d.rerolled, "desc": "Roll again, once, for %d carried shards." % cost,
			"action": func():
				if p.shards_carried < cost:
					menu.flash("Not enough carried shards.")
				elif d.reroll(scene.rng):
					p.shards_carried -= cost
					menu.refresh()})
		out.append({"text": "Back", "icon": "quit", "desc": "", "action": func():
			st.roll = null
			menu.refresh()})
		return out
	out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
	return out


# --- The Long Wager (step 397, GDD 23) ---------------------------------------------------------

## The camp's table: the rules in short, your marks, and a mode to start on.
static func open_wager(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	menu.footer = footer_for(player)
	menu.open("The Long Wager", func(): return _wager_page(menu, player, scene),
		"Endless waves, one pot. Push on and risk it all, or cash out and keep it.")


static func _wager_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var p := player.progress
	var out: Array = []
	var rules := "Clear a wave and its pay joins the pot. Then choose: take one of three burdens and fight a harder wave for more, or cash out. Fall during a wave and the whole pot is lost. You keep the XP, and you lose no shards.\n\nYour gear is locked while you play, and a run allows %d disk uses." % Tuning.WAGER_DISKS
	var theme := WagerSpoils.theme(p)
	var relic := WagerSpoils.relic(p)
	if p.wager_open():   # step 736: what you play for
		out.append(header_row("You play for", 1 if relic == null else 2, "gold", UiStyle.GOLD))
		out.append({"text": theme.name, "icon": "board" if BuildTargets.is_armor(theme) else "weapon", "subtitle": "One piece that grows with the waves",
			"tag": "change", "color": UiStyle.GOLD, "desc": _wager_prize_text(p, theme),
			"action": func(): menu.push("Name your prize", func(): return _wager_prizes(menu, p))})
		out.append({"text": relic.display_name if relic != null else "No relic", "icon": "relic", "tag": "change" if relic != null else "",
			"subtitle": "Won under %s" % WagerMods.title(relic.wager) if relic != null else "", "color": UiStyle.GOLD,
			"desc": _wager_relic_text(relic) if relic != null else ("You have every relic of the Wager." if WagerSpoils.relics().all(func(r): return r.owned_by(p)) else "You play for none. Choose one here."),
			"action": func(): menu.push("Name a relic", func(): return _wager_relic_list(menu, player))})
		out.append(header_row("Start on", Enums.Mode.values().filter(func(m): return p.mode_unlocked(m)).size(), "mode"))
	for m in Enums.Mode.values():
		var open: bool = p.wager_open() and p.mode_unlocked(m)
		var best: int = p.wager_best[m]
		out.append({"text": Enums.MODE_NAMES[m], "icon": "mode" if open else "lock",
			"tag": "locked" if not open else ("best wave %d" % best if best > 0 else ""), "disabled": not open,
			"subtitle": "Pays x%s" % String.num(Tuning.WAGER_MODE_PAY[m], 1),
			"color": [UiStyle.TEXT, UiStyle.GOLD, UiStyle.loss(), UiStyle.danger()][m],
			"desc": "%s\n\nYour %s here: %s, up to %s grade.\n\n%s" % [rules, theme.name, WagerPrize.ladder_text(m), Enums.GRADE_NAMES[WagerPrize.grade_of(p, theme, m)], WagerCup.words(p)] if p.wager_open() else "Beat the Zenith Sovereign once, on any mode, to be let in.\n\n" + rules,
			"action": func():
				menu.close()
				ScreenTransition.run(scene, player, "The Long Wager", func(): scene.enter_wager(player, m))})
	out.append({"text": "Wagermarks", "icon": "gold", "tag": WagerRun.marks(p.wagermarks), "disabled": true,
		"desc": "What the wager pays. They buy a relic you once had in a pot and lost: %s marks each, on the relic page above." % WagerRun.marks(Tuning.WAGER_RELIC_PRICE)})
	out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
	return out


## The prize's ladder and its grade on each mode you have open.
static func _wager_prize_text(p: PlayerProgress, theme: Dictionary) -> String:
	var lines: Array[String] = ["One %s joins the pot and grows while you stay in. It is lost if you fall." % theme.name]
	for m in Enums.Mode.values():
		if p.mode_unlocked(m):
			lines.append("%s, %s grade: %s." % [Enums.MODE_NAMES[m], Enums.GRADE_NAMES[WagerPrize.grade_of(p, theme, m)], WagerPrize.ladder_text(m)])
	lines.append("The grade is the best you can use, up to what the mode drops.")
	return "\n\n".join(lines)


static func _wager_relic_text(r: RelicDef) -> String:
	return "%s.\n\nCarry %s for %d waves and it joins the pot, from wave %d on. That burden is always among the offers until you take it. Cash out and the relic is yours." % [
		r.description, WagerMods.title(r.wager), Tuning.WAGER_RELIC_CARRY, Tuning.WAGER_RELIC_WAVE]


static func _wager_prizes(menu: MenuScreen, p: PlayerProgress) -> Array:
	var out: Array = []
	var now: String = WagerSpoils.theme(p).id
	for group in [["Weapons", "weapon", BuildTargets.weapon_families()], ["Armor", "board", BuildTargets.armor_families(p)]]:
		out.append(header_row(group[0], group[2].size(), group[1]))
		for t in group[2]:
			out.append({"text": t.name, "icon": group[1], "equipped": t.id == now, "desc": _wager_prize_text(p, t),
				"action": func():
					WagerSpoils.pledge_prize(p, t.id)
					menu.back()})
	return out


static func _wager_relic_list(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	var now := WagerSpoils.relic(p)
	for r in WagerSpoils.relics():
		var mine: bool = r.owned_by(p)
		out.append({"text": r.display_name, "icon": "relic", "color": UiStyle.GOLD, "subtitle": "Won under %s" % WagerMods.title(r.wager),
			"tag": "yours" if mine else "", "disabled": mine, "equipped": r == now or (now != null and r.id == now.id), "desc": _wager_relic_text(r),
			"action": func():
				WagerSpoils.pledge_relic(p, String(r.id))
				menu.back()})
	var left := WagerSpoils.relics().filter(func(r): return not r.owned_by(p))
	if not left.is_empty():
		out.append({"text": "No relic", "icon": "relic", "equipped": now == null, "desc": "Play for marks and gear alone. No burden is forced among the offers.",
			"action": func():
				WagerSpoils.pledge_relic(p, WagerSpoils.NO_RELIC)
				menu.back()})
		out.append(header_row("Buy with marks", left.size(), "gold", UiStyle.GOLD))
	for r in left:
		var why := WagerSpoils.buy_blocker(p, r)
		out.append({"text": "Buy %s" % r.display_name, "icon": "gold", "tag": "%s marks" % WagerRun.marks(Tuning.WAGER_RELIC_PRICE), "disabled": why != "",
			"subtitle": why, "desc": "%s.\n\nFor sale once it has been in a pot of yours. You have %s marks." % [r.description, WagerRun.marks(p.wagermarks)],
			"action": func():
				if WagerSpoils.buy(p, r):
					player.refresh_relics()
					Sfx.ui("ui_confirm", -6.0)
					menu.refresh()})
	return out


# --- Aether Faults (step 401; GDD 11) ---------------------------------------------------------

## The camp's Fault gate: pick a tier up to your key's and go in. `scene` needs enter_fault(player, tier).
static func open_fault(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	var st := {"tier": FaultRun.key_of(player.progress)}
	menu.footer = footer_for(player)
	menu.open("Aether Fault", func(): return _fault_page(menu, player, scene, st),
		"A race against the clock. Close it in time and your key opens a harder one.")


static func _fault_page(menu: MenuScreen, player: PlayerController, scene: Node, st: Dictionary) -> Array:
	var p := player.progress
	var out: Array = []
	var key := FaultRun.key_of(p)
	var rules := "Rooms from the dungeons you have cleared, on a clock of %d minutes. Each room you clear fills the meter; Elites add more. A full meter wakes the Warden. Beat it with time left and your key climbs 1 to 3 tiers and you get a chip attempt of that tier; too late and it keeps its tier, but the run still pays. From tier %d, a Fault closed in time also pays a Faultglass, and every %dth a themed cache: a Mythic %s of a kind you pick. From tier %d it can pay a Pure Cut, the first time for certain.\n\nA fall costs %d seconds, and each one costs more than the last." % [
		roundi(Tuning.fault_time() / 60.0), Tuning.AETHERFORGE_TIER, Tuning.FAULT_CACHE_EVERY, Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE],
		Tuning.PURE_CUT_TIER, roundi(Tuning.FAULT_FALL_COST)]
	if key == 0:
		out.append({"text": "Locked", "icon": "lock", "disabled": true, "tag": "Sovereign on Nightmare",
			"desc": "Beat the Zenith Sovereign on Nightmare to open Overload and Aether Faults.\n\n" + rules})
		out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
		return out
	var n: int = st.tier
	out.append({"text": "Open a tier %d Fault" % n, "icon": "mode", "color": UiStyle.danger(),
		"desc": "%s\n\n%s" % [OverloadLadder.describe(n), rules],
		"action": func():
			menu.close()
			ScreenTransition.run(scene, player, "Aether Fault", func(): scene.enter_fault(player, n))})
	var week := FaultWeekly.now()
	out.append({"text": "This week's Fault", "icon": "mode", "color": UiStyle.AQUA,
		"tag": "tier %d closed" % FaultWeekly.best(p, week).tier if not FaultWeekly.best(p, week).is_empty() else "reward waiting",
		"desc": "One Fault a week, the same for everyone. Its first close inside the clock pays %d extra chip attempts and a Blightseed of your choice." % Tuning.WEEKLY_TRIES,
		"action": func(): menu.push("This week's Fault", func(): return _weekly_page(menu, player, scene, st))})
	out.append_array(_tier_rows(menu, st, key))
	out.append({"text": "Records", "icon": "book",
		"tag": "tier %d in %s" % [p.fault_best, FaultRun.clock(p.fault_time)] if p.fault_best > 0 else "none yet",
		"desc": "Your best Fault, your last weekly ones with their run codes, and a friend's code to compare.",
		"action": func(): menu.push("Records", func(): return _records_page(menu, player))})
	out.append({"text": "Leave", "icon": "quit", "desc": "", "action": func(): menu.close()})
	return out


## The deepest lampstead you have held; below the Drowned Gate it is ranked (step 446): when, and with whom and what.
static func _deep_record_row(p: PlayerProgress) -> Dictionary:
	var r := p.deep_record
	return {"text": "Lantern Deep", "icon": "map", "tag": "depth %d" % p.deep_best if p.deep_best > 0 else "none yet",
		"desc": "The deepest lampstead you have held." + (" Below the Drowned Gate, at depth %d, the Deep has no end." % DeepChart.LAST if r.is_empty()
			else "\n\nDepth %d, on %s: %s, level %d, with %s." % [r.depth, r.day, r.form, r.level, r.weapon]), "action": func(): pass}


## Step 439: the weekly Fault: who and what waits, your best this week, and the tier to open it at.
static func _weekly_page(menu: MenuScreen, player: PlayerController, scene: Node, st: Dictionary) -> Array:
	var p := player.progress
	var n: int = st.tier
	var week := FaultWeekly.now()
	var plan := FaultWeekly.plan(week)
	var best := FaultWeekly.best(p, week)
	var names: Array[String] = []
	for r in plan.rooms:
		var title := String(r.source).capitalize()
		if not title in names:
			names.append(title)
	var about := "Week %s, for another %s.\n\nWarden: %s%s.\nRooms from: %s.\n\nRooms, enemies and Warden are the same for everyone this week, whatever you have cleared; at the same tier, so is every Elite. Higher tiers roll more of them. Try it as often as you like: a higher tier beats a better time." % [
		FaultWeekly.label(week), FaultWeekly.left_text(Time.get_unix_time_from_system()), FaultWardens.row(plan.warden).title,
		", awake in its second phase" if plan.twist == &"phase2" else ", with a borrowed fury", ", ".join(names)]
	var pays := "The first close inside the clock this week pays %d chip attempts of its tier on top of the usual one, and a Blightseed of your choice." % Tuning.WEEKLY_TRIES
	var out: Array = [{"text": "Open it at tier %d" % n, "icon": "mode", "color": UiStyle.danger(),
		"desc": "%s\n\n%s\n\n%s" % [about, pays if best.is_empty() else "You have had this week's reward. It still pays what any Fault does.", OverloadLadder.describe(n)],
		"action": func():
			menu.close()
			ScreenTransition.run(scene, player, "Weekly Fault", func(): scene.enter_fault(player, n, week))}]
	out.append_array(_tier_rows(menu, st, FaultRun.key_of(p)))
	if best.is_empty():
		out.append({"text": "Best this week", "icon": "book", "disabled": true, "tag": "none yet", "desc": pays})
	else:
		out.append(_run_row(menu, "Best this week", week, best))
	out.append(_compare_row(menu, player))
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## Step 447: your records, from the camp's plaque (and the Fault page): dungeon times, Faults, the Deep, the last weeks' Faults.
static func open_records(menu: MenuScreen, player: PlayerController) -> void:
	menu.footer = footer_for(player)
	menu.open("Records", func(): return _records_page(menu, player), "Your best runs.")


static func _records_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	var weeks := p.fault_weeks.keys()
	weeks.sort()
	weeks.reverse()
	if not weeks.is_empty():
		out.append(header_row("Weekly Faults", weeks.size(), "mode"))
		for w in weeks:
			out.append(_run_row(menu, "This week" if w == FaultWeekly.now() else FaultWeekly.label(w), w, p.fault_weeks[w]))
	out.append(_compare_row(menu, player))
	out.append({"text": "Best Fault", "icon": "mode", "tag": "tier %d in %s" % [p.fault_best, FaultRun.clock(p.fault_time)] if p.fault_best > 0 else "none yet",
		"desc": "The highest tier you have closed inside the clock, and your best time on it.", "action": func(): pass})
	out.append(_deep_record_row(p))
	var cleared: Array = Records.TIMES.keys().filter(func(id): return p.dungeon_records.has(id))
	if not cleared.is_empty():
		out.append(header_row("Dungeons", cleared.size(), "map"))
		for id in cleared:
			var r: Dictionary = p.dungeon_records[id]
			out.append({"text": String(id).capitalize(), "icon": "map", "tag": "rank %s" % Records.rank(id, r.best_time, int(r.best_mode)),
				"desc": "%s\n\nRanks are by time, on the hardest mode you have cleared; harder modes allow more of it." % Records.line(p, id), "action": func(): pass})
	out.append({"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()})
	return out


## One weekly run; choosing it copies its code.
static func _run_row(menu: MenuScreen, text: String, week: int, r: Dictionary) -> Dictionary:
	var code := FaultCode.of(week, r)
	return {"text": text, "icon": "book", "tag": "tier %d in %s" % [r.tier, FaultRun.clock(r.time)],
		"desc": "Week %s: tier %d closed in %s, at level %d as %s%s.\n\nRun code:\n%s\n\nSelect to copy the code and send it to a friend. They can compare it with their own run here." % [FaultWeekly.label(week),
			r.tier, FaultRun.clock(r.time), int(r.get("level", Tuning.LEVEL_CAP)), SliceContent.form(StringName(str(r.get("form", "")))).display_name,
			" with a %s" % r.family if str(r.get("family", "")) != "" else "", code],
		"action": func(): menu.flash("Copied: %s" % code if FaultCode.copy(code) else "Copying isn't possible here. Write it down: %s" % code)}


static func _compare_row(menu: MenuScreen, player: PlayerController) -> Dictionary:
	return {"text": "Compare a code", "icon": "quick", "desc": "Copy a friend's run code, then select this to set it beside your own run of that week.",
		"action": func():
			var theirs := FaultCode.read(FaultCode.pasted())
			if theirs.has("error"):
				menu.flash("Copy a friend's run code first." if FaultCode.pasted() == "" else theirs.error)
				return
			menu.push("Compare a run", func(): return _compare_page(menu, player.progress, theirs))}


static func _compare_page(menu: MenuScreen, p: PlayerProgress, theirs: Dictionary) -> Array:
	var mine := FaultWeekly.best(p, theirs.week)
	var says := "Week %s.\n\n%s\n\nTheirs: level %d, %s, %s." % [FaultWeekly.label(theirs.week), FaultCode.verdict(theirs, mine), theirs.level, theirs.form, theirs.family]
	return [{"text": "Their run", "icon": "book", "color": UiStyle.AQUA, "tag": "tier %d in %s" % [theirs.tier, FaultRun.clock(theirs.time)],
			"desc": says, "action": func(): pass},
		{"text": "Your run", "icon": "book", "tag": "tier %d in %s" % [mine.tier, FaultRun.clock(mine.time)] if not mine.is_empty() else "none", "desc": says, "action": func(): pass},
		{"text": "Back", "icon": "back", "desc": "", "action": func(): menu.back()}]


## The rows that raise and lower the tier a Fault opens at.
static func _tier_rows(menu: MenuScreen, st: Dictionary, key: int) -> Array:
	var out: Array = []
	var n: int = st.tier
	for by in [1, 5, -1, -5]:
		var to := clampi(n + by, 1, key)
		out.append({"text": "%s by %d" % ["Raise" if by > 0 else "Lower", absi(by)], "icon": "mode",
			"tag": "Tier %d" % to if to != n else ("your key" if by > 0 else "lowest"), "disabled": to == n,
			"desc": "%s\n\nYour key opens any tier up to %d. A stronger Overload clear, or a Distorted one on Nightmare, can raise it too." % [
				OverloadLadder.describe(to), key],
			"action": func():
				st.tier = to
				menu.refresh()})
	return out


## The arena's table at a break: what is in the pot, the three burdens, and the way out.
static func open_wager_break(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	menu.footer = footer_for(player)
	var run: WagerRun = scene.wager.run
	menu.open("Wave %d cleared" % run.wave, func(): return _wager_break_page(menu, player, scene),
		"In the pot: %s. Take one burden and push on, or cash out." % WagerSpoils.words(run.winnings()))


static func _wager_break_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var run: WagerRun = scene.wager.run
	var out: Array = []
	var all := WagerSpoils.words(run.winnings())
	for id in run.offers:
		var d: Dictionary = WagerMods.DATA[id]
		var had := run.rank(id)
		var text := "%s\n\nThe way out: %s" % [d.burden, d.out]
		if had > 0:
			text += "\n\nYou carry this already. %s" % d.rank
		text += "\n\nWave %d pays %s marks. What is in the pot is at risk until it is cleared: %s." % [run.wave + 1,
			WagerRun.marks(run.next_pay(id)), all]
		if id == run.relic_burden and not run.relic_in:
			text += "\n\nThis is the burden %s is won under: carry it for %d waves." % [WagerSpoils.find(run.relic).display_name, Tuning.WAGER_RELIC_CARRY]
		out.append({"text": WagerMods.title(id, had + 1), "icon": "hazard",
			"subtitle": "Push on: +%d%% pay from now on" % roundi(WagerMods.stake(id) * 100.0),
			"tag": "+%s" % WagerRun.marks(run.next_pay(id)), "badge": WagerMods.SIZE_NAMES[d.size],
			"color": [UiStyle.TEXT, UiStyle.GOLD, UiStyle.loss()][d.size], "desc": text,
			"action": func():
				menu.close()
				scene.push_wager(id)})
	out.append({"text": "Cash out", "icon": "gold", "tag": "%s marks" % WagerRun.marks(run.pot), "color": UiStyle.AQUA,
		"subtitle": "End the run and keep the pot", "desc": "Go back to camp with %s." % all,
		"action": func():
			menu.close()
			scene.cash_out_wager()})
	out.append_array(_wager_stakes(menu, player, run))
	out.append({"text": "Not yet", "icon": "back", "desc": "Look round first. Nothing starts until you choose.",
		"action": func(): menu.close()})
	return out


## Step 736: the prize as it is now and what comes next, its perk once you may choose, and how far the relic is.
static func _wager_stakes(menu: MenuScreen, player: PlayerController, run: WagerRun) -> Array:
	var out: Array = []
	var z := run.prize
	if z != null and z.item == null:
		out.append({"text": "Prize: %s" % z.title(), "icon": "board" if BuildTargets.is_armor(z.theme) else "weapon", "disabled": true, "tag": z.next_text(),
			"desc": "Not in the pot yet. %s." % WagerPrize.ladder_text(run.mode)})
	elif z != null:
		out.append(gear_entry(player, z.item, {"text": z.title(), "tag": "grows at %d" % WagerPrize.waves(z.mode)[z.steps] if z.next_text() != "" else "finished",
			"desc": "Next: %s." % z.next_text() if z.next_text() != "" else "", "action": func(): pass}))
		if z.can_choose():
			out.append({"text": "Choose its perk", "icon": "upgrade", "color": UiStyle.AQUA, "tag": z.item.perk_name(),
				"desc": "Your %s may have any perk of its family. Now: %s. Change it as often as you like while the run lasts." % [z.item.base_name(), z.item.perk_name()],
				"action": func(): menu.push("Its perk", func(): return _wager_perks(menu, z))})
	if run.relic != &"":
		out.append({"text": WagerSpoils.find(run.relic).display_name, "icon": "relic", "disabled": true, "color": UiStyle.GOLD, "subtitle": run.relic_text(),
			"tag": "in the pot" if run.relic_in else "%d / %d" % [mini(run.carried, Tuning.WAGER_RELIC_CARRY), Tuning.WAGER_RELIC_CARRY], "desc": _wager_relic_text(WagerSpoils.find(run.relic))})
	return out


static func _wager_perks(menu: MenuScreen, z: WagerPrize) -> Array:
	var out: Array = []
	for id in z.perks():
		out.append({"text": WeaponPerks.display_name(id) if z.item.is_weapon() else ArmorPerks.display_name(id), "icon": "upgrade", "equipped": z.item.perk == id,
			"desc": WeaponPerks.describe(id) if z.item.is_weapon() else ArmorPerks.describe(id),
			"action": func():
				z.choose(id)
				menu.back()})
	return out


# --- Realm Portal (camp) ----------------------------------------------------------------

## The camp's portal: pick a region's field to travel to. `scene` needs regions(),
## region_open(id), gate_attuned(id) and travel_to_region(player, id, at). Dungeons aren't listed: you reach
## them on foot through their field.
static func open_realm_portal(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	menu.footer = footer_for(player)
	menu.open("Realm Portal", func(): return _realm_page(menu, player, scene),
		"Choose a region. Its dungeons lie out in its field: walk to their gates.")


## How a region's gate waystone is won (step 719): in regions 1 to 3 touching it starts the siege, and only the win attunes it.
static func attune_line(id: StringName, gate: String) -> String:
	var def := RegionDef.by_id(id)
	if def != null and def.siege_flag != &"":
		return "Win the siege at the waystone by %s once, and the portal can set you down there." % gate
	return "Touch the waystone by %s once, and the portal can set you down there." % gate


static func _realm_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var out: Array = []
	for r in scene.regions():
		var id: StringName = r.id
		if not scene.region_open(id):
			# Shut until its unlock (a tag and the reason, not just a grey-out).
			out.append({"text": r.name, "tag": "LOCKED", "icon": "lock", "disabled": true,
				"desc": r.desc + "\nTo unlock: " + String(r.get("unlock_text", ""))})
			continue
		out.append({"text": r.name, "tag": "NEW" if RegionDef.by_id(id).is_new(player.progress if player else null) else "", "tag_color": UiStyle.GOLD,
			"desc": r.desc + " You arrive by the portal home at the valley's south end.",
			"action": func():
				menu.close()
				ScreenTransition.run(scene, player, r.name, func(): scene.travel_to_region(player, id, &"portal"))})
		var attuned: bool = scene.gate_attuned(id)
		out.append({"text": "%s: by %s%s" % [r.name, r.gate_name, "" if attuned else "  (attune its waystone first)"],
			"desc": "Arrive at the waystone outside %s; walk in from there." % r.gate_name if attuned
				else attune_line(id, r.gate_name),
			"disabled": not attuned,
			"action": func():
				menu.close()
				ScreenTransition.run(scene, player, r.name, func(): scene.travel_to_region(player, id, &"gate"))})
	out.append({"text": "Leave", "desc": "", "action": func(): menu.close()})
	return out

