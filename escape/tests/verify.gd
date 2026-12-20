extends Node
## Lightweight in-process acceptance entry. The shell invokes this with --verify11.
const Halls = preload("res://escape/clinic/halls.gd")
const Sites = preload("res://escape/sites.gd")
const Vehicle = preload("res://escape/vehicle.gd")

var checks := 0
var failures := 0

func check(ok:bool, message:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("VERIFY11: "+message)

func exercise_site(app, site:String) -> void:
	var door_offset:float=Sites.offset(site,"west")
	app.r.site=site
	app.r.mode="foot"
	app.r.speed=0.0
	app.r.protected=false
	app.r.world.node=site
	app.r.world.edge=[]
	app.r.world.offset=0.0
	app.r.world.target=""
	app.r.foot=door_offset
	app.r.time=30.0
	app.r.lockouts.erase(site)
	app.r.vehicle.event="none"
	app.begin_clinic("west")
	check(app.r.mode=="inside" and app.r.door=="west","enter from road "+site)
	var b:Dictionary=app.active_floor(site)
	var metadata:Array=app.current_room().boxes(b)
	var first_box:Dictionary={}
	var second_box:Dictionary={}
	for box in metadata:
		if first_box.is_empty() and int(box.floor)==1: first_box=box
		if second_box.is_empty() and int(box.floor)==2: second_box=box
	check(not first_box.is_empty() and not second_box.is_empty(),"floor search metadata "+site)
	if first_box.is_empty() or second_box.is_empty(): return
	b.pos=first_box.pos
	var first_prompt:Dictionary=app.room_prompt()
	check(first_prompt.get("type","")=="box" and first_prompt.get("id","")==first_box.id,"first floor prompt "+site)
	if first_prompt.get("type","")=="box":
		app.begin_search(first_prompt.id)
		app._reveal(999.0)
		check(app.r.boxes[first_prompt.id].done,"first floor search completes "+site)
		app.close_panel()
	b.pos=b.stairs
	var up_prompt:Dictionary=app.room_prompt()
	check(up_prompt.get("type","")=="stairs","stairs prompt "+site)
	var up:Dictionary=app.room_interact()
	check(up.get("floor",0)==2 and b.floor==2,"reach second floor "+site)
	b.pos=second_box.pos
	var second_prompt:Dictionary=app.room_prompt()
	check(second_prompt.get("type","")=="box" and second_prompt.get("id","")==second_box.id,"second floor prompt "+site)
	if second_prompt.get("type","")=="box":
		app.begin_search(second_prompt.id)
		app._reveal(999.0)
		check(app.r.boxes[second_prompt.id].done,"second floor search completes "+site)
		app.close_panel()
	b.transit=0.0
	b.pos=b.stairs
	var down:Dictionary=app.room_interact()
	check(down.get("floor",0)==1 and b.floor==1,"return to first floor "+site)
	b.pos=Halls.L.exit_pos("west")
	var exit_prompt:Dictionary=app.room_prompt()
	check(exit_prompt.get("type","")=="exit" and exit_prompt.get("id","")=="west","original door prompt "+site)
	app.leave_clinic("west")
	check(app.r.mode=="foot" and app.r.lockouts.get(site,0.0)>app.r.time,"site lockout recorded "+site)
	app.r.foot=0.0
	app.r.vehicle.event="alarm"
	app.r.vehicle.alarm=app.r.time+5.0
	var safe:String=Vehicle.tick(app.r,0.0)
	check(app.r.vehicle.event=="safe" and safe.begins_with("赶走了"),"return to vehicle clears alarm "+site)

func run(app) -> void:
	if "--verify11-negative" in OS.get_cmdline_user_args():
		print("VERIFY11_FAIL negative gate")
		get_tree().quit(1)
		return
	app.test_seed=11011
	app.p=app.ledger.create(1)
	check(not app.p.is_empty(),"profile creation")
	if app.p.is_empty():
		print("VERIFY11_FAIL checks=%d failures=%d"%[checks,failures+1])
		get_tree().quit(1)
		return
	app.p.draft="验收旅人"
	app.p.selected=0
	app.p.stats={}
	app.p.appearance=app.actors.random_look(app.cosmetic)
	app.p.cycle=1
	app.p.run=app.make_run()
	check(not app.p.run.is_empty(),"run creation")
	app._go_game()
	check(app.page=="game" and not app.r.is_empty(),"game opened")
	app.r.step="brake"
	app.r.mode="ride"
	app.r.speed=0.0
	check(app._allowed(app.ride_forward_action()),"brake tutorial can resume forward after stopping")
	check(not app.teaching_stop(),"stopped brake tutorial does not freeze the simulation")
	app.r.step="boost"
	check(app._allowed("left") and app._allowed("right"),"A/D remain optional during movement guidance")
	check(not app.teaching_stop(),"movement guidance does not pause the simulation")
	replay_road(app)
	check(app.r.world.nodes.has("east") and app.r.world.nodes.has("depot"),"large buildings are in atlas")
	for site in ["east","depot"]:
		exercise_site(app,site)
		app.r.site=site
		app.r.mode="inside"
		var b:Dictionary=app.active_floor()
		check(b.site==site and b.levels.size()==2,"active room "+site)
		app.current_room().enter(b,"west")
		app.r.visit[site]=true
		app.r.step="explore"
		check(app.room_prompt().is_empty() or app.room_prompt().type in ["exit","stairs","box","door","trap"],"prompt "+site)
		app.r.mode="foot"
		app.r.world.node=site
		app.r.world.target=""
		app.r.foot=0.0
		var art_key:String="station" if site=="east" else "depot"
		var found:=false
		for obj in app._world_objects():
			if obj.size()>2 and obj[2]==art_key: found=true
		check(found,"road art object "+site)
		app.r.mode="inside"
		check(app.current_room().return_seconds(app.active_floor())>=0,"return estimate "+site)
	check(app.u.art.has("station") and app.u.art.has("depot"),"clean building textures loaded")
	print(("VERIFY11_FAIL" if failures else "VERIFY11_OK")+" checks=%d failures=%d"%[checks,failures])
	get_tree().quit(1 if failures>0 else 0)
func replay_road(app) -> void:
	var r:Dictionary=app.r
	var original:=r.duplicate(true)
	r.step="escape"
	r.took_bow=true
	r.facts.first_drop=true
	r.foes.resize(1)
	r.foes[0].hp=1
	r.foes[0].gap=10.0
	var gun:Dictionary=app.Inv.make(r,"bow")
	gun.loaded=1
	r.equip=[gun]
	r.slot=0
	app.mouse=app.foe_pos(r.foes[0])
	app.game_key("right")
	app.fire()
	app.game_tick(0.05)
	check(r.step=="stop_water" and r.kills==1,"last kill while accelerating")
	var saved:=r.duplicate(true)
	app.game_tick(0.4)
	check(r.foes.is_empty() and r.ground.size()==1,"death expires outside hunt, loot preserved")
	r.merge(saved,true)
	r.speed=0.0
	r.water_x=app.east_pos()+0.0259
	app.clear_controls()
	app.game_open()
	check(r.foes.is_empty(),"resume stale death")
	for step in ["stop_water","brake"]:
		r.step=step
		r.took_bow=step=="stop_water"
		var target:String="water_x" if r.took_bow else "wreck_x"
		r[target]=app.east_pos()+0.0259
		r.speed=0.0
		app.game_key("right")
		app.game_tick(0.05)
		check(not app.teaching_stop() and app.goal()[0]!="A","no start/brake loop "+step)
		app.game_tick(2.0)
		check(r.speed>0 and r[target]-app.east_pos()<0.020,"D advances "+step)
		app.clear_controls()
		app.game_key("left")
		app.game_tick(2.0)
		app.clear_controls()
		check(r.speed==0 and app.goal()[0]=="E","A stops in range "+step)
		app.game_key("right")
		app.game_tick(7.0)
		check(r.speed>0 and app.ride_forward_held(),"no forced stop after passing "+step)
		app.clear_controls()
	r.merge(original,true)
