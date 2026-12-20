extends RefCounted

# Coordinates are in floor pixels, with 48 px to a metre. Both floors share a
# stairwell. The central aisle and the south corridor form separate loops.
const AREA := Rect2(80, 96, 1568, 768)
const SCALE := 48.0
const WALK := 156.0
const RUN := 342.0
const BODY := 14.0
const HEALTH := 16.0
const BITE := 12.0
const WINDUP := 0.58
const STRIKE := 0.22
const REST := 1.60
const WEST := Vector2(80, 480)
const SIDE := Vector2(1648, 480)
const DOOR_NAMES := {
	"store_w": "储物间", "store_e": "储物间", "ward": "留观区", "ward_2": "输液区",
	"pharmacy": "药房", "service": "药房后门", "exam_w": "诊室", "exam_e": "诊室",
}
const PIXEL := 12
const FOG := Vector2i(144, 80)

# Visible floor furniture is painted into the two backgrounds. Low furniture
# stops movement and bolts but leaves a view over it.
const DOWN := [
	Rect2(480, 96, 24, 248), Rect2(1144, 96, 24, 248),
	Rect2(480, 344, 120, 24), Rect2(696, 344, 264, 24), Rect2(1056, 344, 112, 24),
	Rect2(480, 592, 240, 24), Rect2(816, 592, 352, 24),
]
const UP := [
	Rect2(480, 96, 24, 336), Rect2(480, 528, 24, 160), Rect2(480, 784, 24, 80),
	Rect2(632, 96, 24, 248), Rect2(1168, 96, 24, 248),
	Rect2(632, 344, 88, 24), Rect2(816, 344, 192, 24), Rect2(1104, 344, 88, 24),
	Rect2(640, 592, 240, 24), Rect2(976, 592, 224, 24),
]
const LOBBY := [
	["plant", 94, 116, 52, 46], ["bench", 194, 116, 174, 44],
	["bench", 196, 232, 174, 44], ["vendor", 414, 102, 54, 66],
	["plant", 92, 774, 64, 60], ["bench", 196, 684, 174, 44],
	["bench", 194, 796, 174, 44], ["table", 416, 796, 90, 50],
	["shelf", 520, 100, 186, 52], ["shelf", 966, 100, 162, 52],
	["crates", 780, 234, 104, 60], ["plant", 1198, 110, 54, 44],
	["bed", 540, 790, 132, 62], ["bed", 894, 790, 132, 62],
	["bench", 912, 624, 168, 44], ["cabinet", 1548, 102, 90, 54],
	["plant", 1568, 776, 56, 50], ["plant", 1182, 798, 50, 44],
]
const WARD := [
	["shelf", 94, 100, 176, 50], ["fridge", 374, 106, 92, 60],
	["shelf", 168, 280, 206, 52], ["shelf", 160, 616, 206, 52],
	["plant", 98, 790, 54, 54], ["cabinet", 338, 810, 130, 48],
	["bed", 686, 140, 140, 68], ["table", 696, 280, 72, 42],
	["plant", 1096, 112, 46, 42], ["plant", 550, 110, 50, 48],
	["bench", 688, 624, 152, 44], ["bed", 748, 790, 138, 64],
	["bed", 1056, 790, 138, 64], ["sink", 1020, 624, 130, 42],
	["plant", 1552, 116, 54, 50], ["table", 1524, 800, 104, 50],
]
const CASES := [
	["clinic_1_desk", "候诊台抽屉", 2.0, ["water", "bolt", "cloth"]],
	["clinic_1_store", "储物间工具柜", 4.0, ["tool", "scrap", "sight"]],
	["clinic_1_fridge", "候诊厅旧冰柜", 3.0, ["water", "herb"]],
	["clinic_1_cart", "留观区推车", 3.5, ["cloth", "bolt"]],
	["clinic_1_cabinet", "楼梯厅铁柜", 4.5, ["scrap", "gear"]],
	["clinic_1_crate", "留观区木箱", 2.5, ["food"]],
	["clinic_2_exam", "诊室抽屉", 2.0, ["herb", "bolt", "food"]],
	["clinic_2_pharmacy", "药房密封柜", 6.0, ["bandage", "med", "bow"]],
	["clinic_2_shelf", "药房侧架", 3.5, ["herb"]],
	["clinic_2_trolley", "诊室推车", 3.0, ["water","med"]],
	["clinic_2_archive", "旧病历柜", 4.5, ["cloth","gear"]],
	["clinic_2_crate", "楼梯厅木箱", 3.0, ["food","tool"]],
]


static func _door(id: String, x: int, y: int, vertical: bool = false) -> Dictionary:
	return {
		"id": id, "rect": Rect2(x, y, 24 if vertical else 96, 96 if vertical else 24),
		"open": false, "broken": false,
	}


static func _case(i: int, x: int, y: int, style: int = -1) -> Dictionary:
	var kinds: Array[String] = []
	kinds.assign(CASES[i][3])
	return {
		"id": CASES[i][0], "title": CASES[i][1], "seconds": CASES[i][2], "kinds": kinds,
		"rect": Rect2(x - 40, y - 24, 80, 48), "style": i % 4 if style < 0 else style,
	}


static func _dog(a: Vector2, z: Vector2, phase: float) -> Dictionary:
	return {
		"pos": a, "home": a, "patrol": z, "going_out": true, "face": (z - a).normalized(),
		"hp": HEALTH, "alert": 0.0, "target": z, "pause": phase, "step": phase,
		"plan": 0.0, "path_revision": -1, "way": a,
		"wind": 0.0, "dash": 0.0, "rest": 0.0, "bit": false, "hurt": 0.0,
		"dead": 0.0, "seen": false, "walk": false,
	}


static func _floor(number: int) -> Dictionary:
	var known := PackedByteArray()
	known.resize(FOG.x * FOG.y)
	return {
		"id": number, "walls": (DOWN if number == 1 else UP).duplicate(),
		"props": (LOBBY if number == 1 else WARD).duplicate(true),
		"doors": [], "boxes": [], "mobs": [], "traps": [], "known": known,
		"revision": 0, "idle": 0.0, "heard": false,
	}


static func make(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x434c494e4943
	var sx := 1376 + rng.randi_range(0, 1) * 64
	var sy := 208 if rng.randi_range(0, 1) else 752
	var first := _floor(1)
	var second := _floor(2)
	first.doors = [_door("store_w", 600, 344), _door("store_e", 960, 344), _door("ward", 720, 592)]
	second.doors = [
		_door("pharmacy", 480, 432, true), _door("service", 480, 688, true),
		_door("exam_w", 720, 344), _door("exam_e", 1008, 344), _door("ward_2", 880, 592),
	]
	first.boxes = [
		_case(0, 300 + rng.randi_range(0, 2) * 32, 404 if rng.randi_range(0, 1) else 556, 0),
		_case(1, 790 + rng.randi_range(0, 2) * 42, 132, 1),
		_case(2, 167, 344, 2),
		_case(3, 608, 696, 1),
		_case(4, 1314, 340, 1),
		_case(5, 1072, 732, 1),
	]
	second.boxes = [
		_case(6, 922 + rng.randi_range(0, 2) * 50, 140, 2),
		_case(7, 160 + rng.randi_range(0, 1) * 64, 456 + rng.randi_range(0, 1) * 48, 3),
		_case(8, 275, 193, 2),
		_case(9, 820, 264, 3),
		_case(10, 600, 648, 1),
		_case(11, 1560, 322, 1),
	]
	var guard_y := 690.0 if sy < 480 else 270.0
	first.mobs = [
		_dog(Vector2(648, 248), Vector2(572, 194), 0.5),
		_dog(Vector2(1410, guard_y), Vector2(1240, guard_y), rng.randf_range(0.1, 2.1)),
	]
	second.mobs = [
		_dog(Vector2(rng.randi_range(860, 1010), 480), Vector2(650, 480), rng.randf_range(0.4, 2.4)),
	]
	if rng.randi_range(0, 1):
		second.mobs.append(_dog(Vector2(1056, 246), Vector2(880, 234), 1.0))
	# The wire interrupts the fast route. Both ends leave room for a careful bypass.
	second.traps = [{
		"id": "wire", "rect": Rect2(1092 + rng.randi_range(0, 2) * 48, 426, 4, 108),
		"armed": true, "tripped": false,
	}]
	return {
		"seed": seed_value, "floor": 1, "levels": [first, second], "stairs": Vector2(sx, sy),
		"entry": "west", "pos": WEST + Vector2(44, 0), "face": Vector2.RIGHT,
		"transit": 0.0, "sound": Vector2.ZERO, "sound_time": 0.0, "foot": 0.0,
		"noise": 0.0, "noise_left": 0.0, "noise_at": Vector2.ZERO, "pace": 1.0,
		"flash": 0.0, "shot": {}, "hurt": 0.0,
	}


static func obstacles(f: Dictionary, solid: bool) -> Array[Rect2]:
	var rects: Array[Rect2] = [
		Rect2(0, 0, 1728, 96), Rect2(0, 864, 1728, 96),
		Rect2(0, 96, 80, 768), Rect2(1648, 96, 80, 768),
	]
	rects.append_array(f.walls)
	for d in f.doors:
		if not d.open:
			rects.append(d.rect)
	for prop in f.props:
		if solid or prop[0] in ["vendor", "shelf", "fridge"]:
			rects.append(Rect2(prop[1], prop[2], prop[3], prop[4]))
	if solid:
		for box in f.boxes:
			rects.append(box.rect)
	return rects


static func offset(p: Vector2) -> Vector2:
	return Vector2(600, 330) - p.clamp(Vector2(482, 224), Vector2(1246, 736)).round()


static func stair_rect(b: Dictionary) -> Rect2:
	return Rect2(b.stairs - Vector2(60, 72), Vector2(120, 144))


static func exit_pos(door: String) -> Vector2:
	return SIDE if door == "side" else WEST


static func room(floor_no: int, p: Vector2) -> String:
	if p.x >= 1220:
		return "楼梯厅"
	if floor_no == 1:
		if p.x < 480:
			return "候诊厅"
		if p.y < 356:
			return "储物间"
		if p.y > 604:
			return "留观区"
	else:
		if p.x < 492:
			return "药房"
		if p.y < 356 and p.x > 644 and p.x < 1180:
			return "诊室"
		if p.y > 604:
			return "输液区"
	return "走廊"
