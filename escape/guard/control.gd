extends "res://escape/guard/tactics.gd"
## One voluntary contract in the original clinic. No separate room, save file,
## life bar, player inventory or clock. Only the card draft freezes simulation.
const Art=preload("res://escape/guard/view.gd")
var view:=Art.new()

func draw(a,_u) -> void:view.panel(a)
func paint_world(a,_u) -> void:
	if here(a.r):view.world(a)

func restore(a) -> void:
	var r:Dictionary=a.r
	if not r.get("guard") is Dictionary or r.guard.get("schema",0)!=3:
		# Saves before 0.12.1 have no contract. Remove only obsolete draft
		# reinforcements, never an original patrol, its loot or a searched box.
		r.guard=initial()
		for f in r.clinic.levels:
			f.mobs=f.mobs.filter(func(x):return not x.get("guard",false))
	var g:Dictionary=r.guard
	g.merge(initial())
	locate(r)
	g.hold=""
	g.duration=0.0
	g.confirm=false
	if g.phase=="choice" and here(r):
		a.set_panel("guard")
	elif a.layer=="guard" and (not here(r) or g.phase not in ["offer","prep","break","settle"]):
		a.set_panel("")
	if not here(r) and g.phase in SUPPLY:
		release_bow(r)
		g.phase="done"
		g.outcome="已撤离"
		unseal(r,false)
	elif supply(r):sync_weapon(r)
	elif not here(r) and g.phase in ["prep","offer"]:cancel(a,"")
	if not supply(r) and g.bow_id!=0:release_bow(r)

func enter(a) -> void:
	if not here(a.r):return
	var g:Dictionary=a.r.guard
	locate(a.r)
	g.visit=""
	g.note_seen=false
	g.quiet=0.0
	g.hold=""
	g.duration=0.0

static func eligible(a) -> bool:
	return here(a.r) and not a.r.protected and (not a.r.first or a.has("floor_one") or a.r.step not in ["explore","drawer"]) and not a.r.guard.anchors.is_empty()

static func safe(a) -> bool:
	var r:Dictionary=a.r
	var f:Dictionary=r.clinic.levels[0]
	if r.guard.quiet>0 or r.immune>0 or r.damage_flash>0:return false
	var nav:Space=a.clinic._geometry(f)
	for m in f.mobs:
		if m.hp<=0:continue
		if (m.pos.distance_to(r.clinic.pos)<Encounter.DETECT or m.wind>0 or m.dash>0) and Space.clear(m.pos,r.clinic.pos,nav.opaque):return false
		if m.pos.distance_to(LIN)<180 and Space.clear(m.pos,LIN,nav.solids):return false
	return true

static func close_to(a,point:Vector2,distance:float=76.0) -> bool:
	if not here(a.r):return false
	var b:Dictionary=a.r.clinic
	return b.pos.distance_to(point)<=distance and Space.clear(b.pos,point,a.clinic._geometry(b.levels[0]).solids)

static func at_table(a) -> bool:return close_to(a,LIN,92.0)

static func hint(b:Dictionary,id:String,text:String,p:Vector2) -> Dictionary:
	return {"type":"guard","id":id,"label":text,"at":p+Layout.offset(b.pos)}

func prompt(a,raw:Dictionary) -> Dictionary:
	var r:Dictionary=a.r
	if not here(r):return raw
	var g:Dictionary=r.guard
	var b:Dictionary=r.clinic
	var type:String=raw.get("type","")
	if type=="exit":
		if supply(r):
			var title:="西门" if raw.id=="west" else "侧门"
			return hint(b,"leave_"+raw.id,"按住 E 1 秒 · 从"+title+"撤退",Layout.exit_pos(raw.id))
		return raw
	if g.down>0 and close_to(a,LIN,72):return hint(b,"aid","按住 E 2 秒 · 救起小林",LIN)
	if g.phase in ["prep","break"]:
		if at_table(a):return hint(b,"plan","继续布防 · 拉闸" if g.phase=="prep" else "间歇整备 · 维修与换防",LIN)
		for id in g.sites:
			if id!="lin" and close_to(a,g.sites[id],53):
				return hint(b,"site_"+id,"整备 · "+MARK[id],g.sites[id])
	if type=="stairs" and (supply(r) or g.phase=="prep"):
		return hint(b,"stay","先结束守卫，或从一楼出口撤离",b.stairs)
	if type=="door" and g.sealed:
		if raw.id=="ward":return hint(b,"sealed","留观区 · 临时加固中",g.anchors.ward)
		if raw.id in ["store_w","store_e"]:return hint(b,"sealed","进攻口 · 请留出通道",g.anchors[raw.id])
	if g.phase=="settle" and at_table(a):return hint(b,"finish","确认报酬与下一步",DESK)
	if g.phase=="ready" and eligible(a) and at_table(a) and g.visit!="refused":
		return hint(b,"talk","询问护工小林" if safe(a) else "有危险 · 先处理附近威胁",LIN)
	if g.phase=="done" and close_to(a,DESK):
		return hint(b,"box","领取 · "+manifest(g.box) if not g.box.is_empty() else "查看留在诊所的字条",DESK)
	return raw

static func reset_hold(a) -> void:
	var g:Dictionary=a.r.guard
	g.hold=""
	g.duration=0.0
	a.held.erase("act")

func interact(a,it:Dictionary) -> void:
	var g:Dictionary=a.r.guard
	var id:String=it.id
	if id.begins_with("leave_") or id=="aid":
		a.held.erase("fire")
		a.held.act=true
		g.hold=id
		g.duration=0.0
		return
	if id in ["sealed","stay"]:
		a.notice(it.label)
		return
	if id=="box":
		if not g.box.is_empty():
			collect(a)
			a.save_now(true)
		else:
			a.notice(g.story,5)
			a.event_log(g.story)
		return
	if id=="talk":
		if g.phase!="ready" or not eligible(a) or not safe(a):
			a.notice("先拉开距离，解决附近威胁。")
			return
		g.phase="offer"
	if id.begins_with("site_"):g.slot=id.trim_prefix("site_")
	if id=="finish" and not safe(a):
		a.notice("基础物资已留在交付箱 · 先清理原有危险")
		return
	g.selected=0
	g.confirm=false
	a.set_panel("guard")

func cancel(a,visit:String) -> void:
	if a.r.guard.begun:return
	a.r.guard=initial()
	locate(a.r)
	a.r.guard.visit=visit
	if a.layer=="guard":a.set_panel("")

func leave_allowed(a) -> bool:
	if not here(a.r):return true
	if supply(a.r):return false
	if not a.r.guard.begun:cancel(a,"")
	return true

func accept(a) -> void:
	var r:Dictionary=a.r
	var g:Dictionary=r.guard
	if g.phase!="offer" or g.begun or not eligible(a) or not at_table(a) or not safe(a):return
	if Inv.weapon(r).is_empty():
		a.notice("先装备轻弩 · 零备用箭也能接取")
		return
	g.seed=hash([r.seed,"clinic","last_stretcher"])
	g.phase="prep"
	g.elapsed=0
	g.fixed.duty=fixture(g,"duty","bow")
	g.selected=0
	a.changed()
	a.save_now()

static func seal(r:Dictionary) -> void:
	var f:Dictionary=r.clinic.levels[0]
	var d:=door(f,"ward")
	r.guard.door_was_open=d.open
	r.guard.sealed=true
	d.open=false
	f.revision+=1

static func unseal(r:Dictionary,broken:bool) -> void:
	if not r.guard.sealed:return
	var f:Dictionary=r.clinic.levels[0]
	var d:=door(f,"ward")
	if not d.is_empty():
		if broken:d.broken=true
		d.open=r.guard.door_was_open or d.broken
		f.revision+=1
	r.guard.sealed=false

func launch(a) -> void:
	var r:Dictionary=a.r
	var g:Dictionary=r.guard
	if g.begun or g.phase!="prep" or not eligible(a):return
	if not at_table(a):a.notice("回到小林身边，才能拉下闸门");return
	if not safe(a):a.notice("先处理附近威胁");return
	if Inv.weapon(r).is_empty():a.notice("先装备轻弩 · 零备用箭也能开战");return
	if not locate(r) or not verify_routes(a):
		a.notice("门口或设施位受阻，先清理通道")
		return
	if g.reserved>0:
		var error:=Inv.exchange(r,{"scrap":g.reserved},[])
		if error!="":a.notice("预留废铁不足 · 请补齐，或取消布防");return
		g.spent=g.reserved
		g.reserved=0
	seal(r)
	g.begun=true
	g.bow_id=Inv.weapon(r).id
	g.loaded=1
	r.reload=0.0
	r.load_id=0
	g.elapsed=0.0
	a.set_panel("")
	a.event_log("最后一副担架 · 拉闸，启用委托供箭")
	start_wave(a,1)

func start_wave(a,n:int) -> void:
	var g:Dictionary=a.r.guard
	g.confirm=false
	if a.layer=="guard":a.set_panel("")
	plan_wave(g,n)
	g.last_hp=a.r.hp
	g.last_miss=g.miss
	g.last_shots=g.shots
	g.last_kills=g.by.duplicate()
	a.sound.cue("enter")
	a.save_now(true)

func choices(a) -> Array:
	var g:Dictionary=a.r.guard
	if g.confirm:return ["back","invest_yes"]
	match g.phase:
		"offer":return ["accept","later","refuse"] if not Inv.weapon(a.r).is_empty() else ["later","refuse"]
		"choice":return ["card_0","card_1","card_2"]
		"prep","break":
			var ids:Array=["auto","go","walk","cancel"] if g.phase=="prep" else ["walk","go"]
			for k in MARK:ids.append("place_"+k)
			if g.slot in SOCKET:
				if g.slot in g.fixed:ids.append("remove")
				else:
					for kind in SOCKET[g.slot]:
						if g.scrap>=COST[kind]:ids.append("build_"+kind)
			if g.phase=="break" and repairable(g,g.slot) and g.scrap>=1:ids.append("repair")
			if g.spent+g.reserved<2 and a.count("scrap")>g.reserved:ids.append("invest")
			return ids
		"settle":return ["end","extra"]
	return []

func key(a,act:String) -> void:
	var ids:=choices(a)
	if ids.is_empty():return
	var g:Dictionary=a.r.guard
	if act in ["left","up","right","down","map"]:
		g.selected=posmod(g.selected+(-1 if act in ["left","up"] else 1),ids.size())
		a.u.focus="ward_"+ids[g.selected]
		a.key_focus=true
	elif act=="act":
		pointer(a,"ward_"+ids[clampi(g.selected,0,ids.size()-1)],"press")
	elif act=="bag" and g.phase in ["prep","break"] and not g.confirm:
		a.set_panel("bag")

func pointer(a,id:String,kind:String) -> void:
	if kind!="press" or a.layer!="guard" or a.paused or a.protect_file or not id.begins_with("ward_"):return
	var g:Dictionary=a.r.guard
	var op:=id.trim_prefix("ward_")
	if op.begins_with("map_"):op="place_"+op.trim_prefix("map_")
	if op not in choices(a):return
	var result:=""
	match op:
		"accept":accept(a);return
		"later","refuse","cancel":
			cancel(a,"refused" if op=="refuse" else "later")
			a.notice("谢绝了请求 · 仍可自由探索" if op=="refuse" else "准备好后再来找小林")
		"walk":a.set_panel("")
		"auto":result=auto_build(a)
		"go":
			if g.phase=="prep":launch(a)
			elif g.phase=="break":start_wave(a,g.wave+1)
			return
		"invest":g.confirm=true
		"back":g.confirm=false
		"invest_yes":
			g.confirm=false
			result=invest(a)
		"remove":result=dismantle(g,g.slot)
		"repair":
			if g.phase=="break" and repairable(g,g.slot) and g.scrap>=1:
				g.scrap-=1
				repair(g,g.slot)
				a.sound.cue("repair")
			else:result="需要 1 点工料和受损目标"
		"end","extra":
			if not safe(a) or not g.base or g.bonus or g.wave!=3:return
			collect(a)
			if op=="extra":
				a.event_log("加守冷藏药箱 · 基础报酬已锁定")
				start_wave(a,4)
			else:
				conclude(a,"完成")
			return
		_:
			if op.begins_with("place_"):g.slot=op.trim_prefix("place_")
			elif op.begins_with("build_"):result=build(a,g.slot,op.trim_prefix("build_"))
			elif op.begins_with("card_") and choose(g,op.right(1).to_int()):
				a.sound.cue("talent")
				a.clear_controls()
				if not need_card(g):a.set_panel("")
				else:
					deal(g)
					a.changed()
				a.save_now(true)
				return
	if result!="":a.notice(result)
	g.selected=0
	a.changed()
	a.save_now(op=="invest_yes" and g.begun)

static func need_card(g:Dictionary) -> bool:
	return g.levels<CUTS.size() and g.killed>=CUTS[g.levels] and g.phase=="wave" and g.wave<=3

static func carry(g:Dictionary,dt:float,clear:bool) -> void:
	if g.wave>3 or g.wave<=g.sent:return
	if not g.carrying:
		if not clear and (g.wave==1 or g.time<(15.5 if g.wave==2 else 17.0)):return
		g.carrying=true
		g.carried_by="lin" if g.medic>0 else "helper"
		g.trip=0.0
	g.trip=minf(1.0,g.trip+dt/5.2)
	if g.trip>=1.0:
		g.carrying=false
		g.sent+=1
		g.patients[g.sent-1]="平安"

func stop_threat(a) -> void:
	var g:Dictionary=a.r.guard
	g.queue=[]
	g.fires=[]
	g.traces=[]
	g.warn_left=0.0
	g.carrying=false
	g.down=0.0
	g.confirm=false
	for m in g.enemies:
		m.wind=0.0
		m.dash=0.0
		m.alert=Encounter.ALERT
		m.target=a.r.clinic.pos
		m.plan=0.0
	release_bow(a.r)
	unseal(a.r,g.core<=0 or not g.base)
	reset_hold(a)
	a.clear_controls()

func conclude(a,outcome:String) -> void:
	var g:Dictionary=a.r.guard
	if g.phase=="done" or not g.begun:return
	g.outcome=outcome
	if g.down>0:g.lost=true
	stop_threat(a)
	g.phase="done"
	if a.layer!="":a.set_panel("")
	if not g.base:
		for i in range(g.sent,3):g.patients[i]="失联"
		g.story="没寄出的纸条 · 已有 %d 副担架离开。后面的人还没消息。"%g.sent
	else:
		g.story="分药本 · 病房门后的人记下了小林的名字。谢谢你守住这里。" if g.lost else ("小林 · 你回头拉我那一下，我记得。" if g.rescued else "小林 · 下回看见挂蓝布的窗户，敲两下。他们认这个。")
		if g.bonus:g.story+=" 冷藏箱里还有半张药单。"
		g.letter=not g.lost
	g.note_seen=true
	g.summary=7.0
	a.event_log("诊所守卫 · "+outcome+" · 已转移 %d/3"%g.sent)
	a.event_log(g.story)
	if not g.box.is_empty():a.event_log("署名箱待领 · "+manifest(g.box))
	a.notice(outcome+" · 已转移 %d/3"%g.sent+(" · 剩余物资留在署名箱" if not g.box.is_empty() else ""),4.5)
	a.save_now(true)
	if a.trace:print("WARD result ",g.outcome," ",g.history," wounds=",g.received," paid=",g.collected," left=",g.box)

func finish_wave(a) -> void:
	var g:Dictionary=a.r.guard
	g.history.append({"wave":g.wave,"seconds":g.time,"shots":g.shots-g.last_shots,"miss":g.miss-g.last_miss,
		"minimum":g.minimum,"gate":g.core,"hp":a.r.hp,"hp_start":g.last_hp,"spawned":g.spawned,
		"dead":g.killed,"by":g.by.duplicate(),"peak":g.peak,"sent":g.sent})
	if a.trace:print("WARD clear ",g.history.back())
	if g.wave<3:
		g.scrap+=2
		g.phase="break"
		g.time=12.0
		g.warn_left=0.0
		if g.medic>0 and g.wave==1 and a.r.hp<a.r.max_hp:
			a.r.hp=minf(a.r.max_hp,a.r.hp+12)
			g.bandaged=true
			a.notice("小林替你包扎 · 恢复最多 12 点生命")
		a.sound.cue("repair")
		a.save_now(true)
	elif g.wave==3 and award(a.r,"base"):
		g.phase="aid" if g.down>0 else "settle"
		g.time=0.0
		a.event_log("三副担架已转移 · 纱布 ×2 和水瓶 ×1 已放进署名箱")
		a.save_now(true)
	elif g.wave==4 and award(a.r,"bonus"):
		collect(a)
		conclude(a,"加守成功")

func process_hold(a,g:Dictionary,dt:float) -> bool:
	if g.hold=="":return false
	var id:String=g.hold
	if not "act" in a.held or a.layer!="" or a.room_prompt().get("id")!=id:
		reset_hold(a)
		return false
	g.duration+=dt
	if id=="aid":
		if g.duration<2.0:return false
		if g.down>0 and not g.rescued and not g.lost:
			g.down=0.0
			g.medic=15.0
			g.rescued=true
			a.sound.cue("pickup")
			a.notice("小林恢复了意识 · 生命 15")
			a.event_log("把小林从走廊里拉了回来。")
			reset_hold(a)
			a.save_now(true)
	elif g.duration>=1.0:
		var exit:=id.trim_prefix("leave_")
		conclude(a,"加守撤退" if g.wave==4 else ("完成后离开" if g.base else "主动撤退"))
		if not a.protect_file:a.leave_clinic(exit)
		return true
	return false

func tick(a,dt:float,damage_event:Dictionary) -> void:
	var r:Dictionary=a.r
	var g:Dictionary=r.guard
	var present:=here(r)
	if present:
		for k in ["warn_left","quiet","bell_cd","core_flash","summary"]:g[k]=maxf(0.0,g[k]-dt)
		if g.begun:
			if g.phase=="wave":g.time+=dt
			battlefield(a,g,r.clinic,dt,damage_event)
	elif g.begun:unattended(r,a.clinic,dt)
	if not damage_event.is_empty():a.damage(damage_event.damage,damage_event.reason)
	if not a.is_game or a.protect_file or not present:return
	if g.phase=="done":
		if not g.note_seen and close_to(a,DESK,134):
			g.note_seen=true
			a.notice(g.story,5.0)
		return
	if g.phase in ["offer","prep"] and a.layer=="guard" and not safe(a):
		if g.phase=="offer":g.phase="ready"
		g.confirm=false
		a.set_panel("")
		a.notice("附近有危险，先离开谈话位置")
		return
	if g.phase=="prep":g.elapsed+=dt
	if not g.begun:return
	if g.core<=0:
		conclude(a,"加守失利" if g.base else "病房门失守")
		return
	if g.down>0:
		g.down=maxf(0.0,g.down-dt)
		if g.down<=0:
			g.lost=true
			warn(a,g,"小林失救 · 门内同伴继续转移",3.0,"alert")
	if process_hold(a,g,dt) or a.protect_file:return
	if g.phase=="aid" and g.down<=0:g.phase="settle"
	if g.phase=="settle":
		if a.layer=="guard" and not safe(a):a.set_panel("")
		if a.layer=="" and safe(a):
			g.selected=0
			a.set_panel("guard")
			a.save_now(true)
		return
	if g.phase=="break":
		g.time=maxf(0.0,g.time-dt)
		if g.time<=0:start_wave(a,g.wave+1)
		return
	if g.phase!="wave":return
	if need_card(g):
		deal(g)
		reset_hold(a)
		a.set_panel("guard")
		a.save_now(true)
		return
	var clear:bool=g.queue.is_empty() and g.enemies.is_empty() and g.killed==[18,42,71,98][g.wave-1]
	carry(g,dt,clear)
	if clear and (g.wave==4 or g.sent>=g.wave):finish_wave(a)

static func interrupt(r:Dictionary,held:Dictionary,reason:String,amount:float) -> void:
	if not here(r):return
	var g:Dictionary=r.guard
	g.quiet=1.5
	if g.hold!="":
		g.duration=0.0
		g.hold=""
		held.erase("act")
	if supply(r):g.received[reason]=g.received.get(reason,0.0)+amount
