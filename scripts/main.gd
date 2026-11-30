extends Node2D

const BG := Color("#101820")
const PANEL := Color("#1b2a34")
const PROVINCE := Color("#283b43")
const BORDER := Color("#71858b")
const ROAD := Color("#e0c58b")
const ROAD_PREVIEW := Color("#62d49a")
const ROAD_BAD := Color("#ef5555")
const STATION := Color("#f0bd55")
const CITY := Color("#e9edf0")
const TEXT := Color("#f4f4ef")
const MUTED := Color("#aab8bd")

var places := [
    {"name":"تبریز", "p":Vector2(0.52,0.31), "size":"large", "slots":[Vector2(-24,-8),Vector2(0,0),Vector2(24,8)]},
    {"name":"مرند", "p":Vector2(0.31,0.22), "size":"large", "slots":[Vector2(-10,0),Vector2(10,0)]},
    {"name":"اهر", "p":Vector2(0.73,0.20), "size":"medium", "slots":[Vector2(0,0)]},
    {"name":"شبستر", "p":Vector2(0.34,0.34), "size":"medium", "slots":[Vector2(0,0)]},
    {"name":"سراب", "p":Vector2(0.72,0.42), "size":"medium", "slots":[Vector2(0,0)]},
    {"name":"میانه", "p":Vector2(0.77,0.66), "size":"large", "slots":[Vector2(-10,0),Vector2(10,0)]},
    {"name":"بناب", "p":Vector2(0.37,0.68), "size":"medium", "slots":[Vector2(0,0)]},
    {"name":"مراغه", "p":Vector2(0.46,0.57), "size":"large", "slots":[Vector2(-10,0),Vector2(10,0)]},
    {"name":"عجب‌شیر", "p":Vector2(0.57,0.68), "size":"small", "slots":[Vector2(0,0)]},
    {"name":"اسکو", "p":Vector2(0.55,0.39), "size":"medium", "slots":[Vector2(0,0)]},
]

var stations: Dictionary = {}
var roads: Array[Dictionary] = []
var money := 5000
var station_cost := 1000
var drag_from := ""
var drag_to := Vector2.ZERO
var drag_active := false
var ui_font: Font
var scale_factor := 1.0
var map_rect := Rect2()

func _ready() -> void:
    ui_font = ThemeDB.fallback_font
    _update_layout()
    queue_redraw()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_SIZE_CHANGED:
        _update_layout()
        queue_redraw()

func _update_layout() -> void:
    var s := get_viewport_rect().size
    scale_factor = min(s.x / 1080.0, s.y / 1920.0)
    map_rect = Rect2(Vector2(s.x * 0.06, s.y * 0.15), Vector2(s.x * 0.88, s.y * 0.70))

func _point(place_index: int, slot_index: int = 0) -> Vector2:
    var p: Vector2 = places[place_index]["p"]
    var offset: Vector2 = places[place_index]["slots"][slot_index]
    return map_rect.position + Vector2(p.x * map_rect.size.x, p.y * map_rect.size.y) + offset * scale_factor

func _station_key(pi: int, si: int) -> String:
    return "%d:%d" % [pi, si]

func _draw() -> void:
    var s := get_viewport_rect().size
    draw_rect(Rect2(Vector2.ZERO, s), BG)
    _draw_header(s)
    _draw_province()
    _draw_roads()
    _draw_cities()
    _draw_footer(s)
    if drag_active:
        var start := _position_for_key(drag_from)
        var can_pay := _road_cost(start, drag_to) <= money
        var color := ROAD_PREVIEW if can_pay else ROAD_BAD
        draw_line(start, drag_to, color, 8.0 * scale_factor, true)
        draw_circle(drag_to, 10.0 * scale_factor, color)

func _draw_header(s: Vector2) -> void:
    draw_string(ui_font, Vector2(s.x*0.07, s.y*0.065), "IRAN BUS TYCOON", HORIZONTAL_ALIGNMENT_LEFT, -1, 34*scale_factor, TEXT)
    draw_string(ui_font, Vector2(s.x*0.07, s.y*0.105), "شرکت اتوبوس‌رانی بین‌شهری", HORIZONTAL_ALIGNMENT_LEFT, -1, 22*scale_factor, MUTED)
    draw_rect(Rect2(s.x*0.67,s.y*0.035,s.x*0.26,s.y*0.075), PANEL)
    draw_string(ui_font, Vector2(s.x*0.70,s.y*0.083), "%s تومان" % _format_money(money), HORIZONTAL_ALIGNMENT_LEFT, -1, 24*scale_factor, STATION)
    draw_string(ui_font, Vector2(s.x*0.07,s.y*0.145), "استان آذربایجان شرقی", HORIZONTAL_ALIGNMENT_LEFT, -1, 25*scale_factor, TEXT)

func _draw_province() -> void:
    var pts := PackedVector2Array([
        Vector2(0.08,0.18),Vector2(0.22,0.06),Vector2(0.42,0.02),Vector2(0.59,0.07),
        Vector2(0.77,0.02),Vector2(0.94,0.17),Vector2(0.88,0.36),Vector2(0.96,0.53),
        Vector2(0.82,0.76),Vector2(0.64,0.91),Vector2(0.43,0.88),Vector2(0.25,0.96),
        Vector2(0.08,0.78),Vector2(0.02,0.53)
    ])
    var world := PackedVector2Array()
    for p in pts:
        world.append(map_rect.position + Vector2(p.x*map_rect.size.x,p.y*map_rect.size.y))
    draw_colored_polygon(world, PROVINCE)
    for i in range(world.size()):
        draw_line(world[i], world[(i+1)%world.size()], BORDER, 3.0*scale_factor, true)
    draw_string(ui_font, map_rect.position + Vector2(0, -14*scale_factor), "نقشه آزمایشی استان", HORIZONTAL_ALIGNMENT_LEFT, -1, 17*scale_factor, MUTED)

func _draw_roads() -> void:
    for r in roads:
        var a := _position_for_key(r["a"])
        var b := _position_for_key(r["b"])
        draw_line(a, b, Color("#6d6251"), 13.0*scale_factor, true)
        draw_line(a, b, ROAD, 7.0*scale_factor, true)

func _draw_cities() -> void:
    for pi in range(places.size()):
        var place: Dictionary = places[pi]
        for si in range(place["slots"].size()):
            var key := _station_key(pi, si)
            var p := _point(pi, si)
            if stations.has(key):
                draw_circle(p, 17.0*scale_factor, STATION)
                draw_circle(p, 8.0*scale_factor, Color("#493719"))
            else:
                draw_circle(p, 12.0*scale_factor, CITY)
                draw_arc(p, 17.0*scale_factor, 0, TAU, 32, BORDER, 2.0*scale_factor, true)
        draw_string(ui_font, _point(pi, 0) + Vector2(14,-18)*scale_factor, str(place["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20*scale_factor, TEXT)

func _draw_footer(s: Vector2) -> void:
    var y := s.y*0.88
    draw_rect(Rect2(s.x*0.06,y,s.x*0.88,s.y*0.075), PANEL)
    draw_string(ui_font, Vector2(s.x*0.10,y+s.y*0.046), "برای ساخت ایستگاه، نقطه شهر را لمس کن؛ برای جاده، بین دو ایستگاه ساخته‌شده بکش.", HORIZONTAL_ALIGNMENT_LEFT, s.x*0.80, 18*scale_factor, TEXT)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed: _touch_start(event.position)
        else: _touch_end(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed: _touch_start(event.position)
        else: _touch_end(event.position)
    elif event is InputEventScreenDrag:
        _touch_move(event.position)
    elif event is InputEventMouseMotion and drag_active:
        _touch_move(event.position)

func _touch_start(pos: Vector2) -> void:
    var hit := _nearest_node(pos, 27.0*scale_factor)
    if hit == "":
        return
    if not stations.has(hit):
        if money >= station_cost:
            money -= station_cost
            stations[hit] = true
            queue_redraw()
        return
    drag_from = hit
    drag_to = pos
    drag_active = true
    queue_redraw()

func _touch_move(pos: Vector2) -> void:
    if not drag_active:
        return
    drag_to = pos
    queue_redraw()

func _touch_end(pos: Vector2) -> void:
    if not drag_active:
        return
    var target := _nearest_node(pos, 30.0*scale_factor)
    if target != "" and target != drag_from and stations.has(target):
        var a := _position_for_key(drag_from)
        var b := _position_for_key(target)
        var cost := _road_cost(a,b)
        if cost <= money and not _road_exists(drag_from,target):
            money -= cost
            roads.append({"a":drag_from,"b":target})
    drag_active = false
    drag_from = ""
    queue_redraw()

func _nearest_node(pos: Vector2, radius: float) -> String:
    var best := ""
    var best_d := radius
    for pi in range(places.size()):
        for si in range(places[pi]["slots"].size()):
            var key := _station_key(pi,si)
            var d := pos.distance_to(_point(pi,si))
            if d < best_d:
                best_d = d
                best = key
    return best

func _position_for_key(key: String) -> Vector2:
    var parts := key.split(":")
    return _point(int(parts[0]),int(parts[1]))

func _road_cost(a: Vector2, b: Vector2) -> int:
    return max(250, int(a.distance_to(b) / scale_factor * 1.4))

func _road_exists(a: String, b: String) -> bool:
    for r in roads:
        if (r["a"] == a and r["b"] == b) or (r["a"] == b and r["b"] == a):
            return true
    return false

func _format_money(value: int) -> String:
    var raw := str(value)
    var out := ""
    for i in range(raw.length()):
        if i > 0 and (raw.length()-i) % 3 == 0:
            out += ","
        out += raw[i]
    return out
