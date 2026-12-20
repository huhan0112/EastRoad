extends RefCounted
## 东坐标只决定雾线，骑行、导航、往返成本一律用道路里程。
## pos 是以公里为单位的二维坐标。图面按分区缩放，地标的纵向位置保存在 lane。
const Chart := preload("res://escape/atlas/chart.gd")
const EPS := 0.00000001
const Rules := preload("res://escape/rules.gd")
const Intel := preload("res://escape/atlas/intel.gd")
const FRONT_KM := Rules.FRONT
const CRUISE := Rules.CRUISE
const PHASES := ["平静", "活跃", "预警", "暴动"]
const SPANS := [720.0, 480.0, 180.0, 300.0]
const RATES := [0.6, 2.4, 3.6, 8.0]
const WEST := -1.5

var chart: RefCounted

func _place(w: Dictionary, id: String, title: String, x: float, lane: float) -> void:
	w.nodes[id] = {
		"name": title, "east": x, "pos": Vector2(x, lane * 0.18), "lane": lane,
		"seen": id == "start", "links": {}, "danger": id == "ravine",
	}

func _road(w: Dictionary, a: String, b: String, extra: float = 0.0) -> void:
	# 全部无向道路按西、东顺序存一次，两个方向读同一里程。
	var pa: Vector2 = w.nodes[a].pos
	var pb: Vector2 = w.nodes[b].pos
	var km := snappedf(pa.distance_to(pb) + extra, 0.001)
	km = maxf(km, float(w.nodes[b].east) - float(w.nodes[a].east))
	w.nodes[a].links[b] = km
	w.nodes[b].links[a] = km
	w.edges.append([a, b])

func generate(seed_value: int, memory: Array = []) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := {
		"seed": seed_value, "nodes": {}, "edges": [], "dir": 1, "total": 0.0,
		"node": "start", "prev": "", "target": "fork", "path": ["shop", "parts", "fork"],
		"edge": [], "offset": 0.0, "preview": "", "blocked": false,
		"map_located": false, "map_legend": false, "map_eta": false,
	}
	# 正南/正北两条路交换，西侧洼地的出口、东侧联络道也会变化。
	var side := -1.0 if rng.randi_range(0, 1) else 1.0
	var fork_x := rng.randi_range(985, 1030) / 1000.0
	var merge_x := rng.randi_range(1920, 2030) / 1000.0
	_place(w, "start", "西口", 0.0, 0.0)
	_place(w, "parts", "旧修理棚", rng.randi_range(650, 725) / 1000.0, 0.0)
	_place(w, "fork", "岔路口", fork_x, 0.0)
	# 旧渡口的地势确实更靠西，暴动中最先失去。没有与世界坐标矛盾的额外倒计时。
	_place(w, "ravine", "旧渡口", rng.randi_range(-655, -460) / 1000.0, -side * 1.05)
	_place(w, "trader", "红棚集市", rng.randi_range(1230, 1300) / 1000.0, side * 0.93)
	_place(w, "clinic", "旧诊所", rng.randi_range(1550, 1620) / 1000.0, side * 1.16)
	_place(w, "short", "干河床", rng.randi_range(1410, 1540) / 1000.0, -side * 0.73)
	_place(w, "east", "东线客站", merge_x, 0.0)
	_place(w, "ridge", "风脊", rng.randi_range(2480, 2690) / 1000.0, side * 1.05)
	_place(w, "span", "水塔", rng.randi_range(2500, 2710) / 1000.0, -side * 0.82)
	_place(w, "horizon", "远东公路", rng.randi_range(3190, 3480) / 1000.0, 0.0)
	_place(w, "shop", "路边商店", rng.randi_range(417, 452) / 1000.0, 0.0)
	_place(w, "house", "旧民居", rng.randi_range(1330, 1390) / 1000.0, 0.0)
	_place(w, "depot", "货运中心", rng.randi_range(1710, 1810) / 1000.0, -side * 1.08)
	_road(w, "start", "shop")
	_road(w, "shop", "parts")
	_road(w, "parts", "fork")
	_road(w, "ravine", "parts" if rng.randi_range(0, 1) else "fork", 0.034)
	_road(w, "fork", "trader", rng.randf_range(0.045, 0.095))
	_road(w, "trader", "clinic", rng.randf_range(0.045, 0.095))
	_road(w, "clinic", "east", rng.randf_range(0.085, 0.150))
	_road(w, "fork", "short", rng.randf_range(0.0, 0.018))
	_road(w, "short", "east", rng.randf_range(0.0, 0.018))
	_road(w, "east", "ridge", rng.randf_range(0.1, 0.22))
	_road(w, "ridge", "horizon", rng.randf_range(0.05, 0.12))
	_road(w, "east", "span", rng.randf_range(0.0, 0.05))
	_road(w, "span", "horizon", rng.randf_range(0.0, 0.025))
	# 绕过东线口的山道会从其中一条支路分出，改变最短路与撤回选择。
	if rng.randi_range(0, 1):
		_road(w, "clinic", "ridge", rng.randf_range(0.025, 0.12))
	else:
		_road(w, "short", "span", rng.randf_range(0.025, 0.12))
	_road(w, "fork", "house", 0.037)
	_road(w, "trader", "house", 0.018)
	_road(w, "house", "clinic", 0.035)
	_road(w, "short", "depot", 0.015)
	_road(w, "depot", "east", 0.036)
	_road(w, "depot", "span", 0.045)
	Intel.initialize(w, memory)
	return w

func phase_index(now: float) -> int:
	var t := maxf(now, 0.0)
	if t < SPANS[0]: return 0
	t -= SPANS[0]
	if t < SPANS[1]: return 1
	t -= SPANS[1]
	if t < SPANS[2]: return 2
	return 3

func phase(now: float) -> String:
	return PHASES[phase_index(now)]

func phase_left(now: float) -> float:
	var t := maxf(now, 0.0)
	if t < SPANS[0]: return SPANS[0] - t
	t -= SPANS[0]
	if t < SPANS[1]: return SPANS[1] - t
	t -= SPANS[1]
	if t < SPANS[2]: return SPANS[2] - t
	t -= SPANS[2]
	return maxf(0.0, SPANS[3] - t)

func fog(now: float) -> float:
	var t := maxf(0.0, now)
	var x := WEST
	for i in 3:
		var span := minf(t, SPANS[i])
		x += span * RATES[i] / 3600.0
		t -= span
		if t <= 0.0:
			break
	if t > 0.0:
		x += t * RATES[3] / 3600.0
	# 以亚毫米精度清理阶段积分误差，确保整米处的节点在 ETA 归零时确实封路。
	return roundf(x * 1.0e12) / 1.0e12

func eta(x: float, now: float) -> float:
	# 从开场坐标反解绝对抵达时间，最后减去当前活动秒。跨周期不逐帧累加。
	if x <= fog(now):
		return 0.0
	var distance := maxf(0.0, x - WEST)
	var time := 0.0
	for i in 3:
		var span_km: float = RATES[i] * SPANS[i] / 3600.0
		if distance <= span_km:
			time += distance * 3600.0 / RATES[i]
			return maxf(0.0, time - maxf(0.0, now))
		distance -= span_km
		time += SPANS[i]
	time += distance * 3600.0 / RATES[3]
	return maxf(0.0, time - maxf(0.0, now))

func east(w: Dictionary) -> float:
	if w.edge.is_empty():
		return w.nodes[w.node].east
	var a: Dictionary = w.nodes[w.edge[0]]
	var b: Dictionary = w.nodes[w.edge[1]]
	return lerpf(a.east, b.east, w.offset / a.links[w.edge[1]])

func current_fog(_w: Dictionary, now: float) -> float:
	# 跨路段连续。骑行、建筑、睡眠的死亡线都取 east(w) <= current_fog(w, now)。
	return fog(now)

func is_swallowed(w: Dictionary, id: String, now: float) -> bool:
	return not w.nodes.has(id) or w.nodes[id].east <= current_fog(w, now)

func _distance(w: Dictionary, id: String) -> float:
	if w.edge.is_empty():
		if id == w.node:
			return 0.0
		return w.nodes[w.node].links.get(id, INF)
	if id == w.edge[0]:
		return w.offset
	if id == w.edge[1]:
		return w.nodes[w.edge[0]].links[id] - w.offset
	return INF

func distance_to(w: Dictionary, id: String) -> float:
	var km := _distance(w, id)
	if km == INF or km == 0.0:
		return km
	return km if (w.nodes[id].east - east(w)) * w.dir > 0 else -km

func near(w: Dictionary, limit_km: float = 0.025) -> String:
	if w.edge.is_empty():
		return w.node if limit_km >= 0.0 else ""
	var dl: float = w.offset
	var dr := _distance(w, w.edge[1])
	if minf(dl, dr) > limit_km:
		return ""
	return w.edge[0] if dl < dr else w.edge[1]

# 同一东坐标可能位于渡口支路。教学物件只在这段公路上有效。
func on_west_road(w: Dictionary) -> bool:
	if w.edge.is_empty():
		return w.node in Intel.TRUNK
	return w.edge[0] in Intel.TRUNK and w.edge[1] in Intel.TRUNK

func can_park(w: Dictionary, id: String, now: float) -> bool:
	return Intel.visible(w, id) and not is_swallowed(w, id, now)

func parking_nodes(w: Dictionary, now: float) -> Array:
	var result: Array = []
	for id in w.nodes:
		if can_park(w, id, now): result.append(id)
	return result

func location(w: Dictionary) -> String:
	var here := near(w)
	if here != "" and (not w.signed or Intel.state(w,here)>=Intel.FOUND):
		return w.nodes[here].name
	if w.signed and not w.edge.is_empty() and Intel.state(w,w.edge[1 if w.dir>0 else 0]) < Intel.FOUND:
		return "未探明的支路"
	if "ravine" in w.edge:
		return "渡口支路"
	if on_west_road(w):
		return "西段公路"
	if "clinic" in w.edge or "trader" in w.edge:
		return "旧镇公路"
	if "short" in w.edge:
		return "干河便道"
	return "东段公路"

func _options(w: Dictionary, direction: int) -> Array:
	if not w.edge.is_empty():
		return [w.edge[1 if direction == 1 else 0]]
	var options := []
	for id in w.nodes[w.node].links:
		if Intel.may_ride(w, w.node, id) and (w.nodes[id].east - east(w)) * direction > 0.0:
			options.append(id)
	return options

func _next(w: Dictionary) -> String:
	if not w.path.is_empty():
		return w.path[0]
	var choices := _options(w, w.dir)
	if choices.size() == 1:
		return choices[0]
	# 西返默认沿教学公路，不误入有雾的支路。
	choices.erase("ravine")
	return choices[0] if choices.size() == 1 else ""

func navigation(w: Dictionary) -> String:
	if w.blocked:
		return "雾已封路 · 改道"
	if w.node=="horizon" and w.edge.is_empty() and w.dir>0 and w.path.is_empty():
		return "第一章出口 · 向东骑至关卡"
	var next := _next(w)
	if next == "":
		return "打开地图选路" if not _options(w, w.dir).is_empty() else "路尽 · 掉头"
	if next not in w.nodes: return "路线失效 · 重新选路"
	var km := _distance(w, next)
	if not is_finite(km) or km<0 or km>1.0e4: return "路线失效 · 重新选路"
	var arrow := "向东" if w.nodes[next].east > east(w) else "向西"
	if w.edge.is_empty() and _options(w, w.dir).size() > 1 and absf(w.nodes[next].lane) > 0.0:
		arrow = "上岔" if w.nodes[next].lane < 0.0 else "下岔"
	if Intel.state(w,next)<Intel.FOUND:
		return arrow + " · " + (Intel.name_of(w,next) if w.signed else "沿公路骑行")
	return "%s · %s %d m" % [arrow, w.nodes[next].name, ceili(km * 1000.0 - EPS)]

func _stop(arrived: String, reason: String) -> Dictionary:
	return {"stop": true, "arrived": arrived, "reason": reason}

func _arrival(id: String, reason: String, revealed: Array) -> Dictionary:
	var info := _stop(id,reason)
	info.revealed = revealed
	return info

func turn(w: Dictionary, now: float) -> String:
	if east(w) <= current_fog(w, now):
		return "此处已被吞噬"
	var choices := _options(w, -w.dir)
	if choices.is_empty():
		return "这个方向没有公路"
	for i in range(choices.size() - 1, -1, -1):
		if is_swallowed(w, choices[i], now):
			choices.remove_at(i)
	if choices.is_empty():
		return "回程已被黑雾封死"
	var reverse: String = choices[0]
	if w.prev in choices:
		reverse = w.prev
	elif "ravine" in choices and choices.size() > 1:
		choices.erase("ravine")
		reverse = choices[0]
	w.dir = -w.dir
	w.preview = ""
	w.blocked = false
	w.path = [reverse]
	w.target = reverse
	# 过维修棚时可持续骑行，避免教学掉头后必须先取得地图才能回到路牌。
	if reverse in ["parts","shop"] and not w.signed:
		var chain: Array = Intel.TRUNK.filter(func(id): return id in w.nodes)
		if w.dir < 0: chain.reverse()
		for onward in chain.slice(chain.find(reverse)+1):
			if is_swallowed(w,onward,now): break
			w.target = onward
			w.path.append(onward)
	return ""

func advance(w: Dictionary, delta_km: float, now: float) -> Dictionary:
	if delta_km <= 0.0:
		return {}
	if east(w) <= current_fog(w, now):
		w.blocked = true
		return _stop("", "fog")
	var left := delta_km
	while left > 0.0:
		var next := _next(w)
		if next == "":
			return _stop("", "fork" if not _options(w, w.dir).is_empty() else "end")
		if next not in w.nodes: return _stop("","no_route")
		if w.edge.is_empty() and not Intel.may_ride(w,w.node,next):
			return _stop("", "no_route")
		if is_swallowed(w, next, now):
			w.blocked = true
			return _stop("", "fog")
		w.blocked = false
		var km := _distance(w, next)
		if not is_finite(km) or km <= 0.0:
			return _stop("", "no_route")
		w.dir = 1 if w.nodes[next].east > east(w) else -1
		if w.edge.is_empty():
			w.edge = [w.node, next] if w.dir == 1 else [next, w.node]
			w.offset = 0.0 if w.dir == 1 else km
		if left + EPS < km:
			w.offset += w.dir * left
			w.total += left
			return {}
		w.total += km
		left -= km
		w.prev = w.edge[0 if w.dir == 1 else 1]
		w.node = next
		var revealed := Intel.arrive(w,next)
		w.edge = []
		w.offset = 0.0
		if not w.path.is_empty():
			w.path.pop_front()
		if w.path.is_empty() and w.target == next:
			w.target = ""
			return _arrival(next, "fork" if next == "fork" else "destination", revealed)
		# 直穿教学公路不中断。渡口转入/转出及其它三岔路口均须实际停车。
		var junction: bool = w.nodes[next].links.size() >= 3
		if next in ["shop", "parts"]:
			junction = w.prev == "ravine" or "ravine" in w.path
		if not w.path.is_empty():
			w.dir = 1 if w.nodes[w.path[0]].east > east(w) else -1
		if junction:
			return _arrival(next, "fork", revealed)
		if w.path.is_empty():
			return _arrival(next, "end" if _options(w, w.dir).is_empty() else "destination", revealed)
	return {}

# 线段内车速和每个阶段内雾速都恒定。检查路段端点及跨过的每个阶段边界，
# 避免在暴动阶段已被追上、下个平静阶段又「穿雾抵达」的假路径。
func _clear(x0: float, x1: float, t0: float, t1: float) -> bool:
	if x0 <= fog(t0) or x1 <= fog(t1):
		return false
	if x1 <= x0 or t1 <= t0 or (x1 - x0) * 3600.0 >= 8.0 * (t1 - t0):
		return true
	var t := t0
	while t < t1:
		var step := phase_left(t)
		if step <= 0.0:
			return lerpf(x0, x1, (t - t0) / (t1 - t0)) > fog(t) and x1 > fog(t1)
		var next_t := minf(t1, t + step)
		if lerpf(x0, x1, (next_t - t0) / (t1 - t0)) <= fog(next_t):
			return false
		t = next_t
	return x1 > fog(t1)

func _search(w: Dictionary, now: float, seconds_per_km: float, check_fog: bool) -> Dictionary:
	# 路中重选时，临时起点只连当前道路的两个端点。绝不吸附到相邻的另一条路。
	var origin: String = w.node if w.edge.is_empty() else ""
	var dist := {origin: 0.0}
	var parent := {}
	var pending := [origin]
	while not pending.is_empty():
		var a: String = pending[0]
		for key in pending:
			if dist[key] < dist[a]:
				a = key
		pending.erase(a)
		if a != "" and a != origin and a != "fork" and Intel.state(w,a) < Intel.VISITED: continue
		var around: Array = w.edge if a == "" else w.nodes[a].links.keys()
		for b in around:
			if a != "" and not Intel.knows_road(w,a,b): continue
			if not Intel.visible(w,b): continue
			var km: float = _distance(w, b) if a == "" else w.nodes[a].links[b]
			if not is_finite(km) or km<0: continue
			var d: float = dist[a] + km
			if d >= dist.get(b, INF):
				continue
			var x0: float = east(w) if a == "" else w.nodes[a].east
			if check_fog and not _clear(x0, w.nodes[b].east, now + dist[a] * seconds_per_km, now + d * seconds_per_km):
				continue
			dist[b] = d
			parent[b] = a
			if b not in pending:
				pending.append(b)
	var routes := {}
	for id in dist:
		if id == "":
			continue
		var path := []
		var key: String = id
		while key != origin:
			path.push_front(key)
			key = parent[key]
		routes[id] = {"path": path, "km": dist[id], "seconds": dist[id] * seconds_per_km}
	return routes

func plans(w: Dictionary, now: float, speed: float) -> Dictionary:
	var seconds_per_km := 3600.0 / (speed if is_finite(speed) and speed > 0.01 else CRUISE)
	var routes := _search(w, now, seconds_per_km, true)
	var all_routes := _search(w, now, seconds_per_km, false)
	for id in all_routes:
		var route: Dictionary = routes.get(id, all_routes[id])
		route.id = id
		route.eta = eta(w.nodes[id].east, now)
		route.stay = route.eta - route.seconds
		route.error = ""
		if is_swallowed(w, id, now):
			route.error = "地点已被吞噬"
		elif route.path.is_empty():
			route.error = "已在此处"
		elif not Intel.selectable(w,id):
			route.error = "先回到相邻路口"
		elif not routes.has(id):
			route.error = "黑雾会先到达" if route.stay <= 0.0 else "途中会被黑雾截断"
		route.back = _return_limit(w, route, now, seconds_per_km)
		routes[id] = route
	return routes

# 求原路撤回时最迟可出发时间。西行段的返程会向东，暴动过去前可能曾被追上，
# 即使两个端点的余量仍大于零，途中也可能更早封路。
func _return_limit(w: Dictionary, route: Dictionary, now: float, seconds_per_km: float) -> float:
	var x0 := east(w)
	var back: float = eta(x0, now) - route.seconds * 2.0
	var remain: float = route.seconds
	var prev := ""
	for key in route.path:
		var d: float = _distance(w, key) if prev == "" else w.nodes[prev].links[key]
		var duration := d * seconds_per_km
		remain -= duration
		var x1: float = w.nodes[key].east
		var deadline := eta(x1, now)
		var travel: float = route.seconds + remain
		back = minf(back, deadline - travel)
		if x0 > x1 and deadline > 0.0 and (x0 - x1) * 3600.0 < 8.0 * duration:
			var t := now + deadline + phase_left(now + deadline)
			while fog(t) < x0:
				var step := phase_left(t)
				if step <= 0.0:
					t += (x0 - fog(t)) * 3600.0 / RATES[3]
					break
				var fraction := inverse_lerp(x1, x0, fog(t))
				back = minf(back, t - now - travel - duration * fraction)
				t += step
		prev = key
		x0 = x1
	return minf(route.stay, back)

func _follow(w: Dictionary, route: Dictionary) -> void:
	w.path = route.path.duplicate()
	w.dir = 1 if w.nodes[w.path[0]].east > east(w) else -1
	w.target = route.id
	w.preview = ""
	w.blocked = false

func select(w: Dictionary, target: String, now: float = 0.0, speed: float = CRUISE) -> String:
	if not w.nodes.has(target):
		return "无此地点"
	var routes := plans(w, now, speed)
	if target not in routes: return "还没有这条路线的情报"
	var route: Dictionary = routes[target]
	if route.error == "":
		_follow(w, route)
	return route.error

func allowed_targets(routes: Dictionary, step: String) -> Array:
	var ids := []
	for id in routes:
		if routes[id].error != "":
			continue
		if step == "choose" and id not in ["trader", "short", "house", "ravine"]:
			continue
		ids.append(id)
	if ids.is_empty() and step == "choose":
		return allowed_targets(routes, "")
	return ids

func _error(message: String) -> Dictionary:
	return {"event": "", "close": false, "error": message}

func action(w: Dictionary, id: String, now: float, speed: float, ctx: Dictionary) -> Dictionary:
	# 浮窗关闭属于系统层动作，教学遮罩也必须能退出且保留当前步骤。
	if id == "close":
		w.preview = ""
		w.map_legend = false
		w.map_eta = false
		w.map_located = false
		return {"event": "", "close": true, "error": ""}
	var step: String = ctx.get("step", "")
	var event := "choose" if id.begins_with("node_") else id
	if step != "" and (step != event or step not in ["locate", "legend", "eta", "choose", "confirm"]):
		return _error("先完成高亮步骤")
	match id:
		"cancel":
			w.preview = ""
			w.map_legend = false
			w.map_eta = false
			w.map_located = false
			return {"event": "", "close": id == "close", "error": ""}
		"locate", "legend", "eta":
			w.map_located = id == "locate"
			w.map_legend = id == "legend"
			w.map_eta = id == "eta"
		"confirm":
			var err := select(w, w.preview, now, speed)
			if not err.is_empty():
				return _error(err)
			w.map_eta = false
			w.map_legend = false
			w.map_located = false
		_:
			if not id.begins_with("node_"):
				return _error("请在图上选择地点")
			var key := id.trim_prefix("node_")
			var routes := plans(w, now, speed)
			if not routes.has(key):
				return _error("无此地点")
			if routes[key].error != "":
				return _error(routes[key].error)
			if key not in allowed_targets(routes, step):
				return _error("请选择高亮地点")
			w.preview = key
			w.map_located = false
			w.map_legend = false
			w.map_eta = false
	return {"event": event, "close": id == "confirm", "error": ""}

func draw(u, w: Dictionary, now: float, speed: float, ctx: Dictionary) -> void:
	if chart == null:
		chart = Chart.new()
	chart.draw(u, self, w, now, speed, ctx)
