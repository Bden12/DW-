extends TestCase
## Step 99 (H4): the minimap compass maths. North is world -z; the map turns by the camera yaw.


func _near(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) < 0.001


func test_north_is_up_at_yaw_zero() -> void:
	check(_near(Minimap.compass_screen_dir(Vector2(0, -1), 0.0), Vector2(0, -1)), "dir")
	check(_near(Minimap.compass_screen_dir(Vector2(1, 0), 0.0), Vector2(1, 0)), "dir")


func test_facing_east_puts_north_on_the_left() -> void:
	# Camera forward = (-sin yaw, -cos yaw); yaw -PI/2 looks east.
	var yaw := -PI / 2.0
	check(_near(Minimap.compass_screen_dir(Vector2(1, 0), yaw), Vector2(0, -1)), "east is up")
	check(_near(Minimap.compass_screen_dir(Vector2(0, -1), yaw), Vector2(-1, 0)), "north is left")


func test_heading_from_yaw() -> void:
	check(absf(Minimap.heading_from_yaw(0.0)) < 0.001, "north")
	check(absf(Minimap.heading_from_yaw(-PI / 2.0) - PI / 2.0) < 0.001, "east")
	check(absf(Minimap.heading_from_yaw(PI) - PI) < 0.001, "south")
	check(absf(Minimap.heading_from_yaw(PI / 2.0) - 1.5 * PI) < 0.001, "west")
