extends RefCounted
## One complete profile per record. Protected changes write a recoverable intent first.
## A smaller revision can never overwrite a newer tombstone or debit.
const POS := [
	["巧手","每次维修多恢复 8 点车况"],
	["绑扎","货架额外承重 2 kg"],
	["快弦","轻弩装填时间缩短 15%"],
	["鹰眼","弱点伤害提高 20%"],
	["细察","搜索用时缩短 20%"],
	["铁肩","随身承重增加 2 kg"]]
const NEG := [["气短","体力上限降低 10 点"],["易渴","耗水加快 15%"],["旧伤","冲刺体力消耗增加 15%"]]
const TALENTS := [
	["征战","拨弦","装填时间缩短 5%"],["征战","破绽","弱点伤害提高 10%"],
	["生存","强韧","生命上限增加 5 点"],["生存","节水","水分消耗降低 8%"],
	["机械","补焊","每次修理多恢复 4 点车况"],["机械","加固","车况上限增加 10 点"],
	["探索","翻找","搜索用时缩短 8%"],["探索","减负","随身承重增加 1 kg"],
	["羁绊","善意","初次赠礼多增加 1 点好感"],["羁绊","人情","普通交易买价降低 5%"],
	["黑雾","听风","黑雾预警提前 15 秒"],["黑雾","屏息","前沿侵蚀减伤 10%，吞噬仍致命"]]
const AWARD := {"first":"初次离世","kill":"亲手击杀","rack":"装上货架","exit":"携物撤离","job":"完成委托"}
var root: String
var error := ""
var blocked := {}
func _init(dir: String = "user://profiles") -> void:
	root = dir
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))

static func roll(s: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var pos := [0,1,2,3,4,5]
	var neg := [0,1,2]
	var out := []
	for i in 3:
		out.append([pos.pop_at(rng.randi_range(0,pos.size()-1)),pos.pop_at(rng.randi_range(0,pos.size()-1)),neg.pop_at(rng.randi_range(0,neg.size()-1))])
	return out

static func _valid(d: Dictionary, slot: int) -> bool:
	if d.get("version") != 11 or d.get("slot") != slot or int(d.get("rev",0)) < 1: return false
	if d.get("deleted",false): return true
	for k in ["uid","settled","run","receipt","talents","offers","presets","embers","seen","story","selected","stats"]:
		if not d.has(k): return false
	if d.embers < 0 or d.offers.size()!=3: return false
	if not d.run.is_empty() and d.run.get("id","") in d.settled: return false
	return true

func path(slot: int, suffix: String) -> String:
	return root + "/slot%d." % slot + suffix

func _load(path_name: String, slot: int) -> Dictionary:
	if not FileAccess.file_exists(path_name): return {}
	var f := FileAccess.open(path_name,FileAccess.READ)
	if f == null or f.get_length()<40 or f.get_length()>32*1024*1024: return {}
	var tag := f.get_buffer(32)
	var data := f.get_buffer(f.get_length()-32)
	f.close()
	if _digest(data) != tag: return {}
	var obj = bytes_to_var(data)
	return obj if obj is Dictionary and _valid(obj,slot) else {}

static func _digest(data: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish()

# A recently closed file or directory can still be pending deletion on Windows.
# Retry only the move of the same verified data, never the business operation.
static func _rename(source: String, target: String) -> bool:
	for attempt in 3:
		if attempt > 0: OS.delay_msec(attempt)
		if DirAccess.rename_absolute(source,target) == OK: return true
	return false

func _write(file: String, d: Dictionary) -> bool:
	var tmp := file+".tmp"+str(OS.get_process_id())
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if f == null:
		error = "无法创建临时存档（%s），请检查可用空间" % file.get_file()
		return false
	var data := var_to_bytes(d)
	var good := f.store_buffer(_digest(data)) and f.store_buffer(data)
	f.flush()
	good = good and f.get_error()==OK
	f.close()
	var temp_path := ProjectSettings.globalize_path(tmp)
	if not good or _load(tmp,d.slot) != d:
		error = "临时存档写入或校验失败（%s）" % file.get_file()
	elif _rename(temp_path,ProjectSettings.globalize_path(file)):
		return true
	else:
		error = "无法替换存档（%s），请重试" % file.get_file()
	DirAccess.remove_absolute(temp_path)
	return false

# Publish a non-empty directory in one rename. A second process cannot replace
# it, and a crash always leaves a PID that the next writer can check.
func _claim(slot: int) -> String:
	var lock := ProjectSettings.globalize_path(path(slot,"lock"))
	var pid := str(OS.get_process_id())
	var ticket := lock+".tmp"+pid+"-"+str(OS.get_thread_caller_id())
	var current := DirAccess.open(lock)
	if current:
		for owner in current.get_directories():
			if not owner.is_valid_int() or OS.is_process_running(owner.to_int()): return ""
			DirAccess.remove_absolute(lock.path_join(owner))
		DirAccess.remove_absolute(lock)
	if FileAccess.file_exists(lock) or DirAccess.make_dir_recursive_absolute(ticket.path_join(pid)) != OK:
		return ""
	if _rename(ticket,lock): return lock
	_release(ticket)
	return ""

func _release(lock: String) -> void:
	DirAccess.remove_absolute(lock.path_join(str(OS.get_process_id())))
	DirAccess.remove_absolute(lock)

func _head(slot: int, copies: Dictionary, repair: bool) -> Dictionary:
	var best := {}
	var exists := false
	var conflict := false
	for suffix in ["a","b","intent"]:
		var file := path(slot,suffix)
		if not FileAccess.file_exists(file): continue
		exists = true
		var d := _load(file,slot)
		if d.is_empty(): continue
		copies[suffix] = d.rev
		if best.is_empty() or d.rev > best.rev:
			best = d
			conflict = false
		elif d.rev == best.rev and d != best:
			conflict = true
	if conflict or (exists and best.is_empty()):
		blocked[slot] = true
		error = "档案副本冲突，已保留原件" if conflict else "档案校验失败，已保留原件"
		return {}
	blocked.erase(slot)
	if repair and not best.is_empty():
		for suffix in ["a","b"]:
			if copies.get(suffix) != best.rev and _write(path(slot,suffix),best):
				copies[suffix] = best.rev
		if copies.get("a") == best.rev and copies.get("b") == best.rev and FileAccess.file_exists(path(slot,"intent")):
			if DirAccess.remove_absolute(ProjectSettings.globalize_path(path(slot,"intent"))) == OK:
				copies.erase("intent")
	return best

func read(slot: int) -> Dictionary:
	var lock := _claim(slot)
	var d := _head(slot,{},not lock.is_empty())
	if not lock.is_empty(): _release(lock)
	return {} if d.get("deleted",false) else d

func _commit(slot: int, d: Dictionary, protected: bool, fault: String="", changes: Dictionary={}, creating: bool=false) -> bool:
	if slot != d.get("slot"):
		error = "档位不匹配，未覆盖原件"
		return false
	# "before" stops before any I/O, including recovery of an older intent.
	# The other fault points stop after the named write and report a commit.
	if fault == "before":
		error = "写入失败，请检查可用空间"
		return false
	if fault not in ["","intent","record","mirror"]:
		error = "未知的存档故障注入点"
		return false
	var lock := _claim(slot)
	if lock.is_empty():
		error = "档案正在使用或目录不可写，请重试"
		return false
	# Only replace top-level fields. Keep the active run and extension fields shared
	# with their callers, and never mutate nested data while staging a change.
	var next := d.duplicate()
	next.merge(changes,true)
	var committed := _publish(next,protected,fault,creating)
	if committed:
		d.merge(changes,true)
		d.rev = next.rev
	_release(lock)
	return committed

func _publish(next: Dictionary, protected: bool, fault: String, creating: bool) -> bool:
	var slot: int = next.slot
	var copies := {}
	var head := _head(slot,copies,true)
	if slot in blocked: return false
	var vacant: bool = head.is_empty() or head.get("deleted",false)
	if creating != vacant or (not creating and (next.get("rev") != head.rev or next.get("uid") != head.uid)):
		error = "档案已更新，请重新读取"
		return false
	next.rev = head.get("rev",0)+1
	if not _valid(next,slot):
		error = "档案结构异常，未覆盖原件"
		return false
	# On Windows a replacement can remove its destination before renaming.
	# Never replace the only copy of the last committed revision.
	if not head.is_empty() and copies.values().count(head.rev) == 1:
		if protected and copies.get("intent") == head.rev:
			error = "无法修复存档副本，已保留上次记录，请重试"
			return false
		if copies.get("a") == head.rev: protected = true
	if protected and not _write(path(slot,"intent"),next): return false
	# _head can recover the full transaction from intent alone. Once it exists,
	# interruption or a failed replica must not roll back the live profile.
	var recorded := fault != "intent" and _write(path(slot,"a"),next)
	if not protected and not recorded: return false
	var mirrored := fault not in ["intent","record"] and _write(path(slot,"b"),next)
	var complete := recorded and mirrored
	if complete and protected and fault != "mirror":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(slot,"intent")))
	error = "" if complete else "已保存，待修复副本"
	return true

func create(slot: int, fixed_seed: int = 0) -> Dictionary:
	var s := fixed_seed if fixed_seed else int(randi())
	var p := {"version":11,"slot":slot,"rev":0,"uid":"%s_%d_%d"%[Time.get_unix_time_from_system(),slot,randi()],"offers":roll(s),"selected":-1,"run":{},"embers":0,"settled":[],"receipt":{},"stats":{},"seen":[],"story":[],"presets":[],"talents":[],"appearance":{},"draft":"","cycle":0}
	return p if _commit(slot,p,true,"",{},true) else {}

# The award receipt and the inventory that consumed it share one intent.
func checkpoint(slot:int,p:Dictionary) -> bool:
	return _commit(slot,p,true)

func save(slot: int,p: Dictionary) -> bool:
	return _commit(slot,p,false)

func erase(slot: int,p: Dictionary) -> bool:
	if p.get("slot") != slot: return false
	var tomb := {"deleted":true,"slot":slot,"version":11,"rev":p.rev,"uid":p.uid}
	return _commit(slot,tomb,true)

func abandon(slot: int,p: Dictionary,fault: String="") -> bool:
	if p.run.is_empty(): return false
	return _commit(slot,p,true,fault,{"run":{},"selected":-1})

func die(slot: int,p: Dictionary,reason: String,fault: String="") -> bool:
	if p.run.is_empty() or p.run.id in p.settled: return false
	var r: Dictionary = p.run
	var receipt := {"id":r.id,"name":r.name,"time":r.time,"place":r.place,"cause":reason,"awards":r.awards.duplicate(),"lost":r.bag.size()+r.equip.size()+r.cargo.size()+r.get("worn",[]).size(),"seed":r.get("seed",0),"kills":r.get("kills",0),"total":0,"look":r.get("look",{}),"meters":r.get("meters",0.0)}
	if p.settled.is_empty(): receipt.awards.first=3
	for n in receipt.awards.values(): receipt.total+=n
	var settled: Array = p.settled.duplicate()
	settled.append(r.id)
	return _commit(slot,p,true,fault,{
		"embers":p.embers+receipt.total,"settled":settled,"receipt":receipt,
		"run":{},"offers":roll(randi()),"selected":-1})

func buy(slot: int,p: Dictionary,k: int,fault: String="") -> bool:
	if k<0 or k>=12 or k in p.talents or p.settled.is_empty() or not p.run.is_empty(): return false
	var cost := 3 if k%2==0 else 6
	if cost>p.embers or (k%2==1 and not k-1 in p.talents): return false
	var talents: Array = p.talents.duplicate()
	talents.append(k)
	return _commit(slot,p,true,fault,{"embers":p.embers-cost,"talents":talents})

static func bonuses(p: Dictionary) -> Dictionary:
	var t: Array = p.talents
	var a: Array = p.offers[p.selected]
	var good := a.slice(0,2)
	var b: int = a[2]
	return {"max_hp":105.0 if 2 in t else 100.0,"max_dur":110.0 if 5 in t else 100.0,
	"max_sta":90.0 if b==0 else 100.0,"water_factor":(1.15 if b==1 else 1.0)*(0.92 if 3 in t else 1.0),"sprint_factor":1.15 if b==2 else 1.0,
	"reload_factor":(0.85 if 2 in good else 1.0)*(0.95 if 0 in t else 1.0),"weak_factor":1.5*(1.2 if 3 in good else 1.0)*(1.1 if 1 in t else 1.0),
	"repairs":(8 if 0 in good else 0)+(4 if 4 in t else 0),"cargo_cap":10.0 if 1 in good else 8.0,
	"cap":15.0+(2 if 5 in good else 0)+(1 if 7 in t else 0),"search_factor":(0.8 if 4 in good else 1.0)*(0.92 if 6 in t else 1.0),
	"gift_bonus":1 if 8 in t else 0,"price":19 if 9 in t else 20,"warning":15 if 10 in t else 0,"mist_factor":0.9 if 11 in t else 1.0}
