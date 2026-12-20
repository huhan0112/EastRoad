extends "res://escape/book/kit.gd"

func header(index:int)->void:
	u.reset()
	u.box(Rect2(0,0,1200,675),Color("0d1821"))
	u.box(Rect2(0,0,1200,63),Color("14242e"))
	u.line(Vector2(0,64),Vector2(1200,64),Color("4a5e66"))
	pic("brand",Rect2(0,0,69,65))
	for j in 3:
		var x:int=[74,231,388][j]
		var w:int=[157,157,135][j]
		var active:=j==index
		var col:=G if active else Color("b8c9c9")
		if active:
			u.box(Rect2(x,0,w,64),Color("38312b"))
			u.box(Rect2(x,61,w,4),G)
			u.c.draw_colored_polygon(PackedVector2Array([Vector2(x+w*.5-6,62),Vector2(x+w*.5,57),Vector2(x+w*.5+6,62)]),G)
		else:u.line(Vector2(x+w-1,17),Vector2(x+w-1,49),L)
		sym(["person","bike","bow"][j],x+24,32,26,col)
		label(["角色装备","载具改装","弩具工坊"][j],x+44,32,77,18,col,0,true)
		if j<2:chip("B" if j==0 else "V",Rect2(x+w-33,20,22,24),col)
		if not active and not r.protected:hit(["tab_bag","tab_frame","tab_workshop"][j],Rect2(x,0,w,64))
	for j in 2:
		var x:int=542+j*109
		var v:float=r.hp if j==0 else r.fatigue
		var cap:float=r.max_hp if j==0 else 100.
		var col:=Color("ef826d") if j==0 else E
		sym("heart" if j==0 else "moon",x+9,24,18,col)
		label("生命" if j==0 else "疲劳",x+23,24,34,14,P,0,true)
		label(str(ceili(v)),x+56,24,34,17,col,2,true)
		u.bar(Rect2(x,42,86,5),v/maxf(1,cap),col)
		if j:for k in [.4,.65,.85]:u.line(Vector2(x+k*86,41),Vector2(x+k*86,48),L)
	for x in [751,900,1005]:u.line(Vector2(x,14),Vector2(x,50),L)
	sym("bag",775,31,24)
	label("随身负重",796,21,96,13,D)
	label("%.2f / %d kg"%[I.carried(r),r.cap],796,43,99,16,R if I.carried(r)>r.cap else P,0,true)
	sym("clock",921,32,18)
	label(C.time_label(r.time),936,32,64,20,P,0,true)
	var alarm:bool=r.vehicle.event=="alarm"
	sym("warn" if alarm else "fog",1025,21,18,R if alarm or danger() else D)
	label("车辆遇袭" if alarm else ("黑雾迫近" if danger() else "黑雾平静"),1041,21,72,14,R if alarm or danger() else D,0,true)
	center(("返车 " + C.remain(r.vehicle.alarm-r.time)) if alarm else ("距抵达 "+C.remain(a.eta_here())),1064,44,94,13,P,true)
	for j in 2:
		var x:=1135+j*41
		u.cut(Rect2(x-17,14,34,36),Color("1d303a"),Color("53666b"),4)
		sym("pause" if not j else "x",x,32,19,P)
		hit("close" if j else "pause",Rect2(x-20,12,40,40))
	u.box(Rect2(0,625,1200,50),Color("0c171e"))
	u.line(Vector2(0,625),Vector2(1200,625),L)
	u.cut(Rect2(16,634,91,33),Color("1e303a"),Color("4b6066"),4)
	sym("return",40,650,19,P)
	label("返回",57,650,42,15,P,0,true)
	hit("book_back",Rect2(16,634,91,33))
	sym("time",964,650,19,G)
	label("时间流逝中" if not r.protected else "教学保护中",980,650,86,14,G,0,true)
	chip("Esc",Rect2(1072,639,38,22),D)
	label("暂停",1118,650,40,14,P)
	hit("pause_footer",Rect2(1069,633,103,35))
	for j in 3:u.line(Vector2(1161+6*j,657),Vector2(1168+6*j,643),Color("746043"),3)

func hint(x:int,key:String,t:String,w:int)->void:
	sym(key,x+9,650,18,E)
	label(t,x+25,650,w-25,14,D)

func preview(right:int,t:String,on:=true)->void:
	var width:int=44+t.length()*14
	var col:=M if on else E
	u.cut(Rect2(right-width,89,width,28),Color("0a1c21ed"),Color(col,.6),5)
	sym("eye",right-width+17,103,18,col)
	label(t,right-width+32,103,width-36,14,col,0,true)

func panel_left(index:int)->void:
	var w:=520 if index==0 else 772
	pic(["scene_a","scene_b","scene_c"][index],Rect2(0,66,w,559))
	pic("readout0" if index==0 else "readout1",Rect2(0,544,w,81))
	if index==0:
		pic("linen",Rect2(520,66,325,559))
		pic("detail",Rect2(845,66,355,559))
	else:pic("plan",Rect2(772,66,428,559))

func stat(x:int,w:int,key:String,title:String,value:String,col:=P)->void:
	sym(key,x+11,594,23)
	label(title,x+34,582,w-42,13,D)
	label(value,x+34,603,w-40,17,col,0,true)
	if x+w<768:u.line(Vector2(x+w-4,576),Vector2(x+w-4,609),L)

func subhead(x:int,y:int,t:String,width:int=190)->void:
	u.box(Rect2(x,y-8,3,16),G)
	label(t,x+11,y,width-11,17,P,0,true)
