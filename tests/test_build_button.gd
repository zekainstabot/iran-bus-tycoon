extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script = load("res://scripts/main.gd")
	assert(script != null, "main scene script must load")
	var game = script.new()
	root.add_child(game)
	await process_frame

	assert(not game.tools_menu_open, "Build menu must start closed")
	assert(not game.build_button_press_active, "Build pointer state must start idle")
	var build_center: Vector2 = Vector2(game.get_viewport_rect().size.x - 68.0, 176.0)

	# Exercise the exact InputEventScreenTouch path used by Android.
	var touch_down := InputEventScreenTouch.new()
	touch_down.position = build_center
	touch_down.pressed = true
	game._input(touch_down)
	assert(game.tools_menu_open, "Android touch on Build must open the menu")
	assert(game.build_button_press_active, "Build must capture the active touch")
	assert(not game.station_press_active, "Build touch must not activate a station")
	assert(not game.drawing_route, "Build touch must not start route drawing")

	var touch_up := InputEventScreenTouch.new()
	touch_up.position = build_center
	touch_up.pressed = false
	game._input(touch_up)
	assert(not game.build_button_press_active, "Build must release the captured touch")
	assert(game.tools_menu_open, "Touch release must not toggle the menu a second time")

	# A second complete touch closes the menu exactly once.
	game._input(touch_down)
	game._input(touch_up)
	assert(not game.tools_menu_open, "A second Build touch must close the menu")

	# Exercise the desktop mouse path through the same hit-test and callback.
	var mouse_down := InputEventMouseButton.new()
	mouse_down.button_index = MOUSE_BUTTON_LEFT
	mouse_down.position = build_center
	mouse_down.pressed = true
	game._input(mouse_down)
	assert(game.tools_menu_open, "Mouse click on Build must open the menu")
	var mouse_up := InputEventMouseButton.new()
	mouse_up.button_index = MOUSE_BUTTON_LEFT
	mouse_up.position = build_center
	mouse_up.pressed = false
	game._input(mouse_up)
	assert(game.tools_menu_open, "Mouse release must not toggle the menu twice")

	# The Build target must be exactly aligned with the drawn circular control.
	assert(game._build_button_hit_rect().has_point(build_center), "Build hit target must cover its visible center")
	assert(game._build_button_hit_rect().size == Vector2(112.0, 112.0), "Build target must remain comfortably touchable")
	print("BUILD_BUTTON_INPUT_ROUTING_TEST_OK")
	quit(0)
