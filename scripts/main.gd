extends Node2D

const STARTING_MONEY := 5000
const MAP_BG := Color("#e8eee8")
const BLOCK_COLOR := Color("#d3ddd2")
const BLOCK_EDGE := Color("#bdcbbb")
const ROAD_COLOR := Color("#f8f8f2")
const ROAD_EDGE := Color("#c4cec4")
const INK := Color("#24343a")
const MUTED := Color("#71817d")
const ACCENT := Color("#e2a84d")
const STATION_BLUE := Color("#3d8190")

var money: int = STARTING_MONEY
var map_rect := Rect2()
var station_points: Array[Vector2] = []
var selected_station := -1
var ui_font: Font

func _ready() -> void:
	ui_font = ThemeDB.fallback_font
	get_viewport().size_changed.connect(_on_viewport_resized)
	_update_layout()
	queue_redraw()

func _on_viewport_resized() -> void:
	_update_layout()
	queue_redraw()

func _update_layout() -> void:
	var size := get_viewport_rect().size
	var top := size.y * 0.19
	var bottom := size.y * 0.19
	map_rect = Rect2(18.0, top, size.x - 36.0, size.y - top - bottom)
	station_points.clear()
	station_points.append(map_rect.position + Vector2(map_rect.size.x * 0.19, map_rect.size.y * 0.53))
	station_points.append(map_rect.position + Vector2(map_rect.size.x * 0.81, map_rect.size.y * 0.53))

func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f4f6f1"))
	_draw_header(size)
	_draw_city_map()
	_draw_footer(size)

func _draw_header(size: Vector2) -> void:
	draw_string(ui_font, Vector2(24, 48), "CITY TRANSIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, INK)
	draw_string(ui_font, Vector2(24, 78), "A fresh city. A new beginning.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
	var panel := Rect2(size.x - 190, 22, 166, 62)
	draw_rect(panel, Color.WHITE, true, 12)
	draw_string(ui_font, panel.position + Vector2(14, 23), "STARTING CASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
	draw_string(ui_font, panel.position + Vector2(14, 49), _format_money(money) + " RIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)

func _draw_city_map() -> void:
	draw_rect(map_rect, MAP_BG, true, 18)
	_draw_blocks()
	_draw_streets()
	for i in range(station_points.size()):
		_draw_station(i, station_points[i])
	draw_string(ui_font, Vector2(map_rect.position.x + 18, map_rect.position.y + 30), "YOUR CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MUTED)

func _draw_blocks() -> void:
	var cols := 5
	var rows := 7
	var cell_w := map_rect.size.x / float(cols)
	var cell_h := map_rect.size.y / float(rows)
	for y in range(rows):
		for x in range(cols):
			var inset := Vector2(8, 8)
			var rect := Rect2(map_rect.position + Vector2(x * cell_w, y * cell_h) + inset, Vector2(cell_w, cell_h) - inset * 2)
			if rect.size.x > 12 and rect.size.y > 12:
				draw_rect(rect, BLOCK_COLOR, true, 7)
				draw_rect(rect, BLOCK_EDGE, false, 7, 1.0)
				var inner := rect.grow(-8)
				if inner.size.x > 8 and inner.size.y > 8:
					draw_rect(Rect2(inner.position, Vector2(inner.size.x * 0.42, 3)), Color("#b7c8b7"), true)

func _draw_streets() -> void:
	var road_w := maxf(13.0, map_rect.size.x * 0.025)
	var y_mid := map_rect.position.y + map_rect.size.y * 0.53
	var main_road := Rect2(map_rect.position.x + 5, y_mid - road_w * 0.5, map_rect.size.x - 10, road_w)
	draw_rect(main_road, ROAD_EDGE, true, road_w * 0.5)
	draw_rect(main_road.grow(-1.5), ROAD_COLOR, true, road_w * 0.5)
	for i in range(1, 5):
		var x := map_rect.position.x + map_rect.size.x * float(i) / 5.0
		var cross := Rect2(x - road_w * 0.36, map_rect.position.y + 8, road_w * 0.72, map_rect.size.y - 16)
		draw_rect(cross, ROAD_EDGE, true, road_w * 0.35)
		draw_rect(cross.grow(-1.5), ROAD_COLOR, true, road_w * 0.35)
	for i in range(1, 13):
		var x := map_rect.position.x + map_rect.size.x * float(i) / 13.0
		draw_line(Vector2(x, y_mid), Vector2(x + 5, y_mid), Color("#d7b76c"), 1.5)

func _draw_station(index: int, point: Vector2) -> void:
	draw_circle(point, 19, Color("#ffffff"))
	draw_circle(point, 15, ACCENT if selected_station == index else STATION_BLUE)
	draw_circle(point, 5, Color.WHITE)
	var label := "STATION 1" if index == 0 else "STATION 2"
	var label_size := Vector2(104, 30)
	var label_rect := Rect2(point + Vector2(-label_size.x * 0.5, 27), label_size)
	draw_rect(label_rect, Color("#ffffff"), true, 8)
	draw_string(ui_font, label_rect.position + Vector2(8, 20), label, HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x - 16, 11, INK)

func _draw_footer(size: Vector2) -> void:
	var y := size.y - 72
	draw_string(ui_font, Vector2(24, y), "2 STARTER STATIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	draw_string(ui_font, Vector2(24, y + 23), "Your new map is ready.", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MUTED)

func _format_money(value: int) -> String:
	var raw := str(value)
	var result := ""
	for i in range(raw.length()):
		if i > 0 and (raw.length() - i) % 3 == 0:
			result += ","
		result += raw[i]
	return result

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_select_station(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_station(event.position)

func _select_station(position: Vector2) -> void:
	selected_station = -1
	for i in range(station_points.size()):
		if station_points[i].distance_to(position) <= 34.0:
			selected_station = i
			break
	queue_redraw()
