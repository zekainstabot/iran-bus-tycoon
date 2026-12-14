extends RefCounted
## Moves owned vehicles along their assigned route polylines, reversing at endpoints.

var network
var garage
var runtime: Dictionary = {}

func _init(transport_network = null, vehicle_garage = null) -> void:
	network = transport_network
	garage = vehicle_garage

func start_vehicle(vehicle_id: String, speed: float = 90.0, passenger_capacity: int = 1, cargo_capacity: int = 0, start_station: String = "") -> bool:
	if network == null or garage == null or not network.vehicle_to_route.has(vehicle_id):
		return false
	var route_id: String = str(network.vehicle_to_route[vehicle_id])
	var route: Dictionary = network.routes[route_id]
	var points: PackedVector2Array = route.get("points", PackedVector2Array())
	if points.size() < 2:
		return false
	var route_from: String = str(route.get("from", ""))
	var route_to: String = str(route.get("to", ""))
	if not start_station.is_empty() and start_station != route_from and start_station != route_to:
		return false
	var route_length := _polyline_length(points)
	var start_distance := route_length if start_station == route_to else 0.0
	var start_direction := -1.0 if start_station == route_to else 1.0
	var start_position: Vector2 = points[points.size() - 1] if start_station == route_to else points[0]
	runtime[vehicle_id] = {"route_id": route_id, "distance": start_distance, "direction": start_direction, "speed": maxf(1.0, speed), "position": start_position, "passenger_capacity": maxi(1, passenger_capacity), "passengers": [], "cargo_capacity": maxi(0, cargo_capacity), "cargo": []}
	return true

func stop_vehicle(vehicle_id: String) -> void:
	runtime.erase(vehicle_id)

func update(delta: float) -> void:
	if network == null:
		return
	for vehicle_id in runtime.keys():
		var state: Dictionary = runtime[vehicle_id]
		var route_id: String = str(state.get("route_id", ""))
		if not network.routes.has(route_id):
			runtime.erase(vehicle_id)
			continue
		var points: PackedVector2Array = network.routes[route_id].get("points", PackedVector2Array())
		var total_length := _polyline_length(points)
		if total_length <= 0.0:
			continue
		# Fold the full travelled distance across both endpoints instead of
		# clamping it; this preserves movement even after a long frame hitch.
		var phase := float(state.get("distance", 0.0))
		if float(state.get("direction", 1.0)) < 0.0:
			phase = total_length * 2.0 - phase
		phase = fposmod(phase + float(state.get("speed", 90.0)) * maxf(0.0, delta), total_length * 2.0)
		var distance: float
		if phase < total_length:
			distance = phase
			state["direction"] = 1.0
		else:
			distance = total_length * 2.0 - phase
			state["direction"] = -1.0
		state["distance"] = distance
		state["position"] = _point_at_distance(points, distance)
		runtime[vehicle_id] = state

func remap_route_geometry(vehicle_id: String, old_points: PackedVector2Array, new_points: PackedVector2Array) -> void:
	if not runtime.has(vehicle_id) or old_points.size() < 2 or new_points.size() < 2:
		return
	var old_length := _polyline_length(old_points)
	var new_length := _polyline_length(new_points)
	if old_length <= 0.001 or new_length <= 0.001:
		return
	var state: Dictionary = runtime[vehicle_id]
	var progress := clampf(float(state.get("distance", 0.0)) / old_length, 0.0, 1.0)
	var new_distance := progress * new_length
	state["distance"] = new_distance
	state["position"] = _point_at_distance(new_points, new_distance)
	runtime[vehicle_id] = state

func get_route_id(vehicle_id: String) -> String:
	return str(runtime.get(vehicle_id, {}).get("route_id", ""))

func get_vehicle_position(vehicle_id: String) -> Vector2:
	if not runtime.has(vehicle_id):
		return Vector2.ZERO
	return runtime[vehicle_id].get("position", Vector2.ZERO)

func is_at_station(vehicle_id: String, station_id: String, stations: Dictionary, radius: float = 14.0) -> bool:
	if not runtime.has(vehicle_id) or network == null:
		return false
	var state: Dictionary = runtime[vehicle_id]
	var route_id: String = str(state.get("route_id", ""))
	if not network.routes.has(route_id) or not stations.has(station_id):
		return false
	var route: Dictionary = network.routes[route_id]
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

func _polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total

func _point_at_distance(points: PackedVector2Array, distance: float) -> Vector2:
	var remaining := distance
	for index in range(points.size() - 1):
		var segment := points[index].distance_to(points[index + 1])
		if remaining <= segment:
			return points[index].lerp(points[index + 1], remaining / maxf(segment, 0.001))
		remaining -= segment
	return points[points.size() - 1]

func try_load_cargo(vehicle_id: String, order_id: String, destination_station: String, amount: int) -> bool:
	if not runtime.has(vehicle_id) or order_id.is_empty() or amount <= 0:
		return false
	var state: Dictionary = runtime[vehicle_id]
	var cargo: Array = state.get("cargo", [])
	var loaded := 0
	for item in cargo:
		loaded += int(item.get("amount", 0))
		if str(item.get("id", "")) == order_id:
			return true
	if loaded + amount > int(state.get("cargo_capacity", 0)):
		return false
	cargo.append({"id": order_id, "destination": destination_station, "amount": amount})
	state["cargo"] = cargo
	runtime[vehicle_id] = state
	return true

func get_vehicle_cargo(vehicle_id: String) -> Array:
	if not runtime.has(vehicle_id):
		return []
	return runtime[vehicle_id].get("cargo", []).duplicate(true)

func unload_cargo(vehicle_id: String, order_id: String) -> Dictionary:
	if not runtime.has(vehicle_id):
		return {}
	var state: Dictionary = runtime[vehicle_id]
	var cargo: Array = state.get("cargo", [])
	for index in range(cargo.size()):
		if str(cargo[index].get("id", "")) == order_id:
			var delivered: Dictionary = cargo[index].duplicate(true)
			cargo.remove_at(index)
			state["cargo"] = cargo
			runtime[vehicle_id] = state
			return delivered
	return {}

func get_vehicle_passengers(vehicle_id: String) -> Array:
	if not runtime.has(vehicle_id):
		return []
	return runtime[vehicle_id].get("passengers", []).duplicate(true)

func get_nearest_route_station(vehicle_id: String, stations: Dictionary) -> String:
	if not runtime.has(vehicle_id) or network == null:
		return ""
	var route_id: String = str(runtime[vehicle_id].get("route_id", ""))
	if not network.routes.has(route_id):
		return ""
	var route: Dictionary = network.routes[route_id]
	var from_station: String = str(route.get("from", ""))
	var to_station: String = str(route.get("to", ""))
	if not stations.has(from_station) or not stations.has(to_station):
		return ""
	var position: Vector2 = runtime[vehicle_id].get("position", Vector2.ZERO)
	var from_distance: float = position.distance_to(stations[from_station]["position"])
	var to_distance: float = position.distance_to(stations[to_station]["position"])
	return from_station if from_distance <= to_distance else to_station

