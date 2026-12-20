extends RefCounted
## 有地名不等于有路。只记录现场读过的路段，改道也只允许经过这些路段。
enum { HIDDEN, UNKNOWN, HEARD, FOUND, VISITED }
const RISK := ["低险", "中险", "高险"]
# 危险等级、远处传闻、确认后的功能。未知地点不查询这张表里的资源描述。
const STOPS := {
	"start":[0,"西边的里程碑", "出发点 · 可折返"],
	"shop":[0,"卷帘门下透出冷光", "饮水与干粮"],
	"parts":[0,"路边棚屋有油迹", "修理材料与弩具"],
	"fork":[0,"旧路牌上的车辙", "核对岔路与方向"],
	"trader":[0,"红棚下有人声", "交易 · 打听路况"],
	"house":[0,"屋檐下挂着旧衣裳", "翻找布料与药草"],
	"clinic":[1,"白墙里有股药味", "两层医疗楼 · 可原门撤离"],
	"short":[1,"河滩留下了车辙", "东行近道 · 补给少"],
	"depot":[2,"铁皮门后有抓挠声", "精密改装件 · 多只守卫"],
	"east":[1,"候车厅还亮着灯", "两层客站 · 补给与情报"],
	"ridge":[1,"高处有面红旗", "观察路况 · 查找弩具"],
	"span":[0,"高架水罐滴着水", "蓄水处 · 适合休整"],
	"ravine":[2,"雾里传来汽笛声", "渡船货舱 · 最早封路"],
	"horizon":[1,"公路尽头有辆大车", "第一章出口 · 搜客车后向东骑行"],
}
const TRUNK := ["start","shop","parts","fork"]

static func risk(id: String) -> int:
	return STOPS[id][0] if id in STOPS else 0

static func edge(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a

static func state(w: Dictionary, id: String) -> int:
	return w.known.get(id,HIDDEN)

static func name_of(w: Dictionary, id: String) -> String:
	if state(w,id) >= FOUND: return w.nodes[id].name
	return "有传闻" if state(w,id)==HEARD else "未知地点"

static func initialize(w: Dictionary, memory: Array = []) -> void:
	w.known = {"start":VISITED}
	w.roads = {}
	w.hub = "start"
	w.options = []
	w.memory = memory.duplicate()
	w.signed = false

static func knows_road(w: Dictionary, a: String, b: String) -> bool:
	return w.roads.has(edge(a,b))

static func mark(w: Dictionary, id: String, rank: int) -> void:
	if id not in w.nodes: return
	if id in w.memory: rank = maxi(rank, FOUND)
	w.known[id] = maxi(state(w, id), rank)
	if rank >= FOUND and id not in w.memory: w.memory.append(id)

static func opened(w: Dictionary, a: String, b: String) -> void:
	if a in w.nodes and b in w.nodes[a].links:
		w.roads[edge(a,b)] = true

static func _hint(hub: String, id: String) -> int:
	if id in TRUNK: return FOUND
	if hub == "fork":
		if id == "house": return UNKNOWN
		if id == "short": return HEARD
		return FOUND
	if id in ["depot","clinic","horizon","ridge","ravine"]: return HEARD
	return FOUND

static func survey(w: Dictionary, hub: String, confirm: bool = false) -> Array:
	# 先标尚未到达的邻居。前一站仍在已走路线内，不占新线索名额。
	var before: Dictionary = w.known.duplicate()
	var order: Array = []
	for visited in [false, true]:
		for id in w.nodes[hub].links:
			if (state(w,id)==VISITED) == visited and id != w.prev:
				order.append(id)
	if w.prev in w.nodes[hub].links: order.append(w.prev)
	# If the old ferry spur leaves at the shed, the fork's westbound sign still points to it.
	if hub == "fork" and "ravine" not in order and "ravine" in w.nodes.parts.links:
		order.push_front("ravine")
		if state(w,"parts") >= VISITED: opened(w,"parts","ravine")
	w.hub = hub
	w.options = order.slice(0,4)
	var revealed: Array = []
	for id in w.options:
		opened(w,hub,id)
		mark(w,id, FOUND if confirm else _hint(hub,id))
		if before.get(id,HIDDEN) < state(w,id): revealed.append(id)
	return revealed

static func read_sign(w: Dictionary) -> Array:
	w.signed = true
	mark(w,"fork",FOUND)
	opened(w,"parts","fork")
	return survey(w,"fork")

static func arrive(w: Dictionary, id: String) -> Array:
	mark(w,id,VISITED)
	opened(w,w.prev,id)
	w.nodes[id].seen = true
	if not w.signed and id in TRUNK and id!="fork": return []
	if id == "fork" and state(w,"parts")>=VISITED: opened(w,"parts","fork")
	if id=="fork": w.signed=true
	return survey(w,id)

static func investigate(w: Dictionary, source: String) -> Array:
	# 只有实际抵达才能辨认其相邻道路，不能通过点地图反复向外揭示。
	if source != w.node or not w.edge.is_empty() or not w.signed: return []
	return survey(w,source,true)

static func visible(w: Dictionary, id: String) -> bool:
	return state(w,id)>=FOUND or id in w.options or id in w.edge

static func selectable(w: Dictionary, id: String) -> bool:
	return state(w,id)==VISITED or id in w.options or id in w.edge or (id=="fork" and w.signed)

static func may_ride(w: Dictionary, a: String, b: String) -> bool:
	return knows_road(w,a,b) or (a in TRUNK and b in TRUNK)

static func restore(w: Dictionary, has_map: bool, memory: Array) -> void:
	if w.has("known"): return
	# 旧版活档保留原图、边上偏移、已探索状态与容器。不在路中插入新节点。
	initialize(w,memory)
	for id in w.nodes:
		if w.nodes[id].seen: mark(w,id,VISITED)
	mark(w,w.node,VISITED)
	for pair in w.edges:
		if state(w,pair[0])==VISITED and state(w,pair[1])==VISITED: opened(w,pair[0],pair[1])
	if not w.edge.is_empty():
		opened(w,w.edge[0],w.edge[1])
		for id in w.edge: mark(w,id,FOUND)
	if has_map:
		w.signed=true
		if w.node in TRUNK and w.node!="fork": read_sign(w)
		else: survey(w,w.node)
		if not w.edge.is_empty(): w.path = [w.edge[1 if w.dir>0 else 0]]
		else: w.path = []
		w.target = w.path[0] if not w.path.is_empty() else ""
		w.preview=""
