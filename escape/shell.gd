extends Node2D
## Modal routing, accessibility and durable profile operations.
const Ledger = preload("res://escape/ledger.gd")
const U = preload("res://escape/ui.gd")
const Front = preload("res://escape/front.gd")
const Inv = preload("res://escape/inventory.gd")
const Actions := {KEY_F1:"skip",KEY_Z:"next_option",KEY_A:"left",KEY_D:"right",KEY_W:"up",KEY_S:"down",KEY_B:"bag",KEY_V:"bike",KEY_TAB:"map",KEY_E:"act",KEY_ENTER:"act",KEY_KP_ENTER:"act",KEY_R:"reload",KEY_SPACE:"dodge",KEY_Q:"turn",KEY_F:"force",KEY_H:"history",KEY_SHIFT:"sprint",KEY_1:"quick1",KEY_2:"quick2",KEY_3:"quick3",KEY_4:"quick4",KEY_5:"quick5"}
var u:=U.new()
var front:=Front.new()
var actors:=preload("res://escape/actors.gd").new()
var sound:=preload("res://escape/audio.gd").new()
var bag:=preload("res://escape/bag_ui.gd").new()
var ledger: RefCounted
var slot:=1
var profiles: Array=[{},{},{}]
var p: Dictionary={}
var r: Dictionary={}
var s: Dictionary={"scale":1.0,"muted":false,"reduced":false,"slot":1}
var page:="home"
var layer:=""
var modal:=""
var confirm:=""
var confirm_data:=[]
var mouse:=Vector2(-50,-50)
var held: Dictionary={}
var held_on_screen:=""
var block_double_until:=-1.0
var paused:=false
var clock:=0.0
var chosen:=0
var talent:=0
var preset_idx:=0
var name_field:=LineEdit.new()
var cosmetic:=RandomNumberGenerator.new()
var toast:=""
var toast_time:=0.0
var trace:=false
var safe_path:=""
var pending_save:=false
var save_wait:=0.0
var journal_tab:=0
var journal_page:=0
var protect_file:=false
var was_inside:=false
var key_focus:=false
var qa_step:=""
var tooltip:=""
var is_game:bool:
	get: return page=="game"

func _exit_tree() -> void:
	sound.shutdown()

func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	if "--road-test" in args and "--verify10" in args and OS.has_feature("editor"):
		get_window().content_scale_size=Vector2i(1200,450)
		get_tree().change_scene_to_file.call_deferred("res://road.tscn")
		return
	get_tree().auto_accept_quit=false
	get_window().min_size=Vector2i(800,450)
	get_window().title="雾线以东   /   第一次逃亡   ·   0.12.1"
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	trace="--trace11" in args
	var test:=OS.has_feature("editor") and ("--verify11" in args or "--road-test" in args)
	safe_path="user://verify-%d-%d"%[OS.get_process_id(),int(Time.get_unix_time_from_system()*1000000)] if test else ("user://trial-011" if "--east-trial" in args or OS.has_feature("trial11") else "user://journey-011")
	ledger=Ledger.new(safe_path)
	var cfg:=ConfigFile.new()
	if cfg.load(safe_path+"/settings.ini")==OK:
		for k in s:
			var v=cfg.get_value("game",k,s[k])
			if typeof(v)==typeof(s[k]): s[k]=v
	if not s.scale in [1.0,1.25,1.5]: s.scale=1.0
	s.slot=clampi(s.slot,1,3)
	AudioServer.set_bus_mute(0,s.muted)
	cosmetic.randomize()
	_refresh()
	_pick(s.slot)
	_build_name()
	if DisplayServer.get_name()!="headless": sound.setup(self)
	if trace: print("FIRST_ESCAPE_011 ",safe_path,"  ",get_window().size,"  ",OS.get_user_data_dir())
	if test and "--verify11" in args:
		call_deferred("_start_checks")
		return
	queue_redraw()

func _start_checks() -> void:
	var runner=load("res://escape/tests/verify.gd").new()
	add_child(runner)
	runner.call_deferred("run",self)

func _build_name() -> void:
	name_field.position=Vector2(695,129)
	name_field.size=Vector2(375,41)
	name_field.add_theme_font_override("font",u.font)
	name_field.add_theme_color_override("font_color",U.PAPER)
	name_field.add_theme_color_override("caret_color",U.GOLD)
	name_field.add_theme_color_override("selection_color",Color("477976"))
	for k in ["normal","focus"]:
		var bg:=StyleBoxFlat.new()
		bg.bg_color=Color("1e313a")
		bg.border_color=U.GOLD if k=="focus" else U.LINE
		bg.set_border_width_all(1)
		bg.content_margin_left=11.0
		name_field.add_theme_stylebox_override(k,bg)
	name_field.max_length=10
	name_field.placeholder_text="留下你的名字"
	name_field.visible=false
	name_field.context_menu_enabled=false
	name_field.text_changed.connect(_renamed)
	name_field.text_submitted.connect(func(_value): name_field.release_focus())
	add_child(name_field)

func _renamed(value:String) -> void:
	p.draft=value
	pending_save=true

func _refresh() -> void:
	for i in 3: profiles[i]=ledger.read(i+1)

func _pick(n: int) -> void:
	slot=n
	s.slot=slot
	p=profiles[slot-1]

func _settings() -> void:
	var cfg:=ConfigFile.new()
	for k in s: cfg.set_value("game",k,s[k])
	cfg.save(safe_path+"/settings.ini")
	AudioServer.set_bus_mute(0,s.muted)

func save_now(guarantee:bool=false) -> bool:
	if p.is_empty(): return true
	if protect_file: return false
	if is_game and not r.is_empty(): p.run=r
	if not (ledger.checkpoint(slot,p) if guarantee else ledger.save(slot,p)):
		clear_controls()
		protect_file=true
		paused=true
		notice(ledger.error)
		return false
	pending_save=false
	save_wait=0.0
	return true

func _return_home() -> void:
	if is_game and not save_now(): return
	if page=="look" and not save_now(): return
	clear_controls()
	layer=""
	modal=""
	confirm=""
	page="home"
	paused=false
	r={}
	_settings()
	_refresh()
	_pick(slot)
	changed()

func _go_offer() -> void:
	if p.is_empty():
		p=ledger.create(slot)
		if p.is_empty():
			notice(ledger.error)
			return
		profiles[slot-1]=p
	_settings()
	if not p.run.is_empty():
		ask("abandon")
	elif p.selected>=0: _open_look()
	else:
		page="offers"
		changed()

func _open_look() -> void:
	page="look"
	if p.appearance.is_empty(): p.appearance=actors.random_look(cosmetic)
	else: p.appearance=actors.normalize_look(p.appearance)
	if p.draft.strip_edges().is_empty():
		p.draft=["林川","沈迢","苏禾","陈烨","余清","罗青","赵南"][cosmetic.randi_range(0,6)]
	name_field.text=p.draft
	save_now()
	changed()

func _go_game() -> void:
	r=p.run
	page="game"
	layer=r.get("panel","")
	modal=""
	paused=false
	toast_time=0
	confirm=""
	_settings()
	clear_controls()
	game_open()
	changed()

func ask(action:String,detail:Array=[]) -> void:
	confirm=action
	confirm_data=detail
	changed()
	u.focus="no"
	clear_controls()

func _yes() -> void:
	var action:=confirm
	confirm=""
	changed()
	match action:
		"delete":
			if ledger.erase(slot,p):
				_refresh()
				_pick(slot)
				page="slots"
				notice("已删除档案 0%d"%slot)
			else: notice(ledger.error)
		"abandon":
			if ledger.abandon(slot,p):
				page="offers"
				notice("本轮已结束，候选不变")
			else: notice(ledger.error)
		"trait":
			p.selected=chosen
			_open_look()
		"buy":
			if ledger.buy(slot,p,talent):
				sound.cue("talent")
				notice("已习得「%s」"%Ledger.TALENTS[talent][1])
			else: notice("未能学习，请检查余烬和前置天赋")
		_: game_confirm(action)

func changed() -> void:
	u.reset()
	u.focus=""
	key_focus=false
	queue_redraw()
	if is_instance_valid(name_field):
		name_field.visible=page=="look" and confirm=="" and modal==""
		name_field.add_theme_font_size_override("font_size",u.px(16))
	if trace:
		print("UI ",page,"  ",layer,"  ",modal," ",confirm,"  pause=",paused)

func cancel_hold() -> void:
	if is_game and r.get("guard",{}).get("hold","")!="":
		r.guard.hold=""
		r.guard.duration=0.0
	held.erase("act")

func clear_controls() -> void:
	cancel_hold()
	held.clear()
	held_on_screen=""
	bag.cancel_drag()

func notice(msg: String,duration: float=3.4) -> void:
	if msg=="": return
	toast=msg
	toast_time=duration
	if trace: print("NOTICE ",msg)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_quit()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_MOUSE_EXIT] and is_node_ready():
		clear_controls()
		if what!=NOTIFICATION_WM_MOUSE_EXIT and is_game: pending_save=true

func _quit() -> void:
	if not protect_file and (is_game or page=="look") and not save_now(): return
	_settings()
	get_tree().quit()

func _process(dt: float) -> void:
	if ledger==null: return
	clock+=dt
	if toast_time>0: toast_time-=dt
	if is_game and not paused and not protect_file:
		game_tick(minf(dt,0.25))
	if (is_game and not paused) or pending_save:
		save_wait+=dt
		if (pending_save and save_wait>0.25) or save_wait>8.0:
			save_now()
	if DisplayServer.get_name()!="headless":
		var live:=is_game and not r.is_empty()
		sound.update(dt,{"mode":r.mode if live else ("dead" if page=="death" else "menu"),"muted":s.muted,"reduced":s.reduced,"paused":paused,"speed":r.speed if live else 0.0,"stamina":r.sta if live else 100.0,"moving":live and (r.speed>0 or not move_vec().is_zero_approx()),"danger":live and (not r.foes.is_empty() or r.damage_flash>0),"opening":live and r.time<7,"night":live and fposmod(17.5+r.time/150.0,24)<5})
	queue_redraw()

func move_vec() -> Vector2:
	if layer!="" or modal!="" or confirm!="" or paused: return Vector2.ZERO
	return Vector2(int("right" in held)-int("left" in held),int("down" in held)-int("up" in held)).normalized()

func _input(ev: InputEvent) -> void:
	if ledger==null or protect_file: return
	if ev is InputEventKey:
		var code:int=ev.keycode if ev.keycode else ev.physical_keycode
		var act:String=Actions.get(code,"")
		if not ev.pressed:
			if act=="act":cancel_hold()
			held.erase(act)
			return
		if ev.echo: return
		if code==KEY_ESCAPE:
			_escape()
			get_viewport().set_input_as_handled()
			return
		if name_field.has_focus(): return
		if trace: print("KEY ",OS.get_keycode_string(code)," / ",page," ",layer," ",r.get("step",""))
		if is_game and (not paused or layer in ["junction","chapter"]) and confirm=="" and modal=="":
			if layer=="guard" and code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
				act="left" if code in [KEY_UP,KEY_LEFT] else "right"
			if act!="": game_key(act)
		else: _menu_key(code)
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseMotion:
		mouse=ev.position
		if ev.relative.length()>0.01:
			u.focus=""
			key_focus=false
		if is_game and not paused and layer in ["bag","search"] and confirm=="" and modal=="": game_pointer(u.at(mouse),"motion")
	elif ev is InputEventMouseButton:
		mouse=ev.position
		if name_field.visible and name_field.get_rect().has_point(mouse): return
		if name_field.has_focus(): name_field.release_focus()
		var id:String=u.at(mouse)
		var kind:=""
		match ev.button_index:
			MOUSE_BUTTON_LEFT: kind=("double" if ev.double_click else "press") if ev.pressed else "release"
			MOUSE_BUTTON_RIGHT:
				if not ev.pressed: held.erase("steady")
				kind="right" if ev.pressed else "rightup"
			MOUSE_BUTTON_WHEEL_UP:
				if ev.pressed: kind="wheel_up"
			MOUSE_BUTTON_WHEEL_DOWN:
				if ev.pressed: kind="wheel_down"
		if kind=="release":
			held.erase("fire")
			if held_on_screen=="act":cancel_hold()
			if not is_game:clear_controls()
		if kind=="": return
		if trace and ev.pressed: print("CLICK ",id," ",kind," ",mouse.round()," / ",page," ",layer," ",r.get("step",""))
		if kind in ["press","double"] and id!="": sound.cue("click")
		if is_game and not paused and modal=="" and confirm=="":
			game_pointer(id,kind)
		elif kind in ["press","double"] and id!="": _menu_action(id)
		get_viewport().set_input_as_handled()

func _menu_key(k: int) -> void:
	var ids:=u.regions.keys()
	if k in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and not ids.is_empty():
		var idx:=ids.find(u.focus)
		u.focus=ids[posmod(idx+(-1 if k in [KEY_UP,KEY_LEFT] else 1),ids.size())]
		key_focus=true
		return
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if u.focus in ids: _menu_action(u.focus)
		elif confirm!="": _menu_action("no")
		elif page=="look" and modal=="": _menu_action("begin")
		elif not ids.is_empty(): _menu_action(ids[0])
	if page=="offers" and confirm=="" and modal=="" and k>=KEY_1 and k<=KEY_3:
		_menu_action("trait:%d"%(k-KEY_1))

func _escape() -> void:
	clear_controls()
	if is_game:
		if paused:
			if modal!="": modal=""
			else: paused=false
		else: paused=true
	elif confirm!="": confirm=""
	elif modal!="": modal=""
	elif page=="look" and name_field.has_focus(): name_field.release_focus()
	elif page=="offers" or page=="look":
		if page=="look": save_now()
		page="slots"
	elif page!="home": _return_home()
	changed()

func _menu_action(id:String) -> void:
	if is_game and paused and modal=="":
		match id:
			"resume","close": paused=false
			"home": _return_home()
			"settings": modal="settings"
			"journal": modal="journal";journal_tab=0;journal_page=0
			"quit": _quit()
		changed()
		return
	if modal!="":
		match id:
			"close": modal=""
			"mute": s.muted=not s.muted
			"motion": s.reduced=not s.reduced
			"scale0","scale1","scale2": s.scale=[1.0,1.25,1.5][id.right(1).to_int()]
			"journal": modal="journal";journal_tab=0;journal_page=0
			"tips","story","log": journal_tab=["tips","story","log"].find(id);journal_page=0
			"pageprev": journal_page=maxi(0,journal_page-1)
			"pagenext": journal_page+=1
		_settings()
		changed()
		return
	if confirm!="":
		if id=="yes": _yes()
		elif id=="no": confirm="";changed()
		return
	if id=="close" or id=="home": _return_home();return
	var part:=id.get_slice(":",0)
	var detail:=id.get_slice(":",1)
	var n:=detail.to_int()
	match part:
		"resume": _go_game()
		"new","slots":
			page="slots"
			_refresh()
			_pick(slot)
		"quit": _quit()
		"settings": modal="settings"
		"pick","fresh","delete","memo":
			_pick(n+1)
			_settings()
			if part=="delete": ask("delete");return
			if part=="memo": page="death"
			elif part=="fresh" or p.is_empty() or p.run.is_empty(): _go_offer()
			else: _go_game()
		"trait","picktrait":
			chosen=n
			ask("trait")
			return
		"prev","next":
			var opts:Dictionary=actors.options()
			p.appearance[detail]=posmod(p.appearance[detail]+(1 if part=="next" else -1),opts[detail].size())
			pending_save=true
		"random":
			p.appearance=actors.random_look(cosmetic)
			pending_save=true
		"preset":
			if not p.appearance in p.presets: p.presets.append(p.appearance.duplicate(true))
			if p.presets.size()>8: p.presets.pop_front()
			preset_idx=p.presets.size()-1
			save_now()
			notice("已保存外貌预设 %d"%(preset_idx+1))
		"loadpreset":
			preset_idx=posmod(preset_idx,p.presets.size())
			p.appearance=p.presets[preset_idx].duplicate(true)
			notice("已读取预设 %d / %d"%[preset_idx+1,p.presets.size()])
			preset_idx+=1
			pending_save=true
		"begin":
			p.draft=name_field.text.strip_edges()
			if p.draft=="": notice("先留下名字");return
			p.cycle+=1
			p.run=make_run()
			if p.run.is_empty() or not save_now(): return
			_go_game()
		"talents": page="talents";talent=0
		"node": talent=n
		"buy": ask("buy");return
	changed()


func _draw() -> void:
	if ledger==null: return
	u.begin(self,mouse,clock,s)
	if is_game: game_draw()
	else: front.draw(self,u)
	if confirm!="" and not paused: front.confirm(self,u)
	if is_game and paused and layer not in ["junction","chapter"]:
		u.reset()
		u.dim(0.65)
		u.panel(Rect2(384,77,432,516),"旅程暂停","")
		u.txt("世界时间已冻结",419,163,16,U.MINT,363)
		for i in 5:
			u.button(["resume","settings","journal","home","quit"][i],Rect2(418,205+55*i,364,43),["继续旅程","设置","旅途手记","保存并回首页","安全退出"][i],"primary" if i==0 else "normal")
		u.para("尚无离线设备。安全退出后，世界会停在此刻。",Rect2(421,503,355,71),14,U.SOFT)
	if modal!="":
		u.dim(0.65)
		u.reset()
		if modal=="settings":
			u.panel(Rect2(316,114,568,434),"设置")
			for i in 2:
				u.txt(["游戏音效与音乐","减少动态"][i],355,218+i*69,16,U.PAPER,234)
				u.button(["mute","motion"][i],Rect2(629,207+i*69,216,44),["静音" if s.muted else "开启","开启" if s.reduced else "关闭"][i])
			u.txt("字体大小",355,362,16,U.PAPER,132)
			for i in 3: u.button("scale%d"%i,Rect2(514+i*114,352,103,44),"%d%%"%(100+i*25),"selected" if s.scale==1+0.25*i else "normal")
			if not p.is_empty() and (not p.seen.is_empty() or not p.story.is_empty()):
				u.button("journal",Rect2(354,438,490,50),"旅途手记    /    操作与剧情回看")
			else: u.txt("已读引导和对白会收进旅途手记。",354,449,14,U.SOFT,483)
		elif modal=="journal": _journal()
	if toast_time>0 and not paused and confirm=="":
		var wide:=clampf(u.measure(toast,u.px(15))+55,240.0,990.0)
		var y:=622 if not is_game else (88 if layer in ["bag","bike","guard","search"] else 139)
		u.cut(Rect2(600-wide/2,y,wide,40),Color("0e1c24f3"),U.LINE,4)
		u.txt(toast,613-wide/2,y+10,15,U.PAPER,wide-26,1)
	if protect_file:
		u.dim(0.85)
		u.txt(ledger.error+"  ·  请关闭其他实例后重新启动",100,300,22,U.RED,1000,1)
	if DisplayServer.get_name()!="headless":
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if u.hand else Input.CURSOR_ARROW)

func _journal() -> void:
	u.panel(Rect2(167,56,866,560),"旅途手记","只记录已经历的内容")
	for i in 3:
		u.button(["tips","story","log"][i],Rect2(205+i*152,146,142,39),["操作引导","剧情回看","物资与事件"][i],"selected" if journal_tab==i else "normal")
	var all:Array=[p.seen,p.story,p.stats.get("log",[])][journal_tab]
	var list:=all.duplicate()
	list.reverse()
	if list.is_empty(): u.txt("还没有留下记录。",218,268,16,U.SOFT)
	for j in range(journal_page*6,mini(journal_page*6+6,list.size())):
		var y:=208+(j%6)*54
		u.line(Vector2(207,y+46),Vector2(986,y+46))
		u.txt(str(list[j]),217,y+9,15,U.PAPER,761)
	u.button("pageprev",Rect2(211,551,115,38),"上一页","normal",journal_page>0)
	u.txt("%d  /  %d"%[journal_page+1,maxi(1,ceili(list.size()/6.0))],480,561,14,U.SOFT,240,1)
	u.button("pagenext",Rect2(879,551,115,38),"下一页","normal",(journal_page+1)*6<list.size())

func make_run() -> Dictionary: return {}
func game_open() -> void: pass
func game_key(_act:String) -> void: pass
func game_pointer(_id:String,_kind:String) -> void: pass
func game_draw() -> void: pass
func game_confirm(_action:String) -> void: pass
func game_tick(_dt:float) -> void: pass
