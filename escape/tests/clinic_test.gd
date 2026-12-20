extends SceneTree
## Run with --headless --path . --script res://escape/tests/clinic_test.gd
## Gameplay simulations only. No input injection, saves, scene loading or import.
const Clinic = preload("res://escape/clinic.gd")
const Layout = preload("res://escape/clinic/layout.gd")
const Sight = preload("res://escape/clinic/sight.gd")
const Space = preload("res://escape/clinic/spatial.gd")
const Combat = preload("res://escape/clinic/encounter.gd")

var c := Clinic.new()
var failures := 0
var checks := 0


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		if failures <= 20:
			push_error("clinic: " + what)


func _initialize() -> void:
	var start := Time.get_ticks_msec()
	for test in [
		"seeds", "entrances", "doors_and_fog", "combat", "sound", "wire", "mob_motion",
		"stairs_and_persistence", "survival", "walk_through", "quiet_route",
	]:
		var before := failures
		if call(test) != true:
			check(false, test + " stopped before completion")
		print("  ", test, " ", "PASS" if before == failures else "FAIL")
	print("CLINIC checks=%d failures=%d duration=%d ms" % [checks, failures, Time.get_ticks_msec() - start])
	quit(1 if failures > 0 or checks == 0 else 0)


func _play(seed_value: int = 17) -> Dictionary:
	var b := c.generate(seed_value)
	c.enter(b, "west")
	return b


func _events(b: Dictionary, dt: float, move := Vector2.ZERO, dodge := false) -> Array:
	var target := c.screen_pos(b) + (move if move != Vector2.ZERO else Vector2.UP) * 240
	return c.tick(b, dt, move, target, dodge, true)


func _hurt(events: Array) -> float:
	var result := 0.0
	for event in events:
		if event.type == "hurt":
			result += event.damage
	return result


func _aim(b: Dictionary, point: Vector2) -> Vector2:
	return c.screen_pos(b) + (point - b.pos)


func _has_path(g: Space, start: Vector2, end: Vector2) -> bool:
	var route := g.path(start, end)
	if route.is_empty() or not g.free_at(start) or not g.free_at(end):
		return false
	for i in range(1, route.size()):
		if not Space.clear(route[i - 1], route[i], g.blocks):
			return false
	return true


func seeds() -> bool:
	var stairs := {}
	var cabinets := {}
	var mobs := {}
	var wires := {}
	for n in range(40):
		var b := c.generate(n)
		check(var_to_bytes(b) == var_to_bytes(c.generate(n)), "seed reproducibility " + str(n))
		stairs[b.stairs] = true
		cabinets[b.levels[1].boxes[1].rect.position] = true
		mobs[b.levels[1].mobs.size()] = true
		wires[b.levels[1].traps[0].rect.position.x] = true
		var ids := {}
		var dressings := 0
		var boxes := c.boxes(b)
		for box in boxes:
			check(not ids.has(box.id) and box.seconds > 0.0 and box.kinds is Array[String], "cabinet metadata")
			ids[box.id] = true
			dressings += box.kinds.count("bandage")
		check(boxes.size() == 12 and dressings == 1 and boxes.any(func(box): return "bandage" in box.kinds and box.floor == 2), "six search points per floor and one sealed dressing")
		boxes[0].kinds.clear()
		check(not c.boxes(b)[0].kinds.is_empty(), "caller cannot alter source list")
		for f in b.levels:
			var geo := Space.new()
			geo.prepare(f)
			check(geo.free_at(b.stairs), "clear stair landing")
			for m in f.mobs:
				check(geo.free_at(m.pos) and geo.free_at(m.patrol), "valid original patrol")
			if f.id == 1:
				check(_has_path(geo, Vector2(124, 480), b.stairs), "west to stairs with doors shut")
				check(_has_path(geo, Vector2(1604, 480), b.stairs), "side to stairs with doors shut")
			for d in f.doors:
				d.open = true
			f.revision += 1
			geo.prepare(f)
			for box in f.boxes:
				var stop: Vector2 = box.rect.get_center()
				if box.style in [1, 2]:
					stop += Vector2(0, 65)
				elif box.style == 3:
					stop += Vector2(84, 0)
				else:
					stop.y = 480.0
				check(_has_path(geo, b.stairs, stop), "reachable %s seed %d" % [box.id, n])
				b.floor = f.id
				b.pos = stop
				check(c.prompt(b).get("id") == box.id, "valid prompt " + box.id)
			for d in f.doors:
				var shift := Vector2(56, 0) if d.rect.size.y > 24 else Vector2(0, 56)
				check(_has_path(geo, b.stairs, d.rect.get_center() + shift), "door approach " + d.id)
	check(stairs.size() == 4 and cabinets.size() == 4 and mobs.size() == 2 and wires.size() == 3, "seed variety")
	print("  seeds=40 stairs=%d placements=%d enemy_counts=%d wire_positions=%d" % [
		stairs.size(), cabinets.size(), mobs.size(), wires.size()])
	return true


func entrances() -> bool:
	var b := _play()
	for door in ["west", "side"]:
		b.floor = 2
		c.enter(b, door)
		var p := c.prompt(b)
		check(b.floor == 1 and p.type == "exit" and p.id == door, "instant exit " + door)
		check(p.at.distance_to(c.screen_pos(b)) == 44.0, "exit coordinates")
		check(c.interact(b).is_empty(), "exit belongs to host")
		var old: Vector2 = b.pos
		var events := c.tick(b, 0.6, Vector2.UP, Vector2(1, 2), false, false)
		check(events.is_empty() and b.pos == old and b.floor == 1, "outside cannot move or hurt player")
		check(c.prompt(b).id == door, "entry remains after leaving")
	# Long update and dodge must not tunnel through outer walls.
	_events(b, 1.0, Vector2.RIGHT, true)
	check(b.pos.x <= Layout.SIDE.x - Layout.BODY and c.prompt(b).id == "side", "exit never locked at wall")
	return true


func doors_and_fog() -> bool:
	var b := _play()
	var f: Dictionary = b.levels[0]
	var door: Dictionary = f.doors[0]
	var dog: Dictionary = f.mobs[0]
	var g := Space.new()
	g.prepare(f)
	b.pos = Vector2(648, 418)
	_events(b, 0.01)
	check(c.prompt(b).id == door.id, "door in range")
	check(not Sight.visible(b, g, dog.pos) and not Sight.explored(f, dog.pos), "no sight through door")
	check(c.shoot(b, _aim(b, dog.pos), 50, 1.5).hit == false, "no damage through door")
	check(c.interact(b).noise == 0.0 and door.open, "quiet opening")
	g.prepare(f)
	check(Sight.visible(b, g, dog.pos) and Sight.explored(f, dog.pos), "open door reveals threat")
	b.pos = door.rect.get_center()
	c.interact(b)
	check(door.open, "do not close on player")
	b.pos = Vector2(648, 418)
	var original: Vector2 = dog.pos
	dog.pos = door.rect.get_center()
	c.interact(b)
	check(door.open, "do not close on living enemy")
	dog.pos = original
	c.interact(b)
	g.prepare(f)
	check(not door.open and not Sight.visible(b, g, dog.pos) and Sight.explored(f, dog.pos), "close hides actor and retains floor")
	_events(b, 0.48, Vector2.UP, true)
	check(b.pos.y >= 382.0 and b.pos.y < 383.0, "dodge stops at door face")
	check(c.interact(b, true).noise == 12.0 and door.broken, "breach")
	check(c.prompt(b).is_empty(), "broken door cannot be closed")
	_events(b, 0.4, Vector2.UP)
	check(b.pos.y < 344.0, "cross after opening")
	g.prepare(f)
	check(Sight.visible(b, g, Vector2(650, 270)), "same room visible")
	b.pos = Vector2(980, 480)
	b.face = Vector2.RIGHT
	check(Sight.visible(b, g, Vector2(1500, 480)), "aim extends light")
	b.face = Vector2.LEFT
	check(not Sight.visible(b, g, Vector2(1500, 480)), "turning dims distant floor")
	return true


func combat() -> bool:
	var b := _play()
	var f: Dictionary = b.levels[0]
	var a: Dictionary = f.mobs[0]
	var z: Dictionary = f.mobs[1]
	b.pos = Vector2(420, 200)
	var blocked := c.shoot(b, _aim(b, Vector2(900, 200)), 8, 1.5)
	check(not blocked.hit and absf(blocked.end.x - c.screen_pos(b).x - 60.0) < 0.01, "precise wall hit")
	b.pos = Vector2(520, 480)
	a.pos = Vector2(690, 480)
	z.pos = Vector2(608, 480)
	z.face = Vector2.UP
	var shot := c.shoot(b, _aim(b, Vector2(560, 480)), 8, 1.5)
	check(shot.hit and not shot.kill and not shot.weak and z.hp == 8.0 and a.hp == 16.0, "nearest body, aim is a direction")
	check(shot.end.distance_to(_aim(b, z.pos - Vector2(17, 0))) < 0.01, "world to canvas")
	z.face = Vector2.LEFT
	shot = c.shoot(b, _aim(b, a.pos), 8, 1.5)
	check(shot.weak and shot.kill and z.hp == 0.0, "critical nose hit")
	a.face = Vector2.LEFT
	var critical := c.shoot(b, _aim(b, a.pos), 8, 1.5)
	check(critical.hit and critical.weak and not critical.kill and a.hp == 4.0, "caller weak factor")
	_events(b, 0.2)
	check(b.flash == 0.0, "shot tracer expires")
	b.pos = Vector2(f.boxes[0].rect.get_center()) - Vector2(105, 0)
	a.pos = b.pos + Vector2(215, 0)
	check(not c.shoot(b, _aim(b, a.pos), 8, 1.5).hit, "counter is cover")
	return true


func sound() -> bool:
	var b := _play()
	b.pos = Vector2(648, 420)
	var f: Dictionary = b.levels[0]
	var near: Dictionary = f.mobs[0]
	var far: Dictionary = f.mobs[1]
	near.pos = Vector2(648, 244)
	far.pos = Vector2(966, 232)
	c.shoot(b, _aim(b, Vector2(648, 560)), 8, 1.5)
	check(near.alert > 0 and far.alert == 0, "crossbow audible for four metres only")
	_events(b, 0.3)
	check(near.pos.y > 244.0 and not near.seen, "investigate through a closed door")
	check(b.sound_time > 0 and absf(b.sound.length() - 1.0) < 0.001, "hidden feet disclose direction only")
	c.interact(b, true)
	check(far.alert > 0.0 and far.target == f.doors[0].rect.get_center(), "break draws distant dog")
	check(b.levels[1].mobs[0].alert == 0.0, "noise does not teleport upstairs")
	return true


func wire() -> bool:
	for mode in ["disarm", "cross", "avoid"]:
		var b := _play()
		b.floor = 2
		var t: Dictionary = b.levels[1].traps[0]
		var middle: Vector2 = t.rect.get_center()
		b.pos = middle + Vector2(65, -80 if mode == "avoid" else 0)
		if mode == "disarm":
			check(c.prompt(b).type == "trap" and c.interact(b).trap == "wire", "wire interaction before contact")
		var hit := _hurt(_events(b, 0.42, Vector2.LEFT, true))
		check(b.pos.x < middle.x - 45.0, "move past wire")
		check(t.armed == (mode == "avoid") and t.tripped == (mode == "cross"), "wire state " + mode)
		check(hit == (Combat.WIRE_HURT if mode == "cross" else 0.0), "wire value " + mode)
		check(_hurt(_events(b, 0.42, Vector2.RIGHT, true)) == 0.0, "wire cannot double fire")
	return true


func mob_motion() -> bool:
	var b := _play()
	var f: Dictionary = b.levels[0]
	var m: Dictionary = f.mobs[0]
	var door: Dictionary = f.doors[0]
	var geom := Space.new()
	b.pos = Vector2(648, 418)
	c.interact(b)
	geom.prepare(f)
	# Pursuit around a corner using the last heard location, then direct sight.
	m.pos = Vector2(928, 238)
	m.alert = 7.0
	m.target = Vector2(656, 466)
	b.pos = m.target
	var clear_every_step := true
	var advanced := false
	for i in 150:
		_events(b, 0.05)
		if not geom.free_at(m.pos):
			clear_every_step = false
		if m.pos.y > door.rect.end.y and m.seen:
			advanced = true
			break
	check(clear_every_step and advanced, "dog navigates around crate through open doorway")
	var dead_pos: Vector2 = m.pos
	m.hp = 0.0
	var guard: Dictionary = f.mobs[1]
	var patrol_before: Vector2 = guard.pos
	for i in 20:
		check(c.tick(b, 0.25, Vector2.RIGHT, Vector2.ZERO, false, false).is_empty(), "no attack while outside")
	check(guard.pos != patrol_before and guard.hp == 16.0, "off-floor patrol still moves")
	check(m.hp == 0.0 and m.pos == dead_pos, "corpse stays down")
	return true


func stairs_and_persistence() -> bool:
	var b := _play()
	b.pos = Vector2(648, 418)
	c.interact(b, true)
	b.levels[0].mobs[0].hp = 0.0
	var survivor: Dictionary = b.levels[0].mobs[1]
	survivor.hp = 3.0
	b.pos = b.stairs
	check(c.prompt(b).type == "stairs", "stairs prompt")
	check(c.interact(b).floor == 2 and b.pos == b.stairs and c.prompt(b).type == "stairs", "return landing")
	check(c.interact(b).is_empty() and b.floor == 2, "ignore bounce on duplicate press")
	var wire: Dictionary = b.levels[1].traps[0]
	_events(b, 0.4)
	b.pos = wire.rect.get_center() + Vector2(55, 0)
	c.interact(b)
	b.pos = b.stairs
	var expected := var_to_bytes(b)
	var loaded: Dictionary = bytes_to_var(expected)
	c = Clinic.new()
	check(c.prompt(loaded).type == "stairs" and var_to_bytes(loaded) == expected, "load in second floor without re-entry")
	for i in 4:
		_events(loaded, 0.45)
		c.interact(loaded)
		check(loaded.floor == (1 if i % 2 == 0 else 2), "repeat stairs")
		check(loaded.levels[0].doors[0].broken and loaded.levels[0].mobs[0].hp == 0.0 and loaded.levels[0].mobs[1].hp == 3.0, "door and dog state")
		check(not loaded.levels[1].traps[0].armed, "trap stays dismantled")
	c.enter(loaded, "side")
	check(loaded.floor == 1 and c.prompt(loaded).id == "side", "re-entry starts on floor 1")
	check(not loaded.levels[1].traps[0].armed and loaded.levels[0].doors[0].broken, "re-enter preserves changes")
	check(c.return_seconds(loaded) == 0, "already at entrance")
	return true


func survival() -> bool:
	for dodge in [true, false]:
		var b := _play()
		b.pos = Vector2(764, 480)
		var m: Dictionary = b.levels[0].mobs[0]
		m.pos = Vector2(825, 480)
		check(_hurt(_events(b, 0.3)) == 0.0 and m.wind > 0.0, "windup precedes contact")
		var hurt := _hurt(_events(b, 0.60, Vector2.ZERO, dodge))
		check(hurt == (0.0 if dodge else Layout.BITE), "one strike or dodge")
		check(_hurt(_events(b, 1.0)) == 0.0, "recovery prevents double hit")
		if not dodge:
			var total := hurt + _hurt(_events(b, 23.0))
			check(total >= 100, "idle player can die indoors")
			print("  idle damage over 24.9 s = ", total)
	return true


# End-to-end local route. Advance the actual player via the normal tick API.
# Only the arrival point is inspected, no coordinate injection en route.
func _walk(b: Dictionary, target: Vector2) -> float:
	var start: Vector2 = b.pos
	var seconds := start.distance_to(target) / Layout.WALK
	var face := start.direction_to(target)
	var hurt := 0.0
	while seconds > 0.00001:
		var dt := minf(0.24, seconds)
		hurt += _hurt(_events(b, dt, face))
		seconds -= dt
	check(target.distance_to(b.pos) < 0.1, "blocked: %s to %s reached %s" % [start, target, b.pos])
	return hurt


func walk_through() -> bool:
	for n in [0, 7, 17, 41]:
		var b := _play(n)
		var x: float = b.stairs.x
		var y: float = b.stairs.y
		var desk: Vector2 = b.levels[0].boxes[0].rect.get_center()
		var hurt := _walk(b, Vector2(desk.x, 480))
		check(c.prompt(b).id == "clinic_1_desk", "desk on direct path")
		check(c.interact(b).is_empty(), "host owns searching")
		hurt += _walk(b, Vector2(x, 480))
		hurt += _walk(b, Vector2(x, y))
		c.interact(b)
		check(b.floor == 2, "walk upstairs")
		hurt += _walk(b, Vector2(x, 480))
		var wire: Vector2 = b.levels[1].traps[0].rect.get_center()
		hurt += _walk(b, wire + Vector2(62, 0))
		check(c.prompt(b).type == "trap", "trap on straight route")
		c.interact(b)
		hurt += _walk(b, Vector2(552, 480))
		check(c.prompt(b).id == "pharmacy", "pharmacy door")
		c.interact(b)
		var box: Vector2 = b.levels[1].boxes[1].rect.get_center()
		hurt += _walk(b, Vector2(box.x + 88, 480))
		check(c.prompt(b).id == "clinic_2_pharmacy", "dressing cabinet")
		var eta := c.return_seconds(b)
		check(eta >= 14 and eta <= 25, "usable return estimate")
		hurt += _hurt(_events(b, 6.0))
		hurt += _walk(b, Vector2(x, 480))
		hurt += _walk(b, b.stairs)
		c.interact(b)
		check(b.floor == 1, "walk downstairs")
		hurt += _walk(b, Vector2(x, 480))
		hurt += _walk(b, Vector2(124, 480))
		check(c.prompt(b).id == "west" and hurt < 100.0, "full round trip without kills")
		print("  walk seed=", n, " stairs=", b.stairs, " desk=", desk, " wire=", wire, " case=", box, " damage=", hurt, " exit estimate=", eta)
	return true


func quiet_route() -> bool:
	var b := _play(17)
	var x: float = b.stairs.x
	var damage := _walk(b, Vector2(x, 480))
	damage += _walk(b, b.stairs)
	c.interact(b)
	damage += _walk(b, Vector2(x, 736))
	damage += _walk(b, Vector2(552, 736))
	check(c.prompt(b).id == "service", "optional untrapped corridor")
	c.interact(b)
	damage += _walk(b, Vector2(428, 736))
	c.interact(b)
	check(not b.levels[1].doors[1].open, "shut service door behind you")
	damage += _walk(b, Vector2(428, 480))
	var box: Vector2 = b.levels[1].boxes[1].rect.get_center()
	damage += _walk(b, Vector2(box.x + 88, 480))
	check(c.prompt(b).id == "clinic_2_pharmacy", "untrapped route reaches objective")
	damage += _hurt(_events(b, 6.0))
	check(damage == 0 and b.levels[1].traps[0].armed, "can search without aggro or disarming wire")
	check(c.return_seconds(b) > 0, "estimate works inside a closed room")
	print("  bypass seed=17 unarmed damage=", damage)
	return true
