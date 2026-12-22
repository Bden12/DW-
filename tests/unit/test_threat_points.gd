extends TestCase
## Step 396 (GDD 08 "Threat points"): every regular kind is priced, ranks cost what they add, and every recipe presses as
## hard as its size says. The numbers are measured by tools/threat_table.gd.


func test_every_kind_is_priced() -> void:
	for k in Encounter.ROLES:
		check(Encounter.THREAT.has(k), "%s has threat points (measure it: tools/threat_table.gd -- kinds=%s)" % [k, k])
		check(Encounter.cost_of(k) > 0.2 and Encounter.cost_of(k) < 5.0, "%s: %.1f points" % [k, Encounter.cost_of(k)])
	for k in Encounter.THREAT:
		check(Encounter.ROLES.has(k), "%s is a real kind" % k)
	for k in Encounter.THREAT_BONUS:
		check(Encounter.THREAT.has(k), "%s's bonus goes with a measured kind" % k)
	near(Encounter.cost_of("Gristlehop"), 1.0, 0.0001, "the yardstick")
	for k in ["Warcaller", "Bogmarshal", "Overseer", "Zenith Marshal"]:
		check(Encounter.cost_of(k) > Encounter.cost_of("Gristlehop") * 2.0, "a commander (%s) is worth over two fodder" % k)


func test_ranks_cost_more() -> void:
	eq(Encounter.VARIANT_THREAT.size(), Enums.Variant.size(), "one price per rank")
	for v in range(1, Enums.Variant.size()):
		check(Encounter.cost_of("Siltmaw", v) > Encounter.cost_of("Siltmaw", v - 1) * 1.5, "rank %d costs well over the one below" % v)


func test_every_mode_has_its_budget() -> void:
	eq(Encounter.BUDGET.size(), Enums.Mode.size(), "one budget per mode")
	for m in range(1, Enums.Mode.size()):
		check(Encounter.budget(m) > Encounter.budget(m - 1), "mode %d allows more than the one below" % m)


func test_every_recipe_presses_as_its_size_says() -> void:
	var used := {}
	for id in Encounter.RECIPES:
		var size: String = Encounter.RECIPES[id].get("size", "")
		check(Encounter.SIZES.has(size), "%s says how hard it presses (\"%s\")" % [id, size])
		if not Encounter.SIZES.has(size):
			continue
		used[size] = true
		var band := Encounter.size_range(id)
		for pts in Encounter.recipe_points(id):
			check(pts >= band[0] - 0.001 and pts <= band[1] + 0.001,
				"%s is %s (%.1f-%.1f points) but its heaviest wave has %.1f" % [id, size, band[0], band[1], pts])
	eq(used.size(), Encounter.SIZES.size(), "every size is used")
	near(Encounter.SIZES.heavy[1], Encounter.budget(Enums.Mode.NORMAL), 0.001, "heavy ends at Normal's budget")


func test_every_region_has_a_heavy_fight() -> void:
	for key in Encounter.SETS:
		var sizes: Array = Encounter.SETS[key].packs.map(func(id): return Encounter.RECIPES[id].size)
		check(sizes.has("heavy"), "%s's field has a heavy pack" % key)
		check(sizes.count("standard") >= 2, "%s's field has standard packs" % key)
