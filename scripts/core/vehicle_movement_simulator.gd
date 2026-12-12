extends RefCounted
## Moves owned vehicles along their assigned route polylines, reversing at endpoints.

var network
var garage
var runtime: Dictionary = {}

func _init(transport_network = null, vehicle_garage = null) -> void:
	network = transport_network
	garage = vehicle_garage

func start_vehicle(vehicle_id: String, speed: float = 90.0) -> bool:
	if network == null or garage == null or not network.vehicle_to_route.has(vehicle_id):
		return false
	var route_id: String = str(network.vehicle_to_route[vehicle_id])
	var route: Dictionary = network.routes[route_id]
	var points: PackedVector2Array = route.get("points", PackedVector2Array())
	if points.size() < 2:
		return false
	runtime[vehicle_id] = {"route_id": route_id, "distance": 0.0, "direction": 1.0, "speed": maxf(1.0, speed), "position": points[0]}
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
		var distance := float(state.get("distance", 0.0)) + float(state.get("direction", 1.0)) * float(state.get("speed", 90.0)) * delta
		if distance >= total_length:
			distance = total_length
			state["direction"] = -1.0
		elif distance <= 0.0:
			distance = 0.0
			state["direction"] = 1.0
		state["distance"] = distance
		state["position"] = _point_at_distance(points, distance)
		runtime[vehicle_id] = state

func get_vehicle_position(vehicle_id: String) -> Vector2:
	if not runtime.has(vehicle_id):
		return Vector2.ZERO
	return runtime[vehicle_id].get("position", Vector2.ZERO)

func get_runtime_snapshot() -> Dictionary:
	return runtime.duplicate(true)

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
