extends RefCounted
## Only plain values from this object go into the run. The private weapon itself
## is never a loan account, and the delivery box never uses the vehicle ledger.
const Inv = preload("res://escape/inventory.gd")
const Salvage = preload("res://escape/salvage.gd")
const Layout = preload("res://escape/clinic/layout.gd")
const Space = preload("res://escape/clinic/spatial.gd")
const Encounter = preload("res://escape/clinic/encounter.gd")
const Sight = preload("res://escape/clinic/sight.gd")
const C = preload("res://escape/rules.gd")
const LIN := Vector2(854,537)
const DESK := Vector2(865,549)
const FROM := Vector2(728,722)
const SAFE := Vector2(986,722)
const HP := {"walker":7.0,"dog":14.0,"brute":63.0}
const SUPPLY := ["wave","choice","break","aid","settle"]
const TOTAL := [18,24,29,27]
const TIMING := [[0,10,20],[0,9,18,27],[0,10,15,20,30],[0,10,20]]
const TITLES := ["正门告急","碎玻璃","撞门声","冷藏药箱"]
const CUTS := [8,22,40,58]
const COST := {"block":2,"wire":2,"spike":3,"bow":4}
const HEALTH := {"block":80,"wire":0,"spike":12,"bow":60}
const NAMES := {"block":"木拒马","wire":"铁丝网","spike":"地刺","bow":"自动弩"}
const SOCKET := {"left":["block"],"wire":["wire","spike"],"right":["block"],"west":["bow"],"east":["bow"]}
const MARK := {"left":"① A 口","wire":"② 地面","right":"③ B 口","west":"④ 西架","east":"⑤ 东架","duty":"值班弩","core":"病房门"}
const DECK := {
	"fork":["叉形箭托",2,"左右各射一箭，造成 55% 伤害","再添两箭，各造成 45% 伤害","同一目标只取最高伤害"],
	"pierce":["贯穿簇",2,"主箭额外穿过一体","主箭最多穿过两体","每次贯穿保留 80% 伤害"],
	"fast":["快拉扣",2,"最终装填时间缩短 15%","再次缩短 15%","两阶相乘，最短 0.45 秒"],
	"fire":["火油布",2,"每第三发命中后引燃地面","火区半径从 57 增至 82","持续 3 秒，每秒 4 伤害"],
	"shard":["裂片头",1,"主箭首击溅射相邻敌人","","伤害 45%，不会再次引爆"],
	"duty":["值班联动",1,"所有弩塔射击间隔缩短 25%","","同时影响值班弩与自动弩"],
	"cable":["倒刺缆绳",1,"网内目标受到的弩伤提高 35%","","与铁丝网配合聚怪"],
	"brace":["应急撑杆",1,"病房门立即恢复 20 耐久","","下一次结构受击减半"],
	"stock":["工具袋",4,"补充 2 点临时工料","","仅限本次守卫"],
	"parts":["急修箱",4,"修复受损设施 25 耐久","","不复活废墟"],
	"charge":["重箭",4,"下波第一发主箭伤害翻倍","","一次性效果"],
}

static func initial() -> Dictionary:
	return {
		"schema":3,"phase":"ready","visit":"","begun":false,"wave":0,"time":0.0,
		"core":150.0,"minimum":150.0,"scrap":6,"spent":0,"reserved":0,"fixed":{},"anchors":{},"sites":{},
		"queue":[],"enemies":[],"deaths":{},"spawned":0,"killed":0,"peak":0,"respawns":0,
		"batches":[],"history":[],"warn":"","warn_left":0.0,"signal":0,"stuck":0,
		"cards":{},"levels":0,"draft":[],"seed":0,"choices":[],"shield":false,"charge":0,"charged":false,
		"bow_id":0,"loaded":0,"shots":0,"miss":0,"combo":0,"fires":[],"traces":[],"fallen":[],
		"medic":40.0,"down":0.0,"rescued":false,"lost":false,"bandaged":false,"carrying":false,
		"trip":0.0,"sent":0,"patients":["待转移","待转移","待转移"],"aid_cd":0.0,"carried_by":"",
		"base":false,"bonus":false,"outcome":"","receipts":{},"box":{},"collected":{},"story":"","letter":false,
		"by":{"self":0,"bow":0,"trap":0,"aide":0},"consumed":{},"received":{},"damage_by":{},
		"hold":"","duration":0.0,"elapsed":0.0,"selected":0,"slot":"left","confirm":false,
		"quiet":0.0,"bell_cd":0.0,"core_flash":0.0,"idle":0.0,"summary":0.0,"next_a":0,
		"reward_seen":false,"note_seen":false,"door_was_open":false,"sealed":false,
	}

static func here(r:Dictionary) -> bool:
	return r.mode=="inside" and r.site=="clinic" and r.clinic.floor==1

static func supply(r:Dictionary) -> bool:
	return here(r) and r.guard.phase in SUPPLY and r.guard.begun

static func sync_weapon(r:Dictionary) -> void:
	if not supply(r): return
	var g:Dictionary=r.guard
	var id:int=Inv.weapon(r).get("id",0)
	if id==g.bow_id: return
	g.bow_id=id
	g.loaded=0
	r.load_id=0
	r.reload=0.0

static func release_bow(r:Dictionary) -> void:
	r.guard.loaded=0
	r.guard.bow_id=0
	r.load_id=0
	r.reload=0.0

static func has_live(g:Dictionary,kind:String) -> bool:
	for x in g.fixed.values():
		if x.type==kind and live(x):return true
	return false

static func live(x:Dictionary) -> bool:
	return not x.is_empty() and (x.type=="wire" or x.hp>0)

static func door(f:Dictionary,id:String) -> Dictionary:
	for d in f.doors:
		if d.id==id:return d
	return {}

static func locate(r:Dictionary) -> bool:
	var g:Dictionary=r.guard
	var f:Dictionary=r.clinic.levels[0]
	var points:Dictionary={}
	for id in ["store_w","store_e","ward"]:
		var d:=door(f,id)
		if d.is_empty():return false
		points[id]=d.rect.get_center()
	g.anchors=points
	g.sites={
		"left":points.store_w+Vector2(0,84),"wire":points.store_w+Vector2(0,47),
		"right":points.store_e+Vector2(0,84),"west":Vector2(568,499),"east":Vector2(1080,499),
		"duty":Vector2(532,558),"core":points.ward,"lin":LIN,
	}
	return true

static func fixture(g:Dictionary,site:String,kind:String) -> Dictionary:
	return {"type":kind,"pos":g.sites[site],"hp":float(HEALTH[kind]),"cd":0.0,"flash":0.0,"face":Vector2.UP}

static func repairable(g:Dictionary,id:String) -> bool:
	if id=="core":return g.core>0 and g.core<150
	var x:Dictionary=g.fixed.get(id,{})
	return live(x) and x.type in ["bow","block"] and x.hp<HEALTH[x.type]

static func repair(g:Dictionary,id:String,amount:float=25.0) -> void:
	if not repairable(g,id):return
	if id=="core":g.core=minf(150,g.core+amount)
	else:
		var x:Dictionary=g.fixed[id]
		x.hp=minf(HEALTH[x.type],x.hp+amount)

static func area_ok(a,id:String) -> bool:
	var g:Dictionary=a.r.guard
	if not g.sites.has(id):return false
	var p:Vector2=g.sites[id]
	var nav:Space=a.clinic._geometry(a.r.clinic.levels[0])
	if not nav.free_at(p) or p.y>=585 or p.x<470 or p.x>1150:return false
	for m in a.r.clinic.levels[0].mobs+g.enemies:
		if m.hp>0 and m.pos.distance_to(p)<28:return false
	return true

# The pass under the arrow racks and both ends of the original corridor
# stay free. Recheck the actual furniture and both outside routes at the lever.
static func verify_routes(a) -> bool:
	var b:Dictionary=a.r.clinic
	var g:Dictionary=a.r.guard
	var plan:Dictionary=b.levels[0].duplicate(true)
	for d in plan.doors:d.open=d.id!="ward"
	var nav:=Space.new()
	nav.prepare(plan)
	for pt in [Layout.WEST+Vector2(40,0),Layout.SIDE-Vector2(40,0),g.anchors.store_w-Vector2(0,56),g.anchors.store_e-Vector2(0,56),g.anchors.ward-Vector2(0,44)]:
		if nav.path(b.pos,pt).is_empty():return false
	for key in g.fixed:
		if not area_ok(a,key):return false
	for m in b.levels[0].mobs:
		if m.hp>0 and door(b.levels[0],"ward").rect.grow(Layout.BODY).has_point(m.pos):return false
	return nav.free_at(FROM) and nav.free_at(SAFE) and Space.clear(FROM,SAFE,nav.blocks)

static func build(a,id:String,kind:String) -> String:
	var g:Dictionary=a.r.guard
	if g.phase not in ["prep","break"]:return "当前不能调整设施"
	if id not in SOCKET or kind not in SOCKET[id] or id in g.fixed:return "此处不能安装"
	if g.scrap<COST[kind]:return "工料不足"
	if not area_ok(a,id):return "位置被挡，请先清理附近"
	g.fixed[id]=fixture(g,id,kind)
	g.scrap-=COST[kind]
	return ""

static func auto_build(a) -> String:
	var g:Dictionary=a.r.guard
	if g.phase!="prep":return "请在拉闸前布防"
	for id in ["left","right","wire"]:
		if not area_ok(a,id):return "位置被挡，请先清理附近"
	g.fixed={"duty":fixture(g,"duty","bow")}
	g.scrap=6+g.reserved
	for id in ["left","right","wire"]:
		build(a,id,SOCKET[id][0])
	return ""

static func dismantle(g:Dictionary,id:String) -> String:
	if g.phase not in ["prep","break"] or id not in SOCKET or not g.fixed.has(id):return "当前无法拆除"
	var x:Dictionary=g.fixed[id]
	if live(x):g.scrap+=int(COST[x.type]) if g.phase=="prep" else floori(COST[x.type]/2.0)
	g.fixed.erase(id)
	return ""

static func invest(a) -> String:
	var g:Dictionary=a.r.guard
	if g.phase not in ["prep","break"] or g.spent+g.reserved>=2:return "每场至多投入两件废铁"
	if a.count("scrap")<=g.reserved:return "背包没有可用废铁"
	# Stock is held on paper until the lever is pulled. Nothing to refund on cancel.
	if g.phase=="prep":g.reserved+=1
	else:
		var e:=Inv.exchange(a.r,{"scrap":1},[])
		if e!="":return e
		g.spent+=1
	g.scrap+=1
	return ""

static func deal(g:Dictionary) -> void:
	var pool:Array=[]
	var first:Array=[]
	for k in DECK:
		if k in ["stock","parts","charge"] or g.cards.get(k,0)>=DECK[k][1]:continue
		if k=="duty" and not has_live(g,"bow"):continue
		if k=="cable" and not has_live(g,"wire"):continue
		if k=="brace" and g.core>=150:continue
		pool.append(k)
		if k in ["fork","pierce","fire","shard"] or (g.levels>0 and k=="fast"):first.append(k)
	if pool.size()<3:
		if g.fixed.keys().any(func(k):return repairable(g,k)):pool.append("parts")
		pool.append_array(["stock","charge"])
	var gen:=RandomNumberGenerator.new()
	gen.seed=hash([g.seed,g.levels,"triage"])
	g.draft=[]
	if not first.is_empty():
		var direct:String=first[gen.randi_range(0,first.size()-1)]
		g.draft.append(direct)
		pool.erase(direct)
	while g.draft.size()<3 and not pool.is_empty():
		g.draft.append(pool.pop_at(gen.randi_range(0,pool.size()-1)))
	g.phase="choice"
	g.selected=0

static func choose(g:Dictionary,i:int) -> bool:
	if g.phase!="choice" or i<0 or i>=g.draft.size():return false
	var card:String=g.draft[i]
	g.cards[card]=g.cards.get(card,0)+1
	g.choices.append(card)
	match card:
		"brace":
			repair(g,"core",20)
			g.shield=true
		"duty":
			for x in g.fixed.values():
				if x.type=="bow":x.cd*=0.75
		"stock":g.scrap+=2
		"parts":
			for id in g.fixed:repair(g,id)
		"charge":g.charge+=1
	g.levels+=1
	g.draft=[]
	g.phase="wave"
	return true

static func receipt(r:Dictionary,stage:String) -> String:
	return "%s/clinic/last_stretcher/%s"%[r.id,stage]

static func award(r:Dictionary,stage:String) -> bool:
	var g:Dictionary=r.guard
	var id:=receipt(r,stage)
	if id in g.receipts or stage not in ["base","bonus"]:return false
	if g.phase!="wave" or g.core<=0 or r.hp<=0 or g.sent!=3 or not g.queue.is_empty() or not g.enemies.is_empty():return false
	if stage=="base" and (g.wave!=3 or g.killed!=71):return false
	if stage=="bonus" and (not g.base or g.wave!=4 or g.killed!=98):return false
	var loot:Dictionary={"gauze":2,"water":1} if stage=="base" else {"gauze":2,"med":1}
	g.receipts[id]=loot.duplicate()
	for key in loot:g.box[key]=g.box.get(key,0)+loot[key]
	g[stage]=true
	return true

static func manifest(items:Dictionary) -> String:
	var lines:=PackedStringArray()
	for kind in items:
		if items[kind]>0:lines.append(Inv.title(kind)+" ×%d"%items[kind])
	return "  ".join(lines)

static func collect(a) -> void:
	var r:Dictionary=a.r
	var g:Dictionary=r.guard
	if not here(r) or not g.base or g.box.is_empty() or a.protect_file:return
	var result:Dictionary={}
	for kind in g.box.keys():
		while g.box[kind]>0:
			var item:=Inv.make(r,kind)
			var err:=Inv.give(r,[item])
			if err!="":
				r.item_serial-=1
				break
			result[kind]=result.get(kind,0)+1
			g.collected[kind]=g.collected.get(kind,0)+1
			g.box[kind]-=1
		if g.box[kind]==0:g.box.erase(kind)
	if not result.is_empty():
		a.event_log("诊所交付 · "+manifest(result))
		a.sound.cue("pickup")
	a.notice(("收到 "+manifest(result) if not result.is_empty() else "背包空间不足")+(" · 余下物资留在署名箱" if not g.box.is_empty() else ""))
