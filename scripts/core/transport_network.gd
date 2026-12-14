extends RefCounted
## Owns route topology and one-route-per-vehicle assignment rules.

const MAX_VEHICLES_PER_ROUTE := 10

var route_registry
var routes: Dictionary = {}
var vehicle_to_route: Dictionary = {}

func _init(registry = null) -> void:
	route_registry = registry

func add_route(route_id: String, mode: String, station_a: String, station_b: String, capacity: int, points: PackedVector2Array = PackedVector2Array(), level: String = "surface") -> bool:
	if route_id.is_empty() or mode.is_empty() or station_a.is_empty() or station_b.is_empty():
		return false
	if station_a == station_b or capacity <= 0 or routes.has(route_id):
		return false
	var route_capacity: int = mini(capacity, MAX_VEHICLES_PER_ROUTE)
	routes[route_id] = {
		"id": route_id,
		"mode": mode,
		"from": station_a,
		"to": station_b,
		"capacity": route_capacity,
		"points": points.duplicate(),
		"level": level,
		"travel_time": _polyline_length(points) / 60.0,
		"vehicles": [],
		"active_vehicles": []
	}
	return true

func assign_vehicle(route_id: String, vehicle_id: String) -> bool:
	if not routes.has(route_id) or vehicle_id.is_empty() or vehicle_to_route.has(vehicle_id):
		return false
	var route: Dictionary = routes[route_id]
	var assigned: Array = route.get("vehicles", []).duplicate()
	if assigned.size() >= int(route.get("capacity", 0)):
		return false
	assigned.append(vehicle_id)
	route["vehicles"] = assigned
	routes[route_id] = route
	vehicle_to_route[vehicle_id] = route_id
	return true

func set_vehicle_active(vehicle_id: String, is_active: bool) -> bool:
	if not vehicle_to_route.has(vehicle_id):
		return false
	var route_id: String = str(vehicle_to_route[vehicle_id])
	var route: Dictionary = routes[route_id]
	var active: Array = route["active_vehicles"]
	if is_active:
		if active.has(vehicle_id):
			return true
		if active.size() >= int(route["capacity"]):
			return false
		active.append(vehicle_id)
	else:
		active.erase(vehicle_id)
	route["active_vehicles"] = active
	routes[route_id] = route
	return true

func return_vehicle_to_garage(vehicle_id: String) -> bool:
	if not vehicle_to_route.has(vehicle_id):
		return false
	var route_id: String = str(vehicle_to_route[vehicle_id])
	var route: Dictionary = routes[route_id]
	var assigned: Array = route["vehicles"]
	var active: Array = route["active_vehicles"]
	assigned.erase(vehicle_id)
	active.erase(vehicle_id)
	route["vehicles"] = assigned
	route["active_vehicles"] = active
	routes[route_id] = route
	vehicle_to_route.erase(vehicle_id)
	return true

func delete_route(route_id: String) -> Array:
	if not routes.has(route_id):
		return []
	var route: Dictionary = routes[route_id]
	var returned_vehicles: Array = route["vehicles"].duplicate()
	for vehicle_id in returned_vehicles:
		vehicle_to_route.erase(vehicle_id)
	if route_registry != null:
		route_registry.release_route_id(str(route["mode"]), route_id)
	routes.erase(route_id)
	return returned_vehicles

func get_route_vehicle_count(route_id: String) -> int:
	if not routes.has(route_id):
		return 0
	return routes[route_id]["vehicles"].size()

func get_route_active_count(route_id: String) -> int:
	if not routes.has(route_id):
		return 0
	return routes[route_id]["active_vehicles"].size()

func _polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total
