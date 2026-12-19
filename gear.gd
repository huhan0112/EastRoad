extends RefCounted
# Single source of truth for equipment instances. IDs are never reused within a run.
const GRADES=["普通","优良","稀有","史诗","传说","神话","唯一"]
const COLORS=["bac5cf","79db9a","73b9ff","bc90ff","ffa74d","ff6d70","ffdc84"]
const POWER=[[10.0,24.0,8.0],[7.0,18.0,5.0]]
const DELAY=[[2.30,3.90,1.90],[0.85,1.75,0.43]]
const MODELS=[
 ["尾弩","重弩","牵引弩"],["机枪","霰弹炮","速射机炮"],
 ["装甲底架","尖刺撞角","偏转盾"],["节油器","回收发电机","备用能源仓"],
 ["涡轮","矢量喷口","重型传动"],["风铃","寻宝雷达","车载电台"]]
const TRAITS=[
 ["后方射击 · 10 伤害","后方射击 · 24 伤害，装填 3.9 秒","后方射击 · 8 伤害，首次命中延迟扑击"],
 ["双向射击 · 7 伤害","三枚弹丸 · 共 18 伤害，近距增伤","每发 5 伤害 · 射击间隔 0.43 秒"],
 ["基础减伤 35%","保留 25% 减伤，反弹前方冲撞","减伤 20%，开战补 6 护盾"],
 ["基础能耗降低 30%","节能 15%，停车回收 0.12 能源","节能 10%，服务站多储备 1 份能源"],
 ["基础车速提高 15%","车速 +8%，闪避后加速 6 秒","车速 +10%，免受饥饿减速"],
 ["战斗胜利恢复 1 耐久","军箱机会提高，额外取得零件","预报前方两站，交易额外获得补给"]]
static func model(g):
 return int(g.get("model",0))
static func base_name(g):
 return MODELS[g.kind][model(g)]
static func trait_text(g):
 return TRAITS[g.kind][model(g)]

const RELICS=["暮色追猎","赤砂风暴","铁壁誓约","荒野之泉","破晓引擎","归途风铃"]
const PERKS=["每第三支弩箭双倍伤害","开火不消耗子弹","每场首次受击无伤","每行驶 5 km 回补 0.3 L","巡航额外提速 12%","战斗胜利恢复 8 耐久"]
const AFFIX=["伤害","攻速","暴击","减伤","节能","车速","维修","战利零件","闪避"]
const LIMIT=[16,14,10,7,10,7,18,25,6]
static func roll(gold:bool,distance=0.0):
 var v=randi_range(1,10000)
 var ends=[6000,8800,9700,9950,9990,9999]
 if distance>=300:ends=[3500,6500,8500,9500,9880,9980]
 elif distance>=150:ends=[4200,7300,9000,9700,9930,9990]
 elif distance>=50:ends=[5000,8000,9400,9900,9980,9998]
 if gold:ends=[0,0,5500,8350,9550,9910]
 for i in 6:
  if v<=ends[i]:return i
 return 6
static func create(uid,i,q,level):
 var pool=[0,1,2,3,4,5,6,7,8]
 pool.shuffle()
 var mods={}
 if q>0:
  var first=[0,1,3,4,5,7][i]
  pool.erase(first)
  pool.push_front(first)
  for j in min(5,q):
   var a=pool[j]
   mods[AFFIX[a]]=randi_range(max(1,int(LIMIT[a]*0.42)),LIMIT[a])
 return {"id":uid,"kind":i,"grade":q,"level":level,"plus":0,"locked":q>=4,"mods":mods}
static func name_of(g):
 return (RELICS[g.kind] if g.grade==6 else base_name(g))+(" +%d"%g.plus if g.plus>0 else "")
static func yield_parts(g):return 2+g.grade*2+g.plus
static func cost(g):return 2+g.plus+int(g.grade/2.0)
static func rank(g):
 if g.is_empty():return 0.0
 return g.grade*0.05+(g.level-1)*0.015+g.plus*0.035
static func summary(g):
 if g.is_empty():return {}
 var out=g.mods.duplicate()
 var k=["伤害","伤害","减伤","节能","车速","战利零件"][g.kind]
 out[k]=out.get(k,0)+roundi(rank(g)*[100,100,23,30,20,70][g.kind])
 return out
# A spare may have a stronger transplantable roll even when its total
# benefit is lower. Protect both the raw roll and its effect on this chassis.
static func covers(owned,item):
 if owned.kind!=item.kind or model(owned)!=model(item):return false
 if owned.grade<item.grade or owned.level<item.level:return false
 for key in item.mods:
  if owned.mods.get(key,0)<item.mods[key]:return false
 var former=summary(owned)
 var candidate=summary(item)
 for key in candidate:
  if former.get(key,0)<candidate[key]:return false
 return true
static func initialize(d):
 if not d.has("gear"):
  d.gear=[]
  d.serial=0
  d.slots=[0,0,0,0,0,0]
  for i in 6:
   for j in d.inv[i]:
    d.serial+=1
    var g=create(d.serial,i,0,1)
    d.gear.append(g)
    if j==0 and d.eq[i]:d.slots[i]=g.id
 else:
  d.serial=int(d.serial)
  for g in d.gear:
   for k in ["id","grade","kind","level","plus"]:g[k]=int(g[k])
   g.model=clampi(int(g.get("model",0)),0,2)
   for key in g.mods:g.mods[key]=int(g.mods[key])
  for i in 6:d.slots[i]=int(d.slots[i])
