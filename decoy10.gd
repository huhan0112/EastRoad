extends RefCounted
# One voluntary rolling encounter. The horn draws a pack off the shoulder,
# with no teleport, shop, paused road costs or extra receipt to dismiss.
const SHOUT=[
 "大黄盯着草丛，尾巴一下也没动。","桥面太滑，我得推车过去。","别摘面具。都跟着前面那只小兔子。","绒线缠住了。我得停一下。","先搭把手。这一箱砸下去，脚就没了。","还有个人，行李卡在路边的沟里了。"]
const REPLY=[
 "车过桥了。大黄还在追你的尾灯。","你喇叭一响，我倒省得按车铃了。","三只小兔子，一只也没丢。","拆开了。红线还好好拴在她手上。","箱子没落地，省得满地捡钉子。","人和行李都在。给你留了个座。"]
const CALLERS=["老周","小满","阿遥","苏医生","老葛","老周"]
const TITLE=["桥边的黄狗","小满的单车","散学的队伍","冰上的红线","沉甸甸的箱子","赶车的人"]
const CORAL=Color("ff9372")
const GOLD=Color("ffc064")
const IVORY=Color("fff0dc")
const MINT=Color("94e5cb")
const INK=Color("10101c")
var g
var b
var battle
var travellers
var back_at=-10.0
var back_from=-1
var result=""
var points=0
var flash=-100.0
var blaze=-100.0
var burst_pos=Vector2.ZERO

func init(owner):
 b=owner
 g=b.g
 battle=b.battle
 travellers=g.view82.load_art("series/mile10/wayside")
func reset():
 back_at=-10.0
 flash=-100.0
 blaze=-100.0
 back_from=-1
 for z in b.data().zones:
  z.saved=int(z.get("saved",0))
  z.clean=int(z.get("clean",0))
 if active():
  var h=battle.state()
  for k in ["riders","unhurt","prize","tank","tanks"]:
   h[k]=int(h.get(k,0))
func active():
 return battle.active() and battle.state().get("decoy",false)
func open():
 return b.valid() and (b.row().post>0 or b.won(b.area()))
func blocked():
 if not open():return "清理本区据点后解锁"
 if g.paused:return "先解除暂停"
 if g.s.event!="" or g.s.dead or not g.moving():return "需要在公路上行驶"
 if g.s.gap<0.8:return "离黑雾太近"
 if g.s.inv[11]<0.25:return "先补充能源"
 if not g.east.armed():return "需要武器和弹药"
 if g.menu_clock-back_at<4.0 and back_from==b.area():return "车队正在通过"
 return ""
func summon():
 if not b.valid() or g.desk.visible or g.mini or g.s.dead or g.s.event!="" or b.film.active():return
 var reason=blocked()
 if reason!="":
  g.say(reason)
  return
 battle.begin(0,true)
 g.save_game()
func begin(h):
 var i=b.area()
 var z=b.row()
 h.riders=i
 h.unhurt=0
 h.tank=0
 h.tanks=0
 h.prize=[0,2,1,4,5,3][(z.saved+i)%6]
 h.rival=(i+z.saved)%3
 h.opening=0.93
 g.s.left=76.0+3.0*i
 if z.saved==0:g.say(SHOUT[i])
 g.mixer98.cue("horn")
func wave(h):
 var a=h.riders
 var pool=battle.ROAD[a]
 var n=mini(5,[2,2,3,3,3][h.wave]+int(a>=2)+int(h.risk>=1)+int(h.risk>=3))
 # Reserve the most dangerous concentrations for drivers who explicitly
 # turned up the fog. Each pack begins behind the driver's line of fire.
 var armor=[1.0,1.48,2.26,3.14][h.risk]*(1.0+0.13*h.wave)
 if a>=2:armor*=1.24+0.05*a
 h.tank=0
 var explosive=1+(h.wave+int(a))%(n-1)
 for i in n:
  var kind=pool.pick_random()
  if h.wave==0 and i==0:kind=[1,2,7,6,4,5][a]
  if h.wave==4 and i==0:kind=[4,5,7,6,5,1][a]
  var f=battle.spawn(kind,i,armor)
  f.at=maxf(1.76,f.at-0.11*h.wave-0.06*a-0.14*h.risk-0.11*i*h.risk)
  if i==explosive and (h.wave in [1,3,4] or h.risk>=2):
   h.tank=f.id
   # The courier trails the lead beast. The gunner has a readable window
   # to ignite the canister before the pack begins its charge.
   f.max=roundf(f.max*1.18)
   if h.risk>=2:f.at=minf(f.at,3.3+0.15*int(h.risk==2))
  if h.risk>=2 and a>=2:
   f.at=maxf(1.60,f.at-(0.36+0.17*i)*(1.0 if h.risk==3 else 0.58))
  if h.wave==4 and i==0:f.max=roundf(f.max*1.47)
  f.hp=f.max
 h.focus=h.foes[0].id
 h.clean_wave=true
 if h.wave==4:g.mixer98.cue("cable")
func hit():
 if active():battle.state().clean_wave=false
func cleared(h):
 if h.clean_wave:
  h.unhurt+=1
  flash=g.menu_clock
 if h.wave<4:
  battle.siege.battery(1)
  b.resupply(g.s,1,3)
  g.s.fire=minf(0.25,g.s.fire)
  g.s.machine=minf(0.16,g.s.machine)
func left():
 if not active():return
 # Road encounters do not send the player to a victory popup. Leaving
 # sacrifices the special loot, never the driver's equipment.
 g.say("追兵散开了    ·    未拿到车队回礼")
func reward(h):
 var z=b.row()
 var s=g.s
 var d=b.data()
 var first=z.saved==0
 z.saved+=1
 z.clean=maxi(z.clean,h.unhurt)
 z.herd+=1
 z.marks+=1
 d.streak+=1
 var part=6+b.area()+h.unhurt+2*h.risk+h.tanks
 var intel=4+h.risk+int(h.unhurt==5)
 var core=int(h.unhurt>=3)+int(d.streak%5==0)
 s.inv[7]+=part
 if core>0:
  s.inv[8]+=core
  s.core=true
 if d.streak%5==0:s.journey.kits+=1
 d.tokens+=h.unhurt
 b.add_signal(intel)
 b.hunt.find_tracks(3)
 b.resupply(s,7,16)
 b.rack.payout(0,h.unhurt==5)
 var floor_grade=2 if first or h.unhurt>=4 or h.risk>=2 else 1
 if h.risk>=2 and h.unhurt==5:floor_grade=3
 var grade=b.rarity(s,h.risk==3 and h.unhurt==5,floor_grade)
 var label=g.award(h.prize,grade,false,true,true)
 points=h.unhurt
 result="无损 %d / 5     零件 +%d     情报 +%d"%[points,part,intel]
 # Keep a queued stop or box intact. Move it to the end of the
 # rescue vignette if the convoy already passed its mile marker.
 s.route.next=maxf(s.route.next,s.d+g.velocity()*5.9/60.0)
 back_from=b.area()
 back_at=g.menu_clock
 if first:b.post(CALLERS[back_from],REPLY[back_from])
 g.mixer98.cue("horn")
 g.say("已送过险路    ·    "+label)
func button():
 if not open() or g.s.event!="" or g.mini:return
 var r=Rect2(964,333,60,61)
 var over=r.has_point(g.cockpit.cursor())
 var pos=Vector2(994,364)
 var reason=blocked()
 var ready=reason==""
 var first=b.row().saved==0
 if ready and (over or first):
  g.dash.light(994,364,96,88,GOLD,0.47 if g.reduced else 0.45+sin(g.menu_clock*4)*0.14)
 g.draw_circle(pos+Vector2(0,2),25,Color("100f18ba"))
 g.draw_circle(pos,24,Color("171620f6"))
 g.draw_arc(pos,23,0,TAU,36,GOLD if over or first and ready else Color("76624e"),2,true)
 g.cockpit.cut(g,"rescuetools",0,pos,36,Color.WHITE if ready else Color("857974"))
 if over or first:g.cockpit.keycap(g,Vector2(1013,383),"Z",over,20)
 if first and ready and not over:
  g.dash.mist(Rect2(803,337,166,54),Color("11111a00"),Color("11111af5"),true)
  g.label82(953,370,"鸣笛引敌",16,GOLD,1)
 if over:
  var next=[0,2,1,4,5,3][(b.row().saved+b.area())%6]
  var hint="鸣笛引开五波追兵    ·    回礼 "+g.PART[next]
  g.cockpit.hover_label(g,941,282,hint if ready else reason,"Z")
 if ready:g.road_hits.push_front([r,summon])
func board(h):
 var i=h.riders
 var x=456
 g.dash.mist(Rect2(393,49,411,108),Color("100f19f9"),Color("100f1900"))
 g.cockpit.cut(g,"rescuetools",1,Vector2(x,88),42)
 for k in 5:
  var p=Vector2(x+49+k*43,88)
  var c=(MINT if k<h.wave else (GOLD if k==h.wave else Color("77665b")))
  if k>0:g.box(g,p.x-33,p.y,23,2,c)
  g.draw_circle(p,9,INK)
  g.draw_circle(p,6,c)
  if k<h.wave:g.dash.icon("check",p.x,p.y,13,INK)
  if k==h.wave:g.draw_arc(p,11,0,TAU,24,c,2)
  if k==4:g.cockpit.cut(g,"hazards",6,p,31)
 var near=g.menu_clock-flash<1.15
 var marks="耐久完好" if h.clean_wave else "车身受损"
 g.label82(592,126,("无损接力  +1" if near else "无损  %d / 5"%h.unhurt),15,MINT if near or h.clean_wave else IVORY,0.5)
 if Rect2(430,55,305,76).has_point(g.cockpit.cursor()):
  g.cockpit.hover_label(g,593,139,"每波无损加碎料，四次保底稀有    ·    "+marks)
 var target=tank_foe()
 if not target.is_empty() and target.age>0.44 and target.age<=3.2 and (b.row().saved<2 or h.risk>=2):
  g.dash.light(600,164,309,58,INK,0.89)
  g.label82(600,169,"点爆油罐   ·   Z",16,GOLD,0.5)
 if h.opening>0 and not g.reduced:
  g.dash.light(600,192,720,100,INK,0.93)
  g.label82(600,198,SHOUT[i],18,IVORY,0.5)
 if h.wave>0 and h.spawn>0:
  g.dash.light(599,184,311,97,INK,0.84)
  g.label82(600,192,"精英追上来了" if h.wave==4 else "下一波",18,GOLD,0.5)
func roadside():
 if not b.valid() or g.mini or g.s.dead or g.s.event!="":return
 var span=g.menu_clock-back_at
 if back_from!=b.area() or span<0 or span>=5.9:return
 var t=clampf(span/5.9,0,1)
 var px=938 if g.reduced else roundi(1350-259*span)
 var i=back_from
 var rr=Rect2(px-84,167,168,119)
 g.shadow(g,Vector2(px,279),68,5)
 g.dash.light(px,230,231,148,GOLD,0.27)
 g.draw_texture_rect_region(travellers,rr,Rect2(i%3*288,i/3*204,288,204))
 if t>0.19 and t<0.59:
  g.dash.light(px,157,188,60,INK,0.92)
  g.label82(px,161,"已脱险",16,MINT,0.5)
func result_tag():
 if back_from!=b.area() or g.menu_clock-back_at>=4.55 or g.s.event!="" or g.mini:return
 if not g.recent_loot.is_empty() and Rect2(447,68,241,84).has_point(g.cockpit.cursor()):return
 var x=625
 g.dash.mist(Rect2(446,152,360,37),Color("15141df3"),Color("15141d88"))
 g.label82(x,177,result,14,MINT,0.5)


# A raider carries a stolen canister in from the edge. It can be shot
# once before it falls out of range. Both inputs share the same test.
func tank_foe():
 if not active():return {}
 var id=battle.state().tank
 if id<=0:return {}
 var f=battle.lookup(id)
 return {} if f.is_empty() or f.age<0.44 or f.age>3.2 or f.hp<=0 else f

func trigger():
 if active():ignite()
 else:summon()

func ignite():
 if g.paused or not active():return
 var f=tank_foe()
 if f.is_empty():return
 var h=battle.state()
 h.tank=0
 h.tanks+=1
 blaze=g.t
 burst_pos=battle.view.center(f)+Vector2(-24,-18)
 g.mixer98.cue("snap")
 g.fx.impact(burst_pos,-1,"metal")
 var base=(18+4*g.s.lv)*battle.mastery()
 for other in h.foes:
  if other.hp<=0 or other.age<0:continue
  var direct=f.id==other.id
  var point=battle.view.center(other)
  var ratio=0.47 if direct else 0.21
  if other.at<1.05:battle.stagger(other,2.7)
  else:other.at+=0.77
  battle.hurt(other,base*(1.25 if direct else 0.62)+other.max*ratio,direct,true)
  if not direct:g.fx.impact(point,-1,"metal")
 g.strike_fx(4.1,true)
 battle.siege.battery(1)
 battle.sync_target()
 g.chrome_dirty=true

func target_marker():
 var f=tank_foe()
 if f.is_empty():return
 var v=battle.view.center(f)+Vector2(-24,-18)
 var over=v.distance_to(g.cockpit.cursor())<37
 var time=(f.age-0.44)/2.76
 var radius=25 if g.reduced else 24+sin(g.t*9)
 g.dash.light(v.x,v.y,89,82,CORAL,0.5)
 g.draw_circle(v,23,Color("18101bc2"))
 g.draw_arc(v,radius,-PI/2,TAU*(1-time)-PI/2,29,IVORY if over else GOLD,2.6,true)
 b.delivery.view.sprite(g,1,v.x,v.y,37)
 for side in [-1,1]:
  g.draw_line(v+Vector2(18*side,0),v+Vector2(31*side,0),IVORY,2)
  g.draw_line(v+Vector2(0,18*side),v+Vector2(0,31*side),IVORY,2)
 if not g.paused:g.road_hits.push_front([Rect2(v-Vector2(36,36),Vector2(72,72)),ignite])

func sparks():
 var u=(g.t-blaze)/0.55
 if u<0.0 or u>=1.0 or g.reduced:return
 var p=burst_pos+g.shake
 var f=1.0-u
 g.dash.light(p.x,p.y,290,206,Color("ff6026"),f*0.82)
 g.dash.light(p.x,p.y,148,118,GOLD,f*0.71)
 g.draw_arc(p,17+85*(1-pow(f,2)),0,TAU,28,Color(GOLD,f*0.62),4*f+1,true)
 for j in 24:
  var direction=Vector2.RIGHT.rotated(j*TAU/24.0)
  var dist=62+(j*73)%89
  var pos=p+direction*dist*(1-f*f)+Vector2(0,u*u*79-u*55)
  var c=GOLD if j%3==0 else CORAL
  if j%2==0:
   g.draw_line(pos,pos-direction*(3+f*17),Color(IVORY if j%4 else c,f),1+3*f)
  else:g.dash.star(pos.x,pos.y,8*f,Color(c,f))
