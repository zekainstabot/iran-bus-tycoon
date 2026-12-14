extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script = load("res://scripts/city/city_simulation.gd")
	assert(script != null, "city simulation must load")
	var city = script.new()
	city.set_station_position("station_1", Vector2(100, 200))
	city.set_station_position("station_2", Vector2(300, 200))
	var points := PackedVector2Array([Vector2(100, 200), Vector2(160, 180), Vector2(240, 220), Vector2(300, 200)])
	var route_id: String = city.create_route("walk", "station_1", "station_2", points)
	assert(route_id == "A1", "first pedestrian route must receive A1")
	assert(city.network.routes[route_id].points.size() == 4, "freehand route geometry must be retained")
	assert(city.network.routes[route_id].capacity == 10, "route capacity must follow the ten-vehicle category limit")
	var vehicle_id: String = city.purchase_vehicle("walk")
	assert(vehicle_id != "", "vehicle purchase must put a vehicle in the garage")
	assert(city.assign_vehicle(vehicle_id, route_id), "garage vehicle must be assignable to a compatible route")
	assert(city.network.get_route_vehicle_count(route_id) == 1, "assigned vehicle must consume route capacity")
	assert(city.network.get_route_active_count(route_id) == 1, "assigned vehicle must enter traffic")
	for index in range(70):
		city.update(0.1)
	assert(city.completed_passengers > 0, "purposeful citizens must board and reach their actual destination")
	var old_money: int = city.money
	assert(old_money > 4900, "fare must be earned after a citizen reaches the final destination")
	var deleted: Array[String] = city.delete_route(route_id)
	assert(deleted == [vehicle_id], "deleting a route must return its fleet to the garage")
	assert(city.garage.get_vehicle(vehicle_id).route_id == "", "returned vehicle must remain owned and unassigned")
	assert(city.garage.get_garage_vehicles("walk").size() == 1, "returned vehicle must remain in the correct garage category")
	var replacement: String = city.create_route("walk", "station_1", "station_2", points)
	assert(replacement == "A1", "the first new route of the same type must reuse the deleted ID")
	print("INTEGRATED_CITY_SIMULATION_TEST_OK")
	quit(0)
