extends RefCounted
# Progress belongs to the save slot, not to a particular order of key presses.
# Append new lessons at the end so old saves keep the same bit assignments.
const MAP=1
const TASK=2
const STATUS=4
const HOME=8
const RADIO=16
const DRIVE=32
const HUNT=64
const RUN=128
const SUPPLY=256
const VOLLEY=512
const TARGET=1024
const EQUIP=2048
const RACK=4096
const PATCH=8192
const AMMO=16384
const ITEMS=[PATCH,SUPPLY,AMMO]
const ALL=32767
const PAGES={9:MAP,10:TASK,8:STATUS,7:HOME,6:RADIO,4:DRIVE,11:RACK}
const ROAD={
 MAP:["R","map","打开地图","找金色路标，看看下一站往哪走。"],
 TASK:["Q","book","追踪一项任务","选一份委托，完成后在这里收回礼。"],
 HOME:["F","home","小林到了家园","去菜园看一眼，成熟后能收口粮。"],
 STATUS:["J","shield","看懂车况","看看还能开多远，雾追上来会伤人。"],
 RADIO:["P","radio","收到了车载消息","看看对方需要什么，再决定要不要帮忙。"],
 DRIVE:["K","speed","选择驾驶方式","先用手动熟悉公路，再试小窗托管。"],
 RACK:["C","forge","拿到车载模组","查看已装模组，用碎料升阶或更换。"],
 RUN:["L","turn","试试三车道急送","第一单已开放，沿途换道收集蓝箱。"],
 HUNT:["X","scope","足迹够了，去追缉","先选想要的装备，再出发追击目标。"]
}
var b
var g
var topic=0
var showing=0
var until=0.0
var defer_until=0.0

func init(owner):
 b=owner
 g=b.g

func reset():
 showing=0
 topic=0
 until=0.0
 defer_until=0.0

func knows(bit):
 return (int(b.data().get("guide_seen",0))&bit)!=0

func learn(bit,save=false):
 if not b.valid() or bit==0 or knows(bit) or not b.data().guide:return
 b.data().guide_seen=int(b.data().get("guide_seen",0))|bit
 if showing==bit:
  showing=0
  defer_until=g.s.clock+2.0
 g.chrome_dirty=true
 if save:g.save_game()

func visited(id):
 if not b.valid() or not PAGES.has(id):return
 if id==7 and not g.east.camp.state().open[1]:return
 if id==6 and g.s.radio90.messages.is_empty():return
 if id==11 and b.data().parts.max()==0:return
 # Looking around before the first crate doesn't dismiss the travel lesson.
 if g.s.n<2 or (g.s.n==2 and g.combat()):return
 learn(PAGES[id],true)

func route_seen(node):
 if not b.valid() or node not in [6,7] or not b.accessible(node):return
 learn(HUNT if node==6 else RUN,true)

func next_lesson():
 if not b.valid() or not b.data().guide or g.mini or g.pilot():return 0
 var s=g.s
 if s.n<2 or s.event!="" or s.journey.wait>0 or s.journey.refuel>0:return 0
 if g.dying>0 or b.film.active() or (not g.recent_loot.is_empty() and g.menu_clock-g.recent_time<=4.55):return 0
 # The first letter opens on the frame after the death animation. Don't
 # flash a map key just before the scene takes over the keyboard.
 if s.n==2 and b.area()==0 and b.data().get("cinema",true) and not b.won(0) and b.film.eligible(0) and not b.film.seen(0):return 0
 if s.gap<0.8 or s.inv[11]<=0 or g.trip.warning() or not g.east.armed():return 0
 if not knows(MAP):return MAP
 if not knows(TASK):return TASK
 if not knows(HOME) and g.east.camp.state().open[1]:return HOME
 if not knows(RUN) and b.delivery.ready() and b.row().freight[0]==0 and s.inv[11]>=b.delivery.fee(0):return RUN
 if not knows(HUNT) and b.hunt.ready() and b.blocked(6)=="":return HUNT
 if not knows(RACK) and b.data().parts.max()>0 and b.row().post>0:return RACK
 if not knows(RADIO) and s.radio90.phase>0 and not s.radio90.messages.is_empty():return RADIO
 if not knows(STATUS) and s.n>=3:return STATUS
 if not knows(DRIVE) and s.n>=5:return DRIVE
 return 0

func advance():
 if not b.valid() or g.s.dead or g.desk.visible or g.paused or b.film.active():return
 var now=g.s.clock
 if showing and now>=until:
  showing=0
  defer_until=now+32.0
 if now<defer_until:return
 var bit=next_lesson()
 if showing==bit:return
 showing=bit
 until=now+13.0
 g.chrome_dirty=true

func follow(bit):
 if not b.valid() or g.s.event!="":return
 match bit:
  MAP:b.open_map()
  TASK:b.open_log()
  STATUS:g.go90(8)
  HOME:g.go90(7)
  RADIO:g.go90(6)
  DRIVE:g.go90(4)
  HUNT:b.open_map(6)
  RUN:b.open_map(7)
  RACK:b.open_rack()

func road_card():
 if showing==0 or showing!=next_lesson() or g.paused:return false
 var data=ROAD[showing]
 var rect=Rect2(17,61,255,82)
 var over=rect.has_point(g.cockpit.cursor())
 g.dash.corner(Rect2(0,49,481,121),Color("10111cfa"))
 g.cockpit.keycap(g,Vector2(43,91),data[0],true,31)
 g.label82(70,96,data[2],17,g.BRASS if over else g.IVORY)
 g.label82(70,122,data[3],13,g.IVORY,0,false)
 var skip=Rect2(272,66,64,37)
 g.box(g,273,70,61,28,Color("171923c9"))
 g.label82(327,94,"略过",13,g.BRASS if skip.has_point(g.cockpit.cursor()) else g.ASH,1,false)
 g.road_hits.push_front([rect,follow.bind(showing)])
 g.road_hits.push_front([Rect2(272,103,85,40),follow.bind(showing)])
 g.road_hits.push_front([skip,learn.bind(showing,true)])
 return true

func battle_tip():
 if not b.valid() or not b.data().guide or g.mini or g.paused or g.pilot() or not b.battle.active():return []
 var fight=b.battle
 var h=fight.state()
 if h.opening>0 or fight.can_counter() or b.decoy.active() or h.foes.is_empty():return []
 if not knows(VOLLEY) and fight.siege.ready():return ["D","四格已满，按 D 齐射可打断大招",fight.burst]
 if h.kind==4 or h.special>0 or h.kind==6:return []
 if h.item_cd<=0 and b.row().perfect>0:
  var needs_ammo=(g.s.eq[0] and g.s.inv[12]<5) or (g.s.eq[1] and not g.unique_effect(1) and g.s.inv[6]<10)
  var needs=[g.s.hp<g.hpmax()-12,h.flare<=0 and (h.foes.size()>1 or h.rival>=0),needs_ammo]
  for item in [2,0,1]:
   if needs[item] and not knows(ITEMS[item]) and b.data().stock[item]>0:
    return [str(item+1),b.rack.SUPPLY[item]+"，"+b.rack.BENEFIT[item],b.rack.use.bind(item)]
 if not knows(TARGET) and h.foes.size()>1:return ["Tab","切换集火目标，也可以直接点敌人",fight.next_target]
 return []

func draw_battle_tip():
 var tip=battle_tip()
 if tip.is_empty():return
 var r=Rect2(18,129,311,36)
 g.box(g,18,129,311,36,Color("111420e8"))
 g.cockpit.keycap(g,Vector2(46,147),tip[0],true,38)
 g.label82(76,152,tip[1],13,g.IVORY,0,false)
 g.road_hits.push_front([r,tip[2]])

const TOPICS=[
 ["turn","第一次上路","车会自己往前开","dawnpass",[
  ["E","路过补给箱时拾取。首箱会自动装上尾弩。"],
  ["U","零件和核心足够时改装车辆，选一项强化。"],
  ["E","雾犬扑击前，等反制亮起再按。平时会自动开火。"],
  ["V","新装备出现时快速装上。错过了可以按 B 打开背包。"]]],
 ["map","地图与关口","怎样去下一章","map",[
  ["R","看本区地图，选一个路标，在右侧查看条件和回报。"],
  ["E","到达据点入口后进入。清理据点能解锁更多路线。"],
  ["Q","行车、清敌、交委托都能攒情报。攒满就能挑战关口。"],
  ["R","击败首领后，打开世界地图，选东边的下一站。"]]],
 ["book","委托与居民","接人、追踪和领取","shelter",[
  ["Q","选择一份委托并追踪，公路左上角会显示进度。"],
  ["Q","有回信时点「收下回礼」，领取图标所示的物资或支援。"],
  ["F","服务站接到小林后，去家园收菜，查看居民的生产。"],
  ["P","阅读频道里的限时消息，决定是否花物资帮忙。"]]],
 ["attack","追击与齐射","等敌人出手再反制","nest",[
  ["E","打断扑击可以回盾。最后 0.38 秒反制还能蓄电。"],
  ["Tab","切换集火目标。也可以直接点要攻击的敌人。"],
  ["1–3","追击中按 1 补耐久、2 照亮弱点、3 补弹药。"],
  ["D","蓄满四格后齐射。留到首领发动大招时可打断它。"]]],
 ["shield","车况与驾驶","黑雾追上来会伤害驾驶员","autodash",[
  ["J","检查耐久、能源和雾距。雾距小时尽量避免停车。"],
  ["J","食物补饱食，药品治病，维修包修理车体。"],
  ["K","选择手动、仅小窗或全程自动，按需要调整驾驶规则。"],
  ["空格","暂停或继续。手动查阅车载终端时，车辆和雾都会停。"]]],
 ["scope","悬赏与急送","清理据点或通关本区后开放","garage",[
  ["L","按顺序送达。第 2、3 单需 34%、68% 情报，通关后免情报。"],
  ["W/S","换道收蓝箱，撞上路障前按 E 开脉冲。急送中按 F1 看图解。"],
  ["X","击退兽群、清理据点会留下足迹。集齐后选装备追缉。"],
  ["Z","公路上鸣笛引来五波追兵。看到油罐时再按 Z 引爆。"]]],
 ["forge","装备与模组","先看装备，再选模组","garage",[
  ["B","打开背包，点一件装备对比数值。锁定后可避免误拆。"],
  ["C","查看车载模组。空槽会自动装入新模组，满了先卸下一件。"],
  ["C","在模组页用碎料升阶，用零件制作战斗用品。"],
  ["G","检查车身贴片。装上蓝路牌等贴片能抵挡撞击。"]]]
]

func open_manual():
 if not b.valid() or g.s.dead:return
 if g.desk.visible and g.tab==13:
  g.desk.hide()
  return
 if g.combat():topic=3
 elif g.desk.visible and g.tab in [4,8]:topic=4
 elif g.desk.visible and g.tab==9:topic=5 if b.spot in [6,7] else 1
 elif g.desk.visible and g.tab in [6,7,10]:topic=2
 elif g.desk.visible and g.tab in [0,1,2,3,5,11]:topic=6
 else:topic=0 if g.s.n<=1 else 1
 g.go90(13)

func choose(index):
 topic=index
 g.focus82=-1
 g.ui.queue_redraw()

func replay():
 b.data().guide_seen=0
 b.data().guide=true
 reset()
 g.banner("已恢复分步提示，将从当前路况开始")
 g.save_game()

func manual():
 var v=b.view
 var n=g.ui
 v.header("随车指南","F1 打开或关闭    /    Esc 返回公路","compass")
 v.button(632,80,151,38,"关闭分步提示" if b.data().guide else "开启分步提示",b.toggle_guide,false,true,"",14)
 v.button(794,80,141,38,"重新提示",replay,false,true,"swap",14,"仅重置提示记录，保留旅程和物资")
 for i in TOPICS.size():
  var r=Rect2(24,146+i*62,242,57)
  var on=i==topic
  if on or g.hot(r):
   v.ink(r,Color("302b2a") if on else Color("262631"))
   if on:g.box(n,24,r.position.y,3,57,g.BRASS)
  v.line(35,r.end.y,220)
  g.cockpit.icon(n,TOPICS[i][0],Vector2(55,r.get_center().y),30)
  v.text(85,r.get_center().y+6,TOPICS[i][1],15,g.BRASS if on else g.IVORY,on)
  g.bind_hit(r,choose.bind(i))
 var entry=TOPICS[topic]
 var hero=Rect2(288,147,647,146)
 v.art.bg(n,entry[3],hero,0.5)
 g.skin.mist(hero,Color("13121a04"),Color("13121af3"))
 v.text(310,271,entry[2],19,g.IVORY,true)
 for i in 4:
  var y=331+60*i
  var row=entry[4][i]
  g.cockpit.keycap(n,Vector2(334,y),row[0],false,54)
  v.fit(384,y+6,row[1],535,15,g.IVORY)
  v.line(307,y+30,609)
