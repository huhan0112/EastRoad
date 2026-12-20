extends "res://escape/shell.gd"
const Outfit = preload("res://escape/outfit.gd")
const C = preload("res://escape/rules.gd")
const Atlas = preload("res://escape/atlas.gd")
const Clinic = preload("res://escape/clinic.gd")
const Halls = preload("res://escape/clinic/halls.gd")
const Intel = preload("res://escape/atlas/intel.gd")
const Salvage = preload("res://escape/salvage.gd")
const Sites = preload("res://escape/sites.gd")
const Vehicle = preload("res://escape/vehicle.gd")
const Workshop = preload("res://escape/workshop.gd")
const FieldState=preload("res://escape/field/state.gd")
const Guard = preload("res://escape/guard/control.gd")
const PEOPLE := [["赵春生","补胎匠"],["孙桂兰","村医"],["李长顺","收费员"],["陈小满","代课老师"],["何水生","摆渡人"],["宋巧云","修表匠"],["郭小冬","护林员"],["余秀","药剂师"]]
var roadside:Dictionary={}
var atlas:=Atlas.new()
var clinic:=Clinic.new()
var guard:=Guard.new()
var field_state:=FieldState.new()
var last_quick:=-1
var quick_at:=-1.0
var buckle_at:=-1.0
var rooms: Dictionary={"clinic":clinic,"east":Clinic.new(),"depot":Clinic.new()}
var plan_idx:=2
var combat_rng:=RandomNumberGenerator.new()
var bag_rewards: Array=[]
var battle_text: Array=[]
var book=preload("res://escape/book/crafting.gd").new()
var book_history:Array=[]
var rack_open:=false
var last_book_hit:=-10.0
var shown_weapon_id:=0
var prompt_select:=""
var last_book_at:=Vector2(-99,-99)
var bike_tab:="frame"
var workshop_index:=5
var bike_part:=0
var bike_material:=""
var source_page:=0
var haul_timer:=0.0
var low_hint:=""
var observed:=0.0
var aim_on:=false
var last_shot: Dictionary={}
var rest_minutes:=15
var result_page:=0
var test_seed:=0
var debug_stats:Dictionary={}

func ride_forward_action() -> String:
	return "right" if r.world.dir>0 else "left"

func ride_brake_action() -> String:
	return "left" if r.world.dir>0 else "right"

func ride_forward_key() -> String:
	return "D" if ride_forward_action()=="right" else "A"

func ride_brake_key() -> String:
	return "A" if ride_brake_action()=="left" else "D"

func ride_forward_held() -> bool:
	return ride_forward_action() in held

func ride_brake_held() -> bool:
	return ride_brake_action() in held

static func stream(seed_value:int,key:String)->RandomNumberGenerator:
	var result:=RandomNumberGenerator.new()
	result.seed=hash([seed_value,key])
	return result

func make_run() -> Dictionary:
	var value:int=test_seed if test_seed>0 else randi_range(100000,999999999)
	var npc_rng:=stream(value,"npc")
	var who:Array=PEOPLE[npc_rng.randi_range(0,PEOPLE.size()-1)]
	var npc_look:Dictionary=actors.random_look(npc_rng)
	npc_look.sex=int(who[0] in ["孙桂兰","陈小满","宋巧云","余秀"])
	var npc:={"name":who[0],"job":who[1],"look":npc_look,"met":false,"accepted":false,"stock":4,"gift":false,"favor":0,"gone":false,"status":"fresh","trade":0,"faction":"河岸互助队" if npc_rng.randi_range(0,1) else "南站商旅","limit":npc_rng.randi_range(2700,3300),"at":"trader"}
	var loot:=stream(value,"loot")
	var first:bool=s.get("full_tutorial",false) or not p.stats.get("chase_clear",false)
	var d:Dictionary={
		"id":"%s/%d/%d"%[p.uid,p.cycle,value],"seed":value,"time":0.0,"start":-1.0 if first else 0.0,"place":"西段公路",
		"name":p.draft,"look":p.appearance.duplicate(true),"pick":p.selected,"kills":0,"meters":0.0,"awards":{},"facts":{},
		"world":atlas.generate(value,p.stats.get("places",[])),"clinic":clinic.generate(value),"guard":Guard.initial(),
		"sites":{},"site":"clinic","lockouts":{},"fits":[],"focus_done":[],"hint":"","visit":{},"last_haul":{},"unloaded":false,"looted":{},"npc":npc,"boxes":{},"ground":[],"vehicle":{"id":"bike","locked":false,"at":{},"manifest":[],"event":"none","away":0.0,"alarm":0.0,"loss":""},
		"panel":"","mode":"ride","foot":0.0,"speed":C.CRUISE,"pedal":0.0,"braking":false,"sprinting":false,"walk_phase":0.0,"sta":100.0,"fatigue":0.0,"tired":false,"water":25.0,"food":79.0,"dur":75.0,"sleep":0.0,
		"first":first,"protected":first,"step":"intro","step_time":0.0,"previous":"","map_step":"","chapter":1,"chapter_complete":false,"blueprints":p.stats.get("blueprints",[]).duplicate(),"lines":[],"water_x":C.WATER_X+loot.randf_range(-0.025,0.025),"wreck_x":C.WRECK_X+loot.randf_range(-0.012,0.012),"sign_x":C.MAP_X+loot.randf_range(-0.012,0.012),
		"foes":[],"dodge":0.0,"immune":0.0,"dodge_cd":0.0,"damage_flash":0.0,"reload":0.0,"load_dur":0.0,"load_id":0,"recoil":0.0,"practice":0,"foe_serial":0,"shot_count":0,"opportunities":0,"attacks_hit":0,"attack_clock":175.0,"random_state":stream(value,"fight").state,"encounters":0,
		"search_id":"","searches":0,"cooldown":0.0,"entry_pos":Vector2.ZERO,"door":"west","trip_loot":[],"harvest_at":0.0,"credits":40,"node_time":0.0,"road_hint":"","took_bow":false,"map":false,"last_damage":"","last_drink":0.0,"turns":0,"guided":s.get("full_tutorial",false) or not p.stats.get("map_clear",false),"last_phase":0,
	}
	d.merge(Ledger.bonuses(p))
	Inv.setup(d)
	d.sta=d.max_sta
	d.hp=d.max_hp
	d.quick=["water","food","med","herb",""]
	d["hp"]=float(d.hp)
	_add_sites(d,loot,false)
	d.treasury=loot.randi_range(1,1000)
	p.stats.log=[]
	return d

func _add_sites(d:Dictionary,loot:RandomNumberGenerator,legacy:bool) -> void:
	for key in Sites.LOOT:
		var site_key:=Sites.owner(key)
		if key in d.boxes:
			Salvage.finish(d,key,site_key,false)
			continue
		var entry:Array=Sites.LOOT[key]
		var supplies:Dictionary=entry[2].duplicate()
		if key in ["driver","bench","short","parcel","survey","hold"]:
			supplies["bolt"]=int(supplies.get("bolt",0))+loot.randi_range(0,3)
		d.boxes[key]=_cache(d,entry[0],entry[1],supplies.keys(),supplies.values(),loot)
		Salvage.finish(d,key,site_key,true)
	for id in Sites.BUILDINGS:
		if id not in d.world.nodes: continue
		if id!="clinic" and not d.sites.has(id):
			d.sites[id]=Halls.make(id,d.seed)
		var data:Dictionary=d.clinic if id=="clinic" else d.sites[id]
		if data.levels.any(func(level): return level.boxes.size()<6):
			var template:Dictionary=clinic.generate(d.seed) if id=="clinic" else Halls.make(id,d.seed)
			clinic.extend_layout(data,template,d.ground)
		for box in clinic.boxes(data):
			if box.id in d.boxes:
				Salvage.finish(d,box.id,id,false)
				continue
			var counts:Array=[]
			for k in box.kinds:
				counts.append({"water":2,"food":2,"bolt":6,"scrap":2,"gear":2,"herb":2}.get(k,1))
			d.boxes[box.id]=_cache(d,box.title,box.seconds,box.kinds,counts,loot)
			d.boxes[box.id].floor=box.floor
			Salvage.finish(d,box.id,id,true)
	roadside=Sites.clusters(d.world)
	for route in roadside:
		for item in roadside[route]:
			var key:String=item.key
			var created:bool=not d.boxes.has(key)
			if created:
				var gen:=stream(d.seed,key)
				d.boxes[key]=_cache(d,item.title,2.0,item.materials.keys(),item.materials.values(),gen)
			Salvage.finish(d,key,route,created)
	if legacy:
		# 早期版本的路牌兼作箱子，旧物资移到附近的工具柜，不能凭升级再领一次。
		if d.search_id in ["fork","east"]:
			d.panel=""
			d.search_id=""
		for pair in [["fork","locker"],["east","east_1_bags"]]:
			if not d.boxes.has(pair[0]): continue
			var old:Dictionary=d.boxes[pair[0]]
			d.boxes.erase(pair[0])
			old.title=d.boxes[pair[1]].title
			old.floor=d.boxes[pair[1]].floor
			old.tier=d.boxes[pair[1]].tier
			old.site=d.boxes[pair[1]].site
			d.boxes[pair[1]]=old
	d.expedition_version=2

func _restore_run() -> void:
	# Only supply absent keys. Floor state, post-raid timers and loot are authoritative.
	var defaults:Dictionary={
		"sites":{},"site":"clinic","lockouts":{},"guard":Guard.initial(),"fits":[],"focus_done":[],
		"hint":"","visit":{},"last_haul":{},"unloaded":false,"looted":{},
		"ground":[],"boxes":{},"trip_loot":[],"entry_pos":Vector2.ZERO,"sprinting":false,"walk_phase":0.0,
		"chapter":1,"chapter_complete":false,"expedition_version":0,"gate_m":0.0,"chapter_result":{},"losses":0,"loss_log":[],
	}
	for key in defaults:
		if not r.has(key):
			r[key]=defaults[key].duplicate(true) if defaults[key] is Array or defaults[key] is Dictionary else defaults[key]
	if r.get("sites",{}) is not Dictionary: r.sites={}
	if r.get("lockouts",{}) is not Dictionary: r.lockouts={}
	if r.get("visit",{}) is not Dictionary: r.visit={}
	if r.get("fits",[]) is not Array: r.fits=[]
	if r.get("focus_done",[]) is not Array: r.focus_done=[]
	if r.get("trip_loot",[]) is not Array: r.trip_loot=[]
	if typeof(r.get("entry_pos",Vector2.ZERO))!=TYPE_VECTOR2: r.entry_pos=Vector2.ZERO
	if r.get("clinic",{}).is_empty(): r.clinic=clinic.generate(r.seed)
	if not r.has("vehicle"): r.vehicle={}
	r.look=actors.normalize_look(r.get("look",{}))
	if layer in ["workshop","frame","survival","storage"]:
		r.panel="bike"
		bike_tab=layer
		layer="bike"
	if not r.has("worn") or r.worn is not Array: r.worn=[]
	Inv.setup(r)
	if r.quick is not Array: r.quick=[]
	r.quick.resize(5)
	for i in 5:
		if r.quick[i] not in Inv.QUICK: r.quick[i]=""
	r.slot=clampi(r.slot,-1,maxi(0,r.equip.size()-1))
	if r.reload>0.0 and Inv.weapon(r).get("id",-1)!=r.load_id: r.reload=0.0
	for box in r.boxes.values():
		for item in box.items: r.item_serial=maxi(r.item_serial,item.id)
	for drop in r.ground:
		if drop.get("indoor",false) and not drop.has("site"): drop.site=r.site
		for item in drop.items: r.item_serial=maxi(r.item_serial,item.id)
	Vehicle.restore(r)
	Intel.restore(r.world,r.map,p.stats.get("places",[]))
	if not r.has("rest_rate") and r.sleep>0:
		r.sleep=minf(r.sleep,C.HOUR)
		r.rest_rate=40.0/C.HOUR
	if not is_finite(r.gate_m) or r.world.node!="horizon" or not r.world.edge.is_empty(): r.gate_m=0.0
	r.gate_m=clampf(r.gate_m,0,C.GATE_METERS)
	if not r.has("scroll_m"): r.scroll_m=atlas.east(r.world)*1000.0+r.gate_m
	if layer=="chapter" and r.world.node=="horizon" and r.gate_m<C.GATE_METERS:
		r.gate_m=C.GATE_METERS
		r.mode="ride"
		r.foot=0.0
		r.speed=0.0
	if layer=="chapter" and r.world.node!="horizon":
		layer=""
		r.panel=""
	result_page=0
	var old_version:int=int(r.get("expedition_version",0))
	if old_version<1:
		_add_sites(r,stream(r.seed,"expansion"),true)
		layer=r.panel
		if r.get("cooldown",0.0)>r.time: r.lockouts.clinic=r.cooldown
		if r.map_step=="confirm" and r.world.preview=="": r.map_step="choose"
		if r.map and r.world.node not in Intel.TRUNK: r.guided=false
		r.hint=""
		pending_save=true
	else:
		# Keep new containers available for saves created by an earlier patch, while
		# preserving all existing search progress and emptied boxes.
		_add_sites(r,stream(r.seed,"expansion"),false)
	if old_version<2: pending_save=true
	sync_boxes()
	if "mastered" not in p.stats: p.stats.mastered=[]
	Workshop.restore(r,p.stats)
	if not r.has("pin") or r.pin not in r.world.nodes or Intel.state(r.world,r.pin)<Intel.FOUND: r.pin=""
	if not r.has("pin_kind"): r.pin_kind=""
	_sync_places()

func source_sites(kind:String) -> Array:
	# Only count known sites where supplies remain. Never tell the player the
	# precise cache, contents, grade or quantity of an unopened box.
	var candidates:={}
	for box in r.boxes.values():
		var id:String=box.get("site","")
		if id not in r.world.nodes or Intel.state(r.world,id)<Intel.FOUND or id in candidates: continue
		if not atlas.is_swallowed(r.world,id,r.time) and Inv.count(box.items,kind)>0: candidates[id]=true
	var ids:=candidates.keys()
	ids.sort_custom(func(a,b):
		var da:=absf(atlas.distance_to(r.world,a))
		var db:=absf(atlas.distance_to(r.world,b))
		return a<b if da==db else da<db)
	return ids

func pin_site(id:String,kind:String="") -> void:
	if id!="" and (not r.world.nodes.has(id) or Intel.state(r.world,id)<Intel.FOUND):
		notice("先调查这个地点")
		return
	if id!="" and atlas.is_swallowed(r.world,id,r.time):
		notice("黑雾已封锁这个地点")
		return
	r.pin=id
	r.pin_kind=kind if id else ""
	if id:
		var target:String=r.world.nodes[id].name
		if kind: target+=" · "+Inv.title(kind)
		event_log("标记 "+target)
		notice("已标记 "+target+" · 取得地图后可选路" if not r.map else "已标记 "+target+" · Tab 选路")
	else: notice("已取消地图标记")
	save_now()

func _sync_places() -> void:
	p.stats.places=r.world.memory.duplicate()

func active_floor(site:String="") -> Dictionary:
	if site=="": site=r.get("site","clinic")
	if site=="clinic": return r.clinic
	if not r.sites.has(site):
		r.sites[site]=Halls.make(site,r.seed)
	return r.sites[site]

func current_room():
	var site:String=r.get("site","clinic")
	return rooms.get(site,clinic)

func sync_boxes() -> void:
	for site in Sites.BUILDINGS:
		if site!="clinic" and not r.sites.has(site): continue
		for f in active_floor(site).levels:
			for meta in f.boxes:
				var data:Dictionary=r.boxes.get(meta.id,{})
				meta.state=Salvage.state(data)
				meta.empty=meta.state==3
				meta.tier=data.get("tier",0)

func room_prompt() -> Dictionary:
	var action:Dictionary=guard.prompt(self,current_room().prompt(active_floor()))
	if action.get("type")=="box" and r.boxes.has(action.id):
		var box:Dictionary=r.boxes[action.id]
		action.label=("查看" if box.done else "搜索")+" · "+box.title+"  "+Salvage.label(box)
	return action

func room_interact(force:bool=false) -> Dictionary:
	if room_prompt().get("type")=="guard": return {"text":"委托进行中"}
	return current_room().interact(active_floor(),force)

func _cache(d:Dictionary,label:String,duration:float,kinds:Array,counts:Array,gen:RandomNumberGenerator) -> Dictionary:
	var items: Array=[]
	for i in kinds.size():
		var k:String=kinds[i]
		var it:=Inv.make(d,k,counts[i],gen.randi_range(1,2) if k=="bow" else 0,gen.randi())
		if not it.is_empty(): items.append(it)
	return {"title":label,"seconds":duration,"items":items,"shown":0,"count":items.size(),"spent":0.0,"done":false,"floor":0}

func game_open() -> void:
	book_history.clear()
	rack_open=false
	shown_weapon_id=0
	last_book_hit=-10.0
	block_double_until=-1.0
	prompt_select=""
	_restore_run()
	guard.restore(self)
	r.critical=FieldState.health_warning(r)
	last_quick=-1
	quick_at=-1.0
	buckle_at=-1.0
	r.foes=r.foes.filter(func(f): return f.hp>0)
	combat_rng.state=r.random_state
	bag.reset()
	bag_rewards.clear()
	battle_text.clear()
	last_shot.clear()
	bike_tab="frame"
	bike_part=0
	workshop_index=5
	bike_material=""
	haul_timer=0.0
	observed=0.0
	aim_on=false
	if bike_tab=="survival":workshop_index=10
	if r.time<=0.0 and r.foes.is_empty() and not has("opening") and r.first:
		spawn_foe(0,15.4)
		spawn_foe(0,27.6)
		say("（又近了。后面那只一直在等我慢下来。）","alert")
		sound.cue("growl")
		fact("opening")
		save_now()
	if not r.first and r.time<=0.0 and not has("opening"):
		start_free_ride()
	if layer=="search" and (r.search_id=="" or not r.boxes.has(r.search_id)): set_panel("")
	if r.step in ["select_bow","equip_bow","close_bag"]:
		layer="bag"
		if not Inv.weapon(r).is_empty(): r.step="close_bag"
		elif Inv.count(r.bag,"bow")>0: r.step="select_bow"
		else: r.step="brake";layer=""
	if r.step in ["select_water","use_water"]:
		layer="bag"
		if Inv.count(r.bag,"water")==0:
			layer=""
			r.step="return" if has("drank") else "search"
		else: r.step="select_water"
	if r.map_step=="confirm" and r.world.preview=="": r.map_step="choose"
	if trace: print("LOAD seed=",r.seed," name=",r.name," t=",r.time," step=",r.step," id=",r.id)

func start_free_ride() -> void:
	if has("free_ride") or inside(): return
	fact("opening")
	fact("free_ride")
	p.stats.chase_clear=true
	r.start=r.time
	r.first=false
	r.protected=false
	r.guided=false
	r.map_step=""
	r.step=""
	r.step_time=0.0
	r.attack_clock=145.0
	r.practice=0
	r.lines.clear()
	r.foes.clear()
	battle_text.clear()
	bag_rewards.clear()
	clear_controls()
	set_panel("")
	if not r.took_bow and r.equip.is_empty() and count("bow")==0:
		var gun:=Inv.make(r,"bow")
		if Inv.give(r,[gun,Inv.make(r,"bolt",11)])=="":
			r.took_bow=true
			Inv.equip(r,gun.id)
	elif r.equip.is_empty() and count("bow")>0:
		for it in r.bag:
			if it.kind=="bow":
				Inv.equip(r,it.id)
				break
	for it in r.equip:
		if it.get("practice",false):
			it.loaded=0
			it.erase("practice")
	if count("water")==0 and not has("drank"): Inv.give(r,[Inv.make(r,"water",2)])
	if count("food")==0: Inv.give(r,[Inv.make(r,"food")])
	r.water=maxf(52.0,r.water)
	if r.mode=="ride" and r.speed<0.05: r.speed=0.0
	remember("上路    D 向东起步，A 刹车。停车后 Q 掉头，E 下车。骑行中滚轮可切换空手。")
	remember("途中    Esc 暂停。B 背包，V 车旁改装，数字 1～5 使用补给。岔路前按 E 取得地图。")
	event_log("自由骑行 · 在岔路口按 E 取得地图")
	notice("自由骑行 · B 查看装备，滚轮切换空手，E 停车下车",5.0)
	save_now()

func begin_junction() -> void:
	if has("junction_cutscene") or inside(): return
	fact("junction_cutscene")
	r.speed=0.0
	r.world.dir=1
	r.sprinting=false
	clear_controls()
	set_panel("junction")
	paused=true
	notice("岔路口 · 主路继续向东",3.0)

func finish_junction() -> void:
	if layer!="junction": return
	set_panel("")
	paused=false
	r.world.dir=1
	if not r.map and r.world.path.is_empty():
		step_to("map")
		notice("过场结束 · 在地图上确认旧渡口支线或继续向右",5.0)
	elif r.world.path.is_empty():
		step_to("route")
		notice("主路继续向东 · 按 D 骑行，旧渡口从侧堤分出",5.0)
	else:
		notice("主路继续向东 · 旧渡口在侧堤，按 D 沿主路前进",5.0)
	save_now()

func set_panel(which:String) -> void:
	if which not in ["bag","bike"]:
		book_history.clear()
		rack_open=false
	if layer!=which:
		if which=="":block_double_until=clock+0.43
		clear_controls()
		bag.reset()
		layer=which
		r.panel=which
		if which!="search": r.search_id=""
		if which!="": r.sleep=0.0
		pending_save=true
		changed()

func fact(key:String) -> void:
	r.facts[key]=true
	pending_save=true

func has(key:String) -> bool: return r.facts.get(key,false)

func event_log(text:String) -> void:
	if not p.stats.has("log"): p.stats.log=[]
	p.stats.log.append(C.time_label(r.time)+"   "+text)
	while p.stats.log.size()>80: p.stats.log.pop_front()
	if trace: print("EVENT %.2f "%r.time,text)

func remember(text:String) -> void:
	if not text in p.seen:
		p.seen.append(text)
		pending_save=true

func lesson(id:String) -> void:
	if not C.GUIDES.has(id): return
	var g:Array=C.GUIDES[id]
	var text:String=g[2]
	if id=="door" and r.site in Halls.NAMES:
		text="停车下车，走到"+Halls.NAMES[r.site]+"入口。货架留在室外。"
	elif id=="stairs" and r.site in Halls.TASK:
		text=Halls.TASK[r.site][1]
	if id in ["boost","ease","escape"]: text=text.replace("D",ride_forward_key())
	if id in ["brake","stop_water"]: text=text.replace("A",ride_brake_key())
	remember(g[1]+"    "+text)

func step_to(id:String) -> void:
	if r.step==id: return
	lesson(r.step)
	r.previous=r.step
	r.step=id
	r.step_time=0.0
	pending_save=true
	if trace: print("STEP ",C.GUIDES[id][0] if id in C.GUIDES else "FREE"," ",id," t=",snappedf(r.time,.01)," east=",snappedf(atlas.east(r.world),.001))

func say(line:String,mood:String="calm",npc:bool=false) -> void:
	var speaker:String=r.npc.name if npc else r.name
	for d in r.lines:
		if d.text==line: return
	r.lines.append({"text":line,"speaker":speaker,"mood":mood,"npc":npc,"read":0.0,"page":0,"visible":false})

func next_line() -> void:
	if r.lines.is_empty(): return
	var d:Dictionary=r.lines.front()
	var pages:=ceili(u.lines_for(d.text,381,15).size()/2.0)
	d.page+=1
	d.read=0.0
	if d.page>=pages: r.lines.pop_front()

func feedback(dt:float) -> void:
	haul_timer=maxf(0.0,haul_timer-dt)
	if layer=="" and confirm=="" and not r.lines.is_empty() and r.time>=2.8 and r.sleep<=0:
		var msg:Dictionary=r.lines[0]
		if msg.read==0.0:
			var text:String=msg.speaker+"    "+msg.text
			if not text in p.story:
				p.story.append(text)
				if p.story.size()>100: p.story.pop_front()
		msg.read+=dt
		if msg.read>=clampf(1.5+msg.text.length()*0.14,3.5,8.5): next_line()
	for list in [bag_rewards,battle_text]:
		for i in range(list.size()-1,-1,-1):
			list[i].time-=dt
			if list[i].time<=0: list.remove_at(i)

func reward(kind:String,n:int) -> void:
	if n<=0: return
	event_log("获得 %s ×%d"%[Inv.title(kind),n])
	for v in bag_rewards:
		if v.kind==kind:
			v.n+=n
			v.time=4.0
			return
	bag_rewards.push_front({"kind":kind,"n":n,"time":4.0})
	if bag_rewards.size()>3: bag_rewards.pop_back()
	sound.cue("pickup")

func count(kind:String) -> int: return Inv.count(r.bag,kind)
func equipped() -> bool: return not Inv.weapon(r).is_empty()
func near_bike() -> bool: return Vehicle.at_bike(r)
func inside() -> bool: return r.mode=="inside"
func east_pos() -> float: return atlas.east(r.world)+(r.foot+r.get("gate_m",0.0))/1000.0
func eta_here() -> float: return atlas.eta(east_pos(),r.time)
func cooldown(site:String="") -> float:
	if site=="": site=r.site
	return maxf(0,r.lockouts.get(site,r.cooldown if site=="clinic" else 0.0)-r.time)
func fog_dist() -> float: return east_pos()-atlas.current_fog(r.world,r.time)
func load_pace() -> float:
	return Inv.speed_factor(r,true)*(0.7 if r.dur<20 else 1.0)

func drive_rank() -> int:
	return Workshop.rank_of(r,1)

func cruise_speed() -> float:
	var k:=drive_rank()
	return (C.CRUISE+(0.0 if equipped() else 3.0)+Workshop.DRIVE_CRUISE[k])*load_pace()

func sprint_speed() -> float:
	var k:=drive_rank()
	return (C.SPRINT+(0.0 if equipped() else 5.0)+Workshop.DRIVE_SPRINT[k])*load_pace()

func ride_speed() -> float:
	if r.tired: return C.EXHAUSTED*load_pace()
	if ride_forward_held() and r.sta>0: return sprint_speed()
	return cruise_speed()

func recovery() -> float:
	return C.RECOVERY[C.fatigue_stage(r.fatigue)]

func restore_stamina(dt:float,rate:float) -> void:
	r.sta=minf(r.max_sta,r.sta+dt*rate*(1.0 if r.sleep>0 else recovery()))
	if r.tired and r.sta>=C.RECOVER_STA:
		r.tired=false
		if r.sleep<=0: notice("体力恢复")

func _fatigue(dt:float) -> void:
	if r.sleep>0:
		r.fatigue=maxf(0,r.fatigue-minf(r.sleep,dt)*float(r.get("rest_rate",40.0/C.HOUR)))
		return
	var pedaling:bool=r.mode=="ride" and r.speed>0
	var exertion:=10.0 if pedaling else 8.0
	if pedaling and ride_forward_held() and not ride_brake_held() and not r.tired: exertion+=15.0
	if r.mode!="ride" and not move_vec().is_zero_approx(): exertion+=5.5 + (13.0 if r.sprinting else 0.0)
	if r.dodge>0: exertion+=38.0
	var load_ratio:=Inv.burden(r,r.mode=="ride")
	exertion+=clampf((load_ratio-0.78)/0.22,0,1.5)*8.0
	var prev:=C.fatigue_stage(r.fatigue)
	r.fatigue=minf(100,r.fatigue+dt/C.HOUR*exertion*Outfit.factor(r,Outfit.FATIGUE))
	if C.fatigue_stage(r.fatigue)>prev:
		notice(C.FATIGUE[prev+1]+" · 自然回体 %d%%，避风处按 V 休息"%roundi(recovery()*100),4.0)
		remember("疲劳    40、65、85 起自然回体减慢。避风处停车，按 V 小睡或喝茶。")

func die(reason:String) -> void:
	if not is_game or protect_file: return
	_sync_places()
	clear_controls()
	if Guard.supply(r):Guard.release_bow(r)
	r.last_damage=reason
	if not ledger.die(slot,p,reason):
		var copy:Dictionary=ledger.read(slot)
		if copy.is_empty() or copy.receipt.get("id")!=r.id:
			paused=true
			protect_file=true
			return
		profiles[slot-1]=copy
		p=copy
	if trace: print("DEATH ",p.receipt," balance=",p.embers)
	sound.cue("death")
	paused=false
	confirm=""
	layer=""
	modal=""
	pending_save=false
	save_wait=0
	toast_time=0
	page="death"
	r={}
	changed()

func damage(n:float,reason:String,attack:bool=true) -> void:
	if not is_game or r.protected or (attack and (r.immune>0 or r.dodge>0)): return
	if attack: n*=Outfit.factor(r,Outfit.DAMAGE_REDUCTION)
	r.hp=maxf(0.0,r.hp-n)
	Guard.interrupt(r,held,reason,n)
	r.critical=FieldState.health_warning(r)
	if attack:
		r.immune=0.56
		r.damage_flash=0.36
		sound.cue("hurt")
		if r.mode=="ride": r.dur=maxf(0,r.dur-n*0.2*Workshop.wear(r))
		if layer=="search": set_panel("");notice("搜索中断 · "+reason)
		battle_text.append({"text":"−%d"%ceili(n),"pos":Vector2(573,282),"time":0.85,"col":U.RED})
		event_log(reason+"  −%d 生命"%ceili(n))
		r.sleep=0.0
	if r.hp<=0: die(reason)

func physics_time(dt:float) -> void:
	r.time+=dt
	r.critical=FieldState.health_warning(r)
	r.step_time+=dt
	for key in ["immune","damage_flash","dodge","dodge_cd","recoil"]:
		r[key]=maxf(0,r[key]-dt)
	if r.protected: return
	var prev_water:float=r.water
	var prev_food:float=r.food
	r.water=maxf(0,r.water-dt*C.WATER*r.water_factor)
	r.food=maxf(0,r.food-dt*C.FOOD)
	if prev_water>25.0 and r.water<=25:
		say("（嘴里发干。得留点水走夜路。）","tired")
		remember("口渴    水分耗尽后每秒失去 2 生命。喝一瓶水可恢复 35 水分。")
	if prev_food>40 and r.food<=40:
		remember("饥饿    吃干粮补充 30 饱食。饱食耗尽后每秒失去 1 生命。")
		say("（肚子在叫了。干粮还剩多少？）","tired")
	if r.water<=0: damage(2.0*dt,"脱水",false)
	if not is_game: return
	if r.food<=0: damage(dt,"饥饿",false)
	if not is_game: return
	_fatigue(dt)
	var distance:=fog_dist()
	if distance<=0: die("被黑雾吞噬");return
	if distance<C.FRONT: damage(dt*1.5*r.mist_factor*Outfit.factor(r,Outfit.FOG),"黑雾侵蚀",false)
	if not is_game: return
	if atlas.phase_index(r.time)!=r.last_phase:
		r.last_phase=atlas.phase_index(r.time)
		event_log("黑雾进入"+atlas.phase(r.time)+"期")
		if r.last_phase>=2: sound.cue("alert")
	if not r.npc.gone and (r.time>=r.npc.limit or atlas.is_swallowed(r.world,r.npc.at,r.time)):
		r.npc.gone=true
		if r.npc.status!="done":
			r.npc.status="lost"
			if layer=="npc": set_panel("")
			notice("对方已经撤离 · 仍可继续探索")
			event_log("红棚已空，沿开放道路继续调查。")
	_vehicle_risk(dt)

func _vehicle_risk(dt:float) -> void:
	var v:Dictionary=r.vehicle
	if near_bike():
		v.near=true
		if r.last_haul.has("shown") and not r.last_haul.shown:
			r.last_haul.shown=true
			r.last_haul.losses+=int(v.event=="lost" and r.last_haul.loss=="")
			if v.event=="lost": r.last_haul.loss=v.loss
			haul_timer=9.0
			pending_save=true
	elif v.get("near",false):
		Vehicle.snapshot(r)
		v.near=false
	var previous:float=v.next_check
	var outcome:=Vehicle.tick(r,dt)
	if v.next_check!=previous: pending_save=true
	if outcome=="": return
	if v.event=="alarm":
		sound.cue("alert")
		r.sleep=0.0
	elif v.event=="safe":
		sound.cue("notice")
		if v.loss=="": fact("intervened")
	else:
		sound.cue("hurt")
		r.loss_log.append(outcome)
	event_log(outcome)
	notice(outcome,4.5)
	pending_save=true

func spawn_foe(_type:int,_meters:float) -> void: pass


func can_service()->bool:
	return not inside() and near_bike() and r.speed==0 and not r.protected and r.hp>0

func book_page(which:String,remember_from:=true)->void:
	if r.protected:return
	if which in ["cargo","storage","sleep"] and not can_service():
		notice("停车后靠近自行车")
		return
	if remember_from and layer in ["bag","bike"]:
		book_history.append([layer,bike_tab,bike_part,workshop_index,bag.selected,rack_open,bike_material])
		if book_history.size()>10:book_history.pop_front()
	if which in ["bag","cargo"]:
		if layer=="bag":bag.reset()
		set_panel("bag")
		rack_open=which=="cargo"
	else:
		set_panel("bike")
		bike_tab=which
		bike_material=""
		if which=="workshop" and workshop_index not in range(5,10):workshop_index=5
		if which=="survival":workshop_index=10
	changed()

func book_back()->void:
	if bike_material!="":
		bike_material=""
	elif not book_history.is_empty():
		var entry:Array=book_history.pop_back()
		set_panel(entry[0])
		bike_tab=entry[1]
		bike_part=entry[2]
		workshop_index=entry[3]
		bag.selected=entry[4]
		rack_open=entry[5] and can_service()
		bike_material=entry[6]
	else:set_panel("")
	changed()
