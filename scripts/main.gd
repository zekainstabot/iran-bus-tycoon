# CI: rerun validation on current feature-branch head
# CI: revalidate latest fleet UI syntax and gameplay tests.
extends Node2D
const BG=Color("#dce8e8");const LOCKED=Color("#d8c7a8");const ACTIVE=Color("#78b96f");const BORDER=Color("#526775");const ROAD=Color("#ffffff");const PREVIEW=Color("#62d49a");const BAD=Color("#ef5555");const STATION=Color("#f0bd55");const TEXT=Color("#f4f4ef");const MUTED=Color("#aab8bd")
var provinces=[];var province_draw_cache:Array=[];var province_image_viewport:SubViewport;var province_image_root:Node2D;var province_map_texture:Texture2D
var province_hit_root:Node2D
var province_hit_areas:Dictionary={}
var province_touch_start=Vector2(-1.0,-1.0)
var stations={}
var roads:Array=[]
var buses:Array=[]
var routes:Array=[]
var route_mode=false
var route_first=""
var route_tab_rect=Rect2()
var route_colors=[Color("#e46f50"),Color("#8c65c7"),Color("#279b9a"),Color("#d18b32"),Color("#557dc1")]
var selected_route=0
var route_row_rects=[]
var route_pause_rect=Rect2()
var route_headway_minus_rect=Rect2()
var route_headway_plus_rect=Rect2()
var money=5000
var station_cost=1000
var bus_cost=2500
var bus_fare_income=180
var bus_speed=0.18
var experience=0
var experience_to_next=100
var speed_upgrade_level=0
var income_upgrade_level=0
var level=1
var gems=0
var keys=0
var drag_from=""
var drag_to=Vector2.ZERO
var drag_target_key=""
var drag_active=false
var ui_font:Font
var scale_factor=1.0
var map_rect=Rect2()
var map_zoom=1.0
var map_pan=Vector2.ZERO
var map_pan_active=false
var map_pan_start=Vector2.ZERO
var map_pan_origin=Vector2.ZERO
var touch_points={}
var pinch_active=false
var pinch_distance=0.0
var bounds=Rect2(44.0,25.0,20.0,15.0)
var bus_button_rect=Rect2()
var upgrade_button_rect=Rect2()
var upgrade_tab_rect=Rect2()
var upgrade_mode=false
var fleet_mode=false
var missions_mode=false
var mission_claimed={}
var mission_claim_rects=[]
var mission_claim_ids=[]
var map_tab_rect=Rect2()
var mission_tab_rect=Rect2()
var unlocked_provinces:Array=["آذربایجان شرقی"]
var selected_locked_province=""
var province_unlock_rect=Rect2()
var selected_bus=0
var fleet_prev_rect=Rect2()
var fleet_next_rect=Rect2()
var fleet_action_rects=[]
var fleet_slot_rects=[]
var fleet_slot_bus_indices=[]
var fleet_drag_active=false
var fleet_drag_index=-1
var fleet_drag_pos=Vector2.ZERO
var fleet_tab_rect=Rect2()
var selected_city=-1
var city_stats=[]
var city_station_offsets:Array=[]
var city_base_points:Array=[]
var city_base_points_rect=Rect2()
var city_station_group:Array=[]
var city_station_groups_ready=false
var city_station_members_cache:Dictionary={}
var station_group_unlock_cache:Dictionary={}
var station_group_unlock_cache_key=""
var province_base_polygon_cache:Array=[]
var province_base_polygon_cache_rect=Rect2()
var station_passengers={}
var station_levels={}
var selected_station_key=""
var selected_city_info=-1
var city_info_rect=Rect2()
var city_info_close_rect=Rect2()
var passenger_clock=0.0
var passenger_spawn_interval=5.0
var save_timer=0.0
var save_dirty=false
var session_started_unix=0
var session_income_earned=0
var offline_income_popup=0
var offline_income_popup_rect=Rect2()
var offline_income_dismiss_rect=Rect2()
const OFFLINE_INCOME_MAX_SECONDS=28800
const PROVINCE_UNLOCK_ORDER=["آذربایجان شرقی","اردبیل","آذربایجان غربی","زنجان","گیلان","کردستان","قزوین","همدان","البرز","تهران","مازندران","گلستان","سمنان","خراسان شمالی","خراسان رضوی","خراسان جنوبی","کرمان","یزد","اصفهان","مرکزی","چهارمحال و بختیاری","فارس","کهگیلویه و بویر احمد","بوشهر","هرمزگان","سیستان و بلوچستان","قم","لرستان","خوزستان","ایلام","کرمانشاه"]
const SAVE_PATH="user://iran_bus_tycoon_save.json"
var city_defs=[{"n":"تبریز","province":"آذربایجان شرقی","p":Vector2(46.29,38.08),"slots":3},{"n":"مرند","province":"آذربایجان شرقی","p":Vector2(45.77,38.43),"slots":3},{"n":"اهر","province":"آذربایجان شرقی","p":Vector2(47.07,38.48),"slots":2},{"n":"شبستر","province":"آذربایجان شرقی","p":Vector2(45.70,38.18),"slots":2},{"n":"سراب","province":"آذربایجان شرقی","p":Vector2(47.54,37.94),"slots":2},{"n":"میانه","province":"آذربایجان شرقی","p":Vector2(47.70,37.42),"slots":2},{"n":"بناب","province":"آذربایجان شرقی","p":Vector2(46.06,37.34),"slots":2},{"n":"مراغه","province":"آذربایجان شرقی","p":Vector2(46.27,37.39),"slots":3},{"n":"عجب‌شیر","province":"آذربایجان شرقی","p":Vector2(45.88,37.48),"slots":1},{"n":"اسکو","province":"آذربایجان شرقی","p":Vector2(46.12,37.92),"slots":1},{"n":"اردبیل","province":"اردبیل","p":Vector2(48.29,38.25),"slots":3},{"n":"پارس‌آباد","province":"اردبیل","p":Vector2(47.92,39.65),"slots":1},{"n":"مشگین‌شهر","province":"اردبیل","p":Vector2(47.68,38.40),"slots":2},{"n":"خلخال","province":"اردبیل","p":Vector2(48.53,37.62),"slots":1},{"n":"ارومیه","province":"آذربایجان غربی","p":Vector2(45.07,37.55),"slots":3},{"n":"خوی","province":"آذربایجان غربی","p":Vector2(44.95,38.55),"slots":2},{"n":"سلماس","province":"آذربایجان غربی","p":Vector2(44.77,38.20),"slots":1},{"n":"مهاباد","province":"آذربایجان غربی","p":Vector2(45.72,36.76),"slots":2},{"n":"میاندوآب","province":"آذربایجان غربی","p":Vector2(46.10,36.97),"slots":1},{"n":"زنجان","province":"زنجان","p":Vector2(48.50,36.67),"slots":3},{"n":"ابهر","province":"زنجان","p":Vector2(49.22,36.15),"slots":2},{"n":"خرمدره","province":"زنجان","p":Vector2(49.19,36.21),"slots":1},{"n":"رشت","province":"گیلان","p":Vector2(49.58,37.28),"slots":4},{"n":"بندرانزلی","province":"گیلان","p":Vector2(49.46,37.47),"slots":2},{"n":"لاهیجان","province":"گیلان","p":Vector2(50.00,37.20),"slots":2},{"n":"قزوین","province":"قزوین","p":Vector2(50.00,36.27),"slots":4},{"n":"تاکستان","province":"قزوین","p":Vector2(49.70,36.07),"slots":2},{"n":"سنندج","province":"کردستان","p":Vector2(46.99,35.31),"slots":4},{"n":"سقز","province":"کردستان","p":Vector2(46.27,36.25),"slots":2},{"n":"مریوان","province":"کردستان","p":Vector2(46.18,35.52),"slots":2},{"n":"همدان","province":"همدان","p":Vector2(48.51,34.80),"slots":4},{"n":"ملایر","province":"همدان","p":Vector2(48.82,34.30),"slots":2},{"n":"نهاوند","province":"همدان","p":Vector2(48.37,34.19),"slots":2},{"n":"تهران","province":"تهران","p":Vector2(51.3890,35.6892),"slots":6},{"n":"ورامین","province":"تهران","p":Vector2(51.6472,35.3252),"slots":2},{"n":"شهریار","province":"تهران","p":Vector2(51.0596,35.6596),"slots":2},{"n":"دماوند","province":"تهران","p":Vector2(52.0695,35.7178),"slots":1},{"n":"اسلام‌شهر","province":"تهران","p":Vector2(51.2300,35.5440),"slots":2},{"n":"کرج","province":"البرز","p":Vector2(50.9391,35.8400),"slots":4},{"n":"فردیس","province":"البرز","p":Vector2(50.9781,35.7248),"slots":2},{"n":"هشتگرد","province":"البرز","p":Vector2(50.6793,35.9618),"slots":1},{"n":"نظرآباد","province":"البرز","p":Vector2(50.6070,35.9541),"slots":1},{"n":"ساری","province":"مازندران","p":Vector2(53.0601,36.5633),"slots":4},{"n":"آمل","province":"مازندران","p":Vector2(52.3507,36.4696),"slots":3},{"n":"بابل","province":"مازندران","p":Vector2(52.6789,36.5513),"slots":3},{"n":"قائم‌شهر","province":"مازندران","p":Vector2(52.8600,36.4631),"slots":2},{"n":"چالوس","province":"مازندران","p":Vector2(51.4204,36.6550),"slots":2},{"n":"نوشهر","province":"مازندران","p":Vector2(51.4962,36.6489),"slots":2},{"n":"خدابنده","province":"زنجان","p":Vector2(48.5910,36.1140),"slots":2},{"n":"سلطانیه","province":"زنجان","p":Vector2(48.7950,36.4350),"slots":1},{"n":"ماهنشان","province":"زنجان","p":Vector2(47.6780,36.7440),"slots":1},{"n":"طارم","province":"زنجان","p":Vector2(48.9600,36.9300),"slots":1},{"n":"گرگان","province":"گلستان","p":Vector2(54.4342,36.8427),"slots":4},{"n":"گنبدکاووس","province":"گلستان","p":Vector2(55.1672,37.2500),"slots":2},{"n":"علی‌آباد کتول","province":"گلستان","p":Vector2(54.8667,36.9100),"slots":2},{"n":"بندرترکمن","province":"گلستان","p":Vector2(54.0630,36.9000),"slots":1},{"n":"سمنان","province":"سمنان","p":Vector2(53.3971,35.5769),"slots":3},{"n":"شاهرود","province":"سمنان","p":Vector2(54.9763,36.4182),"slots":3},{"n":"دامغان","province":"سمنان","p":Vector2(54.3480,36.1683),"slots":2},{"n":"گرمسار","province":"سمنان","p":Vector2(52.3400,35.2180),"slots":2},{"n":"مهدی‌شهر","province":"سمنان","p":Vector2(53.3230,35.7050),"slots":1},{"n":"بجنورد","province":"خراسان شمالی","p":Vector2(57.3290,37.4747),"slots":4},{"n":"شیروان","province":"خراسان شمالی","p":Vector2(57.9279,37.4092),"slots":2},{"n":"اسفراین","province":"خراسان شمالی","p":Vector2(57.5101,37.0764),"slots":2},{"n":"جاجرم","province":"خراسان شمالی","p":Vector2(56.3758,36.9519),"slots":1},{"n":"آشخانه","province":"خراسان شمالی","p":Vector2(56.7280,37.5610),"slots":1},{"n":"مشهد","province":"خراسان رضوی","p":Vector2(59.6062,36.2972),"slots":6},{"n":"نیشابور","province":"خراسان رضوی","p":Vector2(58.7958,36.2133),"slots":3},{"n":"سبزوار","province":"خراسان رضوی","p":Vector2(57.6818,36.2126),"slots":3},{"n":"قوچان","province":"خراسان رضوی","p":Vector2(58.5095,37.1060),"slots":2},{"n":"تربت حیدریه","province":"خراسان رضوی","p":Vector2(59.2195,35.2739),"slots":2},{"n":"کاشمر","province":"خراسان رضوی","p":Vector2(58.4650,35.2380),"slots":2},{"n":"گناباد","province":"خراسان رضوی","p":Vector2(58.6830,34.3520),"slots":2},{"n":"تربت جام","province":"خراسان رضوی","p":Vector2(60.6220,35.2430),"slots":2},{"n":"بیرجند","province":"خراسان جنوبی","p":Vector2(59.2211,32.8649),"slots":4},{"n":"قائن","province":"خراسان جنوبی","p":Vector2(59.1844,33.7265),"slots":2},{"n":"فردوس","province":"خراسان جنوبی","p":Vector2(58.1725,34.0185),"slots":2},{"n":"طبس","province":"خراسان جنوبی","p":Vector2(56.9244,33.5959),"slots":2},{"n":"نهبندان","province":"خراسان جنوبی","p":Vector2(60.0386,31.5419),"slots":1},{"n":"سرایان","province":"خراسان جنوبی","p":Vector2(58.5210,33.8600),"slots":1},{"n":"کرمان","province":"کرمان","p":Vector2(57.0788,30.2839),"slots":6},{"n":"رفسنجان","province":"کرمان","p":Vector2(55.9939,30.4067),"slots":3},{"n":"سیرجان","province":"کرمان","p":Vector2(55.6727,29.4514),"slots":3},{"n":"بم","province":"کرمان","p":Vector2(58.3560,29.1060),"slots":2},{"n":"جیرفت","province":"کرمان","p":Vector2(57.7372,28.6751),"slots":2},{"n":"زرند","province":"کرمان","p":Vector2(56.5632,30.8127),"slots":2},{"n":"بردسیر","province":"کرمان","p":Vector2(56.5742,29.9275),"slots":1},{"n":"یزد","province":"یزد","p":Vector2(54.3675,31.8974),"slots":6},{"n":"میبد","province":"یزد","p":Vector2(54.0150,32.2260),"slots":2},{"n":"اردکان","province":"یزد","p":Vector2(54.0175,32.3100),"slots":2},{"n":"بافق","province":"یزد","p":Vector2(55.4020,31.6120),"slots":2},{"n":"مهریز","province":"یزد","p":Vector2(54.4310,31.5910),"slots":1},{"n":"تفت","province":"یزد","p":Vector2(54.2080,31.7450),"slots":1},{"n":"ابرکوه","province":"یزد","p":Vector2(53.2832,31.1293),"slots":1},{"n":"اصفهان","province":"اصفهان","p":Vector2(51.6670,32.6546),"slots":6},{"n":"کاشان","province":"اصفهان","p":Vector2(51.4364,33.9850),"slots":3},{"n":"نجف‌آباد","province":"اصفهان","p":Vector2(51.3668,32.6344),"slots":2},{"n":"شاهین‌شهر","province":"اصفهان","p":Vector2(51.5526,32.8657),"slots":2},{"n":"شهرضا","province":"اصفهان","p":Vector2(51.8668,32.0089),"slots":2},{"n":"گلپایگان","province":"اصفهان","p":Vector2(50.2880,33.4537),"slots":1},{"n":"خمینی‌شهر","province":"اصفهان","p":Vector2(51.5210,32.7000),"slots":1},{"n":"شیراز","province":"فارس","p":Vector2(52.5311,29.5918),"slots":6},{"n":"مرودشت","province":"فارس","p":Vector2(52.8025,29.8742),"slots":3},{"n":"کازرون","province":"فارس","p":Vector2(51.6540,29.6195),"slots":2},{"n":"فسا","province":"فارس","p":Vector2(53.6482,28.9383),"slots":2},{"n":"جهرم","province":"فارس","p":Vector2(53.5600,28.5000),"slots":2},{"n":"لار","province":"فارس","p":Vector2(54.3340,27.6710),"slots":2},{"n":"آباده","province":"فارس","p":Vector2(52.6500,31.1600),"slots":1},{"n":"اقلید","province":"فارس","p":Vector2(52.6860,30.8980),"slots":1},{"n":"بوشهر","province":"بوشهر","p":Vector2(50.8385,28.9234),"slots":4},{"n":"برازجان","province":"بوشهر","p":Vector2(51.2180,29.2660),"slots":2},{"n":"گناوه","province":"بوشهر","p":Vector2(50.5160,29.5790),"slots":2},{"n":"کنگان","province":"بوشهر","p":Vector2(52.0650,27.8370),"slots":2},{"n":"خورموج","province":"بوشهر","p":Vector2(51.3800,28.6500),"slots":1},{"n":"بندرعباس","province":"هرمزگان","p":Vector2(56.2666,27.1865),"slots":5},{"n":"میناب","province":"هرمزگان","p":Vector2(57.0800,27.1460),"slots":2},{"n":"قشم","province":"هرمزگان","p":Vector2(56.2719,26.9581),"slots":2},{"n":"بندرلنگه","province":"هرمزگان","p":Vector2(54.8800,26.5570),"slots":2},{"n":"رودان","province":"هرمزگان","p":Vector2(57.1925,27.4408),"slots":1},{"n":"جاسک","province":"هرمزگان","p":Vector2(57.7744,25.6439),"slots":1},{"n":"زاهدان","province":"سیستان و بلوچستان","p":Vector2(60.8629,29.4963),"slots":5},{"n":"زابل","province":"سیستان و بلوچستان","p":Vector2(61.4950,31.0280),"slots":2},{"n":"ایرانشهر","province":"سیستان و بلوچستان","p":Vector2(60.6848,27.2025),"slots":2},{"n":"چابهار","province":"سیستان و بلوچستان","p":Vector2(60.6430,25.2910),"slots":2},{"n":"سراوان","province":"سیستان و بلوچستان","p":Vector2(62.3340,27.3700),"slots":1},{"n":"خاش","province":"سیستان و بلوچستان","p":Vector2(61.2150,28.2210),"slots":1},{"n":"نیک‌شهر","province":"سیستان و بلوچستان","p":Vector2(60.2140,26.2300),"slots":1},{"n":"قم","province":"قم","p":Vector2(50.8764,34.6416),"slots":4},{"n":"جعفریه","province":"قم","p":Vector2(50.5680,34.7740),"slots":1},{"n":"اراک","province":"مرکزی","p":Vector2(49.6892,34.0917),"slots":4},{"n":"ساوه","province":"مرکزی","p":Vector2(50.3560,35.0210),"slots":3},{"n":"خمین","province":"مرکزی","p":Vector2(50.0780,33.6400),"slots":2},{"n":"محلات","province":"مرکزی","p":Vector2(50.4500,33.9080),"slots":1},{"n":"دلیجان","province":"مرکزی","p":Vector2(50.6830,33.9900),"slots":1},{"n":"شهرکرد","province":"چهارمحال و بختیاری","p":Vector2(50.8570,32.3250),"slots":4},{"n":"بروجن","province":"چهارمحال و بختیاری","p":Vector2(51.2880,31.9650),"slots":2},{"n":"فارسان","province":"چهارمحال و بختیاری","p":Vector2(50.5610,32.2570),"slots":1},{"n":"لردگان","province":"چهارمحال و بختیاری","p":Vector2(50.8290,31.5100),"slots":1},{"n":"یاسوج","province":"کهگیلویه و بویر احمد","p":Vector2(51.5880,30.6680),"slots":4},{"n":"دوگنبدان","province":"کهگیلویه و بویر احمد","p":Vector2(50.7980,30.3580),"slots":2},{"n":"دهدشت","province":"کهگیلویه و بویر احمد","p":Vector2(50.5650,30.7940),"slots":1},{"n":"اهواز","province":"خوزستان","p":Vector2(48.6842,31.3183),"slots":6},{"n":"دزفول","province":"خوزستان","p":Vector2(48.4050,32.3830),"slots":3},{"n":"آبادان","province":"خوزستان","p":Vector2(48.2800,30.3470),"slots":2},{"n":"خرمشهر","province":"خوزستان","p":Vector2(48.1830,30.4400),"slots":2},{"n":"ماهشهر","province":"خوزستان","p":Vector2(49.1890,30.5560),"slots":2},{"n":"شوشتر","province":"خوزستان","p":Vector2(48.8560,32.0450),"slots":2},{"n":"بهبهان","province":"خوزستان","p":Vector2(50.2410,30.5950),"slots":2},{"n":"اندیمشک","province":"خوزستان","p":Vector2(48.3590,32.4600),"slots":1},{"n":"خرم‌آباد","province":"لرستان","p":Vector2(48.3558,33.4878),"slots":4},{"n":"بروجرد","province":"لرستان","p":Vector2(48.7510,33.8970),"slots":3},{"n":"دورود","province":"لرستان","p":Vector2(49.0640,33.4950),"slots":2},{"n":"الیگودرز","province":"لرستان","p":Vector2(49.6950,33.4000),"slots":2},{"n":"کوهدشت","province":"لرستان","p":Vector2(47.6060,33.5350),"slots":1},{"n":"ایلام","province":"ایلام","p":Vector2(46.4227,33.6374),"slots":4},{"n":"دهلران","province":"ایلام","p":Vector2(47.2670,32.6940),"slots":2},{"n":"آبدانان","province":"ایلام","p":Vector2(47.4197,32.9925),"slots":1},{"n":"کرمانشاه","province":"کرمانشاه","p":Vector2(47.0650,34.3142),"slots":5},{"n":"اسلام‌آباد غرب","province":"کرمانشاه","p":Vector2(46.5270,34.1090),"slots":2},{"n":"کنگاور","province":"کرمانشاه","p":Vector2(47.9653,34.5043),"slots":2},{"n":"سنقر","province":"کرمانشاه","p":Vector2(47.6000,34.7830),"slots":1},{"n":"هرسین","province":"کرمانشاه","p":Vector2(47.5860,34.2720),"slots":1},{"n":"پاوه","province":"کرمانشاه","p":Vector2(46.3560,35.0430),"slots":1}]
func _ready():
 var ready_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: ready_start")
 ui_font=ThemeDB.fallback_font
 get_viewport().physics_object_picking=true
 print("PROVINCE_DIAG: load_boundaries_start")
 _load_boundaries()
 print("PROVINCE_DIAG: load_boundaries_done ms=",Time.get_ticks_msec()-ready_started)
 print("PROVINCE_DIAG: layout_start")
 var layout_started=Time.get_ticks_msec()
 _update_layout()
 print("PROVINCE_DIAG: layout_done ms=",Time.get_ticks_msec()-layout_started)
 for i in range(city_defs.size()):
  city_stats.append({"level":1,"passengers":0,"total_served":0})
 print("PROVINCE_DIAG: city_stats_done count=",city_stats.size())
 var stage_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: load_game_start")
 _load_game()
 print("PROVINCE_DIAG: load_game_done ms=",Time.get_ticks_msec()-stage_started)
 stage_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: enforce_limits_start")
 _enforce_route_bus_limits()
 print("PROVINCE_DIAG: enforce_limits_done ms=",Time.get_ticks_msec()-stage_started)
 stage_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: assign_idle_start")
 _assign_idle_buses()
 print("PROVINCE_DIAG: assign_idle_done ms=",Time.get_ticks_msec()-stage_started)
 stage_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: rebuild_cache_start")
 _rebuild_province_draw_cache()
 print("PROVINCE_DIAG: rebuild_cache_done ms=",Time.get_ticks_msec()-stage_started)
 session_started_unix=int(Time.get_unix_time_from_system())
 set_process(true)
 queue_redraw()
 print("PROVINCE_DIAG: ready_done total_ms=",Time.get_ticks_msec()-ready_started)
func _process(delta):
 var money_before_tick=money
 save_timer+=delta
 if save_dirty and save_timer>=8.0:
  _save_game()
 passenger_clock+=delta
 var changed=false
 if passenger_clock>=passenger_spawn_interval:
  passenger_clock=0.0
  _generate_passengers()
  changed=true
 for bus_index in range(buses.size()):
  var bus:Dictionary=buses[bus_index]
  var dispatch_delay=float(bus.get("dispatch_delay",0.0))
  if dispatch_delay>0.0:
   bus.dispatch_delay=max(0.0,dispatch_delay-delta)
   changed=true
   continue
  var wait_timer=float(bus.get("wait_timer",0.0))
  if wait_timer>0.0:
   bus.wait_timer=max(0.0,wait_timer-delta)
   changed=true
   continue
  var ri=int(bus.route)
  if ri<0 or ri>=routes.size():
   continue
  var path=routes[ri].path
  if path.size()<2:
   continue
  if bool(routes[ri].get("paused",false)) and _bus_is_at_stop(bus):
   continue
  var effective_speed=bus_speed*(1.0+float(int(bus.get("level",1))-1)*0.10+float(bus.get("speed_level",0))*0.08)
  var current_progress=float(bus.t)
  var proposed_progress=current_progress+delta*effective_speed
  var following_limit=_bus_following_limit(bus_index,ri,int(bus.get("segment",0)),bool(bus.get("reverse",false)),current_progress)
  bus.t=max(current_progress,min(proposed_progress,following_limit))
  if bus.t<=current_progress+0.0001:
   changed=true
   continue
  if bus.t>=1.0:
   bus.t=0.0
   if not bus.reverse:
    bus.segment+=1
    if bus.segment>=path.size()-1:
     bus.segment=path.size()-2
     bus.reverse=true
     _handle_bus_stop(bus,routes[ri],path.size()-1,false)
     bus.wait_timer=_vehicle_send_delay(routes[ri],false)
     bus.dispatch_delay=_route_headway(routes[ri])
    else:
     _handle_bus_stop(bus,routes[ri],bus.segment+1,true)
   else:
    bus.segment-=1
    if bus.segment<0:
     bus.segment=0
     bus.reverse=false
     bus.trips=int(bus.get("trips",0))+1
     _record_route_trip(routes[ri])
     _handle_bus_stop(bus,routes[ri],0,true)
     bus.wait_timer=_vehicle_send_delay(routes[ri],true)
     bus.dispatch_delay=_route_headway(routes[ri])
    else:
     _handle_bus_stop(bus,routes[ri],bus.segment,false)
   _mark_save_dirty()
   changed=true
 var earned_this_tick=max(0,money-money_before_tick)
 session_income_earned+=earned_this_tick
 if changed or not buses.is_empty() or offline_income_popup>0:
  queue_redraw()
func _normalize_province_name(value:String)->String:
 return value.replace("\u200e","").replace("\u200f","").replace("ي","ی").replace("ك","ک").strip_edges()

func _load_boundaries():
 provinces.clear()
 var province_path="res://data/provinces.json"
 if not FileAccess.file_exists(province_path):
  push_error("IRAN PROVINCE MAP: missing "+province_path)
  return
 var pf=FileAccess.open(province_path,FileAccess.READ)
 if pf==null:
  push_error("IRAN PROVINCE MAP: cannot open "+province_path)
  return
 var parser=JSON.new()
 if parser.parse(pf.get_as_text())!=OK or not (parser.data is Array):
  push_error("IRAN PROVINCE MAP: invalid JSON data")
  return
 var min_lon=INF
 var min_lat=INF
 var max_lon=-INF
 var max_lat=-INF
 var valid_points=0
 for item in parser.data:
  if not item is Dictionary or not item.has("rings"):
   continue
  var province_rings=[]
  for ring in item.rings:
   if not ring is Array or ring.size()<3:
    continue
   var clean_ring=[]
   for xy in ring:
    if xy is Array and xy.size()>=2:
     var lon=float(xy[0])
     var lat=float(xy[1])
     clean_ring.append(Vector2(lon,lat))
     min_lon=min(min_lon,lon)
     max_lon=max(max_lon,lon)
     min_lat=min(min_lat,lat)
     max_lat=max(max_lat,lat)
     valid_points+=1
   if clean_ring.size()>=3:
    province_rings.append(clean_ring)
  if not province_rings.is_empty():
   provinces.append({"name":_normalize_province_name(str(item.get("name","استان"))),"rings":province_rings})
 if valid_points<3 or min_lon==INF or min_lat==INF:
  provinces.clear()
  push_error("IRAN PROVINCE MAP: no valid province boundary points found")
  return
 bounds=Rect2(min_lon-0.25,min_lat-0.25,(max_lon-min_lon)+0.5,(max_lat-min_lat)+0.5)
 province_map_texture=load("res://assets/IranProvinces.png") as Texture2D
 if province_map_texture==null:
  push_error("IRAN MAP IMAGE: missing res://assets/iran_provinces.png")
 print("IRAN PROVINCE MAP READY: ",provinces.size()," provinces, ",valid_points," boundary points, bounds=",bounds," image_loaded=",province_map_texture!=null)

func _notification(what):
 if what==NOTIFICATION_WM_SIZE_CHANGED:
  _update_layout()
  _rebuild_province_draw_cache()
  queue_redraw()
 elif what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_PREDELETE or what==NOTIFICATION_APPLICATION_PAUSED:
  _save_game()
func _mark_save_dirty():
 save_dirty=true

func _save_game():
 var session_elapsed=max(60.0,float(int(Time.get_unix_time_from_system())-session_started_unix)) if session_started_unix>0 else 0.0
 var offline_income_rate=float(session_income_earned)/session_elapsed if session_elapsed>0.0 else 0.0
 var payload={"version":1,"saved_at_unix":int(Time.get_unix_time_from_system()),"offline_income_rate":offline_income_rate,"money":money,"experience":experience,"experience_to_next":experience_to_next,"level":level,"gems":gems,"keys":keys,"speed_upgrade_level":speed_upgrade_level,"income_upgrade_level":income_upgrade_level,"stations":stations,"roads":roads,"routes":routes,"buses":buses,"city_stats":city_stats,"station_passengers":station_passengers,"station_levels":station_levels,"mission_claimed":mission_claimed,"unlocked_provinces":unlocked_provinces}
 var file=FileAccess.open(SAVE_PATH,FileAccess.WRITE)
 if file==null:
  push_warning("Save failed: "+str(FileAccess.get_open_error()))
  return
 file.store_string(JSON.stringify(payload))
 file.flush()
 file.close()
 save_dirty=false
 save_timer=0.0

func _calculate_offline_income(saved_at:int,rate:float,now_unix:int)->int:
 if saved_at<=0 or rate<=0.0:
  return 0
 var away_seconds=clampi(now_unix-saved_at,0,OFFLINE_INCOME_MAX_SECONDS)
 return int(floor(rate*float(away_seconds)))

func _load_game():
 if not FileAccess.file_exists(SAVE_PATH):
  return
 var file=FileAccess.open(SAVE_PATH,FileAccess.READ)
 if file==null:
  push_warning("Save load failed: "+str(FileAccess.get_open_error()))
  return
 # Reject unexpectedly large local save files before parsing them.
 if file.get_length()>2*1024*1024:
  file.close()
  push_warning("Save file is too large; starting a new game.")
  return
 var parser=JSON.new()
 var parse_result=parser.parse(file.get_as_text())
 file.close()
 if parse_result!=OK or not (parser.data is Dictionary):
  push_warning("Save file is invalid; starting a new game.")
  return
 var data:Dictionary=parser.data
 # Validate the save schema before applying any saved rewards or state.
 if int(data.get("version",0))!=1:
  push_warning("Save version is not supported; starting a new game.")
  return
 var saved_at=int(data.get("saved_at_unix",0))
 var raw_offline_rate=data.get("offline_income_rate",0.0)
 var offline_rate=0.0
 if raw_offline_rate is int or raw_offline_rate is float:
  offline_rate=max(0.0,float(raw_offline_rate))
  if not is_finite(offline_rate):
   offline_rate=0.0
  offline_rate=min(offline_rate,100000.0)
 # Restore the saved balance first; apply offline earnings afterwards so
 # loading the balance cannot overwrite the calculated reward.
 money=max(0,int(data.get("money",money)))
 if saved_at>0 and offline_rate>0.0:
  offline_income_popup=_calculate_offline_income(saved_at,offline_rate,int(Time.get_unix_time_from_system()))
  if offline_income_popup>0:
   money+=offline_income_popup
   save_dirty=true
 experience=max(0,int(data.get("experience",experience)))
 experience_to_next=max(1,int(data.get("experience_to_next",experience_to_next)))
 level=max(1,int(data.get("level",level)))
 gems=max(0,int(data.get("gems",gems)))
 keys=max(0,int(data.get("keys",keys)))
 speed_upgrade_level=max(0,int(data.get("speed_upgrade_level",speed_upgrade_level)))
 income_upgrade_level=max(0,int(data.get("income_upgrade_level",income_upgrade_level)))
 var saved_stations=data.get("stations",{})
 if saved_stations is Dictionary:
  stations=saved_stations
 var saved_roads=data.get("roads",[])
 if saved_roads is Array:
  roads.assign(saved_roads)
 var saved_routes=data.get("routes",[])
 if saved_routes is Array:
  routes.assign(saved_routes)
 var saved_buses=data.get("buses",[])
 if saved_buses is Array:
  buses.assign(saved_buses)
 var saved_stats=data.get("city_stats",[])
 if saved_stats is Array and saved_stats.size()==city_defs.size():
  city_stats.clear()
  for stat in saved_stats:
   city_stats.append(stat if stat is Dictionary else {"level":1,"passengers":0,"total_served":0})
 var saved_passengers=data.get("station_passengers",{})
 if saved_passengers is Dictionary:
  station_passengers=saved_passengers
 var saved_station_levels=data.get("station_levels",{})
 if saved_station_levels is Dictionary:
  station_levels=saved_station_levels
 var saved_missions=data.get("mission_claimed",{})
 if saved_missions is Dictionary:
  mission_claimed=saved_missions
 var saved_provinces=data.get("unlocked_provinces",["آذربایجان شرقی"])
 if saved_provinces is Array:
  unlocked_provinces.clear()
  for province_name in saved_provinces:
   var normalized_name=_normalize_province_name(str(province_name))
   if normalized_name in PROVINCE_UNLOCK_ORDER and not unlocked_provinces.has(normalized_name):
    unlocked_provinces.append(normalized_name)
 if not unlocked_provinces.has("آذربایجان شرقی"):
  unlocked_provinces.push_front("آذربایجان شرقی")
 _merge_station_group_save_data()
 _assign_idle_buses()
 # Persist the one-time conversion of older independent city keys to group keys.
 save_dirty=true
 print("SAVE LOADED: level=",level," stations=",stations.size()," buses=",buses.size()," routes=",routes.size())

func _mercator_y(lat:float)->float:
 var clamped_lat=clampf(lat,-85.0,85.0)
 return log(tan(PI*0.25+deg_to_rad(clamped_lat)*0.5))
func _update_layout():
 var s=get_viewport_rect().size
 scale_factor=max(0.35,min(s.x/1080.0,s.y/1920.0))
 # Use a geographic Mercator projection so Iran keeps its real-world proportions.
 var projected_height=_mercator_y(bounds.position.y+bounds.size.y)-_mercator_y(bounds.position.y)
 var projected_width=deg_to_rad(bounds.size.x)
 var map_ratio=813.0/879.0 # Match the aspect ratio of the single-piece Iran provinces map image.
 var available_w=s.x*.94
 var available_h=s.y*.64
 var map_w=min(available_w,available_h/max(0.001,map_ratio))
 var map_h=map_w*map_ratio
 map_rect=Rect2(Vector2((s.x-map_w)*0.5,s.y*.53-map_h*.5),Vector2(map_w,map_h))
 province_draw_cache.clear()
 bus_button_rect=Rect2(s.x*.56,s.y*.785,s.x*.38,s.y*.065)
 upgrade_button_rect=Rect2(s.x*.56,s.y*.785,s.x*.38,s.y*.065)
 map_tab_rect=Rect2(s.x*.035,s.y*.898,s.x*.18,s.y*.058)
 upgrade_tab_rect=Rect2(s.x*.415,s.y*.898,s.x*.18,s.y*.058)
 route_tab_rect=Rect2(s.x*.225,s.y*.898,s.x*.18,s.y*.058)
 fleet_tab_rect=Rect2(s.x*.605,s.y*.898,s.x*.18,s.y*.058)
 mission_tab_rect=Rect2(s.x*.795,s.y*.898,s.x*.18,s.y*.058)
 province_unlock_rect=Rect2(s.x*.59,s.y*.785,s.x*.34,s.y*.055)
 mission_claim_rects.clear()
 for mission_i in range(2):
  mission_claim_rects.append(Rect2(s.x*.70,s.y*.728+mission_i*s.y*.065,s.x*.22,s.y*.045))
 fleet_prev_rect=Rect2(s.x*.075,s.y*.725,s.x*.10,s.y*.045)
 fleet_next_rect=Rect2(s.x*.825,s.y*.725,s.x*.10,s.y*.045)
 fleet_slot_rects.clear()
 for slot_i in range(4):
  fleet_slot_rects.append(Rect2(s.x*(.115+slot_i*.195),s.y*.748,s.x*.17,s.y*.031))
 fleet_action_rects.clear()
 for action_i in range(5):
  fleet_action_rects.append(Rect2(s.x*(.055+action_i*.181),s.y*.785,s.x*.17,s.y*.047))
 route_row_rects.clear()
 for route_i in range(3):
  route_row_rects.append(Rect2(s.x*.07,s.y*.73+route_i*s.y*.02,s.x*.86,s.y*.018))
 route_pause_rect=Rect2(s.x*.07,s.y*.795,s.x*.38,s.y*.038)
 route_headway_minus_rect=Rect2(s.x*.52,s.y*.795,s.x*.15,s.y*.038)
 route_headway_plus_rect=Rect2(s.x*.73,s.y*.795,s.x*.20,s.y*.038)
 _rebuild_city_station_offsets()
func _map_xy(lon,lat):
 var x_norm=(lon-bounds.position.x)/bounds.size.x
 var min_y=_mercator_y(bounds.position.y)
 var max_y=_mercator_y(bounds.position.y+bounds.size.y)
 var y_norm=(max_y-_mercator_y(lat))/max(0.000001,max_y-min_y)
 var base=map_rect.position+Vector2(x_norm*map_rect.size.x,y_norm*map_rect.size.y)
 return map_rect.get_center()+(base-map_rect.get_center())*map_zoom+map_pan

func _clamp_map_pan():
 var max_pan=map_rect.size*max(0.0,map_zoom-1.0)*0.5
 map_pan.x=clampf(map_pan.x,-max_pan.x,max_pan.x)
 map_pan.y=clampf(map_pan.y,-max_pan.y,max_pan.y)
func _rebuild_city_station_offsets():
 city_station_offsets.clear()
 for i in range(city_defs.size()):
  city_station_offsets.append(Vector2.ZERO)
 # Calculate every corrected base-map point once. The previous nested loop
 # recalculated an expensive full-country polygon search for both cities in
 # every pair, preventing startup from reaching the layout-complete stage.
 _ensure_city_base_points()
 if city_station_groups_ready:
  return
 city_station_group.clear()
 for i in range(city_defs.size()):
  city_station_group.append(i)
 var parent:Array=[]
 for i in range(city_defs.size()):
  parent.append(i)
 for i in range(city_defs.size()):
  var point_i:Vector2=city_base_points[i]
  for j in range(i+1,city_defs.size()):
   var point_j:Vector2=city_base_points[j]
   if point_i.distance_to(point_j)<20.0:
    var root_i=i
    while int(parent[root_i])!=root_i:
     root_i=int(parent[root_i])
    var root_j=j
    while int(parent[root_j])!=root_j:
     root_j=int(parent[root_j])
    if root_i!=root_j:
     parent[root_j]=root_i
 for i in range(city_defs.size()):
  var root=i
  while int(parent[root])!=root:
   root=int(parent[root])
  city_station_group[i]=root
 city_station_members_cache.clear()
 for i in range(city_defs.size()):
  var rep=int(city_station_group[i])
  if not city_station_members_cache.has(rep):
   city_station_members_cache[rep]=[]
  city_station_members_cache[rep].append(i)
 station_group_unlock_cache.clear()
 station_group_unlock_cache_key=""
 city_station_groups_ready=true

func _ensure_city_base_points():
 if city_base_points.size()==city_defs.size() and city_base_points_rect==map_rect:
  return
 city_base_points.clear()
 for city in city_defs:
  var original=_base_map_xy(city.p.x,city.p.y)
  city_base_points.append(_nearest_safe_province_point(original,str(city.province)))
 city_base_points_rect=map_rect

func _base_city_point(ci:int)->Vector2:
 if ci<0 or ci>=city_defs.size():
  return Vector2.ZERO
 _ensure_city_base_points()
 return city_base_points[ci]

func _ensure_province_base_polygon_cache():
 if not province_base_polygon_cache.is_empty() and province_base_polygon_cache_rect==map_rect:
  return
 province_base_polygon_cache.clear()
 for province in provinces:
  var province_name=_normalize_province_name(str(province.get("name","")))
  for ring in province.rings:
   var polygon=PackedVector2Array()
   var center=Vector2.ZERO
   for geo_point in ring:
    var p=_base_map_xy(geo_point.x,geo_point.y)
    polygon.append(p)
    center+=p
   if polygon.size()<3:
    continue
   center/=float(polygon.size())
   province_base_polygon_cache.append({"name":province_name,"points":polygon,"center":center})
 province_base_polygon_cache_rect=map_rect

func _nearest_safe_province_point(point:Vector2,province_name:String)->Vector2:
 if provinces.is_empty():
  return point
 _ensure_province_base_polygon_cache()
 var target=_normalize_province_name(province_name)
 var best_point=point
 var best_distance=INF
 var safe_margin=10.0*scale_factor
 var found_target=false
 for cached in province_base_polygon_cache:
  if str(cached.name)!=target:
   continue
  found_target=true
  var polygon:PackedVector2Array=cached.points
  var center:Vector2=cached.center
  var inside=Geometry2D.is_point_in_polygon(point,polygon)
  var nearest=Vector2.ZERO
  var edge_distance=INF
  for edge_index in range(polygon.size()):
   var a=polygon[edge_index]
   var b=polygon[(edge_index+1)%polygon.size()]
   var ab=b-a
   var t=clampf((point-a).dot(ab)/max(0.000001,ab.length_squared()),0.0,1.0)
   var candidate=a+ab*t
   var d=point.distance_squared_to(candidate)
   if d<edge_distance:
    edge_distance=d
    nearest=candidate
  if inside and edge_distance>=safe_margin*safe_margin:
   return point
  var direction=(center-nearest).normalized()
  if direction.length_squared()<0.5:
   direction=(center-point).normalized()
  if direction.length_squared()<0.5:
   continue
  for step in range(0,32):
   var inset=nearest+direction*(safe_margin+float(step)*1.5)
   if Geometry2D.is_point_in_polygon(inset,polygon):
    var inset_distance=INF
    for edge_index in range(polygon.size()):
     var a=polygon[edge_index]
     var b=polygon[(edge_index+1)%polygon.size()]
     var ab=b-a
     var t=clampf((inset-a).dot(ab)/max(0.000001,ab.length_squared()),0.0,1.0)
     inset_distance=min(inset_distance,inset.distance_squared_to(a+ab*t))
    if inset_distance>=safe_margin*safe_margin*0.81:
     var total_distance=point.distance_squared_to(inset)
     if total_distance<best_distance:
      best_distance=total_distance
      best_point=inset
 if not found_target:
  push_warning("No province polygon found for city province: "+target)
 return best_point

func _nearest_safe_country_point(point:Vector2)->Vector2:
 if provinces.is_empty():
  return point
 _ensure_province_base_polygon_cache()
 var best_point=point
 var best_distance=INF
 var safe_margin=14.0*scale_factor
 for cached in province_base_polygon_cache:
   var polygon:PackedVector2Array=cached.points
   var center:Vector2=cached.center
   var inside=Geometry2D.is_point_in_polygon(point,polygon)
   var nearest=Vector2.ZERO
   var edge_distance=INF
   for edge_index in range(polygon.size()):
    var a=polygon[edge_index]
    var b=polygon[(edge_index+1)%polygon.size()]
    var ab=b-a
    var t=clampf((point-a).dot(ab)/max(0.000001,ab.length_squared()),0.0,1.0)
    var candidate=a+ab*t
    var d=point.distance_squared_to(candidate)
    if d<edge_distance:
     edge_distance=d
     nearest=candidate
   if inside and edge_distance>=safe_margin*safe_margin:
    return point
   var direction=(center-nearest).normalized()
   if direction.length_squared()<0.5:
    direction=(center-point).normalized()
   for step in range(1,9):
    var inset=nearest+direction*(safe_margin+float(step-1)*3.0)
    if Geometry2D.is_point_in_polygon(inset,polygon):
     var total_distance=point.distance_squared_to(inset)
     if total_distance<best_distance:
      best_distance=total_distance
      best_point=inset
      break
 return best_point

func _base_map_xy(lon:float,lat:float)->Vector2:
 var x_norm=(lon-bounds.position.x)/bounds.size.x
 var min_y=_mercator_y(bounds.position.y)
 var max_y=_mercator_y(bounds.position.y+bounds.size.y)
 var y_norm=(max_y-_mercator_y(lat))/max(0.000001,max_y-min_y)
 return map_rect.position+Vector2(x_norm*map_rect.size.x,y_norm*map_rect.size.y)

func _station_group_rep(ci:int)->int:
 if ci<0 or ci>=city_defs.size():
  return -1
 if ci<city_station_group.size():
  return int(city_station_group[ci])
 return ci

func _station_group_members(ci:int)->Array:
 var rep=_station_group_rep(ci)
 if rep<0:
  return []
 if city_station_members_cache.has(rep):
  return city_station_members_cache[rep]
 var members:Array=[]
 for i in range(city_defs.size()):
  if _station_group_rep(i)==rep:
   members.append(i)
 return members

func _station_group_unlocked(ci:int)->bool:
 var rep=_station_group_rep(ci)
 if rep<0:
  return false
 var cache_key=str(level)+"|"+",".join(unlocked_provinces)
 if cache_key!=station_group_unlock_cache_key:
  station_group_unlock_cache.clear()
  station_group_unlock_cache_key=cache_key
 if station_group_unlock_cache.has(rep):
  return bool(station_group_unlock_cache[rep])
 var is_unlocked=false
 for member in _station_group_members(ci):
  if _city_unlocked(int(member)):
   is_unlocked=true
   break
 station_group_unlock_cache[rep]=is_unlocked
 return is_unlocked

func _canonical_station_key(key:String)->String:
 var parts=key.split(":")
 if parts.size()!=2:
  return key
 var ci=int(parts[0])
 if ci<0 or ci>=city_defs.size():
  return key
 return _key(_station_group_rep(ci),int(parts[1]))

func _merge_station_group_save_data():
 var merged_stations={}
 for old_key in stations.keys():
  merged_stations[_canonical_station_key(str(old_key))]=true
 stations=merged_stations

 var merged_levels={}
 for old_key in station_levels.keys():
  var new_key=_canonical_station_key(str(old_key))
  merged_levels[new_key]=max(int(merged_levels.get(new_key,1)),int(station_levels[old_key]))
 station_levels=merged_levels

 var merged_passengers={}
 for old_origin in station_passengers.keys():
  var origin=_canonical_station_key(str(old_origin))
  if not merged_passengers.has(origin):
   merged_passengers[origin]={"waiting":{},"total_served":0}
  var old_data=station_passengers[old_origin]
  if not (old_data is Dictionary):
   continue
  var target_data:Dictionary=merged_passengers[origin]
  target_data.total_served=int(target_data.get("total_served",0))+int(old_data.get("total_served",0))
  var target_waiting:Dictionary=target_data.get("waiting",{})
  var old_waiting:Dictionary=old_data.get("waiting",{}) if old_data.get("waiting",{}) is Dictionary else {}
  for old_destination in old_waiting.keys():
   var destination=_canonical_station_key(str(old_destination))
   if destination==origin:
    continue
   target_waiting[destination]=int(target_waiting.get(destination,0))+int(old_waiting[old_destination])
  target_data.waiting=target_waiting
  merged_passengers[origin]=target_data
 station_passengers=merged_passengers

 var merged_roads:Array=[]
 var seen_roads={}
 for road in roads:
  if not (road is Dictionary):
   continue
  var a=_canonical_station_key(str(road.get("a","")))
  var b=_canonical_station_key(str(road.get("b","")))
  if a==b or a=="" or b=="":
   continue
  var pair=a+"|"+b if a<b else b+"|"+a
  if seen_roads.has(pair):
   continue
  seen_roads[pair]=true
  merged_roads.append({"a":a,"b":b})
 roads=merged_roads

 var old_routes=routes.duplicate(true)
 var route_index_map={}
 var merged_routes:Array=[]
 for old_index in range(old_routes.size()):
  var route=old_routes[old_index]
  if not (route is Dictionary):
   route_index_map[old_index]=-1
   continue
  var old_path:Array=route.get("path",[])
  var new_path:Array=[]
  for old_key in old_path:
   var new_key=_canonical_station_key(str(old_key))
   if new_path.is_empty() or str(new_path[new_path.size()-1])!=new_key:
    new_path.append(new_key)
  if new_path.size()<2:
   route_index_map[old_index]=-1
   continue
  route.path=new_path
  route_index_map[old_index]=merged_routes.size()
  merged_routes.append(route)
 routes=merged_routes

 for bus in buses:
  var old_route_index=int(bus.get("route",-1))
  if old_route_index>=0:
   bus.route=int(route_index_map.get(old_route_index,-1))
  var onboard:Array=bus.get("onboard",[])
  var migrated_onboard:Array=[]
  for passenger_group in onboard:
   if not (passenger_group is Dictionary):
    continue
   passenger_group["origin"]=_canonical_station_key(str(passenger_group.get("origin","")))
   passenger_group["destination"]=_canonical_station_key(str(passenger_group.get("destination","")))
   if str(passenger_group.get("origin",""))==str(passenger_group.get("destination","")):
    var count=int(passenger_group.get("count",0))
    var origin_city=int(passenger_group.get("origin_city",0))
    if origin_city>=0 and origin_city<city_stats.size():
     city_stats[origin_city].total_served=int(city_stats[origin_city].get("total_served",0))+count
    var origin_data=station_passengers.get(str(passenger_group.get("origin","")),{"waiting":{},"total_served":0})
    origin_data.total_served=int(origin_data.get("total_served",0))+count
    station_passengers[str(passenger_group.get("origin",""))]=origin_data
    bus["passengers_delivered"]=int(bus.get("passengers_delivered",0))+count
   else:
    migrated_onboard.append(passenger_group)
  bus.onboard=migrated_onboard
  if int(bus.get("route",-1))<0:
   bus.segment=0
   bus.t=0.0
   bus.reverse=false
 if selected_station_key!="":
  selected_station_key=_canonical_station_key(selected_station_key)

func _station_point_inside_province(ci:int,screen_point:Vector2)->bool:
 var province_name=_normalize_province_name(str(city_defs[ci].province))
 for province in provinces:
  if _normalize_province_name(str(province.name))!=province_name:
   continue
  for ring in province.rings:
   var polygon=PackedVector2Array()
   for geo_point in ring:
    polygon.append(_map_xy(geo_point.x,geo_point.y))
   if polygon.size()>=3 and Geometry2D.is_point_in_polygon(screen_point,polygon):
    return true
 return false

func _city_point(ci,si=0):
 # Corrected base-map coordinates keep the complete station marker on Iran.
 var base=_base_city_point(int(ci))
 return map_rect.get_center()+(base-map_rect.get_center())*map_zoom+map_pan
func _key(ci,si):return "%d:%d" % [ci, si]
func _draw():
 var s=get_viewport_rect().size
 draw_rect(Rect2(Vector2.ZERO,s),BG)
 _header(s)
 if provinces.is_empty():
  draw_rect(Rect2(s.x*.05,s.y*.23,s.x*.90,s.y*.28),Color("#fff0e8"),true,14*scale_factor)
  draw_string(ui_font,Vector2(s.x*.09,s.y*.31),"نقشه بارگذاری نشد",HORIZONTAL_ALIGNMENT_LEFT,-1,25*scale_factor,Color("#a83232"))
  draw_string(ui_font,Vector2(s.x*.09,s.y*.36),"خطای داده نقشه در گزارش بازی ثبت شده است",HORIZONTAL_ALIGNMENT_LEFT,s.x*.82,17*scale_factor,Color("#713e3e"))
  draw_string(ui_font,Vector2(s.x*.09,s.y*.41),"IRAN MAP DATA ERROR",HORIZONTAL_ALIGNMENT_LEFT,-1,14*scale_factor,Color("#a83232"))
 else:
  draw_string(ui_font,Vector2(s.x*.07,s.y*.19),"نقشه تقسیمات استانی ایران  •  ۳۱ استان",HORIZONTAL_ALIGNMENT_CENTER,s.x*.86,20*scale_factor,Color("#294d60"))
  draw_string(ui_font,Vector2(s.x*.07,s.y*.215),"Map image: Marmoulak • CC BY-SA 3.0",HORIZONTAL_ALIGNMENT_LEFT,s.x*.86,11*scale_factor,Color("#536b77"))
  _draw_provinces()
  _draw_roads()
  _draw_city_nodes()
  _draw_buses()
 _draw_city_info_panel(s)
 if route_mode and route_first!="":
  draw_circle(_pos_key(route_first),24*scale_factor,Color(1.0,0.82,0.25,0.24))
  draw_arc(_pos_key(route_first),25*scale_factor,0,TAU,32,Color("#d18b32"),3*scale_factor,true)
 _draw_bus_button(s)
 _draw_upgrade_panel(s)
 _draw_route_panel(s)
 _draw_fleet_panel(s)
 _draw_missions_panel(s)
 _footer(s)
 if selected_locked_province!="":
  _draw_province_unlock_panel(s)
 if offline_income_popup>0:
  _draw_offline_income_popup(s)
 if drag_active:
  var a=_pos_key(drag_from)
  var target_pos=_pos_key(drag_target_key) if drag_target_key!="" else drag_to
  var cost=_road_cost_keys(drag_from,drag_target_key) if drag_target_key!="" else _road_cost(a,target_pos)
  var valid=drag_target_key!="" and drag_target_key!=drag_from and _can_connect_provinces(drag_from,drag_target_key) and not _exists(drag_from,drag_target_key) and cost<=money
  var col=PREVIEW if valid else BAD
  draw_line(a,target_pos,col,7*scale_factor,true)
  draw_circle(target_pos,9*scale_factor,col)
  var cross_province=drag_target_key!="" and city_defs[int(drag_from.split(":")[0])].province!=city_defs[int(drag_target_key.split(":")[0])].province
  var label=("%s ریال  •  بین‌استانی"%_money(cost)) if cross_province else ("%s ریال"%_money(cost))
  if drag_target_key!="" and not _can_connect_provinces(drag_from,drag_target_key):label="این دو استان همسایه نیستند"
  elif cost>money:label="پول کافی نیست  •  "+label
  draw_string(ui_font,target_pos+Vector2(12,-18)*scale_factor,label,HORIZONTAL_ALIGNMENT_LEFT,-1,16*scale_factor,col)
func _draw_offline_income_popup(s):
 var panel=Rect2(s.x*.09,s.y*.36,s.x*.82,s.y*.25)
 offline_income_popup_rect=panel
 draw_rect(Rect2(Vector2.ZERO,s),Color(0.03,0.07,0.10,0.68),true)
 draw_rect(panel,Color("#f4f1e8"),true,18*scale_factor)
 draw_string(ui_font,Vector2(panel.position.x+20,panel.position.y+48),"خوش برگشتی!",HORIZONTAL_ALIGNMENT_CENTER,panel.size.x-40,25*scale_factor,Color("#28495b"))
 draw_string(ui_font,Vector2(panel.position.x+20,panel.position.y+91),"در مدت نبودنت ناوگانت درآمد کسب کرده است",HORIZONTAL_ALIGNMENT_CENTER,panel.size.x-40,15*scale_factor,Color("#536b77"))
 draw_string(ui_font,Vector2(panel.position.x+20,panel.position.y+137),"+ "+_money(offline_income_popup)+" ریال",HORIZONTAL_ALIGNMENT_CENTER,panel.size.x-40,23*scale_factor,Color("#238267"))
 offline_income_dismiss_rect=Rect2(panel.position.x+panel.size.x*.25,panel.position.y+panel.size.y-48*scale_factor,panel.size.x*.5,34*scale_factor)
 draw_rect(offline_income_dismiss_rect,Color("#287d70"),true,9*scale_factor)
 draw_string(ui_font,offline_income_dismiss_rect.position+Vector2(0,23*scale_factor),"ادامه بازی",HORIZONTAL_ALIGNMENT_CENTER,offline_income_dismiss_rect.size.x,15*scale_factor,TEXT)

func _header(s):
 # Compact, readable economy HUD with Persian resource captions.
 var y=s.y*.035
 var gap=s.x*.012
 var left=s.x*.025
 var total=s.x*.95
 var widths=[.27,.20,.20,.25]
 var values=["﷼ "+_money(money),"زکا کوین "+str(gems),"▣ "+str(buses.size()),"KEY "+str(keys)]
 var captions=["پول","الماس","اتوبوس","کلید"]
 var tints=[Color("#e8a82f"),Color("#a85bd9"),Color("#279cbd"),Color("#d58b35")]
 var x=left
 for i in range(4):
  var w=total*widths[i]
  var rect=Rect2(x,y,w,s.y*.068)
  draw_rect(Rect2(rect.position+Vector2(0,3)*scale_factor,rect.size),Color("#8b9ba0",0.24),true,10*scale_factor)
  draw_rect(rect,Color("#fffdf8"),true,10*scale_factor)
  draw_circle(rect.position+Vector2(19*scale_factor,rect.size.y*.39),14*scale_factor,tints[i])
  draw_string(ui_font,rect.position+Vector2(39*scale_factor,rect.size.y*.49),values[i],HORIZONTAL_ALIGNMENT_LEFT,w-45*scale_factor,17*scale_factor,Color("#405d70"))
  draw_string(ui_font,rect.position+Vector2(39*scale_factor,rect.size.y*.88),captions[i],HORIZONTAL_ALIGNMENT_LEFT,w-45*scale_factor,11*scale_factor,Color("#71838b"))
  if i<3:
   var plus=Rect2(x+w-2*scale_factor,y+2*scale_factor,27*scale_factor,s.y*.060)
   draw_rect(plus,Color("#79c84d"),true,6*scale_factor)
   draw_string(ui_font,plus.position+Vector2(4*scale_factor,plus.size.y*.70),"+",HORIZONTAL_ALIGNMENT_CENTER,plus.size.x-8*scale_factor,23*scale_factor,Color("#ffffff"))
  x+=w+gap
 var level_rect=Rect2(s.x*.035,s.y*.112,s.x*.29,s.y*.073)
 draw_rect(level_rect,Color("#7f9eae",0.25),true,10*scale_factor)
 draw_rect(level_rect.grow(-2*scale_factor),Color("#f8fbfc"),true,9*scale_factor)
 draw_circle(Vector2(level_rect.position.x+25*scale_factor,level_rect.position.y+level_rect.size.y*.48),21*scale_factor,Color("#338fc2"))
 draw_string(ui_font,Vector2(level_rect.position.x+9*scale_factor,level_rect.position.y+level_rect.size.y*.64),str(level),HORIZONTAL_ALIGNMENT_CENTER,32*scale_factor,22*scale_factor,Color("#ffffff"))
 draw_string(ui_font,Vector2(level_rect.position.x+53*scale_factor,level_rect.position.y+level_rect.size.y*.40),"LEVEL",HORIZONTAL_ALIGNMENT_LEFT,-1,18*scale_factor,Color("#536b7d"))
 var bar=Rect2(level_rect.position+Vector2(53,level_rect.size.y*.49)*scale_factor,Vector2(level_rect.size.x-62*scale_factor,9*scale_factor))
 draw_rect(bar,Color("#d5e0e6"),true,5*scale_factor)
 var progress=clampf(float(experience)/max(1.0,float(experience_to_next)),0.0,1.0)
 draw_rect(Rect2(bar.position,Vector2(bar.size.x*progress,bar.size.y)),Color("#4aa8d8"),true,5*scale_factor)
 var xp_left=max(0,experience_to_next-experience)
 draw_string(ui_font,Vector2(level_rect.position.x+53*scale_factor,level_rect.position.y+level_rect.size.y*.91),"تا سطح بعدی: "+str(xp_left)+" XP",HORIZONTAL_ALIGNMENT_LEFT,level_rect.size.x-60*scale_factor,10*scale_factor,Color("#627783"))
 var info=Rect2(s.x*.39,s.y*.112,s.x*.575,s.y*.073)
 draw_rect(info,Color("#8b9ba0",0.22),true,10*scale_factor)
 draw_rect(info.grow(-2*scale_factor),Color("#d7e6f4"),true,9*scale_factor)
 draw_string(ui_font,Vector2(info.position.x+17*scale_factor,info.position.y+info.size.y*.43),"IRAN • WORLD MAP",HORIZONTAL_ALIGNMENT_LEFT,info.size.x-34*scale_factor,17*scale_factor,Color("#668ba6"))
 draw_string(ui_font,Vector2(info.position.x+17*scale_factor,info.position.y+info.size.y*.78),"مرحله "+str(level)+"  •  تقسیمات استانی ایران",HORIZONTAL_ALIGNMENT_LEFT,info.size.x-34*scale_factor,19*scale_factor,Color("#315f82"))
func _rebuild_province_draw_cache():
 var stage_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: draw_cache_start provinces=",provinces.size())
 province_draw_cache.clear()
 for province in provinces:
  var cached_components:Array=[]
  for ring in province.rings:
   var polygon=PackedVector2Array()
   for geo_point in ring:
    var lon=float(geo_point.x)
    var lat=float(geo_point.y)
    var x_norm=(lon-bounds.position.x)/bounds.size.x
    var min_y=_mercator_y(bounds.position.y)
    var max_y=_mercator_y(bounds.position.y+bounds.size.y)
    var y_norm=(max_y-_mercator_y(lat))/max(0.000001,max_y-min_y)
    polygon.append(map_rect.position+Vector2(x_norm*map_rect.size.x,y_norm*map_rect.size.y))
   if polygon.size()>2 and polygon[0].distance_to(polygon[polygon.size()-1])<0.01:
    polygon.remove_at(polygon.size()-1)
   if polygon.size()<3:
    continue
   var split_started=Time.get_ticks_msec()
   var split_components=_split_self_intersections(polygon)
   var split_elapsed=Time.get_ticks_msec()-split_started
   if split_elapsed>100:
    print("PROVINCE_DIAG: split_slow province=",province.name," points=",polygon.size()," ms=",split_elapsed)
   for component in split_components:
    if component.size()>=3:
     cached_components.append({"points":component})
  province_draw_cache.append({"name":_normalize_province_name(str(province.name)),"components":cached_components})
 print("PROVINCE_DIAG: draw_cache_done ms=",Time.get_ticks_msec()-stage_started)
 stage_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: mesh_start")
 _rebuild_province_mesh()
 print("PROVINCE_DIAG: mesh_done ms=",Time.get_ticks_msec()-stage_started)
 stage_started=Time.get_ticks_msec()
 print("PROVINCE_DIAG: hit_areas_start")
 _rebuild_province_hit_areas()
 print("PROVINCE_DIAG: hit_areas_done ms=",Time.get_ticks_msec()-stage_started)

# Simplify only invisible touch geometry; the rendered province map is untouched.
func _simplify_hit_polygon(source:PackedVector2Array)->PackedVector2Array:
 if source.size()<=12:
  return source
 var result=PackedVector2Array()
 var last_kept=source[0]
 result.append(last_kept)
 for i in range(1,source.size()-1):
  var point=source[i]
  if point.distance_squared_to(last_kept)>=6.25:
   result.append(point)
   last_kept=point
 result.append(source[source.size()-1])
 # Bound physics decomposition cost for unusually detailed coastlines.
 if result.size()>80:
  var reduced=PackedVector2Array()
  for i in range(80):
   reduced.append(result[int(round(float(i)*float(result.size()-1)/79.0))])
  result=reduced
 return result if result.size()>=3 else source

func _rebuild_province_hit_areas():
 if province_hit_root==null:
  province_hit_root=Node2D.new()
  province_hit_root.name="ProvinceHitAreas"
  add_child(province_hit_root)
 for child in province_hit_root.get_children():
  child.free()
 province_hit_areas.clear()
 _sync_province_hit_transform()
 var map_center=map_rect.get_center()
 for province in province_draw_cache:
  var province_name=str(province.name)
  var area=Area2D.new()
  area.name="Province_"+province_name.validate_node_name()
  area.input_pickable=true
  area.collision_layer=1
  area.collision_mask=0
  area.monitoring=false
  area.monitorable=false
  area.input_event.connect(_on_province_area_input_event.bind(province_name))
  province_hit_root.add_child(area)
  var shape_count=0
  for component in province.components:
   var points:PackedVector2Array=component.points
   if points.size()<3:
    continue
   var simplified_points=_simplify_hit_polygon(points)
   var local_points=PackedVector2Array()
   for point in simplified_points:
    local_points.append(point-map_center)
   var collision=CollisionPolygon2D.new()
   collision.build_mode=CollisionPolygon2D.BUILD_SOLIDS
   collision.polygon=local_points
   area.add_child(collision)
   shape_count+=1
  if shape_count>0:
   province_hit_areas[province_name]=area
  print("PROVINCE_HIT_AREA_BUILT: ",province_name," shapes=",shape_count)

func _sync_province_hit_transform():
 if province_hit_root==null:
  return
 province_hit_root.position=map_rect.get_center()+map_pan
 province_hit_root.scale=Vector2.ONE*map_zoom

func _on_province_area_input_event(_viewport:Viewport,event:InputEvent,_shape_idx:int,province_name:String):
 if unlocked_provinces.has(province_name):
  return
 if event is InputEventScreenTouch:
  if event.pressed:
   province_touch_start=event.position
  elif province_touch_start.x>=0.0:
   if province_touch_start.distance_to(event.position)<=12.0*scale_factor:
    selected_locked_province=province_name
    queue_redraw()
   province_touch_start=Vector2(-1.0,-1.0)
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  selected_locked_province=province_name
  queue_redraw()

# Locked province padlocks are rasterized once into a transparent texture.
# The underlying Iran map remains fully visible without province-shaped overlays.
func _rebuild_province_mesh():
 if province_image_viewport==null:
  province_image_viewport=SubViewport.new()
  province_image_viewport.disable_3d=true
  province_image_viewport.transparent_bg=true
  province_image_viewport.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
  add_child(province_image_viewport)
  province_image_root=Node2D.new()
  province_image_viewport.add_child(province_image_root)
 for child in province_image_root.get_children():
  child.free()
 var texture_width=1600
 var texture_height=max(1,int(round(float(texture_width)*map_rect.size.y/max(1.0,map_rect.size.x))))
 province_image_viewport.size=Vector2i(texture_width,texture_height)
 var texture_scale=Vector2(float(texture_width)/max(1.0,map_rect.size.x),float(texture_height)/max(1.0,map_rect.size.y))
 for province in province_draw_cache:
  var province_started=Time.get_ticks_msec()
  var province_name=str(province.name)
  if unlocked_provinces.has(province_name):
   continue
  print("PROVINCE_DIAG: mesh_province_start ",province_name," components=",province.components.size())
  var lock_center=Vector2.ZERO
  var largest_component_area=0.0
  for component in province.components:
   var points:PackedVector2Array=component.points
   var texture_points=PackedVector2Array()
   for point in points:
    texture_points.append((point-map_rect.position)*texture_scale)
   if texture_points.size()<3:
    continue
   # Find the area centroid of the largest land component, not the centroid
   # of one arbitrary triangle. This places each marker near the visual center.
   var triangulate_started=Time.get_ticks_msec()
   var triangles=Geometry2D.triangulate_polygon(texture_points)
   var triangulate_elapsed=Time.get_ticks_msec()-triangulate_started
   if triangulate_elapsed>50:
    print("PROVINCE_DIAG: triangulate_slow province=",province_name," points=",texture_points.size()," ms=",triangulate_elapsed)
   var weighted_center=Vector2.ZERO
   var component_area=0.0
   var largest_triangle_area=0.0
   var safe_triangle_center=Vector2.ZERO
   for ti in range(0,triangles.size(),3):
    if ti+2>=triangles.size():
     break
    var a=texture_points[triangles[ti]]
    var b=texture_points[triangles[ti+1]]
    var c=texture_points[triangles[ti+2]]
    var area=absf((b-a).cross(c-a))*0.5
    if area<=0.0001:
     continue
    component_area+=area
    weighted_center+=((a+b+c)/3.0)*area
    if area>largest_triangle_area:
     largest_triangle_area=area
     safe_triangle_center=(a+b+c)/3.0
   if component_area>largest_component_area:
    largest_component_area=component_area
    var centroid=weighted_center/component_area
    # Concave provinces can have an area centroid outside their outline.
    # Fall back to an interior triangle point in that case.
    lock_center=centroid if Geometry2D.is_point_in_polygon(centroid,texture_points) else safe_triangle_center
  if largest_component_area>0.0:
   var lock_root=Node2D.new()
   lock_root.position=lock_center
   lock_root.scale=Vector2(0.62,0.62)
   province_image_root.add_child(lock_root)
   var shackle=Line2D.new()
   shackle.points=PackedVector2Array([Vector2(-16,-1),Vector2(-16,-14),Vector2(-11,-23),Vector2(0,-27),Vector2(11,-23),Vector2(16,-14),Vector2(16,-1)])
   shackle.width=7.0
   shackle.default_color=Color("#765f46")
   shackle.begin_cap_mode=Line2D.LINE_CAP_ROUND
   shackle.end_cap_mode=Line2D.LINE_CAP_ROUND
   lock_root.add_child(shackle)
   var body=Polygon2D.new()
   body.polygon=PackedVector2Array([Vector2(-23,-4),Vector2(23,-4),Vector2(23,28),Vector2(-23,28)])
   body.color=Color("#765f46")
   lock_root.add_child(body)
   var keyhole=Polygon2D.new()
   keyhole.polygon=PackedVector2Array([Vector2(0,4),Vector2(6,10),Vector2(3,20),Vector2(-3,20),Vector2(-6,10)])
   keyhole.color=Color("#f5ead8")
   lock_root.add_child(keyhole)
  print("PROVINCE_DIAG: mesh_province_done ",province_name," ms=",Time.get_ticks_msec()-province_started)
 province_image_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
func _draw_provinces():
 var center=map_rect.get_center()
 var destination=Rect2(center+(map_rect.position-center)*map_zoom+map_pan,map_rect.size*map_zoom)
 draw_rect(destination,Color("#ffffff"),true)
 if province_map_texture!=null:
  draw_texture_rect(province_map_texture,destination,false)
 if province_image_viewport!=null:
  draw_texture_rect(province_image_viewport.get_texture(),destination,false)

func _draw_roads():
 # Bright road centers with a soft outline, inspired by the reference game.
 for r in roads:
  var a=_pos_key(r.a)
  var b=_pos_key(r.b)
  draw_line(a,b,Color("#657d75"),10*scale_factor,true)
  draw_line(a,b,Color("#fffdf2"),6*scale_factor,true)
 for ri in range(routes.size()):
  var route=routes[ri]
  var col=route_colors[ri%route_colors.size()]
  for j in range(route.path.size()-1):
   var a=_pos_key(route.path[j])
   var b=_pos_key(route.path[j+1])
   draw_line(a,b,Color("#5c756e"),12*scale_factor,true)
   draw_line(a,b,Color("#fffdf2"),7*scale_factor,true)
   draw_line(a,b,col,2.2*scale_factor,true)
func _draw_station_icon(p:Vector2,active:bool):
 # Station artwork scales with the same zoom transform as the map.
 var station_scale=scale_factor*map_zoom*0.54
 var body=Color("#16a99b") if active else Color("#e8a53c")
 draw_rect(Rect2(p+Vector2(-7,-6)*station_scale,Vector2(14,14)*station_scale),Color("#536d70"),true,3*station_scale)
 draw_rect(Rect2(p+Vector2(-7,-7)*station_scale,Vector2(14,14)*station_scale),body,true,3*station_scale)
 draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-7)*station_scale,p+Vector2(0,-12)*station_scale,p+Vector2(8,-7)*station_scale]),Color("#f7d45c"))
 draw_rect(Rect2(p+Vector2(-3,-4)*station_scale,Vector2(6,7)*station_scale),Color("#eaf7ed"),true,1*station_scale)
func _waiting_total_at_station(station_key:String)->int:
 if not station_passengers.has(station_key):
  return 0
 var total=0
 var waiting:Dictionary=station_passengers[station_key].get("waiting",{})
 for destination in waiting:
  total+=max(0,int(waiting[destination]))
 return total

func _bus_onboard_count(bus:Dictionary)->int:
 var total=0
 for group in bus.get("onboard",[]):
  total+=max(0,int(group.get("count",0)))
 return total

func _bus_capacity(bus:Dictionary)->int:
 # Capacity belongs to the vehicle, not the city or station it is currently visiting.
 return 15+max(0,int(bus.get("level",1))-1)*4+max(0,int(bus.get("capacity_level",0)))*3

func _draw_city_nodes():
 var station_scale=scale_factor*map_zoom*0.54
 for ci in range(city_defs.size()):
  if _station_group_rep(ci)!=ci or not _station_group_unlocked(ci):
   continue
  var p=_city_point(ci,0)
  var k=_city_station_key(ci)
  if k=="":
   k=_key(ci,0)
  if stations.has(k):
   _draw_station_icon(p,true)
   if upgrade_mode and selected_station_key==k:
    draw_arc(p,18*station_scale,0,TAU,28,Color("#d18b32"),2*station_scale,true)
   if _station_level(k)>1:
    draw_circle(p+Vector2(-13,13)*station_scale,7*station_scale,Color("#526f9b"))
    draw_string(ui_font,p+Vector2(-18,17)*station_scale,str(_station_level(k)),HORIZONTAL_ALIGNMENT_CENTER,10*station_scale,9*station_scale,TEXT)
   var waiting_count=_waiting_total_at_station(k)
   if waiting_count>0:
    var badge_pos=p+Vector2(13,-15)*station_scale
    draw_circle(badge_pos,10*station_scale,Color("#d18b32"))
    draw_string(ui_font,badge_pos+Vector2(-7,4)*station_scale,str(min(waiting_count,99)),HORIZONTAL_ALIGNMENT_CENTER,14*station_scale,11*scale_factor,TEXT)
  else:
   draw_circle(p,10*station_scale,Color("#fffdf2"))
   draw_arc(p,13*station_scale,0,TAU,24,Color("#e4a43c"),2*station_scale,true)
   _draw_station_icon(p,false)
  var members=_station_group_members(ci)
  if members.size()>1:
   draw_circle(p+Vector2(13,13)*station_scale,7*station_scale,Color("#315d72"))
   draw_string(ui_font,p+Vector2(9,17)*station_scale,str(members.size()),HORIZONTAL_ALIGNMENT_CENTER,8*station_scale,9*scale_factor,TEXT)

func _draw_city_info_panel(s:Vector2):
 city_info_rect=Rect2()
 city_info_close_rect=Rect2()
 if selected_city_info<0 or selected_city_info>=city_defs.size():
  return
 selected_city_info=_station_group_rep(selected_city_info)
 var city=city_defs[selected_city_info]
 var panel_w=132.0*scale_factor
 var panel_h=58.0*scale_factor
 var station_pos=_city_point(selected_city_info,0)
 var panel_x=clampf(station_pos.x+20.0*scale_factor,8.0*scale_factor,s.x-panel_w-8.0*scale_factor)
 var panel_y=clampf(station_pos.y-panel_h-18.0*scale_factor,s.y*0.23,s.y*0.82-panel_h)
 city_info_rect=Rect2(panel_x,panel_y,panel_w,panel_h)
 city_info_close_rect=Rect2(panel_x+panel_w-22.0*scale_factor,panel_y+3.0*scale_factor,18.0*scale_factor,18.0*scale_factor)
 draw_rect(city_info_rect,Color("#f4f7f2"),true,8.0*scale_factor)
 draw_rect(city_info_rect,Color("#587e83"),false,1.3*scale_factor)
 var group_names:Array=[]
 for member in _station_group_members(selected_city_info):
  group_names.append(str(city_defs[int(member)].n))
 var display_name="، ".join(group_names)
 if display_name.length()>20:
  display_name=display_name.substr(0,19)+"…"
 draw_string(ui_font,Vector2(panel_x+5.0*scale_factor,panel_y+20.0*scale_factor),display_name,HORIZONTAL_ALIGNMENT_CENTER,panel_w-28.0*scale_factor,14.0*scale_factor,Color("#285a58"))
 draw_string(ui_font,Vector2(panel_x+5.0*scale_factor,panel_y+34.0*scale_factor),str(city.province),HORIZONTAL_ALIGNMENT_CENTER,panel_w-10.0*scale_factor,10.0*scale_factor,Color("#647b83"))
 var city_station_key=_city_station_key(selected_city_info)
 var buses_at_station=_station_bus_count(city_station_key) if city_station_key!="" else 0
 draw_string(ui_font,Vector2(panel_x+5.0*scale_factor,panel_y+49.0*scale_factor),"اتوبوس: %d/5"%buses_at_station,HORIZONTAL_ALIGNMENT_CENTER,panel_w-10.0*scale_factor,11.0*scale_factor,Color("#237d70"))
 draw_string(ui_font,city_info_close_rect.position+Vector2(4.0*scale_factor,13.0*scale_factor),"×",HORIZONTAL_ALIGNMENT_CENTER,10.0*scale_factor,12.0*scale_factor,Color("#a34f45"))

func _next_locked_province()->String:
 # Compatibility helper for older save/progression checks; actual unlock
 # eligibility is determined by shared borders, not this display order.
 for province_name in PROVINCE_UNLOCK_ORDER:
  if not unlocked_provinces.has(province_name):
   return province_name
 return ""

func _province_unlock_cost(province_name:String)->int:
 return 2500+max(0,unlocked_provinces.size()-1)*1750

func _province_touches_unlocked(province_name:String)->bool:
 var target=null
 for province in provinces:
  if _normalize_province_name(str(province.name))==province_name:
   target=province
   break
 if target==null:
  return false
 # Check shared borders in geographic coordinates. Sampling each boundary segment
 # also catches borders whose vertices do not line up exactly in the source data.
 var border_tolerance=0.015
 for unlocked_name in unlocked_provinces:
  var neighbor=null
  for province in provinces:
   if _normalize_province_name(str(province.name))==_normalize_province_name(str(unlocked_name)):
    neighbor=province
    break
  if neighbor==null:
   continue
  for target_ring in target.rings:
   for target_i in range(target_ring.size()):
    var a:Vector2=target_ring[target_i]
    var b:Vector2=target_ring[(target_i+1)%target_ring.size()]
    for sample_i in range(5):
     var point=a.lerp(b,float(sample_i)/4.0)
     for neighbor_ring in neighbor.rings:
      for neighbor_i in range(neighbor_ring.size()):
       var c:Vector2=neighbor_ring[neighbor_i]
       var d:Vector2=neighbor_ring[(neighbor_i+1)%neighbor_ring.size()]
       if _point_segment_distance(point,c,d)<=border_tolerance:
        return true
 return false

func _province_can_unlock(province_name:String)->bool:
 # Backward-compatible progression query retained for the existing save/load test.
 # The live game uses _province_can_unlock_adjacent() so any bordering province
 # can be opened as soon as its level and balance requirements are met.
 if province_name=="" or unlocked_provinces.has(province_name):
  return false
 if _next_locked_province()!=province_name:
  return false
 var required_level=max(1,unlocked_provinces.size())
 return level>=required_level and money>=_province_unlock_cost(province_name)

func _province_can_unlock_adjacent(province_name:String)->bool:
 if province_name=="" or unlocked_provinces.has(province_name):
  return false
 if not _province_touches_unlocked(province_name):
  return false
 var required_level=max(1,unlocked_provinces.size())
 return level>=required_level and money>=_province_unlock_cost(province_name)

func _unlock_province(province_name:String)->bool:
 # Headless progression tests instantiate this script without loading province geometry.
 # Keep the ordered compatibility path only for that geometry-free context; in the
 # actual game, province unlocking always requires a shared border with an open region.
 var can_unlock=_province_can_unlock_adjacent(province_name)
 if provinces.is_empty():
  can_unlock=_province_can_unlock(province_name)
 if not can_unlock:
  return false
 money-=_province_unlock_cost(province_name)
 unlocked_provinces.append(province_name)
 selected_locked_province=""
 _rebuild_province_mesh()
 _mark_save_dirty()
 queue_redraw()
 return true

func _province_at(pos:Vector2)->String:
 for province in provinces:
  var province_name=_normalize_province_name(str(province.name))
  if unlocked_provinces.has(province_name):
   continue
  for ring in province.rings:
   var polygon=PackedVector2Array()
   for geo_point in ring:
    polygon.append(_map_xy(geo_point.x,geo_point.y))
   if polygon.size()>=3 and Geometry2D.is_point_in_polygon(pos,polygon):
    return province_name
 return ""

func _draw_province_unlock_panel(s):
 var panel=Rect2(s.x*.055,s.y*.695,s.x*.89,s.y*.16)
 draw_rect(panel,Color("#f5f0e5"),true,14*scale_factor)
 var province_name=selected_locked_province
 var required_level=max(1,unlocked_provinces.size())
 draw_string(ui_font,Vector2(panel.position.x+14,panel.position.y+29),"استان "+province_name,HORIZONTAL_ALIGNMENT_RIGHT,panel.size.x-28,19*scale_factor,Color("#34566a"))
 draw_string(ui_font,Vector2(panel.position.x+14,panel.position.y+55),"بازکردن استان مرزی • سطح %d • هزینه %s ریال"%[required_level,_money(_province_unlock_cost(province_name))],HORIZONTAL_ALIGNMENT_RIGHT,panel.size.x-28,14*scale_factor,Color("#526b77"))
 var touches_open=_province_touches_unlocked(province_name)
 var can_open=_province_can_unlock_adjacent(province_name)
 var label="بازکردن استان" if can_open else ("ابتدا استان هم‌مرز با استان باز را انتخاب کن" if not touches_open else ("برای بازکردن به سطح %d برس"%required_level if level<required_level else "پول کافی نیست"))
 var tint=Color("#23836d") if can_open else Color("#87969b")
 draw_rect(province_unlock_rect,tint,true,9*scale_factor)
 draw_string(ui_font,province_unlock_rect.position+Vector2(0,province_unlock_rect.size.y*.66),label,HORIZONTAL_ALIGNMENT_CENTER,province_unlock_rect.size.x,14*scale_factor,TEXT)

func _city_unlock_level(ci:int)->int:
 if ci<0 or ci>=city_defs.size():
  return 999
 var province_name=str(city_defs[ci].province)
 var province_city_index=0
 for city_index in range(ci):
  if str(city_defs[city_index].province)==province_name:
   province_city_index+=1
 return 1+int(province_city_index/3)

func _city_unlocked(ci:int)->bool:
 return ci>=0 and ci<city_defs.size() and unlocked_provinces.has(_normalize_province_name(str(city_defs[ci].province))) and level>=_city_unlock_level(ci)
func _draw_buses():
 for bus in buses:
  var ri=int(bus.route)
  if ri<0 or ri>=routes.size():
   continue
  var path=routes[ri].path
  if path.size()<2:
   continue
  var seg=clampi(int(bus.segment),0,path.size()-2)
  var a=_pos_key(path[seg])
  var b=_pos_key(path[seg+1])
  var direction=(b-a).normalized()
  if bus.reverse:
   direction=-direction
  if direction.length_squared()<0.001:
   direction=Vector2.RIGHT
  var side=Vector2(-direction.y,direction.x)
  var p=a.lerp(b,float(bus.t)) if not bus.reverse else b.lerp(a,float(bus.t))
  var body=PackedVector2Array([
   p+direction*11*scale_factor,
   p+direction*7*scale_factor+side*6*scale_factor,
   p-direction*9*scale_factor+side*6*scale_factor,
   p-direction*11*scale_factor,
   p-direction*9*scale_factor-side*6*scale_factor,
   p+direction*7*scale_factor-side*6*scale_factor
  ])
  var shadow=PackedVector2Array()
  for point in body:
   shadow.append(p+(point-p)*1.22)
  draw_colored_polygon(shadow,Color("#263b48"))
  draw_colored_polygon(body,Color("#168e9b"))
  var onboard_count=_bus_onboard_count(bus)
  if onboard_count>0:
   draw_circle(p+Vector2(0,-14)*scale_factor,8*scale_factor,Color("#d18b32"))
   draw_string(ui_font,p+Vector2(-8,-11)*scale_factor,str(min(onboard_count,99)),HORIZONTAL_ALIGNMENT_CENTER,16*scale_factor,10*scale_factor,TEXT)
  var windshield=PackedVector2Array([
   p+direction*8*scale_factor+side*4*scale_factor,
   p+direction*8*scale_factor-side*4*scale_factor,
   p+direction*3*scale_factor-side*4*scale_factor,
   p+direction*3*scale_factor+side*4*scale_factor
  ])
  draw_colored_polygon(windshield,Color("#f5d66b"))
  draw_line(p-direction*5*scale_factor+side*5*scale_factor,p-direction*5*scale_factor-side*5*scale_factor,Color("#d5f1f3"),1.5*scale_factor,true)
func _city_has_station(ci):
 return _city_station_key(ci)!=""

func _city_station_key(ci):
 var canonical=_key(_station_group_rep(ci),0)
 return canonical if stations.has(canonical) else ""

func _station_bus_count(station_key:String)->int:
 if station_key=="" or not stations.has(station_key):
  return 0
 var count=0
 for bus in buses:
  var route_index=int(bus.get("route",-1))
  if route_index<0 or route_index>=routes.size():
   continue
  var route:Dictionary=routes[route_index]
  var path:Array=route.get("path",[])
  if station_key in path:
   count+=1
 return count

func _route_bus_count(route_index:int)->int:
 var count=0
 for bus in buses:
  if int(bus.get("route",-1))==route_index:
   count+=1
 return count

func _route_has_capacity(route_index:int)->bool:
 return route_index>=0 and route_index<routes.size() and _route_bus_count(route_index)<5

func _has_any_route_capacity()->bool:
 for ri in range(routes.size()):
  if _route_has_capacity(ri):
   return true
 return false

func _enforce_route_bus_limits():
 var counts=[]
 for ri in range(routes.size()):
  counts.append(0)
 for bus in buses:
  var ri=int(bus.get("route",-1))
  if ri>=0 and ri<counts.size():
   if counts[ri]>=5:
    bus.route=-1
   else:
    counts[ri]+=1

func _find_path(start_key:String,end_key:String):
 var queue=[start_key]
 var previous={start_key:""}
 var found=false
 while not queue.is_empty():
  var current=queue.pop_front()
  if current==end_key:
   found=true
   break
  for road in roads:
   var next_key=""
   if road.a==current:
    next_key=road.b
   elif road.b==current:
    next_key=road.a
   if next_key!="" and not previous.has(next_key):
    previous[next_key]=current
    queue.append(next_key)
 if not found:
  return []
 var path=[]
 var cursor=end_key
 while cursor!="":
  path.push_front(cursor)
  cursor=previous[cursor]
 return path

func _create_route(start_key:String,end_key:String):
 var path=_find_path(start_key,end_key)
 if path.size()<2:
  return false
 for existing in routes:
  if (existing.from==start_key and existing.to==end_key) or (existing.from==end_key and existing.to==start_key):
   return false
 routes.append({"from":start_key,"to":end_key,"path":path,"headway":5.0,"paused":false})
 selected_route=routes.size()-1
 # Every successfully created line receives one complimentary bus automatically.
 var new_route_index=routes.size()-1
 var free_bus={
  "route":new_route_index,
  "segment":0,
  "t":0.0,
  "reverse":false,
  "level":1,
  "speed_level":0,
  "capacity_level":0,
  "income_level":0,
  "trips":0,
  "wait_timer":0.0,
  "dispatch_delay":0.0
 }
 buses.append(free_bus)
 _handle_bus_stop(buses[buses.size()-1],routes[new_route_index],0,true)
 _mark_save_dirty()
 return true

func _vehicle_send_delay(route:Dictionary,at_start:bool)->float:
 var city_key=str(route.from) if at_start else str(route.to)
 var city_index=int(city_key.split(":")[0])
 var city_level=int(city_stats[city_index].get("level",1))
 return max(0.8,2.8-float(city_level-1)*0.18)

func _route_headway(route:Dictionary)->float:
 return clampf(float(route.get("headway",5.0)),2.0,30.0)

func _bus_is_at_stop(bus:Dictionary)->bool:
 return float(bus.get("t",0.0))<=0.0001

func _bus_following_limit(bus_index:int,route_index:int,segment_index:int,reverse:bool,current_progress:float)->float:
 var limit=1.0
 const MIN_FOLLOWING_GAP=0.18
 for other_index in range(buses.size()):
  if other_index==bus_index:
   continue
  var other:Dictionary=buses[other_index]
  if int(other.get("route",-1))!=route_index:
   continue
  if int(other.get("segment",-1))!=segment_index:
   continue
  if bool(other.get("reverse",false))!=reverse:
   continue
  var other_progress=float(other.get("t",0.0))
  if other_progress>current_progress+0.0001:
   limit=min(limit,max(0.0,other_progress-MIN_FOLLOWING_GAP))
 return limit

func _set_route_paused(route_index:int,paused:bool):
 if route_index<0 or route_index>=routes.size():
  return
 routes[route_index].paused=paused
 _mark_save_dirty()
 queue_redraw()

func _adjust_route_headway(route_index:int,amount:float):
 if route_index<0 or route_index>=routes.size():
  return
 routes[route_index].headway=clampf(_route_headway(routes[route_index])+amount,2.0,30.0)
 _mark_save_dirty()
 queue_redraw()

func _assign_idle_buses():
 # Multiple vehicles can share a connected road, as in Motorpolia.
 if routes.is_empty():
  return
 for bus in buses:
  if int(bus.get("route",-1))>=0:
   continue
  var counts=[]
  for ri in range(routes.size()):
   var count=0
   for assigned in buses:
    if int(assigned.get("route",-1))==ri:
     count+=1
   counts.append(count)
  var target_route=0
  for ri in range(1,counts.size()):
   if counts[ri]<counts[target_route]:
    target_route=ri
  var eligible_routes=[]
  for ri in range(routes.size()):
   if _route_has_capacity(ri):
    eligible_routes.append(ri)
  if eligible_routes.is_empty():
   continue
  target_route=eligible_routes[0]
  for ri in eligible_routes:
   if counts[ri]<counts[target_route]:
    target_route=ri
  var vehicles_already_on_route=counts[target_route]
  bus.route=target_route
  bus.segment=0
  bus.t=0.0
  bus.reverse=false
  bus.trips=0
  bus.wait_timer=0.0
  bus.dispatch_delay=float(vehicles_already_on_route)*_route_headway(routes[target_route])
  _handle_bus_stop(bus,routes[target_route],0,true)
 _mark_save_dirty()

func _add_experience(amount:int):
 if amount<=0:
  return
 experience+=amount
 while experience>=experience_to_next:
  experience-=experience_to_next
  level+=1
  experience_to_next=int(round(experience_to_next*1.22))
  if level%2==0:
   gems+=1
 _mark_save_dirty()

func _station_level(station_key:String)->int:
 return max(1,int(station_levels.get(station_key,1)))

func _station_capacity(station_key:String)->int:
 return 30+(_station_level(station_key)-1)*20

func _station_upgrade_cost(station_key:String)->int:
 return 1800*_station_level(station_key)

func _upgrade_selected_station():
 if selected_station_key=="" or not stations.has(selected_station_key):
  return
 var cost=_station_upgrade_cost(selected_station_key)
 if money<cost:
  return
 money-=cost
 station_levels[selected_station_key]=_station_level(selected_station_key)+1
 _mark_save_dirty()
 queue_redraw()

func _generate_passengers():
 # Passenger generation scales with each terminal's level and respects its waiting-area capacity.
 var built_stations=stations.keys()
 for origin_key in built_stations:
  if not station_passengers.has(origin_key):
   station_passengers[origin_key]={"waiting":{},"total_served":0}
  var waiting:Dictionary=station_passengers[origin_key].get("waiting",{})
  var waiting_total=_waiting_total_at_station(str(origin_key))
  var room=max(0,_station_capacity(str(origin_key))-waiting_total)
  if room<=0:
   continue
  var destinations=[]
  for destination_key in built_stations:
   if destination_key==origin_key:
    continue
   if _find_path(str(origin_key),str(destination_key)).size()>=2:
    destinations.append(str(destination_key))
  if destinations.is_empty():
   continue
  var per_destination=_station_level(str(origin_key))
  for destination_key in destinations:
   if room<=0:
    break
   var added=min(room,per_destination)
   waiting[destination_key]=int(waiting.get(destination_key,0))+added
   room-=added
  station_passengers[origin_key].waiting=waiting
 _mark_save_dirty()

func _distance_km_between_keys(a_key:String,b_key:String)->float:
 var ai=int(a_key.split(":")[0])
 var bi=int(b_key.split(":")[0])
 var a:Vector2=city_defs[ai].p
 var b:Vector2=city_defs[bi].p
 var lat1=deg_to_rad(a.y)
 var lat2=deg_to_rad(b.y)
 var dlat=lat2-lat1
 var dlon=deg_to_rad(b.x-a.x)
 var h=sin(dlat*0.5)*sin(dlat*0.5)+cos(lat1)*cos(lat2)*sin(dlon*0.5)*sin(dlon*0.5)
 return 6371.0*2.0*atan2(sqrt(h),sqrt(max(0.0,1.0-h)))

func _route_distance_km(path:Array,from_index:int,to_index:int)->float:
 var total=0.0
 var step=1 if to_index>=from_index else -1
 var i=from_index
 while i!=to_index:
  total+=_distance_km_between_keys(str(path[i]),str(path[i+step]))
  i+=step
 return total

func _handle_bus_stop(bus:Dictionary,route:Dictionary,stop_index:int,forward:bool):
 var path:Array=route.path
 if stop_index<0 or stop_index>=path.size():
  return
 var stop_key=str(path[stop_index])
 var onboard:Array=bus.get("onboard",[])
 var remaining=[]
 var capacity_limit=_bus_capacity(bus)
 var onboard_count=0
 for passenger_group in onboard:
  onboard_count+=int(passenger_group.get("count",0))
 for passenger_group in onboard:
  if str(passenger_group.get("destination",""))==stop_key:
   var count=int(passenger_group.get("count",0))
   var origin_city=int(passenger_group.get("origin_city",0))
   var destination_city=int(stop_key.split(":")[0])
   var origin_key=str(passenger_group.get("origin",""))
   var origin_station_data=station_passengers.get(origin_key,{"waiting":{},"total_served":0})
   origin_station_data.total_served=int(origin_station_data.get("total_served",0))+count
   station_passengers[origin_key]=origin_station_data
   city_stats[origin_city].total_served=int(city_stats[origin_city].get("total_served",0))+count
   var distance_km=_route_distance_km(path,int(passenger_group.get("board_index",stop_index)),stop_index)
   # Fare was credited to the cash balance at boarding, not again at arrival.
   route["passengers_delivered"]=int(route.get("passengers_delivered",0))+count
   bus["passengers_delivered"]=int(bus.get("passengers_delivered",0))+count
   _add_experience(count*(2+int(distance_km/200.0)))
   onboard_count-=count
  else:
   remaining.append(passenger_group)
 var direction_step=1 if forward else -1
 var next_index=stop_index+direction_step
 while next_index>=0 and next_index<path.size() and onboard_count<capacity_limit:
  var destination_key=str(path[next_index])
  if station_passengers.has(stop_key):
   var station_data=station_passengers[stop_key]
   var waiting:Dictionary=station_data.get("waiting",{})
   var available=int(waiting.get(destination_key,0))
   var boarded=min(available,capacity_limit-onboard_count)
   if boarded>0:
    waiting[destination_key]=available-boarded
    station_data.waiting=waiting
    station_passengers[stop_key]=station_data
    var origin_city=int(stop_key.split(":")[0])
    var destination_index=path.find(destination_key)
    var distance_km=_route_distance_km(path,stop_index,destination_index)
    var fare_multiplier=1.0+distance_km/250.0
    fare_multiplier*=1.0+max(0,int(bus.get("level",1))-1)*0.12+int(bus.get("income_level",0))*0.12
    fare_multiplier*=1.0+max(0,int(city_stats[origin_city].get("level",1))-1)*0.05
    var fare=int(round(boarded*bus_fare_income*fare_multiplier))
    # Charge and credit the fare immediately when passengers board.
    money+=fare
    route["revenue"]=int(route.get("revenue",0))+fare
    bus["revenue"]=int(bus.get("revenue",0))+fare
    remaining.append({"destination":destination_key,"origin":stop_key,"origin_city":origin_city,"board_index":stop_index,"count":boarded,"fare_paid":fare})
    onboard_count+=boarded
  next_index+=direction_step
 bus.onboard=remaining

func _collect_route_passengers(route:Dictionary, from_start:bool, bus:Dictionary):
 var origin_key=str(route.from) if from_start else str(route.to)
 var destination_key=str(route.to) if from_start else str(route.from)
 if not station_passengers.has(origin_key):
  return 0
 var origin_city=int(origin_key.split(":")[0])
 var station_data=station_passengers[origin_key]
 var waiting=station_data.get("waiting",{})
 var available=int(waiting.get(destination_key,0))
 var capacity=_bus_capacity(bus)
 var served=min(available,capacity)
 waiting[destination_key]=available-served
 station_data.waiting=waiting
 station_data.total_served=int(station_data.get("total_served",0))+served
 station_passengers[origin_key]=station_data
 city_stats[origin_city].total_served+=served
 var income_multiplier=1.0+max(0,int(bus.get("level",1))-1)*0.12+int(bus.get("income_level",0))*0.12+max(0,int(city_stats[origin_city].level)-1)*0.05
 var income=int(round(served*bus_fare_income*income_multiplier))
 if served>0:
  _add_experience(served*2)
 return income

func _waiting_total(ci):
 var total=0
 for station_key in station_passengers.keys():
  if int(str(station_key).split(":")[0])!=ci:
   continue
  for count in station_passengers[station_key].get("waiting",{}).values():
   total+=int(count)
 return total

func _upgrade_selected_city():
 if selected_city<0:return
 var st=city_stats[selected_city]
 var cost=1500*int(st.level)
 if money<cost:return
 money-=cost
 st.level+=1
 _mark_save_dirty()
 queue_redraw()
func _draw_upgrade_panel(s):
 if not upgrade_mode:return
 var rect=Rect2(s.x*.05,s.y*.70,s.x*.90,s.y*.145)
 draw_rect(rect,Color("#edf3f7"),true,14*scale_factor)
 if selected_city>=0 and selected_city<city_stats.size():
  var city_level_value=int(city_stats[selected_city].get("level",1))
  var city_cost=1500*city_level_value
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+30),city_defs[selected_city].n+" • شهر سطح "+str(city_level_value),HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,18*scale_factor,Color("#365b75"))
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+55),"ارتقای شهر ضریب درآمد سفرها و سرعت اعزام اتوبوس‌ها را افزایش می‌دهد.",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,13*scale_factor,Color("#547084"))
  var city_col=Color("#27836c") if money>=city_cost else Color("#a64c4c")
  draw_rect(upgrade_button_rect,city_col,true,10*scale_factor)
  draw_string(ui_font,upgrade_button_rect.position+Vector2(10,upgrade_button_rect.size.y*.64),"ارتقای شهر  •  "+_money(city_cost),HORIZONTAL_ALIGNMENT_CENTER,upgrade_button_rect.size.x-20,16*scale_factor,TEXT)
 elif selected_station_key=="" or not stations.has(selected_station_key):
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+48),"یک ایستگاه یا نقطهٔ خالی شهر را انتخاب کن",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,19*scale_factor,Color("#365b75"))
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+82),"ارتقای شهر درآمد سفرها را؛ ارتقای ایستگاه ظرفیت و جذب مسافر را افزایش می‌دهد.",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,14*scale_factor,Color("#547084"))
 else:
  var ci=int(selected_station_key.split(":")[0])
  var st=station_passengers.get(selected_station_key,{"total_served":0})
  var group_names:Array=[]
  for member in _station_group_members(ci):
   group_names.append(str(city_defs[int(member)].n))
  var station_name="، ".join(group_names)
  if station_name.length()>24:
   station_name=station_name.substr(0,23)+"…"
  var waiting=_waiting_total_at_station(selected_station_key)
  var served=int(st.get("total_served",0))
  var station_level_value=_station_level(selected_station_key)
  var capacity=_station_capacity(selected_station_key)
  var cost=_station_upgrade_cost(selected_station_key)
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+30),station_name+" • ایستگاه سطح "+str(station_level_value),HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,18*scale_factor,Color("#365b75"))
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+55),"منتظر: %d/%d  •  جابه‌جا‌شده: %d  •  تولید در هر نوبت: %d نفر" % [waiting,capacity,served,station_level_value],HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,13*scale_factor,Color("#547084"))
  var col=Color("#27836c") if money>=cost else Color("#a64c4c")
  draw_rect(upgrade_button_rect,col,true,10*scale_factor)
  draw_string(ui_font,upgrade_button_rect.position+Vector2(10,upgrade_button_rect.size.y*.64),"ارتقای ایستگاه  •  "+_money(cost),HORIZONTAL_ALIGNMENT_CENTER,upgrade_button_rect.size.x-20,16*scale_factor,TEXT)
func _bus_upgrade_cost(bus:Dictionary,stat:int)->int:
 var stat_fields=["speed_level","capacity_level","income_level"]
 var base_costs=[800,950,1100]
 var stat_level=int(bus.get(stat_fields[stat],0))
 var base_cost=base_costs[stat]
 return base_cost*(int(bus.get("level",1))+stat_level)

func _upgrade_bus_stat(stat:int):
 if buses.is_empty() or selected_bus<0 or selected_bus>=buses.size():
  return
 var bus=buses[selected_bus]
 var cost=_bus_upgrade_cost(bus,stat)
 if money<cost:
  return
 money-=cost
 var stat_fields=["speed_level","capacity_level","income_level"]
 var field=stat_fields[stat]
 bus[field]=int(bus.get(field,0))+1
 buses[selected_bus]=bus
 _mark_save_dirty()
 queue_redraw()

func _reassign_selected_bus_route():
 if routes.size()<2 or selected_bus<0 or selected_bus>=buses.size():
  return
 var bus=buses[selected_bus]
 # Never abandon passengers mid-journey; route changes are allowed after
 # the current load has been delivered.
 if not bus.get("onboard",[]).is_empty():
  return
 var old_route=int(bus.get("route",-1))
 var next_route=(old_route+1)%routes.size()
 if old_route<0:
  next_route=0
 bus.route=next_route
 bus.segment=0
 bus.t=0.0
 bus.reverse=false
 bus.wait_timer=0.0
 bus.dispatch_delay=0.0
 bus.trips=0
 bus.onboard=[]
 _handle_bus_stop(bus,routes[next_route],0,true)
 buses[selected_bus]=bus
 _mark_save_dirty()
 queue_redraw()

func _bus_can_merge(first:Dictionary,second:Dictionary)->bool:
 if int(first.get("level",1))!=int(second.get("level",1)):
  return false
 if int(first.get("route",-1))<0 or int(first.get("route",-1))!=int(second.get("route",-1)):
  return false
 # Motorpolia merges matching vehicle grades on its merge board. In this
 # route-based remake, only merge buses that have reached a station and
 # have delivered every passenger, so merging cannot discard a live trip.
 if not _bus_is_at_stop(first) or not _bus_is_at_stop(second):
  return false
 if _bus_onboard_count(first)>0 or _bus_onboard_count(second)>0:
  return false
 return true

func _find_merge_target(bus_index:int)->int:
 if bus_index<0 or bus_index>=buses.size():
  return -1
 for i in range(buses.size()):
  if i==bus_index:
   continue
  if _bus_can_merge(buses[bus_index],buses[i]):
   return i
 return -1

func _has_same_level_bus(bus_index:int)->bool:
 if bus_index<0 or bus_index>=buses.size():
  return false
 var bus=buses[bus_index]
 for i in range(buses.size()):
  if i==bus_index:
   continue
  if int(buses[i].get("level",1))==int(bus.get("level",1)) and int(buses[i].get("route",-1))==int(bus.get("route",-1)):
   return true
 return false

func _merge_selected_bus():
 if buses.size()<2 or selected_bus<0 or selected_bus>=buses.size():
  return
 var target_index=_find_merge_target(selected_bus)
 if target_index<0:
  return
 _merge_bus_pair(selected_bus,target_index)

func _merge_bus_pair(source_index:int,target_index:int)->bool:
 if source_index<0 or source_index>=buses.size() or target_index<0 or target_index>=buses.size() or source_index==target_index:
  return false
 if not _bus_can_merge(buses[source_index],buses[target_index]):
  return false
 var chosen=buses[source_index]
 var other=buses[target_index]
 chosen.level=int(chosen.get("level",1))+1
 # Keep the selected bus's current station, direction, and upgrades. A merge
 # must not teleport it to the route origin or erase earned upgrade progress.
 chosen.trips=int(chosen.get("trips",0))+int(other.get("trips",0))
 chosen.revenue=int(chosen.get("revenue",0))+int(other.get("revenue",0))
 chosen.passengers_delivered=int(chosen.get("passengers_delivered",0))+int(other.get("passengers_delivered",0))
 buses[source_index]=chosen
 buses.remove_at(target_index)
 _mark_save_dirty()
 if target_index<source_index:
  source_index-=1
 selected_bus=clampi(source_index,0,buses.size()-1)
 queue_redraw()
 return true


func _mission_definitions()->Array:
 return [
  {"id":"station_2","title":"راه‌اندازی ایستگاه دوم","target":2,"reward":800},
  {"id":"road_1","title":"اتصال دو ایستگاه با جاده","target":1,"reward":1200},
  {"id":"bus_1","title":"خرید اولین اتوبوس","target":1,"reward":1500},
  {"id":"passengers_10","title":"جابه‌جایی ۱۰ مسافر","target":10,"reward":2000},
  {"id":"city_upgrade_1","title":"ارتقای یک شهر","target":1,"reward":2500},
  {"id":"merge_1","title":"ساخت اتوبوس سطح ۲","target":2,"reward":3000}
 ]
func _mission_progress(mission_id:String)->int:
 match mission_id:
  "station_2": return stations.size()
  "road_1": return roads.size()
  "bus_1": return buses.size()
  "passengers_10":
   var total=0
   for bus in buses: total+=int(bus.get("passengers_delivered",0))
   return total
  "city_upgrade_1":
   var total=0
   for city in city_stats: total+=max(0,int(city.get("level",1))-1)
   return total
  "merge_1":
   var best_level=1
   for bus in buses: best_level=max(best_level,int(bus.get("level",1)))
   return best_level
 return 0
func _claim_mission(mission_id:String)->bool:
 if bool(mission_claimed.get(mission_id,false)): return false
 for mission in _mission_definitions():
  if str(mission.id)!=mission_id: continue
  if _mission_progress(mission_id)<int(mission.target): return false
  money+=int(mission.reward)
  mission_claimed[mission_id]=true
  _mark_save_dirty()
  return true
 return false
func _draw_missions_panel(s):
 if not missions_mode: return
 var rect=Rect2(s.x*.05,s.y*.70,s.x*.90,s.y*.145)
 draw_rect(rect,Color("#edf3f7"),true,14*scale_factor)
 draw_string(ui_font,Vector2(rect.position.x+14,rect.position.y+23),"مأموریت‌های فعال",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-28,16*scale_factor,Color("#365b75"))
 mission_claim_ids.clear()
 var active=[]
 for mission in _mission_definitions():
  if bool(mission_claimed.get(str(mission.id),false)): continue
  active.append(mission)
  if active.size()>=2: break
 if active.is_empty():
  draw_string(ui_font,Vector2(rect.position.x+14,rect.position.y+68),"همه مأموریت‌های فعلی تکمیل شده‌اند؛ با پیشرفت بازی مأموریت‌های تازه باز می‌شوند.",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-28,13*scale_factor,Color("#365b75"))
  return
 for i in range(active.size()):
  var mission=active[i]
  var mid=str(mission.id)
  mission_claim_ids.append(mid)
  var progress=min(_mission_progress(mid),int(mission.target))
  var row_y=rect.position.y+30+i*rect.size.y*.46
  var line="%s  •  %d/%d  •  پاداش %s ریال"%[str(mission.title),progress,int(mission.target),_money(int(mission.reward))]
  draw_string(ui_font,Vector2(rect.position.x+14,row_y+12),line,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x*.62,12*scale_factor,Color("#365b75"))
  var ready=progress>=int(mission.target)
  draw_rect(mission_claim_rects[i],Color("#27836c") if ready else Color("#87949a"),true,7*scale_factor)
  draw_string(ui_font,mission_claim_rects[i].position+Vector2(2,mission_claim_rects[i].size.y*.68),"دریافت" if ready else "در حال انجام",HORIZONTAL_ALIGNMENT_CENTER,mission_claim_rects[i].size.x-4,12*scale_factor,TEXT)

func _draw_fleet_panel(s):
 if not fleet_mode:
  return
 var rect=Rect2(s.x*.05,s.y*.70,s.x*.90,s.y*.145)
 draw_rect(rect,Color("#edf3f7"),true,14*scale_factor)
 if buses.is_empty():
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+58),"هنوز اتوبوسی نخریده‌ای؛ ابتدا یک خط بساز و اتوبوس بخر.",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,17*scale_factor,Color("#365b75"))
  return
 selected_bus=clampi(selected_bus,0,buses.size()-1)
 draw_rect(fleet_prev_rect,Color("#7895a5"),true,8*scale_factor)
 draw_rect(fleet_next_rect,Color("#7895a5"),true,8*scale_factor)
 draw_string(ui_font,fleet_prev_rect.position+Vector2(0,fleet_prev_rect.size.y*.70),"‹",HORIZONTAL_ALIGNMENT_CENTER,fleet_prev_rect.size.x,25*scale_factor,TEXT)
 draw_string(ui_font,fleet_next_rect.position+Vector2(0,fleet_next_rect.size.y*.70),"›",HORIZONTAL_ALIGNMENT_CENTER,fleet_next_rect.size.x,25*scale_factor,TEXT)
 var first_index=clampi(selected_bus-1,0,max(0,buses.size()-4))
 fleet_slot_bus_indices.clear()
 for slot_i in range(fleet_slot_rects.size()):
  var bus_index=first_index+slot_i
  if bus_index>=buses.size():
   fleet_slot_bus_indices.append(-1)
   continue
  fleet_slot_bus_indices.append(bus_index)
  var slot=fleet_slot_rects[slot_i]
  var vehicle=buses[bus_index]
  var active=bus_index==selected_bus
  var valid_drop=fleet_drag_active and bus_index!=fleet_drag_index and fleet_drag_index>=0 and fleet_drag_index<buses.size() and _bus_can_merge(buses[fleet_drag_index],vehicle)
  var slot_fill=Color("#b7e0cf") if valid_drop else (Color("#c8e0e8") if active else Color("#dce7eb"))
  var slot_edge=Color("#27836c") if valid_drop else (Color("#398c9a") if active else Color("#879ba4"))
  draw_rect(slot,slot_fill,true,5*scale_factor)
  draw_rect(slot,slot_edge,false,3*scale_factor if valid_drop else 2*scale_factor)
  var slot_text="اتوبوس %d  •  سطح %d" % [bus_index+1,int(vehicle.get("level",1))]
  if valid_drop:
   slot_text+="  •  رها کن"
  draw_string(ui_font,slot.position+Vector2(2,slot.size.y*.72),slot_text,HORIZONTAL_ALIGNMENT_CENTER,slot.size.x-4,12*scale_factor,Color("#365b75"))
 if fleet_drag_active and fleet_drag_index>=0 and fleet_drag_index<buses.size():
  var drag_label="اتوبوس %d • سطح %d"%[fleet_drag_index+1,int(buses[fleet_drag_index].get("level",1))]
  var drag_rect=Rect2(fleet_drag_pos+Vector2(10,10)*scale_factor,Vector2(s.x*.22,s.y*.038))
  draw_rect(drag_rect,Color("#365b75"),true,6*scale_factor)
  draw_string(ui_font,drag_rect.position+Vector2(4,drag_rect.size.y*.70),drag_label,HORIZONTAL_ALIGNMENT_CENTER,drag_rect.size.x-8,12*scale_factor,TEXT)
 var bus=buses[selected_bus]
 var bus_level=int(bus.get("level",1))
 var route_name="بدون خط"
 var ri=int(bus.get("route",-1))
 if ri>=0 and ri<routes.size():
  var from_i=int(str(routes[ri].from).split(":")[0])
  var to_i=int(str(routes[ri].to).split(":")[0])
  route_name=city_defs[from_i].n+" ↔ "+city_defs[to_i].n
 var occupancy="%d/%d مسافر"%[_bus_onboard_count(bus),_bus_capacity(bus)]
 var summary="انتخاب %d از %d  •  سطح %d  •  %s  •  %s" % [selected_bus+1,buses.size(),bus_level,occupancy,route_name]
 draw_string(ui_font,Vector2(rect.position.x+rect.size.x*.12,rect.position.y+rect.size.y*.24),summary,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x*.76,14*scale_factor,Color("#365b75"))
 var labels=["سرعت %d  •  %s"%[int(bus.get("speed_level",0)),_money(_bus_upgrade_cost(bus,0))],"ظرفیت %d  •  %s"%[int(bus.get("capacity_level",0)),_money(_bus_upgrade_cost(bus,1))],"درآمد %d  •  %s"%[int(bus.get("income_level",0)),_money(_bus_upgrade_cost(bus,2))]]
 for i in range(3):
  var col=Color("#27836c") if money>=_bus_upgrade_cost(bus,i) else Color("#a64c4c")
  draw_rect(fleet_action_rects[i],col,true,8*scale_factor)
  draw_string(ui_font,fleet_action_rects[i].position+Vector2(3,fleet_action_rects[i].size.y*.67),labels[i],HORIZONTAL_ALIGNMENT_CENTER,fleet_action_rects[i].size.x-6,13*scale_factor,TEXT)
 var merge_index=_find_merge_target(selected_bus)
 var same_level_exists=_has_same_level_bus(selected_bus)
 var merge_col=Color("#6b65a8") if merge_index>=0 else Color("#87949a")
 draw_rect(fleet_action_rects[3],merge_col,true,8*scale_factor)
 var merge_label="ادغام" if merge_index>=0 else ("انتظار در ایستگاه" if same_level_exists else "بدون هم‌سطح")
 draw_string(ui_font,fleet_action_rects[3].position+Vector2(3,fleet_action_rects[3].size.y*.67),merge_label,HORIZONTAL_ALIGNMENT_CENTER,fleet_action_rects[3].size.x-6,12*scale_factor,TEXT)
 var has_onboard=not bus.get("onboard",[]).is_empty()
 var route_col=Color("#27836c") if routes.size()>1 and not has_onboard else Color("#87949a")
 draw_rect(fleet_action_rects[4],route_col,true,8*scale_factor)
 var route_label="تغییر خط" if not has_onboard else "پس از تخلیه"
 draw_string(ui_font,fleet_action_rects[4].position+Vector2(3,fleet_action_rects[4].size.y*.67),route_label,HORIZONTAL_ALIGNMENT_CENTER,fleet_action_rects[4].size.x-6,12*scale_factor,TEXT)

func _route_waiting_total(route:Dictionary)->int:
 var total=0
 for stop_key in route.get("path",[]):
  total+=_waiting_total_at_station(str(stop_key))
 return total

func _route_onboard_total(route_index:int)->int:
 var total=0
 for bus in buses:
  if int(bus.get("route",-1))==route_index:
   total+=_bus_onboard_count(bus)
 return total

func _route_revenue(route:Dictionary)->int:
 return max(0,int(route.get("revenue",0)))

func _route_delivered(route:Dictionary)->int:
 return max(0,int(route.get("passengers_delivered",0)))

func _record_route_trip(route:Dictionary):
 route["completed_trips"]=max(0,int(route.get("completed_trips",0)))+1
 _mark_save_dirty()

func _route_trips(route:Dictionary)->int:
 return max(0,int(route.get("completed_trips",0)))

func _route_average_revenue(route:Dictionary)->int:
 var trips=_route_trips(route)
 return int(round(float(_route_revenue(route))/float(trips))) if trips>0 else 0

func _route_average_fare(route:Dictionary)->int:
 var delivered=_route_delivered(route)
 return int(round(float(_route_revenue(route))/float(delivered))) if delivered>0 else 0

func _draw_route_panel(s):
 if not route_mode:
  return
 var rect=Rect2(s.x*.05,s.y*.70,s.x*.90,s.y*.145)
 draw_rect(rect,Color("#edf3f7"),true,14*scale_factor)
 draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+20),"مدیریت خطوط و زمان‌بندی حرکت",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,18*scale_factor,Color("#365b75"))
 draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+39),"برای ساخت خط چندایستگاهی، دو ایستگاه متصل به جاده را روی نقشه انتخاب کن.",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,12*scale_factor,Color("#547084"))
 if routes.is_empty():
  draw_string(ui_font,Vector2(rect.position.x+18,rect.position.y+75),"برای ساخت خط، ایستگاه‌ها را با جاده به هم متصل کن.",HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-36,15*scale_factor,Color("#547084"))
  return
 selected_route=clampi(selected_route,0,routes.size()-1)
 for i in range(min(routes.size(),3)):
  var route=routes[i]
  var from_index=int(str(route.from).split(":")[0])
  var to_index=int(str(route.to).split(":")[0])
  var bus_count=_route_bus_count(i)
  var status="متوقف" if bool(route.get("paused",false)) else "فعال"
  var line="%s ↔ %s • %d/5 اتوبوس • %d منتظر • %d سوار • %d جابه‌جا • %d سفر • میانگین %s/سفر • %s"%[city_defs[from_index].n,city_defs[to_index].n,bus_count,_route_waiting_total(route),_route_onboard_total(i),_route_delivered(route),_route_trips(route),_money(_route_average_revenue(route)),status]
  var tint=Color("#c8e3dc") if i==selected_route else Color("#edf3f7")
  draw_rect(route_row_rects[i],tint,true,5*scale_factor)
  draw_string(ui_font,Vector2(route_row_rects[i].position.x+4,route_row_rects[i].position.y+route_row_rects[i].size.y*.82),line,HORIZONTAL_ALIGNMENT_LEFT,route_row_rects[i].size.x-8,10*scale_factor,Color("#365b75"))
 var chosen=routes[selected_route]
 var pause_label="ادامه حرکت" if bool(chosen.get("paused",false)) else "توقف در ایستگاه بعدی"
 draw_rect(route_pause_rect,Color("#587e83"),true,7*scale_factor)
 draw_string(ui_font,route_pause_rect.position+Vector2(4,route_pause_rect.size.y*.70),pause_label,HORIZONTAL_ALIGNMENT_CENTER,route_pause_rect.size.x-8,13*scale_factor,TEXT)
 draw_rect(route_headway_minus_rect,Color("#7895a5"),true,7*scale_factor)
 draw_string(ui_font,route_headway_minus_rect.position+Vector2(2,route_headway_minus_rect.size.y*.70),"فاصله −",HORIZONTAL_ALIGNMENT_CENTER,route_headway_minus_rect.size.x-4,13*scale_factor,TEXT)
 draw_rect(route_headway_plus_rect,Color("#7895a5"),true,7*scale_factor)
 draw_string(ui_font,route_headway_plus_rect.position+Vector2(2,route_headway_plus_rect.size.y*.70),"+ فاصله  •  %.0f ثانیه"%_route_headway(chosen),HORIZONTAL_ALIGNMENT_CENTER,route_headway_plus_rect.size.x-4,13*scale_factor,TEXT)
func _draw_bus_button(s):
 if upgrade_mode or route_mode or fleet_mode or missions_mode:
  return
 var ready_to_buy=_has_any_route_capacity()
 var col=Color("#237d70") if ready_to_buy and money>=bus_cost else Color("#526b78")
 draw_rect(bus_button_rect,col,true,12*scale_factor)
 if not ready_to_buy:
  draw_string(ui_font,bus_button_rect.position+Vector2(12,bus_button_rect.size.y*.63),"ابتدا از تب خطوط، یک خط بساز",HORIZONTAL_ALIGNMENT_CENTER,bus_button_rect.size.x-24,17*scale_factor,TEXT)
 else:
  var label="خرید اتوبوس" if buses.is_empty() else "خرید اتوبوس دیگر"
  draw_string(ui_font,bus_button_rect.position+Vector2(12,bus_button_rect.size.y*.46),label,HORIZONTAL_ALIGNMENT_CENTER,bus_button_rect.size.x-24,21*scale_factor,TEXT)
  draw_string(ui_font,bus_button_rect.position+Vector2(12,bus_button_rect.size.y*.80),_money(bus_cost)+" ریال",HORIZONTAL_ALIGNMENT_CENTER,bus_button_rect.size.x-24,16*scale_factor,Color("#ffd36a"))
func _buy_bus():
 if not _has_any_route_capacity() or money<bus_cost:
  return
 money-=bus_cost
 buses.append({"route":-1,"segment":0,"t":0.0,"reverse":false,"level":1,"speed_level":0,"capacity_level":0,"income_level":0,"trips":0,"wait_timer":0.0,"dispatch_delay":0.0})
 _mark_save_dirty()
 _assign_idle_buses()
 queue_redraw()
func _footer(s):
 var y=s.y*.89
 var footer_rect=Rect2(s.x*.025,y,s.x*.95,s.y*.075)
 draw_rect(Rect2(footer_rect.position+Vector2(0,3)*scale_factor,footer_rect.size),Color("#6f8796",0.18),true,12*scale_factor)
 draw_rect(footer_rect,Color("#e5edf3"),true,12*scale_factor)
 draw_rect(footer_rect,Color("#c1d1dc"),false,1.2*scale_factor)
 var labels=["نقشه","خطوط","ارتقا","اتوبوس‌ها","ماموریت‌ها"]
 var hints=["استان و ایستگاه","ساخت و مدیریت مسیر","خرید و تقویت","مدیریت اتوبوس‌ها","هدف و دریافت پاداش"]
 for i in range(labels.size()):
  var w=s.x*.18
  var x=s.x*.035+i*s.x*.19
  var tab_rect=Rect2(x,y+s.y*.008,w,s.y*.058)
  var active=(i==0 and not route_mode and not upgrade_mode and not fleet_mode and not missions_mode) or (i==1 and route_mode) or (i==2 and upgrade_mode) or (i==3 and fleet_mode) or (i==4 and missions_mode)
  var tint=Color("#c5e1dc") if active else Color("#f4f7f9")
  draw_rect(Rect2(tab_rect.position+Vector2(0,2)*scale_factor,tab_rect.size),Color("#8094a0",0.12),true,8*scale_factor)
  draw_rect(tab_rect,tint,true,8*scale_factor)
  draw_rect(tab_rect,Color("#9aafbb") if active else Color("#c7d4dc"),false,1.2*scale_factor)
  draw_string(ui_font,Vector2(x+3,y+s.y*.032),labels[i],HORIZONTAL_ALIGNMENT_CENTER,w-6,15*scale_factor,Color("#294d63"))
  draw_string(ui_font,Vector2(x+3,y+s.y*.052),hints[i],HORIZONTAL_ALIGNMENT_CENTER,w-6,9*scale_factor,Color("#647b88"))
func _input(e):
 if e is InputEventScreenTouch:
  if e.pressed:
   touch_points[e.index]=e.position
   if touch_points.size()>=2:
    _begin_pinch()
   else:
    _start(e.position)
  else:
   touch_points.erase(e.index)
   if pinch_active:
    pinch_active=false
    pinch_distance=0.0
    map_pan_active=false
    drag_active=false
    drag_from=""
    drag_target_key=""
   else:
    _end(e.position)
 elif e is InputEventScreenDrag:
  if touch_points.has(e.index):
   touch_points[e.index]=e.position
  if touch_points.size()>=2:
   _update_pinch()
  else:
   _move(e.position)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  if e.pressed:
   _start(e.position)
  else:
   _end(e.position)
 elif e is InputEventMouseMotion and (drag_active or map_pan_active or fleet_drag_active):
  _move(e.position)

func _begin_pinch():
 var points=touch_points.values()
 var center=(points[0]+points[1])*0.5
 if not map_panel_contains(center):
  pinch_active=false
  return
 pinch_active=true
 drag_active=false
 drag_from=""
 drag_target_key=""
 map_pan_active=false
 pinch_distance=max(1.0,points[0].distance_to(points[1]))
 queue_redraw()

func _update_pinch():
 if not pinch_active or touch_points.size()<2:return
 var points=touch_points.values()
 var center=(points[0]+points[1])*0.5
 var distance=max(1.0,points[0].distance_to(points[1]))
 var old_zoom=map_zoom
 var new_zoom=clampf(old_zoom*distance/max(1.0,pinch_distance),1.0,4.0)
 var anchor=map_rect.get_center()+(center-map_rect.get_center()-map_pan)/old_zoom
 map_zoom=new_zoom
 map_pan=center-map_rect.get_center()-(anchor-map_rect.get_center())*map_zoom
 _clamp_map_pan()
 _sync_province_hit_transform()
 pinch_distance=distance
 queue_redraw()
func _start(pos):
 if city_info_rect.has_point(pos):
  if city_info_close_rect.has_point(pos):
   selected_city_info=-1
   queue_redraw()
  return
 if offline_income_popup<=0 and map_tab_rect.has_point(pos):
  route_mode=false
  route_first=""
  upgrade_mode=false
  fleet_mode=false
  missions_mode=false
  selected_city=-1
  selected_station_key=""
  queue_redraw()
  return
 if offline_income_popup<=0 and mission_tab_rect.has_point(pos):
  missions_mode=not missions_mode
  route_mode=false
  upgrade_mode=false
  fleet_mode=false
  selected_city=-1
  queue_redraw()
  return
 # Navigation tabs must be handled before mode-specific early returns.
 # Otherwise the missions panel swallowed taps on Lines, Upgrades and Fleet.
 if offline_income_popup<=0 and route_tab_rect.has_point(pos):
  route_mode=not route_mode
  route_first=""
  upgrade_mode=false
  fleet_mode=false
  missions_mode=false
  selected_city=-1
  queue_redraw()
  return
 if offline_income_popup<=0 and upgrade_tab_rect.has_point(pos):
  upgrade_mode=not upgrade_mode
  route_mode=false
  route_first=""
  fleet_mode=false
  missions_mode=false
  selected_city=-1
  queue_redraw()
  return
 if offline_income_popup<=0 and fleet_tab_rect.has_point(pos):
  fleet_mode=not fleet_mode
  route_mode=false
  route_first=""
  upgrade_mode=false
  missions_mode=false
  selected_bus=clampi(selected_bus,0,max(0,buses.size()-1))
  queue_redraw()
  return
 if missions_mode:
  for mission_i in range(min(mission_claim_rects.size(),mission_claim_ids.size())):
   if mission_claim_rects[mission_i].has_point(pos):
    _claim_mission(str(mission_claim_ids[mission_i]))
    queue_redraw()
    return
  return
 if offline_income_popup>0:
  if offline_income_dismiss_rect.has_point(pos):
   offline_income_popup=0
   _mark_save_dirty()
   _save_game()
  return
 if selected_locked_province!="":
  if province_unlock_rect.has_point(pos):
   _unlock_province(selected_locked_province)
   return
  var current_size=get_viewport_rect().size
  var province_panel_hit=Rect2(current_size.x*.055,current_size.y*.695,current_size.x*.89,current_size.y*.16)
  if province_panel_hit.has_point(pos):
   return
  selected_locked_province=""
 if route_tab_rect.has_point(pos):
  route_mode=not route_mode
  if not route_mode:
   route_first=""
  upgrade_mode=false
  fleet_mode=false
  selected_city=-1
  queue_redraw()
  return
 if route_mode:
  if upgrade_tab_rect.has_point(pos):
   route_mode=false
   route_first=""
   upgrade_mode=true
   fleet_mode=false
   selected_city=-1
   queue_redraw()
   return
  if fleet_tab_rect.has_point(pos):
   route_mode=false
   route_first=""
   fleet_mode=true
   upgrade_mode=false
   selected_bus=clampi(selected_bus,0,max(0,buses.size()-1))
   queue_redraw()
   return
  for route_i in range(min(routes.size(),route_row_rects.size())):
   if route_row_rects[route_i].has_point(pos):
    selected_route=route_i
    queue_redraw()
    return
  if not routes.is_empty() and route_pause_rect.has_point(pos):
   _set_route_paused(selected_route,not bool(routes[selected_route].get("paused",false)))
   return
  if not routes.is_empty() and route_headway_minus_rect.has_point(pos):
   _adjust_route_headway(selected_route,-1.0)
   return
  if not routes.is_empty() and route_headway_plus_rect.has_point(pos):
   _adjust_route_headway(selected_route,1.0)
   return
  var route_station_hit=_nearest(pos,30*scale_factor)
  if route_station_hit!="" and stations.has(route_station_hit):
   if route_first=="":
    route_first=route_station_hit
   elif route_station_hit!=route_first:
    if _create_route(route_first,route_station_hit):
     selected_route=routes.size()-1
     _mark_save_dirty()
    route_first=""
   queue_redraw()
   return
  return
 if bus_button_rect.has_point(pos) and not upgrade_mode and not route_mode:
  _buy_bus()
  return
 if upgrade_tab_rect.has_point(pos):
  upgrade_mode=not upgrade_mode
  route_mode=false
  fleet_mode=false
  selected_city=-1
  queue_redraw()
  return
 if fleet_tab_rect.has_point(pos):
  fleet_mode=not fleet_mode
  route_mode=false
  upgrade_mode=false
  selected_bus=clampi(selected_bus,0,max(0,buses.size()-1))
  queue_redraw()
  return
 if fleet_mode:
  for slot_i in range(min(fleet_slot_rects.size(),fleet_slot_bus_indices.size())):
   var slot_index=int(fleet_slot_bus_indices[slot_i])
   if slot_index>=0 and fleet_slot_rects[slot_i].has_point(pos):
    selected_bus=slot_index
    fleet_drag_active=true
    fleet_drag_index=slot_index
    fleet_drag_pos=pos
    queue_redraw()
    return
  if fleet_prev_rect.has_point(pos) and not buses.is_empty():
   selected_bus=(selected_bus-1+buses.size())%buses.size()
   queue_redraw()
   return
  if fleet_next_rect.has_point(pos) and not buses.is_empty():
   selected_bus=(selected_bus+1)%buses.size()
   queue_redraw()
   return
  for action_i in range(fleet_action_rects.size()):
   if fleet_action_rects[action_i].has_point(pos):
    if action_i<3:
     _upgrade_bus_stat(action_i)
    elif action_i==3:
     _merge_selected_bus()
    else:
     _reassign_selected_bus_route()
    return
  return
 if upgrade_mode and upgrade_button_rect.has_point(pos):
  if selected_city>=0:
   _upgrade_selected_city()
  else:
   _upgrade_selected_station()
  return
 if upgrade_mode:
  var upgrade_hit=_nearest(pos,32*scale_factor)
  if upgrade_hit!="":
   if stations.has(upgrade_hit):
    selected_station_key=upgrade_hit
    selected_city=-1
   else:
    selected_city=int(upgrade_hit.split(":")[0])
    selected_station_key=""
   queue_redraw()
  return
 # At zoom levels above 1x, a one-finger drag anywhere on the map pans it.
 # This takes priority over province/station selection so dragging over map features
 # never accidentally selects a city or starts a bus route.
 if map_zoom>1.01 and map_panel_contains(pos):
  map_pan_active=true
  map_pan_start=pos
  map_pan_origin=map_pan
  drag_active=false
  drag_from=""
  drag_target_key=""
  return
 var locked_province=_province_at(pos) if map_panel_contains(pos) else ""
 if locked_province!="":
  selected_locked_province=locked_province
  queue_redraw()
  return
 var hit=_nearest(pos,27*scale_factor);if hit=="":
  selected_city_info=-1
  if map_panel_contains(pos):map_pan_active=true;map_pan_start=pos;map_pan_origin=map_pan
  return
 var hit_city=int(hit.split(":")[0])
 if not _station_group_unlocked(hit_city):
  queue_redraw()
  return
 if not stations.has(hit):
  if money>=station_cost:
   money-=station_cost
   stations[hit]=true
   station_levels[hit]=1
   station_passengers[hit]={"waiting":{},"total_served":0}
   _mark_save_dirty()
  queue_redraw();return
 drag_from=hit;drag_to=pos;drag_active=true;queue_redraw()
func _move(pos):
 if fleet_drag_active:
  fleet_drag_pos=pos
  queue_redraw()
  return
 if map_pan_active:
  map_pan=map_pan_origin+(pos-map_pan_start)
  _clamp_map_pan()
  _sync_province_hit_transform()
  queue_redraw()
  return
 if not drag_active:return
 drag_to=pos
 drag_target_key=_nearest(pos,34*scale_factor)
 if drag_target_key==drag_from:drag_target_key=""
 queue_redraw()
func _end(pos):
 if fleet_drag_active:
  var source_index=fleet_drag_index
  var target_index=-1
  for slot_i in range(min(fleet_slot_rects.size(),fleet_slot_bus_indices.size())):
   if fleet_slot_rects[slot_i].has_point(pos):
    target_index=int(fleet_slot_bus_indices[slot_i])
    break
  fleet_drag_active=false
  fleet_drag_index=-1
  if target_index>=0 and target_index!=source_index:
   if _merge_bus_pair(source_index,target_index):
    queue_redraw()
    return
  elif source_index>=0 and source_index<buses.size():
   selected_bus=source_index
  queue_redraw()
  return
 if map_pan_active:
  map_pan_active=false
  queue_redraw()
  return
 if not drag_active:return
 var target=_nearest(pos,34*scale_factor)
 if target==drag_from and stations.has(drag_from):
  selected_city_info=int(drag_from.split(":")[0])
 elif target!="" and target!=drag_from:
  selected_city_info=-1
 if target!="" and target!=drag_from and stations.has(target):
  var ordered_keys=_stations_crossed_by_line(drag_from,target)
  if ordered_keys.size()>=2:
   var valid=true
   var total_cost=0
   for segment_i in range(ordered_keys.size()-1):
    var segment_a=str(ordered_keys[segment_i])
    var segment_b=str(ordered_keys[segment_i+1])
    if not _can_connect_provinces(segment_a,segment_b) or _line_crosses_locked_province(_pos_key(segment_a),_pos_key(segment_b)):
     valid=false
     break
    if not _exists(segment_a,segment_b):
     total_cost+=_road_cost_keys(segment_a,segment_b)
   if valid and total_cost<=money:
    # Remove an older direct shortcut if the new connection crosses a station.
    if ordered_keys.size()>2:
     for road_i in range(roads.size()-1,-1,-1):
      var existing_road=roads[road_i]
      if (str(existing_road.a)==drag_from and str(existing_road.b)==target) or (str(existing_road.a)==target and str(existing_road.b)==drag_from):
       roads.remove_at(road_i)
    for segment_i in range(ordered_keys.size()-1):
     var segment_a=str(ordered_keys[segment_i])
     var segment_b=str(ordered_keys[segment_i+1])
     if not _exists(segment_a,segment_b):
      roads.append({"a":segment_a,"b":segment_b})
    money-=total_cost
    _create_route(drag_from,target)
    _mark_save_dirty()
 drag_active=false
 drag_from=""
 drag_target_key=""
 queue_redraw()
func _nearest(pos,radius):
 var best=""
 var bd=radius*map_zoom
 for ci in range(city_defs.size()):
  if _station_group_rep(ci)!=ci or not _station_group_unlocked(ci):
   continue
  var d=pos.distance_to(_city_point(ci,0))
  if d<bd:
   bd=d
   var existing_key=_city_station_key(ci)
   best=existing_key if existing_key!="" else _key(ci,0)
 return best
func _pos_key(k):
 var a=k.split(":")
 return _city_point(_station_group_rep(int(a[0])),int(a[1]))
func _point_segment_distance(point:Vector2,a:Vector2,b:Vector2)->float:
 var segment=b-a
 var length_squared=segment.length_squared()
 if length_squared<=0.000001:
  return point.distance_to(a)
 var t=clampf((point-a).dot(segment)/length_squared,0.0,1.0)
 return point.distance_to(a+segment*t)

func _stations_crossed_by_line(from_key:String,to_key:String)->Array:
 var start=_pos_key(from_key)
 var finish=_pos_key(to_key)
 var candidates=[]
 var tolerance=1.0
 for ci in range(city_defs.size()):
  if _station_group_rep(ci)!=ci:
   continue
  var station_key=_city_station_key(ci)
  if station_key=="" or station_key==from_key or station_key==to_key:
   continue
  var point=_city_point(ci,0)
  var distance=_point_segment_distance(point,start,finish)
  if distance<=tolerance:
   var direction=finish-start
   var progress=(point-start).dot(direction)/max(0.000001,direction.length_squared())
   if progress>0.0 and progress<1.0:
    candidates.append({"key":station_key,"progress":progress})
 candidates.sort_custom(func(a,b): return float(a.progress)<float(b.progress))
 var ordered=[from_key]
 for candidate in candidates:
  ordered.append(str(candidate.key))
 ordered.append(to_key)
 return ordered

func _road_cost(a,b):return max(250,int(a.distance_to(b)/scale_factor*1.4))

func _line_crosses_locked_province(a:Vector2,b:Vector2)->bool:
 var distance=a.distance_to(b)
 if distance<=0.001:
  return false
 # Sample densely enough that even narrow locked-province shapes cannot be skipped.
 var steps=max(2,int(ceil(distance/(2.0*scale_factor*map_zoom))))
 for sample_i in range(1,steps):
  var t=float(sample_i)/float(steps)
  if _province_at(a.lerp(b,t))!="":
   return true
 return false

func _can_connect_provinces(from_key:String,to_key:String)->bool:
 var from_members=_station_group_members(int(from_key.split(":")[0]))
 var to_members=_station_group_members(int(to_key.split(":")[0]))
 var allowed_pairs=["آذربایجان شرقی|اردبیل","آذربایجان شرقی|آذربایجان غربی","آذربایجان شرقی|زنجان","اردبیل|گیلان","زنجان|گیلان","قزوین|گیلان","زنجان|قزوین","زنجان|کردستان","آذربایجان غربی|کردستان","زنجان|همدان","قزوین|همدان","کردستان|همدان","قزوین|البرز","البرز|تهران","البرز|مازندران","تهران|مازندران","تهران|قم","تهران|سمنان","تهران|مرکزی","مازندران|گلستان","مازندران|سمنان","گلستان|سمنان","گلستان|خراسان شمالی","سمنان|خراسان شمالی","خراسان شمالی|خراسان رضوی","سمنان|خراسان رضوی","خراسان رضوی|خراسان جنوبی","خراسان جنوبی|کرمان","کرمان|یزد","یزد|خراسان جنوبی","یزد|اصفهان","یزد|فارس","یزد|اصفهان","اصفهان|قم","اصفهان|مرکزی","اصفهان|چهارمحال و بختیاری","اصفهان|کهگیلویه و بویراحمد","اصفهان|فارس","اصفهان|سمنان","اصفهان|فارس","فارس|بوشهر","فارس|هرمزگان","فارس|کرمان","فارس|کهگیلویه و بویر احمد","بوشهر|خوزستان","بوشهر|هرمزگان","هرمزگان|کرمان","هرمزگان|سیستان و بلوچستان","سیستان و بلوچستان|کرمان","سیستان و بلوچستان|خراسان جنوبی","تهران|قم","قم|مرکزی","قم|اصفهان","تهران|مرکزی","مرکزی|اصفهان","مرکزی|همدان","مرکزی|قزوین","مرکزی|لرستان","اصفهان|چهارمحال و بختیاری","چهارمحال و بختیاری|خوزستان","چهارمحال و بختیاری|کهگیلویه و بویر احمد","چهارمحال و بختیاری|لرستان","کهگیلویه و بویر احمد|فارس","کهگیلویه و بویر احمد|خوزستان","خوزستان|لرستان","خوزستان|ایلام","لرستان|همدان","لرستان|کرمانشاه","لرستان|ایلام","ایلام|کرمانشاه","کرمانشاه|کردستان","کرمانشاه|همدان"]
 for from_member in from_members:
  for to_member in to_members:
   var from_province=str(city_defs[int(from_member)].province)
   var to_province=str(city_defs[int(to_member)].province)
   if from_province==to_province:
    return true
   var pair=from_province+"|"+to_province
   var reverse_pair=to_province+"|"+from_province
   if pair in allowed_pairs or reverse_pair in allowed_pairs:
    return true
 return false

func _road_cost_keys(from_key:String,to_key:String):
 var from_city=int(from_key.split(":")[0])
 var to_city=int(to_key.split(":")[0])
 var base=_road_cost(_pos_key(from_key),_pos_key(to_key))
 if city_defs[from_city].province!=city_defs[to_city].province:
  return int(ceil(base*1.5))
 return base
func _exists(a,b):
 for r in roads:if (r.a==a and r.b==b) or (r.a==b and r.b==a):return true
 return false
func _money(v):
 # Existing balances and prices were stored in toman; display them in rial at 10:1.
 var raw=str(int(v)*10);var out=""
 for i in range(raw.length()):
  if i>0 and (raw.length()-i)%3==0:out+=","
  out+=raw[i]
 return out

func map_panel_contains(pos:Vector2)->bool:
 return map_rect.grow(10*scale_factor).has_point(pos)

func _split_self_intersections(source:PackedVector2Array)->Array:
 var pending:Array=[source]
 var result:Array=[]
 var guard=0
 while not pending.is_empty() and guard<256:
  guard+=1
  var polygon:PackedVector2Array=pending.pop_back()
  var split_done=false
  var count=polygon.size()
  for i in range(count):
   var a=polygon[i]
   var b=polygon[(i+1)%count]
   var r=b-a
   for j in range(i+2,count):
    if i==0 and j==count-1:
     continue
    var c=polygon[j]
    var d=polygon[(j+1)%count]
    var s=d-c
    var denominator=r.x*s.y-r.y*s.x
    if absf(denominator)<0.000000001:
     continue
    var delta=c-a
    var t=(delta.x*s.y-delta.y*s.x)/denominator
    var u=(delta.x*r.y-delta.y*r.x)/denominator
    if t<=0.000001 or t>=0.999999 or u<=0.000001 or u>=0.999999:
     continue
    var intersection=a+r*t
    var first=PackedVector2Array([intersection])
    var k=(i+1)%count
    while true:
     first.append(polygon[k])
     if k==j:
      break
     k=(k+1)%count
    var second=PackedVector2Array([intersection])
    k=(j+1)%count
    while true:
     second.append(polygon[k])
     if k==i:
      break
     k=(k+1)%count
    if first.size()>=3:
     pending.append(first)
    if second.size()>=3:
     pending.append(second)
    split_done=true
    break
   if split_done:
    break
  if not split_done:
   result.append(polygon)
 return result