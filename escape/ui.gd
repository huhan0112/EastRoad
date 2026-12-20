extends RefCounted
## All interaction rectangles use the same logical coordinates as their drawing.
const GOLD := Color("ffc46e")
const INK := Color("0e1a21")
const PAPER := Color("faf0da")
const SOFT := Color("b3c4c5")
const MINT := Color("78e1c4")
const RED := Color("ff806a")
const LINE := Color("40555e")
const PANEL := Color("101d25fa")
var c: CanvasItem
var mouse := Vector2.ZERO
var t := 0.0
var scale := 1.0
var reduced := false
const TYPEFACE=preload("res://escape/type/NotoSansSC.ttf")
var font := FontVariation.new()
var strong := FontVariation.new()
var art := {}
var regions := {}
# Multiple visible buttons can perform one action (tabs, shortcuts and footers).
# Keep all their hit rectangles. Only the first location is used for focus.
var other_hits:Array=[]
var focus := ""
var hover := ""
var hand := false
var flare: Texture2D
var smooth: Texture2D

func _init() -> void:
	for f in [font,strong]:
		f.base_font=TYPEFACE
		f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):700.0 if f==strong else 490.0}
		f.spacing_top=-2
		f.spacing_bottom=-2
	for key in "bandage bolt bow box clinic cloth crash dusk ember food fork gear herb hide highway med parts pole rack scrap shelter side sight tool trader valley wagon water woods shop house depot ferry lookout tower toll coach station tools pylon bearing lock unlock alarm pannier kit pump crank quiver flask lens paper".split(" "):
		var suffix := "11" if key in ["box","clinic","crash","fork","shelter","side","trader","wagon"] else ("12" if key in ["shop","parts","house","ferry","station","depot","tower","lookout","toll","coach"] else "")
		art[key]=load("res://escape/art/"+key+suffix+".png")
	for key in "beanie helmet goggles raincoat plate pockets glove archer bracer runner hiker greaves fish sports tea gauze bar tonic wire cell oil spring chip watch crossing ridgepost".split(" "):
		art[key]=load("res://escape/art/"+key+".png")
	for key in "crate toolbox drum case tires locker desk panel cooler pack medicine safe".split(" "):
		art["cache_"+key]=load("res://escape/art/cache_"+key+".png")
	for i in 12: art["talent%d"%i]=load("res://escape/art/talent%d.png"%i)
	for key in ["wordmark","crow","stride_crow"]:
		art[key]=load("res://assets/series/mile10/"+key+".png")
	art.asphalt=load("res://assets/asphalt.png")
	var image:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var a:=maxf(0.0,1.0-Vector2(63.5,63.5).distance_to(Vector2(x,y))/63.5)
			image.set_pixel(x,y,Color(1,1,1,a*a))
	flare=ImageTexture.create_from_image(image)
	var g:=GradientTexture1D.new()
	var gr:=Gradient.new()
	gr.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	g.gradient=gr
	smooth=g

func begin(canvas: CanvasItem,pos: Vector2,clock: float,settings: Dictionary) -> void:
	c=canvas
	mouse=pos
	t=clock
	reduced=settings.reduced
	scale=settings.scale
	reset()

func reset() -> void:
	regions.clear()
	other_hits.clear()
	hover=""
	hand=false

func hit(id: String,rect: Rect2) -> bool:
	if id in regions:other_hits.append([id,rect])
	else:regions[id]=rect
	var over:=rect.has_point(mouse)
	if over:
		hover=id
		hand=true
	return over or focus==id

func at(p: Vector2) -> String:
	for i in range(other_hits.size()-1,-1,-1):
		if other_hits[i][0] in regions and other_hits[i][1].has_point(p):return other_hits[i][0]
	var ids:=regions.keys()
	for i in range(ids.size()-1,-1,-1):
		if regions[ids[i]].has_point(p): return ids[i]
	return ""

func box(r: Rect2,fill: Color,edge: Color=Color.TRANSPARENT,width: float=1.0) -> void:
	if fill.a>0: c.draw_rect(r,fill)
	if edge.a>0: c.draw_rect(r,edge,false,width)

func line(a: Vector2,b: Vector2,col: Color=LINE,w: float=1.0) -> void:
	c.draw_line(a,b,col,w)

func cut(r: Rect2,fill: Color,edge: Color=Color.TRANSPARENT,n: float=6.0) -> void:
	var a:=r.position
	var b:=r.end
	var poly:=PackedVector2Array([a+Vector2(n,0),Vector2(b.x,a.y),b-Vector2(0,n),b-Vector2(n,0),Vector2(a.x,b.y),a+Vector2(0,n)])
	c.draw_colored_polygon(poly,fill)
	if edge.a>0:
		poly.append(poly[0])
		c.draw_polyline(poly,edge,1)

func glow(p: Vector2,sz: Vector2,col: Color) -> void:
	c.draw_texture_rect(flare,Rect2(p-sz*0.5,sz),false,col)

func pic(key: String,r: Rect2,col: Color=Color.WHITE) -> void:
	c.draw_texture_rect(art[key],r,false,col)

func icon(key: String,r: Rect2,col: Color=Color.WHITE) -> void:
	if not art.has(key): return
	var texture: Texture2D=art[key]
	var dims:=texture.get_size()
	dims=(dims*minf(r.size.x/dims.x,r.size.y/dims.y)).round()
	c.draw_texture_rect(texture,Rect2((r.get_center()-dims*0.5).round(),dims),false,col)

func px(size: int) -> int:
	return roundi(size*(scale if size<19 else 1.0+(scale-1.0)*0.38))

func measure(s: String,size: int,bold: bool=false) -> float:
	return (strong if bold else font).get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func txt(s: String,x: float,y: float,size: int=15,col: Color=PAPER,max_width: float=0,align: int=0,bold: bool=false) -> void:
	if s.is_empty(): return
	var f: Font=strong if bold or size>=19 else font
	var n:=px(size)
	if max_width>0:
		var width:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
		if width>max_width:
			n=maxi(10,floori(n*max_width/width))
			while n>10 and f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>max_width+0.5: n-=1
	var top:=y-(n-size)*0.5
	var a: HorizontalAlignment=align as HorizontalAlignment
	c.draw_string(f,Vector2(roundf(x),roundf(top+f.get_ascent(n))),s,a,max_width if max_width>0 else -1.0,n,col)

func lines_for(s: String,width: float,n: int) -> Array:
	var parts: Array=[]
	var row:=""
	for ch in s:
		if ch=="\n":
			parts.append(row)
			row=""
			continue
		if not row.is_empty() and measure(row+ch,px(n))>width:
			if "，。？！）」、；…：".contains(ch) and row.length()>1:
				parts.append(row.left(-1))
				row=row.right(1)
			else:
				parts.append(row)
				row=""
		row+=ch
	if not row.is_empty(): parts.append(row)
	return parts

func para(s: String,r: Rect2,n: int=15,col: Color=SOFT) -> void:
	var rows:=lines_for(s,r.size.x,n)
	while rows.size()*(px(n)+5)>r.size.y and n>11:
		n-=1
		rows=lines_for(s,r.size.x,n)
	for j in rows.size(): txt(rows[j],r.position.x,r.position.y+j*(px(n)+5)+(px(n)-n)/2.0,n,col,r.size.x)

func bar(r: Rect2,ratio: float,col: Color) -> void:
	box(r,Color("090f16"))
	if ratio>0:
		var w:=r.size.x*clampf(ratio,0,1)
		box(Rect2(r.position,Vector2(w,r.size.y)),col)
		box(Rect2(r.position,Vector2(w,1)),col.lightened(0.32))

func button(id: String,r: Rect2,label: String,style: String="normal",enabled: bool=true) -> bool:
	var is_hot:=enabled and hit(id,r)
	var accent: Color={"danger":RED,"primary":GOLD,"selected":MINT}.get(style,SOFT)
	var full:=style=="primary" and enabled
	var bg:=Color("21323b") if style!="quiet" else Color("15242ca0")
	if style=="selected" or style=="danger": bg=bg.lerp(accent,0.11)
	if is_hot: bg=bg.lerp(accent,0.2)
	cut(r,(accent.lightened(0.14) if is_hot else accent) if full else (bg if enabled else Color("18232c")),accent if is_hot or style=="selected" else (LINE if enabled else Color("2d3c43")),4)
	if is_hot: box(Rect2(r.position+Vector2(0,5),Vector2(3,r.size.y-5)),INK if full else accent)
	var color:Color=INK if full else (PAPER if style in ["normal","quiet"] else accent)
	var n:=15 if r.size.y>=38 else 13
	txt(label,r.position.x+6,r.get_center().y-n*0.62,n,color if enabled else Color("728084"),r.size.x-12,1,full)
	return is_hot

func panel(r: Rect2,title: String,sub: String="",closable: bool=true) -> void:
	cut(Rect2(r.position+Vector2(0,8),r.size),Color("060c1177"),Color.TRANSPARENT,10)
	cut(r,PANEL,Color("58686b"),10)
	box(Rect2(r.position+Vector2(12,0),Vector2(72,3)),GOLD)
	txt(title,r.position.x+28,r.position.y+19,23,PAPER,280)
	if sub!="": txt(sub,r.position.x+305,r.position.y+25,13,SOFT,r.size.x-390,2)
	line(r.position+Vector2(24,66),Vector2(r.end.x-24,r.position.y+66))
	if closable: button("close",Rect2(r.end.x-57,r.position.y+15,36,36),"×","quiet")

func dim(alpha: float=0.53) -> void:
	box(Rect2(0,0,1200,675),Color(0.015,0.035,0.063,alpha))

func mark(r: Rect2,col: Color=GOLD,arrow: bool=true) -> void:
	var pulse := 0.5 if reduced else 0.5+0.5*sin(t*4.6)
	var a := r.grow(3.5+pulse*1.5)
	box(a,Color.TRANSPARENT,Color(col,0.25+pulse*0.30),1.0)
	for pt in [a.position,a.end,Vector2(a.end.x,a.position.y),Vector2(a.position.x,a.end.y)]:
		line(pt,pt+Vector2(11 if pt.x==a.position.x else -11,0),col,2.5)
		line(pt,pt+Vector2(0,11 if pt.y==a.position.y else -11),col,2.5)
	if arrow:
		var p:=Vector2(a.get_center().x,a.position.y-6-(0.0 if reduced else 3.0*sin(t*5)))
		c.draw_colored_polygon(PackedVector2Array([p,p-Vector2(8,9),p-Vector2(-8,9)]),col)

func spot(windows: Array, opacity: float=0.58) -> void:
	# Subtract disjoint clear windows so edges, labels and buttons never darken twice.
	var masks: Array = [Rect2(0,0,1200,675)]
	for window in windows:
		if not window.has_area(): continue
		var next: Array = []
		for m in masks:
			var hole: Rect2 = m.intersection(window.grow(7))
			if not hole.has_area():
				next.append(m)
				continue
			if hole.position.y>m.position.y: next.append(Rect2(m.position.x,m.position.y,m.size.x,hole.position.y-m.position.y))
			if hole.end.y<m.end.y: next.append(Rect2(m.position.x,hole.end.y,m.size.x,m.end.y-hole.end.y))
			if hole.position.x>m.position.x: next.append(Rect2(m.position.x,hole.position.y,hole.position.x-m.position.x,hole.size.y))
			if hole.end.x<m.end.x: next.append(Rect2(hole.end.x,hole.position.y,m.end.x-hole.end.x,hole.size.y))
		masks=next
	for r in masks: box(r,Color(0.02,0.04,0.07,opacity))

func veil(r: Rect2) -> void:
	spot([r])
	mark(r)
