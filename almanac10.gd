extends RefCounted
const PAPER=Color("fff0d6")
const GOLD=Color("ffbc52")
const DIM=Color("c6bdaf")
const SKY=Color("89dfc1")
const RED=Color("ff876b")
const INK=Color("10111a")
const RULE=Color("514944")
const DUN=Color("282731")
const POS=[Vector2(105,338),Vector2(221,260),Vector2(339,330),Vector2(399,196),Vector2(502,357),Vector2(249,443),Vector2(136,190),Vector2(381,444)]
const WORLD=[Vector2(97,368),Vector2(168,257),Vector2(261,318),Vector2(356,183),Vector2(423,344),Vector2(516,241)]
const MARK=["wheel","radio","bench","scope","gate","bus","scope","pouch"]
var b
var g
var art
var log_scroll=0
func init(owner):
 b=owner
 g=b.g
 art=b.battle.view

func text(x,y,words,size=15,color=PAPER,bold=false,align=0.0):
 g.ui_type(x,y,words,size,color,bold,align)
func line(x,y,w,col=RULE):
 g.box(g.ui,x,y,w,1,col)
func ink(r,color=INK):
 g.ui.draw_rect(r,color)
func button(x,y,w,h,word,fn,primary=false,enabled=true,mark="",sz=15,hint=""):
 g.slab(Rect2(x,y,w,h),fn,word,primary,enabled,mark,sz,hint)
func label(n,x,y,words,size=15,c=PAPER,bold=true,align=0.0):
 if n==g:g.label82(x,y,words,size,c,align,bold)
 else:text(x,y,words,size,c,bold,align)
func badge(n,i,x,y,sz,tint=Color.WHITE):
 g.cockpit.cut(n,"part" if i<9 else "prize",i if i<9 else i-9,Vector2(x,y),sz,tint)
func fit(x,y,words,width,sz=15,c=PAPER,bold=false,align=0.0):
 var font=g.strong if bold else g.font
 while sz>12 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:sz-=1
 text(x,y,words,sz,c,bold,align)
func prose(x,y,words,width,sz=15,c=PAPER,pitch=25):
 var row=""
 for ch in words:
  if g.font.get_string_size(row+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width and ch not in "，。？！、：”":
   text(x,y,row,sz,c)
   y+=pitch
   row=""
  row+=ch
 text(x,y,row,sz,c)
 return y+pitch

# Inventory art takes the upper-left corner. Cockpit atlas tiles use a centre.
func gift_icon(slot,x,y,size=28,preview=true):
 var p=Vector2(x,y)
 match slot[0]:
  "item":g.item_art(slot[1],x-size*0.5,y-size*0.5,size,size)
  "mod":
   if preview and b.rack.level(slot[1])>=5:g.cockpit.icon(g.ui,"chip",p,size)
   else:badge(g.ui,slot[1],x,y,size)
  "stock":g.cockpit.cut(g.ui,"prize",6+slot[1],p,size)
  "kit":g.cockpit.icon(g.ui,"repair",p,size)
  "intel":g.cockpit.icon(g.ui,"map",p,size)
  "support":g.cockpit.icon(g.ui,"bus",p,size)
  "perk":g.cockpit.cut(g.ui,"prize",slot[1],p,size)
  "mark":g.cockpit.icon(g.ui,slot[1],p,size)

func gift_row(id,x,y):
 var j=b.journal
 var claimed=b.row().claims[id]
 var cursor=x
 for item in j.rewards(id):
  var title=j.gift_label(item,not claimed)
  var width=ceili(g.strong.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+47
  var bounds=Rect2(cursor,y-21,width,42)
  var hover=g.hot(bounds)
  ink(bounds,Color("263235") if hover else Color("1d242a"))
  gift_icon(item,cursor+19,y,28,not claimed)
  text(cursor+37,y+5,title,14,SKY if not claimed else DIM,true)
  if hover:
   match item[0]:
    "support":g.hover_tip="车队参战，每 4 km 再送一次弹药和能源"
    "mod":g.hover_tip=b.rack.INFO[item[1]][0]+"    满阶后转为 5 份碎料"
    "stock":g.hover_tip="战斗用品    "+b.rack.BENEFIT[item[1]]
    "kit":g.hover_tip="在状态页按需维修车体"
    "intel":g.hover_tip="攒满路况情报，地图上就能挑战关口"
    _:g.hover_tip=g.info(item[1])
  cursor+=width+9

# A route suggestion can only navigate. Spending energy, changing equipment
# and starting a fight require their own explicit action on the destination.
func map_step():
 var j=b.journal
 var node=b.recommended()
 var s=g.s
 var tracked=b.data().pinned
 if j.ready(tracked) or (not tracked and not b.won(b.area()) and j.ready_count()>0):
  return ["有回信，去任务手册收下回礼","看回信",b.open_log]
 if b.won(b.area()) and b.data().pinned==0:
  if b.area()<5:return ["已通关，下一站是"+b.REGIONS[b.area()+1],"看东行路线",j.travel_to.bind(0)]
  return ["六区已通车，翻看返程明信片","看明信片",b.film.coast]
 if s.event not in ["","入口"]:return ["先回到公路，处理眼前的事件","回公路",b.back_to_road]
 if g.paused:return ["回公路按空格，继续行驶","回公路",b.back_to_road]
 if s.inv[11]<=0 or b.blocked(node)=="能源不足":return ["能源不足，到车况页补给","看车况",g.go90.bind(8)]
 if not node:
  var goal="沿公路前进，收集路况情报"
  if s.n==0:goal="回公路，靠近橙色补给箱按 E"
  elif s.n==1:goal="回公路，等雾犬扑击时按 E"
  elif s.n==2:goal="到服务站按 E，接小林上车"
  elif b.data().pinned==4:goal="敌人扑击前按 E，完成反制"
  elif not b.row().post:goal=b.blocked(1)+"，去"+b.name_at(1)
  elif b.data().pinned==3:goal=j.rescue_condition()
  return [goal,"继续行驶",b.back_to_road]
 var name=b.name_at(node)
 var goal=["","清理","搜寻","清理","挑战","护送","追缉","试试"][node]+name
 if node==5:goal="接应"+j.NAMES[b.area()]+"的车队"
 if node==4:goal="去"+name+"，击败"+b.BOSS[b.area()]
 if node==b.spot:
  if b.blocked(node)=="需武器和弹药":goal="先准备武器与弹药，再去"+name
  return [goal,"",b.pick.bind(node,true)]
 return [goal,"定位路标",b.pick.bind(node,true)]

func next_step_card():
 var step=map_step()
 var r=Rect2(23,545,551,43)
 var locate=step[1]!=""
 ink(r,Color("342c28") if locate and g.hot(r) else Color("25232a"))
 g.box(g.ui,23,545,3,43,GOLD)
 text(39,572,"下一步",14,GOLD,true)
 fit(101,572,step[0],345 if locate else 460,14,PAPER,true)
 if locate:
  text(554,572,step[1]+"  →",14,GOLD,true,1)
  g.bind_hit(r,step[2],step[0])

func header(title,subtitle,mark):
 var n=g.ui
 ink(Rect2(0,62,960,537),Color("151720"))
 g.skin.mist(Rect2(0,62,960,82),Color("362c294d"),Color("10111900"))
 g.cockpit.icon(n,mark,Vector2(43,99),36)
 text(72,106,title,19,PAPER,true)
 text(213,104,subtitle,14,DIM)
 line(27,129,906)

func dot_route(a,z,open):
 var length=a.distance_to(z)
 var pts=PackedVector2Array()
 for j in 31:
  var u=j/30.0
  pts.append((a.lerp(z,u)+Vector2(8*sin(9*u),-10*sin(u*PI))).round())
 g.ui.draw_polyline(pts,Color("211b1bdb"),6,true)
 if open:g.ui.draw_polyline(pts,Color("f3b347"),2.5,true)
 else:
  for j in range(0,30,3):g.ui.draw_line(pts[j],pts[j+1],Color("dfcab5ab"),2.2,true)

func map_screen():
 var n=g.ui
 var a=b.area()
 var d=b.data()
 var world=b.world
 var card=b.chart if world else b.spot
 var title="东行图" if world else b.REGIONS[a]
 header(title,"选择已通车的地区，东行或回访" if world else "行车、清敌攒情报   →   打通关口   →   东行","map")
 for j in 3:
  var x=515+94*j
  var res=[11,12,6][j]
  var r=Rect2(x,82,92,36)
  g.item_art(res,x,84,31,31)
  var word=("%.1f"%g.s.inv[11] if j==0 else ("∞" if j==2 and g.unique_effect(1) else str(g.s.inv[res])))
  fit(x+36,105,word,55,15,PAPER,true)
  if g.hot(r):g.hover_tip=["剩余能源","尾弩弩箭","机枪子弹"][j]
 button(811,80,126,39,"本区详图" if world else "世界地图",b.set_world.bind(not world),false,true,"compass",14)
 var cart=Rect2(22,141,552,363)
 art.bg(n,"map" if world else "region"+str(a),cart,0.45)
 ink(cart,Color("14171d3b"))
 g.skin.mist(Rect2(22,431,552,73),Color("0c131900"),Color("121520da"))
 n.draw_rect(cart,Color("a58e68"),false,1.0)
 # Creased paper, a simple north needle and a plotted rather than abstract node list.
 for x in [200,393]:
  g.box(n,x,142,1,361,Color("2b211d4f"))
  g.box(n,x+1,142,1,361,Color("f9e6ad33"))
 for y in [321]:
  g.box(n,23,y,550,1,Color("382e243a"))
  g.box(n,23,y+1,550,1,Color("ffeabe26"))
 var pins=WORLD if world else POS
 for j in range(1,6 if world else 5):
  dot_route(pins[j-1],pins[j],b.accessible_region(j) if world else b.accessible(j))
 if not world:
  dot_route(pins[0],pins[5],b.journal.rescue_ready() or b.row().escort)
  dot_route(pins[5],pins[4],b.won(a))
  dot_route(pins[1],pins[6],b.hunt.ready())
  dot_route(pins[2],pins[7],b.delivery.unlocked(0))
 if world:
  for j in 6:
   map_pin(pins[j],j,b.REGIONS[j],b.accessible_region(j),j==card,b.won(j),"city" if j!=a else "compass")
 else:
  for j in 8:
   var name=b.name_at(j)
   if j==6:name="悬赏" if not b.hunt.ready() else "可追缉"
   if j==0:name="公路巡猎" if b.row().post or b.won(a) else "行车路线"
   if j==7:name="急送"
   var done=[false,b.row().post>0,b.row().shops>0,b.row().dens>0,b.won(a),b.row().escort>0,false,b.row().freight[2]>0][j]
   var enabled=b.delivery.unlocked(0) if j==7 else b.accessible(j)
   map_pin(pins[j],j,name,enabled or done,j==card,done,MARK[j])
 g.cockpit.icon(n,"compass",Vector2(61,186),48)
 text(60,158,"N",12,PAPER,true,0.5)
 if not world:text(550,485,"%.2f km"%b.row().km,14,PAPER,true,1)
 if world:
  for j in 6:
   var p=Vector2(69+86*j,546)
   var done=b.won(j)
   g.cockpit.cut(n,"prize",j,p,49,Color.WHITE if done else Color("756763"))
   if b.chart==j:g.skin.edge(Rect2(p.x-26,p.y-26,52,52),GOLD)
   if done:g.skin.icon("check",p.x+22,p.y+19,16,SKY)
   g.bind_hit(Rect2(p.x-36,p.y-32,72,65),b.inspect.bind(j),b.GIFTS[j]+"    "+b.BENEFIT[j])
  world_note(card)
  return
 var found=b.signal_count()
 var need=b.need(a)
 var tint=SKY if b.seen_gate() else GOLD
 text(24,529,"路况情报",14,PAPER,true)
 g.box(n,97,521,258,5,RULE)
 g.box(n,97,521,258*b.progress(),5,tint)
 text(372,529,"关口已定位" if b.seen_gate() else "%d / %d"%[found,need],14,tint,true)
 text(572,529,"伤害 ×%.2f"%b.battle.mastery(),13,DIM,false,1)
 if g.hot(Rect2(23,508,550,34)):
  g.hover_tip="每公里 +2 情报，清理据点和完成委托也能加快定位关口。"
  if b.decoy.open():g.hover_tip+="  鸣笛 Z    最佳无损 %d / 5"%b.row().clean
 next_step_card()
 if card==7:b.delivery.view.panel()
 elif card==6:b.hunt.screen()
 else:local_note(card)

func map_pin(p,id,title,available,on,done,mark):
 var r=Rect2(p.x-45,p.y-25,90,80)
 var hot=g.hot(r)
 var c=GOLD if on or hot else (SKY if done else (PAPER if available else Color("b6a899")))
 g.ui.draw_circle(p+Vector2(0,3),24,Color("150f18aa"))
 g.ui.draw_circle(p,22,Color("130f17"))
 g.ui.draw_arc(p,21,0,TAU,36,c,2,true)
 if on:
  var amp=0.45 if g.reduced else 0.5+0.5*sin(g.menu_clock*4)
  g.ui.draw_arc(p,25+2*amp,0,TAU,36,Color(GOLD,0.5+amp*0.38),1.8,true)
  g.skin.light(p.x,p.y,80,69,GOLD,0.30)
 if not b.world and id==b.recommended() and not (b.won(b.area()) and not b.data().pinned):
  g.cockpit.cut(g.ui,"signal",6,p+Vector2(-20,-15),24)
 if mark=="city":
  g.cockpit.cut(g.ui,"beacons",id+3,p,33,Color.WHITE if available else Color("928787"))
  if not available:
   g.ui.draw_circle(p+Vector2(16,-14),9,INK)
   g.skin.icon("lock",p.x+16,p.y-14,13,DIM)
 elif id==7 and (available or on or hot):b.delivery.view.sprite(g.ui,3,p.x,p.y,34)
 elif available or on or hot:g.cockpit.icon(g.ui,mark,p,32)
 else:g.skin.icon("lock",p.x,p.y,18,c)
 var size=14 if title.length()<7 else 13
 var w=maxf(68,g.strong.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+16)
 var x=clampf(p.x,26+w*0.5,570-w*0.5)
 ink(Rect2(round(x-w/2.0),p.y+25,w,24),Color("1a1921f6"))
 text(x,p.y+42,title,size,c,true,0.5)
 if done:
  g.ui.draw_circle(p+Vector2(16,-14),9,Color("142122"))
  g.skin.icon("check",p.x+16,p.y-14,13,SKY)
 var note=title
 if not available:note=b.can_travel(id) if b.world else b.blocked(id)
 elif not b.world:note=["调整黑雾浓度" if b.row().post or b.won(b.area()) else "查看本区路线","据点与招募","定向搜寻防护组件","定向搜寻火力组件","守关首领","护送委托","锁定战利品并追缉","换道收集物资，送到等车的人手里   L"][id]
 g.bind_hit(r,b.inspect.bind(id) if b.world else b.pick.bind(id,true),note)

func world_note(i):
 var n=g.ui
 var allowed=b.accessible_region(i)
 var done=b.won(i)
 var z=b.data().zones[i]
 var r=Rect2(596,141,340,169)
 art.bg(n,art.ART[i],r,0.5)
 g.skin.mist(r,Color("14101b00"),Color("10101df3"))
 art.king(n,i,Vector2(827,294),0,0.46 if art.MACHINES[i]!="" else 0.62)
 ink(Rect2(596,153,74,27),Color("191720db"))
 text(609,173,"第"+b.NUM[i]+"章",15,GOLD,true)
 text(608,286,b.REGIONS[i],21,PAPER,true)
 text(599,346,b.TITLES[i],19,PAPER,true)
 if done and i==5:
  button(779,320,156,42,"东岸来信",b.film.coast.bind(2),not b.film.seen(18),not g.combat(),"mail",14,"翻阅返程明信片")
 text(598,379,"守关    "+b.BOSS[i],15,RED,true)
 prose(599,412,b.journal.WORLD[i] if done else b.MSG[i][1],330,14,DIM,22)
 g.cockpit.cut(n,"prize",i,Vector2(615,474),30)
 fit(640,478,("已通车  ·  最快 %.1f 秒"%z.best) if done else ("通车奖励　"+b.GIFTS[i]),288,13,SKY,true)
 var reason=b.can_travel(i)
 var label="查看本区" if i==b.area() else ("前往"+b.REGIONS[i] if reason=="" else reason)
 button(598,519,338,55,label,b.travel.bind(i),allowed,reason=="","turn" if allowed else "lock",15)

# Before difficulty selection unlocks, the road panel teaches how this
# region opens up. The same pin becomes the difficulty control after the post.
func first_route():
 var n=g.ui
 var a=b.area()
 var r=Rect2(596,141,340,161)
 art.bg(n,art.scenery(1,a),r,0.52)
 g.skin.mist(r,Color("13142100"),Color("0d101bea"))
 ink(Rect2(596,153,89,27),Color("191720db"))
 text(609,173,"本区路线",14,GOLD,true)
 fit(610,279,"前往"+b.name_at(1),302,19,PAPER,true)
 var goal=b.blocked(1)
 var need="入口就在前面" if goal=="" else goal
 if goal=="需武器和弹药":need="先准备武器和弹药"
 var lines=[
  ["wheel",need,"到入口按 E 可免费挑战，也能从地图出发。"],
  ["post","清理据点","开放急送，攒够足迹还能接悬赏。"],
  ["gate","收集情报，打通"+b.GATES[a],"击退追兵、完成委托都能加快进度。"]]
 for j in 3:
  var y=335+64*j
  var info=lines[j]
  g.cockpit.icon(n,info[0],Vector2(614,y+5),28)
  fit(642,y,info[1],289,15,GOLD if not j else PAPER,true)
  fit(642,y+23,info[2],293,13,DIM)
 button(596,525,340,48,"查看"+b.name_at(1),b.pick.bind(1,true),false,true,"map",14,"查看驻守敌人、消耗与首通回报")

func local_note(i):
 if i==0 and not b.row().post and not b.won(b.area()):
  first_route()
  return
 var a=b.area()
 var n=g.ui
 var r=Rect2(596,141,340,161)
 var fee=b.price(i)
 var site=b.SITE[a]
 var post=i==1 and site>=0
 var name=b.name_at(i)
 if i==0:g.view82.sky(n,a,r)
 else:art.bg(n,art.scenery(i,a),r,0.52)
 g.skin.mist(r,Color("1c0e1705"),Color("12121bea"))
 if i==4:art.king(n,a,Vector2(825,286),0,0.46 if art.MACHINES[a]!="" else 0.61)
 if post:g.east.view.draw_king(n,site,Vector2(839,277),0,0.58)
 if i==5:
  if a==0:n.draw_texture_rect(art.pics.driver,Rect2(827,151,93,93),false)
  else:g.habitat.portrait(n,[1,4,0,5,3,2][a],Rect2(827,151,93,93))
 if i in [2,3]:art.sprite(n,"mauler" if i==2 else "chain",Vector2(842,268),0,0.48)
 var tag=["沿途","据点","搜寻","狩猎","首领","护送"][i]
 ink(Rect2(596,153,59,27),Color("191720db"))
 text(609,173,tag,14,GOLD,true)
 var ww=300 if i!=4 else 142
 fit(610,281,"公路巡猎" if i==0 else name,ww,20,PAPER,true)
 var desc=["浓雾带来更多追兵和战利品。清理据点后可调整浓度。","击退三波追兵，恢复当地的无线电。","拆车熊重击前按 E。这里更容易找到防护和节油组件。","雾犬成群围攻。用溅射武器一起对付前后两排。",b.GUIDE[a],b.journal.BEFORE[a]][i]
 var reward=["沿途可拾取补给箱","随机模组与情报","可得护板、制动盘等","可得弹仓、线圈等","首通解锁 "+b.GIFTS[a],"维修包 ×2，另有护送回礼"][i]
 var icons=[[["mark","pouch"],["item",7]],[["item",7],["item",8]],[["mod",2],["mod",4]],[["mod",1],["mod",3]],[["perk",a]],[["kit",0],["support",0]]][i]
 if post:
  desc=g.east.ADVICE[site]
  var first=g.s.east98.clears[site]==0
  icons=[["item",7],["item",8]]
  reward=g.east.HELPS[site] if first else ("史诗以上装备、零件与核心" if g.east.hard else "稀有以上装备、零件与核心")
 if i==4 and b.won(a):
  reward="复战可得 "+b.rack.PARTS[a+9]+"与装备"
  icons=[["mod",a+9]]
 var detail=["黑雾浓度","驻守敌人","拆车熊","拖链鬣狗",b.BOSS[a],b.journal.NAMES[a]][i]
 if post:detail=g.east.BOSS[site]
 text(598,333,detail,16,PAPER,true)
 if i!=0:text(933,333,"免能源" if fee<=0 else "能源 −%.2f"%fee,13,GOLD,false,1)
 prose(598,363,desc,334,14,DIM,21)
 for j in icons.size():gift_icon(icons[j],611+j*34,419,28,false)
 fit(601+icons.size()*34,424,reward,332-icons.size()*34,14,SKY,true)
 if i==0:
  for j in 4:
   var enabled=(not j or b.row().post>0 or b.won(a)) and g.s.event=="" and not g.paused
   button(596+j*86,450,82,37,["稀薄","浓雾","深雾","极夜"][j],b.danger.bind(j),b.data().risk==j,enabled,"",13)
  fit(598,508,"公路按 Z 鸣笛，护住后车  ·  最佳 %d / 5"%b.row().clean if b.decoy.open() else "点左图路标，查看解锁条件与回报。",334,13,DIM)
 elif post:
  button(596,450,162,38,"深雾" if g.east.hard else "普通",toggle_post.bind(site),false,g.s.east98.clears[site]>0,"swap",13)
  button(766,450,170,38,"全部据点",g.east.map,false,true,"map",13)
 elif i==4:
  text(598,477,"最快 %.1f 秒"%b.row().best if b.won(a) else "可反复挑战",14,DIM)
  button(766,450,170,41,"出发整备",b.prep.open,false,g.s.event in ["","入口"],"repair",14,"强化装备、维修、装填弹药")
 else:
  var amount=b.row().shops if i==2 else (b.row().dens if i==3 else b.row().post)
  text(598,470,"护住后车" if i==5 else "已清理 %d 次"%amount,14,DIM)
 var reason=b.blocked(i)
 var action="挑战"+b.BOSS[a] if i==4 else ("返回公路" if i==0 else ("开始护送" if i==5 else "出发"))
 if reason=="需武器和弹药":button(596,524,340,52,"准备武器与弹药",b.prep.open if i==4 else g.east.prepare_bow,true,g.s.event in ["","入口"],"repair",15)
 elif i==5 and b.row().escort>0:button(596,524,340,52,"查看回信",b.open_log,true,true,"book")
 else:button(596,524,340,52,action if reason=="" else reason,b.depart.bind(i),true,reason=="","turn" if reason=="" else "lock",15)

func toggle_post(site):
 g.east.selected=site
 g.east.toggle()

func notes_toggle():
 b.memorial=0 if b.memorial==1 else 1
 log_scroll=0
 g.focus82=-1
func scroll(n):log_scroll=clampi(log_scroll+n,0,maxi(0,b.data().notes.size()-5))
func logbook():
 var j=b.journal
 var d=b.data()
 var a=b.area()
 var n=g.ui
 var z=b.row()
 header(["任务手册","沿途来信","沿途相册"][b.memorial],b.REGIONS[a]+"    /    "+b.TITLES[a],"book")
 g.cockpit.pin(n,Rect2(734,78,58,42),"roll",b.film.album,"返回手册" if b.memorial==2 else "沿途相册","",false,b.memorial==2)
 g.cockpit.pin(n,Rect2(803,78,58,42),"compass",b.coach.open_manual,"随车指南与分步提示","F1")
 g.cockpit.pin(n,Rect2(872,78,58,42),"book" if b.memorial else "mail",notes_toggle,"当前任务" if b.memorial else "沿途来信","",false,b.memorial==1)
 if b.memorial==2:
  b.film.shelf()
  return
 if b.memorial==1:
  ink(Rect2(23,145,913,439),Color("171923"))
  if d.notes.is_empty():
   art.bg(n,"shelter",Rect2(24,146,912,320))
   text(44,516,"电台很安静。上路后，这里会留下你收到的消息。",16,DIM)
   return
  for q in mini(5,d.notes.size()-log_scroll):
   var msg=d.notes[log_scroll+q]
   var y=149+q*75
   portrait(n,msg[0],Rect2(38,y+8,56,56))
   text(115,y+25,msg[0],15,GOLD,true)
   text(906,y+24,b.REGIONS[int(msg[2])]+"     %.2f km"%msg[3],13,DIM,false,1)
   fit(115,y+54,msg[1],773,14)
   line(109,y+72,798)
  button(624,538,146,36,"更新的信",scroll.bind(-5),false,log_scroll>0,"left",14)
  button(782,538,140,36,"更早的信",scroll.bind(5),false,log_scroll+5<d.notes.size(),"right",14)
  return
 var current=b.side
 for i in 5:
  var y=147+i*84
  var r=Rect2(24,y,298,78)
  var selected=current==i
  var done=z.claims[i]
  var ready=j.ready(i)
  var c=SKY if ready or done else (GOLD if selected else DIM)
  if selected or g.hot(r):
   g.skin.mist(r,Color("5a422dd1") if selected else Color("373440e8"),Color("2b252ac4"),true)
   g.box(n,24,y,3,77,c)
  line(31,y+77,279,Color("3c383b"))
  g.cockpit.icon(n,"turn" if not i else ["","repair","warn","home","shield"][i],Vector2(55,y+35),35 if selected else 30,Color.WHITE if not done else Color("a5a2ab"))
  text(84,y+27,["主线","搜寻","狩猎","救援","技巧"][i],13,c)
  if d.pinned==i and not done:g.cockpit.cut(n,"signal",6,Vector2(130,y+22),21)
  fit(83,y+55,j.TITLES[a][i],168,15,PAPER if not done else DIM,true)
  var status="已领" if done else ("回信" if ready else ("%d/%d"%j.counts(i) if i else ("关口" if b.seen_gate() else "%d%%"%int(b.progress()*100))))
  text(305,y+49,status,14,c,true,1)
  g.bind_hit(r,j.choose.bind(i),j.goal(i))
 var hero=Rect2(341,146,594,164)
 var scene=art.scenery([4,2,3,5,1][current],a)
 if current==0 and a==0 and not b.seen_gate():scene="shelter"
 if current==0 and b.won(a) and a in [0,5]:scene="dawnpass" if a==0 else "coast"
 var beat=a*3+(2 if b.won(a) else (1 if b.film.eligible(a*3+1) else 0))
 if current in [0,3] and b.film.eligible(beat):b.film.crop(n,beat,hero)
 else:art.bg(n,scene,hero,0.51)
 g.skin.mist(hero,Color("12121a11"),Color("11111af2"))
 g.skin.mist(Rect2(341,146,260,164),Color("101420b8"),Color("10142000"),true)
 var person=[j.NAMES[a],"老葛","阿遥",j.NAMES[a],"小林"][current]
 var photo=Rect2(364,165,107,112)
 ink(photo.grow(3),Color("cdbb93"))
 portrait(n,person,photo)
 g.box(n,392,159,51,10,Color("d6c190aa"))
 text(490,220,person+"   /   "+b.REGIONS[a],13,GOLD,true)
 fit(488,259,j.TITLES[a][current],411,20,PAPER,true)
 var words=j.brief(current)
 var done=z.claims[current]
 var ready=j.ready(current)
 var y=337
 for w in words:y=prose(350,y,w,571,14,DIM,21)
 line(350,398,578)
 var goal=j.goal(current)
 if current==0 and not done and not ready and not z.post and not b.accessible(1) and not b.seen_gate():goal=b.blocked(1)+"，清理"+b.name_at(1)
 text(350,430,"目标",13,DIM)
 fit(405,430,goal,518,16,GOLD,true)
 text(350,483,"回礼",13,DIM)
 gift_row(current,400,478)
 if not done and not ready:
  var tracking=d.pinned==current
  button(348,528,167,43,"取消追踪" if tracking and current!=0 else ("追踪中" if tracking else "追踪任务"),j.pin.bind(current),false,not tracking or current!=0,"check" if tracking else "compass",14)
 else:
  g.cockpit.icon(n,"mail",Vector2(365,550),29)
  text(391,555,"回礼已收" if done else "回信到了",14,SKY,true)
 var action="查看下一章" if current==0 and b.won(a) and a<5 else "查看地图"
 if ready:button(720,528,214,43,"收下回礼",j.claim.bind(current),true,true,"pouch",15)
 else:button(720,528,214,43,action,j.travel_to.bind(current),true,true,"map",15)

func portrait(n,who,r):
 if who=="老周":
  n.draw_texture_rect(art.pics.driver,r,false)
 else:
  var i={"小林":1,"阿遥":0,"小满":4,"苏医生":5,"老葛":3}.get(who,2)
  g.habitat.portrait(n,i,r)

func select(i):
 b.select_mod=i
 g.focus82=-1
func workshop():
 var n=g.ui
 var rack=b.rack
 var d=b.data()
 var id=b.select_mod
 var own=rack.level(id)
 var equipped=id in d.slots
 header("车载模组","装配  %d / %d"%[3-d.slots.count(-1),rack.sockets()],"forge")
 for j in rack.sockets():
  var x=344+49*j
  var r=Rect2(x-20,79,40,40)
  var item=d.slots[j]
  ink(r,Color("11141c"))
  if item<0:
   g.skin.edge(r,Color("625748"))
   text(x,104,"+",20,DIM,true,0.5)
   if g.hot(r):g.hover_tip="空位会自动装入新模组"
  else:
   badge(n,item,x,99,35)
   g.skin.edge(r,SKY)
   g.bind_hit(r,select.bind(item),rack.PARTS[item]+"    "+rack.desc(item))
 text(927,105,"碎料  %d       零件  %d"%[d.tokens,g.s.inv[7]],16,GOLD,true,1)
 for j in 15:
  var i=j
  var x=25+(j%5)*102
  var y=149+int(j/5)*100
  var r=Rect2(x,y,94,92)
  var selected=id==i
  var mount=i in d.slots
  var level=rack.level(i)
  var c=SKY if mount else (GOLD if level else Color("766f6d"))
  ink(r,Color("362f2a") if selected else (Color("2b2f37") if g.hot(r) else Color("1e2029")))
  g.skin.light(x+47,y+32,100,91,c,0.22 if level else 0.06)
  if selected:g.skin.edge(r,GOLD)
  badge(n,i,x+47,y+45,70,Color.WHITE if level else Color("827e82"))
  if mount:g.skin.icon("check",x+80,y+14,16,SKY)
  elif not level:g.skin.icon("lock",x+80,y+14,14,DIM)
  if level:text(x+6,y+18,"+%d"%level,13,c,true)
  g.bind_hit(r,select.bind(i),rack.PARTS[i]+"    "+(rack.desc(i) if level else rack.source(i)))
 var card=Rect2(548,148,385,292)
 g.cockpit.panel(n,card)
 g.skin.light(611,206,134,130,GOLD,0.23)
 badge(n,id,607,206,84)
 text(663,199,rack.PARTS[id],21,PAPER,true)
 text(663,230,("已装配" if equipped else "已入库")+"   /   %d 阶"%own if own else "尚未取得",14,SKY if equipped else GOLD,true)
 line(568,256,343)
 fit(568,284,rack.INFO[id][0],343,14,DIM)
 fit(568,313,rack.desc(id),343,15,PAPER,true)
 fit(568,347,rack.source(id),343,14,GOLD)
 var full=not equipped and d.slots.find(-1)>=rack.sockets() or (not equipped and not d.slots.has(-1))
 var action="卸下" if equipped else ("先卸下一件" if full else "装配")
 button(562,372,155,49,action,rack.toggle.bind(id),not equipped,own>0 and not full and not g.combat(),"",16)
 var cost=rack.price(id)
 var can=own<5 and (id<9 or own) and d.tokens>=cost and not g.combat()
 var title=("制作" if not own else "升阶")+"  ·  %d 碎料"%cost
 if not own and id>=9:title="击败首领取得"
 if own==5:title="已满阶"
 button(729,372,188,49,title,rack.craft.bind(id),can and not own,can,"",15)
 line(26,462,902)
 text(28,490,"战斗用品",16,PAPER,true)
 if g.hot(Rect2(25,469,127,28)):g.hover_tip="追猎和守关时按 1、2、3 使用，共用 4 秒冷却。"
 for j in 3:
  var x=29+305*j
  g.cockpit.cut(n,"prize",j+6,Vector2(x+30,539),57)
  g.cockpit.keycap(n,Vector2(x+14,558),str(j+1))
  text(x+67,544,rack.SUPPLY[j]+" ×"+str(d.stock[j]),15,PAPER,true)
  if g.hot(Rect2(x,504,188,72)):g.hover_tip=rack.BENEFIT[j]+"    战斗时按 "+str(j+1)
  var price=[4,6,3][j]
  button(x+197,516,91,43,"%d 零件"%price,rack.produce.bind(j),false,g.s.inv[7]>=price and not g.combat(),"",14,"制作"+rack.SUPPLY[j]+"    "+rack.BENEFIT[j])

func road_text(x,y,words,w,size,c,bold=false,align=0.0):
 var font=g.strong if bold else g.font
 while size>12 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:size-=1
 g.label82(x,y,words,size,c,align,bold)

func direction(task):
 var job=b.data().pinned
 var route=task[2]
 var side=job>0
 var ratio=b.progress()
 var done=b.seen_gate()
 var ready=b.journal.ready(job)
 var key="Q" if side or route==9 else ("U" if route==8 else ("" if route in [7,13] else "R"))
 if side:
  var pair=b.journal.counts(job)
  ratio=pair[0]/float(pair[1])
  done=ready
 var c=SKY if ready or (done and b.won(b.area())) else GOLD
 var mark="mail" if ready else ("book" if side else ("gate" if route==4 else ("bus" if route==5 else "turn")))
 var bounds=Rect2(13,56,306,57)
 var over=bounds.has_point(g.cockpit.cursor())
 g.dash.corner(Rect2(0,49,407,84),Color("10111cf2" if not over else "16131ffb"))
 g.cockpit.icon(g,mark,Vector2(42,83),34)
 road_text(69,87,task[0],169,18,c if over else PAPER,true)
 var number=""
 if side:number="%d / %d"%b.journal.counts(job)
 elif not done:number="%d%%"%floori(100*ratio)
 elif key!="":g.cockpit.keycap(g,Vector2(272,82),key,over)
 if number!="":road_text(287,87,number,49,15,c,true,1)
 g.box(g,69,97,218,4,Color("140f17aa"))
 g.box(g,69,97,218,3,Color("887568"))
 if ratio>0:g.box(g,69,97,maxi(2,roundi(218*ratio)),3,c)
 if over:
  var hint=task[1]
  if not side and not done and route!=10:hint+="    ·    情报 %d / %d"%[b.signal_count(),b.need(b.area())]
  g.cockpit.hover_label(g,196,168 if g.east.ready_upgrade() else 116,hint,key)
 g.road_hits.push_front([bounds,b.journal.follow.bind(route)])

# Keep optional runs out of the tracked objective. Each lamp has a key
# when pointed at and a small route-specific sign when it needs attention.
func route_pin(which,x):
 var quarry=which==6
 var a=b.area()
 var z=b.row()
 var ready=b.hunt.ready() if quarry else b.delivery.ready()
 var r=Rect2(x-29,333,58,61)
 var hot=r.has_point(g.cockpit.cursor())
 var pos=Vector2(x,364)
 var tint=GOLD if quarry else SKY
 if ready or hot:
  var pulse=0.5 if g.reduced else 0.5+0.18*sin(g.menu_clock*4)
  g.dash.light(x,364,99,85,tint,pulse)
 g.draw_circle(pos+Vector2(0,2),25,Color("100f18ba"))
 g.draw_circle(pos,24,Color("171620f6"))
 g.draw_arc(pos,23,0,TAU,36,Color("655253"),2,true)
 var progress=clampf(z.tracks/float(b.hunt.need()),0,1) if quarry else (1.0 if ready else 0.0)
 if progress>0:g.draw_arc(pos,23,-PI*0.5,-PI*0.5+TAU*progress,37,tint,3,true)
 if quarry:g.cockpit.cut(g,"signal",4,pos,38,Color.WHITE if ready or hot else Color("bbb2a8"))
 else:b.delivery.view.sprite(g,3,x,364,35)
 if ready or hot:g.cockpit.keycap(g,Vector2(x+19,383),"X" if quarry else "L",hot,20)
 if hot:
  var hint=""
  if quarry:hint=("追缉  ·  "+b.hunt.NAMES[a]+"    选择想要的装备") if ready else "悬赏足迹  %d / %d    清理据点、击退兽群可得"%[z.tracks,b.hunt.need()]
  else:
   var next=b.delivery.next_stage()
   hint="急送  ·  "+b.delivery.TITLE[a][next]+("    换道送货" if ready else ("    刷新纪录" if z.freight[2] else "    "+b.delivery.locked(next)))
  g.cockpit.hover_label(g,1025,282,hint,"X" if quarry else "L")
 g.road_hits.push_front([r,b.open_map.bind(which)])

func objective():
 var s=g.s
 if g.mini or not b.valid() or g.choice() or g.combat() or s.event=="箱":return
 var rt=g.menu_clock
 var a=b.area()
 var dlg=b.said.size() and rt<b.burst_until
 if rt<b.episode_at+4.6:
  g.dash.mist(Rect2(0,49,1200,143),Color("0e0f1add"),Color("15121c00"))
  g.label82(600,94,"第"+b.NUM[a]+"章　·　"+b.REGIONS[a],16,GOLD,0.5)
  g.label82(600,138,b.TITLES[a],27,PAPER,0.5)
  return
 if rt<g.east.reveal_until:
  g.dash.corner(Rect2(0,49,413,120),Color("10101df5"))
  g.cockpit.icon(g,"up",Vector2(47,91),37)
  g.label82(79,83,"改装完成    Lv.%d"%s.lv,14,GOLD)
  g.label82(79,112,g.NAMES[s.k*10+g.stage()],21,PAPER)
  g.label82(79,138,g.slot_info(s.k,s.lv),14,SKY)
  return
 var task=b.journal.objective()
 var guide=b.data().guide and s.n<4
 var teaching=b.coach.road_card()
 if not teaching and guide:
  var left=Rect2(16,60,365,78)
  g.dash.corner(Rect2(0,49,470,111),Color("10111cf5"))
  g.cockpit.icon(g,"turn",Vector2(42,88),32)
  road_text(68,92,task[0],242,19,GOLD if left.has_point(g.cockpit.cursor()) else PAPER,true)
  road_text(68,119,task[1],321,14,Color("efdbbf"))
  if task[2]==7:g.road_hits.push_front([left,g.east.prepare_bow])
  elif task[2]==8:g.road_hits.push_front([left,g.east.level_up])
  elif s.n>=3:g.road_hits.push_front([left,b.journal.follow.bind(task[2])])
 elif not teaching:direction(task)
 if not teaching and g.east.ready_upgrade() and s.event=="" and not (guide and task[2]==8):
  g.road_btn(23,141 if guide else 118,183,41,"改装 Lv.%d     U"%(s.lv+1),g.east.level_up,"up",true,true,15)
 if guide and s.n<=3 and s.journey.wait<=0:
  var tag={"箱":"补给箱","站":"服务站","雾犬":"雾犬","入口":b.name_at(1),"阿遥":"车友"}.get(s.route.queue[0],str(s.route.queue[0]))
  g.dash.mist(Rect2(904,349,296,65),Color("0d0f1700"),Color("171319f5"),true)
  g.label82(1165,387,"%s    %d m    →"%[tag,ceili(1000*maxf(0,s.route.next-s.d))],17,PAPER,1)
 elif s.event=="":
  b.decoy.button()
  if b.hunt.opened():route_pin(6,1142)
  if b.delivery.unlocked(0):route_pin(7,1068)
 if dlg and not teaching and g.recent_loot.is_empty() and s.event=="":
  var base=Rect2(782,66,398,109)
  g.cockpit.panel(g,base)
  portrait(g,b.said[0],Rect2(795,80,82,82))
  g.label82(893,99,b.said[0]+"   /   车载电台",14,GOLD)
  var line1=b.said[1]
  if line1.length()>17:
   road_text(893,126,line1.left(17),267,15,PAPER)
   road_text(893,150,line1.substr(17),267,15,PAPER)
  else:road_text(893,131,line1,267,15,PAPER)
  g.road_hits.push_front([base,history])
 elif not teaching and s.radio90.phase==1 and not s.east98.flashed and g.recent_loot.is_empty() and (b.spoils.reward.is_empty() or rt-b.spoils.journal_at>2.7):
  g.road_btn(920,64,260,40,"一路向北    闪灯回应",g.east.flash_lamps,"radio",false)
 elif b.row().rescued and not g.reduced and fposmod(b.row().km,4.0)<0.18 and s.event=="":
  var u=fposmod(b.row().km,4.0)/0.18
  art.bus(1350-1600*u,281,200)

func history():
 b.open_log()
 b.memorial=1
 log_scroll=0

func first_box():
 g.dash.mist(Rect2(670,49,530,364),Color("11131b00"),Color("10101dd6"),true)
 var r=Rect2(735,75,440,298)
 g.cockpit.panel(g,r)
 g.box(g,756,75,111,3,GOLD)
 g.label82(759,113,"路边拾获",16,GOLD)
 g.label82(1147,112,"01    /    第一次上路",14,DIM,1,false)
 g.dash.light(832,200,207,167,GOLD,0.26)
 g.stamp83(g,g.icons[6],762,133,131,124)
 g.label82(907,164,"尾弩",25,PAPER)
 g.label82(908,194,"自动瞄准车后的追兵",15,SKY,0,false)
 g.label82(908,224,"弩箭 ×24    零件 ×4    核心 ×1",14,DIM,0,false)
 g.box(g,760,258,388,1,RULE)
 g.label82(760,286,"拾取会短暂停车，黑雾仍在靠近。",14,PAPER,0,false)
 g.road_btn(756,303,255,50,"装上尾弩    E",g.east.manual_take,"forge",true,true,18)
 g.cockpit.road_link(Rect2(1037,310,115,39),"先不开箱",g.resolve.bind("箱","leave"),"right",DIM,14)
 var p=Vector2(minf(674,g.vehicle_rect().end.x+94),304)
 if not g.reduced:p.y+=sin(g.t*4)*3
 g.dash.light(p.x,p.y,82,62,GOLD,0.32)
 g.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,0),p+Vector2(8,0),p+Vector2(0,9)]),GOLD)
 g.dash.pad(Rect2(p.x-16,p.y-35,32,28),Color("1b1820"),GOLD,3)
 g.label82(p.x,p.y-15,"E",16,PAPER,0.5)

func first_parry():
 if not b.guide_counter():return
 var s=g.s
 var ok=b.guide_slow()
 g.dash.corner(Rect2(0,49,446,124),Color("0d111bf2"))
 g.label82(28,81,"雾犬",15,SKY if ok else GOLD)
 g.label82(27,114,"打断扑击！" if ok else "等它伏低身子",20,PAPER)
 g.box(g,28,128,167,5,INK)
 g.box(g,28,128,167*clampf(s.enemy/s.top_hp,0,1),5,RED)
 if ok:
  g.dash.light(598,191,245,94,INK,0.81)
  g.cockpit.plate(g,Rect2(500,162,198,50),"ready")
  g.label82(579,193,"反制",19,INK,0.5)
  g.cockpit.keycap(g,Vector2(631,187),"E")
  g.box(g,508,213,177*clampf(s.attack/1.05,0,1),3,SKY)
  g.road_hits.push_front([Rect2(500,162,198,50),g.east.counter])
