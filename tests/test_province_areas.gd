extends SceneTree

func _initialize():
 call_deferred("_run")

func _run():
 var packed=load("res://scenes/Main.tscn") as PackedScene
 assert(packed!=null,"Main scene could not be loaded")
 var main=packed.instantiate()
 root.add_child(main)
 await process_frame
 assert(main.province_hit_areas.size()==31,"expected one Area2D for each of the 31 provinces; got "+str(main.province_hit_areas.size()))
 for province_name in main.province_hit_areas:
  var area:Area2D=main.province_hit_areas[province_name]
  assert(area.input_pickable,"province Area2D is not input-pickable: "+str(province_name))
  var collision_count=0
  for child in area.get_children():
   if child is CollisionPolygon2D and child.polygon.size()>=3:
    collision_count+=1
  assert(collision_count>0,"province has no collision polygons: "+str(province_name))
 # Every city marker must remain inside its declared province, with enough
 # clearance for the reduced station icon to stay away from province borders.
 main._ensure_city_base_points()
 for city_index in range(main.city_defs.size()):
  var city=main.city_defs[city_index]
  var target_name=main._normalize_province_name(str(city.province))
  var city_point:Vector2=main._base_city_point(city_index)
  var found_inside=false
  var best_edge_distance=INF
  for province in main.provinces:
   if main._normalize_province_name(str(province.name))!=target_name:
    continue
   for ring in province.rings:
    var polygon=PackedVector2Array()
    for geo_point in ring:
     polygon.append(main._base_map_xy(geo_point.x,geo_point.y))
    if polygon.size()<3 or not Geometry2D.is_point_in_polygon(city_point,polygon):
     continue
    found_inside=true
    for edge_index in range(polygon.size()):
     var a=polygon[edge_index]
     var b=polygon[(edge_index+1)%polygon.size()]
     var ab=b-a
     var t=clampf((city_point-a).dot(ab)/max(0.000001,ab.length_squared()),0.0,1.0)
     best_edge_distance=min(best_edge_distance,city_point.distance_to(a+ab*t))
  assert(found_inside,"city station escaped its own province: "+str(city.n))
  assert(best_edge_distance>=7.0*main.scale_factor,"city station marker too close to province border: "+str(city.n)+" distance="+str(best_edge_distance))
 var original_center=main.map_rect.get_center()
 main.map_zoom=2.0
 main.map_pan=Vector2(17.0,-11.0)
 main._sync_province_hit_transform()
 assert(main.province_hit_root.position.is_equal_approx(original_center+main.map_pan),"province hit areas did not follow map pan")
 assert(main.province_hit_root.scale.is_equal_approx(Vector2.ONE*main.map_zoom),"province hit areas did not follow map zoom")
 print("PROVINCE_AREA2D_TEST_OK: 31 independent clickable province areas, collision polygons, zoom and pan sync")
 main.queue_free()
 await process_frame
 quit(0)
