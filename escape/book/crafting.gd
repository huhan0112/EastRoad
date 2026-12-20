extends "res://escape/book/equipment.gd"
const PART_ART:=["i_frame","i_drive","i_pack","i_brake","i_alarm","i_lamp","i_repair"]
const BOW_ART:=["i_pulley","i_limb","i_tip","i_quiver","i_stock"]
const PART_BOX:=[Vector2(389,126),Vector2(395,490),Vector2(50,145),Vector2(584,128),Vector2(26,469),Vector2(637,250),Vector2(219,126)]
const RACK_CELLS:=[0,6,12,15,20]
const SLOT_GUIDE:=[
	[Vector2(419,176),Vector2(419,206),Vector2(379,247)],
	[Vector2(439,491),Vector2(439,469),Vector2(394,424),Vector2(365,405)],
	[Vector2(111,194),Vector2(111,209),Vector2(145,209),Vector2(166,227)],
	[Vector2(625,178),Vector2(625,204),Vector2(604,228)],
	[Vector2(111,470),Vector2(111,439),Vector2(167,383),Vector2(203,383)],
	[Vector2(641,276),Vector2(608,276),Vector2(593,263),Vector2(566,263)],
	[Vector2(320,176),Vector2(342,198),Vector2(342,220),Vector2(310,220),Vector2(310,237)]
]
var at_car:=false
var recipe:=0
var done:=false
var weapon:Dictionary
var survival:=false
var vehicle:=false

func crafting(app)->void:
	bind(app)
	at_car=a.can_service()
	recipe=a.current_recipe()
	done=W.installed(r,recipe)
	weapon=I.weapon(r)
	a.shown_weapon_id=weapon.get("id",0)
	vehicle=a.bike_tab=="frame"
	survival=a.bike_tab=="survival"
	header(1 if vehicle else (0 if survival else 2))
	panel_left(1 if vehicle else 2)
	if vehicle:
		_cycle()
	elif survival:_training()
	else:_crossbow()
	if a.bike_material!="":_sources()
	else:_plan()
	hint(135,"mouse","选择部件" if vehicle else "选择改良",112)
	hint(254,"pin","点材料查来源",157)
	if vehicle:
		var supply:=W.available(r,"scrap")
		var repair:bool=at_car and r.dur<r.max_dur and supply>0
		button("repair",Rect2(414,633,158,34),"车况完好" if r.dur>=r.max_dur else ("维修 · 废铁 ×1" if supply else "维修 · 缺废铁"),"tools",false,repair)
		button("unlock_vehicle" if r.vehicle.locked else "lock_vehicle",Rect2(584,633,86,34),"解锁" if r.vehicle.locked else "上锁","unlock" if r.vehicle.locked else "lock",false,at_car)
		button("storage",Rect2(682,633,109,34),"车边整理","store",false,at_car)
		button("sleep",Rect2(803,633,110,34),"避风休息","sleep",false,at_car)
		var highlight:String=a.fit_focus()
		if highlight!="" and u.regions.has(highlight):u.mark(u.regions[highlight],G,false)
	else:
		hint(396,"page","本轮结束后，保留已收录的图纸",331)
		button("tab_workshop" if survival else "tab_survival",Rect2(765,633,146,34),"弩具工坊" if survival else "生存能力","bow" if survival else "bolt")

func _cycle()->void:
	var part:int=a.bike_part
	var levels:Array=[]
	for j in 7:levels.append(W.rank_of(r,j))
	var current:int=levels[part]
	if not done:levels[part]+=1
	var box:=Rect2(66,151,640,360)
	if levels[2]>=2:pic("tour_back",box)
	pic("tour_now" if levels[2]>0 else "tour_bare",box)
	if levels[2]>=2:
		pic("tour_shade",box)
		pic("tour_front",box)
	if levels[2]>=3:
		icon("pannier",Rect2(103,248,71,95),Color.WHITE,true)
		if levels[2]>=4:icon("cache_pack",Rect2(173,221,67,55),Color.WHITE,true)
	if levels[0]>0:
		for j in levels[0]:
			var pt:=Vector2(368+j*26,252)
			u.box(Rect2(pt-Vector2(6,8),Vector2(12,16)),Color("b17b3c"),INK)
			u.line(pt+Vector2(-4,-6),pt+Vector2(4,-6),E,2)
	if levels[1]>0:
		for j in levels[1]:u.c.draw_arc(Vector2(364,403),24+j*3,0,TAU,42,Color("d9a055"),1.8)
	if levels[3]>0:
		icon("i_brake",Rect2(531,282,24+4*levels[3],28),Color.WHITE,true)
	if levels[4]>0:
		icon("i_alarm",Rect2(220,364,33+levels[4]*4,39),Color.WHITE,true)
	if levels[5]>0:
		u.glow(Vector2(584,265),Vector2(69,53)*levels[5],Color("ffd46b7f"))
		u.c.draw_circle(Vector2(577,265),5,Color("fff6b8"))
	if levels[6]>0:icon("i_repair",Rect2(296,208,44,39+levels[6]*3),Color.WHITE,true)
	label("自行车",24,100,87,25,P,0,true)
	label("Lv. %02d"%W.level(r),114,100,120,18,G,0,true)
	preview(747,"改装预览" if not done else "当前外观",not done)
	for j in 7:
		var at:Vector2=PART_BOX[j]
		var rect:=Rect2(at,Vector2(119 if j==2 else 116,51))
		var active:=part==j
		var line:=PackedVector2Array(SLOT_GUIDE[j])
		if j==2 and levels[2]<2:line=PackedVector2Array([Vector2(111,194),Vector2(111,225),Vector2(166,251)])
		aim_link(line,M if active else E,active)
		if active:
			if part==2 and levels[2]>=2:edge(Rect2(100,210,162,148),M)
			else:edge(Rect2(line[-1]-Vector2(25,20),Vector2(50,40)),M)
		pic("trim6" if active else "trim5",rect)
		icon(PART_ART[j] if j!=2 or levels[2]>=2 else "i_rack",Rect2(at+Vector2(6,5),Vector2(42,40)),Color.WHITE,true)
		label(W.PARTS[j],at.x+56,at.y+17,54,15,M if active else P,0,true)
		var maxlv:int=W.CHAINS[j].size()
		var rank:=W.rank_of(r,j)
		for k in maxlv:
			var d:=48./maxlv
			u.cut(Rect2(at.x+56+d*k,at.y+33,d-3,5),M if k<rank else Color("48585c"),Color.TRANSPARENT,1)
		if active:edge(rect,M)
		hit("part_%d"%j,rect,true,M)
	stat(24,140,"tools","车况","%d / %d"%[ceili(r.dur),r.max_dur],R if r.dur<20 else P)
	stat(179,163,"speedo","巡航 / 冲刺","%d / %d km/h"%[a.cruise_speed(),a.sprint_speed()])
	stat(363,156,"store","货架载重","%.2f / %d kg"%[I.weight(r.cargo),r.cargo_cap] if r.rack else "未装货架")
	stat(538,111,"grid","货架占用","%d / %d"%[I.used(r.cargo),RACK_CELLS[W.rank_of(r,2)]] if r.rack else "—")
	stat(662,111,"lock" if r.vehicle.locked else "unlock","车锁状态","已上锁" if r.vehicle.locked else "未上锁",M if r.vehicle.locked else G)

func _crossbow()->void:
	label("轻弩" if weapon else "空手",24,103,67,26,P,0,true)
	if weapon:
		chip(I.GRADES[weapon.grade],Rect2(94,92,48,23),QUAL[weapon.grade])
		label("武器   %d / 2"%(r.slot+1),161,104,122,15,P,0,true)
		if weapon.mods:label("  ·  ".join(weapon.mods),285,104,267,15,E)
		var rect:=Rect2(40.5,87,677,409)
		var flags:Array=r.fits.duplicate()
		if not done:flags.append(W.RECIPES[recipe][0])
		equipped_bow(rect,weapon,flags)
		if "sway" in flags:
			for j in [Vector2(165,276),Vector2(411,399)]:u.c.draw_arc(j,11,0,TAU,16,E,2)
		if "broadhead" in flags:icon("i_tip",Rect2(208,286,67,54),Color.WHITE,true)
		if "quiver" in flags:icon("i_quiver",Rect2(628,266,112,165),Color.WHITE,true)
		if "brace" in flags:icon("i_stock",Rect2(576,123,159,93),Color.WHITE,true)
		var zones:=[ [Rect2(79,151,86,71),Rect2(501,374,107,87)], [Rect2(134,219,75,88),Rect2(317,364,147,62)], [Rect2(205,278,76,64)], [Rect2(626,266,114,169)], [Rect2(565,120,163,97)] ]
		for area in zones[recipe-5]:edge(area,M)
		preview(747,"已装配" if done else "改良预览",not done)
	else:
		u.cut(Rect2(117,199,531,197),Color("101e27ee"),L)
		sym("bow",382,238,44,G)
		center("当前未持弩",382,286,329,24,P,true)
		button("tab_bag",Rect2(244,319,277,47),"前往背包装备轻弩","bag",true)
	_choices(5)
	stat(38,155,"arrow","已装填","%d / 1"%a.arrow_loaded() if weapon else "—")
	stat(227,154,"quiver","备用弩箭",a.arrow_reserve_text()+" 支" if weapon else "—")
	stat(416,156,"target","单箭伤害","%d"%I.damage(weapon,r) if weapon else "—")
	stat(609,165,"time","装填用时","%.2f 秒"%a.load_time() if weapon else "—")

func _choices(first:int)->void:
	for j in 5:
		var index:=first+j
		var at:=Vector2(23+j*146.5,477)
		var rect:=Rect2(at,Vector2(138,68))
		var active:=recipe==index
		var item:String=BOW_ART[j] if first==5 else W.RECIPES[index][1]
		pic("trim10" if active else "trim9",rect)
		icon(item,Rect2(at+Vector2(47,3),Vector2(45,39)),Color.WHITE,true)
		center(W.RECIPES[index][2],at.x+69,at.y+53,130,15,M if active else P,true)
		if active:edge(rect,M)
		if W.installed(r,index):sym("ok",at.x+117,at.y+15,16,M)
		hit("plan%d"%index,rect,true,M)

func _training()->void:
	pic("scene_a",Rect2(0,66,518,559))
	u.box(Rect2(0,66,773,559),Color("101c286b"))
	figure(r,Rect2(11,70,341,485))
	label("生存能力",23,100,192,23,P,0,true)
	u.cut(Rect2(321,128,405,307),Color("11232bef"),L,6)
	subhead(341,157,"随身改良  /  本轮有效",320)
	var list:=[["饮水消耗",r.water_factor],["搜索用时",O.search_time(r)],["疲劳增速",O.factor(r,O.FATIGUE)],["步行速度",O.walk(r)*I.speed_factor(r,false)]]
	for j in list.size():
		var y:=202+41*j
		label(list[j][0],343,y,114,15)
		label("%d%%"%roundi(100*list[j][1]),471,y,56,16,M,2,true)
		u.bar(Rect2(553,y-3,149,6),list[j][1],M)
	label("个人负重上限",343,376,155,15)
	label("%.1f kg"%r.cap,510,376,192,18,E,2,true)
	_choices(10)
	pic("readout1",Rect2(0,544,772,81))
	stat(26,172,"power","个人战力",str(I.power(r)))
	stat(224,178,"def","受击减伤","%d%%"%O.points(r,O.DAMAGE_REDUCTION))
	stat(422,157,"bolt","闪避消耗","%d 点"%O.dodge(r))
	stat(606,169,"heartplus","药草恢复","%d 生命"%I.restore_amount(r,"herb"))

func _benefit(name:String,left:String,right:String,y:int,extra:="")->void:
	label(name,816,y,121,16,P,0,true)
	label(left,931,y,58,19,P,2,true)
	center("→",1012,y,33,20,G)
	label(right,1033,y,83,21,M,0,true)
	label(extra,1111,y,49,15,M,2,true)

func _plan()->void:
	var entry:Array=W.RECIPES[recipe]
	var key:String=entry[0]
	var rank:int=W.rank_of(r,a.bike_part)
	var lvl:int=rank+int(not done)
	var material:Dictionary=entry[4]
	var art_id:String=entry[1] if survival else (PART_ART[a.bike_part] if vehicle else BOW_ART[recipe-5])
	if recipe==19:art_id="i_rack"
	pic("rim",Rect2(786,80,140,140))
	icon(art_id,Rect2(802,99,108,104),Color.WHITE,true)
	var prior:=W.previous(recipe)
	var sub:="换弩后仍然生效"
	if vehicle:
		label(W.PARTS[a.bike_part]+"改装",930,105,107,15,E,0,true)
		label("已满级" if done else ("Lv. %d  →  Lv. %d"%[rank,lvl]),1042,105,127,15,M,2,true)
		sub="当前  ·  "+(entry[2] if done else (W.RECIPES[prior][2] if prior>=0 else "原装"))
	else:
		label("个人生存能力" if survival else "本轮通用改良",930,105,165,15,E,0,true)
		if survival:sub="只影响本轮的个人能力"
	label(entry[2],929,147,245,28,P,0,true)
	label(sub,930,189,246,15,D)
	u.cut(Rect2(798,227,377,92),Color("12252e"),L,5)
	if done:
		sym("ok",828,254,23,M)
		label("已完成  ·  "+("部件满级" if vehicle else "本轮生效"),852,253,298,17,M,0,true)
		label(entry[3],816,295,345,15,P)
	elif vehicle and a.bike_part==2:
		_benefit("货架格数",str(RACK_CELLS[rank]),str(RACK_CELLS[lvl])+" 格",251,"+%d"%(RACK_CELLS[lvl]-RACK_CELLS[rank]))
		u.line(Vector2(815,273),Vector2(1157,273),L)
		var old:float=r.cargo_cap if rank else 0.
		var new_cap:float=r.cargo_cap+[0,8,5,5][rank]
		_benefit("货架承重",str(int(old)),"%d kg"%new_cap,295,"+%d"%int(new_cap-old))
	elif recipe==5:
		sym("time",824,252,19)
		label("装填用时" if weapon else "普通轻弩装填用时",845,252,193,16,P,0,true)
		label("缩短 15%",1030,252,124,17,M,2,true)
		var t:=I.reload_time(r)
		center("%.2f 秒"%t,887,295,132,24,P,true)
		center("→",986,295,49,24,G)
		center("%.2f 秒"%(t*.85),1080,295,134,24,M,true)
	else:
		var desc:String=W.describe(r,a.bike_part) if vehicle else entry[3]
		label(desc,815,253,343,17,M,0,true)
		var info:String=entry[3] if vehicle else "本轮生效  ·  已收录图纸下轮保留"
		match recipe:
			6:info="稳瞄 %.2f° → %.2f°"%[rad_to_deg(I.spread_for(weapon,true,r)),rad_to_deg(I.spread_for(weapon,true,r))*.84]
			7:info="弱点倍率  %.2f  →  %.2f"%[O.multiplier(r),O.multiplier(r)*1.15]
			8:info="箭袋每格  %d  →  30 支"%I.limit("bolt",r)
			9:info="近距快射  %.2f°  →  %.2f°"%[rad_to_deg(I.spread_for(weapon,false,r)),rad_to_deg(I.spread_for(weapon,false,r))*.7]
			10:info="水分消耗  %d%%  →  %d%%"%[roundi(100*r.water_factor),roundi(85*r.water_factor)]
			11:info="搜索用时  %d%%  →  %d%%"%[roundi(100*O.search_time(r)),roundi(80*O.search_time(r))]
			12:info="药草恢复  %d  →  %d 生命"%[I.restore_amount(r,"herb"),I.restore_amount(r,"herb")+8]
			13:info="随身负重上限  %d  →  %d kg"%[r.cap,r.cap+3]
			14:info="预警提前  %d  →  %d 秒"%[r.warning,r.warning+35]
		label(info,815,293,344,14,P)
	subhead(798,344,"所需材料" if not done else "已收录图纸")
	label("持有 / 需要" if not done else "本轮不再重复消耗",956,344,217,14,D,2)
	var absent:Array=[]
	var j:=0
	for mat in material:
		var qty:=W.available(r,mat)
		var need:int=material[mat]
		var y:=386+j*45
		var lack:=qty<need and not done
		var here:=I.count(r.bag,mat)
		var sources:Array=a.source_sites(mat) if lack else []
		if lack:
			absent.append(mat)
			u.box(Rect2(798,y-21,377,43),Color("362629"))
			u.box(Rect2(798,y-21,2,43),R)
		var storage:="随身" if here>=need else ("随身+货架" if here>0 else "货架")
		u.line(Vector2(798,y-22),Vector2(1175,y-22),L)
		icon(mat,Rect2(806,y-17,34,34),Color.WHITE,true)
		label(I.title(mat),851,y,109,16,P,0,true)
		sym("pin" if lack or done else ("bag" if here>=need else "store"),976,y,15,E if lack else D)
		var source:String=(r.world.nodes[sources.front()].name if sources else "来源待查") if lack else ("查看来源" if done else storage)
		label(source+" ›" if lack else source,991,y,94,13,E if lack else D)
		sym("warn" if lack else "ok",1097,y,16,R if lack else M)
		label("×%d"%need if done else "%d  / %d"%[qty,need],1111,y,55,16,R if lack else P,1,true)
		hit("source_"+mat,Rect2(798,y-22,377,44))
		j+=1
	u.line(Vector2(798,364+j*45),Vector2(1175,364+j*45),L)
	var arm:String="装配" if not vehicle else "安装"
	if survival:arm="学习" if recipe==12 else "制作"
	var action:="upgrade_%d"%recipe
	var title:String=arm+entry[2]
	var state:="材料齐全"
	var enabled:=true
	var emblem:="tools"
	if done:
		title="部件已满级" if vehicle else "本轮已"+arm
		state="图纸已保留"
		enabled=false
	elif absent:
		var first:String=absent[0]
		title="追踪"+I.title(first)
		action="source_"+first+"_primary"
		emblem="pin"
		state="缺少 %d 种材料"%absent.size() if absent.size()>1 else ("还缺 %d 个%s"%[material[first]-W.available(r,first),I.title(first)])
	elif not at_car:
		title="停车并回到车旁"
		enabled=false
	elif not vehicle and not survival and not weapon:
		action="tab_equip"
		title="前往背包装备轻弩"
		emblem="bow"
	sym("warn" if absent else "ok",808,526,17,R if absent else M)
	label(state,825,526,232,15,R if absent else M,0,true)
	sym("bike",1082,526,20,E)
	label("已在车旁" if at_car else ("室内只读" if a.inside() else "停车回车旁"),1098,526,78,14,E if at_car else G,2,true)
	button(action,Rect2(798,555,377,51),title,emblem,true,enabled)
	if key in r.blueprints and not done:chip("已知图纸",Rect2(1074,176,99,27),M)

func _sources()->void:
	var key:String=a.bike_material
	var locs:Array=a.source_sites(key)
	var total:=maxi(1,ceili(locs.size()/5.))
	var page:=clampi(a.source_page,0,total-1)
	icon(key,Rect2(798,97,70,68),Color.WHITE,true)
	label(I.title(key)+" · 已知来源",879,128,291,22,P,0,true)
	label("仅显示已发现且仍有材料的地点",800,191,369,15,E)
	var routes:Dictionary=a.field_state.known_routes(a)
	for i in 5:
		var j:=page*5+i
		if j>=locs.size():break
		var y:=236+55*i
		var id:String=locs[j]
		var route:Dictionary=routes.get(id,{})
		var info:String="路线待查" if route.is_empty() else (route.error if route.error else C.distance(route.km*1000))
		u.line(Vector2(798,y-24),Vector2(1175,y-24),L)
		label(r.world.nodes[id].name,802,y,135,15,P,0,true)
		label("附近" if a.at_place(id) else info,940,y,115,14,D)
		button("pin_"+id,Rect2(1058,y-19,117,38),"已标记" if r.pin==id else "标记地点","pin")
	if not locs:
		sym("compass",985,302,59,E)
		center("暂无已确认的来源",985,361,350,20,P,true)
		center("留意沿路物资箱，或到已发现的建筑搜索。",985,402,351,14,D)
	if total>1:
		u.button("sourcePrev",Rect2(813,485,73,39),"上一页","normal",page>0)
		center("%d / %d"%[page+1,total],983,505,90,15,P)
		u.button("sourceNext",Rect2(1081,485,83,39),"下一页","normal",page+1<total)
	button("sources_back",Rect2(798,555,377,51),"返回配方","return",true)
