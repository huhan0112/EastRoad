extends RefCounted
static func read(path):
 if not FileAccess.file_exists(path):return {}
 var parser=JSON.new()
 if parser.parse(FileAccess.get_file_as_string(path))!=OK:return {}
 var d=parser.data
 if not d is Dictionary:return {}
 if d.get("empty",false)==true:return {"empty":true}
 for k in ["lv","k","d","gap","clock","n","hp","friend","crew","today","left"]:
  if typeof(d.get(k)) not in [TYPE_INT,TYPE_FLOAT]:return {}
 if d.lv<1 or d.lv>10 or d.k<0 or d.k>2:return {}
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
  if not r.get("messages") is Array or r.get("phase",-1)<0 or r.phase>7:return {}
  for key in ["at","place","trust","new","water"]:
   if typeof(r.get(key)) not in [TYPE_INT,TYPE_FLOAT]:return {}
  for m in r.messages:
   if not m is Array or m.size()!=4 or not m[1] is String:return {}
  if not d.home90.has("tier"):return {}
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
   if tag not in ["箱","金箱","站","雾犬","野猪","军火商","阿遥","入口"]:return {}
  for k in ["next","fuel","box","battle","gate","gold"]:
   if typeof(d.route.get(k)) not in [TYPE_FLOAT,TYPE_INT]:return {}
 return d
static func write(path,d):
 var raw=JSON.stringify(d if not d.is_empty() else {"empty":true,"version":5})
 if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path)==raw:return true
 var temp=path+".tmp"
 var f=FileAccess.open(temp,FileAccess.WRITE)
 if not f:return false
 f.store_string(raw)
 f.flush()
 f.close()
 if read(temp).is_empty():return false
 var dir=DirAccess.open(path.get_base_dir())
 var name=path.get_file()
 if not dir:return false
 if not read(path).is_empty():
  if dir.copy(path,path+".bak.tmp")!=OK:return false
  if dir.rename(name+".bak.tmp",name+".bak")!=OK:return false
 return dir.rename(name+".tmp",name)==OK

