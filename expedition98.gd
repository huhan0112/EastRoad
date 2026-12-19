extends RefCounted
# Road state belongs to the run. The workshop and its residents belong to the shelter.
const View=preload("res://east_view98.gd")
const Outpost=preload("res://outpost98.gd")
const PLACES=["旧桥小学","北线货场","白川电站"]
const BOSS=["丧钟猎犬","铸轨兽","雷角鹿"]
const RESIDENT=[3,4,5]
const CHARGE=["撕咬","冲撞","落雷"]
const ADVICE=["撕咬命中会回血，亮起时按 E 打断","重甲挡下部分伤害，反制可破甲 5 秒","落雷会延缓射击，反制可将电流弹回"]
const LEVEL=[1,3,5]
const MILES=[2.32,2.8,3.6]
const REGION=[0,1,3]
const ENERGY=[0.4,0.8,1.2]
const LIMIT=[44,62,80]
const REWARD=[6,10,15]
const SIGNAL=["天线","发报机","电源"]
const OPENING=["钟楼里有人敲了三下。老葛还守着那副天线。","货场的吊车卡住了。小满在等人把兽群引开。","大坝下还有一盏灯。苏医生守着最后一台发电机。"]
const OUTRO=["老葛把天线绑上车顶。收音机里，第一次传来了人的声音。","小满接好了发报机。东岸有人听见了我们，只差电源。","灯塔亮了。雾里，一辆又一辆车打开了远光灯。"]
const HELPS=["首通救下老葛，锻炉生产零件","首通接回小满，机房生产核心","首通接回苏医生，诊所生产药品"]
var g
var camp=Outpost.new()
var salvage=preload("res://salvage98.gd").new()
var forge=preload("res://forge98.gd").new()
var view=View.new()
var selected=0
var hard=false
var dead_boss=-1
var pulse_time=0.0
var pulse_color=Color.WHITE
var reveal_until=0.0
var previous_level=0
var flash_until=0.0

func init(game):
 g=game
 camp.init(game)
 forge.init(game,self)
 salvage.init(game,self)
 view.init(game,self)

func data():
 return g.s.east98

func fresh():
 return {"rigs":[0,0,0],"tunes":[-1,-1,-1],"clears":[0,0,0],"stars":[0,0,0],"active":-1,"wave":0,"hard":false,"cool":0.0,
  "break_until":0.0,"counters":0,"intel":false,"flashed":false,"report":{},"hunt":false,"route":"","branch":0,"best":[0.0,0.0,0.0]}

func begin():
 g.s.east98=fresh()
 g.s.route=g.Route.east_route()
 g.s.gap=1.85

func ensure():
 var s=g.s
 var legacy=not s.has("east98")
 if legacy:
  s.east98=fresh()
  s.east98.clears[0]=s.wins
  s.east98.intel=true
 var d=data()
 if not d.has("rigs"):d.rigs=[0,0,0]
 for j in 3:d.rigs[j]=int(d.rigs[j])
 forge.reset()
 salvage.ensure()
 if not d.has("break_until"):d.break_until=0.0
 if not d.has("tunes"):d.tunes=[-1,-1,-1]
 for k in 3:d.tunes[k]=int(d.tunes[k])
 for key in ["clears","stars"]:
  for i in 3:d[key][i]=int(d[key][i])
 for key in ["wave","active","counters","branch"]:d[key]=int(d[key])
 if s.event!="学校":d.active=-1
 if s.event=="战报" and d.report.is_empty():s.event=""
 camp.ensure(legacy)
 selected=target()
 hard=false
 pulse_time=0
 dead_boss=-1
 reveal_until=0
 flash_until=0.0

func live():
 return not g.demo and g.s.has("east98") and data().active>=0 and g.s.event=="学校"

func target():
 for i in 3:
  if data().clears[i]==0:return i
 return 2

func waves():
 return data().active+2

func boss():
 return live() and data().wave==waves()-1

func first_east():
 return g.s.get("route",{}).get("east",false) and g.s.n<=3

func unlocked(i):
 if not g.book.valid():return false
 if g.book.area()!=REGION[i]:return false
 return data().clears[i]>0 or (g.s.lv>=LEVEL[i] and (g.book.row().km+0.001>=MILES[i] or (g.s.event=="入口" and gate()==i)))

func required(i):
 if g.book.area()!=REGION[i]:return "前往"+g.book.REGIONS[REGION[i]]
 if g.s.lv<LEVEL[i]:return "载具升到 Lv.%d"%LEVEL[i]
 return "本区行至 %.2f km"%MILES[i]

func fee(i,elite):
 if g.s.event=="入口" and i==gate() and not elite:return 0.0
 return ENERGY[i]*(2 if elite else 1)

func gate():
 return maxi(0,REGION.find(g.book.area()))

func armed():
 var s=g.s
 return (s.eq[0] and s.inv[12]>0) or (s.eq[1] and (s.inv[6]>0 or g.unique_effect(1)))

func ready_upgrade():
 var s=g.s
 return s.lv<10 and s.lv<g.book.limit() and s.inv[7]>=g.COST[s.lv-1] and s.inv[8]>=g.book.CORE_COST[s.lv-1]

func manual_take():
 if g.s.event!="箱":return
 var first=g.s.n==1 and not g.s.eq[0] and not g.s.eq[1]
 g.take()
 if first and g.s.inv[0]>0:
  g.equip(0)
  g.recent_loot={}
  g.say("尾弩已装好，遇敌自动射击。按 U 改装载具。")

func wave_fog(i,elite):
 return [0.46,0.72,0.93][i]*(1.5 if elite else 1.0)

func blocked(i,elite):
 var s=g.s
 if not unlocked(i):return required(i)
 if elite and data().clears[i]<1:return "普通通关后开放"
 if s.dead or g.paused:return "请先恢复行驶"
 if s.event not in ["","入口"]:return "先处理公路事件"
 if s.journey.wait>0 or s.journey.refuel>0:return "等待车辆就绪"
 if s.inv[11]+0.000001<fee(i,elite):return "能源不足"
 if s.gap<=0:return "先拉开雾距"
 if not armed():return "需武器和弹药"
 return ""

func prepare_bow():
 var s=g.s
 if armed() or s.event not in ["","入口"]:return
 for i in 2:
  if s.inv[i]<=0 or (s.inv[12 if i==0 else 6]<=0 and not (i==1 and g.unique_effect(1))):continue
  if not s.eq[i]:g.equip(i)
  return
 if s.inv[0] and s.inv[7]>=1:
  s.inv[7]-=1
  s.inv[12]+=12
  if not s.eq[0]:g.equip(0)
  g.save_game()
 else:g.go90(0)

func enter(i,elite=false):
 var s=g.s
 if not blocked(i,elite).is_empty():return
 var d=data()
 var cost=fee(i,elite)
 var was_gate=s.event=="入口"
 s.inv[11]=maxf(0,s.inv[11]-cost)
 if g.desk.visible:g.desk.hide()
 d.active=i
 d.wave=0
 d.hard=elite
 d.cool=0.0
 d.counters=0
 d.report={}
 d.from_gate=was_gate
 g.fight("学校")
 s.left=float(LIMIT[i]+(18 if elite else 0))
 d.limit=s.left
 d.started=s.clock
 begin_wave()
 g.show_time=0
 g.save_game()

func begin_wave():
 g.motion.begin_wave()
 var s=g.s
 var d=data()
 var i=d.active
 var hp=[22,32,41][i] if not boss() else [72,142,236][i]
 var multiplier=1.0+0.28*d.wave if not boss() else 1.0
 if d.hard:multiplier*=1.45+0.10*mini(8,d.stars[i])
 if s.friend>=60:multiplier*=0.82
 s.enemy=roundf(hp*multiplier)
 s.top_hp=s.enemy
 s.age=0.0
 s.attack=2.9 if not boss() else [2.6,3.25,2.85][i]
 d.break_until=0.0
 s.fire=1.0
 s.machine=0.82
 s.tethered=false
 g.wind_sound=false
 g.last_hurt=0.0
 g.push=0
 g.dying=0
 g.beast_flash=0
 dead_boss=-1
 if boss():g.fx.sound("metal")

func tick(dt):
 var d=data()
 d.cool=maxf(0,d.cool-dt)
 if g.s.friend>=20:camp.recruit(0)
 if g.s.radio90.met:camp.recruit(2)

func armored():
 return boss() and data().active==1 and data().break_until<=g.s.clock

func boss_hit(damage):
 if damage<=0 or not boss():return
 var s=g.s
 match data().active:
  0:
   var heal=minf(6.0,s.top_hp-s.enemy)
   if heal<=0:return
   s.enemy+=heal
   g.drops.append([g.foe_pos()-Vector2(0,96),"汲取  +%d"%roundi(heal),g.FIRE,0.0])
  2:
   s.fire+=0.80
   s.machine+=0.80
   g.drops.append([Vector2(g.cx,228),"电磁干扰",g.JADE,0.0])

func counter():
 if g.book.battle.active():
  g.book.battle.parry()
  return
 if g.demo or g.paused or g.s.dead or not g.combat():return
 var s=g.s
 var d=data()
 if d.cool>0 or s.enemy<=0:return
 var perfect=s.attack<=1.05 and s.attack>0
 var precise=perfect and s.attack<=0.38
 var damage=(18+2*s.lv+(35 if build(2,0) else 0)) if perfect else (5+s.lv)
 var point=g.impact_point()
 if perfect:
  g.motion.recover(g.foe_pos())
  g.motion.parry(point,d.active if boss() else -1)
  s.attack=3.9
  g.wind_sound=false
  d.counters+=1
  if g.book.valid():g.book.row().perfect+=1
  g.mixer98.cue("shield")
  if boss():
   if d.active==1:d.break_until=s.clock+5.0
   elif d.active==2:damage+=26
  s.journey.guard=minf(g.trip.max_guard(),s.journey.guard+5)
 if precise and g.book.valid():
  damage=roundi(damage*1.38)
  s.fire=minf(s.fire,0.19)
  s.machine=minf(s.machine,0.11)
  g.book.battle.siege.battery(1)
  if g.book.won(3):s.inv[11]=minf(12,s.inv[11]+0.04)
 d.cool=2.8 if perfect else 3.9
 g.motion.cooldown=d.cool
 s.enemy-=damage
 g.last_hurt=0.18
 g.beast_flash=0.10
 g.push=35
 pulse_time=g.t+0.32
 pulse_color=g.JADE if perfect else g.BRASS
 if not perfect:g.fx.sound("metal")
 g.fx.impact(point,-1,"metal")
 g.strike_fx(4.8 if perfect else 2.3,perfect)
 var hit="反制"
 if boss() and d.active==1:hit="破甲"
 elif boss() and d.active==2:hit="反射"
 if precise:hit="精准 · "+hit
 g.drops.append([point,hit+"  −%d"%damage if perfect else "脉冲  −%d"%damage,pulse_color,0.0])
 g.chrome_dirty=true

func win_wave():
 var s=g.s
 var d=data()
 if not boss():
  g.motion.after_wave()
  d.wave+=1
  begin_wave()
  g.save_game()
  return
 var i=d.active
 dead_boss=i
 var first=d.clears[i]==0
 var elite=d.hard
 g.book.complete_post(i,first,elite)
 var seconds=s.clock-d.started
 d.clears[i]+=1
 if elite:d.stars[i]+=1
 elif d.best[i]==0 or seconds<d.best[i]:d.best[i]=seconds
 s.wins+=1
 var parts=REWARD[i]*(2 if elite else 1)+mini(4,d.counters)
 var cores=1+i+int(elite)
 s.inv[7]+=parts
 s.inv[8]+=cores
 s.inv[9]+=2
 s.core=true
 s.gun=true
 var kind=1 if i==0 and first else randi_range(0,5)
 var grade=maxi(3 if elite else 2,g.book.rarity(s,true))
 var item=g.award(kind,grade,true,true)
 var obtained=s.serial
 if kind==1:g.book.resupply(s,0,36)
 var recruited=camp.recruit(RESIDENT[i])
 d.report={"id":i,"uid":obtained,"finale":first and i==2,"first":first,"parts":parts,"cores":cores,"kills":waves(),"item":item,"time":seconds,
  "saved":recruited,"parry":d.counters,"elite":elite,"bullets":36 if kind==1 else 0}
 d.active=-1
 d.hard=false
 g.recent_loot={}
 s.event="" if g.pilot() else "战报"
 g.say(PLACES[i]+" 已清理　·　零件 +%d　核心 +%d"%[parts,cores])
 if s.event=="战报":
  g.fx.events.clear()
  g.fx.queue_redraw()
  g.drops.clear()
  g.car_push=0.0
  g.show_time=0
 if d.report.finale:
  view.lit_at=g.menu_clock
  g.mixer98.cue("answer")
 else:g.fx.sound("upgrade")
 # The main tick persists the transition including the single paid-out receipt.

func abort():
 var d=data()
 if live():
  g.say("已撤出"+PLACES[d.active]+"，未获得通关奖励")
  d.active=-1
  d.hard=false
 d.hunt=false

func wear_spoils():
 if g.s.event!="战报":return
 var uid=int(data().report.get("uid",0))
 if not g.gear_idx.has(uid) or uid in g.s.slots:return
 g.wear(uid)
 g.fx.sound("metal")
 g.save_game()

func report_forge():
 if g.s.event!="战报":return
 leave_report()
 forge.enter()

func leave_report(where=-1):
 if g.s.event!="战报":return
 g.s.event=""
 g.show_time=0
 g.save_game()
 if where>=0:g.go90(where)

func fork(risky):
 var s=g.s
 if s.event!="岔路":return
 var d=data()
 d.route="追踪兽群" if risky else "沿河搜集"
 d.branch=2
 g.Route.branch(s,risky)
 s.route.next=s.d+0.20
 s.journey.next_threat=maxf(s.journey.next_threat,s.d+0.5)
 s.event=""
 g.say(d.route+"　·　"+s.route.queue[0]+" → "+s.route.queue[1])
 g.save_game()

func approach():
 var d=data()
 var s=g.s
 d.hunt=false
 if d.branch>0:
  if d.branch==2 and d.route=="追踪兽群" and s.event=="雾犬":
   s.enemy*=1.7
   s.top_hp=s.enemy
   d.hunt=true
  d.branch-=1
 if s.event=="入口":d.intel=true
 if s.event=="站":d.intel=true

func flash_lamps():
 if g.s.radio90.phase!=1 or data().flashed:return
 data().flashed=true
 flash_until=g.t+1.0
 g.s.radio90.trust+=5
 g.radio.post("你","车灯闪了两下。东岸还有人，跟着我的灯走。")
 g.radio.post("一路向北","收到！小学钟楼顶上有副天线，往那边走。")
 g.s.hint_left=2
 g.say("已回应一路向北　·　信任 +5")
 g.save_game()

func select(i):
 selected=i
 hard=false
 g.focus82=-1

func toggle():
 if data().clears[selected]>0:hard=not hard

func map():
 if g.demo or g.s.dead:return
 g.go90(12)
 select(gate())

func turn(i):
 g.start_index=posmod(i,3)
 g.queue_redraw()

func begin_trip():
 g.start(maxi(0,g.start_index))

func level_up():
 if not ready_upgrade() and g.s.lv<10:
  if g.s.lv>=g.book.limit():g.say("击败"+g.book.BOSS[g.book.frontier()]+"后开放下一段底盘")
  else:g.say("下次改装　零件 %d / %d　核心 %d / %d"%[g.s.inv[7],g.COST[g.s.lv-1],g.s.inv[8],g.book.CORE_COST[g.s.lv-1]])
 offer()

const AT=[2,4,7]
const PATHS=[["强弩机簧","长途油泵"],["磁吸底盘","加固车架"],["回声电容","随车工坊"]]
const EFFECTS=[["武器伤害 +18%","行驶能耗 −15%"],["公路击杀多回收 2 零件","耐久上限 +25"],["精准反制再造成 35 伤害","居民生产速度 +25%"]]

func build(i,kind):
 return not g.demo and g.s.has("east98") and g.s.lv>=AT[i] and data().tunes[i]==kind

func offer():
 var s=g.s
 if s.dead or g.demo or not ready_upgrade() or g.choice() or s.event=="箱" or g.combat():return
 var idx=AT.find(s.lv+1)
 if idx<0 or data().tunes[idx]!=-1 or g.pilot():
  g.upgrade()
  return
 if g.desk.visible:g.desk.hide()
 s.event="改装"
 g.recent_loot={}
 g.save_game()

func fit(kind):
 var s=g.s
 if s.event!="改装" or g.demo or s.dead:return
 if not ready_upgrade():
  cancel_fit()
  return
 var idx=AT.find(s.lv+1)
 if idx<0 or not kind in [0,1]:return
 data().tunes[idx]=kind
 s.event=""
 g.upgrade()

func cancel_fit():
 if g.s.event=="改装":
  g.s.event=""
  g.save_game()

func fitted():
 var labels=[]
 for i in AT.size():
  var key=data().tunes[i]
  if key>=0 and g.s.lv>=AT[i]:labels.append(PATHS[i][key])
 return "  /  ".join(labels)


func close_finale():
 if g.s.event!="战报" or not data().report.get("finale",false):return
 data().report.finale=false
 g.save_game()
