extends "res://escape/actions.gd"
var beast:=preload("res://beasts/beasts.gd").new()

func _shadow(pt:Vector2,rx:float,ry:float) -> void:
	u.glow(pt,Vector2(rx*3.2,ry*3.8),Color("080b14dc"))
	for i in 3:
		var sx:=rx*(1.0-i*0.24)
		var sy:=ry*(0.48+i*0.28)
		u.box(Rect2(pt.x-sx,pt.y-sy,sx*2,sy*2),Color("0c101935"))

func road_at(m:float) -> float: return C.GROUND.x+C.PPM*m

func road_view() -> void:
	var t:float=r.time
	var w:Dictionary=r.world
	var scroll:float=(atlas.east(w)*1000+r.foot)*C.PPM
	var h:=C.hour(t)
	var dusk:=clampf(1.0-absf(h-17.6)/2.1,0,1)
	var night:=smoothstep(18.0,20.4,h) if h>12 else 1.0-smoothstep(4.65,7.0,h)
	var sunlit:=Color.WHITE.lerp(Color("b7abbc"),night*0.68)
	var offset:=roundf(-46.0-41*sin(scroll*0.00028))
	var skyrect:=Rect2(offset,-57,1300,562)
	u.pic("valley",skyrect)
	if dusk>0: u.pic("highway",skyrect,Color(1,1,1,dusk))
	if night>0: u.pic("woods",skyrect,Color(1,1,1,night))
	var foggy:=clampf(1.0-fog_dist()/1.75,0.0,1)
	for i in 5:
		var xpos:=fposmod(i*257-9*t-scroll*0.04,1520.0)-110
		u.glow(Vector2(xpos,307+32*sin(i*6.5+t*0.14)),Vector2(425,125),Color(0.86,0.7,0.63,0.10+foggy*0.08))
	# Silhouetted pylons are behind the highway barrier. Their parallax is independent of gameplay distance.
	var px:=roundf(fposmod(159.0-scroll*0.225,1340)-70)
	u.pic("pole",Rect2(px-112,131,238,262),Color("332835c5"))
	for x in [px-75,px+74]:
		for j in 2:
			var a:=Vector2(x,184+j*24)
			for q in 20:
				var b:=Vector2(x+(q+1.0)*69.0,184+j*24+sin((q+1)*PI/20.0)*72)
				u.line(a,b,Color("2b2332b5"),1.6)
				a=b
	var base:=Color("ce9f91").lerp(Color("637ca0"),night)
	var tile:=1131
	for i in 3:
		var x:=roundf(-fposmod(scroll,tile*2)+tile*i)
		for j in 2:
			var rx:=x+tile*2*j
			if rx+tile<0 or rx>1200 or (j==1 and i==0): continue
			var dest:=Rect2(rx,365,-tile if i%2 else tile,249)
			draw_texture_rect_region(u.art.asphalt,dest,Rect2(6,4,1524,330),base)
	u.box(Rect2(0,611,1200,64),Color("161b24"))
	for i in 18:
		var sy:=534+i*8
		u.box(Rect2(0,sy,1200,8),Color(0.038,0.067,0.093,clampf(i*0.052,0.01,0.92)))
	if at_horizon() or ("horizon" in w.edge and absf(point_m("horizon"))<95): _exit_gate()
	for item in _world_objects():
		_facade(item,sunlit,night)
	var points:=_road_points()
	for point in points:
		if point.has("sprite"):
			var frame:Rect2=point.rect
			if frame.end.x<0 or frame.position.x>1200: continue
			_shadow(Vector2(frame.get_center().x,frame.end.y),frame.size.x*0.49,6)
			var empty:bool=r.boxes[point.key].items.is_empty()
			u.pic(point.sprite,frame,sunlit.lerp(Color("666c73"),0.66 if empty else 0.04))
	if not r.npc.gone and absf(person_m())<53:
		var pos:=Vector2(road_at(person_m()),449)
		_shadow(pos,25,4)
		actors.paint(self,pos,r.npc.look,{"mode":"stand","facing":-1,"t":t,"scale":0.9})
	if night>0.05:
		var origin:Vector2=Vector2(road_at(-r.foot) if r.mode=="foot" else C.GROUND.x,C.GROUND.y-88-(19 if r.mode=="foot" else 0))
		var reach:float=preload("res://escape/workshop.gd").light(r)*C.PPM
		var face_lamp:float=w.dir
		if reach>0:
			var lamp:=origin+Vector2(face_lamp*64,0)
			var far:=origin+Vector2(face_lamp*reach,19)
			var lit:=Color(1.0,0.82,0.37,.25*night)
			draw_polygon(PackedVector2Array([lamp-Vector2(0,6),lamp+Vector2(0,6),far+Vector2(0,81),far-Vector2(0,91)]),PackedColorArray([lit,lit,Color(lit,0),Color(lit,0)]))
			u.glow(lamp.lerp(far,.74),Vector2(reach*1.28,209),Color(1.0,0.78,0.33,night*.21))
		else:
			u.glow(origin+Vector2(face_lamp*126,49),Vector2(539,193),Color(1.0,0.82,0.43,night*0.13))
	for obj in r.ground:
		if obj.get("indoor",false): continue
		var p0:=Vector2(road_at(obj.d-r.foot),483)
		if absf(p0.x-600)>680: continue
		u.glow(p0,Vector2(150,91),Color("ffd379bd"))
		u.icon(obj.items[0].kind,Rect2(p0-Vector2(22,23),Vector2(44,44)))
		u.mark(Rect2(p0-Vector2(22,23),Vector2(44,44)))
	for f in r.foes:
		if f.kind==0: _foe_view(f)
	# Bike and pedestrian share exactly one saved position; the parked bike stays behind.
	var ground:=C.GROUND
	if r.mode=="foot":
		var pt:=Vector2(road_at(-r.foot),C.GROUND.y-19)
		_shadow(pt,100,9)
		actors.paint(self,pt,r.look,{"mode":"park","facing":w.dir,"rack":r.rack,"cargo":not r.cargo.is_empty(),"t":t,"fits":r.fits,"worn":r.worn})
	_shadow(ground,91 if r.mode=="ride" else 26,9)
	var far_aim:=mouse-hero_pos()
	if layer!="" or paused: far_aim=Vector2(w.dir,0)
	var reload_ratio:float=1.0-r.reload/maxf(r.load_dur,0.01) if r.reload>0 else -1.0
	var walking:bool=r.mode=="foot" and move_vec().x!=0
	var face:float=w.dir if r.mode=="ride" else (signf(move_vec().x) if walking else (1 if mouse.x>ground.x else -1))
	var lean:=Vector2(0,0)
	if r.dodge>0: lean=Vector2(9.0*face,11)*sin(r.dodge/0.34*PI)
	if r.mode=="ride" and r.speed>1 and not s.reduced:
		var speed_ratio:float=clampf(r.speed/maxf(1.0,sprint_speed()),0.0,1.0)
		for i in 13:
			var q:=fposmod(t*1.25+i*0.171,1.0)
			u.box(Rect2(ground.x-w.dir*(63+q*(r.speed*6+33+sin(i*37)*43)),ground.y-sin(q*PI)*(9+i%6*4),3+i%5,2+i%3),Color(0.96,0.71,0.42,(1.0-q)*(0.24+speed_ratio*0.24)))
	# Feed the same gameplay phase into the figure so a sprint changes stride and
	# the rider's wheel motion remains coherent with the road streaks.
	var actor_mode:String="ride" if r.mode=="ride" else ("walk" if walking else "stand")
	actors.paint(self,ground+lean,r.look,{"mode":actor_mode,"t":t,"phase":r.pedal,"wheel_phase":r.pedal*2.6,"walk_phase":r.walk_phase,"sprint":r.sprinting,"brake":r.braking,"speed":r.speed,"rack":r.rack,"cargo":not r.cargo.is_empty(),"armed":equipped(),"bow":Inv.weapon(r),"loaded":arrow_loaded()>0,"reload":reload_ratio,"aim":far_aim.normalized(),"moving":walking or r.speed>0,"recoil":r.recoil/0.22,"facing":face,"worn":r.worn,"fits":r.fits})
	for f in r.foes:
		if f.kind==1: _foe_view(f)
	if foggy>0.05:
		draw_texture_rect(u.smooth,Rect2(0,0,265+foggy*453,675),false,Color(0.055,0.075,0.14,foggy*0.88))
		for i in 8:
			var q:=sin(i*5.1623+t*0.8)
			u.glow(Vector2((q+1)*50*foggy,135+i*42),Vector2(422,213),Color(0.07,0.047,0.16,0.18*foggy))
	if not s.reduced:
		for i in 12:
			var x:=fposmod(68.12*i-scroll*0.54-38*t,1200)
			var y:=332.0+73*sin(i*2.74+t*0.75)
			u.box(Rect2(x,y,2+i%3,1+i%2),Color(1,0.81,0.5,0.12+0.07*sin(i*12+t)))

func _exit_gate() -> void:
	var d:=point_m("horizon")+C.GATE_METERS
	if not is_finite(d) or absf(d)>85: return
	var x:=roundf(road_at(d))
	var rect:=Rect2(x-376,163,752,258)
	u.pic("crossing",rect)
	var power:=0.88 if s.reduced else 0.84+sin(r.time*2.4)*0.16
	for dx in [-243,308]:
		u.glow(Vector2(x+dx,278),Vector2(97,107),Color(1,0.55,0.18,power))
		u.glow(Vector2(x+dx,405),Vector2(157,37),Color(1,0.59,0.18,power*0.30))
	for dx in [-117,111]:
		u.glow(Vector2(x+dx,250),Vector2(156,134),Color(1,0.78,0.35,power*0.56))
	u.txt("第一章出口     →",x-213,193,25,Color("fff1b9"),414,1,true)
	u.glow(Vector2(x,217),Vector2(412,66),Color(1,0.81,0.34,0.20))
	var sx:=roundf(road_at(d-17.0))
	if sx> -99 and sx<1299:
		u.box(Rect2(sx-4,276,8,135),Color("273139"))
		u.cut(Rect2(sx-91,254,182,49),Color("183b43"),U.PAPER,6)
		u.txt("出口    17 m   →",sx-83,266,17,U.PAPER,166,1,true)
		u.glow(Vector2(sx,254),Vector2(199,86),Color("ffdd8166"))

func _facade(item:Array,sunlit:Color,night:float) -> void:
	var site:String=item[0]
	var rect:=Sites.rect(site,item[1])
	if rect.end.x < -6 or rect.position.x>1206: return
	var x:=rect.get_center().x
	_shadow(Vector2(x,rect.end.y),rect.size.x*0.46,10)
	var tone:=sunlit.lerp(Color("dfb49e"),0.10)
	if site in ["short","horizon"]:
		var crop:=Rect2(0,54,299,134) if site=="short" else Rect2(0,64,428,157)
		draw_texture_rect_region(u.art[item[2]],rect,crop,tone)
	else: u.pic(item[2],rect,tone)
	if site in Sites.BUILDINGS:
		var lamp:=Vector2(x+Sites.offset(site,"west")*C.PPM,rect.end.y-109)
		u.glow(lamp,Vector2(165,163),Color(1,0.74,0.37,0.15+0.32*night))
		u.box(Rect2(lamp-Vector2(9,2),Vector2(18,4)),Color("ffe1a2"))

func _foe_view(f:Dictionary) -> void:
	var pos:=foe_pos(f)
	var t:float=r.time
	var opacity:=clampf(1.0-maxf(0.0,f.dead-0.16)/0.16,0.0,1.0)
	var sign_dir:int=r.world.dir
	var state:="run"
	var phase:=fposmod(f.clock*2.27,1.0)
	if f.dead>=0: state="dead";phase=clampf(f.dead/0.65,0.0,1.0)
	elif f.hurt>0: state="hurt";phase=1.0-f.hurt/0.29
	elif f.wind>0: state="windup";phase=1.0-f.wind/0.64
	elif f.strike>0: state="strike";phase=1.0-f.strike/0.56
	if f.kind==0:
		var feet:=pos+Vector2(0,38)
		_shadow(Vector2(pos.x,feet.y+1),69,8)
		draw_set_transform(feet.round(),0,Vector2(sign_dir*1.11,1.11))
		beast.paint(self,0,Vector2.ZERO,state,phase,0.0 if s.reduced else clampf((f.hurt-0.19)*6,0.0,0.65),opacity)
		draw_set_transform(Vector2.ZERO)
	else:
		_shadow(Vector2(pos.x,479),49,6)
		var sheet:Texture2D=u.art.stride_crow if state=="run" else u.art.crow
		var frame:int=int(fposmod(f.clock*18,6)) if state=="run" else ({"windup":2,"strike":3,"hurt":4,"dead":5}.get(state,0))
		var cell:=sheet.get_size()/Vector2(3,2)
		draw_set_transform(pos.round()+Vector2(0,180*maxf(f.dead,0)),0,Vector2(sign_dir,1))
		draw_texture_rect_region(sheet,Rect2(-80,-63,160,114),Rect2(Vector2(frame%3,frame/3)*cell,cell),Color(1,1,1,opacity))
		draw_set_transform(Vector2.ZERO)
	if f.hp>0 and Rect2(0,92,1200,484).has_point(pos):
		u.bar(Rect2(pos.x-32,pos.y-77,64,5),f.hp/C.FOE_HP[f.kind],U.RED)
		if f.wind>0:
			u.cut(Rect2(pos.x-41,pos.y-115,82,27),Color("8d3129ef"))
			u.txt("!  俯冲" if f.kind else "!  扑咬",pos.x-36,pos.y-111,14,U.PAPER,72,1,true)
		if equipped() and (mouse-pos).length()<110 and layer=="":
			var head:=pos+Vector2((27 if f.kind else 42)*sign_dir,-3 if f.kind else -10)
			draw_arc(head,10,0,TAU,20,U.GOLD,1.5)

func draw_feedback() -> void:
	if r.damage_flash>0:
		var alpha:float=r.damage_flash*(0.32 if s.reduced else 0.68)
		draw_texture_rect(u.smooth,Rect2(0,0,223,675),false,Color(1,0.11,0.05,alpha))
		draw_texture_rect(u.smooth,Rect2(978,0,-222,675),false,Color(1,0.11,0.05,alpha))
	if not last_shot.is_empty() and not inside():
		var a:Vector2=last_shot.from
		var b:Vector2=last_shot.to
		var q:=clampf((r.time-last_shot.t)/0.115,0,1)
		var tip:=a.lerp(b,q)
		var dir:=a.direction_to(b)
		u.line(a+dir*12,tip,Color(1,0.9,0.64,0.54*(1-q)),2.0)
		if q<1.0:
			u.line(tip-dir*37,tip,Color("2a2022"),4)
			u.line(tip-dir*37,tip,Color("ffe3a0"),2)
		if last_shot.hit and q>0.5:
			for i in 7:
				var ray:=Vector2.RIGHT.rotated(i*0.9)
				u.line(b+ray*4,b+ray*(10+8*sin(i*44)),U.GOLD,2)
	for msg in battle_text:
		var at:Vector2=msg.pos-Vector2(0,30*(1-msg.time))
		u.txt(msg.text,at.x+1,at.y+2,17,U.INK,120,0,true)
		u.txt(msg.text,at.x,at.y,17,msg.col,120,0,true)

func crosshair() -> void:
	if not equipped() or layer!="" or paused or u.hand or confirm!="" or teaching_stop(): return
	var color:=U.MINT if arrow_loaded() else U.GOLD
	var gap:=6+mouse.distance_to(hero_pos())*tan(Inv.spread(r,"steady" in held,mouse.distance_to(hero_pos())))
	for i in 4:
		var dir:=Vector2.RIGHT.rotated(i*PI/2)
		u.line(mouse+dir*gap,mouse+dir*(gap+10),Color("14222c"),4)
		u.line(mouse+dir*gap,mouse+dir*(gap+9),color,1.8)
	draw_circle(mouse,2.4,U.INK)
	draw_circle(mouse,1.3,color)
	if r.reload>0 and r.load_dur>0:
		draw_arc(mouse,gap+14,-PI/2,-PI/2+TAU*clampf(1-r.reload/r.load_dur,0.0,1.0),28,U.GOLD,2)
