extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var registry_script = load("res://scripts/core/route_registry.gd")
	var network_script = load("res://scripts/core/transport_network.gd")
	var validator_script = load("res://scripts/core/route_geometry_validator.gd")
	assert(registry_script != null and network_script != null and validator_script != null, "transport core scripts must load")

	var validator = validator_script.new()
	var straight_route := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 40)])
	assert(validator.validate_route(straight_route, "surface", {}).valid, "normal connected turns must remain valid")
	var crossing_route := PackedVector2Array([Vector2(0, 0), Vector2(40, 40), Vector2(0, 40), Vector2(40, 0)])
	assert(not validator.validate_route(crossing_route, "surface", {}).valid, "a route must not cross itself")
	var overlapping_route := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(10, 0), Vector2(10, 30)])
	assert(not validator.validate_route(overlapping_route, "surface", {}).valid, "a route must not retrace its own segments")

	var registry = registry_script.new()
	registry.configure_letter_pools({
		"walk": ["A", "B"],
		"bus": ["P"]
	})
	for number in range(1, 11):
		assert(registry.create_route_id("walk") == "A" + str(number), "first letter must use IDs 1 through 10")
	for number in range(1, 11):
		assert(registry.create_route_id("walk") == "B" + str(number), "second letter must restart at 1")
	assert(registry.create_route_id("walk") == "A11", "numbering must restart at 11 after all category letters")
	registry.release_route_id("walk", "A3")
	assert(registry.create_route_id("walk") == "A3", "first newly created route must reuse the released ID")

	var network = network_script.new(registry)
	var bus_route_id: String = registry.create_route_id("bus")
	assert(network.add_route(bus_route_id, "bus", "station_a", "station_b", 10), "valid route must be created")
	for index in range(10):
		assert(network.assign_vehicle(bus_route_id, "bus_" + str(index)), "route must accept vehicles up to capacity")
	assert(not network.assign_vehicle(bus_route_id, "bus_extra"), "route must reject vehicle above capacity")
	assert(not network.assign_vehicle(bus_route_id, "bus_0"), "a vehicle cannot belong to two routes")
	for index in range(10):
		assert(network.set_vehicle_active("bus_" + str(index), true), "route must allow active vehicles up to capacity")
	assert(not network.set_vehicle_active("bus_extra", true), "unassigned vehicle cannot enter route traffic")
	assert(network.get_route_vehicle_count(bus_route_id) == 10, "assigned count must match capacity")
	assert(network.get_route_active_count(bus_route_id) == 10, "active count must match capacity")

	var returned: Array = network.delete_route(bus_route_id)
	assert(returned.size() == 10, "deleting a route must return all assigned vehicles to the garage")
	assert(network.vehicle_to_route.is_empty(), "deleted route must clear all vehicle assignments")
	assert(registry.create_route_id("bus") == bus_route_id, "deleted route ID must be reused for the next route")

	print("TRANSPORT_CORE_TEST_OK")
	quit(0)
