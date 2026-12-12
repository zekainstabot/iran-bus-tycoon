extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script = load("res://scripts/city/city_simulation.gd")
	assert(script != null, "city simulation must load")
	var city = script.new()
	city.money = 20000
	city.set_station_position("station_1", Vector2(100, 200))
	city.set_station_position("station_2", Vector2(300, 200))
	var points := PackedVector2Array([Vector2(300, 200), Vector2(220, 180), Vector2(100, 200)])
	var route_id: String = city.create_route("truck", "station_2", "station_1", points)
	assert(route_id == "U1", "first freight route must use the truck letter pool")
	var truck_id: String = city.purchase_vehicle("truck")
	assert(truck_id != "", "truck must be purchasable")
	assert(city.assign_vehicle(truck_id, route_id), "truck must be assignable to a compatible freight route")
	var order_id: String = city.freight_demand.create_order("station_2", "station_1", 10, 180)
	assert(order_id != "", "industrial demand must create a freight order")
	for index in range(70):
		city.update(0.1)
	assert(city.delivered_freight == 1, "truck must deliver its assigned freight order")
	assert(city.money >= 20000 - 8200 + 180, "freight reward must be paid after delivery")
	assert(city.freight_demand.get_order(order_id).status == "delivered", "freight order must be marked delivered")
	print("FREIGHT_DELIVERY_TEST_OK")
	quit(0)
