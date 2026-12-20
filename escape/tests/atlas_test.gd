extends SceneTree
# Godot --headless --path . --script res://escape/tests/atlas_test.gd
const Atlas = preload("res://escape/atlas.gd")
const Intel = preload("res://escape/atlas/intel.gd")
const Chart = preload("res://escape/atlas/chart.gd")
var atlas := Atlas.new()
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("ATLAS " + message)

func _initialize() -> void:
	for test in ["clock_and_eta", "journey", "routes_by_seed", "edge_and_turn", "moving_replan",
			"front_and_blockade", "tutorial_actions", "label_layout"]:
		check(call(test) == true, test + " completed")
	print("ATLAS checks=%d failures=%d" % [checks, failures])
	quit(1 if failures or checks < 5 else 0)

func clock_and_eta() -> bool:
	for sample in [[0, -1.5, "平静"], [720, -1.38, "活跃"], [1200, -1.06, "预警"],
			[1380, -0.88, "暴动"], [1680, -0.213333333333, "暴动"]]:
		check(absf(atlas.fog(sample[0]) - sample[1]) < 0.000001, "position at %d" % sample[0])
		check(atlas.phase(sample[0]) == sample[2], "phase at %d" % sample[0])
	for t in [0, 100, 768, 1024, 1214, 1420, 1800, 14400]:
		for dt in [0, 1, 60, 1000, 3021, 48001]:
			check(absf(atlas.eta(atlas.fog(t + dt), t) - dt) < 0.00001, "eta %d + %d" % [t, dt])
	return true

func journey() -> bool:
	var w := atlas.generate(100)
	check(atlas.advance(w, 0.9, 16.0).is_empty(), "no tutorial stop")
	check(atlas.turn(w, 18.0) == "", "turn")
	atlas.advance(w, 0.04, 31.0)
	atlas.advance(w, 0.04, 44.0)
	check(absf(atlas.east(w) - 0.82) < 0.000001, "return distance")
	return true

func _reach(w: Dictionary, target: String, t: float = 0.0) -> bool:
	var err := atlas.select(w, target, t, 12.0)
	if err:
		check(false, "%s cannot reach %s %s" % [w.node, target, err])
		return false
	var planned: Array = w.path.duplicate()
	var before: float = w.total
	var km: float = atlas.plans(w, t, 12.0)[target].km
	for step in range(planned.size() + 1):
		var result := atlas.advance(w, 100.0, t)
		if result.get("arrived", "") == target:
			check(absf(w.total - before - km) < 0.000001, "odometer matches forecast")
			check(w.nodes[target].seen and atlas.near(w) == target, "seen and near " + target)
			return true
		if result.get("reason", "") != "fork":
			check(false, "unexpected stop %s %s" % [str(planned), str(result)])
			return false
	return false

func routes_by_seed() -> bool:
	var patterns := {}
	var lengths := {}
	for seed_value in range(1, 65):
		var w := atlas.generate(seed_value)
		var ref := atlas.generate(seed_value)
		check(var_to_bytes(w) == var_to_bytes(ref), "reproducible seed %d" % seed_value)
		patterns[str(w.edges)] = true
		var stamp := "seed %d " % seed_value
		for id in w.nodes:
			var deadline := atlas.eta(w.nodes[id].east, 0.0)
			check(not atlas.is_swallowed(w, id, deadline - 0.0001), stamp + "just before " + id)
			check(atlas.is_swallowed(w, id, deadline) and atlas.eta(w.nodes[id].east, deadline) == 0.0,
					stamp + "closed at deadline " + id)
		for id in ["start", "parts", "fork", "trader", "clinic", "east"]:
			check(w.nodes.has(id), stamp + id)
			for to in w.nodes[id].links:
				check(w.nodes[to].links[id] == w.nodes[id].links[to], "symmetric road")
		check(w.nodes.fork.east > 0.95 and w.nodes.fork.east <= 1.05, stamp + "fork position")
		for x in [0.1, 0.3, 0.58, w.nodes.parts.east, 0.9, 0.95]:
			var result := atlas.advance(w, x - atlas.east(w), x * 300.0)
			check(result.is_empty() and absf(atlas.east(w) - x) < 0.000001, stamp + "tutorial approach %.3f" % x)
		check(w.nodes.parts.seen, stamp + "reachable parts")
		check(atlas.advance(w, 3.0, 300.0).arrived == "fork", stamp + "fork stop")
		var long: Dictionary = bytes_to_var(var_to_bytes(w))
		var quick := w.duplicate(true)
		check(_reach(quick, "short", 700.0) and _reach(quick, "east", 900.0), stamp + "short route")
		check(quick.nodes.short.seen and not quick.nodes.clinic.seen, stamp + "avoids clinic")
		check(_reach(long, "trader", 900.0), stamp + "market")
		check(_reach(long, "clinic", 1080.0), stamp + "building")
		check(_reach(long, "east", 1800.0), stamp + "rejoin")
		check(long.total > quick.total + 0.12, stamp + "real detour")
		lengths[roundi((long.total - quick.total) * 1000)] = true
		check(_reach(long, "ridge", 1800.0) and _reach(long, "horizon", 1920.0), stamp + "continue east via ridge")
		check(_reach(quick, "span", 1800.0) and _reach(quick, "horizon", 1920.0), stamp + "continue east via water tower")
		check(atlas.turn(long, 2100.0) == "" and long.dir == -1, stamp + "turn at end")
		check(_reach(long, "clinic", 900.0) and _reach(long, "parts", 900.0), stamp + "revisit")
		if "ravine" not in long.options: check(_reach(long,"fork"), stamp + "read ferry sign again")
		check(_reach(long, "ravine"), stamp + "optional ferry")
		check(_reach(long, "fork"), stamp + "leave ferry")
		check(atlas.eta(w.nodes.ravine.east, 1380.0) < 300.0, stamp + "first riot swallows ferry")
		check(atlas.is_swallowed(w, "ravine", 1680.0) and not atlas.is_swallowed(w, "start", 1680.0), stamp + "only ferry swallowed")
		var warning := atlas.plans(w, 1210.0, 12.0)
		check(warning.ravine.error != "" and warning.trader.error == "", stamp + "reroute during warning")
		check(atlas.select(w, "ravine", 1680.0, 22.0) != "", stamp + "blocked detour")
		check(_reach(w,"trader",1680.0) and _reach(w, "clinic", 1680.0), stamp + "clinic stays open")
	check(patterns.size() == 4 and lengths.size() > 25, "branch connections and lengths vary")
	print("ATLAS seeds=64 topologies=%d detour_lengths=%d" % [patterns.size(), lengths.size()])
	return true

func edge_and_turn() -> bool:
	for seed_value in [1, 2, 3, 4, 17, 42, 100, 431, 21768, 77211, 994311]:
		var world := atlas.generate(seed_value)
		for pair in world.edges:
			for direction in [1, -1]:
				var w := world.duplicate(true)
				var a: String = pair[0 if direction > 0 else 1]
				var b: String = pair[1 if direction > 0 else 0]
				w.node = a
				w.signed = true
				Intel.mark(w,a,Intel.VISITED)
				Intel.survey(w,a)
				Intel.opened(w,a,b)
				w.path = [b]
				w.dir = direction
				w.target = b
				var km: float = w.nodes[a].links[b]
				var name := "%d %s -> %s" % [seed_value, a, b]
				check(atlas.advance(w, km * 0.4, 0.0).is_empty(), name + " enter edge")
				check(w.node == a and w.edge == pair and atlas.near(w) == "", name + " endpoints")
				check(absf(atlas.distance_to(w, a) + km * 0.4) < 1e-7, name + " signed back")
				check(absf(atlas.distance_to(w, b) - km * 0.6) < 1e-7, name + " signed forward")
				for other in w.nodes:
					if other not in pair:
						check(atlas.distance_to(w, other) == INF, name + " nonadjacent " + other)
				var point := atlas.east(w)
				var saved := var_to_bytes(w)
				w = bytes_to_var(saved)
				check(var_to_bytes(w) == saved, name + " serialized")
				check(atlas.turn(w, 0.0) == "" and w.dir == -direction, name + " turn")
				check(atlas.east(w) == point and w.node == a and w.edge == pair, name + " no teleport")
				check(absf(atlas.distance_to(w, a) - km * 0.4) < 1e-7, name + " signed after turn")
				check(atlas.advance(w, km * 0.15, 0.0).is_empty(), name + " reverse segments")
				check(absf(atlas.distance_to(w, a) - km * 0.25) < 1e-7, name + " reverse progress")
				check(atlas.turn(w, 0.0) == "" and w.dir == direction, name + " reverse twice")
				check(atlas.select(w, b, 0.0, 12.0) == "", name + " retarget")
				var result := atlas.advance(w, km * 2, 0.0)
				check(result.get("arrived") == b and w.node == b and w.edge.is_empty(), name + " arrive")
				check(absf(w.total - km * 1.30) < 0.000001, name + " no overshoot")
				check(atlas.near(w) == b and atlas.distance_to(w, b) == 0, name + " parked")
	return true

func moving_replan() -> bool:
	var w := atlas.generate(3456)
	atlas.advance(w, 0.907, 300)
	Intel.read_sign(w)
	var at_sign := var_to_bytes(w)
	check(atlas.advance(w, -0.1, 300).is_empty() and atlas.advance(w, 0.0, 300).is_empty(), "nonpositive travel")
	check(var_to_bytes(w) == at_sign, "stationary means stationary")
	check(atlas.on_west_road(w), "sign on tutorial road")
	check("parts" in atlas.parking_nodes(w, 900.0), "parts reports parking")
	check(not atlas.can_park(w, "ravine", 1800.0), "swallowed ferry is not parking")
	check(atlas.select(w, "clinic", 500, 12.0) != "", "no deep link from first sign")
	check(atlas.select(w,"trader",500,12.0) == "", "market from sign")
	check(w.path == ["fork", "trader"], "chosen route")
	check(atlas.advance(w, 2.0, 600).arrived == "fork" and w.target == "trader", "fork holds through route")
	check(atlas.advance(w, 0.05, 620).is_empty(), "partial route")
	var point := atlas.east(w)
	var odo: float = w.total
	check(atlas.select(w, "short", 620, 12.0) == "" and w.dir == -1, "turn back to different branch")
	check(w.path == ["fork", "short"] and atlas.east(w) == point and w.total == odo, "no hopping between branches")
	check(atlas.advance(w, 0.07, 641).arrived == "fork", "returns to physical junction")
	check(w.dir == 1 and w.path == ["short"], "new heading at junction")
	check(atlas.advance(w, 2.0, 780).arrived == "short", "different branch reached")
	check(not w.nodes.trader.seen and not w.nodes.clinic.seen, "preview cannot reveal")
	check(_reach(w,"fork") and _reach(w, "ravine", 0.0), "switch to ferry")
	check(not atlas.on_west_road(w), "ferry detached from opening stops")
	atlas.turn(w, 0.0)
	atlas.advance(w, 0.8, 0.0)
	check(not atlas.on_west_road(w), "ferry edge detached despite overlapping x")
	return true

func front_and_blockade() -> bool:
	var w := atlas.generate(11)
	atlas.advance(w,2.0,300)
	check(_reach(w, "ravine"), "ferry before riot")
	var deadline := atlas.eta(atlas.east(w), 0.0)
	var now := deadline - 15.0
	var gap := atlas.east(w) - atlas.current_fog(w, now)
	check(gap > 0 and gap < atlas.FRONT_KM, "in the front, still alive")
	var trapped := w.duplicate(true)
	check(atlas.turn(w, now) == "" and w.dir == 1, "turn in the front")
	for i in range(45):
		check(atlas.advance(w, 12.0 / 3600.0, now + i).is_empty(), "escape the front")
	check(atlas.east(w) - atlas.current_fog(w, now + 45) > gap, "increasing distance to fog")
	check(atlas.is_swallowed(w, "ravine", now + 45), "closed behind rider")
	check(atlas.turn(w, now + 45) != "" and w.dir == 1, "no turn into closed road")
	var was: float = trapped.total
	check(atlas.turn(trapped, deadline + 1.0) != "", "no escape after full engulfment")
	check(atlas.advance(trapped, 1.5, deadline + 1.0).reason == "fog" and trapped.total == was, "no resurrection")
	var retreat := atlas.generate(999)
	atlas.advance(retreat, 2.0, 300)
	check(atlas.select(retreat, "ravine", 500.0, 12.0) == "", "early choice")
	var interrupted := atlas.advance(retreat, 2.0, 1770.0)
	if interrupted.arrived == "parts":
		interrupted = atlas.advance(retreat, 2.0, 1770.0)
	check(interrupted.reason == "fog" and not retreat.nodes.ravine.seen, "route cut by delay")
	check(_reach(retreat,"trader",1770.0) and _reach(retreat, "clinic", 1770.0), "reroute after interruption")
	check(not atlas._clear(0.99, 1.27, 1400.0, 3600.0), "riot intercept between two safe endpoints")
	check(atlas._clear(0.99, 1.27, 1400.0, 1410.0), "fast departure escapes riot")
	return true

func tutorial_actions() -> bool:
	var w := atlas.generate(1001)
	atlas.advance(w, 0.907, 320)
	Intel.read_sign(w)
	var stamp := var_to_bytes(w)
	var all := atlas.plans(w, 900, atlas.CRUISE)
	check(all.trader.seconds < atlas.plans(w, 900, 7.0).trader.seconds, "slower pace refreshes estimate")
	check(all.trader.seconds == atlas.plans(w, 900, 0.0).trader.seconds, "stationary forecast")
	check(all.trader.back < all.trader.stay, "return risk")
	check(var_to_bytes(w) == stamp, "planning is read-only")
	for step in ["locate", "legend", "eta", "choose", "confirm"]:
		var ctx := {"quest": "fresh", "step": step}
		var id: String = "node_trader" if step == "choose" else step
		for wrong in ["cancel", "locate", "legend", "eta", "node_trader", "node_clinic", "confirm", "node_void"]:
			if wrong == id:
				continue
			var before := var_to_bytes(w)
			var bad := atlas.action(w, wrong, 900.0, 12.0, ctx)
			check(not bad.close and bad.error != "" and bad.event == "" and before == var_to_bytes(w), step + " rejects " + wrong)
		if step != "confirm":
			var closed := atlas.action(w, "close", 900, 12, ctx)
			check(closed.close and closed.error == "", step + " close")
		var act := atlas.action(w, id, 900, 12, ctx)
		check(act.event == step and act.close == (step == "confirm") and act.error == "", "guide " + step)
		check(w.total == 0.907 and absf(atlas.east(w) - 0.907) < 1e-7, "guide does not move")
		if step == "choose":
			check(w.preview == "trader" and w.target == "fork" and w.path == ["fork"], "preview deferred")
		w = bytes_to_var(var_to_bytes(w))
	check(w.target == "trader" and w.path == all.trader.path and w.preview == "", "guide commit")
	check(atlas.action(w, "confirm", 900, 12.0, {}).error != "", "cannot confirm twice")
	for id in ["cancel", "close"]:
		check(atlas.action(w, "node_parts", 900, 12.0, {}).event == "choose", "free choose parts")
		check(atlas.action(w, id, 900, 12.0, {}).close == (id == "close"), id + " preview")
		check(w.target == "trader" and w.preview == "" and w.dir == 1, "preserve committed route")
	check(atlas.action(w, "node_ravine", 300.0, 12.0, {}).event == "choose", "ferry preview")
	check(atlas.action(w, "confirm", 1750.0, 12.0, {}).error != "", "recheck after delay")
	check(w.target == "trader" and w.path == all.trader.path, "failure preserves route")
	check(atlas.action(w, "node_short", 1750, 12.0, {"quest": "lost"}).event == "choose", "lost quest route")
	check(atlas.action(w, "confirm", 1750, 12.0, {"quest": "lost"}).close and w.target == "short", "lost quest continues")
	return true

func label_layout() -> bool:
	var view := Chart.new()
	for seed_value in range(1, 65):
		var w := atlas.generate(seed_value)
		var hits := []
		for id in w.nodes:
			var rect := view._hit(w, id)
			check(view.MAP.encloses(rect), "visible label " + id)
			for existing in hits:
				check(not rect.intersects(existing), "distinct hit regions " + id)
			hits.append(rect)
			var player := view._rider_tag(w, view._point(w, id), 90.0)
			check(player.has_area() and not player.intersects(view._cooldown_box(w)), "cooldown remains visible " + id)
			for other in w.nodes:
				check(not player.intersects(view._tag(w, other)), "rider avoids " + other)
	return true
