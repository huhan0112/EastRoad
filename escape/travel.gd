extends "res://escape/combat.gd"
## One clock drives road travel, interiors, open panels and sleep.
func game_tick(dt:float) -> void:
	if paused or layer=="chapter" or dt<=0 or protect_file or r.get("guard",{}).get("phase")=="choice": return
	feedback(dt)
	# Death feedback must finish even when the tutorial suspends pursuit.
	for i in range(r.foes.size()-1,-1,-1):
		var foe:Dictionary=r.foes[i]
		if foe.hp>0: continue
		foe.dead+=dt
		foe.hurt=maxf(0,foe.hurt-dt)
		if foe.dead>=0.32: r.foes.remove_at(i)
	if last_shot.has("t") and r.time-last_shot.t>C.SHOT_TRACE_WINDOW: last_shot.clear()
	var remaining:float=dt*(30 if r.sleep>0 else 1)
	while remaining>0.00001:
		var delta:=minf(remaining,C.SIM_STEP)
		var resting:bool=r.sleep>0
		if resting: delta=minf(delta,r.sleep)
		advance_sim(delta)
		if not is_game or paused or protect_file or r.guard.phase=="choice": return
		remaining-=delta
		if resting and r.sleep<=0: break

func can_teach_fit() -> bool:
	return r.first and not inside() and near_bike() and r.speed<=0 and r.vehicle.event!="alarm" and count_foes()==0 and eta_here()>120.0 and r.water>15 and r.food>15

func fit_focus() -> String:
	if layer!="bike" or not can_teach_fit() or bike_tab!="frame" or bike_material!="": return ""
	if r.step=="repair" and not has("repair") and r.dur<r.max_dur and Workshop.available(r,"scrap")>0: return "repair"
	if r.step=="rack" and bike_part==2 and rack_ready(): return "upgrade_19"
	return ""

func focus_action() -> String:
	if layer=="map":
		if r.guided and r.map_step!="" and not "map_"+r.map_step in r.focus_done: return "map_"+r.map_step
		return ""
	if layer=="bike":
		var key:=fit_focus()
		if key!="" and not key in r.focus_done: return key
		return ""
	if not r.protected: return ""
	if layer=="search":
		if r.step=="take_water" and r.boxes[r.search_id].shown>0 and not r.boxes[r.search_id].items.is_empty(): return "take_water"
		return ""
	if r.step in ["open_bow","select_bow","equip_bow","close_bag","open_water","select_water","use_water"]: return r.step
	if r.step=="drop": return "drop"
	if r.step=="reload" and r.shot_count==1 and r.reload<=0 and reserve()>0: return "reload"
	if r.step=="aim" and r.shot_count==0 and not aim_on: return "aim"
	return ""

func teaching_stop() -> bool:
	return false

func rack_ready() -> bool:
	return Workshop.ready(r,Workshop.RECIPES[19])

func fit_step() -> String:
	if r.map or r.protected or inside() or has("entered"): return ""
	if not r.first: return ""
	if r.rack:
		if not has("stored") and not r.bag.is_empty() and near_bike(): return "rack"
		return ""
	if has("installed"): return ""
	var need_repair:bool=r.dur<r.max_dur and not has("repair") and count("scrap")>=1
	if rack_ready() and (not need_repair or count("scrap")==C.RACK_COST.scrap): return "rack"
	if need_repair: return "repair"
	return ""

func update_fits() -> void:
	if r.step not in ["repair","rack","scope","supply","return","stop_water",""]: return
	if r.protected or r.map or r.step=="stop_water" and not has("drank"): return
	var step:=fit_step()
	if step=="":
		if r.step in ["repair","rack","return","stop_water"]:
			step_to("scope" if r.rack or has("installed") else "supply")
	elif step!=r.step:
		step_to(step)
		if step=="rack" and not r.rack and not has("rack_line"):
			fact("rack_line")
			say("（把这根铁架绑上去，背上的东西就能卸下来。）")

func advance_sim(dt:float) -> void:
	physics_time(dt)
	if not is_game: return
	load_tick(dt)
	if inside():
		var b:=active_floor()
		var move:=move_vec()
		r.sprinting=move!=Vector2.ZERO and "sprint" in held and r.sta>0 and not r.tired and r.dodge<=0
		var pace:=Outfit.walk(r)*(1.47 if r.sprinting else 1.0)
		var hit:Dictionary={}
		for ev in current_room().tick(b,dt,move*Inv.speed_factor(r,false),mouse,r.dodge>0,true,pace):
			if ev.type=="hurt" and ev.damage>hit.get("damage",0):hit=ev
			elif ev.type=="note":notice(ev.text)
		guard.tick(self,dt,hit)
		if not is_game or not inside() or protect_file or r.guard.phase=="choice":return
		r.place="%s · %dF"%[Halls.NAMES[r.site],b.floor]
		if r.step=="explore" and b.pos.distance_to(r.entry_pos)>95:
			step_to("drawer")
		if r.sprinting:
			r.sta=maxf(0,r.sta-dt*C.FOOT_SPRINT_COST*r.sprint_factor)
			if r.sta<=0:
				r.tired=true
				held.erase("sprint")
		else:restore_stamina(dt,3.5)
	else:
		Guard.unattended(r,clinic,dt)
		if has("entered"):
			for site in r.visit: rooms[site].tick(active_floor(site),dt,Vector2.ZERO,mouse,false,false)
		if r.mode=="ride": _cycle(dt)
		else:
			restore_stamina(dt,3.5)
			var raw:float=move_vec().x
			var limit:=C.FOOT_LIMIT if not r.protected else C.TUTORIAL_FOOT_LIMIT
			var sprinting:bool=raw!=0.0 and "sprint" in held and r.sta>0.0 and not r.tired and r.dodge<=0.0
			r.sprinting=sprinting
			var foot_speed:float=C.FOOT_SPRINT if sprinting else C.FOOT_WALK
			if r.dodge>0.0: foot_speed=6.5
			r.foot=clampf(r.foot+raw*dt*foot_speed*Inv.speed_factor(r,false)*Outfit.walk(r),-limit,limit)
			if sprinting:
				r.sta=maxf(0.0,r.sta-C.FOOT_SPRINT_COST*dt*r.sprint_factor)
				if r.sta<=0.0 and not r.tired:
					r.tired=true
					held.erase("sprint")
					notice("步行力竭 · 体力恢复到 %d 后可疾跑"%roundi(C.RECOVER_STA),3.0)
			else:
				r.sprinting=false
			if absf(r.foot)>limit-0.1 and raw*r.foot>0: low_hint="离车太远了，骑车再往前"
			else: low_hint=""
			if raw!=0.0: r.pedal+=dt*(C.FOOT_PHASE_SPRINT if sprinting else C.FOOT_PHASE_WALK)
			if r.step=="search" and absf(water_dist())<=4.5 and raw!=0: fact("walked")
		r.place=atlas.location(r.world)
		if r.protected and r.step in ["intro","boost","ease","brake","aim","finish","reload","drop","escape"]:
			hunt(dt,r.speed)
		elif not r.protected:
			hunt(dt,r.speed if r.mode=="ride" else 0.0)
		if not is_game: return
		cleared()
		_direct()
	if layer=="search": _reveal(dt)
	if r.sleep>0:
		r.sleep=maxf(0,r.sleep-dt)
		if r.sleep<=0:
			notice("休息结束 · "+C.time_label(r.time)+"   疲劳 %d"%roundi(r.fatigue))
			pending_save=true
		elif count_foes()>0 or r.water<5.0 or r.food<5.0 or eta_here()<C.REST_SAFETY or fog_dist()<=C.FRONT or not near_bike() or r.vehicle.event=="alarm":
			r.sleep=0.0
			notice("危险打断了睡眠")
			sound.cue("alert")

func _cycle(dt:float) -> void:
	r.sprinting=false
	var braking:bool=ride_brake_held()
	var sprint:bool=ride_forward_held() and not braking and not r.tired
	var old:float=r.speed
	var cap:float=ride_speed()
	if braking:
		r.speed=move_toward(r.speed,0,Workshop.brake(r)*dt)
	elif old>0 or sprint:
		r.speed=move_toward(old,cap,C.ACCEL*dt)
	if r.dur<=0: r.speed=0
	if old>0 and r.speed==0: sound.cue("brake")
	r.braking=braking and r.speed>0
	if sprint and r.speed>cruise_speed():
		r.sta=maxf(0.0,r.sta-C.SPRINT_COST*dt*r.sprint_factor)
		if r.sta==0 and not r.tired:
			r.tired=true
			notice("力竭 · 恢复到 20 体力后可加速")
			held.erase(ride_forward_action())
	else:
		restore_stamina(dt,6.0 if r.speed<=0 else 2.0)
	if r.speed<=0: return
	var km:float=r.speed*dt/3600.0
	var prev:float=r.world.total
	var before_node:String=r.world.node
	var before_direction:int=r.world.dir
	var report:=advance_ride(km)
	var moved:float=(r.world.total-prev)*1000.0
	r.meters+=moved
	r.scroll_m+=moved*before_direction
	for foe in r.foes:
		if foe.hp<=0: foe.gap+=moved
	r.pedal+=moved*1.19*(0.18 if braking else (1.0 if sprint else 0.73))
	for drop in r.ground:
		if not drop.get("indoor",false): drop.d-=moved*before_direction
	if before_node!=r.world.node: _sync_places()
	if not r.protected: r.dur=maxf(0,r.dur-moved*0.002*Workshop.wear(r))
	if report.get("stop",false):
		r.speed=0.0
		clear_controls()
		var here:String=report.get("arrived","")
		if report.reason=="gate":
			notice("第一章出口 · 按 E 查看结算，Q 掉头",6.0)
			sound.cue("notice")
		elif report.reason=="coach":
			notice("回到末班客车 · E 下车，Tab 选路，Q 转向出口",4.5)
		elif report.reason=="gate_locked":
			notice(exit_requirement(),4.0)
		elif here!="":
			var opened:int=report.get("revealed",[]).size()
			event_log("到达 "+r.world.nodes[here].name+(" · 新线索 %d"%opened if opened else ""))
			_story_arrival(here)
			_ward_letter(here)
			if here in Sites.BUILDINGS:
				if here=="clinic" and not r.npc.gone and r.npc.status!="done": r.npc.at="clinic"
				r.site=here
				step_to("door")
			elif here=="trader" and not r.npc.met and not r.npc.gone: step_to("npc")
			elif here=="fork":
				if r.world.dir>0 and not has("junction_cutscene"):
					begin_junction()
					return
				if not r.map and r.world.path.is_empty(): step_to("map")
			elif r.map: step_to("route" if not r.world.path.is_empty() else "stop")
			if here=="ravine" and not has("ferry_guard") and count_foes()<2:
				fact("ferry_guard")
				spawn_foe(0,28.0)
			var hint: String = Sites.SIGNS.get(here,"到达"+r.world.nodes[here].name)
			if opened>0 and r.map: hint+=" · 新线索 %d"%opened
			if not r.world.path.is_empty(): hint="途经"+r.world.nodes[here].name+" · 按 "+ride_forward_key()+" 沿已选路线继续"
			notice(hint,4.4)
		else: notice({"fork":"岔路口 · 打开地图选路","fog":"黑雾已封路，请掉头","end":"前路已断 · 可折返探索"}.get(report.reason,"停车 · 查看路线"))
		pending_save=true

func _direct() -> void:
	var x:=atlas.east(r.world)
	if r.protected and r.world.edge.is_empty() and r.world.node=="fork":
		start_free_ride()
		step_to("map")
		notice("已到岔路口 · 按 E 拿地图，自由选路",5.0)
		return
	if not r.took_bow and atlas.on_west_road(r.world) and x>=r.wreck_x-0.035 and r.step in ["intro","boost","ease"]:
		step_to("brake")
	if r.first:
		match r.step:
			"intro":
				if r.time>=6.6:
					step_to("boost")
					say("（再蹬快一点，先甩开扑上来的这只！）","alert")
			"boost":
				if r.speed>=lerpf(C.CRUISE,C.SPRINT,C.CHASE_GAIN) and r.sta<=r.max_sta-21 and r.foes.size()>=1 and r.foes[0].gap>=10.5:
					step_to("ease")
					say("（腿快没劲了，得省着点。）","tired")
			"ease":
				if not ride_forward_held() and r.speed<=cruise_speed()+0.02 and r.sta>0:
					step_to("brake")
					say("（那是……一把弩？）","alert")

	if not r.protected:
		if r.step=="intro" and r.time>5: step_to("brake")
		if not r.took_bow and x>r.wreck_x-0.06 and x<r.wreck_x+0.01 and not has("passing"):
			fact("passing");notice("车门上挂着弩 · 按住 %s 刹停，按 E 取下"%ride_brake_key())
		update_fits()
		if r.step=="repair" and r.step_time>1.0 and not has("chain"):
			fact("chain")
			say("（链条再跳一次，我就得推着走了。）","tired")
		if "shop" in r.world.nodes and at_place("shop",0.065) and not has("shop"):
			fact("shop")
			notice("蓝白雨棚 · 商店有饮水和干粮，按住 %s 可停车"%ride_brake_key())
		if at_place("parts",0.065) and not has("shed"):
			fact("shed")
			if fit_step()=="": step_to("scope")
			notice("旧修理棚 · 停车下车可搜柜")
		if x>r.world.nodes.parts.east+0.047 and not has("bird") and r.mode=="ride" and not r.map:
			fact("bird")
			step_to("crow")
			spawn_foe(1,36.0)
			say("（附近传来异响。）","alert")
			r.attack_clock=maxf(r.attack_clock,75)
		if x>r.water_x+0.055 and not has("road_cache") and atlas.on_west_road(r.world):
			fact("road_cache")
			r.ground.append({"id":"road_cache","d":r.foot+42.0*r.world.dir,
				"items":[Inv.make(r,"food"),Inv.make(r,"bolt",2)],"title":"路边补给箱"})
			notice("前方有翻倒的补给箱 · 可以停车搜取",4.0)
		if (x>=r.sign_x-0.053 or (r.step=="crow" and count_foes()==0)) and not r.map and atlas.on_west_road(r.world):
			if r.step!="map": step_to("map")
		if r.map and at_place("trader",0.022) and not r.npc.met and not r.npc.gone and r.step=="route":
			step_to("npc")
		if at_place("clinic",0.021) and r.world.target in ["clinic",""]:
			if not r.npc.gone and not r.npc.met: r.npc.at="clinic"
			if "clinic" not in r.visit and r.step not in ["door","npc"]:
				r.site="clinic"
				step_to("door")
		if r.step=="east" and r.speed>2.0: lesson("east");fact("continued");step_to("")
		if r.map and r.speed>1 and r.time-r.node_time>21.0 and r.world.edge.size()==2:
			r.node_time=r.time
			var dest:String=r.world.edge[1 if r.world.dir==1 else 0]
			if absf(point_m(dest))>85:
				notice("沿路骑行 · "+atlas.navigation(r.world) if Intel.state(r.world,dest)>=Intel.FOUND else "雾里出现断续车辙，沿路可以继续探查",3.0)
		if r.map and r.time>=1200-r.warning and not has("warn"):
			fact("warn")
			notice("黑雾即将暴动 · 打开地图重新估算撤离时间",6.0)
			sound.cue("alert")

func wreck_dist() -> float: return (r.wreck_x-east_pos())*1000.0
func water_dist() -> float: return (r.water_x-east_pos())*1000.0
func sign_dist() -> float: return (r.sign_x-east_pos())*1000.0
func at_place(id:String,limit:float=0.028) -> bool:
	return absf(point_m(id))<=limit*1000.0
func point_m(id:String) -> float:
	var km:=atlas.distance_to(r.world,id)
	if not is_finite(km): return INF
	return km*r.world.dir*1000.0-r.foot-r.get("gate_m",0.0)
func is_training() -> bool: return r.protected and r.step in ["aim","finish","reload","drop","escape"]
func can_refill() -> bool: return is_training() and r.kills==0 and equipped() and Inv.weapon(r).loaded==0 and reserve()==0 and r.reload<=0

func _reveal(dt:float) -> void:
	if not r.boxes.has(r.search_id):
		set_panel("")
		return
	var b:Dictionary=r.boxes[r.search_id]
	if b.done: return
	var duration:float=b.seconds*Outfit.search_time(r)
	var starting:bool=b.spent<=0
	b.spent=minf(duration,b.spent+dt)
	if starting and inside(): sync_boxes()
	var n:int=mini(b.count,floori(b.spent/duration*b.count+0.001))
	if n>b.shown:
		b.shown=n
		sound.cue("snap")
		pending_save=true
	if b.spent>=duration:
		b.done=true
		if inside(): sync_boxes()
		b.shown=b.count
		r.searches+=1
		if not has("explained_search"):
			fact("explained_search")
			remember("搜索    每找到一件便保留进度，关窗可中断；双击转存。")
		if inside() and active_floor().floor==1 and not has("floor_one"):
			fact("floor_one")
			step_to("stairs")
			say("（楼梯那头有脚步声。现在走，还来得及。）","alert")
		if Inv.count(b.items,"bandage")>0:
			fact("saw_pack")
			notice("找到密封敷料 · 需要 2 × 2 连续空间")
		pending_save=true

func begin_search(id:String) -> void:
	var b:Dictionary=r.boxes[id]
	if b.items.is_empty(): notice("已经搜空，物资没有刷新");return
	if id=="wagon" and r.protected: step_to("take_water")
	if id=="parts":
		step_to("scope")
		if not has("comparison"): say("（这把弩不太一样。先看清楚再换。）")
		fact("comparison")
	set_panel("search")
	r.search_id=id
	if inside() and active_floor().floor==1 and r.step=="explore": step_to("drawer")
	sound.cue("snap")
	save_now()

func begin_clinic(door:String) -> void:
	if not near_clinic_door(door) or r.mode!="foot":
		notice("走到入口，再试一次")
		return
	var site:String=r.get("site","clinic")
	if cooldown(site)>0.0:
		notice(Halls.NAMES.get(site,"建筑")+"入口暂时封闭 · "+C.remain(cooldown(site)))
		return
	if fog_dist()<=0: die("被黑雾吞噬");return
	set_panel("")
	r.mode="inside"
	r.door=door
	var b:=active_floor(site)
	current_room().enter(b,door)
	r.sprinting=false
	guard.enter(self)
	r.visit[site]=true
	r.entry_pos=b.pos
	Salvage.begin_trip(r)
	fact("entered")
	step_to("explore")
	r.place=Halls.NAMES.get(site,"建筑")+" · 1F"
	event_log("从"+("西门" if door=="west" else "侧门")+"进入"+Halls.NAMES.get(site,"建筑"))
	sound.cue("enter")
	remember("室内    W A S D 移动，E 互动。Tab 看楼层图，靠近门可按 F 破门。")
	save_now()

func leave_clinic(door:String) -> void:
	if not inside() or active_floor().floor!=1: return
	var site:String=r.get("site","clinic")
	var b:=active_floor(site)
	var it:Dictionary=current_room().prompt(b)
	if it.get("type","")!="exit" or it.id!=door: return
	if not guard.leave_allowed(self):return
	r.sprinting=false
	if fog_dist()<=0: die("被黑雾吞噬");return
	var offset:float=point_m(site)+r.foot+Sites.offset(site,door)
	r.mode="foot"
	r.foot=clampf(offset,-63,63)
	var lockout:float=r.time+C.COOLDOWN
	r.lockouts[site]=lockout
	if site=="clinic": r.cooldown=lockout
	r.place=Halls.NAMES.get(site,"建筑")+"外"
	var haul:=Salvage.end_trip(r)
	var extracted:bool=not haul.items.is_empty()
	if extracted:
		r.awards.exit=3
		fact("extracted")
		event_log("携物撤离 · "+Salvage.manifest(haul.items))
	else: event_log("主动撤离 · 保留搜索记录")
	fact("left")
	step_to("east" if site=="clinic" else "")
	sound.cue("door")
	notice(("携物撤离" if extracted else "已撤离")+" · "+Halls.NAMES.get(site,"建筑")+"入口冷却 90 秒",5.0)
	clear_controls()
	save_now()

func at_horizon() -> bool:
	return r.world.node=="horizon" and r.world.edge.is_empty()

func at_gate() -> bool:
	return at_horizon() and r.gate_m>=C.GATE_METERS-0.001

func exit_requirement() -> String:
	if not at_horizon(): return "在地图上确认到远东公路的路线"
	if not r.map or not r.world.signed: return "按 E 核对出口路牌，补齐区域地图"
	if Intel.state(r.world,"horizon")<Intel.VISITED: return "按 E 核对到达记录，确认远东公路"
	for linked in r.world.nodes.horizon.links:
		if Intel.knows_road(r.world,linked,"horizon"): return ""
	return "按 E 核对路牌，确认进站路线"

func check_exit_sign() -> void:
	if not at_horizon() or r.speed!=0: return
	r.map=true
	r.guided=false
	r.map_step=""
	r.world.signed=true
	Intel.arrive(r.world,"horizon")
	_sync_places()
	notice("已确认远东公路 · 骑到亮灯的第一章出口")
	save_now()

func turn_ride() -> String:
	if not at_horizon() or (r.world.dir>0 and r.gate_m<=0):
		return atlas.turn(r.world,r.time)
	# The last stretch is local to the bus stop. A westward turn here must
	# still be possible without committing to either mountain road.
	r.world.dir=-r.world.dir
	r.world.path=[]
	r.world.target=""
	r.world.preview=""
	r.world.blocked=false
	return ""

func advance_ride(km:float) -> Dictionary:
	if not at_horizon() or (r.world.dir<0 and r.gate_m<=0):
		return atlas.advance(r.world,km,r.time)
	if r.world.dir>0 and exit_requirement()!="":
		return {"stop":true,"reason":"gate_locked"}
	var before:float=r.gate_m
	r.gate_m=clampf(before+r.world.dir*km*1000.0,0,C.GATE_METERS)
	r.world.total+=absf(r.gate_m-before)/1000.0
	if r.world.dir>0 and at_gate(): return {"stop":true,"reason":"gate"}
	if r.world.dir<0 and r.gate_m<=0: return {"stop":true,"reason":"coach"}
	return {}

func _story_arrival(id:String) -> void:
	var key:String="story.c1.arrive."+id
	if has(key) or id not in ["fork","ravine","clinic","east","horizon"]: return
	fact(key)
	match id:
		"fork":
			event_log("主路向右延伸 · 旧渡口从侧堤分出")
			say("（主路还在向东。旧渡口只是另一条边路。）","calm")
		"ravine":
			event_log("旧渡口传来一声汽笛 · 船没有离岸")
			say("（雾里有汽笛。没有船离岸，像是在等谁回应。）","alert")
		"clinic":
			event_log("旧诊所的门牌还在 · 药物被留给后来者")
			say("（门牌还在，接待台却空了。有人把药留给了后来的人。）","calm")
		"east":
			event_log("东线客站仍有调度信号 · 最新记录停在今天凌晨")
			say("（东边还有人在调度。只要路单送到，至少有人知道我们来过。）","calm")
		"horizon":
			event_log("远东公路的灯仍亮着 · 路单最后的地点在山脊之后")
			say("（灯还亮着。把路单送到东边，再决定要不要回头。）","calm")

func story_clues() -> Array:
	var clues:Array=[]
	if has("story.c1.arrive.clinic"): clues.append("旧诊所 · 药物被留给后来者")
	if has("story.c1.arrive.ravine"): clues.append("旧渡口 · 汽笛仍在等回应")
	if has("story.c1.arrive.east"): clues.append("东线客站 · 调度信号停在今天凌晨")
	if has("story.c1.arrive.horizon"): clues.append("远东公路 · 东边的灯还亮着")
	if has("story.c1.arrive.fork"): clues.append("岔路口 · 主路向右，旧渡口是侧线")
	return clues

func chapter_epilogue(report:Dictionary) -> String:
	var clues:Array=report.get("clues",[])
	if clues.is_empty(): return "远东公路的灯还亮着。你把车头转向东边，黑雾在身后合拢。"
	var lead:String="远东公路的灯还亮着。"
	if has("story.c1.arrive.clinic") or "旧诊所 · 药物被留给后来者" in clues: lead+="有人把药留给了后来者。"
	if has("story.c1.arrive.ravine") or "旧渡口 · 汽笛仍在等回应" in clues: lead+="河对岸的汽笛不是风声。"
	if has("story.c1.arrive.east") or "东线客站 · 调度信号停在今天凌晨" in clues: lead+="调度记录停在今天凌晨。"
	return lead+"黑雾在身后合拢，山脊之后还有一条路。"

func chapter_summary() -> Dictionary:
	return {"items":Salvage.totals(r,true),"elapsed":r.time,"searches":r.searches,
		"losses":r.losses,"loss":r.loss_log.back() if not r.loss_log.is_empty() else r.vehicle.get("loss",""),
		"dur":r.dur,"max_dur":r.max_dur,"upgrades":r.fits.size(),"kills":r.kills,
		"distance":r.meters,"power":Inv.power(r),"gear":r.worn.size(),"rack":r.rack,
		"clues":story_clues()}

func begin_chapter_exit() -> void:
	if r.mode!="ride" or r.speed>0 or not at_gate():
		notice("骑车抵达第一章出口，在亮灯的栏杆前停下")
		return
	if exit_requirement()!="": notice(exit_requirement());return
	if fog_dist()<=0:
		die("被黑雾吞噬")
		return
	result_page=0
	r.lines.clear()
	toast_time=0
	set_panel("chapter")
	r.chapter=2 if r.chapter_complete else 1
	if not r.chapter_complete:
		r.chapter_result=chapter_summary()
		event_log("抵达远东公路 · 第一章出口")
	save_now()

func advance_chapter() -> void:
	if layer!="chapter" or not at_gate() or r.mode!="ride" or r.speed>0: return
	if r.chapter_complete: return
	if exit_requirement()!="": notice(exit_requirement());return
	if r.chapter_result.is_empty(): r.chapter_result=chapter_summary()
	r.chapter=2
	r.chapter_complete=true
	p.stats.chapter=2
	p.stats.chapter_title="山脊之后"
	fact("chapter1_clear")
	event_log("第一章完成 · 已到山脊之后")
	toast_time=0
	sound.cue("notice")
	save_now()

func return_to_road() -> void:
	if layer!="chapter": return
	set_panel("")
	r.chapter=1
	if r.world.dir>0: turn_ride()
	notice("已朝向客车 · 按 A 起步，Q 可再次转向出口")
	save_now()

func near_clinic_door(door:String) -> bool:
	var site:String=r.get("site","clinic")
	for point in Sites.points(site,point_m(site)):
		if point.key==door and absf(point.d)<=point.radius: return true
	return false
func person_m() -> float:
	return point_m(r.npc.at)+(-10.0 if r.npc.at=="clinic" else 4.0)
func shelter_ok() -> bool:
	if inside() or not near_bike() or r.speed>0 or count_foes()>0: return false
	return true

func roof_shelter_ok() -> bool:
	return atlas.near(r.world,0.028) in ["shop","house","parts","trader","ridge","span","east","short","horizon","clinic","depot"] or (atlas.on_west_road(r.world) and absf(water_dist())<25)

func rest_plan(minutes:int) -> Dictionary:
	var duration:=C.duration(minutes)
	var wake:float=r.time+duration
	var moisture:float=duration*C.WATER*r.water_factor
	var cost:float=duration*C.FOOD
	var margin:float=eta_here()-duration
	var risk:bool=r.attack_clock<=duration*C.SLEEP_HUNT
	var reason:=""
	if minutes not in C.REST: reason="请选择休息时长"
	elif r.protected: reason="请先结束教学保护"
	elif count_foes()>0: reason="甩开追兵后再休息"
	elif r.vehicle.event=="alarm": reason="请先处理车边警报"
	elif not shelter_ok(): reason="先停车并回到自行车旁"
	elif r.water<moisture+5: reason="醒来时缺水，先喝水"
	elif r.food<cost+5: reason="醒来时饥饿，先吃些东西"
	elif margin<C.REST_SAFETY or east_pos()-atlas.fog(wake)<=C.FRONT: reason="黑雾太近，缩短休息或向东撤离"
	var roof:bool=roof_shelter_ok()
	var shelter_note:String="屋檐内 · 安全休息" if roof else "车边短休 · 可能被动静提前惊醒"
	return {"minutes":minutes,"duration":duration,"time":C.time_label(wake),
		"restore":minf(r.fatigue,C.REST.get(minutes,0)),"water":moisture,"food":cost,
		"margin":margin,"risk":risk or not roof,"shelter":shelter_note,"reason":reason}

func nap(minutes:int) -> void:
	var plan:=rest_plan(minutes)
	if plan.reason!="": notice(plan.reason);return
	set_panel("")
	r.sleep=plan.duration
	r.rest_rate=C.REST[minutes]/plan.duration
	clear_controls()
	event_log("倚车小睡 %d 分钟 · 预计 %s 醒来"%[minutes,plan.time])
	save_now()

func current_recipe() -> int:
	return workshop_index if bike_tab in ["workshop","survival"] else Workshop.next_plan(r,bike_part)

func unload() -> void:
	if inside() or not near_bike() or r.speed>0: return
	var result:=Inv.unload_materials(r)
	if not result.moved:
		notice(result.error)
		return
	var summary:String="已卸下 %d 件材料"%result.moved
	if result.error: summary+=" · "+result.error
	r.unloaded=result.left==0
	fact("stored")
	event_log(summary)
	notice(summary,4.0)
	sound.cue("pickup")
	save_now()

func apply_plan(index:int) -> void:
	if not can_service():
		notice("需要停车并回到车旁")
		return
	var error:=Workshop.install(r,index)
	if error!="":
		notice(error)
		return
	var recipe:Array=Workshop.RECIPES[index]
	Workshop.restore(r,p.stats)
	if recipe[0]=="rack":
		fact("installed")
		r.awards.rack=2
		lesson("rack")
		step_to("rack")
	if recipe[0]=="siren": r.vehicle.locked=true
	var note:String="完成改装 · "+recipe[2]
	event_log(note)
	notice(note+" · 图纸已存入档案",3.0)
	sound.cue("repair")
	save_now()

func bike_action(id:String) -> void:
	if layer!="bike": return
	if id in ["storage","sleep","survival","workshop"]:
		book_page(id)
		return
	if id in ["frame","storage","workshop","survival","sleep","back_bike","rack","security"]:
		bike_tab="frame" if id in ["back_bike","rack","security"] else id
		if id=="rack": bike_part=2
		if id=="security": bike_part=4
		bike_material=""
		changed()
		return
	if id.begins_with("part_") and bike_tab=="frame":
		bike_part=clampi(id.trim_prefix("part_").to_int(),0,6)
		bike_material=""
		changed()
		return
	if id.begins_with("plan") and bike_tab in ["workshop","survival"]:
		workshop_index=clampi(id.trim_prefix("plan").to_int(),5,14)
		bike_tab="workshop" if workshop_index<10 else "survival"
		bike_material=""
		changed()
		return
	if id.begins_with("source_") and bike_tab in ["frame","workshop","survival"]:
		var key:=id.trim_prefix("source_").trim_suffix("_primary")
		if key in Workshop.RECIPES[current_recipe()][4]:
			bike_material=key
			source_page=0
		return
	if id=="sources_back": bike_material="";return
	if id=="sourcePrev": source_page=maxi(0,source_page-1);return
	if id=="sourceNext": source_page+=1;return
	if id.begins_with("pin_") and bike_material:
		var site:=id.trim_prefix("pin_")
		if site in source_sites(bike_material): pin_site(site,bike_material)
		bike_material=""
		return
	if not can_service():
		notice("停车后靠近自行车")
		return
	if id=="manage_cargo":
		book_page("cargo")
		return
	if id.begins_with("upgrade_") and bike_tab in ["frame","workshop","survival"] and not bike_material:
		# A second click from the preceding frame carries the old recipe ID.
		# It may never spend materials on the next tier.
		if id=="upgrade_%d"%current_recipe():
			apply_plan(current_recipe())
			changed()
		return
	match id:
		"lock_vehicle": set_vehicle_lock(true)
		"unlock_vehicle": set_vehicle_lock(false)
		"repair":
			if r.dur>=r.max_dur: notice("车况完好");return
			var err:=Inv.pay_near_bike(r,{"scrap":1})
			if err!="": notice(err);return
			var before:float=r.dur
			r.dur=minf(r.max_dur,r.dur+20+r.repairs)
			fact("repair")
			lesson("repair")
			if not r.rack:
				step_to("rack")
				bike_part=2
				bike_material=""
			notice("车况  %d → %d"%[before,r.dur])
			event_log("消耗废铁 ×1 · 车况 +%d"%roundi(r.dur-before))
			sound.cue("repair")
			save_now()
		"unmount":
			if not r.rack: return
			if Workshop.rank_of(r,2)>1: notice("加固货架不可拆卸");return
			if not r.cargo.is_empty(): notice("先把货架上的物品拿下");return
			var err:=Inv.give(r,[Inv.make(r,"scrap",2),Inv.make(r,"cloth")])
			if err!="": notice(err);return
			r.rack=false
			r.fits.erase("rack")
			event_log("拆下货架，收回废铁 ×2 和布条 ×1")
			save_now()
		"bag": set_panel("bag")
		"unload": unload()
		"nap": nap(rest_minutes)
		"rest15","rest30","rest60": rest_minutes=id.trim_prefix("rest").to_int()

func set_vehicle_lock(locked:bool) -> void:
	if inside() or not near_bike() or r.speed>0:
		notice("停车后靠近自行车再操作车锁")
		return
	if r.vehicle.get("locked",false)==locked:
		notice("车锁已经"+('上' if locked else '解')+"锁")
		return
	r.vehicle.locked=locked
	r.vehicle.near=true
	event_log("车锁"+('上锁' if locked else '解锁'))
	notice("车锁已"+('上锁' if locked else '解锁')+(" · 离车后会检查车辆风险" if locked else ""),4.0)
	pending_save=true
	save_now()

func npc_action(id:String) -> void:
	var npc:Dictionary=r.npc
	if npc.gone or absf(person_m())>6.5:
		set_panel("")
		notice("对方已离开")
		return
	match id:
		"accept":
			if npc.status!="fresh": return
			npc.accepted=true
			npc.status="ready" if count("bandage") else "active"
			event_log("接受《最后一包敷料》")
			say("二楼药柜旁有扇窗。听见抓门声就走。","alert",true)
			step_to("door")
			set_panel("")
		"decline","close":
			if npc.status=="fresh": fact("refused")
			step_to("door" if not has("entered") else "east")
			set_panel("")
		"sell_watch":
			if count("watch")<=0: notice("需要随身携带旧怀表");return
			var err:=Inv.exchange(r,{"watch":1},[])
			if err!="": notice(err);return
			r.credits+=45
			npc.trade+=1
			notice("卖出旧怀表 · 零钱 +45")
			event_log("卖出旧怀表 · 零钱 +45")
		"buy_water":
			if npc.stock<=0: notice("水卖完了");return
			if r.credits<r.price: notice("手里的零钱不够");return
			var err:=Inv.give(r,[Inv.make(r,"water")])
			if err!="": notice(err);return
			npc.stock-=1
			npc.trade+=1
			r.credits-=r.price
			reward("water",1)
			event_log("买水 · 零钱 −%d"%r.price)
		"gift":
			if count("hide")<=0: notice("随身没有兽皮");return
			var err:=Inv.exchange(r,{"hide":1},[])
			if err!="": notice(err);return
			var extra:int=0 if npc.gift else r.gift_bonus
			npc.favor=mini(100,npc.favor+2+extra)
			npc.gift=true
			notice("赠出兽皮 · 好感 +%d"%(2+extra))
			event_log("向%s赠出兽皮"%npc.name)
		"deliver":
			if not npc.accepted or npc.status in ["done","lost"] or count("bandage")<=0: return
			var err:=Inv.exchange(r,{"bandage":1},[Inv.make(r,"water",2),Inv.make(r,"bolt",4)])
			if err!="": notice("交付取消 · "+err);return
			npc.status="done"
			npc.favor=mini(100,npc.favor+5)
			r.awards.job=2
			reward("water",2)
			reward("bolt",4)
			event_log("委托完成 · 好感 +5")
			say("谢谢。拿着，东边的路还长。","smile",true)
			set_panel("")
			step_to("east")
		_: return
	save_now()



func _ward_letter(site:String) -> void:
	var g:Dictionary=r.guard
	if g.phase!="done" or has("ward_message"):return
	var message:=""
	if site=="trader" and g.base and g.letter:
		var where:="红棚旁的补给箱"
		var sites:=source_sites("water")
		if not sites.is_empty():where=r.world.nodes[sites.front()].name
		message="红棚的分药本上添了行字。小林说，谢谢你。路上缺水，到%s看看。"%where
		if sites.is_empty():message="红棚的分药本上添了行字。三副担架都到了。小林说，谢谢你。"
	elif not g.base and g.sent>0 and site!="clinic":
		message="一位裹着绷带的病人认出了你。“后面那副担架，你看见了吗？”"
	if message!="":
		fact("ward_message")
		event_log(message)
		say(message)
		pending_save=true
