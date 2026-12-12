extends RefCounted
## Central hidden fleet inventory. Vehicle records remain intact when routes are removed.

var vehicles: Dictionary = {}
var network

func _init(transport_network = null) -> void:
	network = transport_network

func purchase_vehicle(vehicle_id: String, mode: String, specifications: Dictionary = {}) -> bool:
	if vehicle_id.is_empty() or not ["walk", "motorcycle", "taxi", "bus", "truck"].has(mode) or vehicles.has(vehicle_id):
		return false
	vehicles[vehicle_id] = {
		"id": vehicle_id,
		"mode": mode,
		"specifications": specifications.duplicate(true),
		"upgrades": {},
		"level": 1,
		"route_id": "",
		"owned": true
	}
	return true

func set_vehicle_upgrade(vehicle_id: String, upgrade_id: String, upgrade_data: Dictionary) -> bool:
	if not vehicles.has(vehicle_id) or upgrade_id.is_empty():
		return false
	var record: Dictionary = vehicles[vehicle_id]
	var upgrades: Dictionary = record.get("upgrades", {})
	upgrades[upgrade_id] = upgrade_data.duplicate(true)
	record["upgrades"] = upgrades
	vehicles[vehicle_id] = record
	return true

func set_vehicle_level(vehicle_id: String, level: int) -> bool:
	if not vehicles.has(vehicle_id) or level < 1:
		return false
	var record: Dictionary = vehicles[vehicle_id]
	record["level"] = level
	vehicles[vehicle_id] = record
	return true

func assign_to_route(vehicle_id: String, route_id: String) -> bool:
	if network == null or not vehicles.has(vehicle_id) or not network.routes.has(route_id):
		return false
	var record: Dictionary = vehicles[vehicle_id]
	var route: Dictionary = network.routes[route_id]
	if str(record["mode"]) != str(route["mode"]):
		return false
	if not network.assign_vehicle(route_id, vehicle_id):
		return false
	record["route_id"] = route_id
	vehicles[vehicle_id] = record
	return true

func return_to_garage(vehicle_id: String) -> bool:
	if not vehicles.has(vehicle_id):
		return false
	var record: Dictionary = vehicles[vehicle_id]
	var route_id: String = str(record.get("route_id", ""))
	if not route_id.is_empty():
		if network == null or not network.return_vehicle_to_garage(vehicle_id):
			return false
	record["route_id"] = ""
	vehicles[vehicle_id] = record
	return true

func delete_route_and_return_fleet(route_id: String) -> Array[String]:
	var returned: Array[String] = []
	if network == null or not network.routes.has(route_id):
		return returned
	var route: Dictionary = network.routes[route_id]
	var vehicle_ids: Array = route["vehicles"].duplicate()
	var removed: Array = network.delete_route(route_id)
	for vehicle_id in removed:
		var key: String = str(vehicle_id)
		if vehicles.has(key):
			var record: Dictionary = vehicles[key]
			record["route_id"] = ""
			vehicles[key] = record
			returned.append(key)
	return returned

func get_garage_vehicles(mode: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for vehicle_id in vehicles:
		var record: Dictionary = vehicles[vehicle_id]
		if not str(record.get("route_id", "")).is_empty():
			continue
		if not mode.is_empty() and str(record.get("mode", "")) != mode:
			continue
		result.append(record.duplicate(true))
	return result

func get_route_vehicles(route_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for vehicle_id in vehicles:
		var record: Dictionary = vehicles[vehicle_id]
		if str(record.get("route_id", "")) == route_id:
			result.append(record.duplicate(true))
	return result

func get_vehicle(vehicle_id: String) -> Dictionary:
	if not vehicles.has(vehicle_id):
		return {}
	return vehicles[vehicle_id].duplicate(true)
