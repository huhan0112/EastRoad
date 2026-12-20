extends RefCounted
## 只改本轮数值。永久天赋、出生特质和熟练度仍各自生效。
const Inv := preload("res://escape/inventory.gd")
const C := preload("res://escape/rules.gd")
const U := preload("res://escape/ui.gd")
const PARTS:=["车架","传动","货架","制动","防盗","车灯","快修"]
const ICONS:=["pump","crank","pannier","spring","alarm","lens","kit"]
# Existing indices 0–14 stay stable. The order within each row is the actual
# prerequisite chain; a recipe ID is also its permanent blueprint key.
const CHAINS:=[[0,15,16],[1,17,18],[19,2,20,21],[22,23],[4,24,25],[26,27],[3,28,29]]
const DRIVE_CRUISE:=[0.0,3.0,5.0,7.0]
const DRIVE_SPRINT:=[0.0,4.0,7.0,10.0]
const WEAR:=[1.0,0.92,0.82,0.70]
const BRAKING:=[14.0,18.0,22.0]
const LIGHT:=[0,18,32]
# ID，图标，名称，实际效果，材料
const RECIPES := [
	["frame_brace","pump","加固车架","车况上限与当前车况各增加 20",{"scrap":2,"gear":1}],
	["drive","crank","改良传动","巡航 +3 km/h，冲刺 +4 km/h",{"bearing":1,"gear":2}],
	["wide_rack","pannier","双侧驮包","货架 6 格变 12 格，承重增加 8 kg",{"tool":1,"gear":1,"cloth":2}],
	["patch","kit","快修工具","每次修车额外恢复 10 点车况",{"tool":1,"scrap":1}],
	["siren","alarm","缆锁警报","返回窗口延长 25 秒，上锁后免失窃",{"gear":2,"tool":1}],
	["fast","crank","滑轮弩机","装填时间缩短 15%",{"bearing":1,"tool":1}],
	["sway","sight","校准弓臂","普通与稳定瞄准散布降低 16%",{"gear":2,"scrap":1}],
	["broadhead","bolt","破甲箭头","弱点伤害提高 15%",{"gear":1,"scrap":2}],
	["quiver","quiver","加长箭袋","弩箭每格上限从 20 提高到 30 支",{"cloth":2,"hide":1}],
	["brace","hide","短距抵肩托","瞄准距离 215 像素内散布降低 30%",{"hide":1,"scrap":1}],
	["flask","flask","密封水壶","水分消耗降低 15%",{"gear":1,"cloth":1}],
	["sort","kit","分拣工具","搜索用时缩短 20%",{"tool":1,"cloth":1}],
	["aid","med","包扎训练","药草、敷料和急救包多恢复 8 生命",{"herb":2,"cloth":1}],
	["strap","pannier","负重肩带","随身承重增加 3 kg",{"cloth":2,"hide":1}],
	["watch","lens","观雾镜","黑雾预警提前 35 秒",{"sight":1,"gear":1}],
	["frame2","pump","双层接头","车况上限 +20，骑行损耗降低至 82%",{"tool":1,"spring":1,"scrap":2}],
	["frame3","pump","合金三角架","车况上限 +25，骑行损耗降低至 70%",{"bearing":1,"gear":2,"tool":1}],
	["drive2","crank","密齿飞轮","巡航再加 2 km/h，冲刺再加 3 km/h",{"tool":1,"oil":1,"gear":2}],
	["drive3","crank","轻量曲柄","巡航再加 2 km/h，冲刺再加 3 km/h",{"bearing":1,"oil":2,"tool":1}],
	["rack","rack","简易货架","新增 6 格车载空间，车旁可一键卸下材料",C.RACK_COST],
	["rack3","pannier","分层驮包","增加 3 格、5 kg 货架承重",{"spring":1,"cloth":2,"gear":1}],
	["rack4","pannier","远行货舱","增加 5 格、5 kg 货架承重",{"tool":1,"spring":1,"scrap":2}],
	["brake","spring","双臂制动","减速能力由 14 提高至 18 km/h 每秒",{"spring":1,"scrap":1}],
	["brake2","spring","强化刹车线","减速能力由 18 提高至 22 km/h 每秒",{"wire":1,"tool":1,"gear":1}],
	["guard2","lock","加强链锁","在警报基础上，车边遇袭概率再降 30%",{"wire":1,"tool":1,"spring":1}],
	["guard3","alarm","感应警戒","在链锁基础上，车边遇袭概率再降 40%",{"chip":1,"wire":1,"cell":1}],
	["light","lens","暖光前灯","照亮前方 18 米，夜骑更早辨认搜索点",{"cell":1,"wire":1}],
	["light2","lens","远光透镜","照亮前方 32 米，提前辨认远处搜索点",{"chip":1,"cell":1,"sight":1}],
	["patch2","kit","补胎筒","每次修车再恢复 8 点车况",{"oil":1,"cloth":1,"tool":1}],
	["patch3","kit","随车维修组","每次修车再恢复 12 点车况",{"oil":1,"gear":2,"tool":1}],
]

static func available(r:Dictionary, kind:String) -> int:
	return Inv.count(r.bag,kind)+(Inv.count(r.cargo,kind) if r.rack else 0)

static func installed(r:Dictionary,index:int) -> bool:
	return r.rack if index==19 else RECIPES[index][0] in r.fits

static func rank_of(r:Dictionary,part:int) -> int:
	var row:Array=CHAINS[part]
	for i in range(row.size()-1,-1,-1):
		if installed(r,row[i]): return i+1
	return 0

static func level(r:Dictionary) -> int:
	var total:=1
	for i in CHAINS.size(): total+=rank_of(r,i)
	return total

static func next_plan(r:Dictionary,part:int) -> int:
	var row:Array=CHAINS[part]
	return row[mini(rank_of(r,part),row.size()-1)]

static func previous(index:int) -> int:
	for chain in CHAINS:
		var n:int=chain.find(index)
		if n>0: return chain[n-1]
	return -1

static func missing(r:Dictionary,recipe:Array) -> String:
	for k in recipe[4]:
		var gap:int=recipe[4][k]-available(r,k)
		if gap>0: return "缺少%s ×%d"%[Inv.title(k),gap]
	return ""

static func ready(r:Dictionary,recipe:Array) -> bool:
	var index:=RECIPES.find(recipe)
	if index<0 or installed(r,index): return false
	var prior:=previous(index)
	if prior>=0 and not installed(r,prior): return false
	return missing(r,recipe)==""

static func restore(r:Dictionary,stats:Dictionary) -> void:
	# Numeric bonuses in an old save have already been applied. Derive only
	# display levels, inventory geometry and permanent knowledge here.
	if not stats.has("blueprints") or stats.blueprints is not Array: stats.blueprints=[]
	if not r.has("blueprints") or r.blueprints is not Array: r.blueprints=[]
	if r.get("wide_rack",false) and "wide_rack" not in r.fits: r.fits.append("wide_rack")
	if "wide_rack" in r.fits or "rack" in r.fits: r.rack=true
	if r.rack and "rack" not in r.fits: r.fits.append("rack")
	if "wide_rack" in r.fits: r.wide_rack=true
	for key in r.fits+stats.blueprints:
		if key not in r.blueprints: r.blueprints.append(key)
	for key in r.blueprints:
		if key not in stats.blueprints: stats.blueprints.append(key)

static func brake(r:Dictionary) -> float: return BRAKING[rank_of(r,3)]
static func wear(r:Dictionary) -> float: return WEAR[rank_of(r,0)]
static func light(r:Dictionary) -> int: return LIGHT[rank_of(r,5)]

static func describe(r:Dictionary,part:int) -> String:
	var n:=rank_of(r,part)
	var m:=mini(n+1,CHAINS[part].size())
	match part:
		0:
			var cap:int=roundi(r.max_dur)
			return "车况上限 %d → %d   ·   损耗 %d%% → %d%%"%[cap,cap+[20,20,25,0][n],roundi(WEAR[n]*100),roundi(WEAR[m]*100)]
		1:
			var cruise:=C.CRUISE+(3.0 if Inv.weapon(r).is_empty() else 0.0)
			var sprint:=C.SPRINT+(5.0 if Inv.weapon(r).is_empty() else 0.0)
			return "巡航 %d → %d   ·   冲刺 %d → %d km/h"%[cruise+DRIVE_CRUISE[n],cruise+DRIVE_CRUISE[m],sprint+DRIVE_SPRINT[n],sprint+DRIVE_SPRINT[m]]
		2:
			var cells:=[0,6,12,15,20]
			return "%d → %d 格    ·    承重 %d → %d kg"%[cells[n],cells[m],r.cargo_cap if n else 0,r.cargo_cap+[0,8,5,5,0][n]]
		3: return "每秒减速   %d → %d km/h"%[BRAKING[n],BRAKING[m]]
		4:
			var relative:=[100,45,32,19]
			return "遇袭概率为基础的 %d%% → %d%%"%[relative[n],relative[m]]
		5: return "夜间有效照明   %d → %d m"%[LIGHT[n],LIGHT[m]]
		6: return "每块废铁修复   %d → %d 车况"%[20+r.repairs,20+r.repairs+[10,8,12,0][n]]
	return ""

static func install(r:Dictionary, index:int) -> String:
	if index<0 or index>=RECIPES.size(): return "无此方案"
	var recipe:Array=RECIPES[index]
	var key:String=recipe[0]
	if installed(r,index): return "本轮已完成这项改装"
	var prior:=previous(index)
	if prior>=0 and not installed(r,prior): return "先安装"+RECIPES[prior][2]
	var error:=Inv.pay_near_bike(r,recipe[4])
	if error!="": return error
	r.fits.append(key)
	if not r.has("blueprints"): r.blueprints=[]
	if key not in r.blueprints: r.blueprints.append(key)
	match key:
		"frame_brace","frame2","frame3":
			var gain:=25 if key=="frame3" else 20
			r.max_dur+=gain
			r.dur+=gain
		"rack": r.rack=true
		"rack3","rack4": r.cargo_cap+=5
		"patch2": r.repairs+=8
		"patch3": r.repairs+=12
		"wide_rack":
			r.cargo_cap+=8
			r.wide_rack=true
		"patch": r.repairs+=10
		"fast": r.reload_factor*=0.85
		"broadhead": r.weak_factor*=1.15
		"flask": r.water_factor*=0.85
		"sort": r.search_factor*=0.80
		"strap": r.cap+=3
		"watch": r.warning+=35
		"sway","brace","quiver","aid": r[key]=true
	return ""
