extends TestCase
## Firstlight Dell (step 448, PLAN-first-ten T1): the opening's place, its crater and its night-to-dawn light.


func _dell() -> FirstlightDell:
	var d := FirstlightDell.new()
	d.build()
	return d


func test_one_way_from_the_star_to_the_road() -> void:
	var d := _dell()
	var path := d.nav_path(d.star_at, d.exit_at)
	check(path.size() > 5, "a path leads from the crater to the road (%d)" % path.size())
	var len := 0.0
	for i in range(1, path.size()):
		len += path[i].distance_to(path[i - 1])
	check(len > 55.0 and len < 85.0, "a short walk (%.0f m)" % len)
	check(d.pell_at.z < d.star_at.z and d.exit_at.z < d.pell_at.z, "crater, then Pell, then the road")
	d.free()


func test_the_crater_can_be_walked_out_of() -> void:
	var d := _dell()
	check(d.ground_y(d.star_at.x, d.star_at.z) < -1.4, "the bowl is sunk")
	check(d.ground_y(d.star_at.x, d.star_at.z - 6.4) > 0.3, "it has a raised rim")
	check(d.ground_y(d.star_at.x + 12.0, d.star_at.z) == 0.0, "it meets the meadow flat")
	# One ledge on the way north, too steep to walk and low enough to jump; the rest is walkable.
	var ledge := 0.0
	for i in 26:
		var r := i * 0.5
		var rise := absf(d.ground_y(d.star_at.x, d.star_at.z - r - 0.5) - d.ground_y(d.star_at.x, d.star_at.z - r))
		if absf(r + 0.25 - FirstlightDell.LIP_R) < 0.8:
			ledge += rise
		else:
			check(rad_to_deg(atan(rise / 0.5)) < 43.0, "walkable %.1f m out (%.0f degrees)" % [r, rad_to_deg(atan(rise / 0.5))])
	check(ledge > 0.7 and ledge < 1.6, "a ledge to jump (%.2f m)" % ledge)
	d.free()


func test_none_of_a_fields_own_business() -> void:
	var d := _dell()
	check(d.events.is_empty() and d.hunt == null and d.rampager == null and d.bounty_post == null, "no events, hunt, Rampager or bounty")
	check(d.home_portal == null and d.gate_door == null and d.pack_enemies.is_empty(), "no portal, gate or packs")
	check(d.get_node_or_null("Gulls") == null, "no gulls at night")
	d.free()


func test_night_turns_to_dawn_and_is_put_back() -> void:
	var d := _dell()
	check(d.dawn_at(d.star_at) == 0.0 and d.dawn_at(d.exit_at) == 1.0, "night at the star, dawn at the road")
	var mid := d.dawn_at((d.pell_at + d.exit_at) * 0.5)
	check(mid > 0.2 and mid < 0.8, "it turns on the way (%.2f)" % mid)
	d.free()
	var host := Node3D.new()
	var look := WorldLook.build(host)
	WorldLook.apply(look.env, look.sun, 1.0)
	var was := [look.sun.light_energy, look.sun.rotation_degrees, look.env.fog_density, look.env.ambient_light_energy,
		look.env.adjustment_contrast, look.env.sky.sky_material.sky_top_color]
	WorldLook.apply_dell(look.env, look.sun, 0.0)
	check(look.sun.light_energy < was[0], "the night is darker than day")
	WorldLook.apply(look.env, look.sun, 1.0)
	WorldLook.leave_dell(look.sun)
	var now := [look.sun.light_energy, look.sun.rotation_degrees, look.env.fog_density, look.env.ambient_light_energy,
		look.env.adjustment_contrast, look.env.sky.sky_material.sky_top_color]
	for i in was.size():
		check(is_equal_approx(was[i], now[i]) if was[i] is float else was[i].is_equal_approx(now[i]), "the approved day look comes back exactly (%d)" % i)
	host.free()


func test_the_meadow_before_and_after_the_star() -> void:
	var d := _dell()
	var crater := d.get_node("Crater") as Node3D
	d.set_landed(false)
	check(not crater.visible and not d.star_light.visible, "no crater before the star lands")
	d.set_landed(true)
	check(crater.visible and d.star_light.visible, "the crater after")
	d.free()


func test_first_armor_fills_only_empty_slots() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	var had := p.inventory.gear.size()
	Opening.grant_armor(p)
	check(p.equipment.core.armor.family == Opening.CORE and p.equipment.board.armor.family == Opening.BOARD, "a core and a board, worn")
	check(p.inventory.gear.size() == had + 2, "and in the bag")
	Opening.grant_armor(p)
	check(p.inventory.gear.size() == had + 2, "never twice")


func test_every_line_is_short() -> void:
	for l in Opening.LINES:
		check(l.length() <= 60, "one line on screen: %s" % l)
