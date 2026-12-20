extends "res://escape/field/common.gd"
## Paper and instruments are separate, reusable blank pieces. Navigate by
## the planned road edge rather than the avatar's current aim direction.

func draw_road(app,state:Dictionary)->void:
	prepare(app,state)
	common()
	_route()
	_dashboard()
	if data.low:brush("生命危急    ·    "+emergency(),Vector2(181,123),341,LOW,14)
	if r.vehicle.event=="lost" and r.mode=="foot":brush("车辆遇袭  ·  "+r.vehicle.loss,Vector2(1026,185),331,LOW,14)
	_goal()
	interaction()
	_caches()
	if not r.lines.is_empty():dialogue(true)

func _route()->void:
	var t:Dictionary=data.route
	pic("hud_folded_map",Rect2(392,0,420.5,94.5))
	if not t.east:
		# Turn only the inner compass rose. Never mirror the text or terrain.
		u.c.draw_texture_rect_region(tex("hud_folded_map"),Rect2(449,23.5,-45.5,45.5),Rect2(23,47,91,91))
	center("向东" if t.east else "向西",426,76,52,12,FADED,true)
	label(t.label,469,17,181,13,FADED,0,true)
	label(t.title,469,45,185,21,PEN,0,true)
	label(t.sub,469,72,186,13,RUST,0,true)
	if t.blocked:
		if r.map and a._allowed("map"):u.hit("route_map",Rect2(400,0,400,84))
		center("封路",726,43,116,24,RUST,true)
		return
	var lane:float=t.lane*6
	var east:bool=t.east
	var path:=PackedVector2Array([Vector2(667,62),Vector2(687,54),Vector2(705,57),Vector2(727,37+lane),Vector2(744,41+lane),Vector2(759,29),Vector2(782,31)])
	if not east:path.reverse()
	u.c.draw_polyline(path,Color("faecbe"),4.5)
	u.c.draw_polyline(path,Color("834935"),2.2)
	for j in range(1,path.size()-1):
		u.c.draw_circle(path[j],3.1,FADED)
		u.c.draw_circle(path[j],1.9,E)
	if t.target!="":pic("hud_map_pin",Rect2(path[-1]-Vector2(12,12),Vector2(24,24)))
	var f:float=clampf(t.progress,0,1)*float(path.size()-1)
	var i:=mini(path.size()-2,floori(f))
	var at:=path[i].lerp(path[i+1],f-i)
	var heading:=path[i].direction_to(path[i+1]).angle()
	u.c.draw_set_transform(at.round(),heading+0.22)
	pic("hud_map_rider",Rect2(-9.5,-10,19.5,20.5))
	u.c.draw_set_transform(Vector2.ZERO)
	if r.map and a._allowed("map"):
		if u.hit("route_map",Rect2(400,0,400,84)):edge(Rect2(406,4,386,75),RUST,7)

func _dashboard()->void:
	var v:Dictionary=data.cycle
	var at:=Vector2(600,611)
	pic("hud_dash_base",Rect2(346,574,508.5,101))
	pic("hud_speed_dial",Rect2(534,545,132.5,130))
	pic("hud_cycle_icon",Rect2(390,602,52.5,32))
	var color:=M if v.condition>.40 else (G if v.condition>.20 else LOW)
	if v.walk:
		label("车锁",451,615,34,12,D,0,true)
		label("已上锁" if v.lock else "未上锁",483,615,47,13,M if v.lock else G,2,true)
		_foot_dial(v,at)
	else:
		label("车况",451,613,34,12,D,0,true)
		label("%d%%"%ceili(v.condition*100),480,613,47,13,color,2,true)
		_parts(451,627,75,5,v.condition,color)
		_speed_dial(v,at)
	var can_open:bool=(r.took_bow or not r.bag.is_empty()) and a._allowed("bag")
	keycap("bag","B","背包",399,650,67,can_open)
	keycap("map","Tab","地图",471,650,71,r.map and a._allowed("map"))
	if not r.map and can_open and not r.protected:label("未取地图",473,650,61,12,D)
	if v.service:
		if u.hit("bike_service",Rect2(385,599,143,39)):edge(Rect2(383,599,146,39),M,6)
	if v.walk:
		if not data.options.is_empty() and a._allowed("act"):
			var action:String=data.options[0][0]
			var desc:String={"ride":"上车","west":"进入建筑","side":"进入建筑","sign":"取地图","npc":"交谈","look":"调查"}.get(action,"拾取物资" if action.begins_with("ground") else "搜索补给")
			if data.options[0][1].begins_with("入口冷却"):desc="入口冷却"
			keycap("act","E",desc,678,619,139)
		else:label("A / D    步行",679,619,129,14,P,0,true)
		keycap("sprint","Shift","疾跑" if not r.tired else "力竭",678,650,104,a._allowed("sprint") and not r.tired)
		if r.tired:label("力竭 · 恢复体力",679,650,129,12,G)
	elif v.stop:
		if r.dur>0:keycap(a.ride_forward_action(),v.forward,"起步",677,619,72,a._allowed(a.ride_forward_action()))
		else:label("车已损坏",676,619,70,13,LOW,0,true)
		var can_walk:bool=data.options.any(func(op):return op[0]=="foot")
		if can_walk and a._allowed("act"):keycap("pick_foot","E" if data.options[0][0]=="foot" else "↗","下车",752,619,73)
		keycap("bike","V","维修" if r.dur<=0 else "载具",677,650,72,v.service)
		keycap("turn","Q","掉头",752,650,72,v.turn)
	else:
		keycap(a.ride_forward_action(),v.forward,"冲刺" if not r.tired else "力竭",677,619,72,a._allowed(a.ride_forward_action()))
		keycap(a.ride_brake_action(),v.brake,"刹车",752,619,72,a._allowed(a.ride_brake_action()))
		var hint:="滚轮切换空手" if a.equipped() else ("滚轮切回轻弩" if r.equip else "沿公路前进")
		if r.tired:hint="松开 %s 恢复体力"%v.forward
		label(hint,677,650,137,13,G if r.tired else D)

func _speed_dial(v:Dictionary,at:Vector2)->void:
	var cap:int=v.scale
	for n in range(0,cap+1,10):
		var vec:=Vector2.from_angle(State.dial_angle(n,cap))
		var p:=at+vec*39.5
		center(str(n),p.x,p.y,21,9,D,true)
	var angle:float=v.angle
	var tip:=at+Vector2.from_angle(angle)*54
	u.c.draw_set_transform(tip,angle+PI*.5)
	pic("hud_speed_pointer",Rect2(-5,0,10,14))
	u.c.draw_set_transform(Vector2.ZERO)
	center(str(roundi(v.speed)),at.x,at.y-2,69,31,P,true)
	center("km/h",at.x,at.y+23,56,12,G,true)
	for j in 3:
		var x:=at.x-13+j*9
		u.line(Vector2(x,650),Vector2(x+5,644),M if r.sprinting and r.speed>a.cruise_speed() else L,3)

func _foot_dial(v:Dictionary,at:Vector2)->void:
	if v.near:
		pic("hud_cycle_icon",Rect2(576,584,48,29))
		center("车旁",600,632,80,18,M,true)
	else:
		var toward:float=v.direction
		u.c.draw_set_transform(at-Vector2(0,8),0.0,Vector2(-toward,1))
		pic("hud_walk_arrow",Rect2(-33,-14,66,29))
		u.c.draw_set_transform(Vector2.ZERO)
		center(C.distance(v.distance),600,631,77,18,P,true)

func _goal()->void:
	var teaching:bool=r.protected
	var step:String=r.step
	if not teaching and step not in ["repair","rack","scope","map","npc","door","east"] and not a.at_horizon() and a.low_hint=="" and r.dur>0 and r.pin=="":return
	if not teaching and (data.low or r.water<15 or r.food<15 or r.fatigue>=65):return
	var goal:Array=a.goal()
	if goal[1]=="" or (not teaching and not data.options.is_empty() and goal[0]=="E"):return
	var w:=clampf(u.measure(goal[1],15,true)+47,199,504)
	var x:=w/2+15 if not teaching else 600.0
	var y:=124.0
	if a.toast_time>0 and teaching:y=113.0
	brush(goal[1],Vector2(x,y),w,G if teaching else P,15,35)

func _caches()->void:
	var hour:=C.hour(r.time)
	var night:=hour>=19.0 or hour<=5.5
	var reach:int=W.light(r)
	var focus:String=data.options[0][0] if not data.options.is_empty() else ""
	for pt in a._road_points():
		if pt.key==focus or (r.protected and pt.key not in ["crash","wagon"]):continue
		var point:Vector2=Vector2(a.road_at(pt.d),276)
		if pt.has("rect"):point=Vector2(pt.rect.get_center().x,pt.rect.position.y-12)
		if not Rect2(9,117,1182,410).has_point(point):continue
		if pt.key=="npc":
			float_label(r.npc.name,point,99,M,13)
			continue
		var box:Dictionary=r.boxes.get(pt.key,{})
		if not box.is_empty():
			if not box.items.is_empty():
				var tint:Color=Salvage.TINT[box.get("tier",0)]
				var ahead:float=(pt.d+r.foot)*r.world.dir
				if night and not r.protected and not box.done:
					var lit:=ahead>=0 and ahead<=reach
					if not lit and absf(pt.d)>12:continue
					if lit:u.glow(point,Vector2(36,24),Color("ffcf6677"))
				var diamond:=PackedVector2Array([Vector2(0,-6),Vector2(6,0),Vector2(0,6),Vector2(-6,0)])
				u.c.draw_set_transform(point.round())
				u.c.draw_colored_polygon(diamond,INK)
				u.c.draw_set_transform(point.round(),0,Vector2(.64,.64))
				u.c.draw_colored_polygon(diamond,tint)
				u.c.draw_set_transform(Vector2.ZERO)
				if box.spent>0 and not box.done:u.bar(Rect2(point.x-18,point.y+8,36,3),box.spent/maxf(.1,box.seconds*O.search_time(r)),M)
			continue
		var txt:String={"west":"西门","side":"侧门","look":"观测镜","sign":"区域路牌","crash":"轻弩与箭"}.get(pt.key,"")
		if txt!="":
			if pt.key in ["west","side"] and a.cooldown(pt.site)>0:txt+=" · 冷却"
			float_label(txt,point,maxf(67.0,u.measure(txt,12)+29),M,12)
	if r.mode=="foot" and not a.near_bike():
		var at:=Vector2(a.road_at(-r.foot),502)
		if at.x>60 and at.x<1140:float_label("自行车  "+C.distance(r.foot),at,127,M,12)
