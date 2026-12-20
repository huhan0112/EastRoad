extends SceneTree

const Ledger = preload("res://escape/ledger.gd")
var failed := 0
var total := 0

func check(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		failed += 1
		push_error("FAIL " + label)
	else: print("PASS " + label)

# Inspect the interruption point without read(), which would repair the files.
func _records(disk: Ledger, slot: int) -> Array:
	var records := []
	for suffix in ["a","b","intent"]:
		var file := disk.path(slot,suffix)
		records.append(disk._load(file,slot) if FileAccess.file_exists(file) else null)
	return records

func _act(disk: Ledger, p: Dictionary, action: String, fault: String="") -> bool:
	match action:
		"buy": return disk.buy(1,p,1,fault)
		"abandon": return disk.abandon(1,p,fault)
		"die": return disk.die(1,p,"雾犬",fault)
	return false

func _transaction(disk: Ledger, action: String, fault: String, reopen: bool) -> bool:
	var label := "A04 %s/%s/%s " % [action, fault if fault else "normal", "reopen" if reopen else "live"]
	var p := disk.create(1,701)
	p.embers = 18
	p.talents = [0]
	p.settled = ["prior"]
	p.receipt = {"id":"prior","total":3}
	p.extra = {"map":["clinic",{"level":2}],"tutorial":{"water":true}}
	if action != "buy":
		p.selected = 2
		# Older runs need not contain pick. Never reconstruct selected from it.
		p.run = {"id":"current","name":"林河","time":50.0,"place":"河岸",
			"awards":{"kill":1},"bag":[{}],"equip":[],"cargo":[],"extra":{"floor":2}}
	var saved := disk.save(1,p)
	check(saved,label+"fixture" if saved else label+disk.error)
	if not saved: return false
	var before := p.duplicate(true)
	var active: Dictionary = p.run
	var stale := Ledger.new(disk.root)
	var old := stale.read(1)
	var ok := _act(disk,p,action,fault)
	if fault == "before":
		check(not ok and not disk.error.is_empty() and not disk.blocked.has(1),label+"retryable failure")
		check(p == before and is_same(active,p.run) and _records(disk,1) == [before,before,null],label+"no mutation")
		ok = _act(disk,p,action)
	check(ok and p.rev == before.rev+1,label+"one committed revision")
	var expected := before.duplicate(true)
	expected.rev += 1
	match action:
		"buy":
			expected.talents.append(1)
			expected.embers -= 6
		"abandon":
			expected.run = {}
			expected.selected = -1
		"die":
			expected.run = {}
			expected.selected = -1
			expected.embers += 1
			expected.settled.append("current")
			expected.offers = p.offers
			expected.receipt = p.receipt
			check(p.receipt.id == "current" and p.receipt.total == 1,label+"one receipt")
	check(p == expected,label+"live profile incl. extension fields")
	var a := before if fault == "intent" else expected
	var b := before if fault in ["intent","record"] else expected
	var intent = expected if fault in ["intent","record","mirror"] else null
	check(_records(disk,1) == [a,b,intent],label+"exact write boundary")
	check(not _act(disk,p,action) and p == expected,label+"reject repeat")
	if reopen:
		# A stale writer may arrive before anyone has repaired a pending intent.
		check(not _act(stale,old,action) and old == before,label+"reject stale transaction")
		check(Ledger.new(disk.root).read(1) == expected,label+"recover once")
	else:
		# No intervening read or replacement of the caller's dictionary.
		expected.rev += 1
		check(disk.save(1,p) and p == expected and disk.error.is_empty(),label+"immediate save")
	check(not stale.save(1,old) and not stale.erase(1,old),label+"reject stale save and delete")
	check(_records(disk,1) == [expected,expected,null],label+"both replicas current")
	var recovered := stale.read(1)
	check(not _act(stale,recovered,action) and recovered == expected,label+"no replay after reload")
	check(disk.erase(1,p),label+"remove fixture")
	return true

func _deny_write(disk: Ledger, suffix: String, deny: bool) -> void:
	# A directory at the temporary file's path forces a real FileAccess.open failure.
	var tmp := ProjectSettings.globalize_path(disk.path(1,suffix)+".tmp"+str(OS.get_process_id()))
	var result := DirAccess.make_dir_absolute(tmp) if deny else DirAccess.remove_absolute(tmp)
	check(result == OK,"I/O %s %s" % ["deny" if deny else "restore",suffix])

func _write_errors(disk: Ledger) -> bool:
	var p := disk.create(1,731)
	p.settled = ["previous"]
	p.embers = 12
	check(disk.save(1,p),"I/O prepare")
	var before := p.duplicate(true)
	_deny_write(disk,"intent",true)
	check(not disk.buy(1,p,0) and p == before and _records(disk,1) == [before,before,null],"I/O failed intent preserves original")
	_deny_write(disk,"intent",false)
	_deny_write(disk,"a",true)
	_deny_write(disk,"b",true)
	check(disk.buy(1,p,0) and p.embers == 9 and p.talents == [0],"I/O commit despite failed replicas")
	var pending := p.duplicate(true)
	check(disk.read(1) == pending and _records(disk,1) == [before,before,pending],"I/O retain outstanding intent")
	check(not disk.save(1,p) and p == pending,"I/O failed ordinary write keeps revision")
	check(not disk.buy(1,p,1) and p == pending and _records(disk,1) == [before,before,pending],"I/O preserve sole recoverable intent")
	_deny_write(disk,"a",false)
	check(disk.buy(1,p,1) and p.embers == 3 and p.talents == [0,1],"I/O retry with missing mirror")
	check(_records(disk,1) == [p,before,p],"I/O keep intent until mirrored")
	_deny_write(disk,"b",false)
	check(disk.save(1,p) and _records(disk,1) == [p,p,null],"I/O repair then save")
	check(disk.erase(1,p),"I/O remove fixture")
	return true

func _competing_writers(disk: Ledger) -> bool:
	var peer := Ledger.new(disk.root)
	var p := disk.create(1,741)
	p.embers = 18
	p.settled = ["previous"]
	check(disk.save(1,p),"A03 concurrent fixture")
	var before := p.duplicate(true)
	check(disk.buy(1,p,0,"intent"),"A03 pending purchase")
	var pending := p.duplicate(true)
	check(not disk.buy(1,p,1,"before") and p == pending and _records(disk,1) == [before,before,pending],"A04 pre-write failure leaves previous intent untouched")
	check(not disk.buy(1,p,1,"typo") and p == pending,"A04 unknown fault cannot spend embers")
	var lock := disk._claim(1)
	if lock.is_empty(): return false
	var seen := peer.read(1)
	check(seen == p and _records(disk,1) == [before,before,p],"A03 busy reader cannot repair over writer")
	check(not peer.buy(1,seen,1) and seen == p,"A03 busy writer can retry")
	var sibling := peer.create(3,742)
	check(not sibling.is_empty() and peer.save(3,sibling),"A03 other slot remains writable")
	disk._release(lock)
	check(peer.buy(1,seen,1) and seen.embers == 9,"A03 retry same live profile")
	check(not disk.save(1,p) and disk.read(1) == seen,"A03 reject original writer after peer commit")
	check(disk.erase(1,seen),"A03 remove concurrent fixture")
	for i in 6:
		p = disk.create(1,750+i)
		p.embers = 12
		p.settled = ["previous"]
		if not disk.save(1,p): return false
		var other := peer.read(1)
		var worker := Thread.new()
		if worker.start(peer.buy.bind(1,other,2)) != OK: return false
		var won := disk.buy(1,p,0)
		var peer_won = worker.wait_to_finish()
		var winner := p if won else other
		check(peer_won == (not won) and winner.embers == 9 and winner.talents.size() == 1,"A03 exactly one simultaneous writer %d" % i)
		check(_records(disk,1) == [winner,winner,null] and disk.read(3) == sibling,"A03 no interleaved copies %d" % i)
		if not disk.erase(1,winner): return false
	return true

func _conflicting_copies(disk: Ledger) -> bool:
	var p := disk.create(1,761)
	var different := p.duplicate(true)
	different.embers = 8
	if not disk._write(disk.path(1,"b"),different): return false
	check(disk.read(1).is_empty() and disk.blocked.has(1) and not disk.save(1,p),"A03 refuse conflicting heads")
	check(_records(disk,1) == [p,different,null] and not disk.read(2).is_empty(),"A03 preserve conflicting records and sibling")
	var tomb := {"version":11,"slot":1,"uid":p.uid,"rev":p.rev+1,"deleted":true}
	if not disk._write(disk.path(1,"intent"),tomb): return false
	check(disk.read(1).is_empty() and not disk.blocked.has(1) and _records(disk,1) == [tomb,tomb,null],"A03 newer deletion supersedes both old heads")
	return true

# The child exits with a committed intent and its PID marker still on disk.
func _leave_pending_purchase() -> bool:
	var disk := Ledger.new(OS.get_environment("APPDATA").path_join("check-ledger-child"))
	var p := disk.read(2)
	if p.is_empty() or p.version != 11 or p.offers != Ledger.roll(711): return false
	p.embers = 12
	p.settled = ["previous"]
	p.extra = {"known":["clinic"]}
	return disk.save(2,p) and disk.buy(2,p,0,"intent") and not disk._claim(2).is_empty()

func _restart(disk: Ledger) -> bool:
	var home := ProjectSettings.globalize_path(disk.root.path_join("child"))
	var reopened := Ledger.new(home.path_join("check-ledger-child"))
	# Give the child only one v11 record. It must keep its UID and unknown fields.
	var source := ProjectSettings.globalize_path(disk.path(2,"a"))
	if DirAccess.copy_absolute(source,reopened.path(2,"a")) != OK: return false
	var previous := OS.get_environment("APPDATA")
	var output := []
	OS.set_environment("APPDATA",home)
	if OS.get_environment("APPDATA") != home: return false
	var code := OS.execute(OS.get_executable_path(),[
		"--headless","--path",ProjectSettings.globalize_path("res://"),
		"--log-file",home.path_join("child.log"),"--script","res://escape/tests/ledger_test.gd",
		"--","--ledger-child"],output,true)
	OS.set_environment("APPDATA",previous)
	if code != 0 or "ERROR:" in str(output):
		push_error("Ledger child failed: %s" % str(output))
		return false
	var lock := reopened.path(2,"lock")
	var pending := _records(reopened,2)
	check(DirAccess.dir_exists_absolute(lock) and pending[0].embers == 12 and pending[2].embers == 9,"A04 child left intent and lock")
	var p := reopened.read(2)
	check(p == pending[2] and _records(reopened,2) == [p,p,null] and not DirAccess.dir_exists_absolute(lock),"A04 recover after process exit")
	check(p.uid == disk.read(2).uid and p.extra == {"known":["clinic"]},"A04 old profile and added fields")
	check(not reopened.buy(2,p,0) and p.embers == 9 and reopened.save(2,p),"A04 no second debit after process exit")
	return true

func run() -> bool:
	var disk = Ledger.new("user://check-ledger-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()])
	var p: Dictionary = disk.create(1,701)
	var first: Array = p.offers.duplicate(true)
	p.presets.append({"coat":2})
	check(disk.save(1,p) and disk.read(1).offers == first,"A01 same rolled traits after edit")
	var other: Dictionary = disk.create(2,711)
	for fault in ["intent","record","mirror",""]:
		p = disk.read(1)
		var id: String = "trip-" + fault
		p.run = {"id":id,"name":"林河","time":50.0,"place":"河岸","awards":{"kill":1},"bag":[{}],"equip":[],"cargo":[]}
		check(disk.save(1,p) and disk.read(1).run.id == id,"A04 before death: "+fault)
		var stale: Dictionary = disk.read(1)
		var before: int = p.embers
		var award := 4 if before == 0 else 1
		check(disk.die(1,p,"雾犬",fault) and p.run.is_empty() and p.embers == before+award,"A04 live death: "+fault)
		var recovered: Dictionary = disk.read(1)
		check(recovered.run.is_empty() and recovered.embers == before+award and recovered.receipt.id == id,"A04 settle: "+fault)
		check(not disk.save(1,stale) and disk.read(1).run.is_empty(),"A04 stale write blocked")
		disk.die(1,recovered,"重复")
		check(disk.read(1).embers == before+award,"A04 reopen no duplication")
	p = disk.read(1)
	check(not disk.buy(1,p,1) and disk.buy(1,p,0) and not disk.buy(1,p,0) and disk.read(1).embers == 4,"A04 prerequisites + debit once")
	check(not disk.buy(1,p,1),"A04 reject insufficient")
	check(disk.erase(1,p) and disk.read(1).is_empty() and disk.read(2) == other,"A03 independent deletion")
	check(not disk.save(1,p) and disk.read(1).is_empty(),"A03 cannot revive")
	p.rev += 1
	check(not disk.save(1,p) and disk.read(1).is_empty(),"A03 matching tombstone revision cannot revive")
	var fresh := disk.create(1,720)
	p.rev = fresh.rev
	check(p.uid != fresh.uid and not disk.save(1,p) and not disk.erase(1,p) and disk.read(1) == fresh,"A03 previous owner rejected at matching revision")
	check(not disk.save(2,fresh) and not disk.erase(2,fresh) and disk.erase(1,fresh),"A03 wrong slot rejected")
	for action in ["buy","abandon","die"]:
		for fault in ["before","intent","record","mirror",""]:
			for reopen in [false,true]:
				if not _transaction(disk,action,fault,reopen): return false
	if not _write_errors(disk): return false
	if not _competing_writers(disk): return false
	if not _conflicting_copies(disk): return false
	if not _restart(disk): return false
	check(_records(disk,2) == [other,other,null],"A03 adjacent profile unchanged throughout")
	return true

func _initialize() -> void:
	if "--ledger-child" in OS.get_cmdline_user_args():
		quit(0 if _leave_pending_purchase() else 1)
		return
	if run() != true: failed += 1
	print("LEDGER11 ",total," failures=",failed)
	quit(1 if failed else 0)
