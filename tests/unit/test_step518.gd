extends TestCase
## Step 518: the shade behind the vitals fades out before its own edges, so it never shows as a box.

func test_vitals_shade_has_no_edge() -> void:
	var hud := Hud.new()
	Engine.get_main_loop().root.add_child(hud)
	var shade := hud.find_child("VitalsShade", true, false) as TextureRect
	check(shade != null, "the vitals have a shade")
	if shade:
		var g := shade.texture as GradientTexture2D
		var alpha := func(uv: Vector2) -> float:
			return g.gradient.sample(clampf(uv.distance_to(g.fill_from) / g.fill_from.distance_to(g.fill_to), 0.0, 1.0)).a
		for i in 11:
			var k := i / 10.0
			check(alpha.call(Vector2(1.0, k)) < 0.01, "clear at the right edge, %.1f down" % k)
			check(alpha.call(Vector2(k, 1.0)) < 0.01, "clear at the bottom edge, %.1f along" % k)
		for at in [Vector2(376, 171), Vector2(150, 258), Vector2(510, 54)]:   # tech line, weapon slots, HP numbers
			check(alpha.call(at / shade.size) > 0.35, "still dark behind the text at %s" % at)
	hud.queue_free()
