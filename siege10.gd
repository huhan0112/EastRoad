extends RefCounted
# The gate's special is independent of the ordinary attack clock. Each boss has
# a different way out. A charged volley is the optional common fallback.
const SPECIAL=["绞盘回卷","重铠闭合","孵化","落雷","炮塔装填","冒名呼叫"]
const DEFEND=["瞄准绞盘","反制冲锋","清掉幼虫","反制蓄电","击破炮塔","锁定双闪灯"]
const RIVAL=["铁背","领嚎","疾走"]
const PERIOD=[12.4,13.2,11.2,12.0,12.4,12.0]
const LENGTH=[4.8,5.4,5.8,5.2,6.0,6.6]
const COLOR=[Color("ffbf5a"),Color("ffc268"),Color("ebb76a"),Color("68dfff"),Color("ff8855"),Color("ce99ff")]
var a
var b
var g
var bullets=[]
var flash_at=-9.0
var break_at=-9.0
var focus_point=Vector2.ZERO
var echo=0.0
var marks=[]
var ability=-1
func init(owner):
 a=owner
 b=a.b
 g=a.g

func reset():
 bullets.clear()
 flash_at=-9.0
 break_at=-9.0
 marks.clear()
 ability=-1
 if a.active():
  var h=a.state()
  h.rival=int(h.get("rival",-1))
  h.cadence=int(h.get("cadence",0))
  h.hazard=float(h.get("hazard",8.8))
  h.special=float(h.get("special",0.0))
  h.shield=float(h.get("shield",0.0))
  h.target=int(h.get("target",0))
  h.heat=float(h.get("heat",0.0))
  h.lamp=int(h.get("lamp",0))
  h.core_hp=float(h.get("core_hp",0))
  h.core_max=float(h.get("core_max",0))
  h.add=int(h.get("add",0))
  for f in h.foes:f.pull=float(f.get("pull",0.0))

func enter(h):
 reset()
 if h.kind==0 and b.row().herd%5==4:h.rival=(int(b.row().herd/5)+b.area())%3
 if h.kind in [1,2,3,5] and (h.risk>=2 or b.area()>=2):h.rival=(h.kind+b.area()+h.risk)%3

func leader(f):
 if not a.active() or f.is_empty() or f.boss:return false
 var h=a.state()
 return h.rival>=0 and f.lane==0 and ((h.kind==0 and not b.decoy.active()) or h.wave==a.waves()-1)

func boost(f):
 if not leader(f):return
 var h=a.state()
 f.max=roundf(f.max*[2.45,1.95,1.85][h.rival])
 f.hp=f.max
 if h.rival==2:f.at=maxf(1.8,f.at-0.82)

func battery(n):
 var d=b.data()
 var old=d.charge
 d.charge=mini(4,old+n)
 if old<4 and d.charge==4:
  g.chrome_dirty=true
  if not g.pilot():g.mixer98.cue("stamp")

func ready():
 if not a.active() or b.data().charge<4 or g.paused or g.s.dead or a.state().opening>0:return false
 # A volley hits the pack. Tab can point at an entering decoy while the boss
 # is already exposed, so the cursor alone must never suppress this action.
 for f in a.group():
  if f.hp>0 and f.age>0.40:return true
 return false

# Caps are fractions of full health, so a weakened target can still be finished.
# Resolve after exposed-weakness effects. A signal stick can boost an uncapped hit.
func volley_cap(foe,main):
 if foe.boss:return 0.10
 if b.hunt.leader(foe):return 0.18
 if leader(foe):return 0.46 if main else 0.32
 return 0.64 if main else 0.42

func fire():
 if not ready():return
 var h=a.state()
 var f=a.focus()
 if f.age<=0.40:
  for visible in a.group():
   if visible.hp>0 and visible.age>0.40:
    f=visible
    break
 b.data().charge=0
 b.coach.learn(b.coach.VOLLEY)
 h.burst=0.62
 h.buff=maxf(3.0,h.buff)
 flash_at=g.t
 bullets.clear()
 g.mixer98.cue("diesel")
 var base=(32+g.s.lv*7.0+g.dmg(0)*0.53+g.dmg(1)*0.69)*a.mastery()
 if h.special>0:interrupt(true)
 var pos=Vector2(g.cx,clampf(g.vehicle_rect().position.y,195,315))
 for enemy in h.foes:
  if enemy.hp<=0 or enemy.age<0:continue
  var point=a.view.center(enemy)
  for k in (4 if enemy.id==f.id else 1):
   bullets.append([pos+Vector2((k-1)*13,-4),point+Vector2(4*k,-3*k),k*0.039])
  var main=enemy.id==f.id
  var amount=base*(1.12 if enemy.boss else (0.72 if main else 0.48))
  if enemy.type==4:enemy.shock=4.5
  a.hurt(enemy,amount,true,false,volley_cap(enemy,main))
  g.fx.impact(point,1 if point.x>pos.x else -1,"metal")
 # This brief opening benefits follow-up shots, not the volley itself.
 h.flare=maxf(1.6,h.flare)
 g.s.fire=minf(g.s.fire,0.18)
 g.s.machine=minf(g.s.machine,0.10)
 g.recoil=Vector2.ONE
 g.strike_fx(5.0,true)
 a.sync_target()
 g.chrome_dirty=true

func interrupt(by_volley=false):
 if not a.active():return
 var h=a.state()
 if h.special<=0:return
 var area=b.area()
 var king=a.first()
 if king.is_empty():return
 h.special=0.0
 h.shield=0.0
 h.weaken=maxf(h.weaken,4.0)
 h.link=0.0
 h.target=0
 h.heat=0.0
 h.broken+=1
 h.core_hp=0.0
 h.hazard=PERIOD[area]-h.phase*0.65
 queue_phase(h)
 break_at=g.t
 focus_point=a.view.center(king)
 g.s.journey.guard=minf(g.trip.max_guard()+b.rack_bonus(4),g.s.journey.guard+6.0)
 g.mixer98.cue("snap" if area in [0,1,4] else "shield")
 g.fx.impact(focus_point,1,"metal")
 g.drops.append([focus_point,["脱钩","碎甲","断巢","回流","炸膛","识破"][area],g.JADE,0.0])
 if not by_volley and area in [3,4]:a.hurt(king,(85+g.s.lv*8)*a.mastery(),false)
 g.strike_fx(3.8,true)

func counter(f):
 battery(1)
 var h=a.state()
 if not f.boss:return
 if h.special<=0:return
 match b.area():
  0,1,3:interrupt()
  2:h.special+=0.65
  4:h.core_hp=maxf(0,h.core_hp-0.52*h.core_max)
  5:
   if h.focus==h.target:interrupt()

func queue_phase(h):
 if h.delay<=0:return
 h.hazard=minf(h.hazard,h.delay)
 h.delay=0.0

func begin(king):
 var h=a.state()
 var area=b.area()
 h.cadence+=1
 h.special=LENGTH[area]
 h.hazard=0.0
 h.target=king.id
 h.heat=0.0
 match area:
  0:
   h.core_max=78.0+24.0*h.phase
   h.link=maxf(h.link,1.65*(1-b.rack_bonus(2)*0.01))
  1:
   h.shield=5.3
   if king.at>1.05:king.at=clampf(king.at,2.4,3.6)
  2:
   a.add_foe(7)
   if h.phase>=1:a.add_foe(7)
   var add=last_minion()
   if not add.is_empty():h.target=add.id
  3:
   if king.at>1.05:king.at=clampf(king.at,2.4,3.2)
   h.heat=1.0
  4:
   h.core_max=320.0+40.0*h.phase
   h.shield=h.special
  5:
   a.add_foe(2)
   if h.phase>0:a.add_foe(1)
   var group=[]
   for f in h.foes:
    if f.hp>0 and f.id!=h.focus:group.append(f)
   if not group.is_empty():h.target=group[(h.cadence+h.phase)%group.size()].id
   h.lamp=0
 h.core_hp=h.core_max
 if not g.pilot():g.mixer98.cue("radio" if area==5 else ("cable" if area==0 else "alert"))

func last_minion():
 var last={}
 for f in a.group():
  if f.hp>0 and not f.boss:last=f
 return last

func shot(f,power):
 var h=a.state()
 if leader(f) and h.rival==0 and h.buff<=0 and not b.rack_bonus(0):return power*0.58
 if not f.boss:return power
 if h.special>0:
  match b.area():
   0,4:
    if h.heat>0 or h.focus==f.id:
     h.core_hp=maxf(0,h.core_hp-power*(1.9 if h.heat>0 else 0.64))
     if h.core_hp<=0:interrupt()
    if b.area()==4 and h.shield>0:power*=0.47
   1:
    if h.shield>0:power*=0.44
   2:
    if not last_minion().is_empty():power*=0.60
   5:
    if h.target!=h.focus:power*=0.42
 return power

func mark():
 if not a.active() or g.paused:return
 var h=a.state()
 if h.special<=0:return
 if b.area() in [0,4]:
  h.heat=2.55
  if not a.first().is_empty():a.select(a.first().id)
 elif b.area() in [2,5] and not a.lookup(h.target).is_empty():
  a.select(h.target)
  if b.area()==5:h.lamp+=1

func failed(king):
 var h=a.state()
 var s=g.s
 var area=b.area()
 var penalty=[12.0,17.0,6.0,28.0,36.0,24.0][area]*(1.0+0.12*h.risk)
 match area:
  0:
   h.link=4.4*(1-b.rack_bonus(2)*0.01)
   s.gap=maxf(0.0,s.gap-0.28)
  1:
   h.shield=0
   s.journey.guard*=0.25
  2:
   king.hp=minf(king.max,king.hp+king.max*0.036)
   a.add_foe(7)
  3:
   s.fire+=1.25
   s.machine+=1.25
   h.heat=0.0
  4:
   h.shield=0
   h.weaken=2.5
  5:
   s.gap=maxf(0,s.gap-0.49)
   h.focus=king.id
 var damage=penalty*g.armor()
 var guarded=minf(s.journey.guard,damage)
 s.journey.guard-=guarded
 damage-=guarded
 s.hp-=damage
 s.journey.since_hit=0.0
 h.hazard=PERIOD[area]-h.phase
 queue_phase(h)
 h.special=0.0
 h.target=0
 var point=Vector2(g.cx,284)
 g.fx.impact(point,-1,"metal")
 g.drops.append([point,SPECIAL[area]+("  −%d"%ceili(damage) if damage>0 else "  格挡"),g.FIRE,0.0])
 g.strike_fx(6.5,true)

func tick(dt):
 if not a.active():return
 var h=a.state()
 if h.kind==0 and b.won(2) and b.data().assist and ready() and (h.foes.size()>=2 or h.rival>=0 or g.pilot()):
  fire()
 if h.kind!=4:return
 var king=a.first()
 if king.is_empty():return
 h.shield=maxf(0,h.shield-dt)
 h.heat=maxf(0,h.heat-dt)
 if h.special<=0:
  h.hazard-=dt
  if h.hazard<=0:begin(king)
  return
 if b.area() in [0,4] and h.core_hp<=0:
  interrupt()
  return
 if b.area()==2 and last_minion().is_empty():
  interrupt()
  return
 if b.area()==5:
  if a.lookup(h.target).is_empty() or h.focus==h.target and h.special<LENGTH[5]-0.35:
   interrupt()
   return
 h.special-=dt
 if h.special<=0:failed(king)

func draw_volley():
 if bullets.is_empty():return
 if g.reduced:
  bullets.clear()
  return
 var elapsed=g.t-flash_at
 if elapsed>0.68:
  bullets.clear()
  return
 for path in bullets:
  var u=(elapsed-path[2])/0.245
  if u>=1.0 and u<1.56:
   var fade=1.0-(u-1.0)/0.56
   g.dash.light(path[1].x,path[1].y,63,49,Color("fda55f"),fade*0.6)
   g.dash.star(path[1].x,path[1].y,14*fade,Color("fff7a4",fade))
  if u<=0 or u>=1:continue
  var p=path[0]
  var q=path[1]
  var dest=p.lerp(q,u)-Vector2(0,78*sin(PI*u))
  var t=maxf(0.0,u-0.15)
  var src=p.lerp(q,t)-Vector2(0,78*sin(PI*t))
  g.draw_line(src,dest,Color("f48543ae"),6)
  g.draw_line(src.lerp(dest,0.3),dest,Color("fff7a4"),3)
  g.dash.star(dest.x,dest.y,6,g.IVORY)

func draw():
 if not a.active():return
 var h=a.state()
 var king=a.first()
 var area=b.area()
 var v=a.view
 var dt=g.t-break_at
 if dt>0 and dt<0.48 and not g.reduced:
  for j in 12:
   var p=focus_point+Vector2.RIGHT.rotated(j*TAU/12.0)*(28+89*dt)
   g.draw_line(p,p+(p-focus_point).normalized()*13.0,Color(g.JADE,1-dt/0.48),3)
 if king.is_empty() or h.special<=0:return
 var p=v.center(king)
 var alpha=0.70 if g.reduced else 0.61+0.20*sin(11.0*g.t)
 var color=COLOR[area]
 var pct=clampf(h.special/LENGTH[area],0,1)
 if area in [0,4]:
  if area==4:p=v.feet(king)+Vector2(34,-150)
  var hit=Rect2(p-Vector2(43,43),Vector2(86,86))
  var hot=hit.has_point(g.cockpit.cursor())
  if area==4:
   g.cockpit.cut(g,"hazards",4,p,90)
   if h.special<1.5:
    var muzzle=p+Vector2(-43,-16)
    g.dash.light(muzzle.x,muzzle.y,84,61,g.FIRE,alpha)
    var end=Vector2(g.cx,322)
    g.draw_dashed_line(muzzle,end,Color(g.FIRE,0.55),2,9)
  var on=h.heat>0
  var c=g.JADE if on else (g.IVORY if hot else color)
  g.dash.light(p.x,p.y,95,95,c,0.35*alpha)
  g.draw_arc(p,33,0,TAU,48,Color("201820"),5,true)
  g.draw_arc(p,33,-PI*0.5,-PI*0.5+TAU*clampf(h.core_hp/maxf(1,h.core_max),0,1),48,c,3,true)
  g.dash.edge(hit,c)
  g.road_hits.push_front([hit,mark])
 elif area==1 or area==3:
  var center=v.feet(king)+Vector2(26 if area==3 else 65,-103)
  g.dash.light(center.x,center.y,155,131,color,0.36*alpha)
  for j in 3:
   var angle=(0 if g.reduced else g.t*1.28)+TAU*j/3
   g.draw_arc(center,72-12*(1-pct),angle,angle+1.22,24,Color(color,alpha),3,true)
  if area==3:
   g.dash.light(g.cx,375,hi_width(),27,color,0.62*alpha)
   if not g.reduced and pct<0.26:g.motion.lightning(Vector2(g.cx-32,103),Vector2(g.cx,365),1.0-pct/0.26,false)
 elif area==2:
  for f in h.foes:
   if f.boss or f.hp<=0:continue
   var loc=v.center(f)
   g.draw_dashed_line(p,loc,Color(color,alpha*0.7),2,12)
   g.dash.edge(Rect2(loc-Vector2(28,25),Vector2(56,50)),color)
 elif area==5:
  var t=fposmod(g.t,1.35)
  for f in h.foes:
   if f.hp<=0:continue
   var target=h.target==f.id
   var loc=v.center(f)
   var on=t<0.19 or (target and t>0.34 and t<0.55)
   if g.reduced:on=target
   var pos=loc+Vector2(0,-17 if not f.boss else 0)
   var tint=g.JADE if target else color
   if on:g.dash.light(pos.x,pos.y,85,67,tint,0.72)
   for k in (2 if target else 1):
    var pt=pos+Vector2(12*k-6 if target else 0,0)
    g.draw_circle(pt,7,Color("0e1421"))
    g.draw_circle(pt,5,tint if on else Color("51425d"))
    if on:g.dash.star(pt.x,pt.y,5,g.IVORY)
   if target:g.road_hits.push_front([Rect2(pos-Vector2(36,30),Vector2(72,60)),mark])

func hi_width():return g.car_width()*1.15

func tell():
 var h=a.state()
 if h.special<=0:return
 var area=b.area()
 var pct=clampf(h.special/LENGTH[area],0,1)
 var c=COLOR[area]
 var r=Rect2(484,112,232,43)
 g.draw_rect(r,Color("10111cee"))
 g.cockpit.cut(g,"hazards",area,Vector2(508,132),33)
 var command=DEFEND[area]
 if area in [0,4]:
  command="弱点锁定" if h.heat>0 else ("点击绞盘" if area==0 else "点击炮塔")
 g.label82(533,138,command,16,g.IVORY)
 g.label82(701,138,"%.1f"%h.special,15,c,1)
 g.box(g,486,152,228*pct,3,c)
 if area in [0,4] and h.heat<=0:g.road_hits.push_front([r,mark])

func bar():
 var n=g.chrome
 var d=b.data()
 var active=ready()
 var r=Rect2(250,415,191,33)
 var hot=r.has_point(g.cockpit.cursor())
 var c=g.BRASS if not active else g.JADE
 if active:
  g.cockpit.plate(n,r,"ready",Color(1.14,1.14,1.15) if hot else Color.WHITE)
  g.cockpit.cut(n,"hazards",8,Vector2(286,432),27)
  g.label82(314,438,"齐射",16,Color("112623"))
  g.cockpit.keycap(n,Vector2(389,431),"D")
  g.chrome_hits.append([r,fire])
 else:
  g.cockpit.cut(n,"hazards",8,Vector2(276,432),24)
  for j in 4:
   var x=297+j*29
   var z=Color("e7a450") if j<d.charge else Color("3e393d")
   n.draw_colored_polygon(PackedVector2Array([Vector2(x+4,426),Vector2(x+27,426),Vector2(x+23,437),Vector2(x,437)]),z)
   if j<d.charge:g.box(n,x+5,427,20,2,Color("ffdd8c"))
 if hot:g.cockpit.hover_label(n,349,368,"齐射全场，打断首领" if active else "精准反制和连续击退可充能","D")
