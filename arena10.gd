extends RefCounted
# A single contact sample drives the silhouette, click target, muzzle line and number.
const SHEETS=["","chain","crow","tick","spike","mauler","fox","larva"]
const RADIUS=[64,73,56,56,73,88,65,59]
const SKY=Color("8fe8ce")
const PAPER=Color("fff3df")
const HONEY=Color("ffc466")
const RED=Color("ff8461")
const DIM=Color("d1c9bc")
const DARK=Color("10121df0")
const ART=["toll","rail","glade","plant","furnace","tunnel"]
const MACHINES=["wrecker","","","","train","convoy"]
const WIDTH=[380,258,263,258,440,391]
var battle
var b
var g
const BEASTS=["","railguard","hive","stormguard","",""]
const WING_SCALE={"crow":1.12,"larva":1.10,"hive":1.13,"owl":1.16}
const RUN_SCALE=[0.5,0.57,0.47,0.48,0.57,0.73,0.50,0.47]
const PACE=[2.25,2.42,3.5,2.9,2.17,1.87,2.90,3.55]
const RESCUED=["bus","postbike","timber","clinic","caster","relay"]
var pics={}
func init(driver):
 battle=driver
 b=driver.b
 g=driver.g
 for k in RESCUED+b.hunt.KEY+["coatroom","autodash","rims","wrecker","train","convoy","glade","tunnel","furnace","coast","dawnpass","garage","nest","toll","shelter","map","driver","railguard","stormguard","hive"]+SHEETS.slice(1):
  pics[k]=g.view82.load_art("series/mile10/"+k)
 for k in b.hunt.KEY+["railguard","stormguard","hive"]+SHEETS.slice(1):
  pics["stride_"+k]=g.view82.load_art("series/mile10/stride_"+k)
 for j in 6:pics["region"+str(j)]=g.view82.load_art("series/mile10/region"+str(j))
 for j in 3:pics[["school","rail","plant"][j]]=g.east.view.scene[j+1]

func bg(n,key,r,focus=0.5,tint=Color.WHITE):
 var tx=pics[key]
 var sz=tx.get_size()
 var w=minf(sz.x,sz.y*r.size.aspect())
 var h=w/r.size.aspect()
 n.draw_texture_rect_region(tx,r,Rect2(roundf((sz.x-w)*0.5),roundf((sz.y-h)*focus),w,h),tint)

func scenery(i,a):
 if i==7:return ["dawnpass","rail","glade","plant","furnace","coast"][a]
 if i==6:return ["nest","rail","glade","plant","furnace","tunnel"][a]
 if i==4:return ART[a]
 if i==1:return ["school","rail","glade","plant","furnace","tunnel"][a]
 if i==5:return "shelter" if a==0 else ART[a]
 if i in [2,3] and a==0:return "garage" if i==2 else "nest"
 if i==2:return ["garage","rail","garage","plant","furnace","tunnel"][a]
 return ["nest","nest","glade","nest","glade","tunnel"][a]

func ground():
 var s=g.s
 var end=s.event=="回执"
 var h=b.data().receipt if end else battle.state()
 var a=b.area()
 var key=scenery(h.kind,a)
 if end and h.first:key="dawnpass" if a==0 else ("coast" if a==5 else key)
 var crop=0.70 if key in ["glade","toll","garage","nest","dawnpass"] else 0.68
 bg(g,key,Rect2(-12,34,1224,401),crop)
 if key in ["plant","rail","school"]:g.motion.arena(["school","rail","plant"].find(key))
 else:
  g.dash.mist(Rect2(-12,303,1224,119),Color("12122100"),Color("1211249a"))
  g.box(g,-9,384,1220,2,Color("d4bd8133"))
  for j in 8:
   var x=165*j-54
   g.box(g,x,395,96,3,Color("ffc56b64"))
   g.box(g,x+5,396,21,2,Color("493142af"))
 if end and h.first and a==0:
  var u=1.0 if g.reduced else smoothstep(0.0,1.0,(g.menu_clock-b.end_at)/2.6)
  var p=Vector2(658,302)
  var e=p+Vector2(235,0).rotated(-1.46*u)
  g.draw_line(p,e,Color("252033"),13)
  g.draw_line(p,e,Color("ffeaca"),8)
  for j in 8:g.draw_line(p.lerp(e,(j+0.03)/8.0),p.lerp(e,(j+0.47)/8.0),Color("c3442b"),8)
  g.box(g,645,291,24,75,Color("232130"))
  g.box(g,647,295,19,57,Color("b26334"))
  g.dash.light(658,290,58,44,SKY,0.56)
 if not g.reduced and not end:
  for j in 26:
   var x=fposmod(184.0*j-g.t*(16+j%4),1210)
   var y=335-fposmod(j*137+g.t*(14+3*(j%4)),233.0)
   var c=SKY if a in [2,3,5] else HONEY
   g.box(g,roundf(x),roundf(y),2,2,Color(c,0.58+sin(g.t*3.1+j*4.5)*0.27))

func bus(x,y,width,lit=true):
 var district=b.area()
 var transport=pics[RESCUED[district]]
 if district==1:width*=0.71
 if not g.reduced:y+=roundf(1.3*sin(g.t*13))
 var h=width/transport.get_size().aspect()
 g.shadow(g,Vector2(x,y),width*0.48,6)
 g.draw_texture_rect(transport,Rect2(roundf(x-width*0.5),roundf(y-h),width,h),false)
 if lit:
  g.dash.light(x+width*0.459,y-h*0.28,64,32,HONEY,0.7)
  g.dash.light(x-width*0.49,y-h*0.27,26,22,RED,0.56)

func car_x():
 if not battle.active():return 480.0
 var h=battle.state()
 if h.kind==4:return 478.0 if b.area() in [0,4,5] else 775.0
 if h.kind==5:return 731.0
 if h.kind==6:return 855.0
 return 846.0 if h.kind in [1,2,3] or h.serial>=3 else 733.0
func forward(f):
 return f.boss and b.area() in [0,4,5]

func feet(f):
 var front=forward(f)
 var sign_x=1 if front else -1
 var h=battle.state()
 var kind=f.type
 var boss=f.boss
 var a=b.area()
 var quarry=b.hunt.leader(f)
 var reach=(WIDTH[a]*0.5-14 if front else 90.0) if boss else RADIUS[kind]*0.68
 if quarry:reach=88
 var contact=g.cx+sign_x*(g.car_width()*0.45+reach)
 var base=952.0 if front else (309.0 if boss else g.cx-g.car_width()*0.45-147.0)
 var lane=f.lane
 var amount=1.0
 var py=381.0
 if not boss:
  if h.kind==6:
   base=[470.0,285.0,152.0,61.0,99.0][mini(4,lane)]
   py-=[0,40,7,46,28][mini(4,lane)]
  elif h.kind==4:
   if b.area() in [0,4,5]:
    base=169.0 if lane%2==1 else 65.0
   else:base=490.0 if lane%2==1 else 122.0
   py-=8 if lane<3 else 44
  else:
   var spacing=clampf((base-75.0)/4.0,86,124)
   base=maxf(60.0,base-lane*spacing)
   py-=[0,36,5,44,10][mini(4,lane)]
  if kind in [2,7]:py-=47
 var enter=clampf(f.age/(1.48 if boss else (0.82 if kind in [2,6,7] else 1.03)),0,1)
 var start=1390.0 if front else -132.0
 var x=lerpf(start,base,1.0-pow(1-enter,3))
 if not g.reduced:
  var phase=stride_phase(f)
  if kind in [2,7,10]:
   py-=9+sin(f.age*5+lane*1.7)*7+sin(phase*TAU-1.6)*5
  elif not front:
   var stride=0.5+0.5*cos(phase*TAU)
   py-=stride*(5.0 if boss else [4,6,5,2,4,4,8,6][kind])
   x+=sin(phase*TAU)*3.5
   # Stride along separate arcs between telegraphs. Never put the feet on
   # the rail in the distance. Entering enemies settle into their own lane.
   var flow=smoothstep(0.92,1.46,f.age)*smoothstep(0.51,1.75,f.at)*(1.0-clampf(f.reel*4.0,0,1))
   x+=flow*(sin(f.age*1.76+lane*2.5)*(35.0 if boss else 21.0)+10.0*sin(f.age*3.1+lane))
   py+=flow*(3.5*sin(f.age*2.17+lane))
  else:
   py-=absf(sin(f.age*10.3))*2.0+f.kick*1.5
  x+=sign_x*(sin(f.age*3.2+lane)*5+f.kick*6+f.reel*13)
  if front and a!=4:
   x+=sin(f.age*1.5)*21.0*smoothstep(0.54,1.7,f.at)
 var aggro=clampf((1.05-f.at)/0.62,0.0,1.0)
 if not g.reduced:
  x+=sign_x*aggro*(16 if boss else 13)
  if front:py+=aggro*3.0
  if boss and a==1:py+=aggro*4.0
 if f.at<=0.43 or f.reel>0:
  var hit=smoothstep(0.0,1.0,1.0-f.at/0.43) if f.at<=0.43 else f.pull*smoothstep(0.0,1.0,f.reel/0.4)
  if boss and ((a==0 and h.phase>0) or a in [3,4,5]):amount=0.14
  x=lerpf(x,contact,hit*amount)
  if not front and not (boss and a==1):
   py=lerpf(py,353 if not boss else 369,hit*amount)-sin(PI*hit)*(28 if g.reduced else 56)*amount
 return Vector2(roundf(x),roundf(py))

func center(f):
 if f.is_empty():return Vector2.ZERO
 var p=feet(f)
 if not f.boss:return p+Vector2(10,-43)
 return p+[Vector2(-144,-84),Vector2(44,-87),Vector2(32,-83),Vector2(46,-85),Vector2(-135,-92),Vector2(84,-140)][b.area()]

func sprite(n,key,p,frame,scale_factor=1.0,alpha=1.0,flash=0.0,flip=false):
 var tex=pics[key] if key not in ["rail_beast","deer"] else g.east.view.kings[1 if key=="rail_beast" else 2]
 var sz=Vector2(288,204)*scale_factor
 var dest=Rect2((p-Vector2(144,198)*scale_factor).round(),sz.round())
 if flip:dest.size.x=-dest.size.x
 n.draw_texture_rect_region(tex,dest,Rect2(frame%3*288,int(frame/3)*204,288,204),Color(1+flash,1+flash,1+flash,alpha))

func king(n,a,p,frame=0,scale_factor=1.0,alpha=1.0,flash=0.0):
 if MACHINES[a]!="":
  var car=pics[MACHINES[a]]
  var w=WIDTH[a]*scale_factor
  var h=w/car.get_size().aspect()
  var origin=(p-Vector2(w*0.5,h)).round()
  n.draw_texture_rect(car,Rect2(origin,Vector2(w,h).round()),false,Color(1+flash,1+flash,1+flash,alpha))
  var pen=g.dash if n==g else g.skin
  var loc=origin+Vector2(w*[0.42,0,0,0,0.13,0.71][a],h*[0.125,0,0,0,0.45,0.185][a])
  var tint=Color("c682ff") if a==5 else Color("ff421b")
  var pulse=0.51 if g.reduced else 0.51+sin(g.t*7)*0.24
  pen.light(loc.x,loc.y,52*scale_factor,41*scale_factor,tint,pulse*alpha)
  pen.light(loc.x,loc.y,18*scale_factor,16*scale_factor,PAPER,0.5*alpha)
 else:sprite(n,["","railguard","hive","stormguard","",""][a],p,frame,scale_factor,alpha,flash)

func stride_phase(f):
 var pace=([1.6,1.75,2.40,1.98,1.5,1.5][b.area()] if f.boss else PACE[f.type])
 if f.get("quarry",false):pace=[2.22,2.52,2.5,1.66,1.97,2.14][b.area()]
 return fposmod(f.age*pace+f.lane*0.38,1)

# The machines use separate hubs on the near axles. Compress the horizontal
# axis after rotating the circular artwork, keeping tread inside its wheel well.
const AXLES=[
 [[186,240,39,47,0],[408,241,36,44,1],[484,242,34,43,1]],[],[],[],
 [[211,179,28,28,3],[301,179,29,29,3],[366,179,29,29,3],[431,179,29,29,3],[496,179,29,29,3]],
 [[160,255,37,41,2],[243,255,37,41,2],[397,255,37,41,2],[482,255,37,41,2]]
]
func drive_machine(f,p,alpha):
 if g.reduced or alpha<1.0:return
 var a=b.area()
 var scale=WIDTH[a]/560.0
 var base=p-Vector2(WIDTH[a]*0.5,pics[MACHINES[a]].get_height()*scale)
 var turn=(p.x-950.0)/29.0
 if a==4:turn-=f.age*0.92
 var link=[]
 if a==4:
  for x in [257,335,398,464]:
   g.draw_line(base+Vector2(x-12,178)*scale,base+Vector2(x+12,178)*scale,Color("150e0e"),10.0)
 for hub in AXLES[a]:
  var q=base+Vector2(hub[0],hub[1])*scale
  var angle=turn if a==4 else turn*44.0/hub[3]-0.1*absf(sin(f.age*2.1))
  var dim=Vector2(hub[2],hub[3])*(scale/48.0)
  var v=Vector2.RIGHT.rotated(angle)
  g.draw_set_transform_matrix(Transform2D(v*dim,v.rotated(PI/2)*dim,q))
  g.draw_texture_rect_region(pics["rims"],Rect2(-48,-48,96,96),Rect2(16+128*hub[4],16,96,96))
  g.draw_set_transform(Vector2.ZERO)
  if a==4:link.append(q+v*8.5)
 if a==4:
  link.insert(0,base+Vector2(190,177)*scale)
  g.draw_polyline(link,Color("170e12"),8.0)
  g.draw_polyline(link,Color("995326"),5.0)
  g.draw_polyline(link,Color("edaf62"),1.5)
  for q in link:
   g.draw_circle(q,4,Color("402128"))
   g.draw_circle(q,2.4,Color("ffc074"))
 if a==0:
  var vent=base+Vector2(274,37)*scale
  for j in 10:
   var t=fposmod(j*0.17+f.age*0.88,1)
   var q=vent+Vector2(33*t+sin(j)*5,-72*t)
   g.draw_circle(q,3.0+11*t,Color("34242a",0.44*(1.0-t)))
 if f.at<1.05 or f.reel>0 or f.age<1.54:
  var z=base+Vector2(12,0)*scale+Vector2(0,p.y-base.y-14)
  for j in 10:
   var t=fposmod(j*0.19+f.age*2.1,1)
   var q=z+Vector2(t*(31+11*j),-sin(t*PI)*(6+1.7*j))
   g.draw_line(q,q+Vector2(7.0,2.4*t-1.0),Color("ffb348",0.91*(1.0-t)),2.0)

func paint_foe(f,p,frame,alpha,phase=0.0):
 var glow=0.0 if g.reduced or frame==5 else f.kick*0.6
 var key=""
 var scale_factor=1.0
 if f.get("quarry",false):
  key=b.hunt.KEY[b.area()]
  scale_factor=0.91
 elif f.boss:
  key=BEASTS[b.area()]
  if key=="":
   king(g,b.area(),p,frame,1.0,alpha,glow)
   drive_machine(f,p,alpha)
   return
 elif f.type==0:
  var state=["run","run","windup","strike","hurt","dead"][frame]
  match frame:
   2:phase=(1.05-f.at)/0.62
   3:phase=1.0-f.at/0.43
   4:phase=1.0-f.reel/0.4 if f.reel>0.0 else 1.0-f.kick
  g.beast.paint(g,0,p,state,phase,glow,alpha)
  return
 else:
  key=SHEETS[f.type]
  scale_factor=RUN_SCALE[f.type]
 if frame<2 and not g.reduced:
  frame=mini(5,int(phase*6))
  scale_factor*=WING_SCALE.get(key,0.974)
  key="stride_"+key
 sprite(g,key,p,frame,scale_factor,alpha,glow)

func cable(a,z,slack,c,linked=false):
 var last=a
 for j in 26:
  var u=(j+1.0)/26.0
  var p=a.lerp(z,u)+Vector2(0,slack*sin(u*PI))
  g.draw_line(last,p,Color("15131e"),7)
  g.draw_line(last,p,Color("705343") if j%2 else c,3)
  if j%2==0:g.draw_line(last-Vector2(0,2),p-Vector2(0,2),Color("f8d68c"),1)
  last=p
 if linked:
  g.dash.light(z.x,z.y,57,48,c,0.52)
  g.cockpit.cut(g,"prize",0,z,33)

func foe(f):
 var h=battle.state()
 var p=feet(f)+g.shake
 var boss=f.boss
 var phase=stride_phase(f)
 var frame=0 if phase<0.54 or g.reduced else 1
 if f.at<=0.43:frame=3
 elif f.at<=1.05:frame=2
 elif f.reel>0.11 or f.kick>0.54:frame=4
 var a=b.area()
 var first=battle.earliest()
 if not g.reduced and not boss and f.type not in [2,7] and f.age>0.5 and f.at>0.65 and f.reel<=0:
  for j in 3:
   var dust=fposmod(phase+j*0.36,1)
   var u=Vector2(p.x-RADIUS[f.type]*0.55-dust*55,p.y-3-24*dust)
   g.box(g,u.x,u.y,6+j*2,3+j,Color("ba9373",sin(PI*dust)*0.29))
 var warning=f.at<=1.05 and not first.is_empty() and f.id==first.id
 var span=WIDTH[a]*0.41 if boss else (98.0 if b.hunt.leader(f) else RADIUS[f.type]*0.84)
 var flight=f.type in [2,7,10]
 var airborne=frame==3 or f.reel>0.0
 var ground_y=381 if boss else minf(381.0,p.y+(58 if flight else 4))
 if airborne:ground_y=381 if f.lane==0 else 359
 g.shadow(g,Vector2(p.x,ground_y),span*(0.67 if flight else 1.0),4 if airborne or flight else 6)
 if warning:
  g.dash.light(p.x,p.y-26,span*3.1,96,RED,0.32)
  var w=span*(1.0-clampf(f.at/1.05,0,1))
  g.box(g,p.x-w,p.y+3,2*w,2,RED)
 paint_foe(f,p,frame,1.0,phase)
 var loc=center(f)+g.shake
 var size=190 if boss else (151 if b.hunt.leader(f) else 99)
 var r=Rect2(p.x-span,p.y-size,span*2,size)
 if not g.mini:g.road_hits.push_front([r,battle.select.bind(f.id)])
 if boss:
  if a==1 and f.at<1.3:
   var z=p+Vector2(96,-83)
   g.dash.light(z.x,z.y,113,80,RED,0.5)
   if not g.reduced:
    for j in 7:
     var t=fposmod(j*0.281+g.t*1.54,1)
     g.box(g,p.x-88-t*113,p.y-10-17*sin(t*PI),11,3,Color("ffe597",1-t))
  if a==2:
   var z=p+Vector2(7,-79)
   g.dash.light(z.x,z.y,86,83,HONEY,0.24 if f.at>1.3 else 0.64)
  if a==0:
   var z=Vector2(g.cx+g.car_width()*0.38,336)+g.shake
   if h.phase>0 and (h.link>0 or f.at<=1.15):
    var u=1.0 if h.link>0 else smoothstep(0.0,1.0,1.0-f.at/1.15)
    cable(loc,loc.lerp(z,u),5 if h.link>0 else 33,HONEY,true)
   if h.link>0 or h.weaken>0:
    g.draw_arc(loc,22,0,TAU,30,SKY if h.weaken else HONEY,2,true)
    g.dash.light(loc.x,loc.y,94,83,RED,0.49)
  elif a==3 and f.at<1.10:
   var z=Vector2(g.cx,274)
   g.dash.light(z.x,z.y,221,155,SKY,0.52)
   if not g.reduced and f.at<0.46:g.motion.lightning(loc,z,1-f.at/0.46,false)
  elif a==4:
   var smoke=p+Vector2(-87,-143)
   if not g.reduced:
    for j in 12:
     var v=fposmod(j*0.13+g.t*0.85,1)
     g.draw_circle(smoke+Vector2(v*70,-v*66+sin(j)*7),4+14*v,Color("dec6a7",0.22*(1-v)))
  elif a==5 and not g.reduced:
   var v=fposmod(g.t*0.68,1)
   g.draw_arc(loc,15+v*70,PI*1.04,TAU,24,Color("d7adff",0.48*(1-v)),2)
  if h.focus==f.id and h.foes.size()>1:g.dash.edge(Rect2(loc-Vector2(25,21),Vector2(50,42)),HONEY)
  return
 if b.hunt.leader(f):
  if r.has_point(g.cockpit.cursor()) or h.focus==f.id:g.dash.edge(r.grow(-7),RED if warning else HONEY)
  return
 var x=clampf(p.x,58,1140)
 var y=clampf(p.y-(125 if f.type==5 else 108),166,275)
 var focus=h.focus==f.id and h.foes.size()>1
 var leader=battle.siege.leader(f)
 var title=battle.action(f)+" !" if warning else battle.name_of(f)
 var hover=r.has_point(g.cockpit.cursor())
 if warning or focus or leader or hover or h.foes.size()==1:
  g.dash.light(x,y-12,147,54,Color("090d18"),0.95)
  g.label82(x,y-7,title,14,RED if warning else (HONEY if focus or leader else PAPER),0.5)
 if leader:
  g.cockpit.cut(g,"hazards",6,Vector2(x-50,y+2),26)
  g.box(g,x-39,y-2,78,9,Color("cf854c"))
 if hover:g.dash.edge(r.grow(-4),HONEY)
 g.box(g,x-36,y,72,5,Color("130f19"))
 g.box(g,x-35,y+1,70*clampf(f.hp/f.max,0,1),3,RED)
 if focus:
  g.draw_colored_polygon(PackedVector2Array([Vector2(x-4,y-30),Vector2(x+4,y-30),Vector2(x,y-25)]),HONEY)

func behind():
 if not battle.active():return
 var h=battle.state()
 if h.kind==5:
  bus(1024,319,268)
  g.dash.light(1044,344,255,44,DARK,0.84)
  g.label82(1025,350,"后车  %d%%"%h.escort,15,SKY if h.escort>40 else RED,0.5)
 if h.link>0 and h.kind!=4:
  var f=battle.focus()
  if not f.is_empty():cable(center(f),Vector2(g.cx-g.car_width()*0.41,348),15,HONEY)

func actors():
 if battle.active():
  var group=battle.group().duplicate()
  # Draw the far lane first. Its label and hit box must follow its sprite.
  group.sort_custom(func(v,w):return feet(v).y<feet(w).y)
  for f in group:
   if f.hp<=0 or f.age<0 or feet(f).x<-60 or feet(f).x>1280:continue
   foe(f)
 for k in range(battle.ghosts.size()-1,-1,-1):
  var rec=battle.ghosts[k]
  var u=(g.t-rec[2])/0.46
  if u>=1.0 or g.reduced:
   battle.ghosts.remove_at(k)
   continue
  var delta=42.0 if forward(rec[0]) else -43.0
  var pos=rec[1]+Vector2(delta*u,-14*sin(u*PI))
  paint_foe(rec[0],pos,5,1.0-smoothstep(0.32,1.0,u),u)
 battle.siege.draw_volley()
 b.decoy.sparks()
 if battle.active():
  b.decoy.target_marker()
  battle.siege.draw()
  var p=(g.t-battle.pulse)/0.34
  if p>=0 and p<1 and not g.reduced:
   g.draw_arc(battle.pulse_at,13+70*p,0,TAU,36,Color(SKY,1-p),2.6,true)
   g.dash.light(battle.pulse_at.x,battle.pulse_at.y,226,160,SKY,0.32*(1-p))

func paint_ui():
 var s=g.s
 var a=b.area()
 var h=battle.state()
 var king=battle.first()
 var f=battle.earliest()
 var tracking=h.kind==6
 if tracking:king=battle.lookup(1)
 var boss=h.kind==4
 var remaining=maxi(0,ceili(s.left))
 g.dash.corner(Rect2(0,49,419,108),DARK)
 var title=b.name_at(h.kind) if h.kind!=0 else ("精英来袭" if h.rival>=0 else ("公路追击" if not h.risk else "深雾追击"))
 if b.decoy.active():title=b.decoy.TITLE[a]
 g.label82(24,80,"悬赏追缉" if tracking else title,18,HONEY)
 if b.decoy.active():
  g.label82(23,110,"第 %d / 5 波    ·    余 %d 秒"%[h.wave+1,remaining],15,PAPER)
  b.decoy.board(h)
 elif tracking:g.label82(23,110,b.hunt.RISK[a]+"    /    %d 秒"%remaining,15,PAPER)
 elif boss:
  g.label82(23,110,battle.PHASE_NAMES[a][h.phase]+"    /    %d 秒"%remaining,15,RED if remaining<15 else PAPER,0,false)
 elif h.kind>0:g.label82(24,108,"第 %d / %d 波　·　余 %d 秒"%[h.wave+1,battle.waves(),remaining],15,PAPER)
 else:
  var msg=battle.ADVICE[f.type] if not f.is_empty() else ""
  g.label82(24,108,msg,15,PAPER,0,false)
 if not king.is_empty():
  g.dash.mist(Rect2(362,49,483,100),Color("10101df4"),Color("100e1d00"))
  var health=clampf(king.hp/king.max,0.0,1.0)
  g.label82(600,82,b.hunt.NAMES[a] if tracking else b.BOSS[a],23,PAPER,0.5)
  g.label82(390,81,"破绽 %d/2"%mini(2,h.broken) if tracking else "%02d / 03"%(1+h.phase),14,HONEY)
  g.label82(812,81,"%d%%"%ceili(health*100),16,PAPER,1)
  g.box(g,386,93,429,12,Color("1d1521"))
  g.box(g,388,95,425*health,7,RED if h.weaken<=0 else SKY)
  for split in ([] if tracking else [0.32,0.68]):g.box(g,388+425*split,94,3,10,Color("2b1922"))
  var effect="钢索绷紧　·　对准绞盘" if h.link>0 else ("弱点暴露　%.1f 秒"%h.weaken if h.weaken>0 else "")
  if h.flare>0:effect="信号棒　%.1f 秒"%h.flare
  if h.special>0:
   battle.siege.tell()
  elif effect!="":
   g.dash.light(600,121,320,57,DARK,0.82)
   g.label82(600,129,effect,15,SKY if h.link<=0 else HONEY,0.5)
 elif not b.decoy.active() and h.foes.size()>1 and not g.mini and h.kind!=4 and b.data().guide and b.row().herd<5:
  g.dash.mist(Rect2(436,49,322,63),Color("160e1edc"),Color("1a0c1900"))
  g.label82(598,81,"点击敌人或按 Tab 切换目标",14,PAPER,0.5,false)
 if h.spawn>0 and h.foes.is_empty() and not b.decoy.active():
  g.dash.light(602,194,379,119,DARK,0.87)
  g.label82(600,202,"第 %d 波"%[h.wave+1],23,PAPER,0.5)
 if h.opening>0.58 and not king.is_empty():
  g.dash.mist(Rect2(280,146,632,75),Color("180f1eed"),Color("1a0c1900"))
  g.label82(600,177,b.GUIDE[a],18,PAPER,0.5)
 if f.is_empty():return
 var on=battle.can_counter()
 var cd=s.east98.cool
 var tip=battle.action(f)+"  ·  反制恢复护盾" if on else (battle.action(f)+"前按 E" if cd<=0 else "脉冲充能中")
 var precise=on and f.at<=0.38
 if h.opening>0:tip="首领正在靠近" if boss else "注意追兵"
 if on and f.boss:
  tip=["及时反制可切断钢索","破甲后集中火力","打断唤巢","反弹电流","击破炮塔","击碎假信号"][a]
 var word="反制   E" if on else ("%.1f 秒"%cd if cd>0 else "脉冲   E")
 var r=Rect2(974,94,198,44)
 var color=(HONEY if precise else SKY) if on else (DIM if cd>0 else HONEY)
 if precise:tip="增伤  ·  装填  ·  蓄电"
 elif on and not f.boss:tip="最后 0.38 秒可精准反制"
 var over=r.has_point(g.cockpit.cursor())
 g.dash.corner(Rect2(885,49,315,125),DARK,true)
 if precise or (on and f.boss) or over or (b.data().guide and b.row().herd<5):g.label82(1072,82,tip,15,color,0.5)
 if on:
  if not g.reduced:g.dash.light(1071,115,274,77,SKY,0.38+0.14*sin(g.t*11))
  g.cockpit.plate(g,r,"throttle" if precise else "ready")
  g.label82(1054,121,"精准反制" if precise else "反制"+battle.action(f),16,Color("321712") if precise else Color("0e2930"),0.5)
  g.cockpit.keycap(g,Vector2(1141,116),"E")
  g.road_hits.push_front([r,battle.parry])
 else:g.road_btn(974,94,198,44,word,battle.parry,"",false,cd<=0,16)
 g.box(g,982,141,181,3,Color("1f1922"))
 if on:
  g.box(g,982,141,181,6,Color("1e2d34"))
  g.box(g,1097,141,66,6,Color("745133"))
  g.box(g,982,141,181*clampf(1.0-f.at/1.05,0,1),6,color)
  g.box(g,1096,140,2,8,PAPER)
 elif cd>0:g.box(g,982,141,181*(1-clampf(cd/maxf(g.motion.cooldown,0.001),0,1)),3,color)
 else:g.box(g,982,141,181*clampf(1.0-f.at/4.0,0,1),3,color)

func bottom():
 var h=battle.state()
 var s=g.s
 var n=g.chrome
 var x=19
 for i in 2:
  if not s.eq[i]:continue
  var id=12 if i==0 else 6
  var qty=s.inv[id]
  var infi=i==1 and g.unique_effect(1)
  var amount="∞" if infi else (str(qty) if qty<10000 else "%.1f万"%(qty/10000.0))
  var r=Rect2(x,415,106,34)
  g.stamp83(n,g.item_icon(id),x,417,29,29)
  g.label82(x+35,438,amount,15,PAPER if qty>=8 or infi else RED)
  if r.has_point(g.cockpit.cursor()):g.cockpit.hover_label(n,x+99,363,g.item_name(id)+"   "+("不消耗" if infi else "剩余 %d"%qty))
  x+=112
 if x==19:g.label82(22,438,"未装武器",15,RED)
 battle.siege.bar()
 var compact=g.mini
 var kill="%d"%h.kills
 g.cockpit.cut(n,"hazards",6,Vector2(475,432),26)
 g.label82(493,438,kill,15,DIM)
 if h.parry>0:
  g.cockpit.icon(n,"shield",Vector2(552,432),25)
  g.label82(574,438,str(h.parry),15,SKY)
 if compact:g.label82(666,438,"%d 秒"%ceili(s.left),16,HONEY,0.5)
 for i in 3:
  x=723+i*102
  var r=Rect2(x,414,99,36)
  var use=h.item_cd<=0 and b.data().stock[i]>0 and (i!=0 or s.hp<g.hpmax()) and not g.paused
  var over=r.has_point(g.cockpit.cursor())
  var tone=PAPER if use else Color("999495")
  if over and use:
   g.box(n,x,416,99,32,Color("534236"))
   tone=HONEY
  g.box(n,x,421,1,23,g.IRON)
  g.cockpit.keycap(n,Vector2(x+17,432),str(i+1))
  g.cockpit.cut(n,"prize",6+i,Vector2(x+47,431),30,Color.WHITE if use else Color("9a8e89"))
  var count=b.data().stock[i]
  var title=("99+" if count>99 else str(count))
  if h.item_cd>0:title="%.1f"%h.item_cd
  g.label82(x+65,437,title,14,tone,0,false)
  if over:g.cockpit.hover_label(n,x+47,369,b.rack.SUPPLY[i]+"  ·  "+b.rack.BENEFIT[i],str(i+1))
  if use:g.chrome_hits.append([r,b.rack.use.bind(i)])
 g.road_btn(1047,416,134,31,"撤离  Esc" if h.kind!=0 else "甩开  Esc",battle.retreat,"left",false,not g.paused,14)

func move_on():
 if g.s.event!="回执":return
 if g.menu_clock<b.end_at+b.receipt_delay:
  b.receipt_delay=0.0
  b.film.pulse()
  return
 b.film.pulse()
 if not b.film.active():b.dismiss()

func report():
 var h=b.data().receipt
 if h.is_empty():return
 var a=b.area()
 var t=g.menu_clock-b.end_at
 if h.first and t<b.receipt_delay:
  var progress=clampf(t/3.7,0.0,1.0)
  bus(lerpf(-175,1405,smoothstep(0.0,1.0,progress)),364,315)
  g.dash.mist(Rect2(0,49,1200,156),Color("100e19f9"),Color("120e1d00"))
  g.label82(600,104,b.journal.WORLD[a],22,PAPER,0.5)
  g.label82(600,137,"第"+b.NUM[a]+"章    ·    "+b.TITLES[a],15,HONEY,0.5)
  g.cockpit.road_link(Rect2(1064,364,118,36),"跳过   E",move_on,"right")
  return
 var r=Rect2(595,71,581,323)
 var c=SKY if h.won else RED
 g.dash.mist(Rect2(367,49,833,364),Color("0f101e00"),Color("100f19cc"),true)
 g.cockpit.panel(g,r)
 g.box(g,614,71,122,3,c)
 if h.won:
  if h.kind==7:
   b.delivery.view.sprite(g,3,655,137,72)
   b.view.road_text(710,118,b.delivery.TITLE[a][int(h.stage)]+"    ·    送达",286,21,PAPER,true)
   for j in 3:g.dash.star(1064+j*32,110,12,HONEY if j<h.grade else Color("544748"))
   g.label82(710,149,"收取 %d / %d     最高 %d 连收     情报 +%d"%[h.boxes,h.count,h.best,h.intel],15,DIM)
   b.view.road_text(622,181,h.text,525,16,SKY)
  elif h.first:
   g.cockpit.cut(g,"prize",a,Vector2(660,137),82)
   g.label82(718,108,b.GATES[a]+"  ·  "+("抵达东岸" if a==5 else b.REGIONS[a+1]+"已开放"),15,HONEY)
   g.label82(717,145,b.GIFTS[a]+"已安装",24,PAPER)
   b.view.road_text(719,177,b.BENEFIT[a],421,16,SKY)
  else:
   var heading="车队抵达" if h.kind==5 else ("悬赏达成" if h.kind==6 else "已清理")
   g.label82(620,114,b.name_at(h.kind)+"   ·   "+heading,22,PAPER)
   g.label82(1146,113,"%.1f 秒"%h.time,17,HONEY,1)
   g.label82(621,148,"击退 %d     反制 %d     路况情报 +%d"%[h.kills,h.parry,h.intel],15,DIM)
   b.view.road_text(621,180,h.text if h.kind in [5,6] else "模组   ·   "+h.loot,525,16,SKY)
  var gear=g.gear_idx.get(int(h.uid),{})
  if not gear.is_empty():b.spoils.footer_item(gear)
  else:
   g.dash.mist(Rect2(618,204,528,82),Color("49382977"),Color("49382900"),true)
   var caption=str(h.item) if h.item!="" else "随车补给"
   g.cockpit.icon(g,"ammo",Vector2(656,245),46)
   g.label82(698,239,caption if h.uid==0 else "装备已处理",18,PAPER)
   g.label82(698,265,"弩箭和子弹已补给",14,DIM)
  var extra=h.loot if h.kind in [5,6,7] or h.first else "补充弹药"
  g.label82(621,312,"零件 +%d      核心 +%d"%[h.part,h.core],15,HONEY)
  b.view.road_text(1147,312,extra,283,15,SKY,false,1)
 else:
  g.label82(620,116,h.reason,24,RED)
  var result="首领剩余 %d%%"%h.percent if h.kind==4 else "击退 %d 只"%h.kills
  if h.kind==7:result="收取 %d 箱"%h.boxes
  g.label82(621,151,result+"    /    %.1f 秒    /    反制 %d 次"%[h.time,h.parry],15,DIM)
  g.box(g,621,173,525,1,Color("544347"))
  b.view.road_text(621,210,h.hint[0],525,18,PAPER,true)
  b.view.road_text(621,242,h.hint[1],525,15,HONEY)
  g.label82(621,299,"车和装备完好    ·    消耗的能源不返还" if h.kind==7 else "保留装备    ·    返回时补给弹药，耐久恢复至至少 65%",15,SKY,0,false)
 g.road_btn(620,331,157,43,"返回公路   E",move_on,"",false,true,15)
 if h.kind==7:
  g.road_btn(789,331,148,43,"急送地图",b.dismiss.bind(9),"map")
  g.road_btn(950,331,197,43,"查看下一单" if h.won and h.stage<2 else ("查看成绩" if h.won else "再跑一趟"),b.dismiss.bind(98),"turn",true)
 elif not h.won and h.kind==4:
  g.road_btn(789,331,148,43,"补给重试",b.dismiss.bind(98),"turn")
  g.road_btn(950,331,197,43,"调整装备",b.dismiss.bind(96),"repair",true)
 elif not h.won:
  g.road_btn(789,331,148,43,"查看模组" if h.hint[2]==11 else "查看地图",b.dismiss.bind(11 if h.hint[2]==11 else 9))
  g.road_btn(950,331,197,43,"补给并重试",b.dismiss.bind(98),"repair",true)
 elif h.first:
  g.road_btn(789,331,148,43,"任务回礼",b.dismiss.bind(10),"book")
  if a<5:g.road_btn(950,331,197,43,"进入下一章",b.dismiss.bind(99),"turn",true)
  else:g.road_btn(950,331,197,43,"穿过隧道",b.dismiss.bind(97),"turn",true)
 else:
  g.road_btn(789,331,148,43,"查看模组",b.dismiss.bind(11),"forge")
  if h.kind==6:g.road_btn(950,331,197,43,"查看悬赏",b.dismiss.bind(98),"scope",true)
  elif h.kind==5:g.road_btn(950,331,197,43,"收下回信",b.dismiss.bind(10),"book",true)
  else:g.road_btn(950,331,197,43,"再次挑战",b.dismiss.bind(98),"swap",true,g.s.inv[11]>=b.price(h.kind))
