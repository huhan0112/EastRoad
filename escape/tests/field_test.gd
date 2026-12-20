extends SceneTree
## Run in editor builds with -- --road-test to isolate durable profile writes.
const Game=preload("res://escape/main.gd")
const Inv=preload("res://escape/inventory.gd")
const Outfit=preload("res://escape/outfit.gd")
const Salvage=preload("res://escape/salvage.gd")
const Sites=preload("res://escape/sites.gd")
const Layout=preload("res://escape/clinic/layout.gd")
var app
var checks:=0
var failures:=0

func check(value:bool,message:String)->void:
	checks+=1
	if not value:
		failures+=1
		if failures<24: push_error("FIELD "+message)

func _initialize()->void:
	call_deferred("run")

func run()->void:
	if not OS.has_feature("editor") or "--road-test" not in OS.get_cmdline_user_args():
		push_error("Use -- --road-test")
		quit(2)
		return
	app=Game.new()
	root.add_child(app)
	app.set_process(false)
	app.p=app.ledger.create(1,421)
	app.p.draft="孤灯"
	app.p.appearance=app.actors.random_look(app.cosmetic)
	app.p.selected=0
	app.p.cycle=1
	for method in get_method_list():
		if str(method.name).begins_with("test_") and call(method.name)!=true:
			check(false,"aborted "+method.name)
	app.queue_free()
	await process_frame
	print("FIELD checks=%d failures=%d"%[checks,failures])
	quit(1 if failures or not checks else 0)

func fresh(value:int=1124)->Dictionary:
	app.test_seed=value
	app.p.run=app.make_run()
	app._go_game()
	var r:Dictionary=app.r
	r.protected=false
	r.guided=false
	r.time=52.0
	r.speed=0.0
	r.foes=[]
	r.lines=[]
	r.step=""
	r.attack_clock=999.0
	return r

func reload_run()->Dictionary:
	check(app.save_now(),"save before reload")
	app.p=app.ledger.read(1)
	app._go_game()
	return app.r

func enter(r:Dictionary,site:String)->void:
	r.site=site
	r.mode="foot"
	r.world.node=site
	r.world.edge=[]
	r.world.offset=0
	r.foot=Sites.offset(site,"west")
	app.begin_clinic("west")
	check(app.inside(),"enter "+site)

func test_indoor_drops()->bool:
	for site in Sites.BUILDINGS:
		var r:=fresh()
		enter(r,site)
		var gun:=Inv.make(r,"bow")
		var stack:=Inv.make(r,"bolt",8)
		check(Inv.give(r,[gun,stack])=="" and Inv.equip(r,gun.id)=="","arm")
		var b:Dictionary=app.active_floor()
		var dog:Dictionary=b.levels[0].mobs[0]
		dog.hp=1.0
		dog.pos=Vector2(259,480)
		app.mouse=app.hero_pos()+dog.pos-b.pos
		app.fire()
		check(dog.hp==0 and r.ground.size()==1,"shot leaves one bundle "+site)
		if r.ground.is_empty(): return false
		var item:Dictionary=r.ground[0]
		check(item.indoor and item.site==site and item.floor==1 and item.pos==dog.pos,"death position")
		check(not app.drop_in_reach(item) and app.count("hide")==0,"no auto pickup")
		check(not Salvage.record_kill(r,b,{"kill":true,"victim_id":dog.id}),"duplicate result ignored")
		app.recover_drop(0)
		check(not r.ground.is_empty(),"out of reach rejected")
		var expected:Array=item.items.duplicate(true)
		app.leave_clinic("west")
		check(r.mode=="foot" and not app.drop_in_reach(item),"not on the road")
		r=reload_run()
		check(r.ground.size()==1 and r.ground[0].items==expected,"preserved on exit and disk")
		check(r.lockouts[site]>r.time and r.visit[site],"visit and lockout")
		r.time=r.lockouts[site]+1
		enter(r,site)
		b=app.active_floor()
		b.pos=item.pos
		check(b.levels[0].mobs[0].hp==0,"enemy stays dead")
		b.floor=2
		check(not app.drop_in_reach(item),"wrong floor")
		b.floor=1
		var other:Dictionary=app.active_floor("depot" if site!="depot" else "east")
		other.pos=b.pos
		check(not app.current_room().visible_drop(other,item,true),"wrong site")
		r=reload_run()
		check(app.drop_in_reach(r.ground[0]),"reachable after room reload")
		app.interact()
		check(app.count("hide")==1 and app.count("bolt")==8+Inv.count(expected,"bolt"),"manual pickup")
		check(stack.id in r.trip_loot,"merged arrows retain actual ID")
		check(r.ground.is_empty() and r.looted[item.id]=="taken","claimed once")
		r=reload_run()
		check(not Salvage.record_kill(r,app.active_floor(),{"kill":true,"victim_id":dog.id}) and r.ground.is_empty(),"no respawn after collection")
		app.active_floor().pos=Layout.WEST+Vector2(44,0)
		app.leave_clinic("west")
		check(r.last_haul.items.get("hide",0)==1 and r.last_haul.items.get("bolt",0)==Inv.count(expected,"bolt"),"net haul excludes old arrows")
		check(r.awards.get("exit",0)==3,"raid award")
	return true

func test_walls_and_personal()->bool:
	var r:=fresh()
	enter(r,"clinic")
	var b:Dictionary=app.active_floor()
	b.pos=Vector2(465,283)
	var spot:={"indoor":true,"floor":1,"site":"clinic","pos":Vector2(520,283),"items":[Inv.make(r,"tool")]}
	check(not app.drop_in_reach(spot) and not app.current_room().visible_drop(b,spot),"wall blocks sight and pickup")
	var it:=Inv.make(r,"cloth",2)
	Inv.give(r,[it])
	b.pos=Vector2(232,480)
	app.set_panel("bag")
	app.bag.selected=it.id
	app._bag_event("drop","press")
	check(r.ground.size()==1 and r.ground[0].site=="clinic","personal drop scoped")
	app.close_panel()
	app.recover_drop(0)
	check(r.trip_loot.is_empty() and app.count("cloth")==2,"reclaim is not new loot")
	return true

func test_partial()->bool:
	var r:=fresh()
	enter(r,"clinic")
	var it:=Inv.make(r,"bolt",1)
	Inv.give(r,[it])
	r.cap=0.5
	var pile:=[Inv.make(r,"bolt",3),Inv.make(r,"tool")]
	r.ground=[{"indoor":true,"floor":1,"site":"clinic","pos":app.active_floor().pos,"items":pile,"id":"indoor_partial"}]
	app.recover_drop(0)
	check(app.count("bolt")==4 and app.count("tool")==0 and pile.size()==1,"take what fits")
	app.recover_drop(0)
	check(pile.size()==1 and app.count("bolt")==4,"no copies when full")
	r.cap=15
	app.recover_drop(0)
	check(r.ground.is_empty() and app.count("tool")==1,"return for remainder")
	return true

func test_drop_table()->bool:
	var r:=fresh()
	for site in Sites.BUILDINGS:
		var seen:={}
		for i in 650:
			var loot:=Salvage.dog_loot(r,site,"roll"+str(i))
			for it in loot: seen[it.kind]=true
			check(loot.all(func(it): return it.kind in ["hide","bolt","scrap","bearing","tool","gear"]),"safe loot table")
		check(seen.size()==6,"all six possible "+site)
	return true

func test_migration()->bool:
	var r:=fresh(29891)
	enter(r,"clinic")
	var old_box:Dictionary=r.boxes.clinic_1_desk
	old_box.shown=1
	old_box.spent=0.88
	old_box.items.pop_front()
	r.clinic.levels[0].doors[0].open=true
	r.clinic.levels[1].mobs[0].hp=0
	r.clinic.pos=r.clinic.levels[0].boxes[2].rect.get_center()
	var original:Vector2=r.clinic.pos
	r.expedition_version=1
	for site in Sites.BUILDINGS:
		for level in app.active_floor(site).levels:
			for box in level.boxes.slice(2): r.boxes.erase(box.id)
			level.boxes.resize(2)
	r.erase("worn")
	r=reload_run()
	check(r.clinic.pos==original and r.clinic.levels[0].doors[0].open and r.clinic.levels[1].mobs[0].hp==0,"old actors unchanged")
	check(app.clinic._geometry(r.clinic.levels[0]).free_at(r.clinic.pos),"no chest on old position")
	check(r.boxes.clinic_1_desk==old_box and r.expedition_version>=2,"old progress")
	for site in Sites.BUILDINGS:
		for level in app.active_floor(site).levels: check(level.boxes.size()==6,"added four to "+site)
	var preserved:Dictionary=r.boxes.duplicate(true)
	r=reload_run()
	check(r.boxes==preserved,"idempotent migration")
	return true

func test_equipment()->bool:
	var r:=fresh()
	var gun:=Inv.make(r,"bow")
	Inv.give(r,[gun])
	Inv.equip(r,gun.id)
	var base:=Inv.power(r)
	var base_mass:=Inv.carried(r)
	for kind in Outfit.PARTS:
		var item:=Inv.make(r,kind)
		var mass:=Inv.carried(r)
		check(Inv.give(r,[item])=="" and Inv.wear(r,item.id)=="","wear "+kind)
		check(is_equal_approx(Inv.carried(r),mass+Inv.weight([item])),"worn mass "+kind)
		var slot:int=Outfit.PARTS[kind][Outfit.SLOT]
		check(Outfit.piece(r,slot).id==item.id,"correct position")
		check(Inv.give(r,[item])!="","duplicate worn ID blocked")
		for old in r.bag.duplicate():
			Inv.drop(r,"bag",old.id)
	check(r.worn.size()==4 and Inv.power(r)>base,"four slots and personal combat rating")
	var before:=Inv.power(r)
	r.fits=["frame_brace","drive","siren","patch","wide_rack"]
	r.dur=1
	r.rack=true
	r.cargo_cap=50.0
	r.mode="inside"
	check(Inv.power(r)==before,"independent of vehicle")
	var hp:float=r.hp
	app.damage(20,"check")
	check(is_equal_approx(r.hp,hp-20*Outfit.factor(r,Outfit.DAMAGE_REDUCTION)) and r.dur==1,"personal armor only")
	check(Inv.damage(Inv.weapon(r),r)==9 and Outfit.dodge(r)==11,"bracer and boots")
	r.mode="foot"
	r=reload_run()
	check(r.worn.size()==4 and Inv.power(r)==before,"gear on disk")
	for it in r.worn.duplicate():
		check(Inv.transfer(r,"worn","bag",it.id)=="","remove")
		Inv.drop(r,"bag",it.id)
	check(Inv.power(r)==base and Inv.carried(r)==base_mass,"no residual buffs")
	for k in Inv.VITALS:
		r.sta=5
		r.hp=2
		r.food=0
		r.water=0
		r.fatigue=45
		var it:=Inv.make(r,k)
		check(Inv.give(r,[it])=="" and Inv.use(r,it.id)=="" and app.count(k)==0,"consume "+k)
		for stat in Inv.VITALS[k]: check(r[stat]=={"sta":5,"hp":2,"food":0,"water":0,"fatigue":45}[stat]+Inv.VITALS[k][stat]*(-1 if stat=="fatigue" else 1),"applied "+stat)
	var a:=Inv.make(r,"helmet")
	var b:=Inv.make(r,"beanie")
	Inv.give(r,[a,b])
	Inv.wear(r,a.id)
	for i in 19: Inv.give(r,[Inv.make(r,"sight")])
	var snapshot:=var_to_bytes([r.bag,r.worn])
	check(Inv.wear(r,b.id)!="" and snapshot==var_to_bytes([r.bag,r.worn]),"atomic full bag swap")
	return true

func test_sites()->bool:
	var r:=fresh()
	var tiers:={}
	var stock:={}
	var ids:={}
	r.map=true
	r.world.signed=true
	for site in Sites.POINTS:
		if not (site in Sites.OUTER): continue
		r.mode="foot"
		r.world.edge=[]
		if site=="wagon":
			r.world.node="start"
			r.world.edge=["start","shop"]
			r.world.offset=r.water_x
		else: r.world.node=site
		var where:=[]
		for p in Sites.points(site,0):
			var id:String=p.key
			if id not in Sites.LOOT: continue
			check(id not in ids,"unique container "+id)
			ids[id]=true
			check(is_equal_approx(Sites.offset(site,id),p.d),"offset "+id)
			check(absf(p.d)<app.C.FOOT_LIMIT,"foot radius "+id)
			r.foot=p.d
			var options:Array=app.interactions()
			check(options.any(func(opt):return opt[0]==id),"approach "+id)
			var list:Array=app._road_points().filter(func(q):return q.key==id)
			check(list.size()==1 and absf(list[0].rect.get_center().x-app.C.GROUND.x)<1.0,"render anchor "+id)
			where.append(p.d)
			check(Sites.owner(id)==site,"indexed "+id)
		where.sort()
		var building:bool=site in Sites.BUILDINGS
		check(where.size()>= (2 if building else 4) and where.size()<=(4 if building else 8),"container count "+site)
		for j in range(1,where.size()):
			var gap:float=where[j]-where[j-1]
			check(gap>=7.99 and gap<=35.01,"gap "+site+" = "+str(gap))
	for key in Sites.LOOT: check(key in ids,"reachable "+key)
	for id in r.boxes:
		var box:Dictionary=r.boxes[id]
		tiers[box.tier]=true
		check(not box.items.is_empty(),"supplied "+id)
		for it in box.items: stock[it.kind]=true
		if box.floor>0: ids[id]=true
	check(ids.size()>=35*3,"physical density")
	check(tiers.size()==4,"four grades")
	for key in Inv.ITEMS:
		check(key in stock or key=="hide","available item "+key)
		check(app.u.art.has(key),"unique icon "+key)
	check(Inv.count(r.boxes.depot_2_precise.items,"bearing")==1 and Inv.count(r.boxes.hold.items,"bearing")==1,"two stable bearings")
	check(Inv.count(r.boxes.parts.items,"tool")==1,"guaranteed tool")
	var least:=1000
	var most:=0
	for seed_value in 64:
		var w:Dictionary=app.atlas.generate(seed_value)
		var spots:=Sites.clusters(w)
		var actual:=ids.size()
		for key in spots:
			var pair:Array=Array(String(key).split("|"))
			var length:float=w.nodes[pair[0]].links[pair[1]]*1000.0
			var pos:=0.0
			for j in spots[key].size():
				var pt:Dictionary=spots[key][j]
				var delta:float=pt.meters-pos
				if j%2: check(is_equal_approx(delta,12.0),"paired containers")
				else: check(delta>90.0 and delta<=240.0,"lay-by spacing")
				pos=pt.meters
				actual+=1
			check(length-pos>90 and length-pos<=240,"last lay-by")
		least=mini(least,actual)
		most=maxi(most,actual)
	print("SITE_DENSITY fixed=",ids.size()," 64 seeds total=",least,"..",most)
	var first:String=app.roadside.keys()[0]
	var stop:Dictionary=app.roadside[first][0]
	r.world.edge=Array(first.split("|"))
	r.world.node=r.world.edge[0]
	r.world.offset=stop.meters/1000.0
	r.foot=0
	check(app.interactions()[0][0]==stop.key,"lay-by reachable")
	app.interact()
	check(app.layer=="search" and r.search_id==stop.key,"E opens selected lay-by")
	app._reveal(0.5)
	app.close_panel()
	r.world.dir=-1
	r=reload_run()
	check(app.interactions()[0][0]==stop.key and r.boxes[stop.key].spent==0.5,"lay-by persists through load and reversal")
	return true

func test_rest()->bool:
	var r:=fresh()
	r.world.node="parts"
	r.water=90.0
	r.food=90.0
	r.fatigue=86.0
	r.sta=2
	for spec in [[0,0],[39.9,0],[40,1],[64.9,1],[65,2],[84.9,2],[85,3],[100,3]]:
		r.fatigue=spec[0]
		check(app.C.fatigue_stage(r.fatigue)==spec[1],"fatigue boundary")
		r.sta=0
		app.restore_stamina(1.0,10)
		check(is_equal_approx(r.sta,10.0*app.C.RECOVERY[spec[1]]),"stamina recovery tier")
	r.step="open_bow"
	r.protected=true
	r.fatigue=51.0
	var t:float=r.time
	app.game_tick(0.8)
	check(r.time>t+0.79 and r.fatigue==51 and not app.teaching_stop(),"training clock moves without fatigue")
	r.protected=false
	app.paused=true
	t=r.time
	app.game_tick(0.8)
	check(t==r.time and r.fatigue==51,"pause")
	app.paused=false
	r.speed=22.0
	app._fatigue(3.0)
	var normal:float=r.fatigue-51.0
	r.fatigue=51.0
	app.held.right=true
	app._fatigue(3.0)
	check(r.fatigue>51+normal,"sprint")
	app.held.clear()
	r.fatigue=51.0
	r.cap=1.0
	r.bag=[Inv.make(r,"scrap",1)]
	app._fatigue(3.0)
	check(r.fatigue>51+normal,"burden")
	for minutes in [15,30,60]:
		r=fresh()
		r.world.node="parts"
		r.food=100.0
		r.water=100.0
		r.fatigue=90.0
		var plan:Dictionary=app.rest_plan(minutes)
		check(plan.reason=="" and not plan.risk,"rest allowed")
		var now:float=r.time
		app.nap(minutes)
		app.game_tick(0.25)
		r=reload_run()
		check(r.sleep>0,"saved nap")
		app.game_tick(6.0)
		check(r.sleep==0 and absf(r.time-now-plan.duration)<0.001,"wake on time")
		check(absf(90.0-r.fatigue-plan.restore)<0.001,"recover promised fatigue")
		check(absf(100.0-r.water-plan.water)<0.001 and absf(100.0-r.food-plan.food)<0.001,"ration costs")
		check(app.C.time_label(r.time)==plan.time and r.vehicle.away==0 and r.vehicle.event=="none","no bike incident")
	r=fresh()
	r.world.node="parts"
	r.water=90.0
	r.fatigue=60.0
	r.attack_clock=1.5
	check(app.rest_plan(60).risk,"risk shown")
	app.nap(60)
	app.game_tick(2.0)
	check(app.count_foes()>0 and r.fatigue>55 and r.sleep==0,"threat wakes early")
	r.foes=[]
	r.time=app.atlas.eta(app.east_pos(),0)-50
	check("黑雾" in app.rest_plan(15).reason,"fog prevents bad rest")
	r.time=122
	r.water=10
	check("缺水" in app.rest_plan(30).reason,"thirst prevents bad rest")
	return true

func test_keys()->bool:
	var r:=fresh()
	r.protected=true
	r.first=true
	for step in ["intro","boost","ease","brake","open_bow","aim","reload","drop","stop_water"]:
		r.step=step
		check(app._allowed("left") and app._allowed("right") and not app.teaching_stop(),"A/D optional "+step)
	app.game_key("skip")
	check(not r.protected and r.took_bow and app.equipped() and r.practice==0,"skip with real bow")
	check(app.cruise_speed()==20 and app.sprint_speed()==34,"armed speeds")
	app.game_pointer("","wheel_down")
	check(r.slot==-1 and app.cruise_speed()==23 and app.sprint_speed()==39,"empty hand speed")
	r.fits=["drive"]
	check(app.cruise_speed()==26 and app.sprint_speed()==43,"drive speed")
	r.dur=12
	check(app.cruise_speed()<20,"durability penalty")
	r.dur=75
	app.game_pointer("","wheel_up")
	check(app.equipped(),"back to one bow")
	app.mouse=Vector2(840,280)
	app.fire()
	check(Inv.weapon(r).loaded==0,"shot")
	var old:int=app.count("bolt")
	app.reload_bow()
	app.load_tick(0.5)
	app.game_pointer("","wheel_up")
	app.load_tick(3.0)
	check(r.slot==-1 and app.count("bolt")==old and r.equip[0].loaded==0,"switch cancels pending reload")
	var extra:=Inv.make(r,"bow",1,1,31)
	check(Inv.give(r,[extra])=="" and Inv.equip(r,extra.id)=="","two bows")
	for dir in ["wheel_up","wheel_down"]:
		var initial:int=r.slot
		var visited:={}
		for i in 3:
			app.game_pointer("",dir)
			visited[r.slot]=true
		check(r.slot==initial and visited.size()==3 and -1 in visited,"wheel loop "+dir)
	for tab in ["bag","map","floor","bike","door","chapter","npc","search"]:
		app.set_panel(tab)
		var current:int=r.slot
		app.game_pointer("","wheel_up")
		check(r.slot==current,"modal owns wheel "+tab)
	app.set_panel("")
	var shots:int=r.shot_count
	var n:int=app.count("water")
	r.water=18
	app.game_pointer("quick1","press")
	check(app.count("water")==n-1 and r.shot_count==shots and r.water==53,"click quick, no shot")
	app.game_key("quick1")
	check(r.water==88 and app.count("water")==0 and r.quick[0]=="water","empty retains binding")
	app.game_pointer("quick1","press")
	app.game_pointer("quick1","double")
	check(r.shot_count==shots,"empty slot no shot")
	app.game_pointer("","wheel_down")
	r.slot=-1
	r=reload_run()
	check(r.slot==-1 and r.equip.size()==2 and r.equip[1].loaded==1,"empty hand persists")
	return true

func test_chapter()->bool:
	var r:=fresh(81151)
	var w:Dictionary=r.world
	r.map=true
	var intel=app.Intel
	w.signed=true
	w.prev="east"
	w.node="span"
	w.path=[]
	w.target=""
	intel.arrive(w,"span")
	var err:String=app.atlas.select(w,"horizon",r.time,app.cruise_speed())
	check(err=="","horizon available from tower")
	r.water=100
	r.food=100
	app.game_key("right")
	for i in 150:
		app.game_tick(1)
		if app.at_horizon(): break
	check(app.at_horizon() and r.speed==0 and r.gate_m==0,"stop by bus")
	check("第一章出口" in app.goal()[1],"hud names exit")
	app.game_key("act")
	check(r.mode=="foot","search before leaving")
	r.foot=Sites.offset("horizon","driver")
	app.game_key("act")
	check(app.layer=="search" and r.search_id=="driver","open cab")
	app._reveal(10)
	app._bag_event("take_%d"%r.boxes.driver.items[0].id,"press")
	var before:Array=r.boxes.driver.items.duplicate(true)
	app.close_panel()
	app.begin_chapter_exit()
	check(app.layer=="","no entry on foot")
	r.foot=0.0
	app.game_pointer("pick_ride","press")
	check(r.mode=="ride","back to bicycle")
	w.signed=false
	r.map=false
	app.game_key("right")
	app.game_tick(.25)
	check("地图" in app.goal()[1] and r.gate_m==0 and r.speed==0,"missing sign hint")
	app.game_key("act")
	check(app.exit_requirement()=="","verify on site without softlock")
	app.game_key("right")
	app.game_tick(3)
	check(r.gate_m>0 and r.gate_m<48,"rolling to exit")
	app.clear_controls()
	app.game_key("left")
	app.game_tick(3)
	app.game_key("turn")
	check(w.dir<0,"turn before gate")
	app.game_key("left")
	app.game_tick(8)
	check(r.gate_m==0.0 and r.speed==0,"ride back to coach")
	app.game_key("turn")
	app.game_key("right")
	app.game_tick(15)
	check(app.at_gate() and r.speed==0,"autostop at illuminated gate")
	r=reload_run()
	check(app.at_gate() and app.interactions()[0][0]=="horizon_exit","gate position survives load")
	app.interact()
	check(app.layer=="chapter" and not r.chapter_complete,"settlement before commit")
	var clock:float=r.time
	var report:Dictionary=r.chapter_result.duplicate(true)
	check(report.searches>=1 and not report.items.is_empty() and report.elapsed>0 and report.dur>0 and report.has("losses"),"all settlement fields")
	app.game_tick(22)
	check(r.time==clock,"settlement freezes fog")
	app.game_pointer("chapter_back","press")
	check(app.layer=="" and r.world.dir==-1 and not r.chapter_complete,"decline transition")
	app.game_key("turn")
	app.game_key("act")
	app.game_key("act")
	check(r.chapter_complete and r.chapter==2 and app.p.stats.chapter==2 and app.layer=="chapter","confirmed transition")
	var state:=var_to_bytes([r.awards,r.bag,app.p.stats])
	app.game_key("act")
	check(state==var_to_bytes([r.awards,r.bag,app.p.stats]),"transition cannot double credit")
	r=reload_run()
	check(r.chapter_complete and app.layer=="chapter" and r.boxes.driver.items==before and r.chapter_result==report,"chapter report and loot persist")
	app.game_pointer("chapter_back","press")
	check(app.layer=="" and r.chapter_complete and r.world.dir<0,"return after transition")
	return true

func test_distances()->bool:
	var r:=fresh()
	r.step="scope"
	r.world.node="fork"
	r.world.edge=["fork","short"]
	r.world.offset=0.04
	r.world.path=["short"]
	r.map=true
	var w:Dictionary=r.world
	check(" m" not in app.goal()[1],"unrevealed shed no distance")
	for id in w.nodes: app.Intel.mark(w,id,app.Intel.VISITED)
	for pair in w.edges: app.Intel.opened(w,pair[0],pair[1])
	check(not is_finite(app.point_m("parts")) and " m" in app.goal()[1],"cross-segment route via discovered roads")
	var km:float=app.atlas.plans(w,r.time,app.cruise_speed()).parts.km
	check(app.C.distance(km*1000) in app.goal()[1],"actual route distance")
	w.edge=["parts","fork"]
	w.offset=0.12
	w.path=["fork"]
	check("身后" in app.goal()[1],"shed behind")
	w.dir=-1
	check("120 m" in app.goal()[1],"turned towards shed")
	r.time=app.atlas.eta(w.nodes.parts.east,0)+1
	check("黑雾" in app.goal()[1],"fogged destination")
	w.path=["depot"]
	check("重新选路" in app.atlas.navigation(w),"non-adjacent stale route")
	w.path=["removed"]
	check("重新选路" in app.atlas.navigation(w),"removed destination")
	for n in [INF,-INF,NAN,1.0e20]:
		check("待确认" in app.C.distance(n) and "待确认" in app.C.remain(n),"finite labels")
	return true

func supply(r:Dictionary,index:int)->void:
	for key in app.Workshop.RECIPES[index][4]:
		var amount:int=app.Workshop.RECIPES[index][4][key]
		var item:=Inv.make(r,key,amount)
		check(Inv.give(r,[item])=="","supply "+key)

func test_plans()->bool:
	var r:=fresh()
	var w=app.Workshop
	r.bag.clear()
	r.cargo.clear()
	r.equip.clear()
	r.worn.clear()
	r.fits.clear()
	r.rack=false
	r.blueprints.clear()
	app.p.stats.blueprints=[]
	var original:float=r.max_dur
	var cap:float=r.cargo_cap
	var repair:int=r.repairs
	var n:=0
	for i in w.PARTS.size():
		for index in w.CHAINS[i]:
			check(index==w.next_plan(r,i),"correct next recipe")
			var before:=var_to_bytes(r)
			check(not w.ready(r,w.RECIPES[index]) and w.install(r,index)!="" and var_to_bytes(r)==before,"no material no payment")
			supply(r,index)
			check(w.ready(r,w.RECIPES[index]),"available recipe")
			if r.rack: check(Inv.transfer(r,"bag","cargo",r.bag[0].id)=="","move material to rack")
			app.set_panel("bike")
			app.bike_tab="frame"
			app.bike_part=i
			var id:="upgrade_%d"%index
			app.bike_action(id)

			check(r.bag.is_empty() and r.cargo.is_empty() and w.installed(r,index),"exact cost "+str(index))
			n+=1
			check(r.blueprints.size()==n and app.p.stats.blueprints.size()==n and w.level(r)==1+n,"blueprint on purchase")
			var paid:=var_to_bytes(r)
			app.bike_action(id)
			check(var_to_bytes(r)==paid,"duplicate old click ignored")
		check(w.rank_of(r,i)==w.CHAINS[i].size(),"max rank "+str(i))
	check(r.max_dur==original+65 and r.cargo_cap==cap+18 and r.repairs==repair+30,"tier contributions")
	check(Inv.grid("cargo",r)==Vector2i(5,4) and app.sprint_speed()==49 and w.brake(r)==22 and w.light(r)==32,"top vehicle")
	for index in range(5,15):
		supply(r,index)
		app.bike_action("workshop")
		app.bike_action("plan%d"%index)
		app.bike_action("upgrade_%d"%index)
		check(r.bag.is_empty() and w.installed(r,index),"personal recipe "+str(index))
	check(app.p.stats.blueprints.size()==30 and r.fits.size()==30,"complete collection")
	r=reload_run()
	check(r.max_dur==original+65 and r.cargo_cap==cap+18 and r.repairs==repair+30 and r.fits.size()==30,"no duplicate buff on load")
	var gear:=Inv.make(r,"helmet")
	Inv.give(r,[gear])
	Inv.wear(r,gear.id)
	app.die("回归测试")
	app.p=app.ledger.read(1)
	check(app.p.run.is_empty() and app.p.stats.blueprints.size()==30 and app.p.receipt.lost==1,"death retains knowledge only")
	app.p.selected=0
	app.p.cycle+=1
	r=fresh(9324)
	check(r.fits.is_empty() and r.worn.is_empty() and not r.rack and w.level(r)==1 and r.blueprints.size()==30,"rebirth no mods")
	app.p.stats.blueprints=[]
	r.fits=["frame_brace","wide_rack","patch"]
	r.max_dur=120
	r.cargo_cap=16
	r.repairs=10
	r.rack=true
	r.erase("wide_rack")
	r.erase("blueprints")
	r=reload_run()
	check(w.rank_of(r,0)==1 and w.rank_of(r,2)==2 and w.rank_of(r,6)==1 and r.wide_rack,"legacy flags mapped")
	check(r.max_dur==120 and r.cargo_cap==16 and r.repairs==10 and r.blueprints.size()==4,"legacy no reapplication")
	return true

func test_sourcing()->bool:
	var r:=fresh()
	check(app.source_sites("bearing").is_empty(),"undiscovered destinations hidden")
	app.pin_site("depot","bearing")
	check(r.pin=="","cannot mark hidden")
	app.Intel.mark(r.world,"depot",app.Intel.FOUND)
	check(app.source_sites("bearing")==["depot"],"known source only")
	app.game_key("bike")
	app.bike_action("part_1")
	app.bike_action("source_bearing")
	check(app.bike_material=="bearing","material panel")
	app.bike_action("pin_depot")
	check(r.pin=="depot" and r.pin_kind=="bearing","pin via workshop")
	r=reload_run()
	check(app._map_ctx().pin=="depot","pin persists")
	r.boxes.depot_2_precise.items.clear()
	check(app.source_sites("bearing").is_empty(),"source exhausted")
	app._map_event("mark_depot")
	check(r.pin=="","unpin")
	return true

func test_storage_and_guards()->bool:
	var r:=fresh()
	var w=app.Workshop
	var base:float=r.cap
	var item:=Inv.make(r,"scrap",4)
	check(Inv.give(r,[item,Inv.make(r,"bolt",3),Inv.make(r,"water"),Inv.make(r,"bandage"),Inv.make(r,"helmet"),Inv.make(r,"food"),Inv.make(r,"gauze")])=="","mixed inventory")
	var wait:=var_to_bytes(r)
	check(Inv.unload_materials(r).moved==0 and var_to_bytes(r)==wait,"no rack")
	r.rack=true
	r.cargo_cap=1.8
	var before:=Salvage.totals(r,true)
	var result:=Inv.unload_materials(r)
	check(result.moved==2 and result.left==2 and result.error!="","partial stack due to mass")
	check(app.count("scrap")==2 and Inv.count(r.cargo,"scrap")==2 and r.cargo.size()==1,"only material moved")
	check(before==Salvage.totals(r,true) and r.cargo[0].id!=item.id,"split conserved and unique")
	r.bag.clear()
	r.cargo.clear()
	r.cargo_cap=8
	var prot:=Inv.make(r,"gear")
	prot.protected=true
	Inv.give(r,[prot])
	check(Inv.unload_materials(r).moved==0,"protected material stays")
	r.bag.clear()
	r.mode="inside"
	supply(r,0)
	wait=var_to_bytes(r)
	check(w.install(r,0)!="" and var_to_bytes(r)==wait,"no workbench in building")
	r.mode="foot"
	r.foot=9.0
	check(w.install(r,0)!="","no payment from afar")
	r.foot=0.0
	r.bag.clear()
	supply(r,16)
	wait=var_to_bytes(r)
	check(w.install(r,16)!="" and var_to_bytes(r)==wait,"predecessor enforced")
	r.bag.clear()
	r.cap=base
	r.mode="ride"
	r.speed=0
	r.world.node="depot"
	r.vehicle.risk_site="parts"
	check(is_equal_approx(app.Vehicle.chance(r),0.2),"current risk used")
	return true
