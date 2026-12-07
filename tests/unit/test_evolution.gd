extends TestCase

const K := EvolutionRequirement.Kind


func _req(kind, amount: float = 0.0, id: StringName = &"") -> EvolutionRequirement:
	return EvolutionRequirement.make(kind, amount, id)


## Cindrel → Pyrefang (Slash) or Magmaul (Blunt), as in GDD 02.
func _cindrel_tree() -> Array:
	var pyre := EvolutionDef.new()
	pyre.from_form = &"cindrel"
	pyre.to_form = &"pyrefang"
	var t1 := _req(K.TECH, 300)
	t1.weapon_type = Enums.WeaponType.SLASH
	var d1 := _req(K.DUNGEON_MODE, 0, &"drowned_spire")
	d1.mode = Enums.Mode.NORMAL
	pyre.requirements = [_req(K.LEVEL, 15), t1, d1]

	var mag := EvolutionDef.new()
	mag.from_form = &"cindrel"
	mag.to_form = &"magmaul"
	var t2 := _req(K.TECH, 300)
	t2.weapon_type = Enums.WeaponType.BLUNT
	var s2 := _req(K.STAT, 120)
	s2.stat = Enums.Stat.STR
	mag.requirements = [_req(K.LEVEL, 15), t2, s2, _req(K.DUNGEON_TIME, 720, &"drowned_spire")]
	return [pyre, mag]


func _player() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	return p


func test_requirements_unmet_then_met() -> void:
	var tree := _cindrel_tree()
	var p := _player()
	var stats := StatBlock.make(0, 0, 100, 0, 0, 0, 0)
	check(not EvolutionService.can_evolve(tree[0], p, stats), "nothing met yet")
	eq(EvolutionService.progress(tree[0], p, stats), [0, 3])
	p.level = 15
	p.tech.values[Enums.WeaponType.SLASH] = 300.0
	eq(EvolutionService.progress(tree[0], p, stats), [2, 3])
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NORMAL)
	check(EvolutionService.can_evolve(tree[0], p, stats), "Pyrefang unlocked")
	check(not EvolutionService.can_evolve(tree[1], p, stats), "Magmaul still locked")


func test_dungeon_time_feat_uses_best_time() -> void:
	var p := _player()
	var req := _req(K.DUNGEON_TIME, 720, &"drowned_spire")
	var stats := StatBlock.new()
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NORMAL)
	check(not EvolutionService.is_met(req, p, stats), "15:00 is too slow")
	p.record_clear(&"drowned_spire", 700.0, Enums.Mode.NORMAL)
	check(EvolutionService.is_met(req, p, stats), "11:40 is fast enough")
	p.record_clear(&"drowned_spire", 1000.0, Enums.Mode.HARD)
	check(EvolutionService.is_met(req, p, stats), "a slower clear later doesn't erase the record")
	eq(p.dungeon_records[&"drowned_spire"].best_mode, Enums.Mode.HARD)


func test_evolve_is_permanent_and_locks_sibling() -> void:
	var tree := _cindrel_tree()
	var p := _player()
	var stats := StatBlock.make(0, 0, 130, 0, 0, 0, 0)
	p.level = 20
	p.tech.values[Enums.WeaponType.SLASH] = 400.0
	p.tech.values[Enums.WeaponType.BLUNT] = 400.0
	p.record_clear(&"drowned_spire", 600.0, Enums.Mode.NORMAL)
	check(EvolutionService.can_evolve(tree[1], p, stats), "both branches open")
	check(EvolutionService.evolve(tree[1], tree, p, stats), "evolve to Magmaul")
	eq(p.form_id, &"magmaul")
	check(p.locked_forms.has(&"pyrefang"), "sibling locked")
	check(not EvolutionService.can_evolve(tree[0], p, stats), "can't take the other branch")
	eq(p.level, 20, "level carries over")
	near(p.tech.get_tech(Enums.WeaponType.SLASH), 400.0, 0.0, "tech carries over")


func test_tech_dominant_and_kills_and_items() -> void:
	var p := _player()
	var stats := StatBlock.new()
	var dom := _req(K.TECH_DOMINANT)
	dom.weapon_type = Enums.WeaponType.BLUNT
	check(not EvolutionService.is_met(dom, p, stats), "no tech at all")
	p.tech.values[Enums.WeaponType.BLUNT] = 50.0
	p.tech.values[Enums.WeaponType.SLASH] = 40.0
	check(EvolutionService.is_met(dom, p, stats), "blunt dominant")
	var kills := _req(K.KILLS, 3, &"super_elite")
	p.add_kill(&"super_elite", 2)
	check(not EvolutionService.is_met(kills, p, stats), "2 < 3")
	p.add_kill(&"super_elite")
	check(EvolutionService.is_met(kills, p, stats), "3 kills")
	var item := _req(K.ITEM, 0, &"ember_core")
	check(not EvolutionService.is_met(item, p, stats), "no item")
	p.items_held[&"ember_core"] = 1
	check(EvolutionService.is_met(item, p, stats), "has item")
