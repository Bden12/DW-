extends TestCase
## Step 399: an evolution specialises in a group of weapon families (across types), not in one type.


## Pyrefang and Magmaul share the weapons out between them, but for the casting ones, Ashveil's alone; Flarelock borrows its guns from both.
func test_every_family_has_exactly_one_evolution() -> void:
	var py := SliceContent.pyrefang()
	var mm := SliceContent.magmaul()
	var av := SliceContent.ashveil()
	for fam in SliceContent.FAMILIES:
		eq([py, mm, av].filter(func(f): return f.is_specialist(fam)).size(), 1, "%s belongs to one evolved form" % fam)
	eq(py.arms.size() + mm.arms.size() + av.arms.size(), SliceContent.FAMILIES.size(), "no unknown family names")
	for id in SliceContent.FORM_IDS:
		check(SliceContent.form(id).arms_name != "", "%s names its group" % id)


func test_cindrel_keeps_every_slash_weapon() -> void:
	var c := SliceContent.cindrel()
	for fam in SliceContent.FAMILIES:
		eq(c.is_specialist(fam), SliceContent.weapon(fam).type == Enums.WeaponType.SLASH, "Cindrel and the %s" % fam)


func test_any_weapon_type_opens_both_older_forms() -> void:
	for t in Enums.WeaponType.values():
		var p := PlayerProgress.new()
		p.form_id = &"cindrel"
		p.level = 15
		p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NORMAL)
		p.tech.values[t] = 299.0
		var strong := StatBlock.make(0, 0, 120, 0, 0, 0, 0)
		for evo in SliceContent.evolutions().slice(0, 2):
			check(not EvolutionService.can_evolve(evo, p, strong), "299 is not enough")
		p.tech.values[t] = 300.0
		for evo in SliceContent.evolutions().slice(0, 2):
			eq(EvolutionService.can_evolve(evo, p, strong), t != Enums.WeaponType.CAST,
				"%s from %s tech" % [evo.to_form, Enums.WEAPON_TYPE_NAMES[t]])
