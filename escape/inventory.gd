extends RefCounted

# 格子与质量只认物品实例。装备不占背包格，瞄具、握把随弩一起移动。
const Outfit = preload("res://escape/outfit.gd")
const BAG := Vector2i(5, 4)
const CARGO := Vector2i(3, 2)
const AUTO := Vector2i(-1, -1)
const GRADES := ["普通", "优秀", "稀有"]
const MODS := {"强弦": "伤害 +2", "快机": "装填 −15%", "轻身": "重量 −0.5 kg"}
const HEAL := {"water": 35, "food": 30, "med": 40, "bandage": 25, "herb": 8}
const VITALS := {
	"fish":{"food":42,"hp":4}, "sports":{"water":29,"sta":32},
	"tea":{"water":18,"fatigue":10}, "gauze":{"hp":20},
	"bar":{"food":18,"sta":25}, "tonic":{"hp":14,"fatigue":8}
}
const QUICK := ["water", "food", "med", "herb", "fish", "sports", "tea", "gauze", "bar", "tonic"]
const MATERIALS := ["scrap","gear","cloth","tool","bearing","wire","cell","oil","spring","chip"]
const PARTS := {"sight": "optic", "hide": "grip"}
# 名称、用途、单件质量（克）、每格上限、未旋转占地。弩裸重 1950 g，含一箭 2 kg。
const ITEMS := {
	"bow": ["轻弩", "单发弩 · 使用弩箭", 1950, 1, Vector2i(3, 2)],
	"bolt": ["弩箭", "轻弩弹药 · 每次装填 1 支", 50, 20, Vector2i.ONE],
	"water": ["水瓶", "饮用补充 35 水分", 500, 4, Vector2i.ONE],
	"food": ["干粮", "进食补充 30 饱食", 300, 5, Vector2i.ONE],
	"scrap": ["废铁", "在车旁维修车体或安装货架", 1000, 5, Vector2i.ONE],
	"cloth": ["布条", "配合废铁绑扎自行车货架", 100, 8, Vector2i.ONE],
	"tool": ["工具箱", "用于改装、货架或防盗系统", 2200, 1, Vector2i(1, 2)],
	"sight": ["简易瞄具", "装上轻弩，稳定瞄准散布 −15%", 200, 1, Vector2i.ONE],
	"med": ["急救包", "包扎伤口，恢复 40 生命", 1500, 1, Vector2i(2, 2)],
	"bandage": ["密封敷料", "可交给委托人，自用恢复 25 生命", 1500, 1, Vector2i(2, 2)],
	"hide": ["兽皮", "包裹弩柄，快速射击散布 −10%", 350, 4, Vector2i.ONE],
	"gear": ["齿轮", "停车按 V 改良装备或扩充货架", 450, 6, Vector2i.ONE],
	"bearing": ["精密轴承", "货运中心或渡船的精密件 · 用于改良传动与速射弩机", 2500, 1, Vector2i(2,2)],
	"herb": ["药草", "应急止血，恢复 8 生命", 100, 6, Vector2i.ONE],
	"beanie":["针织帽", "头部 · 减伤 3%，疲劳增长降低 12%", 120,1,Vector2i.ONE],
	"helmet":["工地安全帽","头部 · 受击减伤 12%",620,1,Vector2i(2,1)],
	"goggles":["夜巡护目镜","头部 · 弱点倍率提高 20%，搜索用时缩短 8%",240,1,Vector2i.ONE],
	"raincoat":["防雾外套","身体 · 减伤 7%，黑雾侵蚀降低 30%",680,1,Vector2i(2,2)],
	"plate":["铆钢护甲","身体 · 减伤 25%，步行速度降低 5%",2350,1,Vector2i(2,2)],
	"pockets":["多袋背心","身体 · 减伤 10%，搜索用时缩短 17%",900,1,Vector2i(2,2)],
	"glove":["劳保手套","手部 · 减伤 3%，搜索用时缩短 12%",170,1,Vector2i.ONE],
	"archer":["射手手套","手部 · 装填时间缩短 18%",190,1,Vector2i.ONE],
	"bracer":["铜环护臂","手部 · 减伤 4%，每箭基础伤害 +2",480,1,Vector2i(1,2)],
	"runner":["轻便跑鞋","足部 · 步行速度提高 10%，闪避少耗 2 体力",390,1,Vector2i(2,1)],
	"hiker":["登山靴","足部 · 减伤 4%，步速提高 7%，疲劳增长降低 15%",710,1,Vector2i(2,1)],
	"greaves":["钢头战靴","足部 · 减伤 10%，闪避少耗 5 体力",1100,1,Vector2i(2,1)],
	"fish":["沙丁鱼罐头","恢复 42 饱食、4 生命",380,3,Vector2i.ONE],
	"sports":["电解质饮料","恢复 29 水分、32 体力",450,3,Vector2i.ONE],
	"tea":["热茶","恢复 18 水分，减轻 10 疲劳",360,2,Vector2i.ONE],
	"gauze":["止血纱布","恢复 20 生命",110,4,Vector2i.ONE],
	"bar":["能量棒","恢复 18 饱食、25 体力",90,5,Vector2i.ONE],
	"tonic":["提神剂","恢复 14 生命，减轻 8 疲劳",180,3,Vector2i.ONE],
	"wire":["铜线圈","改装车灯或防盗装置",240,5,Vector2i.ONE],
	"cell":["方形电池","车灯供电与防盗改装",310,4,Vector2i.ONE],
	"oil":["润滑油","升级传动与快修工具",430,3,Vector2i.ONE],
	"spring":["钢弹簧","改良制动、车架与货架",320,4,Vector2i.ONE],
	"chip":["控制板","高级车灯与防盗改装",160,3,Vector2i.ONE],
	"watch":["旧怀表","红棚商人愿意高价收购，随身携带后与其交谈",90,3,Vector2i.ONE],
}

static func setup(r: Dictionary) -> void:
	r.merge({
		"bag": [], "cargo": [], "equip": [], "worn": [], "slot": 0, "rack": false,
		"cap": 15.0, "cargo_cap": 8.0, "quick": ["", "", "", "", ""],
		"hits": 0, "reload_factor": 1.0, "search_factor": 1.0, "repairs": 0,
		"max_hp": 100.0, "max_dur": 100.0, "item_serial": 0,
		"hp": r.get("max_hp", 100.0), "water": 25.0, "food": 75.0, "dur": 75.0,
	})
	for src in [r.bag, r.cargo, r.equip, r.worn]:
		for it in src:
			r.item_serial = maxi(r.item_serial, it.get("id", 0))
			for key in PARTS.values():
				r.item_serial = maxi(r.item_serial, it.get(key, {}).get("id", 0))

static func make(r: Dictionary, kind: String, n: int = 1, grade: int = 0, seed_value: int = 0) -> Dictionary:
	if not ITEMS.has(kind) or n <= 0:
		return {}
	r.item_serial = int(r.get("item_serial", 0)) + 1
	grade = Outfit.PARTS[kind][Outfit.GRADE] if kind in Outfit.PARTS else clampi(grade, 0, 2)
	var mods := []
	if kind == "bow" and grade:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value if seed_value else hash([r.get("seed", 0), r.item_serial, kind])
		var pool := MODS.keys()
		for k in grade:
			mods.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return {
		"id": r.item_serial, "kind": kind, "n": n, "x": -1, "y": -1,
		"rot": false, "grade": grade, "mods": mods, "loaded": int(kind == "bow"), "scope": false,
	}

static func title(kind: String) -> String:
	return ITEMS[kind][0] if ITEMS.has(kind) else "未知物品"

static func desc(kind: String) -> String:
	return ITEMS[kind][1] if ITEMS.has(kind) else ""

static func size_of(item: Dictionary) -> Vector2i:
	var s: Vector2i = ITEMS[item.kind][4]
	return Vector2i(s.y, s.x) if item.rot else s

static func limit(kind: String, r: Dictionary = {}) -> int:
	if kind=="bolt" and r.get("quiver",false): return 30
	return ITEMS[kind][3]

static func area(item: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(item.x, item.y), size_of(item))

static func grid(src: String, r: Dictionary = {}) -> Vector2i:
	if src == "cargo":
		if "rack4" in r.get("fits",[]): return Vector2i(5,4)
		if "rack3" in r.get("fits",[]): return Vector2i(5,3)
		if r.get("wide_rack", false): return Vector2i(4,3)
	return CARGO if src == "cargo" else BAG

static func used(items: Array) -> int:
	var cells := 0
	for it in items:
		cells += size_of(it).x * size_of(it).y
	return cells

static func grams(item: Dictionary) -> int:
	var g: int = ITEMS[item.kind][2]
	if item.kind == "bow":
		g += int(item.loaded) * int(ITEMS.bolt[2])
		if "轻身" in item.mods:
			g -= 500
		if item.scope:
			g += int(ITEMS.sight[2])
		if item.has("grip"):
			g += int(ITEMS.hide[2])
	return g * int(item.n)

static func weight(items: Array) -> float:
	var total := 0
	for it in items:
		if not it.is_empty():
			total += grams(it)
	return total / 1000.0

static func carried(r: Dictionary) -> float:
	return weight(r.bag) + weight(r.equip) + weight(r.get("worn",[]))

static func burden(r: Dictionary, riding: bool) -> float:
	var kg := carried(r)
	var capacity: float = r.cap
	if riding and r.rack:
		kg += weight(r.cargo)
		capacity += float(r.cargo_cap)
	return kg / maxf(capacity, 0.001)

static func speed_factor(r: Dictionary, riding: bool) -> float:
	var ratio := burden(r, riding)
	if ratio > 1.000001:
		return 0.7
	return 0.9 if ratio > 0.900001 else 1.0

static func count(items: Array, kind: String) -> int:
	var total := 0
	for it in items:
		if it.get("kind", "") == kind:
			total += int(it.n)
	return total

static func find_item(items: Array, id: int) -> Dictionary:
	for it in items:
		if it.get("id", -1) == id:
			return it
	return {}

static func weapon(r: Dictionary) -> Dictionary:
	if r.slot < 0 or r.slot >= r.equip.size():
		return {}
	return r.equip[r.slot]

static func damage(item: Dictionary, r: Dictionary = {}) -> float:
	if item.get("kind") != "bow":
		return 0.0
	return (9.0 if "强弦" in item.mods else 7.0) + Outfit.points(r,Outfit.ATTACK)

static func reload_for(r: Dictionary, item: Dictionary) -> float:
	var seconds := 1.4 * float(r.reload_factor) * Outfit.factor(r,Outfit.RELOAD)
	if r.hits >= 5:
		seconds *= 0.95
	if "快机" in item.get("mods", []):
		seconds *= 0.85
	return seconds

static func reload_time(r: Dictionary) -> float:
	return reload_for(r, weapon(r))

static func spread_for(item: Dictionary, stable: bool, r: Dictionary = {}) -> float:
	var factor:float=0.84 if r.get("sway",false) else 1.0
	if stable:
		return deg_to_rad(2.0) * (0.85 if item.get("scope", false) else 1.0)*factor
	return deg_to_rad(5.5) * (0.90 if item.has("grip") else 1.0)*factor

static func spread(r: Dictionary, stable: bool, distance: float = INF) -> float:
	var close_bonus := 0.70 if distance<215.0 and r.get("brace",false) else 1.0
	return spread_for(weapon(r), stable, r)*close_bonus

# 基于实际攻速、弱点倍率和承伤计算，不读取载具等级或车况。
static func power(r: Dictionary) -> int:
	var bow:=weapon(r)
	var attack:=0.0
	if not bow.is_empty():
		attack=damage(bow,r)*1.4/reload_time(r)*(0.75+0.25*Outfit.multiplier(r))
	var toughness:float=r.get("max_hp",100.0)/Outfit.factor(r,Outfit.DAMAGE_REDUCTION)
	return roundi(0.18*toughness+6.0*attack+2.0*(16-Outfit.dodge(r)))

static func compare(r: Dictionary, left: Dictionary, right: Dictionary) -> Dictionary:
	if left.is_empty() or right.is_empty() or left.kind != right.kind:
		return {}
	return {
		"damage": [damage(left,r), damage(right,r)],
		"reload": [reload_for(r, left), reload_for(r, right)],
		"weight": [weight([left]), weight([right])],
		"stable_spread": [spread_for(left, true,r), spread_for(right, true,r)],
	}

# 只复制随身、货架和装备，绝不复制世界或持有存档对象。成功才提交，失败连序号也不动。
static func _plan(r: Dictionary) -> Dictionary:
	var p := r.duplicate()
	for key in ["bag", "cargo", "equip", "worn"]:
		p[key] = r[key].duplicate(true)
	return p

static func _commit(r: Dictionary, p: Dictionary) -> void:
	# 射击流程可能还握着本次装填的武器引用；扣除弩箭时不能把它换成副本。
	var owned := {}
	for key in ["bag", "cargo", "equip", "worn"]:
		for old in r[key]:
			owned[old.id] = old
	for key in ["bag", "cargo", "equip", "worn"]:
		for i in p[key].size():
			var next: Dictionary = p[key][i]
			if owned.has(next.id):
				var live: Dictionary = owned[next.id]
				if live != next:
					live.clear()
					live.merge(next)
				p[key][i] = live
		r[key].assign(p[key])
	r.item_serial = p.item_serial
	r.slot = p.slot

static func _check(r: Dictionary, src: String) -> String:
	if src != "bag" and src != "cargo":
		return "不能放进这个位置"
	if src == "cargo" and not r.rack:
		return "先给自行车装上货架"
	return ""

static func _mass_error(r: Dictionary, src: String) -> String:
	var kg := carried(r) if src == "bag" else weight(r.cargo)
	var cap: float = r.cap if src == "bag" else r.cargo_cap
	if kg > cap * 1.2 + 0.000001:
		return "%s超重 · 需 %.2f kg，上限 %.2f kg" % ["随身" if src == "bag" else "货架", kg, cap * 1.2]
	return ""

static func _stackable(a: Dictionary, b: Dictionary) -> bool:
	if a.kind != b.kind or limit(a.kind) <= 1:
		return false
	# 带标记的练习箭和普通箭分开。未来任务标记也不能被自动合并吞掉。
	for k in a:
		if k not in ["id", "x", "y", "rot", "n"] and (not b.has(k) or a[k] != b[k]):
			return false
	return a.size() == b.size()

static func _vacant(items: Array, dims: Vector2i, rect: Rect2i) -> bool:
	if not Rect2i(Vector2i.ZERO, dims).encloses(rect):
		return false
	for other in items:
		if area(other).intersects(rect):
			return false
	return true

static func _fit(items: Array, dims: Vector2i, it: Dictionary) -> bool:
	var s := size_of(it)
	for turn in (1 if s.x == s.y else 2):
		s = size_of(it)
		for y in range(dims.y - s.y + 1):
			for x in range(dims.x - s.x + 1):
				if _vacant(items, dims, Rect2i(Vector2i(x, y), s)):
					it.x = x
					it.y = y
					items.append(it)
					return true
		it.rot = not it.rot
	return false

static func _insert(p: Dictionary, dst: String, it: Dictionary, at: Vector2i = AUTO) -> String:
	var items: Array = p[dst]
	var dims := grid(dst,p)
	var maximum := limit(it.kind,p)
	if at != AUTO:
		# 手动放置不得改变其他格子，合堆也必须整体放得下。
		var rect := Rect2i(at, size_of(it))
		if not Rect2i(Vector2i.ZERO, dims).encloses(rect):
			return "超出边界 · 试试旋转物品"
		for other in items:
			if area(other).intersects(rect):
				if not _stackable(other, it):
					return "该位置已被占用"
				if other.n + it.n > maximum:
					return "每格最多放 %d 件" % maximum
				other.n += it.n
				return ""
		if it.n > maximum:
			return "每格最多放 %d 件 · 双击自动分装" % maximum
		it.x = at.x
		it.y = at.y
		items.append(it)
		return ""
	if maximum > 1:
		for other in items:
			if other.n < maximum and _stackable(other, it):
				var add := mini(it.n, maximum - int(other.n))
				other.n += add
				it.n -= add
				if it.n == 0:
					return ""
	var remaining: int = it.n
	while remaining > 0:
		var part := it.duplicate(true)
		if remaining < it.n:
			p.item_serial += 1
			part.id = p.item_serial
		part.n = mini(maximum, remaining)
		if not _fit(items, dims, part):
			var free := dims.x * dims.y - used(items)
			var s := size_of(part)
			if free < s.x * s.y:
				return "格子不足 · 剩 %d 格，需要 %d 格" % [free, s.x * s.y]
			return "缺少连续 %d×%d 格 · 先整理" % [s.x, s.y]
		remaining -= part.n
	return ""

static func _claim(p: Dictionary, seen: Dictionary, it: Dictionary) -> bool:
	var id: int = it.get("id", 0)
	if id <= 0 or seen.has(id) or not ITEMS.has(it.get("kind", "")) or it.get("n", 0) < 1:
		return false
	seen[id] = true
	p.item_serial = maxi(p.item_serial, id)
	for kind in PARTS:
		var key: String = PARTS[kind]
		if it.has(key):
			var child: Dictionary = it[key]
			if it.n != 1 or it.kind != "bow" or child.kind != kind or child.n != 1 or not _claim(p, seen, child):
				return false
	return true

static func _validate(p: Dictionary, gains: Array) -> String:
	var seen := {}
	for list in [p.bag, p.cargo, p.equip, p.worn, gains]:
		for it in list:
			if not _claim(p, seen, it):
				return "物品无效或已在背包中"
	return ""

static func pay_near_bike(r: Dictionary, cost: Dictionary) -> String:
	var C = preload("res://escape/rules.gd")
	if r.mode=="inside" or r.speed>0 or absf(r.foot)>C.NEAR_BIKE: return "请先在车旁停稳"
	var plan := _plan(r)
	var err:=_validate(plan,[])
	if err: return err
	for k in cost:
		var n:int = cost[k]
		if k not in ITEMS or n<=0: return "改装需求无效"
		for where in ["bag","cargo"]:
			if where=="cargo" and not plan.rack: continue
			var items: Array=plan[where]
			for i in range(items.size()-1,-1,-1):
				if n==0: break
				if items[i].kind!=k: continue
				var use_n:=mini(n,items[i].n)
				items[i].n-=use_n
				n-=use_n
				if items[i].n<=0: items.remove_at(i)
		if n>0: return "%s还差 %d" % [title(k),n]
	_commit(r,plan)
	return ""

static func unload_materials(r:Dictionary) -> Dictionary:
	var C=preload("res://escape/rules.gd")
	var result:={"moved":0,"left":0,"error":""}
	if r.mode=="inside" or r.speed>0 or absf(r.foot)>C.NEAR_BIKE or not r.rack:
		result.error="需在车旁停稳并安装货架"
		return result
	var plan:=_plan(r)
	var error:=_validate(plan,[])
	if error!="":
		result.error=error
		return result
	for original in r.bag:
		if original.kind not in MATERIALS or original.get("protected",false) or original.get("quest",false): continue
		var qty:int=original.n
		for amount in range(qty,0,-1):
			var attempt:=_plan(plan)
			var source:=find_item(attempt.bag,original.id)
			var part:=source.duplicate(true)
			part.n=amount
			if amount==qty: attempt.bag.erase(source)
			else:
				source.n-=amount
				attempt.item_serial+=1
				part.id=attempt.item_serial
			error=_insert(attempt,"cargo",part)
			if not error: error=_mass_error(attempt,"cargo")
			if error: continue
			plan=attempt
			result.moved+=amount
			qty-=amount
			break
		result.left+=qty
	if result.moved: _commit(r,plan)
	if result.left: result.error="货架空间或承重不足，剩余 %d 件留在背包"%result.left
	elif not result.moved: result.error="随身没有可卸的改装材料"
	return result

static func _pay(p: Dictionary, cost: Dictionary) -> String:
	for kind in cost:
		var n: int = int(cost[kind])
		if not ITEMS.has(kind) or n < 0 or n != cost[kind]:
			return "物品或数量无效"
		var owned := count(p.bag, kind)
		if n > owned:
			return "%s不足 · 随身 %d / %d" % [title(kind), owned, n]
		for i in range(p.bag.size() - 1, -1, -1):
			if n == 0:
				break
			var it: Dictionary = p.bag[i]
			if it.kind == kind:
				var sub := mini(n, it.n)
				it.n -= sub
				n -= sub
				if it.n == 0:
					p.bag.remove_at(i)
	return ""

static func _deal(r: Dictionary, cost: Dictionary, gains: Array, dst: String) -> String:
	var err := _check(r, dst)
	if err:
		return err
	var p := _plan(r)
	err = _validate(p, gains)
	if err:
		return err
	err = _pay(p, cost)
	if err:
		return err
	for it in gains:
		err = _insert(p, dst, it.duplicate(true))
		if err:
			return err
	if not gains.is_empty():
		err = _mass_error(p, dst)
		if err:
			return err
	_commit(r, p)
	return ""

static func give(r: Dictionary, items: Array, to: String = "bag") -> String:
	return _deal(r, {}, items, to)

static func exchange(r: Dictionary, cost: Dictionary, gains: Array) -> String:
	return _deal(r, cost, gains, "bag")

static func take(r: Dictionary, from: Array, id: int, to: String = "bag") -> String:
	return place(r, "box", to, id, AUTO, false, from)

static func transfer(r: Dictionary, src: String, dst: String, id: int) -> String:
	if src == dst:
		return "物品已在这里"
	if dst == "equip" and src == "bag":
		return equip(r, id)
	return place(r, src, dst, id)

# 外部容器属于世界。传入原数组，只有成功放入之后才从中移除。
static func place(r: Dictionary, src: String, dst: String, id: int, at: Vector2i = AUTO,
		rotate: bool = false, box: Array = [], preview: bool = false) -> String:
	var err := _check(r, dst)
	if err:
		return err
	if src not in ["box", "equip", "worn"]:
		err = _check(r, src)
		if err:
			return err
	var p := _plan(r)
	var source: Array = box if src == "box" else p[src]
	var it := find_item(source, id)
	if it.is_empty():
		return "物品已不在原处"
	var index := source.find(it)
	if src == "box":
		err = _validate(p, [it])
		if err:
			return err
		it = it.duplicate(true)
	else:
		source.remove_at(index)
		if src == "equip":
			_after_unequip(p, index)
	if rotate:
		it.rot = not it.rot
	err = _insert(p, dst, it, at)
	if err:
		return err
	if src != dst and not (src in ["equip","worn"] and dst == "bag"):
		err = _mass_error(p, dst)
		if err:
			return err
	if preview:
		return ""
	_commit(r, p)
	if src == "box":
		box.remove_at(index)
	return ""

static func _after_unequip(r: Dictionary, index: int) -> void:
	if r.slot<0: return
	if index < r.slot:
		r.slot -= 1
	r.slot = clampi(r.slot, 0, maxi(0, r.equip.size() - 1))

static func wear(r: Dictionary, id: int) -> String:
	var plan:=_plan(r)
	var it:=find_item(plan.bag,id)
	if it.get("kind","") not in Outfit.PARTS or it.n!=1: return "先选择一件随身装备"
	var err:=_validate(plan,[])
	if err!="": return err
	var previous:=Outfit.piece(plan,Outfit.PARTS[it.kind][Outfit.SLOT])
	plan.bag.erase(it)
	if not previous.is_empty():
		plan.worn.erase(previous)
		err=_insert(plan,"bag",previous)
		if err!="": return "无法换下"+title(previous.kind)+" · "+err
	it.x=-1
	it.y=-1
	plan.worn.append(it)
	_commit(r,plan)
	return ""

static func equip(r: Dictionary, id: int, slot: int = -1) -> String:
	var it := find_item(r.bag, id)
	if it.get("kind") != "bow":
		return "请先选择随身的轻弩"
	if slot == -1:
		slot = r.equip.size() if r.equip.size() < 2 else maxi(r.slot,0)
	if slot < 0 or slot > 1 or slot > r.equip.size():
		return "武器栏不可用"
	var idx: int = r.bag.find(it)
	if slot == r.equip.size():
		r.bag.remove_at(idx)
		r.equip.append(it)
	else:
		# 同尺寸交换，包括已旋转的弩。装填、配件及词条跟随原武器。
		var old: Dictionary = r.equip[slot]
		old.x = it.x
		old.y = it.y
		old.rot = it.rot
		r.bag[idx] = old
		r.equip[slot] = it
	it.x = -1
	it.y = -1
	r.slot = slot
	return ""

static func drop(r: Dictionary, src: String, id: int) -> Dictionary:
	if src != "equip" and _check(r, src) != "":
		return {}
	var it := find_item(r[src], id)
	if not it.is_empty():
		var idx: int = r[src].find(it)
		r[src].remove_at(idx)
		if src == "equip":
			_after_unequip(r, idx)
		it.x = -1
		it.y = -1
	return it

static func rotate_item(r: Dictionary, src: String, id: int) -> String:
	if src not in ["bag", "cargo"]:
		return "只能旋转背包或货架物品"
	var it := find_item(r[src], id)
	if it.is_empty():
		return "物品已不在原处"
	return place(r, src, src, id, Vector2i(it.x, it.y), true)

# attach 用随身配件，detach 退回同一实例。两者都可指定背包或装备中的弩。
static func modify(r: Dictionary, bow_id: int, kind: String, attach: bool, part_id: int = 0) -> String:
	if not PARTS.has(kind):
		return "配件不兼容"
	var p := _plan(r)
	var bow := find_item(p.equip, bow_id)
	if bow.is_empty():
		bow = find_item(p.bag, bow_id)
	if bow.get("kind") != "bow":
		return "请先装备或选中一把轻弩"
	var key: String = PARTS[kind]
	if bow.has(key) == attach:
		return "已安装%s" % title(kind) if attach else "还没有安装%s" % title(kind)
	if attach:
		var part := {}
		for it in p.bag:
			if it.kind == kind and (part_id == 0 or it.id == part_id):
				part = it
				break
		if part.is_empty():
			return "随身缺少%s" % title(kind)
		if part.n > 1:
			part.n -= 1
			part = part.duplicate(true)
			part.n = 1
			p.item_serial += 1
			part.id = p.item_serial
		else:
			p.bag.erase(part)
		part.x = -1
		part.y = -1
		bow[key] = part
	else:
		var err := _insert(p, "bag", bow[key])
		if err:
			return err
		bow.erase(key)
	bow.scope = bow.has("optic")
	_commit(r, p)
	return ""

static func restore_amount(r: Dictionary, kind: String) -> int:
	return int(HEAL.get(kind,0)) + (8 if kind in ["med","herb","bandage"] and r.get("aid",false) else 0)

static func use(r: Dictionary, id: int) -> String:
	var it := find_item(r.bag, id)
	if it.is_empty():
		return "随身没有这件物品"
	if it.kind == "bow":
		return equip(r, id)
	if PARTS.has(it.kind):
		return modify(r, weapon(r).get("id", 0), it.kind, true, id)
	if it.kind in Outfit.PARTS: return wear(r,id)
	if it.kind in VITALS:
		if r.hp<=0: return "旅程已结束"
		var changed:=false
		for stat in VITALS[it.kind]:
			var top:float=r.max_hp if stat=="hp" else (r.get("max_sta",100.0) if stat=="sta" else 100.0)
			var current:float=r.get(stat,top if stat!="fatigue" else 0.0)
			var value:float=clampf(current+VITALS[it.kind][stat]*(-1.0 if stat=="fatigue" else 1.0),0,top)
			if not is_equal_approx(value,current):
				r[stat]=value
				changed=true
		if not changed: return "当前无需使用"+title(it.kind)
		it.n-=1
		if it.n==0: r.bag.erase(it)
		return ""
	if not HEAL.has(it.kind):
		return desc(it.kind)
	if r.hp <= 0:
		return "旅程已结束"
	var stat: String = it.kind if it.kind in ["water", "food"] else "hp"
	var cap: float = r.max_hp if stat == "hp" else 100.0
	if r[stat] >= cap:
		return "%s已满，无需使用" % {"water":"水分", "food":"饱食", "hp":"生命"}[stat]
	r[stat] = minf(cap, float(r[stat]) + float(restore_amount(r,it.kind)))
	it.n -= 1
	if it.n == 0:
		r.bag.erase(it)
	return ""

# 整理采用最大块优先的回溯。20 格棋盘以位掩码记忆失败分支，碎片格也能利用。
static func _pack(items: Array, dims: Vector2i, index: int, occupied: int, failed: Dictionary) -> bool:
	if index == items.size():
		return true
	var state := (occupied << 5) | index
	if failed.has(state):
		return false
	var it: Dictionary = items[index]
	it.rot = false
	var size := size_of(it)
	for turn in (1 if size.x == size.y else 2):
		it.rot = turn == 1
		size = size_of(it)
		var footprint := 0
		for k in size.y:
			footprint |= ((1 << size.x) - 1) << (k * dims.x)
		for y in range(dims.y - size.y + 1):
			for x in range(dims.x - size.x + 1):
				var mask := footprint << (y * dims.x + x)
				if occupied & mask:
					continue
				it.x = x
				it.y = y
				if _pack(items, dims, index + 1, occupied | mask, failed):
					return true
	failed[state] = true
	return false

static func arrange(r: Dictionary, src: String = "bag") -> String:
	var err := _check(r, src)
	if err:
		return err
	var ordered: Array = r[src].duplicate(true)
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := size_of(a)
		var right := size_of(b)
		if left.x * left.y != right.x * right.y:
			return left.x * left.y > right.x * right.y
		return a.kind < b.kind if a.kind != b.kind else a.id < b.id)
	var result := []
	for it in ordered:
		if limit(it.kind) > 1:
			for other in result:
				if _stackable(other, it):
					var add := mini(it.n, limit(it.kind,r) - int(other.n))
					other.n += add
					it.n -= add
					if it.n == 0:
						break
		if it.n > 0:
			result.append(it)
	var dims := grid(src,r)
	if used(result) > dims.x * dims.y or not _pack(result, dims, 0, 0, {}):
		return "无法整理出连续空间"
	r[src].assign(result)
	return ""
