extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script = load("res://scripts/main.gd")
	assert(script != null, "main scene script must load")
	var game = script.new()
	root.add_child(game)
	await process_frame
	assert(game.simulation.money == 5000, "fresh game must start with 5,000 rial")
	assert(game.station_points.size() == 2, "fresh map must contain exactly two stations")
	var viewport_size: Vector2 = game.get_viewport().get_visible_rect().size
	var first: Vector2 = game.station_points["station_1"]
	var second: Vector2 = game.station_points["station_2"]
	for point in [first, second]:
		assert(point.x >= 0 and point.x <= viewport_size.x, "station must be horizontally visible")
		assert(point.y >= 0 and point.y <= viewport_size.y, "station must be vertically visible")
	assert(first.distance_to(second) > viewport_size.x * 0.45, "starter stations must be far apart")
	assert(game.simulation.citizen_demand.get_population_count() == 24, "citizens must be initialized invisibly")
	assert(not game.has_method("_load_boundaries"), "legacy province map loader must not exist")
	assert(not game.has_method("_create_route"), "legacy route gameplay must not exist")
	print("CLEAN_CITY_MAP_TEST_OK")
	quit(0)
