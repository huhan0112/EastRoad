extends RefCounted
var g
var offset=0
func init(game):g=game
func ensure():
 if not g.s.has("radio90") or g.s.radio90.is_empty():
  g.s.radio90={"phase":0,"at":g.s.clock+14,"trade":false,"promised":false,"messages":[],"new":0,"result":"","trust":0,"place":0.0,"towed":false,"water":0}
 var r=g.s.radio90
 for key in ["phase","new","trust","water"]:r[key]=int(r[key])
 var defaults={"met":false,"read_at":-1.0,"pledged_at":-1.0,"reserved":false,"offer":false,"km":g.s.d+0.65,"resolved_at":-1.0,"witness":"","outcome":"","reunion":0,"supply":0}
 for k in defaults:
  if not r.has(k):r[k]=defaults[k]
 offset=0
func pending():
 var r=g.s.get("radio90",{})
 return r.get("phase",-1)==3 and r.get("promised",false)
func unread():
 return int(g.s.get("radio90",{}).get("new",0))
func bonus(key):
 var r=g.s.get("radio90",{})
 return 0.05 if key=="伤害" and r.get("trust",0)>=60 else 0.0
func post(name,msg):
 var r=g.s.radio90
 r.messages.push_front([name,msg,g.s.d,g.s.clock])
 if r.messages.size()>36:r.messages.pop_back()
 r.new+=1
 offset=0
func advance(n,delay):
 var r=g.s.radio90
 r.phase=n
 r.at=g.s.clock+delay
func act(key):
 var r=g.s.radio90
 match key:
  "trade":
   if r.phase!=2 or r.trade or g.s.inv[7]<2:return
   g.s.inv[7]-=2
   r.trade=true
   r.trust+=20
   g.give_patch(1)
   post("一路向北","收到了，密封胶正好能补裂缝。我的蓝路牌留给你，去装甲页看看！")
  "commit":
   if r.phase!=3 or r.promised or g.s.journey.kits<=0 or g.s.d>=r.place or (r.place-g.s.d)*60/g.velocity()>=r.at-g.s.clock:return
   g.s.journey.kits-=1
   r.reserved=true
   r.pledged_at=g.s.clock
   r.promised=true
   post("你","我会在 %.2f km 的岔路停车。已为你留好维修包。"%r.place)
  "relay","pass","send","help","late":
   if r.phase!=3:return
   if key=="send":
    if g.s.inv[7]<3:return
    g.s.inv[7]-=3
    r.trust+=40
    post("一路向北","零件收到，已经把管子接好了。等我追上来！")
   elif key=="relay":
    post("修车铺老葛","收到转播，我在旧桥这边，带着工具过去。")
    r.trust+=25
   elif key=="help":
    if not r.reserved or g.s.d<r.place:return
    r.reserved=false
    g.s.journey.wait+=5.0
    r.trust+=60
    post("一路向北","车修好了！那道铜箍很扎眼，下次认车就靠它了。")
   else:
    if key=="pass":post("你","这次没法过去了，请找下一辆车。")
    if r.promised:r.trust=maxi(0,r.trust-10)
    if r.trade:post("一路向北","你给我的密封胶还剩一点，我先撑到服务站。")
    else:post("公路广播","「一路向北」的信号已消失。最后记录在 %.2f km 的旧桥边。"%r.place)
   if r.reserved:
    r.reserved=false
    g.s.journey.kits+=1
   r.resolved_at=g.s.clock
   r.witness={"help":"你","relay":"老葛","send":"一路向北","pass":"老葛","late":"老葛"}[key]
   r.outcome={"help":"铜箍修复","relay":"老葛接应","send":"远程修复"}.get(key,"密封胶自救" if r.trade else "弃车搭乘")
   r.result=key
   advance(4,44)
  "adopt":
   if not r.offer or g.s.home90.wrench:return
   r.offer=false
   g.adopt_pet()
   post("一路向北","以后扳手就交给你啦。它爱追红球，记得带它去家园玩！")
  "share":
   if r.phase!=5:return
   r.trust=mini(100,r.trust+25)
   g.s.inv[9]+=2
   post("一路向北","分你两份罐头。今晚顺着车灯开，我在前面照应。")
   advance(6,240)
  "water":
   if r.phase!=7 or g.s.inv[7]<2:return
   r.water=2
   g.s.inv[7]-=2
   post("小林","谢谢你的滤芯！下一次补给我给你带上药品。")
   advance(6,360)
 g.save_game()
func tick(dt):
 var r=g.s.radio90
 if r.phase<3:r.km+=dt*0.013
 elif r.phase>=5:r.km+=dt*0.016
 if r.phase==3 and r.promised and g.s.d>=r.place and r.reserved and g.s.event=="" and g.s.clock<=r.at:
  act("help")
  return
 if g.s.clock<r.at:return
 match r.phase:
  0:
   post("一路向北","旧桥还通吗？我开蓝路牌货车，扳手在副驾。看见我请闪两下灯。")
   advance(1,44)
  1:
   post("一路向北","桥通了，服务站免费补给！我有块多的旧路牌，想换两份零件做密封胶。")
   advance(2,132)
  2:
   r.place=g.s.d+0.85
   r.km=r.place
   post("一路向北","散热管裂了。我停在 %.2f km 等救援。有人能帮个忙吗？"%r.place)
   advance(3,155)
   if g.pilot():act("relay")
  3:act("late")
  4:
   match r.result:
    "help":post("一路向北","看到铜箍了吗？下次遇敌我替你看后方。")
    "relay":post("修车铺老葛","管子换好了，人和狗都平安，刚才他还问起你。")
    "send":post("一路向北","新接头没漏水，已经追上来了。")
    _:
     if r.trade:post("一路向北","胶撑住了，车刚修完。又见面啦！")
     else:post("一路向北","借老葛的电台报个平安。我和扳手弃车搭了顺风车，刚到下一站。")
   r.met=true
   if g.s.home90.has("post98"):g.east.camp.recruit(2)
   r.km=g.s.d
   r.offer=not g.s.home90.wrench
   if r.offer:post("一路向北","之后我要跑一段危险的山路。你愿意收养扳手吗？我会一直在频道里。")
   advance(5,200)
  5:advance(6,120)
  6:
   if r.water>0:
    g.s.inv[10]+=1
    r.water=0
    post("小林","这瓶药给你。水车还在跑，沿途两个营地的水都够了。")
    advance(6,320)
   elif r.reunion<3 and r.reunion<=r.supply:
    r.reunion+=1
    r.km=g.s.d+0.25
    if r.reunion==1:post("一路向北","前方注意，沿路标是「%s」「%s」。"%[g.s.route.queue[0],g.s.route.queue[1]])
    elif r.reunion==2:post("修车铺老葛","北边那台货车的事还记得吗？记录在我这儿了。"+r.outcome+"。")
    else:post("一路向北","你车上的灯真亮。"+("看见扳手了，替我挠挠它的耳朵。" if g.s.home90.wrench else "过了这座桥，咱们就同路了。"))
    advance(6,180)
   else:
    r.supply+=1
    post("小林","水车要绕道了。有没有两份零件给我修滤芯？")
    advance(7,150)
  7:
   post("小林","我换了条路去补滤芯，大家下个营地见。")
   advance(6,410)
func scroll(n):
 offset=clampi(offset+n,0,maxi(0,g.s.radio90.messages.size()-5))
func draw():
 var r=g.s.radio90
 r.new=0
 if r.phase==3 and r.read_at<0:r.read_at=g.s.clock
 g.box(g.ui,18,76,592,510,g.COAL)
 g.box(g.ui,621,76,321,510,Color("19191fee"))
 g.cabin.picture(g.ui,"cargo",5,Rect2(32,84,45,46))
 g.ui_type(84,117,"公路频道",22,g.IVORY,true)
 g.ui_type(235,114,"本地模拟",14,g.JADE)
 g.slab(Rect2(421,93,78,31),scroll.bind(5),"更早",false,offset+5<r.messages.size(),"",14)
 g.slab(Rect2(508,93,78,31),scroll.bind(-5),"最新",false,offset>0,"",14)
 if r.messages.size()<4:
  var start=144+88*r.messages.size()
  var height=560-start
  g.skin.light(308,start+height*0.43,299,height,g.BRASS,0.14)
  g.cabin.picture(g.ui,"cargo",5,Rect2(246,start+11,124,height*0.53))
  for j in 19:
   var wave=(4+absf(sin(j*2.7+g.menu_clock*3))*14) if not g.reduced else 6
   g.box(g.ui,236+8*j,start+height*0.68-wave*0.5,4,wave,g.BRASS)
  g.ui_type(311,start+height*0.68+34,"正在搜索附近的车载电台…" if r.messages.is_empty() else "频道畅通，等待下一条消息",14,g.ASH,false,0.5)
 for i in mini(5,r.messages.size()-offset):
  var m=r.messages[i+offset]
  var y=139+i*88
  var c=g.BRASS if m[0]=="一路向北" else g.JADE
  if i:g.box(g.ui,119,y-3,457,1,g.IRON)
  var id={"一路向北":0,"修车铺老葛":1,"小林":2,"公路广播":3,"你":4}.get(m[0],3)
  if i==0 and offset==0:g.box(g.ui,34,y+13,2,54,c)
  if id==4:g.profiles.head(g.ui,g.profiles.clean(g.s.get("driver95",[])),75,y+11,61)
  elif id<3:g.habitat.portrait(g.ui,[2,3,1][id],Rect2(45,y+11,60,61))
  else:g.cabin.picture(g.ui,"friends",id,Rect2(45,y+11,60,61),true)
  g.ui_type(119,y+24,m[0],15,c,true)
  g.numeral(573,y+24,"%.2f km    %02d:%02d"%[m[2],int(m[3])/60,int(m[3])%60],14,g.ASH,1)
  var body=str(m[1])
  var split_at=31
  if body.length()>31:
   for pos in range(30,14,-1):
    if body.substr(pos,1) in ["。","！","？","，","；"]:
     split_at=pos+1
     break
   split_at=maxi(split_at,body.length()-31)
   if body.substr(split_at,1) in ["。","！","？","，","；"]:split_at-=1
  g.ui_type(119,y+47,body.left(split_at),14,g.IVORY)
  if body.length()>split_at:g.ui_type(119,y+67,body.substr(split_at),14,g.IVORY)
 var hero=Rect2(630,85,303,135)
 g.cabin.panorama(g.ui,"radio",hero,Vector2(0.12,0.5))
 g.skin.mist(hero,Color("190f1a00"),Color("100b18fa"))
 g.skin.mist(Rect2(630,164,303,56),Color("190f1a00"),Color("100b18ed"))
 g.ui_type(644,205,"北向的灯",17,g.IVORY,true)
 g.numeral(787,205,"%.1f km"%r.km,15,g.IVORY,0.5)
 g.ui_type(910,205,"信任  %d"%r.trust,14,g.BRASS,true,1)
 var title=["正在搜台","旧桥路况","路牌交换","紧急求援","等待回信","路上重逢","沿途消息","最后一箱水"][r.phase]
 g.ui_type(647,256,title,19,g.FIRE if r.phase==3 else g.IVORY,true)
 if r.phase in [2,3,5,7]:
  g.ui_type(917,256,"剩余 %d 秒"%maxi(0,ceili(r.at-g.s.clock)),14,g.BRASS,false,1)
 var info="继续行驶，留意频道里的新消息。"
 match r.phase:
  2:
   info="已交换，可在装甲页安装路牌。" if r.trade else "用 2 零件换 1 块旧路牌贴片。"
   g.slab(Rect2(645,318,271,43),act.bind("trade"),"交换路牌",true,not r.trade and g.s.inv[7]>=2)
  3:
   info="距约定点 %.2f km  ·  现场停车 5 秒"%maxf(0,r.place-g.s.d)
   var can=(r.place-g.s.d)*60/g.velocity()<r.at-g.s.clock and g.s.d<r.place and g.s.journey.kits>0
   var action="赴约  ·  1 维修包"
   if r.promised:action="已承诺赴约"
   elif g.s.d>=r.place:action="已驶过约定点"
   elif g.s.journey.kits<=0:action="缺少维修包"
   elif not can:action="预计无法及时抵达"
   g.slab(Rect2(645,315,271,40),act.bind("commit"),action,true,can and not r.promised)
   g.slab(Rect2(645,362,271,40),act.bind("send"),"远程送出 3 零件",false,g.s.inv[7]>=3)
   g.slab(Rect2(645,409,271,40),act.bind("relay"),"转播坐标")
   g.slab(Rect2(645,456,271,40),act.bind("pass"),"这次无法帮忙")
  5:g.slab(Rect2(645,318,271,43),act.bind("share"),"回应车灯  ·  同行",true)
  7:g.slab(Rect2(645,318,271,43),act.bind("water"),"帮忙换滤芯  ·  2 零件",true,g.s.inv[7]>=2)
 if r.phase==1 and g.s.has("east98"):
  var flashed=g.s.east98.flashed
  g.slab(Rect2(645,318,271,43),g.east.flash_lamps,"车灯已回应" if flashed else "闪两下车灯   ·   信任 +5",true,not flashed)
 if r.phase in [0,2,4,6] and not r.met:
  if r.phase==2:
   g.skin.light(777,433,167,111,g.BRASS,0.13)
   g.armor_shop.plate(g.ui,Rect2(721,398,118,70),[1,43])
  elif r.phase!=0:
   g.cabin.picture(g.ui,"friends",0,Rect2(699,328,155,146),true)
  else:g.cabin.picture(g.ui,"cargo",4,Rect2(680,323,194,134))
 if r.phase>=5 and r.offer and not g.s.home90.wrench:
  g.slab(Rect2(645,383,271,40),act.bind("adopt"),"接受托付  ·  领养扳手",false,true,"heart",14)
 if r.phase>=5:
  g.ui_type(648,461,"旧桥记录  /  "+r.outcome,15,g.BRASS,true)
  g.ui_type(648,491,"接应人  "+r.witness+"    ·    %.2f km"%r.place,14,g.ASH)
 if r.phase==7:info="两份零件修滤芯，稍后收到一瓶药。"
 if r.phase==4:info="等待回音，信号断开不代表遇难。"
 g.ui_type(647,289,info,14,g.ASH)
 g.box(g.ui,646,517,271,1,g.IRON)
 g.ui_type(647,551,"北向同行  ·  伤害 +5%" if r.trust>=60 else "信任 60 开启同行支援",15,g.JADE if r.trust>=60 else g.ASH)
