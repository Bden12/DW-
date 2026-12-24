extends TestCase
## Step 516 (docs/PLAN-new-forms.md section 9, row SP3): each spell slot has its own button; nothing is swapped.


func _player() -> PlayerController:
	PlayerInput.ensure(0)
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	pc.recompute_stats(true)
	return pc


## Presses `act` for one read of the spell buttons and returns the MP it spent.
func _press(pc: PlayerController, act: String) -> float:
	var before := pc.caster.mp
	pc._cast_lock = 0.0
	Input.action_press(PlayerInput.action(0, act))
	pc._read_spell_buttons()
	Input.action_release(PlayerInput.action(0, act))
	return before - pc.caster.mp


func test_each_button_casts_its_own_slot() -> void:
	var pc := _player()
	near(_press(pc, "spell"), pc.caster.cost(pc.caster.slots[0]), 0.001, "the first button casts slot 1")
	near(_press(pc, "spell_swap"), pc.caster.cost(pc.caster.slots[1]), 0.001, "the second casts slot 2")
	check(pc.caster.cost(pc.caster.slots[0]) != pc.caster.cost(pc.caster.slots[1]), "(the two cost different amounts)")
	near(_press(pc, "spell_swap"), 0.0, 0.001, "still on cooldown")
	pc.free()


func test_no_cast_while_guarding_or_from_an_empty_slot() -> void:
	var pc := _player()
	pc.guarding = true
	near(_press(pc, "spell_swap"), 0.0, 0.001, "guarding")
	pc.guarding = false
	pc.caster.slots.resize(1)
	near(_press(pc, "spell_swap"), 0.0, 0.001, "nothing in slot 2")
	pc.free()


func test_the_buttons_keep_their_saved_names() -> void:
	eq(PlayerInput.SPELL_ACTIONS, ["spell", "spell_swap"], "old controls files still bind both")
	for a in PlayerInput.SPELL_ACTIONS:
		check(a in PlayerInput.ACTIONS, "%s can be rebound" % a)
	check(GameMenus.controls_text().contains("Cast spell 2"), "the controls list says what it does now")


func test_hud_shows_both_spells_with_their_buttons() -> void:
	PlayerInput.reset_device()
	var pc := _player()
	var hud := Hud.new()
	TestCase.tree.root.add_child(hud)
	hud.player = pc
	hud._update_loadout()
	for i in 2:
		var line: Dictionary = hud._spells[i]
		check(line.name.text.begins_with(pc.caster.slots[i].display_name), "slot %d: %s" % [i + 1, line.name.text])
		eq(line.key, PlayerInput.short_name(PlayerInput.SPELL_ACTIONS[i], "key"))
		eq(line.row.get_child_count(), 2, "one keycap, one name")
	hud._update_loadout()
	eq(hud._spells[0].row.get_child_count(), 2, "and only one")
	pc.caster.slots.resize(1)
	hud._update_loadout()
	check(not hud._spells[1].row.visible, "an empty second slot has no line")
	hud.free()
	pc.free()
