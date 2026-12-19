extends RefCounted
var g
var e
var c
var checks=0
var broken=0
const FILE="user://east98-simulation.json"

func check(ok,msg):
 checks+=1
 if not ok:
  broken+=1
  printerr("FAILED98 ",msg)
 return ok

func roundtrip():
 var before=g.s.duplicate(true)
 if not check(g.Storage.write(FILE,g.s),"save "+g.s.event):return false
 var next=g.read_data(FILE)
 if not check(not next.is_empty(),"load "+g.s.event):return false
 g.s=next
 g.resume_run()
 for i in g.s.inv.size():
  if i==11:check(absf(g.s.inv[i]-before.inv[i])<0.0000001,"fuel precision")
  else:check(g.s.inv[i]==before.inv[i],"inventory "+str(i))
 return check(g.s.event==before.event and g.s.east98.active==before.east98.active,"round trip")

func advance(max_seconds,combat_input=false):
 for tick in range(ceili(max_seconds*20)):
  if g.s.dead or g.choice() or g.s.event=="箱":return
  if combat_input and g.combat() and g.s.attack<0.95:e.counter()
  g.animate(0.05)
  g.menu_clock+=0.05
  g.tick(0.05)

func route_to_school():
 advance(42,true)
 if not check(g.s.event=="箱" and absf(g.book.row().km-0.86)<0.08,"0.86 supply stop"):return
 e.manual_take()
 for leg in 12:
  if g.s.event=="入口":break
  if g.s.event=="阿遥":
   if not check(g.book.row().km>=1.45 and g.book.row().km<2.32,"1.45 阿遥 stop "+str(snappedf(g.book.row().km,0.01))):return
   g.resolve("阿遥","scout")
  elif g.s.event=="箱":e.manual_take()
  elif g.s.event=="站":g.service()
  else:advance(45,true)
 check(g.s.event=="入口" and g.book.row().km>=2.32 and e.unlocked(0),"school gate "+str([g.s.event,snappedf(g.s.d,0.01),snappedf(g.book.row().km,0.01),g.s.lv,g.s.dead,g.s.get("cause","")]))

func setup_region(i):
 var region=e.REGION[i]
 var trail=g.book.data()
 for old in region:trail.zones[old].wins=maxi(1,trail.zones[old].wins)
 trail.area=region
 trail.zones[region].km=maxf(trail.zones[region].km,e.MILES[i])

func level_for_site(target):
 var steps=0
 while g.s.lv<target and steps<target:
  var index=g.s.lv-1
  g.s.inv[7]=maxi(g.s.inv[7],g.COST[index])
  g.s.inv[8]=maxi(g.s.inv[8],g.book.CORE_COST[index])
  if not check(e.ready_upgrade(),"upgrade costs Lv."+str(g.s.lv+1)):return false
  g.upgrade()
  steps+=1
 return check(g.s.lv==target,"upgrade level "+str(target))

func intro(k):
 g.s={}
 g.start(k)
 check(c.state().open.count(true)==0,"locked shelter")
 advance(11)
 if not check(g.s.event=="箱","first drop"):return
 e.manual_take()
 check(g.s.eq[0] and e.ready_upgrade(),"first equip")
 e.level_up()
 check(g.s.event=="改装","offer")
 roundtrip()
 e.fit(0 if k==0 else 1)
 check(e.build(0,0 if k==0 else 1),"build")
 check(g.s.lv==2 and g.s.inv[7]==0,"first upgrade")
 advance(35,true)
 check(g.s.event=="站" and g.s.kills==1,"ambush finished")
 e.flash_lamps()
 var trust=g.s.radio90.trust
 e.flash_lamps()
 check(trust==5 and g.s.radio90.trust==trust,"signal once")
 g.service()
 check(c.state().open[1] and c.state().job[1]==1,"first settler")
 route_to_school()

func stages(k,combat_input):
 intro(k)
 if g.s.event!="入口":return
 for i in 3:
  setup_region(i)
  if i>0 and not level_for_site(e.LEVEL[i]):return
  var before=g.s.inv[11]
  var fee=e.fee(i,false)
  var start=g.s.clock
  e.enter(i)
  if not check(e.live() and is_equal_approx(before-g.s.inv[11],fee),"enter "+str(i)):return
  g.tick(0.15)
  roundtrip()
  advance(95,combat_input or k==2 or i==2)
  var s=g.s
  print("CHECK98 car ",k," input ",combat_input," raid ",i," sec ",snappedf(s.clock-start,0.1)," hp ",ceili(s.hp)," arrows ",s.inv[12]," bullets ",s.inv[6]," ",s.event)
  if not check(s.event=="战报" and e.data().clears[i]==1 and c.state().open[e.RESIDENT[i]],"raid complete "+str(i)):return
  roundtrip()
  var stock=g.s.inv.duplicate()
  e.leave_report()
  e.leave_report()
  check(g.s.inv==stock and g.s.event=="","paid once")
  if i<2:
   if i==0:
    g.equip(1)
    if g.dual() and not g.s.eq[0]:g.equip(0)
   g.s.inv[6]+=72
   g.s.inv[12]+=36
   g.s.hp=g.hpmax()
   g.s.journey.guard=g.trip.max_guard()
   g.s.gap=8
 check(g.s.wins==3,"win count")
 setup_region(0)
 var qty=g.s.inv[11]
 g.s.inv[11]=0
 e.enter(0,true)
 check(not e.live(),"no fuel")
 g.s.inv[11]=qty
 e.enter(0,true)
 check(e.live() and e.data().hard,"elite")
 g.leave98()
 check(g.s.event=="" and e.data().active<0,"retreat")
 e.enter(0,true)
 g.s.inv[12]+=60
 g.s.inv[6]+=60
 advance(100,true)
 check(g.s.event=="战报" and e.data().stars[0]==1,"elite complete")
 e.leave_report()

func production():
 g.s={}
 g.start(1)
 for i in 6:c.recruit(i)
 var s=g.s
 c.move_worker(1,3)
 c.move_worker(4,3)
 check(c.team(3).size()==2 and c.team(1).size()==0 and c.team(4)==[4],"two per room")
 c.accelerate(3)
 var food=s.inv[9]
 c.accelerate(3)
 check(s.inv[9]==food,"no double food")
 for t in 60:c.tick(1.0)
 check(c.state().store[3]==2 and c.state().store[1]==0 and c.state().boost[3]==0,"specialty + acceleration")
 c.move_worker(1,1)
 for t in 700:c.tick(1.0)
 check(c.state().store[3]==c.cap(3) and c.level(4)>1,"capacity and training")
 var xp=c.state().xp.duplicate()
 for t in 20:c.tick(1.0)
 check(xp==c.state().xp,"no work while full")
 roundtrip()
 g.s.journey.reserve=9
 var n=c.count()
 c.collect()
 check(c.count()==c.state().store[2] and c.count()>0 and c.count()<n,"preserve overflow")
 var inventory=g.s.inv.duplicate()
 c.collect()
 check(g.s.inv==inventory,"no double payout")
 g.s.journey.reserve=1
 c.collect()
 check(c.count()==0,"collect deferred")
 g.s.policy.pilot=2
 g.s.sync96=true
 g.s.away95=100
 g.profiles.settle(g.s,700)
 check(c.state().store[3]>0,"0.2 rate crew")
 var timer=c.state().work.duplicate()
 g.profiles.settle(g.s,800)
 check(c.state().work==timer,"offline once")
 var bad=g.s.duplicate(true)
 bad.home90.post98.job[0]=12
 check(not g.Storage.valid98(bad),"invalid assignment")
 g.s.dead=true
 g.start(1)
 check(c.state().open.count(true)==6 and g.s.east98.clears==[0,0,0],"legacy shelter retained")
 var old=g.s.duplicate(true)
 old.erase("east98")
 old.home90.erase("post98")
 old.route.erase("east")
 old.wins=1
 g.s=old
 g.resume_run()
 check(c.state().legacy and e.data().clears[0]==1 and c.state().open.count(true)==6,"old file")
 roundtrip()

func roadside():
 g.s={}
 g.start(0)
 g.s.n=4
 g.s.route.next=8
 g.s.journey.next_threat=9
 var p=e.salvage
 var a=e.data().roadside
 var kits=g.s.journey.kits
 var parts=g.s.inv[7]
 advance(9.2)
 check(p.reachable(),"salvage moves with road")
 g.paused=true
 p.collect()
 check(g.s.inv[7]==parts,"no pickup during pause")
 g.paused=false
 g.s.policy.pilot=2
 var ahead=a[0]
 advance(1)
 check(a[0]==ahead and not p.reachable(),"pilot skips salvage")
 g.s.policy.pilot=0
 for i in 3:
  for tick in 700:
   if p.reachable():break
   g.tick(0.05)
  p.collect()
  p.collect()
  check(g.s.inv[7]==parts+i+1 and g.moving(),"nonstop collect once")
 check(g.s.journey.kits==kits+1,"salvage repair kit")
 roundtrip()
 check(e.data().roadside[1]==3 and not p.reachable(),"persist salvage")
 var bad=g.s.duplicate(true)
 bad.east98.roadside[0]= -0.7
 check(not g.Storage.valid98(bad),"corrupt salvage")

func workshop():
 g.s={}
 g.start(0)
 var f=e.forge
 check(f.status(0)=="清理旧桥小学","locked blueprints")
 g.s.inv[7]=50
 g.s.inv[8]=12
 g.s.d=7.2
 var old=g.armor()
 for j in 3:
  c.recruit(e.RESIDENT[j])
  e.data().clears[j]=1
  f.perform(j,0)
  f.perform(j,0)
  check(e.data().rigs[j]==1 and f.status(j)=="挑战深雾","unlocked kit")
  e.data().stars[j]=1
  check(f.status(j).begins_with("扩建"),"needs upgraded room")
  g.s.home90.rooms[e.RESIDENT[j]].level=2
  f.perform(j,1)
  f.perform(j,1)
 check(g.s.inv[7]==8 and g.s.inv[8]==3,"pay exactly once")
 check(f.parts()==3 and is_equal_approx(g.armor(),old*0.8) and is_equal_approx(c.rate(3,3),1.35*1.50),"rig bonuses")
 roundtrip()
 var current=g.s.inv[7]
 g.arrive()
 e.manual_take()
 check(g.s.inv[7]==current+7,"salvage rig")
 var broken_save=g.s.duplicate(true)
 broken_save.east98.rigs[1]=9
 check(not g.Storage.valid98(broken_save),"invalid equipment")

func journey():
 g.s={}
 g.start(0)
 g.s.policy.pilot=2
 g.s.policy.auto_level=true
 g.s.policy.reserve=0
 for i in 12000:
  g.autopilot()
  g.tick(0.05)
  if g.paused or g.s.dead:break
 check(g.s.d>7 and not g.s.dead and not g.paused and not g.choice(),"auto path")
 g.s.event="岔路"
 e.fork(true)
 g.arrive()
 check(g.s.event=="雾犬" and g.s.route.queue[0]=="金箱" and e.data().hunt,"hunt")
 g.depart()
 g.s.event="岔路"
 e.fork(false)
 check(g.s.route.queue[0]=="箱" and g.s.route.queue[1]=="站","supply")

# Simulate a fresh first chapter for ten game minutes using only earned resources.
# The variants cover all cars, manual/automatic driving and both real fork choices.
func campaign(k,manual,risky):
 seed(98140+k+int(manual)*3+int(risky)*6)
 g.s={}
 g.start(k)
 var s=g.s
 var start_clock=s.clock
 var knocks=0
 var forks=0
 var chosen_fork=""
 var skipped_boxes=0
 s.policy.pilot=0 if manual else 2
 s.policy.repair=2
 s.policy.reserve=0
 s.policy.auto_level=not manual
 s.policy.gifts=not manual
 s.policy.chest=1
 s.policy.gate=false
 var tag=str([k,"manual" if manual else "auto","risky" if risky else "safe"])
 for tick in 12000:
  if s.dead or g.paused:break
  if s.event=="岔路":
   forks+=1
   e.fork(risky)
   chosen_fork=e.data().route
  elif s.event=="入口" and g.book.area()==0 and e.gate()==0 and e.data().clears[0]==0 and e.blocked(0,false)=="":e.enter(0)
  elif not manual and s.event=="箱" and s.n>1:
   skipped_boxes+=1
   s.policy.chest=0
  elif manual:
   match s.event:
    "战报":e.leave_report()
    "改装":e.fit(k%2)
    "箱":e.manual_take()
    "阿遥":g.resolve("阿遥","gift" if s.inv[9]>0 else "scout")
    "军火商":g.resolve("军火商","ammo") if s.inv[7]>=2 else g.depart()
    "站":g.service()
    "入口":g.depart()
    "":
     if s.inv[1]>0 and not s.eq[1]:g.equip(1)
     if s.inv[0]>0 and g.dual() and not s.eq[0]:g.equip(0)
     if e.ready_upgrade():e.level_up()
  if g.combat() and s.attack<=0.95 and e.data().cool<=0:
   e.counter()
   knocks+=1
  if not manual and not g.paused and not s.dead:g.autopilot()
  g.tick(0.05)
  g.menu_clock+=0.05
  if s.clock-start_clock>=600.0:break
 var elapsed=s.clock-start_clock
 var chapter=g.book.data()
 var first_outpost=e.data().clears[0]>0
 print("CAMPAIGN ",tag," sec %.1f  km %.2f  area %d  hp %d  fuel %.2f  knocks %d  forks %d  skipped boxes %d  first post %s  recruits %d  event %s  cause %s"%[elapsed,s.d,g.book.area(),s.hp,s.inv[11],knocks,forks,skipped_boxes,str(first_outpost),c.state().open.count(true),s.event,s.get("cause","")])
 check(elapsed>=480.0 and elapsed<=600.1,"campaign duration "+tag)
 check(not s.dead and not g.paused,"campaign survived "+tag)
 check(g.book.area()==0 and chapter.zones[0].wins==0,"campaign stayed in chapter one "+tag)
 check(forks>0 and chosen_fork==("追踪兽群" if risky else "沿河搜集"),"campaign fork "+tag)
 check(knocks>0 and s.kills>0 and c.state().open[1] and first_outpost and c.state().open[e.RESIDENT[0]],"first chapter knocks/rescue/post "+tag)
 if not manual:check(skipped_boxes>0,"automatic supply skip "+tag)

func run(game,visual):
 g=game
 e=g.east
 c=e.camp
 seed(9814)
 g.set_process(false)
 if visual:
  await gallery()
 else:
  for k in 3:
   stages(k,true)
   stages(k,false)
  production()
  workshop()
  roadside()
  journey()
  for k in 3:
   for active in [true,false]:
    for hunt in [true,false]:campaign(k,active,hunt)
 print("CHECK98 ",checks," / failed ",broken)
 if broken==0:print("EAST98_OK")
 g.get_tree().quit(1 if broken else 0)

func shot(name,desk=false):
 if desk:
  g.desk.position=Vector2i(-4500,-3100)
  g.desk.visible=true
  g.ui.queue_redraw()
  g.switched_at=-1
  g.pressed_at=-1
 else:g.desk.hide()
 g.chrome_dirty=true
 await g.capture("98-"+name,desk)

func gallery():
 g.s={}
 await shot("start")
 g.start(0)
 await shot("road")
 advance(10)
 await shot("box")
 e.manual_take()
 await shot("upgrade")
 e.level_up()
 await shot("tune")
 e.fit(0)
 advance(10)
 await shot("drive")
 advance(24,true)
 g.service()
 g.page(7)
 await shot("early",true)
 advance(42)
 await shot("entrance")
 g.page(9)
 await shot("map",true)
 e.enter(0)
 for i in 360:
  if e.boss() and g.s.attack<1.0:break
  g.animate(0.05)
  g.menu_clock+=0.05
  g.tick(0.05)
  if not e.boss() and g.s.attack<=0.8:e.counter()
 await shot("boss")
 advance(55,true)
 for j in 18:g.animate(0.06)
 await shot("report")
 e.leave_report()
 advance(8.5)
 await shot("salvage")
 e.salvage.collect()
 for i in 6:c.recruit(i)
 for j in 100:c.tick(1.0)
 g.page(7)
 await shot("home",true)
 c.open_roster(3)
 await shot("workers",true)
 g.home.enter(3)
 await shot("interior",true)
 g.s.east98.rigs=[1,0,0]
 g.s.east98.clears=[1,1,1]
 g.s.east98.stars=[1,0,0]
 g.s.home90.rooms[3].level=2
 g.s.inv[7]=19
 g.s.inv[8]=4
 e.forge.enter()
 await shot("forge",true)
 g.s.east98.clears=[1,0,0]
 g.s.east98.rigs=[0,0,0]
 g.clear_visuals()
 g.cx=480
 g.dying=0
 g.s.event="岔路"
 await shot("fork")
 g.s.event=""
 g.s.d=10
 g.s.lv=6
 g.s.hp=g.hpmax()
 for i in [1,2]:
  g.s.east98.clears[i-1]=1
  e.enter(i)
  g.s.east98.wave=e.waves()-1
  e.begin_wave()
  g.s.age=1.0
  for n in 15:g.animate(0.05)
  g.cx=720
  await shot("boss"+str(i))
  if i==2:
   advance(80,true)
   g.menu_clock+=4.0
   await shot("ending")
  else:g.leave98()
