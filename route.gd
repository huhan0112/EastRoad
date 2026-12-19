extends RefCounted
const AREAS=["落日荒原","废城外环","黑松林地","北境雪原","赤焰工业区","永夜雾谷"]
const FOG=[0.30,0.35,0.40,0.45,0.50,0.60]
const TINT=["00000000","66375633","16464066","4672a578","b43d1e55","4d406c80"]
static func region(d):return int(d/20.0)%AREAS.size()
static func speed(d):
 if d<10:return 0.25
 return FOG[region(d)]
static func seed_route(d):
 if not d.has("route"):
  d.route={"next":0.08 if d.n==0 else d.d+0.38,"fuel":0,"box":0,"battle":0,"gate":0,"recent":"","gold":0,"queue":[]}
 var r=d.route
 for k in ["fuel","box","battle","gate","gold"]:r[k]=int(r[k])
 if r.queue.is_empty():
  for j in 3:r.queue.append(pick(r,d.n+j))
const FIRST=["箱","雾犬","站","箱","阿遥","入口","军火商","岔路"]
const FIRST_KM=[0.08,0.26,0.48,0.86,1.45,2.32,3.31,4.1]
static func east_route():
 var r={"next":0.08,"fuel":0,"box":0,"battle":0,"gate":0,"recent":"","gold":0,"queue":[],"east":true}
 for i in 3:r.queue.append(pick(r,i))
 return r

static func pick(r,n):
 var tag=""
 if r.get("regional",false):n=maxi(13,n)
 if r.get("east",false) and n<FIRST.size():tag=FIRST[n]
 elif r.get("east",false) and n>8 and (n-7)%6==0 and r.fuel<5 and r.box<3 and r.gate<9:tag="岔路"
 elif n<5:tag=["箱","雾犬","站","阿遥","金箱"][n]
 elif n==8:tag="军火商"
 elif n==12:tag="入口"
 elif r.fuel>=6:tag="站"
 elif r.box>=3:tag="箱"
 elif r.gate>=10:tag="入口"
 else:
  var pool={"箱":32,"金箱":5,"站":15,"军火商":12,"阿遥":6,"入口":8}
  if r.recent!="":pool.erase(r.recent)
  if r.fuel<2:pool.erase("站")
  if r.gate<3 or n<12:pool.erase("入口")
  var total=0
  for w in pool.values():total+=w
  var ticket=randi_range(1,total)
  for key in pool:
   ticket-=pool[key]
   if ticket<=0:
    tag=key
    break
 if tag=="箱" and r.gold>=10:tag="金箱"
 account(r,tag)
 if tag=="岔路":
  r.before_fork=[r.fuel,r.box,r.battle,r.gate,r.gold]
 return tag

static func account(r,tag):
 r.fuel=0 if tag=="站" else r.fuel+1
 r.box=0 if tag in ["箱","金箱"] else r.box+1
 r.gate=0 if tag=="入口" else r.gate+1
 r.battle=r.battle+1 if tag in ["雾犬","野猪"] else 0
 r.gold=0 if tag=="金箱" else r.gold+1
 r.recent=tag

static func branch(s,risky):
 var r=s.route
 if r.has("before_fork"):
  var keys=["fuel","box","battle","gate","gold"]
  for i in 5:r[keys[i]]=int(r.before_fork[i])
  r.erase("before_fork")
 r.queue=["雾犬","金箱"] if risky else ["箱","站"]
 for tag in r.queue:account(r,tag)
 r.queue.append(pick(r,s.n+2))
static func advance(d):
 var r=d.route
 var result=r.queue.pop_front()
 d.n+=1
 r.queue.append(pick(r,d.n+2))
 r.next=[0.08,0.26,0.78,1.55,2.35][d.n]+d.get("offline_km96",0.0) if d.n<5 else d.d+randf_range(0.72,1.05)
 if r.get("regional",false) and d.n<8:r.next=d.d+randf_range(0.72,1.05)
 elif r.get("east",false) and d.n<FIRST_KM.size():
  r.next=maxf(d.d+0.09,FIRST_KM[d.n]+d.get("offline_km96",0.0))
 return result
