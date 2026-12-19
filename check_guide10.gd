extends RefCounted
# Regression suite for interaction, motion and balance. Invoked by --verify10
# after the original campaign cases, using their isolated save and fixtures.
var t
var g
var b
var a
var c

func check(ok,label):return t.check(ok,label)

func run(suite):
 t=suite
 g=t.g
 b=t.b
 a=t.a
 c=b.coach
 seed(10342101)
 var before=t.checks
 onboarding()
 lesson_state()
 navigation()
 payouts()
 rolling()
 volleys()
 courier()
 supplies()
 print("GUIDE10 ",t.checks-before," checks")

func key(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 if g.desk.visible:g.terminal_key(e)
 else:g._input(e)

func frames(count):
 for i in count:g._process(1.0/30.0)

func wait_for(test,limit=1250):
 for i in limit:
  if test.call():return true
  frames(1)
 return test.call()

func onboarding():
 for car in 3:
  t.start(car)
  check(c.next_lesson()==0 and not b.data().guide_seen,"no hints competing with first crate")
  key(KEY_Q)
  key(KEY_ESCAPE)
  check(not c.knows(c.TASK),"browse before crate does not skip task lesson")
  if not check(wait_for(func():return g.s.event=="箱"),"drive to box"):return
  key(KEY_E)
  check(g.east.armed() and g.s.eq[0] and g.east.ready_upgrade(),"E equips tail crossbow")
  frames(112)
  key(KEY_U)
  if not check(g.s.event=="改装","U opens tuning"):return
  key(KEY_1)
  if not check(g.s.lv==2 and wait_for(func():return b.guide_slow()),"first E window"):return
  check(not c.showing and b.guide_counter(),"only counter taught during first lunge")
  key(KEY_E)
  if not check(wait_for(func():return b.film.active()),"first letter opens"):return
  check(not c.showing and not c.next_lesson(),"no map prompt behind letter")
  key(KEY_E)
  frames(6)
  if not check(c.showing==c.MAP and g.s.kills==1,"R after first fight"):return
  var distance=g.s.d
  var fuel=g.s.inv[11]
  key(KEY_R)
  frames(10)
  check(g.tab==9 and g.desk.visible and c.knows(c.MAP) and not c.showing,"R opens map and retires lesson")
  check(g.s.d==distance and g.s.inv[11]==fuel and b.spot==0,"guide uses accessible road and parks")
  var task=b.view.map_step()
  check("服务站" in task[0],"new driver has a concrete stop")
  task[2].call()
  check(not g.desk.visible and g.s.inv[11]==fuel and not g.combat(),"route advice only navigates")
  frames(12)
  check(not c.showing,"space between prompts")
  frames(63)
  check(c.showing==c.TASK,"Q follows map")
  key(KEY_Q)
  check(g.desk.visible and g.tab==10 and c.knows(c.TASK),"Q opens task")
  key(KEY_F1)
  check(g.desk.visible and g.tab==13 and c.topic==2,"F1 on journal goes to quests")
  key(KEY_ESCAPE)
  if not check(wait_for(func():return g.s.event=="站"),"reach first service stop"):return
  check(not c.showing,"clear hint for service event")
  key(KEY_E)
  frames(6)
  if not check(g.east.camp.state().open[1] and c.showing==c.HOME,"F when Lin joins"):return
  key(KEY_F)
  check(g.tab==7 and c.knows(c.HOME),"home visit")
  key(KEY_ESCAPE)
  frames(72)
  check(not g.s.radio90.messages.is_empty() and c.showing==c.RADIO,"P requires messages")
  key(KEY_P)
  check(g.tab==6 and c.knows(c.RADIO),"channel opened")
  key(KEY_ESCAPE)
  frames(72)
  check(c.showing==c.STATUS,"J after station")
  key(KEY_J)
  check(g.tab==8 and g.trip.panel==0 and c.knows(c.STATUS),"J opens vehicle status")
  key(KEY_ESCAPE)
  var seen=b.data().guide_seen
  if not t.roundtrip("onboarding"):return
  check(b.data().guide_seen==seen and not c.next_lesson(),"tutorial milestones restored")
  if not first_delivery(car):return
  t.staged()
  check(g.trip.advice()[0]=="车况良好","healthy advice")
  g.s.hp=20
  check("耐久" in g.trip.advice()[0],"repair advice")
  g.s.journey.sick=1
  g.s.journey.food=12
  check("治疗" in g.trip.advice()[0] and g.trip.advice()[2]=="heal","treat driver first")
  g.s.inv[11]=0
  check(g.trip.advice()[2]=="fuel","empty tank before driver needs")
  g.s.inv[11]=8
  g.s.journey.sick=0
  check(g.trip.advice()[2]=="eat","food next")
  g.s.journey.food=100
  g.s.journey.kits=0
  check(g.trip.advice()[2]=="kit","craft kit before repair")

# Continue the actual save from the opening. No inventory, milestones or
# vehicles are granted between the first station and the first delivery.
func first_delivery(car):
 var d=b.delivery
 var label=" car "+str(car)
 var saw_gate=false
 for i in 8200:
  if g.s.dead or g.s.event=="战报":break
  if b.film.active():key(KEY_E)
  elif g.s.event=="入口":
   saw_gate=true
   key(KEY_E)
  elif g.s.event in ["箱","站"]:key(KEY_E)
  elif g.s.event=="阿遥":key(KEY_2)
  elif g.s.event=="岔路":key(KEY_1)
  elif g.s.event=="军火商":key(KEY_ESCAPE)
  elif g.combat() and g.s.attack>0 and g.s.attack<=0.82 and g.s.east98.cool<=0:key(KEY_E)
  elif c.showing==c.DRIVE:
   key(KEY_K)
   key(KEY_ESCAPE)
  frames(1)
 if not check(saw_gate and g.s.event=="战报" and b.row().post and d.unlocked(0),"first post opens courier"+label+" event "+g.s.event):return false
 key(KEY_E)
 if not check(wait_for(func():return c.showing==c.RUN,250),"L hint after first post"+label):return false
 var fuel=g.s.inv[11]
 key(KEY_L)
 if not check(b.spot==7 and d.selected==0 and b.blocked(7)=="" and g.s.inv[11]==fuel,"preview first order"+label):return false
 d.begin()
 if not check(d.active() and is_equal_approx(g.s.inv[11],fuel-d.fee(0)),"start first order"+label):return false
 key(KEY_ENTER)
 for i in 2000:
  if not d.active():break
  var h=d.data()
  if h.next<h.rows.size():
   var row=h.rows[h.next]
   if row[0]-g.s.age<0.65:
    for lane in 3:
     if row[lane+1]>=3 and lane!=h.lane:key(KEY_W if lane<h.lane else KEY_S)
  frames(1)
 if not check(g.s.event=="回执" and b.data().receipt.won and d.records()[0]==3,"first delivery complete"+label):return false
 key(KEY_E)
 return check(not d.active() and not g.s.dead,"leave first delivery"+label)

func lesson_state():
 t.staged()
 b.data().cinema=false
 b.row().post=0
 b.row().wins=0
 b.row().signal=0
 b.row().km=0.6
 g.s.radio90.messages.clear()
 key(KEY_P)
 key(KEY_Q)
 key(KEY_ESCAPE)
 check(not c.knows(c.RADIO) and c.knows(c.TASK) and c.next_lesson()==c.MAP,"out of order and empty channel")
 c.advance()
 check(c.showing==c.MAP,"page focus independent of lesson order")
 c.learn(c.MAP,true)
 c.advance()
 check(not c.showing,"skip defers next")
 g.s.clock+=3
 c.advance()
 check(c.showing==c.STATUS,"skip follows next available page")
 c.follow(c.STATUS)
 key(KEY_ESCAPE)
 g.s.clock+=3
 c.advance()
 check(c.showing==c.DRIVE,"K available")
 key(KEY_K)
 check(g.tab==4 and g.desk.visible and c.knows(c.DRIVE),"K opens driving")
 key(KEY_F1)
 check(g.tab==13 and c.topic==4,"F1 on cockpit")
 var memory=b.data().guide_seen
 b.toggle_guide()
 key(KEY_ESCAPE)
 check(not b.data().guide and not c.next_lesson(),"guide off")
 if not t.roundtrip("guide disabled"):return
 check(not b.data().guide and b.data().guide_seen==memory,"disabled persists")
 b.toggle_guide()
 check(b.data().guide_seen==memory and not c.next_lesson(),"enable preserves already visited pages")
 b.open_map(7)
 b.open_map(6)
 key(KEY_ESCAPE)
 check(not c.knows(c.RUN) and not c.knows(c.HUNT),"locked visits teach nothing")
 b.row().post=1
 c.advance()
 check(c.showing==c.RUN,"L at first unlock")
 key(KEY_L)
 check(g.tab==9 and b.spot==7 and c.knows(c.RUN),"L selects freight")
 key(KEY_ESCAPE)
 b.hunt.find_tracks(b.hunt.need())
 g.s.clock+=3.0
 c.advance()
 check(c.showing==c.HUNT,"X when tracks full")
 key(KEY_X)
 check(g.tab==9 and b.spot==6 and c.knows(c.HUNT),"X selects hunt")
 key(KEY_ESCAPE)
 g.s.clock+=3
 c.advance()
 check(c.showing==c.RACK,"C after obtaining module")
 key(KEY_C)
 check(g.tab==11 and c.knows(c.RACK),"C opens rack")
 key(KEY_ESCAPE)
 var old_inv=g.s.inv.duplicate()
 var km=g.s.d
 c.replay()
 check(g.s.d==km and old_inv==g.s.inv and b.data().guide_seen==0 and c.next_lesson()==c.MAP,"replay preserves run")
 g.s.policy.pilot=2
 check(c.next_lesson()==0,"auto quiet")
 g.s.policy.pilot=0
 c.advance()
 g.s.clock+=14
 c.advance()
 check(not c.showing and not c.knows(c.MAP),"timeout is not completion")
 g.s.clock+=33
 c.advance()
 check(c.showing==c.MAP,"missed hint returns")
 t.staged()
 var raw=g.s.duplicate(true)
 raw.trail.erase("guide_seen")
 if not check(g.Storage.write(t.file,raw) and t.load_file(t.file),"pre-guide v6 slot readable"):return
 check(b.data().guide_seen==0 and c.showing==0,"legacy starts with fresh lessons")
 for invalid in [-1,0.5,c.ALL+1,"1",true]:
  raw.trail.guide_seen=invalid
  check(not g.Storage.Campaign.valid(raw),"reject invalid guide state")
 raw.trail.guide_seen=c.ALL
 check(g.Storage.Campaign.valid(raw),"all guide bits valid")

func navigation():
 for i in 6:
  t.staged(i)
  var z=b.row()
  var j=b.journal
  var inventory=g.s.inv.duplicate()
  z.shops=2+i
  j.pin(2)
  b.open_map()
  check(b.spot==3 and b.view.map_step()[0].contains(b.name_at(3)),"tracked hunt beats unrelated mail")
  z.dens=2+i
  b.view.map_step()[2].call()
  check(g.tab==10 and b.side==2,"tracked letter shown first")
  j.pin(2)
  z.wins=1
  b.open_map()
  check(not b.world and b.spot!=4 and b.view.map_step()[1]=="看回信","no boss replay prompt after first win")
  b.view.map_step()[2].call()
  check(b.side==0 and g.s.inv==inventory,"main letter preview does not claim")
  j.claim(0)
  inventory=g.s.inv.duplicate()
  b.open_map()
  if i==5:
   check(not b.world and b.view.map_step()[1]=="看明信片","last chapter offers postcard")
  else:
   check(b.world and b.chart==i+1 and b.area()==i and g.s.inv==inventory,"R previews next chapter")
   b.set_world(false)
   check(b.view.map_step()[1]=="看东行路线","local route also points east")
  b.open_map(4)
  check(not b.world and b.spot==4,"explicit rematch still accessible")
  key(KEY_ESCAPE)

func rolling():
 for area in 6:
  for kind in range(1,7):
   t.staged(area)
   b.data().cinema=false
   b.row().shops=2
   b.row().kills=100
   b.row().tracks=b.hunt.need()
   var old=kind==1 and b.SITE[area]>=0
   var label="area %d kind %d"%[area,kind]
   var s=g.s
   var speed=g.velocity()
   s.route.next=s.d+0.001
   s.journey.next_threat=s.d+0.001
   var queue=s.route.queue.duplicate()
   if old and area>0:s.lv=maxi(s.lv,g.east.LEVEL[b.SITE[area]])
   b.depart(kind)
   if not check(g.east.live() if old else (a.active() and a.state().kind==kind),"entered "+label):return
   var distance=s.d
   var today=s.today
   var local=b.row().km
   var gas=s.inv[11]
   var gap=s.gap
   var x=g.shift
   var fog=g.fog_speed()
   var burn=g.fuel()
   check(g.moving() and is_equal_approx(g.velocity(),0.68*speed),"pursuit speed "+label)
   frames(12)
   var delta=g.velocity()*0.4/60.0
   check(is_equal_approx(s.d-distance,delta) and is_equal_approx(s.today-today,delta) and is_equal_approx(b.row().km-local,delta),"all odometers "+label)
   check(g.shift>x and g.speed_fx>0.01 and s.inv[11]<gas and is_equal_approx(gas-s.inv[11],delta*burn),"rolling art and energy "+label)
   check(is_equal_approx(s.gap-gap,delta-0.4*fog/60.0),"fog "+label)
   check(s.route.queue==queue and s.route.next-s.d>=0.05999 and s.journey.next_threat-s.d>=0.11999,"no encounter debt "+label)
   g.paused=true
   var stopped=[s.d,s.gap,s.inv[11],g.shift]
   frames(4)
   check([s.d,s.gap,s.inv[11],g.shift]==stopped,"pause suspends pursuit "+label)
   g.paused=false
   gas=s.inv[11]
   s.inv[11]=0.0
   g.tick(0.03)
   check(not g.moving() and s.d==stopped[0],"no dry rolling "+label)
   s.inv[11]=gas
   if area in [0,2] or old:
    if not t.roundtrip("rolling "+label):return
    s=g.s
    check(g.moving() and s.route.queue==queue and is_equal_approx(s.d,stopped[0]),"resume distance "+label)
   if old:
    if area==1:g.leave98()
    else:
     for wave in 12:
      if not g.east.live():break
      g.east.win_wave()
     check(s.event=="战报" and not g.moving(),"post report parked")
     g.east.leave_report()
   else:
    if area%3==0:a.retreat()
    elif area%3==1:a.finish(false,"防线没能及时突破")
    else:a.finish(true)
    var end=s.d
    frames(5)
    check(s.event=="回执" and not g.moving() and s.d==end,"no report travel "+label)
    b.dismiss()
   frames(12)
   check(s.event=="" and s.route.queue==queue and s.route.next>s.d and s.journey.next_threat>s.d,"return without surprise "+label)
 t.staged()
 var before=g.velocity()
 a.begin(0)
 check(g.moving() and g.velocity()==before and g.speed_debuff()==1.0,"wild pack at road speed")
 a.state().link=1.0
 check(is_equal_approx(g.speed_debuff(),0.67),"tether still slows")
 t.staged()
 g.s.journey.wait=1
 check(not g.moving(),"pickup wait")
 g.s.journey.wait=0
 g.s.journey.refuel=1
 check(not g.moving(),"refuel wait")
 g.s.journey.refuel=0
 g.s.event="箱"
 check(not g.moving(),"box stopped")

func volleys():
 for area in 6:
  t.staged(area)
  var siege=a.siege
  b.depart(4)
  var boss=a.first()
  var h=a.state()
  h.opening=0
  boss.age=1.0
  b.data().charge=4
  var plain=(32+g.s.lv*7.0+g.dmg(0)*0.53+g.dmg(1)*0.69)*a.mastery()*1.12
  var max_hp=boss.max
  a.burst()
  check(is_equal_approx(max_hp-boss.hp,minf(plain,max_hp*0.1)) and h.flare>0,"no double vulnerability "+str(area))
  for phase in 3:
   h.phase=phase
   boss.hp=max_hp*[1.0,0.67,0.31][phase]
   var hp=boss.hp
   var breaks=h.broken
   b.data().charge=4
   h.flare=6.0
   siege.begin(boss)
   a.burst()
   check(h.broken==breaks+1 and h.special==0 and h.weaken>0 and b.data().charge==0,"special still interrupted")
   check(boss.hp<hp and hp-boss.hp<=max_hp*0.10+0.00001 and boss.hp>0,"no phase skip")
   var left=boss.hp
   a.burst()
   check(boss.hp==left,"single discharge")
  t.staged(area)
  b.row().tracks=b.hunt.need()
  b.depart(6)
  h=a.state()
  h.opening=0
  for foe in h.foes:foe.age=0.9
  b.data().charge=4
  a.burst()
  check(h.foes[0].hp>=h.foes[0].max*0.82-0.0001,"no quarry deletion")
  t.staged(area)
  b.depart(3)
  h=a.state()
  h.opening=0
  for monster in 8:
   h.foes.clear()
   var main=a.spawn(monster,0)
   var side=a.spawn(monster,1)
   main.age=1.0
   side.age=1.0
   h.focus=main.id
   h.flare=8.0
   b.data().charge=4
   a.burst()
   check(main.hp>=main.max*0.36-0.0001 and side.hp>=side.max*0.58-0.0001,"healthy enemies survive")
   check(side.hp>main.hp and side.hp<side.max,"focus matters")
   main.hp=1
   b.data().charge=4
   a.burst()
   check(main.hp<=0,"can finish wounded enemies")
  var normal=a.spawn(0,0)
  a.hurt(normal,normal.max+1,false)
  check(normal.hp<=0,"normal damage uncapped")

func supplies():
 t.staged()
 b.row().perfect=1
 b.depart(3)
 var h=a.state()
 h.opening=0
 for f in h.foes:f.age=1.0
 var tip=c.battle_tip()
 if not check(not tip.is_empty() and tip[0]=="2","teach signal sticks on group"):return
 key(KEY_2)
 check(h.flare==8.0 and c.knows(c.SUPPLY) and not c.knows(c.PATCH),"supply lessons independent")
 tip=c.battle_tip()
 if not check(not tip.is_empty() and tip[0]=="Tab","teach targeting when alternatives exist"):return
 var targeted=h.focus
 key(KEY_TAB)
 check(h.focus!=targeted and c.knows(c.TARGET),"Tab changes target")
 h.item_cd=0
 g.s.hp=g.hpmax()-40
 tip=c.battle_tip()
 if not check(not tip.is_empty() and tip[0]=="1","repair when damaged"):return
 key(KEY_1)
 check(c.knows(c.PATCH) and g.s.hp==g.hpmax()-8,"repair updates health")
 h.item_cd=0
 g.s.inv[12]=0
 tip=c.battle_tip()
 if not check(not tip.is_empty() and tip[0]=="3","no ammo hint"):return
 key(KEY_3)
 check(c.knows(c.AMMO) and g.s.inv[12]==18,"magazine replenished")
 b.data().charge=4
 var threat=a.earliest()
 threat.at=0.6
 check(c.battle_tip().is_empty(),"no distraction during lunge")
 threat.at=2.0
 tip=c.battle_tip()
 if not check(not tip.is_empty() and tip[0]=="D","show D when ready"):return
 key(KEY_D)
 check(c.knows(c.VOLLEY) and b.data().charge==0,"D discharged")

func courier():
 var d=b.delivery
 var runs=0
 for area in 6:
  for risk in 4:
   t.staged(area)
   b.data().risk=risk
   var last_mean=999.0
   for stage in 3:
    var label="area %d risk %d leg %d"%[area,risk,stage]
    d.inspect(stage)
    d.begin()
    if not check(d.active() and c.knows(c.RUN) and g.Storage.Campaign.valid(g.s),"valid course "+label):return
    var h=d.data()
    var valid=true
    var prev=0.0
    var lane=1
    var squeezes=0
    var run=0
    var best=0
    for row in h.rows:
     var target=-1
     var hazards=0
     for column in 3:
      if row[column+1]>=3:target=column
      elif row[column+1]>=0:hazards+=1
     var interval=row[0]-prev
     if interval<abs(target-lane)/5.35+0.28 or target<0:valid=false
     if row!=h.rows.front() and target==lane:valid=false
     if hazards==2:squeezes+=1
     run=run+1 if interval<1.0 else 0
     best=maxi(best,run)
     prev=row[0]
     lane=target
    var mean=(prev-h.rows[0][0])/(h.rows.size()-1)
    check(valid and mean<last_mean,"reachable and progressively quicker "+label)
    last_mean=mean
    if stage==0:check(h.rows[0].slice(1)==[3,-1,-1],"safe practice box")
    if stage==2:check(squeezes>20 and best>=3,"consecutive slalom gates "+label)
    key(KEY_ENTER)
    # Use only normal keyboard actions; a two-lane change takes two presses.
    var pending=false
    for frame in 1800:
     if not d.active():break
     if h.next<h.rows.size():
      var row=h.rows[h.next]
      var left=row[0]-g.s.age
      if left<=0.59:
       var target=0
       for j in 3:
        if row[j+1]>=3:target=j
       if h.lane!=target and (not pending or left<=0.41):
        key(KEY_S if h.lane<target else KEY_W)
        pending=h.lane!=target
     g.tick(0.05)
    if not check(g.s.event=="回执" and b.data().receipt.grade==3 and b.data().receipt.boxes==b.data().receipt.count,"keyboard perfect run "+label):return
    b.dismiss()
    runs+=1
 check(runs==72,"all 72 courses")
 t.staged()
 d.inspect(0)
 d.begin()
 key(KEY_ENTER)
 t.step(2.0)
 var h=d.data()
 var now=g.s.age
 key(KEY_F1)
 frames(10)
 key(KEY_W)
 check(d.controls and g.s.age==now and h.lane==1 and not g.paused,"courier F1 freezes time and input")
 key(KEY_ESCAPE)
 check(not d.controls and not h.hold and d.active(),"courier guide Esc only closes guide")
 key(KEY_SPACE)
 key(KEY_F1)
 key(KEY_F1)
 check(g.paused and not d.controls,"help preserves deliberate pause")
 g.tick(0.15)
 key(KEY_S)
 check(g.s.age==now and h.lane==1,"pause stops gates and lane changes")
 key(KEY_SPACE)
 key(KEY_E)
 d.cross(0,1)
 check(h.coins==1 and h.saves==1 and h.cool<=2.16,"precise pulse bonus")
 h.barrier=0.22
 d.cross(1,1)
 check(h.saves==2 and h.coins==1,"regular break gives scrap only")
 h.armor=1
 h.barrier=0
 g.s.age=h.rows[1][0]-0.02
 h.next=1
 h.lane=0
 h.pos=0
 g.tick(0.05)
 if not check(g.s.event=="回执" and "路障" in b.data().receipt.reason and "按 E" in b.data().receipt.hint[1],"crash has one specific tip"):return
 if not t.roundtrip("delivery advice"):return
 b.dismiss(98)
 if not check(d.active(),"restart courier"):return
 h=d.data()
 d.finish(false,"还差 %d 箱"%h.target)
 check("蓝箱" in b.data().receipt.hint[1] and not "路障" in b.data().receipt.hint[1],"missed quota advice")

func payouts():
 for area in 6:
  t.staged(area)
  var j=b.journal
  var z=b.row()
  z.wins=1
  z.shops=2+area
  z.dens=2+area
  z.escort=1
  z.perfect=5+3*area
  for id in 5:
   var inv=g.s.inv.duplicate()
   var intel_before=z.signal
   var kits=g.s.journey.kits
   var parts=b.data().parts.duplicate()
   var stock=b.data().stock.duplicate()
   var tokens=b.data().tokens
   var gifts=j.rewards(id)
   check(gifts.size()==[3,2,2,4,3][id] and j.ready(id),"each reward has its icon")
   if id==0:check(gifts[2]==["kit",0,1],"kit is not medicine")
   if id in [1,2] and area==5:
    b.data().parts[gifts[0][1]]=5
    check("碎料" in j.gift_label(gifts[0]),"preview maxed module conversion")
   j.claim(id)
   j.claim(id)
   check(z.signal-intel_before==(6+3*area if id else 0),"one intel payout")
   check(g.s.journey.kits-kits==int(id in [0,4]) and g.s.inv[10]==inv[10],"kit and medicine counts")
   check(g.s.inv[7]-inv[7]==(12+6*area if not id else 0) and g.s.inv[8]-inv[8]==(2 if not id else 0),"main components")
   check(b.data().stock[1]-stock[1]==(2 if id==4 else 0),"flare inventory")
   if id in [1,2]:
    var which=4 if id==1 else 1
    if area==5:check(b.data().tokens==tokens+5,"maxed module converts once")
    else:check(b.rack.level(which)==parts[which]+1,"correct module id")
   if id==3:check(z.rescued and g.s.inv[12]==inv[12]+20 and g.s.inv[6]==inv[6]+36,"ammo and convoy")
