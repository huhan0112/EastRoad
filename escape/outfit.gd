extends RefCounted
## Personal effects are derived on demand from worn pieces. Nothing here reads
## the vehicle, rack or modification flags, or mutates base stats on load.
const SLOTS := ["头部","身体","手部","足部"]
# slot, quality, mitigation %, walk %, reload reduction %, search reduction %,
# critical bonus %, dodge saving, arrow bonus, fog protection %, fatigue saving %
const PARTS := {
	"beanie":   [0,0, 3, 0, 0, 0, 0,0,0, 0,12],
	"helmet":   [0,1,12, 0, 0, 0, 0,0,0, 0, 0],
	"goggles":  [0,2, 0, 0, 0, 8,20,0,0, 0, 0],
	"raincoat": [1,0, 7, 0, 0, 0, 0,0,0,30, 0],
	"plate":    [1,2,25,-5, 0, 0, 0,0,0, 0, 0],
	"pockets":  [1,1,10, 0, 0,17, 0,0,0, 0, 0],
	"glove":    [2,0, 3, 0, 0,12, 0,0,0, 0, 0],
	"archer":   [2,1, 0, 0,18, 0, 0,0,0, 0, 0],
	"bracer":   [2,2, 4, 0, 0, 0, 0,0,2, 0, 0],
	"runner":   [3,0, 0,10, 0, 0, 0,2,0, 0, 0],
	"hiker":    [3,1, 4, 7, 0, 0, 0,0,0, 0,15],
	"greaves":  [3,2,10, 0, 0, 0, 0,5,0, 0, 0],
}
enum { SLOT, GRADE, DAMAGE_REDUCTION, WALK, RELOAD, SEARCH, WEAK, DODGE, ATTACK, FOG, FATIGUE }

static func piece(r:Dictionary, slot:int) -> Dictionary:
	for it in r.get("worn",[]):
		if it.kind in PARTS and PARTS[it.kind][SLOT]==slot: return it
	return {}

static func points(r:Dictionary, index:int) -> int:
	var total:=0
	for it in r.get("worn",[]):
		if it.kind in PARTS: total+=int(PARTS[it.kind][index])
	return total

static func factor(r:Dictionary, index:int) -> float:
	var n:=points(r,index)/100.0
	return 1.0+n if index in [WALK,WEAK] else 1.0-n

static func multiplier(r:Dictionary) -> float:
	return r.get("weak_factor",1.5)*factor(r,WEAK)

static func search_time(r:Dictionary) -> float:
	return r.get("search_factor",1.0)*factor(r,SEARCH)

static func walk(r:Dictionary) -> float: return factor(r,WALK)
static func dodge(r:Dictionary) -> int: return 16-points(r,DODGE)

static func forecast(r:Dictionary, candidate:Dictionary) -> Dictionary:
	var who:=r.duplicate()
	who.worn=r.get("worn",[]).duplicate()
	var previous:=piece(who,PARTS[candidate.kind][SLOT])
	if not previous.is_empty(): who.worn.erase(previous)
	if candidate!=previous: who.worn.append(candidate)
	return who
