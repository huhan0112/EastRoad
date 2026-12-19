extends RefCounted
# All coordinates are in road-canvas pixels. Socket offsets are measured from
# the centre of the footprint, not the varying transparent bounds of each PNG.
const LENS=[
 [48,75],[52,82],[106,53],[124,33],[121,48],[122,48],[122,57],[125,57],[127,76],[129,75],
 [67,72],[79,71],[105,60],[119,37],[133,53],[137,52],[139,38],[144,38],[136,47],[130,57],
 [35,87],[55,94],[107,43],[99,41],[107,43],[109,44],[126,35],[133,32],[142,31],[144,30]]
const REAR=[
 [-79,68],[-89,63],[-108,77],[-144,52],[-142,61],[-141,58],[-150,78],[-159,74],[-173,82],[-169,84],
 [-97,50],[-103,50],[-120,64],[-139,51],[-135,48],[-138,48],[-132,53],[-150,56],[-146,43],[-155,42],
 [-76,66],[-86,71],[-100,56],[-133,45],[-136,49],[-128,55],[-125,50],[-138,53],[-154,50],[-156,47]]
const RIM=[
 0.61,0.60,0.49,0.53,0.49,0.49,0.53,0.51,0.50,0.50,
 0.51,0.52,0.49,0.53,0.51,0.49,0.53,0.53,0.59,0.59,
 0.63,0.58,0.54,0.64,0.63,0.63,0.73,0.71,0.71,0.71]
const WET=[5,11,15]
const COLD=Color("92dcff")
const WARM=Color("ffc271")
const LAMP=Color("ffdda1")
var g
var span
var miasma
var ring=PackedVector2Array()
var colors=PackedColorArray([Color.WHITE])
var return_pos=Vector2.ZERO
var return_at=-10.0
var echo_at=-10.0
var echo_pos=Vector2.ZERO
var view_at=-10.0
var view_kind=-1
var old_route
var current_route
var previous=-1

func init(game):
 g=game
 span=g.view82.load_art("series/east99/span")
 miasma=g.view82.load_art("series/east99/miasma")
 roadside=g.view82.load_art("series/east99/roadside")
 trader=g.view82.load_art("series/east99/trader")
 for j in 28:ring.append(Vector2.RIGHT.rotated(TAU*j/28))
func reset():
 seen_at=-10.0
 seen_event=""
 kick=0.0
 parry_at=-10.0
 return_at=-10.0
 echo_at=-10.0
 view_at=-10.0
 view_kind=-1
 previous=-1
 old_route=null
 current_route=null
 last_selection=-1
func previous_sky(area,scroll,detour):
 if view_kind!=area or current_route!=detour:
  previous=view_kind
  view_kind=area
  old_route=current_route
  current_route=detour
  view_at=g.t
 if previous>=0 and g.t-view_at<0.40 and not g.demo and not g.reduced:
  g.view82.horizon(g,previous,scroll,old_route,1-smoothstep(0.0,0.40,g.t-view_at))

func time():
 return 0.0 if g.reduced else g.t

func night():
 return g.area82() in [3,5,6,11,13,15] or g.east.live()
func wet():
 if g.east.live():return g.s.east98.active==2
 return g.area82() in WET
func socket(r,idx,back=false):
 var a=REAR[idx] if back else LENS[idx]
 var ratio=r.size.x/g.car_width()
 var k=clampf(0.5+a[0]/float(g.car_width()),0,1)
 var bob=g.heave97+(1.0-2*k)*g.pitch97
 return Vector2(r.get_center().x+a[0]*ratio,r.end.y-(a[1]+bob*0.65)*ratio)

func beam(pos,y,power,scale_factor=1.0):
 var far=pos+Vector2(260*scale_factor,0)
 var edge=Vector2(far.x,y+9)
 var tint=Color("ffebb0")
 var alpha=clampf(power,0,1.35)
 # Graduated falloff along the cone, cut off at the road surface.
 for i in 3:
  var up=(14-i*6)*scale_factor
  var a=pos-Vector2(0,2)
  var b=Vector2(far.x,pos.y-up+(y-pos.y)*(0.13+0.1*i))
  var d=pos+Vector2(0,3)
  var c=edge-Vector2(0,4*i)
  var shade=Color(tint,(0.086+0.03*i)*alpha)
  g.draw_polygon(PackedVector2Array([a,b,c,d]),PackedColorArray([shade,Color(tint,0),Color(tint,0),shade]))
 g.dash.light(pos.x+117*scale_factor,y-1,240*scale_factor,22,tint,0.31*alpha)

func under(r,idx):
 var pos=socket(r,idx)
 var tail=socket(r,idx,true)
 var dim=night()
 var damp=wet()
 var pen=g.dash
 var cx=r.get_center().x
 var y=r.end.y
 var w=r.size.x
 pen.light(cx,y-3,w*1.28,29,Color("080816"),0.87)
 pen.light(cx,y+3,w*0.96,16,Color("090817"),0.62)
 var bright=flash_level()
 if dim or bright>0.0:beam(pos,y,0.66+bright*0.64)
 if damp:
  pen.light(pos.x+28,y+6,112,8,WARM,0.34)
  pen.light(tail.x-14,y+5,87,9,Color("fa5941"),0.36)
  for j in 13:
   var x=pos.x+30+sin(j*29)*29
   var offset=y+6+fposmod(j*7.3,26)
   var k=0.27+0.10*sin(time()*4.2+j)
   g.box(g,x,offset,3+j%4*6,1,Color(LAMP,k))
   g.box(g,x-w*0.89-20,offset,3+j%4*4,1,Color("ff623a",k*0.84))
 else:
  pen.light(cx,y+6,w*1.10,20,Color(g.view82.LIGHT[g.area82()]),0.14)
func flash_level():
 if g.demo:return 0.0
 var diff=g.east.flash_until-g.t
 if g.reduced and diff>0:return 0.35
 if diff<=0:return 0.0
 return smoothstep(0.0,0.12,fposmod(diff,0.5))*smoothstep(0.5,0.31,fposmod(diff,0.5))
func lamps(r,idx):
 var pos=socket(r,idx)
 var tail=socket(r,idx,true)
 var pen=g.dash
 var dim=night()
 var level=0.9 if dim else 0.30
 var f=flash_level()
 var brake=clampf((1.0 if not g.moving() else 0.0)+g.hit*3,0,1)
 var hue=Color("b1e6ff") if idx>=25 else LAMP
 pen.light(pos.x,pos.y,43+87*f,30+49*f,hue,level*0.58+f*0.4)
 if f>0:pen.light(pos.x+139,pos.y+15,334,52,hue,0.45*f)
 if dim or f>0.1:pen.light(pos.x,pos.y,15+17*f,9+9*f,Color("fff8dc"),0.9)
 pen.light(tail.x,tail.y,21+20*brake,16+9*brake,Color("ff4626"),0.58*level+0.21*brake)
 if brake>0:pen.light(tail.x,tail.y,10,7,Color("ffc694"),0.49*brake)
 if not g.reduced and not dim and g.speed_fx>0.05:
  var sun=pow(maxf(0.0,sin(g.shift*0.0027-1.5)),14)
  if sun>0.02:
   pen.light(pos.x,pos.y,98,6,LAMP,0.43*sun)
   pen.light(pos.x,pos.y,27,23,Color("fff5d9"),0.62*sun)

func wheels(node,tex,r,axles,idx):
 if g.reduced:return
 var scale_factor=r.size.x/g.car_width()
 var nominal=Vector2(r.size.x,roundf(r.size.x*tex.get_height()/tex.get_width()))
 var open=idx in [0,1,20,21]
 for k in axles.size():
  var a=axles[k]
  var radius=(a[2] if a.size()>2 else a[1])*scale_factor
  var origin=Vector2(r.get_center().x+a[0]*scale_factor,r.end.y-a[1]*scale_factor)
  var rim=RIM[idx]*radius
  var angle=fposmod(g.shift/maxf(1,radius),TAU)
  if open or ((idx==10 or idx==11) and k==1):
   # Hub motor and forks are rigid. Rotate only spokes between the hub
   # and the silver rim, clipped around the fixed diagonal fork.
   var fork=-2.02 if k==1 else (-0.27 if idx>=20 else 0.15)
   for j in 12:
    var theta=angle+j*PI/6
    var opacity=smoothstep(0.22,0.54,absf(angle_difference(theta,fork)))
    if opacity<0.08:continue
    var d=Vector2.RIGHT.rotated(theta)
    node.draw_line(origin+d*rim*0.41,origin+d*rim*0.93,Color("b4bcc0",0.45*opacity),1.0,true)
   var start=angle+1.0
   node.draw_arc(origin,rim*1.10,start,start+0.44,6,Color("cfdad9ab"),1.25,true)
   node.draw_arc(origin,radius*0.88,start+PI,start+PI+0.73,8,Color("9a9ca137"),1.6,true)
  else:
   var center=Vector2(r.size.x*0.5+a[0]*scale_factor,nominal.y-a[1]*scale_factor)
   var pts=PackedVector2Array()
   var uv=PackedVector2Array()
   var turn=Transform2D(-angle,Vector2.ZERO)
   for p in ring:
    var delta=p*rim
    pts.append(origin+delta)
    uv.append((center+turn*delta)/nominal)
   node.draw_polygon(pts,colors,uv,tex)
  if idx>=28:
   g.dash.light(origin.x,origin.y,rim*2.3,rim*2.3,COLD,0.20+0.08*sin(time()*7.3))

func drops(area,scroll,clock):
 for j in 39:
  var rate=0.81+0.12*(j%4)
  var u=fposmod(0.312*j+clock*rate,1)
  var landing=Vector2(fposmod(381.4*j-scroll+(j%5)*27.2,1350)-90,291+fposmod(j*73.4,125))
  var alpha=0.46 if j%3==0 else 0.24
  if u<0.79:
   var diff=(0.79-u)/0.79
   var point=landing+Vector2(132+g.speed_fx*127,-382)*diff
   if point.y<49:continue
   g.draw_line(point,point+Vector2(-6-g.speed_fx*2.7,14),Color("c9efff",alpha),1.2,true)
  else:
   var v=(u-0.79)/0.21
   var w=1+v*8
   g.draw_line(landing-Vector2(w,0),landing+Vector2(w,0),Color(COLD,alpha*(1-v)),1.4)
   for d in [-1,1]:
    var at=landing+Vector2((2+v*4)*d,-5*sin(PI*v))
    g.box(g,at.x,at.y,1.6,1.6,Color(COLD,0.50*(1-v)))
 if area==5:
  g.dash.light(884,93,248,177,Color("f4d7ff"),0.12)
func flock(clock,scroll,seed_x):
 var x=seed_x+fposmod(28*clock-scroll*0.026,1620)-148
 if x>1240:x-=1620
 for j in 5:
  var center=Vector2(roundf(x-19*j),roundf(115+5*abs(2-j)+6*sin(0.58*clock+0.3*j)+j%2*4))
  var y=roundf(sin(clock*(4.7+0.22*j)+j*2)*2)-1
  var shade=Color("352138cf")
  for d in [-1,1]:
   var tip=center+Vector2(d*(4-j%2),y)
   g.draw_line(center,tip,shade,1.5)
   g.draw_line(tip,tip+Vector2(d*2,1),shade,1.15)
func highway(area,scroll):
 if g.reduced:return
 var clock=time()
 if area in WET:drops(area,scroll,clock)
 if area in [0,2,10,12]:flock(clock,scroll,712)
 if area in [0,1,4,7,10,14]:
  var breeze=Color("ffd491" if area!=1 else "ffaeaa")
  for j in 9:
   var u=fposmod(clock*(0.35+0.08*(j%3))+0.432*j,1)
   var x=roundf(fposmod(177*j-scroll-81*clock,1260)-18)
   var y=roundf(301+fposmod(j*59.2,108)-sin(u*PI)*9)
   var col=Color(breeze,0.43*sin(u*PI))
   g.box(g,x,y,3+j%2,1.25,col)

func dam(clock):
 for j in 3:
  var x=642+76*j
  var y=106+4*j
  if not g.reduced:
   for n in 32:
    var u=fposmod(clock*(0.66+(n%7)*0.091)+0.372*n,1.0)
    var f=sqrt(u)
    var dx=(n*13)%40+sin(n*15+clock*1.5)*2.0
    var origin=Vector2(x+dx-61*f-12*sin(PI*f)-2,y+210*f)
    var length=4.0+f*(n%8+7)
    var hue=Color("c7ffff",0.25+0.22*sin(n*2.2)*sin(f*PI))
    g.draw_line(origin,origin+Vector2(-0.21,1)*length,hue,1.2,true)
  g.dash.light(x-19,286,188,89,Color("75e4fa"),0.18)
  for n in 8:
   var f=fposmod(clock*0.72+n*0.371,1)
   var alpha=0.22*sin(PI*f)
   g.dash.light(x-100+88*sin(7.44*n)+f*26,321-66*f,111,47,COLD,alpha)
 g.draw_texture_rect(span,Rect2(-8,283,1216,164),false)
 for x in [52,371,831,1146]:
  var pulse=0.52 if g.reduced else 0.35+0.51*pow(0.5+0.5*sin(4.3*clock),4)
  g.dash.light(x,293,35,27,Color("ff6830"),pulse)
  g.dash.light(x,293,10,9,Color("fff7ce"),pulse)
  g.dash.light(x,326,42,21,WARM,pulse*0.19)
 if not g.reduced:
  for n in 41:
   var x=[71,168,335,458,909,996][n%6]+sin(n*7)*30+3*sin(6.2*clock+n)
   var y=318+fposmod(n*77.5,63.0)
   g.box(g,x,y,4+n%6*2,1,Color(COLD,0.09+0.09*cos(clock*5.7+n)))
func fog():
 var gap=g.s.gap
 if gap>=1.55 or g.demo:return
 var u=clampf(1.0-gap/1.55,0,1)
 var strength=smoothstep(0.0,0.43,u)
 var clock=time()
 var dx=305*u
 # The skyline and the verge travel independently. The playable layer,
 # including parry markers and silhouettes, stays in front of the fog.
 var back=Rect2(-278+dx+14*sin(clock*0.67),-125+53*cos(clock*0.39),632,604)
 var mid=Rect2(-296+dx+7*sin(clock*1.24),-36+26*sin(clock*0.69),570,513)
 var edge=Rect2(-348+dx+12*cos(clock*0.56),-129+57*sin(clock*0.57),612,626)
 g.draw_texture_rect(miasma,back,false,Color(0.83,0.76,1.13,0.25*strength))
 g.draw_texture_rect(miasma,mid,false,Color(0.99,0.82,1.04,0.82*strength))
 g.draw_texture_rect(miasma,edge,false,Color(0.76,0.74,0.96,0.87*strength))
 g.dash.mist(Rect2(-8,44,115+dx,372),Color("0c091c",0.64*strength),Color("23103600"),true)
 if g.reduced:return
 for j in 19:
  var f=fposmod(clock*(0.18+(j%5)*0.053)+j*0.341,1)
  var x=dx-78+f*162+21*sin(clock*1.53+j)
  var y=82+fposmod(j*67.51,304)-42*f
  var a=sin(f*PI)*strength
  g.box(g,roundf(x),roundf(y),2,2,Color("bea1ff",0.69*a))
  if j%3==0:g.dash.light(x,y,14,13,Color("ac72ff"),0.36*a)

func arena(i):
 view_kind=-1
 var clock=time()
 if i==2:
  dam(clock)
  return
 if i==0:
  for light in [Vector2(870,234),Vector2(1067,234),Vector2(269,268),Vector2(368,268)]:
   g.dash.light(light.x,light.y,71,69,Color("ff8f41"),0.34+0.11*sin(5.4*clock+light.x))
  g.dash.light(693,154,166,55,WARM,0.11+0.06*sin(clock*2.2))
 else:
  var flash=0.47 if g.reduced else 0.2+0.8*pow(maxf(0.0,sin(clock*4.2)),3)
  g.dash.light(763,196,65,65,Color("ff2713"),flash*0.7)
  g.dash.light(763,196,13,13,Color("fff8a4"),flash)
  g.dash.light(763,361,39,17,Color("f96123"),flash*0.25)
  for xy in [Vector2(862,145),Vector2(902,180),Vector2(1053,170)]:
   g.dash.light(xy.x,xy.y,55,51,WARM,0.28)
   g.dash.light(xy.x,xy.y+29,35,89,WARM,0.15)
 if g.reduced:return
 for n in 24:
  var p=fposmod(clock*(0.07+(n%4)*0.013)+n*0.31,1)
  var x=fposmod(219*n+26*sin(5*p+n)+53*p,1203)
  var y=88+265*(p if i==0 else 1.0-p)
  var amp=sin(PI*p)
  if i==0:
   g.box(g,roundf(x),roundf(y),2+roundf(2*sin(16*p+n)),2,Color("d7d06f",0.68*amp))
  else:
   g.draw_line(Vector2(x,y),Vector2(x-3,y+2),Color(WARM,0.54*amp),1.5)
   if n%3==0:g.dash.light(x,y,11,11,WARM,0.43*amp)

func title_sky(clock):
 var pen=g.dash
 pen.light(947,40,359,244,Color("ff9944"),0.17)
 if g.reduced:return
 for j in 13:
  var x=931+sin(j*18.1+0.7*clock)*23
  var y=110+fposmod(j*13.2,30)
  var pulse=0.42+0.32*sin(2.21*clock+j)
  g.box(g,x,y,2+7*(j%3),1,Color("fff1a9",pulse))
 var f=pow(maxf(0.0,sin(2.54*clock)),8)
 pen.light(1109,15,20,20,Color("ff5628"),f*0.78)
 g.box(g,1108,13,2,3,Color("ffce9a",f))
 for j in 4:
  pen.light(706+145*j+21*sin(clock*0.25+j),222+33*sin(2*j),223,84,Color("efc6af"),0.08)
func title_car(k,tex,r,clock):
 var pen=g.dash
 if last_selection!=k:
  switched=clock if last_selection>=0 else -1.0
  last_selection=k
 var enter=1.0 if g.reduced else clampf((clock-switched)/0.29,0.0,1.0)
 r.position.x-=roundf(38*pow(1.0-enter,3))
 var focus=sin(PI*enter)
 if focus>0.01:
  pen.light(r.get_center().x,r.end.y-19,r.size.x*1.32,61,g.PAINT[k],0.27*focus)
  for j in 7:
   var u=fmod(j*0.215+enter*0.71,1)
   var p=Vector2(r.position.x-73*u,r.end.y-17-11*sin(5.8*j))
   g.draw_line(p,p+Vector2(22,0),Color(g.PAINT[k],focus*(1-u)*0.62),1.6)
 var idx=10*k
 var f=r.size.x/g.width_table[3*k]
 var pos=Vector2(r.get_center().x+LENS[idx][0]*f,r.end.y-LENS[idx][1]*f)
 var tail=Vector2(r.get_center().x+REAR[idx][0]*f,r.end.y-REAR[idx][1]*f)
 var pulse=0.67+0.051*sin(4.2*clock)+focus*0.39
 beam(pos,r.end.y-9,pulse,0.86)
 pen.light(r.get_center().x,386,r.size.x+120,31,Color("fd9953"),0.22)
 g.draw_texture_rect(tex,r,false)
 pen.light(pos.x,pos.y,94,57,LAMP,0.46)
 pen.light(pos.x,pos.y,30,22,Color("fff5cf"),0.74)
 pen.light(tail.x,tail.y,53,34,Color("ff4c22"),0.50)
 pen.light(tail.x-7,395,103,14,Color("ee713e"),0.25)
# Attack, recoil and death are visual envelopes. The simulation owns the hit
# time, economy and counters. Save files never need to retain a visual sample.
var kick=0.0
var cooldown=3.9
var health=1.0
var health_clock=-10.0
var parry_at=-10.0
var parry_target=Vector2.ZERO
var parry_kind=-1
var parry_colour=Color.WHITE
const ACCENT=[Color("ff683c"),Color("ffb444"),Color("70ecff")]
func begin_wave():
 return_at=-10.0
 kick=0.0
 health=1.0
 health_clock=g.t

func tick(dt):
 kick=lerpf(kick,g.push,1-exp(-dt*21))
 if g.combat() and g.s.top_hp>0:
  var f=clampf(g.s.enemy/g.s.top_hp,0,1)
  if f<=health-0.01 and health_clock<g.t-1.4:health_clock=g.t
  if g.t-health_clock>0.14:health=move_toward(health,f,dt*0.84)
  health=maxf(f,health)
func recover(pos):
 return_at=g.s.age
 return_pos=pos-Vector2(1 if g.s.event=="野猪" else -1,0)*kick
func returning():
 var dt=g.s.get("age",0)-return_at
 return dt>=0 and dt<0.41
func retreat(rest):
 if not returning():return rest
 var u=clampf((g.s.age-return_at)/0.41,0,1)
 var p=return_pos.lerp(rest,smoothstep(0,1,u))
 var lift=6 if g.east.boss() and g.s.east98.active!=0 else 26
 if not g.reduced:p.y-=sin(PI*u)*lift
 return p

func after_wave():
 echo_at=g.t
 echo_pos=g.death_at
func old_wave():
 var u=(g.t-echo_at)/0.39
 if u<0 or u>1 or g.reduced or not g.east.live():return
 var p=echo_pos+Vector2(-76*u,-34*sin(PI*u))+g.shake
 g.beast.paint(g,0,p,"dead",u,0.0,1-pow(u,2))
 for j in 11:
  var q=p+Vector2(sin(9*j)*75-u*37,-12-cos(31*j)*11-u*(25+j*6))
  g.box(g,roundf(q.x),roundf(q.y),2,2,Color(WARM,0.74*(1-u)))
func finishing():
 return g.s.event=="战报" and not g.paused and not g.reduced and g.dying>0.09
func parry(pos,kind):
 parry_at=g.t
 parry_target=pos
 parry_kind=kind
 parry_colour=ACCENT[kind] if kind>=0 else COLD

func lightning(a,b,u,reflection=false):
 var points=PackedVector2Array([a])
 var seed_t=floorf(g.t*23)
 for j in range(1,20):
  var f=j/20.0
  var jump=(11*sin(j*2.17+seed_t*1.45)+4*cos(seed_t*3.1+j*6))*minf(1.0,u*5.2)
  points.append(a.lerp(b,f)+Vector2(0,jump-(44 if not reflection else 16)*sin(f*PI)))
 points.append(b)
 var bright=COLD if not reflection else g.JADE
 g.draw_polyline(points,Color(bright,0.10),16.0)
 g.draw_polyline(points,Color(bright,0.46),6.0)
 g.draw_polyline(points,Color("ebffff"),1.8,true)
 for j in [4,13]:
  var p=points[j]
  var q=p+Vector2(19,-22+9*sin(j-seed_t))
  g.draw_polyline(PackedVector2Array([p,q,q+Vector2(3,8),q+Vector2(18,0)]),Color(bright,0.74),1.5)
 g.dash.light(b.x,b.y,95,78,bright,0.52)

func target_mark(pos,state,phase,king,front):
 if g.reduced:return
 var idx=g.s.east98.active if king else -1
 var c=ACCENT[idx] if king else g.FIRE
 var toward=1 if front else -1
 var x=g.cx+toward*(g.car_width()*0.5+7)
 var y=381
 if state=="windup":
  var h=clampf(phase,0,1)
  var d=absf(pos.x-x)
  if idx==2:
   x=g.cx
   g.dash.light(pos.x+51,pos.y-141,166,139,c,0.21+0.18*h)
  else:
   var rect=Rect2(minf(x,pos.x),y-4,d,8)
   g.dash.mist(rect,Color(c,0.03 if not front else 0.33),Color(c,0.33 if not front else 0.03),true)
  g.dash.light(x,y,146,22,c,0.37+0.30*h)
  for side in [-1,1]:
   var p=Vector2(x+side*(15+39*(1-h)),y-1)
   g.draw_polyline(PackedVector2Array([p+Vector2(6*side,-5),p,p+Vector2(6*side,5)]),Color(c,0.8),2)
  if idx==1:
   for j in 7:
    var u=fposmod(g.t*2.6+0.632*j,1.0)
    var p=pos+Vector2(-76-68*u,-4-14*sin(u*PI))
    g.dash.light(p.x,p.y,28,16,WARM,0.30*(1-u))
 if state=="strike":
  if idx==2:
   var target=Vector2(g.cx,g.vehicle_rect().position.y+22)
   var source=pos+Vector2(65,-143)
   lightning(source,target,phase)
  else:
   var n=11 if idx==1 else 5
   for j in n:
    var u=fposmod(phase*1.3+0.332*j,1)
    var p=pos+Vector2(toward*(66+j%3*8+99*u),-49-sin(j*22)*29)
    if idx==1:p.y=y-6-23*sin(u*PI)
    g.draw_line(p,p+Vector2(toward*(14+15*u),3 if idx==1 else 0),Color(c,(1-u)*0.64),1.4)

func discharge():
 if g.reduced:return
 var u=(g.t-parry_at)/0.39
 if u<0 or u>1:return
 var at=Vector2(g.cx,329)
 var c=g.JADE
 var r=64+131*u
 g.dash.light(at.x,at.y,275,144,c,(1-u)*0.38)
 g.draw_arc(at,r,PI-0.23,TAU+0.23,58,Color(c,0.85*(1-u)),2.7,true)
 g.draw_arc(at,r-8,PI,TAU,58,Color(c,0.42*(1-u)),1.2,true)
 if parry_kind==2 and u<0.56:lightning(at-Vector2(0,34),parry_target,u,true)
 var p=parry_target
 for j in 11:
  var dir=Vector2.from_angle(j*TAU/11+0.14)
  var q=p+dir*(22+u*(43+j%4*15))
  g.draw_line(q,q-dir*(7-6*u),Color(parry_colour,1-u),1.8)
 g.dash.light(p.x,p.y,149,137,c,0.44*(1-u))

func damage_text():
 # Choose a lane once per hit. Text already in flight does not jump to a
 # different lane when an older hit expires.
 var used=[]
 for f in g.drops:
  var col=f[2]
  var word=f[1]
  var age=f[3]
  var large=word.begins_with("暴击") or word.begins_with("反")
  var size=21 if large else 18
  var width=g.strong.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
  var sign_x=-1 if f[0].x<g.cx else 1
  if f.size()==4:
   var x=clampf(f[0].x+sign_x*51-width*0.5,32,1160-width)
   var y=clampf(f[0].y-59,170,277)
   if g.east.boss() and sign_x<0:
    x=maxf(29,x-35)
    y=minf(y,182)
   if word.begins_with("耐久"):x=g.cx+50
   if g.combat() and g.s.event=="野猪" and x>943:y=maxf(224,y)
   var lane=Vector2(x,y)
   for j in 14:
    var collision=false
    for r in used:
     if r.intersects(Rect2(lane-Vector2(3,size),Vector2(width+6,size+4))):
      collision=true
      break
    if not collision:break
    lane.y-=28
    if lane.y<157:
     lane.y=y
     lane.x=clampf(lane.x+(width+48)*sign_x,18,1182-width)
   f.append(lane)
  var at=f[4]+Vector2(0,-(7*sqrt(age*10)+10*age) if not g.reduced else 0)
  used.append(Rect2(at-Vector2(4,size+2),Vector2(width+8,size+8)))
  col.a=clampf((0.65-age)*5,0,1)
  g.draw_string_outline(g.strong,at.round(),word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(g.COAL,col.a))
  g.draw_string(g.strong,at.round(),word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
# Props move with the pavement. A separate texture strip in the foreground
# crosses a little faster, but never covers the contact patch or the HUD.
var roadside
var trader
var seen_event=""
var seen_at=-10.0
var switched=-10.0
var last_selection=-1

func verge(area,scroll,near=false,shoulder=288):
 if area in [6,7,8,9] or (not g.demo and g.choice()) or (g.reduced and near):return
 var interval=1780.0 if near else 842.0
 var distance=scroll*(1.33 if near else 1.0)
 var track=floori(distance/interval)
 var tone=Color(g.view82.PAVEMENT[area])
 if near:tone=tone.darkened(0.49)
 for i in range(-1,3):
  var n=track+i
  var slot=posmod(n,9)
  var idx=([5,2,5,0,1,5,5,2,1] if near else [5,3,0,2,4,0,1,5,4])[slot]
  var x=roundf(i*interval-fposmod(distance,interval)+(1126 if near else 497)+103*sin(n*17.3))
  if x< -140 or x>1340:continue
  if not near and not g.demo and g.east.salvage.visible() and absf(g.east.salvage.x()-x)<184:continue
  var w=[66,134,111,107,130,113][idx]*(1.48 if near else 1.0)
  var height=roundf(w*203/316.0)
  var y=(439 if idx!=0 else 457) if near else shoulder
  if near:y=maxf(y,392+height)
  var dest=Rect2(roundf(x-w*0.5),y-height,roundi(w),height)
  var src=Rect2(idx%3*316,int(idx/3)*203,316,203)
  if not near:g.dash.light(x,y-3,w*1.16,13,Color("100d17"),0.76)
  g.draw_texture_rect_region(roadside,dest,src,tone)
  if idx==0 and not near:
   var glow=clampf(1-absf(x-(g.cx+145))/220,0,1)
   if glow>0:
    for delta in [-15,15]:g.dash.light(x+delta,y-37,20,16,LAMP,glow*0.82)

func approaching_case(r):
 if g.demo or g.reduced or g.s.event!="" or g.grab>0 or not g.moving():return
 var route=g.s.route
 if route.queue.is_empty() or route.queue[0] not in ["箱","金箱"]:return
 var rare=route.queue[0]=="金箱"
 if g.s.opts[0] and g.s.lv>=2 and not rare:return
 var gap=maxf(0.0,route.next-g.s.d)
 if gap>0.05:return
 var base=minf(674,r.end.x+94)
 var x=roundf(base+14700.0*gap)
 if x>1260:return
 var width=clampf(1.82*(base-r.end.x-3),36.0,76.0)
 var c=COLD if rare else WARM
 var size=Vector2(width,width*0.475)
 var pos=Vector2(x,374)
 g.shadow(g,pos,42,5)
 g.dash.light(x,355,130,79,c,0.29+0.09*sin(g.t*5))
 g.draw_texture_rect(g.boxes[2 if rare else 0],Rect2(pos-Vector2(width/2,size.y),size),false)
 if x>742:
  var y=310+roundf(2*sin(g.t*4))
  g.draw_polyline(PackedVector2Array([Vector2(x-7,y),Vector2(x,y+5),Vector2(x+7,y)]),c,2.2)
  g.dash.light(x,y,33,17,c,0.48)

func encounter_time():
 if g.reduced or g.paused:return 1.0
 return clampf((g.t-seen_at)/0.32,0,1)
func scene_sync():
 var cur=g.s.event
 if cur!=seen_event:
  seen_event=cur
  seen_at=g.t

func character():
 if g.demo or g.s.event not in ["站","阿遥"] or g.car_width()>340:return
 var idx=1 if g.s.event=="站" else 0
 var stationary=g.s.home90.post98.open[idx]
 if stationary:return
 var x=241
 var y=303
 var f=encounter_time()
 var tint=Color(1.0,0.95,0.88)
 var feet=Vector2(x,y)
 g.shadow(g,feet,34,4)
 g.dash.light(x,y-60,99,150,Color("ffbd6f"),0.15)
 var h=114
 var img=g.home.people[g.home.ACTORS[idx]]
 var w=roundf(h*img.get_width()/float(img.get_height()))
 g.draw_texture_rect(img,Rect2(x-w*0.5,y-h,w,h),false,tint)
 if not g.reduced:
  g.dash.light(x,y-111,43,38,LAMP,0.18*(1.0-f))
func card(idx,c):
 var u=encounter_time()
 var panel=Rect2(722,81,458,285)
 g.dash.mist(Rect2(631,49,569,364),Color("100d1900"),Color("080916a3"),true)
 g.cockpit.panel(g,panel)
 g.dash.mist(Rect2(724,83,454,197),Color(c,0.11),Color(c,0))
 g.box(g,740,81,152+roundf(84*smoothstep(0.0,1.0,u)),2,c)
 var rect=Rect2(739,101,157,157)
 g.dash.light(813,184,179,183,c,0.23)
 g.dash.pad(rect,Color("110f18"),Color(c,0.38),3)
 if idx==4:
  g.dash.light(817,183,153,120,c,0.30)
  for i in 5:
   g.box(g,747,111+i*33,140,1,Color(c,0.09))
   g.box(g,751+i*33,108,1,141,Color(c,0.09))
  var rare=g.s.gold
  var open=u>=0.52
  var size=138
  var height=size*(0.665 if open else 0.473)
  var y=228-height
  g.dash.light(817,227,141,13,Color("090712"),0.90)
  g.draw_texture_rect(g.boxes[(2 if rare else 0)+int(open)],Rect2(748,y,size,height),false)
  if open and not g.reduced:
   var clock=fposmod(g.t-seen_at,4.3)
   for j in 6:
    var q=fposmod(clock*0.77+j*0.671,1)
    var a=0.88*sin(q*PI)
    g.dash.star(817+sin(7*j)*47,183-q*65,3+j%2,Color(c,a))
 elif idx==2:
  var id=g.book.SITE[g.book.area()]
  var wind=not g.reduced and fposmod(g.t,3.9)<0.46
  if id>=0:
   g.east.view.backdrop(g,id+1,Rect2(741,103,153,153))
   g.east.view.draw_king(g,id,Vector2(816,245),2 if wind else 0,0.52)
  else:
   var view=g.book.battle.view
   view.bg(g,view.scenery(1,g.book.area()),Rect2(741,103,153,153))
   var type=["","","larva","","mauler","crow"][g.book.area()]
   view.sprite(g,type,Vector2(816,234),1 if wind else 0,0.56)
 elif idx==1:
  g.draw_texture_rect(trader,Rect2(741,103,153,153),false)
 else:g.habitat.portrait(g,0 if idx==0 else 1,Rect2(741,103,153,153))
 if u<1:
  g.dash.mist(rect,Color(c,0),Color("131523",0.52*(1-u)),true)
