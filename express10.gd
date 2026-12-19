extends RefCounted
const HONEY=Color("ffc169")
const PAPER=Color("fff1de")
const SKY=Color("8feccf")
const BLUE=Color("72caff")
const RED=Color("ff7258")
const DARK=Color("10101b")
const DIM=Color("d0c4bd")
const ROAD_TINT=["deaa93","be9891","7eb4c9","83bdfe","eb8a64","9493e0"]
const STOP=Rect2(959,360,205,57)
const FRONT=387
const LINE=213
const STEP=66
var d
var g
var b
var icons
var poles
var asphalt
var seen=-1
var frame
func init(owner):
 d=owner
 g=d.g
 b=d.b
 poles=g.view82.load_art("series/mile10/gantry")
 icons=g.view82.load_art("series/mile10/relayitems")
 asphalt=g.view82.load_art("series/mile10/motorway")

func scene(n,r):
 var a=b.area()
 if seen!=a:
  frame=g.view82.load_art("series/mile10/freight"+str(a))
  seen=a
 var size=frame.get_size()
 var width=minf(size.x,size.y*r.size.aspect())
 var height=width/r.size.aspect()
 n.draw_texture_rect_region(frame,r,Rect2((size.x-width)*0.23,(size.y-height)*0.45,width,height))
func sprite(n,i,x,y,size):
 var point=Vector2(x-size/2.0,y-size/2.0).round()
 n.draw_texture_rect_region(icons,Rect2(point,Vector2.ONE*size),Rect2((i%3)*112,(i/3)*112,112,112))

func panel():
 var a=b.area()
 var n=g.ui
 var x=d.selected
 var rec=d.records()
 var shelf=Rect2(596,141,340,172)
 scene(n,shelf)
 g.skin.mist(shelf,Color("13102000"),Color("10101aff"))
 g.box(n,596,152,81,27,Color("1c1b23ee"))
 g.ui_type(608,171,"公路急送",14,HONEY,true)
 g.ui_type(611,289,d.TITLE[a][x],19,PAPER,true)
 for j in 3:
  var r=Rect2(596+116*j,327,108,45)
  var unlocked=d.unlocked(j)
  var on=x==j
  var col=HONEY if on else (PAPER if unlocked else DIM)
  if on or g.hot(r):g.skin.mist(r,Color(col,0.20),Color(col,0.045))
  if unlocked:
   sprite(n,3,r.position.x+21,349,29)
   if rec[j]:
    for k in 3:g.skin.star(r.position.x+48+k*18,350,6,HONEY if rec[j]>k else Color("554741"))
   else:g.ui_type(r.position.x+42,355,"第%d单"%(j+1),15,col,true)
  else:
   g.skin.icon("lock",r.position.x+22,349,17,DIM)
   g.ui_type(r.position.x+43,355,"%d%%"%int(100*d.START[j]),15,col,true)
  g.box(n,r.position.x,371,108,2,col if on else g.IRON)
  g.bind_hit(r,d.inspect.bind(j),d.TITLE[a][j] if unlocked else d.locked(j))
 b.view.fit(598,402,d.CARGO[a][x],316,16,PAPER,true)
 b.view.fit(598,430,"W / S 换道收蓝箱，避开红色路障。",329,14,DIM)
 var part=[5,4,8][x]
 var word="首送   "+(b.rack.PARTS[part] if b.rack.level(part)<5 else "碎料 ×5")+"   情报 +%d"%ceili(b.need(a)*0.036) if not rec[x] else "可重跑    ·    二星保底稀有"
 b.view.gift_icon(["mod",part] if not rec[x] else ["item",[3,2,4][x]],612,460,26)
 b.view.fit(634,465,word,299,14,SKY,true)
 g.cockpit.icon(n,"fuel",Vector2(612,495),24)
 g.ui_type(632,501,"−%.2f"%d.fee(x),14,HONEY,true)
 g.ui_type(935,501,["能源组件","前装甲","涡轮"][x],14,DIM,false,1)
 var why=b.blocked(7)
 g.slab(Rect2(596,524,340,52),d.begin,"接受急送" if why=="" else why,true,why=="","turn" if why=="" else "lock",15,"行驶后用 W / S 换道收取蓝箱")

func briefing():
 var h=d.data()
 var a=b.area()
 var stage=h.stage
 var timer=g.s.age
 var initial=timer<0.01 and g.menu_clock-d.off_at>=3.0
 if initial:
  scene(g,Rect2(0,0,796,450))
  g.dash.mist(Rect2(512,0,286,450),Color("11111c00"),DARK,true)
  g.box(g,796,0,404,450,DARK)
  g.label82(702,53,"公路急送    /    第 %d 单"%(stage+1),16,HONEY)
  g.label82(700,103,d.TITLE[a][stage],29,PAPER)
  var y=151
  var part=""
  for ch in d.ASK[a][stage]:
   if g.font.get_string_size(part+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>450 and ch not in "。，、？！":
    g.label82(702,y,part,17,PAPER,0,false)
    part=""
    y+=28
   part+=ch
  g.label82(702,y,part,17,PAPER,0,false)
  g.box(g,703,212,451,1,Color("705947"))
  var first_lesson=stage==0 and h.boxes==0 and h.next==0 and d.records()[0]==0
  var lesson=["W / S 换道，收集 %d 个蓝箱"%h.target if first_lesson else "提前换道，收集 %d 个蓝箱"%h.target,
   "避开红色路障，或在撞上前按 E"]
  var lesson_count=1 if first_lesson else 2
  for j in lesson_count:
   sprite(g,3 if j==0 else 0,728,251+62*j,46)
   g.label82(770,258+62*j,lesson[j],17,SKY if j==0 else HONEY)
  g.road_btn(702,364,236,55,"出发    Enter",d.launch,"turn",true,true,17)
  g.road_btn(965,366,192,51,"折返    Esc",d.cancel,"left",false,true,15)
 else:
  g.box(g,0,0,1200,450,Color("0b0c158c"))
  g.cockpit.panel(g,Rect2(349,113,505,213))
  g.label82(600,172,"急送暂停",25,PAPER,0.5)
  g.label82(600,211,"蓝箱   %d / %d      ·      剩余 %.1f 秒"%[h.boxes,h.target,g.s.left],16,DIM,0.5)
  g.road_btn(378,244,209,54,"继续    E",d.launch,"turn",true,true,17)
  g.road_btn(605,244,220,54,"放弃急送   Esc",d.cancel,"left",false,true,15)
func scenery():
 var a=b.area()
 var h=d.data()
 var t=g.s.age
 var x=t*h.speed
 var skyarea=[0,1,2,3,4,5][a]
 var cold=Color(ROAD_TINT[a])
 g.view82.sky(g,skyarea,Rect2(0,0,1200,214),0.5+0.38*sin(t*0.11))
 g.dash.mist(Rect2(0,138,1200,82),Color("11111500"),Color("151519aa"))
 # Moving bridge parapet. Nearby markings run at road speed. The far
 # struts move slowly against the horizon to separate the three lanes.
 g.box(g,0,194,1200,20,Color("14131e"))
 g.box(g,0,195,1200,3,cold.darkened(0.34))
 for j in 16:
  var xx=roundf(j*91-fposmod(x*0.62,91.0))
  g.box(g,xx,193,6,21,Color("38303a"))
  g.box(g,xx,193,3,16,cold.darkened(0.44))
  g.box(g,xx+37,199,16,4,Color("ffbd5a"))
  g.box(g,xx+37,199,6,2,PAPER)
 var travel=x*0.43
 var assets=[[1,3,0,2,0,1],[3,0,0,1,2,3],[5,1,5,5,0,2],[0,5,1,3,5,2],[0,4,4,3,1,2],[1,5,3,0,2,5]][a]
 for j in range(-1,6):
  var xx=roundf(j*331-fposmod(travel,331.0))
  if xx<-116 or xx>1316:continue
  var k=posmod(floori(travel/331.0)+j,6)
  var elem=assets[k]
  var scale=[0.72,0.69,0.4,0.63,0.81,0.75][elem]
  var r=Rect2(roundf(xx-112*scale),roundf(194-178*scale),roundf(224*scale),roundf(184*scale))
  g.draw_texture_rect_region(poles,r,Rect2((elem%3)*224,(elem/3)*184,224,184),Color("d4c5be"))
  if elem==0:
   g.dash.light(xx+30,80,66,48,HONEY,0.45)
   g.dash.light(xx+30,80,23,11,PAPER,0.67)
 var row_offset=[5,5,689,345,5,689][a]
 for j in 4:
  var xx=j*736-roundf(fposmod(x*0.82,1472.0))
  if xx>1200 or xx+736<0:continue
  g.draw_texture_rect_region(g.view82.asphalt,Rect2(xx,182,-736 if j%2 else 736,32),Rect2(7,row_offset,1522,79),Color.WHITE.lerp(cold,0.4))
 for j in 2:
  var xx=j*1200-roundf(fposmod(x,1200.0))
  g.draw_texture_rect(asphalt,Rect2(xx,LINE,1200,222),false,Color.WHITE.lerp(cold,0.42))
 g.dash.mist(Rect2(0,LINE,1200,200),Color("13101b77"),Color("100e1900"))
 g.box(g,0,LINE,1200,3,Color(cold,0.68))
 g.box(g,0,408,1200,3,Color(cold,0.64))
 var lane=h.lane
 var top=LINE+lane*STEP
 var tint=SKY if h.barrier>0 or h.boost>0 else HONEY
 g.box(g,0,top,1200,STEP,Color(tint,0.066))
 g.dash.mist(Rect2(0,top,493,STEP),Color(tint,0.15),Color(tint,0.0),true)
 for j in 11:
  var xx=136*j-roundf(fposmod(x,136.0))
  for k in 2:
   g.box(g,xx,LINE+(k+1)*STEP,63,2,Color("ffefd87c"))
   g.box(g,xx+28,LINE+1+(k+1)*STEP,9,2,Color("19151b66"))
 for j in 3:
  var r=Rect2(0,LINE+j*STEP,1200,STEP)
  var pos=Vector2(36,r.get_center().y)
  var on=j==lane
  g.draw_circle(pos,18,Color("130f19e1"))
  if on:
   g.draw_arc(pos,18,0,TAU,32,tint,1.8)
   g.dash.icon("right",pos.x,pos.y,21,tint)
  else:
   var v=1 if j>lane else -1
   for off in [-3,3]:
    g.draw_polyline(PackedVector2Array([pos+Vector2(-7,off-3*v),pos+Vector2(0,off+3*v),pos+Vector2(7,off-3*v)]),DIM,2.0,true)
  if not h.hold and not g.paused:g.road_hits.append([r,d.choose_lane.bind(j)])

func driver(h,t):
 var x=FRONT-15
 var y=roundi(265+STEP*h.pos)
 var k=g.s.k
 var st=g.stage()
 var tex=g.art[g.car(k,st)]
 var v=tex.get_size().aspect()
 var w=minf(g.car_width()*0.73,88*v)*(0.96+0.03*h.pos)
 var rect=Rect2(roundf(x-w),y-roundf(w/v),roundf(w),roundf(w/v))
 if h.boost>0:rect.position.x+=5
 var shock=h.barrier>0 or h.boost>0
 var tone=SKY if h.barrier>0 else BLUE
 if shock:
  g.dash.light(x-w*0.46,y-24,w*1.8,154,tone,0.26)
  g.draw_arc(Vector2(x-26,y-31),57,-1.22,0.91,24,Color(tone,0.31),12,true)
  g.draw_arc(Vector2(x-26,y-31),57,-1.22,0.91,24,tone,3,true)
 if not g.reduced:
  for j in 9:
   var k1=fposmod(t*2.7+0.14*j,1)
   var p=Vector2(x-w*0.92-k1*115,y-4-sin(k1*PI)*(4+j*3))
   g.draw_line(p,p+Vector2(5+j,1),Color(tone if shock else DIM,0.42*(1-k1)),2.3)
 if g.shake!=Vector2.ZERO:rect.position+=g.shake
 g.draw_vehicle(g,rect,true)
 g.box(g,FRONT,y-29,2,34,Color(PAPER,0.5))
 g.box(g,FRONT-3,y-31,9,3,HONEY)
 g.box(g,FRONT-3,y+4,9,3,HONEY)

func markers(h,t):
 var at=FRONT
 var warn=0.0
 for i in range(h.next,mini(h.next+4,h.rows.size())):
  var row=h.rows[i]
  var eta=row[0]-t
  var xx=roundf(at+h.speed*eta)
  if xx>1265:break
  for j in 3:
   var tile=row[j+1]
   if tile<0:continue
   var y=LINE+STEP*j
   var bad=tile<3
   var c=RED if bad else (BLUE if tile==3 else (HONEY if tile==4 else SKY))
   var size=[62,50,51,62,43,46,45,45,50][tile]
   if j==h.lane and eta<1.05 and i==h.next:
    g.dash.mist(Rect2(at,y+4,xx-at,56),Color(c,0.009),Color(c,0.23),true)
    if bad:warn=eta
    g.box(g,xx-27,y+58,55,2,c)
   var y0=y+34
   g.shadow(g,Vector2(xx,y+57),size*0.5,4)
   if not bad and not g.reduced:y0-=4+sin(t*5.4+0.87*i)*3
   g.dash.light(xx,y0,96,71,c,0.40 if bad else 0.56)
   sprite(g,tile,xx,y0,size)
   if bad:g.dash.light(xx+3,y0-(22 if tile==0 else 1),38,34,RED,0.60 if g.reduced else 0.56+0.3*sin(t*17))
 if warn>0 and h.barrier<=0 and h.boost<=0 and h.go<=0:
  g.box(g,502,136,185,35,Color("15121eeb"))
  g.cockpit.icon(g,"warn",Vector2(523,153),28)
  g.label82(548,159,"换道避开" if h.cool>0 or warn>0.70 else "换道 / E 撞开",16,RED)
 for hit in d.events:
  var age=t-hit[0]
  if age>0.66:continue
  var loc=Vector2(at+9,245+STEP*hit[1])
  var fade=1.0-smoothstep(0.41,0.66,age)
  var c=hit[4]
  var y=roundf(loc.y-43-age*61)
  g.box(g,loc.x-62,y-20,170,27,Color(DARK,0.78*fade))
  g.label82(loc.x+23,y,hit[3],15,Color(c,fade),0.5)
  if g.reduced:continue
  for j in 11:
   var p=loc+Vector2.RIGHT.rotated(TAU*j/11.0)*(53+7*j)*age*2+Vector2(-age*94,age*age*120)
   g.box(g,p.x,p.y,4+j%3,3,Color(c,fade*0.97))

func controls_card():
 var h=d.data()
 g.box(g,0,0,1200,450,Color("0c0c16ae"))
 g.cockpit.panel(g,Rect2(293,50,614,351))
 g.label82(326,98,"急送指南",19,HONEY)
 g.label82(873,98,"已暂停    /    蓝箱 %d / %d"%[h.boxes,h.target],14,DIM,1)
 var items=[
  [3,"W / S","按上下键或点击车道，收够蓝箱才能送达。"],
  [0,"E","快撞上时开脉冲，精准撞开额外得 2 零件。"],
  [5,"护板","撞车会损失护板，捡到盾牌可补回一块。"],
  [4,"补给","电池重置脉冲，蓝色箭头可破障 2 秒。"]]
 for i in items.size():
  var y=140+i*46
  sprite(g,items[i][0],347,y,39)
  g.label82(389,y+6,items[i][1],15,HONEY)
  g.label82(480,y+6,items[i][2],15,PAPER,0,false)
 g.road_btn(475,323,250,48,"返回急送    F1",d.help,"left",true,true,15)

func draw():
 var h=d.data()
 if d.controls:
  scenery()
  driver(h,g.s.age)
  g.road_hits.clear()
  controls_card()
  return
 var t=g.s.age
 if h.hold and t<0.01 and g.menu_clock-d.off_at>=3.0:
  briefing()
  return
 scenery()
 driver(h,t)
 markers(h,t)
 g.dash.mist(Rect2(0,0,1200,117),Color("11111cf9"),Color("14142000"))
 g.dash.mist(Rect2(0,0,1200,64),Color("0e0d17ec"),Color("12111b00"))
 g.label82(28,38,d.TITLE[b.area()][h.stage],24,PAPER)
 sprite(g,3,258,30,46)
 g.label82(295,37,"%d / %d"%[h.boxes,h.target],20,SKY if h.boxes>=h.target else PAPER)
 var q=clampf(t/h.duration,0,1)
 g.box(g,427,29,345,5,Color("504546"))
 g.box(g,427,29,345*q,5,HONEY)
 g.cockpit.cut(g,"signal",6,Vector2(427+345*q,28),27)
 g.label82(804,37,"%02d 秒"%ceili(g.s.left),17,PAPER)
 for i in h.guard:
  var x=927+i*24
  var tint=SKY if i<h.armor else Color("494149")
  g.draw_colored_polygon(PackedVector2Array([Vector2(x+6,21),Vector2(x+21,21),Vector2(x+15,39),Vector2(x,39)]),tint)
 if h.chain>=3:
  g.dash.light(90,84,215,65,DARK,0.72)
  g.label82(30,87,"%d 连收"%h.chain,18,HONEY)
 if h.hold:briefing()
 elif g.paused:
  g.box(g,0,0,1200,450,Color("0b0c1491"))
  g.road_btn(476,197,248,56,"继续急送  空格",g.pause_run,"start",true)
 else:
  g.box(g,0,413,1200,37,Color("12111c"))
  g.cockpit.keycap(g,Vector2(33,431),"W")
  g.cockpit.keycap(g,Vector2(62,431),"S")
  g.label82(86,437,"换道",15,PAPER)
  g.label82(161,437,"或点击车道",14,DIM,0,false)
  var show_pulse=h.stage>0 or h.next>1 or d.records()[0]>0
  if not show_pulse and h.next==1 and h.next<h.rows.size() and h.rows[h.next][0]-t<0.71:show_pulse=true
  var r=Rect2(420,413,331,37)
  if show_pulse:
   g.cockpit.keycap(g,Vector2(445,432),"E")
   var label="撞开路障   碎料 +1" if h.cool<=0 else "脉冲冷却 %.1f 秒"%h.cool
   g.label82(472,437,label,15,SKY if h.cool<=0 else DIM)
   g.box(g,625,429,113,5,Color("49414a"))
   var wait=4.8-0.35*int(g.s.eq[2])-0.1*b.area()
   g.box(g,625,429,113*(1-clampf(h.cool/wait,0,1)),5,SKY)
   g.road_hits.push_front([r,d.pulse])
  g.cockpit.road_link(Rect2(782,413,165,37),"指南   F1",d.help,"compass",DIM,14)
  g.cockpit.road_link(Rect2(1009,413,170,37),"折返   Esc",d.cancel,"left",DIM,14)
  var btn=Rect2(1127,6,57,45)
  if btn.has_point(g.cockpit.cursor()):g.dash.light(1156,29,68,57,HONEY,0.40)
  g.cockpit.icon(g,"pause",Vector2(1156,28),29)
  g.road_hits.push_front([btn,g.pause_run])
  if h.go>0:
   g.dash.light(600,143,278,121,DARK,0.77)
   g.label82(600,156,"准备" if h.go>0.65 else "出发！",31,PAPER,0.5)
  elif t<3.1 or (t<4.5 and h.stage>0):
   g.dash.light(621,115,442,77,DARK,0.73)
   var prompt="按 W 换到上方车道，收下蓝箱" if h.stage==0 and h.boxes==0 else "提前换道，接触路障前按 E 可撞开"
   g.label82(616,122,prompt,17,PAPER,0.5)
