extends TestCase
## Step 32: hitboxes. Hits reach a body's model, not a fixed 0.5 m: hit_radius() is the body's
## capsule radius × its size, with a per-kind override where the model is wider (a shell, wings);
## telegraphs and enemy blows reach to the player's body; shots hit where they're drawn and stop
## at walls (but fly over water and chasms).

const Audit := preload("res://tools/hitbox_audit.gd")


func test_every_body_matches_its_model() -> void:
	for b in Audit.bodies():
		var r: Dictionary = Audit.measure(b.name, b.node)
		check(r.core > 0.0, "%s: model measured" % b.name)
		check(r.flags.is_empty(), "%s: hit %.2f / capsule %.2f vs model core %.2f: %s" % [b.name, r.hit, r.cap_r,
			r.core, " ".join(r.flags)])
		b.node.free()


func test_hit_radius_follows_body_and_size() -> void:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	near(e.body_hit_radius(), 0.45, 0.001, "a Gristlehop is hit at its own radius, not a flat 0.5")
	near(e.hit_radius(), Tuning.MIN_HIT_RADIUS, 0.001, "blows find it at the minimum hit radius")
	e.free()
	for v in Enums.Variant.values():
		var r := Enemy.new()
		r.setup("Rustcarapace", 5, v, 3)
		near(r.hit_radius(), 0.8 * Tuning.VARIANT_SIZE[v], 0.001, "Rustcarapace shell grows with its variant")
		r.free()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"magmaul"))
	near(pc.hit_radius(), 0.85, 0.001, "Magmaul's broad body")
	pc.free()


func test_telegraph_margin_unchanged_for_slim_forms() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	near(pc.telegraph_margin(), 0.3, 0.001, "a 0.5 m body keeps the old 0.3 m margin")
	pc.free()
	var big := PlayerController.new()
	big.setup(PlayerProgress.new(), SliceContent.form(&"magmaul"))
	check(big.telegraph_margin() > 0.3, "a broad body is caught a little further out")
	big.free()


func test_shot_hit_radius_is_drawn_size_plus_grace() -> void:
	near(0.18 + Projectile.PLAYER_SHOT_GRACE, 0.53, 0.001, "player shots: a little aim help")
	check(Projectile.ENEMY_SHOT_GRACE < Projectile.PLAYER_SHOT_GRACE, "enemy shots hit where they're drawn")
