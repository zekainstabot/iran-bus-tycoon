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
