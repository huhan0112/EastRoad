extends RefCounted
# Residents travel with the shelter. Production and XP advance only on the simulation clock.
const GOODS=["弩箭与子弹","口粮","备用能源","零件","核心","药品"]
const JOBS=["弹药校准","种植","油料回收","拆解","电路","医疗"]
const EACH=[12,2,1,2,1,1]
const SECONDS=[105,90,185,100,255,165]
const CLUE=["给阿遥一份食物","抵达首座服务站并补给","在频道等北向报平安","清理旧桥小学","夺回北线货场","恢复白川电站"]
const SHORT=["观星台","菜园","休息舱","锻炉","机房","诊所"]
const TALENT=["让火药别再受潮，是门手艺。","番茄多长一茬，路上就少饿一天。","沿途的废油，过滤两遍就能用。","车壳上好些零件都还能用。","给我半截铜丝，够点亮整节车厢。","带上这些药，再进雾里。"]
const EMPTY=[0,0,0,0,0,0]
var g
var chosen=0
var destination=0
var note=""
var until=0.0

func init(game):
 g=game

func fresh(legacy=false):
 return {"open":[true,true,true,true,true,true] if legacy else [false,false,false,false,false,false],
  "job":[0,1,2,3,4,5] if legacy else [-1,-1,-1,-1,-1,-1],
  "xp":EMPTY.duplicate(),"store":EMPTY.duplicate(),"work":EMPTY.duplicate(),"boost":EMPTY.duplicate(),
  "collected":0,"legacy":legacy}

func state():
 return g.s.home90.post98

func ensure(old_save):
 var h=g.s.home90
 if not h.has("post98"):h.post98=fresh(old_save)
 var a=h.post98
 for i in 6:
  a.job[i]=int(a.job[i])
  a.store[i]=int(a.store[i])
 a.collected=int(a.collected)
 reset()

func reset():
 chosen=0
 destination=0
 note=""
 until=0.0

func active(i):
 if not state().open[i]:return false
 if i==3 and g.s.crew==1:return false
 if state().legacy and ((i==0 and g.s.friend<20) or (i==2 and not g.s.radio90.met)):return false
 return true

func recruit(i):
 var a=state()
 if a.open[i]:return false
 a.open[i]=true
 a.job[i]=i
 note=g.home.NAMES[i]+" 报到　·　"+g.home.ROOMS[i]+" 已恢复"
 until=g.menu_clock+6
 g.chrome_dirty=true
 return true

func level(i):
 return 3 if state().xp[i]>=900 else (2 if state().xp[i]>=240 else 1)

func rate(person,room):
 if not active(person):return 0.0
 var train=1.0+0.15*(level(person)-1)+g.s.home90.rooms[person].bond*0.002
 return train*(1.0+0.25*g.east.forge.level(2))*(1.35 if person==room else 1.0)*(1.25 if g.east.build(2,1) else 1.0)

func team(room):
 var ids=[]
 var a=state()
 for i in 6:
  if a.job[i]==room and active(i):ids.append(i)
 return ids

func efficiency(room):
 var v=0.0
 for who in team(room):v+=rate(who,room)
 return v*(1.0+0.25*(g.s.home90.rooms[room].level-1))

func cap(room):
 return 2+g.s.home90.rooms[room].level

func count():
 var total=0
 for n in state().store:total+=n
 return total

func tick(dt):
 var h=g.s.home90
 if not h.has("post98"):return
 var a=h.post98
 for i in 6:
  if not a.open[i] or a.store[i]>=2+h.rooms[i].level:continue
  var base=0.0
  for who in 6:
   if a.job[who]!=i or not active(who):continue
   base+=rate(who,i)
   a.xp[who]=minf(900.0,a.xp[who]+dt)
  if base<=0:continue
  var extra=minf(dt,a.boost[i])
  a.boost[i]-=extra
  a.work[i]+=(dt+extra)*base*(1+0.25*(h.rooms[i].level-1))
  while a.work[i]>=SECONDS[i] and a.store[i]<cap(i):
   a.work[i]-=SECONDS[i]
   a.store[i]+=1
   g.chrome_dirty=true

func toast(text):
 note=text
 until=g.menu_clock+4
 g.banner(text)
 g.ui.queue_redraw()

func move_worker(who,room):
 var a=state()
 if not active(who) or room<0 or room>5 or not a.open[room]:return
 if a.job[who]==room:return
 var mates=[]
 for i in 6:
  if a.job[i]==room:mates.append(i)
 if mates.size()>=2:
  toast("这里已有两人，请先调出一人")
  return
 a.job[who]=room
 g.habitat.transfer(room)
 toast(g.home.NAMES[who]+" 转到"+g.home.ROOMS[room])
 g.save_game()

func accelerate(i):
 var a=state()
 if not a.open[i] or a.boost[i]>0 or g.s.inv[9]<=0 or a.store[i]>=cap(i) or team(i).is_empty():return
 g.s.inv[9]-=1
 a.boost[i]=60.0
 toast("加餐完成，接下来 60 秒产速翻倍")
 g.save_game()

func collect():
 var a=state()
 var inv=g.s.inv
 var receipt=[]
 for i in 6:
  var n=a.store[i]
  if i==2:n=mini(n,maxi(0,floori(9-g.s.journey.reserve+0.00001)))
  if n<=0:continue
  var qty=n*EACH[i]
  match i:
   0:
    inv[6]+=qty
    inv[12]+=qty
   1:inv[9]+=qty
   2:g.s.journey.reserve=minf(9,g.s.journey.reserve+qty)
   3:inv[7]+=qty
   4:
    inv[8]+=qty
    g.s.core=true
   5:inv[10]+=qty
  g.habitat.gather(i,qty)
  a.store[i]-=n
  a.collected+=n
  receipt.append(("双弹" if i==0 else GOODS[i])+" +%d"%qty)
 if receipt.is_empty():
  toast("储备空间不足，未取走的能源留在仓内" if count() else "暂无可领取的产物")
  return
 var msg="  ".join(receipt)
 g.cell_signature=[]
 g.fx.sound("loot")
 g.chrome_dirty=true
 g.save_game()
 toast(msg)
 g.say(msg)

func open_roster(i=-1):
 if i<0 or not state().open[i]:
  i=state().open.find(true)
 chosen=maxi(i,0)
 destination=chosen
 g.home.mode92=5
 g.focus82=-1
 g.desk_hits.clear()

func choose(i):
 chosen=i
 destination=state().job[i]
 g.focus82=-1

func show_target(i):
 destination=i
 g.focus82=-1

func progress(i):
 var a=state()
 if a.store[i]>=cap(i):return "已满"
 var mult=efficiency(i)
 if mult==0:return "缺人"
 var remain=(SECONDS[i]-a.work[i])/mult
 remain-=minf(a.boost[i],remain*0.5)
 return "%d:%02d"%[int(ceil(remain)/60),ceili(remain)%60]

func draw_roster():
 var a=state()
 var home=g.home
 var u=g.ui
 g.box(u,0,62,960,537,Color("15151d"))
 g.slab(Rect2(26,79,114,34),home.back,"家园",false,true,"left")
 g.ui_type(160,104,"居民排班",20,g.IVORY,true)
 g.ui_type(300,103,"每舱最多两人　·　专长匹配 +35%　·　离线同步生产",14,g.ASH)
 g.slab(Rect2(736,78,196,38),collect,"领取库存  × %d"%count(),count()>0,count()>0)
 for i in 6:
  var y=131+i*65
  var r=Rect2(24,y,293,60)
  var on=chosen==i
  var found=a.open[i]
  g.box(u,24,y,293,60,Color("393139") if on else Color("1e1f28"))
  if on:g.box(u,24,y,3,60,g.BRASS)
  if found:
   g.habitat.portrait(u,i,Rect2(32,y+4,51,52))
   g.ui_type(90,y+24,home.NAMES[i]+"   Lv.%d"%level(i),16,g.IVORY,true)
   g.ui_type(90,y+46,JOBS[i]+"  /  "+(SHORT[a.job[i]] if active(i) else "未在舱内"),14,g.ASH)
   if g.hot(r) or on:g.skin.icon("right",292,y+29,18,g.BRASS)
   g.bind_hit(r,choose.bind(i))
  else:
   g.ui_type(42,y+24,home.NAMES[i],15,g.ASH,true)
   g.ui_type(42,y+45,CLUE[i],14,Color("a3999a"))
 g.east.view.backdrop(u,4,Rect2(336,130,596,139))
 g.skin.mist(Rect2(336,130,596,139),Color("110e17fa"),Color("110e1733"),true)
 if not a.open[chosen]:
  g.ui_type(364,188,"车里还只有你。",21,g.IVORY,true)
  g.ui_type(364,225,"去第一座服务站，接小林一起上路。",16,g.ASH)
  g.slab(Rect2(354,316,150,40),g.desk.hide,"返回公路",true)
  return
 var rank=level(chosen)
 var xp="已精通" if rank==3 else "工时 %d / %d 秒"%[int(a.xp[chosen]),240 if rank==1 else 900]
 g.ui_type(356,165,home.NAMES[chosen]+"    /    "+JOBS[chosen],20,g.BRASS,true)
 g.ui_type(356,199,TALENT[chosen],16,g.IVORY)
 g.ui_type(356,241,"Lv.%d    %s    ·    亲密 %d"%( [rank,xp,g.s.home90.rooms[chosen].bond]),14,g.IVORY)
 g.habitat.worker(chosen,Vector2(837,260),110,g.t,active(chosen))
 for i in 6:
  var x=336+i%2*303
  var y=281+int(i/2)*73
  var r=Rect2(x,y,293,67)
  var on=destination==i
  var open=a.open[i]
  g.box(u,x,y,293,67,Color("38312d") if on else Color("24242c"))
  if on or g.hot(r):g.skin.edge(r,g.BRASS)
  g.ui_type(x+13,y+25,SHORT[i]+"   "+(GOODS[i] if open else "待恢复"),15,g.IVORY if open else g.ASH,true)
  if open:
   var members=team(i)
   var names=[]
   for j in members:names.append(home.NAMES[j])
   g.ui_type(x+279,y+25,"%d / %d"%( [a.store[i],cap(i)]),14,g.BRASS,false,1)
   g.ui_type(x+13,y+50,("、".join(names) if names.size() else "空岗")+"   "+progress(i),14,g.ASH)
   g.ui_type(x+279,y+50,"%d%%"%roundi(100*efficiency(i)*(2 if a.boost[i]>0 else 1)),14,g.JADE,false,1)
   g.box(u,x,y+64,293*minf(1,a.work[i]/SECONDS[i]),3,g.JADE)
   g.bind_hit(r,show_target.bind(i))
  else:g.ui_type(x+13,y+50,CLUE[i],14,g.ASH)
 var here=a.job[chosen]==destination
 var can=active(chosen) and not here and a.job.count(destination)<2
 var action="已在此工作" if here else ("调到"+SHORT[destination] if can else "岗位已满")
 if not active(chosen):action="暂未到岗"
 g.slab(Rect2(336,510,170,40),move_worker.bind(chosen,destination),action,can,can)
 var feed=a.boost[destination]
 g.slab(Rect2(516,510,202,40),accelerate.bind(destination),"加餐中 %d 秒"%ceili(feed) if feed>0 else "加餐  ·  食物 −1",false,feed<=0 and g.s.inv[9]>0 and a.store[destination]<cap(destination) and not team(destination).is_empty(),"",15,"消耗 1 份食物，该舱生产 60 秒双倍")
 g.ui_type(930,535,"每批 "+GOODS[destination]+" ×%d"%EACH[destination],14,g.ASH,false,1)
 g.ui_type(30,581,note if g.menu_clock<until else "选左边的居民，再点右边的舱室。扩建提高产速和容量，工作与交谈提升效率。",14,g.BRASS if g.menu_clock<until else g.ASH)
