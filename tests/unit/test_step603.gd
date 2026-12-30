extends TestCase
## Step 603: the fight log reads what a person did, and the bot takes a person's hands from a file.

const HumanHand := preload("res://tools/human_hand.gd")
const FILE := "user://test603_fights.jsonl"


class FakeArena extends Node:
	var use_save := false


func _log() -> FightLog:
	var l := FightLog.new()
	own(l)
	l.path = FILE
	return l


## Owner: "only run it on my PC". Nothing in the game may make the switch.
func test_no_player_gets_the_log() -> void:
	var a := FakeArena.new()
	own(a)
	a.use_save = true
	check(not FightLog.wanted(a, "user://no_such_switch603"), "no switch, no log")
	for f in DirAccess.get_files_at("res://scripts/core"):
		if f.ends_with(".gd") and f != "fight_log.gd":
			check(not FileAccess.get_file_as_string("res://scripts/core/" + f).contains("fight_log.on"), f + " leaves the switch alone")


func test_tests_and_tools_are_never_logged() -> void:
	var a := FakeArena.new()
	own(a)
	tree.root.add_child(a)
	a.use_save = true
	check(not FightLog.wanted(a), "a script of its own runs the tree here: not a game somebody plays")


## Standing still for 0.4 s, then a run out along x: it reacted at 0.4.
func test_reaction_is_when_the_run_out_began() -> void:
	var steps := []
	for i in 40:
		steps.append([1.0 + i * 0.02, Vector3(6, 0, 0) if i > 20 else Vector3.ZERO])
	near(FightLog.reaction(steps, 1.0), 0.4, 0.001, "stood, then ran")
	for i in 21:
		steps[i][1] = Vector3(-5, 0, 0)
	near(FightLog.reaction(steps, 1.0), 0.4, 0.001, "was running the other way")
	for i in 21:
		steps[i][1] = Vector3(6, 0, 0)
	eq(FightLog.reaction(steps, 1.0), -1.0, "was running that way already: says nothing")
	steps[39][1] = Vector3.ZERO
	eq(FightLog.reaction(steps, 1.0), -1.0, "the mark moved off a player who stood")


func test_a_press_catches_what_lands_in_its_window() -> void:
	var l := _log()
	l._caught = 10.0
	check(l._parried(10.0) and l._parried(10.0 + Tuning.PARRY_WINDOW), "inside the window")
	check(not l._parried(9.8) and not l._parried(10.6), "before the press, and long after")


func test_a_file_that_is_full_starts_over_and_keeps_the_old_one() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("x".repeat(FightLog.FULL + 1))
	f.close()
	var l := _log()
	l._trim()
	check(not FileAccess.file_exists(FILE) and FileAccess.file_exists(FILE + ".old"), "moved to .old")
	l._write("{\"a\":1}")
	l._write("{\"a\":2}")
	eq(FileAccess.get_file_as_string(FILE).strip_edges().split("\n").size(), 2, "a line a fight")
	DirAccess.remove_absolute(FILE)
	DirAccess.remove_absolute(FILE + ".old")


func test_hands_from_a_file() -> void:
	eq(HumanHand.known("average"), HumanHand.SKILLS.average, "the levels as ever")
	check(HumanHand.known("nobody").is_empty() and HumanHand.known("user://none603.json").is_empty(), "no such level")
	var path := "user://test603_hands.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"hands": HumanHand.SKILLS.skilled}))
	f.close()
	near(HumanHand.known(path).get("react", 0.0), 0.38, 0.0001, "a fitted person")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"hands": {"react": 0.3}}))
	f.close()
	check(HumanHand.known(path).is_empty(), "half a person is nobody")
	DirAccess.remove_absolute(path)


## In play (no seeded run) the fights' dice are Godot's own, roll for roll: nothing a player meets changed with Sim.
func test_in_play_the_dice_are_godots_own() -> void:
	Sim.release()
	seed(603)
	var plain := [randi(), randf() * TAU, randf_range(2.0, 5.0), (randi() << 32) | randi()]
	seed(603)
	eq([Sim.roll(), Sim.share() * TAU, Sim.between(2.0, 5.0), Sim.dice().seed], plain, "the same rolls in the same order")
	randomize()
