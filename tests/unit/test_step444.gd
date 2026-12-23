extends TestCase
## Step 444: an item that lands inside something solid slides out to open floor on the player's side.


func test_out_of_a_well_toward_the_player() -> void:
	var well := func(at: Vector3) -> bool: return Vector2(at.x, at.z).length() < 3.1
	var spot := Pickup.open_spot(Vector3(0.7, 0.25, 0.2), Vector3(8, 0, 0), well)
	check(not well.call(spot) and spot.x > 0.0 and spot.length() < 4.0, str(spot))
	near(spot.y, 0.25)


func test_out_of_a_wall_into_the_players_room() -> void:
	var wall := func(at: Vector3) -> bool: return at.x > -1.4 and at.x < 0.6   # nearer to the far side
	var spot := Pickup.open_spot(Vector3(0, 0.25, 0), Vector3(-5, 0, 0), wall)
	check(spot.x <= -1.4, "not into the next room: %s" % spot)


func test_nowhere_to_go_stays() -> void:
	eq(Pickup.open_spot(Vector3.ZERO, Vector3.ONE, func(_at): return true), Vector3.INF)
