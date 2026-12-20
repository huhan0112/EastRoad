extends "res://escape/tests/flow_driver.gd"

func run()->bool:
	suite="HUD"
	await intro()
	await road()
	await health()
	await rooms()
	await hazards()
	await buttons()
	return true

func intro()->void:
	fresh(12001,true)
	check(not r.map and r.first and r.protected and not a.equipped(),"fresh start")
	tick(3.08)
	await draw_frame("intro")
	has_all(["skip","pause"],["map","route_map","bike_service","bike","portrait_bag"])
	check(a.field_state.route(a).target=="","no location leak")
	tap(KEY_F1)
	await draw_frame("skip")
	check(not r.protected and not r.guided and a.equipped() and not r.map,"F1 free ride")
	has_all(["bag","portrait_bag"],["skip","map"])
	var reserve:int=a.reserve()
	tap(KEY_F1)
	check(a.reserve()==reserve and r.equip.size()==1,"F1 idempotent")
	reload_profile()
	await draw_frame()
	has_all(["pause","bag"],["skip","map"])
	check(a.reserve()==reserve and not r.protected,"skip persisted")
	fresh()
	r.time=.1
	await draw_frame("free_start")
	has_all(["bag","bike"],["skip"])
	check(not r.map,"not signed at start")

func road()->void:
	fresh()
	var w:Dictionary=r.world
	A.read_sign(w)
	r.map=true
	w.node="parts"
	w.path=["fork"]
	w.edge=["parts","fork"]
	w.offset=.04
	w.target="fork"
	w.dir=1
	r.speed=20.0
	var remain:float=1000.0*w.nodes.parts.links.fork-40.0
	var info:Dictionary=a.field_state.capture(a)
	check(info.route.target=="fork" and absf(info.route.meters-remain)<.001 and info.route.east,"east road distance")
	check(info.cycle.forward=="D" and info.cycle.brake=="A" and not info.cycle.service,"east controls")
	for tuple in [[0,140],[20,270],[40,400],[51,400],[-5,140]]:
		check(is_equal_approx(S.dial_angle(tuple[0],40),deg_to_rad(tuple[1])),"speed pointer "+str(tuple))
	for sec in [0.0,148.0,367.0,1920.0]:
		var h:float=a.C.hour(sec)
		var v:=S.hands(sec)
		check(is_equal_approx(v.x/TAU,fposmod(h/12.,1.0)) and is_equal_approx(v.y/TAU,fposmod(h,1.0)) and is_equal_approx(v.z/TAU,fposmod(h*60.,1.0)),"hands "+str(sec))
	await draw_frame("cruise")
	has_all(["route_map","bag","map","right","left"],["turn","bike_service","bike","pick_foot"])
	input_key(KEY_D,true)
	tick(.95)
	input_key(KEY_D,false)
	check(r.speed>20 and r.sta<r.max_sta,"actual sprint")
	var cap:=S.speed_scale(r)
	mouse_click(true,MOUSE_BUTTON_WHEEL_UP)
	check(not a.equipped() and cap==S.speed_scale(r),"stable speed scale while switching")
	mouse_click(true,MOUSE_BUTTON_WHEEL_DOWN)
	check(a.equipped(),"switch back")
	r.speed=.001
	await draw_frame()
	has_all(["left","right"],["turn","bike_service","bike"])
	input_key(KEY_A,true)
	tick(.15)
	input_key(KEY_A,false)
	check(r.speed==0,"brake to zero")
	await draw_frame("stopped")
	has_all(["turn","bike_service","bike","pick_foot"])
	await press(KEY_Q)
	info=a.field_state.capture(a)
	check(w.dir==-1 and not info.route.east and info.route.target=="parts","turning")
	check(is_equal_approx(info.route.meters,w.offset*1000.) and info.cycle.forward=="A" and info.cycle.brake=="D","west distances")
	r.speed=11
	w.blocked=true
	await draw_frame()
	has_all(["route_map"])
	check(a.field_state.route(a).blocked and a.field_state.route(a).target=="","fog closure")
	w.blocked=false
	w.path=["depot"]
	info=a.field_state.capture(a)
	check(info.route.target=="" and info.route.meters<0,"unreachable target")
	w.path=["parts"]
	r.time=a.atlas.eta(w.nodes.parts.east,0)+1.0
	check(a.field_state.route(a).blocked,"fogged destination")
	r.time=65
	r.speed=0
	r.dur=0
	await draw_frame("broken")
	has_all(["bike","bike_service"],["left","right"])
	tap(KEY_A)
	check("left" not in a.held and a.toast.contains("损坏"),"broken bike cannot start")
	r.dur=75
	await press(KEY_E)
	check(r.mode=="foot","dismount")
	for dx in [-12.0,-2.,0.,2.,12.]:
		r.foot=dx
		info=a.field_state.capture(a)
		check(info.cycle.near==a.near_bike(),"near bike")
		check(info.cycle.distance==absf(dx) and info.cycle.direction==(0 if a.near_bike() else -signf(dx)),"return direction "+str(dx))
	r.foot=12
	await draw_frame("foot")
	has_all(["sprint"],["bike_service","bike","turn"])
	tap(KEY_V)
	check(a.layer=="bike" and not a.can_service(),"catalogue while away")
	tap(KEY_V)
	r.foot=0
	tap(KEY_E)
	check(r.mode=="ride","back in saddle")
	for id in ["drive","drive2","drive3"]:r.fits.append(id)
	check(S.speed_scale(r)==50,"max drive scale")
	r.dur=74
	r.max_dur=165
	check(is_equal_approx(S.cycle(a).condition,74./165),"durability actual maximum")
	r.max_dur=0
	check(is_finite(S.cycle(a).condition),"guard against zero cap")

func health()->void:
	fresh()
	r.bag=[]
	r.max_hp=120.
	r.hp=31
	r.critical=false
	check(not S.health_warning(r),"before quarter")
	r.hp=30
	r.critical=S.health_warning(r)
	check(r.critical,"quarter")
	r.hp=36
	check(S.health_warning(r),"hysteresis")
	r.hp=36.1
	check(not S.health_warning(r),"recovered")
	r.hp=19.
	r.quick=["","","","",""]
	check(S.treatment(r).is_empty(),"empty belt")
	r.quick[0]="med"
	check(S.treatment(r).is_empty(),"no phantom key")
	var labels:=["herb","gauze","tonic","fish","med"]
	for j in 5:
		var id:String=labels[j]
		r.quick=["","","","",""]
		r.quick[j]=id
		give(id)
		var h:=S.treatment(r)
		check(h.get("key","")==id and h.get("slot",-1)==j,"treatment "+id)
		var hp:float=r.hp
		tap(KEY_1+j)
		check(is_equal_approx(r.hp-hp,h.get("hp",-1)) and a.count(id)==0,"treatment amount "+id)
		check(S.treatment(r).is_empty(),"clear highlight "+id)
		r.hp=19.0
	r.aid=true
	give("herb")
	give("med")
	r.quick=["herb","water","","","med"]
	r.vehicle.event="alarm"
	r.vehicle.alarm=r.time+21
	r.hp=18.
	var h:Dictionary=a.field_state.capture(a)
	check(h.heal.get("slot",-1)==4 and h.heal.get("hp")==48 and h.alarm,"best trained heal, alarm")
	await draw_frame("alarm")
	await click("quick5")
	check(r.hp==66.0 and not r.critical and a.count("med")==0,"healed, no consumption of other slot")
	r.hp=19.
	check(S.treatment(r).slot==0 and S.treatment(r).hp==16,"trained herbs")
	r.quick=["","","herb","",""]
	check(S.treatment(r).slot==2,"quick move")
	r.sleep=2.0
	check(S.treatment(r).is_empty(),"sleep blocks belt")
	r.sleep=0.0
	r.hp=0.0
	check(S.treatment(r).is_empty(),"dead cannot heal")

func rooms()->void:
	for site in Sites.BUILDINGS:
		fresh(9001)
		enter(site)
		var b:Dictionary=a.active_floor()
		var room:Dictionary=a.field_state.capture(a).room
		check(room.heading.contains(a.Halls.NAMES[site]) and room.heading.contains("1F"),"correct heading "+site)
		check(room.eligible==(site=="clinic") and not room.mission,"no contract outside clinic "+site)
		check(room.back.get("name","")=="西门" and not room.back.is_empty(),"entrance as return")
		await draw_frame(site+"_entry")
		has_all(["quick1","quick5","pause","map","bag","pick_indoor"],["route_map","turn","bike","bike_service"])
		var t:float=r.time
		tap(KEY_TAB)
		tick(0.53)
		check(a.layer=="floor" and is_equal_approx(r.time,t+.53),"floor map runs exactly once")
		tap(KEY_TAB)
		b.pos=b.stairs
		await press(KEY_E)
		check(b.floor==2 and not G.here(r),"stairs in "+site)
		room=a.field_state.capture(a).room
		check(room.heading.contains("2F") and room.back.get("name","")=="楼梯" and not room.eligible,"upstairs "+site)
		has_all(["quick2","next"],["route_map","bike_service","ward_go","map","bag"])
		for i in 4:
			if not "next" in a.u.regions:break
			await click("next")
		has_all(["quick2","map","bag"],["next"])
		tick(.36)
		b.pos=b.stairs
		tap(KEY_E)
		check(b.floor==1,"downstairs "+site)
		b.pos=L.WEST+Vector2(40,0)
		tap(KEY_E)
		await draw_frame()
		check(not a.inside() and r.mode=="foot" and a.cooldown(site)>89.9,"exit lockout "+site)
		has_all(["bag","sprint"],["pick_indoor","ward_go"])
	fresh()
	enter()
	r.clinic.pos=G.LIN-Vector2(65,0)
	var shape:Dictionary=a.field_state.capture(a)
	check(shape.room.detail.get("id")=="talk","prompt priority")
	await draw_frame("near_helper")
	var at:Vector2=a.u.regions.get("pick_indoor",Rect2()).get_center()
	move_to(at)
	await draw_frame()
	check(at!=Vector2.ZERO and a.u.at(at)=="pick_indoor","prompt does not evade mouse")
	await click("pick_indoor")
	has_all(["ward_accept","ward_later","ward_refuse"],["quick1","pick_indoor","map","bag"])
	await click("ward_accept")
	has_all(["ward_map_wire","ward_place_wire","ward_map_left","ward_auto","ward_go"])
	check(not a.u.regions.ward_map_wire.intersects(a.u.regions.ward_map_left),"map pin separation")
	await click("ward_map_wire")
	check(r.guard.slot=="wire","click floor pin")
	await click("ward_place_right")
	check(r.guard.slot=="right","click row")
	await click("ward_auto")
	await click("ward_go")
	check(r.guard.phase=="wave" and S.arrow(a).loan and a.arrow_reserve_text()=="∞","supply")
	var ready:int=I.weapon(r).loaded
	var bolts:int=a.reserve()
	check(not "fire" in a.held,"closing guard releases")
	point(Vector2(992,477),MOUSE_BUTTON_LEFT,true)
	tick(.06)
	check(r.guard.loaded==1 and r.shot_count==0,"double suppressed")
	var know:Dictionary=a.field_state.capture(a)
	check(know.room.mission and know.arrow.loan,"in combat")
	await press(KEY_TAB)
	tick(.4)
	check(a.layer=="floor" and r.guard.time>.4,"guard map time")
	tap(KEY_TAB)
	r.clinic.pos=L.WEST+Vector2(40,0)
	await draw_frame()
	move_to(a.u.regions.pick_indoor.get_center())
	mouse_click(true)
	tick(1.08)
	mouse_click(false)
	check(not a.inside() and r.guard.outcome=="主动撤退" and not S.arrow(a).loan,"real hold retreat")
	check(a.reserve()==bolts and a.arrow_loaded()==ready and "∞" not in a.arrow_reserve_text(),"arrow conservation")
	await press(KEY_B)
	has_all(["tab_workshop","tab_frame","close"],["ward_go","map"])
	await press(KEY_V)
	check(a.layer=="bike" and a.can_service() and a.near_bike(),"road inspection at bike parked by west door")
	tap(KEY_V)
	reload_profile()
	check(not G.supply(r) and r.guard.phase=="done","retreat durable")

func hazards()->void:
	fresh()
	r.map=true
	var t:float=r.time
	tap(KEY_TAB)
	tick(1)
	check(is_equal_approx(r.time,t+1.) and a.layer=="map","atlas clock")
	tap(KEY_ESCAPE)
	tick(.25)
	check(a.paused and is_equal_approx(r.time,t+1.),"pause map")
	tap(KEY_ESCAPE)
	tap(KEY_TAB)
	tap(KEY_B)
	tick(.25)
	check(is_equal_approx(r.time,t+1.25) and a.layer=="bag","bag clock")
	tap(KEY_B)
	move_to(Vector2(839,267))
	mouse_click(true,MOUSE_BUTTON_RIGHT)
	mouse_click(true)
	tick(.3)
	mouse_click(false)
	check(r.shot_count==1 and a.arrow_loaded()==0,"road fire")
	var supply:int=a.reserve()
	tap(KEY_R)
	tick(.18)
	tap(KEY_V)
	check(S.arrow(a).loading and S.arrow(a).progress>0,"reload in menu")
	tick(1.6)
	tap(KEY_V)
	check(a.arrow_loaded()==1 and a.reserve()==supply-1,"one paid round")
	input_key(KEY_D,true)
	mouse_click(true,MOUSE_BUTTON_RIGHT)
	a._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(a.held.is_empty() and not a.paused,"focus loss releases")
	mouse_click(false,MOUSE_BUTTON_RIGHT)
	await draw_frame()
	await click("pause")
	has_all(["resume","quit","settings"],["quick1","turn","bike"])
	t=r.time
	tick(2)
	check(r.time==t,"pause freezes")
	await click("resume")
	check(not a.paused and a.held.is_empty(),"resume clear")
	r.fatigue=44
	r.water=82
	r.food=79
	a.nap(15)
	await draw_frame()
	has_all(["wake"],["portrait_bag","map","bike","quick2"])
	t=r.time
	tick(.25)
	check(is_equal_approx(r.time,t+7.5),"sleep clock")
	tap(KEY_E)
	check(r.sleep==0,"wake early")

func buttons()->void:
	for level in [1.0,1.25,1.5]:
		fresh()
		a.s.scale=level
		a.s.reduced=level>1
		r.map=true
		r.max_hp=128.
		r.hp=115.
		r.max_sta=125.
		r.sta=109.
		var w:Dictionary=r.world
		A.read_sign(w)
		w.node="fork"
		w.nodes.fork.name="北山横向国道废弃避险中转站"
		w.edge=[]
		w.path=[]
		w.offset=0
		A.arrive(w,"fork")
		await draw_frame("long_"+str(int(level*100)))
		check(a.field_state.route(a).title.ends_with(w.nodes.fork.name),"long station")
		has_hits()
		await press(KEY_B)
		has_hits()
		await press(KEY_V)
		has_hits()
		tap(KEY_V)
		enter()
		await draw_frame()
		has_hits()
		print("HUD SCALE ",level," reduced=",a.s.reduced)
