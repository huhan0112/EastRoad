extends RefCounted
# Measured in moving kilometres, so a stop, a dungeon or offline time can't
# consume an unclaimed pickup. Far shoulder props scroll at pavement speed.
const START=0.158
const SCALE=245.0*60.0
const GAP=[0.266,0.215,0.309,0.224,0.291,0.252]
var g
var e
var sheet
var flying=0.0
var launch=Vector2.ZERO
var last_kind=0

func init(game,expedition):
 g=game
 e=expedition
 sheet=g.view82.load_art("series/east98/salvage")

func ensure():
 var d=e.data()
 if not d.has("roadside"):d.roadside=[START,0,0]
 d.roadside[1]=int(d.roadside[1])
 d.roadside[2]=int(d.roadside[2])
 flying=0.0

func x():
 return roundf(480.0+e.data().roadside[0]*SCALE)

func allowed():
 return not g.demo and not g.s.dead and g.s.n>=4 and (g.book.auto_arm() or (not g.pilot() and not g.mini)) and g.s.event=="" and g.moving()

func visible():
 return allowed() and x()<=1310 and x()>=-110

func reachable():
 return visible() and not g.paused and x()>=335 and x()<=1160

func next(a):
 a[0]=GAP[a[1]%6]
 a[1]=(a[1]+1)%6

func advance(dist):
 if dist<=0 or not allowed():return
 var a=e.data().roadside
 if a[0]>0.060:
  var next_km=g.s.route.next
  if not e.first_east() and e.data().branch==0:next_km=minf(next_km,g.s.journey.next_threat)
  if next_km-g.s.d<0.11 and a[0]<0.070:return
 a[0]-=dist
 if g.book.auto_arm() and x()<=735 and reachable():
  collect()
 elif x()< -110:next(a)

func collect():
 if not reachable():return
 var a=e.data().roadside
 launch=Vector2(x(),242)
 last_kind=a[1]
 next(a)
 a[2]=(a[2]+1)%3
 g.s.inv[7]+=1
 if a[2]==0:g.s.journey.kits+=1
 g.fx.sound("loot")
 flying=g.t+0.51
 var msg="路边回收　·　零件 +1　　"
 msg+=("维修包 +1" if a[2]==0 else "回收 %d/3 可得维修包"%a[2])
 g.say(msg)
 g.save_game()
 g.queue_redraw()

func paint():
 if not visible():return
 var a=e.data().roadside
 var px=x()
 var ready=px>=335 and px<=1160
 var r=Rect2(px-90,191,180,98)
 g.shadow(g,Vector2(px,289),70,6)
 if ready:g.dash.light(px,265,152,96,g.BRASS,0.23)
 g.draw_texture_rect_region(sheet,r,Rect2(a[1]%3*216,int(a[1]/3)*118,216,118),Color.WHITE if ready else Color("aba1a4"))
 if not ready or g.book.auto_arm():return
 var lx=clampf(px,398,1103)
 var by=147 if g.reduced else 147+roundi(2*sin(g.t*5))
 var mark=Rect2(lx-78,by,156,35)
 g.dash.pad(mark,Color("19151cf5"),g.BRASS,6)
 g.label82(lx,by+23,"E　回收　%d/3"%a[2],16,g.BRASS,0.5)
 g.draw_colored_polygon(PackedVector2Array([Vector2(lx-5,by+35),Vector2(lx+5,by+35),Vector2(lx,by+41)]),g.BRASS)
 g.road_hits.push_front([Rect2(px-96,by-5,192,152),collect])

func trail():
 if g.demo or flying<=g.t or g.reduced or g.s.event!="":return
 var q=clampf(1.0-(flying-g.t)/0.51,0,1)
 var end=Vector2(g.cx+44,302)
 for j in 5:
  var u=clampf(q*1.35-0.075*j,0,1)
  var p=launch.lerp(end,u)
  p.y-=sin(u*PI)*(64+9*j)
  if u>0 and u<1:g.dash.star(p.x,p.y,8-0.75*j,Color(g.BRASS,1.0-u*0.6))
 var p=launch.lerp(end,q)
 p.y-=sin(q*PI)*94
 var w=56*(1.0-q*0.7)
 g.stamp83(g,g.icons[45],p.x-w/2,p.y-w/2,w,w)
