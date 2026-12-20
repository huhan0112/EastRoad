extends "res://escape/book/kit.gd"
## The portrait, brass clock, belt and crossbow have one logical position and
## one data source in all three road modes and every searchable building.
const State=preload("res://escape/field/state.gd")
const Guard=preload("res://escape/guard/loadout.gd")
const Layout=preload("res://escape/clinic/layout.gd")
const Sight=preload("res://escape/clinic/sight.gd")
const Space=preload("res://escape/clinic/spatial.gd")
const Salvage=preload("res://escape/salvage.gd")
const PEN:=Color("392c1a")
const FADED:=Color("634b30")
const RUST:=Color("953921")
const LOW:=Color("ff795b")
const INSET:=Color("283f43")
var data:Dictionary
var occupied:Array=[]

func prepare(app,state:Dictionary)->void:
	bind(app)
	data=state
	# Reserve the actor, not the pointer. Moving onto the primary interaction
	# must never cause that same target to jump out from under the cursor.
	occupied=[Rect2(a.hero_pos()-Vector2(42,49),Vector2(84,98))] if data.inside else [Rect2(C.GROUND-Vector2(105,206),Vector2(210,210))]
	if not data.inside:
		for foe in r.foes:
			if foe.hp>0:occupied.append(Rect2(a.foe_pos(foe)-Vector2(59,37),Vector2(118,74)))
	if a.toast_time>0:occupied.append(Rect2(325,134,550,47))

func common()->void:
	_character()
	_watch()
	_belt()
	_weapon()
	if data.fog:brush("黑雾逼近   ·   立即撤离",Vector2(1068,111),244,LOW,15)
	if data.alarm:
		brush("车边有人   "+C.remain(r.vehicle.alarm-r.time),Vector2(1066,149 if data.fog else 111),253,LOW,15)
	if not r.protected and not data.low:
		var hint:=""
		if r.water<15:
			var slot:int=r.quick.find("water")
			hint="水分告急  ·  "+(("%d  喝水"%(slot+1) if slot>=0 else "B  喝水") if a.count("water") else "寻找饮水")
		elif r.food<15:hint="饥饿  ·  "+("B  吃干粮" if a.count("food") else "寻找食物")
		elif r.fatigue>=65:hint=C.FATIGUE[C.fatigue_stage(r.fatigue)]+"  ·  回车边休息"
		if hint!="":brush(hint,Vector2(158,122),283,G,14)

func brush(t:String,pos:Vector2,width:float,col:=P,n:=14,height:=30.0)->Rect2:
	var box:=Rect2(pos.x-width*.5,pos.y-height*.5,width,height)
	pic("hud_tag",box)
	center(t,pos.x,pos.y,width-27,n,col,true)
	occupied.append(box)
	return box

func float_label(t:String,anchor:Vector2,width:float,col:Color,n:=13,primary:=false,extra_height:=0)->Rect2:
	var size:=Vector2(width,27+extra_height)
	var box:Rect2
	var found:=false
	var shifts:=[0,-33,33,-66,66,-99] if primary else [0,-30,30]
	for y in shifts:
		var at:=Vector2(clampf(anchor.x,width/2+6,1194-width/2),clampf(anchor.y+y,116+size.y/2,561-size.y/2))
		box=Rect2((at-size*.5).round(),size)
		if not primary and box.grow(17).has_point(a.mouse):continue
		if not occupied.any(func(other):return other.intersects(box.grow(2))):
			found=true
			break
	if not found and not primary:return Rect2()
	pic("ward_base_marker",box)
	center(t,box.get_center().x,box.get_center().y-extra_height*.5,width-22,n,col,true)
	occupied.append(box)
	return box

func _parts(x:float,y:float,w:float,h:float,percent:float,col:Color,slant:=0.0)->void:
	var step:=w/10.0
	for j in 10:
		var p:=Vector2(x+j*step,y)
		var fill:=clampf(percent*10-j,0,1)
		for value in [1.0,fill]:
			if value<=0:continue
			var c:Color=col if value==fill else Color("34454b")
			var length:float=(step-1.6)*value
			u.c.draw_colored_polygon(PackedVector2Array([p+Vector2(slant,0),p+Vector2(slant+length,0),p+Vector2(length,h),p+Vector2(0,h)]),c)

func _character()->void:
	var red:bool=data.low or r.damage_flash>0
	var tired:bool=r.tired or r.fatigue>=65
	pic("hud_character_base",Rect2(0,0,355,100.5))
	var cp:=Vector2(59,51)
	portrait(cp,43,"hurt" if red else ("tired" if tired else "calm"))
	u.c.draw_arc(cp,45,0,TAU,72,LOW if red else (D if tired else G),3 if red else 1.6)
	if red:
		u.c.draw_arc(cp,40,0,TAU,64,Color(LOW,.56),1.8)
		u.glow(cp+Vector2(0,27),Vector2(70,28),Color(LOW,.36))
	elif a.clock-a.buckle_at<.16 and not u.reduced:u.c.draw_arc(cp,47,0,TAU,64,P,2.0)
	for row in 2:
		var value:float=r.hp if row==0 else r.sta
		var cap:float=maxf(1.0,r.max_hp if row==0 else r.max_sta)
		var col:=LOW if row==0 else (G if tired else M)
		var y:=22+row*24
		label("生命" if row==0 else "体力",116,y,31,13,P,0,true)
		_parts(152,y-5,140,10,clampf(value/cap,0,1),col,3)
		label(str(ceili(value)),293,y,31,15,col,2,true)
		if Rect2(112,y-10,217,21).has_point(a.mouse):brush("%s   %d / %d"%["生命" if row==0 else "体力",ceili(value),cap],Vector2(165,155),184,P,13)
	for i in 3:
		var xx:=114+i*69
		var val:float=[r.water,r.food,r.fatigue][i]
		var cc:Color=[Color("87d9ea"),G,Color("cab6de")][i]
		if (i!=2 and val<=15) or (i==2 and val>=65):cc=LOW
		label(["水分","饱食","疲劳"][i],xx,73,31,12,D,0,true)
		label(str(roundi(val)),xx+31,73,31,14,cc,0,true)
	if a._allowed("bag") and (r.took_bow or not r.bag.is_empty()) and u.hit("portrait_bag",Rect2(12,4,94,94)):
		u.c.draw_arc(cp,45,0,TAU,64,P,2.5)
	if r.protected:
		var rect:=brush("教学保护    ·    F1 跳过",Vector2(141,122),254,M,14)
		u.hit("skip",rect)

func _watch()->void:
	pic("hud_watch_base",Rect2(958,0,242,93.5))
	var center_pos:=Vector2(1004,43)
	var col:Color=LOW if data.fog else P
	for row in 3:
		if row==2 and u.reduced:continue
		var angle:float=data.time[row]
		var length:float=[18,28,31][row]
		var weight:float=[2.6,2,1][row]
		var vec:=Vector2.UP.rotated(angle)
		u.line(center_pos-vec*3,center_pos+vec*length,[P,G,LOW][row],weight)
	u.c.draw_circle(center_pos,3.2,G)
	u.c.draw_circle(center_pos,1.3,P)
	label(C.time_label(r.time),1055,22,80,21,P,0,true)
	label("黑雾"+a.atlas.phase(r.time)+("期" if not a.atlas.phase(r.time).ends_with("期") else ""),1055,46,136,13,col if data.fog else Color("d4bbdf"),0,true)
	label("%.2f km"%maxf(0,a.fog_dist()),1055,67,66,13,col if data.fog else D,0,true)
	label(C.remain(a.eta_here()),1126,67,61,13,col if data.fog else D,0,true)
	var over:bool=u.hit("pause",Rect2(1137,2,50,43))
	pic("hud_pause",Rect2(1154,17,13,15),Color(1.35,1.35,1.35) if over else Color.WHITE)
	if over:edge(Rect2(1144,7,33,32),G,6)

func _belt()->void:
	u.box(Rect2(0,620,354,20),Color("2b1a15"),Color("765036"),2)
	for i in 5:
		var id:String=r.quick[i]
		var quantity:int=a.count(id) if id else 0
		var usable:bool=quantity>0 and a._allowed("quick%d"%(i+1)) and r.sleep<=0
		var at:=Vector2(44+67*i,626)
		var base:=Rect2(at-Vector2(31,35),Vector2(62,71))
		var alert:bool=data.heal.get("slot",-1)==i
		var area:=base
		if alert and not u.reduced:area=area.expand(area.position-Vector2(0,9))
		var hover:bool=u.hit("quick%d"%(i+1),area)
		var selected:bool=a.last_quick==i and a.clock-a.quick_at<=0.32
		var lift:=9 if alert and not u.reduced else (3 if hover and not u.reduced else 0)
		var frame:=Rect2(base.position-Vector2(0,lift),base.size)
		var color:=G if alert else (M if selected or hover else D)
		pic("hud_pouch",frame,Color.WHITE if usable or id=="" else Color("87939c"))
		if hover or alert or selected:
			edge(frame.grow(-2),color,10,2.3)
		if alert:
			var top:=at-Vector2(0,39+lift)
			u.c.draw_colored_polygon(PackedVector2Array([top,top-Vector2(6,6),top+Vector2(6,-6)]),G)
		label(str(i+1),at.x-26,at.y-25-lift,14,12,G if id else D,0,true)
		if id!="":
			icon(id,Rect2(at.x-18,at.y-31-lift,38,38),Color.WHITE if quantity else Color("8f9c9ca5"),true)
			center("× %d"%quantity if quantity else "耗尽",at.x,at.y+22-lift,40,13,P if quantity else D,true)
		else:center("+",at.x,at.y-10-lift,31,20,Color("83918e"),true)
		if hover:
			var msg:String=I.title(id)+" · "+(I.desc(id) if quantity else "已耗尽，保留绑定") if id else "B 背包 · 选择补给后点数字格"
			brush(msg,Vector2(189,548),362,P,13)

func _weapon()->void:
	var info:Dictionary=data.arrow
	var bow:Dictionary=info.bow
	pic("hud_weapon_base",Rect2(862,579,338,96))
	if not info.armed:
		sym("hand",950,626,55,D)
		label("空手",1023,602,154,19,G,0,true)
		label("滚轮切回弩" if not r.equip.is_empty() else "B  查看背包",1023,633,164,15,M,0,true)
		if r.equip.is_empty() and a._allowed("bag"):u.hit("bow_bag",Rect2(1017,608,172,44))
		return
	equipped_bow(Rect2(885,589,132,78),bow,r.fits)
	if info.loan:
		for i in mini(4,r.guard.levels):
			u.line(Vector2(969+5*i,607),Vector2(973+5*i,615),G,2)
	var title:String=("轻弩" if bow.grade==0 else I.GRADES[bow.grade]+"轻弩")
	label(title,1024,600,79,17,G if bow.grade==0 else QUAL[bow.grade],0,true)
	label("滑轮弩机" if "fast" in r.fits else ("快机" if info.fast else "标准弩机"),1104,600,78,12,M if info.fast else D,2,true)
	var stock:String=("委托供箭  ∞" if info.loan else ("练习箭 " if info.practice else "备用 ")+info.reserve)
	if info.loading:
		label("拉弦中",1024,626,53,14,P,0,true)
		u.bar(Rect2(1080,622,101,6),info.progress,G)
		label(stock if info.loan else stock+"   ·   右键稳瞄",1024,650,161,13,M,0,true)
	else:
		label("已装 %d   /   "%info.loaded+stock,1024,625,160,14,P,0,true)
		var action:String="右键稳瞄    R 拉弦" if info.loaded else ("R  拉弦" if info.loan or a.reserve()>0 else "无箭 · 搜索补给")
		if info.loan:action="按住左键连射" if info.loaded else "R 拉弦  ·  按住连射"
		if not info.loaded and not info.loan and a.can_refill():action="E  补取练习箭"
		label(action,1024,650,160,13,M if info.loaded or info.loan else G,0,true)
		if not info.loaded and (a.reserve()>0 or info.loan) and a._allowed("reload"):
			u.hit("reload",Rect2(1019,637,170,35))

func emergency()->String:
	var h:Dictionary=data.heal
	if h.is_empty():return "无可用快捷药品 · 先脱离危险"
	return "%d   %s  +%d"%[h.slot+1,h.name,h.hp]

func keycap(id:String,key:String,caption:String,x:float,y:float,w:float,actionable:=true) -> void:
	if not actionable:return
	var active:bool=u.hit(id,Rect2(x-4,y-14,w,28))
	var ww:=maxf(21,roundf(u.measure(key,13,true)+10))
	pic("hud_keycap",Rect2(x,y-11,ww,22),Color(1.2,1.25,1.3) if active else Color.WHITE)
	center(key,x+ww*.5,y-1,ww-3,13,G,true)
	label(caption,x+ww+5,y-1,w-ww-9,13,M if active else P,0,true)

func interaction() -> void:
	if data.options.is_empty() or r.sleep>0 or not a._allowed("act"):return
	var choice:Array=data.options[0]
	var key:String=choice[0]
	var name:String=choice[1]
	var anchor:Vector2=a.hero_pos()-Vector2(0,104 if data.inside else 146)
	var progress:=0.0
	var action_id:="pick_"+key
	if data.inside:
		if key=="indoor":
			var info:Dictionary=data.room.detail
			anchor=info.at-Vector2(0,69)
			if info.type=="guard" and info.id in ["sealed","stay"]:action_id=""
			if r.guard.hold!="":progress=clampf(r.guard.duration/(2.0 if r.guard.hold=="aid" else 1.0),0,1)
			if info.type=="door" and name.begins_with("开门"):name+="    F 破门"
		elif key.begins_with("ground"):
			var item:Dictionary=r.ground[key.trim_prefix("ground").to_int()]
			anchor=a.hero_pos()+item.pos-data.room.body.pos-Vector2(0,72)
	else:
		if key=="foot" and not r.protected:name="下车探索"
		if key=="ride":name="骑上自行车"
		for pt in a._road_points():
			if pt.key==key:
				anchor.x=a.road_at(pt.d)
				anchor.y=minf(pt.get("rect",Rect2(0,300,0,0)).position.y-38,276)
				break
		if key.begins_with("ground"):
			var drop:Dictionary=r.ground[key.trim_prefix("ground").to_int()]
			anchor=Vector2(a.road_at(drop.d-r.foot),414)
	if not Rect2(-4,-32,1208,727).has_point(anchor):return
	var prefix:="E    " if action_id!="" and not "按住 E" in name else ""
	var text:=prefix+name
	var width:=clampf(u.measure(text,15,true)+46,131,372)
	var rect:=float_label(text,anchor,width,G,14,true,5 if progress>0 else 0)
	if action_id!="":u.hit(action_id,rect)
	if progress>0:u.bar(Rect2(rect.position.x+14,rect.end.y-5,rect.size.x-28,3),progress,M)
	if not data.inside:
		var v:=rect.get_center()+Vector2(0,19)
		u.c.draw_colored_polygon(PackedVector2Array([v,v-Vector2(5,5),v+Vector2(5,-5)]),G)
	# Only one main prompt. When another action overlaps, provide a small
	# switch beside it. The same ordered list is used by E, clicks and cycling.
	if data.options.size()>1 and not data.inside:
		var alt:=Rect2(rect.end.x+3,rect.position.y,58,rect.size.y)
		if alt.end.x>1192:alt.position.x=rect.position.x-61
		occupied.append(alt)
		var over:bool=u.hit("next_option",alt)
		pic("hud_tag",alt)
		center("Z  +%d"%(data.options.size()-1),alt.get_center().x,alt.get_center().y,46,13,P if over else M,true)

func dialogue(above:bool=false)->void:
	if r.lines.is_empty() or (r.protected and r.time<2.8):return
	var d:Dictionary=r.lines[0]
	var x:=368.0
	var y:=464.0 if above else 578.0
	if above and not data.inside:y=455
	var box:=Rect2(x,y,471,95)
	pic("ward_base_story",box)
	if d.npc:a.actors.portrait(u.c,Rect2(x+13,y+6,81,81),r.npc.look,d.mood)
	else:portrait(Vector2(x+56,y+48),39,d.mood)
	label(d.speaker,x+103,y+19,244,14,M,0,true)
	var lines:Array=u.lines_for(d.text,381,15)
	for i in 2:
		var j:int=d.page*2+i
		if j<lines.size():label(lines[j],x+103,y+47+i*25,346,15,P)
	if u.hit("next",Rect2(x+364,y+6,88,28)):edge(Rect2(x+364,y+6,88,28),M,5)
	center("继续  〉",x+407,y+19,83,13,D)
