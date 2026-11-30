extends Node2D
const BG=Color("#101820");const PANEL=Color("#1b2a34");const PROVINCE=Color("#283b43");const BORDER=Color("#71858b");const ROAD=Color("#e0c58b");const PREVIEW=Color("#62d49a");const BAD=Color("#ef5555");const STATION=Color("#f0bd55");const CITY=Color("#e9edf0");const TEXT=Color("#f4f4ef");const MUTED=Color("#aab8bd")
var cities=[
{"n":"تبریز","p":Vector2(.47,.22),"slots":3,"province":"east"},{"n":"مرند","p":Vector2(.39,.17),"slots":2,"province":"east"},{"n":"اهر","p":Vector2(.55,.17),"slots":2,"province":"east"},{"n":"شبستر","p":Vector2(.39,.24),"slots":2,"province":"east"},{"n":"سراب","p":Vector2(.55,.28),"slots":2,"province":"east"},{"n":"میانه","p":Vector2(.57,.36),"slots":2,"province":"east"},{"n":"بناب","p":Vector2(.43,.36),"slots":2,"province":"east"},{"n":"مراغه","p":Vector2(.46,.31),"slots":3,"province":"east"},{"n":"عجب‌شیر","p":Vector2(.50,.36),"slots":1,"province":"east"},{"n":"اسکو","p":Vector2(.48,.27),"slots":2,"province":"east"},{"n":"اردبیل","p":Vector2(.57,.13),"slots":3,"province":"locked"},{"n":"زنجان","p":Vector2(.39,.39),"slots":3,"province":"locked"},{"n":"تهران","p":Vector2(.49,.53),"slots":5,"province":"locked"},{"n":"قزوین","p":Vector2(.43,.48),"slots":3,"province":"locked"},{"n":"اصفهان","p":Vector2(.55,.64),"slots":4,"province":"locked"},{"n":"شیراز","p":Vector2(.48,.78),"slots":4,"province":"locked"},{"n":"مشهد","p":Vector2(.78,.40),"slots":5,"province":"locked"},{"n":"کرمان","p":Vector2(.67,.75),"slots":3,"province":"locked"},{"n":"اهواز","p":Vector2(.34,.66),"slots":4,"province":"locked"},{"n":"کرمانشاه","p":Vector2(.28,.50),"slots":3,"province":"locked"},{"n":"رشت","p":Vector2(.40,.43),"slots":3,"province":"locked"},{"n":"ساری","p":Vector2(.59,.47),"slots":3,"province":"locked"},{"n":"بندرعباس","p":Vector2(.69,.88),"slots":3,"province":"locked"},{"n":"یزد","p":Vector2(.64,.62),"slots":3,"province":"locked"},{"n":"بوشهر","p":Vector2(.43,.77),"slots":2,"province":"locked"},{"n":"ایلام","p":Vector2(.26,.61),"slots":2,"province":"locked"},{"n":"سنندج","p":Vector2(.31,.44),"slots":3,"province":"locked"},{"n":"ارومیه","p":Vector2(.30,.25),"slots":3,"province":"locked"},{"n":"همدان","p":Vector2(.37,.52),"slots":3,"province":"locked"},{"n":"گرگان","p":Vector2(.65,.43),"slots":2,"province":"locked"},{"n":"خرم‌آباد","p":Vector2(.36,.60),"slots":2,"province":"locked"},{"n":"نیشابور","p":Vector2(.73,.43),"slots":2,"province":"locked"},{"n":"کاشان","p":Vector2(.56,.57),"slots":2,"province":"locked"},{"n":"قم","p":Vector2(.48,.57),"slots":2,"province":"locked"},{"n":"شهرکرد","p":Vector2(.48,.66),"slots":2,"province":"locked"},{"n":"جاسک","p":Vector2(.79,.91),"slots":1,"province":"locked"},{"n":"آمل","p":Vector2(.61,.48),"slots":2,"province":"locked"}]
var stations={};var roads:Array[Dictionary]=[];var money=5000;var station_cost=1000;var drag_from="";var drag_to=Vector2.ZERO;var drag_active=false;var ui_font:Font;var scale_factor=1.0;var map_rect=Rect2()
func _ready():ui_font=ThemeDB.fallback_font;_update_layout();queue_redraw()
func _notification(what):if what==NOTIFICATION_WM_SIZE_CHANGED:_update_layout();queue_redraw()
func _update_layout():
 var s=get_viewport_rect().size;scale_factor=min(s.x/1080.0,s.y/1920.0);map_rect=Rect2(Vector2(s.x*.05,s.y*.15),Vector2(s.x*.90,s.y*.72))
func _key(ci,si):return "%d:%d"%(ci,si)
func _point(ci,si=0):
 var c=cities[ci];var base=map_rect.position+Vector2(c.p.x*map_rect.size.x,c.p.y*map_rect.size.y);var offsets=[Vector2(-16,-9),Vector2(0,0),Vector2(16,9),Vector2(-9,17),Vector2(9,-17),Vector2(0,24)];return base+offsets[si%offsets.size()]*scale_factor
func _draw():
 var s=get_viewport_rect().size;draw_rect(Rect2(Vector2.ZERO,s),BG);_header(s);_shape();_roads_draw();_nodes();_footer(s)
 if drag_active:
  var a=_pos_key(drag_from);var col=PREVIEW if _road_cost(a,drag_to)<=money else BAD;draw_line(a,drag_to,col,7*scale_factor,true);draw_circle(drag_to,9*scale_factor,col)
func _header(s):
 draw_string(ui_font,Vector2(s.x*.07,s.y*.065),"IRAN BUS TYCOON",HORIZONTAL_ALIGNMENT_LEFT,-1,32*scale_factor,TEXT);draw_string(ui_font,Vector2(s.x*.07,s.y*.105),"شبکه اتوبوس‌رانی بین‌شهری",HORIZONTAL_ALIGNMENT_LEFT,-1,22*scale_factor,MUTED);draw_rect(Rect2(s.x*.67,s.y*.035,s.x*.26,s.y*.075),PANEL);draw_string(ui_font,Vector2(s.x*.70,s.y*.083),"%s تومان"%_money(money),HORIZONTAL_ALIGNMENT_LEFT,-1,23*scale_factor,STATION);draw_string(ui_font,Vector2(s.x*.07,s.y*.145),"استان شروع: آذربایجان شرقی",HORIZONTAL_ALIGNMENT_LEFT,-1,24*scale_factor,TEXT)
func _shape():
 var pts=PackedVector2Array([Vector2(.12,.10),Vector2(.27,.02),Vector2(.43,.07),Vector2(.58,.04),Vector2(.76,.15),Vector2(.85,.28),Vector2(.82,.43),Vector2(.91,.57),Vector2(.80,.72),Vector2(.73,.85),Vector2(.58,.94),Vector2(.44,.90),Vector2(.32,.82),Vector2(.22,.69),Vector2(.13,.54),Vector2(.07,.38)]);var poly=PackedVector2Array()
 for p in pts:poly.append(map_rect.position+Vector2(p.x*map_rect.size.x,p.y*map_rect.size.y))
 draw_colored_polygon(poly,PROVINCE)
 for i in range(poly.size()):draw_line(poly[i],poly[(i+1)%poly.size()],BORDER,2.5*scale_factor,true)
 draw_string(ui_font,map_rect.position+Vector2(0,-12*scale_factor),"نقشه شماتیک ایران — استان‌های قفل‌شده قابل مشاهده‌اند",HORIZONTAL_ALIGNMENT_LEFT,-1,16*scale_factor,MUTED)
func _roads_draw():
 for r in roads:var a=_pos_key(r.a);var b=_pos_key(r.b);draw_line(a,b,Color("#655947"),12*scale_factor,true);draw_line(a,b,ROAD,6*scale_factor,true)
func _nodes():
 for ci in range(cities.size()):
  var c=cities[ci]
  for si in range(int(c.slots)):
   var k=_key(ci,si);var p=_point(ci,si)
   if c.province!="east":draw_circle(p,8*scale_factor,Color("#56636a"))
   elif stations.has(k):draw_circle(p,15*scale_factor,STATION);draw_circle(p,6*scale_factor,Color("#493719"))
   else:draw_circle(p,10*scale_factor,CITY);draw_arc(p,14*scale_factor,0,TAU,24,BORDER,2*scale_factor,true)
  draw_string(ui_font,_point(ci,0)+Vector2(12,-14)*scale_factor,str(c.n),HORIZONTAL_ALIGNMENT_LEFT,-1,17*scale_factor,TEXT if c.province=="east" else MUTED)
func _footer(s):
 var y=s.y*.88;draw_rect(Rect2(s.x*.05,y,s.x*.90,s.y*.075),PANEL);draw_string(ui_font,Vector2(s.x*.08,y+s.y*.046),"ایستگاه: لمس نقطه روشن  |  جاده: کشیدن بین ایستگاه‌ها",HORIZONTAL_ALIGNMENT_LEFT,s.x*.84,17*scale_factor,TEXT)
func _input(e):
 if e is InputEventScreenTouch:if e.pressed:_start(e.position);else:_end(e.position)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:if e.pressed:_start(e.position);else:_end(e.position)
 elif e is InputEventScreenDrag:_move(e.position)
 elif e is InputEventMouseMotion and drag_active:_move(e.position)
func _start(pos):
 var hit=_nearest(pos,27*scale_factor);if hit=="":return
 if cities[int(hit.split(":")[0])].province!="east":return
 if not stations.has(hit):
  if money>=station_cost:money-=station_cost;stations[hit]=true
  queue_redraw();return
 drag_from=hit;drag_to=pos;drag_active=true;queue_redraw()
func _move(pos):if drag_active:drag_to=pos;queue_redraw()
func _end(pos):
 if not drag_active:return
 var target=_nearest(pos,30*scale_factor)
 if target!="" and target!=drag_from and stations.has(target) and cities[int(target.split(":")[0])].province=="east":
  var a=_pos_key(drag_from);var b=_pos_key(target);var cost=_road_cost(a,b)
  if cost<=money and not _exists(drag_from,target):money-=cost;roads.append({"a":drag_from,"b":target})
 drag_active=false;drag_from="";queue_redraw()
func _nearest(pos,radius):
 var best="";var bd=radius
 for ci in range(cities.size()):
  for si in range(int(cities[ci].slots)):
   var d=pos.distance_to(_point(ci,si))
   if d<bd:bd=d;best=_key(ci,si)
 return best
func _pos_key(k):var a=k.split(":");return _point(int(a[0]),int(a[1]))
func _road_cost(a,b):return max(250,int(a.distance_to(b)/scale_factor*1.4))
func _exists(a,b):
 for r in roads:if (r.a==a and r.b==b) or (r.a==b and r.b==a):return true
 return false
func _money(v):
 var raw=str(v);var out=""
 for i in range(raw.length()):
  if i>0 and (raw.length()-i)%3==0:out+=","
  out+=raw[i]
 return out
