extends RefCounted
# Objectives are derived from the run; claim bits alone determine if a payout was made.
const NAMES=["老周","小满","阿遥","苏医生","老葛","老周"]
const RESCUE=["末班车的十九人","送信的单车","最后一声到","雪夜换药","炉下的三声锤响","给车队留个位置"]
const BEFORE=[
 "十九个人，一桶油。得找根新油管，再开一趟。",
 "我认得这个邮戳。盖章的人以前总忘了调日子。",
 "有人把点名册别在树上，最后一个名字旁边没打勾。",
 "保温箱没坏。把这箱药带过冰湖，天亮前就来得及。",
 "敲一下是人，敲两下叫人别过来。听见三下就开门。",
 "有人学我的声音叫车队掉头。只认尾灯，别认电台。"
]
const AFTER=[
 "十九个座位，十九盏小灯。等栏杆一抬，我就跟着你。",
 "信封上写着我的小名。他说，回家记得给自行车打气。",
 "老师把最后一个孩子抱上车了。这次，大家都答了到。",
 "药到了。你看山那边，值夜的护士把灯全打开了。",
 "三下！还有人！他们把最后一块钢板让给了咱们。",
 "最末那辆也跟上来了。好，咱们一辆都没落下。"
]
const WORLD=[
 "收费杆抬起来了。末班车头一次开过了桥。",
 "货运重新发车。下一站，黑松林地。",
 "林地恢复点名。林间巡逻队接管了旧路。",
 "白川送出的电，沿着山脊点亮了每一间屋子。",
 "最后一座高炉熄火了。炉工们把工具装上了车。",
 "穿过隧道，海岸就在眼前。老周收起了最后一张车票。"
]
const TITLES=[
 ["等车的人","废车也有用","桥洞里的牙印","替末班车开路","别让它咬住"],
 ["没寄出的信","调度员的扳手","空车厢","别弄皱信封","刹车的时机"],
 ["丢失的点名册","护林小屋","树洞里的翅声","带全班回去","别惊动林子"],
 ["白川的灯","冰上的凿痕","风雪口","一箱退烧药","接住那道光"],
 ["第三声锤响","隔热手套","灰井余火","带工友下班","熄火试验"],
 ["末班车的尾灯","最后一根天线","熄灯的车库","一个都别掉队","辨认回声"]
]
# Voices belong to the person pictured on the mission. After completion
# the request is replaced by its reply, even when the gift is already taken.
const REQUESTS=[
 ["桥头有辆翻了的救护车。底下那俩制动盘还新着。","桥洞底下有个狗窝。大黄昨晚把整箱弹药拖进去了。","看它的后腿。蹬地那一下，再按。"],
 ["机务段墙上挂着把小扳手，手柄上刻了个满字。","一整节空车厢，怎么会有小孩哭？我想过去看看。","刹车别踩死。听见铁轮打滑那声，才是时候。"],
 ["护林小屋的门轴歪了。一刮风，全林子都听得见。","树洞里总有翅膀响。孩子们每天得从那底下过。","林子里声音传得远。离近了再打，省得招来一群。"],
 ["冰湖那头有条旧船，船底的铜皮正好补咱们的护板。","有人在雪崩口挖了个洞。我怕是有人躲在底下。","看灯罩上的霜。发蓝的时候，电就要过来了。"],
 ["锅炉房的棉手套别扔。里面缝了隔热片，我自己做的。","灰井底下总有东西在扒拉铁门。别把人关在里头了。","他教我听炉火。突然静下来，就只剩一眨眼了。"],
 ["转播站的天线还在。扶起来，我再试一次。","车库里没灯。门边那排脚印，只有进去的。","那东西会学回声。你等第二下，我给你留着灯。"]]
const RESPONSES=[
 ["装上去一试，车里没睡醒的几个都滚到前排去了。","好家伙，弹药箱里垫着毛巾。大黄有四个崽。","轮胎没事。后座的汤也没洒。"],
 ["是她爸那把。拿毛巾擦了三遍，小满才肯把它放下。","是只野猫。小满把它装进了空信袋，露出半个头。","这回停得准，刚好够我把包裹递出去。"],
 ["门不响了。晚上能听见有人在小屋里念课文。","孩子们挂起了风铃。现在那棵树只在起风的时候响。","我听见了。刚才那声是树枝断了，林子没醒。"],
 ["那块铜皮上还刻着船名。咱们以后也叫它小白川吧。","是条老雪橇犬。它一出来就往诊所跑，路记得比我牢。","没断电。护士刚刚把最后一针缝好了。"],
 ["兜里还装着十年前的饭票。我先留着，回头试试看。","是风吹吊钩。还好咱们来看了，不然我今晚又睡不着。","刚好熄火。老葛在后头悄悄竖了个大拇指。"],
 ["通了。频道的另一头，有个人问还有没有晚班车。","车库后墙有个口子。脚印从那里出去，朝海边走了。","答对了。这次，我知道哪一辆车上是你。"]]
const SUPPLY_LINES=[
 ["老周把油桶滚过来了","大黄守着整整一箱弩箭"],["小满捎来一袋子弹","听见车铃了吗，油到了"],
 ["老师送了半桶油","孩子们把弩箭扎成了一捆"],["补给压在红手套底下","苏医生把油桶焐热了"],
 ["炉工送来一箱新弹壳","老葛往油桶上刻了个满字"],["末班车给你留了半桶油","两声喇叭，老周送弹药来了"]]
var b
var g
var active=false
func init(owner):
 b=owner
 g=b.g
func reset():
 active=false

func counts(id):
 var z=b.row()
 var a=b.area()
 match id:
  0:return [mini(1,z.wins),1]
  1:return [mini(z.shops,2+a),2+a]
  2:return [mini(z.dens,2+a),2+a]
  3:return [mini(z.escort,1),1]
  _:return [mini(z.perfect,5+3*a),5+3*a]

func ready(id):
 var pair=counts(id)
 return not b.row().claims[id] and pair[0]>=pair[1]
func ready_count():
 var n=0
 for i in 5:
  if ready(i):n+=1
 return n
func relevant():
 if b.data().pinned and ready(b.data().pinned):return b.data().pinned
 for i in 5:
  if ready(i):return i
 return b.data().pinned
func choose(i):
 b.side=i
 b.memorial=0
 g.focus82=-1

func pin(id):
 if id<0 or id>=5 or not b.valid():return
 var d=b.data()
 d.pinned=0 if d.pinned==id or b.row().claims[id] else id
 g.banner("正在追踪  ·  "+TITLES[b.area()][d.pinned])
 g.chrome_dirty=true
 g.save_game()

# The list displayed on a letter is also the payout. Keep item, module and
# combat supply IDs in separate namespaces (the repair kit is not medicine).
func rewards(id):
 var intel=["intel",0,6+b.area()*3]
 match id:
  0:return [["item",7,12+6*b.area()],["item",8,2],["kit",0,1]]
  1,2:return [["mod",4 if id==1 else 1,1],intel]
  3:return [["item",12,20],["item",6,36],["support",0,1],intel]
  4:return [["stock",1,2],["kit",0,1],intel]
 return []

func gift_name(slot):
 var i=slot[1]
 match slot[0]:
  "item":return g.item_name(i)
  "kit":return "维修包"
  "mod":return b.rack.PARTS[i]
  "stock":return b.rack.SUPPLY[i]
  "intel":return "情报"
  "support":return "车队增援"
 return ""

func gift_label(slot,preview=true):
 if slot[0]=="mod" and preview and b.rack.level(slot[1])==5:return "碎料 ×5"
 var name=gift_name(slot)
 if slot[0]=="support":return name
 if slot[0]=="intel":return name+" +%d"%slot[2]
 return name+" ×%d"%slot[2]

func reward(i):
 var labels=[]
 for entry in rewards(i):labels.append(gift_label(entry))
 return "   ".join(labels)

func claim(id):
 if not b.valid() or id<0 or id>4 or not ready(id):return
 var z=b.row()
 var payout=reward(id)
 z.claims[id]=true
 for slot in rewards(id):
  var index=slot[1]
  var count=slot[2]
  match slot[0]:
   "item":g.s.inv[index]+=count
   "mod":b.rack.add(index,count)
   "stock":b.data().stock[index]+=count
   "kit":g.s.journey.kits+=count
   "intel":b.add_signal(count)
   "support":
    z.rescued=true
    b.post(NAMES[b.area()],AFTER[b.area()])
 if id in [1,2,4]:
  b.post(["","老葛","阿遥","","小林"][id],RESPONSES[b.area()][[1,2,4].find(id)])
 if id==b.data().pinned:b.data().pinned=0
 g.chrome_dirty=true
 g.mixer98.cue("stamp")
 g.banner("已领取  ·  "+payout)
 g.save_game()

func rescue_ready():
 var z=b.row()
 return not z.escort and z.post>0 and z.shops+z.dens>=2 and z.kills>=8+b.area()*3
func rescue_condition():
 var z=b.row()
 if z.escort>0:return "车队已抵达"
 if not z.post:return "先清理"+b.name_at(1)
 if z.shops+z.dens<2:return "修理点或巢穴再清理 %d 次"%(2-z.shops-z.dens)
 return "本区再击退 %d 只野怪"%maxi(0,8+b.area()*3-z.kills)

func waypoint(id):
 if id==0:
  if b.seen_gate():return 4
  if not b.row().post:return 1
  if rescue_ready():return 5
  return 2 if b.row().shops<=b.row().dens else 3
 if id==3 and not rescue_ready() and not b.row().escort:
  if not b.row().post:return 1
  if b.row().shops+b.row().dens<2:return 2 if b.row().shops<=b.row().dens else 3
  return 0
 return [4,2,3,5,0][id]

func travel_to(i):
 if i==0 and b.won(b.area()):
  b.open_map(4)
  b.set_world(true)
  b.inspect(mini(5,b.area()+1))
 else:b.open_map(waypoint(i))

func goal(id):
 var a=b.area()
 var z=b.row()
 if b.row().claims[id]:return "已完成　·　"+TITLES[a][id]
 if ready(id):return "完成委托，收下回礼"
 match id:
  0:
   if b.seen_gate():return "前往"+b.GATES[a]+"，击败"+b.BOSS[a]
   if z.post==0:return "清理"+b.name_at(1)+"，取得第一份线索"
   return "定位"+b.GATES[a]+"　%d / %d 情报"%[b.signal_count(),b.need(a)]
  1,2:return "清理"+b.name_at(id+1)+"　%d / %d"%counts(id)
  3:return "护送车队通过险路" if rescue_ready() else rescue_condition()
  _:return "成功反制　%d / %d"%counts(id)

func brief(id):
 var a=b.area()
 match id:
  0:
   if b.won(a):return [WORLD[a],"旧路上的朋友还在等你。" if a==5 else "可以前往"+b.REGIONS[a+1]+"了。"]
   if b.seen_gate():return [b.MSG[a][1],b.GUIDE[a]]
   if not b.row().post:return [b.MSG[a][1],"到"+b.name_at(1)+"清理据点，再去修理点或巢穴收集情报。"]
   return [b.MSG[a][1],"行车、清敌和完成委托都能收集情报。攒满后就能挑战关口。"]
  3:return [AFTER[a] if b.row().escort else BEFORE[a],"车队会沿途支援你。" if b.row().escort else "护住后车。追兵扑击前按 E。"]
  _:
   var j=[1,2,4].find(id)
   if ready(id) or b.row().claims[id]:return [RESPONSES[a][j]]
   var hint=["到"+b.name_at(2)+"找防护配件。","去"+b.name_at(3)+"找破片弹仓。","按 E 反制。最后 0.38 秒亮金时可增伤、装填和蓄电。"][j]
   return [REQUESTS[a][j],hint]

func objective():
 var d=b.data()
 var s=g.s
 var a=b.area()
 if d.guide and s.n==0:return ["拾回尾弩","车会自动前进。到橙色箱子旁按 E。",0]
 if d.guide and s.n<=2 and not g.east.armed():
  if s.inv[0]>0:return ["装好尾弩","点击这里装备，自动射击追兵",7]
  return ["找到备用武器","下一座服务站有备用尾弩",0]
 if d.guide and s.n==1:
  if g.east.ready_upgrade():return ["第一次改装    U","选择一项强化，或沿公路继续行驶。",8]
  return ["击退第一只雾犬","尾弩自动射击，扑击前按 E",0]
 if d.guide and s.n==2:return ["在服务站接人","见到小林后按 E，补给并恢复菜园",0]
 if not g.east.armed() and (s.inv[0] or s.inv[1]):return ["检查武器与弹药","点击这里补充弹药或装上武器",7]
 if d.pinned>0:return [TITLES[a][d.pinned],goal(d.pinned),9]
 if b.won(a):
  if ready(0):return ["关口已通车","按 Q 收下"+NAMES[a]+"的回礼",9]
  if a==5:return ["海边的下一站","查看返程明信片。按 R 回访沿途各站",13]
  return ["前往"+b.REGIONS[a+1],"按 R 打开地图，选择东行",11]
 if b.seen_gate():return ["挑战"+b.BOSS[a],"地图已标出"+b.GATES[a]+"，可反复挑战",4]
 if not b.row().post:
  if not b.accessible(1):return ["前往"+b.name_at(1),"沿公路行驶，靠近后按 E 进入",0]
  return ["清理"+b.name_at(1),"点此查看据点和战利品",1]
 if b.row().shops==0:return [b.name_at(2),"清理修理点，寻找装甲与制动盘",2]
 if b.row().dens==0:return [b.name_at(3),"去巢穴找群攻武器和破片弹仓",3]
 if rescue_ready():return [RESCUE[a],"车队已就位，点此护送",5]
 return ["寻找"+b.GATES[a],"路况情报  %d / %d    ·    行车、狩猎、据点"%[b.signal_count(),b.need(a)],10]

func follow(code):
 match code:
  7:g.east.prepare_bow()
  8:g.east.level_up()
  9:b.open_log()
  10:b.open_map()
  11:travel_to(0)
  12:b.open_map(7)
  13:b.film.coast()
  _:b.open_map(code)
