extends TestCase
## Step 193: menus sit in the middle of any window shape (GDD 16 Menus fit the screen).


func test_16_9_window_has_no_offset() -> void:
	eq(UiStyle.canvas_offset(Vector2(1600, 900)), Vector2.ZERO)


func test_wide_window_centres_horizontally() -> void:
	eq(UiStyle.canvas_offset(Vector2(2133, 900)), Vector2(266.5, 0))


func test_tall_window_centres_vertically() -> void:
	eq(UiStyle.canvas_offset(Vector2(1600, 1200)), Vector2(0, 150))


func test_never_negative() -> void:
	eq(UiStyle.canvas_offset(Vector2(800, 450)), Vector2.ZERO)


func test_panel_fits_the_design_canvas() -> void:
	var r := MenuScreen.PANEL_RECT
	check(r.position.x >= 0.0 and r.position.y >= 0.0, "panel starts on screen")
	check(r.end.x <= UiStyle.DESIGN_SIZE.x and r.end.y <= UiStyle.DESIGN_SIZE.y, "panel ends on screen")
