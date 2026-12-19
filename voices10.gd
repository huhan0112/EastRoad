extends RefCounted
# Each exposure belongs to the district. The album replays the same images and
# lines as the live radio, but a choice is either unmade or final, never paid twice.
const NAMES=[
 "桥那头","多出来的车票","第十九个座位",
 "退回原址","装在信封里的响声","投递员",
 "每天六点","最后一个名字","到",
 "别关车灯","一根红毛线","山那边的窗户",
 "夜班","第三下","下班铃",
 "借来的声音","两声喇叭","雾线以东"
]
const LINES=[
 ["末班车呼叫。桥那头，听得见吗？","车上十九个人。刚才出去推车的那个，还没回来。"],
 ["大黄把老陈的票叼回来了。蓝色的，打了两个孔。","老陈在收费站修绞盘。他知道那东西怎么停。"],
 ["老陈上车了。大黄抢了他的座，他就坐在台阶上。","车票你留着。哪天搭我的车，亮给我看。"],
 ["水淹到行李架了。信袋还在，门牌倒全冲走了。","有一封写着我的小名。寄信人那栏，空的。"],
 ["里面有个车铃。小时候我嫌它吵，爸就给拆了。","他说哪天街上又能骑车了，再给我装回去。"],
 ["第一封信送到了。收信人骑上车，去送剩下的。","你往东开吧。听到铃响，就是我跟上来了。"],
 ["每天六点，林子里都有人喊名字。","孩子们说，老师没回来，点名就不能停。"],
 ["册子背后也有一个名字。我读了一遍。","栈桥那头，竟有人敲了两声。蜂巢跟着醒了。"],
 ["老师说了一路的对不起。孩子们不肯让他说完。","轮到最后一个名字，全车一起喊了声“到”。"],
 ["别关车灯。隔着雪，那是诊所唯一看得见的路标。","冰湖对面还有个孩子高烧。药箱不能冻。"],
 ["路桩断了。有人把一件红毛衣拆了，沿路打了结。","你帮我拽着这一头。我摸着线过去。"],
 ["孩子醒了。她一眼就认出窗外那根线。","她说，妈妈这回得给我织件新的了。"],
 ["停炉十年了。昨晚，我又听见了交班的锤声。","我当班长那会儿，谁最后一个走，谁得敲三下。"],
 ["一下，停。两下，散。第三下是说……","“班长，我在这儿。”  再靠近点，我听不清。"],
 ["当年的学徒，胡子都白了，还管我叫师父。","工具一件没少。他说以为我会回来查。"],
 ["隧道里有个声音，一遍遍数着车上的十九个人。","是我的嗓子。但他说，桥那头已经没人了。"],
 ["雾能把一整句人话学走。试试别的。","还记得那张票吗？几个孔，就按几下。"],
 ["他们问，这班车到哪儿算终点？","我想再往前开一站。万一还有人等车呢。"]
]
const OPTIONS=[
 ["剪断绞索","给他递扳手"],["送完这袋信","修好单车"],["引开蜂群","拉紧救生绳"],
 ["打亮远光","护住药箱"],["敲锤回应","撑开炉门"],["鸣笛两声","闪灯两次"]]
const ANSWERS=[
 ["老陈教我在钢索绷直前，先打掉锁扣。","老陈拿手边的余料给你拼了块护板。"],
 ["街上的人认得那只信袋。每到一处，就指一段路。","车铃响了两下。小满说，别骑太快，我还想多听几声。"],
 ["你领着蜂群绕山一圈，孩子们顺着林道跑了出来。","绳子那头忽然重了。有人在往上爬。"],
 ["一条条光柱亮起来。对岸也看到了。","药瓶一支没碎。箱盖上落了一层细雪。"],
 ["工友们循着你的锤声，把最后一块钢板推开了。","门缝一开，一双长满老茧的手接住了千斤顶。"],
 ["一声，两声。队尾的末班车也响了两声。","车灯闪了两次。老周的喇叭响了两声。"]]
const PAIR=[[0,2],[7,5],[1,4],[6,3],[3,2],[0,4]]
const HINTS=["击退第一只雾犬","清理据点后，去修理点或兽巢","击败区域首领"]
const PAPER=Color("fff2dc")
const HONEY=Color("ffc267")
const FOG=Color("cbc3bc")
const SKY=Color("90e7c9")
const NIGHT=Color("10111c")
var g
var b
var current=-1
var opened=-999.0
var from_album=false
var album_page=0
var pictures={}
var just_paid=false
var scene_area=0
# The six stamps use the saved choices directly. Players can return to an
# unfinished stop, then visit the coast again without claiming an ending twice.
const COAST=18
const MARKED=16384
const POSTCARDS=[
 ["老陈把那截绞索拴在桥下。夏天，孩子们拿它荡秋千。","桥头开了家修车铺。老陈给每把扳手都拴了根绳。"],
 ["路边多了只蓝信箱。邮差每天来两次，天黑了也来。","天还没亮，就听见车铃响。小满又去赶早市了。"],
 ["孩子们画了一张蜂巢地图。采蜜的人来借了三次。","栈桥上多了一道绳栏，刚好到最小的孩子胸口。"],
 ["诊所的窗台上排着六盏灯。过湖的船，照着它们靠岸。","旧药箱里多了几瓶果酱。盖上写着，留给值夜班的。"],
 ["每天放学，校门口都有个白胡子老头，敲三下车铃。","学徒把那扇炉门拆了。铁板铺在了学校门前的泥坑上。"],
 ["听见两声喇叭，大黄就抬头。现在，整条街都会按了。","海上有条小船，每晚回港前，都朝车站闪两次灯。"]]
const RIDERS=["老陈给大黄钉了个靠窗的座位。","车尾添了个挂自行车的架子。","末班车绕点路，每天顺便接上放学的孩子。","苏医生每周搭一次早班车，到山那头看诊。","炉工们轮流给车队检修，老葛只负责挑毛病。","车队都到齐了。老周把点名册翻到了背面。"]
var card=-1
var return_to=0

func init(owner):
 b=owner
 g=b.g

func reset():
 current=-1
 card=-1
 return_to=0
 album_page=b.area()
 from_album=false
 just_paid=false

func picture(id):
 if not pictures.has(id):
  if pictures.size()>=8:pictures.erase(pictures.keys()[0])
  pictures[id]=g.view82.load_art("series/mile10/aftermath" if id==COAST else "series/mile10/beat%02d"%id)
 return pictures[id]

func flag(id):return 1<<(9+id%3)
func seen(id):
 if id==COAST:return (int(b.data().zones[5].bits)&MARKED)!=0
 return (int(b.data().zones[id/3].bits)&flag(id))!=0
func answer(a):
 var bits=int(b.data().zones[a].bits)
 return 0 if bits&4096 else (1 if bits&8192 else -1)

func eligible(id):
 if id==COAST:return b.won(5)
 if not b.valid() or id<0 or id>=COAST:return false
 var a=int(id/3)
 var z=b.data().zones[a]
 if not b.accessible_region(a):return false
 if z.wins>0 or seen(id):return true
 match id%3:
  0:return g.s.n>=2 and g.s.kills>0 if a==0 else z.visits>0
  1:return z.post>0 and (z.shops+z.dens>0 or z.km>=6.0)
  _:return false

func active():return current>=0
func choice():return active() and current%3==1 and answer(scene_area)<0
func pulse():
 if active() or g.demo or g.s.is_empty() or g.s.dead or g.paused or g.desk.visible or g.mini or not b.valid():return
 if not b.data().get("cinema",true) or g.pilot():return
 var a=b.area()
 var z=b.row()
 if g.s.event=="回执":
  if b.data().receipt.first and g.menu_clock>=b.end_at+b.receipt_delay and not seen(a*3+2):show(a*3+2)
  return
 if g.s.event!="" or g.s.journey.wait>0 or g.dying>0 or g.s.journey.refuel>0 or g.t<0.5:return
 if not g.recent_loot.is_empty() and g.menu_clock<g.recent_time+2.3:return
 if a>0 and b.episode_at+3.2>g.menu_clock:return
 if not z.wins:
  for p in 2:
   var id=a*3+p
   if eligible(id) and not seen(id):
    show(id)
    return

func show(id,album=false):
 if id==COAST:
  coast(1 if album else 0)
  return
 if active() or not eligible(id) or g.combat() or g.s.dead:return
 current=id
 scene_area=int(id/3)
 opened=g.menu_clock
 from_album=album
 just_paid=false
 if g.desk.visible:g.desk.hide()
 g.road_hits.clear()
 g.chrome_hits.clear()
 g.fx.clear()
 g.chrome_dirty=true
 g.mixer98.cue(["radio","call","answer"][id%3])
 picture(id)
 g.queue_redraw()

func respond(side):
 if not choice() or side not in [0,1]:return
 var z=b.data().zones[scene_area]
 var part=PAIR[scene_area][side]
 z.bits|=4096 if side==0 else 8192
 z.bits|=flag(current)
 b.rack.add(part,1)
 just_paid=true
 opened=g.menu_clock
 g.mixer98.cue("horn" if current==16 else "stamp")
 g.road_hits.clear()
 g.save_game()
 g.queue_redraw()

func close():
 if not active():return
 if current==COAST:
  if not seen(COAST):
   b.data().zones[5].bits|=MARKED
   g.save_game()
  current=-1
  card=-1
  g.road_hits.clear()
  g.chrome_dirty=true
  if return_to==1:
   b.open_log()
   b.memorial=2
  elif return_to==2:
   b.open_map()
   b.set_world(true)
   b.inspect(5)
  return_to=0
  g.queue_redraw()
  return
 if not seen(current):
  b.data().zones[scene_area].bits|=flag(current)
  g.save_game()
 current=-1
 g.road_hits.clear()
 g.chrome_dirty=true
 if from_album:
  b.open_log()
  b.memorial=2
  album_page=scene_area
  from_album=false
 g.queue_redraw()

func key(code):
 if code==KEY_ESCAPE:
  close()
 elif current==COAST and code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  flip(posmod(card+1+(1 if code in [KEY_RIGHT,KEY_D] else -1),7)-1)
 elif choice():
  if code in [KEY_1,KEY_2]:respond(code-KEY_1)
 elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:
  close()

func crop(n,id,r):
 var tex=picture(id)
 var sz=tex.get_size()
 var w=minf(sz.x,r.size.aspect()*sz.y)
 var h=w/r.size.aspect()
 n.draw_texture_rect_region(tex,r,Rect2((sz.x-w)*0.38,(sz.y-h)*0.51,w,h))

func draw():
 if current==COAST:
  draw_end()
  return
 var id=current
 var a=scene_area
 var age=g.menu_clock-opened
 var at=answer(a)
 g.draw_rect(Rect2(0,0,1200,450),NIGHT)
 # The painted scene keeps its original proportion. The panel overlaps the quiet
 # end of the picture. A ticket punch above it lights once the chapter resolves.
 crop(g,id,Rect2(0,0,830,450))
 g.dash.mist(Rect2(527,0,308,450),Color("10111c00"),NIGHT,true)
 g.dash.mist(Rect2(0,302,750,148),Color("08091000"),Color("0a091b9e"))
 var start=736
 g.dash.mist(Rect2(880,0,320,450),Color("271d1d00"),Color("3a262454"),true)
 for j in 3:
  g.draw_circle(Vector2(start+4+j*18,52),5,HONEY if j<=id%3 else Color("554239"))
 g.label82(start+71,58,"第"+b.NUM[a]+"章    /    "+b.REGIONS[a],15,HONEY)
 g.label82(start,117,NAMES[id],31,PAPER)
 g.box(g,start,139,49,2,HONEY)
 g.label82(start,177,b.journal.NAMES[a],16,SKY)
 var y=214
 var words=LINES[id]
 if id%3==1 and at>=0:words=[ANSWERS[a][at]]
 for line in words:
  var part=""
  for letter in line:
   if g.font.get_string_size(part+letter,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>397 and letter not in "。！？”，、":
    g.label82(start,y,part,17,PAPER,0,false)
    y+=26
    part=""
   part+=letter
  g.label82(start,y,part,17,PAPER,0,false)
  y+=34
 if id%3==1 and at>=0:
  b.view.badge(g,PAIR[a][at],start+25,308,54)
  g.label82(start+67,315,("收到  ·  " if just_paid else "回礼  ·  ")+b.rack.PARTS[PAIR[a][at]],17,HONEY)
 if choice():
  for side in 2:
   var x=start+217*side
   var r=Rect2(x,352,204,56)
   var item=PAIR[a][side]
   var over=r.has_point(g.cockpit.cursor())
   g.cockpit.plate(g,r,"throttle" if over else "brass")
   b.view.badge(g,item,x+40,380,33)
   g.label82(x+62,386,OPTIONS[a][side],16,NIGHT if over else PAPER)
   g.cockpit.keycap(g,Vector2(x+165,380),str(side+1),over)
   g.road_hits.push_front([r,respond.bind(side)])
   if over:g.cockpit.hover_label(g,x+100,305,b.rack.PARTS[item]+"  ·  "+b.rack.desc(item))
  g.cockpit.road_link(Rect2(26,388,173,37),"稍后决定    Esc",close,"right",PAPER,14)
 else:
  g.road_btn(start,351,239,54,("回到相册" if from_album else ("查看战利品" if id%3==2 else "继续赶路"))+"   E",close,"turn",true,true,17)
  g.label82(1153,384,"%02d  /  18"%(id+1),14,FOG,1)
 if not g.reduced:
  for j in 19:
   var u=fposmod(j*0.183+g.menu_clock*0.093,1.0)
   g.box(g,roundf(fposmod(j*151+16*u,685)),roundf(455-335*u),2,2,Color(HONEY,sin(u*PI)*0.58))
  if age<0.24:g.box(g,0,0,1200,450,Color(NIGHT,(1.0-age/0.24)*0.78))

func toggle():
 b.data().cinema=not b.data().get("cinema",true)
 g.save_game()
func album():
 album_page=b.area()
 b.memorial=0 if b.memorial==2 else 2
 g.focus82=-1
func browse(a):
 album_page=a
 g.focus82=-1

func shelf():
 var n=g.ui
 var a=album_page
 for i in 6:
  var r=Rect2(25+i*153,151,143,52)
  g.slab(r,browse.bind(i),b.REGIONS[i],a==i,b.accessible_region(i),"",15)
 for i in 3:
  var x=26+306*i
  var id=a*3+i
  var r=Rect2(x,225,295,259)
  var open=eligible(id)
  g.cockpit.panel(n,r)
  if open:
   crop(n,id,Rect2(x+6,231,283,165))
   if g.hot(r):g.skin.edge(r,HONEY)
   var state="回看" if seen(id) else "新来信"
   if i==1 and answer(a)<0:state="待回应"
   if g.combat():state="战斗结束后回看"
   g.ui_type(x+17,431,NAMES[id],20,PAPER,true)
   g.ui_type(x+17,462,state,14,SKY if not seen(id) or state=="待回应" else FOG,true)
   g.cockpit.icon(n,"start",Vector2(x+260,447),30)
   if not g.combat():g.bind_hit(r,show.bind(id,true),NAMES[id]+"    观看插画")
  else:
   b.battle.view.bg(n,"region"+str(a),Rect2(x+6,231,283,165),0.5,Color("4a4245"))
   g.skin.icon("lock",x+147,312,29,FOG)
   g.ui_type(x+17,431,HINTS[i] if i!=0 or a==0 else "抵达"+b.REGIONS[a],14,FOG)
 var on=b.data().get("cinema",true)
 g.slab(Rect2(710,529,222,46),toggle,"自动播放" if on else "仅手动回看",false,true,"check" if on else "",15,"小窗和自动驾驶期间不会自动播放")
 g.ui_type(28,559,"沿途相册    /    "+b.TITLES[a],17,HONEY,true)

 if b.won(5):g.slab(Rect2(412,529,267,46),coast.bind(1),"海边的下一站",not seen(COAST),not g.combat(),"mail",16,"翻阅返程明信片")

func coast(origin=0):
 if active() or not b.won(5) or g.combat() or g.s.dead:return
 current=COAST
 card=-1
 return_to=origin
 from_album=false
 opened=g.menu_clock
 if g.desk.visible:g.desk.hide()
 g.road_hits.clear()
 g.chrome_hits.clear()
 g.fx.clear()
 g.chrome_dirty=true
 g.mixer98.cue("horn" if not seen(COAST) else "answer")
 g.queue_redraw()

func flip(i):
 if current!=COAST or i< -1 or i>5 or i==card:return
 card=i
 opened=g.menu_clock
 g.road_hits.clear()
 g.mixer98.cue("stamp")
 g.queue_redraw()

func destinations():
 var people=0
 var parcels=0
 var letters=0
 for j in 6:
  var z=b.data().zones[j]
  people+=int(z.rescued)
  letters+=int(answer(j)>=0)
  for score in z.freight:parcels+=int(score>0)
 return [people,parcels,letters]

func coast_text(i):
 if i<0:
  var done=destinations()
  var one="海边添了个站牌。第一班车，明早六点。"
  if done[0]==6:one="六支车队都到了。这次，老周没叫大家排队。"
  var two="长椅上压着张旧票。两个孔，正好透进两点光。"
  if done[1]==18:two="新司机扶老周坐下。开了四十年车，他头一回坐在窗边看海。"
  if done==[6,18,6]:two="小满给你递来一张新票。去程印着东岸，回程写着家。"
  return [one,two]
 var z=b.data().zones[i]
 var choice_id=answer(i)
 var blocks=[POSTCARDS[i][choice_id] if choice_id>=0 else "这里留着一张空白明信片，等你在相册里回话。"]
 if z.rescued:blocks.append(RIDERS[i])
 var delivered=0
 for k in z.freight:delivered+=int(k>0)
 if delivered:blocks.append(b.delivery.REPLY[i][delivered-1])
 return blocks

func draw_end():
 var intro=card<0
 var age=g.menu_clock-opened
 var cover=COAST if intro else card*3+2
 var target=Rect2(0,0,774,450)
 g.draw_rect(Rect2(0,0,1200,450),NIGHT)
 crop(g,cover,target)
 g.dash.mist(Rect2(471,0,303,450),Color("10111c00"),NIGHT,true)
 g.dash.mist(Rect2(0,303,764,147),Color("10111c00"),Color("100f1acd"))
 g.dash.mist(Rect2(863,0,337,450),Color("271d1d00"),Color("4934216e"),true)
 var left=689
 g.label82(left,53,"返程明信片     /     "+("东岸" if intro else b.REGIONS[card]),16,HONEY)
 g.label82(left,103,"海边的下一站" if intro else NAMES[cover],29,PAPER)
 g.box(g,left,124,52,2,HONEY)
 var y=157
 for passage in coast_text(card):
  var half=""
  for letter in passage:
   if g.font.get_string_size(half+letter,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>438 and letter not in "。！？”，、":
    g.label82(left,y,half,17,PAPER,0,false)
    y+=24
    half=""
   half+=letter
  g.label82(left,y,half,17,PAPER,0,false)
  y+=34
 var totals=destinations()
 if intro:
  g.label82(left,286,"同行  %d / 6      急送  %d / 18      回应  %d / 6"%totals,15,SKY)
  g.label82(left,312,"车队中继    支援伤害  +%d%%"%b.relay_percent(),15,HONEY)
 else:
  var z=b.data().zones[card]
  var deliveries=0
  for score in z.freight:deliveries+=int(score>0)
  g.label82(left,323,("车队同行" if z.rescued else "等待护送") + "       急送  %d / 3"%deliveries,14,SKY if z.rescued else HONEY)
 for j in 7:
  var i=j-1
  var x=40+83*j
  var r=Rect2(x,362,74,65)
  var over=r.has_point(g.cockpit.cursor())
  if i==card or over:
   g.box(g,x,365,74,61,Color("191725cd"))
   g.box(g,x,424,74,3,HONEY)
  if j==0:g.cockpit.icon(g,"mail",Vector2(x+37,385),36)
  else:g.cockpit.cut(g,"beacons",i+3,Vector2(x+37,385),37)
  g.label82(x+37,417,"东岸" if j==0 else ["荒原","废城","林地","雪原","高炉","雾谷"][i],14,HONEY if over or i==card else PAPER,0.5)
  g.road_hits.push_front([r,flip.bind(i)])
 g.cockpit.road_link(Rect2(left,367,175,45),"翻页    ←  →",flip.bind(-1 if card==5 else card+1),"roll",FOG)
 var back=["继续行驶","回到相册","回到地图"][return_to]
 g.road_btn(919,362,233,54,back+"    E",close,"turn",true,true,17)
 if not g.reduced:
  for j in 16:
   var u=fposmod(j*0.145+g.menu_clock*0.052,1)
   g.box(g,roundf(fposmod(j*127+58*u,632)),roundf(358-302*u),2,2,Color(HONEY,sin(u*PI)*0.6))
  if age<0.28:g.box(g,0,0,1200,450,Color(NIGHT,(1-age/0.28)*0.6))
