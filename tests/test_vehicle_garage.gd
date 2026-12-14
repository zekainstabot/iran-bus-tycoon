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
	# Route geometry and an active vehicle must stay aligned when the viewport changes.
	var sim = game.simulation
	sim.set_station_position("station_1", Vector2(40.0, 80.0))
	sim.set_station_position("station_2", Vector2(240.0, 80.0))
	var route_points := PackedVector2Array([Vector2(40.0, 80.0), Vector2(140.0, 130.0), Vector2(240.0, 80.0)])
	var resize_route: String = sim.create_route("walk", "station_1", "station_2", route_points)
	assert(not resize_route.is_empty(), "route for resize regression must be created")
	var resize_vehicle: String = sim.purchase_vehicle("walk")
	assert(not resize_vehicle.is_empty() and sim.assign_vehicle(resize_vehicle, resize_route, "station_1"), "vehicle for resize regression must be active")
	var old_route_points: PackedVector2Array = sim.network.routes[resize_route]["points"]
	var moved_route_points := PackedVector2Array([Vector2(80.0, 160.0), Vector2(280.0, 260.0), Vector2(480.0, 160.0)])
	sim.movement.runtime[resize_vehicle]["distance"] = sim.movement._polyline_length(old_route_points) * 0.5
	sim.movement.remap_route_geometry(resize_vehicle, old_route_points, moved_route_points)
	var remapped_position: Vector2 = sim.get_vehicle_position(resize_vehicle)
	assert(remapped_position.distance_to(Vector2(280.0, 260.0)) < 0.1, "active vehicle must preserve route progress after geometry resize")
	# The entire network, not just an individual route, is limited to ten active vehicles.
	var fleet_ids: Array[String] = [resize_vehicle]
	for index in range(9):
		var fleet_vehicle: String = sim.purchase_vehicle("walk")
		assert(not fleet_vehicle.is_empty(), "additional fleet vehicle must be purchasable")
		assert(sim.assign_vehicle(fleet_vehicle, resize_route, "station_1"), "fleet slots 2 through 10 must be assignable")
		fleet_ids.append(fleet_vehicle)
	assert(sim.get_active_vehicle_count() == 10, "network must stop at ten active vehicles")
	var overflow_vehicle: String = sim.purchase_vehicle("walk")
	assert(not overflow_vehicle.is_empty(), "eleventh vehicle may be owned in garage")
	assert(not sim.assign_vehicle(overflow_vehicle, resize_route, "station_1"), "eleventh active vehicle must be rejected")
	assert(sim.get_garage_inventory("walk").size() == 1, "rejected vehicle must remain in garage")
	assert(sim.return_vehicle(fleet_ids[0]), "returning an active vehicle must free a network slot")
	assert(sim.assign_vehicle(overflow_vehicle, resize_route, "station_1"), "freed network slot must accept a garage vehicle")
	assert(sim.get_active_vehicle_count() == 10, "active fleet count must return to ten after reassignment")
	assert(sim.network.routes[resize_route]["capacity"] == 10, "pedestrian routes must also be capped at ten vehicles")
	# Enforce the route-level limit independently of the network-wide active limit.
	var cap_registry = registry_script.new()
	cap_registry.configure_default_letter_pools()
	var cap_network = network_script.new(cap_registry)
	assert(cap_network.add_route("A1", "walk", "station_x", "station_y", 20), "route must be created even when caller requests a larger capacity")
	assert(cap_network.routes["A1"]["capacity"] == 10, "network core must clamp every route to ten vehicles")
	for index in range(10):
		assert(cap_network.assign_vehicle("A1", "route_cap_" + str(index)), "first ten vehicles must fit on one route")
	assert(not cap_network.assign_vehicle("A1", "route_cap_11"), "eleventh assigned vehicle on one route must be rejected")
	assert(cap_network.get_route_vehicle_count("A1") == 10, "route assignment count must never exceed ten")
	# Large frame deltas must preserve the distance travelled across multiple endpoints.
	var movement_network = network_script.new()
	var movement_points := PackedVector2Array([Vector2.ZERO, Vector2(100.0, 0.0)])
	assert(movement_network.add_route("move_route", "walk", "station_x", "station_y", 10, movement_points), "movement test route must be created")
	var movement_garage = garage_script.new(movement_network)
	assert(movement_garage.purchase_vehicle("movement_vehicle", "walk"), "movement test vehicle must be purchased")
	assert(movement_garage.assign_to_route("movement_vehicle", "move_route"), "movement test vehicle must be assigned")
	var movement_script = load("res://scripts/core/vehicle_movement_simulator.gd")
	var movement = movement_script.new(movement_network, movement_garage)
	assert(movement.start_vehicle("movement_vehicle", 10.0), "movement test vehicle must start")
	movement.update(25.0)
	assert(absf(float(movement.runtime["movement_vehicle"]["distance"]) - 50.0) < 0.01, "long frame must retain movement after two endpoint reversals")
	assert(float(movement.runtime["movement_vehicle"]["direction"]) > 0.0, "vehicle direction must reflect the final leg after long frame")
	movement.update(6.0)
	assert(absf(float(movement.runtime["movement_vehicle"]["distance"]) - 90.0) < 0.01, "movement must continue correctly after a hitch")
	assert(float(movement.runtime["movement_vehicle"]["direction"]) < 0.0, "vehicle must reverse at the far endpoint")
	game.queue_free()
	print("VEHICLE_GARAGE_TEST_OK")
	quit(0)
