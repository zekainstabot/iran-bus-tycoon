extends RefCounted
## Player-facing challenges. Citizen profiles and their routines are deliberately not exposed here.

const DEFINITIONS := [
	{"id": "first_route", "title": "Open the first connection", "description": "Draw your first transport route.", "metric": "routes", "target": 1, "reward": 300},
	{"id": "first_vehicle", "title": "Start the fleet", "description": "Purchase your first vehicle.", "metric": "vehicles", "target": 1, "reward": 400},
	{"id": "passengers_10", "title": "A useful network", "description": "Deliver 10 passengers to their destinations.", "metric": "passengers", "target": 10, "reward": 700},
	{"id": "network_3", "title": "Build more connections", "description": "Create 3 independent routes.", "metric": "routes", "target": 3, "reward": 600},
	{"id": "freight_3", "title": "Freight operator", "description": "Complete 3 freight deliveries.", "metric": "freight", "target": 3, "reward": 900},
	{"id": "station_upgrade", "title": "Improve a station", "description": "Upgrade one multipurpose station.", "metric": "upgrades", "target": 1, "reward": 800},
	{"id": "satisfied_city", "title": "A city on the move", "description": "Keep average citizen satisfaction at 70 percent.", "metric": "satisfaction", "target": 70, "reward": 750}
]

var records: Dictionary = {}

func _init() -> void:
	for definition in DEFINITIONS:
		records[str(definition["id"])] = {
			"definition": definition.duplicate(true),
			"progress": 0,
			"status": "active"
		}

func refresh(metrics: Dictionary) -> void:
	for mission_id in records:
		var record: Dictionary = records[mission_id]
		if str(record.get("status", "")) == "claimed":
			continue
		var definition: Dictionary = record["definition"]
		var progress: int = int(metrics.get(str(definition["metric"]), 0))
		if str(mission_id) == "satisfied_city" and int(metrics.get("passengers", 0)) < 10:
			progress = 0
		record["progress"] = mini(progress, int(definition["target"]))
		if progress >= int(definition["target"]):
			record["status"] = "completed"
		records[mission_id] = record

func get_missions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mission_id in records:
		var record: Dictionary = records[mission_id]
		var definition: Dictionary = record["definition"]
		result.append({
			"id": str(mission_id),
			"title": str(definition["title"]),
			"description": str(definition["description"]),
			"progress": int(record["progress"]),
			"target": int(definition["target"]),
			"reward": int(definition["reward"]),
			"status": str(record["status"])
		})
	return result

func claim(mission_id: String) -> int:
	if not records.has(mission_id):
		return 0
	var record: Dictionary = records[mission_id]
	if str(record.get("status", "")) != "completed":
		return 0
	var reward: int = int(record["definition"]["reward"])
	record["status"] = "claimed"
	records[mission_id] = record
	return reward
