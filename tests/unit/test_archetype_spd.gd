extends TestCase
## Archetype SPD (step 91): every family has a bonus, light > medium > heavy, it speeds swings and
## running, and shows on the weapon's stat line.


func _player(family: String) -> PlayerController:
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	p.weapon = SliceContent.weapon(family)
	return p


func test_table_covers_every_family() -> void:
	for f in SliceContent.known_families():
		check(Tuning.ARCHETYPE_SPD.has(f), "%s has an archetype bonus" % f)
	check(Tuning.archetype_spd("Rapier") == 0.10, "light")
	check(Tuning.archetype_spd("Longblade") == 0.05, "medium")
	check(Tuning.archetype_spd("Greatblade") == 0.0, "heavy")


func test_attack_and_move_speed() -> void:
	var light := _player("Rapier")
	var heavy := _player("Greatblade")
	check(absf(light.attack_speed() - 1.10) < 0.001, "light swings 10% faster")
	check(absf(heavy.attack_speed() - 1.0) < 0.001, "heavy unchanged")
	check(absf(light.move_speed() / heavy.move_speed() - 1.05) < 0.001, "light runs 5% faster")
	light.queue_free()
	heavy.queue_free()


func test_stat_line_shows_archetype() -> void:
	var item := GearItem.new()
	item.weapon = SliceContent.weapon("Rapier")
	check(item.is_weapon(), "weapon item")
	check("Archetype: Light, +10% SPD" in item.describe(), "stat line: " + item.describe())
