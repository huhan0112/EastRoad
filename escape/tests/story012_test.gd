extends SceneTree

const Game = preload("res://escape/main.gd")
const Ledger = preload("res://escape/ledger.gd")

var app
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("STORY012: " + message)

func _initialize() -> void:
	app = Game.new()
	root.add_child(app)
	await process_frame
	app.ledger = Ledger.new("user://story012-test-" + str(Time.get_ticks_usec()))
	app.p = app.ledger.create(1, 12012)
	app.p.draft = "剧情测试"
	app.p.selected = 0
	app.p.appearance = app.actors.random_look(app.cosmetic)
	app.p.cycle = 1
	app.test_seed = 12012
	app.p.run = app.make_run()
	app._go_game()
	await process_frame
	for id in ["fork", "ravine", "clinic", "east", "horizon"]:
		app._story_arrival(id)
		check(app.has("story.c1.arrive." + id), "arrival fact " + id)
	var before: int = app.story_clues().size()
	app._story_arrival("fork")
	check(app.story_clues().size() == before, "arrival clue is deduplicated")
	var report: Dictionary = app.chapter_summary()
	check(report.get("clues", []).size() == 5, "chapter summary carries five confirmed clues")
	check(app.chapter_epilogue(report).contains("远东公路的灯"), "epilogue mentions the eastern lights")
	check(app.chapter_epilogue(report).contains("汽笛"), "epilogue reflects the ferry clue")
	print("STORY012 checks=%d failures=%d" % [checks, failures])
	quit(1 if failures > 0 else 0)
