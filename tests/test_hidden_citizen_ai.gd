extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var registry_script = load("res://scripts/core/route_registry.gd")
	var network_script = load("res://scripts/core/transport_network.gd")
	var demand_script = load("res://scripts/city/citizen_demand_simulator.gd")
	var planner_script = load("res://scripts/city/transit_journey_planner.gd")
	assert(registry_script != null and network_script != null, "transport core must load")
	assert(demand_script != null and planner_script != null, "hidden citizen simulation modules must load")

	var registry = registry_script.new()
	registry.configure_letter_pools({"bus": ["P"], "walk": ["A"]})
	var network = network_script.new(registry)
	var route_ids: Array[String] = []
	for pair in [["station_a", "station_b"], ["station_b", "station_c"], ["station_c", "station_d"]]:
		var route_id: String = registry.create_route_id("bus")
		assert(network.add_route(route_id, "bus", pair[0], pair[1], 4), "route segment must be created")
		assert(network.assign_vehicle(route_id, "vehicle_" + route_id), "route must receive its assigned vehicle")
		assert(network.set_vehicle_active("vehicle_" + route_id, true), "assigned vehicle must enter service")
		route_ids.append(route_id)

	var planner = planner_script.new()
	var journey: Array[Dictionary] = planner.find_journey(network, "station_a", "station_d")
	assert(journey.size() == 3, "citizen planner must support journeys with multiple transfers")
	assert(journey[0]["from_station"] == "station_a" and journey[2]["to_station"] == "station_d", "journey must reach the requested destination")
	assert(planner.find_journey(network, "station_d", "station_a").size() == 3, "routes must be traversable in both directions")

	var demand = demand_script.new()
	assert(demand.register_zone("home_1", "residential", ["station_a"]), "residential zone must register")
	assert(demand.register_zone("work_1", "industrial", ["station_d"]), "industrial zone must register")
	assert(demand.register_zone("shops_1", "commercial", ["station_c"]), "commercial zone must register")
	assert(demand.register_zone("park_1", "leisure", ["station_b"]), "leisure zone must register")
	var profile := {
		"id": "citizen_001",
		"home_zone": "home_1",
		"work_zone": "work_1",
		"shopping_zones": ["shops_1"],
		"leisure_zones": ["park_1"]
	}
	assert(demand.register_citizen(profile), "citizen with a home and work destination must register")
	var commute: Dictionary = demand.get_daily_goal("citizen_001", 8)
	assert(commute.get("activity") == "commute_to_work", "citizen must follow their commute schedule")
	assert(commute.get("target_zone_id") == "work_1", "citizen commute must have a concrete destination")
	assert(commute.get("target_zone_type") == "industrial", "destination land use must remain internal simulation data")
	assert(commute.get("destination_station_ids", []).has("station_d"), "zone must resolve to destination stations")
	var shopping: Dictionary = demand.get_daily_goal("citizen_001", 17)
	assert(shopping.get("activity") == "shopping", "citizen must have a separate shopping goal")
	assert(shopping.get("target_zone_id") == "shops_1", "shopping destination must be selected from assigned zones")
	assert(demand.get_population_count() == 1, "citizen population must be tracked internally")

	print("HIDDEN_CITIZEN_AI_TEST_OK")
	quit(0)
