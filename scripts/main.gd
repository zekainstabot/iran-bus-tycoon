extends Node2D

const CitySimulation = preload("res://scripts/city/city_simulation.gd")
const STARTING_MONEY := 5000
const MAP_BG := Color("#eaf0f2")
const BLOCK_COLOR := Color("#dce6e3")
const BLOCK_EDGE := Color("#c7d4d1")
const ROAD_COLOR := Color("#fbfcfa")
const ROAD_EDGE := Color("#d1dcda")
const INK := Color("#1c2b3a")
const MUTED := Color("#71818d")
const ACCENT := Color("#f0ad4e")
const STATION_BLUE := Color("#287f91")
const NAVY := Color("#172b3b")
const SOFT_LINE := Color("#e5ebee")
const MODE_ORDER := ["walk", "motorcycle", "taxi", "bus", "truck"]
const MODE_LABELS := {"walk": "WALK", "motorcycle": "MOTOR", "taxi": "TAXI", "bus": "BUS", "truck": "TRUCK"}
const MODE_COLORS := {
	"walk": Color("#3b9a65"),
	"motorcycle": Color("#e18a35"),
	"taxi": Color("#397fc2"),
	"bus": Color("#8665b8"),
	"truck": Color("#c64f4f")
}
const MODE_COSTS := {"walk": 100, "motorcycle": 650, "taxi": 1800, "bus": 6500, "truck": 8200}
const ROUTE_LINE_WIDTH := 18.0

var simulation
var map_rect := Rect2()
var station_points: Dictionary = {}
var selected_station := ""
var selected_route_id := ""
var selected_mode := "walk"
var route_level := "surface"
var drawing_route := false
var drawing_start_station := ""
var drawing_points := PackedVector2Array()
var delete_mode := false
var pending_delete_route := ""
var new_station_mode := false
var garage_open := false
var route_picker_open := false
var missions_open := false
var toll_panel_open := false
var tools_menu_open := false
var toll_build_mode := false
var tolls: Array[Dictionary] = []
var toll_fee := 25
var garage_selected_vehicle := ""
var garage_selected_station := ""
var garage_selected_route := ""
var garage_vehicle_scroll := 0
var garage_station_scroll := 0
var garage_route_scroll := 0
var _garage_scroll_section := ""
var _garage_last_drag_y := 0.0
var ui_font: Font
var status_message := ""
var status_timer := 0.0
var station_panel_open := false
var station_press_candidate := ""
var station_press_position := Vector2.ZERO
var station_press_elapsed := 0.0
var station_press_active := false
var build_button: Button

func _ready() -> void:
	ui_font = ThemeDB.fallback_font
	simulation = CitySimulation.new()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_update_layout()
	_create_build_button()
	queue_redraw()

func _create_build_button() -> void:
	# Use a native Control button for Android touch input. The artwork remains
	# custom-drawn, but hit testing is handled by Godot's GUI system.
	var build_layer := CanvasLayer.new()
	build_layer.name = "BuildButtonLayer"
	build_layer.layer = 10
	add_child(build_layer)
	var overlay := Control.new()
	overlay.name = "BuildButtonOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_layer.add_child(overlay)
	build_button = Button.new()
	build_button.name = "BuildButton"
	build_button.anchor_left = 1.0
	build_button.anchor_right = 1.0
	build_button.offset_left = -124.0
	build_button.offset_top = 120.0
	build_button.offset_right = -12.0
	build_button.offset_bottom = 232.0
	build_button.custom_minimum_size = Vector2(112.0, 112.0)
	build_button.flat = true
	build_button.focus_mode = Control.FOCUS_NONE
	build_button.mouse_filter = Control.MOUSE_FILTER_STOP
	build_button.tooltip_text = "Open build and network menu"
	build_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	build_button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	build_button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	build_button.pressed.connect(_on_build_button_pressed)
	overlay.add_child(build_button)

func _on_build_button_pressed() -> void:
	tools_menu_open = not tools_menu_open
	status_message = "Build menu opened." if tools_menu_open else "Build menu closed."
	status_timer = 2.0
	route_picker_open = false
	toll_panel_open = false
	garage_open = false
	missions_open = false
	station_panel_open = false
	new_station_mode = false
	delete_mode = false
	queue_redraw()

func _build_button_hit_rect() -> Rect2:
	var size := get_viewport_rect().size
	return Rect2(Vector2(size.x - 124.0, 120.0), Vector2(112.0, 112.0))

func _process(delta: float) -> void:
	if simulation != null:
		simulation.update(delta)
		_process_toll_passages()
	if station_press_active and not drawing_route:
		station_press_elapsed += delta
		if station_press_elapsed >= 0.32 and station_press_candidate != "":
			_begin_station_route_draw()
	if status_timer > 0.0:
		status_timer = maxf(0.0, status_timer - delta)
		if status_timer == 0.0:
			status_message = ""
	queue_redraw()

func _on_viewport_resized() -> void:
	_update_layout()
	queue_redraw()

func _update_layout() -> void:
	var previous_map_rect := map_rect
	var size := get_viewport_rect().size
	map_rect = Rect2(16.0, 126.0, size.x - 32.0, maxf(300.0, size.y - 138.0))
	station_points.clear()
	var count := 2
	for index in range(count):
		var station_id := "station_" + str(index + 1)
		var point := map_rect.position + Vector2(map_rect.size.x * (0.18 if index == 0 else 0.82), map_rect.size.y * 0.53)
		station_points[station_id] = point
		if simulation != null:
			simulation.set_station_position(station_id, point)
	for station_id in simulation.stations.keys():
		if station_points.has(station_id):
			continue
		var position: Vector2 = simulation.stations[station_id].get("position", Vector2.ZERO)
		if position == Vector2.ZERO or previous_map_rect.size.x <= 0.0 or previous_map_rect.size.y <= 0.0:
			position = map_rect.position + map_rect.size * 0.5
		else:
			# Preserve each custom station's relative map position after rotation or resize.
			var relative := (position - previous_map_rect.position) / previous_map_rect.size
			relative.x = clampf(relative.x, 0.06, 0.94)
			relative.y = clampf(relative.y, 0.08, 0.92)
			position = map_rect.position + relative * map_rect.size
		station_points[station_id] = position
		simulation.set_station_position(station_id, position)
	if previous_map_rect.size.x > 0.0 and previous_map_rect.size.y > 0.0:
		for route_id in simulation.network.routes.keys():
			var route: Dictionary = simulation.network.routes[route_id]
			var old_points: PackedVector2Array = route.get("points", PackedVector2Array())
			if old_points.size() < 2:
				continue
			var new_points := PackedVector2Array()
			for old_point in old_points:
				var relative := (old_point - previous_map_rect.position) / previous_map_rect.size
				relative.x = clampf(relative.x, 0.0, 1.0)
				relative.y = clampf(relative.y, 0.0, 1.0)
				new_points.append(map_rect.position + relative * map_rect.size)
			var old_length: float = simulation._polyline_length(old_points)
			var new_length: float = simulation._polyline_length(new_points)
			for vehicle_id in route.get("active_vehicles", []):
				simulation.movement.remap_route_geometry(str(vehicle_id), old_points, new_points)
			if old_length > 0.001:
				route["travel_time"] = float(route.get("travel_time", 0.0)) * new_length / old_length
			route["points"] = new_points
			simulation.network.routes[route_id] = route

func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f3f6f8"))
	_draw_header(size)
	_draw_city_map()
	_draw_toolbar(size)
	if garage_open or missions_open or route_picker_open or toll_panel_open or tools_menu_open or station_panel_open:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.12, 0.17, 0.34))
	if route_picker_open:
		_draw_route_picker()
	if garage_open:
		_draw_garage()
	if missions_open:
		_draw_missions()
	if toll_panel_open:
		_draw_toll_panel()
	if tools_menu_open:
		_draw_build_menu()
	if station_panel_open:
		_draw_station_panel()
	if not pending_delete_route.is_empty():
		_draw_delete_confirmation(size)
	if drawing_route and drawing_points.size() > 1:
		draw_polyline(drawing_points, Color.WHITE, ROUTE_LINE_WIDTH + 6.0, true)
		draw_polyline(drawing_points, MODE_COLORS[selected_mode], ROUTE_LINE_WIDTH, true)

func _draw_header(size: Vector2) -> void:
	draw_rect(Rect2(0, 0, size.x, 112), NAVY, true)
	draw_circle(Vector2(31, 39), 17, Color("#28485b"))
	draw_circle(Vector2(31, 39), 11, STATION_BLUE)
	draw_circle(Vector2(31, 39), 4, Color.WHITE)
	draw_string(ui_font, Vector2(58, 43), "zeka Transport", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE)
	draw_string(ui_font, Vector2(58, 68), "CITY MOBILITY  /  NETWORK BUILDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#a9bdc8"))
	var panel := Rect2(size.x - 190, 16, 170, 58)
	draw_rect(panel, Color("#263e50"), true)
	draw_rect(Rect2(panel.position.x, panel.position.y, 4, panel.size.y), ACCENT, true)
	draw_string(ui_font, panel.position + Vector2(14, 21), "AVAILABLE FUNDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#a9bdc8"))
	draw_string(ui_font, panel.position + Vector2(14, 45), _format_money(simulation.money) + " RIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	var garage_button := Rect2(size.x - 320.0, 80.0, 140.0, 26.0)
	_draw_toolbar_card(garage_button, Color("#f4bd69") if garage_open else Color("#31566a"), Color("#6f9aaa"), 13)
	draw_rect(Rect2(garage_button.position + Vector2(10.0, 8.0), Vector2(16.0, 11.0)), Color("#ffffff"), true)
	draw_rect(Rect2(garage_button.position + Vector2(8.0, 5.0), Vector2(20.0, 4.0)), Color("#d9e7e8"), true)
	draw_string(ui_font, garage_button.position + Vector2(35.0, 18.0), "GARAGE", HORIZONTAL_ALIGNMENT_LEFT, garage_button.size.x - 40.0, 10, Color("#203b4b") if garage_open else Color.WHITE)
	var missions_button := Rect2(size.x - 170.0, 80.0, 150.0, 26.0)
	_draw_toolbar_card(missions_button, Color("#31566a"), Color("#6f9aaa"), 13)
	draw_string(ui_font, missions_button.position + Vector2(0, 18), "MISSIONS  >", HORIZONTAL_ALIGNMENT_CENTER, missions_button.size.x, 10, Color.WHITE)

func _draw_city_map() -> void:
	draw_rect(map_rect.grow(3.0), Color("#dce5e8"), true)
	draw_rect(map_rect, MAP_BG, true)
	_draw_blocks()
	_draw_streets()
	for route_id in simulation.network.routes:
		var route: Dictionary = simulation.network.routes[route_id]
		var points: PackedVector2Array = route.get("points", PackedVector2Array())
		if points.size() < 2:
			continue
		var mode: String = str(route.get("mode", "walk"))
		var color: Color = MODE_COLORS.get(mode, Color.GRAY)
		var is_selected := str(route_id) == selected_route_id
		if not selected_route_id.is_empty() and not is_selected:
			color = color.darkened(0.28)
		if is_selected:
			# A soft colored halo makes the active route stand out without changing hit geometry.
			var halo := Color(color.r, color.g, color.b, 0.22)
			draw_polyline(points, halo, ROUTE_LINE_WIDTH + 13.0, true)
			color = color.lightened(0.2)
		draw_polyline(points, Color("#ffffff"), ROUTE_LINE_WIDTH + 5.0, true)
		draw_polyline(points, color, ROUTE_LINE_WIDTH, true)
		var route_label_point: Vector2 = _route_midpoint(points)
		_draw_route_badge(route_label_point, str(route_id), color, str(route_id) == selected_route_id)
		if str(route.get("level", "surface")) == "bridge":
			for point_index in range(0, points.size(), 3):
				draw_circle(points[point_index], 3.0, Color.WHITE)
		elif str(route.get("level", "surface")) == "tunnel":
			draw_polyline(points, Color("#ffffff"), 2.0, true)
	for toll in tolls:
		var toll_position: Vector2 = toll.get("position", Vector2.ZERO)
		draw_circle(toll_position, 13.0, Color("#ffffff"))
		draw_circle(toll_position, 9.0, Color("#d99a43"))
		draw_line(toll_position + Vector2(-4.0, 0.0), toll_position + Vector2(4.0, 0.0), Color.WHITE, 2.0)
	for vehicle_id in simulation.movement.runtime:
		var vehicle_position: Vector2 = simulation.get_vehicle_position(str(vehicle_id))
		var route_id: String = simulation.movement.get_route_id(str(vehicle_id))
		var mode: String = str(simulation.network.routes.get(route_id, {}).get("mode", "walk"))
		_draw_vehicle_marker(vehicle_position, mode)
	for station_id in station_points:
		_draw_station(str(station_id), station_points[station_id])
	draw_rect(Rect2(map_rect.position + Vector2(12, 12), Vector2(124, 26)), Color("#ffffff"), true)
	draw_circle(map_rect.position + Vector2(26, 25), 4.0, STATION_BLUE)
	draw_string(ui_font, map_rect.position + Vector2(38, 29), "CITY NETWORK", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, INK)
	if selected_station != "":
		draw_string(ui_font, map_rect.position + Vector2(16, 55), "SELECTED  /  " + selected_station.replace("station_", "STATION "), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, STATION_BLUE)
	_draw_mode_legend()


func _draw_mode_legend() -> void:
	# Two compact rows keep the five route colors discoverable on narrow phone screens.
	var items_per_row := 3
	var item_width := minf(94.0, (map_rect.size.x - 24.0) / float(items_per_row))
	var legend_width := item_width * items_per_row
	var origin := Vector2(map_rect.position.x + map_rect.size.x - legend_width - 12.0, map_rect.position.y + 16.0)
	var panel := Rect2(origin - Vector2(4.0, 5.0), Vector2(legend_width + 8.0, 43.0))
	draw_rect(panel, Color(1.0, 1.0, 1.0, 0.88), true)
	for index in range(MODE_ORDER.size()):
		var mode: String = MODE_ORDER[index]
		var row := index / items_per_row
		var column := index % items_per_row
		var item_origin := origin + Vector2(float(column) * item_width, float(row) * 19.0)
		_draw_mode_symbol(item_origin + Vector2(item_width * 0.5, 6.0), mode, 13.0)

func _draw_blocks() -> void:
	# A compact city fabric: varied building footprints, courtyards and pocket parks.
	var cols := 4
	var rows := 5
	var cell_w := map_rect.size.x / float(cols)
	var cell_h := map_rect.size.y / float(rows)
	for y in range(rows):
		for x in range(cols):
			var inset_x := 9.0 + float((x + y) % 3) * 2.0
			var inset_y := 9.0 + float((x * 2 + y) % 3) * 2.0
			var block := Rect2(
				map_rect.position + Vector2(x * cell_w + inset_x, y * cell_h + inset_y),
				Vector2(cell_w - inset_x - 9.0, cell_h - inset_y - 9.0)
			)
			if block.size.x < 30.0 or block.size.y < 30.0:
				continue
			draw_rect(block.grow(2.0), Color("#d1dcda"), true)
			var park_block := (x * 3 + y * 5) % 7 == 0
			if park_block:
				_draw_pocket_park(block, x, y)
			else:
				draw_rect(block, Color("#e8eeea"), true)
				var pad := 8.0
				var gap := 6.0
				var inner_w := (block.size.x - pad * 2.0 - gap) * 0.5
				var inner_h := (block.size.y - pad * 2.0 - gap) * 0.5
				var variant := (x + y * 2) % 4
				var footprints := [
					Rect2(block.position + Vector2(pad, pad), Vector2(inner_w, inner_h * 0.82)),
					Rect2(block.position + Vector2(pad + inner_w + gap, pad), Vector2(inner_w, inner_h)),
					Rect2(block.position + Vector2(pad, pad + inner_h + gap), Vector2(inner_w * 0.86, inner_h)),
					Rect2(block.position + Vector2(pad + inner_w + gap, pad + inner_h + gap), Vector2(inner_w, inner_h * 0.88))
				]
				for i in range(footprints.size()):
					var footprint: Rect2 = footprints[i]
					if variant == 1 and i == 2:
						footprint.size.x *= 0.72
					elif variant == 2 and i == 0:
						footprint.size.y *= 0.7
					_draw_city_building(footprint, (x * 7 + y * 3 + i) % 4)
				# Small planted courtyard breaks up the repeated block pattern.
				var courtyard := Rect2(block.position + Vector2(block.size.x * 0.42, block.size.y * 0.42), Vector2(block.size.x * 0.16, block.size.y * 0.16))
				draw_rect(courtyard, Color("#d4e5d9"), true)
				_draw_tree(courtyard.position + courtyard.size * 0.5, 5.0)

func _draw_city_building(rect: Rect2, style: int) -> void:
	if rect.size.x < 12.0 or rect.size.y < 12.0:
		return
	var walls := [Color("#d5e0dc"), Color("#d9e2e4"), Color("#e3ded2"), Color("#d2dedf")]
	var roofs := [Color("#c1d0cc"), Color("#c3d2d7"), Color("#d3c9b8"), Color("#bdcfd0")]
	draw_rect(Rect2(rect.position + Vector2(2.0, 3.0), rect.size), Color("#bfcfca"), true)
	draw_rect(rect, walls[style], true)
	draw_rect(Rect2(rect.position + Vector2(2.0, 2.0), Vector2(rect.size.x - 4.0, maxf(4.0, rect.size.y * 0.18))), roofs[style], true)
	# Roof equipment and a clean facade edge make each footprint read as a building.
	draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.28), Vector2(rect.size.x * 0.28, 3.0)), Color("#b7c8c4"), true)
	if rect.size.x > 30.0:
		draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.62, rect.size.y * 0.28), Vector2(rect.size.x * 0.22, 3.0)), Color("#b7c8c4"), true)
	var window_color := Color("#a9c8c9")
	var window_y := rect.position.y + rect.size.y * 0.55
	for window_index in range(2):
		var window_x := rect.position.x + rect.size.x * (0.24 + window_index * 0.42)
		draw_rect(Rect2(Vector2(window_x, window_y), Vector2(maxf(3.0, rect.size.x * 0.12), maxf(3.0, rect.size.y * 0.12))), window_color, true)

func _draw_pocket_park(rect: Rect2, x: int, y: int) -> void:
	draw_rect(rect, Color("#d9e9dc"), true)
	draw_rect(Rect2(rect.position + Vector2(7.0, 7.0), rect.size - Vector2(14.0, 14.0)), Color("#cfe2d4"), true)
	var path_color := Color("#f3f1e8")
	var path := Rect2(rect.position + Vector2(rect.size.x * 0.43, 7.0), Vector2(maxf(5.0, rect.size.x * 0.13), rect.size.y - 14.0))
	draw_rect(path, path_color, true)
	draw_rect(Rect2(rect.position + Vector2(7.0, rect.size.y * 0.43), Vector2(rect.size.x - 14.0, maxf(5.0, rect.size.y * 0.13))), path_color, true)
	for tree_index in range(4):
		var tx := rect.position.x + rect.size.x * (0.2 + float(tree_index % 2) * 0.6)
		var ty := rect.position.y + rect.size.y * (0.2 + float(tree_index / 2) * 0.6)
		_draw_tree(Vector2(tx, ty), 5.0 + float((x + y + tree_index) % 3))

func _draw_tree(point: Vector2, radius: float) -> void:
	draw_circle(point + Vector2(1.0, 2.0), radius + 1.0, Color("#b8cdbd"))
	draw_circle(point, radius, Color("#7fa98d"))
	draw_circle(point + Vector2(-radius * 0.25, -radius * 0.2), radius * 0.48, Color("#a4c4a8"))

func _draw_streets() -> void:
	var road_w := maxf(18.0, map_rect.size.x * 0.032)
	var y_mid := map_rect.position.y + map_rect.size.y * 0.53
	var avenue := Rect2(map_rect.position.x + 3.0, y_mid - road_w * 0.5, map_rect.size.x - 6.0, road_w)
	var sidewalk_color := Color("#d8e2df")
	var asphalt_color := Color("#cbd7d8")
	draw_rect(avenue.grow(5.0), sidewalk_color, true)
	draw_rect(avenue, asphalt_color, true)
	draw_rect(avenue.grow(-2.0), Color("#d4dfe0"), true)
	for side in [-1.0, 1.0]:
		var verge_y: float = y_mid + float(side) * (road_w * 0.5 + 2.5)
		for i in range(8):
			var px := map_rect.position.x + map_rect.size.x * (float(i) + 0.5) / 8.0
			_draw_tree(Vector2(px, verge_y), 3.0)
	var cross_centers: Array[float] = []
	for i in range(1, 4):
		var x := map_rect.position.x + map_rect.size.x * float(i) / 4.0
		cross_centers.append(x)
		var cross_w := road_w * 0.78
		var cross := Rect2(x - cross_w * 0.5, map_rect.position.y + 5.0, cross_w, map_rect.size.y - 10.0)
		draw_rect(cross.grow(4.0), sidewalk_color, true)
		draw_rect(cross, asphalt_color, true)
		draw_rect(cross.grow(-2.0), Color("#d4dfe0"), true)
		for dash in range(1, 9):
			var py := map_rect.position.y + map_rect.size.y * float(dash) / 9.0
			draw_line(Vector2(x, py), Vector2(x, py + 7.0), Color("#f5f0dc"), 1.2)
	for dash in range(1, 16):
		var px := map_rect.position.x + map_rect.size.x * float(dash) / 16.0
		var blocked := false
		for cross_x in cross_centers:
			if absf(px - cross_x) < road_w * 0.72:
				blocked = true
				break
		if not blocked:
			draw_line(Vector2(px, y_mid), Vector2(px + 8.0, y_mid), Color("#f4edda"), 1.4)
	for cross_x in cross_centers:
		for side in [-1.0, 1.0]:
			var crossing_y: float = y_mid + float(side) * (road_w * 0.5 + 2.0)
			for stripe in range(4):
				var stripe_x := cross_x - 12.0 + float(stripe) * 8.0
				draw_rect(Rect2(stripe_x, crossing_y - 3.0, 4.0, 6.0), Color("#f8faf6"), true)
		draw_circle(Vector2(cross_x, y_mid), 3.0, Color("#b7c8c8"))
func _route_midpoint(points: PackedVector2Array) -> Vector2:
	var total_length := 0.0
	for i in range(1, points.size()):
		total_length += points[i - 1].distance_to(points[i])
	var target := total_length * 0.5
	var traversed := 0.0
	for i in range(1, points.size()):
		var segment_length := points[i - 1].distance_to(points[i])
		if traversed + segment_length >= target:
			return points[i - 1].lerp(points[i], (target - traversed) / maxf(segment_length, 0.001))
		traversed += segment_length
	return points[points.size() / 2]

func _draw_route_badge(point: Vector2, route_id: String, color: Color, is_selected: bool) -> void:
	var badge_size := Vector2(maxf(42.0, route_id.length() * 7.0 + 22.0), 23.0)
	var badge_rect := Rect2(point - badge_size * 0.5, badge_size)
	# Layered capsule badge remains readable without hiding too much of the route.
	var radius := badge_size.y * 0.5
	draw_rect(Rect2(badge_rect.position + Vector2(radius, 0.0), Vector2(badge_size.x - radius * 2.0, badge_size.y)), Color("#ffffff"), true)
	draw_circle(point + Vector2(-badge_size.x * 0.5 + radius, 0.0), radius, Color("#ffffff"))
	draw_circle(point + Vector2(badge_size.x * 0.5 - radius, 0.0), radius, Color("#ffffff"))
	draw_rect(Rect2(badge_rect.position + Vector2(5.0, 5.0), Vector2(4.0, badge_size.y - 10.0)), color, true)
	if is_selected:
		draw_rect(badge_rect.grow(2.0), ACCENT, false, 2.0)
	draw_string(ui_font, point + Vector2(-badge_size.x * 0.5 + 13.0, 4.0), route_id, HORIZONTAL_ALIGNMENT_CENTER, badge_size.x - 18.0, 10, INK)

func _draw_mode_symbol(point: Vector2, mode: String, icon_size: float = 18.0) -> void:
	# Vector-drawn transport pictograms avoid emoji/font fallback issues on Android.
	var scale_factor := icon_size / 20.0
	draw_set_transform(point, 0.0, Vector2(scale_factor, scale_factor))
	var color: Color = MODE_COLORS.get(mode, Color.WHITE)
	if mode == "walk":
		draw_circle(Vector2(0, -6), 2.5, color)
		draw_line(Vector2(0, -2), Vector2(0, 5), color, 2.6)
		draw_line(Vector2(0, 0), Vector2(-5, 3), color, 2.0)
		draw_line(Vector2(0, 0), Vector2(5, 3), color, 2.0)
		draw_line(Vector2(0, 5), Vector2(-4, 10), color, 2.0)
		draw_line(Vector2(0, 5), Vector2(4, 10), color, 2.0)
	elif mode == "motorcycle":
		draw_circle(Vector2(-7, 6), 3.2, color)
		draw_circle(Vector2(7, 6), 3.2, color)
		draw_line(Vector2(-7, 6), Vector2(-1, -1), color, 2.5)
		draw_line(Vector2(-1, -1), Vector2(5, 6), color, 2.5)
		draw_line(Vector2(5, 6), Vector2(-7, 6), color, 2.5)
		draw_line(Vector2(-1, -1), Vector2(5, -4), color, 2.5)
		draw_circle(Vector2(0, -5), 2.0, color)
	elif mode == "taxi":
		draw_circle(Vector2(-6, 7), 2.5, color)
		draw_circle(Vector2(6, 7), 2.5, color)
		draw_colored_polygon(PackedVector2Array([Vector2(-10, 5), Vector2(-7, -2), Vector2(-3, -6), Vector2(5, -6), Vector2(9, -1), Vector2(10, 5)]), color)
		draw_rect(Rect2(-3, -5, 6, 3), Color("#eaf3f4"), true)
	elif mode == "bus":
		draw_circle(Vector2(-6, 7), 2.5, color)
		draw_circle(Vector2(6, 7), 2.5, color)
		draw_rect(Rect2(-9, -9, 18, 16), color, true)
		draw_rect(Rect2(-6, -6, 12, 5), Color("#eaf3f4"), true)
		draw_line(Vector2(-6, 1), Vector2(6, 1), Color.WHITE, 1.2)
	else:
		draw_circle(Vector2(-7, 7), 2.5, color)
		draw_circle(Vector2(7, 7), 2.5, color)
		draw_rect(Rect2(-10, -6, 12, 13), color.darkened(0.12), true)
		draw_rect(Rect2(2, -3, 8, 10), color, true)
		draw_rect(Rect2(4, -1, 4, 4), Color("#eaf3f4"), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_vehicle_marker(point: Vector2, mode: String) -> void:
	var color: Color = MODE_COLORS.get(mode, Color.GRAY)
	# White halo keeps moving units readable over roads and colored routes.
	draw_circle(point + Vector2(0.0, 1.5), 10.5, Color(0.08, 0.16, 0.2, 0.2))
	draw_circle(point, 10.0, Color.WHITE)
	if mode == "walk":
		draw_circle(point + Vector2(0.0, -3.2), 2.4, color)
		draw_line(point + Vector2(0.0, -0.5), point + Vector2(0.0, 4.5), color, 2.2)
		draw_line(point + Vector2(0.0, 1.0), point + Vector2(-3.2, 3.8), color, 1.6)
		draw_line(point + Vector2(0.0, 1.0), point + Vector2(3.2, 3.8), color, 1.6)
	elif mode == "motorcycle":
		draw_circle(point + Vector2(-4.0, 2.5), 2.4, INK)
		draw_circle(point + Vector2(4.0, 2.5), 2.4, INK)
		draw_line(point + Vector2(-4.0, 2.5), point + Vector2(0.0, -1.0), color, 2.4)
		draw_line(point + Vector2(0.0, -1.0), point + Vector2(4.0, 2.5), color, 2.4)
		draw_circle(point + Vector2(0.0, -2.6), 1.8, color)
	elif mode == "taxi":
		draw_circle(point + Vector2(-4.0, 3.0), 2.0, INK)
		draw_circle(point + Vector2(4.0, 3.0), 2.0, INK)
		draw_colored_polygon(PackedVector2Array([
			point + Vector2(-7.0, 2.0), point + Vector2(-5.0, -2.0),
			point + Vector2(-2.5, -4.0), point + Vector2(3.5, -4.0),
			point + Vector2(6.0, -1.0), point + Vector2(7.0, 2.0)
		]), color)
		draw_rect(Rect2(point + Vector2(-2.0, -3.0), Vector2(4.0, 2.0)), Color("#eaf3f4"), true)
	elif mode == "bus":
		draw_circle(point + Vector2(-4.0, 4.0), 2.0, INK)
		draw_circle(point + Vector2(4.0, 4.0), 2.0, INK)
		draw_rect(Rect2(point + Vector2(-6.0, -5.0), Vector2(12.0, 9.0)), color, true)
		draw_rect(Rect2(point + Vector2(-4.5, -3.5), Vector2(9.0, 3.0)), Color("#eaf3f4"), true)
		draw_line(point + Vector2(-3.0, 1.0), point + Vector2(3.0, 1.0), Color.WHITE, 1.0)
	else:
		draw_circle(point + Vector2(-4.0, 4.0), 2.0, INK)
		draw_circle(point + Vector2(5.0, 4.0), 2.0, INK)
		draw_rect(Rect2(point + Vector2(-7.0, -4.0), Vector2(8.0, 8.0)), color.darkened(0.12), true)
		draw_rect(Rect2(point + Vector2(1.0, -2.0), Vector2(6.0, 6.0)), color, true)
		draw_rect(Rect2(point + Vector2(2.0, -1.0), Vector2(3.0, 2.0)), Color("#eaf3f4"), true)

func _draw_station(station_id: String, point: Vector2) -> void:
	var is_selected := station_id == selected_station
	if is_selected:
		# Broad, translucent focus rings separate the active station from nearby city detail.
		draw_circle(point, 53.0, Color(0.16, 0.48, 0.56, 0.08))
		draw_arc(point, 53.0, 0.0, TAU, 56, Color("#6caab0"), 2.0, true)
	# A station now reads as a small transit plaza with a platform and access paths.
	var plaza := Rect2(point + Vector2(-48.0, -39.0), Vector2(96.0, 78.0))
	draw_rect(plaza.grow(3.0), Color("#c8d6d3"), true)
	draw_rect(plaza, Color("#e8efeb"), true)
	draw_rect(Rect2(plaza.position + Vector2(5.0, 5.0), Vector2(plaza.size.x - 10.0, plaza.size.y - 10.0)), Color("#dce8e2"), true)
	# Platform strip and tactile edge.
	var platform := Rect2(point + Vector2(-38.0, 17.0), Vector2(76.0, 13.0))
	draw_rect(platform, Color("#f8faf7"), true)
	draw_rect(Rect2(platform.position, Vector2(platform.size.x, 2.0)), Color("#d6b66f"), true)
	# Two access paths connect the station plaza to the adjacent street.
	draw_rect(Rect2(point + Vector2(-4.0, 38.0), Vector2(8.0, 12.0)), Color("#f7f8f3"), true)
	draw_rect(Rect2(point + Vector2(-4.0, -50.0), Vector2(8.0, 11.0)), Color("#f7f8f3"), true)
	# Shelter canopy, posts and a visible waiting area.
	var canopy := Rect2(point + Vector2(-22.0, -21.0), Vector2(44.0, 8.0))
	draw_rect(Rect2(canopy.position + Vector2(1.0, 2.0), canopy.size), Color("#9fb3b4"), true)
	draw_rect(canopy, Color("#287f91"), true)
	for post_x in [-18.0, 18.0]:
		draw_rect(Rect2(point + Vector2(post_x, -13.0), Vector2(2.0, 20.0)), Color("#6c9298"), true)
	var is_hub := station_id == "station_1" or station_id == "station_2"
	var outer_radius := 31.0 if is_selected else 28.0
	draw_circle(point + Vector2(0.0, 2.0), outer_radius + 2.0, Color(0.12, 0.2, 0.24, 0.15))
	draw_circle(point, outer_radius, Color("#ffffff"))
	draw_arc(point, outer_radius, 0.0, TAU, 48, ACCENT if is_selected else Color("#9eb6b8"), 2.5, true)
	draw_circle(point, 23.0, Color("#dcebed") if is_selected else Color("#edf3f3"))
	# Distinctive transit-hub building icon.
	var building := Rect2(point + Vector2(-13.0, -5.0), Vector2(26.0, 17.0))
	draw_rect(Rect2(building.position + Vector2(1.0, 2.0), building.size), Color("#203b43"), true)
	draw_colored_polygon(PackedVector2Array([
		point + Vector2(-16.0, -6.0), point + Vector2(0.0, -17.0), point + Vector2(16.0, -6.0)
	]), Color("#e2a84d") if is_selected else Color("#3d8190"))
	draw_rect(building, Color("#f8fbf8"), true)
	draw_rect(Rect2(point + Vector2(-3.0, 4.0), Vector2(6.0, 8.0)), Color("#3d8190"), true)
	draw_rect(Rect2(point + Vector2(-10.0, -2.0), Vector2(5.0, 5.0)), Color("#9bcbd2"), true)
	draw_rect(Rect2(point + Vector2(5.0, -2.0), Vector2(5.0, 5.0)), Color("#9bcbd2"), true)
	# Small wayfinding sign and platform bay markings.
	draw_rect(Rect2(point + Vector2(27.0, -29.0), Vector2(13.0, 10.0)), Color("#ffffff"), true)
	draw_rect(Rect2(point + Vector2(30.0, -26.0), Vector2(7.0, 2.0)), Color("#287f91"), true)
	for bay in range(3):
		draw_line(Vector2(point.x - 27.0 + float(bay) * 27.0, point.y + 19.0), Vector2(point.x - 27.0 + float(bay) * 27.0, point.y + 27.0), Color("#b5c5c0"), 1.0)
	var station_number := station_id.replace("station_", "")
	var label := "STATION " + station_number
	var waiting_count := int(simulation.stations.get(station_id, {}).get("waiting", []).size())
	var label_rect := Rect2(point + Vector2(-55.0, 52.0), Vector2(110.0, 26.0))
	draw_rect(label_rect.grow(1.0), Color("#d5e0e2"), true)
	draw_rect(label_rect, Color("#ffffff"), true)
	draw_string(ui_font, label_rect.position + Vector2(4.0, 11.0), label, HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x - 8.0, 8, INK)
	draw_string(ui_font, label_rect.position + Vector2(4.0, 22.0), str(waiting_count) + " WAITING", HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x - 8.0, 8, STATION_BLUE)
	if is_selected:
		var selected_tag := Rect2(point + Vector2(-34.0, -70.0), Vector2(68.0, 17.0))
		draw_rect(selected_tag, Color("#287f91"), true)
		draw_string(ui_font, selected_tag.position + Vector2(0.0, 12.0), "ACTIVE", HORIZONTAL_ALIGNMENT_CENTER, selected_tag.size.x, 8, Color.WHITE)

func _draw_toolbar(size: Vector2) -> void:
	# Keep the build control clear of the screen edge and make its icon easy to hit/read.
	var build_center := Vector2(size.x - 68.0, 176.0)
	var build_radius := 48.0
	draw_circle(build_center + Vector2(0.0, 4.0), build_radius + 4.0, Color(0.02, 0.08, 0.12, 0.36))
	draw_circle(build_center, build_radius, Color("#f0ad4e"))
	draw_circle(build_center, build_radius - 5.0, Color("#247d91"))
	draw_arc(build_center, build_radius - 2.0, 0.0, TAU, 56, Color("#fff0c8"), 3.0, true)
	# Larger, high-contrast plus icon.
	draw_line(build_center + Vector2(-15.0, 0.0), build_center + Vector2(15.0, 0.0), Color.WHITE, 5.0)
	draw_line(build_center + Vector2(0.0, -15.0), build_center + Vector2(0.0, 15.0), Color.WHITE, 5.0)
	draw_string(ui_font, build_center + Vector2(-34.0, 67.0), "BUILD", HORIZONTAL_ALIGNMENT_CENTER, 68.0, 12, Color.WHITE)
	if status_message != "":
		var hint_rect := Rect2(18.0, size.y - 116.0, size.x - 36.0, 27.0)
		draw_rect(hint_rect, Color(1.0, 1.0, 1.0, 0.88), true)
		draw_string(ui_font, hint_rect.position + Vector2(9.0, 18.0), status_message, HORIZONTAL_ALIGNMENT_LEFT, hint_rect.size.x - 18.0, 9, ACCENT)

func _build_menu_panel_rect() -> Rect2:
	var size := get_viewport_rect().size
	return Rect2(Vector2(18.0, maxf(120.0, size.y - 94.0 - 300.0)), Vector2(size.x - 36.0, 282.0))

func _draw_build_menu() -> void:
	var panel := _build_menu_panel_rect()
	_draw_toolbar_card(panel, Color("#203b4b"), Color("#547386"), 18)
	draw_rect(Rect2(panel.position + Vector2(10.0, 8.0), Vector2(panel.size.x - 20.0, 4.0)), Color("#f0ad4e"), true)
	draw_string(ui_font, panel.position + Vector2(16.0, 28.0), "BUILD & NETWORK", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, INK)
	draw_string(ui_font, panel.position + Vector2(panel.size.x - 35.0, 28.0), "X", HORIZONTAL_ALIGNMENT_CENTER, 18.0, 16, MUTED)
	var labels := ["WALK", "MOTOR", "TAXI", "BUS", "TRUCK", "TOLLS", "STATION", "ERASE", "ROAD", "BRIDGE", "TUNNEL", "UPGRADE"]
	var gap := 7.0
	var card_w := (panel.size.x - 32.0 - gap * 2.0) / 3.0
	for index in range(labels.size()):
		var row := index / 3
		var col := index % 3
		var rect := Rect2(panel.position + Vector2(16.0 + col * (card_w + gap), 43.0 + row * 56.0), Vector2(card_w, 48.0))
		var active: bool = (index < MODE_ORDER.size() and selected_mode == str(MODE_ORDER[index])) or (index == 5 and toll_panel_open) or (index == 6 and new_station_mode) or (index == 7 and delete_mode) or (index == 8 and route_level == "surface") or (index == 9 and route_level == "bridge") or (index == 10 and route_level == "tunnel")
		var accent: Color = MODE_COLORS.get(str(MODE_ORDER[index]), Color("#d99a43")) if index < MODE_ORDER.size() else Color("#d99a43")
		_draw_toolbar_card(rect, Color("#fff2df") if active else Color("#f5f7f7"), accent if active else Color("#dce5e9"), 8)
		if index < MODE_ORDER.size():
			_draw_mode_symbol(rect.position + Vector2(20.0, 24.0), MODE_ORDER[index], 15.0)
		else:
			draw_circle(rect.position + Vector2(20.0, 24.0), 7.0, Color("#d99a43"))
		draw_string(ui_font, rect.position + Vector2(34.0, 28.0), labels[index], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 39.0, 8, INK)

func _handle_build_menu_press(position: Vector2) -> void:
	var panel := _build_menu_panel_rect()
	if not panel.has_point(position) or (position.y < panel.position.y + 38.0 and position.x > panel.end.x - 55.0):
		tools_menu_open = false
		queue_redraw()
		return
	if position.y < panel.position.y + 38.0:
		return
	var gap := 7.0
	var card_w := (panel.size.x - 32.0 - gap * 2.0) / 3.0
	var col := clampi(int((position.x - panel.position.x - 16.0) / (card_w + gap)), 0, 2)
	var row := clampi(int((position.y - panel.position.y - 43.0) / 56.0), 0, 3)
	var index := row * 3 + col
	if index < 0 or index >= 12:
		return
	tools_menu_open = false
	route_picker_open = false
	toll_panel_open = false
	garage_open = false
	missions_open = false
	match index:
		0, 1, 2, 3, 4:
			selected_mode = MODE_ORDER[index]
			status_message = MODE_LABELS[selected_mode] + " route selected. Connect two stations."
		5:
			toll_panel_open = true
		6:
			new_station_mode = not new_station_mode
			delete_mode = false
			status_message = "Tap an empty place on the map to build a station." if new_station_mode else ""
		7:
			delete_mode = not delete_mode
			new_station_mode = false
			status_message = "Tap a route to erase it." if delete_mode else ""
		8:
			route_level = "surface"
			status_message = "Surface route selected."
		9:
			route_level = "bridge"
			status_message = "Bridge route selected."
		10:
			route_level = "tunnel"
			status_message = "Tunnel route selected."
		11:
			if selected_station != "":
				status_message = "Station capacity upgraded." if simulation.upgrade_station(selected_station) else "Upgrade requirements not met yet."
			else:
				status_message = "Select a station first to upgrade it."
			status_timer = 3.0
	status_timer = maxf(status_timer, 3.0)
	queue_redraw()

func _draw_toolbar_card(rect: Rect2, fill: Color, outline: Color, radius: int) -> void:
	# Reusable game-style button with soft depth, rounded edges and a glossy highlight.
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color("#132b38")
	shadow.set_corner_radius_all(radius)
	shadow.shadow_color = Color(0.03, 0.10, 0.15, 0.28)
	shadow.shadow_size = 5
	shadow.shadow_offset = Vector2(0, 3)
	shadow.anti_aliasing = true
	shadow.draw(get_canvas_item(), rect)
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	style.draw(get_canvas_item(), rect.grow(-1.0))
	draw_line(rect.position + Vector2(radius, 2.0), rect.position + Vector2(rect.size.x - radius, 2.0), Color(1, 1, 1, 0.48), 1.5)

func _station_panel_rect() -> Rect2:
	var panel_size := Vector2(minf(280.0, map_rect.size.x - 24.0), 240.0)
	var station_position: Vector2 = station_points.get(selected_station, map_rect.position + map_rect.size * 0.5)
	var gap := 14.0
	var x := station_position.x + gap
	if x + panel_size.x > map_rect.end.x - 8.0:
		x = station_position.x - panel_size.x - gap
	x = clampf(x, map_rect.position.x + 8.0, map_rect.end.x - panel_size.x - 8.0)
	var y := station_position.y - panel_size.y * 0.5
	y = clampf(y, map_rect.position.y + 8.0, map_rect.end.y - panel_size.y - 8.0)
	return Rect2(Vector2(x, y), panel_size)

func _draw_station_panel() -> void:
	var panel := _station_panel_rect()
	var station: Dictionary = simulation.stations.get(selected_station, {})
	if station.is_empty():
		return
	_draw_toolbar_card(panel, Color("#203b4b"), Color("#547386"), 18)
	draw_rect(Rect2(panel.position + Vector2(10.0, 8.0), Vector2(panel.size.x - 20.0, 4.0)), STATION_BLUE, true)
	draw_string(ui_font, panel.position + Vector2(18.0, 31.0), "STATION " + selected_station.replace("station_", ""), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, INK)
	draw_string(ui_font, panel.position + Vector2(18.0, 54.0), "LEVEL " + str(station.get("level", 1)) + "   /   CAPACITY " + str(station.get("population_capacity", 20)) + "   /   WAITING " + str(station.get("waiting", []).size()), HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 60.0, 10, MUTED)
	draw_string(ui_font, panel.position + Vector2(panel.size.x - 30.0, 31.0), "X", HORIZONTAL_ALIGNMENT_CENTER, 18.0, 17, MUTED)
	var upgrade_rect := Rect2(panel.position + Vector2(16.0, 76.0), Vector2(panel.size.x - 32.0, 48.0))
	_draw_toolbar_card(upgrade_rect, Color("#3b9a65"), Color("#8ed6a9"), 13)
	draw_string(ui_font, upgrade_rect.position + Vector2(12.0, 20.0), "UPGRADE STATION", HORIZONTAL_ALIGNMENT_LEFT, upgrade_rect.size.x - 24.0, 12, Color.WHITE)
	draw_string(ui_font, upgrade_rect.position + Vector2(12.0, 37.0), "Requires " + str(int(station.get("level", 1)) * 10) + " completed trips and " + str(int(station.get("level", 1)) + 1) + " connected routes", HORIZONTAL_ALIGNMENT_LEFT, upgrade_rect.size.x - 24.0, 8, MUTED)
	var vehicle_rect := Rect2(panel.position + Vector2(16.0, 136.0), Vector2(panel.size.x - 32.0, 48.0))
	_draw_toolbar_card(vehicle_rect, Color("#d88b32"), Color("#ffd18b"), 13)
	draw_string(ui_font, vehicle_rect.position + Vector2(12.0, 20.0), "ADD " + MODE_LABELS[selected_mode] + " VEHICLE  /  " + _format_money(MODE_COSTS[selected_mode]) + " RIAL", HORIZONTAL_ALIGNMENT_LEFT, vehicle_rect.size.x - 24.0, 10, Color.WHITE)
	draw_string(ui_font, vehicle_rect.position + Vector2(12.0, 37.0), "Buys and assigns it to a matching route from this station, if available.", HORIZONTAL_ALIGNMENT_LEFT, vehicle_rect.size.x - 24.0, 8, MUTED)
	draw_string(ui_font, panel.position + Vector2(18.0, 211.0), "CONNECTED ROUTES: " + str(_station_route_count(selected_station)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, STATION_BLUE)

func _station_route_count(station_id: String) -> int:
	var total := 0
	for route_id in simulation.network.routes:
		var route: Dictionary = simulation.network.routes[route_id]
		if str(route.get("from", "")) == station_id or str(route.get("to", "")) == station_id:
			total += 1
	return total

func _handle_station_panel_press(position: Vector2) -> void:
	var panel := _station_panel_rect()
	if not panel.has_point(position) or (position.y < panel.position.y + 48.0 and position.x > panel.end.x - 55.0):
		station_panel_open = false
		queue_redraw()
		return
	var upgrade_rect := Rect2(panel.position + Vector2(16.0, 76.0), Vector2(panel.size.x - 32.0, 48.0))
	if upgrade_rect.has_point(position):
		var upgraded: bool = simulation.upgrade_station(selected_station)
		status_message = "Station upgraded. Capacity increased." if upgraded else "Upgrade locked: complete more trips and connect more routes."
		status_timer = 3.0
		queue_redraw()
		return
	var vehicle_rect := Rect2(panel.position + Vector2(16.0, 136.0), Vector2(panel.size.x - 32.0, 48.0))
	if vehicle_rect.has_point(position):
		var vehicle_id: String = simulation.purchase_vehicle(selected_mode)
		if vehicle_id == "":
			status_message = "Not enough funds to buy this vehicle."
		else:
			var assigned := false
			for route_id in simulation.get_route_ids(selected_mode):
				var route: Dictionary = simulation.network.routes[route_id]
				if str(route.get("from", "")) == selected_station or str(route.get("to", "")) == selected_station:
					assigned = simulation.assign_vehicle(vehicle_id, route_id, selected_station)
					if assigned:
						break
			status_message = "Vehicle added to station route." if assigned else "Vehicle purchased and stored in garage: no free matching route."
		status_timer = 3.0
		queue_redraw()

func _draw_garage() -> void:
	var panel := _garage_panel_rect()
	_draw_toolbar_card(panel, Color("#203b4b"), Color("#547386"), 18)
	draw_rect(Rect2(panel.position + Vector2(10.0, 8.0), Vector2(panel.size.x - 20.0, 4.0)), STATION_BLUE, true)
	draw_string(ui_font, panel.position + Vector2(18, 30), "GARAGE  /  " + MODE_LABELS[selected_mode], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
	draw_string(ui_font, panel.position + Vector2(18, 49), "Manage vehicles and assign them to active routes", HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 55, 9, MUTED)
	var buy_rect := Rect2(panel.position + Vector2(18, 48), Vector2(panel.size.x - 36, 44))
	draw_rect(buy_rect, Color("#e8f1eb"), true)
	draw_string(ui_font, buy_rect.position + Vector2(10, 28), "BUY NEW  -  " + _format_money(MODE_COSTS[selected_mode]) + " RIAL", HORIZONTAL_ALIGNMENT_CENTER, buy_rect.size.x - 20, 13, INK)
	draw_string(ui_font, panel.position + Vector2(18, 122), "AVAILABLE IN GARAGE  -  TAP A VEHICLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	var free_vehicles: Array[Dictionary] = simulation.get_garage_inventory(selected_mode)
	var free_y := panel.position.y + 135.0
	for visible_index in range(3):
		var index := garage_vehicle_scroll + visible_index
		if index >= free_vehicles.size():
			break
		var vehicle: Dictionary = free_vehicles[index]
		var rect := Rect2(panel.position.x + 18, free_y + visible_index * 34.0, panel.size.x - 36, 29)
		var chosen := str(vehicle.get("id", "")) == garage_selected_vehicle
		draw_rect(rect, Color("#fff1d9") if chosen else Color("#f3f5f2"), true)
		draw_string(ui_font, rect.position + Vector2(10, 20), str(vehicle.get("id", "")) + "  LV." + str(vehicle.get("level", 1)), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 10, INK)
	if free_vehicles.is_empty():
		draw_string(ui_font, panel.position + Vector2(20, free_y + 22), "No vehicles in this category yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
	var routes_y := panel.position.y + 260.0
	if garage_selected_vehicle != "":
		draw_string(ui_font, panel.position + Vector2(18, routes_y), "1. CHOOSE A STATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
		var station_ids: Array = station_points.keys()
		var station_gap := 5.0
		var station_w := (panel.size.x - 36.0 - station_gap * maxf(0.0, float(mini(station_ids.size(), 5) - 1))) / float(maxi(1, mini(station_ids.size(), 5)))
		for visible_index in range(5):
			var index := garage_station_scroll + visible_index
			if index >= station_ids.size():
				break
			var station_id: String = str(station_ids[index])
			var rect := Rect2(panel.position.x + 18 + visible_index * (station_w + station_gap), routes_y + 10, station_w, 31)
			draw_rect(rect, Color("#fff1d9") if station_id == garage_selected_station else Color("#f3f5f2"), true)
			draw_string(ui_font, rect.position + Vector2(0, 20), "ST. " + station_id.replace("station_", ""), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9, INK)
		routes_y += 52.0
		draw_string(ui_font, panel.position + Vector2(18, routes_y), "2. CHOOSE A CONNECTED ROUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	else:
		draw_string(ui_font, panel.position + Vector2(18, routes_y), "ROUTES  -  SELECT TO MANAGE FLEET", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	var route_ids: Array[String] = _get_garage_route_ids()
	for visible_index in range(3):
		var index := garage_route_scroll + visible_index
		if index >= route_ids.size():
			break
		var route_id: String = route_ids[index]
		var rect := Rect2(panel.position.x + 18, routes_y + 12 + visible_index * 34.0, panel.size.x - 36, 29)
		var chosen := route_id == garage_selected_route
		var assigned: int = simulation.get_route_fleet(route_id).size()
		var capacity: int = int(simulation.network.routes[route_id]["capacity"])
		draw_rect(rect, Color("#e8f1eb") if chosen else Color("#f3f5f2"), true)
		draw_string(ui_font, rect.position + Vector2(10, 20), route_id + "     " + str(assigned) + " / " + str(capacity), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 10, INK)
	if route_ids.is_empty():
		var message := "Choose a station first." if garage_selected_vehicle != "" and garage_selected_station == "" else "No compatible route connected to this station."
		draw_string(ui_font, panel.position + Vector2(20, routes_y + 35), message, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 40, 10, MUTED)
	if garage_selected_route != "" and simulation.network.routes.has(garage_selected_route):
		var assigned_vehicles: Array[Dictionary] = simulation.get_route_fleet(garage_selected_route)
		var active_y := panel.position.y + panel.size.y - 78.0
		draw_string(ui_font, panel.position + Vector2(18, active_y), "ASSIGNED VEHICLES  -  TAP TO RETURN", HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 36, 9, MUTED)
		for index in range(mini(assigned_vehicles.size(), 1)):
			var vehicle: Dictionary = assigned_vehicles[index]
			var rect := Rect2(panel.position.x + 18, active_y + 10, panel.size.x - 36, 27)
			draw_rect(rect, Color("#f8eee9"), true)
			draw_string(ui_font, rect.position + Vector2(10, 19), str(vehicle.get("id", "")) + "  RETURN TO GARAGE", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 9, INK)
	draw_string(ui_font, panel.position + Vector2(panel.size.x - 32, 30), "X", HORIZONTAL_ALIGNMENT_CENTER, -1, 18, MUTED)

func _garage_max_scroll(section: String) -> int:
	match section:
		"vehicles":
			return maxi(0, simulation.get_garage_inventory(selected_mode).size() - 3)
		"stations":
			return maxi(0, station_points.size() - 5)
		"routes":
			return maxi(0, _get_garage_route_ids().size() - 3)
	return 0

func _garage_scroll_section_at(position: Vector2) -> String:
	var panel := _garage_panel_rect()
	if not panel.has_point(position):
		return ""
	var relative_y: float = position.y - panel.position.y
	if relative_y >= 125.0 and relative_y < 245.0:
		return "vehicles"
	if garage_selected_vehicle != "" and relative_y >= 260.0 and relative_y < 320.0:
		return "stations"
	var route_start := 320.0 if garage_selected_vehicle != "" else 260.0
	if relative_y >= route_start and relative_y < panel.size.y - 48.0:
		return "routes"
	return ""

func _scroll_garage(section: String, amount: int) -> void:
	match section:
		"vehicles":
			garage_vehicle_scroll = clampi(garage_vehicle_scroll + amount, 0, _garage_max_scroll(section))
		"stations":
			garage_station_scroll = clampi(garage_station_scroll + amount, 0, _garage_max_scroll(section))
		"routes":
			garage_route_scroll = clampi(garage_route_scroll + amount, 0, _garage_max_scroll(section))
	queue_redraw()

func _get_garage_route_ids() -> Array[String]:
	var result: Array[String] = []
	for route_id in simulation.get_route_ids(selected_mode):
		var route: Dictionary = simulation.network.routes[route_id]
		if garage_selected_vehicle != "":
			if garage_selected_station == "":
				continue
			if str(route.get("from", "")) != garage_selected_station and str(route.get("to", "")) != garage_selected_station:
				continue
		result.append(route_id)
	return result

func _route_picker_panel_rect() -> Rect2:
	var size := get_viewport_rect().size
	return Rect2(Vector2(18.0, maxf(150.0, size.y * 0.28)), Vector2(size.x - 36.0, 300.0))

func _draw_route_picker() -> void:
	var panel := _route_picker_panel_rect()
	_draw_toolbar_card(panel, Color("#203b4b"), Color("#547386"), 18)
	draw_rect(Rect2(panel.position + Vector2(10.0, 8.0), Vector2(panel.size.x - 20.0, 4.0)), ACCENT, true)
	draw_string(ui_font, panel.position + Vector2(18.0, 32.0), "CHOOSE ROUTE TYPE", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	draw_string(ui_font, panel.position + Vector2(18.0, 52.0), "Select a color to start drawing that route", HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 55.0, 9, MUTED)
	var gap := 9.0
	var card_w := (panel.size.x - 36.0 - gap) * 0.5
	for index in range(MODE_ORDER.size()):
		var mode: String = MODE_ORDER[index]
		var row := index / 2
		var col := index % 2
		var rect := Rect2(panel.position + Vector2(18.0 + col * (card_w + gap), 72.0 + row * 57.0), Vector2(card_w, 48.0))
		var active := selected_mode == mode
		_draw_toolbar_card(rect, Color("#31566a") if not active else MODE_COLORS[mode].darkened(0.12), MODE_COLORS[mode], 12)
		_draw_mode_symbol(rect.position + Vector2(rect.size.x * 0.5, 24.0), mode, 24.0)
		if active:
			draw_string(ui_font, rect.end - Vector2(25.0, 17.0), "✓", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 12, MODE_COLORS[mode])
	draw_string(ui_font, panel.position + Vector2(panel.size.x - 32.0, 30.0), "X", HORIZONTAL_ALIGNMENT_CENTER, -1, 17, MUTED)

func _handle_route_picker_press(position: Vector2) -> void:
	var panel := _route_picker_panel_rect()
	if not panel.has_point(position) or (position.x > panel.end.x - 48.0 and position.y < panel.position.y + 48.0):
		route_picker_open = false
		queue_redraw()
		return
	var gap := 9.0
	var card_w := (panel.size.x - 36.0 - gap) * 0.5
	for index in range(MODE_ORDER.size()):
		var mode: String = MODE_ORDER[index]
		var row := index / 2
		var col := index % 2
		var rect := Rect2(panel.position + Vector2(18.0 + col * (card_w + gap), 72.0 + row * 57.0), Vector2(card_w, 48.0))
		if rect.has_point(position):
			selected_mode = mode
			selected_route_id = ""
			garage_selected_vehicle = ""
			garage_selected_station = ""
			garage_selected_route = ""
			garage_vehicle_scroll = 0
			garage_station_scroll = 0
			garage_route_scroll = 0
			route_picker_open = false
			status_message = MODE_LABELS[mode] + " route selected. Draw between stations."
			status_timer = 2.5
			queue_redraw()
			return

func _draw_toll_panel() -> void:
	var panel := _garage_panel_rect()
	_draw_toolbar_card(panel, Color("#203b4b"), Color("#547386"), 18)
	draw_rect(Rect2(panel.position + Vector2(10.0, 8.0), Vector2(panel.size.x - 20.0, 4.0)), Color("#f0ad4e"), true)
	draw_string(ui_font, panel.position + Vector2(18.0, 31.0), "TOLL MANAGEMENT", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, INK)
	draw_string(ui_font, panel.position + Vector2(18.0, 52.0), "Build toll gates on routes and collect fees from passing vehicles.", HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 62.0, 9, MUTED)
	var fee_rect := Rect2(panel.position + Vector2(18.0, 70.0), Vector2(panel.size.x - 36.0, 48.0))
	_draw_toolbar_card(fee_rect, Color("#31566a"), Color("#547386"), 10)
	draw_string(ui_font, fee_rect.position + Vector2(12.0, 19.0), "PASSAGE FEE", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 10, Color.WHITE)
	draw_string(ui_font, fee_rect.position + Vector2(fee_rect.size.x - 110.0, 30.0), _format_money(toll_fee) + " RIAL", HORIZONTAL_ALIGNMENT_RIGHT, 95.0, 12, Color.WHITE)
	draw_string(ui_font, fee_rect.position + Vector2(135.0, 30.0), "−", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 18, MUTED)
	draw_string(ui_font, fee_rect.position + Vector2(170.0, 30.0), "+", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 18, MUTED)
	var build_rect := Rect2(panel.position + Vector2(18.0, 130.0), Vector2(panel.size.x - 36.0, 42.0))
	_draw_toolbar_card(build_rect, Color("#3b9a65"), Color("#8ed6a9"), 11)
	draw_string(ui_font, build_rect.position + Vector2(8.0, 26.0), "BUILD TOLL GATE  -  500 RIAL", HORIZONTAL_ALIGNMENT_CENTER, build_rect.size.x - 16.0, 12, Color.WHITE)
	draw_string(ui_font, panel.position + Vector2(18.0, 194.0), "EXISTING TOLL GATES", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, MUTED)
	if tolls.is_empty():
		draw_string(ui_font, panel.position + Vector2(20.0, 224.0), "No toll gates built yet.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, MUTED)
	else:
		for i in range(tolls.size()):
			var toll: Dictionary = tolls[i]
			var row := Rect2(panel.position + Vector2(18.0, 207.0 + i * 36.0), Vector2(panel.size.x - 36.0, 30.0))
			_draw_toolbar_card(row, Color("#31566a"), Color("#547386"), 9)
			draw_string(ui_font, row.position + Vector2(9.0, 20.0), str(toll.get("route_id", "")) + "   " + _format_money(int(toll.get("fee", 0))) + " RIAL", HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 18.0, 10, Color.WHITE)
	draw_string(ui_font, panel.position + Vector2(panel.size.x - 32.0, 30.0), "X", HORIZONTAL_ALIGNMENT_CENTER, -1.0, 18, MUTED)

func _handle_toll_panel_press(position: Vector2) -> void:
	var panel := _garage_panel_rect()
	if not panel.has_point(position) or (position.x > panel.end.x - 48.0 and position.y < panel.position.y + 48.0):
		toll_panel_open = false
		queue_redraw()
		return
	var fee_rect := Rect2(panel.position + Vector2(18.0, 70.0), Vector2(panel.size.x - 36.0, 48.0))
	if fee_rect.has_point(position):
		if position.x < fee_rect.position.x + 155.0:
			toll_fee = maxi(5, toll_fee - 5)
		else:
			toll_fee = mini(500, toll_fee + 5)
		queue_redraw()
		return
	var build_rect := Rect2(panel.position + Vector2(18.0, 130.0), Vector2(panel.size.x - 36.0, 42.0))
	if build_rect.has_point(position):
		if simulation.money < 500:
			status_message = "Not enough city funds for a toll gate."
			status_timer = 3.0
		elif simulation.network.routes.is_empty():
			status_message = "Build a route before placing a toll gate."
			status_timer = 3.0
		else:
			toll_build_mode = true
			toll_panel_open = false
			status_message = "Tap an existing route to place the toll gate."
			status_timer = 4.0
		queue_redraw()
		return

func _place_toll_on_route(position: Vector2) -> void:
	var route_id := _find_route_at(position)
	if route_id == "":
		status_message = "Tap directly on a route to place the toll gate."
		status_timer = 2.5
		return
	if simulation.money < 500:
		status_message = "Not enough city funds."
		status_timer = 2.5
		toll_build_mode = false
		return
	var route: Dictionary = simulation.network.routes[route_id]
	var points: PackedVector2Array = route.get("points", PackedVector2Array())
	var closest := points[0] if not points.is_empty() else position
	var best_distance := INF
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var segment := b - a
		var t := clampf((position - a).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
		var candidate := a + segment * t
		var distance := candidate.distance_to(position)
		if distance < best_distance:
			best_distance = distance
			closest = candidate
	for existing in tolls:
		if str(existing.get("route_id", "")) == route_id and Vector2(existing.get("position", Vector2.ZERO)).distance_to(closest) < 38.0:
			status_message = "A toll gate is already nearby."
			status_timer = 2.5
			toll_build_mode = false
			return
	tolls.append({"route_id": route_id, "position": closest, "fee": toll_fee, "passed": {}})
	simulation.money -= 500
	toll_build_mode = false
	status_message = "Toll gate built on " + route_id + "."
	status_timer = 3.0
	queue_redraw()

func _process_toll_passages() -> void:
	for toll_index in range(tolls.size()):
		var toll: Dictionary = tolls[toll_index]
		var passed: Dictionary = toll.get("passed", {})
		var toll_position: Vector2 = toll.get("position", Vector2.ZERO)
		for vehicle_id in simulation.movement.runtime:
			var vehicle_key := str(vehicle_id)
			if simulation.movement.get_route_id(vehicle_key) != str(toll.get("route_id", "")):
				continue
			var vehicle_position: Vector2 = simulation.get_vehicle_position(vehicle_key)
			var distance := vehicle_position.distance_to(toll_position)
			if distance <= 15.0 and not passed.has(vehicle_key):
				var fee := int(toll.get("fee", 0))
				simulation.money += fee
				status_message = "Toll collected: " + _format_money(fee) + " RIAL"
				status_timer = 1.5
				passed[vehicle_key] = true
			elif distance > 36.0 and passed.has(vehicle_key):
				passed.erase(vehicle_key)
		toll["passed"] = passed
		tolls[toll_index] = toll

func _draw_missions() -> void:
	var panel := _garage_panel_rect()
	_draw_toolbar_card(panel, Color("#203b4b"), Color("#547386"), 18)
	draw_rect(Rect2(panel.position + Vector2(10.0, 8.0), Vector2(panel.size.x - 20.0, 4.0)), ACCENT, true)
	draw_string(ui_font, panel.position + Vector2(18, 30), "CITY CHALLENGES", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
	draw_string(ui_font, panel.position + Vector2(18, 49), "Complete objectives to grow your transport network", HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 55, 9, MUTED)
	var missions: Array[Dictionary] = simulation.get_missions()
	for index in range(missions.size()):
		var mission: Dictionary = missions[index]
		var y := panel.position.y + 48.0 + index * 62.0
		var row := Rect2(panel.position.x + 14, y, panel.size.x - 28, 54)
		draw_rect(row, Color("#f3f5f2"), true)
		draw_string(ui_font, row.position + Vector2(10, 19), str(mission["title"]), HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 120, 11, INK)
		draw_string(ui_font, row.position + Vector2(10, 38), str(mission["description"]), HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 120, 9, MUTED)
		var status_text := str(mission["progress"]) + " / " + str(mission["target"])
		if str(mission["status"]) == "completed":
			status_text = "CLAIM " + str(mission["reward"])
		elif str(mission["status"]) == "claimed":
			status_text = "CLAIMED"
		draw_string(ui_font, row.position + Vector2(row.size.x - 108, 30), status_text, HORIZONTAL_ALIGNMENT_CENTER, 98, 10, ACCENT if str(mission["status"]) == "completed" else MUTED)
	draw_string(ui_font, panel.position + Vector2(panel.size.x - 32, 30), "X", HORIZONTAL_ALIGNMENT_CENTER, -1, 18, MUTED)

func _handle_header_press(position: Vector2) -> bool:
	var size := get_viewport_rect().size
	var garage_button := Rect2(size.x - 320.0, 80.0, 140.0, 26.0)
	if garage_button.has_point(position):
		garage_open = not garage_open
		toll_panel_open = false
		missions_open = false
		new_station_mode = false
		delete_mode = false
		queue_redraw()
		return true
	var missions_button := Rect2(size.x - 170.0, 80.0, 150.0, 26.0)
	if missions_button.has_point(position):
		missions_open = not missions_open
		toll_panel_open = false
		garage_open = false
		new_station_mode = false
		delete_mode = false
		queue_redraw()
		return true
	return false

func _handle_missions_press(position: Vector2) -> void:
	var panel := _garage_panel_rect()
	if not panel.has_point(position) or (position.x > panel.end.x - 48 and position.y < panel.position.y + 48):
		missions_open = false
		queue_redraw()
		return
	var missions: Array[Dictionary] = simulation.get_missions()
	for index in range(missions.size()):
		var mission: Dictionary = missions[index]
		var row := Rect2(panel.position.x + 14, panel.position.y + 48.0 + index * 62.0, panel.size.x - 28, 54)
		if row.has_point(position) and str(mission["status"]) == "completed":
			simulation.claim_mission(str(mission["id"]))
			queue_redraw()
			return

func _draw_delete_confirmation(size: Vector2) -> void:
	var rect := Rect2(24, size.y - 285, size.x - 48, 62)
	draw_rect(rect, Color("#ffffff"), true)
	draw_string(ui_font, rect.position + Vector2(12, 24), "DELETE " + pending_delete_route + "?", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24, 13, INK)
	draw_string(ui_font, rect.position + Vector2(12, 48), "Tap left side to confirm  /  right side to cancel", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24, 10, MUTED)

func _garage_panel_rect() -> Rect2:
	return Rect2(map_rect.position + Vector2(12, 44), Vector2(map_rect.size.x - 24, map_rect.size.y - 88))

func _input(event: InputEvent) -> void:
	# InputEvent positions are viewport-space. Convert them to this Node2D's
	# canvas coordinates so touch targets match the positions used by _draw().
	if event is InputEventScreenTouch:
		var touch_position: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			_garage_last_drag_y = touch_position.y
			_handle_press(touch_position)
		else:
			_finish_route(touch_position)
	elif event is InputEventScreenDrag:
		var drag_position: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if garage_open and _garage_panel_rect().has_point(drag_position):
			var drag_distance: float = drag_position.y - _garage_last_drag_y
			if absf(drag_distance) >= 24.0 and _garage_scroll_section != "":
				_scroll_garage(_garage_scroll_section, 1 if drag_distance < 0 else -1)
				_garage_last_drag_y = drag_position.y
		else:
			if station_press_active and drag_position.distance_to(station_press_position) > 12.0:
				_begin_station_route_draw()
			_update_route_drawing(drag_position)
	elif event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var wheel_position: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if garage_open and _garage_panel_rect().has_point(wheel_position):
			_scroll_garage(_garage_scroll_section_at(wheel_position), -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_position: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			_handle_press(mouse_position)
		else:
			_finish_route(mouse_position)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var motion_position: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if station_press_active and motion_position.distance_to(station_press_position) > 12.0:
			_begin_station_route_draw()
		_update_route_drawing(motion_position)

func _handle_press(position: Vector2) -> void:
	# Let the native GUI Button receive this touch; do not also treat it as a map tap.
	if _build_button_hit_rect().has_point(position):
		return
	if pending_delete_route != "":
		var confirm_rect := Rect2(24, get_viewport_rect().size.y - 285, (get_viewport_rect().size.x - 48) * 0.5, 62)
		if confirm_rect.has_point(position):
			simulation.delete_route(pending_delete_route)
			status_message = "Route deleted. Vehicles returned to garage."
			status_timer = 3.0
			if selected_route_id == pending_delete_route:
				selected_route_id = ""
			pending_delete_route = ""
			queue_redraw()
			return
		pending_delete_route = ""
		queue_redraw()
		return
	if _handle_header_press(position):
		return
	if station_panel_open:
		_handle_station_panel_press(position)
		return
	if route_picker_open:
		_handle_route_picker_press(position)
		return
	if toll_panel_open:
		_handle_toll_panel_press(position)
		return
	if tools_menu_open:
		_handle_build_menu_press(position)
		return
	if missions_open:
		_handle_missions_press(position)
		return
	if garage_open:
		_garage_scroll_section = _garage_scroll_section_at(position)
		_handle_garage_press(position)
		return
	if not map_rect.has_point(position):
		return
	if toll_build_mode:
		_place_toll_on_route(position)
		return
	if new_station_mode:
		_create_station_at(position)
		return
	if delete_mode:
		pending_delete_route = _find_route_at(position)
		return
	var station_id := _find_station_at(position)
	if station_id != "":
		station_press_candidate = station_id
		station_press_position = position
		station_press_elapsed = 0.0
		station_press_active = true
		selected_station = station_id
		queue_redraw()
		return
	selected_route_id = _find_route_at(position)
	if selected_route_id != "":
		var route: Dictionary = simulation.network.routes[selected_route_id]
		selected_mode = str(route.get("mode", selected_mode))
		queue_redraw()

func _handle_toolbar_press(position: Vector2) -> bool:
	var size := get_viewport_rect().size
	var build_center := Vector2(size.x - 62.0, size.y - 64.0)
	# Use a generous rectangular touch target, including the BUILD caption.
	var build_hit_rect := Rect2(Vector2(size.x - 156.0, 112.0), Vector2(156.0, 144.0))
	if build_hit_rect.has_point(position):
		tools_menu_open = not tools_menu_open
		status_message = "Build menu opened." if tools_menu_open else "Build menu closed."
		status_timer = 2.0
		route_picker_open = false
		toll_panel_open = false
		garage_open = false
		missions_open = false
		station_panel_open = false
		new_station_mode = false
		delete_mode = false
		queue_redraw()
		return true
	return false

func _handle_garage_press(position: Vector2) -> void:
	var panel := _garage_panel_rect()
	if not panel.has_point(position) or (position.x > panel.end.x - 48 and position.y < panel.position.y + 48):
		garage_open = false
		queue_redraw()
		return
	var buy_rect := Rect2(panel.position + Vector2(18, 48), Vector2(panel.size.x - 36, 44))
	if buy_rect.has_point(position):
		var new_vehicle: String = simulation.purchase_vehicle(selected_mode)
		if new_vehicle != "":
			garage_selected_vehicle = new_vehicle
			garage_selected_station = ""
			garage_selected_route = ""
			garage_vehicle_scroll = 0
			garage_station_scroll = 0
			garage_route_scroll = 0
			status_message = "Vehicle purchased and stored in garage."
			status_timer = 3.0
		else:
			status_message = "Not enough city funds."
			status_timer = 3.0
		queue_redraw()
		return
	var free_vehicles: Array[Dictionary] = simulation.get_garage_inventory(selected_mode)
	var free_y := panel.position.y + 135.0
	for visible_index in range(3):
		var index := garage_vehicle_scroll + visible_index
		if index >= free_vehicles.size():
			break
		var rect := Rect2(panel.position.x + 18, free_y + visible_index * 34.0, panel.size.x - 36, 29)
		if rect.has_point(position):
			garage_selected_vehicle = str(free_vehicles[index].get("id", ""))
			garage_selected_station = ""
			garage_selected_route = ""
			queue_redraw()
			return
	var routes_y := panel.position.y + 260.0
	if garage_selected_vehicle != "":
		var station_ids: Array = station_points.keys()
		var station_gap := 5.0
		var station_w := (panel.size.x - 36.0 - station_gap * maxf(0.0, float(mini(station_ids.size(), 5) - 1))) / float(maxi(1, mini(station_ids.size(), 5)))
		for visible_index in range(5):
			var index := garage_station_scroll + visible_index
			if index >= station_ids.size():
				break
			var station_id: String = str(station_ids[index])
			var rect := Rect2(panel.position.x + 18 + visible_index * (station_w + station_gap), routes_y + 10, station_w, 31)
			if rect.has_point(position):
				garage_selected_station = station_id
				garage_selected_route = ""
				queue_redraw()
				return
		routes_y += 52.0
	var route_ids: Array[String] = _get_garage_route_ids()
	for visible_index in range(3):
		var index := garage_route_scroll + visible_index
		if index >= route_ids.size():
			break
		var rect := Rect2(panel.position.x + 18, routes_y + 12 + visible_index * 34.0, panel.size.x - 36, 29)
		if rect.has_point(position):
			var route_id: String = route_ids[index]
			if garage_selected_vehicle != "":
				if simulation.assign_vehicle(garage_selected_vehicle, route_id, garage_selected_station):
					garage_selected_vehicle = ""
					garage_selected_station = ""
					garage_selected_route = route_id
			else:
				garage_selected_route = route_id
			queue_redraw()
			return
	if garage_selected_route != "" and simulation.network.routes.has(garage_selected_route):
		var assigned: Array[Dictionary] = simulation.get_route_fleet(garage_selected_route)
		var active_y := panel.position.y + panel.size.y - 78.0
		if not assigned.is_empty():
			var rect := Rect2(panel.position.x + 18, active_y + 10, panel.size.x - 36, 27)
			if rect.has_point(position):
				simulation.return_vehicle(str(assigned[0].get("id", "")))
				queue_redraw()
				return

func _create_station_at(position: Vector2) -> void:
	if simulation.money < 500:
		return
	for station_id in station_points:
		if station_points[station_id].distance_to(position) < 70.0:
			return
	var index: int = simulation.stations.size() + 1
	var station_id := "station_" + str(index)
	if simulation.register_station(station_id, position, 20):
		simulation.money -= 500
		station_points[station_id] = position
		selected_station = station_id
		status_message = "New multipurpose station built."
	else:
		status_message = "Station could not be placed."
	status_timer = 3.0
	new_station_mode = false
	queue_redraw()

func _find_station_at(position: Vector2) -> String:
	for station_id in station_points:
		if station_points[station_id].distance_to(position) <= 52.0:
			return str(station_id)
	return ""

func _find_route_at(position: Vector2) -> String:
	for route_id in simulation.network.routes:
		var points: PackedVector2Array = simulation.network.routes[route_id].get("points", PackedVector2Array())
		for index in range(points.size() - 1):
			if _distance_to_segment(position, points[index], points[index + 1]) <= ROUTE_LINE_WIDTH * 0.5 + 5.0:
				return str(route_id)
	return ""

func _distance_to_segment(point: Vector2, start: Vector2, finish: Vector2) -> float:
	var segment := finish - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * t)

func _begin_station_route_draw() -> void:
	if station_press_candidate == "" or not station_points.has(station_press_candidate):
		return
	station_press_active = false
	drawing_route = true
	drawing_start_station = station_press_candidate
	drawing_points = PackedVector2Array([station_points[drawing_start_station]])
	station_panel_open = false
	queue_redraw()

func _update_route_drawing(position: Vector2) -> void:
	if not drawing_route or not map_rect.has_point(position):
		return
	if drawing_points.is_empty() or drawing_points[drawing_points.size() - 1].distance_to(position) >= 8.0:
		drawing_points.append(position)
	queue_redraw()

func _finish_route(position: Vector2) -> void:
	if not drawing_route:
		if station_press_active and station_press_candidate != "":
			station_panel_open = true
			selected_station = station_press_candidate
		station_press_active = false
		station_press_candidate = ""
		station_press_elapsed = 0.0
		queue_redraw()
		return
	drawing_route = false
	var destination_station := _find_station_at(position)
	if destination_station != "" and destination_station != drawing_start_station:
		if drawing_points.is_empty() or drawing_points[drawing_points.size() - 1].distance_to(station_points[destination_station]) > 1.0:
			drawing_points.append(station_points[destination_station])
		var route_id: String = simulation.create_route(selected_mode, drawing_start_station, destination_station, drawing_points, route_level)
		if route_id != "":
			selected_route_id = route_id
			status_message = "Created route " + route_id
		else:
			selected_route_id = ""
			status_message = simulation.last_route_error
		status_timer = 3.0
	drawing_start_station = ""
	drawing_points = PackedVector2Array()
	queue_redraw()

func _format_money(value: int) -> String:
	var raw := str(value)
	var result := ""
	for i in range(raw.length()):
		if i > 0 and (raw.length() - i) % 3 == 0:
			result += ","
		result += raw[i]
	return result
