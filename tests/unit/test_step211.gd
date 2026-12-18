extends TestCase
## Step 211: the Leviathan's storm comes sooner and warns for less as it weakens, and every player
## always has a spared tile in reach.


func test_storm_tightens_as_it_weakens() -> void:
	check(SpireLeviathan.storm_progress(1.0) == 0.0, "no tightening before the Storm phase")
	check(SpireLeviathan.storm_progress(SpireLeviathan.PHASE_HP[1]) == 0.0, "starts at the threshold")
	check(is_equal_approx(SpireLeviathan.storm_progress(0.0), 1.0), "fully tight at 0 HP")
	check(SpireLeviathan.storm_progress(0.2) > SpireLeviathan.storm_progress(0.5), "rises as HP falls")
	check(SpireLeviathan.STORM_CD[1] < SpireLeviathan.STORM_CD[0], "storms come more often")
	check(SpireLeviathan.STORM_WARN[1] < SpireLeviathan.STORM_WARN[0], "less time to move")
	check(SpireLeviathan.STORM_WARN[1] >= 2.0, "still a fair warning")


func test_every_player_has_a_safe_tile_in_reach() -> void:
	var center := Vector3.ZERO
	var r := RandomNumberGenerator.new()
	var spots: Array = []
	for x in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		for z in [-14.0, -3.0, 9.0, 14.0]:
			spots.append(Vector3(x, 0, z))
	for seed_value in 40:
		r.seed = seed_value
		var players: Array = [spots[seed_value % spots.size()], spots[(seed_value * 7 + 3) % spots.size()]]
		var safe := SpireLeviathan.pick_safe_tiles(SpireLeviathan.spare_candidates(center),
			SpireLeviathan.SAFE_TILES, players, r)
		check(safe.size() == SpireLeviathan.SAFE_TILES, "the full count is spared")
		for p in players:
			var near := safe.any(func(c): return Vector2(c.x - p.x, c.z - p.z).length() <= SpireLeviathan.STORM_REACH)
			check(near, "a safe tile within reach of %s" % p)


func test_pipe_beam_hurts_while_it_shows() -> void:
	check(SpireLeviathan.PIPE_HURT >= 0.4, "the beam's hit lasts most of its life")
