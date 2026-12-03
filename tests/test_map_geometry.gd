extends SceneTree

func _initialize():
 call_deferred("_run")

func _run():
 var file=FileAccess.open("res://data/provinces.json",FileAccess.READ)
 assert(file!=null,"province geometry file is missing")
 var parsed=JSON.parse_string(file.get_as_text())
 assert(parsed is Array and parsed.size()==31,"expected 31 province records")
 var ring_count=0
 var failed=[]
 for province in parsed:
  assert(province.has("rings") and province.rings is Array,"province has no rings: "+str(province.get("english","?")))
  for ring in province.rings:
   ring_count+=1
   if ring.size()<4:
    failed.append(str(province.english)+": ring has fewer than 4 closed coordinates")
    continue
   if ring[0] != ring[ring.size()-1]:
    failed.append(str(province.english)+": ring is not closed")
    continue
   var polygon=PackedVector2Array()
   for coordinate in ring:
    if coordinate is Array and coordinate.size()>=2:
     polygon.append(Vector2(float(coordinate[0]),float(coordinate[1])))
    else:
     failed.append(str(province.english)+": malformed coordinate")
     break
   if polygon.size()<4:
    continue
   polygon.remove_at(polygon.size()-1)
   var area=0.0
   for i in range(polygon.size()):
    var a=polygon[i]-polygon[0]
    var b=polygon[(i+1)%polygon.size()]-polygon[0]
    area+=a.x*b.y-b.x*a.y
   if absf(area)<0.000000000001:
    failed.append(str(province.english)+": zero-area ring")
    continue
   var min_point=polygon[0]
   var max_point=polygon[0]
   for point in polygon:
    min_point=min_point.min(point)
    max_point=max_point.max(point)
   var extent=max(max_point.x-min_point.x,max_point.y-min_point.y)
   var triangulation_input=PackedVector2Array()
   var triangulation_scale=1000.0/max(extent,0.0000001)
   for point in polygon:
    triangulation_input.append((point-min_point)*triangulation_scale)
   var triangles=Geometry2D.triangulate_polygon(triangulation_input)
   if triangles.size()<3 or triangles.size()%3!=0:
    failed.append(str(province.english)+": triangulation failed ("+str(polygon.size())+" vertices)")
 if not failed.is_empty():
  for issue in failed:
   push_error(issue)
  push_error("province map geometry has "+str(failed.size())+" invalid rings")
  quit(1)
  return
 print("PROVINCE_MAP_GEOMETRY_OK: "+str(parsed.size())+" provinces, "+str(ring_count)+" rings")
 quit(0)
