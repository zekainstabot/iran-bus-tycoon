extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var registry_script = load("res://scripts/core/route_registry.gd")
	var network_script = load("res://scripts/core/transport_network.gd")
	var garage_script = load("res://scripts/core/vehicle_garage.gd")
	assert(registry_script != null and network_script != null and garage_script != null, "fleet modules must load")

	var registry = registry_script.new()
	registry.configure_default_letter_pools()
	assert(registry.create_route_id("walk") == "A1", "pedestrian routes must start in A pool")
	assert(registry.create_route_id("motorcycle") == "F1", "motorcycle routes must start in F pool")
	assert(registry.create_route_id("taxi") == "K1", "taxi routes must start in K pool")
	assert(registry.create_route_id("bus") == "P1", "bus routes must start in P pool")
	assert(registry.create_route_id("truck") == "U1", "truck routes must start in U pool")

	var network = network_script.new(registry)
	var route_id: String = registry.create_route_id("bus")
	assert(network.add_route(route_id, "bus", "station_x", "station_y", 2), "bus route must be created")
	var garage = garage_script.new(network)
	assert(garage.purchase_vehicle("bus_owned_1", "bus", {"capacity": 40, "speed": 55}), "vehicle must be purchased into garage")
	assert(garage.set_vehicle_upgrade("bus_owned_1", "engine", {"level": 3}), "vehicle upgrade must be stored")
	assert(garage.set_vehicle_level("bus_owned_1", 4), "vehicle level must be stored")
	assert(garage.assign_to_route("bus_owned_1", route_id), "matching vehicle must be assigned to route")
	assert(not garage.assign_to_route("bus_owned_1", route_id), "already assigned vehicle must not be assigned twice")
	assert(garage.get_garage_vehicles("bus").is_empty(), "assigned vehicle must leave free garage inventory")
	assert(garage.get_route_vehicles(route_id).size() == 1, "route fleet must list assigned vehicle")

	var returned: Array[String] = garage.delete_route_and_return_fleet(route_id)
	assert(returned == ["bus_owned_1"], "deleted route must return assigned vehicle to garage")
	var restored: Dictionary = garage.get_vehicle("bus_owned_1")
	assert(restored.get("route_id") == "", "vehicle must be unassigned after route deletion")
	assert(restored.get("level") == 4, "vehicle level must survive route deletion")
	assert(restored.get("upgrades", {}).get("engine", {}).get("level") == 3, "vehicle upgrades must survive route deletion")
	assert(garage.get_garage_vehicles("bus").size() == 1, "vehicle must remain available in categorized garage")
	assert(not garage.purchase_vehicle("bad_mode", "plane"), "unknown modes can be prevented by game configuration in future")

	# Garage lists must keep independent scroll positions.
	var main_script = load("res://scripts/main.gd")
	assert(main_script != null, "main game UI must load for garage scrolling checks")
	var game = main_script.new()
	root.add_child(game)
	await process_frame
	game.map_rect = Rect2(16.0, 126.0, 480.0, 700.0)
	game.garage_selected_vehicle = "walk_test_vehicle"
	for index in range(3, 9):
		var station_id := "station_" + str(index)
		assert(game.simulation.register_station(station_id, Vector2(100.0 + index * 20.0, 200.0), 20), "extra station must register")
		game.station_points[station_id] = Vector2(100.0 + index * 20.0, 200.0)
	game.garage_vehicle_scroll = 5
	assert(game._garage_max_scroll("stations") == 3, "station list must calculate its own scroll range")
	game._scroll_garage("stations", 1)
	assert(game.garage_station_scroll == 1, "station list must advance independently")
	assert(game.garage_vehicle_scroll == 5, "station scrolling must not move the vehicle list")
	var station_scroll_point: Vector2 = game._garage_panel_rect().position + Vector2(30.0, 280.0)
	assert(game._garage_scroll_section_at(station_scroll_point) == "stations", "touching station rows must select station scrolling")
	game.queue_free()
	print("VEHICLE_GARAGE_TEST_OK")
	quit(0)
