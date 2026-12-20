extends RefCounted

# Simulation state lives in the run. Rendering resources, nav grids and LOS
# tables are disposable; a newly constructed instance can resume any save.
const Layout = preload("res://escape/clinic/layout.gd")
const Space = preload("res://escape/clinic/spatial.gd")
const Sight = preload("res://escape/clinic/sight.gd")
const Encounter = preload("res://escape/clinic/encounter.gd")
const Art = preload("res://escape/clinic/clinic_art.gd")
const MAX_STEP := 1.0 / 30.0

var _grids: Array[Space] = [Space.new(), Space.new()]
var _sight := Sight.new()
var _art := Art.new()


func _ensure_mob_ids(b: Dictionary) -> void:
	var site := String(b.get("site", "clinic"))
	for level in b.levels:
		for i in level.mobs.size():
			if not level.mobs[i].has("id"):
				level.mobs[i].id = "%s_f%d_m%d" % [site, int(level.id), i]


# Old saves store the full level. Append only missing props and never move a
# sleeping dog, a player, a dropped item or an old chest under a new obstacle.
func extend_layout(b:Dictionary, template:Dictionary, ground:Array) -> void:
	for f in b.levels:
		var known:={}
		for old in f.boxes: known[old.id]=true
		var occupied:=[Layout.stair_rect(b)]
		for m in f.mobs:
			occupied.append(Rect2(m.pos,Vector2.ONE).grow(Layout.BODY+2))
		if b.floor==f.id: occupied.append(Rect2(b.pos,Vector2.ONE).grow(Layout.BODY+2))
		for drop in ground:
			if drop.get("indoor",false) and drop.floor==f.id and drop.site==b.get("site","clinic"):
				occupied.append(Rect2(drop.pos,Vector2.ONE).grow(12))
		for door in f.doors: occupied.append(door.rect.grow(26))
		for item in template.levels[f.id-1].boxes:
			if item.id in known: continue
			var solids:=Layout.obstacles(f,true)
			var rect:Rect2=item.rect
			var placed:=false
			for radius in [0,48,88,128,168,216,272]:
				for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP,Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
					var candidate:=Rect2(rect.position+axis*radius,rect.size)
					if not Rect2(80,96,1568,768).encloses(candidate): continue
					if solids.any(func(ob): return ob.intersects(candidate)): continue
					if occupied.any(func(ob): return ob.intersects(candidate)): continue
					item.rect=candidate
					f.boxes.append(item)
					f.revision+=1
					placed=true
					break
				if placed: break

func visible_drop(b:Dictionary,spot:Dictionary,pickup:bool=false) -> bool:
	if spot.get("site","")!=b.get("site","clinic") or spot.get("floor",0)!=b.floor: return false
	var pos:Vector2=spot.pos
	if pickup and pos.distance_squared_to(b.pos)>75.0*75.0: return false
	var geometry:=_geometry(b.levels[b.floor-1])
	return Space.clear(b.pos,pos,geometry.solids) if pickup else Sight.visible(b,geometry,pos)

func generate(seed_value: int) -> Dictionary:
	return Layout.make(seed_value)


func _geometry(f: Dictionary) -> Space:
	var grid := _grids[int(f.id) - 1]
	grid.prepare(f)
	return grid


func _arrive(b: Dictionary, floor_no: int, pos: Vector2, face: Vector2) -> void:
	b.floor = floor_no
	b.pos = pos
	b.face = face
	b.sound_time = 0.0
	b.noise_left = 0.0
	b.foot = 0.0
	b.flash = 0.0
	b.shot = {}
	var f: Dictionary = b.levels[floor_no - 1]
	_sight.refresh(b, f, _geometry(f))


func enter(b: Dictionary, door: String) -> void:
	_ensure_mob_ids(b)
	b.entry = "side" if door == "side" else "west"
	b.transit = 0.0
	b.hurt = 0.0
	var face := Vector2.LEFT if door == "side" else Vector2.RIGHT
	_arrive(b, 1, Layout.exit_pos(b.entry) + face * 44.0, face)


func boxes(b: Dictionary) -> Array:
	_ensure_mob_ids(b)
	# Metadata only. Loot contents, partial searches and emptied inventories
	# belong exclusively to the caller's r.boxes, keyed by these stable IDs.
	var result := []
	for f in b.levels:
		for box in f.boxes:
			result.append({
				"id": box.id, "title": box.title, "seconds": box.seconds,
				"kinds": box.kinds.duplicate(), "floor": f.id, "pos": box.rect.get_center(),
			})
	return result


func screen_pos(b: Dictionary) -> Vector2:
	return b.pos + Layout.offset(b.pos)


func _facing(b: Dictionary, aim: Vector2) -> Vector2:
	var delta := aim - screen_pos(b)
	return delta.normalized() if delta.length_squared() > 0.01 else b.face


func tick(b: Dictionary, dt: float, move: Vector2, aim: Vector2, dodging: bool, active: bool, walk_factor: float = 1.0) -> Array:
	_ensure_mob_ids(b)
	var events := []
	if dt <= 0.0:
		return events
	for level in b.levels:
		if not active or level.id != b.floor:
			Encounter.unattended(level, _geometry(level), dt)
	if not active:
		return events
	var f: Dictionary = b.levels[b.floor - 1]
	var geometry := _geometry(f)
	b.transit = maxf(0.0, b.transit - dt)
	var velocity := move.limit_length() * walk_factor * (Layout.RUN if dodging else Layout.WALK)
	if velocity != Vector2.ZERO:
		b.pace = clampf(move.length(), 0.5, 1.0) * walk_factor
	var remaining := dt
	while remaining > 0.000001:
		var step := minf(MAX_STEP, remaining)
		remaining -= step
		b.hurt = maxf(0.0, b.hurt - step)
		b.flash = maxf(0.0, b.flash - step)
		b.sound_time = maxf(0.0, b.sound_time - step)
		b.noise_left = maxf(0.0, b.noise_left - step)
		b.foot = maxf(0.0, b.foot - step)
		if velocity != Vector2.ZERO:
			b.pos = geometry.slide(b.pos, velocity * step)
		Encounter.step(b, f, geometry, step, dodging, events)
	b.face = _facing(b, aim)
	_sight.refresh(b, f, geometry)
	return events


func _action(b: Dictionary, id: String, kind: String, label: String, point: Vector2) -> Dictionary:
	return {"id": id, "type": kind, "label": label, "at": point + Layout.offset(b.pos)}


func prompt(b: Dictionary) -> Dictionary:
	var f: Dictionary = b.levels[b.floor - 1]
	var p: Vector2 = b.pos
	if b.floor == 1:
		for door in ["west", "side"]:
			var exit := Layout.exit_pos(door)
			if p.distance_to(exit) <= 86.0:
				return _action(b, door, "exit", "从西门撤离" if door == "west" else "从侧门撤离", exit)
	var stairs := Layout.stair_rect(b)
	if Space.nearest(stairs, p).distance_to(p) <= 38.0:
		return _action(b, "stairs", "stairs", "上二楼" if b.floor == 1 else "下一楼", b.stairs)
	var geometry := _geometry(f)
	for trap in f.traps:
		var wire := Space.nearest(trap.rect, p)
		if trap.armed and wire.distance_to(p) <= 74.0 and Space.clear(p, wire, geometry.solids):
			return _action(b, trap.id, "trap", "拆除绊线", wire)
	for box in f.boxes:
		if box.get("empty",false): continue
		var near := Space.nearest(box.rect, p)
		if near.distance_to(p) <= 64.0 and Space.clear(p, near, geometry.solids):
			return _action(b, box.id, "box", "搜索 · " + box.title, box.rect.get_center())
	for door in f.doors:
		if door.broken:
			continue
		var near := Space.nearest(door.rect, p)
		if p.distance_to(near) <= 60.0 and Space.clear(p, near, geometry.solids):
			var label := ("关门 · " if door.open else "开门 · ") + String(door.get("label",Layout.DOOR_NAMES.get(door.id,"门")))
			return _action(b, door.id, "door", label, door.rect.get_center())
	return {}


func interact(b: Dictionary, force: bool = false) -> Dictionary:
	var action := prompt(b)
	if action.is_empty() or (force and action.type != "door"):
		return {}
	var f: Dictionary = b.levels[b.floor - 1]
	if action.type == "stairs":
		if b.transit > 0.0:
			return {}
		b.transit = 0.35
		_arrive(b, 3 - int(b.floor), b.stairs, Vector2.DOWN if b.stairs.y < 480 else Vector2.UP)
		var upper:String={"clinic":"药房在西侧","east":"寻找调度柜","depot":"西北侧有精密库"}[b.get("site","clinic")]
		return {"text": "二层 · "+upper if b.floor == 2 else "一层 · 可从西门或侧门撤离", "floor": b.floor}
	if action.type == "trap":
		for t in f.traps:
			if t.id == action.id:
				t.armed = false
				return {"text": "绊线已拆除", "trap": t.id}
	if action.type == "door":
		for d in f.doors:
			if d.id != action.id:
				continue
			if d.open and force:
				return {"text": "门已打开，无需破门。"}
			var text := "门已打开"
			if d.open and not force:
				var frame: Rect2 = d.rect.grow(Layout.BODY)
				if frame.has_point(b.pos):
					return {"text": "先退开一步再关门。"}
				for m in f.mobs:
					if m.hp > 0.0 and frame.has_point(m.pos):
						return {"text": "有东西卡在门中间。"}
				text = "门已关上"
			d.open = force or not d.open
			d.broken = force
			f.revision += 1
			b.sound_time = 0.0
			if force:
				Encounter.noise(b, f, d.rect.get_center(), Encounter.BREACH)
				text = "门锁撞断了，响声传得很远。"
			_sight.refresh(b, f, _geometry(f))
			return {"text": text, "door": d.id, "noise": Encounter.BREACH if force else 0.0}
	# Search and extraction are caller-owned transactions.
	return {}


func shoot(b: Dictionary, aim: Vector2, damage: float, weak_factor: float) -> Dictionary:
	_ensure_mob_ids(b)
	var f: Dictionary = b.levels[b.floor - 1]
	b.face = _facing(b, aim)
	return Encounter.shoot(b, f, _geometry(f), b.face, damage, weak_factor)


func return_seconds(b: Dictionary) -> int:
	var start: Vector2 = b.pos
	var seconds := 0.0
	if b.floor == 2:
		seconds += _geometry(b.levels[1]).travel(start, b.stairs) + 0.75
		start = b.stairs
	var exit := Layout.exit_pos(b.entry)
	var pad := Vector2.RIGHT if b.entry == "west" else Vector2.LEFT
	seconds += _geometry(b.levels[0]).travel(start, exit + pad * 44.0)
	return ceili(seconds / b.pace)


func draw(u, b: Dictionary, actors, look: Dictionary, aim: Vector2, moving: bool, armed: bool, reduced: bool, overlay:=Callable(), gear:Dictionary={}) -> void:
	var f: Dictionary = b.levels[b.floor - 1]
	var g := _geometry(f)
	_sight.refresh(b, f, g)
	_art.paint(u, b, f, g, _sight, actors, look, _facing(b, aim), moving, armed, reduced, return_seconds(b),overlay,gear)


func draw_map(u, b: Dictionary) -> void:
	var f: Dictionary = b.levels[b.floor - 1]
	var g := _geometry(f)
	_sight.refresh(b, f, g)
	_art.map(u, b, f, g, _sight, return_seconds(b))
