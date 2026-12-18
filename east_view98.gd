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

func intro():
 var k=maxi(g.start_index,0)
 var now=0.0 if g.reduced else g.menu_clock
 var ui=g.dash
 backdrop(g,0,Rect2(0,0,1200,450),0.56)
 g.motion.title_sky(now)
 ui.mist(Rect2(0,0,830,450),Color("0c101cfb"),Color("0e0f1b00"),true)
 ui.mist(Rect2(0,291,1200,159),Color("12102000"),Color("090914ed"))
 for j in 20:
  var u=fposmod(now*0.062+j*0.293,1.0)
  g.box(g,545+fposmod(137*j+now*5,642),341-u*197,2,2,Color(AMBER,0.55*sin(u*PI)))
 g.box(g,52,33,44,2,AMBER)
 text(108,39,"E A S T   R O A D     /     0.9.9"+("    独立试玩" if g.profiles.trial else ""),13,AMBER)
 text(46,109,"雾线以东",56,PAPER)
 text(52,151,"“能听见吗？桥断了，学校的钟还在响。”",18,PAPER,0,false)
 text(52,182,"去旧桥小学找老葛，重启东岸的信标。",16,DIM,0,false)
 var tex=g.vehicle95(k,0)
 var size=tex.get_size()
 size=(size*minf(395.0/size.x,197.0/size.y)).round()
 var x=862
 var pos=Vector2(x-size.x/2,398-size.y)
 g.shadow(g,Vector2(x,396),size.x*0.54,11)
 g.motion.title_car(k,tex,Rect2(pos,size),now)
 for j in 3:
  var a=53+157*j
  var r=Rect2(a,219,144,53)
  var on=j==k
  var hot=r.has_point(g.get_local_mouse_position()) and not g.testing()
  var c=g.PAINT[j]
  g.box(g,a,219,144,53,Color("332b30df") if on or hot else Color("100f1ace"))
  g.box(g,a,270,144,2,c if on else RULE)
  ui.icon(["target","shield","speed"][j],a+26,246,20,c if on else DIM)
  text(a+48,252,["进攻型","生存型","速度型"][j],17,PAPER if on else DIM)
  g.road_hits.append([r,e.turn.bind(j)])
 text(52,308,g.NAMES[k*10],23,PAPER)
 text(52,336,["武器伤害 +30%","高耐久，自带减伤","速度快，能耗低"][k]+"     /     Lv.4  改成"+g.NAMES[k*10+3],15,g.PAINT[k])
 g.road_btn(52,366,212,50,"向东出发    ↵",e.begin_trip,"right",true,true,19)
 g.road_btn(279,366,154,50,"驾驶员与档案",g.profiles.open)
 g.road_btn(446,366,121,50,"试车场",g.preview.bind(k,0))
 if g.mini:g.road_btn(1028,15,149,35,"恢复大窗",g.mode)
 if not g.old_save.is_empty():g.road_btn(947,396,228,38,"载入旧版旅程",g.load_old)
 elif not g.mini:g.road_btn(1067,383,113,34,"开声音 M" if g.music_off else "静音  M",g.settings.bind(0),"",false,true,14)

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
 map_text(349,442,"零件 ×%d    核心 ×%d    食物 ×2    %s"%[amt,2+i+int(e.hard),guaranteed],15,AMBER)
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
 else:g.slab(Rect2(565,494,367,48),e.enter.bind(i,e.hard),"出发   /   "+e.PLACES[i] if reason=="" else reason,true,reason=="","",17)
 map_text(29,578,"东岸已通电。挑战深雾，带回更好的装备。" if count==3 else "找齐天线、发报机和电源，给东岸发出信号。每座据点都可反复挑战。",14,DIM,false)

func next_title():
 var s=g.s
 var d=e.data()
 if s.event=="箱" and s.n==1:return ["装上尾弩","在右侧拾取，或按 E"]
 if s.n==0:return ["捡回尾弩","第一只补给箱"]
 if not e.armed():
  if s.inv[0] or s.inv[1]:return ["装好武器，备足弹药","点击准备武器"]
  return ["寻找武器","服务站会提供尾弩"]
 if s.n==1:return ["击退第一只雾犬","尾弩自动射击"]
 if d.branch>0:return [d.route,"前方："+str(s.route.queue[0])]
 if not d.intel and s.n<=2:return ["接小林上车","在服务站领取补给"]
 if d.clears[2]>0:
  for k in 3:
   if d.stars[k]==0:return ["挑战深雾","在路线选择"+e.PLACES[k]]
  if d.rigs.min()<2:return ["精制车载设备","在家园打开守卫工坊"]
  return ["东岸信标已点亮","深雾清剿 %d 次"%d.stars.reduce(func(a,b):return a+b,0)]
 var i=e.target()
 if s.lv<e.LEVEL[i]:return ["改装至 Lv.%d"%e.LEVEL[i],"解锁"+e.PLACES[i]]
 if not e.unlocked(i):return [e.PLACES[i],"再行驶 %.2f km"%maxf(0,e.MILES[i]-s.d)]
 if i==0 and s.n==3 and e.first_east():return ["旧桥小学","解救修车师傅老葛"]
 return ["清理"+e.PLACES[i],"点此进入据点"]

func objective():
 var s=g.s
 var d=e.data()
 if g.mini or g.combat() or g.choice() or s.event=="箱":return
 if g.menu_clock<e.reveal_until and s.event=="":
  var f=clampf((e.reveal_until-g.menu_clock)*3,0,1)
  g.dash.mist(Rect2(16,65,389,92),Color("12101df5",f),Color("100e1b00"),true)
  text(34,94,"改装完成  /  Lv.%d"%s.lv,15,AMBER)
  text(34,127,g.NAMES[s.k*10+g.stage()],22)
  text(34,151,g.slot_info(s.k,s.lv),14,SKY)
  return
 var next=next_title()
 var need=s.lv<10 and not e.ready_upgrade()
 var area=Rect2(20,64,300,94 if need else 68)
 var on=area.has_point(g.get_local_mouse_position()) and not g.testing()
 var shade=Color("11111dfb" if on else "11111deb")
 g.dash.corner(Rect2(0,49,412,139 if need else 108),shade)
 g.box(g,20,73,2,80 if need else 49,AMBER)
 text(36,91,next[0],18)
 text(36,118,next[1],14,DIM,0,false)
 text(237,91,"工坊  T" if d.stars.min()>0 and d.rigs.min()<2 else "路线  R",14,AMBER)
 var direct=not e.armed() and (s.inv[0] or s.inv[1]) and s.event in ["","入口"]
 if d.clears[2]>0 and d.stars.min()>0 and d.rigs.min()<2:
  g.road_hits.push_front([area,e.forge.enter])
 else:g.road_hits.push_front([area,e.prepare_bow if direct else e.map])
 if s.event!="":return
 if e.ready_upgrade():
  g.road_btn(20,144,294,39,"升级 Lv.%d   ·   %d 零件 / 1 核心   U"%[s.lv+1,g.COST[s.lv-1]],e.level_up,"up",true,true,15)
 elif s.lv<10:
  text(36,147,"零件 %d/%d     核心 %d/1"%[s.inv[7],g.COST[s.lv-1],s.inv[8]],14,PAPER)
 if s.radio90.phase==1 and not d.flashed and not g.profiles.ready_count():
  g.road_btn(932,62,250,36,"一路向北    /    闪灯回应",e.flash_lamps,"radio",false)
 if s.n<=4 and e.first_east() and s.journey.wait<=0:
  var n=s.route.queue[0]
  var km=maxf(0,s.route.next-s.d)
  var tag={"箱":"补给箱","站":"服务站","雾犬":"雾犬","入口":"旧桥小学","阿遥":"车友"}.get(n,n)
  g.dash.mist(Rect2(893,347,307,66),Color("100e1b00"),Color("11111df1"),true)
  text(1169,385,"%s   %.0f m   →"%[tag,km*1000],16,PAPER,1)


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
 var s=g.s
 var d=e.data()
 if e.live():
  var i=d.active
  var name=e.BOSS[i] if e.boss() else "巡游雾犬"
  var dark=Color("100e1af4")
  g.dash.corner(Rect2(0,49,409,117),dark)
  text(26,77,e.PLACES[i]+("  ·  深雾" if d.hard else "")+"     %d / %d"%[d.wave+1,e.waves()],15,AMBER)
  text(26,109,name,21)
  text(257,108,"%d / %d"%[maxi(0,ceili(s.enemy)),ceili(s.top_hp)],15,PAPER,1)
  g.box(g,27,122,230,5,Color("1e1921"))
  var health=clampf(s.enemy/s.top_hp,0.0,1.0)
  if not g.reduced:g.box(g,27,122,230*maxf(health,g.motion.health),5,PAPER)
  g.box(g,27,122,230*health,5,Color("fa7759") if not e.armored() else AMBER)
  for j in range(1,4):g.box(g,27+roundf(230*j/4.0),122,1,5,Color("21182a82"))
  g.dash.corner(Rect2(964,49,236,76),dark,true)
  g.dash.icon("clock",1081,80,18,DIM)
  text(1176,88,"%d 秒"%ceili(s.left),22,g.FIRE if s.left<10 else PAPER,1)
 if g.mini:return
 var active=s.attack<=1.05 and s.attack>0 and d.cool<=0
 var cd=d.cool>0
 var label="反制   E" if active else ("充能 %.1f 秒"%d.cool if cd else "脉冲   E")
 var tip="敌人扑击前按 E"
 var front=s.event=="野猪"
 if front:tip="冲撞前按 E"
 if e.boss():
  label=["打断撕咬   E","击破重甲   E","反射落雷   E"][d.active] if active else label
  tip=["撕咬命中会回血","冲撞前反制可破甲","落雷会干扰射击"][d.active]
  if d.active==1 and not e.armored():tip="破甲剩余 %.1f 秒"%maxf(0,d.break_until-s.clock)
 if active:tip="反制成功可恢复 5 护盾"
 var x=992
 var y=79 if front else 318
 var area=Rect2(x,y+17,184,45)
 var hot=area.has_point(g.get_local_mouse_position()) and not g.testing()
 var c=SKY if active else (DIM if cd else AMBER)
 g.dash.mist(Rect2(x-61,y-26,269,106),Color("11101c00"),Color("100f1dfa"),true)
 if active and not g.reduced:g.dash.light(x+92,y+38,289,112,SKY,0.44+0.13*sin(15*g.t))
 text(x+92,y,tip,14,c,0.5)
 var fill=SKY if active else (Color("191721f1") if not hot or cd else Color("352a2a"))
 g.dash.pad(area,fill,c if not cd else RULE,5)
 text(x+92,y+46,label,17,g.COAL if active else (DIM if cd else PAPER),0.5)
 var f=clampf(1.0-(s.attack-1.05)/2.85,0,1)
 if active:f=clampf(s.attack/1.05,0,1)
 elif cd:f=clampf(1.0-d.cool/g.motion.cooldown,0,1)
 g.box(g,x+3,y+58,178*f,2,Color("21545a") if active else c)
 if not cd and not g.paused:g.road_hits.push_front([area,e.counter])
 if e.pulse_time>g.t and not g.reduced and g.t-g.motion.parry_at>0.40:
  var p=1.0-(e.pulse_time-g.t)/0.32
  g.draw_arc(Vector2(g.cx,318),46+145*p,PI,TAU,42,Color(e.pulse_color,1-p),3,true)

func report():
 var a=e.data().report
 var i=int(a.id)
 var c=SKY if a.first else AMBER
 g.box(g,0,49,1200,364,Color("09091572"))
 g.dash.pad(Rect2(640,66,540,329),Color("12111cf9"),RULE,9)
 g.box(g,641,68,4,325,c)
 if a.saved:
  var who=e.RESIDENT[i]
  var tex=g.home.people[g.home.ACTORS[who]]
  g.shadow(g,Vector2(220,380),43,6)
  g.stamp83(g,tex,156,215,128,164)
 text(668,104,e.PLACES[i]+"   /   "+("首次清理" if a.first else ("深雾清理" if a.elite else "清理完成")),19,c)
 text(1153,104,"%.1f 秒   ·   反制 %d 次"%[a.time,a.parry],15,DIM,1)
 text(668,144,("取得"+e.SIGNAL[i]+"，"+g.home.NAMES[e.RESIDENT[i]]+"已上车") if a.first else "物资已装车",24)
 if a.first:
  var words=e.OUTRO[i].split("。")
  text(668,175,words[0]+"。",15,PAPER,0,false)
  text(668,199,words[1]+"。" if words.size()>1 and words[1]!="" else e.HELPS[i],15,PAPER,0,false)
 else:text(668,181,"前往路线可再次挑战。深雾难度保底史诗装备。",15,DIM)
 g.box(g,668,218,484,1,RULE)
 text(668,249,"零件 +%d     核心 +%d     食物 +2"%[a.parts,a.cores]+("     子弹 +36" if a.bullets else ""),17,AMBER)
 text(668,281,a.item,16,c)
 if a.first:text(668,309,g.home.ROOMS[e.RESIDENT[i]]+" 开工　·　工坊解锁"+e.forge.NAMES[i],14,DIM)
 elif a.elite:text(668,309,"深雾战利品　·　可在守卫工坊精制"+e.forge.NAMES[i],14,DIM)
 var uid=int(a.get("uid",0))
 var loot=g.gear_idx.get(uid,{})
 var worn=uid in g.s.slots
 var swap="装备战利品"
 if loot.size():
  if loot.kind==1 and g.replacing(loot.kind)==0:swap="机枪替换尾弩"
  elif g.replacing(loot.kind)>=0 or g.s.eq[loot.kind]:swap="换装"+g.PART[loot.kind]
  elif loot.kind==1:swap="装上机枪"
 g.road_btn(668,332,152,43,"已装备" if worn else swap,e.wear_spoils,"",false,not worn and not loot.is_empty(),15)
 g.road_btn(830,332,125,43,"守卫工坊",e.report_forge,"",false,true,15)
 g.road_btn(965,332,187,43,"继续向东   E",e.leave_report.bind(-1),"right",true,true,15)

func fork_view():
 g.dash.pad(Rect2(618,83,557,288),NIGHT,RULE,7)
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
 g.dash.pad(Rect2(605,64,574,333),Color("12111afb"),RULE,8)
 g.box(g,606,68,4,323,AMBER)
 text(632,101,"升级至 Lv.%d   /   二选一"%[s.lv+1],19,AMBER)
 text(1154,100,"零件 −%d    核心 −1"%g.COST[s.lv-1],15,DIM,1)
 text(632,150,g.NAMES[s.k*10+s.lv],23)
 text(632,183,g.slot_info(s.k,s.lv+1),15,SKY)
 g.shadow(g,Vector2(1026,200),105,6)
 g.car_image95(g,s.k,s.lv,907,108,234,98)
 for j in 2:
  var x=632+266*j
  var r=Rect2(x,223,254,103)
  var hot=r.has_point(g.get_local_mouse_position()) and not g.testing()
  var c=AMBER if j==0 else SKY
  g.dash.pad(r,Color("363039") if hot else Color("24232e"),c if hot else RULE,5)
  g.box(g,x+1,226,3,96,c)
  text(x+17,257,e.PATHS[idx][j],19,c)
  text(x+230,256,str(j+1),15,DIM,1)
  text(x+17,296,e.EFFECTS[idx][j],15,PAPER,0,false)
  g.road_hits.push_front([r,e.fit.bind(j)])
 text(634,370,"本局固定   /   点击选项或按 1、2 安装",14,DIM,0,false)
 g.road_btn(1015,344,137,36,"以后再改",e.cancel_fit)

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
 text(624,303,"已恢复诊所   ·   深雾挑战现已全部开放",15,DIM)
 g.road_btn(621,334,226,47,"查看战利品    E",e.close_finale,"right",true,true,17)
