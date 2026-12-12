extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script := load("res://scripts/main.gd")
	assert(script != null, "new main script must load")
	var game = script.new()
	root.add_child(game)
	await process_frame
	assert(game.money == 5000, "fresh game must start with 5,000 rial")
	assert(game.station_points.size() == 2, "fresh map must contain exactly two stations")
	var viewport_size: Vector2 = game.get_viewport().get_visible_rect().size
	for point in game.station_points:
		assert(point.x >= 0 and point.x <= viewport_size.x, "station must be horizontally visible")
		assert(point.y >= 0 and point.y <= viewport_size.y, "station must be vertically visible")
	assert(game.station_points[0].distance_to(game.station_points[1]) > viewport_size.x * 0.45, "starter stations must be far apart")
	assert(not game.has_method("_load_boundaries"), "legacy province map loader must not exist")
	assert(not game.has_method("_create_route"), "legacy route gameplay must not exist")
	print("CLEAN_CITY_MAP_TEST_OK")
	quit(0)
