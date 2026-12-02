extends SceneTree

func _initialize():
 call_deferred("_run_save_load_test")

func _run_save_load_test():
 var game_script=load("res://scripts/main.gd")
 assert(game_script!=null,"main.gd must load")
 var source=game_script.new()
 source.city_stats.clear()
 for i in range(source.city_defs.size()):
  source.city_stats.append({"level":1,"passengers":0,"total_served":0})
 source.money=123456
 source.experience=73
 source.experience_to_next=145
 source.level=4
 source.gems=9
 source.keys=3
 source.speed_upgrade_level=2
 source.income_upgrade_level=1
 source.stations={"0:0":true,"0:1":true}
 source.station_levels={"0:0":3,"0:1":1}
 source.roads=[{"a":"0:0","b":"0:1"}]
 source.routes=[{"from":"0:0","to":"0:1","path":["0:0","0:1"],"headway":7.0,"paused":true,"revenue":9876,"passengers_delivered":42,"completed_trips":9}]
 source.buses=[{"route":0,"segment":1,"t":0.35,"reverse":false,"level":3,"speed_level":2,"capacity_level":1,"income_level":4,"trips":17,"wait_timer":1.5,"dispatch_delay":0.0,"revenue":6543,"passengers_delivered":21}]
 source.city_stats[0]={"level":3,"passengers":12,"total_served":88}
 source.station_passengers={"0:0":{"waiting":{"0:1":23},"total_served":88}}
 source._save_game()

 var restored=game_script.new()
 restored.city_stats.clear()
 for i in range(restored.city_defs.size()):
  restored.city_stats.append({"level":1,"passengers":0,"total_served":0})
 restored._load_game()

 assert(restored.money==123456,"money was not restored")
 assert(restored.experience==73 and restored.experience_to_next==145,"XP was not restored")
 assert(restored.level==4 and restored.gems==9 and restored.keys==3,"player progression was not restored")
 assert(restored.stations.size()==2,"stations were not restored")
 assert(int(restored.station_levels.get("0:0",0))==3,"station level was not restored")
 assert(restored._station_capacity("0:0")==70,"station capacity did not scale with level")
 assert(restored._station_upgrade_cost("0:0")==5400,"station upgrade cost is incorrect")
 assert(restored.roads.size()==1 and restored.routes.size()==1,"network was not restored")
 assert(is_equal_approx(float(restored.routes[0].get("headway",0.0)),7.0),"route headway was not saved")
 assert(bool(restored.routes[0].get("paused",false)),"route pause state was not saved")
 assert(restored._route_revenue(restored.routes[0])==9876,"route revenue was not saved")
 assert(restored._route_delivered(restored.routes[0])==42,"route delivered passenger total was not saved")
 assert(restored._route_trips(restored.routes[0])==9,"completed route trips were not saved")
 assert(restored._route_average_revenue(restored.routes[0])==1097,"average route revenue was not restored correctly")
 assert(restored.buses.size()==1,"bus fleet was not restored")
 assert(int(restored.buses[0].get("level",0))==3,"bus level was not restored")
 assert(int(restored.buses[0].get("income_level",0))==4,"bus upgrades were not restored")
 assert(int(restored.buses[0].get("revenue",0))==6543,"bus revenue was not saved")
 assert(int(restored.buses[0].get("passengers_delivered",0))==21,"bus delivered passenger total was not saved")
 assert(int(restored.city_stats[0].get("total_served",0))==88,"city stats were not restored")
 assert(int(restored.station_passengers["0:0"]["waiting"]["0:1"])==23,"waiting passengers were not restored")

 # Exercise the Motorpolia-style stop sequence: board at origin, deliver at
 # the intermediate station, and earn the fare only when passengers arrive.
 source.money=0
 source.experience=0
 # Isolate the stop-sequence scenario from the earlier save/load fixture.
 source.city_stats[0]["total_served"]=0
 source.stations={"0:0":true,"1:0":true,"2:0":true}
 source.station_passengers={
  "0:0":{"waiting":{"1:0":5,"2:0":3},"total_served":0},
  "1:0":{"waiting":{"2:0":2},"total_served":0},
  "2:0":{"waiting":{},"total_served":0}
 }
 var test_route={"from":"0:0","to":"2:0","path":["0:0","1:0","2:0"]}
 var test_bus={"level":1,"capacity_level":0,"income_level":0,"onboard":[]}
 assert(source._bus_capacity(test_bus)==15,"base bus capacity must not depend on city level")
 test_bus.level=3
 test_bus.capacity_level=2
 assert(source._bus_capacity(test_bus)==29,"bus capacity upgrades were not applied correctly")
 test_bus.level=1
 test_bus.capacity_level=0
 source._handle_bus_stop(test_bus,test_route,0,true)
 assert(test_bus.onboard.size()==2,"bus did not board passengers for both upcoming stops")
 assert(int(source.station_passengers["0:0"]["waiting"]["1:0"])==0,"origin passengers were not removed from the queue")
 source._handle_bus_stop(test_bus,test_route,1,true)
 assert(source.money>0,"fare was not paid when passengers reached their destination")
 assert(int(test_route.get("revenue",0))==source.money,"route revenue did not record the delivered fare")
 assert(int(test_route.get("passengers_delivered",0))==5,"route passenger delivery total was incorrect")
 assert(int(test_bus.get("revenue",0))==source.money,"bus revenue did not record the delivered fare")
 assert(int(test_bus.get("passengers_delivered",0))==5,"bus passenger delivery total was incorrect")
 assert(int(source.city_stats[0].total_served)==5,"origin city service total was not updated")
 assert(test_bus.onboard.size()>=1,"passengers for the next stop were not retained onboard")
 assert(source._waiting_total_at_station("1:0")==2,"station waiting passenger total is incorrect")
 assert(source._route_waiting_total(test_route)==2,"route waiting passenger total is incorrect")
 assert(source._route_onboard_total(0)==0,"route onboard total should be zero without assigned buses")

 # Fleet route changes must preserve passengers already onboard.
 source.routes=[test_route,{"from":"2:0","to":"0:0","path":["2:0","1:0","0:0"]}]
 source.buses=[{"route":0,"segment":0,"t":0.0,"reverse":false,"onboard":[{"destination":"2:0","origin":"0:0","origin_city":0,"board_index":0,"count":1}]}]
 source.selected_bus=0
 source._reassign_selected_bus_route()
 assert(int(source.buses[0].route)==0,"bus was rerouted while passengers were onboard")
 source.buses[0].onboard=[]
 source._reassign_selected_bus_route()
 assert(int(source.buses[0].route)==1,"empty bus could not switch to the next route")

 # Route timetable controls: headway bounds, persisted pause state, and
 # stopping only at the next station rather than mid-road.
 source.routes=[{"from":"0:0","to":"2:0","path":["0:0","1:0","2:0"],"headway":5.0,"paused":false}]
 source._adjust_route_headway(0,-20.0)
 assert(is_equal_approx(float(source.routes[0].headway),2.0),"route headway lower bound failed")
 source._adjust_route_headway(0,6.0)
 assert(is_equal_approx(float(source.routes[0].headway),8.0),"route headway adjustment failed")
 source._set_route_paused(0,true)
 assert(bool(source.routes[0].paused),"route pause state was not set")
 assert(source._bus_is_at_stop({"segment":0,"t":0.0}),"bus at station should be considered stopped")
 assert(not source._bus_is_at_stop({"segment":0,"t":0.45}),"bus mid-road must not be considered stopped")
 source._set_route_paused(0,false)
 assert(not bool(source.routes[0].paused),"route resume state was not set")

 # Creating a route between non-adjacent connected stations must include
 # every intermediate stop from the road network.
 source.roads=[{"a":"0:0","b":"0:1"},{"a":"0:1","b":"0:2"}]
 source.routes=[]
 assert(source._create_route("0:0","0:2"),"connected multi-stop route was not created")
 assert(source.routes[0].path==["0:0","0:1","0:2"],"route omitted an intermediate station")
 assert(not source._create_route("0:2","0:0"),"duplicate reverse route was allowed")
 # Station progression increases passenger generation and storage without exceeding capacity.
 source.stations={"0:0":true,"0:1":true}
 source.station_levels={"0:0":2,"0:1":1}
 source.roads=[{"a":"0:0","b":"0:1"}]
 source.station_passengers={"0:0":{"waiting":{"0:1":0},"total_served":0},"0:1":{"waiting":{"0:0":0},"total_served":0}}
 source._generate_passengers()
 assert(int(source.station_passengers["0:0"]["waiting"]["0:1"])==2,"station level did not increase passenger generation")
 source.station_passengers["0:0"]["waiting"]["0:1"]=49
 source._generate_passengers()
 assert(source._waiting_total_at_station("0:0")==50,"station passenger capacity was exceeded")
 # City upgrades follow the reference game's city-progression layer.
 source.city_stats[0]={"level":2,"passengers":0,"total_served":0}
 source.selected_city=0
 source.money=5000
 source._upgrade_selected_city()
 assert(int(source.city_stats[0].level)==3,"city upgrade did not increase city level")
 assert(source.money==2000,"city upgrade did not deduct the level-scaled cost")
 assert(source._vehicle_send_delay({"from":"0:0","to":"0:1"},true)<2.8,"city level did not improve vehicle dispatch delay")
 source.selected_city=-1

 source.money=10000
 source.selected_station_key="0:0"
 var old_station_level=source._station_level("0:0")
 source._upgrade_selected_station()
 assert(source._station_level("0:0")==old_station_level+1,"station upgrade did not increase its level")
 assert(source.money==10000-3600,"station upgrade did not deduct the correct cost")

 # Offline income is based on the saved real earning rate and is capped at eight hours.
 assert(source._calculate_offline_income(1000,2.0,4600)==7200,"one-hour offline income was calculated incorrectly")
 assert(source._calculate_offline_income(1000,2.0,1000+36000)==57600,"offline income exceeded the eight-hour cap")
 assert(source._calculate_offline_income(2000,2.0,1000)==0,"future save timestamp produced offline income")
 assert(source._calculate_offline_income(1000,0.0,4600)==0,"zero earning rate produced offline income")

 # Route performance reporting: completed round trips and average revenue.
 var performance_route={"revenue":12000,"passengers_delivered":30}
 source._record_route_trip(performance_route)
 source._record_route_trip(performance_route)
 assert(source._route_trips(performance_route)==2,"completed route trips were not counted")
 assert(source._route_average_revenue(performance_route)==6000,"average revenue per trip is incorrect")
 assert(source._route_average_fare(performance_route)==400,"average fare per delivered passenger is incorrect")
 var legacy_route={"revenue":500,"passengers_delivered":0}
 assert(source._route_trips(legacy_route)==0,"legacy route should default to zero completed trips")
 assert(source._route_average_revenue(legacy_route)==0,"average revenue must be zero before a completed trip")

 # Same-direction buses on a shared segment must keep a visible gap.
 source.buses=[
  {"route":0,"segment":0,"t":0.20,"reverse":false},
  {"route":0,"segment":0,"t":0.60,"reverse":false},
  {"route":0,"segment":1,"t":0.70,"reverse":false},
  {"route":1,"segment":0,"t":0.80,"reverse":false}
 ]
 var safe_follow=source._bus_following_limit(0,0,0,false,0.20)
 assert(is_equal_approx(safe_follow,0.42),"following bus did not maintain the minimum road gap")
 source.buses=[
  {"route":0,"segment":0,"t":0.20,"reverse":false},
  {"route":0,"segment":1,"t":0.70,"reverse":false}
 ]
 assert(is_equal_approx(source._bus_following_limit(0,0,0,false,0.20),1.0),"bus on another segment incorrectly blocked movement")
 source.buses=[
  {"route":0,"segment":0,"t":0.25,"reverse":true},
  {"route":0,"segment":0,"t":0.65,"reverse":true}
 ]
 assert(is_equal_approx(source._bus_following_limit(0,0,0,true,0.25),0.47),"reverse-direction following gap is incorrect")
 source.buses=[
  {"route":0,"segment":0,"t":0.60,"reverse":false},
  {"route":0,"segment":0,"t":0.20,"reverse":true}
 ]
 assert(is_equal_approx(source._bus_following_limit(0,0,0,false,0.20),1.0),"opposite-direction bus incorrectly blocked movement")

 # Motorpolia-style same-grade vehicle merge, adapted safely to route buses.
 source.routes=[{"from":"0:0","to":"0:1","path":["0:0","0:1"]}]
 source.buses=[
  {"route":0,"level":2,"segment":1,"t":0.0,"reverse":false,"wait_timer":2.0,"dispatch_delay":1.0,"onboard":[],"speed_level":2,"capacity_level":1,"income_level":3,"trips":4,"revenue":900,"passengers_delivered":12},
  {"route":0,"level":2,"segment":0,"t":0.0,"reverse":false,"wait_timer":0.0,"dispatch_delay":0.0,"onboard":[],"speed_level":0,"capacity_level":0,"income_level":0,"trips":3,"revenue":500,"passengers_delivered":7}
 ]
 source.selected_bus=0
 assert(source._find_merge_target(0)==1,"eligible same-level bus was not found for merging")
 source._merge_selected_bus()
 assert(source.buses.size()==1,"merge did not consume exactly one matching bus")
 assert(int(source.buses[0].level)==3,"merge did not increase the vehicle level")
 assert(int(source.buses[0].segment)==1 and is_equal_approx(float(source.buses[0].t),0.0),"merge teleported the selected bus from its current station")
 assert(int(source.buses[0].speed_level)==2 and int(source.buses[0].capacity_level)==1 and int(source.buses[0].income_level)==3,"merge erased existing vehicle upgrades")
 assert(int(source.buses[0].trips)==7 and int(source.buses[0].revenue)==1400 and int(source.buses[0].passengers_delivered)==19,"merge lost accumulated vehicle statistics")

 source.buses=[
  {"route":0,"level":2,"segment":0,"t":0.0,"onboard":[]},
  {"route":0,"level":2,"segment":0,"t":0.0,"onboard":[{"count":1}]}
 ]
 source.selected_bus=0
 assert(source._find_merge_target(0)==-1,"bus carrying passengers was allowed to merge")
 source._merge_selected_bus()
 assert(source.buses.size()==2,"blocked merge removed a bus carrying passengers")
 source.buses[1].onboard=[]
 source.buses[1].t=0.5
 assert(source._find_merge_target(0)==-1,"bus in transit was allowed to merge")
 source.buses[1].t=0.0
 source.buses[1].route=1
 assert(source._find_merge_target(0)==-1,"bus assigned to another route was allowed to merge")

 # The fleet merge board uses an explicit drag target; verify that its
 # target-based merge path enforces the same safe eligibility rules.
 source.routes=[{"from":"0:0","to":"0:1","path":["0:0","0:1"]}]
 source.buses=[
  {"route":0,"level":1,"segment":0,"t":0.0,"onboard":[],"trips":2,"revenue":300,"passengers_delivered":4},
  {"route":0,"level":1,"segment":0,"t":0.0,"onboard":[],"trips":5,"revenue":700,"passengers_delivered":8}
 ]
 assert(source._merge_bus_pair(0,1),"drag-target merge rejected two eligible vehicles")
 assert(source.buses.size()==1 and int(source.buses[0].level)==2,"drag-target merge did not upgrade the vehicle")
 assert(int(source.buses[0].trips)==7 and int(source.buses[0].revenue)==1000 and int(source.buses[0].passengers_delivered)==12,"drag-target merge did not combine vehicle statistics")
 source.buses=[
  {"route":0,"level":1,"segment":0,"t":0.0,"onboard":[]},
  {"route":0,"level":2,"segment":0,"t":0.0,"onboard":[]}
 ]
 assert(not source._merge_bus_pair(0,1),"drag-target merge accepted vehicles of different levels")
 assert(source.buses.size()==2,"rejected drag-target merge changed the fleet")

 # Mission progress and one-time reward claims.
 source.stations={"0:0":true,"0:1":true}
 source.mission_claimed={}
 source.money=100
 assert(source._mission_progress("station_2")==2,"station mission progress did not reflect opened stations")
 assert(source._claim_mission("station_2"),"completed station mission could not be claimed")
 assert(source.money==900,"mission reward was not paid exactly")
 assert(not source._claim_mission("station_2"),"mission reward could be claimed twice")
 source._save_game()
 restored._load_game()
 assert(bool(restored.mission_claimed.get("station_2",false)),"claimed mission state was not saved")

 # Province-region unlocks: Tabriz starts open, then adjacent regions progress in order.
 source.level=2
 source.money=10000
 source.unlocked_provinces=["آذربایجان شرقی"]
 assert(source._next_locked_province()=="اردبیل","first region after East Azerbaijan was incorrect")
 assert(not source._province_can_unlock("آذربایجان غربی"),"a later region skipped the required previous region")
 assert(source._province_can_unlock("اردبیل"),"next province should unlock at its required level and cost")
 assert(source._unlock_province("اردبیل"),"next province could not be unlocked")
 assert(source.money==7500,"province unlock did not deduct its exact cost")
 assert(source._city_unlocked(10),"first city in newly unlocked Ardabil province remained locked")
 assert(source._next_locked_province()=="آذربایجان غربی","province sequence did not advance")
 source._save_game()
 restored._load_game()
 assert(restored.unlocked_provinces.has("اردبیل"),"unlocked province was not persisted")
 print("STATION_PROGRESSION_TEST_OK")
 print("MULTI_STOP_ROUTE_TEST_OK")
 print("ROUTE_SCHEDULE_TEST_OK")
 print("FLEET_ROUTE_TEST_OK")
 print("ROUTE_STOP_TEST_OK")
 print("SAVE_LOAD_TEST_OK")
 quit(0)
