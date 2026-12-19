extends RefCounted
# A trail fills on the normal route and cannot expire. The target is committed at
# departure. Retreats keep the trail and never pay out an item.
const KEY=["hound","claw","owl","tusk","smelter","shroud"]
const NAMES=["盗灯獒","剪信螯","丧铃枭","凿冰长牙","熔渣蜥","雾面狮"]
const CALL=["借一盏车灯","退信人","下课以后","冻住的渡口","还在烧的炉子","回声的主人"]
const POST=["老陈的车灯在它肩上。","信箱里，还剩最后一封。","孩子们听见铃声就往林子里跑。","药箱给它压在冰面底下了。","它驮着半座炉，钻进了灰井。","这一次，别跟着声音走。"]
const BACK=["老陈把车灯拧在车头。光斜了点，正好照着路肩。","信没湿。小满把信箱扳正，塞了张便条进去。","老师解下铜铃。孩子们说，今天早点放学吧。","冰底的药箱还系着红线。一人一把，把它拽了上来。","师傅把火钳伸进炉膛。最后一块钢，铸成了新扳手。","银面具摘下来，里面空空的。远处传来两声真的喇叭。"]
const STRIKE=["眩灯","夹断","急鸣","冰撞","喷火","噬影"]
const RISK=["强光干扰装填","前甲挡住一半子弹","铃声催促幼虫扑击","撞碎护盾，拖慢装填","火焰消耗燃料","命中恢复生命"]
const MASK=[0,4,2,5,3,1]
const HEALTH=[710,1380,2480,3820,5430,7190]
const IMPACT=[19,24,28,34,39,47]
const INTERVAL=[4.1,4.7,3.6,4.8,4.1,3.65]
const WARM=Color("ffbe60")
const IVORY=Color("fff0d8")
const JADE=Color("8de3c6")
const RED=Color("ff8462")
const GRAY=Color("c8bdb2")
var b
var g
var a
var ready_at=-90.0
var drop_at=-90.0
func init(owner):
 b=owner
 g=b.g
 a=b.battle

func reset():
 ready_at=-90.0
 drop_at=-90.0
 for z in b.data().zones:
  for key in ["tracks","quarry","hunts"]:
   z[key]=int(z.get(key,0))
 if a.active() and a.state().kind==6:a.state().wanted=int(a.state().wanted)

func opened():return b.row().post>0 or b.won(b.area())
func need():
 return (4 if b.row().hunts==0 else 8+mini(4,b.area()))
func ready():return opened() and b.row().tracks>=need()
func remaining():return maxi(0,need()-b.row().tracks)
func condition():
 if not opened():return "先清理"+b.name_at(1)
 return "还差 %d 枚足迹"%remaining()
func find_tracks(amount):
 if not opened() or ready():return
 b.row().tracks=mini(need(),b.row().tracks+amount)
 if ready():
  ready_at=g.menu_clock
  g.chrome_dirty=true
  if not g.pilot():g.mixer98.cue("radio")
func select(index):
 if index<0 or index>5 or not b.valid() or a.active():return
 b.row().quarry=index
 g.focus82=-1
 g.fx.sound("metal")
 g.save_game()

func leader(f):
 return not f.is_empty() and a.active() and a.state().kind==6 and f.id==1

func setup(h):
 if h.kind==6:
  h.wanted=b.row().quarry
  h.rival=-1
  g.s.left=59.0

func begin():
 var area=b.area()
 var h=a.state()
 var chief=a.spawn(MASK[area],0,1.0,false)
 chief.max=roundf(HEALTH[area]*(1+0.26*h.risk))
 chief.quarry=true
 chief.hp=chief.max
 chief.at=3.08+b.rack_bonus(8)*0.001
 h.focus=chief.id
 for j in mini(3,1+int(area>=2)+int(h.risk>=2)):
  var friends=[[1,0,2],[3,4,2],[7,7,0],[6,6,5],[4,3,1],[1,2,5]][area]
  var peer=a.spawn(friends[j],1+j,1.25+h.risk*0.13,false)
  peer.at=maxf(peer.at,chief.at+1.7+2.0*j)
 g.mixer98.cue("call")

func pressure(f):
 var area=b.area()
 var s=g.s
 match area:
  0:
   s.fire+=0.83
   s.machine+=0.83
  1:
   s.journey.guard*=0.5
  2:
   if a.group().size()<3 and a.state().serial<7:a.add_foe(7)
   var t=1.52
   for other in a.group():
    if other.hp<=0 or other.id==f.id:continue
    if other.at>t:other.at=t
    t+=1.7
  3:
   s.journey.guard=0.0
   s.fire+=1.3
   s.machine+=1.3
  4:
   s.inv[11]=maxf(0,s.inv[11]-0.24)
  5:f.hp=minf(f.max,f.hp+f.max*0.043)
 return INTERVAL[area]

func crack(f):
 if not leader(f):return
 var h=a.state()
 h.weaken=3.15
 h.broken+=1
 g.drops.append([a.view.center(f)+Vector2(5,-57),"破绽",JADE,0.0])
 g.mixer98.cue("snap")

func multiplier(f):
 if not leader(f):return 1.0
 if a.state().weaken>0:return 1.7
 if b.area()==1:return 0.75 if b.rack_bonus(0)>0 else 0.50
 return 1.0

func floor_grade():
 var z=b.row()
 if (z.hunts+1)%5==0:return 4 if b.data().risk>=2 else 3
 return 2 if z.hunts==0 or b.data().risk>=1 else 1

func payout(h,recap):
 var z=b.row()
 var quality=floor_grade()
 var gold=h.risk>=2 or h.broken>=2
 var result=b.rarity(g.s,gold,quality)
 # Targeted drops are intentional. Never send one through the pilot's
 # duplicate recycler. Stock and receipt share the same instance ID.
 var spec=g.award(h.wanted,result,gold,true,true)
 z.tracks=0
 z.hunts+=1
 recap.uid=g.s.serial
 if z.hunts==1:b.post(b.journal.NAMES[b.area()],BACK[b.area()])
 else:b.resupply(g.s,8,18)
 return spec

func screen():
 var v=b.view
 var n=g.ui
 var z=b.row()
 var area=b.area()
 var r=Rect2(596,141,340,161)
 a.view.bg(n,a.view.scenery(6,area),r,0.58)
 g.skin.mist(r,Color("16132114"),Color("12121bd9"))
 g.skin.mist(Rect2(596,141,207,161),Color("11121dd8"),Color("11131a00"),true)
 var frame=0 if g.reduced else (2 if fposmod(g.menu_clock,4.1)>3.46 else 0)
 a.view.sprite(n,KEY[area],Vector2(834,286),frame,0.73)
 v.text(613,174,"悬赏   /   "+CALL[area],15,WARM,true)
 v.text(612,249,NAMES[area],23,IVORY,true)
 v.text(614,279,"足迹  %d / %d"%[z.tracks,need()],15,JADE if ready() else WARM,true)
 v.fit(596,331,POST[area] if not z.hunts else RISK[area]+"，反制可露出破绽。",336,15,IVORY)
 v.text(597,374,"锁定战利品",16,WARM,true)
 v.text(935,374,g.Loot.GRADES[floor_grade()]+"起    ·    "+g.item_name(z.quarry),14,JADE,true,1)
 for i in 6:
  var x=596+57*i
  var rr=Rect2(x,389,53,56)
  var on=z.quarry==i
  var hot=g.hot(rr)
  g.box(n,x,389,53,56,Color("493425") if on else Color("22202b"))
  if hot or on:g.skin.edge(rr,WARM if on else IVORY)
  g.item_art(i,x+4,394,45,45,2)
  if not g.combat():g.bind_hit(rr,select.bind(i),"锁定"+g.PART[i]+"    随机型号")
 var count=z.hunts%5
 for i in 5:
  g.box(n,598+i*25,473,21,5,WARM if i<count else Color("574c47"))
 var guarantee="传说" if b.data().risk>=2 else "史诗"
 v.text(935,481,"再追缉 %d 次必得%s"%( [5-count,guarantee] ),14,IVORY,true,1)
 if g.hot(Rect2(593,453,341,41)):g.hover_tip="每第五次保底史诗，深雾与极夜保底传说。反制两次可提高稀有率。"
 v.fit(596,506,"击退兽群 +1    精英或据点 +2    失败保留足迹" if not ready() else RISK[area]+"    ·    反制后集中射击",335,13,GRAY)
 var why=b.blocked(6)
 if why=="需武器和弹药":v.button(596,524,340,52,"准备武器与弹药",g.east.prepare_bow,true)
 else:v.button(596,524,340,52,"追缉    ·    能源 −0.3" if why=="" else why,b.depart.bind(6),true,why=="","scope" if why=="" else "lock",17)
