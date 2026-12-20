extends RefCounted
## 地图不推进世界。位置、雾线和预览取自同一套路段数据。
const Intel := preload("res://escape/atlas/intel.gd")
const Print := preload("res://escape/atlas/terrain.gd")
const PANEL := Rect2(24, 88, 1152, 518)
const MAP := Rect2(38, 144, 784, 352)
const LEGEND := Rect2(38, 501, 784, 38)
const LOCATE := Rect2(697, 99, 125, 34)
const ETA := Rect2(850, 202, 298, 104)
const CONFIRM := Rect2(954, 549, 194, 40)
const INK := Color("121e25")
const PANEL_IN := Color("1c2c34")
const METAL := Color("43555c")
const PAPER := Color("f5edda")
const SOFT := Color("9fb3b4")
const GOLD := Color("ffbf64")
const MINT := Color("71d9bd")
const RED := Color("ff7869")
const MIST := Color("b0a9c9")
const GUIDE := {
	"locate": "点「定位」找到车和前方的岔路口",
	"legend": "点图例，认清传闻与黑雾封路",
	"eta": "点时间表，比较骑行和黑雾抵达时间",
	"choose": "点选亮起的路标 · 问号也可以去探路",
	"confirm": "核对路线后点「确认路线」",
}
var art := Print.new()

func _duration(seconds: float) -> String:
	if not is_finite(seconds) or seconds>1.0e8: return "待确认"
	var sec := ceili(maxf(seconds, 0.0))
	return "%02d:%02d" % [floori(sec / 60.0), sec % 60]

func _cut(c: CanvasItem, r: Rect2, ink: Color, line: Color) -> void:
	var a := r.position
	var b := r.end
	var pts := PackedVector2Array([a + Vector2(7, 0), Vector2(b.x, a.y), b - Vector2(0, 7),
			b - Vector2(7, 0), Vector2(a.x, b.y), a + Vector2(0, 7)])
	c.draw_colored_polygon(pts, ink)
	pts.append(pts[0])
	c.draw_polyline(pts, line, 1.0)

func _brackets(c: CanvasItem, rect: Rect2, ink: Color, arrow := false) -> void:
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var corner := rect.get_center() + rect.size * Vector2(sx, sy) * 0.5
			c.draw_line(corner, corner - Vector2(sx * 9, 0), ink, 2.0)
			c.draw_line(corner, corner - Vector2(0, sy * 9), ink, 2.0)
	if arrow:
		var p := Vector2(rect.get_center().x, rect.position.y - 3)
		# 顶部按钮的箭头放在下方，预留主界面顶栏。
		var dy := -7
		if rect.position.y < 110:
			p.y = rect.end.y + 3
			dy = 7
		c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-7, dy), p + Vector2(7, dy)]), ink)

func _x(w: Dictionary, km: float) -> float:
	# 同一折线投影用于雾、路口和骑手，新增地点的标签保持固定间隔。
	var last_x := 46.0
	var last_km := -1.5
	for p in [["ravine",85], ["start",127], ["shop",211], ["parts",295], ["fork",379],
			["trader",425], ["house",467], ["short",483], ["clinic",526], ["depot",573],
			["east",600], ["horizon",772]]:
		if not w.nodes.has(p[0]): continue
		var x: float = p[1]
		var at: float = w.nodes[p[0]].east
		if km <= at: return remap(km,last_km,at,last_x,x)
		last_x = x
		last_km = at
	return last_x + (km - last_km)*124.0

func _point(w: Dictionary, id: String) -> Vector2:
	var node: Dictionary = w.nodes[id]
	return Vector2(roundf(_x(w, node.east)), 320.0 + signf(node.lane)*98.0)

func _player(w: Dictionary, x: float) -> Vector2:
	if w.edge.is_empty():
		return _point(w, w.node)
	var a := _point(w, w.edge[0])
	var b := _point(w, w.edge[1])
	return a.lerp(b, inverse_lerp(a.x, b.x, _x(w, x))).round()

func _tag(w: Dictionary, id: String) -> Rect2:
	var p := _point(w, id)
	var width := 90.0 if id=="horizon" else 78.0
	var above: bool = w.nodes[id].lane < 0 or (w.nodes[id].lane == 0 and w.nodes.ravine.lane > 0.0)
	return Rect2(p.x - width * 0.5, p.y + (-48 if above else 22), width, 26)

func _hit(w: Dictionary, id: String) -> Rect2:
	var p := _point(w, id)
	return _tag(w, id).merge(Rect2(p - Vector2(20, 20), Vector2(40, 40)))

func _grid(u) -> void:
	u.c.draw_texture_rect(art.paper, MAP, false)
	for x in range(54, 821, 48):
		u.box(Rect2(x, MAP.position.y, 1, MAP.size.y), Color("789e9b18"))
		for y in range(164, 496, 48):
			u.box(Rect2(x - 2, y, 5, 1), Color("9bbcb346"))
			u.box(Rect2(x, y - 2, 1, 5), Color("9bbcb346"))
	for y in range(164, 496, 48):
		u.box(Rect2(MAP.position.x, y, MAP.size.x, 1), Color("789e9b18"))
	# 罗盘与东向刻线
	var p := Vector2(785, 178)
	u.c.draw_arc(p, 18.0, 0.0, TAU, 32, Color("97b4a9a0"), 1.0)
	u.c.draw_colored_polygon(PackedVector2Array([p + Vector2(24, 0), p + Vector2(-6, -6), p, p + Vector2(-6, 6)]), GOLD)
	u.c.draw_colored_polygon(PackedVector2Array([p + Vector2(-22, 0), p + Vector2(-5, -4), p, p + Vector2(-5, 4)]), SOFT)
	u.box(Rect2(p.x, p.y - 21, 1, 13), SOFT)
	u.box(Rect2(p.x, p.y + 8, 1, 13), SOFT)
	u.txt("东", 777, 201, 12, PAPER, 16, 1)

func _chevron(c: CanvasItem, p: Vector2, direction: Vector2, color: Color) -> void:
	var d := direction.normalized()
	var side := d.orthogonal() * 4.0
	c.draw_polyline(PackedVector2Array([(p - d * 3 + side).round(), (p + d * 2).round(),
			(p - d * 3 - side).round()]), color, 2.0)

func _road(c: CanvasItem, a: Vector2, b: Vector2, ink: Color, selected: bool) -> void:
	if a.distance_to(b) < 1.0:
		return
	c.draw_line(a, b, Color("0d1d23"), 9 if selected else 7)
	c.draw_line(a, b, ink, 5 if selected else 3)
	if selected:
		var count := maxi(1, floori(a.distance_to(b) / 45.0))
		for k in count:
			_chevron(c, a.lerp(b, (k + 0.5) / count), b - a, Color("674211"))
	else:
		var d := b - a
		for k in range(0, floori(d.length()) - 6, 12):
			var p := a + d.normalized() * k
			c.draw_line(p, p + d.normalized() * 6, Color("0f2a338c"), 1.0)

func _roads(u, atlas, w: Dictionary, player: Vector2, path: Array, now: float, routes: Dictionary) -> void:
	for pair in w.edges:
		var a: String = pair[0]
		var b: String = pair[1]
		if not Intel.knows_road(w,a,b) or not Intel.visible(w,a) or not Intel.visible(w,b): continue
		var pa := _point(w,a)
		var pb := _point(w,b)
		var mid := pa.lerp(pb,0.5)
		var closed: bool = atlas.is_swallowed(w,a,now) or atlas.is_swallowed(w,b,now)
		var usable: bool = a in routes and b in routes and Intel.selectable(w,a) and Intel.selectable(w,b)
		if closed:
			u.c.draw_dashed_line(pa,pb,RED,3.0,7.0)
			for sign_x in [-1.0,1.0]:
				u.line(mid-Vector2(5*sign_x,5),mid+Vector2(5*sign_x,5),RED,2.5)
		elif not usable or mini(Intel.state(w,a),Intel.state(w,b)) < Intel.FOUND:
			u.c.draw_dashed_line(pa,pb,Color("98b0bb") if usable else METAL,2.5,6.0)
		else:
			_road(u.c,pa,pb,MINT,false)
	var here := player
	for id in path:
		if not Intel.visible(w,id): break
		var next := _point(w, id)
		_road(u.c, here, next, GOLD, true)
		here = next

func _front(u, w: Dictionary, line: float, width: float) -> void:
	var x := roundf(clampf(_x(w, line), MAP.position.x, MAP.end.x))
	var fringe := roundf(clampf(_x(w, line + width), MAP.position.x, MAP.end.x))
	var start := MAP.position.x
	u.box(Rect2(start, MAP.position.y, x - start, MAP.size.y), Color("121121cd"))
	u.box(Rect2(x, MAP.position.y, fringe - x, MAP.size.y), Color("ff786924"))
	for y in range(144, 496, 8):
		var length := minf(x - start, 6.0 + posmod(y * 7 + floori(y / 12.0), 19))
		u.box(Rect2(x - length, y, length, 4), Color("a096bb20"))
		if y % 16 == 0:
			u.box(Rect2(x, y, fringe - x, 2), Color("ff8e756b"))
	# 斜纹只在已封闭的区域内绘制，精确边界保持竖直。
	for d in range(0, ceili(x - start) + 352, 17):
		var a := Vector2(start + maxf(0, d - 352), 144 + minf(d, 352))
		var b := Vector2(start + minf(d, x - start), 144 + maxf(0, d - (x - start)))
		u.c.draw_line(a, b, Color("9885bb32"), 2.0)
	u.box(Rect2(x - 1, 144, 2, 352), MIST)
	u.box(Rect2(fringe, 144, 1, 352), Color("f9a48a96"))
	if x + 9 < MAP.end.x:
		for y in range(182, 496, 64):
			_chevron(u.c, Vector2(x + 4, y), Vector2.RIGHT, MIST)
	u.box(Rect2(x - 4, 144, 9, 5), MIST)
	u.box(Rect2(x - 4, 491, 9, 5), MIST)
	u.box(MAP, Color.TRANSPARENT, METAL)

func _letter(u, p: Vector2) -> void:
	u.box(Rect2(p.x - 2, p.y - 2, 20, 16), INK, INK)
	u.box(Rect2(p.x, p.y, 16, 12), GOLD)
	u.c.draw_polyline(PackedVector2Array([p, p + Vector2(8, 6), p + Vector2(16, 0)]), INK, 1.5)

func _post(u, w: Dictionary, id: String, line: float, quest: String, cooldown: float,
		selected: bool, marked: bool, dim: bool, npc_at: String) -> void:
	var node: Dictionary = w.nodes[id]
	var p := _point(w, id)
	var tag := _tag(w, id)
	var lost: bool = node.east <= line
	var rank := Intel.state(w,id)
	var color := MINT if node.seen else (PAPER if rank>=Intel.FOUND else MIST)
	if selected or marked:
		color = GOLD
	if lost:
		color = RED
	var bg := Color("13232cf0") if not selected else Color("433327")
	if lost:
		bg = Color("281c26")
	u.box(tag, bg, color if selected else Color("516467"))
	var tint := Color.WHITE if not dim else Color("9bacad")
	if rank >= Intel.FOUND:
		u.c.draw_texture_rect(art.symbols[id], Rect2(p - Vector2(19,19), Vector2(38,38)), false, Color("827487") if lost else tint)
	else:
		u.c.draw_circle(p,16,INK)
		u.c.draw_arc(p,15,0,TAU,24,MIST if rank==Intel.HEARD else SOFT,1.5)
		u.txt("…" if rank==Intel.HEARD else "?", p.x-14,p.y-13,18,color,28,1,true)
	var dot := Vector2(tag.position.x + 9, tag.get_center().y)
	if lost:
		u.c.draw_line(p - Vector2(13, 13), p + Vector2(13, 13), RED, 3)
		u.c.draw_line(p - Vector2(13, -13), p + Vector2(13, -13), RED, 3)
		u.box(Rect2(dot - Vector2(4, 1), Vector2(8, 2)), RED)
	elif node.seen:
		u.box(Rect2(dot - Vector2(3, 3), Vector2(6, 6)), MINT)
	else:
		u.box(Rect2(dot - Vector2(3, 3), Vector2(6, 6)), INK, SOFT, 1)
	var label: String = Intel.name_of(w,id) if rank>=Intel.FOUND else ("传闻" if rank==Intel.HEARD else "未知")
	if u.scale > 1.0 and rank>=Intel.FOUND:
		label = {"parts":"修理棚","trader":"红棚","shop":"商店","east":"客站","depot":"货运","horizon":"远东"}.get(id,label)
	if id=="horizon" and rank>=Intel.FOUND: label="第一章出口"
	u.txt(label, tag.position.x + 14, tag.position.y + 3, 13, color if not dim else SOFT, tag.size.x - 17, 1)
	if marked or selected:
		_brackets(u.c, Rect2(p.x - 21, p.y - 20, 42, 40), color)
	if id == "clinic" and not lost:
		if quest == "active":
			u.box(Rect2(p + Vector2(13, -21), Vector2(17, 20)), INK, GOLD)
			u.txt("!", p.x + 13, p.y - 21, 14, GOLD, 17, 1)
		if quest == "ready" and npc_at == id:
			_letter(u, p + Vector2(13, -15))
		if cooldown > 0:
			var r := _cooldown_box(w)
			u.box(r, INK, RED)
			u.txt("%d 秒" % ceili(cooldown), r.position.x + 2, r.position.y + 1, 12, RED, r.size.x - 4, 1)
	if id == "trader" and quest == "ready" and npc_at == id and not lost:
		_letter(u, p + Vector2(-32, -15))

func _cooldown_box(w: Dictionary) -> Rect2:
	var tag := _tag(w, "clinic")
	return Rect2(tag.position.x, tag.position.y + (29 if tag.position.y<300 else -25) , 68, 22)

func _ferry_box(w: Dictionary) -> Rect2:
	var tag := _tag(w, "ravine")
	return Rect2(tag.end.x + 4, tag.position.y, 111, 26)

func _rider_tag(w: Dictionary, p: Vector2, cooldown: float) -> Rect2:
	# 避让冷却、任务信封和地名，尤其是骑手恰好停在诊所的情况。
	var occupied := [_ferry_box(w)]
	if cooldown > 0:
		occupied.append(_cooldown_box(w))
	for id in w.nodes:
		var point := _point(w, id)
		if point.distance_squared_to(p) < 16000.0:
			occupied.append(_tag(w, id))
			occupied.append(Rect2(point - Vector2(17, 16), Vector2(34, 32)))
			if id in ["clinic", "trader"]:
				occupied.append(Rect2(point - Vector2(34, 21), Vector2(65, 20)))
	var s := -1.0 if p.y >= 300 else 1.0
	for shift in [Vector2(0, 30 * s), Vector2(0, -30 * s), Vector2(-34, 0), Vector2(34, 0),
			Vector2(-33, s * 35), Vector2(33, s * 35), Vector2(-33, -s * 35), Vector2(33, -s * 35)]:
		var tag := Rect2(p + shift - Vector2(12, 10), Vector2(24, 21))
		if not MAP.grow(-2).encloses(tag):
			continue
		var clear := true
		for rect in occupied:
			if tag.grow(2).intersects(rect):
				clear = false
				break
		if clear:
			return tag
	return Rect2()

func _rider(u, w: Dictionary, p: Vector2, direction: int, focus: bool, cooldown: float) -> void:
	var c: CanvasItem = u.c
	if focus:
		c.draw_arc(p, 16, 0, TAU, 24, GOLD, 2)
		_brackets(c, Rect2(p.x - 19, p.y - 19, 38, 38), GOLD)
	var tag := _rider_tag(w, p, cooldown)
	if tag.has_area():
		c.draw_line(p, tag.get_center(), INK, 4)
		c.draw_line(p, tag.get_center(), GOLD, 2)
		u.box(tag, GOLD, INK)
		u.txt("你", tag.position.x + 2, tag.position.y + 1, 13, INK, 20, 1)
	c.draw_circle(p, 13, INK)
	c.draw_circle(p, 11, GOLD)
	c.draw_circle(p, 9, INK)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(8 * direction, 0),
			p + Vector2(-5 * direction, -6), p + Vector2(-2 * direction, 0), p + Vector2(-5 * direction, 6)]), GOLD)

func _header(u, atlas, w: Dictionary, now: float, step: String) -> void:
	_cut(u.c, PANEL, Color("101c24fc"), Color("58696d"))
	u.box(Rect2(37, 88, 83, 3), GOLD)
	# 折页地图符号
	for i in 3:
		u.box(Rect2(43 + 8 * i, 108 - (i % 2) * 4, 6, 18), [GOLD, Color("d9974d"), GOLD][i])
	u.txt("区域路网", 78, 99, 21, PAPER, 120)
	u.box(Rect2(202, 103, 1, 25), METAL)
	var index: int = atlas.phase_index(now)
	var ink := RED if index >= 2 else MIST
	var phase_name: String = atlas.phase(now)
	u.txt("黑雾 · " + phase_name, 218, 104, 14, ink, 108)
	u.txt("%.1f km/h" % atlas.RATES[index], 333, 104, 14, SOFT, 86)
	var dist: float = atlas.east(w) - atlas.current_fog(w, now)
	u.txt("距你 %.2f km" % maxf(0, dist), 430, 104, 14, RED if dist < atlas.FRONT_KM else PAPER, 128)
	var left: float = atlas.phase_left(now)
	var next_phase: String = "持续暴动" if index == 3 else ("后" + atlas.PHASES[index + 1])
	u.txt("%s%s" % [_duration(left) if index < 3 else "", next_phase], 571, 98, 13, ink, 114, 1)
	u.bar(Rect2(571, 124, 114, 4), 1.0 - left / atlas.SPANS[index], ink)
	u.button("locate", LOCATE, "定位", "selected" if w.map_located else "normal", step in ["", "locate"])
	if step == "locate":
		_brackets(u.c, LOCATE.grow(3), GOLD, true)
	u.txt("行程预估", 850, 101, 18, PAPER, 140)
	u.button("close", Rect2(1120, 98, 38, 35), "×", "quiet", true)

func _legend(u, w: Dictionary, step: String) -> void:
	var hot: bool = step in ["", "legend"] and u.hit("legend", LEGEND)
	u.box(LEGEND, Color("233741") if hot else PANEL_IN, GOLD if hot or step == "legend" else METAL)
	u.txt("图例", 51, 510, 13, GOLD if hot else PAPER, 56)
	for j in 7:
		var px := 114 + j*100
		var item: Array = [["?","未知",SOFT],["…","传闻",MIST],["□","发现",PAPER],["■","到过",MINT],
				["━","可走",MINT],["×","雾封",RED],["!","目标",GOLD]][j]
		u.txt(item[0],px,508,16,item[2],25,1,true)
		u.txt(item[1],px+29,510,13,item[2],67)
	if step == "legend":
		_brackets(u.c, LEGEND.grow(3), GOLD, true)

func _details(id: String, quest: String, cooldown: float, npc_at: String) -> String:
	if id == "clinic":
		if cooldown > 0: return "入口冷却 %d 秒" % ceili(cooldown)
		if quest == "active": return "二楼药房 · 密封敷料"
	if id == npc_at and quest == "ready": return "可交付密封敷料"
	if id == "trader" and quest == "lost": return "摊主已离开 · 仍可搜索"
	return Intel.STOPS[id][2]

func _side(u, w: Dictionary, step: String, speed: float, route: Dictionary, fallback: String,
		quest: String, cooldown: float, hover: String, npc_at: String, ctx:Dictionary) -> void:
	var id: String = route.id
	var current: bool = route.path.is_empty()
	var invalid: bool = route.error != "" and not current
	var chosen: bool = w.preview != ""
	var rank := Intel.state(w,id)
	var known := rank >= Intel.FOUND
	var state := "已到过" if rank == Intel.VISITED else ("已发现" if known else "已听闻" if rank==Intel.HEARD else "未探明")
	if current: state = "当前位置"
	elif invalid: state = "路已断" if route.error.begins_with("先回") == false else "需折返"
	elif id == w.preview: state = "已选择"
	elif w.target == id: state = "导航中"
	elif hover == id: state = "预览"
	u.box(Rect2(835, 144, 327, 395), Color("182933"), METAL)
	if known:
		u.c.draw_texture_rect(art.symbols[id], Rect2(849, 154, 38, 38), false)
	else:
		u.txt("?" if rank == Intel.UNKNOWN else "…", 849,159,20,MIST,38,1,true)
	u.txt(Intel.name_of(w,id), 897, 157, 20, PAPER, 135)
	u.txt(state, 1035, 164, 13, RED if invalid else GOLD, 109, 2)
	var hot: bool = step in ["eta", ""] and u.hit("eta", ETA)
	u.box(ETA, Color("253e46") if hot else INK, GOLD if hot or step == "eta" else METAL)
	var time_col := MINT if route.stay > 120.0 and not invalid else RED
	if known:
		var items := [
			["预计抵达", _duration(route.seconds), PAPER],
			["雾抵达", "已吞噬" if route.eta <= 0 else _duration(route.eta), MIST],
			["可停留", "无法抵达" if invalid else _duration(route.stay), time_col],
		]
		for row in items.size():
			var y := 210 + row * 32
			u.txt(items[row][0], 865, y, 14, SOFT if row < 2 else time_col, 142)
			u.txt(items[row][1], 1011, y - 2, 17, items[row][2], 120, 2)
	else:
		u.txt(Intel.STOPS[id][1] if rank==Intel.HEARD else "雾里只能看见一条岔道",865,217,15,PAPER,265)
		u.txt("地名、时程与风险待核实",865,263,13,MIST,265)
	var back := "若要原路返回，限停 %s" % _duration(route.back)
	if route.back <= 0.0: back = "原路难返 · 需继续向东"
	if not known: back = "抵达或询问知情人后确认"
	if invalid: back = route.error
	elif current: back = "黑雾自西向东推进"
	u.txt(back, 852, 319, 13, RED if invalid else SOFT, 294)
	u.box(Rect2(850, 349, 298, 1), METAL)
	var risk := Intel.risk(id)
	var ink: Color = [MINT, GOLD, RED][risk] if known else SOFT
	u.cut(Rect2(851,360,64,29),Color(ink,0.09),ink,3)
	u.txt(Intel.RISK[risk] if known else "未知",854,366,13,ink,58,1,true)
	u.txt(_details(id,quest,cooldown,npc_at) if known else "可以沿路探查",927,366,13,PAPER,217)
	u.txt("%.2f km" % route.km if known and is_finite(route.km) else "— km", 852, 401, 18, GOLD, 136)
	u.txt("按 %.1f km/h" % speed, 992, 405, 13, SOFT, 152, 2)
	var names := PackedStringArray()
	for i in mini(route.path.size(), 3): names.append(Intel.name_of(w, route.path[i]))
	var text := " → ".join(names)
	if route.path.size() > 3: text = names[0]+" → … → "+Intel.name_of(w,id)
	if current: text = "点选其他地点查看路线"
	elif invalid and fallback != id: text = "可改走 " + Intel.name_of(w,fallback)
	u.txt(text, 852, 439, 13, MINT if invalid else PAPER, 292)
	u.box(Rect2(850, 471, 298, 1), METAL)
	var hint := "点选路标 · 悬停预览"
	if invalid: hint = "雾封后本轮无法返回" if route.eta<=0 else "从已走的路改道"
	elif chosen: hint = "确认后沿路骑行"
	elif id in w.options: hint = "下一站 · 到达后更新路网"
	if w.map_legend: hint = "虚线待查 · 实线可走"
	if w.map_eta: hint = "时间均为倒计时 · 分 / 秒"
	if step=="" and known:
		var tally:Vector2i=ctx.get("progress",{}).get(id,Vector2i.ZERO)
		if tally.y: hint="已搜 %d/%d"%[tally.x,tally.y]
		var pinned:bool=ctx.get("pin","")==id
		if pinned and ctx.get("kind","")!="": hint=ctx.kind+" · "+hint
		u.txt(hint,852,491,13,MINT if pinned else SOFT,167)
		u.button("mark_"+id,Rect2(1021,483,126,36),"取消标记" if pinned else "标记地点","selected" if pinned else "normal",pinned or route.eta>0)
	else: u.txt(hint,852,491,13,SOFT,294)
	u.button("cancel", Rect2(837, 549, 105, 40), "取消", "normal", step == "" and chosen)
	var retry := step == "confirm" and (not chosen or invalid or current)
	var can_go := chosen and not invalid and not current and step in ["", "confirm"]
	u.button("confirm", CONFIRM, "重新选路" if retry else "确认路线" if known else "沿路探查", "primary", can_go or retry)

func _recommend(w: Dictionary, routes: Dictionary, choices: Array, quest: String, step: String) -> String:
	if step == "" and w.target in choices:
		return w.target
	var prefer := ["trader", "clinic", "east", "span", "ridge", "horizon", "short"]
	if w.nodes.clinic.seen and quest not in ["active", "ready"]:
		prefer = ["east", "horizon", "span", "ridge", "trader", "clinic"]
	for id in prefer:
		if id in choices and id in w.options and w.nodes[id].east > w.nodes[w.node].east:
			return id
	if not choices.is_empty():
		return choices[0]
	return w.node if routes.has(w.node) else str(routes.keys()[0])

func draw(u, atlas, w: Dictionary, now: float, speed: float, ctx: Dictionary) -> void:
	var step: String = ctx.get("step", "")
	var quest: String = ctx.get("quest", "fresh")
	var cooldown: float = ctx.get("cooldown", 0.0)
	var npc_at: String = ctx.get("npc_at", "clinic" if w.nodes.clinic.seen or atlas.near(w, 0.045) == "clinic" else "trader")
	var pace: float = speed if speed > 0.01 else atlas.CRUISE
	var routes: Dictionary = atlas.plans(w, now, pace)
	var choices: Array = atlas.allowed_targets(routes, step)
	var hover := ""
	if routes.is_empty(): return
	var line: float = atlas.current_fog(w, now)
	var x: float = atlas.east(w)
	var player := _player(w, x)
	var fallback := _recommend(w, routes, choices, quest, step)
	var pin:String=ctx.get("pin","")
	if pin in routes and Intel.state(w,pin)>=Intel.FOUND and step=="": fallback=pin
	var active: String = w.preview if routes.has(w.preview) else fallback
	_header(u, atlas, w, now, step)
	_grid(u)
	if step in ["", "choose"]:
		for id in routes:
			if not Intel.visible(w,id): continue
			var rect := _hit(w, id)
			if id in choices:
				if u.hit("node_" + id, rect):
					hover = id
			elif step == "" and rect.has_point(u.mouse):
				hover = id
	if hover != "" and w.preview=="":
		active = hover
	if w.map_located and hover == "" and w.preview == "" and w.edge.is_empty():
		active = w.node
	var route: Dictionary = routes[active]
	_roads(u, atlas, w, player, route.path if route.error == "" and (w.preview!="" or hover!="" or w.target==active) else [], now, routes)
	_front(u, w, line, atlas.FRONT_KM)
	if step in ["choose", "locate"]:
		u.box(MAP, Color("05131f38"))
	for id in w.nodes:
		if not Intel.visible(w,id): continue
		var marked: bool = step == "choose" and id in choices
		_post(u, w, id, line, quest, cooldown, id == active, marked, step == "choose" and not marked, npc_at)
		if id==pin and Intel.state(w,id)>=Intel.FOUND:
			var pos:=_point(w,id)+Vector2(-20,-19)
			u.box(Rect2(pos,Vector2(2,22)),GOLD)
			u.c.draw_colored_polygon(PackedVector2Array([pos,pos+Vector2(15,5),pos+Vector2(0,11)]),GOLD)
			u.box(_tag(w,id),Color.TRANSPARENT,GOLD,2.0)
	if "ravine" in routes and Intel.state(w,"ravine")>=Intel.FOUND and routes.ravine.eta > 0.0:
		var ferry := _ferry_box(w)
		var warning := RED if routes.ravine.error != "" or routes.ravine.eta < 300 else GOLD
		u.box(ferry, Color("191e24ee"), Color("755953"))
		u.txt("封路 " + _duration(routes.ravine.eta), ferry.position.x + 4, ferry.position.y + 3, 13, warning, 103, 1)
	_rider(u, w, player, w.dir, w.map_located or step == "locate", cooldown)
	_legend(u, w, step)
	var hint: String = GUIDE.get(step, "")
	if step == "confirm" and (route.error != "" or w.preview == ""):
		hint = "原路线已失效 · 点击重新选路"
	if hint == "":
		hint = "当前 · " + atlas.navigation(w)
		if w.map_legend:
			hint = "问号可探查 · 灰线需折返 · 红叉表示黑雾封路"
		elif w.map_eta:
			hint = "可停留 = 雾抵达 − 骑行耗时。若要原路返回，请提前离开"
		elif w.map_located:
			hint = "%s · 东坐标 %.2f km · 累计 %.2f km" % [atlas.location(w), x, w.total]
		elif w.preview != "":
			hint = "已选 %s · 确认后开始导航" % Intel.name_of(w,w.preview)
		if x < line + atlas.FRONT_KM:
			hint = "黑雾前沿 · 尽快向东撤离"
	u.box(Rect2(38, 550, 3, 37), GOLD if step != "" else MINT)
	u.txt("下一步" if step != "" else "路况", 54, 558, 14, GOLD if step != "" else MINT, 72)
	u.txt(hint, 140, 557, 15, PAPER, 666)
	_side(u, w, step, pace, route, fallback, quest, cooldown, hover, npc_at,ctx)
	if step!="":
		var rect: Rect2 = {"locate":LOCATE, "legend":LEGEND, "eta":ETA, "choose":MAP, "confirm":CONFIRM}.get(step,MAP)
		u.spot([rect,Rect2(38,548,784,45),Rect2(985,94,175,44)],0.55)
		u.button("skip",Rect2(985,98,125,35),"F1 跳过引导","quiet")
		u.mark(rect,GOLD,false)
