extends RefCounted
## Hidden citizen profile and daily routine. These fields are simulation data only.

var citizen_id: String
var home_zone_id: String
var work_zone_id: String
var current_zone_id: String
var shopping_zone_ids: Array[String] = []
var leisure_zone_ids: Array[String] = []
var routine: Array[Dictionary] = []
var mode_preferences: Dictionary = {}
var current_goal: Dictionary = {}
var current_journey: Array[Dictionary] = []
var patience_minutes: float = 25.0
var satisfaction: float = 1.0
var rng := RandomNumberGenerator.new()

func configure(profile: Dictionary) -> bool:
	citizen_id = str(profile.get("id", ""))
	home_zone_id = str(profile.get("home_zone", ""))
	work_zone_id = str(profile.get("work_zone", ""))
	current_zone_id = str(profile.get("current_zone", home_zone_id))
	if citizen_id.is_empty() or home_zone_id.is_empty():
		return false
	shopping_zone_ids.clear()
	leisure_zone_ids.clear()
	for zone_id in profile.get("shopping_zones", []):
		shopping_zone_ids.append(str(zone_id))
	for zone_id in profile.get("leisure_zones", []):
		leisure_zone_ids.append(str(zone_id))
	routine = profile.get("routine", _default_routine()).duplicate(true)
	mode_preferences = profile.get("mode_preferences", _default_mode_preferences(str(profile.get("mobility_class", "balanced")))).duplicate(true)
	patience_minutes = maxf(1.0, float(profile.get("patience_minutes", 25.0)))
	satisfaction = clampf(float(profile.get("satisfaction", 1.0)), 0.0, 1.0)
	rng.seed = hash(citizen_id)
	return true

func get_goal_for_time(hour: int, day_index: int) -> Dictionary:
	if routine.is_empty():
		return {}
	var normalized_hour: int = posmod(hour, 24)
	var candidates: Array[Dictionary] = []
	for entry in routine:
		var start_hour: int = int(entry.get("start_hour", 0))
		var end_hour: int = int(entry.get("end_hour", 24))
		var matches: bool = start_hour <= normalized_hour and normalized_hour < end_hour
		if start_hour > end_hour:
			matches = normalized_hour >= start_hour or normalized_hour < end_hour
		if matches:
			candidates.append(entry)
	if candidates.is_empty():
		return {}
	var chosen: Dictionary = candidates[0].duplicate(true)
	var target_ids: Array = chosen.get("target_zone_ids", [])
	if not target_ids.is_empty():
		var offset: int = posmod(day_index + int(rng.randi() % target_ids.size()), target_ids.size())
		chosen["target_zone_id"] = str(target_ids[offset])
	elif chosen.has("target_zone_id"):
		chosen["target_zone_id"] = str(chosen["target_zone_id"])
	current_goal = chosen.duplicate(true)
	return current_goal

func set_journey(legs: Array[Dictionary]) -> void:
	current_journey = legs.duplicate(true)

func arrive_at_zone(zone_id: String) -> void:
	current_zone_id = zone_id
	current_journey.clear()

func clear_journey() -> void:
	current_journey.clear()

func apply_waiting_time(waited_minutes: float) -> bool:
	if waited_minutes <= patience_minutes:
		return false
	satisfaction = maxf(0.0, satisfaction - minf(0.2, (waited_minutes - patience_minutes) * 0.002))
	clear_journey()
	return true

func _default_routine() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not work_zone_id.is_empty():
		result.append({"start_hour": 7, "end_hour": 9, "activity": "commute_to_work", "target_zone_id": work_zone_id})
		result.append({"start_hour": 9, "end_hour": 16, "activity": "work", "target_zone_id": work_zone_id})
	if not shopping_zone_ids.is_empty():
		result.append({"start_hour": 16, "end_hour": 18, "activity": "shopping", "target_zone_ids": shopping_zone_ids})
	if not leisure_zone_ids.is_empty():
		result.append({"start_hour": 18, "end_hour": 21, "activity": "leisure", "target_zone_ids": leisure_zone_ids})
	result.append({"start_hour": 21, "end_hour": 7, "activity": "home", "target_zone_id": home_zone_id})
	return result

func _default_mode_preferences(mobility_class: String) -> Dictionary:
	match mobility_class:
		"budget":
			return {"walk": 0.75, "motorcycle": 1.25, "taxi": 2.0, "bus": 0.7}
		"premium":
			return {"walk": 1.5, "motorcycle": 0.95, "taxi": 0.65, "bus": 1.2}
		_:
			return {"walk": 1.0, "motorcycle": 0.95, "taxi": 1.25, "bus": 0.85}
