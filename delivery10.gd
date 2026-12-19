extends RefCounted
# Short, optional driving stages. The approach time and lane of every gate are
# saved at departure. Switching profiles never rerolls a road or pays it twice.
const View=preload("res://express10.gd")
const START=[0.0,0.34,0.68]
const TITLE=[
 ["小鞋匠","落单的右脚","毕业照"],
 ["晾信日","门牌被冲走了","新地址"],
 ["假面舞会","疤脸猫","不怕黑"],
 ["保温瓶","换手","孩子的画"],
 ["一口小钟","试音","交班礼物"],
 ["买一张票","最后一辆车","我来接班"]]
const CARGO=[
 ["丢在操场的鞋","避难点的鞋箱","旧桥小学的底片"],
 ["机务段的信袋","泡过水的门牌","空信封和铅笔"],
 ["手工课的面具","画笔和油彩","旧戏台的灯泡"],
 ["灌满热水的瓶子","诊所的棉手套","纸和蜡笔"],
 ["碎铜和砂模","一箱旧车铃","新铸的铃铛"],
 ["旧车站的票卷","备用灯泡","旧班次的名册"]]
const ASK=[
 ["学校疏散那天，好些孩子光着脚跑。校门口那位婆婆，一个人把鞋都补好了。","有双右脚的鞋，鞋帮上画了只船。几个避难点都说没见过另一只。","车底下还有卷没洗的胶片。婆婆说，照片上兴许站着那孩子。"],
 ["信封全粘在一块了。我在站台上扯了根绳，把剩下的带过来晾吧。","信总得有个地方送。沿河的门牌都冲到了下游。","那些从前没地址的人，我打算挨个问问他们，想往哪儿寄信。"],
 ["孩子们不敢过林子。老师想了个办法，一人戴张野兽面具。","最小那个偏要当只猫，还要画道疤，说这样才像外婆家那只。","今晚要演出了。多带几个灯泡，好让后排也看得见。"],
 ["大坝断电了。我让山下每家装一壶热水，靠这些捂着药箱。","递热水的人全站在雪里，手指都没知觉了。","烧退了，她嫌窗外什么都是白的，想要一支红蜡笔。"],
 ["高炉停了。新来的想用这点碎铜铸口小钟，问我借了砂模。","敲起来像个破盆。小满要我们听听老车铃的声音。","我把新铃都装了箱。你往林子里的学校送一趟。"],
 ["有人在雾里递给我一枚硬币。他说不急，还有人在后头排队。","拐弯那儿，最后一辆小车的灯灭了。咱们回去找找。","我开车四十年，第一回有人问我，想不想坐一趟。"]]
const REPLY=[
 ["鞋都排在台阶上，等着孩子来认领。","找到左脚了。鞋底还粘着半张奖状。","洗出来了。第三排那个，就是现在开车送水的小姑娘。"],
 ["扯了整整八根绳。风一吹，像一群鸽子。","我给每块门牌背面，都写了现在的住处。","新寄出的第一封信，收信地址是你的车牌号。"],
 ["一群小兽排着队，大大方方走过了林子。","画完小猫，她自己也要了一对胡子。","台下没空座，大人们挤在窗外看。"],
 ["药箱还热着。谢谢山下那几十户人家。","轮到我守夜了，你的这副我也留着。","她把白川画成了一条很长很长的红围巾。"],
 ["师父说，要让孩子们听见开学的钟声。","这回像了。都快听不出哪个是小满的。","学校来电话了。问下学期还收不收学徒。"],
 ["八张新票。排队的人一下子多起来了。","灯亮了。他们捎来了一位会开大巴的姑娘。","交班了。今天我坐第一排，替她看路。"]]
const GIFT=["旧桥补给","北线邮袋","灯笼队","白川诊所","铸造班","末班车"]
var g
var b
var view=View.new()
var selected=0
var controls=false
var off_at=-50.0
var last_save=-1.0
var events=[]
var result_at=-10.0

func init(owner):
 b=owner
 g=owner.g
 view.init(self)

func active():return b.valid() and g.s.event=="急送" and not b.data().get("express",{}).is_empty()
func data():return b.data().express
func records():return b.row().freight
func waiting():return active() and (data().hold or controls)
func help():
 if not active():return
 controls=not controls
 g.road_hits.clear()
 g.queue_redraw()

func reset():
 controls=false
 events.clear()
 off_at=-50.0
 result_at=-10.0
 last_save=-1.0
 if not b.valid():return
 var d=b.data()
 for z in d.zones:
  if not z.has("freight"):z.freight=[0,0,0]
  for i in 3:z.freight[i]=int(z.freight[i])
 if g.s.event!="急送":d.express={}
 if active():
  var h=data()
  for key in ["stage","next","lane","target","boxes","guard","bumps","saves","armor","cells","chain","best","count","coins","risk","rush"]:
   h[key]=int(h[key])
  for row in h.rows:
   for i in range(1,4):row[i]=int(row[i])
  selected=h.stage
  # Let returning drivers inspect the lanes before the next marker passes.
  h.hold=true
 else:selected=next_stage()
 if g.s.event=="回执" and d.receipt.get("kind")==7:selected=int(d.receipt.stage)

func unlocked(i):
 if not b.valid() or i not in [0,1,2]:return false
 if not b.won(b.area()) and not b.row().post:return false
 return (b.progress()+0.00001>=START[i] or b.won(b.area())) and (i==0 or records()[i-1]>0)

func next_stage():
 for i in 3:
  if records()[i]==0:return i
 return 2
func ready():
 var i=next_stage()
 return unlocked(i) and records()[i]==0
func threshold(i):return ceili(START[i]*b.need(b.area()))
func locked(i):
 if unlocked(i):return ""
 if not b.row().post and not b.won(b.area()):return "清理"+b.name_at(1)+"后开启"
 if i>0 and not records()[i-1]:return "先送达上一单"
 return "收集情报   %d / %d"%[b.signal_count(),threshold(i)]
func inspect(i):
 if i<0 or i>2:return
 selected=i
 g.focus82=-1
func select_ready():selected=next_stage()
func fee(stage):return [0.36,0.44,0.52][stage]
func travel_time(stage):return [22,29,36][stage]+b.area()*2
func choose_lane(which):
 if not active() or g.paused or controls:return
 var h=data()
 if h.hold or which<0 or which>2 or which==h.lane:return
 h.lane=which
 g.fx.sound("metal")
 g.chrome_dirty=true
func cancel():
 if not active():return
 if g.paused:g.pause_run()
 if data().hold:
  finish(false,"中途折返")
 else:
  off_at=g.menu_clock
  data().hold=true
  g.chrome_dirty=true
  g.save_game()
func launch():
 if not active():return
 if g.paused:g.pause_run()
 var h=data()
 h.hold=false
 h.go=maxf(0.8,h.go)
 off_at=-50.0
 g.mixer98.cue("diesel")
 g.chrome_dirty=true
 g.road_hits.clear()
func pulse():
 if not active():return
 var h=data()
 if h.hold:
  launch()
  return
 if g.paused or h.go>0 or h.cool>0:return
 h.cool=4.8-0.35*int(g.s.eq[2])-0.1*b.area()
 h.barrier=0.72
 g.mixer98.cue("shield")
 g.chrome_dirty=true

func key(code):
 if controls or code==KEY_F1:
  if code in [KEY_F1,KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:help()
  return
 if code==KEY_SPACE:
  if not data().hold or g.paused:g.pause_run()
 elif code==KEY_ESCAPE:cancel()
 elif code in [KEY_ENTER,KEY_KP_ENTER] and data().hold:launch()
 elif code==KEY_E:pulse()
 elif code in [KEY_UP,KEY_W]:choose_lane(data().lane-1)
 elif code in [KEY_DOWN,KEY_S]:choose_lane(data().lane+1)
 elif code==KEY_H:g.settings(1)
 g.queue_redraw()

func road(stage,area,risk):
 # Each row keeps the legacy [time, lane 0, lane 1, lane 2] format and
 # exactly one safe lane. The lane sequence is deterministic and previewable.
 var rng=RandomNumberGenerator.new()
 rng.seed=93603+area*817+stage*53+risk*109
 var rows=[]
 var t=3.1
 var last=1
 var coins=0
 var n=travel_time(stage)
 var interval=[1.62,1.17,0.91][stage]-minf(0.18,0.018*area+0.035*risk)
 for j in n:
  var lane=last
  if j==0:
   lane=0 if stage==0 else 1
  elif stage==0 and j<5:
   lane=[1,2,1,0][j-1]
  else:
   var hop=1
   if stage==2 and j%5 in [2,3]:hop=2
   elif stage==1 and j%6==3:hop=2
   elif rng.randf()<0.25:hop=2
   lane=(last+hop)%3
  var row=[t,-1,-1,-1]
  var other=[0,1,2]
  other.erase(lane)
  if j%7==4:row[lane+1]=5
  elif j%6==3:row[lane+1]=4
  elif stage>0 and j%9==5:row[lane+1]=8
  else:row[lane+1]=3
  # The first few gates teach one action at a time: reach the high blue box,
  # then face a red roadblock with a clear dodge lane and a pulse option.
  if stage==0 and j==0:
   row[1]=3  # Empty alternatives let the first missed box teach without damage.
  elif stage==0 and j==1:
   row[1]=0
   row[2]=3
   row[3]=1
  elif stage==0 and j==2:
   row[1]=2
   row[2]=1
   row[3]=3
  elif stage==0 and j==3:
   row[1]=0
   row[2]=3
   row[3]=2
  else:
   row[other[0]+1]=rng.randi_range(0,mini(2,area+stage+1))
   row[other[1]+1]=rng.randi_range(0,mini(2,area+stage+1))
  for col in range(1,4):
   if row[col]==3:coins+=1
  rows.append(row)
  var stride=interval*rng.randf_range(0.96,1.04)
  if j<4:stride=maxf(stride,1.46)
  elif stage>0 and j%8 in [3,4,5]:stride*=0.82
  elif j%8==7:stride+=0.42
  stride=maxf(stride,0.68)
  t+=stride
  last=lane
 return [rows,coins,rows.back()[0]+1.1]

func begin():
 if active() or b.blocked(7)!="":return
 var s=g.s
 if g.desk.visible:g.desk.hide()
 if g.mini:g.mode(true)
 var a=b.area()
 var risk=b.data().risk
 var chart=road(selected,a,risk)
 var cargo=chart[1]
 var need=ceili(cargo*([0.48,0.56,0.62][selected]+a*0.016+risk*0.025))
 var guard=3+int(s.k==1)+int(b.won(1))+int(s.eq[2])
 s.inv[11]=maxf(0.0,s.inv[11]-fee(selected))
 s.age=0.0
 s.enemy=0.0
 s.top_hp=0.0
 s.attack=8.0
 s.left=chart[2]
 b.data().current={}
 b.data().receipt={}
 b.data().express={"stage":selected,"risk":risk,"rows":chart[0],"next":0,"lane":1,"target":need,"boxes":0,"guard":guard,"armor":guard,"chain":0,"best":0,
 "saves":0,"cells":0,"count":cargo,"coins":0,"bumps":0,"rush":0,"boost":0.0,"drive":1.0,"go":1.55,"start":s.clock,
  "pos":1.0,"hold":true,"cool":0.0,"barrier":0.0,"duration":s.left,"speed":436+58*selected+12*a+10*risk}
 s.event="急送"
 controls=false
 b.coach.learn(b.coach.RUN)
 b.data().recovered=false
 off_at=-50.0
 last_save=0.0
 events.clear()
 g.recent_loot={}
 g.chrome_dirty=true
 g.show_time=0
 g.recoil=Vector2.ZERO
 g.aim=Vector2.ZERO
 g.freeze=0
 g.hit=0
 g.grab=0
 g.dying=0
 g.fx.clear()
 g.road_hits.clear()
 g.chrome_hits.clear()
 g.mixer98.cue("radio")
 g.save_game()
 g.queue_redraw()

func tick(dt):
 var s=g.s
 var h=data()
 if h.hold or controls or g.paused:return
 h.pos=move_toward(h.pos,float(h.lane),dt*(6.0 if s.k==2 else 5.35))
 if h.go>0.0:
  h.go=maxf(0.0,h.go-dt)
  return
 s.age+=dt
 s.clock+=dt
 s.left=maxf(h.duration-s.age,0.0)
 h.cool=maxf(0.0,h.cool-dt)
 h.barrier=maxf(0.0,h.barrier-dt)
 h.boost=maxf(0.0,h.boost-dt)
 # Accumulate the difference here so all lanes continue to meet the player
 # on the scheduled beat, even on frames immediately following a lane change.
 while h.next<h.rows.size() and h.rows[h.next][0]<=s.age:
  var row=h.rows[h.next]
  h.next+=1
  var lane=clampi(roundi(h.pos),0,2)
  var tile=row[1+lane]
  # Allow a small final correction if the tyres are already over the stripe.
  if h.pos!=float(h.lane) and absf(h.pos-h.lane)<0.58:
   lane=h.lane
   tile=row[1+lane]
  cross(tile,lane)
  if h.armor<=0:
   finish(false,"护板全部破损")
   return
 if s.left<=0.0001:
  finish(h.boxes>=h.target,"还差 %d 箱"%maxi(0,h.target-h.boxes))
 elif s.age-last_save>6.0:
  last_save=s.age
  g.save_game()

func cross(tile,lane):
 var h=data()
 if tile<0:
  h.chain=0
  return
 var caption=""
 var tone=g.JADE
 if tile<3:
  if h.barrier>0 or h.boost>0:
   h.saves+=1
   h.chain+=1
   if h.barrier>0.48:
    h.cool*=0.45
    caption="精准撞开   零件 +2"
    h.coins+=1
   else:caption="撞开   碎料 +1"
   g.mixer98.cue("snap")
   g.strike_fx(1.5)
  else:
   h.armor-=1
   h.bumps+=1
   h.chain=0
   g.hit=0.22
   g.fx.sound("metal")
   g.strike_fx(4.0,true)
   caption="护板 −1"
   tone=g.FIRE
 else:
  h.chain+=1
  if tile==3:
   h.boxes+=1
   caption="装车  %d / %d"%[h.boxes,h.target] if h.boxes<=h.target else "额外  +1"
   g.fx.sound("loot")
   if h.boxes==h.target:g.mixer98.cue("horn")
  elif tile==4:
   h.coins+=1
   h.cool=0.0
   caption="脉冲就绪"
   tone=g.BRASS
   g.mixer98.cue("stamp")
  elif tile==5:
   if h.armor<h.guard:
    h.armor+=1
    caption="护板 +1"
   else:
    h.coins+=1
    caption="零件 +2"
   g.mixer98.cue("shield")
  else:
   h.rush+=1
   caption="破障   2 秒"
   h.boost=2.0
   g.mixer98.cue("diesel")
 h.best=maxi(h.best,h.chain)
 events.append([g.s.age,lane,tile,caption,tone])
 while events.size()>5:events.pop_front()
 g.chrome_dirty=true

func stars(h):
 if h.boxes<h.target or h.armor<=0:return 0
 return 1+int(h.boxes>=ceili(h.count*0.81))+int(h.bumps==0)

func finish(success,reason=""):
 if not active():return
 var s=g.s
 var d=b.data()
 var h=data()
 var a=b.area()
 var stage=h.stage
 var crashed=not success and reason=="护板全部破损"
 if crashed:reason="撞上红色路障，护板破损"
 var score=stars(h) if success else 0
 var new=records()[stage]==0 and success
 var increase=maxi(0,score-records()[stage])
 var recap={"kind":7,"won":success,"first":false,"area":a,"risk":h.risk,"kills":0,"parry":h.saves,"time":s.age,
  "reason":"" if success else reason,"uid":0,"text":"","intel":0,"loot":"","item":"","core":0,"part":0,"percent":0,"hint":[],"escort":0,
  "stage":stage,"grade":score,"boxes":h.boxes,"count":h.count,"best":h.best,"bumps":h.bumps,"delivery":new}
 if success:
  records()[stage]=maxi(records()[stage],score)
  var intel=ceili(b.need(a)*0.036) if new else 3+stage
  var parts=4+2*a+stage*3+h.coins*2+2*score+increase*4
  var core=1+increase+int(h.risk>=2)
  var alloy=5+2*stage+score+h.saves+increase*3
  s.inv[7]+=parts
  s.inv[8]+=core
  s.core=true
  d.tokens+=alloy
  b.add_signal(intel)
  if new:
   b.post(b.journal.NAMES[a],REPLY[a][stage])
   b.rack.add([5,4,8][stage],1)
  var grade=b.rarity(s,score>=2 or h.risk>=2,mini(4,2+int(stage==2)+int(score==3 and h.risk>=2)) if new else (2 if score>=2 else 1))
  recap.item=g.award([3,2,4][stage],grade,false,true,true)
  recap.uid=s.serial
  recap.text=REPLY[a][stage]
  recap.part=parts
  recap.core=core
  recap.loot="碎料 +%d"%alloy
  if new:recap.loot+="    "+b.rack.PARTS[[5,4,8][stage]]
  recap.intel=intel
  g.mixer98.cue("horn" if new else "stamp")
 else:
  var tip="盯住蓝箱，提前换道。收满 %d 箱就能交货。"%h.target
  if crashed:tip="避开红色路障，来不及换道时在撞上前按 E。"
  elif reason=="中途折返":tip="按 Esc 可暂时停车，再按 E 继续。"
  recap.hint=["下次先保住护板。" if crashed else ("已结束本次急送。" if reason=="中途折返" else "蓝箱数量不足。"),tip,7]
  g.fx.sound("metal")
 d.receipt=recap
 d.express={}
 s.event="回执"
 s.left=0.0
 g.recent_loot={}
 g.fx.clear()
 g.drops.clear()
 g.show_time=0
 g.chrome_dirty=true
 g.road_hits.clear()
 g.chrome_hits.clear()
 g.cx=347
 g.shift=maxf(0,g.shift)
 g.speed_fx=0.0
 b.end_at=g.menu_clock
 b.receipt_delay=0.0
 result_at=g.menu_clock
 g.save_game()
 g.queue_redraw()
