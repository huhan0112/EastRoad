extends RefCounted
# The parts rack complements the existing 6 equipment slots. Each blueprint is
# permanent in the current save, duplicate parts improve its rank or become stock.
const PARTS=["穿甲箭头","破片弹仓","断链护板","脉冲线圈","加压制动盘","回油罐","反射天线","寻物表","弹簧夹",
 "处刑钢索","铸轨撞锤","鸣囊蜂室","雷角电容","余烬锅炉","静默电台"]
const INFO=[
 ["弹头切开护甲，反制也能破壳。","射击增伤 %d%%，降低敌人装甲。"],
 ["弹片越过目标，扫向它的同伴。","对其余敌人造成 %d%% 溅射。"],
 ["挂钩撞在牺牲板上，钢链失去拉力。","拖拽减弱 %d%%，额外减伤。"],
 ["把消散的电荷存到下一次反制。","脉冲冷却缩短 %d%%。"],
 ["锁住后轮，吃下最凶的那一撞。","每次开战获得 %d 点临时护盾。"],
 ["分离杂质，收集每一滴漏油。","行驶能耗降低 %d%%。"],
 ["把冲击反射给发动袭击的野兽。","反制额外造成 %d 点范围伤害。"],
 ["从残骸中听见金属的回响。","战斗有 %d%% 概率额外掉落模组。"],
 ["金属齿卡进追兵的脚踝。","交战时敌人首次出手延后 %d 毫秒。"],
 ["旧绞盘现在听你的。","处决生命低于 %d%% 的非首领追兵。"],
 ["每次精准反制都会给撞锤加压。","反制后射击增伤 %d%%，持续 4 秒。"],
 ["回收鸣囊，孵出一群听话的机械蜂。","击杀后对其他目标造成 %d 点伤害。"],
 ["电站旧电容，能把落雷存进护盾。","精准反制额外获得 %d 点护盾。"],
 ["炮筒发红，火星从排气管里迸出。","连续开火，每第四发额外造成 %d%% 伤害。"],
 ["从黑雾里分离出真正的呼号。","同伴支援伤害增加 %d%%，弹药消耗降低。"]
]
const SCALE=[[10,16,22,30,42],[22,32,43,55,70],[40,52,62,72,82],[9,14,18,23,29],[8,13,18,24,32],[7,12,16,20,25],[9,13,19,27,38],[5,8,10,13,16],[550,740,940,1150,1450],[12,16,21,26,32],[28,40,52,65,80],[18,24,32,42,56],[6,9,12,15,18],[85,115,150,190,240],[45,60,80,100,130]]
const SUPPLY=["速补胶","信号棒","应急弹匣"]
const BENEFIT=["恢复 32 点耐久","照亮弱点 8 秒","装入 18 箭和 32 弹"]
const POOLS=[[0,1,2,3,4,5,6,7,8],[0,2,4,5,7],[1,3,6,8,0]]
var g
var b
func init(owner):
 b=owner
 g=b.g
func level(i):return b.data().parts[i]
func sockets():return 3 if b.won(1) else 2
func effect(i):
 if i not in b.data().slots or level(i)<=0:return 0
 return SCALE[i][level(i)-1]
func desc(i):
 return INFO[i][1]%SCALE[i][maxi(0,level(i)-1)]
func source(i):
 if i>=9:return "击败"+b.BOSS[i-9]+"，复战可再得"
 var where=[]
 for j in 2:
  if i in POOLS[j+1]:where.append(b.name_at(j+2))
 return "、".join(where)+" 或用碎料制作"
func toggle(i):
 if i<0 or i>=15 or not b.valid() or not level(i) or g.combat():return
 var d=b.data()
 var pos=d.slots.find(i)
 if pos>=0:
  d.slots[pos]=-1
  g.banner("收回  ·  "+PARTS[i])
 else:
  var slot=d.slots.find(-1)
  if slot<0 or slot>=sockets():
   g.banner("先取下一件已装配的模组")
   return
  d.slots[slot]=i
  g.banner("装上  ·  "+PARTS[i])
 g.fx.sound("metal")
 g.save_game()
func price(i):return [12,16,28,45,72,0][level(i)]*(2 if i>=9 else 1)
func craft(i):
 if not b.valid() or i<0 or i>=15 or level(i)>=5 or g.combat():return
 if i>=9 and not level(i):return
 var d=b.data()
 if d.tokens<price(i):return
 d.tokens-=price(i)
 add(i,1)
 g.banner(PARTS[i]+"  ·  改造至 %d 阶"%level(i))
 g.fx.sound("upgrade")
 g.save_game()
func add(i,n):
 if not b.valid():return ""
 var d=b.data()
 var before=level(i)
 d.parts[i]=mini(5,before+n)
 if before+n>5:d.tokens+=(before+n-5)*5
 b.select_mod=i
 if not before:
  var slot=d.slots.find(-1)
  if slot>=0 and slot<sockets():d.slots[slot]=i
 if before==5:return "碎料 +5"
 return PARTS[i]+" · %d 阶"%level(i)
func payout(source,rare=false):
 var d=b.data()
 d.dry+=1
 var amount=1+d.risk+int(source!=0)*2
 d.tokens+=amount
 var drop=""
 if source==4:
  d.stock[2]+=1
  drop=add(9+b.area(),1)
 elif rare or source!=0 or d.dry>=10 or randf()<(0.10+effect(7)*0.01+d.risk*0.036):
  var pool=POOLS[clampi(source-1,0,2)]
  drop=add(pool.pick_random(),1)
  d.dry=0
 if randf()<0.08+0.06*int(source!=0):
  var which=randi_range(0,2)
  d.stock[which]+=1
  if drop.is_empty():drop=SUPPLY[which]+" +1"
 return drop if drop!="" else "模组碎料 +%d"%amount
func produce(i):
 if not b.valid() or i<0 or i>2 or g.combat():return
 var cost=[4,6,3][i]
 if g.s.inv[7]<cost:return
 g.s.inv[7]-=cost
 b.data().stock[i]+=1
 g.fx.sound("loot")
 g.banner("制成  ·  "+SUPPLY[i])
 g.save_game()
func use(i):
 if not b.valid() or g.paused or i not in [0,1,2] or not b.battle.active():return
 var d=b.data()
 var fight=d.current
 if d.stock[i]<=0 or fight.item_cd>0:return
 var s=g.s
 match i:
  0:
   if s.hp>=g.hpmax():return
   s.hp=minf(g.hpmax(),s.hp+32)
  1:fight.flare=8.0
  2:
   s.inv[6]+=32
   s.inv[12]+=18
 d.stock[i]-=1
 b.coach.learn(b.coach.ITEMS[i])
 fight.item_cd=4.0
 g.fx.sound("loot")
 g.drops.append([Vector2(g.cx,305),SUPPLY[i],g.JADE,0.0])
 g.save_game()
