extends SceneTree

const Rules = preload("res://escape/rules.gd")
const Inv = preload("res://escape/inventory.gd")
const Outfit = preload("res://escape/outfit.gd")
const Figure = preload("res://escape/actors/figure.gd")

var checks := 0
var failures := 0
var drawn := false

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("EXPERIENCE012: " + message)

func _initialize() -> void:
	check(Rules.FOOT_SPRINT > Rules.FOOT_WALK, "sprint is faster than walking")
	check(Rules.FOOT_SPRINT_COST > 0.0, "sprint consumes stamina")
	var r := {"item_serial": 0, "bag": [], "cargo": [], "equip": [], "worn": []}
	Inv.setup(r)
	var runner := Inv.make(r, "runner")
	r.bag.append(runner)
	check(Inv.wear(r, runner.id) == "", "runner can be worn")
	check(Outfit.piece(r, 3).kind == "runner", "worn piece is read by the outfit system")
	check(Outfit.walk(r) > 1.0, "runner changes walking factor")
	var helmet := Inv.make(r, "helmet")
	var raincoat := Inv.make(r, "raincoat")
	r.bag.append(helmet)
	r.bag.append(raincoat)
	check(Inv.wear(r, helmet.id) == "" and Inv.wear(r, raincoat.id) == "", "visual gear can be equipped in separate slots")
	check(Outfit.piece(r, 0).kind == "helmet" and Outfit.piece(r, 1).kind == "raincoat", "head and body gear are distinct")
	var canvas := Node2D.new()
	root.add_child(canvas)
	canvas.draw.connect(_draw_figure.bind(canvas), CONNECT_ONE_SHOT)
	canvas.queue_redraw()
	await process_frame
	await process_frame
	check(drawn, "equipped figure and modified bicycle draw on a real canvas")
	canvas.queue_free()
	print("EXPERIENCE012 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 or checks == 0 else 0)

func _draw_figure(canvas: CanvasItem) -> void:
	var figure := Figure.new()
	figure.paint(canvas, Vector2(160, 260), {"sex": 0, "face": 0, "skin": 0, "hair": 0, "dye": 0, "eyes": 0, "coat": 0}, {
		"mode": "ride", "facing": 1.0, "speed": 24.0, "phase": 1.0, "wheel_phase": 2.0,
		"moving": true, "rack": true, "fits": ["wide_rack", "siren", "light2", "drive"],
		"worn": [{"kind": "helmet"}, {"kind": "raincoat"}, {"kind": "bracer"}]})
	drawn = true
