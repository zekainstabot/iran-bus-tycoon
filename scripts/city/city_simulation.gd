extends RefCounted
## Integrated city simulation: transport network, garage, passenger journeys and hidden citizen schedules.

const RouteRegistry = preload("res://scripts/core/route_registry.gd")
const TransportNetwork = preload("res://scripts/core/transport_network.gd")
const RouteGeometryValidator = preload("res://scripts/core/route_geometry_validator.gd")
const VehicleGarage = preload("res://scripts/core/vehicle_garage.gd")
const VehicleMovement = preload("res://scripts/core/vehicle_movement_simulator.gd")
const CitizenDemand = preload("res://scripts/city/citizen_demand_simulator.gd")
const JourneyPlanner = preload("res://scripts/city/transit_journey_planner.gd")
const FreightDemand = preload("res://scripts/city/freight_demand_simulator.gd")
const MissionManager = preload("res://scripts/city/mission_manager.gd")

const ROUTE_CAPACITY := {"walk": 10, "motorcycle": 10, "taxi": 10, "bus": 10, "truck": 5}
const MAX_ACTIVE_VEHICLES := 10
const VEHICLE_CATALOG := {
	"walk": {"cost": 100, "speed": 42.0, "passenger_capacity": 1, "fare_base": 3},
	"motorcycle": {"cost": 650, "speed": 95.0, "passenger_capacity": 1, "fare_base": 8},
	"taxi": {"cost": 1800, "speed": 78.0, "passenger_capacity": 4, "fare_base": 15},
	"bus": {"cost": 6500, "speed": 48.0, "passenger_capacity": 40, "fare_base": 5},
	"truck": {"cost": 8200, "speed": 42.0, "cargo_capacity": 20, "fare_base": 0}
}

var registry
var network
var geometry_validator
var garage
var movement
var citizen_demand
var journey_planner
var freight_demand
var mission_manager
var stations: Dictionary = {}
var money: int = 5000
var last_route_error: String = ""
var completed_passengers: int = 0
var cancelled_trips: int = 0
var network_revision: int = 0
var delivered_freight: int = 0
var _vehicle_serial: int = 0
var _simulation_clock_minutes: float = 7.0 * 60.0
var _last_goal_hour: int = -1
var citizen_journeys: Dictionary = {}

func _init() -> void:
	registry = RouteRegistry.new()
	registry.configure_default_letter_pools()
	network = TransportNetwork.new(registry)
	geometry_validator = RouteGeometryValidator.new()
	garage = VehicleGarage.new(network)
	movement = VehicleMovement.new(network, garage)
	citizen_demand = CitizenDemand.new()
	journey_planner = JourneyPlanner.new()
	freight_demand = FreightDemand.new()
	mission_manager = MissionManager.new()
	register_station("station_1", Vector2.ZERO, 20)
	register_station("station_2", Vector2.ZERO, 20)
	_seed_hidden_city()
	_seed_initial_station_population()

func register_station(station_id: String, position: Vector2, population_capacity: int = 20) -> bool:
	if station_id.is_empty() or stations.has(station_id) or population_capacity < 1:
		return false
	stations[station_id] = {"id": station_id, "position": position, "population_capacity": population_capacity, "level": 1, "waiting": []}
	return true

func set_station_position(station_id: String, position: Vector2) -> void:
	if stations.has(station_id):
		var station: Dictionary = stations[station_id]
		station["position"] = position
		stations[station_id] = station

func upgrade_station(station_id: String) -> bool:
	if not stations.has(station_id):
		return false
	var station: Dictionary = stations[station_id]
	var level: int = int(station.get("level", 1))
	var connected_routes := 0
	for route_id in network.routes:
		var route: Dictionary = network.routes[route_id]
		if route.get("from") == station_id or route.get("to") == station_id:
			connected_routes += 1
	var required_passengers := level * 10
	var required_connections := level + 1
	if completed_passengers < required_passengers or connected_routes < required_connections:
		return false
	station["level"] = level + 1
	station["population_capacity"] = int(station.get("population_capacity", 20)) + 10
	stations[station_id] = station
	return true

func create_route(mode: String, station_a: String, station_b: String, points: PackedVector2Array, level: String = "surface") -> String:
	last_route_error = "Invalid route endpoints or transport category."
	if not ROUTE_CAPACITY.has(mode) or not stations.has(station_a) or not stations.has(station_b) or station_a == station_b:
		return ""
	var complete_points := points.duplicate()
	if complete_points.size() < 2:
		last_route_error = "A route needs at least two points."
		return ""
	complete_points[0] = stations[station_a]["position"]
	complete_points[complete_points.size() - 1] = stations[station_b]["position"]
	var validation: Dictionary = geometry_validator.validate_route(complete_points, level, network.routes)
	if not bool(validation.get("valid", false)):
		last_route_error = str(validation.get("reason", "Route geometry is not valid."))
		return ""
	var route_id: String = registry.create_route_id(mode)
	if route_id.is_empty():
		last_route_error = "No route identifiers are configured for this category."
		return ""
	var capacity: int = int(ROUTE_CAPACITY[mode])
	if not network.add_route(route_id, mode, station_a, station_b, capacity, complete_points, level):
		registry.release_route_id(mode, route_id)
		last_route_error = "The route could not be added to the network."
		return ""
	var route_record: Dictionary = network.routes[route_id]
	route_record["travel_time"] = _polyline_length(complete_points) / maxf(1.0, float(VEHICLE_CATALOG[mode].get("speed", 50.0)))
	route_record["available_seats"] = 0
	network.routes[route_id] = route_record
	network_revision += 1
	last_route_error = ""
	return route_id

func delete_route(route_id: String) -> Array[String]:
	var vehicle_ids: Array[String] = []
	if not network.routes.has(route_id):
		return vehicle_ids
	for vehicle_id in network.routes[route_id]["vehicles"]:
		vehicle_ids.append(str(vehicle_id))
		_disembark_vehicle(str(vehicle_id))
		movement.stop_vehicle(str(vehicle_id))
	var returned: Array[String] = garage.delete_route_and_return_fleet(route_id)
	network_revision += 1
	return returned

func purchase_vehicle(mode: String) -> String:
	if not VEHICLE_CATALOG.has(mode):
		return ""
	var spec: Dictionary = VEHICLE_CATALOG[mode].duplicate(true)
	var cost: int = int(spec["cost"])
	if money < cost:
		return ""
	money -= cost
	_vehicle_serial += 1
	var vehicle_id := mode + "_" + str(_vehicle_serial)
	if not garage.purchase_vehicle(vehicle_id, mode, spec):
		money += cost
		return ""
	return vehicle_id

func get_active_vehicle_count() -> int:
	var total := 0
	for route_id in network.routes:
		total += network.get_route_active_count(str(route_id))
	return total

func assign_vehicle(vehicle_id: String, route_id: String, start_station: String = "") -> bool:
	if get_active_vehicle_count() >= MAX_ACTIVE_VEHICLES:
		return false
	if not network.routes.has(route_id):
		return false
	var route_record: Dictionary = network.routes[route_id]
	if not start_station.is_empty() and start_station != str(route_record["from"]) and start_station != str(route_record["to"]):
		return false
	if not garage.assign_to_route(vehicle_id, route_id):
		return false
	if not network.set_vehicle_active(vehicle_id, true):
		garage.return_to_garage(vehicle_id)
		return false
	var spec: Dictionary = garage.get_vehicle(vehicle_id).get("specifications", {})
	if not movement.start_vehicle(vehicle_id, float(spec.get("speed", 50.0)), int(spec.get("passenger_capacity", 1)), int(spec.get("cargo_capacity", 0)), start_station):
		network.set_vehicle_active(vehicle_id, false)
		garage.return_to_garage(vehicle_id)
		return false
	network_revision += 1
	return true

func return_vehicle(vehicle_id: String) -> bool:
	_disembark_vehicle(vehicle_id)
	movement.stop_vehicle(vehicle_id)
	if network.vehicle_to_route.has(vehicle_id):
		network.set_vehicle_active(vehicle_id, false)
	var returned: bool = garage.return_to_garage(vehicle_id)
	if returned:
		network_revision += 1
	return returned

func get_route_ids(mode: String = "") -> Array[String]:
	var result: Array[String] = []
	for route_id in network.routes:
		if mode.is_empty() or str(network.routes[route_id]["mode"]) == mode:
			result.append(str(route_id))
	result.sort()
	return result

func get_garage_inventory(mode: String = "") -> Array[Dictionary]:
	return garage.get_garage_vehicles(mode)

func get_route_fleet(route_id: String) -> Array[Dictionary]:
	return garage.get_route_vehicles(route_id)

func get_vehicle_position(vehicle_id: String) -> Vector2:
	return movement.get_vehicle_position(vehicle_id)

func update(delta: float) -> void:
	movement.update(delta)
	_refresh_route_loads()
	_refresh_missions()
	_process_citizen_journeys(delta)
	_process_freight_orders()
	_simulation_clock_minutes += delta
	var hour: int = int(floor(_simulation_clock_minutes / 60.0)) % 24
	if hour != _last_goal_hour:
		_last_goal_hour = hour
		_refresh_citizen_goals(hour)
		_refresh_freight_orders(hour)
	if _simulation_clock_minutes >= 24.0 * 60.0:
		_simulation_clock_minutes = fmod(_simulation_clock_minutes, 24.0 * 60.0)
		citizen_demand.advance_day()

func get_city_time_hour() -> int:
	return int(floor(_simulation_clock_minutes / 60.0)) % 24

func _refresh_citizen_goals(hour: int) -> void:
	for citizen_id in citizen_demand.citizens:
		if citizen_journeys.has(citizen_id):
			continue
		var goal: Dictionary = citizen_demand.get_daily_goal(str(citizen_id), hour)
		if goal.is_empty():
			continue
		var agent = citizen_demand.citizens[citizen_id]
		var origin_zone: String = str(agent.current_zone_id)
		var destination_zone: String = str(goal.get("target_zone_id", ""))
		var origin_stations: Array = citizen_demand.zone_stations.get(origin_zone, [])
		var destination_stations: Array = goal.get("destination_station_ids", [])
		if origin_stations.is_empty() or destination_stations.is_empty():
			continue
		var origin_station: String = str(origin_stations[0])
		var destination_station: String = str(destination_stations[0])
		if origin_station == destination_station:
			agent.arrive_at_zone(destination_zone)
			continue
		var journey: Array[Dictionary] = journey_planner.find_journey(network, origin_station, destination_station, ["walk", "motorcycle", "taxi", "bus"], agent.mode_preferences)
		if journey.is_empty():
			citizen_journeys[citizen_id] = {"goal": goal, "origin_station": origin_station, "destination_station": destination_station, "destination_zone": destination_zone, "legs": [], "leg_index": 0, "waiting_minutes": 0.0, "status": "waiting", "vehicle_id": "", "planned_revision": network_revision}
			_queue_citizen(origin_station, str(citizen_id))
		else:
			agent.set_journey(journey)
			citizen_journeys[citizen_id] = {"goal": goal, "origin_station": origin_station, "destination_station": destination_station, "destination_zone": destination_zone, "legs": journey, "leg_index": 0, "waiting_minutes": 0.0, "status": "waiting", "vehicle_id": "", "planned_revision": network_revision}
			_queue_citizen(origin_station, str(citizen_id))

func _process_citizen_journeys(delta: float) -> void:
	var waiting_delta := delta
	for citizen_id in citizen_journeys.keys():
		if not citizen_demand.citizens.has(citizen_id):
			citizen_journeys.erase(citizen_id)
			continue
		var trip: Dictionary = citizen_journeys[citizen_id]
		var agent = citizen_demand.citizens[citizen_id]
		var legs: Array = trip.get("legs", [])
		if str(trip.get("status", "")) == "waiting" and int(trip.get("planned_revision", -1)) != network_revision:
			var replan_origin: String = str(trip.get("origin_station", ""))
			var previous_index: int = int(trip.get("leg_index", 0))
			if previous_index < legs.size():
				replan_origin = str(legs[previous_index].get("from_station", replan_origin))
			var retry: Array[Dictionary] = journey_planner.find_journey(network, replan_origin, str(trip.get("destination_station", "")), ["walk", "motorcycle", "taxi", "bus"], agent.mode_preferences)
			trip["origin_station"] = replan_origin
			trip["legs"] = retry
			trip["leg_index"] = 0
			trip["planned_revision"] = network_revision
			legs = retry
			if not retry.is_empty():
				agent.set_journey(retry)
		var leg_index: int = int(trip.get("leg_index", 0))
		if leg_index >= legs.size():
			if legs.is_empty():
				# Keep passengers at their origin until a usable route is built.
				citizen_journeys[citizen_id] = trip
				continue
			if str(trip.get("status", "")) == "waiting":
				trip["waiting_minutes"] = float(trip.get("waiting_minutes", 0.0)) + waiting_delta
				if float(trip["waiting_minutes"]) > agent.patience_minutes:
					agent.apply_waiting_time(float(trip["waiting_minutes"]))
					_remove_from_all_queues(str(citizen_id))
					cancelled_trips += 1
					citizen_journeys.erase(citizen_id)
				else:
					citizen_journeys[citizen_id] = trip
			continue
		var leg: Dictionary = legs[leg_index]
		var route_id: String = str(leg.get("route_id", ""))
		var from_station: String = str(leg.get("from_station", ""))
		var to_station: String = str(leg.get("to_station", ""))
		var aboard_vehicle: String = str(trip.get("vehicle_id", ""))
		if not aboard_vehicle.is_empty():
			if movement.is_at_station(aboard_vehicle, to_station, stations):
				movement.remove_passenger(aboard_vehicle, str(citizen_id))
				var route: Dictionary = network.routes.get(route_id, {})
				var mode: String = str(route.get("mode", "walk"))
				var base_fare: int = int(VEHICLE_CATALOG.get(mode, {}).get("fare_base", 3))
				var is_final_leg := leg_index + 1 >= legs.size()
				if is_final_leg:
					var fare := base_fare + int(maxf(1.0, float(route.get("travel_time", 1.0)) * 0.5))
					money += fare
					completed_passengers += 1
				trip["vehicle_id"] = ""
				trip["leg_index"] = leg_index + 1
				trip["waiting_minutes"] = 0.0
				trip["status"] = "waiting"
				trip["planned_revision"] = network_revision
				if int(trip["leg_index"]) >= legs.size():
					agent.arrive_at_zone(str(trip.get("destination_zone", "")))
					citizen_journeys.erase(citizen_id)
				else:
					_queue_citizen(str(legs[int(trip["leg_index"])]["from_station"]), str(citizen_id))
					citizen_journeys[citizen_id] = trip
			else:
				citizen_journeys[citizen_id] = trip
			continue
		var boarded := false
		for vehicle_id in network.vehicle_to_route.keys():
			if str(network.vehicle_to_route[vehicle_id]) != route_id:
				continue
			if movement.is_at_station(str(vehicle_id), from_station, stations) and movement.try_board(str(vehicle_id), str(citizen_id), to_station):
				trip["vehicle_id"] = str(vehicle_id)
				trip["status"] = "riding"
				_remove_from_queue(from_station, str(citizen_id))
				boarded = true
				break
		if not boarded:
			trip["waiting_minutes"] = float(trip.get("waiting_minutes", 0.0)) + waiting_delta
			if float(trip["waiting_minutes"]) > agent.patience_minutes:
				agent.apply_waiting_time(float(trip["waiting_minutes"]))
				_remove_from_all_queues(str(citizen_id))
				cancelled_trips += 1
				citizen_journeys.erase(citizen_id)
				continue
		citizen_journeys[citizen_id] = trip

func _disembark_vehicle(vehicle_id: String) -> void:
	var nearest_station: String = movement.get_nearest_route_station(vehicle_id, stations)
	for passenger in movement.get_vehicle_passengers(vehicle_id):
		var passenger_id: String = str(passenger.get("id", ""))
		movement.remove_passenger(vehicle_id, passenger_id)
		if not citizen_journeys.has(passenger_id):
			continue
		var trip: Dictionary = citizen_journeys[passenger_id]
		var fallback_station: String = str(trip.get("origin_station", ""))
		var recovery_station: String = nearest_station if nearest_station != "" else fallback_station
		trip["origin_station"] = recovery_station
		trip["legs"] = []
		trip["leg_index"] = 0
		trip["vehicle_id"] = ""
		trip["status"] = "waiting"
		trip["waiting_minutes"] = 0.0
		trip["planned_revision"] = -1
		citizen_journeys[passenger_id] = trip
		_queue_citizen(recovery_station, passenger_id)
	for cargo in movement.get_vehicle_cargo(vehicle_id):
		freight_demand.return_to_waiting(str(cargo.get("id", "")))

func _refresh_freight_orders(hour: int) -> void:
	if not [8, 12, 16, 20].has(hour):
		return
	var amount := 6 + int(freight_demand.serial % 10)
	freight_demand.create_order("station_2", "station_1", amount, amount * 18)

func _process_freight_orders() -> void:
	for order in freight_demand.get_waiting_orders():
		var origin: String = str(order.get("origin_station", ""))
		var destination: String = str(order.get("destination_station", ""))
		for vehicle_id in network.vehicle_to_route.keys():
			var vehicle_key: String = str(vehicle_id)
			var route_id: String = str(network.vehicle_to_route[vehicle_id])
			if str(network.routes[route_id].get("mode", "")) != "truck":
				continue
			var route: Dictionary = network.routes[route_id]
			var connects_pair := (str(route["from"]) == origin and str(route["to"]) == destination) or (str(route["to"]) == origin and str(route["from"]) == destination)
			if not connects_pair or not movement.is_at_station(vehicle_key, origin, stations):
				continue
			if movement.try_load_cargo(vehicle_key, str(order["id"]), destination, int(order["amount"])):
				freight_demand.mark_loaded(str(order["id"]), vehicle_key)
				break
	for order in freight_demand.get_active_orders():
		var vehicle_id: String = str(order.get("vehicle_id", ""))
		var destination: String = str(order.get("destination_station", ""))
		if movement.is_at_station(vehicle_id, destination, stations):
			var cargo: Dictionary = movement.unload_cargo(vehicle_id, str(order["id"]))
			if not cargo.is_empty():
				var delivered: Dictionary = freight_demand.mark_delivered(str(order["id"]))
				money += int(delivered.get("reward", 0))
				delivered_freight += 1

func _queue_citizen(station_id: String, citizen_id: String) -> void:
	if not stations.has(station_id):
		return
	var station: Dictionary = stations[station_id]
	var waiting: Array = station.get("waiting", [])
	if waiting.size() < int(station.get("population_capacity", 20)) and not waiting.has(citizen_id):
		waiting.append(citizen_id)
	station["waiting"] = waiting
	stations[station_id] = station

func _remove_from_queue(station_id: String, citizen_id: String) -> void:
	if not stations.has(station_id):
		return
	var station: Dictionary = stations[station_id]
	var waiting: Array = station.get("waiting", [])
	waiting.erase(citizen_id)
	station["waiting"] = waiting
	stations[station_id] = station

func _remove_from_all_queues(citizen_id: String) -> void:
	for station_id in stations:
		_remove_from_queue(str(station_id), citizen_id)

func _seed_hidden_city() -> void:
	citizen_demand.register_zone("residential_west", "residential", ["station_1"])
	citizen_demand.register_zone("commercial_east", "commercial", ["station_2"])
	citizen_demand.register_zone("industrial_east", "industrial", ["station_2"])
	citizen_demand.register_zone("leisure_west", "leisure", ["station_1"])
	citizen_demand.register_zone("commercial_west", "commercial", ["station_1"])
	for index in range(24):
		var home_zone := "residential_west" if index % 2 == 0 else "commercial_east"
		var work_zone := "industrial_east" if index % 3 == 0 else "commercial_east"
		var profile := {
			"id": "citizen_" + str(index + 1),
			"home_zone": home_zone,
			"current_zone": home_zone,
			"work_zone": work_zone,
			"shopping_zones": ["commercial_east"],
			"leisure_zones": ["leisure_west"],
			"patience_minutes": 25.0 + float(index % 5) * 3.0,
			"mobility_class": ["budget", "balanced", "premium"][index % 3]
		}
		citizen_demand.register_citizen(profile)


func _seed_initial_station_population() -> void:
	# Existing citizen agents become real waiting passengers from the first frame.
	# Their first trip is between the two starting stations; a route can be added later.
	for citizen_id in citizen_demand.citizens:
		var agent = citizen_demand.citizens[citizen_id]
		var origin_station := "station_1" if str(agent.home_zone_id) == "residential_west" else "station_2"
		var destination_station := "station_2" if origin_station == "station_1" else "station_1"
		var destination_zone := "commercial_east" if destination_station == "station_2" else "leisure_west"
		citizen_journeys[str(citizen_id)] = {
			"goal": {"activity": "initial_commute"},
			"origin_station": origin_station,
			"destination_station": destination_station,
			"destination_zone": destination_zone,
			"legs": [],
			"leg_index": 0,
			"waiting_minutes": 0.0,
			"status": "waiting",
			"vehicle_id": "",
			"planned_revision": -1
		}
		_queue_citizen(origin_station, str(citizen_id))

func _refresh_route_loads() -> void:
	for route_id in network.routes:
		var route: Dictionary = network.routes[route_id]
		var total_seats := 0
		var occupied_seats := 0
		for vehicle_id in route.get("active_vehicles", []):
			var state: Dictionary = movement.runtime.get(str(vehicle_id), {})
			total_seats += int(state.get("passenger_capacity", 0))
			occupied_seats += movement.get_vehicle_passenger_count(str(vehicle_id))
		route["available_seats"] = maxi(0, total_seats - occupied_seats)
		route["total_seats"] = total_seats
		route["occupied_seats"] = occupied_seats
		network.routes[route_id] = route

func _polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total

func get_missions() -> Array[Dictionary]:
	return mission_manager.get_missions()

func claim_mission(mission_id: String) -> int:
	var reward: int = mission_manager.claim(mission_id)
	if reward > 0:
		money += reward
	return reward

func _refresh_missions() -> void:
	var upgrades := 0
	var satisfaction_total := 0.0
	for citizen_id in citizen_demand.citizens:
		satisfaction_total += float(citizen_demand.citizens[citizen_id].satisfaction)
	var average_satisfaction := 100.0 if citizen_demand.citizens.is_empty() else satisfaction_total / float(citizen_demand.citizens.size()) * 100.0
	for station_id in stations:
		if int(stations[station_id].get("level", 1)) > 1:
			upgrades += 1
	mission_manager.refresh({
		"routes": network.routes.size(),
		"vehicles": garage.vehicles.size(),
		"passengers": completed_passengers,
		"freight": delivered_freight,
		"upgrades": upgrades,
		"satisfaction": int(round(average_satisfaction))
	})
