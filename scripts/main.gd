func _draw_streets() -> void:
	var road_w := maxf(18.0, map_rect.size.x * 0.032)
	var y_mid := map_rect.position.y + map_rect.size.y * 0.53
	var avenue := Rect2(map_rect.position.x + 3.0, y_mid - road_w * 0.5, map_rect.size.x - 6.0, road_w)
	# Soft sidewalks frame the asphalt and make the road hierarchy readable.
	var sidewalk_color := Color("#d8e2df")
	var asphalt_color := Color("#cbd7d8")
	draw_rect(avenue.grow(5.0), sidewalk_color, true)
	draw_rect(avenue, asphalt_color, true)
	draw_rect(avenue.grow(-2.0), Color("#d4dfe0"), true)
	# Narrow landscaped verge along the avenue edges.
	for side in [-1.0, 1.0]:
		var verge_y := y_mid + side * (road_w * 0.5 + 2.5)
		for i in range(8):
			var px := map_rect.position.x + map_rect.size.x * (float(i) + 0.5) / 8.0
			_draw_tree(Vector2(px, verge_y), 3.0)
	# Cross streets connect the full city grid, with sidewalks and subtle asphalt.
	var cross_centers: Array[float] = []
	for i in range(1, 4):
		var x := map_rect.position.x + map_rect.size.x * float(i) / 4.0
		cross_centers.append(x)
		var cross_w := road_w * 0.78
		var cross := Rect2(x - cross_w * 0.5, map_rect.position.y + 5.0, cross_w, map_rect.size.y - 10.0)
		draw_rect(cross.grow(4.0), sidewalk_color, true)
		draw_rect(cross, asphalt_color, true)
		draw_rect(cross.grow(-2.0), Color("#d4dfe0"), true)
		# Dashed center line on each cross street.
		for dash in range(1, 9):
			var py := map_rect.position.y + map_rect.size.y * float(dash) / 9.0
			draw_line(Vector2(x, py), Vector2(x, py + 7.0), Color("#f5f0dc"), 1.2)
	# Avenue lane divider, broken at intersections for a believable junction.
	for dash in range(1, 16):
		var px := map_rect.position.x + map_rect.size.x * float(dash) / 16.0
		var blocked := false
		for cross_x in cross_centers:
			if absf(px - cross_x) < road_w * 0.72:
				blocked = true
				break
		if not blocked:
			draw_line(Vector2(px, y_mid), Vector2(px + 8.0, y_mid), Color("#f4edda"), 1.4)
	# Zebra crossings and corner curb markers at each junction.
	for cross_x in cross_centers:
		for side in [-1.0, 1.0]:
			var crossing_y := y_mid + side * (road_w * 0.5 + 2.0)
			for stripe in range(4):
				var stripe_x := cross_x - 12.0 + float(stripe) * 8.0
				draw_rect(Rect2(stripe_x, crossing_y - 3.0, 4.0, 6.0), Color("#f8faf6"), true)
		# Small rounded-looking corner islands add visual polish to intersections.
		draw_circle(Vector2(cross_x, y_mid), 3.0, Color("#b7c8c8"))
