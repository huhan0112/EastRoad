extends RefCounted

const Outfit=preload("res://escape/outfit.gd")
const Salvage=preload("res://escape/salvage.gd")
const Inv = preload("res://escape/inventory.gd")
const INK := Color("f5edda")
const MUTED := Color("9fb3b4")
const DARK := Color("0c171d")
const PANEL := Color("121e25")
const PLATE := Color("1c2c34")
const EDGE := Color("43555c")
const GOLD := Color("ffbf64")
const MINT := Color("71d9bd")
const RED := Color("ff7869")
const QUALITY := [Color("bccbcc"), MINT, Color("a8b9ff")]
const SCREEN := Rect2(84, 100, 1032, 500)
const CLOSE := Rect2(1055, 112, 43, 36)
const CELL := 60
const BAG := Vector2(110, 205)
const RACK := Vector2(453, 408)
const RACK_SPACE := Rect2(RACK - Vector2(15, 12), Vector2(210, 144))
const PAGE_SIZE := 4

var selected: int = 0
var book_layout:=false
var show_preview:=false
const SOCKETS:=[Vector2(65,208),Vector2(452,264),Vector2(65,310),Vector2(452,454)]
var _drag := {}
var _menu := {}
var _confirm := 0
var _page := 0
var _focus := Rect2()
var _hover := {}
var _step := ""
var _blocked := ""

func reset() -> void:
	book_layout=false
	show_preview=false
	selected = 0
	_page = 0
	_confirm = 0
	_menu.clear()
	_hover = {}
	_focus = Rect2()
	cancel_drag()

func cancel_drag() -> void:
	_drag.clear()

func dragging() -> bool:
	return not _drag.is_empty()

# draw 后有面积表示已绘制教学遮罩。其余可点目标仍由 u.regions 提供。
func focus_rect() -> Rect2:
	return _focus

func _near(r: Dictionary, ctx: Dictionary) -> bool:
	return r.rack and ctx.get("near", false)

func _visible(ctx: Dictionary) -> int:
	if not ctx.get("search", false):
		return 0
	return clampi(ctx.get("revealed", 0), 0, ctx.get("box", []).size())

func _source(r: Dictionary, ctx: Dictionary, id: int) -> String:
	if id <= 0:
		return ""
	for src in ["bag", "equip", "cargo", "worn"]:
		if src == "cargo" and not _near(r, ctx):
			continue
		if not Inv.find_item(r[src], id).is_empty():
			return src
	for i in _visible(ctx):
		if ctx.box[i].id == id:
			return "box"
	return ""

func _item(r: Dictionary, ctx: Dictionary, id: int) -> Dictionary:
	var src := _source(r, ctx, id)
	if src.is_empty():
		return {}
	return Inv.find_item(ctx.box if src == "box" else r[src], id)

func _goal(r: Dictionary, ctx: Dictionary) -> int:
	var step: String = ctx.get("step", "")
	if step == "take_water":
		for i in _visible(ctx):
			if ctx.box[i].kind == "water":
				_page = floori(float(i) / PAGE_SIZE)
				return ctx.box[i].id
	if step in ["select_bow", "equip_bow", "select_water", "use_water"]:
		var kind := "bow" if step.ends_with("_bow") else "water"
		if Inv.find_item(r.bag, selected).get("kind") == kind:
			return selected
		for it in r.bag:
			if it.kind == kind:
				return it.id
	return 0

func _block_reason(r: Dictionary, ctx: Dictionary, goal: int) -> String:
	if not goal:
		return ""
	match ctx.step:
		"take_water":
			return Inv.place(r, "box", "bag", goal, Inv.AUTO, false, ctx.box, true)
		"use_water", "select_water":
			if r.water >= 100.0:
				return "水分已满"
	return ""

# 随身和货架使用各自的格距。拖动时保留抓住的格子，跨栏后按目标格距绘制。
class GridLayout:
	var dims: Vector2i
	var bounds: Rect2
	var pitch := float(CELL)

	func _init(src: String, r: Dictionary, book:=false) -> void:
		dims = Inv.grid(src, r)
		if src == "cargo":
			var fit := RACK_SPACE.size / Vector2(dims)
			pitch = minf(CELL, floorf(minf(fit.x, fit.y)))
			var span := Vector2(dims) * pitch
			bounds = Rect2((RACK_SPACE.get_center() - span * 0.5).round(), span)
		else:
			if book:pitch=57.0
			bounds = Rect2(Vector2(539,134) if book else BAG, Vector2(dims) * pitch)

	func cell(pos: Vector2) -> Vector2i:
		return Vector2i(((pos - bounds.position) / pitch).floor())

	func rect(at: Vector2i, footprint: Vector2i = Vector2i.ONE) -> Rect2:
		return Rect2(bounds.position + Vector2(at) * pitch, Vector2(footprint) * pitch).grow(-2)

func _weapon_rect(i: int) -> Rect2:
	if book_layout:return Rect2(30,382,70,84) if i==0 else Rect2(540,506,120,42)
	return Rect2(438, 205 + 62 * i, 210, 56)

func _quick_rect(i: int) -> Rect2:
	if book_layout:return Rect2(541+i*57,418,53,53)
	return Rect2(112 + CELL * i, 485, 56, 52)

func _select_id(it: Dictionary) -> String:
	return "item_%d" % it.id

func _out(err: String, event: String, it: Dictionary, n: int = -1) -> Dictionary:
	if err:
		return {"error": err}
	return {"event": event, "changed": true, "kind": it.get("kind", ""), "n": it.get("n", 0) if n < 0 else n}

# 搜到的物品可能分装到多格或并入旧堆。撤离记录使用实际增加的格子 ID。
func _take(r: Dictionary, ctx: Dictionary, it: Dictionary, at: Vector2i = Inv.AUTO, turn: bool = false) -> Dictionary:
	var before := {}
	for old in r.bag:
		if old.kind == it.kind:
			before[old.id] = old.n
	var err := Inv.place(r, "box", "bag", it.id, at, turn, ctx.box)
	if err:
		return {"error": err}
	var result := _out("", "take", it)
	var ids := []
	for added in r.bag:
		if added.kind == it.kind and added.n > before.get(added.id, 0):
			ids.append(added.id)
	result.ids = ids
	result.id = it.id if it.id in ids else ids[0]
	selected = 0
	ctx.revealed = maxi(0, int(ctx.revealed) - 1)
	return result

func _assign(r: Dictionary, i: int, kind: String) -> Dictionary:
	if i < 0 or i >= 5 or (kind != "" and (kind not in Inv.QUICK or not Inv.count(r.bag, kind))):
		return {"error": "请先选择随身补给，任务物品不能快捷使用"}
	if kind != "" and kind in r.quick:
		r.quick[r.quick.find(kind)] = ""
	r.quick[i] = kind
	return {"event": "assign", "changed": true, "kind": kind, "n": i + 1}

func _actions(r: Dictionary, ctx: Dictionary, it: Dictionary) -> Array:
	var src := _source(r, ctx, it.id)
	if src == "box":
		return [["take", "拿取"]]
	var actions := []
	if src == "bag":
		if it.kind == "bow":
			actions.append(["equip", "装备" if r.equip.size() < 2 else "换下当前"])
		elif it.kind in Inv.Outfit.PARTS:
			actions.append(["wear", "穿戴"])
		elif it.kind in Inv.HEAL or it.kind in Inv.VITALS:
			actions.append(["use", "使用"])
		elif it.kind in Inv.PARTS and not Inv.weapon(r).is_empty():
			if not Inv.weapon(r).has(Inv.PARTS[it.kind]):
				actions.append(["mount", "装到当前弩"])
		if _near(r, ctx):
			actions.append(["transfer", "存入货架"])
	elif src == "worn":
		return [["unequip", "脱下并放入背包"]]
	elif src == "equip":
		if Inv.weapon(r).get("id",-1) != it.id:
			actions.append(["switch", "切换"])
		actions.append(["unequip", "卸下"])
	elif src == "cargo":
		actions.append(["transfer", "取回随身"])
	if src != "":
		actions.append(["drop", "放下"])
	return actions

func _act(r: Dictionary, ctx: Dictionary, op: String, it: Dictionary) -> Dictionary:
	if it.is_empty():
		return {"error": "物品已不在原处"}
	var src := _source(r, ctx, it.id)
	var available := false
	for option in _actions(r, ctx, it):
		if option[0] == op:
			available = true
			break
	if not available:
		return {"error": "此时不能执行这个操作"}
	match op:
		"take":
			return _take(r, ctx, it)
		"transfer", "unequip":
			var dst := "cargo" if src == "bag" else "bag"
			var err := Inv.transfer(r, src, dst, it.id)
			if not err and Inv.find_item(r[dst], it.id).is_empty():
				selected = 0
			return _out(err, op, it)
		"wear":
			return _out(Inv.wear(r,it.id),"wear",it)
		"equip":
			return _out(Inv.equip(r, it.id), "equip", it)
		"switch":
			r.slot = r.equip.find(it)
			return _out("", "switch", it)
		"use":
			if it.kind == "bandage":
				_confirm = it.id
				return {"event": "confirm_use", "kind": it.kind}
			return _out(Inv.use(r, it.id), "use", it, 1)
		"mount":
			return _out(Inv.use(r, it.id), "scope" if it.kind == "sight" else "grip", it, 1)
		"drop":
			var dropped := Inv.drop(r, src, it.id)
			if dropped.is_empty():
				return {"error": "物品已不在原处"}
			selected = 0
			var result := _out("", "drop", dropped)
			result.item = dropped
			return result
	return {}

func _start_drag(r: Dictionary, it: Dictionary, src: String, pos: Vector2) -> void:
	var offset := Vector2i.ZERO
	if src in ["bag", "cargo"]:
		offset = GridLayout.new(src, r, book_layout).cell(pos) - Vector2i(it.x, it.y)
		offset = offset.clamp(Vector2i.ZERO, Inv.size_of(it) - Vector2i.ONE)
	_drag = {"id": it.id, "src": src, "start": pos, "offset": offset, "turned": false, "moving": false}

func _target(r: Dictionary, ctx: Dictionary, pos: Vector2) -> Dictionary:
	if not dragging() or _source(r, ctx, _drag.id) != _drag.src:
		return {}
	var it := _item(r, ctx, _drag.id)
	for i in 5:
		if _quick_rect(i).has_point(pos) and _drag.src == "bag" and it.kind in Inv.QUICK:
			return {"to":"quick", "index":i, "rect":_quick_rect(i)}
	for i in 2:
		if _weapon_rect(i).has_point(pos) and _drag.src == "bag" and it.kind == "bow":
			return {"to":"equip", "index":(maxi(r.slot,0) if book_layout and i==0 else mini(i, r.equip.size())), "rect":_weapon_rect(i)}
	if it.kind in Outfit.PARTS and _drag.src=="bag" and not ctx.get("search",false):
		var wear_at:=_slot_rect(Outfit.PARTS[it.kind][Outfit.SLOT])
		if wear_at.has_point(pos): return {"to":"worn","rect":wear_at}
	for dst in ["bag", "cargo"]:
		if dst == "cargo" and (book_layout or not _near(r, ctx) or _drag.src == "box"):
			continue
		var layout := GridLayout.new(dst, r, book_layout)
		if not layout.bounds.has_point(pos):
			continue
		var cell := layout.cell(pos) - Vector2i(_drag.offset)
		var footprint := Inv.size_of(it)
		if _drag.turned:
			footprint = Vector2i(footprint.y, footprint.x)
		if not Rect2i(Vector2i.ZERO, layout.dims).encloses(Rect2i(cell, footprint)):
			return {}
		return {"to":dst, "cell":cell, "rect":layout.rect(cell, footprint)}
	return {}

func _release(r: Dictionary, ctx: Dictionary, pos: Vector2) -> Dictionary:
	var dest := _target(r, ctx, pos)
	var data := _drag.duplicate()
	cancel_drag()
	if not data.moving and pos.distance_to(data.start) < 5:
		return {}
	if dest.is_empty():
		return {"error": "放置已取消 · 物品留在原处"}
	var it := _item(r, ctx, data.id)
	if dest.to == "quick":
		return _assign(r, dest.index, it.kind)
	if dest.to == "worn":
		return _out(Inv.wear(r,it.id),"wear",it)
	if dest.to == "equip":
		return _out(Inv.equip(r, it.id, dest.index), "equip", it)
	if data.src == "box":
		return _take(r, ctx, it, dest.cell, data.turned)
	var err := Inv.place(r, data.src, dest.to, it.id, dest.cell, data.turned)
	if not err and Inv.find_item(r[dest.to], it.id).is_empty():
		selected = 0
	var event := "transfer"
	if data.src == dest.to:
		event = "rotate" if data.turned else "move"
	return _out(err, event, it)

func _tutorial(r: Dictionary, ctx: Dictionary, id: String, action: String) -> Dictionary:
	cancel_drag()
	_menu.clear()
	_confirm = 0
	var target := _goal(r, ctx)
	var step: String = ctx.step
	if action not in ["press", "double"]:
		return {}
	var blocked := _block_reason(r, ctx, target)
	if id == "close" and (step == "close_bag" or target == 0 or blocked != ""):
		reset()
		return {"close": true}
	if blocked:
		return {"error": blocked}
	if target == 0:
		return {}
	var it := _item(r, ctx, target)
	match step:
		"select_water", "select_bow":
			if id == _select_id(it):
				selected = target
				return {"event": "select", "kind": it.kind}
		"equip_bow", "use_water":
			var op := "equip" if step == "equip_bow" else "use"
			if id == op and action == "press":
				selected = target
				return _act(r, ctx, op, it)
		"take_water":
			if id == "take_%d" % target and action == "press":
				return _act(r, ctx, "take", it)
	return {}

func handle(r: Dictionary, ctx: Dictionary, id: String, action: String, pos: Vector2) -> Dictionary:
	if r.get("hp", 1) <= 0:
		reset()
		return {}
	if ctx.get("step", "") != "":
		return _tutorial(r, ctx, id, action)
	# 取水后可继续搜材料，但不能在搜索窗提前喝水、卸弩或丢弃教学道具。
	if ctx.get("tutorial", false) and id != "close":
		if not ctx.get("search", false):
			return {}
		if id.begins_with("item_"):
			if _source(r, ctx, id.trim_prefix("item_").to_int()) != "box" or action != "double":
				return {}
		elif not id.begins_with("take_") and id not in ["next", "prev"]:
			return {}
	if _confirm:
		if action == "press" and id in ["cancel_bandage", "confirm_bandage"]:
			var target := Inv.find_item(r.bag, _confirm)
			_confirm = 0
			if id == "confirm_bandage" and target.get("kind") == "bandage":
				return _out(Inv.use(r, target.id), "use", target, 1)
		return {}
	if not _menu.is_empty():
		if action == "press":
			_menu.clear()
			if id.begins_with("menu_"):
				return _act(r, ctx, id.trim_prefix("menu_"), _item(r, ctx, selected))
		elif action == "right":
			_menu.clear()
		return {}
	if action not in ["press","release","motion","double","right","rotate"]:
		return {}
	if action == "motion":
		if dragging() and pos.distance_to(_drag.start) >= 5:
			_drag.moving = true
		return {}
	if action == "release":
		return _release(r, ctx, pos) if dragging() else {}
	if action == "rotate":
		if dragging():
			var it := _item(r, ctx, _drag.id)
			if it.is_empty():
				cancel_drag()
				return {}
			var dims := Inv.size_of(it)
			if dims.x != dims.y:
				var d: Vector2i = _drag.offset
				_drag.offset = Vector2i(d.y, dims.y - 1 - d.x) if _drag.turned else Vector2i(dims.y - 1 - d.y, d.x)
				_drag.turned = not _drag.turned
				_drag.moving = true
		return {}
	cancel_drag()
	if id.begins_with("quick_"):
		var slot := id.trim_prefix("quick_").to_int()
		if action == "right":
			return _assign(r, slot, "")
		if action == "press":
			var active := Inv.find_item(r.bag, selected)
			if active.get("kind") in Inv.QUICK:
				return _assign(r, slot, active.kind)
			for it in r.bag:
				if slot in range(5) and it.kind == r.quick[slot]:
					selected = it.id
					return {"event":"select", "kind":it.kind}
		return {}
	if id.begins_with("item_"):
		var it := _item(r, ctx, id.trim_prefix("item_").to_int())
		if it.is_empty():
			return {"error": "物品不可用或尚未搜到"}
		selected = it.id
		show_preview=false
		var src := _source(r, ctx, selected)
		if action == "press":
			_start_drag(r, it, src, pos)
		elif action == "right":
			_menu = {"at": pos}
		elif action == "double":
			var options := _actions(r, ctx, it)
			if src == "cargo" or (src == "bag" and _near(r, ctx) and not book_layout):
				return _act(r, ctx, "transfer", it)
			if not options.is_empty() and options[0][0] != "drop":
				return _act(r, ctx, options[0][0], it)
		return {"event": "select", "kind": it.kind}
	if action != "press":
		return {}
	if id.begins_with("empty_slot_"):
		var slot:=id.right(1).to_int()
		for gear in r.bag:
			if gear.kind in Outfit.PARTS and Outfit.PARTS[gear.kind][0]==slot:
				selected=gear.id
				show_preview=true
				return {"event":"select","kind":gear.kind}
		return {"error":"背包里没有这个部位的防具"}
	if id=="compare":
		show_preview=not show_preview
		return {}
	if id=="hands":
		if r.equip.is_empty():return {"error":"尚未装备轻弩"}
		r.slot=0 if r.slot<0 else -1
		return {"event":"switch","changed":true}
	match id:
		"close":
			reset()
			return {"close": true}
		"arrange", "arrange_cargo":
			if id == "arrange_cargo" and not _near(r, ctx):
				return {"error": "请回到车旁再整理货架"}
			return _out(Inv.arrange(r, "cargo" if id == "arrange_cargo" else "bag"), "arrange", {})
		"prev", "next":
			_page = maxi(0, _page + (1 if id == "next" else -1))
			return {}
		"", "outfit":
			selected = 0
			return {}
	if id.begins_with("take_"):
		var n := id.trim_prefix("take_").to_int()
		if _source(r, ctx, n) != "box":
			return {"error": "物品不可用或尚未搜到"}
		return _act(r, ctx, "take", _item(r, ctx, n))
	var current := _item(r, ctx, selected)
	if id in ["scope", "grip"]:
		if current.get("kind") != "bow" or _source(r, ctx, selected) not in ["bag", "equip"]:
			return {"error": "请先选择随身的弩"}
		var kind := "sight" if id == "scope" else "hide"
		var attach := not current.has(Inv.PARTS[kind])
		var err := Inv.modify(r, selected, kind, attach)
		return _out(err, id, {"kind": kind}, int(attach))
	if id == "rotate":
		return _out(Inv.rotate_item(r, _source(r, ctx, selected), selected), "rotate", current)
	return _act(r, ctx, id, current)


# 1200 × 675 逻辑画布。绘制、命中和拖放共用坐标，右栏在详情与容器之间切换。
func _brackets(u, rect: Rect2, color: Color, span: int = 9) -> void:
	for i in 2:
		for j in 2:
			var corner := rect.position + Vector2(rect.size.x * i, rect.size.y * j)
			u.box(Rect2(corner - Vector2(span * i, j * 2), Vector2(span, 2)), color)
			u.box(Rect2(corner - Vector2(i * 2, span * j), Vector2(2, span)), color)

func _label(u, text: String, x: int, y: int, width: int, color: Color = INK) -> void:
	u.box(Rect2(x, y + 5, 3, 14), color)
	u.txt(text, x + 11, y, 15, color, width - 11)

func _meter(u, value: float, cap: float, rect: Rect2) -> void:
	var ratio := value / maxf(cap, 0.01)
	var tint := MINT if ratio <= 0.9 else (GOLD if ratio <= 1.0 else RED)
	u.bar(rect, clampf(ratio / 1.2, 0, 1), tint)
	for mark in [0.9, 1.0]:
		u.box(Rect2(rect.position.x + roundf(rect.size.x * mark / 1.2), rect.position.y - 1, 1, rect.size.y + 2), INK)

func _header(u, r: Dictionary, ctx: Dictionary) -> void:
	u.box(Rect2(89, 105, 1032, 500), Color("00000060"))
	u.box(SCREEN, PANEL, EDGE)
	u.box(Rect2(85, 101, 1030, 58), PLATE)
	u.box(Rect2(85, 159, 1030, 1), EDGE)
	u.box(Rect2(85, 552, 1030, 1), EDGE)
	u.box(Rect2(85, 553, 1030, 46), Color("16262e"))
	u.box(Rect2(423, 174, 1, 363), Color("30424b"))
	u.box(Rect2(661, 174, 1, 363), Color("30424b"))
	_brackets(u, SCREEN, MUTED, 12)
	# 铆钉、搭扣和顶部提手
	u.box(Rect2(119, 116, 16, 8), DARK, GOLD, 2)
	u.box(Rect2(111, 122, 32, 22), DARK, GOLD, 2)
	u.box(Rect2(113, 130, 28, 2), GOLD)
	for x in [117, 133]:
		u.box(Rect2(x, 128, 4, 7), GOLD)
	u.txt("搜索物资" if ctx.get("search", false) else "随身背包", 156, 115, 20, INK, 136)
	var mass := Inv.carried(r)
	u.txt("%.2f / %.1f kg" % [mass, r.cap], 308, 108, 15, RED if mass > r.cap else INK, 205)
	_meter(u, mass, r.cap, Rect2(308, 141, 205, 5))
	var walk := Inv.speed_factor(r, false)
	var ride := Inv.speed_factor(r, true)
	if walk < 1 or ride < 1:
		var text := "步行 −%d%%   骑行 −%d%%" % [roundi(100 - 100 * walk), roundi(100 - 100 * ride)]
		var tone := RED if minf(walk, ride) < 0.9 else GOLD
		u.txt("负重过高" if tone == RED else "负重偏高", 540, 107, 13, tone, 188)
		u.txt(text, 540, 130, 13, tone, 188)
	elif _step == "":
		u.txt("含武器与穿戴重量", 540, 119, 13, MUTED, 182)
	if _step == "":
		if ctx.get("search",false):
			var tier:int=ctx.get("tier",0)
			u.cut(Rect2(744,112,158,36),DARK,Salvage.TINT[tier])
			for j in range(tier+1): u.box(Rect2(757+j*6,125,3,11),Salvage.TINT[tier])
			u.txt(Salvage.TIERS[tier]+"容器",785,119,15,Salvage.TINT[tier],103,1,true)
		else:
			u.button("outfit",Rect2(742,110,160,40),"角色装备  ·  %d"%Inv.power(r),"selected" if not selected else "normal")
		u.button("arrange", Rect2(916, 110, 127, 40), "整理随身", "quiet", not r.bag.is_empty())
	if _step in ["", "close_bag"] or _blocked or _goal(r, ctx) == 0:
		u.button("close", CLOSE, "×", "normal")
	if _step == "close_bag":
		_focus = CLOSE

func _tile(u, it: Dictionary, rect: Rect2) -> void:
	var hovered: bool = u.hit(_select_id(it), rect)
	if hovered:
		_hover = it
	var active: bool = it.id == selected
	var grade: Color = QUALITY[it.grade]
	var fill := Color("243943")
	if it.grade:
		fill = fill.lerp(grade, 0.10)
	if active:
		fill = Color("493d2b")
	elif hovered:
		fill = Color("30505a")
	u.box(rect, fill, GOLD if active else (MINT if hovered else grade.darkened(0.52)))
	var side := minf(82, minf(rect.size.x, rect.size.y) - 8)
	if it.n > 1:
		side -= 6
	var center := rect.get_center() - Vector2(0, 4 if it.n > 1 else 0)
	u.icon(it.kind, Rect2(center - Vector2.ONE * (side * 0.5), Vector2.ONE * side))
	if it.n > 1:
		var width := 32 if it.n > 9 else 22
		u.box(Rect2(rect.end.x - width - 2, rect.end.y - 21, width + 1, 20), Color("0b171ee8"))
		u.txt(str(it.n), rect.end.x - width - 4, rect.end.y - 22 if u.scale > 1 else rect.end.y - 19, 12, INK, width, 2)
	if it.grade:
		for i in it.grade + 1:
			u.box(Rect2(rect.position.x + 6 + 8 * i, rect.position.y + 6, 5, 4), grade)
	if it.kind == "bow":
		u.box(Rect2(rect.end.x - 32, rect.end.y - 22, 30, 20), DARK)
		u.txt("%d/1" % it.loaded, rect.end.x - 32, rect.end.y - 22, 12, GOLD, 30, 1)
	if active or hovered:
		_brackets(u, rect, GOLD if active else MINT)
	if dragging() and _drag.moving and _drag.id == it.id:
		u.box(rect, Color("0b161bc0"))

func _grid(u, items: Array, layout: GridLayout, goal: int) -> void:
	for y in layout.dims.y:
		for x in layout.dims.x:
			var cell := layout.rect(Vector2i(x, y))
			u.box(cell, DARK, Color("2d3e45"))
			var mid := cell.get_center()
			u.box(Rect2(mid - Vector2(3, 0), Vector2(7, 1)), Color("273a42"))
			u.box(Rect2(mid - Vector2(0, 3), Vector2(1, 7)), Color("273a42"))
	for it in items:
		var rect := layout.rect(Vector2i(it.x, it.y), Inv.size_of(it))
		_tile(u, it, rect)
		if it.id == goal and _step.begins_with("select_"):
			_focus = rect

func _quick(u, r: Dictionary) -> void:
	_label(u, "快捷栏", 110, 454, 105, MUTED)
	var assignable: bool = Inv.find_item(r.bag, selected).get("kind") in Inv.QUICK
	u.txt("点数字格分配" if assignable else "右键清除", 214, 456, 12, MINT if assignable else MUTED, 194, 2)
	for i in 5:
		var rect := _quick_rect(i)
		var hot: bool = u.hit("quick_%d" % i, rect)
		u.box(rect, PLATE if hot else DARK, MINT if hot else EDGE)
		var kind: String = r.quick[i]
		if kind:
			var n := Inv.count(r.bag, kind)
			u.icon(kind, Rect2(rect.position + Vector2(10, 6), Vector2(36, 36)))
			if n == 0:
				u.box(rect.grow(-1), Color("0c171db0"))
			var width := ceili(u.measure(str(n), u.px(12))) + 6
			u.box(Rect2(rect.end - Vector2(width + 1, 21), Vector2(width, 20)), DARK)
			u.txt(str(n), rect.end.x - width - 1, rect.end.y - 21, 12, RED if not n else INK, width, 1)
		u.txt(str(i + 1), rect.position.x + 4, rect.position.y, 12, MUTED, 13)

func _middle(u, r: Dictionary, ctx: Dictionary) -> void:
	_label(u, "武器与车载", 438, 171, 135)
	u.txt("战斗弩具" if not _near(r, ctx) else "战斗弩具  /  车边货架", 438, 194, 12, MUTED, 205)
	u.txt("%d / 2" % r.equip.size(), 574, 173, 13, MUTED, 74, 2)
	for i in 2:
		var rect := _weapon_rect(i)
		if i >= r.equip.size():
			u.box(rect, DARK, Color("31444c"))
			u.txt("空武器栏", rect.position.x, rect.position.y + 17, 14, MUTED, rect.size.x, 1)
			continue
		var it: Dictionary = r.equip[i]
		var hot: bool = u.hit(_select_id(it), rect)
		if hot:
			_hover = it
		var active: bool = r.slot == i
		u.box(rect, Color("203c3f") if active else PLATE, GOLD if it.id == selected else (MINT if hot or active else EDGE))
		u.icon("bow", Rect2(rect.position + Vector2(6, 3), Vector2(50, 50)))
		u.txt("轻弩 · " + Inv.GRADES[it.grade], 499, rect.position.y + 3, 14, QUALITY[it.grade], 143)
		var state := "当前" if active else "备用"
		u.txt("%s   %d / 1" % [state, it.loaded], 499, rect.position.y + 28, 13, MINT if active else MUTED, 143)
	if _near(r, ctx):
		var rack := GridLayout.new("cargo", r)
		var kg := Inv.weight(r.cargo)
		_label(u, "车载货架", 438, 335, 134)
		if _step == "" and not r.cargo.is_empty():
			u.button("arrange_cargo", Rect2(576, 330, 72, 33), "整理", "quiet")
		var cap_text := ("%.1f" % r.cargo_cap).trim_suffix(".0")
		u.txt("%.2f/%s kg" % [kg, cap_text], 439, 362, 13, RED if kg > r.cargo_cap else MUTED, 125)
		u.txt("%d/%d格" % [Inv.used(r.cargo), rack.dims.x * rack.dims.y], 571, 362, 13, MUTED, 77, 2)
		_meter(u, kg, r.cargo_cap, Rect2(439, 388, 208, 4))
		_grid(u, r.cargo, rack, 0)
	elif _step.begins_with("select_bow") or _step in ["equip_bow", "close_bag"]:
		_label(u, "随身弩箭", 438, 354, 205)
		u.icon("bolt", Rect2(444, 393, 42, 42))
		u.txt("%d 支备用" % Inv.count(r.bag, "bolt"), 495, 398, 15, GOLD, 148)
	else:
		_label(u, "身体状况", 438, 347, 208)
		for i in 3:
			var key: String = ["hp", "water", "food"][i]
			var cap: float = r.max_hp if i == 0 else 100
			var now: float = r.get(key, 0)
			var y := 382 + i * 51
			var tint: Color = RED if now <= cap * 0.25 else [MINT, Color("84bde1"), GOLD][i]
			u.txt(["生命", "水分", "饱食"][i], 439, y, 14, MUTED, 89)
			u.txt("%d / %d" % [ceili(now), cap], 517, y, 14, tint, 130, 2)
			u.bar(Rect2(439, y + 31, 208, 5), now / cap, tint)


func _mass_size(it: Dictionary) -> String:
	var size := Inv.size_of(it)
	return "%.2f kg   ·   %d × %d 格" % [Inv.weight([it]), size.x, size.y]

# 搜索预览和背包详情显示相同的本轮效果，不能沿用物品表里的基础疗效。
func _description(r: Dictionary, kind: String) -> String:
	if kind in Inv.HEAL:
		var amount := Inv.restore_amount(r, kind)
		match kind:
			"water": return "饮用补充 %d 水分" % amount
			"food": return "进食补充 %d 饱食" % amount
			"med": return "包扎伤口，恢复 %d 生命" % amount
			"bandage": return "可交给委托人，自用恢复 %d 生命" % amount
			"herb": return "应急止血，恢复 %d 生命" % amount
	return Inv.desc(kind)

func _bow_stats(u, r: Dictionary, it: Dictionary) -> void:
	var old := Inv.weapon(r)
	var compare: bool = not old.is_empty() and old.id != it.id
	var ref := old if compare else it
	var values := Inv.compare(r, ref, it)
	var mods := PackedStringArray()
	for mod in it.mods:
		mods.append(mod + " " + Inv.MODS[mod])
	u.txt("  ·  ".join(mods) if not mods.is_empty() else "普通弩身 · 无额外词条", 680, 264, 13, MINT if it.grade else MUTED, 406)
	u.box(Rect2(678, 292, 412, 1), EDGE)
	u.txt("武器对比" if compare else "武器参数", 680, 298, 13, MUTED, 140)
	if compare:
		u.txt("当前", 811, 298, 13, MUTED, 108, 2)
	u.txt("所选" if compare else "实际数值", 960, 298, 13, GOLD, 123, 2)
	var rows := [
		["伤害", values.damage, "%.0f", 1],
		["装填", values.reload, "%.2f 秒", -1],
		["重量", values.weight, "%.2f kg", -1],
		["稳定散布", values.stable_spread, "%.2f°", -1],
	]
	for i in rows.size():
		var y := 326 + i * 27
		var row: Array = rows[i]
		var a: float = row[1][0]
		var b: float = row[1][1]
		if i == 3:
			a = rad_to_deg(a)
			b = rad_to_deg(b)
		var delta: float = (b - a) * int(row[3])
		var tone := INK if is_zero_approx(delta) else (MINT if delta > 0 else RED)
		u.txt(row[0], 680, y, 14, MUTED, 130)
		if compare:
			u.txt(row[2] % a, 797, y, 14, MUTED, 122, 2)
			u.txt("→", 926, y, 14, tone, 29, 1)
		u.txt(row[2] % b, 956, y, 14, tone, 127, 2)

func _parts(u, r: Dictionary, it: Dictionary) -> void:
	var x := 678
	for kind in ["sight", "hide"]:
		var on := it.has(Inv.PARTS[kind])
		if not on and Inv.count(r.bag, kind) == 0:
			continue
		var label := ("拆下" if on else "安装") + ("瞄具" if kind == "sight" else "兽皮握把")
		var button := "scope" if kind == "sight" else "grip"
		u.button(button, Rect2(x, 441, 201, 40), label, "selected" if on else "normal")
		x += 211

func _slot_rect(index:int) -> Rect2:
	if book_layout:return Rect2(SOCKETS[index]-Vector2(35,35),Vector2(70,84))
	return Rect2(678+index%2*210,210+floori(index*0.5)*75,202,67)

func _outfit(u,r:Dictionary) -> void:
	_label(u,"角色装备 · 穿戴后影响本人",678,171,246)
	u.txt("个人战力  %d"%Inv.power(r),877,170,17,GOLD,212,2,true)
	var hint:="选中衣物穿戴，点击已装备的部位可脱下"
	for i in 4:
		var part:=Outfit.piece(r,i)
		var rect:=_slot_rect(i)
		var hot:bool=not part.is_empty() and u.hit(_select_id(part),rect)
		var ink:Color=QUALITY[part.grade] if part else MUTED
		var accepting:bool=dragging() and _drag.moving and _drag.src=="bag" and rect.has_point(u.mouse)
		u.cut(rect,PLATE if part or hot else DARK,MINT if hot or accepting else EDGE)
		var pos:=rect.position
		if part:
			u.icon(part.kind,Rect2(pos+Vector2(6,7),Vector2(54,53)))
			u.box(Rect2(pos.x,pos.y+8,3,50),ink)
			if hot: hint=Inv.desc(part.kind)
		else:
			u.box(Rect2(pos+Vector2(9,11),Vector2(44,44)),Color.TRANSPARENT,EDGE)
			u.txt("+",pos.x+9,pos.y+19,18,MUTED,44,1)
		u.txt(Outfit.SLOTS[i],pos.x+66,pos.y+7,12,MUTED,100)
		u.txt(Inv.title(part.kind) if part else "空",pos.x+66,pos.y+30,15,ink,129,0,true)
	var bow:=Inv.weapon(r)
	var lines:=[
		["单箭伤害","%.0f"%Inv.damage(bow,r) if bow else "空手"],
		["装填","%.2f s"%Inv.reload_for(r,bow) if bow else "—"],
		["受击减伤","%d%%"%Outfit.points(r,Outfit.DAMAGE_REDUCTION)],
		["弱点倍率","× %.2f"%Outfit.multiplier(r)],
		["步行速度","%d%%"%roundi(Outfit.walk(r)*Inv.speed_factor(r,false)*100.0)],
		["搜索耗时","%d%%"%roundi(Outfit.search_time(r)*100.0)]
	]
	for i in lines.size():
		var x:=678+i%2*210
		var y:=369+floori(i*0.5)*38
		u.txt(lines[i][0],x+3,y,14,MUTED,97)
		u.txt(lines[i][1],x+98,y,15,INK,100,2,true)
		u.box(Rect2(x,y+28,202,1),EDGE)
	u.para(hint,Rect2(679,489,411,52),14,MINT)

func _wear_preview(u,r:Dictionary,it:Dictionary) -> void:
	var preview:=Outfit.forecast(r,it)
	var old:=Outfit.piece(r,Outfit.PARTS[it.kind][Outfit.SLOT])
	var before:=Inv.power(r)
	var after:=Inv.power(preview)
	var tint:=MINT if after>before else (RED if after<before else INK)
	u.txt("脱下后" if old==it else "穿戴后",678,333,14,MUTED,113)
	u.txt("战力  %d   →   %d"%[before,after],808,331,17,tint,278,2,true)
	u.txt("当前部位",678,372,14,MUTED,113)
	u.txt(Inv.title(old.kind) if old else "尚未穿戴",808,370,15,INK,278,2)
	if old and old!=it:
		u.para("换下后失去   "+Inv.desc(old.kind).get_slice(" · ",1),Rect2(678,408,410,72),14,GOLD)
	else:
		u.para("战力按角色攻防与闪避计算。探索与生存加成单独生效。",Rect2(678,408,410,72),14,MUTED)

func _detail(u, r: Dictionary, ctx: Dictionary, it: Dictionary) -> void:
	if it.is_empty():
		_label(u, "物品详情", 678, 172, 290)
		u.icon("box", Rect2(824, 256, 116, 116))
		u.txt("背包是空的" if r.bag.is_empty() and r.equip.is_empty() else "选择一件物品", 680, 388, 17, MUTED, 408, 1)
		return
	var src := _source(r, ctx, it.id)
	var grade: Color = QUALITY[it.grade]
	var title := Inv.title(it.kind)
	if it.kind == "bow" or it.kind in Outfit.PARTS:
		title += " · " + Inv.GRADES[it.grade]
	if it.n > 1:
		title += "  ×%d" % it.n
	u.box(Rect2(678, 174, 82, 80), DARK, EDGE)
	u.icon(it.kind, Rect2(681, 177, 76, 74))
	_brackets(u, Rect2(678, 174, 82, 80), grade)
	u.txt(title, 778, 181, 21, grade if it.grade else INK, 311)
	u.txt(_mass_size(it), 778, 219, 14, MUTED, 310)
	if it.kind == "bow":
		_bow_stats(u, r, it)
		if _step == "" and src in ["bag", "equip"] and it.id == selected:
			_parts(u, r, it)
		else:
			u.txt("已装 %d / 1    备用 %d" % [it.loaded, Inv.count(r.bag, "bolt")], 680, 451, 14, GOLD, 400)
	else:
		var desc := _description(r, it.kind)
		if u.measure(desc, u.px(16)) > 410:
			u.para(desc.replace(" · ", "\n"), Rect2(678, 262, 410, 60), 16, INK)
		else:
			u.txt(desc, 678, 276, 16, INK, 410)
		u.box(Rect2(678, 324, 412, 1), EDGE)
		if it.kind in Inv.HEAL:
			var stat: String = it.kind if it.kind in ["water", "food"] else "hp"
			var cap: float = r.max_hp if stat == "hp" else 100
			var now: float = r.get(stat, 0)
			var after := minf(now + Inv.restore_amount(r, it.kind), cap)
			var label: String = {"hp":"生命", "water":"水分", "food":"饱食"}[stat]
			u.txt(label, 680, 335, 15, MUTED, 128)
			u.txt("%.0f  →  %.0f / %.0f" % [now, after, cap], 790, 335, 16, MINT, 298, 2)
			u.bar(Rect2(679, 371, 409, 9), after / cap, MINT)
			u.box(Rect2(679, 371, 409 * clampf(now / cap, 0, 1), 9), Color("4c7880"))
			if it.kind == "bandage":
				u.txt("拆封后不能交付这包敷料", 680, 410, 15, GOLD, 407)
			elif _step == "" and src == "bag":
				u.txt("拖至左下数字格可设置快捷使用", 680, 410, 14, MUTED, 407)
		elif it.kind in Outfit.PARTS:
			_wear_preview(u,r,it)
		elif it.kind in Inv.VITALS:
			var row:=0
			for stat in Inv.VITALS[it.kind]:
				var now:float=r.get(stat,0.0)
				var cap:float=r.max_hp if stat=="hp" else r.get("max_sta",100.0) if stat=="sta" else 100.0
				var later:float=clampf(now+Inv.VITALS[it.kind][stat]*(-1.0 if stat=="fatigue" else 1.0),0,cap)
				u.txt({"hp":"生命","water":"水分","food":"饱食","sta":"体力","fatigue":"疲劳"}[stat],680,336+row*39,15,MUTED,155)
				u.txt("%.0f  →  %.0f"%[now,later],843,336+row*39,16,MINT,245,2)
				row+=1
			u.txt("拖至左下数字格可设置快捷使用",680,433,14,MUTED,409)
		elif it.kind in Inv.PARTS:
			var bow := Inv.weapon(r)
			if bow.is_empty():
				u.txt("先装备轻弩，或选中随身弩进行改造", 680, 337, 14, MUTED, 405)
			else:
				var stable: bool = it.kind == "sight"
				var preview := bow.duplicate()
				if stable:
					preview.scope = true
				else:
					preview.grip = {}
				var before := rad_to_deg(Inv.spread_for(bow, stable, r))
				var after := rad_to_deg(Inv.spread_for(preview, stable, r))
				u.txt("稳定瞄准" if stable else "快速射击", 680, 337, 15, MUTED, 162)
				u.txt("%.2f°  →  %.2f°" % [before, after], 833, 337, 16, MINT, 254, 2)
				var mounted := bow.has(Inv.PARTS[it.kind])
				u.txt("当前弩已安装，可选中武器拆下" if mounted else "装在当前弩上，可随时拆下", 680, 389, 14, MUTED, 408)
		else:
			u.txt("随身数量", 680, 337, 15, MUTED, 150)
			u.txt(str(Inv.count(r.bag, it.kind)), 830, 337, 16, INK, 257, 2)
			var stack_limit := Inv.limit(it.kind, r)
			if stack_limit > 1:
				u.txt("每格上限", 680, 375, 15, MUTED, 150)
				u.txt(str(stack_limit), 830, 375, 16, INK, 257, 2)
			if it.kind == "scrap":
				u.txt("每份可修复 %d 点车况" % (20 + r.repairs), 680, 420, 14, MINT, 406)
	if selected != it.id:
		if _step == "":
			u.txt("点击物品选择操作", 678, 503, 14, MUTED, 412, 1)
		return
	var options := _actions(r, ctx, it)
	var width := floorf(420.0 / maxi(options.size(), 1)) - 8
	var offset := 0
	if options.size() == 3:
		# 给「装到当前弩」「存入货架」留出内边距，末列「放下」用剩余宽度。
		width = 142
	elif options.size() == 1 and options[0][0] == "drop":
		width = 134
		offset = 278
	for i in options.size():
		var op: String = options[i][0]
		var style := "danger" if op == "drop" else ("primary" if i == 0 else "normal")
		var left := 678 + offset + i * (width + 8)
		var rect := Rect2(left, 491, minf(width, 1090 - left), 43)
		if _step == "equip_bow" and op == "equip" or _step == "use_water" and op == "use":
			_focus = Rect2(678, 491, 412, 43)
			u.button(op, _focus, options[i][1], "primary")
		elif _step == "":
			u.button(op, rect, options[i][1], style)

func _search(u, r: Dictionary, ctx: Dictionary, goal: int) -> void:
	var count: int = ctx.box.size()
	var shown := _visible(ctx)
	var progress := clampf(ctx.get("progress", 0.0), 0.0, 1.0)
	var pages := maxi(1, ceili(float(count) / PAGE_SIZE))
	_page = clampi(_page, 0, pages - 1)
	var title: String = ctx.get("title", "搜索物资")
	var wrap: bool = u.measure(title, u.px(15)) > 260
	var bar_y := 222 if wrap else 205
	if wrap:
		u.box(Rect2(678, 171, 3, 38), INK)
		u.para(title.replace(" · ", "\n"), Rect2(689, 161, 260, 58), 15, INK)
	else:
		_label(u, title, 678, 171, 271)
	var nav_y := 173 if wrap else 164
	if pages > 1 and _step in ["", "gather"]:
		u.button("prev", Rect2(959, nav_y, 40, 36), "‹", "quiet", _page > 0)
		u.txt("%d/%d" % [_page + 1, pages], 999, nav_y + 9, 13, MUTED, 51, 1)
		u.button("next", Rect2(1050, nav_y, 40, 36), "›", "quiet", _page < pages - 1)
	else:
		u.txt("搜索完成" if progress >= 1.0 else "搜索 %d%%" % floori(progress * 100.0), 956, nav_y + 9, 13, MINT if progress >= 1.0 else GOLD, 133, 2)
	u.bar(Rect2(678, bar_y, 412, 5), progress, MINT if progress >= 1.0 else GOLD)
	if count == 0:
		u.icon("box", Rect2(831, 263, 101, 101))
		u.txt("没有剩余物品" if progress >= 1.0 else "正在搜索", 678, 392, 15, MUTED, 412, 1)
	var preview := {}
	for i in PAGE_SIZE:
		var index := PAGE_SIZE * _page + i
		if index >= count:
			break
		var y := (235 + i * 51) if wrap else (221 + i * 54)
		var row := Rect2(678, y, 412, 47 if wrap else 49)
		if index >= shown:
			u.box(row, DARK, Color("32434a"))
			u.txt("?", 681, y + 12, 17, MUTED, 44, 1)
			u.txt("正在搜寻…" if index == shown else "尚未查看", 734, y + 14, 14, MUTED, 209)
			continue
		var it: Dictionary = ctx.box[index]
		var hot: bool = u.hit(_select_id(it), Rect2(678, y, 312, row.size.y))
		var active: bool = selected == it.id
		var primary := goal == int(it.id)
		u.box(row, Color("2e454d") if hot or active else PLATE, GOLD if active else EDGE)
		u.icon(it.kind, Rect2(682, row.get_center().y - 22.5, 45, 45))
		var name := Inv.title(it.kind)
		if it.kind == "bow" or it.kind in Outfit.PARTS:
			name += " · " + Inv.GRADES[it.grade]
		# 数量和拿取按钮之间留出教学箭头的位置。
		u.txt(name, 735, y + 13, 15, QUALITY[it.grade] if it.grade else INK, 177)
		u.txt("×%d" % it.n, 917, y + 14, 14, MUTED, 49, 2)
		var take := Rect2(996, row.get_center().y - 19.5, 87, 39)
		var over: bool = (_step in ["", "gather"] or primary) and u.button("take_%d" % it.id, take, "拿取", "primary" if primary else "normal")
		if primary:
			_focus = take
		if hot or over or primary:
			_hover = it
		if active or preview.is_empty():
			preview = it
	if goal:
		preview = _item(r, ctx, goal)
	elif not _hover.is_empty():
		preview = _hover
	elif _source(r, ctx, selected) in ["bag", "equip", "cargo"]:
		preview = _item(r, ctx, selected)
	u.box(Rect2(678, 445, 412, 1), EDGE)
	if preview.is_empty():
		u.txt("关掉窗口可立即中断搜索", 678, 467, 14, MUTED, 411)
		u.txt("未拿走的物资留在原处", 678, 500, 14, MUTED, 411)
	else:
		var mass := _mass_size(preview)
		var split: float = 1090 - ceilf(u.measure(mass, u.px(14)))
		u.txt(Inv.title(preview.kind), 678, 456, 15, INK, split - 690)
		u.txt(mass, split, 457, 14, GOLD, 1090 - split, 2)
		var hint := _description(r, preview.kind)
		if preview.kind == "bolt":
			hint += " · 每格 %d 支" % Inv.limit(preview.kind, r)
		elif preview.kind == "bow":
			var old := Inv.weapon(r)
			if old.is_empty():
				hint = "伤害 %.0f   装填 %.2f 秒" % [Inv.damage(preview,r), Inv.reload_for(r, preview)]
			else:
				hint = "伤害 %.0f → %.0f    装填 %.2f → %.2f 秒" % [Inv.damage(old,r), Inv.damage(preview,r), Inv.reload_for(r, old), Inv.reload_for(r, preview)]
		if u.measure(hint, u.px(14)) > 412:
			u.para(hint.replace(" · ", "\n"), Rect2(678, 487, 412, 54), 14, MUTED)
		else:
			u.txt(hint, 678, 492, 14, MUTED, 412)


func _footer(u, r: Dictionary, ctx: Dictionary) -> void:
	var hint := "拖动摆放    拖动时按 %s 旋转    右键操作" % ctx.get("rotate_key", "R")
	if _near(r, ctx):
		hint += "    双击背包或货架物品转存"
	var status := "" if _near(r, ctx) else "双击使用或装备"
	if ctx.get("search", false):
		status = "双击右栏拿取 · 关闭即中断" if ctx.get("progress", 0.0) < 1 else "搜索完成 · 双击右栏拿取"
	elif _near(r, ctx) and Inv.weight(r.cargo) > r.cargo_cap:
		status = "货架超重 · 最高 %.1f kg" % (r.cargo_cap * 1.2)
	elif not Inv.weapon(r).is_empty():
		status = "射击熟练   %d / 5 命中" % r.hits if r.hits < 5 else "射击熟练   装填时间 −5%"
	if _step:
		hint = {
			"select_bow":"选择随身背包里的轻弩",
			"equip_bow":"点击装备，将轻弩放进武器栏",
			"close_bag":"关闭背包，返回公路",
			"take_water":"拿取找到的水瓶" if _focus.has_area() else "还在找水，可以关闭窗口中断搜索",
			"select_water":"选择随身背包里的水瓶",
			"use_water":"使用一瓶水，补充 %d 水分" % Inv.restore_amount(r, "water"),
			"gather":"水已入包，可再拿走废铁、布条和工具箱，随后关闭搜索",
			"after_drink":"关闭背包，回到自行车旁",
		}.get(_step, "")
		if _blocked:
			hint = _blocked + (" · 关闭搜索，整理背包后再来" if _step == "take_water" else " · 可关闭背包")
		elif not _focus.has_area() and _step not in ["take_water", "gather", "after_drink"]:
			hint = "未找到目标物品，请关闭背包后继续寻找"
		status = ""
	var status_width: float = ceilf(u.measure(status, u.px(14))) if status else 0.0
	u.txt(hint, 111, 565, 14, INK if _step else MUTED, 958 - status_width)
	if status:
		u.txt(status, 1089 - status_width, 565, 14, MINT if r.hits >= 5 else MUTED, status_width, 2)

func _overlay(u, r: Dictionary, ctx: Dictionary) -> void:
	if _focus.has_area():
		var focus := _focus.grow(6)
		var top := focus.position
		var end := focus.end
		for rect in [
			Rect2(84, 100, 1032, top.y - 100), Rect2(84, end.y, 1032, 552 - end.y),
			Rect2(84, top.y, top.x - 84, focus.size.y), Rect2(end.x, top.y, 1116 - end.x, focus.size.y)
		]:
			u.box(rect, Color("020b1397"))
		u.mark(_focus, GOLD, false)
		var x := top.x - 8
		for i in 6:
			u.box(Rect2(x - i * 2, _focus.get_center().y - i * 2 - 1, 3, 4 * i + 3), GOLD)
		return
	if _confirm:
		u.box(SCREEN, Color("03101ad4"))
		u.cut(Rect2(333, 219, 534, 243), PANEL, GOLD, 9)
		u.icon("bandage", Rect2(354, 240, 68, 68))
		u.txt("拆开密封敷料？", 446, 249, 21, INK, 393)
		u.txt("恢复 %d 点生命，最多恢复至上限。" % Inv.restore_amount(r, "bandage"), 365, 308, 15, MINT, 470)
		u.txt("这包敷料将无法交付，委托也会失效。", 365, 344, 15, GOLD, 470)
		u.button("cancel_bandage", Rect2(366, 393, 216, 44), "保留敷料", "normal")
		u.button("confirm_bandage", Rect2(604, 393, 230, 44), "确认自用", "danger")
		return
	if not _menu.is_empty():
		var it := _item(r, ctx, selected)
		if it.is_empty():
			_menu.clear()
			return
		var options := _actions(r, ctx, it)
		var h := options.size() * 44 + 51
		var x := clampf(_menu.at.x + 8, 96, 902)
		var y := clampf(_menu.at.y + 5, 110, 590 - h)
		u.cut(Rect2(x + 4, y + 5, 198, h), Color("000000a0"))
		u.cut(Rect2(x, y, 198, h), DARK, MUTED)
		u.txt(Inv.title(it.kind), x + 13, y + 11, 14, GOLD, 168)
		for i in options.size():
			var op: String = options[i][0]
			u.button("menu_" + op, Rect2(x + 9, y + 42 + i * 44, 180, 39), options[i][1], "danger" if op == "drop" else "normal")
		return
	if dragging() and _drag.moving:
		var it := _item(r, ctx, _drag.id)
		if it.is_empty():
			cancel_drag()
			return
		var target := _target(r, ctx, u.mouse)
		var rect: Rect2 = target.get("rect", Rect2(u.mouse - Vector2(22, 22), Vector2(44, 44)))
		var valid := not target.is_empty()
		if valid and target.to in ["bag", "cargo"]:
			# 用实际提交路径预检，不能在绘制预览时移动或拆分实例。
			valid = Inv.place(r, _drag.src, target.to, it.id, target.cell, _drag.turned, ctx.get("box", []), true) == ""
		if not (Rect2(0,66,1200,559) if book_layout else SCREEN).encloses(rect):
			return
		u.box(rect, Color("1c333dde"), MINT if valid else RED, 2)
		u.icon(it.kind, rect.grow(-5))

func draw(u, r: Dictionary, ctx: Dictionary) -> void:
	book_layout=false
	_step = ctx.get("step", "")
	_focus = Rect2()
	_hover = {}
	var goal := _goal(r, ctx)
	if _step == "" and ctx.get("tutorial", false):
		_step = "gather" if ctx.get("search", false) else "after_drink"
	_blocked = _block_reason(r, ctx, goal)
	if _blocked:
		goal = 0
	if _step in ["equip_bow", "use_water"]:
		selected = goal
	elif _item(r, ctx, selected).is_empty():
		selected = 0
	if _step:
		_menu.clear()
		cancel_drag()
		_confirm = 0
	if _confirm and Inv.find_item(r.bag, _confirm).is_empty():
		_confirm = 0
	var existing: Array = u.regions.keys()
	_header(u, r, ctx)
	_label(u, "随身物品", 110, 171, 165)
	var pack := GridLayout.new("bag", r)
	u.txt("%d / %d 格" % [Inv.used(r.bag), pack.dims.x * pack.dims.y], 259, 173, 14, MUTED, 149, 2)
	_grid(u, r.bag, pack, goal)
	if _step == "":
		_quick(u, r)
	_middle(u, r, ctx)
	if ctx.get("search", false):
		_search(u, r, ctx, goal)
	else:
		var it := _item(r, ctx, selected)
		if not _hover.is_empty() and _step == "" and _menu.is_empty() and not dragging():
			it = _hover
		if it.is_empty() and _step=="close_bag":
			it = Inv.weapon(r)
			if it.is_empty() and not r.bag.is_empty():
				it = r.bag[0]
			if it.is_empty() and _near(r, ctx) and not r.cargo.is_empty():
				it = r.cargo[0]
		if _step in ["select_bow", "select_water"]:
			it = _item(r, ctx, goal)
		if _step=="" and (it.is_empty() or (dragging() and _drag.moving and it.get("kind") in Outfit.PARTS)):
			_outfit(u,r)
		else:
			_detail(u,r,ctx,it)
	_footer(u, r, ctx)
	if _step or _confirm or not _menu.is_empty():
		for key in u.regions.keys():
			if key in existing:
				continue
			if _step == "gather":
				if key in ["prev", "next"] or key.begins_with("take_"):
					continue
				if key.begins_with("item_") and _source(r, ctx, key.trim_prefix("item_").to_int()) == "box":
					continue
			if _step and (_focus == u.regions[key] or (key == "close" and not _focus.has_area())):
				continue
			u.regions.erase(key)
		if not u.regions.has(u.hover):
			u.hover = ""
			u.hand = false
	_overlay(u, r, ctx)
