extends RefCounted
## Internal city land-use definitions. No player-facing UI is attached to this data.

const RESIDENTIAL := "residential"
const COMMERCIAL := "commercial"
const INDUSTRIAL := "industrial"
const LEISURE := "leisure"
const CIVIC := "civic"

const VALID_ZONE_TYPES := [
	RESIDENTIAL,
	COMMERCIAL,
	INDUSTRIAL,
	LEISURE,
	CIVIC
]

static func is_valid_zone_type(zone_type: String) -> bool:
	return VALID_ZONE_TYPES.has(zone_type)

static func default_activity_weights() -> Dictionary:
	return {
		"home": {RESIDENTIAL: 1.0},
		"work": {COMMERCIAL: 0.55, INDUSTRIAL: 0.35, CIVIC: 0.10},
		"shopping": {COMMERCIAL: 0.8, CIVIC: 0.2},
		"leisure": {LEISURE: 0.75, COMMERCIAL: 0.25}
	}
