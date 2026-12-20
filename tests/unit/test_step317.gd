extends TestCase
## Step 317: the holo signs rebuilt: a name is never cut off, the sign leans to the camera whichever
## way its stall faces, and it lights up while you stand at it.


func test_every_name_fits_its_sign() -> void:
	var camp := FrontierCamp.new()
	camp._ready()
	for v in camp.vendors:
		if v.sign == null:
			v._ready()
		var s: HoloSign = v.sign
		if s.label == null:
			s._ready()
		eq(s.label.text.replace("\n", " "), v.display_name, "%s shows its whole name" % v.vendor_id)
		var room := s.viewport.size.x - 2.0 * HoloSign.GAP * HoloSign.PX
		var used := s.viewport.size.y * 0.64 + HoloSign.GAP * HoloSign.PX + s.label.get_minimum_size().x
		check(used <= room + 1.0, "%s fits: %d of %d px" % [v.vendor_id, used, room])
		check(s.label.get_theme_font_size("font_size") >= 36, "%s is large enough to read (%d px)" % [v.vendor_id, s.label.get_theme_font_size("font_size")])
		# Up and toward the camera (world +z), whatever the stall's own turn.
		var n: Vector3 = (v.basis * s.basis).z
		check(n.z > 0.75 and n.y > 0.4 and absf(n.x) < 0.01, "%s's sign faces the camera" % v.vendor_id)
	camp.free()


func test_fit_text_breaks_long_names_at_a_space() -> void:
	var room := Vector2(340, 200)
	eq(HoloSign.fit_text("Evolution Shrine", room)[0], "Evolution\nShrine", "two lines read larger than one")
	eq(HoloSign.fit_text("Forge", room)[0], "Forge", "a short name stays on one line")
	check(HoloSign.fit_text("Shardkeeper", room)[1] < HoloSign.fit_text("Forge", room)[1], "a long word is set smaller, not cut")


func test_a_sign_lights_up_while_you_stand_at_it() -> void:
	var s := HoloSign.make("Forge", "upgrade", UiStyle.AQUA)
	tree.root.add_child(s)
	s.set_lit(true)
	s._lit.custom_step(1.0)
	eq(s.face.material_override.get_shader_parameter("lit"), 1.0, "lit")
	s.set_lit(false)
	s._lit.custom_step(1.0)
	eq(s.face.material_override.get_shader_parameter("lit"), 0.0, "and back")
	s.free()
