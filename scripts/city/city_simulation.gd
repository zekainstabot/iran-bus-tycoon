extends RefCounted
## Runtime composition root for route network, fleet, citizen demand and movement.
## All citizen profiles and land-use data are internal and never exposed to game UI.

const RouteRegistry = preload("res://scripts/core/route_registry.gd")
const TransportNetwork = preload("res://scripts/core/transport_network.gd")
const RouteGeometryValidator = preload("res://scripts/core/route_geometry_validator.gd")
const VehicleGarage = preload("res://scripts/core/vehicle_garage.gd")
const VehicleMovement = preload("res://scripts/core/vehicle_movement_simulator.gd")
const CitizenDemand = preload("res://scripts/city/citizen_demand_simulator.gd")
const JourneyPlanner = preload("res://scripts/city/transit_journey_planner.gd")

const ROUTE_CAPACITY := {"walk": 20, "motorcycle": 12, "taxi": 10, "bus": 10, "truck": 5}
const VEHICLE_CATALOG := {
	"walk": {"cost": 100, "speed": 42.0, "passenger_capacity": 1},
	"motorcycle": {"cost": 650, "speed": 95.0, "passenger_capacity": 1},
	"taxi": {"cost": 1800, "speed": 78.0, "passenger_capacity": 4},
	"bus": {"cost": 6500, "speed": 48.0, "passenger_capacity": 40},
	"truck": {"cost": 8200, "speed": 42.0, "cargo_capacity": 20}
}

var registry
var network
var geometry_validator
var garage
var movement
var citizen_demand
var journey_planner
var stations: Dictionary = {}
var money: int = 5000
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
	register_station("station_1", Vector2.ZERO, 20)
	register_station("station_2", Vector2.ZERO, 20)
	_seed_hidden_city()

func register_station(station_id: String, position: Vector2, population_capacity: int = 20) -> bool:
	if station_id.is_empty() or stations.has(station_id) or population_capacity < 1:
		return false
	stations[station_id] = {"id": station_id, "position": position, "population_capacity": population_capacity, "waiting": {}}
	return true

func set_station_position(station_id: String, position: Vector2) -> void:
	if stations.has(station_id):
		var station: Dictionary = stations[station_id]
		station["position"] = position
		stations[station_id] = station

func create_route(mode: String, station_a: String, station_b: String, points: PackedVector2Array, level: String = "surface") -> String:
	if not stations.has(station_a) or not stations.has(station_b) or station_a == station_b:
		return ""
	var complete_points := points.duplicate()
	if complete_points.size() < 2:
		return ""
	complete_points[0] = stations[station_a]["position"]
	complete_points[complete_points.size() - 1] = stations[station_b]["position"]
	var validation: Dictionary = geometry_validator.validate_route(complete_points, level, network.routes)
	if not bool(validation.get("valid", false)):
		return ""
	var route_id: String = registry.create_route_id(mode)
	if route_id.is_empty():
		return ""
	var capacity: int = int(ROUTE_CAPACITY.get(mode, 0))
	if capacity <= 0 or not network.add_route(route_id, mode, station_a, station_b, capacity, complete_points, level):
		registry.release_route_id(mode, route_id)
		return ""
	return route_id

func delete_route(route_id: String) -> Array[String]:
	return garage.delete_route_and_return_fleet(route_id)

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

func assign_vehicle(vehicle_id: String, route_id: String) -> bool:
	if not garage.assign_to_route(vehicle_id, route_id):
		return false
	if not network.set_vehicle_active(vehicle_id, true):
		garage.return_to_garage(vehicle_id)
		return false
	var spec: Dictionary = garage.get_vehicle(vehicle_id).get("specifications", {})
	if not movement.start_vehicle(vehicle_id, float(spec.get("speed", 50.0))):
		garage.return_to_garage(vehicle_id)
		return false
	return true

func return_vehicle(vehicle_id: String) -> bool:
	movement.stop_vehicle(vehicle_id)
	return garage.return_to_garage(vehicle_id)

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

func update(delta: float) -> void:
	movement.update(delta)
	_simulation_clock_minutes += delta * 60.0
	var hour: int = int(floor(_simulation_clock_minutes / 60.0)) % 24
	if hour != _last_goal_hour:
		_last_goal_hour = hour
		_refresh_citizen_goals(hour)

func get_city_time_hour() -> int:
	return int(floor(_simulation_clock_minutes / 60.0)) % 24

func _refresh_citizen_goals(hour: int) -> void:
	for citizen_id in citizen_demand.citizens:
		var goal: Dictionary = citizen_demand.get_daily_goal(str(citizen_id), hour)
		if goal.is_empty():
			continue
		var agent = citizen_demand.citizens[citizen_id]
		var destination_ids: Array = goal.get("destination_station_ids", [])
		if destination_ids.is_empty():
			continue
		var origin_station := "station_1" if str(goal.get("activity", "")).find("work") >= 0 else "station_2"
		if str(goal.get("activity", "")) == "home":
			origin_station = "station_2"
		var destination_station: String = str(destination_ids[0])
		var journey: Array[Dictionary] = journey_planner.find_journey(network, origin_station, destination_station)
		agent.set_journey(journey)
		citizen_journeys[str(citizen_id)] = {"goal": goal, "legs": journey, "waiting": journey.is_empty()}

func _seed_hidden_city() -> void:
	citizen_demand.register_zone("residential_west", "residential", ["station_1"])
	citizen_demand.register_zone("commercial_east", "commercial", ["station_2"])
	citizen_demand.register_zone("industrial_east", "industrial", ["station_2"])
	citizen_demand.register_zone("leisure_west", "leisure", ["station_1"])
	for index in range(24):
		var profile := {
			"id": "citizen_" + str(index + 1),
			"home_zone": "residential_west" if index % 2 == 0 else "commercial_east",
			"work_zone": "industrial_east" if index % 3 == 0 else "commercial_east",
			"shopping_zones": ["commercial_east"],
			"leisure_zones": ["leisure_west"],
			"patience_minutes": 25.0 + float(index % 5) * 3.0
		}
		citizen_demand.register_citizen(profile)
