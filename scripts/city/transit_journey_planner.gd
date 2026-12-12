extends RefCounted
## Finds a complete multi-route journey to a citizen's actual destination.
## Transfer count is not capped; every reachable station can be considered.

func find_journey(network, start_station: String, destination_station: String, allowed_modes: Array[String] = [], mode_preferences: Dictionary = {}) -> Array[Dictionary]:
	if network == null or start_station.is_empty() or destination_station.is_empty():
		return []
	if start_station == destination_station:
		return []

	var best_cost: Dictionary = {start_station: 0.0}
	var previous: Dictionary = {}
	var unvisited: Array[String] = [start_station]
	var visited: Dictionary = {}

	while not unvisited.is_empty():
		var current_station: String = _lowest_cost_station(unvisited, best_cost)
		unvisited.erase(current_station)
		if current_station == destination_station:
			break
		if visited.has(current_station):
			continue
		visited[current_station] = true

		for route_id in network.routes:
			var route: Dictionary = network.routes[route_id]
			var mode: String = str(route.get("mode", ""))
			if not allowed_modes.is_empty() and not allowed_modes.has(mode):
				continue
			if network.get_route_active_count(str(route_id)) <= 0:
				continue
			if int(route.get("available_seats", 1)) <= 0:
				continue
			var from_station: String = str(route.get("from", ""))
			var to_station: String = str(route.get("to", ""))
			var next_station: String = ""
			if from_station == current_station:
				next_station = to_station
			elif to_station == current_station:
				next_station = from_station
			if next_station.is_empty() or visited.has(next_station):
				continue
			var route_cost: float = _route_generalized_cost(route, network, mode_preferences)
			var candidate_cost: float = float(best_cost[current_station]) + route_cost
			if candidate_cost < float(best_cost.get(next_station, INF)):
				best_cost[next_station] = candidate_cost
				previous[next_station] = {"station_id": current_station, "route_id": str(route_id), "mode": mode}
				if not unvisited.has(next_station):
					unvisited.append(next_station)

	if not previous.has(destination_station):
		return []
	var journey: Array[Dictionary] = []
	var cursor: String = destination_station
	while cursor != start_station:
		if not previous.has(cursor):
			return []
		var step: Dictionary = previous[cursor]
		journey.push_front({
			"from_station": str(step["station_id"]),
			"to_station": cursor,
			"route_id": str(step["route_id"]),
			"mode": str(step["mode"])
		})
		cursor = str(step["station_id"])
	return journey

func _route_generalized_cost(route: Dictionary, network, mode_preferences: Dictionary = {}) -> float:
	var capacity: int = max(1, int(route.get("capacity", 1)))
	var active_count: int = network.get_route_active_count(str(route.get("id", "")))
	var vehicle_count: int = max(1, network.get_route_vehicle_count(str(route.get("id", ""))))
	var wait_cost: float = 10.0 / float(maxi(1, active_count))
	var length_cost: float = maxf(0.1, float(route.get("travel_time", 5.0)))
	var total_seats: int = maxi(1, int(route.get("total_seats", vehicle_count)))
	var available_seats: int = maxi(0, int(route.get("available_seats", total_seats)))
	var seat_pressure: float = 1.0 - float(available_seats) / float(total_seats)
	var mode_preference: float = maxf(0.1, float(mode_preferences.get(str(route.get("mode", "")), 1.0)))
	return (length_cost * (1.0 + seat_pressure * 2.0) + wait_cost) * mode_preference

func _lowest_cost_station(stations: Array[String], costs: Dictionary) -> String:
	var selected: String = stations[0]
	var selected_cost: float = float(costs.get(selected, INF))
	for station_id in stations:
		var candidate: float = float(costs.get(station_id, INF))
		if candidate < selected_cost:
			selected = station_id
			selected_cost = candidate
	return selected
