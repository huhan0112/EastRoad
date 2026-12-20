extends SceneTree
## Headless contract for the vehicle leave-behind risk simulation.
const Inv = preload("res://escape/inventory.gd")
const Vehicle = preload("res://escape/vehicle.gd")
const Rules = preload("res://escape/rules.gd")

var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("vehicle: " + message)

func fixture(locked: bool = false, siren: bool = false) -> Dictionary:
	var r: Dictionary = {
		"mode": "ride", "foot": 0.0, "time": 0.0, "world": {"node": "east", "edge": [], "offset": 0.0},
		"vehicle": {"id": "bike", "locked": locked, "at": {}, "manifest": [], "event": "none",
			"away": 0.0, "alarm": 0.0, "loss": ""},
		"rack": true, "fits": ["siren"] if siren else [], "max_dur": 100.0, "dur": 75.0,
		"item_serial": 0, "bag": [], "cargo": [], "equip": []
	}
	Inv.setup(r)
	r.cargo.append(Inv.make(r, "water", 2))
	r.cargo.append(Inv.make(r, "scrap", 1))
	return r

func leave_until_alarm(r: Dictionary) -> void:
	Vehicle.snapshot(r)
	r.mode="inside"
	r.site="depot"
	r.foot=Rules.RISK_DISTANCE
	# Find a real triggering world without overriding the production roll.
	for n in 2000:
		r.seed=n
		if Vehicle.roll(r,Rules.RISK_AFTER)<Vehicle.chance(r): break
	r.time+=Rules.RISK_SAFE
	check(Vehicle.tick(r,Rules.RISK_SAFE)=="","safe period")
	r.time+=59.99
	check(Vehicle.tick(r,59.99)=="" and r.vehicle.next_check==240,"no early draw")
	r.time+=0.01
	check(Vehicle.tick(r,0.01).begins_with("车边有人"), "selected world triggers first roll")
	check(r.vehicle.event=="alarm" and r.vehicle.next_check==300.0, "draw exactly once")
	check(is_equal_approx(r.vehicle.alarm,r.time+Vehicle.window(r)),"alarm deadline")

func distributions() -> bool:
	for site in ["shop","clinic","depot"]:
		var n:=0
		for seed_number in 2000:
			var r:=fixture()
			Vehicle.snapshot(r)
			r.mode="inside"
			r.site=site
			r.seed=seed_number
			r.time=240.0
			Vehicle.tick(r,240.0)
			if r.vehicle.event=="alarm": n+=1
			if seed_number<8:
				var loaded:Dictionary=bytes_to_var(var_to_bytes(r))
				Vehicle.restore(loaded)
				check(Vehicle.tick(loaded,0.0)=="" and loaded.vehicle.event==r.vehicle.event and loaded.vehicle.next_check==300,"no draw at reload")
				r.time+=60
				loaded.time+=60
				check(Vehicle.tick(r,60)==Vehicle.tick(loaded,60) and loaded.vehicle==r.vehicle,"same next decision after restore")
		var rate:=n/2000.0
		print("First roll ",site," ",rate)
		check(absf(rate-float({"shop":0.05,"clinic":0.10,"depot":0.2}[site]))<0.027,"first roll rate "+site)
	var r:=fixture()
	leave_until_alarm(r)
	r.time=r.vehicle.alarm
	r.mode="ride"
	Vehicle.tick(r,0)
	var until:float=r.time+600
	Vehicle.snapshot(r)
	r.mode="inside"
	r.time+=599
	check(Vehicle.tick(r,599)=="" and r.vehicle.cool_until==until,"cooldown survives new departure")
	return true

func ordinary_unlocked_theft() -> bool:
	var r := fixture()
	var before := Inv.count(r.cargo, "scrap")
	Vehicle.snapshot(r)
	leave_until_alarm(r)
	r.time = r.vehicle.alarm + 0.1
	var outcome := Vehicle.tick(r, 0.0)
	check(r.vehicle.event == "lost", "unlocked timeout records loss")
	check(Inv.count(r.cargo, "scrap") == before - 1, "unlocked ordinary rack item is stolen")
	check(outcome.begins_with("车边失窃"), "unlocked outcome names the theft")
	return true

func locked_siren_timeout_is_safe() -> bool:
	var r := fixture(true, true)
	var before := var_to_bytes(r.cargo)
	Vehicle.snapshot(r)
	leave_until_alarm(r)
	check(Vehicle.window(r) == Rules.RISK_WINDOW + Rules.LOCK_BONUS + 25.0, "lock and siren extend window")
	r.time = r.vehicle.alarm + 0.1
	var outcome := Vehicle.tick(r, 0.0)
	check(r.vehicle.event == "safe", "locked siren timeout is safe")
	check(var_to_bytes(r.cargo) == before, "locked siren prevents rack loss")
	check(outcome == "警报响起，来人空手逃走", "locked siren outcome is reported")
	return true

func return_during_alarm_is_safe() -> bool:
	var r := fixture()
	var before := var_to_bytes(r.cargo)
	Vehicle.snapshot(r)
	leave_until_alarm(r)
	r.mode = "foot"
	r.foot = 0.0
	var outcome := Vehicle.tick(r, 0.0)
	check(r.vehicle.event == "safe", "return cancels the alarm")
	check(r.vehicle.loss == "", "return clears the pending loss")
	check(var_to_bytes(r.cargo) == before, "return during alarm keeps all cargo")
	check(outcome == "赶走了翻找车包的人 · 物资完好", "return outcome is reported")
	return true

func vehicle_condition_never_goes_negative() -> bool:
	var r := fixture()
	r.dur = 1.0
	Vehicle.snapshot(r)
	leave_until_alarm(r)
	r.time = r.vehicle.alarm + 0.1
	Vehicle.tick(r, 0.0)
	check(r.dur >= 0.0, "theft damage clamps vehicle condition at zero")
	for i in 12:
		r.time += Rules.RISK_COOLDOWN
		leave_until_alarm(r)
		r.time = r.vehicle.alarm + 0.1
		Vehicle.tick(r, 0.0)
		check(r.dur >= 0.0, "repeated risk damage stays non-negative %d" % i)
	return true

func _initialize() -> void:
	for test_name in ["distributions","ordinary_unlocked_theft", "locked_siren_timeout_is_safe",
			"return_during_alarm_is_safe", "vehicle_condition_never_goes_negative"]:
		check(call(test_name) == true, test_name + " completed")
	print("VEHICLE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 or checks == 0 else 0)
