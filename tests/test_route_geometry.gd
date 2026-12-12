extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var script = load("res://scripts/core/route_geometry_validator.gd")
	assert(script != null, "geometry validator must load")
	var validator = script.new()
	var existing := {
		"surface_1": {"level": "surface", "points": PackedVector2Array([Vector2(0, 0), Vector2(100, 0)])}
	}
	var crossing := PackedVector2Array([Vector2(50, -50), Vector2(50, 50)])
	assert(validator.validate_route(crossing, "surface", existing).valid, "point crossings must be allowed")
	var overlapping := PackedVector2Array([Vector2(20, 0), Vector2(80, 0)])
	assert(not validator.validate_route(overlapping, "surface", existing).valid, "same-level collinear overlap must be rejected")
	assert(validator.validate_route(overlapping, "bridge", existing).valid, "bridge level must pass over surface routes")
	assert(not validator.validate_route(PackedVector2Array([Vector2(0, 0), Vector2(100, 0)]), "tunnel", existing).valid, "tunnel cannot duplicate the surface route beneath it")
	assert(validator.validate_route(crossing, "tunnel", existing).valid, "tunnel crossing a surface route at one point must be allowed")
	print("ROUTE_GEOMETRY_TEST_OK")
	quit(0)
