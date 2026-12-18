extends RefCounted
# A single shared real-time clock advances the eco-cabin, regardless of the tab.
var g
var playing_until=0.0
var note=""
var note_until=0.0
var rack=false
const DEFAULT={"mobile_cell":false,"mobile_filter":false,"mobile_cooler":false,"cooldown":0.0,"pet":false,"ride":false,"wheat":false,"wrench":false,"dog":0,"bond":0,"other":0,"wait":0.0,"feed":4,"raw":4,"water":1,"power":2,"food":0,"pump":0.0,"eel":0.0,"growth":0.0,"rain":0.0,"tier":1}
var scene_override=-1
var night=false
var next_sky=-1.0
func init(game):
 g=game
 load_rooms()
func ensure():
 if g==null or g.s.is_empty():return
 if not (g.s.get("home90") is Dictionary):g.s.home90={}
 var h=g.s.home90
 for k in DEFAULT:
  if not h.has(k) or typeof(h[k]) not in [TYPE_INT,TYPE_FLOAT,TYPE_BOOL]:h[k]=DEFAULT[k]
  elif typeof(DEFAULT[k])==TYPE_INT:h[k]=clampi(int(h[k]),0,100)
  elif typeof(DEFAULT[k])==TYPE_BOOL:h[k]=bool(h[k])
  else:h[k]=clampf(float(h[k]),0,120)
 h.tier=clampi(h.tier,1,3)
 init_rooms(h)
 if h.mobile_cell and h.mobile_filter:h.mobile_cooler=false
 h.pet=h.wheat or h.wrench
 if not h.pet:h.ride=false
 h.dog=1 if h.wrench and (not h.wheat or h.dog==1) else 0
func adopt():
 ensure()
 var h=g.s.home90
 if not h.wrench:
  h.wrench=true
  if h.wheat:h.other=h.bond
  h.dog=1
  h.pet=true
  h.ride=true
  h.bond=10
  h.wait=0.0
func bonus(key):
 if not g or not g.s.has("home90"):return 0.0
 var h=g.s.home90
 if key=="节能" and h.get("power",0)>0 and h.mobile_cell:return 0.08
 if key=="维修" and h.get("pet",false) and h.get("ride",false):return 0.05
 return 0.0
func tick(dt):
 if not g.s.has("home90"):ensure()
 var h=g.s.home90
 g.east.camp.tick(dt)
 for resident_data in h.rooms:resident_data.next=maxf(0,resident_data.next-dt)
 h.wait=maxf(0,h.wait-dt)
 var road=g.moving()
 if h.mobile_cooler and road and h.power>0 and h.raw<6:
  h.cooldown+=dt
  if h.cooldown>=70:
   h.cooldown-=70
   h.power-=1
   h.raw=mini(6,h.raw+3)
 if h.raw<6:
  h.rain+=dt
  if h.rain>=100:h.rain-=100;h.raw+=1
 if h.feed>0 and h.power<=9:
  h.eel+=dt*(1.0 if not h.mobile_cell or road else 0.0)
  if h.eel>=45:h.eel-=45;h.feed-=1;h.power+=3
 if h.raw>0 and h.power>0 and h.water<8:
  h.pump+=dt*(1.0 if not h.mobile_filter or road else 0.0)
  if h.pump>=60: 
   h.pump-=60
   h.raw-=1
   h.power-=1
   h.water+=1
   if h.mobile_filter:g.s.journey.food=minf(100,g.s.journey.food+1)
 if h.water>0 and h.food<4*h.tier:
  h.growth+=dt
  if h.growth>=120:h.growth-=120;h.water-=1;h.food=mini(h.food+h.tier,4*h.tier)
func act(id):
 var h=g.s.home90
 if g.s.dead or (g.paused and id in [3,4,5]):return
 match id:
  0:
   if h.wheat:return
   h.wheat=true
   if h.wrench:h.other=h.bond
   h.pet=true
   h.dog=0
   h.bond=10
   h.ride=true
   h.wait=0.0
   note="小麦探出头，朝你摇起了尾巴。"
  1:
   if not h.pet:return
   h.ride=not h.ride
   note="跳上车了，维修效果 +5%" if h.ride else "回到小窝，暖洋洋地睡着了。"
  2:
   if not h.pet or g.menu_clock<playing_until:return
   playing_until=g.menu_clock+2.0
   if h.wait<=0:
    h.bond=mini(h.bond+5,100)
    h.wait=30
   note="接得好！"
  3:
   if h.food<1:return
   note="收获食物 × %d"%h.food
   g.s.inv[9]+=h.food
   h.food=0
  4:
   if g.s.inv[9]<1 or g.s.inv[7]<1 or h.feed>7:return
   g.s.inv[7]-=1
   g.s.inv[9]-=1
   h.feed+=5
   note="压制了 5 份电鳗饲料"
  5:
   if h.tier>=3 or g.s.lv<h.tier*3 or g.s.inv[7]<h.tier*4:return
   g.s.inv[7]-=h.tier*4
   h.tier+=1
   h.rooms[1].level=h.tier
   note="温室已扩建，每轮产出增加。"
  6:
   if not (h.wheat and h.wrench):return
   var swap=h.other
   h.other=h.bond
   h.bond=swap
   h.dog=1-h.dog
   note="交换了同行的小伙伴。"
 note_until=g.menu_clock+3
 g.save_game()
# Normalized seat positions at the lower edge of the passenger window per model.
const SEATS=[
 [[.18,.48],[.16,.45],[.26,.41],[.45,.38],[.46,.33],[.45,.34],[.50,.34],[.51,.40],[.52,.433],[.56,.46]],
 [[.34,.39],[.35,.43],[.15,.40],[.44,.42],[.49,.54],[.51,.53],[.43,.47],[.38,.56],[.45,.58],[.46,.61]],
 [[.20,.47],[.13,.34],[.28,.40],[.41,.38],[.43,.39],[.46,.41],[.49,.41],[.49,.46],[.51,.58],[.51,.59]]]
const RACK=["mobile_cell","mobile_filter","mobile_cooler"]
func _used():
 var count=0
 for key in RACK:
  if g.s.home90[key]:count+=1
 return count
func _toggle_rack():rack=not rack
func _mount(i):
 var h=g.s.home90
 var key=RACK[i]
 if g.paused or (not h[key] and _used()>=2):return
 h[key]=not h[key]
 note="已安装，随车行驶才生产。" if h[key] else ("冷凝器已入库。" if i==2 else "设备已返回家园。")
 note_until=g.menu_clock+3
 g.save_game()
func paint(node,r,live):
 var h=g.s.get("home90",{})
 if h.is_empty():return
 var k=int(g.s.k)
 var st=g.stage()
 var open_air=st<2 or (st==2 and k!=1)
 var coords=SEATS[k][st]
 var p=(r.position+r.size*Vector2(coords[0],coords[1])).round()
 var unit=clampf(r.size.x/270.0,0.54,1.28)
 var dx=0
 for idx in 3:
  if h[RACK[idx]]:
   var base=r.position+r.size*Vector2(0.105,0.45)
   if k==1 and st<2:base.y=r.position.y+r.size.y*0.5
   var at=(base+Vector2(dx*17*unit,0)).round()
   g.cabin.picture(node,"machines",[0,1,3][idx],Rect2(at.x-8*unit,at.y-17*unit,17*unit,17*unit),true)
   node.draw_rect(Rect2(at.x-8*unit,at.y-1,18*unit,2),Color("31232a"))
   dx+=1
 if not h.ride:return
 var tm=g.t if live else g.menu_clock
 var blink=not g.reduced and fposmod(tm,4.8)<0.17
 var mood=2 if g.combat() else (1 if blink else 0)
 var size=round(clampf((31 if open_air else (19 if k==2 or (k==0 and st in [4,5,8]) else 24))*unit,13,40))
 if open_air:
  node.draw_rect(Rect2(p.x-size*0.54,p.y-4,size*1.08,11*unit),Color("241821"))
  node.draw_rect(Rect2(p.x-size*0.48,p.y-3,size*0.96,9*unit),Color("905433"))
 var bob=round(sin(tm*4.3)) if live and not g.reduced and g.moving() else 0
 g.cabin.picture(node,"pups",h.dog*3+mood,Rect2(p.x-size*0.5,p.y-size+bob+2,size,size),true)
 node.draw_rect(Rect2(p.x-size*0.48,p.y-1,size*0.96,2),Color("291f26"))
 if open_air:
  node.draw_rect(Rect2(p.x-size*0.48,p.y,size*0.96,2),Color("d89456"))
  for d in [-1,1]:node.draw_rect(Rect2(p.x+d*size*0.32,p.y,2,5*unit),Color("35333c"))

func _night():
 var hour=Time.get_time_dict_from_system().hour
 return hour<6 or hour>=18
func _toggle_scene():
 scene_override=0 if night else 1
 night=scene_override==1
func _panorama(h,t):
 var skin=g.skin
 var r=Rect2(18,76,924,264)
 if scene_override<0 and g.menu_clock>=next_sky:
  night=_night()
  next_sky=g.menu_clock+60.0
 skin.frame(r)
 g.cabin.panorama(g.ui,"aurora" if night else "sunset",r.grow(-3),Vector2(0.5,0.69))
 skin.mist(Rect2(21,79,459,258),Color("130f1bfa"),Color("130e1900"),true)
 skin.mist(Rect2(21,79,361,258),Color("170d1bfd"),Color("130c1800"),true)
 skin.mist(Rect2(21,270,918,67),Color("120e1800"),Color("120e18c5"))
 if not g.reduced:
  for j in 13:
   var mote=fposmod(t*0.15+j*0.413,1)
   skin.gem(406+j*39+sin(t+j)*5,286-mote*167,1.4,Color("ffdc99",sin(mote*PI)*0.85))
 var dog="wrench" if h.dog else "wheat"
 var petname="扳手" if h.dog else "小麦"
 var phase=1.0-clampf((playing_until-g.menu_clock)*0.5,0.0,1.0)
 var fetch=h.pet and phase<1.0
 var jump=sin(PI*clampf(phase/0.54,0,1)) if fetch and not g.reduced else 0.0
 var pose=1 if not g.reduced and fposmod(t+0.6,4.7)<0.28 else 0
 if h.pet and not h.ride and not fetch:pose=3
 if fetch:pose=4 if phase<0.54 and not g.reduced else 2
 var ground=306
 var x=576.0
 if pose==4:x+=phase*265
 elif pose==2 and not g.reduced:x+=142*pow(1-clampf((phase-0.54)/0.34,0,1),2)
 var size=Vector2(164,104) if pose==3 else (Vector2(209,137) if pose==4 else Vector2(165,159))
 g.shadow(g.ui,Vector2(581,310),118,10)
 g.cabin.picture(g.ui,"machines",4,Rect2(462,204,227,119),true)
 if pose==3:ground-=20
 if fetch and pose==4:g.shadow(g.ui,Vector2(x,307),64,7)
 g.cabin.picture(g.ui,dog,pose,Rect2(x-size.x/2,ground-size.y-jump*39,size.x,size.y),true)
 if fetch and pose==2:
  skin.icon("heart",x+66,155,25,Color("ffadb9"))
 elif pose!=2:
  var ball=Vector2(698,305)
  if pose==4:ball=Vector2(624+phase*263,233-85*jump)
  g.cabin.picture(g.ui,"machines",5,Rect2(ball.x-15,ball.y-15,30,30))
 var target=Rect2(473,141,249,186)
 g.bind_hit(target,act.bind(2 if h.pet else 0),"接球" if h.pet else "领养小麦")
 g.ui_type(44,111,"亚空间家园    /    温室  Lv.%d"%h.tier,15,g.BRASS,true)
 g.ui_type(43,156,petname if h.pet else "小麦在等你",29,g.IVORY,true)
 if h.pet:
  skin.pad(Rect2(119,129,88,30),Color("211722cd"),Color("c59464"),15)
  g.ui_type(163,150,"随车同行" if h.ride else "窝里休息",14,g.BRASS,true,0.5)
  skin.icon("heart",53,183,18,Color("ff9986"))
  g.ui_type(70,189,"亲密度",14,g.IVORY)
  g.numeral(320,189,"%d / 100"%h.bond,15,g.IVORY,1)
  skin.pad(Rect2(44,201,276,5),Color("4b3743"))
  skin.pad(Rect2(44,201,maxf(4,2.76*h.bond),5),Color("ffa287"))
  g.slab(Rect2(43,225,104,39),act.bind(2),"接球",true,true,"heart",14,"每 30 秒可提升一次亲密度")
  g.slab(Rect2(157,225,105,39),act.bind(1),"回窝" if h.ride else "随车",false,true,"car",14,"随车时维修效果提高 5%")
  if h.wrench:g.slab(Rect2(272,225,108,39),act.bind(6 if h.wheat else 0),"换伙伴" if h.wheat else "领养小麦",false,true,"",14)
 else:
  g.ui_type(44,191,"给它一个家，也给副驾添个伴。",15,g.IVORY)
  g.slab(Rect2(43,222,179,43),act.bind(0),"领养小麦",true,true,"heart",16)
 var desc="随车维修 +5%" if h.ride else ("点小狗，一起接球" if h.pet else "领养后可随车出发")
 if h.pet and h.wait>0:desc+="   ·   %d 秒后可再加亲密度"%ceili(h.wait)
 g.ui_type(44,307,note if g.menu_clock<note_until else desc,15,g.BRASS if g.menu_clock<note_until else g.IVORY,true)
 g.slab(Rect2(828,94,93,32),_toggle_scene,"看落日" if night else "看极光",false,true,"",14,"切换窗景，不影响公路时间")
 if rack:g.slab(Rect2(742,278,179,40),_toggle_rack,"返回生产",true,true,"left",14)

func draw_production():
 var h=g.s.home90
 var skin=g.skin
 var t=0.0 if g.reduced else g.menu_clock
 _panorama(h,t)
 var running=[h.feed>0 and h.power<=9,h.raw>0 and h.power>0 and h.water<8,h.water>0 and h.food<4*h.tier]
 var stock=["电量 %d / 12"%h.power,"净水 %d / 8"%h.water,"食物 %d / %d"%[h.food,4*h.tier]]
 var detail=["饲料 %d    ·    每份发电 3 格"%h.feed,"原水 %d / 6    ·    每 100 秒集水"%h.raw,"每份水种出 %d 食物"%h.tier]
 var reason=["饲料不足" if h.feed<1 else "电池充足","净水已满" if h.water>=8 else ("等待集水" if h.raw<1 else "缺少电力"),"等待收获" if h.food>=4*h.tier else "缺少净水"]
 for i in 3:
  var x=18+i*311
  var c=[Color("70ead9"),Color("87c8ff"),Color("c8df89")][i]
  var on=h[RACK[i]]
  var idx=3 if rack and i==2 else i
  var card=Rect2(x,351,302,235)
  skin.frame(card)
  skin.mist(Rect2(x+3,354,296,113),Color(c,0.09),Color(c,0))
  skin.light(x+69,409,145,122,c,0.17)
  g.shadow(g.ui,Vector2(x+66,457),49,6)
  g.cabin.picture(g.ui,"machines",idx,Rect2(x+12,359,110,102),true)
  g.ui_type(x+134,393,["电鳗发电机","盐湖过滤器","生态温室","雾水冷凝器"][idx],17,g.IVORY,true)
  var value=stock[i]
  if rack:value=("已装车" if on else ("在仓库" if i==2 else "家园生产"))
  g.ui_type(x+134,420,value,15,c,true)
  var cycle=[45,60,120][i]
  var part=[h.eel,h.pump,h.growth][i]
  var label="下批 %d 秒"%ceili(cycle-part) if running[i] else reason[i]
  if i<2 and on and not g.moving():label="等待行驶"
  if g.paused or g.choice():label="生产暂停"
  if rack:
   g.ui_type(x+134,447,"车载专用" if i==2 else "可移回家园",14,g.ASH)
   g.ui_type(x+18,491,["电池有电时，节能 +8%","每次过滤额外恢复 1 饱食","每 70 秒消耗 1 电，集 3 原水"][i],14,g.ASH)
   var title=("卸下入库" if i==2 else "移回家园") if on else ("装上载具" if _used()<2 else "车载位已满")
   g.slab(Rect2(x+17,518,268,46),_mount.bind(i),title,not on and _used()<2,not g.paused and (on or _used()<2),"car",15,"装车后仅在行驶时生产")
  else:
   g.ui_type(x+134,447,label,14,g.ASH)
   g.ui_type(x+18,485,detail[i],14,g.ASH)
   skin.pad(Rect2(x+17,498,268,5),g.IRON)
   if part>0.9:skin.pad(Rect2(x+17,498,maxf(3,268*part/cycle),5),c)
 if rack:return
 g.slab(Rect2(35,518,268,46),act.bind(4),"饲料 ×5    /    食物、零件各 1",false,not g.paused and h.feed<=7 and g.s.inv[9]>0 and g.s.inv[7]>0,"gift",14,"背包食物 ×%d，零件 ×%d"%[g.s.inv[9],g.s.inv[7]])
 g.slab(Rect2(657,518,268,46),act.bind(3),"收获食物  × %d"%h.food,true,not g.paused and h.food>0,"bag",15,"收取温室产出")
 var upgrade="温室已满级" if h.tier>=3 else "扩建  Lv.%d  ·  零件 ×%d"%[h.tier*3,h.tier*4]
 g.slab(Rect2(346,518,268,46),_toggle_rack,"车载设备    %d / 2"%_used(),false,true,"car",15,"过滤器装车后额外补充饱食")
 g.slab(Rect2(728,282,193,36),act.bind(5),upgrade,false,h.tier<3 and not g.paused and g.s.lv>=h.tier*3 and g.s.inv[7]>=h.tier*4,"up",14,"提高温室每轮产量与库存上限")


# The overview and the interior use identical coordinates and state.
const ROOMS=["逐星阁","逆流花园","归途车厢","熔心锻炉","雷鸣中枢","双螺旋诊所"]
const PIECES=["皮沙发","书柜","暖灯","花树","钢琴","街机"]
const NAMES=["阿遥","小林","北向","老葛","小满","苏医生"]
const ACTORS=[5,1,3,0,4,2]
const TALK=[
 ["窗外的岛，昨天还在另一边。","等你回来，我想听听今天的路。"],
 ["番茄快熟了。去生产台收一篮吧。","给窗边添盆花，这里就像家了。"],
 ["扳手小时候就爱追红球。","桥那边还有灯，有人在等我们。"],
 ["你看，焊缝冷下来就成了鱼鳞纹。","车门上的旧路牌，比新钢板有故事。"],
 ["听，电鳗又把灯点亮了。","我把电台调到老频率了。"],
 ["先歇会儿。药品都在旅程页。","我把今晚的急救包整理好了。"]]
var room=-1
var mode92=0
var spot=0
var speech=""
var speaker=-1
var layouts=[]
var hulls97=[]
var people=[]
var decor=[]
func load_rooms():
 for i in 6:
  hulls97.append(g.view82.load_art("series/cabin/hull97_"+str(i)))
  layouts.append(g.view82.load_art("series/cabin/zone"+str(i)))
  people.append(g.view82.load_art("series/cabin/crew"+str(i)))
  decor.append(g.view82.load_art("series/cabin/decor"+str(i)))
  cores.append(g.view82.load_art("series/cabin/core"+str(i)))
 for i in 6:decor.append(g.view82.load_art("series/cabin/relic"+str(i)))
 space=g.view82.load_art("series/cabin/rift")
func init_rooms(h):
 if not h.get("rooms") is Array or h.rooms.size()!=6:
  h.rooms=[]

  for i in 6:h.rooms.append({"level":1,"items":START93[i]+[-1,-1],"bond":0,"next":0.0})
 for a in h.rooms:
  a.level=clampi(int(a.level),1,3)
  a.bond=clampi(int(a.bond),0,100)
  for j in 5:a.items[j]=clampi(int(a.items[j]),-1,11)
 h.rooms[1].level=h.tier
func enter(i):
 undo93.clear()
 room=i
 mode92=0
 rack=false
 speech=""
 speaker=-1
 spot=0
 catalog=0
 g.focus82=-1
func back():
 if mode92!=0:
  rack=false
  view(0)
 elif room>=0:
  var prev=room
  enter(-1)
  g.focus82=prev
 else:return false
 return true
func view(n):
 mode92=n
 speech=""
 g.focus82=-1
func upgrade_room():
 if room<0 or g.paused:return
 var h=g.s.home90
 var a=h.rooms[room]
 if a.level>=3:return
 if room==1:
  act(5)
  a.level=h.tier
 else:
  if g.s.inv[7]<4*a.level:return
  g.s.inv[7]-=4*a.level
  a.level+=1
 g.save_game()
func put_piece(i):
 if room<0 or mode92!=1 or g.paused:return
 var a=g.s.home90.rooms[room]
 if spot>=2+a.level:return
 a.items[spot]=i
 g.save_game()
func talk(i):
 speaker=i
 mode92=2
 var a=g.s.home90.rooms[i]
 speech=TALK[i][int(g.s.clock/11)%2]
 if not g.paused and a.next<=0 and a.bond<100:
  a.bond=mini(100,a.bond+5)
  a.next=60
  speech+="   亲密 +5"
  g.save_game()
func resident(i):
 if g.s.home90.has("post98"):
  var crew=g.east.camp.team(i)
  return crew[0] if crew.size() else -1
 # Visiting residents follow a shared schedule. Crew on duty are absent.
 if i==3 and g.s.crew==1:return -1
 if i==0 and g.s.friend<20:return -1
 if i==2 and not g.s.radio90.get("met",false):return -1
 return i
func feature(i):
 if i==0 or i==2:view(3)
 elif i==3:g.page(1)
 elif i==5:g.page(8)
 else:
  view(3)
  rack=i==4
func choose_spot(j):spot=j
func render_room(i,r,full):
 var h=g.s.home90
 var a=h.rooms[i]
 var w=r.size.x
 var y=r.position.y
 var x=r.position.x
 var height=r.size.y
 var floor_y=y+height*0.89
 g.ui.draw_texture_rect(layouts[i],r,false)
 for lvl in range(1,a.level):
  var lamp=x+w*(0.22 if lvl==1 else 0.78)
  g.skin.light(lamp,y+height*0.16,w*0.31,height*0.54,g.BRASS,0.39)
  if full:g.skin.star(lamp,y+height*0.11,height*0.041,g.BRASS)
 for j in range(2+a.level):
  var xx=x+w*[0.16,0.49,0.84,0.325,0.665][j]
  var bounds=Rect2(xx-w*0.078,floor_y-height*0.48,w*0.156,height*0.48)
  var item=a.items[j]
  if item>=0:
   var tex=decor[item]
   var scale_factor=minf(bounds.size.x/tex.get_width(),bounds.size.y/tex.get_height())
   var size=tex.get_size()*scale_factor
   g.ui.draw_texture_rect(tex,Rect2(Vector2(xx-size.x/2,floor_y-size.y),size),false)
   if full and mode92==0 and item>=6:
    var hit=Rect2(xx-size.x/2,floor_y-size.y,size.x,size.y)
    g.skin.gem(xx,hit.position.y-8,4,g.BRASS)
    if g.hot(hit):g.skin.edge(hit.grow(2),g.BRASS)
    g.bind_hit(hit,inspect93.bind(item-6),KEEPS[item-6]+"  ·  查看来历")
  if full and mode92==1:
   g.skin.pad(bounds,Color("ffc27522") if spot==j else Color("140d1a45"),g.BRASS if spot==j else g.ASH,5)
   if spot==j:g.skin.edge(bounds,g.BRASS)
   if item<0:g.ui_type(xx,floor_y-53,"＋",25,g.IVORY,true,0.5)
   g.bind_hit(bounds,choose_spot.bind(j),"位置 %d"%(j+1))
 if full and mode92==1:return
 var actor=resident(i)
 var time=0.0 if g.reduced else g.s.clock
 if actor>=0:
  var cx=x+w*(0.33+(0.032 if full else 0.025)*sin(time*0.14+i*2))
  var area=Rect2(cx-height*0.185,floor_y-height*0.59,height*0.37,height*0.66)
  var tex=people[ACTORS[actor]]
  var size=tex.get_size()*minf(area.size.x/tex.get_width(),area.size.y/tex.get_height())
  g.shadow(g.ui,Vector2(cx,area.end.y-2),height*0.116,height*0.023)
  var foot=Vector2(cx-size.x/2,area.end.y-size.y)
  g.ui.draw_texture_rect(tex,Rect2(foot.round(),size.round()),false)
  if full and mode92==0:
   g.bind_hit(area,talk.bind(actor),"和"+NAMES[actor]+"聊聊")
  if h.has("post98"):
   var workers=g.east.camp.team(i)
   if workers.size()>1:
    var mate=workers[1]
    var mx=x+w*0.445
    var other=Rect2(mx-height*0.16,floor_y-height*0.57,height*0.32,height*0.61)
    g.shadow(g.ui,Vector2(mx,other.end.y-1),height*0.102,height*0.023)
    g.stamp83(g.ui,people[ACTORS[mate]],other.position.x,other.position.y,other.size.x,other.size.y)
    if full and mode92==0:g.bind_hit(other,talk.bind(mate),"和"+NAMES[mate]+"聊聊")
 if full and mode92==0:
  var driver_x=x+w*0.71
  var tall=height*0.59
  g.shadow(g.ui,Vector2(driver_x,floor_y+2),tall*0.17,3)
  g.profiles.person(g.ui,g.profiles.clean(g.s.get("driver95",[])),driver_x,floor_y-tall+2,tall)
 if i>=3 and g.east.forge.level(i-3)>0:
  var q=i-3
  var bench=Rect2(x+w*0.83,floor_y-height*0.4,height*0.40,height*0.4)
  g.skin.light(bench.get_center().x,bench.get_center().y,height*0.5,height*0.43,g.east.forge.HUE[q],0.32)
  g.east.forge.icon(g.ui,q,g.east.forge.level(q),bench)
  if full and mode92==0:g.bind_hit(bench,g.east.forge.enter,g.east.forge.NAMES[q])
 if i in [1,3,4,5]:
  var target=Rect2(x+w*0.55,floor_y-height*0.33,height*0.42,height*0.36)
  g.cabin.picture(g.ui,"machines" if i in [1,4] else "cargo",[0,2,0,3,0,1][i],target,true)
  if full and mode92==0:g.bind_hit(target,feature.bind(i),["","生产管理","","制造台","车载设备","驾驶员治疗"][i])
 if i==(0 if h.pet and not h.ride else 2):
  var target=Rect2(x+w*0.589,floor_y-height*0.31,height*0.42,height*0.37)
  g.cabin.picture(g.ui,"wrench" if h.dog else "wheat",3 if i==0 else (1 if fposmod(time,4)<0.24 else 0),target,true)
  if full and mode92==0:g.bind_hit(target,view.bind(3),"看看小狗")
func draw():
 var h=g.s.home90
 if mode92==6:
  g.east.forge.draw()
  return
 if mode92==5:
  g.east.camp.draw_roster()
  return
 if mode92==3:
  draw_production()
  g.slab(Rect2(245,90,122,32),back,"返回家园",false,true,"left",14)
  return
 if room<0:
  hub93(h)
  return
 g.cabin.panorama(g.ui,"aurora" if _night() else "sunset",Rect2(18,76,924,509))
 g.box(g.ui,18,76,924,509,Color("110c1ad9"))
 var a=h.rooms[room]
 g.slab(Rect2(32,86,113,36),enter.bind(-1),"总览",false,true,"left",14)
 g.ui_type(164,113,ROOMS[room]+"    Lv.%d"%a.level,20,g.IVORY,true)
 if mode92==1:
  var locked=room==1 and g.s.lv<a.level*3
  var label="已满级" if a.level==3 else ("需车 Lv.%d"%(a.level*3) if locked else "扩建  ·  %d 零件"%(4*a.level))
  g.ui_type(468,111,"零件 ×%d"%g.s.inv[7],14,g.BRASS,true)
  g.slab(Rect2(595,86,171,36),upgrade_room,label,false,not locked and not g.paused and a.level<3 and g.s.inv[7]>=a.level*4,"up",14,"每级增加一个摆放位置")
 if mode92==0:g.slab(Rect2(598,86,159,36),g.east.camp.open_roster.bind(room),"安排工作",true)
 if mode92 in [0,1]:
  g.slab(Rect2(768,86,155,36),view.bind(0 if mode92==1 else 1),"完成装饰" if mode92==1 else "布置与扩建",mode92==1,true,"",15)
 g.box(g.ui,30,429,900,155,g.COAL)
 render_room(room,Rect2(30,133,900,296),true)
 if mode92==1:
  g.ui_type(42,459,"已暂停，继续旅程后可以摆放家具。" if g.paused else "先点房内位置，再选家具。基础家具可自由使用。",15,g.IVORY,true)
  g.slab(Rect2(625,433,165,31),preset93,"撤销主人布置" if undo93.has(room) else "主人布置",false,not g.paused,"",14,"仅更换前三件家具")
  for i in 6:
   var id=i+catalog*6
   var r=Rect2(40+i*128,469,119,99)
   g.skin.pad(r,g.COAL,g.BRASS if a.items[spot]==id or g.hot(r) else g.IRON)
   g.stamp83(g.ui,decor[id],r.position.x+12,474,95,65)
   g.ui_type(r.position.x+60,559,PIECES[i] if not catalog else KEEPS[i],14,g.IVORY,true,0.5)
   if not g.paused:g.bind_hit(r,put_piece.bind(id))
  g.slab(Rect2(811,471,105,42),catalog93,"基础家具" if catalog else "私人收藏")
  g.slab(Rect2(811,523,105,42),put_piece.bind(-1),"收起",false,not g.paused and a.items[spot]>=0)
 elif mode92==4:
  g.stamp83(g.ui,decor[6+story_index],41,442,112,121)
  g.ui_type(171,475,NAMES[story_index]+"的"+KEEPS[story_index],19,g.BRASS,true)
  g.ui_type(171,517,STORY[story_index],15,g.IVORY)
  g.slab(Rect2(788,478,124,42),view.bind(0),"收起")
 elif mode92==2:
  g.stamp83(g.ui,people[ACTORS[speaker]],38,440,108,131)
  g.ui_type(169,477,NAMES[speaker]+"    ·    亲密 %d"%h.rooms[speaker].bond,18,g.BRASS,true)
  g.ui_type(169,521,speech,16,g.IVORY)
  g.slab(Rect2(784,486,130,42),view.bind(0),"结束交谈")
 else:
  g.ui_type(46,473,["窗边的小窝","种植与收获","旅途中的歇脚处","修补与制造","发电与净水","照料驾驶员"][room],20,g.BRASS,true)
  var who=resident(room)
  var op=g.east.camp
  var status=op.GOODS[room]+"  %d 批    "%h.post98.store[room]+op.progress(room)
  if who<0:status+="    ·    可在排班调入居民"
  else:status+="    ·    产速 %d%%"%roundi(op.efficiency(room)*100)
  g.ui_type(46,521,status,15,g.ASH)
  if who>=0:g.slab(Rect2(535,480,175,44),talk.bind(who),"和"+NAMES[who]+"聊聊")
  g.slab(Rect2(726,480,188,44),feature.bind(room),["宠物互动","温室生产","宠物互动","进入制造台","管理设备","治疗与补给"][room])

const START93=[[4,6,2],[3,7,-1],[5,8,0],[9,-1,1],[-1,10,5],[2,11,3]]
const DOCK94=[[86,99],[548,119],[32,253],[592,271],[92,410],[539,423]]
const KEEPS=["观星镜","异星花","旧车模型","熔火砧","等离子球","基因灯"]
const STORY=["镜筒上刻着两个日期。一个是出发那天，另一个还没到。","花瓣上的水珠向上飘。小林用它记下了这里的第一场雨。","车门上的蓝路牌能掀开，背面写着扳手第一次坐车的里程。","老葛留下的第一道锤印还在发热。靠近时能听见第二下。","小满说，光丝每跳一次，就有一辆失联的车找到了方向。","两条光带一直绕着彼此。苏医生说那是她和妹妹的心跳。"]
var cores=[]
var space
var story_index=-1
var catalog=0
func inspect93(i):
 story_index=i
 mode92=4
 g.focus82=-1
func catalog93():
 catalog=1-catalog
 g.focus82=-1
# Rails sit behind the cabins. Only the active threshold lights up.
func rail94(i,x,y):
 var side=-1 if i%2==0 else 1
 var start=Vector2(x+(345 if side<0 else -7),y+116)
 var joint=Vector2(480+side*22,328)
 var cable=PackedVector2Array()
 for j in 25:
  var u=j/24.0
  var p=start.lerp(joint,u)
  p.y+=4*u*(1-u)*(34 if i<4 else 15)
  cable.append(p.round())
 g.ui.draw_polyline(cable,Color("100f1c"),5)
 g.ui.draw_polyline(cable,Color("71605a"),1)

func shell97(i,x,y,on):
 g.ui.draw_texture_rect(hulls97[i],Rect2(x-18,y-30,374,164),false)
 if on:
  g.box(g.ui,x+104,y+112,130,2,g.BRASS)
  for dx in [-4,342]:
   g.skin.light(x+dx,y+27,30,23,g.BRASS,0.64)
   g.skin.light(x+dx,y+107,26,20,g.BRASS,0.5)
 if g.s.home90.rooms[i].level>1:
  for n in g.s.home90.rooms[i].level-1:
   g.box(g.ui,x+160+n*13,y+129,8,2,g.BRASS)

func hub93(h):
 var total=0
 for a in h.rooms:total+=a.level-1
 var tier=mini(5,int(total*0.45))
 g.ui.draw_texture_rect(space,Rect2(0,62,960,537),false)
 g.box(g.ui,0,62,960,537,Color("080d244f"))
 g.skin.mist(Rect2(0,450,960,149),Color("0a0c1800"),Color("0a0c18fb"))
 for i in 6:rail94(i,DOCK94[i][0],DOCK94[i][1])
 var op=g.east.camp
 var a=h.post98
 var info="已恢复 %d / 6 舱    ·    选择房间或安排工作"%a.open.count(true)
 if a.open.count(true)==0:info="到第一座服务站领取补给，接小林上车。"
 for i in 6:
  var x=DOCK94[i][0]
  var y=DOCK94[i][1]
  var r=Rect2(x,y,338,111)
  var hit=Rect2(x-5,y-4,348,125)
  var on=g.hot(hit) or g.focus82==g.desk_hits.size()
  if not a.open[i]:
   g.ui.draw_texture_rect(layouts[i],r,false,Color("454353"))
   g.box(g.ui,x,y,338,111,Color("080c19ac"))
   g.ui.draw_texture_rect(hulls97[i],Rect2(x-18,y-30,374,164),false,Color("84809a"))
   g.ui_type(x+169,y+44,ROOMS[i]+"   /   待修复",16,g.ASH,true,0.5)
   g.ui_type(x+169,y+76,op.CLUE[i],15,g.BRASS if on else g.IVORY,false,0.5)
   if on:info="接回"+NAMES[i]+"，这里就能生产"+op.GOODS[i]
   g.bind_hit(hit,clue98.bind(i),"接回"+NAMES[i]+"  ·  "+op.CLUE[i])
   continue
  render_room(i,r,false)
  shell97(i,x,y,on)
  var count=a.store[i]
  var ready=count>0
  var status=op.progress(i)
  var label=op.GOODS[i]+("  ×%d"%count if ready else "  "+status)
  var width=g.strong.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24
  g.box(g.ui,x+330-width,y+6,width,24,Color("131421ed"))
  g.ui_type(x+318,y+23,label,14,g.JADE if ready else g.IVORY,true,1)
  if ready:g.skin.light(x+330-width,y+17,31,31,g.JADE,0.4)
  var pct=1.0 if count>=op.cap(i) else a.work[i]/op.SECONDS[i]
  g.box(g.ui,x+21,y+112,296*pct,2,g.JADE)
  if on:
   var here=[]
   for worker in op.team(i):here.append(NAMES[worker])
   info="%s  Lv.%d    %s    %s"%[ROOMS[i],h.rooms[i].level,"、".join(here) if here.size() else "无人值班",status]
  g.bind_hit(hit,enter.bind(i))
 var nucleus=Rect2(424,270,112,116)
 var focus=g.hot(nucleus) or g.focus82==g.desk_hits.size()
 if focus:
  info="空间核   %d 阶      已扩建 %d / 12      管理生产"%[tier+1,total]
  g.skin.light(480,328,150,150,g.BRASS,0.25)
 var dy=0 if g.reduced or g.paused else roundi(2*sin(g.menu_clock*1.4))
 g.stamp83(g.ui,cores[tier],428,276+dy,104,104)
 g.bind_hit(nucleus,view.bind(3))
 if g.menu_clock<op.until:info=op.note
 g.ui_type(24,579,info,14,g.IVORY)
 if a.open[3]:
  g.slab(Rect2(376,554,126,35),g.east.forge.enter,"守卫工坊",g.east.forge.available(),true,"",14,"用守卫的图纸组装车载设备")
 g.slab(Rect2(511,554,131,35),op.open_roster,"居民排班",false,true,"",15)
 g.slab(Rect2(650,554,129,35),view.bind(3),"宠物与生产",false,true,"",14)
 g.slab(Rect2(787,554,151,35),op.collect,"收取  × %d"%op.count(),op.count()>0,op.count()>0)

func clue98(i):
 if i==2:g.page(6)
 elif i in [3,4,5]:
  g.page(9)
  g.east.select([3,4,5].find(i))
 else:
  g.desk.hide()
  g.say(g.east.camp.CLUE[i])

var undo93={}
func preset93():
 if room<0 or mode92!=1 or g.paused:return
 var slots=g.s.home90.rooms[room].items
 if undo93.has(room):
  for j in 3:slots[j]=undo93[room][j]
  undo93.clear()
 else:
  undo93[room]=slots.slice(0,3)
  for j in 3:slots[j]=START93[room][j]
 g.save_game()
