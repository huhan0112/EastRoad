extends RefCounted
## 地面、门牌和货架共用关卡的碰撞数据，显示位置不随距离随机漂移。
const FURNITURE:Texture2D=preload("res://escape/clinic/furniture.png")
const L := preload("res://escape/clinic/layout.gd")
const FURN := ["seats","counter","kiosk","luggage","pallet","shelf","forklift","drums","workbench","gate","plant","cabinet"]
const WIDTH := [125,125,77,124,104,125,125,119,125,89,99,64]
const SHADOW := Color("08121bc4")

static func fixture(u, type: String, rect: Rect2) -> void:
	var i:=FURN.find(type)
	if i<0: return
	var src:=Rect2(128*(i%4),96*floori(i/4.0),128,96)
	var width:float=rect.size.x*128.0/WIDTH[i]
	var height:=minf(width*0.75,rect.size.y+64.0)
	var dest:=Rect2(rect.get_center().x-width*0.5,rect.end.y-height,width,height)
	u.box(Rect2(rect.position+Vector2(5,6),rect.size),SHADOW)
	u.c.draw_texture_rect_region(FURNITURE,dest,src,Color("b7ccd9"))

static func _floor(u, f:Dictionary, off:Vector2, freight:bool) -> void:
	var outer:=Rect2(L.AREA.position+off,L.AREA.size)
	var ground:=Color("384046") if freight else Color("37545b")
	var slab:=96 if freight else 64
	var edge:=Color("d9a542") if freight else Color("68c3ca")
	u.box(outer.grow(44),Color("101b24"),Color("354550"))
	u.box(outer,ground)
	for i in range(0,1568,slab):
		u.box(Rect2(outer.position.x+i,outer.position.y,2,768),Color("1628316b"))
		u.box(Rect2(outer.position.x+i+2,outer.position.y,2,768),Color("98afac15"))
	for j in range(0,768,slab):
		u.box(Rect2(outer.position.x,outer.position.y+j,1568,2),Color("15263185"))
		u.box(Rect2(outer.position.x,outer.position.y+j+2,1568,2),Color("a5b7b51d"))
	for lane_y in [428,537]:
		u.box(Rect2(off.x+83,off.y+lane_y,1562,4),Color(edge,0.63))
	for k in 15:
		var p:=off+Vector2(127+k*102,484)
		for j in 4: u.box(Rect2(p.x+j*4,p.y-12+j*3,5,25-j*6),Color(edge,0.46))
	for k in 6:
		var center:=off+Vector2(168+k*258,99)
		u.box(Rect2(center.x-64,center.y-10,128,12),Color("8c9f97"))
		for i in 4: u.box(Rect2(center.x-61+31*i,center.y-8,28,8),Color("ffe0a7"))
		var rays:=PackedVector2Array([center+Vector2(-62,0),center+Vector2(62,0),center+Vector2(-52,240),center+Vector2(-176,240)])
		u.c.draw_colored_polygon(rays,Color("ffcf8820"))
		u.glow(center,Vector2(354,300),Color("ffd18c50"))
	for gate in ["west","side"]:
		var p:=L.exit_pos(gate)+off
		u.box(Rect2(p.x-13,p.y-50,26,100),Color("1d343d"),Color("7299a2"))
		if f.id==1:
			u.box(Rect2(p.x-6,p.y-47,12,94),Color("59d5b6"))
			u.glow(p,Vector2(224,214),Color("58ffd464"))
		else:
			for j in 5: u.box(Rect2(p.x-10,p.y-42+j*18,20,5),Color("81959c"))
	for i in range(0,1568,97):
		var x:float=off.x+80+i
		u.box(Rect2(x,off.y+858,78,6),Color("162634"))
		u.box(Rect2(x,off.y+860,68,2),Color("597376"))
	for wall in f.walls:
		var rect:Rect2=Rect2(wall.position+off,wall.size)
		u.box(Rect2(rect.position+Vector2(7,18),rect.size),SHADOW)
		u.box(rect,Color("1c2833"),Color("101a23"),2)
		u.box(Rect2(rect.position-Vector2(0,9),rect.size),Color("627075") if freight else Color("6b8587"),Color("283845"))
		u.box(Rect2(rect.position.x,rect.position.y-9,rect.size.x,3),Color("b7bfaa"))
		u.box(Rect2(rect.position.x,rect.end.y-8,rect.size.x,3),Color(edge,0.75))
		if freight:
			for j in range(8,int(rect.size.x)-8,18):
				u.line(Vector2(rect.position.x+j,rect.end.y-8),Vector2(rect.position.x+j+5,rect.end.y-15),Color("1b2027"),6)

static func draw(u, b:Dictionary, f:Dictionary, off:Vector2) -> void:
	var freight:bool=f.site=="depot"
	_floor(u,f,off,freight)
	for obj in f.props:
		var rect:=Rect2(off+Vector2(obj[1],obj[2]),Vector2(obj[3],obj[4]))
		if rect.end.x < -64 or rect.position.x>1264: continue
		fixture(u,obj[0],rect)
	var lamp_color:=Color("ffb3573a") if freight else Color("82edff42")
	for p in [Vector2(340,452),Vector2(860,452),Vector2(1300,452),b.stairs]:
		u.glow(p+off,Vector2(512,384),lamp_color)
