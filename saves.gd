extends RefCounted
const Campaign=preload("res://validate10.gd")
static func future(path):
 if not FileAccess.file_exists(path):return false
 var reader=JSON.new()
 if reader.parse(FileAccess.get_file_as_string(path))!=OK:return false
 var obj=reader.data
 return Campaign.future(obj)

static func read(path):
 if not FileAccess.file_exists(path):return {}
 var parser=JSON.new()
 if parser.parse(FileAccess.get_file_as_string(path))!=OK:return {}
 var d=parser.data
 if not d is Dictionary:return {}
 if not Campaign.index(d.get("version",0),Campaign.VERSION) or Campaign.future(d):return {}
 if d.get("empty",false)==true:return {"empty":true}
 for k in ["lv","k","d","gap","clock","n","hp","friend","crew","today","left"]:
  if typeof(d.get(k)) not in [TYPE_INT,TYPE_FLOAT]:return {}
 if not Campaign.index(d.lv,10,1) or not Campaign.index(d.k,2) or not Campaign.index(d.n) or not Campaign.index(d.crew,2):return {}
 if not d.get("event") is String or not d.get("dead") is bool:return {}
 for k in ["dead","core","gold","plan","gun","rescue","date","event"]:
  if not d.has(k):return {}
 if d.event in ["学校","雾犬","野猪"] and not d.has("enemy"):return {}
 if not d.get("inv") is Array or d.inv.size()<12:return {}
 for v in d.inv:
  if typeof(v) not in [TYPE_INT,TYPE_FLOAT]:return {}
 if not d.get("eq") is Array or d.eq.size()!=6 or not d.get("opts") is Array or d.opts.size()<3:return {}
 if d.get("version",0)>=4 and (not d.has("gear") or not d.has("route") or d.inv.size()<13):return {}
 if d.get("version",0)>=5:
  for key in ["journey","patch90","radio90","home90"]:
   if not d.get(key) is Dictionary:return {}
  for key in ["driver","food","guard","wait","refuel","sick","reserve","kits","next_threat"]:
   if typeof(d.journey.get(key)) not in [TYPE_FLOAT,TYPE_INT]:return {}
  var j=d.journey
  if not j.get("report") is Dictionary or not j.get("aux") is Array or not j.get("aux_owned") is Array:return {}
  if int(j.sick) not in [0,1,2] or j.aux.size()>2:return {}
  for id in j.aux+j.aux_owned:
   if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or id<0 or id>2:return {}
  for key in ["km","time","kills","boxes","fights","grade","kind","parts","core"]:
   if typeof(j.report.get(key)) not in [TYPE_FLOAT,TYPE_INT]:return {}
  if j.report.grade>6 or j.report.kind<0 or j.report.kind>5:return {}
  var p=d.patch90
  if not p.get("stock") is Array or p.stock.size()!=6 or not p.get("slots") is Array:return {}
  for pile in p.stock+p.slots:
   if not pile is Array:return {}
   for value in pile:
    if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return {}
  for a in p.slots:
   if not a.is_empty() and (a.size()!=2 or a[0]<0 or a[0]>5):return {}
  var r=d.radio90
  if not r.get("messages") is Array or not Campaign.index(r.get("phase"),7):return {}
  for key in ["at","place","trust","new","water"]:
   if typeof(r.get(key)) not in [TYPE_INT,TYPE_FLOAT]:return {}
  for m in r.messages:
   if not m is Array or m.size()!=4 or not m[1] is String:return {}
  if not d.home90.has("tier"):return {}
 for key in ["offline_km96","progress96","passes96","away95"]:
  if typeof(d.get(key,0)) not in [TYPE_INT,TYPE_FLOAT] or d.get(key,0)<0:return {}
 if typeof(d.get("sync96",false))!=TYPE_BOOL:return {}
 if not d.get("pending96",[]) is Array:return {}
 for tag in d.get("pending96",[]):
  if typeof(tag) not in [TYPE_INT,TYPE_FLOAT] or tag!=int(tag) or int(tag) not in [0,1,2]:return {}
 if not d.get("logs97",[]) is Array or d.get("logs97",[]).size()>5:return {}
 for log_entry in d.get("logs97",[]):
  if not log_entry is Dictionary or not log_entry.get("date") is String or not log_entry.get("reason") is String:return {}
  for key in ["away","elapsed","km","from_km","to_km","fuel","end_energy","transfer","start_gap","end_gap","common","rare"]:
   if typeof(log_entry.get(key)) not in [TYPE_INT,TYPE_FLOAT]:return {}
 if d.has("report96"):
  var summary=d.report96
  if not summary is Dictionary or not summary.get("reason") is String:return {}
  for key in ["elapsed","km","fuel","fog"]:
   if typeof(summary.get(key)) not in [TYPE_INT,TYPE_FLOAT]:return {}
 if d.has("policy"):
  if not d.policy is Dictionary:return {}
  for k in ["pilot","chest","scrap","repair"]:
   var index=d.policy.get(k,0)
   if typeof(index) not in [TYPE_INT,TYPE_FLOAT] or index<0 or index>2:return {}
  if typeof(d.policy.get("reserve",0)) not in [TYPE_INT,TYPE_FLOAT]:return {}
  for k in ["fuel","shop","gifts","auto_level","protect","gate"]:
   if typeof(d.policy.get(k,false))!=TYPE_BOOL:return {}
 if d.has("gear"):
  if typeof(d.get("serial")) not in [TYPE_INT,TYPE_FLOAT]:return {}
  if not d.gear is Array or not d.get("slots") is Array or d.slots.size()!=6 or not d.has("serial"):return {}
  var seen={}
  var counts=[0,0,0,0,0,0]
  for g in d.gear:
   if not g is Dictionary or not g.get("mods") is Dictionary or not g.has("locked"):return {}
   for key in ["kind","grade","plus","level","id"]:
    if typeof(g.get(key)) not in [TYPE_INT,TYPE_FLOAT]:return {}
   if typeof(g.get("model",0)) not in [TYPE_FLOAT,TYPE_INT] or g.get("model",0)<0 or g.get("model",0)>2:return {}
   if g.kind<0 or g.kind>=6 or g.grade<0 or g.grade>6 or seen.has(int(g.id)):return {}
   if g.id<1 or g.id>d.serial or g.plus<0 or g.plus>15 or g.level<1 or g.level>10:return {}
   if g.has("socket10") and (not g.socket10 is String or not g.mods.has(g.socket10) or g.socket10 not in ["伤害","攻速","暴击","减伤","节能","车速","维修","战利零件","闪避"]):return {}
   for value in g.mods.values():
    if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return {}
   seen[int(g.id)]=int(g.kind)
   counts[int(g.kind)]+=1
  for i in 6:
   if typeof(d.slots[i]) not in [TYPE_INT,TYPE_FLOAT] or (not d.eq[i] and d.slots[i]!=0):return {}
   if counts[i]!=int(d.inv[i]) or (d.eq[i] and seen.get(int(d.slots[i]),-1)!=i):return {}
 if d.has("route"):
  if not d.route is Dictionary or not d.route.get("queue") is Array:return {}
  if d.route.queue.size()!=3 or not d.route.has("recent"):return {}
  for tag in d.route.queue:
   if tag not in ["箱","金箱","站","雾犬","野猪","军火商","阿遥","入口","岔路"]:return {}
  for k in ["next","fuel","box","battle","gate","gold"]:
   if typeof(d.route.get(k)) not in [TYPE_FLOAT,TYPE_INT]:return {}
 if not valid98(d) or not Campaign.valid(d):return {}
 return d

static func number98(value,hi=1000000000):
 return typeof(value) in [TYPE_FLOAT,TYPE_INT] and value>=0 and value<=hi

static func valid98(d):
 if not d.has("east98"):return d.get("event","") not in ["岔路","战报","改装"]
 var a=d.east98
 if not a is Dictionary:return false
 for key in ["hard","hunt","flashed","intel"]:
  if typeof(a.get(key))!=TYPE_BOOL:return false
 if not a.get("route") is String:return false
 if a.has("break_until") and not number98(a.break_until):return false
 if a.has("roadside"):
  var road=a.roadside
  if not road is Array or road.size()!=3:return false
  if typeof(road[0]) not in [TYPE_FLOAT,TYPE_INT] or road[0]< -0.05 or road[0]>1:return false
  if not number98(road[1],5) or int(road[1])!=road[1]:return false
  if not number98(road[2],2) or int(road[2])!=road[2]:return false
 if a.has("rigs"):
  if not a.rigs is Array or a.rigs.size()!=3:return false
  for rank in a.rigs:
   if not number98(rank,2) or int(rank)!=rank:return false
 if a.has("tunes"):
  if not a.tunes is Array or a.tunes.size()!=3:return false
  for part in a.tunes:
   if typeof(part) not in [TYPE_FLOAT,TYPE_INT] or part< -1 or part>1 or int(part)!=part:return false
 if d.event=="改装" and not int(d.lv) in [1,3,6]:return false
 if not d.get("route") is Dictionary:return false
 if d.route.has("before_fork"):
  if not d.route.before_fork is Array or d.route.before_fork.size()!=5:return false
  for v in d.route.before_fork:
   if not number98(v):return false
 for key in ["wave","counters","cool","branch"]:
  if not number98(a.get(key)):return false
 for key in ["clears","best","stars"]:
  if not a.get(key) is Array or a[key].size()!=3:return false
  for v in a[key]:
   if not number98(v):return false
 if typeof(a.get("active")) not in [TYPE_FLOAT,TYPE_INT] or a.active< -1 or a.active>2 or int(a.active)!=a.active:return false
 if a.active>=0:
  if d.event!="学校" or not number98(a.get("started")) or a.wave>=a.active+2:return false
  for key in ["fire","machine","age","enemy","attack","top_hp"]:
   if typeof(d.get(key)) not in [TYPE_FLOAT,TYPE_INT]:return false
 if not a.get("report") is Dictionary:return false
 if d.event=="战报":
  var r=a.report
  if not number98(r.get("id"),2) or not r.get("item") is String:return false
  if r.has("uid") and not number98(r.uid):return false
  if r.has("finale") and typeof(r.finale)!=TYPE_BOOL:return false
  for key in ["first","saved","elite"]:
   if typeof(r.get(key))!=TYPE_BOOL:return false
  for key in ["parts","cores","kills","time","parry","bullets"]:
   if not number98(r.get(key)):return false
 if not d.get("home90") is Dictionary or not d.home90.get("post98") is Dictionary:return false
 var post=d.home90.post98
 if typeof(post.get("legacy"))!=TYPE_BOOL or not number98(post.get("collected")):return false
 for key in ["open","job","xp","work","store","boost"]:
  if not post.get(key) is Array or post[key].size()!=6:return false
 var counts=[0,0,0,0,0,0]
 for k in 6:
  if typeof(post.open[k])!=TYPE_BOOL:return false
  for key in ["xp","work","store","boost"]:
   if not number98(post[key][k],1000):return false
  var job=post.job[k]
  if typeof(job) not in [TYPE_FLOAT,TYPE_INT] or int(job)!=job or job< -1 or job>5:return false
  if post.open[k]!=(job>=0):return false
  if job>=0:
   if not post.open[int(job)]:return false
   counts[int(job)]+=1
   if counts[int(job)]>2:return false
 return true
static func write(path,d):
 if future(path):return false
 var raw=JSON.stringify(d if not d.is_empty() else {"empty":true,"version":Campaign.VERSION})
 if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path)==raw:return not read(path).is_empty()
 var temp=path+".tmp"
 var f=FileAccess.open(temp,FileAccess.WRITE)
 if not f:return false
 var written=f.store_string(raw)
 f.flush()
 var err=f.get_error()
 f.close()
 if not written or err!=OK:return false
 if read(temp).is_empty():return false
 var dir=DirAccess.open(path.get_base_dir())
 var name=path.get_file()
 if not dir:return false
 var old=read(path)
 # Preserve the first valid pre-upgrade file separately from the rotating
 # backup. Also cover a damaged primary recovered through its .bak.
 if not d.is_empty() and d.get("version",0)>=6 and not FileAccess.file_exists(path+".pre-v6"):
  var src=path
  var legacy=old
  if old.is_empty():
   src=path+".bak"
   legacy=read(src)
  if not legacy.is_empty() and not legacy.get("empty",false) and legacy.get("version",0)<6:
   if dir.copy(src,path+".pre-v6.tmp")!=OK:return false
   if dir.rename(name+".pre-v6.tmp",name+".pre-v6")!=OK:return false
 if not old.is_empty():
  if dir.copy(path,path+".bak.tmp")!=OK:return false
  if dir.rename(name+".bak.tmp",name+".bak")!=OK:return false
 return dir.rename(name+".tmp",name)==OK
