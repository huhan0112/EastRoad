extends RefCounted
# Validate JSON before it can reach any renderer, array index or simulation.
# JSON numbers come back as floats. Reject fractional IDs, but keep real timers.
const VERSION=6
const SCHEMA=1
const ACTIVE=["守关","追猎"]
const WAVES=[1,3,3,3,1,4,1]
const MAX_COUNT=1000000000
static func num(v,lo=0,hi=MAX_COUNT):
 return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v>=lo and v<=hi
static func index(v,hi=MAX_COUNT,lo=0):
 return num(v,lo,hi) and int(v)==v
static func flags(d,keys):
 for key in keys:
  if typeof(d.get(key))!=TYPE_BOOL:return false
 return true
static func counts(d,keys):
 for key in keys:
  if not index(d.get(key)):return false
 return true
static func values(d,keys,lo=0):
 for key in keys:
  if not num(d.get(key),lo):return false
 return true
static func array(a,size):
 return a is Array and a.size()==size
static func future(obj):
 if not obj is Dictionary:return false
 var v=obj.get("version",0)
 if typeof(v) in [TYPE_FLOAT,TYPE_INT] and v>VERSION:return true
 var d=obj.get("trail")
 if d is Dictionary:
  var schema=d.get("schema",0)
  return typeof(schema) in [TYPE_FLOAT,TYPE_INT] and schema>SCHEMA
 return false

static func valid(s):
 if not s.has("trail"):return s.get("version",0)<VERSION and s.get("event","") not in ["守关","追猎","回执","急送"]
 var d=s.trail
 if not d is Dictionary or not index(d.get("schema"),SCHEMA,SCHEMA):return false
 if not s.has("east98") or not s.has("journey") or not s.has("route"):return false
 if not index(d.get("area"),5) or not index(d.get("pinned"),4) or not index(d.get("risk"),3):return false
 if not flags(d,["guide","arm","recovered","assist"]):return false
 if not index(d.get("guide_seen",0),preload("res://coach10.gd").ALL):return false
 if typeof(d.get("cinema",true))!=TYPE_BOOL or not index(d.get("charge",0),4):return false
 if not counts(d,["tokens","streak","dry","gather","seen","stage"]):return false
 if not array(d.get("zones"),6) or not array(d.get("parts"),15) or not array(d.get("stock"),3) or not array(d.get("slots"),3):return false
 var locked=false
 for i in 6:
  var z=d.zones[i]
  if not z is Dictionary or not array(z.get("claims"),5) or typeof(z.get("rescued"))!=TYPE_BOOL:return false
  if not values(z,["km","best"]) or not counts(z,["signal","wins","kills","shops","dens","post","escort","perfect","marks","visits","herd","attempts","bits"]):return false
  for x in z.claims:
   if typeof(x)!=TYPE_BOOL:return false
  if not index(z.get("saved",0)) or not index(z.get("clean",0),5):return false
  if z.has("freight"):
   if not array(z.freight,3):return false
   var missed=false
   for result in z.freight:
    if not index(result,3) or (missed and result>0):return false
    if result==0:missed=true
  if not index(z.get("quarry",0),5) or not index(z.get("hunts",0)) or not index(z.get("tracks",0),12):return false
  if locked and (z.wins>0 or i==int(d.area)):return false
  if z.wins==0:locked=true
  if (int(z.bits)&12288)==12288:return false
  if z.claims[0] and z.wins==0:return false
  if z.rescued!=z.claims[3] or z.rescued and z.escort<1:return false
 for v in d.parts:
  if not index(v,5):return false
 for v in d.stock:
  if not index(v):return false
 var used=[]
 for i in 3:
  var v=d.slots[i]
  if not index(v,14,-1):return false
  if v<0:continue
  if v in used or d.parts[int(v)]<=0 or i==2 and d.zones[1].wins==0:return false
  used.append(v)
 if not d.get("notes") is Array or d.notes.size()>40:return false
 for note in d.notes:
  if not array(note,4) or not note[0] is String or not note[1] is String or not index(note[2],5) or not num(note[3]):return false
 if not d.get("current") is Dictionary or not d.get("receipt") is Dictionary:return false
 if not d.get("express",{}) is Dictionary:return false
 if s.event=="急送":
  if s.dead or not d.current.is_empty() or not d.receipt.is_empty() or not express(s,d):return false
 elif not d.get("express",{}).is_empty():return false
 if s.event in ACTIVE:
  if s.dead or not d.receipt.is_empty() or not fight(s,d.current):return false
 elif not d.current.is_empty():return false
 if s.event=="回执":return not s.dead and receipt(d.receipt,d)
 return d.receipt.is_empty()

static func express(s,d):
 var h=d.get("express",{})
 if not flags(h,["hold"]) or not index(h.get("stage"),2) or not index(h.get("risk"),3):return false
 if not index(h.get("lane"),2) or not num(h.get("pos"),0,2):return false
 if not values(h,["cool","go","barrier","boost","duration","speed","start"]):return false
 if not num(h.speed,300,700) or not num(h.duration,2,160) or not num(s.get("age"),0,h.duration+0.1):return false
 if not num(s.get("top_hp")) or not num(s.get("enemy")) or not num(s.get("left"),0,h.duration+0.1):return false
 if not counts(h,["boxes","chain","best","count","guard","armor","saves","bumps","coins","cells","rush","target","next"]):return false
 if not index(h.guard,6,3) or h.armor<1 or h.armor>h.guard or h.target<1 or h.target>h.count:return false
 if not h.get("rows") is Array or h.rows.size()>50 or h.rows.is_empty() or h.next>h.rows.size():return false
 var prev=0.0
 var count=0
 for row in h.rows:
  if not array(row,4) or not num(row[0],prev+0.3,h.duration):return false
  prev=row[0]
  var open=0
  for lane in 3:
   var tile=row[1+lane]
   if not index(tile,8,-1) or int(tile) in [6,7]:return false
   if tile>=3:open+=1
   if tile==3:count+=1
  if open!=1:return false
 return h.count==count and h.boxes<=min(h.next,count)

static func fight(s,h):
 if not index(h.get("kind"),6) or (s.event=="守关")!=(h.kind==4):return false
 if h.kind==6 and not index(h.get("wanted"),5):return false
 if typeof(h.get("decoy",false))!=TYPE_BOOL:return false
 var rescue=h.get("decoy",false)
 if rescue:
  if not index(h.get("tank")) or not index(h.get("tanks"),5):return false
  if h.kind!=0 or not flags(h,["clean_wave"]) or not index(h.get("unhurt"),4):return false
  if not index(h.get("prize"),5) or not index(h.get("riders"),5) or h.riders!=s.trail.area:return false
 if not index(h.get("wave"),4 if rescue else WAVES[int(h.kind)]-1) or not index(h.get("phase"),2) or not index(h.get("risk"),3):return false
 if rescue and h.unhurt>h.wave:return false
 if not index(h.get("escort"),100) or not index(h.get("last"),13,-1) or not index(h.get("focus"),MAX_COUNT,-1):return false
 if not counts(h,["serial","parry","shots","kills","help","broken","add","dash","target","score"]):return false
 if rescue and (h.tank>h.serial or h.tanks>h.wave+1):return false
 if not index(h.get("rival",-1),2,-1):return false
 if not index(h.get("perfects",0)) or not num(h.get("perfect_at",-1),-1):return false
 if not num(h.get("delay",0)) or not num(h.get("rotation",0)):return false
 for k in ["cadence","lamp"]:
  if not index(h.get(k,0)):return false
 for k in ["hazard","special","shield","heat","core_max","core_hp"]:
  if not num(h.get(k,0),-0.05):return false
 if not values(h,["item_cd","flare","weaken","buff","assist","link","stamp","spawn","burst","opening"]):return false
 if not values(s,["age","enemy","attack","top_hp","fire","machine"],-100000) or not flags(s,["shield","tethered","guard_return"]):return false
 if not h.get("foes") is Array or h.foes.size()>5:return false
 if h.foes.is_empty() and (h.wave==0 or h.spawn<=0):return false
 var ids=[]
 var lanes=[]
 var bosses=0
 for f in h.foes:
  if not f is Dictionary or not flags(f,["boss","wind","warned"]):return false
  if typeof(f.get("quarry",false))!=TYPE_BOOL:return false
  if not index(f.get("id"),h.serial,1) or f.id in ids or not index(f.get("lane"),5) or f.lane in lanes:return false
  if f.get("quarry",false)!=(h.kind==6 and f.id==1):return false
  ids.append(f.id)
  lanes.append(f.lane)
  if not counts(f,["cycle","hits"]) or not values(f,["max","kick","shock","reel"]):return false
  if not num(f.get("pull",0),0,1):return false
  if not values(f,["age","hp","at"],-10000000) or f.max<=0 or f.hp>f.max:return false
  if f.boss:
   if not index(f.get("type"),13,8) or f.type!=8+s.trail.area:return false
   bosses+=1
  elif not index(f.get("type"),7):return false
 return bosses==int(h.kind==4)

static func receipt(h,d):
 if not flags(h,["won","first"]) or not index(h.get("kind"),7,1) or not index(h.get("area"),5) or h.area!=d.area:return false
 if not counts(h,["kills","parry","part","core","intel","uid"]) or not num(h.get("time")):return false
 if not index(h.get("risk"),3) or not index(h.get("escort"),100) or not index(h.get("percent"),100):return false
 for key in ["reason","text","loot","item"]:
  if not h.get(key) is String:return false
 if h.kind==7:
  if not index(h.get("stage"),2) or not index(h.get("grade"),3) or not flags(h,["delivery"]):return false
  if not counts(h,["boxes","count","best","bumps"]) or h.boxes>h.count:return false
  if h.won and h.grade<1 or not h.won and h.grade>0:return false
 if h.first and (not h.won or h.kind!=4):return false
 if h.won and h.kind==4 and not d.zones[int(d.area)].wins:return false
 if h.won:return array(h.get("hint"),0)
 return array(h.get("hint"),3) and h.hint[0] is String and h.hint[1] is String and index(h.hint[2],11) and int(h.hint[2]) in [0,1,2,3,5,7,11]
