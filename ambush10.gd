extends RefCounted
# Threat simulation is separate from pose interpolation. Focus is a stable enemy ID,
# so destroying one member of a pack never sends a shot to a different sprite.
const NAMES=["雾犬","拖链鬣狗","窃火鸦","油囊虫","路钉兽","拆车熊","雪线狐","刺翅幼虫"]
const ATTACK=["扑击","绞索","啄击","抽油","撞甲","重击","冻咬","振翅"]
const ADVICE=["扑击前反制","拖链会把黑雾拉近","命中会夺走弹药","小心它偷走燃料","反制可击碎尖刺","重击穿透部分护盾","命中会延长装填","翅声会唤来同类"]
const HP=[29,41,24,31,54,85,32,26]
const HIT=[12,15,9,11,17,22,13,10]
const GAP=[4.6,5.4,4.25,5.0,5.5,6.2,4.3,4.1]
const ROAD=[[0,0,1,1,2,3,4],[0,1,2,3,4,4,5],[0,2,3,5,7,7],[2,4,5,6,6,6],[1,3,3,4,5,7],[1,2,3,4,5,6,7]]
const GUARD_HP=[4360,6940,14500,20200,29600,43200]
const TIME=[109.0,116.0,123.0,132.0,143.0,154.0]
const PHASE_NAMES=[
 ["清障铲","绞盘锁定","发动机过载"],["撞角冲锋","铁轨装甲","失控变轨"],
 ["巡巢","鸣囊呼唤","蜂群风暴"],["积电","弧光干扰","落雷封锁"],
 ["前炮塔","副炮齐射","锅炉泄压"],["假频率","中继车","最后的灯"]
]
const ACTIONS=[
 ["冲撞","抛钩","绞杀"],["冲锋","破甲撞击","变轨"],["俯冲","唤巢","振翅"],
 ["角击","电磁波","落雷"],["开炮","齐射","泄压"],["灯闪","假信号","黑潮"]
]
const ATLAS=preload("res://arena10.gd")
var b
var g
var view=ATLAS.new()
var siege=preload("res://siege10.gd").new()
var ghosts=[]
var pulse=-1.0
var pulse_at=Vector2.ZERO
var wash=-1.0
var intro=-1.0
var aim_pos=Vector2.ZERO

func init(owner):
 b=owner
 g=b.g
 view.init(self)
 siege.init(self)
func reset():
 siege.reset()
 ghosts.clear()
 wash=-2.0
 pulse=-2.0
 intro=-2.0
 if active():
  var h=state()
  for key in ["kind","wave","serial","focus","parry","shots","kills","phase","help","last","risk","escort","broken","add","dash","target","score"]:h[key]=int(h[key])
  h.perfect_at=float(h.get("perfect_at",-1.0))
  h.perfects=int(h.get("perfects",0))
  h.rotation=float(h.get("rotation",0))
  h.delay=float(h.get("delay",0))
  for foe in h.foes:
   for k in ["id","type","lane","hits","cycle"]:foe[k]=int(foe[k])
  sync_target()
func burst():siege.fire()
func active():
 return b.valid() and g.s.event in ["守关","追猎"] and not b.data().current.is_empty()
func state():return b.data().current
func guard():return active() and state().kind==4
func arena():return active() and state().kind!=0
func group():return state().foes
func waves():return 5 if b.decoy.active() else [1,3,3,3,1,4,1][state().kind]
func first():
 if not active():return {}
 for foe in group():
  if foe.hp>0 and foe.boss:return foe
 return {}
func lookup(id):
 for foe in group():
  if foe.id==id and foe.hp>0:return foe
 return {}
func earliest():
 var victim={}
 for f in group():
  if f.hp<=0:continue
  if victim.is_empty() or f.at<victim.at:victim=f
 return victim
func focus():
 var foe=lookup(state().focus)
 if foe.is_empty():foe=earliest()
 return foe
func next_target():
 if not active() or g.paused:return
 var ids=[]
 for f in group():
  if f.hp>0:ids.append(f.id)
 if not ids.is_empty():select(ids[(ids.find(state().focus)+1)%ids.size()])
func select(id):
 if not active() or lookup(id).is_empty():return
 state().focus=id
 if group().size()>1:b.coach.learn(b.coach.TARGET)
 sync_target()
 g.fx.sound("metal")
func sync_target():
 var s=g.s
 var f=focus()
 if f.is_empty():
  s.enemy=0
  s.attack=8.0
  return
 state().focus=f.id
 s.enemy=f.hp
 s.top_hp=f.max
 s.attack=earliest().at

func begin(kind,decoy=false):
 if active() or not b.valid() or g.s.dead or kind not in [0,1,2,3,4,5,6]:return
 if decoy and (kind!=0 or b.decoy.blocked()!=""):return
 var s=g.s
 var d=b.data()
 var h={"kind":kind,"decoy":decoy,"serial":0,"wave":0,"foes":[],"focus":-1,"parry":0,"shots":0,"kills":0,"phase":0,"help":0,"risk":d.risk,
  "item_cd":0.0,"flare":0.0,"perfect_at":-1.0,"perfects":0,"rotation":0.0,"delay":0.0,"weaken":0.0,"buff":0.0,"assist":3.8,"link":0.0,"last":-1,"escort":100,"stamp":s.clock,
  "spawn":0.0,"broken":0,"add":0,"dash":0,"target":0,"score":0,"burst":0.0,"opening":2.1 if kind==4 and b.row().attempts==0 else 0.55}
 d.current=h
 d.receipt={}
 d.recovered=false
 s.event="守关" if kind==4 else "追猎"
 if kind==6:b.coach.learn(b.coach.HUNT)
 siege.enter(h)
 s.journey.battles+=1
 s.east98.cool=0.0
 s.east98.active=-1
 s.shield=g.unique_effect(2) or (s.k==1 and s.lv>=6)
 s.tethered=false
 s.guard_return=false
 s.left=(TIME[b.area()] if kind==4 else (24.0 if kind==0 else 86.0))
 if kind==5:s.left=110.0
 if kind==0 and h.rival>=0:s.left=37.0
 b.hunt.setup(h)
 if decoy:b.decoy.begin(h)
 s.age=0.0
 s.fire=0.64
 s.machine=0.48
 if kind==4:b.row().attempts+=1
 s.journey.guard=minf(g.trip.max_guard()+b.rack_bonus(4),s.journey.guard+b.rack_bonus(4)+(6 if g.variant(2,2) else 0))
 g.motion.begin_wave()
 g.east.dead_boss=-1
 g.dying=0
 g.show_time=0
 g.recent_loot={}
 g.drops.clear()
 g.chrome_dirty=true
 intro=g.t
 ghosts.clear()
 spawn_wave()
 if kind==4:g.mixer98.cue("diesel" if b.area() in [0,1,4,5] else "call")
 sync_target()

func spawn_wave():
 var h=state()
 var a=b.area()
 var roster=[]
 if b.decoy.active():
  b.decoy.wave(h)
  return
 var danger=1.0+0.14*h.risk
 match h.kind:
  6:
   b.hunt.begin()
   return
  0:
   var nr=1
   if b.row().km>1.0 and randf()<(0.47+a*0.09):nr+=1
   if h.rival>=0 and b.row().post>0:nr+=1
   if a>=2 and randf()<0.33+0.09*(a-2):nr+=1
   if b.row().km>=2.4:nr+=mini(2,h.risk)+int(h.risk>=3 and randf()<0.64)
   for i in mini(5,nr):roster.append(ROAD[a].pick_random())
   if a==0 and b.row().post==0 and b.row().km<3.2:
    roster=[[1],[2,0],[3],[0],[1],[2],[4]][b.row().herd%7]
    if b.row().herd<5:h.rival=-1
   elif a==0 and b.row().kills<2:roster=[1]
  1:
   var types={2:[[7,2],[3,4,7],[5,6,7]],4:[[3,3],[4,5,7],[4,3,5,2]],5:[[2,1],[1,6,2],[6,5,4,2]]}
   roster=types.get(a,[[3,2],[3,4,7],[5,6,7]])[h.wave]
  2:roster=[[3,1],[4,3],[5,1]][h.wave] if a<2 else [[3,ROAD[a][0]],[4,3,ROAD[a][1]],[5,1,ROAD[a][2]]][h.wave]
  3:roster=[[0,0],[2,1,0],[1,4,2]][h.wave] if a==0 else [[0,2],[2,1,ROAD[a][0]],[1,4,2,ROAD[a][-1]]][h.wave]
  4:
   spawn(8+a,0,1.0,true)
   if a==5:spawn(4,1,danger)
   return
  5:roster=[[1,0],[3,2],[4,1,2],[5,0,1]][h.wave]
 if h.kind in [1,2,3,5] and a>0:roster[roster.size()-1]=ROAD[a].pick_random()
 if h.kind!=0 and h.risk>0 and roster.size()<5:
  for j in mini(5-roster.size(),mini(2,h.risk)):roster.append(ROAD[a].pick_random())
 for i in roster.size():spawn(roster[i],i,danger*(1.0+0.15*h.wave),false)
 if not group().is_empty():h.focus=group()[0].id

func spawn(kind,lane,scale=1.0,boss=false):
 var h=state()
 var a=b.area()
 var s=g.s
 h.serial+=1
 var hp=GUARD_HP[a]*(1.0+h.risk*0.14) if boss else HP[kind]*scale*[1.09,1.9,2.8,3.6,4.85,6.3][a]
 if h.kind in [1,2,3,5]:hp*=1.35
 if h.kind==4 and not boss:hp*=1.09
 # Even a road horde has staggered wind-ups. Reserve the parry window for the
 # first threat. Splash damage and a perfectly timed pulse help with overlap.
 var delay=(4.5 if boss else 3.0+lane*1.23)+b.rack_bonus(8)*0.001
 if h.kind==0 and s.n<5:delay+=0.45
 var f={"type":kind,"id":h.serial,"lane":lane,"boss":boss,"hp":roundf(hp),"max":roundf(hp),"at":delay,"age":-0.16*lane,
  "reel":0.0,"pull":0.0,"kick":0.0,"hits":0,"warned":false,"cycle":0,"shock":0.0,"wind":false}
 siege.boost(f)
 group().append(f)
 return f

func name_of(f):
 if b.hunt.leader(f):return b.hunt.NAMES[b.area()]
 if siege.leader(f):return siege.RIVAL[state().rival]+" · "+NAMES[f.type]
 return b.BOSS[b.area()] if f.boss else NAMES[f.type]
func action(f):
 if b.hunt.leader(f):return b.hunt.STRIKE[b.area()]
 return ACTIONS[b.area()][state().phase] if f.boss else ATTACK[f.type]
func can_counter():
 if not active() or g.s.east98.cool>0:return false
 var f=earliest()
 return not f.is_empty() and f.at>0 and f.at<=1.05

func stagger(f,duration):
 # Save the attack's actual extension so a parry during the wind-up never
 # teleports an enemy along the whole path just to play a recoil animation.
 f.pull=smoothstep(0.0,1.0,1.0-clampf(f.at/0.43,0.0,1.0))
 f.at=duration
 f.warned=false
 f.wind=false
 f.reel=0.40
 f.kick=0.0
 f.cycle+=1

func parry():
 if not active() or g.paused or g.s.dead or g.s.east98.cool>0:return
 var h=state()
 var f=earliest()
 if f.is_empty():return
 var ok=can_counter()
 var last_moment=ok and f.at<=0.38
 var point=view.center(f)
 if h.opening>0 or f.age<0:return
 var dmg=8+g.s.lv
 var word="脉冲"
 if ok:
  word="反制"
  dmg=21+3*g.s.lv+(35 if g.east.build(2,0) else 0)+int(b.rack_bonus(6))
  if f.boss:
   dmg*=2
   match b.area():
    0:
     h.link=0
     if h.phase>0:
      word="断链"
      h.broken+=1
      h.weaken=3.2
      g.mixer98.cue("snap")
    1:
     h.weaken=5.0
     word="破甲"
    2:
     h.weaken=3.6
     word="打断"
    3:
     dmg+=92
     word="反射"
    4:
     h.weaken=3.4
     word="泄压"
    5:
     h.weaken=3.0
     word="破译"
  elif f.type==1:
   word="断链"
   g.mixer98.cue("snap")
  elif f.type==4:f.shock=4.0
  if last_moment:
   dmg=roundi(dmg*1.38)
   h.perfect_at=g.s.clock
   h.perfects+=1
   word="精准 · "+word
   siege.battery(1)
   g.s.fire=minf(g.s.fire,0.19)
   g.s.machine=minf(g.s.machine,0.11)
  siege.counter(f)
  if b.hunt.leader(f):b.hunt.crack(f)
  h.parry+=1
  h.buff=4.0
  b.row().perfect+=1
  g.s.journey.guard=minf(g.trip.max_guard()+b.rack_bonus(4),g.s.journey.guard+5+b.rack_bonus(12))
  if b.won(3):
   g.s.inv[11]=minf(12,g.s.inv[11]+0.04)
   g.s.fire*=0.3
   g.s.machine*=0.3
  stagger(f,4.1 if f.boss else 4.3)
  g.mixer98.cue("shield")
  for other in group():
   if other.hp<=0 or other.id==f.id:continue
   if other.at<1.25:other.at+=1.2
   hurt(other,6+g.s.lv+b.rack_bonus(6),false)
 else:g.fx.sound("metal")
 g.s.east98.cool=(2.55 if ok else 3.9)*(1.0-b.rack_bonus(3)*0.01)
 g.motion.cooldown=g.s.east98.cool
 hurt(f,dmg*mastery(),false)
 pulse=g.t
 pulse_at=point
 g.fx.impact(point,-1,"metal")
 g.strike_fx(4.9 if ok else 2.0,ok)
 g.drops.append([point,word+"  −%d"%int(dmg*mastery()),g.JADE if ok else g.BRASS,0.0])
 g.chrome_dirty=true
 sync_target()

func mastery():
 # Optional recon yields a permanent local advantage. A skilled pilot may take a
 # pass early. Equipment earned elsewhere still works when returning to old roads.
 var intel=clampf(float(b.signal_count())/b.need(b.area()),0.0,2.6)
 var rank=clampi(int(intel*2.0),0,5)
 return 1.0+0.115*rank+0.16*b.frontier()+0.09*maxi(0,b.frontier()-b.area())

func hurt(f,amount,display=true,crit=false,volley_limit=0.0):
 if f.hp<=0:return
 var h=state()
 var p=view.center(f)
 var value=maxf(1.0,amount)
 if h.flare>0:value*=1.34 if f.boss else 1.48
 if f.boss:
  if h.weaken>0:value*=1.34
  elif h.rotation>0 and h.special<=0:value*=0.68
  if h.special>0 and b.area()==5 and h.target!=f.id and h.focus!=h.target:value*=0.86
 if volley_limit>0:value=minf(value,f.max*volley_limit)
 f.hp-=value
 if not f.boss and not b.hunt.leader(f) and f.hp>0 and f.hp/f.max<=b.rack_bonus(9)*0.01:f.hp=0.0
 f.kick=minf(1.0,f.kick+0.65)
 f.hits+=1
 if display:
  if volley_limit>0:g.drops.append([p+Vector2(0,-14),"齐射 %d"%roundi(value),g.BRASS,0.0])
  elif crit:g.drops.append([p+Vector2(0,-14),"暴击 %d"%roundi(value),g.FIRE,0.0])
  else:g.floating(p+Vector2(0,-14),value,g.GOLD)
 if f.hp<=0:
  h.kills+=1
  if not f.boss and (siege.leader(f) or (g.s.kills+1)%5==0):siege.battery(1)
  g.s.kills+=1
  var z=b.row()
  z.kills+=1
  if g.variant(5,0):g.s.hp=minf(g.hpmax(),g.s.hp+1)
  if g.s.kills%8==0:g.give_patch(randi_range(0,5))
  ghosts.append([f.duplicate(),view.feet(f),g.t])
  if ghosts.size()>8:ghosts.pop_front()
  if not f.boss and b.rack_bonus(11):
   for a in group():
    if a.hp>0:hurt(a,b.rack_bonus(11),false)
  g.fx.sound("death")
  if f.boss:g.strike_fx(6.0,true)
  elif group().size()<2:g.strike_fx(3.5,true)

func shoot(i):
 var s=g.s
 var ammo=12 if not i else 6
 var free=i==1 and g.unique_effect(1)
 if not s.eq[i] or (s.inv[ammo]<=0 and not free):return
 var h=state()
 var f=focus()
 if f.is_empty() or f.age<0.18:return
 # The rear crossbow can swing onto a forward pass boss via the tow cable.
 var from=g.sockets[i]
 if from==Vector2.ZERO:from=Vector2(g.cx,g.vehicle_rect().position.y+12)
 var to=view.center(f)
 # On a target change the socket still belongs to the previous paint frame.
 # Emit above the cab until the swinging mount has caught the new line of fire.
 if to.x>g.cx and i==0 and (from.x<g.cx-g.car_width()*0.35 or from.y>g.vehicle_rect().position.y-7):
  from=Vector2(g.cx-g.car_width()*0.18,g.vehicle_rect().position.y-35)
 var dmg=g.dmg(i)*mastery()
 h.shots+=1
 if i==0:
  s.bolts+=1
  s.fire=g.cooldown(i)
  if g.variant(0,2) and not s.tethered:
   s.tethered=true
   f.at+=1.0
  g.recoil.x=1.0
 else:
  s.machine=g.cooldown(i)
  g.recoil.y=1.0
  if g.variant(1,1):
   if from.distance_to(to)<245:dmg*=1.4
   if s.tethered:dmg*=1.2
 if not free and not (b.rack_bonus(14)>0 and h.shots%3==0):s.inv[ammo]-=1
 var crit=randf()<minf(0.7,g.bonus("暴击")) or (i==0 and g.unique_effect(0) and s.bolts%3==0)
 if crit:dmg*=2.0
 dmg*=1.0+b.rack_bonus(0)*0.01
 if h.buff>0:dmg*=1.0+b.rack_bonus(10)*0.01
 if h.shots%4==0:
  dmg*=1.0+b.rack_bonus(13)*0.01+(0.7 if b.won(4) else 0.0)
 if f.boss:
  if b.area()==1 and h.weaken<=0:dmg*=0.56 if not b.rack_bonus(0) else 0.84
  if b.area()==0 and h.phase==0 and not b.rack_bonus(0):dmg*=0.73
  if b.area()==0 and h.link>0:
   h.link=maxf(0,h.link-dmg/64.0)
   if h.link<=0:
    h.broken+=1
    h.weaken=3.0
    g.mixer98.cue("snap")
  if b.area()==5 and group().size()>1 and h.weaken<=0:dmg*=0.36
 elif f.type==4 and not b.hunt.leader(f) and f.shock<=0 and not b.rack_bonus(0):dmg*=0.55
 dmg=siege.shot(f,dmg)*b.hunt.multiplier(f)
 var splash=b.rack_bonus(1)*0.01+(0.45 if i==1 and g.variant(1,1) else 0.0)
 if splash>0:
  for other in group():
   if other.id!=f.id and other.hp>0:hurt(other,dmg*splash,false)
 hurt(f,dmg,true,crit)
 g.fx.shoot(from,to,i==1,g.model(i))
 g.fx.impact(to,1 if to.x>g.cx else -1,"metal" if f.boss or f.type==4 else "blood")
 if crit:g.strike_fx(3.1,true)
 elif h.shots%2==0:g.strike_fx(1.4)

func add_foe(id):
 if group().size()>=5:return
 var used=[]
 for f in group():used.append(f.lane)
 for j in range(1,6):
  if j not in used:
   spawn(id,j,1.0+0.08*state().risk,false)
   return

func hit(f):
 var s=g.s
 var h=state()
 var a=b.area()
 var raw=HIT[f.type] if not f.boss else [34,38,45,51,61,69][a]+h.phase*6
 if siege.leader(f):raw=ceilf(raw*1.44)
 if b.hunt.leader(f):raw=b.hunt.IMPACT[a]
 var dmg=raw*(1.0+0.12*h.risk)*g.armor()*(1-b.rack_bonus(2)*0.003)
 if b.won(1):dmg*=0.88
 if not f.boss and not b.hunt.leader(f):dmg*=1.0+0.12*a
 if randf()<g.trip.evade():
  dmg=0.0
  if g.variant(4,1):s.journey.boost=6.0
 elif s.shield:
  dmg=0.0
  s.shield=false
 var guarded=minf(dmg,s.journey.guard*(0.7 if f.type==5 else 1.0))
 s.journey.guard-=guarded
 dmg-=guarded
 if dmg>0:dmg=g.armor_shop.mitigate(dmg,f.boss)
 if h.kind==5:
  h.escort=maxi(0,h.escort-(8 if guarded>0 else 14))
  dmg*=0.62
 s.hp-=dmg
 if dmg>0:b.decoy.hit()
 h.last=f.type
 s.journey.since_hit=0.0
 var q=Vector2(g.cx,321)
 if f.boss:
  match a:
   0:
    if h.phase>0:
     h.link=maxf(0.2,3.4*(1-b.rack_bonus(2)*0.01))
     s.gap=maxf(0.0,s.gap-h.link*0.06)
     if h.phase==2:add_foe(0)
   1:
    if h.phase>0:s.journey.guard=0
   2:
    add_foe(7)
    if h.phase==2:add_foe(2)
   3:
    s.fire+=1.2
    s.machine+=1.2
   4:
    if h.phase==2:h.weaken=2.0
    elif h.phase==1:add_foe(4)
   5:
    add_foe(2)
    if h.phase>0:add_foe(1)
 elif b.hunt.leader(f):
  b.hunt.pressure(f)
 else:
  match f.type:
   1:
    s.gap=maxf(0.0,s.gap-0.15*(1-b.rack_bonus(2)*0.01))
    h.link=1.45*(1-b.rack_bonus(2)*0.01)
   2:
    var ammo=6 if s.eq[1] else 12
    s.inv[ammo]=maxi(0,s.inv[ammo]-2)
   3:s.inv[11]=maxf(0,s.inv[11]-0.11)
   6:
    s.machine+=0.7
    s.fire+=0.7
   7:
    if f.cycle==0 and h.serial<7:add_foe(7)
 g.fx.impact(q,1,"metal" if f.boss else "claw")
 g.drops.append([q,"耐久 −%d"%ceili(dmg) if dmg>0 else "格挡",g.FIRE if dmg>0 else g.JADE,0.0])
 g.hit=0.18
 g.car_push=-10.0 if f.boss else 8.0
 g.strike_fx(5.6 if dmg>0 else 2.7,dmg>0)
 if g.variant(2,1) and f.boss:hurt(f,18.0*mastery())
 if siege.leader(f) and h.rival==1 and h.serial<=6:add_foe(ROAD[b.area()].pick_random())
 var follow=3.16 if siege.leader(f) and h.rival==2 else 4.1
 if b.hunt.leader(f):stagger(f,b.hunt.INTERVAL[a])
 else:stagger(f,(4.45-0.49*h.phase) if f.boss else minf(follow+0.7,GAP[f.type]))

func next_phase(f):
 var h=state()
 var phase=2 if f.hp<=f.max*0.32 else (1 if f.hp<=f.max*0.68 else 0)
 if h.phase>=phase:return
 h.phase=phase
 # Entering a new phase primes the signature move. Never cancel a readable
 # lunge or an existing special in response to damage dealt by the player.
 if h.special<=0:
  h.hazard=minf(h.hazard,1.15)
  h.rotation=1.15
 else:h.delay=2.65
 if f.at>1.05:f.at=maxf(2.7,f.at)
 f.warned=false
 wash=g.t
 g.mixer98.cue("diesel" if b.area() in [0,4,5] else "call")
 if b.area()==0:
  add_foe(0 if h.phase==1 else 1)
  if h.phase==2:add_foe(0)
 elif b.area()==1:h.weaken=0
 elif b.area()==2:add_foe(7)
 elif b.area()==3:h.flare=0
 elif b.area()==4:
  add_foe(4)
  if h.phase==2:h.weaken=5.0
 else:
  add_foe(1)
  add_foe(2)
 g.strike_fx(4.8,true)

func assist():
 var h=state()
 var escort=b.row().rescued
 if not b.won(2) and not escort:return
 h.help+=1
 h.assist=3.0 if b.won(2) else 9.0
 var power=(9.0 if escort else 0.0)+(17.0 if b.won(2) else 0.0)+(22.0 if b.won(5) else 0.0)
 power*=mastery()*(1.0+b.rack_bonus(14)*0.01)*(1.0+b.relay_percent()*0.01)
 for f in group():
  if f.hp<=0:continue
  g.fx.shoot(Vector2(g.cx-90,257),view.center(f),true,0)
  hurt(f,power,false)

func tick(dt):
 if g.paused or not active():return
 var s=g.s
 var h=state()
 if h.opening>0:
  h.opening=maxf(0,h.opening-dt)
  return
 s.left-=dt
 s.age+=dt
 s.fire-=dt
 s.machine-=dt
 for k in ["item_cd","buff","flare","weaken","assist","burst","spawn","rotation"]:h[k]=maxf(0.0,h[k]-dt)
 if h.link>0:
  h.link=maxf(0,h.link-dt*0.43)
  s.gap=maxf(0,s.gap-dt*(0.048 if h.kind==4 else 0.015))
  if h.kind==4:s.hp-=dt*1.5
 if s.hp<=0 or s.journey.driver<=0:
  if h.kind==0:escape_road()
  else:finish(false,"黑雾追上了车队" if s.journey.driver<=0 else "装甲被击穿")
  return
 if group().is_empty() and h.spawn>0:
  if s.left<=0:
   if h.kind==0:escape_road()
   else:finish(false,"防线没能及时突破")
  return
 if group().is_empty() and h.wave>0 and h.spawn<=0:spawn_wave()
 for f in group():
  f.age+=dt
  f.kick=maxf(0.0,f.kick-4*dt)
  f.reel=maxf(0.0,f.reel-dt)
  f.shock=maxf(0.0,f.shock-dt)
  if f.hp<=0 or f.age<0:continue
  f.at-=dt
  if f.at<=1.05 and not f.warned:
   f.warned=true
   if f.boss and b.area()==0 and h.phase>0:g.mixer98.cue("cable")
   elif not g.pilot() and g.s.east98.cool<=0:g.mixer98.cue("alert")
  if f.at<0.42 and not f.wind:
   f.wind=true
   g.fx.sound("jump" if not f.boss else "metal")
 if h.kind==4 and first().is_empty():
  finish(true)
  return
 siege.tick(dt)
 if s.hp<=0 or s.journey.driver<=0:
  if h.kind==0:escape_road()
  else:finish(false,"装甲被击穿")
  return
 if (b.won(2) or b.row().rescued) and h.assist<=0:assist()
 if h.kind==0 and b.data().assist and can_counter() and earliest().at<0.64:
  if b.won(2):parry()
  elif g.pilot() and (s.hp<g.hpmax()*0.65 or h.rival>=0 or not g.east.armed()):
   # Early auto drive can brake against a single direct hit. Perfection,
   # energy gains, chain-breaking and other bonuses still require the hunter.
   var danger=earliest()
   if danger.cycle==0 and danger.type!=7:
    stagger(danger,4.8)
    hurt(danger,11+2*s.lv,false)
    s.east98.cool=4.5
    g.motion.cooldown=4.5
 if s.fire<=0:shoot(0)
 if s.machine<=0:shoot(1)
 if not first().is_empty():next_phase(first())
 if h.kind==4 and first().is_empty():
  finish(true)
  return
 for f in group().duplicate():
  if f.hp>0 and f.at<=0:hit(f)
  if s.hp<=0 or s.journey.driver<=0 or h.escort<=0:break
 for i in range(group().size()-1,-1,-1):
  if group()[i].hp<=0:group().remove_at(i)
 if s.hp<=0 or h.escort<=0 or s.journey.driver<=0:
  if h.kind!=0:finish(false,"护送车辆受损" if h.escort<=0 else ("黑雾追上了车队" if s.journey.driver<=0 else "装甲被击穿"))
  else:escape_road()
  return
 if h.kind==4 and first().is_empty():
  finish(true)
  return
 if group().is_empty():
  if b.decoy.active():b.decoy.cleared(h)
  if h.wave+1>=waves():
   finish(true)
   return
  h.wave+=1
  h.spawn=0.65 if b.decoy.active() else 0.92
  s.east98.cool=minf(0.65,s.east98.cool)
  s.journey.guard=minf(g.trip.max_guard(),s.journey.guard+5)
  g.mixer98.cue("stamp")
 elif s.left<=0.0001:
  if h.kind==0:escape_road()
  else:finish(false,"防线没能及时突破")
  return
 sync_target()

func escape_road():
 if b.decoy.active():b.decoy.left()
 g.s.event=""
 b.data().current={}
 b.data().streak=0
 g.trip.plan_threat()
 g.chrome_dirty=true
func retreat():
 if not active():return
 if state().kind==0:escape_road()
 else:finish(false,"主动撤出")
 g.save_game()

func diagnosis(h,reason):
 if h.kind==5 and h.escort<=0:return ["清怪慢，追兵扑到了后车。","去"+b.name_at(3)+"找破片弹仓，先打最靠近的敌人。",3]
 if not g.east.armed():return ["武器缺少弹药。","按 3 用应急弹匣，或在车库的模组页制作。",11]
 if reason=="黑雾追上了车队":return ["黑雾已经封路。","回到公路再开一段，让车辆和雾墙拉开距离。",0]
 if h.kind==4:
  var tip=b.prep.BREAKS[b.area()]
  if h.link>0 or (b.area()==0 and h.phase>=1 and h.broken==0):
   return ["绞盘把车拖住了。",tip,2]
  if reason=="主动撤出":return ["撤离成功，装备都在。",tip,11]
  if g.dual() and (not g.s.eq[0] or not g.s.eq[1]):
   return ["还有一个空武器槽。","双武器已开放，装上"+("尾弩" if not g.s.eq[0] else "机枪")+"就能同时开火。",3]
  var total=0
  for i in 2:
   if g.s.eq[i]:total+=int(g.worn(i).plus)
  if total<mini(10,b.area()+3):
   var equipped=g.worn(1) if g.s.eq[1] else g.worn(0)
   if g.s.eq[0] and g.worn(0).plus<equipped.plus:equipped=g.worn(0)
   return [g.Loot.base_name(equipped)+"还能强化。","用 %d 零件升到 +%d。"%[g.Loot.cost(equipped),equipped.plus+1]+tip,11]
  if not g.s.eq[2] and g.s.hp<=0:return ["车头没有护甲。","装上前装甲，或去修理厂和悬赏里找一件。",2]
  var line=["绞盘回卷时会把你拖回黑雾。","撞角没破，子弹很难打透。","幼虫会帮蜂后回血。","落雷会打断两把武器装填。","炮塔装填时正面火力最强。","追错信号，车队就会陷入黑雾。"][b.area()]
  if g.s.left<=0 or reason=="防线没能及时突破":line="时间不够，趁破绽集中火力。"
  return [line,tip,11]
 if h.link>0 or (b.area()==0 and h.phase==1 and h.broken==0):
  return ["被绞盘拉住了。","去修理厂取断链护板，听到钢索声再按 E。",2]
 if g.s.left<=0 or reason=="防线没能及时突破":return ["输出不足，没能及时拆掉装甲。","穿甲箭头和信号棒都能提高伤害。情报越多，区域伤害越高。",11]
 if reason=="主动撤出":return ["沿原路返回，已保留随车物资。","调整装配后随时可以再来。",11]
 return ["护盾没能挡住"+(action(earliest()) if not earliest().is_empty() else "冲撞")+"。","带上加压制动盘，在反制提示亮起时按 E。",2]

func finish(success,reason=""):
 if not active():return
 var s=g.s
 var h=state()
 var d=b.data()
 var z=b.row()
 var a=b.area()
 var kind=h.kind
 var t=s.clock-h.stamp
 if b.decoy.active():
  if success:
   b.decoy.reward(h)
   escape_paid()
  else:escape_road()
  return
 var first_win=kind==4 and not b.won(a)
 var left=first()
 var percent=roundi(100.0*left.hp/left.max) if not left.is_empty() else 0
 var recap={"won":success,"kind":kind,"area":a,"first":first_win and success,"kills":h.kills,"parry":h.parry,
  "time":t,"percent":percent,"reason":reason,"text":"","loot":"","item":"","part":0,"core":0,"intel":0,"uid":0,
  "hint":[],"risk":h.risk,"escort":h.escort}
 if success:
  var old=b.signal_count()
  var drop=""
  var factor=1.0+[0.0,0.32,0.78,1.42][h.risk]
  var parts=roundi(([1,6,5,5,22,8,8][kind]+mini(3,int(h.kills/2))+a+int(randf()<g.bonus("战利零件")))*factor)
  var core=[0,1,1,1,3,2,1][kind]+int(kind!=0 and h.risk>=2)
  if kind==0:
   d.streak+=1
   z.herd+=1
   if d.streak%5==0:
    core+=1
    s.journey.kits+=1
    b.resupply(s,5,12)
   if g.east.build(1,0):parts+=2
   if g.unique_effect(5):s.hp=minf(g.hpmax(),s.hp+8)
   if h.rival>=0:
    parts+=2+h.risk
    z.marks+=1
   if randf()<0.041+0.016*h.risk+a*0.004+0.15*int(h.rival>=0):
    drop=g.award(randi_range(0,5),-1,false,true)
   if h.kills>1:b.resupply(s,1,3)
  else:
   if kind==1:z.post+=1
   if kind==2:z.shops+=1
   if kind==3:z.dens+=1
   if kind==5:z.escort=1
   if kind==4:
    z.wins+=1
    if z.best<=0 or z.best>t:z.best=t
    if first_win:
     if a==1:s.hp=minf(g.hpmax(),s.hp+35)
     if a==0:s.opts[1]=true
     b.post(b.journal.NAMES[a],b.journal.WORLD[a])
     if a==5:g.mixer98.cue("answer")
   if kind==6:drop=b.hunt.payout(h,recap)
   else:
    var pool=[[],[0,1,2,3,4,5],[2,2,3,4],[0,1,1,5],[0,1,2,3,4,5],[0,1,2,3]][kind]
    var grade=b.rarity(s,kind==4 or h.risk>=2,3 if kind==4 else 1)
    if kind==4 and first_win:grade=maxi(4,grade)
    if kind==4 or kind==5 or randf()<0.56+0.13*h.risk:
     drop=g.award(pool.pick_random(),grade,false,true)
     recap.uid=s.serial
   b.resupply(s,10+2*a,23+4*a)
   if kind==5:s.journey.kits+=2
  s.inv[7]+=parts
  s.inv[8]+=core
  if core:s.core=true
  var part=b.rack.payout(kind,h.rival>=0 and randf()<0.24)
  b.add_signal([1,4,3,3,8,10,5][kind]+int(h.risk>0)+int(h.kind==0 and h.rival>=0))
  recap.intel=b.signal_count()-old
  recap.part=parts
  recap.core=core
  recap.loot=part
  recap.item=drop
  if kind not in [4,6]:b.hunt.find_tracks(2 if kind!=0 or h.rival>=0 else 1)
  recap.text=b.journal.WORLD[a] if first_win else ("已护送车队抵达，去任务手册收下回信。" if kind==5 else "已清理"+b.name_at(kind)+"，战利品已入库。")
  if kind==6:recap.text=b.hunt.BACK[a] if z.hunts==1 else ("两次破绽，回收完整战利品。" if h.broken>=2 else "目标已清除，追缉战利品已装车。")
  if kind==0:
   var desc="击退 %d 只　零件 +%d　%s"%[h.kills,parts,part]
   if d.streak%5==0:desc="连胜 %d　核心 +1　维修包 +1"%d.streak
   if h.rival>=0:desc="精英　·　"+part+"　零件 +%d"%parts
   g.say(desc)
   b.spoils.pack_win(h,recap)
   escape_paid()
   return
 else:
  recap.hint=diagnosis(h,reason)
  s.hp=maxf(s.hp,1)
  s.journey.driver=maxf(s.journey.driver,20)
  s.gap=maxf(0.6,s.gap)
  d.streak=0
 d.receipt=recap
 d.current={}
 s.event="回执"
 s.left=0
 g.dying=0
 g.recent_loot={}
 g.drops.clear()
 g.fx.events.clear()
 g.fx.queue_redraw()
 g.show_time=0
 g.chrome_dirty=true
 b.end_at=g.menu_clock
 b.receipt_delay=(3.9 if first_win and success else 0.25) if not g.reduced else 0.0
 if success:g.mixer98.cue("horn" if first_win else "stamp")
 else:g.fx.sound("metal")
func escape_paid():
 var moving_rescue=b.decoy.active()
 b.data().current={}
 g.s.event=""
 g.trip.plan_threat()
 g.chrome_dirty=true
 if moving_rescue:g.s.journey.next_threat=maxf(g.s.journey.next_threat,g.s.d+g.velocity()*5.9/60.0)
