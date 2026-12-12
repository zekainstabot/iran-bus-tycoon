undefined
func get_route_id(vehicle_id: String) -> String:
	return str(runtime.get(vehicle_id, {}).get("route_id", ""))

func is_at_station(vehicle_id: String, station_id: String, stations: Dictionary, radius: float = 14.0) -> bool:
	if not runtime.has(vehicle_id) or network == null:
		return false
	var state: Dictionary = runtime[vehicle_id]
	var route_id: String = str(state.get("route_id", ""))
	if not network.routes.has(route_id) or not stations.has(station_id):
		return false
	var route: Dictionary = network.routes[route_id]
	var points: PackedVector2Array = route.get("points", PackedVector2Array())
	if points.size() < 2:
		return false
	var position: Vector2 = state.get("position", Vector2.ZERO)
	var direction: float = float(state.get("direction", 1.0))
	if str(route.get("from", "")) == station_id:
		return direction > 0.0 and position.distance_to(stations[station_id]["position"]) <= radius
	if str(route.get("to", "")) == station_id:
		return direction < 0.0 and position.distance_to(stations[station_id]["position"]) <= radius
	return false

func try_board(vehicle_id: String, passenger_id: String, destination_station: String, passenger_count: int = 1) -> bool:
	if not runtime.has(vehicle_id) or passenger_id.is_empty():
		return false
	var state: Dictionary = runtime[vehicle_id]
	var passengers: Array = state.get("passengers", [])
	for passenger in passengers:
		if str(passenger.get("id", "")) == passenger_id:
			return true
	var occupied := 0
	for passenger in passengers:
		occupied += int(passenger.get("count", 1))
	if occupied + passenger_count > int(state.get("passenger_capacity", 1)):
		return false
	passengers.append({"id": passenger_id, "destination": destination_station, "count": passenger_count})
	state["passengers"] = passengers
	runtime[vehicle_id] = state
	return true

func has_passenger(vehicle_id: String, passenger_id: String) -> bool:
	if not runtime.has(vehicle_id):
		return false
	for passenger in runtime[vehicle_id].get("passengers", []):
		if str(passenger.get("id", "")) == passenger_id:
			return true
	return false

func remove_passenger(vehicle_id: String, passenger_id: String) -> bool:
	if not runtime.has(vehicle_id):
		return false
	var state: Dictionary = runtime[vehicle_id]
	var passengers: Array = state.get("passengers", [])
	for index in range(passengers.size()):
		if str(passengers[index].get("id", "")) == passenger_id:
			passengers.remove_at(index)
			state["passengers"] = passengers
			runtime[vehicle_id] = state
			return true
	return false

func get_vehicle_passenger_count(vehicle_id: String) -> int:
	if not runtime.has(vehicle_id):
		return 0
	var count := 0
	for passenger in runtime[vehicle_id].get("passengers", []):
		count += int(passenger.get("count", 1))
	return count
