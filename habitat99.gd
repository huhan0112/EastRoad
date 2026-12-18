extends RefCounted
# The home uses the same six identities for portraits, duties, and dialogue.
const ACCENT=[Color("ff9774"),Color("d0fca3"),Color("fabb82"),Color("ffa245"),Color("76efff"),Color("ffa1b8")]
const PERIOD=[5.1,4.3,5.7,2.7,5.1,5.7]
const FRAMES=[[0,1,2,3,2,1,0],[0,1,2,3,2,1,0],[0,1,2,3,2,1,0],[0,1,2,3,1,3,0],[0,1,2,3,2,1,0],[0,1,2,3,2,1,0]]
const BEATS=[
 [0.16,0.26,0.40,0.70,0.79,0.86,1.0],
 [0.18,0.27,0.39,0.63,0.72,0.84,1.0],
 [0.17,0.29,0.41,0.60,0.73,0.81,1.0],
 [0.22,0.31,0.43,0.52,0.65,0.75,1.0],
 [0.14,0.27,0.44,0.70,0.81,0.89,1.0],
 [0.20,0.33,0.44,0.69,0.79,0.86,1.0]]
const GOODS=[12,9,11,7,8,10]
var g
var workers
var faces
var parcels=[]
var lit=[-30.0,-30.0,-30.0,-30.0,-30.0,-30.0]
var picked=[0,0,0,0,0,0]
var moved_at=-100.0
var moved_to=-1
var touched=-100.0

func init(game):
 g=game
 workers=g.view82.load_art("series/east99/work")
 faces=g.view82.load_art("series/east99/portraits")

func reset():
 parcels.clear()
 lit.fill(-30.0)
 moved_at=-100.0
 touched=-100.0

func portrait(node,who,rect):
 var src=Rect2((who%3)*384+4,int(who/3)*324+3,376,318)
 if rect.size.aspect()<1.15:
  src.size.x=src.size.y*rect.size.aspect()
  src.position.x+=(376-src.size.x)*0.5
 node.draw_texture_rect_region(faces,rect,src)

func transfer(i):
 moved_at=g.menu_clock
 moved_to=i

func gather(i,n):
 touched=g.menu_clock
 picked[i]=n
 lit[i]=touched
 if g.reduced or not g.desk.visible or g.tab!=7 or g.home.mode92!=0 or g.home.room>=0:return
 var dock=g.home.DOCK94[i]
 var start=Vector2(dock[0]+(293 if i%2==0 else 49),dock[1]+55)
 if parcels.size()>=12:parcels.pop_front()
 parcels.append([start,touched+0.034*i,i])

func supplies():
 if g.reduced:return
 var now=g.menu_clock
 var core=Vector2(480,328)
 for j in range(parcels.size()-1,-1,-1):
  var a=parcels[j]
  var u=(now-a[1])/0.63
  if u<0.0:continue
  if u>1.0:
   parcels.remove_at(j)
   continue
  var hue=ACCENT[a[2]]
  var p=a[0].lerp(core,smoothstep(0.0,1.0,u))-Vector2(0,62*sin(PI*u))
  var size=31*(1.0-0.72*pow(u,4))
  g.skin.light(p.x,p.y,size*2.0,size*2.0,hue,0.55)
  g.stamp83(g.ui,g.item_icon(GOODS[a[2]]),p.x-size/2,p.y-size/2,size,size)
 var pulse=clampf((now-touched-0.33)/0.74,0,1)
 if pulse>0 and pulse<1:
  g.ui.draw_arc(core,42+pulse*50,0,TAU,52,Color(g.JADE,(1-pulse)*0.7),2,true)
  g.skin.light(480,328,188,188,g.JADE,0.7*sin(pulse*PI))

func activity(i):
 return g.s.home90.post98.store[i]<g.east.camp.cap(i) and not g.east.camp.team(i).is_empty()

func wire(i,points):
 if g.reduced or not g.s.home90.post98.open[i] or not activity(i):return
 var phase=fposmod(g.t*0.39+i*0.348,1)
 var glow=ACCENT[i]
 for j in 4:
  var q=clampf(phase-j*0.025,0,1)
  var offset=q*(points.size()-1)
  var k=mini(points.size()-2,floori(offset))
  var p=points[k].lerp(points[k+1],offset-k)
  g.ui.draw_circle(p,2.3-0.32*j,Color(glow,(1.0-j*0.2)*sin(q*PI)))
  if j==0:g.skin.light(p.x,p.y,24,22,glow,sin(q*PI)*0.58)

func room_light(i,r):
 var time=0.0 if g.reduced else g.t
 var c=ACCENT[i]
 var hot=activity(i)
 equipment(i,r,hot)
 var power=1.0 if hot else 0.43
 var u=g.ui
 var w=r.size.x
 var h=r.size.y
 var src=r.position+Vector2([0.27,0.71,0.58,0.20,0.73,0.37][i]*w,[0.25,0.33,0.48,0.62,0.38,0.39][i]*h)
 var pulse=1.0 if g.reduced else (0.78+0.12*sin(time*1.9+i)+0.10*sin(time*3.3+i*2))
 if i==3 and not g.reduced:pulse+=0.14*sin(time*11.9)+0.09*sin(time*17.2)
 g.skin.light(src.x,src.y,w*0.47,h*1.1,c,0.19*pulse*power)
 g.skin.mist(Rect2(r.position,Vector2(w,h*0.22)),Color("06061389"),Color("0e0d1c00"))
 g.skin.mist(Rect2(r.position.x,r.position.y+h*0.78,w,h*0.22),Color("06061300"),Color("0e0d1cba"))
 if g.reduced or not hot:return
 var dim=0.55 if i in [3,4] else 0.36
 for n in (10 if h>200 else 4):
  var v=fposmod(time*(0.12+0.04*(n%3))+(n+1)*0.721,1)
  var fx=src.x+(sin(n*2.42+i)*0.18+0.024*cos(time*1.1+n))*w
  var fy=r.position.y+h*(0.82-0.66*v)
  var size=1 if h<200 else 2
  g.box(u,roundi(fx),roundi(fy),size,size,Color(c,dim*sin(v*PI)))
 if i==3:
  for n in 8:
   var v=fposmod(time*(0.45+0.08*(n%4))+0.239*n,1.0)
   var pos=src+Vector2(h*(0.34+0.25*sin(7*n)+v*0.10),h*(0.24-v*0.61))
   g.box(u,roundi(pos.x),roundi(pos.y),1.6,1.8,Color(c,0.6*sin(PI*v)))

func pose(person,clock,working):
 if not working or g.reduced:return 0
 var u=fposmod(clock/PERIOD[person]+0.273*person,1.0)
 for i in 7:
  if u<BEATS[person][i]:return FRAMES[person][i]
 return 0

func worker(person,at,tall,clock,working,assist=false,mirror=false):
 var u=g.ui
 var z=tall/202.0
 var f=pose(person,clock,working)
 var dir=-1 if mirror else 1
 var hue=ACCENT[person]
 var alpha=1.0 if not assist else 0.90
 g.shadow(u,at+Vector2(1,-1),tall*0.26,tall*0.044)
 if assist:
  var tex=g.home.people[g.home.ACTORS[person]]
  var width=tall*tex.get_width()/tex.get_height()
  u.draw_texture_rect(tex,Rect2(roundi(at.x-width*0.5),roundi(at.y-tall),roundi(width),roundi(tall)),false,Color("e1e1e9"))
 else:
  var dest=Rect2(round(at.x-104*z),round(at.y-244*z),dir*roundi(208*z),roundi(248*z))
  if mirror:
   u.draw_set_transform(at,0,Vector2(-1,1))
   dest=Rect2(-roundi(104*z),-roundi(244*z),roundi(208*z),roundi(248*z))
  u.draw_texture_rect_region(workers,dest,Rect2(208*f,248*person,208,248),Color(1,1,1,alpha))
  if mirror:u.draw_set_transform(Vector2.ZERO)
 if g.reduced or not working or assist:return
 if f==3 and person==3:
  var phase=fposmod(clock/PERIOD[person]+0.273*person,1.0)
  var v=clampf((phase-(0.43 if phase<0.60 else 0.65))*10.0,0,1)
  var source=at+Vector2(72*dir,-103)*z
  g.skin.light(source.x,source.y,89*z,74*z,hue,0.62*(1-v))
  for j in 5:
   var p=source+Vector2.RIGHT.rotated(-2.3+j*0.50)*z*(8+29*v)
   p.y+=7*v*v*z
   u.draw_line(p,p+Vector2(1,3)*z,Color(g.IVORY,0.92*(1-v)),1.5)
 elif person==1 and f==3:
  var p=at+Vector2(74*dir,-44)*z
  for j in 3:
   var q=fposmod(clock*2.0+0.37*j,1)
   g.box(u,p.x+j*1.8*z,p.y+q*37*z,maxf(z,1.0),maxf(3*z,1.0),Color("c5fbffbb"))
 elif person in [4,5] and f>1:
  var p=at+Vector2((50 if person==4 else 57)*dir,-136)*z
  g.skin.light(p.x,p.y,47*z,42*z,g.JADE,0.32+0.10*sin(7*clock))

func workers_in(room,r,full):
 var op=g.east.camp
 var team=op.team(room)
 var clock=g.t
 var h=r.size.y
 var on=activity(room)
 var foot_y=round(r.position.y+h*0.899)
 var m=g.home
 if team.size()>1 and team[1]==room:team.reverse()
 for j in team.size():
  var who=team[j]
  var x=r.position.x+round(r.size.x*(0.319 if team.size()<2 else (0.273 if j==0 else 0.472)))
  var tall=h*(0.596 if j==0 else 0.567)
  var p=Vector2(x,foot_y)
  var specialist=who==room
  worker(who,p,tall,clock,on and m.mode92!=2,not specialist,j==1)
  if full and m.mode92==0:
   var area=Rect2(x-tall*0.335,foot_y-tall,tall*0.67,tall)
   g.bind_hit(area,m.talk.bind(who),"和"+m.NAMES[who]+"聊聊")
   if g.hot(area):g.skin.gem(x,foot_y-tall-9,4,g.BRASS)
  if on and op.state().boost[room]>0 and j==0:
   g.skin.light(p.x,p.y-4,h*0.55,h*0.17,g.JADE,0.29)
 if full and m.mode92==0:
  var dx=r.position.x+r.size.x*0.714
  var tall=h*0.602
  g.shadow(g.ui,Vector2(dx,foot_y+1),tall*0.19,4)
  var breath=0 if g.reduced else roundf(sin(2.56*clock))
  g.profiles.person(g.ui,g.profiles.clean(g.s.get("driver95",[])),dx,foot_y-tall+2,tall,breath)

func activity_label(i,x,y,w,h):
 var a=g.s.home90.post98
 var hot=activity(i)
 var c=ACCENT[i]
 var age=g.menu_clock-lit[i]
 if age<1.2 and not g.reduced:
  var msg="+%d"%picked[i]
  var dy=15.0*age
  g.skin.light(x+w-48,y+56-dy,88,38,Color("0c121a"),1.0)
  g.ui_type(x+w-48,y+62-dy,msg,16,g.JADE,true,0.5)
 var color=c if hot else (g.JADE if a.store[i]>0 else g.ASH)
 for side in [x-5,x+w+4]:
  g.skin.light(side,y+57,15,16,color,0.48 if hot else 0.22)
  g.box(g.ui,side-2,y+56,4,2,color)
 if g.reduced:return
 var recent=g.menu_clock-moved_at
 if moved_to==i and recent<1.8:
  g.skin.light(x+w*0.35,y+h*0.6,104,73,c,0.29*(1-recent/1.8))
# Coordinates of lights and machinery in the six 900 × 296 interior paintings.
func equipment(i,r,active):
 var u=g.ui
 var t=0.0 if g.reduced else g.t
 var pen=g.skin
 var z=r.size.x/900.0
 var left=r.position
 var c=ACCENT[i]
 var energy=1.0 if active else 0.35
 match i:
  0:
   var lens=left+Vector2(243,52)*z
   var pulse=0.38 if g.reduced else 0.18+0.22*pow((sin(t*1.1)+1)*0.5,4)
   pen.light(lens.x,lens.y,99*z,93*z,Color("ffafde"),pulse*energy)
   if active and not g.reduced:
    for j in 6:
     var pos=left+Vector2(276+j*42,18+fposmod(j*31,64))*z
     var f=pow(maxf(0,sin(t*1.6+j*2)),4)
     pen.star(pos.x,pos.y,(1.7+j%3)*z,Color(g.IVORY,f))
  1:
   for index in [302,620]:
    var p=left+Vector2(index,54)*z
    pen.light(p.x,p.y,108*z,102*z,Color("91ebfc"),0.24*energy)
    if g.reduced or not active:continue
    for j in 8:
     var q=fposmod(t*(0.69+j%5*0.06)+j*0.234,1)
     var at=p+Vector2(-17+j*5,-25+q*92)*z
     u.draw_line(at,at+Vector2(0,(4+9*q)*z),Color("ccfff8",0.50*sin(q*PI)),maxf(0.8,z*1.18))
   if not active or g.reduced:return
   for n in 7:
    var pos=left+Vector2(661+16*n+16*sin(t*1.9+n),105+81*sin(t*0.56+n*4))*z
    var a=pow(0.5+0.5*sin(t*2.8+2*n),2)
    pen.light(pos.x,pos.y,16*z,16*z,c,0.68*a)
    g.box(u,pos.x,pos.y,1.4,1.4,Color("f6ff93",a))
  2:
   var sign=left+Vector2(473,153)*z
   for j in 4:
    var a=0.11 if g.reduced else (0.09+0.61*pow(maxf(0.0,cos(t*5-j*1.1)),5))
    pen.light(sign.x+j*12*z,sign.y,20*z,21*z,Color("ffaf6d"),a*energy)
   if active and not g.reduced:
    var f=fposmod(t/8.0,1)
    if f<0.16:
     var p=left+Vector2(346+f*1130,78-f*342)*z
     u.draw_line(p,p+Vector2(36,-11)*z,Color("ffdbb0",0.8*sin(PI*f/0.16)),1.5)
  3:
   if not active or g.reduced:return
   var hub=Vector2(96,83)
   var center=left+hub*z
   var pts=PackedVector2Array()
   var uv=PackedVector2Array()
   var spin=Transform2D(-t*2.1,Vector2.ZERO)
   for p in g.motion.ring:
    pts.append(center+p*36.5*z)
    uv.append((hub+spin*p*36.5)/Vector2(900,296))
   u.draw_polygon(pts,g.motion.colors,uv,g.home.layouts[i])
   pen.light(center.x,center.y,90*z,91*z,Color("ff7636"),0.13+0.05*sin(t*2.6))
   for j in 7:
    var f=fposmod(t*(0.67+j%3*0.07)+0.21*j,1.0)
    var p=left+Vector2(226+j*4,122+74*f)*z
    u.draw_line(p,p+Vector2(0,12*z),Color("fff3a2",0.44*sin(f*PI)),1.5*z)
  4:
   var core=left+Vector2(674,108)*z
   pen.light(core.x,core.y,146*z,212*z,c,energy*(0.21+0.07*sin(t*4)))
   if not active or g.reduced:return
   for j in 11:
    var q=fposmod(j*0.203+t*0.49,1)
    var p=left+Vector2(674+14*sin(q*12.0+t*3+j),171-q*122)*z
    g.box(u,p.x,p.y,1.6*z,5*z,Color("eeffff",sin(PI*q)*0.82))
  5:
   var pos=left+Vector2(704,86)*z
   pen.light(pos.x,pos.y,86*z,217*z,Color("ff8acb"),energy*(0.23+0.07*sin(3*t)))
   if not active or g.reduced:return
   for j in 7:
    var f=fposmod(0.71*t+0.48*j,1)
    var p=left+Vector2(72+j*6+2.6*sin(t*4+j),142-f*90)*z
    u.draw_circle(p,1.7*z,Color("97e9ff",0.89*sin(f*PI)))
   var at=left+Vector2(115,224)*z
   var a=0.5+0.47*pow(maxf(0,sin(4.9*t)),5)
   pen.light(at.x,at.y,72*z,57*z,g.JADE,a*0.38)

func roof(r,slot):
 var z=r.size.x/900.0
 var anchor=r.position+Vector2(162 if slot==1 else 749,0)*z
 var ends=anchor+Vector2(0,26)*z
 var light=Color("ffda87")
 g.ui.draw_line(anchor,ends,Color("201728"),maxf(1.3,3*z))
 g.box(g.ui,ends.x-6*z,ends.y-7*z,12*z,8*z,Color("52302a"))
 g.box(g.ui,ends.x-12*z,ends.y,24*z,5*z,Color("251720"))
 g.box(g.ui,ends.x-9*z,ends.y+5*z,18*z,maxf(2,3*z),light)
 g.skin.light(ends.x,ends.y+12*z,93*z,66*z,light,0.48)
 var points=PackedVector2Array([ends+Vector2(-9,7)*z,ends+Vector2(9,7)*z,ends+Vector2(78,148)*z,ends+Vector2(-78,148)*z])
 var tail=Color(light,0)
 g.ui.draw_polygon(points,PackedColorArray([Color(light,0.16),Color(light,0.16),tail,tail]))

func shutter(i,r,on):
 var x=r.position.x
 var y=r.position.y
 var u=g.ui
 var home=g.home
 var t=g.menu_clock if not g.reduced else 0.0
 var c=ACCENT[i]
 var mat=Color("a4a0b9") if on else Color("807f98")
 u.draw_texture_rect(home.layouts[i],r,false,mat)
 g.skin.mist(r,Color("080a19ed"),Color("080a1973"),true)
 g.skin.mist(Rect2(x+2,y+45,334,65),Color("100d1b00"),Color("0b0e1fcf"))
 for j in 9:
  g.box(u,x+3,y+4+j*12,332,1,Color("0f0c1d4a"))
 u.draw_texture_rect(home.hulls97[i],Rect2(x-18,y-30,374,164),false,Color("b4a3a6") if on else Color("88889c"))
 var a=0.43+0.12*sin(t*1.8+i*0.5)
 g.skin.light(x+276,y+47,103,108,c,a*(0.52 if on else 0.17))
 g.skin.icon("lock",x+42,y+43,18,g.BRASS if on else g.ASH)
 g.ui_type(x+60,y+49,home.ROOMS[i],17,g.IVORY if on else Color("ddd2c5"),true)
 g.ui_type(x+34,y+78,g.east.camp.CLUE[i],14,g.BRASS if on else Color("d7cbbe"),false)
 if on:
  g.skin.icon("right",x+301,y+58,22,g.BRASS)
  g.box(u,x+89,y+111,160,2,g.BRASS)
 else:
  g.box(u,x+298,y+84,9,2,Color(c,0.69))

func cosmos():
 var t=0.0 if g.reduced or g.paused else g.t
 for j in 28:
  var p=Vector2(fposmod(139*j+51,959),97+fposmod(211*j,442))
  var intensity=0.42+0.41*sin(1.7*t+j*1.4)
  g.skin.star(p.x,p.y,2.4+1.1*sin(4*j),Color("ffe5ac",intensity))
 g.skin.light(480,329,194,245,Color("6ceaf6"),0.26+0.06*sin(t*2.0))
 if g.reduced or g.paused:return
 for j in 9:
  var q=fposmod(0.23*t+j*0.81,1)
  var x=480+sin(j*7.3+q*4.8)*22
  var y=306-q*245
  g.box(g.ui,x,y,1.6,4.1,Color("cbe5ff",0.7*sin(q*PI)))
