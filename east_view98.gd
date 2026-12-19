extends RefCounted
const PAPER=Color("fff2d7")
const AMBER=Color("ffcb81")
const DIM=Color("c9bdaf")
const NIGHT=Color("12121dea")
const SKY=Color("87dfdc")
const RULE=Color("69504e")
const AREAS=["dawn","school","rail","plant","haven","signal","river","hunt"]
var g
var e
var scene=[]
var kings=[]
var lit_at=-10.0

func init(game,expedition):
 g=game
 e=expedition
 for name in AREAS:scene.append(g.view82.load_art("series/east98/"+name))
 for name in ["bell","tusk","surge"]:kings.append(g.view82.load_art("series/east98/"+name))

func backdrop(node,i,r,focus=0.5):
 var tex=scene[i]
 var size=tex.get_size()
 var w=minf(size.x,size.y*r.size.aspect())
 var h=w/r.size.aspect()
 var src=Rect2((size.x-w)*0.5,(size.y-h)*focus,w,h)
 node.draw_texture_rect_region(tex,r,src)

func text(x,y,t,sz=16,c=PAPER,align=0.0,bold=true):
 g.label82(x,y,t,sz,c,align,bold)

func map_text(x,y,t,size=15,c=PAPER,b=true,align=0.0):
 g.ui_type(x,y,t,size,c,b,align)

func road_map():
 var s=g.s
 var d=e.data()
 var u=g.ui
 var i=e.selected
 g.box(u,0,62,960,537,Color("13141d"))
 var count=0
 for n in d.clears:
  if n>0:count+=1
 map_text(30,101,"东岸信标",24)
 map_text(156,99,"部件  %d / 3"%count,15,AMBER)
 map_text(930,99,"能源 %.2f    /    弩箭 %d    /    子弹 %s"%[s.inv[11],s.inv[12],"∞" if g.unique_effect(1) else str(s.inv[6])],15,DIM,false,1)
 for j in 3:
  var y=126+120*j
  var r=Rect2(28,y,293,108)
  var on=j==i
  var ready=e.unlocked(j)
  backdrop(u,1+j,r)
  g.skin.mist(r,Color("0c101efa"),Color("18121f38"),true)
  g.skin.mist(r,Color("0e102000"),Color("0c0b13bd"))
  if not ready:g.box(u,28,y,293,108,Color("1314216f"))
  var c=SKY if d.clears[j] else (AMBER if ready else DIM)
  if on or g.hot(r):g.skin.edge(r.grow(1),AMBER if on else DIM)
  g.box(u,28,y,4,108,c if on else RULE)
  map_text(47,y+26,"0%d   /   %s"%[j+1,e.SIGNAL[j]],13,c)
  map_text(46,y+58,e.PLACES[j],21,PAPER if ready else DIM)
  map_text(47,y+89,"已清理 %d 次"%d.clears[j] if d.clears[j] else ("开放挑战" if ready else e.required(j)),14,c)
  g.bind_hit(r,e.select.bind(j))
 if d.clears[0]:g.slab(Rect2(28,494,293,48),e.forge.enter,"守卫工坊",e.forge.available(),true,"",15)
 else:g.slab(Rect2(28,494,293,48),g.go90.bind(7),"查看家园生产    F",false,true,"",15)
 var r=Rect2(345,126,587,221)
 backdrop(u,i+1,r,0.56)
 g.skin.mist(r,Color("10131c00"),Color("0d0d19f9"))
 g.skin.mist(Rect2(345,126,303,221),Color("10111bcc"),Color("10111b00"),true)
 draw_king(u,i,Vector2(788,332),0,0.89)
 map_text(365,163,"守卫    /    "+e.BOSS[i],15,AMBER)
 map_text(365,191,e.ADVICE[i],14,PAPER,false)
 map_text(363,283,e.PLACES[i],29)
 map_text(365,319,"第 %d 波迎战守卫    ·    限时 %d 秒"%[i+2,e.LIMIT[i]+(18 if e.hard else 0)],15)
 map_text(349,379,e.OPENING[i] if d.clears[i]==0 else e.OUTRO[i],16,PAPER,false)
 map_text(349,411,e.HELPS[i] if not d.clears[i] else "最快 %.1f 秒    /    深雾胜场 %d"%[d.best[i],d.stars[i]],14,SKY)
 var amt=e.REWARD[i]*(2 if e.hard else 1)
 var guaranteed="机枪" if i==0 and not d.clears[0] else ("史诗以上装备" if e.hard else "稀有以上装备")
 map_text(349,442,"零件 ×%d    核心 ×%d    食物 ×2    %s"%[amt,1+i+int(e.hard),guaranteed],15,AMBER)
 var reason=e.blocked(i,e.hard)
 var price=e.fee(i,e.hard)
 var no_weapon=reason=="需武器和弹药"
 var desc="正在入口，免能源" if price==0 else "消耗 %.1f 能源"%price
 map_text(349,471,desc+"    ·    雾速 %.2f km/min    ·    里程暂停"%e.wave_fog(i,e.hard),14,DIM,false)
 g.slab(Rect2(346,494,205,48),e.toggle,"深雾挑战" if e.hard else ("普通挑战" if d.clears[i] else "通关后开启深雾"),false,d.clears[i]>0,"swap" if d.clears[i] else "",15,"深雾中守卫更强，零件翻倍，必得史诗以上装备")
 if no_weapon:
  var caption="去背包整备"
  if s.inv[0] and s.inv[12]:caption="装上尾弩"
  elif s.inv[1] and s.inv[6]:caption="装上机枪"
  elif s.inv[0] and s.inv[7]:caption="补弩箭 12 支  ·  零件 −1"
  g.slab(Rect2(565,494,367,48),e.prepare_bow,caption,true)
 elif e.REGION[i]!=g.book.area():
  g.slab(Rect2(565,494,367,48),visit.bind(e.REGION[i]),"查看  "+g.book.REGIONS[e.REGION[i]],true,true,"map",17)
 else:g.slab(Rect2(565,494,367,48),e.enter.bind(i,e.hard),"出发   /   "+e.PLACES[i] if reason=="" else reason,true,reason=="","",17)
 if count<3:map_text(29,578,"找齐三件部件，给东岸发出信号。",14,DIM,false)

func visit(area):
 g.book.open_map()
 g.book.set_world(true)
 g.book.inspect(area)

func draw_king(node,id,pos,frame,scale_factor=1.0,light=0.0,opacity=1.0):
 var size=Vector2(288,204)*scale_factor
 var dest=Rect2((pos-Vector2(144,198)*scale_factor).round(),size)
 var area=Rect2(frame%3*288,int(frame/3)*204,288,204)
 node.draw_texture_rect_region(kings[id],dest,area,Color(1+light,1+light,1+light,opacity))

func enemy(pos,state,phase):
 var i=e.dead_boss if state=="dead" else e.data().active
 var frame=0
 match state:
  "run":
   var step=phase if g.s.age<0.9 else fposmod(g.t*1.46,1.0)
   frame=0 if g.reduced or step<0.59 else 1
   if not g.reduced:pos.y-=roundf((3.5 if i==1 else 5.5)*pow(sin(step*PI),2))
  "windup":frame=2
  "strike":frame=3
  "hurt":frame=4
  "dead":frame=5
 var alpha=1.0-smoothstep(0.58,0.99,phase) if state=="dead" and not g.reduced else 1.0
 var glow=0.58*clampf(g.beast_flash/0.10,0,1) if not g.reduced else 0.0
 draw_king(g,i,pos,frame,0.92 if i==0 else 1.0,glow,alpha)
 if g.reduced or state=="dead":return
 if i==1 and state in ["windup","run"]:
  var light=pos+Vector2(-34,-128) if state=="windup" else pos+Vector2(-35,-141)
  g.dash.light(light.x,light.y,43,39,Color("ff3e19"),0.41+0.33*sin(g.t*11))
 if i==2:
  var c=pos+Vector2(19,-91) if state!="windup" else pos+Vector2(7,-64)
  g.dash.light(c.x,c.y,92,88,Color("5cf3ff"),0.12+0.07*sin(g.t*6.5))

func battle():
 var dark=Color("100e1af4")
 var s=g.s
 var d=e.data()
 if e.live():
  var i=d.active
  var name=e.BOSS[i] if e.boss() else "巡游雾犬"
  g.dash.corner(Rect2(0,49,409,117),dark)
  text(26,77,e.PLACES[i]+("  ·  深雾" if d.hard else "")+"     %d / %d"%[d.wave+1,e.waves()],15,AMBER)
  text(26,109,name,21)
  text(257,108,"%d / %d"%[maxi(0,ceili(s.enemy)),ceili(s.top_hp)],15,PAPER,1)
  g.box(g,27,122,230,5,Color("1e1921"))
  var health=clampf(s.enemy/s.top_hp,0.0,1.0)
  if not g.reduced:g.box(g,27,122,230*maxf(health,g.motion.health),5,PAPER)
  g.box(g,27,122,230*health,5,Color("fa7759") if not e.armored() else AMBER)
  for j in range(1,4):g.box(g,27+roundf(230*j/4.0),122,1,5,Color("21182a82"))
  if g.mini:text(1176,88,"%d 秒"%ceili(s.left),22,g.FIRE if s.left<10 else PAPER,1)
 if g.mini:return
 var active=s.attack<=1.05 and s.attack>0 and d.cool<=0
 var precise=active and s.attack<=0.38
 var cd=d.cool>0
 var label="反制   E" if active else ("充能 %.1f 秒"%d.cool if cd else "脉冲   E")
 var tip="敌人扑击前按 E"
 var front=s.event=="野猪"
 if front:tip="冲撞前按 E"
 if e.boss():
  label=["打断撕咬   E","击破重甲   E","反射落雷   E"][d.active] if active else label
  tip=["撕咬命中会回血","冲撞前反制可破甲","落雷会干扰射击"][d.active]
  if d.active==1 and not e.armored():tip="破甲剩余 %.1f 秒"%maxf(0,d.break_until-s.clock)
 if active:tip="增伤  ·  装填  ·  蓄电" if precise else "打断攻击    护盾 +5"
 var x=974
 var y=94
 var area=Rect2(x,y,198,44)
 var hot=area.has_point(g.cockpit.cursor())
 var c=(AMBER if precise else SKY) if active else (DIM if cd else AMBER)
 g.dash.corner(Rect2(884,49,316,123),dark,true)
 if e.live():
  var tm=maxi(0,ceili(s.left))
  g.dash.icon("clock",898,78,19,DIM)
  text(915,84,"%d"%tm,16,g.FIRE if tm<10 else PAPER)
 if active and not g.reduced:g.dash.light(x+98,y+21,280,108,SKY,0.44+0.13*sin(15*g.t))
 if active or hot or e.boss():text(x+99,81,tip,14,c,0.5)
 if active:
  g.cockpit.plate(g,area,"throttle" if precise else "ready",Color(1.18,1.21,1.16) if hot else Color.WHITE)
  text(x+80,y+28,"精准反制" if precise else label.trim_suffix("   E"),17,Color("102a28"),0.5)
  g.cockpit.keycap(g,Vector2(x+167,y+22),"E")
 else:g.cockpit.action(g,area,label,false,not cd,"",16,hot)
 var f=clampf(1.0-(s.attack-1.05)/2.85,0,1)
 if active:
  f=clampf(1.0-s.attack/1.05,0,1)
  g.box(g,x+6,y+47,186,6,Color("1e2d34"))
  g.box(g,x+125,y+47,67,6,Color("745133"))
  g.box(g,x+124,y+46,2,8,PAPER)
 elif cd:f=clampf(1.0-d.cool/maxf(g.motion.cooldown,0.01),0,1)
 g.box(g,x+6,y+47,186*f,6 if active else 3,c)
 if not cd and not g.paused:g.road_hits.push_front([area,e.counter])
 if e.pulse_time>g.t and not g.reduced and g.t-g.motion.parry_at>0.40:
  var p=1.0-(e.pulse_time-g.t)/0.32
  g.draw_arc(Vector2(g.cx,318),46+145*p,PI,TAU,42,Color(e.pulse_color,1-p),3,true)

func report():
 var a=e.data().report
 var i=int(a.id)
 var c=SKY if a.first else AMBER
 g.dash.mist(Rect2(367,49,833,364),Color("0f101e00"),Color("100f19dc"),true)
 g.cockpit.panel(g,Rect2(595,71,581,323))
 g.box(g,614,71,122,3,c)
 if a.saved:
  var who=e.RESIDENT[i]
  var tex=g.home.people[g.home.ACTORS[who]]
  g.shadow(g,Vector2(220,380),43,6)
  g.stamp83(g,tex,156,215,128,164)
 text(620,108,e.PLACES[i]+"   /   "+("首次清理" if a.first else ("深雾清理" if a.elite else "清理完成")),18,c)
 text(1147,108,"%.1f 秒   ·   反制 %d 次"%[a.time,a.parry],15,DIM,1)
 if a.first:
  text(620,145,"取得"+e.SIGNAL[i]+"，"+g.home.NAMES[e.RESIDENT[i]]+"已上车",23)
  g.book.view.road_text(621,179,e.OUTRO[i],525,15,PAPER)
 else:
  text(621,147,"深雾战利品" if a.elite else "据点已肃清",22)
  text(621,180,"可在守卫工坊精制"+e.forge.NAMES[i] if a.elite else "深雾难度保底史诗装备",15,DIM)
 var loot=g.gear_idx.get(int(a.get("uid",0)),{})
 if not loot.is_empty():g.book.spoils.footer_item(loot)
 else:text(622,250,"装备已处理",17,DIM)
 text(621,312,"零件 +%d     核心 +%d     食物 +2"%[a.parts,a.cores]+("     子弹 +36" if a.bullets else ""),15,AMBER)
 if a.first:text(1147,312,g.home.ROOMS[e.RESIDENT[i]]+"开工",15,SKY,1)
 g.road_btn(619,331,151,43,"守卫工坊",e.report_forge,"forge",false,true,15)
 g.road_btn(782,331,153,43,"查看家园",e.leave_report.bind(7),"",false,true,15)
 g.road_btn(947,331,200,43,"继续向东   E",e.leave_report.bind(-1),"right",true,true,15)

func fork_view():
 g.cockpit.panel(g,Rect2(618,83,557,288))
 text(644,125,"废城岔路",25)
 text(1148,124,"下一段  /  选择两处路标",14,DIM,1)
 var labels=["沿河搜集   1","追踪兽群   2"]
 for i in 2:
  var x=644+255*i
  backdrop(g,6+i,Rect2(x,147,244,128))
  g.dash.mist(Rect2(x,147,244,128),Color("0e0c1500"),Color("0e0b14fc"))
  text(x+13,229,"补给箱   →   服务站" if i==0 else "强化雾犬   →   金箱",17)
  text(x+13,257,"免费补给和修车" if i==0 else "击杀额外获得 5 零件",14,SKY if i==0 else AMBER)
  g.road_btn(x,291,244,51,labels[i],e.fork.bind(i==1),"",i==0)

func plans():
 var s=g.s
 var idx=e.AT.find(s.lv+1)
 if idx<0:return
 var ui=g.cockpit
 g.dash.mist(Rect2(505,49,695,364),Color("0a091200"),Color("0a0912ad"),true)
 ui.panel(g,Rect2(596,63,585,334))
 g.dash.mist(Rect2(598,67,580,154),Color("8a552932"),Color("2a253300"))
 g.box(g,617,63,102,3,AMBER)
 text(622,101,"底盘改装    Lv.%d"%[s.lv+1],17,AMBER)
 text(621,141,g.NAMES[s.k*10+s.lv],24)
 text(622,174,g.slot_info(s.k,s.lv+1),15,SKY)
 ui.icon(g,"parts",Vector2(636,203),31)
 text(658,209,"−%d"%g.COST[s.lv-1],16,DIM)
 ui.icon(g,"core",Vector2(725,203),31)
 text(748,209,"−%d"%g.book.CORE_COST[s.lv-1],16,DIM)
 g.dash.light(991,155,309,150,AMBER,0.20)
 g.shadow(g,Vector2(998,205),137,7)
 g.car_image95(g,s.k,s.lv,839,81,312,127)
 var labels=[["伤害 +18%","能耗 −15%"],["公路胜利  零件 +2","最大耐久 +25"],["反制伤害 +35","生产速度 +25%"]]
 for j in 2:
  var x=614+275*j
  var r=Rect2(x,228,271,103)
  var hot=r.has_point(ui.cursor())
  var color=AMBER if j==0 else SKY
  var tone=Color(1.22,1.16,1.13) if hot else Color("f8eeee")
  var area=Rect2(r.position+Vector2(0,-2 if hot and not g.reduced else 0),r.size)
  ui.plate(g,area,"brass",tone)
  if hot:g.dash.edge(area.grow(-6),color)
  var q=area.get_center().round()
  g.dash.light(x+55,q.y,81,71,color,0.5 if hot else 0.18)
  ui.cut(g,"tuning",2*idx+j,Vector2(x+55,q.y),67 if hot else 61)
  text(x+92,q.y-6,e.PATHS[idx][j],19,color)
  text(x+92,q.y+23,labels[idx][j],15,PAPER,0,false)
  ui.keycap(g,Vector2(x+217,q.y-13),str(j+1),hot)
  g.road_hits.push_front([r,e.fit.bind(j)])
 text(626,367,"选一件安装，随车保留",15,DIM,0,false)
 ui.road_link(Rect2(999,341,162,39),"稍后改装   Esc",e.cancel_fit,"right",PAPER,14)

func finale():
 backdrop(g,5,Rect2(0,49,1200,364),0.40)
 # Carry the radio response down the road. Skip the delay in soft-motion mode.
 var secs=8.0 if g.reduced else maxf(0.0,g.menu_clock-lit_at)
 var glow=0.7 if g.reduced else (0.6+0.21*cos(g.t*3.2))
 for j in 3:
  var phase=clampf((secs-0.48*j)*0.48,0.0,1.0)
  if phase>0 and phase<1:
   g.draw_arc(Vector2(127,91),16+phase*186,0.0,PI*0.78,44,Color(AMBER,(1.0-phase)*0.68),2,true)
 g.dash.light(127,91,64,64,AMBER,glow)
 var points=[Vector2(507,301),Vector2(473,313),Vector2(430,322),Vector2(367,330),Vector2(269,342),Vector2(164,355),Vector2(58,375)]
 for j in points.size():
  var light=points[j]
  var a=clampf(secs*1.8-1.5-j*0.62,0.0,1.0)
  if a>0:
   g.dash.light(light.x,light.y,47,23,AMBER,a*0.6)
   g.dash.star(light.x,light.y,4.0+a,Color(PAPER,a))
   g.box(g,light.x-5,light.y,3,2,Color(PAPER,a))
   g.box(g,light.x+4,light.y,3,2,Color(PAPER,a))
 g.dash.mist(Rect2(338,49,862,364),Color("17142000"),Color("10101cfa"),true)
 g.dash.mist(Rect2(565,49,635,364),Color("11111c72"),Color("0d0d18d9"))
 g.dash.mist(Rect2(0,275,1200,138),Color("130e1b00"),Color("0e0c18b9"))
 text(622,110,"天线    /    发报机    /    电源     ·     3 / 3",16,AMBER)
 text(619,168,"东岸，收到。",42)
 text(623,214,"苏医生按下开关。五秒以后，收音机里传来回应。",17,PAPER,0,false)
 text(623,250,"“看见灯了。我们这就往你们那儿开。”",19,SKY)
 text(624,303,"诊所恢复供电。大坝那头，还有一只鹿。",15,DIM)
 g.road_btn(621,334,226,47,"查看战利品    E",e.close_finale,"right",true,true,17)
