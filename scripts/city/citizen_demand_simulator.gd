extends RefCounted
## Produces purposeful daily citizen trips from hidden land-use and routine data.

const CitizenAgent = preload("res://scripts/city/citizen_agent.gd")

var citizens: Dictionary = {}
var zone_stations: Dictionary = {}
var zone_types: Dictionary = {}
var simulation_day: int = 0

# Accept ordinary GDScript array literals from callers, then normalize their values.
func register_zone(zone_id: String, zone_type: String, station_ids: Array = []) -> bool:
	if zone_id.is_empty() or not ["residential", "commercial", "industrial", "leisure", "civic"].has(zone_type):
		return false
	zone_types[zone_id] = zone_type
	var normalized_station_ids: Array[String] = []
	for station_id in station_ids:
		normalized_station_ids.append(str(station_id))
	zone_stations[zone_id] = normalized_station_ids
	return true

func update_zone_stations(zone_id: String, station_ids: Array) -> bool:
	if not zone_types.has(zone_id):
		return false
	var normalized_station_ids: Array[String] = []
	for station_id in station_ids:
		normalized_station_ids.append(str(station_id))
	zone_stations[zone_id] = normalized_station_ids
	return true

func register_citizen(profile: Dictionary) -> bool:
	var citizen_id: String = str(profile.get("id", ""))
	if citizen_id.is_empty() or citizens.has(citizen_id):
		return false
	var agent = CitizenAgent.new()
	if not agent.configure(profile):
		return false
	citizens[citizen_id] = agent
	return true

func get_daily_goal(citizen_id: String, hour: int) -> Dictionary:
	if not citizens.has(citizen_id):
		return {}
	var agent = citizens[citizen_id]
	var goal: Dictionary = agent.get_goal_for_time(hour, simulation_day)
	if goal.is_empty():
		return {}
	var zone_id: String = str(goal.get("target_zone_id", ""))
	if zone_id.is_empty() or not zone_types.has(zone_id):
		return {}
	goal["target_zone_type"] = str(zone_types[zone_id])
	goal["destination_station_ids"] = zone_stations.get(zone_id, []).duplicate()
	goal["citizen_id"] = citizen_id
	return goal

func advance_day() -> void:
	simulation_day += 1

func get_population_count() -> int:
	return citizens.size()
