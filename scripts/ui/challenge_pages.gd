class_name ChallengePages
extends RefCounted
## The Challenge Runs pages (step 545, GDD 24): on the title screen (pick a challenge, its finish line and rules, the record
## book) and in the pause menu (this run's rules and splits, restart, give up). TitleUI and MenuScreen draw the rows; this
## only says what is on them, and fills TitleUI's card.

var ui: TitleUI
## The finish line last looked at, kept while the game is open.
static var finish: StringName = &"spire"
## The setup page's run: rules and all, changed by its rows.
var draft: ChallengeRun


func _init(p_ui: TitleUI) -> void:
	ui = p_ui


# --- The title screen -----------------------------------------------------------------------------

func open() -> void:
	ui._open_page({"id": "challenge", "heading": "CHALLENGE RUNS", "build": root, "compact": true})


func root() -> Array:
	var out: Array = []
	if has_run():
		var saved := ChallengeRun.from_dict(ui.run_summary.challenge)
		out.append({"id": "run_continue", "text": "Continue Run", "kind": "choice", "bind": true, "get": func(): return ChallengeRun.clock(saved.time),
			"card": func(): _run_card(saved, ui.run_summary), "action": func(): ui._choose_run(null)})
	for p in ChallengeRules.PRESETS:
		var id: StringName = p.id
		out.append({"id": String(id), "text": p.name, "kind": "choice", "bind": true, "get": func(): return best_text(ChallengeRun.make(id, finish)),
			"card": func(): _card(ChallengeRun.make(id, finish), p), "action": func(): _setup(id)})
	out.append({"id": "custom", "text": "Custom Run", "card": func(): _card(ChallengeRun.make(ChallengeRules.CUSTOM, finish), ChallengeRules.preset(ChallengeRules.CUSTOM)),
		"action": func(): _setup(ChallengeRules.CUSTOM)})
	out.append({"id": "records", "text": "Records", "desc": "%d run%s finished. Every time you have set, with its splits." % [ChallengeRecords.finished(), "" if ChallengeRecords.finished() == 1 else "s"],
		"action": func(): ui._open_page({"id": "records", "heading": "RECORDS", "build": records, "compact": true})})
	out.append({"id": "back", "text": "Back", "desc": "Challenge Runs have a save of their own. Your story is never touched.", "action": func(): ui._back()})
	return out


func has_run() -> bool:
	return not (ui.run_summary.get("challenge", {}) as Dictionary).is_empty()


static func best_text(run: ChallengeRun) -> String:
	var t := ChallengeRecords.best_time(run.key())
	return ChallengeRun.clock(t) if is_finite(t) else "-"


func _setup(id: StringName) -> void:
	draft = ChallengeRun.make(id, finish)
	var from := ChallengeRules.preset(id)
	var custom := id == ChallengeRules.CUSTOM
	ui._open_page({"id": "run_setup", "heading": String(from.name).to_upper(), "build": setup, "compact": true, "tight": custom})


func setup() -> Array:
	var from := ChallengeRules.preset(draft.preset)
	var card := func(): _card(draft, from)
	var out: Array = [{"id": "start", "text": "Start run", "card": card, "action": _start},
		{"id": "finish", "text": "Finish line", "kind": "choice", "card": card, "get": func(): return ChallengeRules.FINISH[draft.finish].short,
			"step": func(dir: int):
				var f: Array = ChallengeRules.FINISHES
				finish = f[posmod(f.find(draft.finish) + dir, f.size())]
				draft.finish = finish}]
	if from.has("pick"):
		out.append(_rule_row(from.pick, 1))
	elif draft.preset == ChallengeRules.CUSTOM:
		for id in ChallengeRules.ALL:
			out.append(_rule_row(id, 0))
		out.append({"id": "strict", "text": "Strict clock", "kind": "choice", "get": func(): return "On" if draft.strict else "Off",
			"card": func(): _words("STRICT CLOCK", "The clock runs through menus and pauses too, as in a Speedrun. Off, it stops whenever the world does."),
			"step": func(_d): draft.strict = not draft.strict})
	out.append({"id": "back", "text": "Back", "desc": "Choose another challenge.", "action": func(): ui._back()})
	return out


## `least` 1: the challenge is this rule, so it can't be switched off.
func _rule_row(id: StringName, least: int) -> Dictionary:
	var rule: Dictionary = ChallengeRules.ALL[id]
	return {"id": String(id), "text": rule.name, "kind": "choice", "get": func(): return ChallengeRules.rank_name(id, draft.rank(id)),
		"card": func(): _words(String(rule.name).to_upper(), "%s\n\nBurden %s" % [rule.desc, " / ".join((rule.burden as Array).slice(0, 3).map(func(b): return str(b))) if id == &"tier" else str(rule.burden[0])]),
		"step": func(dir: int):
			var n := ChallengeRules.top(id) + 1 - least
			var to := least + posmod(draft.rank(id) - least + dir, n)
			var rules := draft.rules.duplicate()
			rules[id] = to
			draft.rules = ChallengeRules.clean(rules)}


func _start() -> void:
	if not has_run():
		ui._choose_run(draft)
		return
	var saved := ChallengeRun.from_dict(ui.run_summary.challenge)
	var warn := "Your %s run (%s) ends if you start another. Only its save goes; your records and your story stay." % [saved.title(), ChallengeRun.clock(saved.time)]
	ui._open_page({"id": "run_confirm", "heading": "A RUN IS WAITING", "danger": true, "build": func(): return [
		{"text": "Keep that run", "desc": warn, "card_head": "WARNING", "action": func(): ui._back()},
		{"text": "End it and start", "desc": warn, "card_head": "WARNING", "danger": true, "action": func(): ui._choose_run(draft)}]})


func records() -> Array:
	var out: Array = []
	for k in record_keys():
		var r := ChallengeRecords.row(k)
		var t: float = r.best.get("time", INF)
		out.append({"text": ChallengeRules.name_for(r.rules, r.strict), "kind": "choice", "bind": true,
			"get": func(): return ("%s   %s  %s" % [ChallengeRun.clock(t) if is_finite(t) else "Unfinished", ChallengeRules.FINISH[StringName(r.finish)].short, ChallengeRules.pick_word(r.rules, r.strict)]).strip_edges(),
			"card": func(): _record_card(r)})
	if out.is_empty():
		out.append({"text": "Nothing yet", "desc": "Finish a run and its time is kept here, with every split."})
	out.append({"text": "Back", "desc": "", "card_head": "RECORDS", "action": func(): ui._back()})
	return out


## The record book's rows: by finish line, then in the menu's order.
static func record_keys() -> Array:
	var keys := ChallengeRecords.book().keys()
	var names := ChallengeRules.PRESETS.map(func(p): return p.name)
	var rank := func(k: String) -> int:
		var r := ChallengeRecords.row(k)
		var at := names.find(ChallengeRules.name_for(r.rules, r.strict))
		return ChallengeRules.FINISHES.find(StringName(r.finish)) * 100 + (at if at >= 0 else 99)
	keys.sort_custom(func(a, b): return rank.call(a) < rank.call(b) if rank.call(a) != rank.call(b) else a < b)
	return keys


# --- The title's card -------------------------------------------------------------------------------

func _words(head: String, body: String) -> void:
	ui.card_text(head, 15, UiStyle.AQUA, 0.3, 4)
	ui.card_text(body, 19, UiStyle.TEXT)


func _rules(run: ChallengeRun) -> void:
	for id in run.rules:
		ui.card_row(ChallengeHud.icon_of(id, run.rank(id)), ChallengeRules.line(id, run.rank(id)))
	if run.strict:
		ui.card_row("clock", "Clock runs through menus")


## A challenge before it starts: what it is, what it asks, and what there is to beat.
func _card(run: ChallengeRun, from: Dictionary) -> void:
	ui.card_text("BEAT %s" % String(ChallengeRules.FINISH[run.finish].boss).to_upper(), 14, UiStyle.AQUA, 0.3, 2)
	ui.card_text(from.name, 32, Color(1, 0.97, 0.9), 0.5, 1)
	ui.card_text(from.desc, 18, UiStyle.TEXT)
	ui.card_line()
	_rules(run)
	if run.burden() > 0:
		ui.card_row("st_exposed", "Burden %d" % run.burden(), UiStyle.GOLD)
	var row := ChallengeRecords.row(run.key())
	if row.is_empty():
		ui.card_text("Not tried yet", 15, UiStyle.DIM)
	else:
		var best := best_text(run)
		ui.card_text("%s%d tr%s, %d finished" % ["Best %s  ·  " % best if best != "-" else "", row.tries, "y" if row.tries == 1 else "ies", row.done], 15, UiStyle.DIM)


func _run_card(run: ChallengeRun, s: Dictionary) -> void:
	var f := SliceContent.form(s.form)
	ui.card_text("RUN IN PROGRESS", 14, UiStyle.AQUA, 0.3, 2)
	ui.card_text(run.title(), 32, Color(1, 0.97, 0.9), 0.5, 1)
	ui.card_text("%s  ·  Level %d" % [f.display_name if f else "Cindrel", s.level], 18, UiStyle.DIM)
	ui.card_line()
	_rules(run)
	ui.card_row("flag", "%d of %d splits to %s" % [run.splits.size(), ChallengeRules.splits(run.finish).size(), ChallengeRules.FINISH[run.finish].name])
	ui.card_text("Clock %s  ·  saved %s" % [ChallengeRun.clock(run.time), TitleUI.ago(s.saved_at, Time.get_unix_time_from_system())], 15, UiStyle.DIM)


func _record_card(r: Dictionary) -> void:
	var run := ChallengeRun.make(ChallengeRules.CUSTOM, StringName(r.finish), r.rules)
	run.strict = r.strict
	ui.card_text(String(ChallengeRules.FINISH[run.finish].name).to_upper(), 14, UiStyle.AQUA, 0.3, 2)
	ui.card_text(ChallengeRules.name_for(run.rules, run.strict), 32, Color(1, 0.97, 0.9), 0.5, 1)
	_rules(run)
	ui.card_line()
	var b: Dictionary = r.best
	for s in ChallengeRules.splits(run.finish):
		if not b.is_empty() and b.splits.has(String(s.id)):
			ui.card_pair(s.name, ChallengeRun.clock(float(b.splits[String(s.id)])))
	if not b.is_empty():
		var ideal := ChallengeRecords.sum_of_best(run)
		if is_finite(ideal):
			ui.card_pair("Best splits together", ChallengeRun.clock(ideal), UiStyle.GOLD)
		var f := SliceContent.form(StringName(str(b.get("form", ""))))
		ui.card_text("%s, level %d, %s. %s" % [f.display_name if f else "Cindrel", int(b.get("level", 1)), b.get("weapon", ""), b.get("day", "")], 15, UiStyle.DIM)
	else:
		ui.card_text("Furthest: %d of %d splits" % [r.furthest, ChallengeRules.splits(run.finish).size()], 17, UiStyle.TEXT)
	ui.card_text("%d tr%s, %d finished" % [r.tries, "y" if r.tries == 1 else "ies", r.done], 15, UiStyle.DIM)


# --- The pause menu -----------------------------------------------------------------------------------

static func pause_row(menu: MenuScreen, p: PlayerProgress, scene: Node) -> Dictionary:
	var run := p.challenge
	return {"id": "run", "text": "This run", "icon": "flag", "tag": ChallengeRun.clock(run.time), "tag_color": UiStyle.AQUA, "subtitle": run.title(),
		"desc": "Its rules, your splits so far, and the way out.%s" % (" The clock is running." if run.strict else " The clock waits while you are in here."),
		"action": func(): menu.push(run.title(), func(): return run_page(menu, p, scene))}


static func run_page(menu: MenuScreen, p: PlayerProgress, scene: Node) -> Array:
	var run := p.challenge
	var out: Array = []
	if scene != null and scene.has_method("restart_run"):
		out.append({"text": "Restart run", "icon": "new", "desc": "The same challenge from the start, with a fresh Cindrel. This try is counted.",
			"action": func(): menu.ask("Restart this run?", "This try ends at %s." % ChallengeRun.clock(run.time), "Yes, restart", "No, keep going", func(): scene.restart_run())})
		out.append({"text": "Give up", "icon": "quit", "danger": true, "desc": "Ends the run and goes back to the title. Your story and your records stay.",
			"action": func(): menu.ask("Give up this run?", "Its save is erased. This can't be undone.", "Yes, give up", "No, keep going", func(): scene.abandon_run())})
	if not run.rules.is_empty():
		out.append(GameMenus.header_row("Rules", run.rules.size(), "mode"))
	for id in run.rules:
		out.append({"text": ChallengeRules.line(id, run.rank(id)), "icon": ChallengeHud.icon_of(id, run.rank(id)), "desc": ChallengeRules.ALL[id].desc})
	var all := ChallengeRules.splits(run.finish)
	out.append(GameMenus.header_row("Splits", all.size(), "clock"))
	var best := ChallengeRecords.best(run.key())
	for i in all.size():
		var done := i < run.splits.size()
		var had := float((best.get("splits", {}) as Dictionary).get(String(all[i].id), INF))
		out.append({"text": all[i].name, "icon": "flag", "tag": ChallengeRun.clock(run.splits[i].time) if done else ("NEXT" if i == run.splits.size() else ""),
			"tag_color": UiStyle.AQUA, "desc": "Your best run passed here at %s." % ChallengeRun.clock(had) if is_finite(had) else "No best time here yet."})
	return out
