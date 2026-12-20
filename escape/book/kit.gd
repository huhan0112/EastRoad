extends RefCounted
## Shared drawing primitives. All geometry, including hits, uses the logical viewport.
const U=preload("res://escape/ui.gd")
const I=preload("res://escape/inventory.gd")
const O=preload("res://escape/outfit.gd")
const W=preload("res://escape/workshop.gd")
const C=preload("res://escape/rules.gd")
const Doll=preload("res://escape/fieldkit/doll.gd")
const SHEET=preload("res://escape/fieldkit/doll.png")
const P := U.PAPER
const G := U.GOLD
const M := U.MINT
const R := U.RED
const D := U.SOFT
const E := Color("ead8ae")
const L := Color("374c55")
const INK := Color("0c1921")
const QUAL := [Color("d3dfdc"),M,Color("b2aeff")]
var a
var u
var r: Dictionary
var sheet_image: Image
var cached_faces: Dictionary={}
var last_look:=0

func bind(app)->void:
	a=app
	u=app.u
	r=app.r

func tex(key:String)->Texture2D:
	var id:="kit/"+key
	if not u.art.has(id):u.art[id]=load("res://escape/fieldkit/"+key+".png")
	return u.art[id]

func pic(key:String,rect:Rect2,tint:=Color.WHITE)->void:
	u.c.draw_texture_rect(tex(key),rect,false,tint)

func icon(key:String,rect:Rect2,tint:=Color.WHITE,shade:=false)->void:
	var id:String={"helmet":"i_helmet","tool":"i_tool"}.get(key,key)
	var other:=id.begins_with("i_") or id.begins_with("s_") or id.begins_with("hud_") or id.begins_with("ward_")
	if other:
		tex(id)
		id="kit/"+id
	if shade:u.icon(id,Rect2(rect.position+Vector2(1,2),rect.size),Color("050813bd"))
	u.icon(id,rect,tint)

func sym(key:String,x:float,y:float,n:float,col:=E)->void:
	if key!="":pic("s_"+key,Rect2(x-n*.56,y-n*.56,n*1.12,n*1.12),col)

func label(t:String,x:float,y:float,width:float,size:=15,color:=P,align:=0,bold:=false,limit:=0)->void:
	if t=="":return
	var f:Font=u.strong if bold or size>=19 else u.font
	var n:int=mini(u.px(size),limit if limit else size+maxi(3,roundi(size*.28)))
	var tw:float=f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	if tw>width:
		n=maxi(10,floori(float(n)*width/tw))
		while n>10 and f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width+0.5:n-=1
	var baseline:float=y+(f.get_ascent(n)-f.get_descent(n))*.5
	u.c.draw_string(f,Vector2(roundf(x),roundf(baseline)),t,align,width,n,color)

func center(t:String,x:float,y:float,w:float,n:=15,col:=P,bold:=false)->void:
	label(t,x-w*.5,y,w,n,col,1,bold)

func chip(t:String,box:Rect2,col:=M)->void:
	u.cut(box,INK.lerp(col,.1),INK.lerp(col,.45),4)
	center(t,box.get_center().x,box.get_center().y,box.size.x-6,13,col,true)

func edge(box:Rect2,col:Color,length:=8.0,w:=1.6)->void:
	for f in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
		var q:Vector2=box.position+box.size*f
		u.line(q,q+Vector2(length*(1-2*f.x),0),col,w)
		u.line(q,q+Vector2(0,length*(1-2*f.y)),col,w)

func hit(id:String,box:Rect2,enabled:=true,cl:=G)->bool:
	if enabled and u.hit(id,box):
		u.box(box,Color(cl,.08),Color(cl,.45))
		return true
	return false

func button(id:String,rect:Rect2,text:String,key:="",main:=false,enabled:=true)->void:
	var on:bool=enabled and u.hit(id,rect)
	var fill:Color=Color.WHITE if enabled else Color("808d93")
	if on:fill=Color(1.13,1.15,1.1)
	pic("trim8" if main and enabled else "trim7",rect,fill)
	var col:Color=(Color("402407") if main else P) if enabled else Color("96a7ac")
	var dx:=0.0 if key=="" else (29.0 if main else 21.0)
	var n:=20 if main else (15 if rect.size.y>38 else 14)
	var size:float=minf(rect.size.x-dx-12,u.measure(text,u.px(n),true)+4)
	var at:=rect.get_center()
	if dx>0:sym(key,at.x-(size+dx)*.5+dx*.39,at.y,dx*.78,col)
	center(text,at.x+dx*.5,at.y,size,n,col,true)
	if on:edge(rect,G if not main else P)

func aim_link(points:PackedVector2Array,col:=E,selected:=false)->void:
	u.c.draw_polyline(points,Color("06111ae0"),3)
	u.c.draw_polyline(points,col,1.35 if selected else 1.0)
	u.c.draw_circle(points[-1],5,INK)
	u.c.draw_circle(points[-1],3.6,col)
	u.c.draw_circle(points[-1],2,INK)
	u.c.draw_circle(points[-1],1,col)

func doll_layers(who:Dictionary,expression:="calm")->Array:
	var v:Dictionary=who.look
	var bow:=I.weapon(who)
	var parts:Array=["base","empty_hand" if bow.is_empty() else "held_bow","coat%d"%v.coat,"skin%d"%v.skin]
	if v.hair!=0: parts.append("cheek%d"%v.skin)
	parts.append_array(["eye%d"%v.eyes,"face%d"%v.face,"female" if v.sex else "",expression])
	parts.append("fringe%d"%v.dye if v.hair==0 else "hair%d_%d"%[v.hair,v.dye])
	if not bow.is_empty():
		if "fast" in who.fits:parts.append("held_fast")
		if bow.get("scope",false):parts.append("held_scope")
	for it in who.worn:parts.append(it.kind)
	return parts

func figure(who:Dictionary,rect:Rect2)->void:
	var k:=rect.size.x/768.
	var rise:=0.0 if u.reduced or a.paused else sin(float(r.time)*2.6)*1.25
	for key in doll_layers(who):
		if not key in Doll.LAYERS:continue
		var v:Array=Doll.LAYERS[key]
		var pos:=rect.position+Vector2(v[4],v[5])*k
		var sz:=Vector2(v[2],v[3])*k
		var top:=rise*clampf((rect.end.y-pos.y)/rect.size.y,0,1)
		u.c.draw_texture_rect_region(SHEET,Rect2(pos-Vector2(0,top),sz*Vector2(1.,1.+rise/rect.size.y)),Rect2(v[0],v[1],v[2],v[3]))

func face(who:Dictionary,mood:String)->Texture2D:
	var ident:=hash([who.look,who.worn.map(func(v):return v.kind)])
	if last_look!=ident:
		cached_faces.clear()
		last_look=ident
	if not cached_faces.has(mood):
		if sheet_image==null:sheet_image=SHEET.get_image()
		var img:=Image.create(290,290,false,Image.FORMAT_RGBA8)
		for part in doll_layers(who,mood):
			if part not in Doll.LAYERS: continue
			var v:Array=Doll.LAYERS[part]
			var pos:=Vector2i(v[4]-245,v[5]-39)
			if pos.y>=290:continue
			img.blend_rect(sheet_image,Rect2i(v[0],v[1],v[2],v[3]),pos)
		img.resize(180,180,Image.INTERPOLATE_LANCZOS)
		cached_faces[mood]=ImageTexture.create_from_image(img)
	return cached_faces[mood]

func portrait(pos:Vector2,radius:float,mood:String)->void:
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 60:
		var at:=Vector2.from_angle(TAU*i/60.)
		pts.append(pos+at*radius)
		uv.append(at*.5+Vector2(.5,.5))
	u.c.draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,face(r,mood))

func draw_bow(rect:Rect2,fast:bool,tint:=Color.WHITE)->void:
	if fast:pic("bow_return",rect,tint)
	pic("bow_body",rect,tint)
	pic("bow_cams" if fast else "bow_standard",rect,tint)

func equipped_bow(rect:Rect2,bow:Dictionary,flags:Array)->void:
	draw_bow(rect,"fast" in flags)
	if bow.get("scope",false):
		u.icon("sight",Rect2(rect.position+rect.size*Vector2(.43,.08),rect.size*Vector2(.19,.23)))
	if bow.has("grip"):
		var at:=rect.position+rect.size*Vector2(.65,.286)
		for j in 5:
			var off:=Vector2(j*rect.size.x*.014,-j*rect.size.y*.009)
			u.line(at+off,at+off+rect.size*Vector2(.023,.09),Color("78452f") if j%2 else Color("c48151"),maxf(1,rect.size.x*.013))

func danger()->bool:
	return a.eta_here()<=110+r.warning or a.fog_dist()<=C.FRONT
