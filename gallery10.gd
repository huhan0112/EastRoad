extends RefCounted
# Capture named poses on the real renderer. Progress fixtures here never touch
# a user save. A separate no-grants route in check10 exercises the real economy.
var g
var b
func frame(n,desk=false):
 if desk:
  g.desk.position=Vector2i(-4500,-3100)
  g.desk.visible=true
  g.switched_at=-1
  g.pressed_at=-1
  g.notice_end=0
  g.ui.queue_redraw()
 else:g.desk.hide()
 g.chrome_dirty=true
 await g.capture("10-"+n,desk)
func advance(t,play=false):
 for i in ceili(t*30):
  if g.choice() or g.s.event=="箱" or g.s.dead:break
  g.animate(1.0/30.0)
  g.fx._process(1.0/30.0)
  g.menu_clock+=1.0/30.0
  if play and g.combat() and g.s.attack<0.93:
   if b.battle.active():b.battle.parry()
   else:g.east.counter()
  g.tick(1.0/30.0)

func setup(a,lv=4):
 g.s={}
 g.start(0)
 var s=g.s
 var d=b.data()
 d.area=a
 d.seen=1
 for j in a:d.zones[j].wins=1
 s.lv=lv
 s.hp=g.hpmax()
 s.inv[12]=98
 s.inv[6]=232
 s.inv[7]=76
 s.inv[8]=5
 s.journey.guard=g.trip.max_guard()
 s.gap=11.6
 s.n=16
 s.d=42.9+53.1*a
 b.row().km=42.9
 b.row().signal=b.need(a)
 b.row().kills=94
 b.row().post=1
 b.row().shops=3
 b.row().dens=2
 b.row().perfect=28
 g.award(0,2)
 g.equip(0)
 g.award(1,3)
 g.equip(1)
 g.award(2,2)
 g.equip(2)
 for q in [1,2,4,6,7,8]:g.award(q%6,q%6)
 for r in [1,3,0]:g.east.camp.recruit(r)
 for part in [0,4,1,3,6,8]:b.rack.add(part,2)
 b.select_mod=0
 d.tokens=25
 d.notes=[["老周","有时候，灯只要亮一晚上就够了。",0,2.35],["小林","种子还在发芽。记得回来拿一袋口粮。",0,0.62]]
 s.route.next=s.d+0.65
 s.journey.next_threat=s.d+0.4
 g.menu_clock+=1.0
 g.show_time=0

# A short route through the controls a new driver actually uses. Unlike the
# pose fixtures below, the opening runs through the normal frame loop.
func press(code):
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=code
 if g.desk.visible:g.terminal_key(key)
 else:g._input(key)

# Send physical window coordinates to Godot. This also checks the inverse
# stretch transform and the subwindow's gui_input path, unlike direct click().
func paint():
 g.chrome_dirty=true
 g.request_chrome()
 g.switched_at=-1
 g.pressed_at=-1
 g.queue_redraw()
 g.ui.queue_redraw()
 await g.get_tree().process_frame
 await RenderingServer.frame_post_draw

func tap(w,x,y):
 var size=Vector2(960,680) if w==g.desk else Vector2(1200,450)
 var point=(Vector2(x,y)*Vector2(w.size)/size).round()
 for down in [true,false]:
  var e=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.pressed=down
  e.position=point
  e.global_position=point
  w.push_input(e,false)
 await paint()

var failed=0
var checked=0
func expect(test,where):
 checked+=1
 if not test:
  failed+=1
  push_error("Input test failed: "+where+" road="+str(g.get_window().size)+" desk="+str(g.desk.size))

func check_windows():
 var w=g.get_window()
 var desk=g.desk
 var c=b.coach
 for screen in [Vector2i(1024,700),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1440)]:
  desk.hide()
  setup(0)
  g.s.n=2
  b.row().post=0
  b.row().km=0.33
  b.row().shops=0
  b.row().dens=0
  b.row().perfect=1
  b.row().signal=0
  b.data().cinema=false
  g.menu_clock+=6
  c.reset()
  c.advance()
  w.size=g.road_extent(screen,false,true)
  await paint()
  await paint()
  expect(c.showing==c.MAP and w.size==g.road_extent(screen,false,true),"ready at "+str(screen))
  if screen.x==1024 or screen.x==1920:await frame("scaled_road%d"%screen.x)
  var inv=g.s.inv.duplicate()
  await tap(w,44,91)
  expect(desk.visible and g.tab==9 and c.knows(c.MAP),"click map key")
  if not desk.visible:continue
  desk.size=g.terminal_extent(screen,true)
  await paint()
  await paint()
  expect(desk.size==g.terminal_extent(screen,true),"actual desktop size")
  if screen.x==1024 or screen.x==1920:await frame("scaled_map%d"%screen.x,true)
  await tap(desk,221,260)
  expect(b.spot==1 and b.blocked(1)!="","inspect locked post")
  await tap(desk,756,550)
  expect(not g.combat() and g.s.inv==inv and desk.visible,"locked post cannot depart")
  await tap(desk,527,566)
  expect(not desk.visible and g.s.inv==inv and not g.combat(),"go back without spending")
  g.s.clock+=3.0
  c.advance()
  await paint()
  expect(c.showing==c.TASK,"task card visible")
  await tap(w,302,85)
  expect(c.knows(c.TASK) and not desk.visible,"skip only this lesson")
  await tap(w,632,430)
  expect(desk.visible and g.tab==13,"footer guide")
  if not desk.visible:continue
  desk.size=g.terminal_extent(screen,true)
  await paint()
  await tap(desk,160,485)
  expect(c.topic==5,"courier page")
  await tap(desk,693,98)
  expect(not b.data().guide,"turn off")
  await tap(desk,868,101)
  expect(b.data().guide and b.data().guide_seen==0,"replay")
  await tap(desk,398,32)
  expect(g.tab==10,"tasks tab")
  await tap(desk,140,264)
  await tap(desk,426,552)
  expect(b.side==1 and b.data().pinned==1,"track search")
  await tap(desk,568,32)
  expect(g.tab==8 and g.trip.panel==0,"status tab")
  await tap(desk,662,32)
  expect(g.tab==4,"driving tab")
  await tap(desk,155,31)
  expect(g.tab==6,"radio tab")
  await tap(desk,704,639)
  expect(g.tab==13 and c.topic==2,"contextual guide")
  await tap(desk,862,639)
  expect(not desk.visible and g.s.inv==inv,"return to road")
  b.row().post=1
  b.delivery.inspect(0)
  b.delivery.begin()
  await paint()
  await tap(w,814,390)
  expect(b.delivery.active() and not b.delivery.data().hold,"courier departure")
  await tap(w,740,243)
  expect(b.delivery.data().lane==0,"switch lane")
  await tap(w,856,430)
  expect(b.delivery.controls and g.road_hits.size()==1,"guide captures input")
  await tap(w,667,383)
  expect(b.delivery.data().lane==0,"guide blocks lane change")
  await tap(w,632,343)
  expect(not b.delivery.controls,"close controls")
  print("INPUT_SIZE ",screen," ",w.size," ",desk.size)
 print("SCALE_INPUT ",checked," failed ",failed)
 if not failed:print("SCALE_INPUT_OK")
 g.get_tree().quit(0 if not failed else 1)

func guide_gallery():
 g.s={}
 g.start(0)
 await frame("guide_start")
 for i in 1800:
  if g.s.event=="箱":break
  g._process(1.0/30)
 await frame("guide_box")
 press(KEY_E)
 for i in 115:g._process(1.0/30)
 await frame("guide_upgrade")
 press(KEY_U)
 press(KEY_1)
 for i in 1350:
  if b.guide_slow():break
  g._process(1.0/30)
 await frame("guide_counter")
 press(KEY_E)
 for i in 310:
  g._process(1.0/30)
  if b.film.active():press(KEY_E)
  if b.film.seen(0) and b.coach.showing==b.coach.MAP:break
 for i in 30:g._process(1.0/30)
 await frame("guide_r")
 press(KEY_R)
 expect(g.desk.visible and g.tab==9,"R opens map")
 await frame("guide_map",true)
 press(KEY_ESCAPE)
 for i in 90:g._process(1.0/30)
 await frame("guide_q")
 press(KEY_Q)
 expect(g.desk.visible and g.tab==10,"Q opens journal")
 await frame("guide_task",true)
 press(KEY_F1)
 for i in b.coach.TOPICS.size():
  b.coach.choose(i)
  await frame("manual%d"%i,true)
 press(KEY_ESCAPE)
 for i in 1250:
  if g.s.event=="站":break
  g._process(1.0/30)
 await frame("guide_stop")
 press(KEY_E)
 for i in 75:g._process(1.0/30)
 expect(b.coach.showing==b.coach.HOME,"home hint after recruitment")
 await frame("guide_f")
 press(KEY_F)
 press(KEY_ESCAPE)
 for i in 85:g._process(1.0/30)
 await frame("guide_p")
 setup(0)
 b.open_log()
 for i in 5:
  b.journal.choose(i)
  await frame("task%d"%i,true)
 g.go90(8)
 g.s.hp=35
 g.s.journey.sick=1
 g.s.journey.food=13
 await frame("care",true)
 g.trip.switch(2)
 await frame("report",true)
 g.go90(6)
 var r=g.s.radio90
 for i in 8:
  if i>0:
   if i==4:g.radio.act("relay")
   elif i==6:g.radio.act("share")
   else:
    r.at=g.s.clock
    g.radio.tick(0.0)
  if i==7 and r.phase==6:
   r.at=g.s.clock
   g.radio.tick(0.0)
  expect(r.phase==i,"radio phase "+str(i))
  await frame("channel%d"%i,true)
  if i==1:g.east.flash_lamps()
  if i==2:g.radio.act("trade")
  if i==3:
   g.radio.act("commit")
   await frame("promised",true)
 g.radio.act("water")
 expect(r.water>0 and r.phase==6,"paid filter request")
 await frame("filter",true)
 g.desk.hide()
 setup(0)
 b.row().post=0
 b.row().signal=0
 b.row().shops=0
 b.row().dens=0
 b.row().perfect=1
 b.row().km=2.34
 b.open_map()
 await frame("guide_post",true)
 b.row().wins=1
 b.row().post=1
 b.open_map()
 await frame("guide_claim",true)
 b.journal.claim(0)
 b.open_map()
 expect(b.world and b.chart==1,"look east after first letter")
 await frame("guide_east",true)
 g.desk.hide()
 for kind in [1,2,3,4,5,6]:
  setup(0)
  b.row().tracks=b.hunt.need()
  if kind==1:g.east.enter(0)
  else:b.depart(kind)
  advance(2.95 if kind==4 else 1.18)
  await frame("rolling%da"%kind)
  advance(0.40)
  await frame("rolling%db"%kind)
  if kind==3:
   b.data().charge=4
   await frame("guide_volley")
   press(KEY_D)
   await frame("volley_hit")
   press(KEY_2)
   await frame("guide_target")
 for stage in [0,2]:
  setup(0 if stage==0 else 5)
  for j in stage:b.row().freight[j]=2
  var d=b.delivery
  d.inspect(stage)
  b.depart(7)
  await frame("run_brief%d"%stage)
  press(KEY_ENTER)
  var h=d.data()
  if stage==0:
   advance(3.65)
   await frame("run_first")
   press(KEY_F1)
   await frame("run_controls")
   press(KEY_F1)
   press(KEY_W)
   advance(h.rows[1][0]-g.s.age-0.54)
   await frame("run_warning")
   advance(0.36)
   press(KEY_E)
   advance(0.31)
   await frame("run_bonus")
   for i in 1020:
    if not d.active():break
    g.tick(0.05)
   await frame("run_fail")
  else:
   for i in 1600:
    if not d.active():break
    if h.next>=14 and h.rows[h.next][0]-g.s.age<0.54:break
    if h.next<h.rows.size() and h.rows[h.next][0]-g.s.age<0.55:
     var row=h.rows[h.next]
     for lane in 3:
      if row[lane+1]>=3:d.choose_lane(lane)
    advance(1.0/30.0)
   await frame("run_late")
 if not failed:print("GUIDE_GALLERY_OK")
 g.get_tree().quit(0 if not failed else 1)

func render(game):
 g=game
 b=g.book
 seed(510731)
 g.set_process(false)
 if "--scale-gallery" in OS.get_cmdline_user_args():
  if DisplayServer.get_name()=="headless":
   push_error("Scale tests require a rendering window")
   g.get_tree().quit(1)
   return
  await check_windows()
  return
 if "--guide-gallery" in OS.get_cmdline_user_args():
  await guide_gallery()
  return
 g.s={}
 await frame("start")
 g.start(0)
 await frame("road")
 g.cockpit.preview_pointer=Vector2(760,24)
 await frame("hover")
 g.cockpit.preview_pointer=Vector2(-1,-1)
 b.open_log()
 await frame("opening_log",true)
 b.open_map()
 await frame("opening_map",true)
 g.desk.hide()
 advance(9)
 await frame("box")
 g.east.manual_take()
 await frame("pickup")
 g.east.level_up()
 await frame("tune")
 g.east.fit(0)
 for i in 960:
  if g.s.event=="雾犬":break
  advance(1.0/30.0)
 advance(1.04)
 await frame("first")
 for i in 180:
  if b.guide_slow() or g.s.event!="雾犬":break
  advance(1.0/30.0)
 if b.guide_slow():
  await frame("counter")
  g.east.counter()
  advance(0.15)
  await frame("countered")
 else:push_error("First counter window missing")
 advance(28,true)
 await frame("service")
 if g.s.event=="站":g.service()
 g.page(7)
 await frame("home",true)
 g.desk.hide()
 advance(4.0)
 await frame("story")
 for id in [0,1,2,4,7,10,13,16,17]:
  setup(id/3,mini(10,4+id/3))
  b.row().visits=1
  if id%3==2:b.row().wins=1
  b.film.show(id)
  g.menu_clock+=2
  await frame("beat%d"%id)
  if id==1:
   b.film.respond(0)
   g.menu_clock+=1
   await frame("response")
  b.film.close()
 setup(0)
 b.open_log()
 b.film.album()
 await frame("album",true)
 g.desk.hide()
 for ev in ["军火商","阿遥","入口","箱","岔路"]:
  setup(0)
  g.s.event=ev
  g.s.left=295
  await frame(["trader","friend","entry","trunk","fork"][["军火商","阿遥","入口","箱","岔路"].find(ev)])
 for a in [2,4,5]:
  setup(a,a+4)
  g.s.event="入口"
  await frame("entry"+str(a))
 setup(0)
 g.s.event="入口"
 g.east.enter(0)
 advance(3.0)
 await frame("school")
 advance(42.0,true)
 g.dying=0
 g.animate(0.25)
 g.menu_clock+=2.4
 await frame("schoolwin")
 b.spoils.quick()
 await frame("schoolfit")
 setup(2,6)
 for k in 6:
  for ix in [1,2]:
   g.award(k,3)
   g.s.gear.back().model=ix
 for i in 5:g.award(2,0)
 g.s.inv[7]=15362
 g.s.inv[8]=1321
 g.s.inv[12]=2153
 g.s.inv[6]=43521
 g.page(0)
 g.bag_filter(0)
 await frame("baglarge",true)
 b.spoils.confirm_sale()
 await frame("bagask",true)
 b.spoils.confirm_sale()
 await frame("bagdone",true)
 g.desk.hide()
 g.award(1,4,false,true)
 g.recent_loot.model=2
 g.menu_clock+=0.6
 await frame("roadgift")
 g.inspect_drop()
 await frame("roadcompare",true)
 var piece=g.gear_idx[g.current_uid]
 piece.mods={"攻速":11,"暴击":5,"闪避":2,"减伤":3}
 for j in 5:
  g.award(1,3)
  g.s.gear.back().mods={"攻速":13,"伤害":11+j,"节能":6+j}
  g.s.gear.back().model=j%3
 b.caliper.open(piece.id)
 b.caliper.select("暴击")
 await frame("calibrate",true)
 b.caliper.donors()
 await frame("swapstat",true)
 b.caliper.commit()
 await frame("transfer",true)
 b.caliper.commit()
 await frame("result",true)
 b.caliper.back()
 g.desk.hide()
 setup(0)
 b.open_log()
 await frame("log",true)
 b.journal.choose(3)
 await frame("escortlog",true)
 b.view.notes_toggle()
 await frame("letters",true)
 b.open_map(4)
 await frame("map",true)
 b.pick(2)
 await frame("farm",true)
 b.pick(0)
 await frame("danger",true)
 b.set_world(true)
 b.inspect(2)
 await frame("world",true)
 g.page(11)
 await frame("rack",true)
 for i in [0,1,2,3,4,5,6,7,8,12]:
  g.page(i)
  await frame("tab%d"%i,true)
 g.desk.hide()
 for i in 6:
  setup(i,mini(10,i+4))
  b.row().tracks=b.hunt.need()
  b.hunt.select(i)
  b.open_map(6)
  await frame("huntmap%d"%i,true)
  g.desk.hide()
  b.depart(6)
  advance(2.55)
  await frame("hunt%d"%i)
  if b.battle.active():
   for f in b.battle.group():b.battle.hurt(f,99999,false)
   advance(0.1)
   g.menu_clock+=1.5
   g.animate(0.6)
   await frame("huntreport%d"%i)
  setup(i,mini(10,i+4))
  b.depart(5)
  advance(2.15)
  await frame("convoy%d"%i)
 for k in [2,3,5]:
  setup(0)
  b.depart(k)
  advance(2.25)
  await frame("action%d"%k)
  if b.battle.active():
   b.battle.retreat()
   g.menu_clock+=1.0
   g.animate(0.5)
   await frame("fail%d"%k)
 for i in 6:
  setup(i,mini(10,i+4))
  b.open_map(4)
  await frame("local%d"%i,true)
  g.desk.hide()
  b.depart(4)
  advance(4.9)
  var king=b.battle.first()
  if king.is_empty():continue
  king.hp=king.max*0.56
  advance(1.45)
  king.at=0.58
  g.s.attack=0.58
  if not i:b.battle.state().link=2.6
  g.s.east98.cool=0.0
  await frame("guard%d"%i)
  var h=b.battle.state()
  b.battle.siege.begin(king)
  b.data().charge=4
  king.at=2.1
  advance(0.66)
  await frame("special%d"%i)
  if not i:
   b.battle.burst()
   advance(0.2)
   await frame("volley")
   g.mini=true
   await frame("compact")
   g.mini=false
   king.at=0.45
   g.s.east98.cool=0.0
   b.battle.parry()
   advance(0.15)
   await frame("snap")
   king.hp=king.max*0.22
   advance(3.8)
   await frame("rush")
   b.battle.finish(true)
   g.menu_clock+=1.88
   g.cx=345
   await frame("bus")
   g.menu_clock+=3.0
   await frame("receipt")
   b.dismiss(99)
   advance(1.4)
   await frame("chapter2")
 setup(0,3)
 b.row().herd=4
 b.data().risk=3
 b.battle.begin(0)
 advance(2.75)
 await frame("swarm")
 setup(0)
 b.row().signal=0
 b.row().km=2.75
 b.row().shops=0
 b.row().dens=0
 b.row().perfect=0
 b.data().parts=[1,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
 b.data().slots=[0,-1,-1]
 b.open_rack(0)
 await frame("rackfresh",true)
 setup(1)
 g.s.hp=0
 g.s.dead=true
 g.post_run=true
 g.s.cause="车辆损毁"
 await frame("tow")
 setup(0)
 b.row().signal=106
 b.row().tracks=b.hunt.need()
 g.s.radio90.phase=0
 g.recent_loot={}
 b.said=[]
 await frame("tracking")
 g.cockpit.preview_pointer=Vector2(140,88)
 await frame("trackingtip")
 g.cockpit.preview_pointer=Vector2(1068,368)
 await frame("exptip")
 g.cockpit.preview_pointer=Vector2(1145,364)
 await frame("bountytip")
 g.cockpit.preview_pointer=Vector2(-1,-1)
 b.journal.pin(2)
 await frame("pinned")
 g.profiles.open()
 await frame("records",true)
 g.profiles.edit()
 await frame("editor",true)
 g.profiles.set_value(0,1)
 g.profiles.set_category(3)
 await frame("outfit",true)
 g.profiles.close()
 g.desk.hide()
 g.go90(4)
 g.set_pilot(2)
 await frame("dashboard",true)
 g.toggle_policy94()
 await frame("policy",true)
 g.desk.hide()
 for area in [0,2,4,5]:
  setup(area,mini(10,area+4))
  b.data().cinema=false
  g.desk.hide()
  b.decoy.summon()
  if not b.decoy.active():
   push_error("horn failed")
   return
  var h=b.battle.state()
  for w in 5:
   advance(1.66)
   if w in [0,1,4]:await frame("horn"+str(area)+"w"+str(w))
   if w==1:
    b.decoy.trigger()
    g.t+=0.135
    await frame("ignite"+str(area))
   if not b.decoy.active():break
   for foe in h.foes:
    if foe.hp>0:b.battle.hurt(foe,100000,false)
   advance(0.11)
  g.menu_clock+=1.45
  g.drops.clear()
  g.fx.clear()
  g.t+=1.45
  await frame("people"+str(area))
 for a in 6:
  setup(a,min(10,4+a))
  if a==1:
   if g.s.eq[2]:g.wear(g.s.slots[2])
   g.s.inv[12]=7
   g.s.inv[6]=6
  if a==3:g.s.inv[7]=0
  if a==4:g.s.inv[7]=14730
  g.s.hp*=0.65
  b.prep.open(36 if a<4 else -1)
  await frame("prep"+str(a),true)
  g.desk.hide()
 setup(0,4)
 b.depart(4)
 advance(6.2)
 b.battle.finish(false,"装甲被击穿")
 await frame("repairs")
 await express_road()
 setup(5,10)
 for j in 6:
  var z=b.data().zones[j]
  z.wins=1
  z.bits|=4096 if j%2 else 8192
  z.claims[3]=true
  z.rescued=true
  z.escort=1
  z.freight=[3,1,2]
 b.film.coast()
 g.menu_clock+=0.5
 await frame("coast")
 for i in 6:
  b.film.flip(i)
  g.menu_clock+=0.5
  await frame("coast"+str(i))
 b.film.close()
 b.open_log()
 b.film.album()
 await frame("lastalbum",true)
 b.open_map()
 b.set_world(true)
 await frame("lastworld",true)
 print("GALLERY10_OK")
 g.get_tree().quit(0)


func express_road():
 var d=b.delivery
 for area in [0,3,5]:
  setup(area,mini(10,area+3))
  b.open_map(7)
  var s=g.s
  var stage=[0,0,1,1,2,2][area]
  for i in stage:b.row().freight[i]=2
  d.inspect(stage)
  await frame("deliverymap"+str(area),true)
  d.begin()
  if not d.active():
   push_error("did not enter shipping")
   return
  await frame("call"+str(area))
  d.launch()
  var h=d.data()
  var next=0
  var done=false
  for j in 3600:
   if not d.active():break
   if h.next<h.rows.size():
    var row=h.rows[h.next]
    var eta=row[0]-s.age
    if eta<0.65:
     for lane in 3:
      if row[lane+1]>=3:d.choose_lane(lane)
    if h.next==2 and not done and eta<1.0:
     done=true
     await frame("race"+str(area))
    if h.next==4 and eta<1.25 and next==0:
     next=1
     d.pulse()
     await frame("burst"+str(area))
   g.animate(1.0/30.0)
   g.menu_clock+=1.0/30.0
   g.tick(1.0/30.0)
  g.animate(0.4)
  await frame("finish"+str(area))
  if s.event!="回执" or not b.data().receipt.won:push_error("lost express")
