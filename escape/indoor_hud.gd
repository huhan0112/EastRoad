extends "res://escape/road_hud.gd"
## Only the notebook, exits and centre strip change when crossing a doorway.
const Hall=preload("res://escape/clinic/halls.gd")

func draw_inside(app,state:Dictionary)->void:
	prepare(app,state)
	common()
	var b:Dictionary=data.room.body
	var g:Dictionary=r.guard
	var offset:=Layout.offset(b.pos)
	if data.room.mission:
		var gate:Vector2=offset+g.anchors.ward
		occupied.append(Rect2(gate-Vector2(76,48),Vector2(152,46)))
		var nav:Space=a.clinic._geometry(b.levels[0])
		for m in g.enemies:
			if Sight.visible(b,nav,m.pos):occupied.append(Rect2(m.pos+offset-Vector2(36,49),Vector2(72,83)))
		if g.carrying:occupied.append(Rect2(Guard.FROM.lerp(Guard.SAFE,smoothstep(0,1,g.trip))+offset-Vector2(120,54),Vector2(240,93)))
	_objective(b,g,offset)
	interaction()
	_exit(b)
	_markers(b,offset)
	_status(b,g)
	if b.sound_time>0 and not data.room.mission and not data.low:
		brush("附近传来异响",Vector2(128,149),203,G,13)
	if r.first and not a.has("floor_one") and r.step in ["explore","drawer"] and not data.low:
		brush("WASD 移动   ·   E 搜索一处容器",Vector2(187,520),311,G,13)

func _objective(b:Dictionary,g:Dictionary,offset:Vector2)->void:
	var room:Dictionary=data.room
	pic("ward_task_paper",Rect2(398,-3,404,99))
	label(room.heading,451,18,228,13,FADED,0,true)
	var stamp:="已搜  %d / %d"%[room.tally.x,room.tally.y]
	var title:String=room.title
	var footer:String=room.vehicle+"     ·     返车约  "+room.eta
	var title_w:=248.0
	if room.mission:
		var extra:bool=g.wave==4
		stamp=("加守   /   冷藏箱" if extra else "第  %d / 3  波"%g.wave)
		title_w=213.0
		if extra:title="守住冷藏药箱"
		elif g.phase=="break":title="整备   ·   %d 秒后开波"%ceili(g.time)
		elif g.phase=="aid":title="救起护工小林"
		elif g.phase=="settle":title="三副担架已送达"
		elif g.sent==3:title="清理剩余威胁"
		var status:="剩余威胁   %d"%[g.queue.size()+g.enemies.size()]
		if g.carrying:status="第 %d 副转移中   ·   余 %d"%[g.sent+1,g.queue.size()+g.enemies.size()]
		elif g.phase=="break":status="间歇  +2 工料 · 靠近小林整备"
		elif g.phase=="aid":status="靠近按住 E   ·   %d 秒"%ceili(g.down)
		elif g.phase=="settle":status="基础报酬已入箱"
		elif not g.queue.is_empty() and g.queue[0].at>g.time+3:
			status+="    下批 %ds"%ceili(g.queue[0].at-g.time)
		footer="已转移  %d / 3     ·     "%g.sent+status
		var gate:Vector2=g.anchors.ward+offset
		if not Rect2(78,152,1044,411).has_point(gate):
			var dir:Vector2=gate-a.hero_pos()
			var arrow:="←" if dir.x<0 else "→"
			if absf(dir.y)>absf(dir.x):arrow="↑" if dir.y<0 else "↓"
			label(arrow+" 门  %d%%"%ceili(g.core/1.5),666,44,107,14,RUST if g.core<60 else PEN,1,true)
		else:_transfer_icons(g)
	else:
		if room.eligible and g.phase=="prep":footer="建议布防 30 秒  ·  已过 %d 秒   ·   工料 %d"%[int(g.elapsed),g.scrap]
		_stamp(Vector2(754,51),r.site=="clinic")
	label(stamp,664,18,111,13,RUST,2,true)
	label(title,451,43,title_w,21,PEN,0,true)
	label(footer,451,68,326 if room.mission else 270,13,RUST if data.alarm or r.vehicle.event=="lost" else FADED,0,true)

func _stamp(at:Vector2,clinic:bool)->void:
	var color:=Color("a94732")
	u.c.draw_arc(at,21,0,TAU,32,color,1.6)
	u.c.draw_arc(at,17,0,TAU,32,color,1.1)
	if clinic:
		u.box(Rect2(at.x-4,at.y-12,8,24),color)
		u.box(Rect2(at.x-12,at.y-4,24,8),color)
	else:sym("store",at.x,at.y,22,color)

func _transfer_icons(g:Dictionary)->void:
	for i in 3:
		var x:=677+34*i
		var done:bool=i<g.sent
		var work:bool=g.carrying and g.sent==i
		u.box(Rect2(x,38,27,14),Color("3d7160") if done else (Color("f4ba6a") if work else Color("d4c294")),FADED,1.5)
		u.box(Rect2(x-3,50,33,2),FADED)
		for dx in [3,23]:u.box(Rect2(x+dx,52,3,4),FADED)
		if done:
			u.line(Vector2(x+6,44),Vector2(x+12,49),P,2)
			u.line(Vector2(x+12,49),Vector2(x+21,39),P,2)
		if work:center("〉",x+15,44,21,13,PEN,true)

func _exit(b:Dictionary)->void:
	var back:Dictionary=data.room.back
	if back.is_empty() or data.room.detail.get("type") in ["stairs","exit"] or data.room.detail.get("id","").begins_with("leave_"):return
	var dir:Vector2=b.pos.direction_to(back.pt)
	var dx:=absf(dir.x)
	var horizontal:bool=dx>.75 or b.floor==1
	var pos:=Vector2(67 if dir.x<0 else 1133,clampf(a.hero_pos().y+dir.y*154,178,510))
	if not horizontal:pos=Vector2(clampf(a.hero_pos().x+dir.x*200,100,1100),133 if dir.y<0 else 533)
	var busy:bool=data.room.mission
	var msg:String=back.name+("撤退" if busy else "  "+C.distance(back.meters))
	var offset:=Vector2(-44,0) if dir.x<0 else Vector2(44,0)
	if not horizontal:offset=Vector2(-44,0)
	var box:=Rect2(pos-Vector2(68,14),Vector2(136,28))
	pic("ward_base_marker",box)
	center(msg,pos.x-signf(offset.x)*10,pos.y,90,13,M,true)
	var at:=pos+offset
	var n:=dir.orthogonal()
	u.c.draw_colored_polygon(PackedVector2Array([at+dir*9,at-dir*6+n*7,at-dir*3,at-dir*6-n*7]),M)
	occupied.append(box)

func _markers(b:Dictionary,off:Vector2)->void:
	var f:Dictionary=b.levels[b.floor-1]
	var nav:Space=a.current_room()._geometry(f)
	var chosen:String=data.room.detail.get("id","")
	for trap in f.traps:
		var center_pt:Vector2=trap.rect.get_center()
		if trap.armed and trap.id!=chosen and Sight.visible(b,nav,center_pt):float_label("！绊线",center_pt+off-Vector2(0,73),91,LOW)
	if chosen!="stairs" and Sight.visible(b,nav,b.stairs):
		var stair:Vector2=b.stairs+off
		if Rect2(48,112,1104,451).has_point(stair):float_label("上楼  2F" if b.floor==1 else "下楼  1F",stair-Vector2(0,69),101,M)
	for d in f.doors:
		if d.id==chosen or not Sight.visible(b,nav,Space.nearest(d.rect,b.pos)):continue
		var pt:Vector2=d.rect.get_center()
		if b.pos.distance_to(pt)>430 or not Rect2(26,110,1148,455).has_point(pt+off):continue
		var name:String=d.get("label",Layout.DOOR_NAMES.get(d.id,"门"))
		if data.room.mission:
			if d.id=="ward":continue
			if d.id=="store_e" and r.guard.wave<2:continue
			name="A 口" if d.id=="store_w" else "B 口"
		elif d.id=="ward" and data.room.eligible and not r.guard.begun:continue
		float_label(name,pt+off-Vector2(0,57 if d.rect.size.y>24 else 36),maxf(82,u.measure(name,13)+30),D if d.open else G,12)
	for box in f.boxes:
		if chosen==box.id or box.get("empty",false):continue
		var pt:Vector2=box.rect.get_center()
		if not Sight.visible(b,nav,pt) or not Rect2(2,93,1196,477).has_point(pt+off):continue
		var state:int=box.get("state",0)
		var name:String=box.title if state==0 else Salvage.STATES[state]+" · "+box.title
		var anchor:Vector2=pt+off-Vector2(0,74 if box.style==3 else 57)
		if anchor.y<115:anchor.y=pt.y+off.y+47
		float_label(name,anchor,clampf(u.measure(name,13)+36,88,193),Salvage.TINT[box.get("tier",0)],12)

func _status(b:Dictionary,g:Dictionary)->void:
	var bust:=false
	var line:=""
	var at_gate:bool=data.room.detail.get("id","").begins_with("leave_")
	if data.room.eligible and not g.begun and g.visit=="" and a.guard.close_to(a,Guard.LIN,175):
		bust=true
		line="还有三副担架要转移。能帮我守一下门吗？"
	elif data.room.mission:
		if g.down>0:line="护工倒地  ·  %d 秒内靠近，按住 E 救援"%ceili(g.down)
		elif g.warn_left>0:line=g.warn
		elif g.phase=="break":line="间歇整备  ·  靠近小林维修或换防"
		elif g.phase=="wave" and g.carrying:line="同伴正在搬运，守住留观区门。"
		bust=g.medic>0 and g.wave<4 and not g.carrying and g.phase!="settle" and g.down<=0
	if data.low:
		pic("ward_base_story",Rect2(391,591,416,84))
		var at:=Vector2(456,633)
		u.c.draw_circle(at,24,Color("a6432d"))
		u.box(Rect2(at.x-5,at.y-15,10,30),P)
		u.box(Rect2(at.x-15,at.y-5,30,10),P)
		label("生命危急",498,616,244,18,LOW,0,true)
		var route:Dictionary=data.room.back
		var direction:String=("   ·   "+route.name+("可撤退" if data.room.mission else "可撤离")) if route else ""
		label(emergency()+direction,498,647,288,14,P,0,true)
		if line!="" and not at_gate:
			brush(line,Vector2(602,534),391,G,14)
		if not r.lines.is_empty() and not data.room.mission:dialogue(true)
		return
	if not r.lines.is_empty() and not data.room.mission:
		dialogue()
		return
	if line!="":
		pic("ward_base_story",Rect2(373,582,454,93))
		if bust:pic("ward_aide_portrait",Rect2(381,566,110,110))
		else:sym("warn",437,629,41,G)
		label("小林   /   护工" if bust else "留观区   /   守卫",489,607,312,14,M,0,true)
		label(line,489,640,313,15,P,0,true)
	elif g.summary>0 and Guard.here(r):
		pic("ward_base_story",Rect2(378,590,450,85))
		center(g.outcome+"  ·  已转移 %d / 3 副担架"%g.sent,603,615,410,17,G,true)
		center("本人  %d   ·   弩塔  %d   ·   陷阱  %d   ·   同伴  %d"%[g.by.self,g.by.bow,g.by.trap,g.by.aide],603,646,401,14,P)
	else:
		pic("ward_base_story",Rect2(374,599,450,74))
		var status:String=Hall.NAMES[r.site]+"    /    个人战力 %d    ·    受击减伤 %d%%"%[I.power(r),O.points(r,O.DAMAGE_REDUCTION)]
		center(status,600,620,407,15,P,true)
		if u.hit("bag",Rect2(438,632,89,33)):edge(Rect2(438,632,89,33),G,5)
		if u.hit("map",Rect2(527,632,97,33)):edge(Rect2(527,632,97,33),G,5)
		label("B   背包",449,646,69,13,M,1,true)
		label("Tab  楼层",532,646,87,13,M,1,true)
		label("滚轮  切换武器",631,646,125,13,M,1,true)
	if data.room.mission and not r.lines.is_empty():dialogue(true)
