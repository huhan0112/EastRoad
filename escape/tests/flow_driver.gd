extends SceneTree
## Input-level checks share a real root window and the original save service.
## Only editor builds with isolated user paths can run this script.
const Game=preload("res://escape/main.gd")
const I=Game.Inv
const O=I.Outfit
const W=Game.Workshop
const S=Game.FieldState
const G=Game.Guard
const A=Game.Intel
const Sites=preload("res://escape/sites.gd")
const L=preload("res://escape/clinic/layout.gd")
const Bag=preload("res://escape/bag_ui.gd")
var a
var r:Dictionary
var count:=0
var failed:=0
var suite:="FLOW"
var log_actions:=false
var location:=""
var render:=false
var save_frames:=false

func _initialize()->void:
	call_deferred("bootstrap")

func check(condition:bool,msg:String)->void:
	count+=1
	if not condition:
		failed+=1
		if failed<=25:push_error(suite+" "+msg)

func bootstrap()->void:
	var args:=OS.get_cmdline_user_args()
	if "--road-test" not in args or not OS.has_feature("editor"):
		quit(2)
		return
	render=DisplayServer.get_name()!="headless"
	if render and not args[-1].begins_with("--"):
		location=args[-1]
		save_frames=true
	a=Game.new()
	root.add_child(a)
	a.set_process(false)
	a.cosmetic.seed=2601
	a.s.muted=true
	a.s.scale=1.5 if "large" in args else (1.25 if "mid" in args else 1.0)
	a.s.reduced="normal" not in args
	check(a.safe_path.begins_with("user://verify-"),"isolate profiles")
	print("TEST PATH ",OS.get_user_data_dir()," ",a.safe_path)
	if failed==0:
		var outcome=await run()
		if outcome!=true:check(false,"aborted run")
	a.queue_free()
	await process_frame
	print(suite," checks=",count," failures=",failed)
	quit(1 if failed or count<=1 else 0)

func run()->bool:
	return false

func fresh(seed_value:int=12001,tutorial:=false)->void:
	if a.p.is_empty():
		a.p=a.ledger.create(1,812)
	a.p.draft="林川"
	a.p.cycle+=1
	a.p.stats.chase_clear=not tutorial
	a.p.stats.map_clear=not tutorial
	a.p.offers[0]=[0,1,2]
	a.p.selected=0
	a.p.appearance={"sex":0,"face":0,"skin":0,"dye":7,"hair":0,"eyes":1,"coat":6}
	a.test_seed=seed_value
	a.p.run=a.make_run()
	a._go_game()
	r=a.r
	if not tutorial:
		r.speed=0.0
		r.time=60.0
		r.lines.clear()
	check(a.is_game and r.protected==tutorial,"new profile run")

func reload_profile()->void:
	check(a.save_now(),"persist "+a.ledger.error)
	a.p=a.ledger.read(1)
	check(a.p.has("run") and not a.p.run.is_empty(),"load durable run")
	a._go_game()
	r=a.r

func input_key(code:int,on:bool)->void:
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=on
	a._input(ev)

func tap(code:int)->void:
	input_key(code,true)
	input_key(code,false)
	if log_actions:print("KEY ",OS.get_keycode_string(code)," ",a.page,"/",a.layer," ",r.get("step",""))

func move_to(p:Vector2)->void:
	var ev:=InputEventMouseMotion.new()
	ev.position=p
	ev.relative=p-a.mouse
	a._input(ev)

func mouse_click(down:bool,button:int=MOUSE_BUTTON_LEFT,twice:=false)->void:
	var ev:=InputEventMouseButton.new()
	ev.position=a.mouse
	ev.button_index=button
	ev.pressed=down
	ev.double_click=twice
	a._input(ev)

func point(at:Vector2,button:int=MOUSE_BUTTON_LEFT,twice:=false)->void:
	move_to(at)
	mouse_click(true,button,twice)
	mouse_click(false,button)

func button(id:String,mouse_button:int=MOUSE_BUTTON_LEFT)->bool:
	if not a.u.regions.has(id):
		check(false,"missing "+id+" / "+a.page+" / "+a.layer+" / "+str(a.u.regions.keys()))
		return false
	var pt:Vector2=a.u.regions[id].get_center()
	var hit:String=a.u.at(pt)
	check(hit==id,id+" covered by "+hit)
	if log_actions:print("CLICK ",id," ",pt)
	point(pt,mouse_button)
	return hit==id

func tick(seconds:float,step:float=1.0/30.0)->void:
	var left:=seconds
	while left>.00001 and a.is_game and not a.protect_file:
		var dt:=minf(step,left)
		a.clock+=dt
		a.toast_time=maxf(0,a.toast_time-dt)
		a.game_tick(dt)
		left-=dt

func draw_frame(tag:String="")->void:
	a.queue_redraw()
	await process_frame
	if render:await RenderingServer.frame_post_draw
	else:await process_frame
	if tag!="" and save_frames:
		var out:Image=root.get_texture().get_image()
		check(out.save_png(location+"/"+tag+".png")==OK,"frame "+tag)
		print("FRAME ",tag," ",a.page," ",a.layer," ",r.get("step","")," ",r.get("time",0.0))

func click(id:String,mouse_button:int=MOUSE_BUTTON_LEFT)->void:
	button(id,mouse_button)
	await draw_frame()

func press(code:int)->void:
	tap(code)
	await draw_frame()

func give(kind:String,n:int=1)->int:
	var it:=I.make(r,kind,n)
	check(I.give(r,[it])=="","give "+kind)
	for added in r.bag:
		if added.kind==kind:return added.id
	return -1

func enter(site:String="clinic",side:String="west")->void:
	r.mode="foot"
	r.site=site
	r.speed=0
	r.world.node=site
	r.world.edge=[]
	r.world.offset=0.0
	r.foot=Sites.offset(site,side)
	a.begin_clinic(side)
	check(a.inside() and r.site==site,"enter "+site)

func has_all(ids:Array,missing:Array=[])->void:
	for id in ids:check(id in a.u.regions,"expected "+str(id)+" in "+a.layer)
	for id in missing:check(not id in a.u.regions,"hidden "+str(id)+" in "+a.layer)

func has_hits()->void:
	for key in a.u.regions:
		var box:Rect2=a.u.regions[key]
		check(box.size.x>0 and box.size.y>0 and Rect2(0,0,1200,675).encloses(box),"out of viewport "+key+" "+str(box))
