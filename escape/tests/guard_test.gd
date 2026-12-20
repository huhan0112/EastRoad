extends SceneTree
## Integration tests. Fixed inventories/arrival permit boundary testing. Full
## waves below are played with the original clock, shots, key and mouse events.
const Game=preload("res://escape/main.gd")
const Inv=preload("res://escape/inventory.gd")
const Guard=preload("res://escape/guard/control.gd")
const Sites=preload("res://escape/sites.gd")
const Layout=preload("res://escape/clinic/layout.gd")
const Space=preload("res://escape/clinic/spatial.gd")
const Sight=preload("res://escape/clinic/sight.gd")
var app
var checks:=0
var failures:=0
var r:Dictionary
var b:Dictionary
var g:Dictionary
var action_log:Array=[]
var results:Array=[]
var dt:=1.0/30.0

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<24:push_error("GUARD "+msg)

func _initialize()->void:call_deferred("run")
func run()->void:
	if not OS.has_feature("editor") or "--road-test" not in OS.get_cmdline_user_args():quit(2);return
	app=Game.new()
	root.add_child(app)
	app.set_process(false)
	app.p=app.ledger.create(1,812)
	if app.p.is_empty():
		push_error(app.ledger.error)
		quit(2)
		return
	app.p.draft="守门测试"
	app.p.cycle=1
	app.p.stats.chase_clear=true
	app.p.appearance=app.actors.random_look(app.cosmetic)
	app.p.offers[0]=[0,1,2]
	app.p.selected=0
	for item in get_method_list():
		if str(item.name).begins_with("test_") and (not "--only" in OS.get_cmdline_user_args() or item.name in OS.get_cmdline_user_args()):
			print("TEST ",item.name)
			if call(item.name)!=true:check(false,"aborted "+item.name)
	app.queue_free()
	await process_frame
	print("GUARD checks=%d failures=%d"%[checks,failures])
	quit(1 if failures or checks==0 else 0)

func key(code:int,on:bool=true)->void:
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=on
	app._input(ev)

func press(code:int)->void:
	key(code)
	key(code,false)

func mouse(button:int,on:=true)->void:
	var ev:=InputEventMouseButton.new()
	ev.position=app.mouse
	ev.button_index=button
	ev.pressed=on
	app._input(ev)

func click(id:String)->void:
	app.game_pointer("ward_"+id,"press")
	app.game_pointer("ward_"+id,"release")

func bind_state()->void:
	r=app.r
	b=r.clinic
	g=r.guard

func fresh(value:int=39120,upgraded:bool=false)->void:
	app.test_seed=value
	app.p.run=app.make_run()
	app._go_game()
	bind_state()
	r.site="clinic"
	r.mode="foot"
	r.speed=0.0
	r.world.node="clinic"
	r.world.edge=[]
	r.world.offset=0.0
	r.foot=Sites.offset("clinic","west")
	app.begin_clinic("west")
	b.pos=Guard.LIN-Vector2(64,0)
	if upgraded:Inv.weapon(r).mods=["强弦","快机"]
	check(Guard.here(r) and app.equipped(),"arrival with bow")

func tick(seconds:float)->void:
	var remaining:=seconds
	while remaining>0.00001 and app.is_game and not app.protect_file:
		var delta:=minf(dt,remaining)
		app.clock+=delta
		app.game_tick(delta)
		remaining-=delta

func reload_profile()->void:
	check(app.save_now(),"save")
	app.p=app.ledger.read(1)
	app._go_game()
	bind_state()

func start(build:bool=true)->void:
	press(KEY_E)
	check(g.phase=="offer" and app.layer=="guard" and not app.paused,"live offer")
	press(KEY_ENTER)
	check(g.phase=="prep" and g.scrap==6,"six scrap")
	if build:click("auto")
	click("go")
	check(g.phase=="wave" and app.layer=="" and g.loaded==1 and not app.paused,"first wave")

func test_live() -> bool:
	fresh()
	start()
	tick(1.98)
	check(g.spawned==0,"warning")
	tick(4.0)
	check(g.spawned==6 and g.enemies.size()>0 and g.queue.size()==12,"live batch")
	return true


func target()->Dictionary:
	var nearest:Dictionary={}
	var best:=INF
	var nav:Space=app.clinic._geometry(b.levels[0])
	for m in g.enemies+b.levels[0].mobs:
		if m.hp<=0 or m.get("entry",0)>0:continue
		var dist:float=m.pos.distance_to(b.pos)
		if not Space.clear(b.pos,m.pos,nav.solids):continue
		if dist>410:continue
		var weight:=dist
		if m.get("role","dog")=="dog" and dist<244:weight-=170
		if m.get("role","dog")=="brute" and dist<204:weight-=85
		if weight<best:
			best=weight
			nearest=m
	return nearest

func pilot(force_choice:bool=true) -> void:
	if not app.is_game:return
	if g.phase=="choice":
		if force_choice:
			var index:=0
			for k in ["pierce","fork","shard","fast","fire","duty"]:
				if k in g.draft:
					index=g.draft.find(k)
					break
			for j in index:press(KEY_RIGHT)
			press(KEY_ENTER)
		return
	if g.phase!="wave":
		mouse(MOUSE_BUTTON_LEFT,false)
		return
	var aim:=target()
	if not aim.is_empty() and app.layer=="":
		app.mouse=app.hero_pos()+aim.pos-b.pos
		if not "steady" in app.held:mouse(MOUSE_BUTTON_RIGHT)
		if not "fire" in app.held:mouse(MOUSE_BUTTON_LEFT)
	else:
		mouse(MOUSE_BUTTON_LEFT,false)
		if app.arrow_loaded()==0 and r.reload<=0:press(KEY_R)
		app.mouse=app.hero_pos()+Vector2(-90,-180)

func simulate(extra:bool,save_cards:bool=false,stop_at:int=0) -> String:
	var last_phase:=""
	var start_time:float=r.time
	var frame:=0
	var shot_count:int=r.shot_count
	var warn:=false
	var peak:=0
	var stall:=0
	var last_progress:float=r.time
	var last_num:=0
	var result:=""
	while app.is_game and frame<8100 and not app.protect_file:
		frame+=1
		if g.phase!=last_phase:
			last_phase=g.phase
			print("PHASE ",last_phase," w",g.wave," t=",snappedf(r.time-start_time,0.01)," count=",g.killed," hero=",r.hp," core=",g.core," aide=",g.medic," cards=",g.draft)
			if g.phase=="choice":
				var draft:Array=g.draft.duplicate()
				var count:int=r.shot_count
				var before:float=r.time
				tick(0.5)
				check(before==r.time and r.shot_count==count and g.draft.size()==3,"choice freeze")
				if save_cards:
					reload_profile()
					check(g.draft==draft and app.layer=="guard","choice resume")
			if g.phase=="settle" and app.layer=="guard":
				if extra:
					press(KEY_RIGHT)
					press(KEY_ENTER)
					check(g.wave==4 and g.base and Guard.supply(r),"opt-in")
					continue
				press(KEY_ENTER)
				result=g.outcome
				break
		if g.phase=="settle" and app.layer=="guard":
			click("extra" if extra else "end")
			continue
		if g.phase=="done":
			result=g.outcome
			break
		if stop_at>0 and g.wave==stop_at and g.time>2.7 and g.phase=="wave":
			result="stop"
			break
		if g.killed+g.spawned+g.sent!=last_num:
			last_num=g.killed+g.spawned+g.sent
			last_progress=r.time
		if r.time-last_progress>21 and not warn:
			print("STALL ",g.wave," ",g.time," at ",b.pos," ",g.enemies.slice(0,2))
			warn=true
			stall+=1
		peak=maxi(peak,g.enemies.size())
		if g.phase=="wave" and (g.killed+g.enemies.size()!=g.spawned or g.spawned+g.queue.size()!=[18,42,71,98][g.wave-1]):
			check(false,"spawn conservation at frame %d"%frame)
			break
		pilot()
		tick(dt)
	if not app.is_game:result="death"
	var record:Dictionary={"seed":r.seed,"result":result,"duration":r.time-start_time,"peak":peak,"shots":r.shot_count-shot_count,"miss":g.miss,"hp":r.hp,
		"core":g.core,"min":g.minimum,"spawned":g.spawned,"down":g.lost,"sent":g.sent,"kills":g.killed,
		"by":g.by,"damage_by":g.damage_by,"received":g.received,"choices":g.choices,"history":g.history,
		"respawns":g.respawns,"stall":stall,"rewards":g.collected,"box":g.box}
	results.append(record)
	print("BATTLE ",JSON.stringify(record))
	return result

func test_bare_full() -> bool:
	fresh(2870)
	start()
	var arrows:int=app.reserve()+Inv.weapon(r).loaded
	check(simulate(false,true)=="完成","bare full")
	check(g.killed==71 and g.by.self>20 and g.sent==3 and g.levels==4,"base counts")
	check(g.history.size()==3 and g.peak<=26 and g.base and not g.bonus,"wave history")
	check(r.hp>0 and Inv.weapon(r).loaded+app.reserve()==arrows and not Guard.supply(r),"private arrows")
	return true

func test_upgraded_extra() -> bool:
	fresh(7838,true)
	start()
	check(simulate(true)=="加守成功","upgraded full")
	check(g.killed==98 and g.by.self>20 and g.sent==3 and g.levels==4,"extra counts")
	check(g.history.size()==4 and g.peak<=26 and g.base and g.bonus,"extra clear")
	return true



func test_old_and_refusal()->bool:
	fresh()
	r.boxes.clinic_1_desk.spent=0.65
	r.boxes.clinic_1_fridge.items=[]
	r.npc.status="active"
	r.erase("guard")
	reload_profile()
	check(g.phase=="ready" and app.room_prompt().id=="talk","old save eligible")
	check(r.boxes.clinic_1_fridge.items.is_empty() and is_equal_approx(r.boxes.clinic_1_desk.spent,0.65),"no replenishment")
	r.first=true
	r.step="drawer"
	check(app.room_prompt().get("id","")!="talk","teaching precedence")
	app.fact("floor_one")
	var dog:Dictionary=b.levels[0].mobs[1]
	var pos:Vector2=dog.pos
	dog.pos=Guard.LIN+Vector2(46,0)
	press(KEY_E)
	check(app.layer=="" and g.phase=="ready","no negotiation in melee")
	dog.pos=pos
	var t:float=r.time
	press(KEY_E)
	tick(0.4)
	check(r.time>t+0.39 and app.layer=="guard","offer clock")
	click("later")
	bind_state()
	check(app.layer=="" and g.phase=="ready" and g.visit=="later","prepare and revisit")
	press(KEY_E)
	click("refuse")
	bind_state()
	check(app.layer=="" and app.room_prompt().get("id","")!="talk" and r.npc.status=="active","refusal keeps other quest")
	b.pos=Layout.WEST+Vector2(40,0)
	press(KEY_E)
	check(not app.inside() and absf(app.cooldown("clinic")-90.0)<0.01,"ordinary exit")
	r.cooldown=0
	r.lockouts.clear()
	app.begin_clinic("west")
	bind_state()
	b.pos=Guard.LIN-Vector2(62,0)
	check(app.room_prompt().id=="talk","refusal expires next visit")
	return true

func test_prep()->bool:
	fresh()
	check(Inv.give(r,[Inv.make(r,"scrap",2)])=="","private scrap")
	press(KEY_E)
	click("accept")
	click("invest")
	click("back")
	check(g.scrap==6 and g.reserved==0 and app.count("scrap")==2,"investment canceled")
	for i in 3:
		click("invest")
		click("invest_yes")
	check(g.scrap==8 and g.reserved==2 and app.count("scrap")==2,"two reserved only")
	click("place_wire")
	click("build_spike")
	check(g.scrap==5 and g.fixed.wire.hp==12,"spikes")
	click("remove")
	check(g.scrap==8 and not g.fixed.has("wire"),"undo at full cost")
	click("cancel")
	bind_state()
	check(g.phase=="ready" and g.scrap==6 and app.count("scrap")==2,"free cancel")
	press(KEY_E)
	click("accept")
	click("invest")
	click("invest_yes")
	click("place_left")
	click("build_block")
	click("place_west")
	click("build_bow")
	check(g.fixed.size()==3 and g.scrap==1,"alternate setup")
	click("place_duty")
	click("remove")
	check("duty" in g.fixed,"non-tradable duty bow")
	tick(30.1)
	check(g.phase=="prep" and not Guard.supply(r),"no time launch")
	click("go")
	check(g.phase=="wave" and app.count("scrap")==1 and g.spent==1,"charge on launch")
	var gate:Dictionary=Guard.door(b.levels[0],"ward")
	check(not gate.open and g.sealed,"reinforced ward")
	tick(6)
	check(Guard.door(b.levels[0],"store_w").broken and not Guard.door(b.levels[0],"store_e").broken,"A only")
	var packed:Array=g.queue.duplicate(true)
	var mob:Array=g.enemies.duplicate(true)
	var time:float=g.time
	reload_profile()
	check(packed==g.queue and mob==g.enemies and time==g.time and g.fixed.size()==3,"restore queues, monsters, facilities")
	return true

func test_arrows()->bool:
	fresh()
	var first:Dictionary=Inv.weapon(r)
	first.loaded=1
	first.practice=true
	r.practice=3
	var other:=Inv.make(r,"bow")
	other.loaded=0
	check(Inv.give(r,[other])=="" and Inv.equip(r,other.id)=="","second bow")
	r.slot=0
	var spare:int=app.count("bolt")
	var mass:float=Inv.burden(r,false)
	start()
	app.mouse=app.hero_pos()+Vector2(-66,-182)
	mouse(MOUSE_BUTTON_LEFT)
	mouse(MOUSE_BUTTON_LEFT,false)
	tick(2)
	check(r.shot_count==1 and g.loaded==1 and first.loaded and first.practice,"one click one shot")
	mouse(MOUSE_BUTTON_LEFT)
	tick(2.93)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(r.shot_count==4 and r.reload>0,"sustained manual volley")
	mouse(MOUSE_BUTTON_WHEEL_DOWN)
	check(r.slot==1 and app.arrow_loaded()==0 and r.reload==0 and other.loaded==0,"switch clears temporary slot")
	press(KEY_R)
	tick(.5)
	mouse(MOUSE_BUTTON_WHEEL_DOWN)
	check(not app.equipped() and app.arrow_reserve_text()!="∞" and r.reload==0,"unarmed")
	mouse(MOUSE_BUTTON_WHEEL_DOWN)
	check(r.slot==0 and app.arrow_loaded()==0 and first.loaded==1,"no second first shot")
	press(KEY_R)
	tick(.31)
	var remaining:float=r.reload
	reload_profile()
	check(is_equal_approx(remaining,r.reload) and g.loaded==0 and g.bow_id==first.id,"reload restored")
	first=Inv.weapon(r)
	press(KEY_TAB)
	var t:float=r.time
	tick(.52)
	check(r.time>t+.51 and app.layer=="floor" and r.reload>0,"map clock")
	press(KEY_TAB)
	press(KEY_B)
	tick(.51)
	press(KEY_B)
	check(app.layer=="" and not "fire" in app.held,"bag release")
	tick(.4)
	b.pos=Layout.WEST+Vector2(44,0)
	mouse(MOUSE_BUTTON_LEFT)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(r.reload>1.1,"reload before retreat")
	key(KEY_E)
	tick(1.03)
	key(KEY_E,false)
	check(not app.inside() and not Guard.supply(r) and r.reload==0 and g.loaded==0,"retreat mid reload")
	check(first.loaded==1 and first.practice and r.practice==3 and r.equip[1].loaded==0 and app.count("bolt")==spare,"private conservation")
	check(is_equal_approx(mass,Inv.burden(r,false)),"unchanged mass")
	fresh(4111)
	r.bag.clear()
	Inv.weapon(r).loaded=0
	start()
	press(KEY_R)
	check(g.loaded==1 and r.reload==0 and app.reserve()==0,"zero private ammunition")
	app.mouse=app.hero_pos()+Vector2(0,-164)
	mouse(MOUSE_BUTTON_LEFT)
	tick(1.48)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(r.shot_count==2 and not Inv.weapon(r).loaded and app.reserve()==0,"zero arrow automatic draw")
	return true

func test_aid_and_hold()->bool:
	fresh(8391)
	start()
	Guard.hurt_lin(app,g,40)
	check(g.medic==0 and g.down==20 and app.room_prompt().id=="aid","downed worker")
	key(KEY_E)
	tick(.81)
	key(KEY_E,false)
	check(g.duration==0 and not g.rescued,"release cancels")
	key(KEY_E)
	tick(.64)
	app.damage(8,"测试挥击")
	tick(.2)
	check(g.duration==0 and g.hold=="" and not g.rescued,"hurt interrupts")
	var remaining:float=g.down
	reload_profile()
	check(g.down==remaining and Guard.supply(r),"downstate restored")
	key(KEY_E)
	tick(2.06)
	key(KEY_E,false)
	check(g.rescued and g.down==0 and g.medic==15,"rescued after full hold")
	Guard.hurt_lin(app,g,15)
	check(g.lost and g.down==0 and Guard.supply(r),"second down fatal to aide only")
	b.pos=Layout.WEST+Vector2(44,0)
	key(KEY_E)
	tick(.42)
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	tick(.62)
	check(app.inside() and g.duration==0,"focus cancels")
	key(KEY_E)
	tick(.27)
	key(KEY_D)
	tick(.9)
	key(KEY_D,false)
	key(KEY_E,false)
	check(app.inside() and g.duration==0,"walking out cancels")
	b.pos=Layout.SIDE-Vector2(44,0)
	key(KEY_E)
	tick(.49)
	key(KEY_E,false)
	key(KEY_E)
	tick(.58)
	check(app.inside(),"no carryover on re-press")
	tick(.5)
	key(KEY_E,false)
	check(r.mode=="foot" and g.phase=="done" and not g.base and g.outcome=="主动撤退","side door")
	check(not g.enemies.is_empty(),"residual enemies remain")
	return true

func test_cards_and_attacks()->bool:
	fresh(9532)
	start()
	var orig:float=Inv.reload_time(r)
	var pool:Dictionary={}
	for i in 160:
		var attempt:Dictionary=g.duplicate(true)
		attempt.seed=i
		attempt.core=115.0
		Guard.deal(attempt)
		var unique:Dictionary={}
		for id in attempt.draft:
			pool[id]=true
			unique[id]=true
		check(unique.size()==3 and unique.keys().any(func(k):return k in ["fork","pierce","fire","shard"]),"first card offer")
	check(pool.size()==8,"all eight cards reachable")
	for i in 30:
		var limited:Dictionary=g.duplicate(true)
		limited.seed=i
		limited.fixed.clear()
		limited.cards={"pierce":2}
		Guard.deal(limited)
		check(not limited.draft.any(func(k):return k in ["pierce","duty","cable","brace"]),"eligibility")
	g.phase="choice"
	g.core=108.0
	g.draft=["brace","fork","duty"]
	Guard.choose(g,0)
	Guard.hurt_structure(app,g,"core",10)
	check(g.core==123 and not g.shield,"brace once")
	g.cards.fast=2
	check(is_equal_approx(app.load_time(),orig*.85*.85),"fast multiplies")
	tick(5)
	var issue:Dictionary=g.enemies[0] if not g.enemies.is_empty() else {}
	check(not issue.is_empty(),"target present")
	if issue.is_empty():return false
	g.cards={"pierce":2,"fork":2,"shard":1,"fire":2}
	g.combo=2
	g.enemies=[]
	for dog in b.levels[0].mobs:dog.pos=dog.home
	b.pos=Vector2(768,480)
	for i in 4:
		var m:Dictionary=issue.duplicate(true)
		m.id="fixture%d"%i
		m.pos=Vector2(768-i*43-40,480)
		m.face=Vector2.UP
		m.hp=100.0
		m.entry=0.0
		g.enemies.append(m)
	var through:Dictionary=issue.duplicate(true)
	through.pos=Vector2(790,250)
	through.id="behind_wall"
	through.entry=0.0
	g.enemies.append(through)
	var original:float=through.hp
	Guard.shoot(app,Vector2.LEFT,10,1.0)
	print("SALVO ",g.enemies.map(func(x):return x.hp))
	check(g.enemies[0].hp==90 and g.enemies[1].hp==87 and g.enemies[2].hp==94 and g.enemies[3].hp==100,"ordered hits dedup and single splash")
	check(g.fires.size()==1,"one oil field")
	Guard.shoot(app,b.pos.direction_to(through.pos),20,1.5)
	check(through.hp==original,"wall blocks all arrows")
	var m:Dictionary=g.enemies[0]
	var before:int=g.killed
	Guard.strike(app,m,999,"self")
	Guard.strike(app,m,999,"bow")
	check(g.killed==before+1,"single credit")
	through.role="brute"
	through.hp=63.0
	through.wind=1.5
	Guard.strike(app,through,7,"self",true)
	Guard.strike(app,through,7,"self",true)
	check(through.stun>0 and through.wind<=0,"two weak interrupts")
	return true

func test_real_failure()->bool:
	fresh(2323)
	start(false)
	key(KEY_D)
	tick(1.56)
	key(KEY_D,false)
	var count:=0
	while app.is_game and g.phase!="done" and count<4200:
		if g.phase=="choice":press(KEY_ENTER)
		tick(dt)
		count+=1
	print("PASSIVE gate=",g.core," hp=",r.hp," living=",g.enemies.size()," kills=",g.killed," result=",g.outcome)
	check(app.is_game and g.outcome=="病房门失守" and g.core<=0 and not g.base,"cannot win idle with one tower")
	check(not Guard.supply(r) and not g.enemies.is_empty() and app.inside(),"still in danger after failure")
	check(g.queue.is_empty() and g.receipts.is_empty() and Guard.door(b.levels[0],"ward").broken,"failed ward")
	return true

func test_more_and_retreat()->bool:
	fresh(2870,true)
	start()
	check(simulate(true,false,4)=="stop","start extra")
	var paid:int=app.count("gauze")
	b.pos=Layout.WEST+Vector2(40,0)
	key(KEY_E)
	tick(1.05)
	key(KEY_E,false)
	check(not app.inside() and g.outcome=="加守撤退" and g.base and not g.bonus and paid==2,"extra retreat")
	reload_profile()
	check(g.sent==3 and app.count("gauze")==paid and g.receipts.size()==1 and not Guard.supply(r),"paid once")
	return true



func test_partial_claim()->bool:
	fresh(801,true)
	start()
	r.cap=25
	# Individual stacks, no free cells or water in the bag.
	r.bag=[]
	for i in 20:
		var it:=Inv.make(r,"beanie")
		it.x=i%5
		it.y=floori(i/5.0)
		r.bag.append(it)
	check(simulate(false)=="完成","full bag survival")
	check(g.box=={"gauze":2,"water":1} and g.collected.is_empty(),"full bag delivery")
	check(g.receipts.size()==1 and not Guard.award(r,"base"),"single claim")
	reload_profile()
	var before:int=r.item_serial
	b.pos=Guard.DESK-Vector2(36,0)
	press(KEY_E)
	check(r.item_serial==before and g.box.size()==2,"cannot mint new item IDs")
	Inv.drop(r,"bag",r.bag[0].id)
	press(KEY_E)
	check(app.count("gauze")==2 and g.box=={"water":1},"first partial")
	reload_profile()
	Inv.drop(r,"bag",r.bag[0].id)
	press(KEY_E)
	press(KEY_E)
	check(g.box.is_empty() and app.count("gauze")==2 and app.count("water")==1,"second partial no repeat")
	check(app.count("bandage")==0,"independent dressing")
	return true

func test_same_slice_priority()->bool:
	fresh(9820)
	start()
	tick(4.8)
	g.queue=[]
	g.enemies=[]
	g.killed=71
	g.wave=3
	g.sent=3
	g.core=0.0
	g.levels=4
	app.guard.tick(app,dt,{})
	check(g.phase=="done" and not g.base and g.outcome=="病房门失守","core loss precedes clear")
	fresh(9821)
	start()
	g.enemies=[]
	g.queue=[]
	g.killed=71
	g.wave=3
	g.sent=3
	g.levels=4
	g.core=0.0
	r.hp=8.0
	var hi:={}
	Guard.hit_player(hi,8,"挥击")
	Guard.hit_player(hi,22,"重击")
	Guard.hit_player(hi,12,"扑咬")
	app.guard.tick(app,dt,hi)
	check(app.page=="death" and app.p.receipt.cause=="重击" and not g.base and g.outcome=="" and g.loaded==0,"death beats failure, highest contact")
	check(app.ledger.read(1).run.is_empty(),"death durable")
	app.p.selected=0
	app.p.cycle+=1
	fresh(9822)
	check(not g.begun and g.box.is_empty() and g.receipts.is_empty(),"new life no rewards")
	return true

func test_fog_death()->bool:
	fresh(183)
	start()
	r.time=90000.0
	tick(0.05)
	check(app.page=="death" and app.p.receipt.cause=="被黑雾吞噬" and app.p.run.is_empty(),"fog still kills")
	app.p.selected=0
	app.p.cycle+=1
	return true

func test_protected_failure()->bool:
	fresh(9712)
	start()
	g.wave=3
	g.phase="wave"
	g.enemies=[]
	g.queue=[]
	g.killed=71
	g.sent=3
	g.levels=4
	app.guard.tick(app,dt,{})
	check(g.base and g.phase=="settle","award locked before prompt")
	tick(.15)
	check(app.layer=="guard","reward prompt")
	var prev:Dictionary=app.ledger.read(1)
	check(prev.run.guard.base and prev.run.guard.box.size()==2,"box snapshot")
	check(app.ledger.save(1,prev),"write competing revision")
	click("end")
	check(app.protect_file and app.paused,"write failure protection")
	var stored:Dictionary=app.ledger.read(1)
	check(stored.run.guard.collected.is_empty() and stored.run.guard.box.size()==2,"no half write")
	var in_memory:int=app.count("gauze")
	click("end")
	tick(2)
	check(app.count("gauze")==in_memory,"cannot reissue under protection")
	app.protect_file=false
	app.p=stored
	app._go_game()
	bind_state()
	click("end")
	check(app.count("gauze")==2 and g.box.is_empty() and g.receipts.size()==1,"resume protected receipt once")
	return true



func test_natural_death()->bool:
	fresh(2323)
	start(false)
	var count:=0
	while app.is_game and g.phase!="done" and count<4200:
		if g.phase=="choice":press(KEY_ENTER)
		tick(dt)
		count+=1
	print("WARD DEATH ",app.p.receipt.get("cause")," hero=",r.hp," gate=",g.core," enemies=",g.enemies.size())
	check(app.page=="death" and r.hp==0 and app.p.run.is_empty() and not g.base,"native or contract death settles once")
	app.p.selected=0
	app.p.cycle+=1
	return true
