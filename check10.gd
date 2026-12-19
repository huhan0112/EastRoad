extends RefCounted
# Test saved data via the same JSON parser and migration used by the live game.
# --road-test disables normal saves. All on-disk probes stay in this private dir.
const Away=preload("res://offline96.gd")
var g
var b
var a
var siege
var film
var checks=0
var failures=0
var file=""
var directory=""

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAILED10  ",label)
 return ok

func start(car=0):
 g.desk.hide()
 g.reset_profile95()
 g.s={}
 g.start(car)

func staged(area=0):
 start()
 var s=g.s
 s.n=17
 s.lv=mini(10,4+area)
 s.d=85+30*area
 s.route.next=s.d+10.0
 s.journey.next_threat=s.d+10.0
 for j in area:b.data().zones[j].wins=1
 b.data().area=area
 b.row().visits=1
 b.row().km=20.0
 b.row().signal=b.need(area)-40
 b.row().kills=18
 b.row().post=1
 s.kills=18
 s.hp=g.hpmax()
 s.inv[6]=240
 s.inv[12]=90
 s.journey.guard=g.trip.max_guard()
 for k in [0,1,2]:
  g.award(k,2)
  g.equip(k)
 for k in [0,1]:b.rack.add(k,1)

func load_file(path):
 var fresh=g.read_data(path)
 if not check(not fresh.is_empty(),"read "+path.get_file()):return false
 g.s=fresh
 g.resume_run()
 return true

func roundtrip(tag=""):
 var before=g.s.duplicate(true)
 if not check(g.Storage.write(file,g.s),tag+" write "+before.event):return false
 if not load_file(file):return false
 check(g.s.event==before.event and g.s.version==6,tag+" valid event and version")
 check(g.s.inv==before.inv or absf(g.s.inv[11]-before.inv[11])<0.000001 and g.s.inv.slice(0,11)==before.inv.slice(0,11) and g.s.inv[12]==before.inv[12],tag+" inventory")
 check(g.s.slots==before.slots and g.s.gear.size()==before.gear.size(),tag+" equipment")
 check(g.s.trail.area==before.trail.area and g.s.trail.charge==before.trail.charge and g.s.trail.slots==before.trail.slots,tag+" chapter")
 if a.active():
  check(a.state().focus==before.trail.current.focus and a.state().phase==before.trail.current.phase,tag+" focus")
  check(a.state().wave==before.trail.current.wave and a.state().foes.size()==before.trail.current.foes.size(),tag+" wave")
 return true

func step(seconds,active=false):
 for i in ceili(seconds*20):
  if g.choice() or g.s.dead or g.s.event=="箱":break
  if active and g.combat() and g.s.attack<=0.85:g.east.counter()
  g.menu_clock+=0.05
  g.animate(0.05)
  g.tick(0.05)

func intro():
 for car in 3:
  start(car)
  check(not b.arm() and not b.won(0) and not b.seen_gate(),"new route")
  check(not film.eligible(0),"letter waits for road")
  step(11)
  if not check(g.s.event=="箱","first crate"):return
  g.east.manual_take()
  check(g.s.eq[0] and not b.arm(),"free weapon")
  g.east.level_up()
  g.east.fit(car%2)
  for j in 520:
   step(0.05)
   if b.guide_slow():break
  if not check(b.guide_slow(),"first impact readable"):return
  g.east.counter()
  step(6)
  check(g.s.kills==1 and not g.s.dead,"counter wins")
  if not check(film.eligible(0),"first letter"):return
  film.pulse()
  check(film.active(),"show first letter")
  film.key(KEY_E)
  check(film.seen(0) and not film.active(),"close first letter")
  if not roundtrip("tutorial"):return
  step(24,true)
  check(g.s.event=="站","first station")
  g.service()
  check(g.east.camp.state().open[1],"first resident")
  b.open_map()
  var odometer=g.s.d
  g._process(0.1)
  check(g.reading10() and g.s.d==odometer,"reading parks vehicle")
  g.desk.hide()
  check(not g.reading10(),"back to road")
  g.s.policy.pilot=2
  b.open_map()
  check(not g.reading10(),"pilot keeps travelling")
  g.desk.hide()

func gates():
 for i in 6:
  staged(i)
  var z=b.row()
  var id=i*3
  check(b.limit()==b.LIMIT[i],"frame cap")
  check(not film.eligible(id+2),"ending stays locked")
  z.signal-=1
  if i<5:
   b.travel(i+1)
   check(b.area()==i,"no skip")
  var fuel=g.s.inv[11]
  b.depart(4)
  check(g.s.event=="" and g.s.inv[11]==fuel and not b.seen_gate(),"blocked pass")
  b.add_signal(1)
  check(b.seen_gate() and b.progress()==1,"mapped")
  b.depart(4)
  if not check(a.guard() and a.first().type==8+i,"boss "+str(i)):return
  var h=a.state()
  var king=a.first()
  check(h.opening>1 and z.attempts==1,"intro plays once")
  step(2.6)
  siege.begin(king)
  var target=h.target
  if not roundtrip("special "+str(i)):return
  king=a.first()
  h=a.state()
  check(h.target==target and h.special>0 and h.cadence==1,"restored special")
  var health=g.s.hp
  var barrier=g.s.journey.guard
  if i==2:king.hp=king.max*0.75
  h.special=0.01
  siege.tick(0.05)
  check(not h.special and h.hazard>0 and (g.s.hp<health or g.s.journey.guard<barrier),"failed special "+str(i))
  if i==0:check(h.link>0,"tow")
  if i==2:check(king.hp>king.max*0.75,"healing")
  if i==3:check(g.s.fire>0 and g.s.machine>0,"jam")
  if i==4:check(h.weaken>0,"vent")
  siege.begin(king)
  var breaks=h.broken
  match i:
   0,4:
    siege.mark()
    check(h.heat>0 and h.focus==king.id,"marked core")
    siege.shot(king,900)
   1,3:
    king.at=0.4
    g.s.east98.cool=0
    g.east.counter()
   2:
    for f in h.foes:
     if not f.boss:a.hurt(f,f.max*2,false)
    siege.tick(0.05)
   5:
    siege.mark()
    siege.tick(0.45)
    siege.tick(0.05)
  check(h.broken>breaks and h.special<=0 and h.weaken>0,"answered "+str(i))
  siege.begin(king)
  b.data().charge=4
  var before=king.hp
  a.burst()
  check(h.special==0 and b.data().charge==0 and king.hp<before,"charged interrupt "+str([i,a.focus().get("age"),h.special,b.data().charge,before,king.hp]))
  var after=king.hp
  a.burst()
  check(after==king.hp,"no double burst")
  g.s.journey.driver=0
  step(0.1)
  if not check(g.s.event=="回执" and not b.won(i) and not b.data().receipt.won and not g.s.dead,"failed pass"):return
  if not roundtrip("failure"):return
  b.shelter()
  g.s.hp-=4
  var paid=g.s.hp
  b.shelter()
  check(g.s.hp==paid and g.s.journey.driver>0 and b.data().recovered,"tow once per loss")
  b.dismiss(98)
  if not check(a.guard() and a.state().opening<1,"boss retry"):return
  step(1)
  king=a.first()
  for hp in [0.64,0.25]:
   king.hp=king.max*hp
   step(0.1)
   check(a.state().phase==(1 if hp>0.4 else 2),"phase "+str(hp))
  king.hp=1
  a.hurt(king,110,false)
  step(0.1)
  if not check(g.s.event=="回执" and b.won(i) and b.data().receipt.first,"boss kill"):return
  check(b.row().wins==1 and b.row().best>0 and b.rack.level(9+i)==1,"first reward")
  check(g.gear_idx.has(b.data().receipt.uid) and g.gear_idx[b.data().receipt.uid].grade>=4,"legendary first drop")
  if not roundtrip("paid"):return
  var bag=g.s.inv.duplicate()
  check(b.journal.ready(0) and film.eligible(id+2),"first win letter")
  film.show(id+2)
  film.close()
  if i==5:
   b.dismiss(97)
   check(film.current==18 and b.row().claims[0],"tunnel claims main gift")
   if film.current==18:film.key(KEY_E)
   bag=g.s.inv.duplicate()
  b.dismiss()
  b.dismiss()
  check(g.s.inv==bag and g.s.event=="","single payout")
  check(b.arm() and not b.journal.ready(3),"mechanical arm")
  b.depart(4)
  if not check(a.guard(),"replay"):return
  step(0.9)
  a.hurt(a.first(),1000000,false)
  step(0.1)
  check(b.row().wins==2 and not b.data().receipt.first and b.rack.level(9+i)==2,"replay reward")
  if i<5:
   b.dismiss(99)
   check(b.area()==i+1 and b.data().zones[i].claims[0] and not b.seen_gate(),"advance")
   b.travel(i)
   check(b.won(i) and b.area()==i and b.row().wins==2 and b.row().claims[0],"return")
  else:
   b.dismiss()
   b.journal.claim(0)
   check(b.frontier()==5 and b.won(5),"final chapter")
  var value=g.s.inv.duplicate()
  b.journal.claim(0)
  check(g.s.inv==value,"main reward once")
  roundtrip("return")

func shoreline():
 staged(5)
 film.coast()
 check(not film.active() and not film.eligible(18) and b.relay_percent()==0,"coast waits for last gate")
 b.row().wins=1
 film.coast()
 if not check(film.current==18 and not film.seen(18),"open coast"):return
 check(film.destinations()==[0,0,0],"empty stamps")
 var intro=film.coast_text(-1)
 film.key(KEY_LEFT)
 check(film.card==5 and film.coast_text(5).size()==1,"backwards from coast")
 film.key(KEY_D)
 check(film.card==-1,"wrap to coast")
 film.key(KEY_ESCAPE)
 check(film.seen(18) and not film.active(),"close coast")
 for i in 6:
  var z=b.data().zones[i]
  z.escort=1
  z.rescued=true
  z.claims[3]=true
  z.freight=[1,3,2]
  z.bits|=4096 if i%2 else 8192
  check(film.coast_text(i).size()==3,"passenger and delivery")
 if not roundtrip("coast"):return
 check(film.seen(18) and b.relay_percent()==42 and film.destinations()==[6,18,6],"relay percent")
 check(film.coast_text(-1)!=intro,"full postcard")
 var bag=g.s.inv.duplicate()
 film.album_page=3
 film.show(18,true)
 for i in 6:
  film.key(KEY_RIGHT)
  check(film.card==i and film.coast_text(i)[0]==film.POSTCARDS[i][1-i%2],"correct memory")
  film.respond(0)
 film.key(KEY_E)
 check(g.desk.visible and b.memorial==2 and film.album_page==3,"return to same album page")
 film.coast(2)
 film.key(KEY_ESCAPE)
 check(g.desk.visible and b.world and b.chart==5,"return to world")
 check(bag==g.s.inv,"coast never repays")
 g.desk.hide()

func side_jobs():
 for i in 6:
  staged(i)
  var z=b.row()
  var j=b.journal
  var id=i*3+1
  z.shops=2+i
  z.dens=2+i
  z.perfect=5+3*i
  z.kills=8+3*i
  if not check(j.rescue_ready(),"escort requirements"):return
  film.show(id)
  if not check(film.choice(),"choice available"):return
  film.close()
  check(film.answer(i)==-1 and film.seen(id),"defer for album")
  film.show(id,true)
  var pick=film.PAIR[i][i%2]
  var prev=b.rack.level(pick)
  film.respond(i%2)
  film.respond(1-i%2)
  check(b.rack.level(pick)==prev+1 and film.answer(i)==i%2,"story choice once")
  film.close()
  check(b.memorial==2 and film.album_page==i,"return to album")
  g.desk.hide()
  if not roundtrip("decision"):return
  film.show(id,true)
  check(not film.choice() and film.answer(i)==i%2,"album memory")
  film.respond(i%2)
  check(b.rack.level(pick)==prev+1,"album no farming")
  film.close()
  g.desk.hide()
  b.depart(5)
  if not check(a.active() and a.state().kind==5,"escort"):return
  for wave in 4:
   if not a.active():break
   step(1.2)
   if not check(a.state().wave==wave and not a.group().is_empty(),"escort waves"):return
   for f in a.group():a.hurt(f,50000,false)
   step(0.05)
   if wave<3:
    if not roundtrip("intermission"):return
  check(g.s.event=="回执" and not j.rescue_ready() and j.ready(3),"escort done")
  b.dismiss()
  for task in [1,2,3,4]:
   if not check(j.ready(task),"commission"):return
   j.pin(task)
   j.claim(task)
   var reward=[g.s.inv.duplicate(),b.data().parts.duplicate(),b.data().stock.duplicate(),b.signal_count()]
   j.claim(task)
   check(reward==[g.s.inv,b.data().parts,b.data().stock,b.signal_count()] and not j.ready(task) and not b.data().pinned,"commission paid once")
  check(b.row().rescued,"convoy joined")
  b.row().km=23.999
  g.s.inv[12]=0
  b.tick(0.005)
  check(g.s.inv[12]>0,"friendly resupply")
  roundtrip("missions")
  if b.SITE[i]<0:
   g.s.event="入口"
   var charge=g.s.inv[11]
   b.depart(1)
   check(a.active() and a.state().kind==1 and g.s.inv[11]==charge,"local site")
   a.retreat()
   b.dismiss()

func groups():
 for k in 3:
  staged(k)
  b.data().risk=2
  b.row().herd=4
  a.begin(0)
  step(1.2)
  var h=a.state()
  if not check(h.rival==k and siege.leader(h.foes[0]),"elite "+str(k)):return
  if not check(h.foes.size()>1 and h.foes.size()<=5,"pack size"):return
  var target=h.focus
  a.next_target()
  check(h.focus!=target,"switch focus")
  var charge=b.data().stock[1]
  b.rack.use(1)
  b.rack.use(1)
  check(b.data().stock[1]==charge-1 and h.flare>0 and h.item_cd>0,"cooldown")
  if not roundtrip("elite"):return
  check(a.state().rival==k and a.state().flare>0,"elite restore")
  for f in a.group():a.hurt(f,99999,false)
  step(0.1)
  check(g.s.event=="" and b.row().marks==1 and b.row().herd==5 and b.data().streak==1,"elite loot")
  var rank=b.rack.level(0)
  b.data().tokens=200
  b.rack.craft(0)
  check(b.rack.level(0)==rank+1 and b.data().tokens<200,"upgrade rack")
  b.rack.craft(14)
  check(not b.rack.level(14),"boss blueprint locked")
  b.rack.toggle(0)
  check(b.rack_bonus(0)==0,"remove part")
  b.rack.toggle(0)
  check(b.rack_bonus(0)>0,"fit part")
  a.begin(0)
  a.retreat()
  check(g.s.event=="" and not b.data().streak,"break chain")
  roundtrip("after pack")

func decoy_run():
 for i in 6:
  staged(i)
  b.data().cinema=false
  var d=b.decoy
  var z=b.row()
  z.post=0
  d.summon()
  check(not d.active(),"horn locked before local post")
  z.post=1
  g.s.gap=0.5
  d.summon()
  check(not d.active(),"leave fog first")
  g.s.gap=5.0
  var km=g.s.d
  var sig=b.signal_count()
  d.summon()
  if not check(d.active() and a.waves()==5 and not a.arena(),"mobile rescue"):return
  var h=a.state()
  var plan=h.prize
  for w in 5:
   var cap=90
   while cap>0 and (h.opening>0 or h.foes.is_empty()):
    cap-=1
    step(0.03)
   if not check(d.active() and h.wave==w and h.foes.size() in [2,3,4,5],"horn wave "+str(w)):return
   check(siege.leader(h.foes[0])==(w==4),"elite only on final wave")
   if w==1:
    step(1.01)
    var target=d.tank_foe()
    if check(not target.is_empty(),"tank visible during second wave "+str(i)):
     var remaining=target.hp
     d.trigger()
     d.trigger()
     check(h.tanks==1 and h.tank==0 and target.hp<remaining,"canister can only detonate once")
   if w==2 and i%2==0:d.hit()
   for foe in a.group():
    if foe.hp>0:a.hurt(foe,100000,false)
   step(0.05)
   if w<4:
    if not roundtrip("horn intermission"):return
    h=a.state()
    z=b.row()
    check(d.active() and h.prize==plan,"horn save preserves prize")
  check(g.s.event=="" and b.row().saved==1 and b.row().clean==5-int(i%2==0),"protected waves")
  check(g.s.d>km and b.signal_count()>=sig+4 and b.row().tracks>=3,"rolling costs and tracks")
  check(g.s.gear.back().kind==plan and g.s.gear.back().grade>=2,"first rescue gift")
  d.summon()
  check(not d.active(),"horn cooldown")
  if not roundtrip("horn clear"):return
  var paid=g.s.serial
  var complete=b.row().saved
  g.menu_clock+=6
  d.summon()
  if not check(d.active(),"horn replay"):return
  a.retreat()
  check(not d.active() and g.s.serial==paid and b.row().saved==complete,"leave without payout")
  d.summon()
  if d.active():
   var bad=g.s.duplicate(true)
   bad.trail.current.riders=8
   check(not g.Storage.Campaign.valid(bad),"invalid road sprite rejected")
   bad.trail.current.erase("decoy")
   bad.trail.current.wave=3
   check(not g.Storage.Campaign.valid(bad),"invalid road wave rejected")
   a.retreat()

func preparation():
 var p=b.prep
 for i in 6:
  staged(i)
  var s=g.s
  s.inv[7]=90
  s.policy.pilot=2
  var d=b.data()
  var stock=d.stock
  var target=s.slots[1]
  var old=s.inv.duplicate()
  p.open()
  if not check(p.active() and g.reading10() and old==s.inv,"safe prep "+str(i)):return
  var weapon=g.worn(1)
  var power=p.power(1)
  var parts=g.Loot.cost(weapon)
  p.upgrade(1,s.slots[2])
  check(s.inv==old and weapon.plus==0,"reject stale equipment")
  p.upgrade(1,target)
  check(weapon.plus==1 and p.power(1)>power and s.inv[7]==90-parts,"paid weapon improvement")
  s.hp=g.hpmax()
  s.journey.kits=1
  p.mend()
  check(s.journey.kits==1 and s.inv[7]==90-parts,"no wasted repairs")
  s.hp-=55
  p.mend()
  check(s.journey.kits==0 and s.inv[7]==90-parts,"consumed one kit")
  p.mend()
  check(s.hp==g.hpmax() and s.inv[7]==86-parts,"paid repair")
  stock[2]=1
  s.inv[12]=4
  s.inv[6]=2
  check(p.warn_ammo(),"low ammo")
  p.load_ammo()
  check(stock[2]==0 and s.inv[6]==34 and s.inv[12]==22 and s.inv[7]==86-parts,"use emergency magazine")
  p.load_ammo()
  check(s.inv[6]==66 and s.inv[12]==40 and s.inv[7]==83-parts,"craft magazine")
  s.inv[7]=0
  old=s.inv.duplicate()
  p.load_ammo()
  p.upgrade(1,target)
  check(s.inv==old,"no negative balance")
  s.inv[7]=45
  g.wear(target)
  check(p.power(1)==0,"unequipped")
  p.put_on(1,target)
  check(p.power(1)>power and target==s.slots[1],"mount from sheet")
  p.hunt(2)
  check(not p.active() and b.spot==6 and b.row().quarry==2,"link to target")
  p.open()
  p.go()
  if not check(a.guard() and not p.active() and not g.desk.visible,"launch prepared"):return
  a.finish(false,"装甲被击穿")
  if not roundtrip("defeat"):return
  s=g.s
  b.dismiss(96)
  check(p.active() and p.last_left==100 and s.event=="" and s.hp>=g.hpmax()*0.65,"report to prep")
  p.back()
  check(not p.active() and b.spot==4,"back to map")
  p.open()
  g.desk.hide()
  check(not p.active(),"closed terminal clears prep")
  b.row().signal=0
  p.open()
  p.go()
  check(not a.active() and p.active(),"no bypass before pass")
  g.desk.hide()

func hunting():
 for area in 6:
  staged(area)
  var h=b.hunt
  var z=b.row()
  var before=g.s.inv[11]
  h.select(area)
  b.depart(6)
  check(g.s.event=="" and g.s.inv[11]==before,"tracks required")
  h.find_tracks(h.need()-1)
  check(not h.ready(),"short one")
  h.find_tracks(2)
  check(h.ready() and z.tracks==4,"trail cap")
  b.depart(6)
  if not check(a.active() and a.state().kind==6 and a.state().wanted==area,"hunt starts"):return
  check(h.leader(a.group()[0]) and a.name_of(a.group()[0])==h.NAMES[area],"regional quarry")
  step(2.8)
  h.select((area+1)%6)
  if not roundtrip("hunt"):return
  check(a.state().wanted==area and b.row().quarry==area,"locked gear target")
  var first=a.group()[0]
  first.at=0.7
  a.parry()
  check(a.state().broken==1 and a.state().weaken>0,"hunt break")
  a.retreat()
  if not check(h.ready() and b.data().receipt.kind==6 and not b.data().receipt.won,"retreat preserves tracks"):return
  if not roundtrip("retry"):return
  b.dismiss(98)
  if not check(a.active() and a.state().kind==6,"hunt retry"):return
  step(4.35)
  if not check(a.active() and a.group()[0].cycle>0,"hunt attack"):return
  var first_id=g.s.serial
  for f in a.group():a.hurt(f,50000,false)
  step(0.1)
  if not check(g.s.event=="回执" and b.data().receipt.won,"target down"):return
  if not roundtrip("hunt drop"):return
  var uid=b.data().receipt.uid
  check(uid==first_id+1 and g.gear_idx[uid].kind==area and g.gear_idx[uid].grade>=2,"first rare and exact slot")
  check(not h.ready() and b.row().hunts==1 and not b.row().tracks,"trail paid")
  b.dismiss()
  b.row().hunts=4
  b.danger(2)
  h.find_tracks(24)
  b.depart(6)
  if not check(a.active() and a.state().risk==2,"deep hunt"):return
  step(1)
  for f in a.group():a.hurt(f,50000,false)
  step(0.1)
  if not check(g.s.event=="回执" and g.gear_idx[b.data().receipt.uid].grade>=4,"fifth guarantee"):return
  b.dismiss()
  roundtrip("fifth hunt")

func loot_matrix():
 staged(0)
 var s=g.s
 var x=b.spoils
 var good=g.worn(0)
 good.mods={"伤害":9}
 var spare=good.duplicate(true)
 spare.grade=1
 spare.locked=false
 spare.mods={"伤害":10}
 s.policy.scrap=2
 check(not g.duplicate_drop(spare),"auto recycle protects better raw roll")
 spare.mods["伤害"]=9
 check(g.duplicate_drop(spare),"covered spare recyclable")
 spare.level=good.level+1
 check(not g.duplicate_drop(spare),"auto recycle protects higher level")
 s.policy.scrap=0
 g.page(0)
 g.category=0
 g.award(1,3,false,true)
 var gift=s.serial
 x.quick()
 x.quick()
 check(s.slots[1]==gift,"quick fit never unmounts equipped loot")
 g.award(1,4,false,true)
 g.menu_clock+=5.0
 x.quick()
 check(s.slots[1]==gift,"expired loot no longer owns V")
 g.award(0,3,false,true)
 x.review(s.serial)
 check(g.current_uid==s.serial and g.compare and g.desk.visible,"road compare opens current item")
 g.desk.hide()
 g.page(0)
 g.category=0
 var keep=s.slots.duplicate()
 var ids=[]
 for grade in [1,0,1,1,1,1,0,2,6,0]:
  g.award(5,grade)
  var item=s.gear.back()
  item.model=1
  item.level=4
  if grade==1:item.mods={"战利零件":10}
  ids.append(item.id)
 g.wear(ids[0])
 g.lock_gear(ids[2])
 g.gear_idx[ids[3]].plus=1
 g.gear_idx[ids[4]].mods={"战利零件":17}
 g.gear_idx[ids[5]].level=5
 g.gear_idx[ids[6]].model=2
 g.gear_idx[ids[8]].model=0
 g.gear_idx[ids[8]].locked=false
 g.rebuild()
 var selected=x.choose_items()
 for j in [0,2,3,4,5,6,7,8]:
  check(ids[j] not in selected,"protected gear "+str(j))
 for j in [1,9]:check(ids[j] in selected,"weaker copy "+str(j))
 s.inv[7]=45321
 s.inv[6]=13009
 s.inv[12]=610
 s.inv[8]=7214
 var cells=g.make_cells82()
 for id in [6,7,8,12]:
  var same=cells.filter(func(c):return c[0]==id)
  check(same.size()==1 and same[0][2]==s.inv[id],"materials stack "+str(id))
 x.confirm_sale()
 check(x.is_asking() and g.gear_idx.has(ids[1]) and s.inv[7]==45321,"preview never pays")
 g.lock_gear(ids[1])
 check(not x.is_asking(),"lock invalidates quote")
 x.confirm_sale()
 g.page(1)
 check(not x.is_asking(),"change page cancels disassembly")
 g.page(0)
 x.confirm_sale()
 var back=0
 var doomed=x.offered.duplicate()
 for id in doomed:back+=g.Loot.yield_parts(g.gear_idx[id])
 x.confirm_sale()
 check(not x.is_asking() and s.inv[7]==45321+back,"one disassembly payment")
 for id in doomed:check(not g.gear_idx.has(id),"removed "+str(id))
 x.confirm_sale()
 check(s.inv[7]==45321+back and g.gear_idx.has(ids[1]) and g.gear_idx.has(ids[4]),"no double collection")
 check(s.slots.slice(0,3)==keep.slice(0,3),"unrelated equipment intact")
 roundtrip("loot matrix")
 staged(2)
 s=g.s
 b.row().tracks=b.hunt.need()
 b.depart(6)
 for enemy in a.group():a.hurt(enemy,1e6,false)
 a.state().opening=0.0
 step(0.15)
 if not check(s.event=="回执","bounty receipt for V"):return
 var id=int(b.data().receipt.uid)
 g.menu_clock+=2.0
 x.quick()
 x.quick()
 check(id in s.slots,"receipt safely fits once")
 roundtrip("fitted receipt")
 check(id in g.s.slots,"saved new equipment")
 b.dismiss()
 staged(0)
 s=g.s
 g.award(3,2)
 g.wear(s.serial)
 b.rack.add(5,2)
 b.data().slots=[5,0,-1]
 for k in [2,3]:
  if not s.eq[k]:g.wear(g.first_of(k))
  var orig=g.worn(k)
  var copy=orig.duplicate(true)
  var stats=g.prospective82(orig,copy)
  for row in stats:check(absf(row[1]-row[2])<0.001,"comparison includes effects "+row[0])

func tuning_table():
 staged(0)
 var bench=b.caliper
 var s=g.s
 g.page(0)
 g.category=1
 var base=g.worn(1)
 base.mods={"攻速":8,"暴击":8}
 var orig=base.id
 b.row().post=0
 bench.open(orig)
 check(not bench.active(),"workshop awaits its mechanic")
 b.row().post=1
 s.inv[7]=0
 s.inv[8]=80
 b.data().tokens=120
 bench.open(orig)
 check(bench.active() and bench.id==orig,"loaded equipped weapon")
 bench.select("暴击")
 bench.commit()
 check(base.mods["暴击"]==8 and s.inv[8]==80,"underfunded never pays")
 s.inv[7]=3000
 g.rebuild()
 var pct=g.bonus("暴击")
 var want=bench.operation()[6]
 bench.commit()
 check(base.mods["暴击"]==9 and absf(g.bonus("暴击")-pct-0.01)<0.0001,"applies tuned effect immediately")
 check(s.inv[7]==3000-want[0] and s.inv[8]==80-want[1] and b.data().tokens==120-want[2],"exact price")
 for j in 3:
  g.menu_clock+=0.5
  bench.commit()
 check(base.mods["暴击"]==10 and bench.operation().is_empty(),"no overcap")
 var opts=[]
 for j in 6:
  g.award(1,6 if j==3 else 2)
  var next=s.gear.back()
  next.mods={"攻速":8,"伤害":9+j}
  if j==1:next.locked=true
  if j==2:next.plus=1
  if j==3:next.locked=false
  if j==5:next.mods={"攻速":6,"减伤":5}
  opts.append(next.id)
 check(not bench.editable(base,"攻速"),"main stat pinned")
 g.menu_clock+=0.5
 bench.donors()
 var list=bench.choices.map(func(offer):return offer[0])
 for j in [1,2,3]:check(opts[j] not in list,"protected donor "+str(j))
 check(opts[0] in list and opts[4] in list,"usable donors present")
 bench.choose(list.find(opts[0]))
 bench.commit()
 check(bench.asking() and g.gear_idx.has(opts[0]),"transfer pending")
 g.lock_gear(opts[0])
 var start_funds=bench.funds()
 bench.commit()
 check(bench.funds()==start_funds and g.gear_idx.has(opts[0]),"post-preview lock honored")
 bench.choose(list.find(opts[4]))
 bench.commit()
 var proposal=bench.operation()
 check(bench.asking() and not proposal.is_empty(),"valid offer")
 bench.commit()
 check(not g.gear_idx.has(opts[4]) and base.mods.get("伤害")==13 and not base.mods.has("暴击"),"consume selected donor once")
 check(bench.funds()[0]==start_funds[0]-proposal[6][0],"swap charge")
 check(base.socket10=="伤害" and bench.editable(base,"伤害"),"transfer socket fixed")
 check(not bench.suitable(base,g.gear_idx[opts[5]],"攻速","减伤"),"cannot change the other slot")
 bench.back()
 check(not bench.active() and orig in s.slots,"keep equipped state")
 roundtrip("calibrated")
 check(g.gear_idx[orig].get("socket10","")=="伤害" and g.gear_idx[orig].mods["伤害"]==13,"tuning persists")
 var dirty=g.s.duplicate(true)
 for v in dirty.gear:
  if v.id==orig:v.socket10="闪避"
 var tmp=directory+"/invalid-bench.json"
 var dump=FileAccess.open(tmp,FileAccess.WRITE)
 dump.store_string(JSON.stringify(dirty))
 dump.close()
 check(g.Storage.read(tmp).is_empty(),"malformed transfer socket rejected")

func express_delivery():
 var d=b.delivery
 for area in 6:
  staged(area)
  b.row().signal=b.need(area)
  g.s.inv[11]=10.0
  for stage in 3:
   check(d.ready() and d.next_stage()==stage,"next unlocked delivery")
   d.inspect(stage)
   b.depart(7)
   check(d.active() and g.combat() and not g.profiles.eligible(),"manual courier run")
   var h=d.data()
   var before=g.s.age
   g.tick(0.2)
   check(h.hold and g.s.age==before,"radio waits for start")
   d.key(KEY_E)
   d.key(KEY_W)
   check(h.lane==0,"move up")
   d.key(KEY_DOWN)
   check(h.lane==1,"move down")
   if stage==0:
    step(3.1)
    var seen=int(h.next)
    if not roundtrip("rolling delivery"):return
    h=d.data()
    check(h.hold and h.next==seen,"restored road hold")
    d.key(KEY_ENTER)
   # Perfect runs must be achievable by normal inputs with time for the tyres
   # to cross both divider lines. Resolve in 50 ms steps including countdown.
   for j in 1800:
    if not d.active():break
    if h.next<h.rows.size():
     var row=h.rows[h.next]
     if row[0]-g.s.age<0.61:
      for lane in 3:
       if row[lane+1]>=3:d.choose_lane(lane)
    g.tick(0.05)
   if not check(g.s.event=="回执","delivery concluded"):return
   var result=b.data().receipt
   check(result.won and result.grade==3 and result.delivery and result.boxes==result.count,"every parcel rescued")
   check(d.records()[stage]==3 and result.uid in g.gear_idx and g.gear_idx[result.uid].kind==[3,2,4][stage],"dedicated delivery gear")
   var parts=g.s.inv[7]
   var cash=b.data().tokens
   if stage==0:
    if not roundtrip("paid delivery"):return
    check(g.s.inv[7]==parts and b.data().tokens==cash,"no double awards")
   b.dismiss()
   check(g.s.event=="" and not d.active(),"exit run")
  b.row().freight[2]=0
  d.inspect(2)
  b.depart(7)
  d.key(KEY_E)
  d.key(KEY_ESCAPE)
  check(d.active() and d.data().hold,"escape once suspends run")
  d.key(KEY_ESCAPE)
  check(g.s.event=="回执" and not b.data().receipt.won and not d.records()[2],"aborted delivery")
  var fuel=g.s.inv[11]
  b.dismiss(98)
  check(d.active() and d.data().hold and g.s.inv[11]<fuel,"retry cost")
  d.key(KEY_E)
  step(2.2)
  var z=d.data()
  var left=z.armor
  d.pulse()
  d.cross(0,1)
  check(z.armor==left and z.saves==1,"shielded roadblock")
  z.barrier=0.0
  d.cross(1,1)
  check(z.armor==left-1 and z.bumps==1,"unshielded damage")
  d.cross(5,1)
  check(z.armor==left,"repair guard")
  var corrupt=g.s.duplicate(true)
  corrupt.trail.express.rows[0][2]=260
  check(not g.Storage.Campaign.valid(corrupt),"bad marker rejected")
  d.finish(false,"中途折返")
  check(roundtrip("abandoned delivery"),"store failed run")
  b.dismiss()
 staged(0)
 b.row().post=0
 d.inspect(0)
 b.depart(7)
 check(not d.active(),"courier locked before mechanic")
 b.row().post=1
 b.row().signal=0
 b.row().km=1
 b.row().freight[0]=1
 d.inspect(1)
 check(not d.unlocked(1),"second leg needs information")

func legacy():
 staged()
 var copy=g.s.duplicate(true)
 copy.erase("trail")
 copy.version=5
 copy.wins=18
 copy.d=654
 copy.offline_km96=89
 copy.east98.clears[0]=8
 copy.kills=99
 if not check(g.Storage.write(file,copy),"legacy v5") or not load_file(file):return
 check(b.row().km==565 and b.row().post==8 and b.arm() and not b.won(0),"legacy credited without skips")
 check(g.s.gear.size()==copy.gear.size() and g.s.slots==copy.slots,"legacy possessions")
 var old_bytes=FileAccess.get_file_as_bytes(file)
 if not roundtrip("migrated"):return
 check(FileAccess.file_exists(file+".pre-v6") and FileAccess.get_file_as_bytes(file+".pre-v6")==old_bytes,"preserve v5 original")
 g.s.inv[7]+=1
 if not roundtrip("rotation"):return
 check(FileAccess.get_file_as_bytes(file+".pre-v6")==old_bytes,"backup rotation preserves v5")
 copy.version=4
 copy.erase("east98")
 for k in ["patch90","radio90","journey","home90"]:copy.erase(k)
 if not check(g.Storage.write(file,copy),"legacy v4") or not load_file(file):return
 check(g.s.version==6 and b.area()==0 and b.arm(),"v4 upgraded")
 roundtrip("v4 converted")

func forecasts():
 for variant in 6:
  staged(0)
  var s=g.s
  s.policy.pilot=2
  s.policy.protect=true
  s.policy.fuel=variant==1
  s.journey.auto_care=variant==2
  s.journey.food=0.0 if variant in [2,3] else 95.0
  s.journey.driver=21.0 if variant==3 else 100.0
  s.inv[9]=2
  s.inv[11]=0.15 if variant<4 else 2.4
  s.gap=0.001 if variant==1 else 14.0
  s.progress96=9.3
  b.data().arm=true
  s.opts[1]=true
  if variant>=4:
   g.award(3,6 if variant==5 else 2)
   var item=s.gear.back()
   item.model=0 if variant==5 else 1
   g.wear(item.id)
  var orig=s.duplicate(true)
  var plan=Away.forecast(g)
  check(orig==s,"prediction must be pure")
  if variant==5:check(plan.km>s.inv[11]/g.fuel(),"forecast includes energy return")
  if variant==3:check(plan.seconds<50.0,"hungry driver warning")
  if variant==2:check(plan.seconds>200,"auto care eats")
  if plan.floor:continue
  var dist=s.d
  var clock=s.clock
  Away.run(g,plan.seconds+10.0)
  check(absf(s.d-dist-plan.km)<0.001 and absf((s.clock-clock)/Away.RATE-plan.seconds)<0.01,"projected range and time "+str([variant,plan,s.d-dist,(s.clock-clock)/Away.RATE]))
  check(s.pending96.size()==plan.boxes,"predicted offline boxes")
 g.paused=false

func away():
 staged(1)
 var s=g.s
 s.policy.pilot=2
 var km=s.d
 var clock=s.clock
 var fuel=s.inv[11]
 var cost=g.fuel()
 var intel=b.signal_count()
 var letters=b.data().notes.size()
 var defeats=s.kills
 var gap=s.gap
 var fog=g.fog_speed()
 var speed=g.velocity()
 Away.run(g,900)
 var distance=3*speed
 check(is_equal_approx(s.clock-clock,180.0) and is_equal_approx(s.d-km,distance),"offline 0.2")
 check(is_equal_approx(fuel-s.inv[11],distance*cost) and is_equal_approx(s.gap,gap+distance-3*fog),"offline fog fuel")
 check(b.signal_count()==intel and b.data().notes.size()==letters and defeats==s.kills and not s.journey.sick,"offline no progress bypass")
 if not roundtrip("away"):return
 g.s.journey.driver=0
 step(0.1)
 check(g.s.dead and not a.active(),"driver down")
 if not roundtrip("dead"):return
 var previous=g.s.slots.duplicate()
 var level=g.s.lv
 var total=b.signal_count()
 var initial=g.s.inv[7]
 g.tow()
 check(not g.s.dead and g.s.journey.driver>0 and g.s.inv[7]==initial and g.s.rescues==1,"first aid")
 check(b.area()==1 and b.won(0) and b.signal_count()==total and g.s.lv==level and g.s.slots==previous,"progress survives")
 g.s.inv[7]=66
 g.s.hp=-1
 step(0.1)
 if not check(g.s.dead and g.tow_price()==7,"tow price"):return
 g.tow()
 g.tow()
 check(g.s.inv[7]==59 and g.s.rescues==2 and g.s.slots==previous,"repeatable tow")
 roundtrip("live again")

func bad_data():
 staged()
 b.depart(4)
 step(2.2)
 if not roundtrip("before mutations"):return
 g.s.inv[7]+=1
 if not roundtrip("backup"):return
 var bytes=FileAccess.get_file_as_string(file)
 var backup=FileAccess.get_file_as_string(file+".bak")
 check(not backup.is_empty() and bytes!=backup,"backup created")
 for pair in corrupt_cases(g.s):
  check(not g.Storage.write(file,pair[1]),"reject "+pair[0])
  check(bytes==FileAccess.get_file_as_string(file) and backup==FileAccess.get_file_as_string(file+".bak"),"no data loss")
 var newer=directory+"/later.json"
 for k in ["schema","version"]:
  var saved=g.s.duplicate(true)
  if k=="schema":saved.trail.schema=50
  else:saved.version=99
  var future=FileAccess.open(newer,FileAccess.WRITE)
  future.store_string(JSON.stringify(saved))
  future.close()
  check(g.Storage.future(newer) and g.read_data(newer).is_empty() and not g.Storage.write(newer,g.s),"future "+k)
 g.s.trail.current.rival=4
 check(not g.Storage.write(file,g.s),"bad rival")

func run(game):
 g=game
 b=g.book
 a=b.battle
 siege=a.siege
 film=b.film
 g.set_process(false)
 seed(12742199)
 directory="user://check10-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
 DirAccess.make_dir_absolute(directory)
 file=directory+"/checkpoint.json"
 if g.testing():
  intro()
  gates()
  shoreline()
  groups()
  hunting()
  decoy_run()
  preparation()
  loot_matrix()
  tuning_table()
  express_delivery()
  side_jobs()
  legacy()
  away()
  forecasts()
  bad_data()
  preload("res://check_guide10.gd").new().run(self)
 else:check(false,"missing --road-test")
 var dir=DirAccess.open(directory)
 if dir:
  for name in dir.get_files():dir.remove(name)
  DirAccess.remove_absolute(directory)
 print("CHECK10 ",checks,"  failed ",failures)
 if failures==0:print("EAST10_OK")
 g.get_tree().quit(0 if failures==0 else 1)

static func corrupt_cases(saved:Dictionary) -> Array:
 var setp = func(d, path, v):
  var n = d
  for i in range(path.size() - 1):
   n = n[path[i]]
  n[path[path.size() - 1]] = v
 var out:Array = []
 var x:Dictionary
 x = saved.duplicate(true)
 setp.call(x, ["trail", "area"], 5)
 out.append(["area设为5（前一区未过关）", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "pinned"], -1)
 out.append(["pinned改为负数", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "risk"], 4)
 out.append(["risk设为4", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "slots", 0], 15)
 out.append(["slots[0]设为15", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "stock", 0], -1)
 out.append(["stock[0]改为-1", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "parts", 0], 6)
 out.append(["parts[0]设为6", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "zones", 0, "claims"], [])
 out.append(["zones[0].claims改为空数组", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "zones", 0, "signal"], 0.5)
 out.append(["zones[0].signal设为小数", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "notes"], {"bad": true})
 out.append(["notes塞入错误格式", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "current", "kind"], 1)
 out.append(["current.kind设为1", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "current", "foes"], [])
 out.append(["current.foes置空", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "current", "foes", 0, "type"], 17)
 out.append(["current.foes[0].type设为17", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "current", "foes", 0, "lane"], -1)
 out.append(["current.foes[0].lane设为-1", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "current", "foes", 0, "max"], 0)
 out.append(["current.foes[0].max设为0", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "current", "foes", 0, "warned"], 1)
 out.append(["current.foes[0].warned设为数字", x])
 x = saved.duplicate(true)
 setp.call(x, ["trail", "current", "wave"], 2)
 out.append(["current.wave设为2", x])
 return out
