# godot --headless --path . --script res://escape/tests/items_test.gd
extends SceneTree

const Inv = preload("res://escape/inventory.gd")
const Bag = preload("res://escape/bag_ui.gd")
const UI = preload("res://escape/ui.gd")
var checks := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for method in get_method_list():
		if str(method.name).begins_with("test_") and call(method.name) != true:
			failed += 1
			push_error("Aborted during %s" % method.name)
	# Real canvas and hit map. Drawing is only legal in CanvasItem's draw notification.
	var canvas := Node2D.new()
	root.add_child(canvas)
	canvas.draw.connect(_draw_tests.bind(canvas), CONNECT_ONE_SHOT)
	canvas.queue_redraw()
	await process_frame
	await process_frame
	check(drawn, "real canvas reached end of UI test")
	canvas.queue_free()
	await process_frame
	print("ITEMS: %d checks, %d failures" % [checks, failed])
	quit(1 if failed or not checks else 0)

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)

func fresh() -> Dictionary:
	var r := {"seed": 9927, "hp": 60.0, "water": 25.0, "food": 80.0}
	Inv.setup(r)
	return r

func test_start() -> bool:
	var r := fresh()
	var bow := Inv.make(r, "bow")
	var ammo := Inv.make(r, "bolt", 11)
	check(Inv.give(r, [bow, ammo]) == "", "starting loot fits")
	check(Inv.weapon(r).is_empty(), "no auto-equip")
	var kg := Inv.carried(r)
	check(Inv.transfer(r, "bag", "equip", bow.id) == "", "manual equip")
	check(Inv.weapon(r).loaded == 1 and Inv.count(r.bag, "bolt") == 11, "one loaded, eleven spare")
	check(Inv.damage(Inv.weapon(r)) == 7.0 and is_equal_approx(Inv.reload_time(r), 1.4), "base stats")
	check(is_equal_approx(Inv.carried(r), kg), "equipped weight counted once")
	return true

func test_trade() -> bool:
	var r := fresh()
	var box := [Inv.make(r, "bandage")]
	var reward := [Inv.make(r, "water", 2), Inv.make(r, "bolt", 4)]
	check(Inv.take(r, box, box[0].id) == "" and box.is_empty(), "loot moves between owners")
	r.cap = 0.8
	var state := var_to_bytes([r, reward])
	check(Inv.exchange(r, {"bandage":1}, reward) != "", "reject overweight reward")
	check(var_to_bytes([r, reward]) == state, "trade rolls back entirely")
	r.cap = 15.0
	check(Inv.exchange(r, {"bandage":1}, reward) == "", "complete trade")
	check(Inv.exchange(r, {"bandage":1}, reward) != "", "no double delivery")
	check(Inv.count(r.bag, "water") == 2 and Inv.count(r.bag, "bolt") == 4 and not Inv.count(r.bag, "bandage"), "actual rewards")
	return true

func valid(r: Dictionary) -> bool:
	var seen := {}
	for key in ["bag", "cargo", "equip"]:
		for it in r[key]:
			if it.id in seen or it.n <= 0 or it.n > Inv.limit(it.kind) or it.id > r.item_serial:
				return false
			seen[it.id] = true
			for part in Inv.PARTS.values():
				if it.has(part):
					if it[part].id in seen or it[part].n != 1 or it.kind != "bow":
						return false
					seen[it[part].id] = true
			if it.scope != it.has("optic"):
				return false
			if key == "equip":
				if it.kind != "bow" or r.equip.size() > 2 or r.slot >= r.equip.size():
					return false
				continue
			var bounds := Rect2i(Vector2i.ZERO, Inv.grid(key))
			if not bounds.encloses(Inv.area(it)):
				return false
			for other in r[key]:
				if it.id != other.id and Inv.area(it).intersects(Inv.area(other)):
					return false
	return true

func test_identity() -> bool:
	var r := fresh()
	var a := Inv.make(r, "bow", 1, 2, 12345)
	var b := Inv.make(r, "bow", 1, 2, 12345)
	check(a.id != b.id and a.mods == b.mods and a.mods.size() == 2 and a.mods[0] != a.mods[1], "stable unique affixes")
	check(Inv.make(r, "bow", 1, 1).mods.size() == 1, "one excellent affix")
	check(Inv.give(r, [a, a]) != "" and r.bag.is_empty(), "reject duplicate gain ids")
	var ammo := Inv.make(r, "bolt", 48)
	check(Inv.give(r, [a, ammo]) == "" and valid(r), "split stacks have unique ids")
	check(Inv.give(r, [a]) != "", "no repeated weapon")
	check(Inv.count(r.bag, "bolt") == 48 and r.bag.size() == 4, "20 + 20 + 8")
	var training := Inv.make(r, "bolt", 3)
	training.practice = true
	check(Inv.give(r, [training]) == "" and Inv.find_item(r.bag, training.id).n == 3, "practice bolts never mix")
	check(Inv.equip(r, a.id) == "", "equip rare bow")
	var ref := Inv.weapon(r)
	var kg := Inv.carried(r)
	ref.loaded = 0
	check(Inv.exchange(r, {"bolt":1}, []) == "", "spend one bolt")
	ref.loaded = 1
	check(Inv.weapon(r).loaded == 1 and is_same(Inv.weapon(r), ref), "reload reference remains live after payment")
	check(is_equal_approx(Inv.carried(r), kg - 0.05), "shot expends exactly one bolt of mass")
	check(Inv.give(r, [b]) == "" and Inv.equip(r, b.id) == "" and r.slot == 1, "two weapons")
	var third := Inv.make(r, "bow")
	check(Inv.give(r, [third]) == "" and Inv.equip(r, third.id) == "", "third bow swaps at active slot")
	check(Inv.weapon(r).id == third.id and not Inv.find_item(r.bag, b.id).is_empty() and valid(r), "replaced bow retained")
	var saved: Dictionary = bytes_to_var(var_to_bytes(r))
	Inv.setup(saved)
	check(saved == r and valid(saved), "inventory round trip and idempotent setup")
	check(Inv.make(saved, "gear").id > r.item_serial, "serial continues after reload")
	check(Inv.transfer(r, "equip", "bag", a.id) == "" and Inv.weapon(r).id == third.id, "unequip keeps active slot")
	return true

func test_weight() -> bool:
	var r := fresh()
	check(Inv.give(r, [Inv.make(r, "scrap", 13), Inv.make(r, "water")]) == "", "13.5 kg")
	check(Inv.speed_factor(r, false) == 1.0, "90 percent speed threshold")
	Inv.give(r, [Inv.make(r, "water", 3)])
	check(Inv.speed_factor(r, false) == 0.9, "100 percent threshold")
	Inv.give(r, [Inv.make(r, "scrap", 3)])
	check(Inv.carried(r) == 18.0 and Inv.speed_factor(r, false) == 0.7, "120 percent still accepted")
	var extra := Inv.make(r, "herb")
	var before := var_to_bytes(r)
	check("超重" in Inv.give(r, [extra]) and before == var_to_bytes(r), "over limit rollback")
	var id: int = r.bag[0].id
	check(Inv.transfer(r, "bag", "cargo", id) != "" and before == var_to_bytes(r), "missing rack rejects")
	r.rack = true
	check(Inv.transfer(r, "bag", "cargo", id) == "" and Inv.carried(r) == 13.0, "deposit reduces carried mass")
	check(is_equal_approx(Inv.burden(r, true), 18.0 / 23.0) and Inv.speed_factor(r, false) == 1.0, "ride combines capacities")
	check(Inv.give(r, [Inv.make(r, "scrap", 4)], "cargo") == "" and Inv.speed_factor(r, true) == 0.9, "ride notices rack contents")
	id = r.bag[0].id
	before = var_to_bytes(r)
	check("超重" in Inv.transfer(r, "bag", "cargo", id) and before == var_to_bytes(r), "rack rollover rollback")
	return true

func test_space() -> bool:
	var r := fresh()
	var slots: Array = r.bag
	check(Inv.give(r, [Inv.make(r, "sight", 20)]) == "" and slots.size() == 20, "twenty separate cells")
	var box := [Inv.make(r, "bandage")]
	var before := var_to_bytes([r, box])
	check("格子不足" in Inv.take(r, box, box[0].id) and var_to_bytes([r, box]) == before, "item stays in full container")
	var gain := [Inv.make(r, "water"), Inv.make(r, "bolt", 5)]
	before = var_to_bytes(r)
	check(Inv.exchange(r, {"sight":1}, gain) != "" and before == var_to_bytes(r), "partial reward impossible")
	check(Inv.exchange(r, {"sight":2,"cloth":1}, []) != "" and before == var_to_bytes(r), "partial payment impossible")
	for it in r.bag.duplicate():
		if (it.x + it.y) % 2:
			Inv.drop(r, "bag", it.id)
	check("连续" in Inv.take(r, box, box[0].id), "fragmented slots explained")
	check(Inv.arrange(r) == "" and Inv.take(r, box, box[0].id) == "" and valid(r), "repack makes room")
	r = fresh()
	var bow := Inv.make(r,"bow")
	var tool := Inv.make(r,"tool")
	check(Inv.give(r,[bow,tool]) == "", "large items fit")
	before = var_to_bytes(r)
	check(Inv.place(r,"bag","bag",bow.id,Vector2i(2,0)) != "" and before == var_to_bytes(r), "overlap rollback")
	check(Inv.place(r,"bag","bag",tool.id,Vector2i(4,3),true) != "" and before == var_to_bytes(r), "rotated edge rollback")
	check(Inv.place(r,"bag","bag",tool.id,Vector2i(3,3),true,[],true) == "" and before == var_to_bytes(r), "preview is pure")
	check(Inv.place(r,"bag","bag",tool.id,Vector2i(3,3),true) == "" and Inv.size_of(Inv.find_item(r.bag, tool.id)) == Vector2i(2,1), "rotate to horizontal")
	check(Inv.arrange(r) == "" and valid(r), "arrangement respects geometry")
	r = fresh()
	check(Inv.give(r,[Inv.make(r,"bow",2), Inv.make(r,"med",2)]) == "" and valid(r), "5x4 exactly full")
	check(Inv.arrange(r) == "" and valid(r) and Inv.used(r.bag) == 20, "backtrack a tight packing")
	return true

func test_mods() -> bool:
	var r := fresh()
	var bow := Inv.make(r, "bow")
	var lens := Inv.make(r, "sight")
	var hide := Inv.make(r, "hide", 2)
	check(Inv.give(r, [bow,lens,hide]) == "" and Inv.equip(r, bow.id) == "", "mod fixtures")
	var kg := Inv.carried(r)
	var stable := Inv.spread(r, true)
	var quick := Inv.spread(r, false)
	check(Inv.use(r, lens.id) == "" and Inv.weapon(r).scope and Inv.count(r.bag, "sight") == 0, "mount real sight")
	check(Inv.weapon(r).optic.id == lens.id and is_equal_approx(Inv.spread(r,true), stable * 0.85) and Inv.spread(r,false) == quick, "only stable cone improves")
	check(Inv.modify(r,bow.id,"sight",true) != "" and Inv.give(r,[lens]) != "", "no duplicate sight or modifiers")
	check(Inv.use(r,hide.id) == "" and Inv.count(r.bag,"hide") == 1 and is_equal_approx(Inv.spread(r,false), quick * 0.9), "split one hide into grip")
	check(is_equal_approx(Inv.carried(r), kg) and valid(r), "installed parts counted once")
	var saved: Dictionary = bytes_to_var(var_to_bytes(r))
	check(saved == r and Inv.weapon(saved).optic.id == lens.id, "attachment saved with parent")
	check(Inv.modify(r,bow.id,"hide",false) == "" and Inv.count(r.bag,"hide") == 2, "grip restacks")
	check(Inv.modify(r,bow.id,"sight",false) == "" and Inv.find_item(r.bag, lens.id).id == lens.id and is_equal_approx(stable, Inv.spread(r,true)), "detach restores exact sight")
	check(Inv.use(r,lens.id) == "" and Inv.give(r,[Inv.make(r,"sight",19)]) == "", "fill all cells")
	var before := var_to_bytes(r)
	check(Inv.modify(r,bow.id,"sight",false) != "" and before == var_to_bytes(r), "failed detach cannot lose optic")
	check(Inv.transfer(r,"equip","bag",bow.id) != "" and before == var_to_bytes(r), "failed unequip cannot lose bow")
	r.reload_factor = 0.85
	r.hits = 4
	check(is_equal_approx(Inv.reload_time(r), 1.4 * 0.85), "reload trait applies")
	r.hits = 5
	check(is_equal_approx(Inv.reload_time(r), 1.4 * 0.85 * 0.95), "fifth hit applies")
	r.hits = 100
	check(is_equal_approx(Inv.reload_time(r), 1.4 * 0.85 * 0.95), "proficiency does not stack")
	return true

func test_consumables() -> bool:
	var r := fresh()
	r.max_hp = 107.0
	for kind in ["water", "food", "med", "herb"]:
		var it := Inv.make(r,kind,2)
		check(Inv.give(r,[it]) == "", "give " + kind)
		var stat: String = kind if kind in ["water","food"] else "hp"
		var cap: float = 100.0 if stat != "hp" else r.max_hp
		r[stat] = cap - 1
		check(Inv.use(r,it.id) == "" and r[stat] == cap and Inv.count(r.bag,kind) == 1, "cap " + kind)
		var before := var_to_bytes(r)
		var another: Dictionary = r.bag.filter(func(x): return x.kind == kind)[0]
		check(Inv.use(r,another.id) != "" and before == var_to_bytes(r), "full stat preserves " + kind)
	return true

func test_drag() -> bool:
	var r := fresh()
	r.rack = true
	var ui := Bag.new()
	var ctx := {"near":true}
	var tool := Inv.make(r,"tool")
	var bow := Inv.make(r,"bow")
	check(Inv.give(r,[tool,bow]) == "", "drag inventory")
	var start := Bag.BAG + Vector2(20,20)
	var stop := Bag.BAG + Vector2(3 * Bag.CELL + 20,3 * Bag.CELL + 20)
	var before := var_to_bytes(r)
	ui.handle(r,ctx,"item_%d" % tool.id,"press",start)
	ui.handle(r,ctx,"","motion",stop)
	ui.handle(r,ctx,"","rotate",stop)
	check(ui.dragging() and before == var_to_bytes(r), "R rotates preview only")
	var result := ui.handle(r,ctx,"","release",stop)
	check(not ui.dragging() and result.get("event") == "rotate" and Inv.find_item(r.bag, tool.id).rot and valid(r), "drop rotated tool")
	before = var_to_bytes(r)
	ui.handle(r,ctx,"item_%d" % tool.id,"press",stop)
	ui.handle(r,ctx,"","motion",Vector2.ZERO)
	check(ui.handle(r,ctx,"","release",Vector2.ZERO).has("error") and not ui.dragging() and before == var_to_bytes(r), "off-panel drag cancels")
	ui.handle(r,ctx,"item_%d" % tool.id,"press",stop)
	ui.cancel_drag()
	ui.handle(r,ctx,"","release",Bag.RACK + Vector2(80,20))
	check(before == var_to_bytes(r), "focus loss cancellation")
	ui.handle(r,ctx,"item_%d" % tool.id,"press",stop)
	result = ui.handle(r,ctx,"","release",Bag.RACK + Vector2(80,20))
	check(result.get("event") == "transfer" and Inv.count(r.cargo,"tool") == 1, "drag to rack")
	before = var_to_bytes(r)
	ui.handle(r,ctx,"item_%d" % tool.id,"press",Bag.RACK + Vector2(80,20))
	ctx.near = false
	check(ui.handle(r,ctx,"","release",stop).has("error") and before == var_to_bytes(r), "range rechecked at release")
	check(ui.handle(r,ctx,"item_%d" % tool.id,"double",start).has("error") and before == var_to_bytes(r), "remote double click denied")
	ctx.near = true
	result = ui.handle(r,ctx,"item_%d" % tool.id,"double",start)
	check(result.get("event") == "transfer" and Inv.count(r.bag,"tool") == 1 and valid(r), "double click retrieves tool")
	ui.handle(r,ctx,"item_%d" % bow.id,"press",start + Vector2(60,0))
	result = ui.handle(r,ctx,"","release",Vector2(509,243))
	check(result.get("event") == "equip" and Inv.weapon(r).id == bow.id, "drop on bow slot")
	result = ui.handle(r,ctx,"drop","press",Vector2.ZERO)
	check(result.event == "drop" and result.item.id == bow.id and Inv.weapon(r).is_empty(), "drop returns physical item")
	check(not ui.handle(r,ctx,"drop","press",Vector2.ZERO).has("item"), "no duplicate drop")
	var ground := [result.item]
	check(Inv.take(r,ground,bow.id) == "" and ground.is_empty() and valid(r), "recover same item")
	return true

func test_permissions() -> bool:
	var ui := Bag.new()
	var r := fresh()
	var med := Inv.make(r,"med")
	var bow := Inv.make(r,"bow")
	var ctx := {"search":true,"box":[med,bow],"revealed":1}
	var before := var_to_bytes([r,ctx])
	check(ui.handle(r,ctx,"take_%d" % bow.id,"press",Vector2.ZERO).has("error") and before == var_to_bytes([r,ctx]), "unrevealed take shortcut blocked")
	check(ui.handle(r,ctx,"item_%d" % bow.id,"double",Vector2.ZERO).has("error") and before == var_to_bytes([r,ctx]), "unrevealed double click blocked")
	ui.handle(r,ctx,"item_%d"%med.id,"press",Vector2(708,244))
	var out := ui.handle(r,ctx,"","release",Bag.BAG + Vector2(15,15))
	check(out.event == "take" and out.kind == "med" and ctx.revealed == 0 and Inv.count(r.bag,"med") == 1 and valid(r), "drag from visible search row")
	check(ui.handle(r,ctx,"item_%d" % bow.id,"double",Vector2.ZERO).has("error"), "taking does not reveal next item")
	var first := Inv.make(r,"water",3)
	Inv.give(r,[first])
	var incoming := Inv.make(r,"water",2)
	var loot := {"search":true,"box":[incoming],"revealed":1}
	var got := ui.handle(r,loot,"take_%d"%incoming.id,"press",Vector2.ZERO)
	check(got.event == "take" and got.n == 2 and got.id == incoming.id and got.ids == [first.id,incoming.id], "split receipt identifies both stacks")
	var top_up := Inv.make(r,"water")
	loot.box.append(top_up)
	loot.revealed = 1
	got = ui.handle(r,loot,"item_%d"%top_up.id,"double",Vector2.ZERO)
	check(got.id == incoming.id and got.ids == [incoming.id] and Inv.count(r.bag,"water") == 6, "merged receipt identifies surviving stack")
	r.hp = 0
	ctx.revealed = 1
	before = var_to_bytes([r,ctx])
	ui.handle(r,ctx,"take_%d" % bow.id,"press",Vector2.ZERO)
	check(before == var_to_bytes([r,ctx]), "death cancels transaction")
	return true

var drawn := false

func render(u, ui, r: Dictionary, ctx: Dictionary, zoom: float, position: Vector2 = Vector2.ZERO) -> void:
	var state := var_to_bytes([r,ctx])
	u.begin(u.c, position, 1.0, {"scale":zoom,"reduced":true})
	ui.draw(u,r,ctx)
	check(state == var_to_bytes([r,ctx]), "draw is pure")
	var ids: Array = u.regions.keys()
	for i in ids.size():
		var rect: Rect2 = u.regions[ids[i]]
		var safe: bool = Bag.SCREEN.encloses(rect) and u.at(rect.get_center()) == ids[i]
		for j in i:
			if rect.intersects(u.regions[ids[j]]):
				safe = false
		if not safe:
			check(false, "overlap or wrong hit region %s %s" % [ids[i], rect])

func click(u, ui, r: Dictionary, ctx: Dictionary, key: String, action: String = "press") -> Dictionary:
	if not u.regions.has(key):
		check(false, "missing click region " + key)
		return {}
	var pos: Vector2 = u.regions[key].get_center()
	var result: Dictionary = ui.handle(r,ctx,u.at(pos),action,pos)
	if action == "press":
		ui.handle(r,ctx,u.at(pos),"release",pos)
	return result

func _draw_tests(canvas: Node2D) -> void:
	var u := UI.new()
	u.c = canvas
	for zoom in [1.0, 1.25, 1.5]:
		check(_teaching(u,zoom), "T05, T10, T11 zoom %.2f" % zoom)
		check(_ui_flow(u,zoom), "real UI controls zoom %.2f" % zoom)
	drawn = true

func _teaching(u, zoom: float) -> bool:
	var r := fresh()
	var ui := Bag.new()
	var bow := Inv.make(r, "bow")
	var ammo := Inv.make(r, "bolt",11)
	Inv.give(r,[bow,ammo])
	var ctx := {"step":"select_bow"}
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["item_%d" % bow.id], "only bow highlighted")
	ui.handle(r,ctx,"item_%d"%ammo.id,"right",Vector2.ZERO)
	ui.handle(r,ctx,"item_%d"%ammo.id,"press",Vector2.ZERO)
	check(ui.selected == 0 and not ui.dragging() and not ui.handle(r,ctx,"close","press",Vector2.ZERO).get("close",false), "wrong tutorial actions denied")
	check(click(u,ui,r,ctx,u.regions.keys()[0]).event == "select" and Inv.weapon(r).is_empty(), "selection does not equip")
	ui.reset()
	ctx.step = "equip_bow"
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["equip"] and click(u,ui,r,ctx,"equip").event == "equip" and Inv.weapon(r).id == bow.id, "equip after reload")
	ctx.step = "close_bag"
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["close"] and click(u,ui,r,ctx,"close").close, "only close")
	var water := Inv.make(r,"water",2)
	ctx = {"search":true,"box":[Inv.make(r,"scrap"),water,Inv.make(r,"bow")],"revealed":1,"step":"take_water","progress":0.4}
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["close"] and click(u,ui,r,ctx,"close").close and ctx.box.size() == 3, "can interrupt before water appears")
	ctx.revealed = 2
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["take_%d"%water.id], "only water take")
	var full := r.duplicate(true)
	full.cap = 0.2
	render(u,ui,full,ctx,zoom)
	check(u.regions.keys() == ["close"] and click(u,ui,full,ctx,"close").close and ctx.box.size() == 3, "no forced overweight pickup")
	render(u,ui,r,ctx,zoom)
	check(click(u,ui,r,ctx,u.regions.keys()[0]).event == "take" and Inv.count(r.bag,"water") == 2 and ctx.box.size() == 2, "take revealed water")
	ctx.step = ""
	ctx.tutorial = true
	render(u,ui,r,ctx,zoom)
	check(u.regions.has("close") and u.regions.has("take_%d" % ctx.box[0].id) and not u.regions.has("item_%d" % water.id), "gather without bypassing T11")
	ui.handle(r,ctx,"item_%d"%water.id,"double",Vector2.ZERO)
	check(r.water == 25.0 and Inv.count(r.bag,"water") == 2, "no early double drink during search")
	check(click(u,ui,r,ctx,"take_%d"%ctx.box[0].id).event == "take" and Inv.count(r.bag,"scrap") == 1, "take repair supplies before closing")
	ctx = {"step":"select_water"}
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["item_%d"%water.id] and click(u,ui,r,ctx,u.regions.keys()[0]).event == "select", "select water only")
	ctx.step = "use_water"
	ui.reset()
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["use"] and click(u,ui,r,ctx,"use").event == "use" and r.water == 60.0 and Inv.count(r.bag,"water") == 1, "one drink not two")
	return true


func _ui_flow(u, zoom: float) -> bool:
	var r := fresh()
	r.rack = true
	var ctx := {"near":true}
	var ui := Bag.new()
	var bow := Inv.make(r,"bow")
	var spare := Inv.make(r,"bow",1,2,63)
	var sight := Inv.make(r,"sight")
	var water := Inv.make(r,"water",3)
	var pack := Inv.make(r,"bandage")
	var hide := Inv.make(r,"hide")
	Inv.give(r,[bow,spare,sight,water,pack,hide])
	Inv.equip(r,bow.id)
	Inv.give(r,[Inv.make(r,"med"),Inv.make(r,"scrap",3)],"cargo")
	ui.selected = bow.id
	render(u,ui,r,ctx,zoom)
	check(u.regions.has("scope") and u.regions.has("grip") and u.regions.has("unequip") and not u.regions.has("use"), "only relevant equipment actions")
	var start := Inv.spread(r,true)
	check(click(u,ui,r,ctx,"scope").event == "scope" and Inv.weapon(r).scope and Inv.spread(r,true) < start, "button mounts optic")
	render(u,ui,r,ctx,zoom)
	check(click(u,ui,r,ctx,"scope").event == "scope" and not Inv.weapon(r).scope and Inv.spread(r,true) == start, "button detaches optic")
	ui.selected = water.id
	render(u,ui,r,ctx,zoom)
	check(u.regions.has("use") and not u.regions.has("equip"), "water cannot equip")
	for i in 5:
		var key := "quick_%d" % i
		check(click(u,ui,r,ctx,key).event == "assign" and r.quick[i] == "water", "bind quick slot %d" % i)
		check(click(u,ui,r,ctx,key,"right").event == "assign" and r.quick[i] == "", "clear quick slot %d" % i)
	var water_key := "item_%d" % water.id
	var from: Vector2 = u.regions[water_key].get_center()
	var to: Vector2 = u.regions.quick_3.get_center()
	ui.handle(r,ctx,water_key,"press",from)
	ui.handle(r,ctx,"","motion",to)
	render(u,ui,r,ctx,zoom,to)
	check(ui.handle(r,ctx,"quick_3","release",to).event == "assign" and r.quick[3] == "water", "drag to quick slot")
	click(u,ui,r,ctx,water_key,"right")
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["menu_use","menu_transfer","menu_drop"], "menu traps input")
	check(click(u,ui,r,ctx,"menu_use").event == "use" and r.water == 60.0 and Inv.count(r.bag,"water") == 2, "menu drink")
	ui.selected = pack.id
	render(u,ui,r,ctx,zoom)
	click(u,ui,r,ctx,"quick_0")
	check(r.quick[0] == "", "quest dressing cannot bypass confirmation")
	var before := var_to_bytes(r)
	check(click(u,ui,r,ctx,"use").event == "confirm_use" and before == var_to_bytes(r), "dressing prompts")
	render(u,ui,r,ctx,zoom)
	check(u.regions.keys() == ["cancel_bandage","confirm_bandage"], "consequence modal only")
	ui.handle(r,ctx,"drop","press",Vector2.ZERO)
	click(u,ui,r,ctx,"cancel_bandage")
	check(before == var_to_bytes(r), "cancel preserves dressing")
	render(u,ui,r,ctx,zoom)
	click(u,ui,r,ctx,"use")
	render(u,ui,r,ctx,zoom)
	var result := click(u,ui,r,ctx,"confirm_bandage")
	check(result.event == "use" and result.kind == "bandage" and r.hp == 85.0 and Inv.count(r.bag,"bandage") == 0, "confirmed use event for quest")
	check(not ui.handle(r,ctx,"confirm_bandage","press",Vector2.ZERO).has("changed") and r.hp == 85.0, "duplicate confirm rejected")
	ctx = {"search":true,"box":[Inv.make(r,"bow"),Inv.make(r,"med"),Inv.make(r,"bandage"),Inv.make(r,"tool"),Inv.make(r,"food")],"revealed":3,"progress":0.6,"title":"二楼药柜"}
	render(u,ui,r,ctx,zoom)
	check(u.regions.has("item_%d"%water.id) and u.regions.has("take_%d"%ctx.box[2].id) and not u.regions.has("take_%d"%ctx.box[3].id), "search visibility with simultaneous bag")
	check(not u.regions.has("arrange_cargo") and not u.regions.has("item_%d"%r.cargo[0].id), "cargo inaccessible away from bike")
	click(u,ui,r,ctx,"next")
	ctx.revealed = 5
	render(u,ui,r,ctx,zoom)
	check(u.regions.has("take_%d"%ctx.box[4].id) and not u.regions.has("item_%d"%ctx.box[0].id), "multi-page search")
	return true

func test_conservation() -> bool:
	# A finite supply moves between the ground, pack, rack, weapon slots and attachments.
	for seed_value in range(30):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var r := fresh()
		r.rack = true
		var ground := []
		for key in Inv.ITEMS:
			ground.append(Inv.make(r, key, 2 if key == "bow" else (37 if key == "bolt" else 1), int(key == "bow"), seed_value))
		ground.append(Inv.make(r, "water", 8))
		ground.append(Inv.make(r, "hide", 5))
		ground.append(Inv.make(r, "scrap", 10))
		ground.append(Inv.make(r, "sight", 2))
		var expected := totals(r,ground)
		for turn in 90:
			var state := var_to_bytes([r,ground])
			var n := rng.randi_range(0,8)
			var src := "bag" if rng.randi_range(0,1) else "cargo"
			var list: Array = r[src]
			var err := ""
			if n < 3 and not ground.is_empty():
				err = Inv.take(r,ground,ground[rng.randi_range(0,ground.size()-1)].id,src)
			elif n == 3:
				err = Inv.arrange(r,src)
			elif n == 4 and not r.equip.is_empty():
				var bow := Inv.weapon(r)
				var kind := "sight" if rng.randi_range(0,1) else "hide"
				err = Inv.modify(r,bow.id,kind,not bow.has(Inv.PARTS[kind]))
			elif n == 5 and not r.equip.is_empty():
				err = Inv.transfer(r,"equip",src,Inv.weapon(r).id)
			elif n == 6:
				for it in r.bag:
					if it.kind == "bow":
						err = Inv.equip(r,it.id)
						break
			elif not list.is_empty():
				var id: int = list[rng.randi_range(0,list.size()-1)].id
				if n == 7:
					ground.append(Inv.drop(r,src,id))
				elif n == 8:
					var at := Vector2i(rng.randi_range(0,4),rng.randi_range(0,3))
					err = Inv.place(r,src,src,id,at,true)
				else:
					err = Inv.transfer(r,src,"cargo" if src == "bag" else "bag",id)
			if err != "" and state != var_to_bytes([r,ground]):
				check(false,"partial transaction seed %d turn %d" % [seed_value,turn])
				return false
			if not valid(r) or totals(r,ground) != expected:
				check(false,"conservation seed %d turn %d" % [seed_value,turn])
				return false
			if turn % 15 == 0:
				r = bytes_to_var(var_to_bytes(r))
				Inv.setup(r)
		check(true,"90 operations conserved seed %d" % seed_value)
	return true

func totals(r: Dictionary, ground: Array) -> Dictionary:
	var tally := {"grams":0,"loaded":0}
	var seen := {}
	for it in r.bag + r.equip + r.cargo + ground:
		if seen.has(it.id):
			return {}
		seen[it.id] = true
		tally[it.kind] = tally.get(it.kind,0) + it.n
		tally.grams += Inv.grams(it)
		tally.loaded += it.loaded * it.n
		for kind in Inv.PARTS:
			var key: String = Inv.PARTS[kind]
			if it.has(key):
				if seen.has(it[key].id):
					return {}
				seen[it[key].id] = true
				tally[kind] = tally.get(kind,0) + 1
	return tally
