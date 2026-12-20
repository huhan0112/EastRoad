extends "res://escape/road_view.gd"
const DARK_GLASS:=Color("0d1c25e9")
var field_hud=preload("res://escape/indoor_hud.gd").new()

func _guide_to(delta:float,what:String,stop:float) -> Array:
	if not is_finite(delta) or absf(delta)>1.0e7: return ["Tab" if r.map else "",what+"不在本路段，沿路寻找线索"]
	if r.mode=="foot":
		if absf(delta)<stop: return ["E","靠近"+what+"，按 E 互动"]
		return ["D" if delta>0 else "A",("向右" if delta>0 else "向左")+"走到"+what+"旁   %d m"%ceili(absf(delta))]
	if absf(delta)<=stop and r.speed==0:
		return ["E","取下轻弩与 11 支备用箭" if what=="侧翻车" else "下车，查看旅行车"]
	if delta*r.world.dir< -stop:
		if r.speed>0: return [ride_brake_key(),"骑过了，按住 %s 刹停"%ride_brake_key()]
		return ["Q","目标在身后，按 Q 掉头"]
	if r.speed<=0: return [ride_forward_key(),"按 %s 起步，靠近"%ride_forward_key()+what+"   %d m"%ceili(absf(delta))]
	if absf(delta)>stop: return ["","靠近"+what+"   ·   还有 %d m"%ceili(absf(delta))]
	return [ride_brake_key(),"可按 %s 刹停 · "%ride_brake_key()+what]

func landmark_guide(id:String) -> Array:
	var w:Dictionary=r.world
	if id not in w.nodes or Intel.state(w,id)<Intel.FOUND: return ["","沿路留意修理棚和弩具" if id=="parts" else "沿路调查未知地点"]
	var name:String=w.nodes[id].name
	if atlas.is_swallowed(w,id,r.time): return ["Tab" if r.map else "",name+"已被黑雾封锁"]
	var delta:=point_m(id)
	if is_finite(delta) and delta*r.world.dir < -4:
		return ["Q" if r.speed==0 else "",name+"已在身后 · 可继续前进"]
	if not r.map and is_finite(delta): return [ride_forward_key(),name+"   "+C.distance(delta)]
	return field_state.landmark(self,id)

func goal() -> Array:
	if r.sleep>0: return ["E","休息中 · "+C.remain(r.sleep)+"   按 E 提前醒来"]
	if at_horizon():
		if r.mode=="foot":
			if r.gate_m>8 or absf(point_m("horizon")+C.GATE_METERS)<12: return ["E","第一章出口 · 回到自行车旁上车"]
			return ["E","可搜索末班客车 · 骑车向东到第一章出口"]
		if exit_requirement()!="": return ["E",exit_requirement()]
		if r.world.dir<0:
			if r.gate_m>0: return ["A","返回客车 · Q 可再转向出口"]
			return ["Q","转向第一章出口，或按 Tab 选路折返"]
		if at_gate(): return ["E","第一章出口 · 查看结算或按 Q 掉头" if not r.chapter_complete else "第一章已完成 · 查看过渡页"]
		if r.dur<=0: return ["V","修好自行车，再骑向第一章出口"]
		return ["D","向东骑行 "+C.distance(C.GATE_METERS-r.gate_m)+" 到第一章出口 · E 可下车"]
	if low_hint!="": return ["",low_hint]
	if r.mode=="ride" and r.dur<=0: return ["V","车况归零 · 维修或按 E 下车"]
	if not r.protected and r.water<15 and layer=="":
		if count("water")>0:
			var key:int=r.quick.find("water")
			return [str(key+1) if key>=0 else "B","水分告急 · 立刻喝水"]
		return ["","缺水 · 搜寻旅行车、路边箱子或红棚"]
	if not r.protected and r.food<15 and layer=="": return ["B","饥饿 · 吃干粮" if count("food") else "饥饿 · 搜索沿途补给"]
	if not r.protected and r.fatigue>=40.0 and near_bike() and layer=="": return ["V","车旁可休息 · 选择 15 / 30 / 60 分钟"]
	if can_refill(): return ["E","箭袋空了 · 从侧翻车补取练习箭"]
	if layer=="search" and r.protected and r.step=="open_water": return ["×","取走修车材料，再关闭搜索"]
	if inside():
		if r.step=="explore": return ["WASD","移动探索 · 门口按 E 可原路撤离"]
		if r.step=="extract" or count("bandage"): return ["Tab","查看楼层图，回一楼撤离"]
		if active_floor().floor==2: return ["E","探索"+Halls.NAMES.get(r.site,"建筑")+"二楼 · 当心地上的绊线"]
		return ["E","靠近柜子搜索，或从楼梯上二楼"]
	if r.mode=="foot":
		if r.step=="return" or has("left") and r.step=="east":
			return ["E","骑上自行车"] if near_bike() else _guide_to(-r.foot,"自行车",C.NEAR_BIKE)
		if r.step=="search": return _guide_to(water_dist(),"旅行车",4.5)
		if not r.protected:
			for site in Sites.BUILDINGS:
				if at_place(site,C.PLACE_HINT_RADIUS):
					return ["E","走到门前进入"+Halls.NAMES.get(site,"建筑") if cooldown(site)==0 else "入口冷却 "+C.remain(cooldown(site))+" · 可回车整理"]
			if at_place("parts",C.PLACE_HINT_RADIUS): return ["E","搜索修理棚，或返回车旁"]
			if r.npc.met and r.npc.status=="ready": return ["E","找到"+r.npc.name+"，交付敷料"]
			return ["A / D","步行靠近物资，车旁按 E 上车"]
	match r.step:
		"intro": return ["",""]
		"boost": return [ride_forward_key(),"按住 %s 冲刺，拉开距离"%ride_forward_key()]
		"ease": return ["松开 "+ride_forward_key(),"让车回到巡航，恢复体力"]
		"brake": return _guide_to(wreck_dist(),"侧翻车",C.PICK_RANGE)
		"open_bow": return ["B","打开随身背包"]
		"select_bow": return ["","选中轻弩"]
		"equip_bow": return ["","点击「装备」把弩拿在手里"]
		"close_bag": return ["B","已装备 · 收起背包"]
		"aim","finish":
			if r.reload>0: return ["","正在拉弦…"]
			return ["左键","瞄准雾犬，按左键发射" if r.hits==0 else "瞄准受伤的雾犬，再射一箭"]
		"reload": return ["R","正在拉弦…" if r.reload>0 else "按 R 拉弦装填"]
		"drop": return ["E","拾取雾犬掉落的物资"]
		"escape": return [ride_forward_key(),"按住 %s 甩开追兵，或继续射击"%ride_forward_key()]
		"stop_water":
			if not r.protected and r.took_bow and not equipped(): return ["B","打开背包装备轻弩"]
			return _guide_to(water_dist(),"旅行车",18.0)
		"take_water": return ["","从副驾储物格拿走水瓶"]
		"open_water": return ["B","打开背包，喝点水"]
		"select_water": return ["","点击背包中的水瓶"]
		"use_water": return ["","点击「使用」，补充水分"]
		"repair":
			if count("scrap")==0: return ["E","在旅行车或修理棚搜索废铁"]
			return ["V","停车查看车况，修好链条"]
		"rack":
			if r.rack: return ["B","把工具箱转存到自行车货架"]
			if count("scrap")<2 or count("cloth")<1: return ["E","搜索残车或修理棚，收集废铁与布条"]
			return ["V","停车安装货架 · 多 6 格储物"]
		"scope":
			if count("sight") and not has("scope"): return ["B","选中瞄具，装在轻弩上"]
			return ["E","停车下车，搜一搜旧修理棚"] if at_place("parts") else landmark_guide("parts")
		"crow": return ["左键","瞄准空中的腐鸦，或冲刺脱离"]
		"map":
			if r.map: return ["Tab","查看区域地图，选择目的地"]
			if r.speed>0: return [ride_brake_key(),"在路牌处刹停，按 E 取地图"]
			return ["E","取得路牌上的地图"] if absf(sign_dist())<24 or at_place("fork") else [ride_forward_key(),"到岔路牌取地图"]
		"npc": return ["E","与"+r.npc.name+"交谈"]
		"door": return ["E","下车，靠近"+Halls.NAMES.get(r.site,"建筑")+"入口"] if at_place(r.site) else ["Tab","找到"+Halls.NAMES.get(r.site,"建筑")+"，不必接受委托"]
		"east": return ["Tab","收好战利品，继续向东"]
	if r.pin!="" and not at_place(r.pin): return landmark_guide(r.pin)
	if r.npc.status=="ready": return ["E","交付敷料 · "+r.npc.name]
	if r.map:
		if r.speed==0 and r.world.target=="": return ["Tab","选择下一站"]
		return [ride_forward_key() if r.speed<=0 else "",atlas.navigation(r.world)]
	if not has("story.c1.arrive.fork"): return ["","主线 · 向东送达路单，找到岔路口"]
	if r.npc.accepted and r.npc.status=="active": return ["","委托 · 在旧诊所找到密封敷料"]
	if r.npc.status=="ready": return ["E","委托 · 回红棚交付密封敷料"]
	return ["","主线 · 向东核对远东公路"]

func _pickup_view() -> void:
	var y:=179
	if haul_timer>0 and near_bike() and not inside() and r.speed<=0 and r.last_haul.has("items"):
		var recap:Dictionary=r.last_haul
		u.cut(Rect2(23,180,443,120),DARK_GLASS,U.MINT,5)
		u.txt("撤离  /  "+Halls.NAMES[recap.site],38,193,15,U.MINT,199,0,true)
		u.txt(C.remain(recap.seconds)+"   ·   搜索 %d   损失 %d"%[recap.searches,recap.losses],234,194,13,U.SOFT,216,2)
		u.txt(Salvage.manifest(recap.items,3),38,228,14,U.PAPER,411)
		if r.rack: u.button("unload",Rect2(293,258,154,33),"一键卸材料","selected")
		u.txt("V   车边整理",38,263,14,U.GOLD,234)
		y=307
	for i in bag_rewards.size():
		var v:Dictionary=bag_rewards[i]
		var pos:=Vector2(23,y+i*50)
		u.cut(Rect2(pos,Vector2(236,45)),DARK_GLASS,Color("455554"))
		u.icon(v.kind,Rect2(pos+Vector2(9,5),Vector2(35,35)))
		u.txt("+  %s   ×%d"%[Inv.title(v.kind),v.n],pos.x+53,pos.y+12,14,U.MINT,173)

func hud() -> void:
	u.reset()
	if layer!="" or paused or confirm!="" or modal!="":return
	var state:=field_state.capture(self)
	if inside():field_hud.draw_inside(self,state)
	else:field_hud.draw_road(self,state)
	_pickup_view()
	if r.sleep>0:
		u.dim(0.5)
		u.reset()
		u.cut(Rect2(408,251,384,171),U.PANEL,U.LINE)
		u.txt("小睡中   "+C.time_label(r.time),433,280,24,U.PAPER,334,1)
		u.button("wake",Rect2(467,349,266,43),"E   提前醒来","primary")
	if r.protected:
		if r.step=="boost" and ride_forward_action() in u.regions:
			u.mark(u.regions[ride_forward_action()],U.MINT,false)
		elif r.step=="aim" and not aim_on and r.shot_count==0:
			u.cut(Rect2(388,172,422,95),Color("0d1924ef"),U.GOLD)
			u.txt("瞄准后左键射击，打空也会消耗箭。",405,187,15,U.PAPER,389,1)
			u.button("ready",Rect2(482,219,234,36),"开始瞄准","primary")
			for f in r.foes:
				if f.hp>0:
					u.mark(Rect2(foe_pos(f)-Vector2(80,49),Vector2(160,98)))
					break
		elif r.step in ["open_bow","open_water"] and "bag" in u.regions:
			u.mark(u.regions.bag)
		elif r.step=="reload" and r.reload<=0:
			u.mark(Rect2(921,568,255,86),U.GOLD,false)
	if r.protected and r.time<2.8:
		u.box(Rect2(0,0,1200,675),Color(0.01,0.02,0.035,1.0-smoothstep(1.52,2.8,r.time)))
		u.reset()
