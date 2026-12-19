extends RefCounted
# Only live play charts a route. The odometer, plotted distance and the open passes
# are intentionally different numbers. Every result belongs to one save slot.
const NOTES=preload("res://dispatch10.gd")
const RACK=preload("res://modules10.gd")
const REGIONS=["落日荒原","废城外环","黑松林地","北境雪原","赤焰工业区","永夜雾谷"]
const NUM=["一","二","三","四","五","六"]
const GATES=["黄昏收费站","十三号道岔","守林人栈桥","白川大坝","回火高炉","零号隧道"]
const BOSS=["拦路者","钉轨巨犀","唤巢者","风暴鹿王","炉心列车","无灯车队"]
const TITLES=["最后一班车","一箱没寄出的信","林子里的晚点名","给雪夜留一盏灯","停炉之前","听得见的人"]
const GIFTS=["绞盘回收臂","重型悬架","蜂群索敌器","余电回路","同步击发器","车队中继台"]
const BENEFIT=["自动回收宝箱和路肩零件","耐久上限 +35，撞击减伤 12%","每 3 秒自动追击全场敌人","精准反制补充能源并加快换弹","武器每四击追加齐射","全队周期支援，回师任意地区"]
const SITE=[0,1,-1,2,-1,-1]
const RIFFS=[["废车修理厂","桥下兽巢"],["机务段","废站月台"],["护林人木屋","树洞蜂房"],["冰湖船坞","雪崩口"],["旧锅炉房","焚灰井"],["废弃转播站","盲区车库"]]
const GUIDE=["点亮起的绞盘，或按 E 断链。","冲锋前反制，撕开重甲。","清掉幼虫，阻止蜂后回血。","落雷前反制，反弹电流。","点亮起的炮塔，趁泄压齐射。","点亮两盏灯的目标，识破假信号。"]
# Focused players trade cartridges and risk for faster intelligence. The first
# four chapters run for progressively longer as the driver's tools take over.
const FRONTIER=[455,710,1110,1740,2720,4250]
const LIMIT=[4,5,6,7,8,10]
const CORE_COST=[1,4,10,18,31,52,84,134,211]
const JUNCTIONS=["公路","据点","修理","巢穴","关口","救援"]
const MSG=[
 ["老周","末班车停在桥西。雾里那台拖车，刚把一辆皮卡拽走了。"],
 ["小满","北线的信袋还在车厢里。最后一封，是寄给我的。"],
 ["阿遥","护林站每晚点名，只听见孩子们答到，听不见老师了。"],
 ["苏医生","别关前灯。每亮一盏，走丢的人就能多看见一处屋檐。"],
 ["老葛","高炉底下有一队工人。等最后一炉钢倒完，我去敲门。"],
 ["老周","有人在冒用我的呼号。记住，末班车只按两声喇叭。"]
]
var g
var journal=NOTES.new()
var film=preload("res://voices10.gd").new()
var rack=RACK.new()
var prep=preload("res://prepare10.gd").new()
var decoy=preload("res://decoy10.gd").new()
var battle=preload("res://ambush10.gd").new()
var view=preload("res://almanac10.gd").new()
var coach=preload("res://coach10.gd").new()
var hunt=preload("res://hunts10.gd").new()
var delivery=preload("res://delivery10.gd").new()
var caliper=preload("res://calibrate10.gd").new()
var spoils=preload("res://spoils10.gd").new()
var stops=preload("res://stops10.gd").new()
var spot=0
var chart=0
var world=false
var side=0
var burst_until=0.0
var said=[]
var select_mod=0
var end_at=-90.0
var episode_at=-90.0
var briefing=false
var receipt_delay=0.0
var memorial=0

func init(game):
 g=game
 journal.init(self)
 film.init(self)
 rack.init(self)
 battle.init(self)
 decoy.init(self)
 view.init(self)
 coach.init(self)
 prep.init(self)
 stops.init(self)
 spoils.init(self)
 caliper.init(self)
 delivery.init(self)
 hunt.init(self)

# Views and simulators keep a reference back to their owning campaign.
# Drop the reverse edges when the scene goes away, including on tests
# that run several instances in a single engine process.
func release():
 for branch in [journal,film,rack,prep,decoy,battle,view,coach,hunt,delivery,caliper,spoils,stops,battle.view,battle.siege,delivery.view]:
  branch.b=null
 battle.siege.a=null
 battle.view.battle=null
 delivery.view.d=null

func data():return g.s.trail
func valid():return not g.demo and g.s.has("trail")
func area():return int(data().area) if valid() else 0
func row():return data().zones[area()]
func won(i):return valid() and data().zones[i].wins>0
# The relay earns its strength on saved routes, never from repeat clicks.
func relay_percent():
 if not won(5):return 0
 var total=film.destinations()
 return total[0]*3+total[1]+total[2]
func arm():return valid() and (won(0) or data().arm)
func auto_arm():return arm() and g.s.opts[1]
func limit():return LIMIT[min(5,frontier())]
func frontier():
 if not valid():return 0
 for i in 6:
  if not won(i):return i
 return 5
func accessible_region(i):return i>=0 and i<=frontier()
func name_at(i):
 if i==0:return REGIONS[area()]
 if i==6:return hunt.NAMES[area()]
 if i==7:return "公路急送"
 if i==1:return g.east.PLACES[SITE[area()]] if SITE[area()]>=0 else ["","", "伐木场","","输煤廊桥","失联营地"][area()]
 if i==4:return GATES[area()]
 if i==5:return journal.RESCUE[area()]
 return RIFFS[area()][i-2]
func real_km():return g.s.d-g.s.get("offline_km96",0)
func signal_count():return int(row().signal)+int(row().km*2)
func need(i):return FRONTIER[i]
func seen_gate():return won(area()) or signal_count()>=need(area())
func progress():return clampf(float(signal_count())/need(area()),0,1)
func fog():
 if not valid():return g.Route.speed(g.s.d)
 var base=g.Route.FOG[area()]
 if area()==0 and row().km<10:base=0.25
 return base+0.092*data().risk
func interval():
 var base=randf_range(0.166,0.275)
 return base*(1.0-0.115*data().risk)*(1.0-0.046*area())*g.velocity()
func accessible(i):
 if i==7:return delivery.unlocked(delivery.selected)
 if i==6:return hunt.ready()
 if i==0:return true
 if i==1:
  if SITE[area()]>=0:return g.east.unlocked(SITE[area()])
  return row().km>=0.5 or row().post>0 or g.s.event=="入口"
 if i==4:return seen_gate()
 if i==5:return journal.rescue_ready()
 return row().km>=1.4 or row().post>0 or (area()==0 and g.s.east98.clears[0]>0)
func price(i):
 if i==7:return delivery.fee(delivery.selected)
 if i==6:return 0.30
 if i==1 and g.s.event=="入口":return 0.0
 return [0.0,0.4,0.48,0.54,0.0,0.0][i] if i!=1 or SITE[area()]<0 else g.east.fee(SITE[area()],g.east.hard)
func blocked(i):
 if g.s.dead:return "车辆已损毁"
 if not accessible(i):
  if i==7:return delivery.locked(delivery.selected)
  if i==1 and SITE[area()]<0:return "本区再行驶 %.2f km"%maxf(0,0.5-row().km)
  if i==1 and SITE[area()]>=0:
   var site=SITE[area()]
   if g.s.lv<g.east.LEVEL[site]:return g.east.required(site)
   return "本区再行驶 %.2f km"%maxf(0,g.east.MILES[site]-row().km)
  if i==4:return "还差 %d 点路况情报"%(need(area())-signal_count())
  if i==5:return journal.rescue_condition()
  if i==6:return hunt.condition()
  return "先清据点或再行驶 %.2f km"%maxf(0,1.4-row().km)
 if i==0:return ""
 if g.paused:return "先解除暂停"
 if g.s.event not in ["","入口"]:return "先处理当前事件"
 if g.s.journey.wait>0 or g.s.journey.refuel>0:return "稍候，正在整备"
 if i==1 and SITE[area()]>=0:return g.east.blocked(SITE[area()],g.east.hard)
 if g.s.inv[11]+0.0001<price(i):return "能源不足"
 if i==7:return ""
 if g.s.gap<=0:return "先拉开雾距"
 if not g.east.armed():return "需武器和弹药"
 return ""

static func zone():
 return {"saved":0,"clean":0,"freight":[0,0,0],"km":0.0,"signal":0,"wins":0,"best":0.0,"kills":0,"shops":0,"dens":0,"post":0,"escort":0,
 "quarry":0,"hunts":0,"tracks":0,"perfect":0,"marks":0,"visits":0,"claims":[false,false,false,false,false],"herd":0,"attempts":0,"rescued":false,"bits":0}
static func fresh():
 var list=[]
 for i in 6:list.append(zone())
 var modules=[]
 for i in 15:modules.append(0)
 return {"schema":1,"area":0,"zones":list,"guide":true,"guide_seen":0,"arm":false,"pinned":0,"risk":0,
  "cinema":true,"charge":0,"parts":modules,"slots":[-1,-1,-1],"tokens":0,"stock":[1,1,1],"recovered":false,
  "notes":[],"express":{},"current":{},"receipt":{},"streak":0,"dry":0,"gather":0,"seen":0,"assist":true,"stage":0}
func begin():
 coach.reset()
 spoils.clear()
 caliper.clear()
 g.s.trail=fresh()

func ensure():
 spoils.clear()
 caliper.clear()
 var s=g.s
 if not s.has("trail"):
  # A legacy odometer is not evidence of a boss kill. Preserve earned equipment,
  # residents and the old arm, including a suspended encounter or a paid report.
  begin()
  var z=row()
  z.km=maxf(0,real_km())
  z.signal=mini(need(0),s.kills+int(s.wins)*4)
  z.kills=s.kills
  z.post=int(s.east98.clears[0])
  data().arm=s.lv>=3
  data().guide=s.n<4
  data().seen=1 if s.n>2 else 0
  if z.post>0:z.marks=1
 s.version=6
 var d=data()
 d.charge=int(d.get("charge",0))
 for key in ["area","pinned","risk","tokens","streak","dry","gather","seen","stage"]:d[key]=int(d[key])
 d.guide_seen=int(d.get("guide_seen",0))
 coach.reset()
 for slot in [d.slots,d.parts,d.stock]:
  for i in slot.size():slot[i]=int(slot[i])
 for z in d.zones:
  for k in ["signal","wins","kills","shops","dens","post","escort","perfect","marks","visits","herd","attempts","bits"]:
   z[k]=int(z[k])
 if s.event not in ["追猎","守关"]:d.current={}
 if s.event!="回执":d.receipt={}
 else:
  for key in ["kind","area","kills","parry","percent","part","core","intel","uid","risk","escort"]:
   d.receipt[key]=int(d.receipt[key])
  if not d.receipt.won:d.receipt.hint[2]=int(d.receipt.hint[2])
 for note in d.notes:note[2]=int(note[2])
 hunt.reset()
 delivery.reset()
 chart=area()
 world=false
 side=d.pinned
 spot=recommended()
 select_mod=0
 for i in d.parts.size():
  if d.parts[i]>0:
   select_mod=i
   break
 burst_until=-1
 said=[]
 end_at=-90
 episode_at=-90
 receipt_delay=0.0
 briefing=false
 battle.reset()
 decoy.reset()
 prep.showing=false
 journal.reset()
 film.reset()
 g.chrome_dirty=true

func post(who,words):
 var d=data()
 d.notes.push_front([who,words,area(),g.s.d])
 if d.notes.size()>40:d.notes.pop_back()
 said=[who,words]
 burst_until=g.menu_clock+6.4
 g.mixer98.cue("radio")
 g.chrome_dirty=true

func story(bit,who,words):
 var mask=1<<bit
 if row().bits&mask:return
 row().bits|=mask
 post(who,words)

func add_signal(amount):
 var before=seen_gate()
 row().signal+=amount
 if not before and seen_gate():
  story(4,MSG[area()][0],GATES[area()]+"的位置标好了。准备好再出发，我等你。")
  g.mixer98.cue("stamp")
  g.chrome_dirty=true

func tick(dist):
 if not valid() or dist<=0:return
 var z=row()
 var old=seen_gate()
 var prev=z.km
 z.km+=dist
 if not old and seen_gate():story(4,MSG[area()][0],GATES[area()]+"的信号连上了。打开地图就能过去。")
 if data().seen==0 and g.s.n>=2 and g.s.event=="":
  data().seen=1
  story(0,MSG[area()][0],MSG[area()][1])
 if area()==0:
  if prev<1.05 and z.km>=1.05:story(1,"老周","你听，三短一长。修理厂的师傅还活着。")
  if prev<4.5 and z.km>=4.5:story(2,"老葛","钢索一抖就松油门。等挂钩落下，再按脉冲。")
  if prev<9 and z.km>=9:story(3,"老周","我数过三遍。十九个人，连那只黄狗算上，二十。")
 elif prev<1.2 and z.km>=1.2:story(1,journal.NAMES[area()],journal.BEFORE[area()])
 if int(z.km)>int(prev) and z.rescued and int(z.km)%4==0:
  resupply(g.s,5,12)
  g.s.inv[11]=minf(12,g.s.inv[11]+0.2)
  g.say(journal.SUPPLY_LINES[area()][int(z.km/4)%2]+"    ·    弹药    能源 +0.2")
 if int(z.km)>int(prev) and int(z.km)%5==0 and not g.pilot():g.chrome_dirty=true

func toggle_assist():
 if not valid() or g.combat():return
 data().assist=not data().assist
 g.save_game()

func toggle_guide():
 data().guide=not data().guide
 coach.reset()
 g.chrome_dirty=true
 g.banner("分步提示已开启" if data().guide else "已关闭提示，随时按 F1 查阅指南")
 g.save_game()

func back_to_road():
 g.desk.hide()

func recommended():
 if not valid():return 0
 # Focus the route that advances the driver's chosen task. A locked
 # destination is still inspectable, but does not look ready for departure.
 var task=data().pinned
 if task>0 and not journal.ready(task):
  var node=journal.waypoint(task)
  if accessible(node):return node
  return 1 if accessible(1) and not row().post else 0
 if won(area()):return 0
 if seen_gate():return 4
 if not row().post:return 1 if accessible(1) else 0
 if journal.rescue_ready():return 5
 if row().shops==0:return 2
 if row().dens==0:return 3
 if delivery.ready() and not row().freight[0]:return 7
 if hunt.ready():return 6
 if delivery.ready():return 7
 return 2 if row().shops<=row().dens else 3

func open_map(node=-1):
 if not valid() or g.s.dead:return
 g.go90(9)
 if node>=0:pick(node,true)

func open_log():
 if valid():g.go90(10)
func open_rack(i=-1):
 if not valid():return
 if i>=0:select_mod=i
 g.go90(11)

func pick(node,explicit=false):
 if node==7:delivery.select_ready()
 if explicit:coach.route_seen(node)
 world=false
 spot=node
 g.east.hard=false
 g.focus82=-1

func page(id):
 prep.showing=false
 if not valid():return
 if id==9:
  world=false
  chart=area()
  pick(recommended())
  # After the main letter, R opens the next chapter for inspection only.
  if won(area()) and area()<5 and data().pinned==0 and not journal.ready(0):
   world=true
   chart=area()+1
 if id==10:
  side=journal.relevant()
  memorial=0
 if id==11:select_mod=clampi(select_mod,0,14)
 coach.visited(id)

func draw():
 if prep.active():prep.draw()
 elif g.tab==9:view.map_screen()
 elif g.tab==10:view.logbook()
 elif g.tab==11:view.workshop()
 elif g.tab==13:coach.manual()

func unread():
 return valid() and journal.ready_count()>0

func set_world(f):
 world=f
 chart=area()
 g.focus82=-1
func inspect(i):
 chart=i
 g.focus82=-1

func can_travel(i):
 if g.s.dead:return "车辆已损毁"
 if not accessible_region(i):return "先击败"+BOSS[i-1]
 if i==area():return ""
 if g.paused:return "先解除暂停"
 if g.s.event not in ["","入口"]:return "先处理当前事件"
 if g.s.journey.wait>0 or g.s.journey.refuel>0:return "整备中"
 return ""

func travel(i):
 if not valid() or i<0 or i>5 or can_travel(i)!="":return
 if i==area():
  set_world(false)
  return
 var s=g.s
 if journal.ready(0):journal.claim(0)
 s.event=""
 data().area=i
 chart=i
 data().risk=0
 data().pinned=0
 data().streak=0
 var first=row().visits==0 and i>0
 row().visits+=1
 s.east98.branch=0
 s.east98.route=""
 s.route=g.Route.east_route()
 s.route.queue=["站","箱","岔路"]
 s.route.regional=true
 for ev in s.route.queue:g.Route.account(s.route,ev)
 s.route.before_fork=[s.route.fuel,s.route.box,s.route.battle,s.route.gate,s.route.gold]
 s.route.next=s.d+0.32
 s.journey.next_threat=s.d+0.14
 s.gap=maxf(2.0,s.gap)
 if first:story(0,MSG[i][0],MSG[i][1])
 g.desk.hide()
 world=false
 episode_at=g.menu_clock
 g.say("第"+NUM[i]+"章　"+TITLES[i]+"　·　"+REGIONS[i])
 g.chrome_dirty=true
 g.save_game()

func depart(i):
 if not valid() or i<0 or i>7:return
 if i==7:
  delivery.begin()
  return
 if i==0:
  back_to_road()
  return
 if blocked(i)!="":return
 if i==1 and SITE[area()]>=0:
  g.east.enter(SITE[area()],g.east.hard)
  return
 if g.desk.visible:g.desk.hide()
 g.s.inv[11]=maxf(0,g.s.inv[11]-price(i))
 battle.begin(i)
 g.save_game()

func danger(i):
 if i<0 or i>3 or not valid() or g.combat() or g.choice() or g.s.event!="":return
 if i>0 and not row().post and not won(area()):return
 data().risk=i
 g.chrome_dirty=true
 g.save_game()

func shelter():
 # One tow from the volunteers per failed attempt. No parts or XP loop.
 var s=g.s
 if s.event!="回执" or data().receipt.get("won",true) or data().recovered:return
 data().recovered=true
 s.hp=maxf(s.hp,g.hpmax()*0.65)
 s.journey.guard=g.trip.max_guard()
 s.inv[11]=maxf(s.inv[11],1.4)
 s.inv[12]=maxi(40,s.inv[12])
 s.inv[6]=maxi(88,s.inv[6])
 s.gap=maxf(1.8,s.gap)
 g.save_game()

func dismiss(next=-1):
 if not valid() or g.s.event!="回执":return
 if not data().receipt.won and data().receipt.kind!=7:shelter()
 var recap=data().receipt
 var was=recap.kind
 var goal=int(recap.hint[2]) if not recap.won else was
 var ending=was==4 and area()==5 and recap.won and (next==97 or (next==-1 and recap.first and data().get("cinema",true) and not g.pilot() and not g.mini))
 if (next==99 or ending) and journal.ready(0):journal.claim(0)
 g.s.event=""
 data().receipt={}
 g.recent_loot={}
 g.show_time=0
 g.chrome_dirty=true
 g.save_game()
 if ending:
  film.coast()
  return
 if was==7 and next in [9,98]:
  var stage=int(recap.stage)
  delivery.inspect(stage)
  if next==98 and not recap.won and blocked(7)=="":
   delivery.begin()
   return
  open_map(7)
  if not recap.won:delivery.inspect(stage)
  return
 if next==96 and was==4:prep.open(int(recap.percent))
 elif next==9:open_map(goal)
 elif next==10:open_log()
 elif next==11:open_rack()
 elif next==99 and won(area()) and area()<5:travel(area()+1)
 elif next==98:
  if was==6 and recap.won:
   open_map(6)
   return
  var why=blocked(was)
  if why=="":
   depart(was)
  else:
   open_map(was)
   g.banner(why)

func complete_post(id,first,elite):
 if not valid() or id!=SITE[area()]:return
 var z=row()
 z.post+=1
 hunt.find_tracks(2)
 add_signal(9 if first else (4 if elite else 2))
 if first:
  rack.add(0 if id==0 else (4 if id==1 else 3),1)
  if id==0:story(5,"老葛","这枚穿甲箭头送你。按 C 看看车上的模组。")
  if id==1:story(5,"小满","邮袋找到了一半。另一半在北线那辆铁家伙脚下。")
  if id==2:story(5,"苏医生","电站有了电。还得把堤坝上那头鹿赶走，灯才能一直亮。")
 elif randf()<(0.48 if elite else 0.19):rack.add([0,1,2][randi_range(0,2)],1)
func guide_counter():
 return valid() and data().guide and g.s.n==2 and g.s.event=="雾犬" and row().perfect==0 and not g.pilot()
func guide_slow():
 return guide_counter() and g.s.attack<=1.05 and g.s.attack>0 and g.s.east98.cool<=0
func guide_equip():
 return valid() and data().guide and g.s.n<=2 and not g.s.eq[0] and not g.s.eq[1]
func rack_bonus(i):return rack.effect(i) if valid() else 0.0
func wreck():
 if valid():
  if g.s.event in ["守关","追猎","回执","急送"]:g.s.event=""
  data().express={}
  data().current={}
  data().receipt={}
  data().streak=0



# Only automatic pickups use the soft ammo limit. Crafted or purchased ammunition
# stays in the inventory, even if a player already brought more than the limit.
static func resupply(s,bolts,rounds):
 if not s.has("trail"):
  s.inv[12]+=bolts
  s.inv[6]+=rounds
  return
 var spare=0
 for i in [12,6]:
  var batch=bolts if i==12 else rounds
  var limit=92+16*s.lv if i==12 else 176+36*s.lv
  var grant=mini(batch,maxi(0,limit-s.inv[i]))
  s.inv[i]+=grant
  spare+=(batch-grant)*(2 if i==12 else 1)
 var d=s.trail
 d.gather=int(d.gather)+spare
 if d.gather>=144:
  d.tokens+=int(d.gather/144)
  d.gather%=144

func rarity(s,gold,grade_floor=0):
 if not s.has("trail"):return maxi(grade_floor,g.Loot.roll(gold,s.d))
 var a=int(s.trail.area)
 var v=randi_range(1,10000)
 var ends=[6200,9150,9820,9980,9997,10000]
 if a>=1:ends=[5700,8850,9750,9960,9994,9999]
 if a>=2:ends=[5300,8560,9670,9880,9984,9998]
 if a>=4:ends=[4600,7630,9250,9790,9970,9996]
 if gold:ends=[0,0,8110-540*a,9620-225*a,9960-65*a,9997-8*a]
 for i in 6:
  if v<=ends[i]:return maxi(i,grade_floor)
 return 6

func boxed(s,starter,gold):
 # Online and offline supply rolls use the same inventory rules.
 var bell=int(s.get("east98",{}).get("rigs",[0,0,0])[0])
 var amount=(4 if starter else (6 if gold else 2))+[0,1,3][bell]
 var cores=1 if starter or gold else int(randf()<0.12)
 s.boxes+=1
 resupply(s,24 if starter else (13 if gold else 5),24 if starter or gold else 11)
 s.inv[7]+=amount
 s.inv[8]+=cores
 if starter or gold or randf()<0.34:s.inv[9]+=1
 if starter or gold or randf()<0.12:s.inv[10]+=1
 if cores:s.core=true
 if gold:s.plan=true
 return [amount,cores]
