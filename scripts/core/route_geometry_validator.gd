extends RefCounted
## Validates polyline overlap by shared physical length, not sampled point count.
## Crossings are allowed; same-level collinear overlap is restricted.

const NORMAL_OVERLAP_LIMIT := 0.02
const TUNNEL_OVERLAP_LIMIT := 0.01
const GEOMETRY_EPSILON := 0.001

func validate_route(points: PackedVector2Array, level: String, existing_routes: Dictionary) -> Dictionary:
	if points.size() < 2:
		return {"valid": false, "reason": "A route needs at least two points."}
	var candidate_length := _polyline_length(points)
	if candidate_length <= GEOMETRY_EPSILON:
		return {"valid": false, "reason": "Route length is too short."}
	for route_id in existing_routes:
		var existing: Dictionary = existing_routes[route_id]
		var existing_points: PackedVector2Array = existing.get("points", PackedVector2Array())
		if existing_points.size() < 2:
			continue
		var existing_level: String = str(existing.get("level", "surface"))
		var shared := _shared_collinear_length(points, existing_points)
		if (level == "tunnel" and existing_level == "bridge") or (level == "bridge" and existing_level == "tunnel"):
			continue
		if (level == "tunnel" and existing_level == "surface") or (level == "surface" and existing_level == "tunnel"):
			var tunnel_ratio := shared / minf(candidate_length, _polyline_length(existing_points))
			if tunnel_ratio >= 0.95:
				return {"valid": false, "reason": "A tunnel cannot duplicate an existing route beneath it.", "conflict": str(route_id)}
			if tunnel_ratio > TUNNEL_OVERLAP_LIMIT:
				return {"valid": false, "reason": "Tunnel overlap exceeds one percent.", "conflict": str(route_id)}
			continue
		if level != existing_level:
			continue
		var ratio := shared / minf(candidate_length, _polyline_length(existing_points))
		var overlap_limit := TUNNEL_OVERLAP_LIMIT if level == "tunnel" else NORMAL_OVERLAP_LIMIT
		if ratio > overlap_limit:
			return {"valid": false, "reason": "Routes on the same level overlap by more than two percent.", "conflict": str(route_id)}
	return {"valid": true, "reason": ""}

func _polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += points[index].distance_to(points[index + 1])
	return total

func _shared_collinear_length(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var shared := 0.0
	for i in range(a.size() - 1):
		var a0: Vector2 = a[i]
		var a1: Vector2 = a[i + 1]
		var av := a1 - a0
		var al := av.length()
		if al <= GEOMETRY_EPSILON:
			continue
		var axis := av / al
		for j in range(b.size() - 1):
			var b0: Vector2 = b[j]
			var b1: Vector2 = b[j + 1]
			var bv := b1 - b0
			var bl := bv.length()
			if bl <= GEOMETRY_EPSILON:
				continue
			if absf(axis.cross(bv / bl)) > 0.01:
				continue
			if absf((b0 - a0).cross(axis)) > 2.0 or absf((b1 - a0).cross(axis)) > 2.0:
				continue
			var p0 := (b0 - a0).dot(axis)
			var p1 := (b1 - a0).dot(axis)
			var overlap := maxf(0.0, minf(al, maxf(p0, p1)) - maxf(0.0, minf(p0, p1)))
			shared += overlap
	return shared
