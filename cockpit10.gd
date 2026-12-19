extends RefCounted
# The road uses a wide 1200 × 450 viewport, the terminal a separate 960 × 680 canvas.
# Keep hit rectangles fixed. Only the painted cover travels when a switch is pressed.
const GOLD=Color("ffbf58")
const PAPER=Color("fff2d9")
const DIM=Color("c1b9ac")
const SOOT=Color("17151b")
const MINT=Color("8ee2c0")
const RED=Color("ff8464")
const ICONS={
 "map":0,"book":1,"home":2,"radio":3,"forge":4,"bag":5,"shield":6,"fuel":7,"fog":8,
 "attack":9,"tough":10,"fast":11,"face":12,"tape":13,"turn":14,"speed":15,"repair":16,"compass":17,
 "audio":18,"pause":19,"mini":20,"start":21,"gear":22,"warn":23,"up":24,"pouch":25,"craft":26
}
var g
var tex={}
var down_at=-10.0
var down_rect=Rect2()
var down_desk=false
var hud_tips=[]
var preview_pointer=Vector2(-10,-10)

func init(game):
 g=game
 for n in ["enamel","steel","jade","grain","wordmark","hud","badges","controls","part","prize","signal","tuning","plates","beacons","throttle","brass","ready","rust","hazards","radioitems","rescuetools"]:
  tex[n]=g.view82.load_art("series/mile10/"+n)

func cut(n,sheet,id,p,size,tint=Color.WHITE):
 n.draw_texture_rect_region(tex[sheet],Rect2((p-Vector2.ONE*size*0.5).round(),Vector2.ONE*size),Rect2(id%3*112,int(id/3)*112,112,112),tint)

func icon(n,mark,p,size,tint=Color.WHITE):
 var id=ICONS.get(mark,-1)
 var special={"mail":["beacons",1],"post":["beacons",0],"bus":["beacons",2],"gate":["plates",6],"scope":["plates",3],"spark":["plates",4],"medal":["plates",5],"wheel":["plates",8],"parts":["tuning",6],"core":["tuning",7],"chip":["tuning",8],"coil":["tuning",4],"bench":["tuning",5],"roll":["plates",1],"camp":["plates",2]}
 if special.has(mark):
  cut(n,special[mark][0],special[mark][1],p,size,tint)
 elif id>=0:cut(n,["hud","badges","controls"][id/9],id%9,p,size,tint)
 elif mark!="":
  var pen=g.skin if n==g.ui else g.dash
  pen.icon(mark,p.x,p.y,size,tint)

func press(r,desk):
 down_at=g.menu_clock
 down_rect=r
 down_desk=desk

func plate(n,r,style,modulate=Color.WHITE):
 # Slice only across the flat face. Bolts stay round at every aspect ratio.
 var texture=tex[style]
 var h=roundf(r.size.y)
 var w=roundf(r.size.x)
 var at=r.position.round()
 var a=texture.get_size()
 var src_side=36.0 if a.x>=300 else 32.0
 var side=minf(floorf(w*0.28),roundf(h*src_side/a.y))
 n.draw_texture_rect_region(texture,Rect2(at,Vector2(side,h)),Rect2(0,0,src_side,a.y),modulate)
 n.draw_texture_rect_region(texture,Rect2(at.x+side,at.y,w-2*side,h),Rect2(src_side,0,a.x-2*src_side,a.y),modulate)
 n.draw_texture_rect_region(texture,Rect2(at.x+w-side,at.y,side,h),Rect2(a.x-src_side,0,src_side,a.y),modulate)

func keycap(n,p,key,bright=false,width=23):
 var ink=Color("261c22") if bright else PAPER
 var face=Color("ffdb8c") if bright else Color("292834")
 var border=Color("7e4623") if bright else Color("827566")
 var r=Rect2(roundf(p.x-width/2.0),roundf(p.y)-11,width,22)
 n.draw_rect(Rect2(r.position+Vector2(0,2),r.size),Color("110e1699"))
 n.draw_rect(r,border)
 n.draw_rect(r.grow(-1),face)
 n.draw_rect(Rect2(r.position+Vector2(2,1),Vector2(width-4,1)),Color(PAPER,0.5))
 n.draw_string(g.strong,r.position+Vector2(0,16),key,HORIZONTAL_ALIGNMENT_CENTER,width,14,ink)

func action(n,r,label,primary,enabled,mark,size,over,focus=false):
 var warm=enabled and (over or focus)
 var pushed=enabled and not g.reduced and g.menu_clock-down_at<0.115 and r==down_rect and (n==g.ui)==down_desk
 var lift=2 if pushed else (-1 if warm and not g.reduced else 0)
 var rect=Rect2(r.position+Vector2(0,lift),r.size)
 var q=rect.get_center().round()
 var ink=SOOT if primary else PAPER
 var tone=Color(1.10,1.09,1.12) if warm else Color.WHITE
 var bold_plate=r.size.y>=40 and r.size.x>=123
 var style="throttle" if bold_plate else "enamel"
 if not enabled:
  ink=Color("a49c9d")
  tone=Color("97929c")
  style="steel"
 elif not primary:
  style="brass" if bold_plate and n!=g.ui else "steel"
  if warm:tone=Color(1.48,1.34,1.24)
 if pushed:tone=Color("d7c6b1")
 if bold_plate and enabled:
  plate(n,Rect2(rect.position+Vector2(0,2),rect.size),style,Color("090912ec"))
 plate(n,rect,style,tone)
 if focus and enabled:
  var pen=g.skin if n==g.ui else g.dash
  pen.edge(rect.grow(1),PAPER)
 var key=""
 if n!=g.ui and r.size.x>=115 and r.size.y>=36:
  for suffix in ["E","U","F","1","2","3","Esc","F2","Q","D","R","C","V","X","Z","L"]:
   if label.ends_with(" "+suffix):
    key=suffix
    label=label.trim_suffix(suffix).strip_edges()
    break
 var key_w=0 if key=="" else (23 if key.length()==1 else 33)
 var right=key_w+10 if key_w else 0
 var pad=roundi(rect.size.y*0.47) if bold_plate else 7
 var face=g.strong
 var width=face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var icon_size=mini(27,roundi(r.size.y*0.59))
 var has_mark=mark!="" and width+icon_size+5+right<=r.size.x-pad*2
 var gap=icon_size+5 if has_mark else 0
 var available=r.size.x-pad*2-gap-right
 while size>12 and width>available:
  size-=1
  width=face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if width>available and key_w>0:
  key_w=0
  right=0
 var start=roundf(q.x-(width+gap+right)*0.5)
 if has_mark:
  var color=Color.WHITE if enabled and (ICONS.has(mark) or mark in ["bench","mail","bus","parts","spark","roll","wheel","gate","scope","coil","chip","medal","camp"]) else ink
  icon(n,mark,Vector2(start+icon_size*0.5,q.y-1),icon_size,color)
 var p=Vector2(start+gap,round(q.y+size*0.35)-1)
 if enabled and not primary:n.draw_string(face,p+Vector2(0,1),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("080915"))
 n.draw_string(face,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink)
 if key_w:keycap(n,Vector2(p.x+width+9+key_w*0.5,q.y-1),key,primary and enabled,key_w)

func panel(n,r):
 var pen=g.skin if n==g.ui else g.dash
 n.draw_rect(Rect2(r.position+Vector2(0,4),r.size),Color("090911bd"))
 n.draw_rect(r,Color("695442"))
 n.draw_rect(r.grow(-1),Color("10121a"))
 n.draw_texture_rect(tex.grain,r.grow(-3),false,Color("e8dddd"))
 pen.mist(r.grow(-3),Color("6b52351d"),Color("110d1977"))
 n.draw_rect(Rect2(r.position+Vector2(3,3),Vector2(r.size.x-6,1)),Color("9c815766"))
 for x in [r.position.x+7,r.end.x-9]:
  for y in [r.position.y+7,r.end.y-9]:
   n.draw_rect(Rect2(x-1,y-1,4,4),Color("0a0b12"))
   n.draw_rect(Rect2(x,y,2,2),Color("8e8172"))

func road_link(r,title,fn,mark="",color=DIM,size=15):
 var hover=r.has_point(cursor())
 var c=GOLD if hover else color
 var q=r.get_center()
 if mark!="":icon(g,mark,Vector2(r.position.x+15,q.y),23,Color.WHITE if ICONS.has(mark) else c)
 g.label82(r.position.x+(31 if mark!="" else 7),round(q.y)+size*0.36,title,size,c)
 if hover:g.box(g,r.position.x+5,r.end.y-2,r.size.x-10,1,GOLD)
 g.road_hits.push_front([r,fn])

func intro():
 var k=maxi(g.start_index,0)
 var t=0.0 if g.reduced else g.menu_clock
 var p=g.dash
 var e=g.east
 e.view.backdrop(g,0,Rect2(0,0,1200,450),0.56)
 g.motion.title_sky(t)
 p.mist(Rect2(0,0,800,450),Color("0d111ef7"),Color("0d122000"),true)
 p.mist(Rect2(0,288,1200,162),Color("17132800"),Color("090c16ea"))
 # Black print shadow and rusty misregistration under the hand-lettered title.
 var word=Rect2(29,42,449,101)
 g.draw_texture_rect(tex.wordmark,Rect2(word.position+Vector2(3,6),word.size),false,Color("0c0e1b"))
 g.draw_texture_rect(tex.wordmark,Rect2(word.position+Vector2(1,3),word.size),false,Color("a54a2a"))
 g.draw_texture_rect(tex.wordmark,word,false,Color("fff1d1"))
 for j in 3:
  var a=55+j*7
  g.draw_line(Vector2(a,31),Vector2(a+4,22),GOLD,4)
 g.label82(88,32,"E A S T   R O A D",13,GOLD)
 g.label82(232,32,"第一章    落日荒原",13,DIM,0,false)
 g.label82(52,174,"“末班车呼叫。桥那头，还有人吗？”",18,PAPER,0,false)
 var image=g.vehicle95(k,0)
 var size=image.get_size()
 size=(size*minf(413.0/size.x,205.0/size.y)).round()
 var x=863
 var pos=Vector2(x-size.x*0.5,399-size.y).round()
 g.shadow(g,Vector2(x,397),size.x*0.56,12)
 g.motion.title_car(k,image,Rect2(pos,size),t)
 for j in 16:
  var u=fposmod(t*0.057+j*0.362,1.0)
  g.box(g,564+fposmod(137*j+t*4,607),350-u*180,2,2,Color(GOLD,0.68*sin(u*PI)))
 for j in 3:
  var a=49+149*j
  var r=Rect2(a,206,141,55)
  var on=j==k
  var hot=r.has_point(g.get_local_mouse_position()) and not g.testing()
  var c=g.PAINT[j]
  if on or hot:
   p.mist(Rect2(a,207,141,50),Color(c,0.02),Color(c,0.24 if on else 0.12))
   g.box(g,a,259,141,2,c)
   if on:g.draw_colored_polygon(PackedVector2Array([Vector2(a+65,261),Vector2(a+75,261),Vector2(a+70,266)]),c)
  else:g.box(g,a,259,141,1,Color("83716177"))
  icon(g,["attack","tough","fast"][j],Vector2(a+29,233),43 if on else 37,Color.WHITE if hot or on else Color("c2b8b7"))
  g.label82(a+56,239,["进攻型","生存型","速度型"][j],17,PAPER if on or hot else DIM)
  g.road_hits.append([r,e.turn.bind(j)])
 var color=g.PAINT[k]
 g.label82(52,302,["巡航摩托","宿营三轮","山地摩托"][k],23,PAPER)
 g.label82(170,300,["赤焰","黄沙","蓝隼"][k],16,color)
 g.label82(52,331,["火力 +30%，先下手为强。","重甲耐撞，起步靠电池。","车速 +15%，更省油。"][k],15,DIM,0,false)
 g.road_btn(48,358,223,59,"向东出发",e.begin_trip,"wheel",true,true,21)
 road_link(Rect2(294,371,124,39),"驾驶员",g.profiles.open,"face",PAPER)
 road_link(Rect2(412,371,110,39),"试车场",g.preview.bind(k,0),"speed",PAPER)
 if g.mini:g.road_btn(997,14,178,39,"恢复大窗",g.mode,"mini")
 if not g.old_save.is_empty():g.road_btn(958,389,207,41,"载入旧版旅程",g.load_old)
 elif not g.mini:road_link(Rect2(1063,390,119,37),"开声音  M" if g.music_off else "静音  M",g.settings.bind(0),"audio",PAPER,14)
 g.label82(1174,28,("独立试玩    " if g.profiles.trial else "")+"v0.10.0",13,Color("201c22"),1)

func strip(n,r):
 n.draw_texture_rect(tex.grain,r,false,Color("bdbcc5"))
 n.draw_rect(Rect2(r.position,Vector2(r.size.x,1)),Color("514641"))
 n.draw_rect(Rect2(r.position+Vector2(0,r.size.y-3),Vector2(r.size.x,3)),Color("0f1118"))
 n.draw_rect(Rect2(r.position+Vector2(0,r.size.y-2),Vector2(r.size.x,1)),Color("6d523c"))

func cursor():
 return g.get_local_mouse_position() if not g.testing() else preview_pointer

func pin(n,r,mark,fn,title,key="",notify=false,selected=false):
 var terminal=n==g.ui
 var hover=g.hot(r) if terminal else r.has_point(cursor())
 var q=r.get_center().round()
 var c=GOLD if selected or hover else Color("756251")
 var v=1.0 if hover and not g.reduced else 0.0
 var slot=Rect2(q.x-20,q.y-20,40,39)
 if selected or hover:
  var pen=g.skin if terminal else g.dash
  pen.mist(slot,Color(c,0.08),Color(c,0.25))
  n.draw_rect(Rect2(q.x-16,slot.end.y-1,32,2),GOLD)
 elif r.size.x>52:
  n.draw_rect(Rect2(q.x-20,q.y-18,40,37),Color("18161e6b"))
 var size=32 if r.size.x>=54 else 25
 var pushed=g.menu_clock-down_at<0.115 and r==down_rect and terminal==down_desk and not g.reduced
 icon(n,mark,q+Vector2(0,2 if pushed else -v),size+v*2,Color.WHITE if hover or selected else Color("eee6dc"))
 if notify:
  var pt=q+Vector2(15,-13)
  n.draw_circle(pt,5,SOOT)
  n.draw_circle(pt,3.7,MINT if mark=="home" else GOLD)
  n.draw_rect(Rect2(pt-Vector2(2,2),Vector2(2,2)),PAPER)
 if terminal:g.bind_hit(r,fn,title+("    "+key if key!="" else ""))
 else:
  hud_tips.append([r,title,key])
  g.chrome_hits.append([r,fn])

func header():
 var n=g.chrome
 var s=g.s
 hud_tips.clear()
 strip(n,Rect2(0,0,1200,49))
 var look=g.profiles.clean(s.get("driver95",[]))
 g.profiles.head(n,look,30,3,43)
 var badge=Rect2(5,1,95,45)
 g.chrome_hits.append([badge,g.profiles.open])
 var pending=g.profiles.ready_count()
 if pending:
  n.draw_circle(Vector2(46,10),6,SOOT)
  n.draw_circle(Vector2(46,10),4,GOLD)
 hud_tips.append([badge,("离线补给    %d 份待领"%pending if pending else "驾驶员与档案"),"F2"])
 g.label82(53,30,"Lv.%d"%s.lv,16,g.PAINT[s.k])
 g.box(n,107,10,1,28,g.IRON)
 var distance="%.2f"%s.d if s.d<10000 else "%.1f"%s.d
 var size=20 if distance.length()<=7 else 16
 var w=g.digits.get_string_size(distance,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 n.draw_string(g.digits,Vector2(125,31),distance,HORIZONTAL_ALIGNMENT_LEFT,-1,size,PAPER)
 g.label82(131+w,30,"km",13,DIM)
 hud_tips.append([Rect2(112,2,124,43),"本区行驶  %.2f km"%g.book.row().km,""])
 for j in 2:
  var x=254+j*157
  var q=clampf(s.inv[11]/12.0 if j else float(s.hp)/g.hpmax(),0,1)
  var color=RED if q<0.23 else (GOLD if j else MINT)
  icon(n,("bolt" if g.electric() else "fuel") if j else "shield",Vector2(x,24),30,Color.WHITE if not (j and g.electric()) else GOLD)
  var words=("%d%%"%round(q*100) if g.electric() else "%.1f L"%s.inv[11]) if j else "%d / %d"%[ceili(s.hp),g.hpmax()]
  n.draw_string(g.digits,Vector2(x+23,22),words,HORIZONTAL_ALIGNMENT_LEFT,-1,16,PAPER)
  g.box(n,x+22,26,108,9,Color("0b0e17"))
  g.box(n,x+23,27,round(106*q),6,color)
  for d in range(1,7):g.box(n,x+23+15*d,27,1,6,SOOT)
  if not j and s.journey.guard>0:g.box(n,x+23,35,106*minf(1,s.journey.guard/g.trip.max_guard()),2,Color("8ac6f5"))
  var r=Rect2(x-17,2,151,43)
  var tip=("电量" if g.electric() else "燃油")+"   ·   续航 %.1f km"%(s.inv[11]/maxf(0.001,g.fuel())) if j else "车体耐久   ·   护盾 %d"%ceili(s.journey.guard)
  hud_tips.append([r,tip+"   /   整备","J"])
  g.chrome_hits.append([r,g.go90.bind(8)])
 icon(n,"fog",Vector2(574,24),29)
 g.label82(596,30,"%.2f km"%s.gap,15,RED if s.gap<=1 else DIM)
 hud_tips.append([Rect2(552,2,138,43),"黑雾距离    ·    雾速 %.2f km/min"%g.fog_speed(),""])
 g.box(n,703,10,1,28,g.IRON)
 var modes=[["map",g.book.open_map,"地图","R",false],["book",g.book.open_log,("任务手册    ·    %d 封回信"%g.book.journal.ready_count() if g.book.unread() else "任务手册"),"Q",g.book.unread()],
  ["home",g.go90.bind(7),"随车家园","F",g.east.camp.count()>0],["radio",g.go90.bind(6),"公路频道","P",g.radio.unread()>0]]
 for j in 4:
  var m=modes[j]
  pin(n,Rect2(729+68*j,2,62,43),m[0],m[1],m[2],m[3],m[4])
 g.box(n,1022,10,1,28,g.IRON)
 pin(n,Rect2(1035,2,50,43),"start" if g.paused else "pause",g.pause_run,"继续" if g.paused else "暂停","空格")
 pin(n,Rect2(1089,2,50,43),"audio",g.settings.bind(0),"打开声音" if g.music_off else "静音","M")
 if g.music_off:n.draw_line(Vector2(1102,35),Vector2(1126,11),RED,3)
 pin(n,Rect2(1143,2,50,43),"mini",g.mode,"挂机小窗    ·    F11 调整大窗")

func nav():
 var n=g.ui
 strip(n,Rect2(0,0,960,62))
 var group=0 if g.tab in g.GARAGE94 or g.tab==11 else (1 if g.tab==7 else (2 if g.tab==6 else 3))
 var notice=[false,g.east.camp.count()>0,g.radio.unread()>0,g.book.unread()]
 for i in 4:
  pin(n,Rect2(10+i*58,6,57,48),["bag","home","radio","map"][i],g.page.bind([0,7,6,9][i]),["车库","家园","频道","旅程地图"][i],["B","F","P","R"][i],notice[i],group==i)
 g.box(n,253,17,1,28,g.IRON)
 var links=[0,2,11,5,1,3] if group==0 else ([9,10,12,8,4] if group==3 else [])
 for j in links.size():
  var id=links[j]
  var pitch=81 if group==0 else 88
  g.nav_link94(267+j*pitch,pitch,g.PAGES94[id],id,g.tab==id,false)
 if group in [1,2]:
  g.ui_type(280,37,"随车家园" if group==1 else "车载电台",17,PAPER,true)
  if group==1 and g.s.east98.clears[0]>0:
   var r=Rect2(413,10,132,40)
   icon(n,"craft",Vector2(437,31),28)
   g.ui_type(459,36,"守卫工坊",15,GOLD if g.hot(r) else DIM,true)
   g.bind_hit(r,g.east.forge.enter,"守卫工坊   T")
 g.box(n,774,17,1,28,g.IRON)
 pin(n,Rect2(783,6,56,48),"face",g.profiles.open,"领取离线补给" if g.profiles.ready_count()>0 else "驾驶员与档案","F2",g.profiles.ready_count()>0)
 pin(n,Rect2(840,6,56,48),"gear",g.settings.bind(1),"恢复动态" if g.reduced else "减少动态","H",false,g.reduced)
 pin(n,Rect2(897,6,56,48),"start" if g.paused else "pause",g.pause_run,"继续" if g.paused else "暂停","空格",false,g.paused)

func hover_label(n,x,y,tip,key=""):
 var w=roundf(g.font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+28
 var kw=0 if key=="" else (37 if key.length()>1 else 24)
 if kw:w+=kw+10
 x=clampf(roundf(x-w*0.5),8,1192-w)
 y=roundf(y)
 var r=Rect2(x,y,w,39)
 n.draw_rect(Rect2(x,y+3,w,39),Color("08091491"))
 n.draw_rect(r,Color("826b50"))
 n.draw_rect(r.grow(-1),Color("161721fc"))
 n.draw_rect(Rect2(x+4,y,14,2),GOLD)
 n.draw_string(g.font,Vector2(x+14,y+25),tip,HORIZONTAL_ALIGNMENT_LEFT,-1,15,PAPER)
 if kw:keycap(n,Vector2(x+w-kw*0.5-11,y+19),key,true,kw)

func chrome_hint():
 if g.mini or g.demo:return
 var m=cursor()
 for spec in hud_tips:
  if spec[0].has_point(m):
   hover_label(g.chrome,spec[0].get_center().x,52,spec[1],spec[2])
   return

# Each dial has a real denominator. Unit and basis are available on hover.
func dial(p,ratio,tint,symbol):
 var n=g.ui
 ratio=clampf(ratio,0.0,1.0)
 var base=PI*0.72
 var sweep=PI*1.56
 n.draw_circle(p+Vector2(1,3),52,Color("0a0a10"))
 n.draw_circle(p,52,Color("64584e"))
 n.draw_circle(p,50,Color("2c2b33"))
 n.draw_circle(p,45,Color("11131c"))
 n.draw_arc(p,46,PI*0.94,PI*1.6,28,Color("a08b6b"),1.7,true)
 for i in 25:
  var direction=Vector2.RIGHT.rotated(base+sweep*i/24.0)
  var col=tint if ratio*25>i else Color("594d4c")
  n.draw_line(p+direction*(32 if i%4 else 28),p+direction*40,col,2 if i%4 else 3,true)
 var dir=Vector2.RIGHT.rotated(base+sweep*ratio)
 n.draw_line(p-dir*7,p+dir*32,Color("ff8b55"),2.5,true)
 n.draw_circle(p,5,Color("624132"))
 n.draw_circle(p,3,PAPER)
 icon(n,symbol,p+Vector2(0,22),22)
 for x in [-1,1]:
  n.draw_circle(p+Vector2(x*49,0),2,Color("bfa583"))

func switcher(i,mark,title,state,on,fn,detail,enabled=true):
 var x=30+i*228
 var r=Rect2(x,465,216,80)
 var over=g.hot(r)
 var n=g.ui
 var tone=MINT if on else DIM
 var c=GOLD if over and enabled else (tone if on else Color("554d48"))
 n.draw_rect(r,Color("28222a" if over else "1c1c25"))
 n.draw_rect(Rect2(x,465,216,1),Color(c,0.45))
 n.draw_rect(Rect2(x+4,473,3,64),c)
 if on:g.skin.mist(r,Color(MINT,0.075),Color(MINT,0),true)
 icon(n,mark,Vector2(x+39,505),37,Color.WHITE if enabled else Color("948481"))
 g.ui_type(x+65,497,title,16,PAPER if enabled else DIM,true)
 g.ui_type(x+65,525,state,14,tone,true)
 n.draw_circle(Vector2(x+195,493),6,SOOT)
 if on:g.skin.light(x+195,493,29,29,MINT,0.48)
 n.draw_circle(Vector2(x+195,493),4,MINT if on else Color("78685e"))
 if enabled:g.bind_hit(r,fn,detail)
 elif over:g.hover_tip=detail

var forecast_key=[]
var forecast_at=-10.0
var projection={}
func range_preview():
 var s=g.s
 var j=s.journey
 var key=[s.k,s.lv,s.serial,g.profiles.slot,s.policy.fuel,s.policy.chest,s.policy.protect,j.auto_care,g.book.arm(),s.opts.duplicate(),s.slots.duplicate(),g.fuel(),g.fog_speed(),int(j.food),s.inv[9],int(j.reserve*10),int(s.inv[11]*10),s.pending96.size()]
 if key!=forecast_key or g.menu_clock-forecast_at>=2.0 or g.menu_clock<forecast_at:
  forecast_key=key
  projection=g.profiles.OFFLINE.forecast(g)
  forecast_at=g.menu_clock
 return projection

func driver(p,advanced):
 var s=g.s
 var n=g.ui
 var a=g.book.battle.view
 var height=156 if advanced else 218
 var r=Rect2(0,62,960,height)
 n.draw_rect(Rect2(0,62,960,537),Color("14141d"))
 a.bg(n,"autodash",r,0.39)
 g.skin.mist(Rect2(0,62,515,height),Color("100f1afa"),Color("12101b00"),true)
 g.skin.mist(Rect2(621,62,339,height),Color("11101c00"),Color("10101bef"),true)
 g.skin.mist(Rect2(0,r.end.y-78,960,81),Color("18121a00"),Color("14141d"))
 var state=g.pilot() and not g.paused
 var active=g.profiles.eligible()
 g.ui_type(35,107,"驾驶策略",25,PAPER,true)
 var info="自动驾驶" if state else ("已暂停" if g.paused else "手动驾驶")
 n.draw_circle(Vector2(174,100),4,MINT if state else GOLD)
 g.ui_type(185,106,info,15,MINT if state else GOLD,true)
 g.ui_type(36,137,g.SCENES[g.area82()]+"   /   %.2f km"%s.d,15,DIM)
 # Put the explicit full-time control first in keyboard focus order.
 for j in [2,1,0]:
  var slot=Rect2(32+114*j,162 if advanced else 201,111,43)
  var label=["手动","仅小窗","全程自动"][j]
  var note=["你来决定沿途事件。武器仍然自动开火。","只在小窗启用自动驾驶。从小窗行驶中退出可离线挂机。","大窗和小窗均自动驾驶。行驶中退出即可离线挂机。"][j]
  g.slab(slot,g.set_pilot.bind(j),label,p.pilot==j,true,"",15,note)
 if advanced:
  g.slab(Rect2(752,160,171,42),g.toggle_policy94,"返回驾驶台",false,true,"left",15)
  return
 var about=range_preview()
 var prefix="≥ " if about.floor else ""
 var title="离线就绪" if active else ("等待上路" if g.pilot() else "离线未开启")
 g.ui_type(922,106,title,18,MINT if active else GOLD,true,1)
 g.ui_type(922,135,"按实际时间的 20% 行驶",14,PAPER,false,1)
 g.slab(Rect2(731,223,191,45),g.toggle_policy94,"驾驶规则",false,true,"gear",16,"设置开箱、补给与自动分解")
 var stats=[
  ["可行驶",prefix+"%.1f km"%about.km,s.inv[11]/12.0,GOLD,"fuel","按当前能耗估算"+("，含备用能源" if p.fuel else "，未计储备")+"。已计装备回能。"],
  ["预计时长",prefix+g.profiles.OFFLINE.duration(about.seconds),s.journey.driver/100.0,MINT,"face","表针为驾驶员生命。饥饿和黑雾可能导致提前停车。"],
  ["沿途补给",("未启用" if not g.book.auto_arm() and s.n>0 else ("本次跳过" if p.chest==0 else ("约 %d 箱"%about.boxes))),clampf(s.get("progress96",0.0)/10.0,0,1),Color("8fd7f5"),"pouch","距下一次搜索 %.1f km。离线行驶每 10 km 搜索一次。"%(10.0-s.get("progress96",0.0))]]
 for j in 3:
  var x=30+j*304
  var stat=stats[j]
  dial(Vector2(x+59,359),stat[2],stat[3],stat[4])
  g.ui_type(x+130,348,stat[0],15,DIM,true)
  g.book.view.fit(x+128,386,stat[1],163,23,PAPER,true)
  if j:n.draw_rect(Rect2(x-7,320,1,78),Color("463f40"))
  if g.hot(Rect2(x,297,293,128)):g.hover_tip=stat[5]
 var arm=g.book.arm()
 var chest=arm and g.book.auto_arm() and p.chest!=0
 switcher(0,"pouch","回收臂",("仅稀有箱" if p.chest==2 or s.opts[0] else "自动开箱") if chest else ("已关闭" if arm else "击败拦路者"),chest,arm_toggle,"仅负责自动收取沿途物资" if arm else "击败黄昏收费站的拦路者可解锁",arm)
 switcher(1,"shield","危急停车","已开启" if p.protect else "关闭",p.protect,g.cycle_policy.bind("protect"),"耐久、生命过低或能源耗尽时暂停自动驾驶")
 switcher(2,"repair","自动维修",["关闭","耐久低于 40%","耐久低于 65%"][p.repair],p.repair>0,g.cycle_policy.bind("repair"),"自动驾驶时消耗维修包。库存 %d"%s.journey.kits)
 switcher(3,"fuel","自动补能","含储备 %.1f"%s.journey.reserve if p.fuel else "关闭",p.fuel,g.cycle_policy.bind("fuel"),"低能时切换储备能源。路过商人时可购买。")
 var foot=(about.risk + ("    ·    回收臂未启用" if not g.book.auto_arm() and s.n>0 else "")) if active else ("需解除暂停" if g.paused else ("回到公路行驶中退出，开始离线行车" if g.pilot() else ("小窗行驶中退出，可离线挂机" if p.pilot==1 else "启用自动驾驶后可离线行车")))
 g.ui_type(34,578,foot,14,GOLD if active and not p.protect else DIM)
 var count=g.profiles.ready_count()
 g.slab(Rect2(728,555,200,38),g.profiles.open,("领取补给   ×%d"%count if count else "档案与行车记录"),count>0,true,"book",14)

func arm_toggle():
 if not g.book.arm():return
 if g.s.policy.chest==0:
  g.s.policy.chest=1
  g.s.opts[1]=true
  g.save_game()
 else:g.switch_opt(1)
