extends SceneTree

const Actors = preload("res://escape/actors.gd")

var failed := 0
var total := 0

func check(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		failed += 1
		push_error("FAIL " + label)

func _initialize() -> void:
	var actors := Actors.new()
	var look := actors.normalize_look({"sex": 1, "coat": 6})
	check(look.size() == 7, "partial appearance receives all keys")
	check(look.face == 0 and look.skin == 0 and look.eyes == 0, "missing face layers use visible defaults")
	check(Actors.PORTRAITS.get_width() / 100 == Actors.FACE_COLUMNS, "face atlas column count matches source")
	print("ACTORS ", total, " checks, ", failed, " failures")
	quit(1 if failed else 0)
