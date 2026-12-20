extends "res://escape/travel.gd"
## All keyboard and pointer paths converge here. A panel owns the whole click.
var aim_pressed:=false

func _allowed(action:String) -> bool:
	if not r.protected: return true
	if action in ["left","right","turn","skip"] or action.begins_with("quick"): return true
	if action=="act" and not r.took_bow and absf(wreck_dist())<=C.PICK_RANGE: return true
	match r.step:
		"intro","ease": return false
		"boost": return action==ride_forward_action()
		"brake","stop_water": return action in ["left","right","act","turn"]
		"open_bow","open_water","close_bag": return action=="bag"
		"aim","finish","reload": return action in ["fire","reload","steady"] or (action=="act" and can_refill())
		"drop": return action=="act"
		"escape": return action in [ride_forward_action(),"fire","reload","steady"]
		"junction": return action in ["act", "sprint", "right"]
		"search","return": return action in ["right","left","act","bag"]
		"take_water": return action=="act"
	return false

func game_key(act:String) -> void:
	if act=="next_option" and layer=="" and not r.protected and not inside():
		var opts:=interactions()
		prompt_select=opts[1][0] if opts.size()>1 else ""
		return
	if act=="skip":
		if r.protected: start_free_ride()
		elif r.guided and layer=="map":
			r.guided=false
			r.map_step=""
			p.stats.map_clear=true
			pending_save=true
			notice("地图引导已跳过，点击地点预览路线")
		return
	if r.sleep>0:
		if act in ["act","bike"]: r.sleep=0.0;notice("提前醒来")
		return
	if layer=="bag" and act=="bike" and not r.protected:
		book_page("frame")
		return
	if layer=="guard":
		guard.key(self,act)
		return
	if layer in ["bag","search"]:
		if act=="reload" and bag.dragging():
			_bag_event("","rotate")
		elif act=="bag" or (act=="act" and layer=="search"):
			close_panel()
		return
	if layer!="":
		if act==layer or (act=="map" and layer=="floor"): close_panel()
		elif layer=="door" and act=="act": begin_clinic(r.door)
		elif layer=="bike" and act=="bag": book_page("bag")
		elif layer=="junction" and act in ["act", "right", "sprint"]: finish_junction()
		elif layer=="chapter" and act=="act": advance_chapter()
		return
	if not _allowed(act): return
	if act in ["left","right","up","down"]:
		if r.mode=="ride" and act in ["up","down"]: return
		if act==ride_forward_action() and r.mode=="ride" and r.dur<=0: notice("车轮已损坏 · 按 V 维修或 E 下车");return
		held[act]=true
		return
	if act=="sprint":
		if r.mode=="foot" or inside():
			held.sprint=true
		return
	match act:
		"act","force": interact(act=="force")
		"turn":
			if r.mode!="ride" or r.speed>0: notice("先停车再掉头");return
			var err:=turn_ride()
			if err!="": notice(err);return
			r.turns+=1
			clear_controls()
			notice("已转向"+("东" if r.world.dir==1 else "西")+" · 按 %s 起步"%ride_forward_key())
			pending_save=true
		"bag":
			if not r.took_bow and r.bag.is_empty(): return
			if r.step=="open_bow": step_to("select_bow")
			elif r.step=="open_water": step_to("select_water")
			elif r.protected and r.step!="return": return
			set_panel("bag")
		"map":
			if inside(): set_panel("floor")
			elif r.map:
				set_panel("map")
				if r.guided and r.map_step=="": r.map_step="locate"
		"bike":
			book_history.clear()
			rack_open=false
			bike_tab="frame"
			bike_part=2 if r.step=="rack" and not r.rack else 0
			if bike_part==0 and not Workshop.ready(r,Workshop.RECIPES[Workshop.next_plan(r,0)]):
				for i in Workshop.PARTS.size():
					if Workshop.ready(r,Workshop.RECIPES[Workshop.next_plan(r,i)]):
						bike_part=i
						break
			bike_material=""
			set_panel("bike")
		"reload": reload_bow()
		"dodge": game_dodge()
		"history":
			paused=true
			modal="journal"
			journal_page=0
			journal_tab=0
			clear_controls()
			changed()
		_:
			if act.begins_with("quick"): use_quick(act.right(1).to_int()-1)

func game_pointer(id:String,kind:String) -> void:
	if kind=="press" and id=="skip":
		game_key("skip")
		return
	if kind=="release" and held_on_screen!="":
		held.erase(held_on_screen)
		held_on_screen=""
	if id in ["pause","pause_footer"] and kind=="press":
		_escape()
		return
	if layer=="guard":
		guard.pointer(self,id,kind)
		return
	if layer in ["bike","bag"] and kind=="press" and not r.protected and not bag._confirm and bag._menu.is_empty():
		if id.begins_with("upgrade_") and layer=="bike" and bike_tab=="workshop" and (shown_weapon_id==0 or Inv.weapon(r).get("id",0)!=shown_weapon_id):
			notice("手中的弩已变化，重新确认改装目标")
			changed()
			return
		if id.begins_with("upgrade_") or id in ["repair","use","wear","unequip","transfer","drop","equip","lock_vehicle","unlock_vehicle","scope","grip","mount","unmount","nap","unload","hands"]:
			if clock-last_book_hit<0.32 and mouse.distance_to(last_book_at)<6:return
			last_book_hit=clock
			last_book_at=mouse
		if id=="tab_equip":id="tab_bag"
		if id=="compare" and bag.selected==0:return
		if id=="book_back":
			book_back()
			return
		if id.begins_with("tab_") or (layer=="bag" and id in ["survival","storage"]):
			book_page(id.trim_prefix("tab_"))
			return
		if layer=="bag" and rack_open and id=="close":
			book_back()
			return
		if id=="inspect_bow":
			bag.selected=Inv.weapon(r).get("id",0)
			return
		if id=="try_on":id="compare"
		if id=="arrange_alt":id="arrange"
	if layer in ["bag","search"]:
		_bag_event(id,kind)
		return
	if kind in ["release","rightup","motion"]: return
	if layer!="":
		if kind!="press" or id=="": return
		if id=="close":
			close_panel()
			return
		match layer:
			"bike": bike_action(id)
			"map": _map_event(id)
			"npc": npc_action(id)
			"door":
				if id=="enter": begin_clinic(r.door)
				elif id=="bag": set_panel("bag")
			"chapter":
				if id=="chapter_continue": advance_chapter()
				elif id=="chapter_back": return_to_road()
				elif id=="chapter_home": _return_home()
				elif id=="results_prev": result_page=maxi(0,result_page-1)
				elif id=="results_next": result_page+=1
			"junction":
				if id=="junction_continue": finish_junction()
			"floor": pass
		return
	if id!="" and kind=="press":
		if id in ["portrait_bag","bow_bag"]:id="bag"
		if id=="route_map":id="map"
		if id=="bike_service":id="bike"
		if id=="next":
			next_line()
			return
		if id=="wake": r.sleep=0.0;return
		if id=="unload":
			unload()
			return
		if id=="ready":
			aim_on=true
			changed()
			return
		if id.begins_with("pick_"):
			held_on_screen="act"
			prompt_select=id.trim_prefix("pick_")
			game_key("act")
			return
		if id in ["right","left","sprint","act"]: held_on_screen=id
		game_key(id)
		return
	if r.sleep>0 or (id!="" and kind not in ["wheel_up","wheel_down"]): return
	if kind=="right" and _allowed("steady"):
		held.steady=true
		aim_on=true
	elif kind in ["press","double"] and _allowed("fire"):
		if kind=="double" and clock<block_double_until:return
		aim_on=true
		if Guard.supply(r) and equipped():held.fire=true
		fire()
	elif kind in ["wheel_up","wheel_down"] and not r.equip.is_empty():
		# The extra position is deliberate. It gives the player an empty-hand
		# state without adding a new weapon item or changing the inventory grid.
		var positions:int=r.equip.size()+1
		var current:int=r.equip.size() if r.slot<0 else clampi(r.slot,0,r.equip.size()-1)
		var step:int=-1 if kind=="wheel_up" else 1
		var next:int=posmod(current+step,positions)
		r.reload=0.0
		r.load_id=0
		held.erase("fire")
		r.slot=-1 if next==r.equip.size() else next
		Guard.sync_weapon(r)
		if r.slot<0:
			notice("切换空手")
		else:
			notice("武器 %d · "%(r.slot+1)+Inv.GRADES[Inv.weapon(r).grade]+"轻弩")
		pending_save=true

func game_confirm(_action:String) -> void:
	pass

func close_panel() -> void:
	if layer=="chapter": return_to_road();return
	if r.protected:
		if layer=="bag":
			if r.step=="close_bag" and equipped():
				step_to("aim")
				aim_on=false
			elif r.step=="return": pass
			elif r.step in ["select_water","use_water"] and count("water")==0:
				step_to("search")
			else: return
		if layer=="search":
			if count("water")==0:
				step_to("search")
			elif not has("drank"): step_to("open_water")
	if layer=="map":
		r.world.preview=""
		if r.map_step=="confirm": r.map_step="choose"
	if layer=="npc" and not r.npc.accepted: fact("refused")
	set_panel("")
	save_now()

func _map_ctx() -> Dictionary:
	var progress:={}
	for b in r.boxes.values():
		var id:String=b.get("site","")
		if id not in r.world.nodes or Intel.state(r.world,id)<Intel.FOUND: continue
		progress[id]=progress.get(id,Vector2i.ZERO)+Vector2i(int(b.done or b.items.is_empty()),1)
	return {"quest":r.npc.status,"cooldown":cooldown("clinic"),"step":r.map_step if r.guided else "",
		"npc_at":r.npc.at,"warning":r.warning,"pin":r.pin,"kind":Inv.title(r.pin_kind) if r.pin_kind else "",
		"progress":progress}

func _map_event(id:String) -> void:
	if id.begins_with("mark_"):
		var key:=id.trim_prefix("mark_")
		pin_site("" if r.pin==key else key)
		return
	if id=="skip":
		game_key("skip")
		return
	var ev:=atlas.action(r.world,id,r.time,ride_speed(),_map_ctx())
	if ev.error!="":
		notice(ev.error)
		if r.map_step=="confirm": r.map_step="choose"
		return
	if r.guided and ev.event!="":
		r.map_step={"locate":"legend","legend":"eta","eta":"choose","choose":"confirm","confirm":""}.get(ev.event,"")
		if ev.event=="confirm":
			p.stats.map_clear=true
			r.guided=false
			lesson("route")
	if ev.event=="confirm":
		step_to("route")
		event_log("导航至"+r.world.nodes[r.world.target].name)
		notice("路线已确认 · "+("按 %s 起步"%ride_forward_key() if r.mode=="ride" else "回到车旁按 E 上车"))
	if ev.close: set_panel("")
	save_now()

func _bag_context() -> Dictionary:
	var step:String=r.step if r.protected and r.step in ["select_bow","equip_bow","close_bag","take_water","select_water","use_water"] else ""
	var ctx:={"near":can_service(),"box":[],"search":layer=="search","revealed":0,"progress":0.0,"title":"","step":step,"tutorial":r.protected}
	if ctx.search and r.search_id in r.boxes:
		var b:Dictionary=r.boxes[r.search_id]
		ctx.box=b.items
		ctx.revealed=maxi(0,b.shown-(b.count-b.items.size()))
		ctx.progress=1.0 if b.done else minf(1.0,b.spent/(b.seconds*Outfit.search_time(r)))
		ctx.title=b.title
		ctx.tier=b.get("tier",0)
	return ctx

func _bag_event(id:String,kind:String) -> void:
	var ctx:=_bag_context()
	var before_water:float=r.water
	var ev:=bag.handle(r,ctx,id,kind,mouse)
	if ev.is_empty(): return
	if ev.get("error","")!="": notice(ev.error);return
	if ev.get("close",false):
		close_panel()
		return
	var event:String=ev.get("event","")
	var key:String=ev.get("kind","")
	if event=="select" and r.protected:
		if r.step=="select_bow" and key=="bow": step_to("equip_bow")
		elif r.step=="select_water" and key=="water": step_to("use_water")
	if not ev.get("changed",false): return
	match event:
		"wear":
			buckle_at=clock
			bag.selected=0
			sound.cue("snap")
			notice("已穿戴"+Inv.title(key)+" · 个人战力 %d"%Inv.power(r))
		"unequip":
			bag.selected=0
			sound.cue("snap")
		"equip":
			if equipped() and r.step=="equip_bow": step_to("close_bag")
			r.reload=0.0
			sound.cue("snap")
		"take":
			reward(key,ev.get("n",1))
			Salvage.acquired(r,ev.get("ids",[]),key,ev.get("n",1))
			sync_boxes()
			if key=="bandage":
				if r.npc.status=="active": r.npc.status="ready"
				step_to("extract")
				notice("密封敷料已收好 · 可以从原门撤离")
			elif r.step=="take_water" and key=="water" and count("water")>0:
				step_to("open_water")
				notice("水已入包 · 再带些废铁、布条和工具箱")
		"transfer":
			if r.rack and not r.cargo.is_empty():
				fact("stored")
				if r.step=="rack": step_to("scope")
				event_log("转存 · "+Inv.title(key))
		"use","use_bandage":
			after_use(key,before_water)
		"scope","modify","attach","install":
			if equipped() and Inv.weapon(r).get("scope",false):
				fact("scope")
				notice("简易瞄具已装上 · 稳定散布 −15%")
		"drop":
			var obj:Dictionary=ev.get("item",{})
			if not obj.is_empty():
				var drop:={"personal":true,"id":"drop%d"%obj.id,"items":[obj],"d":r.foot,"title":"放下的"+Inv.title(obj.kind),"indoor":inside()}
				if inside():
					drop.site=r.site
					drop.floor=active_floor().floor
					drop.pos=active_floor().pos
				r.ground.append(drop)
				event_log("放下 "+Inv.title(obj.kind)+" ×%d"%obj.n)
		"assign": notice("已更新快捷物品")
	Guard.sync_weapon(r)
	if r.load_id!=Inv.weapon(r).get("id",0): r.reload=0;r.load_id=0
	bag.show_preview=false
	changed()
	if equipped() and Inv.weapon(r).get("scope",false) and not has("scope"):
		fact("scope")
		event_log("简易瞄具 · 稳定散布降低 15%")
	if count("water")==0 and r.protected and not has("drank") and r.step=="open_water":
		step_to("search")
	save_now()

func after_use(key:String,before:float) -> void:
	r.critical=FieldState.health_warning(r)
	if Guard.supply(r) and (key in Inv.QUICK or key=="bandage"):
		r.guard.consumed[key]=r.guard.consumed.get(key,0)+1
	if key=="water" and r.water>before:
		fact("drank")
		sound.cue("drink")
		r.last_drink=r.time
		notice("水分  %d → %d"%[roundi(before),roundi(r.water)])
		if r.protected and r.step in ["open_water","use_water","select_water","take_water","search"]:
			step_to("return")
			say("（车还在。得挪个地方再歇。）")
	elif key in Inv.VITALS:
		notice(Inv.title(key)+" · "+Inv.desc(key))
		sound.cue("drink" if key in ["tea","sports","tonic"] else "pickup")
	elif key=="bandage":
		r.npc.status="lost"
		notice("已用掉敷料，委托无法交付")
	elif key=="sight": fact("scope");notice("瞄具已装好 · 稳定散布 −15%")
	event_log("使用 "+Inv.title(key))

func use_quick(n:int) -> void:
	if n<0 or n>=5 or r.sleep>0 or layer!="": return
	var k:String=r.quick[n]
	if k not in Inv.QUICK: notice("在背包中选择补给，再点快捷格");return
	for it in r.bag:
		if it.kind!=k: continue
		var prior:float=r.water
		var err:=Inv.use(r,it.id)
		if err!="": notice(err);return
		last_quick=n
		quick_at=clock
		after_use(k,prior)
		save_now()
		return
	notice("没有"+Inv.title(k)+" · 搜索附近的物资箱")

# Draw each facade once. Every prompt, sprite and hitbox below shares the
# same physical anchor. D is signed road distance from the player in metres.
func _world_objects() -> Array:
	var list: Array=[]
	if atlas.on_west_road(r.world):
		if not r.took_bow and absf(wreck_dist())<85: list.append(["crash",wreck_dist(),"crash"])
		if absf(water_dist())<85: list.append(["wagon",water_dist(),"wagon"])
		if not r.map and absf(sign_dist())<82: list.append(["sign",sign_dist(),"fork"])
	for id in r.world.nodes:
		if id not in Sites.BODY: continue
		var d:=point_m(id)
		if not is_finite(d) or absf(d)>105: continue
		list.append([id,d,Sites.BODY[id][0]])
	return list

func _road_points() -> Array:
	var list:Array=[]
	for obj in _world_objects():
		for point in Sites.points(obj[0],obj[1]):
			if point.key=="sign" and r.map: continue
			if absf(point.d)<60: list.append(point)
	var w:Dictionary=r.world
	if w.edge.size()==2:
		var edge:String=w.edge[0]+"|"+w.edge[1]
		for item in roadside.get(edge,[]):
			var d:float=item.meters-w.offset*1000.0-r.foot
			if absf(d)<60: list.append(Sites.standalone(edge,item.key,d,item.prop,item.title))
	if not r.npc.gone and absf(person_m())<55:
		list.append({"key":"npc","d":person_m(),"radius":5.0,"site":r.npc.at,"label":"交谈 · "+r.npc.name})
	list.sort_custom(func(a,b): return absf(a.d)<absf(b.d))
	return list

func _search_action(point:Dictionary) -> String:
	var b:Dictionary=r.boxes[point.key]
	var verb:="继续" if not b.done and b.spent>0.0 else ("查看" if b.done else "搜索")
	return verb+" · "+String(b.title).split(" · ")[-1]+"  "+Salvage.label(b)

func available_actions() -> Array:
	var options: Array=[]
	for i in r.ground.size():
		var obj:Dictionary=r.ground[i]
		if not drop_in_reach(obj): continue
		if r.protected and r.step!="drop": continue
		options.append(["ground%d"%i,"拾取 · "+obj.title+"  "+Inv.title(obj.items[0].kind)+(" 等" if obj.items.size()>1 else "")])
	if inside():
		var it:=room_prompt()
		if not it.is_empty():
			if it.type in ["exit","stairs","trap","guard"]: options.push_front(["indoor",it.label])
			else: options.append(["indoor",it.label])
		return options
	if can_refill(): return [["practice","补取练习箭"]]
	if r.protected and r.step=="drop": return options
	if r.mode=="ride":
		if r.speed>0.0: return options
		if at_horizon():
			if exit_requirement()!="": options.push_front(["gate_sign","核对出口路牌"])
			elif at_gate() and r.world.dir>0: options.push_front(["horizon_exit","查看章节过渡" if r.chapter_complete else "进入下一章 · 查看结算"])
		if not r.took_bow and atlas.on_west_road(r.world) and absf(wreck_dist())<=C.PICK_RANGE: options.append(["crash","取下轻弩与箭"])
		if r.protected and r.step=="stop_water" and absf(water_dist())<=18: options.append(["foot","下车 · 搜索旅行车"])
		elif not r.protected:
			if not r.map and ((atlas.on_west_road(r.world) and absf(sign_dist())<24) or at_place("fork")): options.append(["sign","取得区域地图"])
			if not r.npc.gone and absf(person_m())<6.5: options.append(["npc","交谈 · "+r.npc.name])
			options.append(["foot","下车"])
		return options
	if r.protected:
		if r.step=="search" and absf(water_dist())<=4.5: return [["wagon","搜索副驾储物格"]]
		if r.step=="return" and near_bike(): return [["ride","骑上自行车"]]
		return []
	for point in _road_points():
		if absf(point.d)>point.radius: continue
		var id:String=point.key
		if id in ["west","side"]:
			var site:String=point.site
			var side:="西门" if id=="west" else "侧门"
			options.append([id,"进入"+Halls.NAMES[site]+" · "+side if cooldown(site)<=0 else "入口冷却 "+C.remain(cooldown(site))])
		elif id in ["npc","crash","sign","look"]: options.append([id,point.label])
		elif id in r.boxes and not r.boxes[id].items.is_empty(): options.append([id,_search_action(point)])
	if near_bike():
		if options.is_empty() or (options[0][0] in ["west","side"] and "冷却" in options[0][1]): options.push_front(["ride","骑上自行车"])
		else: options.append(["ride","骑上自行车"])
	return options

func interactions() -> Array:
	var opts:=available_actions()
	if prompt_select=="" or r.protected or inside():return opts
	for i in opts.size():
		if opts[i][0]==prompt_select:
			opts=opts.slice(i)+opts.slice(0,i)
			break
	return opts

func interact(force:bool=false) -> void:
	var opts:=interactions()
	# E becomes a reliable stop-and-interact input near a world object. This
	# prevents a small overshoot from leaving the player in a return-only soft lock.
	if opts.is_empty() and r.mode=="ride" and r.speed>0.0:
		var nearest_distance:float=INF
		for point in _road_points():
			nearest_distance=minf(nearest_distance,absf(point.d))
		if nearest_distance<=C.INTERACT_STOP_DISTANCE:
			r.speed=0.0
			clear_controls()
			notice("已在目标附近刹停")
			opts=interactions()
	if opts.is_empty():
		if not r.protected: notice("停车并靠近目标" if r.speed>0 else "周围没有可互动的目标")
		return
	var key:String=opts[0][0]
	for item in opts:
		if item[0]==prompt_select: key=prompt_select
	prompt_select=""
	if force and (not inside() or room_prompt().get("type")!="door"): return
	if key.begins_with("ground"):
		recover_drop(key.trim_prefix("ground").to_int())
		return
	match key:
		"indoor":
			var it:=room_prompt()
			if it.type=="guard": guard.interact(self,it)
			elif it.type=="exit": leave_clinic(it.id)
			elif it.type=="box": begin_search(it.id)
			else:
				var result:=room_interact(force)
				notice(result.get("text",""))
				if result.has("door"): sound.cue("door")
				if result.has("floor"):
					step_to("stairs" if active_floor().floor==2 else "extract")
					if active_floor().floor==2 and not has("second"):
						fact("second")
						say(Halls.UP.get(r.site,"（楼上还有补给。听见动静就走。）"),"alert")
					sound.cue("step")
				save_now()
		"crash":
			if r.took_bow: return
			var err:=Inv.give(r,[Inv.make(r,"bow"),Inv.make(r,"bolt",11)])
			if err!="": notice(err);return
			r.took_bow=true
			r.speed=0.0
			clear_controls()
			reward("bow",1)
			reward("bolt",11)
			step_to("open_bow" if r.protected else "stop_water")
			say("（弦还绷着，能用。）")
			save_now()
		"practice":
			if not can_refill(): return
			r.practice=4
			notice("补取 4 支练习箭，首战后归还余量")
			fact("practice")
		"foot":
			if r.speed>0: return
			clear_controls()
			r.mode="foot"
			r.foot=0.0
			r.vehicle.near=true
			if r.protected:
				step_to("search")
				say("（搜索时，留意路边的动静。）","alert")
			save_now()
		"ride":
			if not near_bike(): return
			r.mode="ride"
			r.foot=0.0
			r.speed=0.0
			clear_controls()
			if r.protected:
				r.protected=false
				p.stats.chase_clear=true
				r.start=r.time
				r.attack_clock=176.0
				notice("保护结束。此后打开背包，世界仍会继续。Esc 可暂停。",7.0)
				remember("背包不暂停    Esc 暂停。数字键使用物品，空格闪避，按住右键稳定瞄准。")
				step_to("repair")
			elif has("left"): step_to("east")
			save_now()
		"look":
			var discovered:=Intel.investigate(r.world,"ridge")
			_sync_places()
			notice("观测镜 · 确认 %d 处新地标，按 Tab 查看"%discovered.size() if discovered else "观测镜 · 附近路况已经记录")
			save_now()
		"sign":
			r.map=true
			Intel.read_sign(r.world)
			_sync_places()
			if r.guided: r.map_step="locate"
			step_to("map")
			notice("拿到地图，按 Tab 查看路网")
			save_now()
		"gate_sign": check_exit_sign()
		"horizon_exit":
			begin_chapter_exit()
		"npc":
			r.npc.met=true
			lesson("npc")
			set_panel("npc")
			var line:String=r.npc.name+"    我把急救包落在楼上了。西门还开着，别让雾堵了退路。"
			if not line in p.story: p.story.append(line)
			save_now()
		"west","side":
			for point in _road_points():
				if point.key==key and absf(point.d)<=point.radius:
					r.site=point.site
					break
			if cooldown(r.site)>0: notice("所有入口仍在冷却 · "+C.remain(cooldown(r.site)));return
			r.door=key
			set_panel("door")
		_: if r.boxes.has(key): begin_search(key)
