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
   if not can_commit():return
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
func can_commit():
 var r=g.s.radio90
 return r.phase==3 and not r.promised and g.s.journey.kits>0 and g.s.d<r.place and (r.place-g.s.d)*60/g.velocity()<r.at-g.s.clock

func messages(r):
 var v=g.book.view
 var n=g.ui
 v.button(377,81,88,36,"更早",scroll.bind(5),false,offset+5<r.messages.size(),"left",13)
 v.button(472,81,88,36,"更新",scroll.bind(-5),false,offset>0,"right",13)
 if r.messages.is_empty():
  g.cabin.picture(n,"cargo",5,Rect2(259,259,73,80))
  for j in 19:
   var wave=(4+absf(sin(j*2.7+g.menu_clock*3))*11) if not g.reduced else 6
   g.box(n,232+7*j,371-wave*0.5,3,wave,g.BRASS)
  v.text(296,414,"正在搜索附近的车载电台…",14,g.ASH,false,0.5)
  return
 for i in mini(5,r.messages.size()-offset):
  var m=r.messages[i+offset]
  var y=143+i*87
  var c=g.BRASS if m[0]=="一路向北" else g.JADE
  var who={"一路向北":0,"修车铺老葛":1,"小林":2,"公路广播":3,"你":4}.get(m[0],3)
  if i==0 and offset==0:
   v.ink(Rect2(24,y,538,82),Color("20232c"))
   g.box(n,24,y,2,82,c)
  else:v.line(99,y-3,453,Color("353541"))
  if who==4:g.profiles.head(n,g.profiles.clean(g.s.get("driver95",[])),61,y+14,49)
  elif who<3:g.habitat.portrait(n,[2,3,1][who],Rect2(37,y+16,48,48))
  else:g.cabin.picture(n,"friends",who,Rect2(37,y+16,48,48),true)
  v.text(99,y+24,m[0],14,c,true)
  g.numeral(547,y+24,"%.2f km    %02d:%02d"%[m[2],int(m[3])/60,int(m[3])%60],12,g.ASH,1)
  v.prose(99,y+47,str(m[1]),444,13,g.IVORY,20)

func rescue(r):
 var v=g.book.view
 var gap=maxf(0,r.place-g.s.d)
 v.fit(605,290,"约定点 %.2f km   ·   还差 %.2f km   ·   停车 5 秒"%[r.place,gap],314,13,g.ASH)
 var action="承诺赴约"
 if r.promised:action="已留维修包"
 elif g.s.d>=r.place:action="已驶过"
 elif g.s.journey.kits<=0:action="缺维修包"
 elif not can_commit():action="来不及赴约"
 var choices=[
  [["kit",0],"维修包 ×1    信任 +60",action,"commit",can_commit(),"按时到达才生效。若改用其他救援方式，会退还维修包。"],
  [["item",7],"零件 ×3       信任 +40","送出零件","send",g.s.inv[7]>=3,"远程修好散热管，不用停车。"],
  [["mark","radio"],"免费转播      信任 +25","请老葛来","relay",true,"让修车铺老葛接应，无需消耗物资。"],
  [["mark","turn"],"失约            信任 −10" if r.promised else "不消耗物资","放弃赴约" if r.promised else "这次略过","pass",true,"跳过这次救援。"]]
 for i in 4:
  var entry=choices[i]
  var y=307+51*i
  v.gift_icon(entry[0],618,y+19,26)
  v.fit(639,y+24,entry[1],155,13,g.IVORY)
  v.button(800,y,119,40,entry[2],act.bind(entry[3]),i==0,entry[4],"",14,entry[5])

func exchange(r):
 var v=g.book.view
 var s=g.s
 var phase=r.phase
 var info="继续行车，有新消息时按 P 查看。"
 var label=""
 var enabled=true
 var fn
 match phase:
  1:
   var replied=s.east98.flashed
   info="已回应，留意下一条路况。" if replied else "闪两下车灯，让对方看见你。"
   label="已回应" if replied else "闪灯回应"
   enabled=not replied
   fn=g.east.flash_lamps
   v.gift_icon(["mark","radio"],622,331,29)
   v.text(646,336,"信任 +5",14,g.JADE,true)
  2:
   info="已交换，按 G 查看装甲贴片。" if r.trade else "用零件换贴片，装上后能挡住伤害。"
   v.gift_icon(["item",7],619,331,28)
   v.text(640,336,"×2   →",14,g.ASH)
   g.armor_shop.plate(g.ui,Rect2(699,319,40,24),[1,g.armor_shop.LIMIT[1]])
   v.text(745,336,"蓝路牌 ×1     信任 +20",13,g.JADE,true)
   enabled=not r.trade and s.inv[7]>=2
   label="已交换" if r.trade else ("交换路牌" if enabled else "还差 %d 零件"%(2-s.inv[7]))
   fn=act.bind("trade")
  4:
   info="等待回音，回到公路继续行驶。"
   v.gift_icon(["mark","repair"],622,331,29)
   v.text(647,336,r.outcome,14,g.JADE,true)
  5:
   info="回应车灯，和「一路向北」结伴。"
   label="回应车灯"
   fn=act.bind("share")
   v.gift_icon(["item",9],622,331,28)
   v.text(646,336,"食物 ×2     信任 +%d"%mini(25,100-r.trust),14,g.JADE,true)
  6:
   info="滤芯已修好，等小林送来药品。" if r.water>0 else "继续行车，留意同伴的下一条消息。"
   if r.water>0:
    v.gift_icon(["item",10],622,331,28)
    v.text(646,336,"下次补给    药品 ×1",14,g.JADE,true)
  7:
   info="帮小林修滤芯，下次补给送药品。"
   v.gift_icon(["item",7],619,331,28)
   v.text(640,336,"零件 ×2    →",14,g.ASH)
   v.gift_icon(["item",10],757,331,28)
   v.text(779,336,"药品 ×1",14,g.JADE,true)
   label="帮忙换滤芯" if s.inv[7]>=2 else "还差 %d 零件"%(2-s.inv[7])
   enabled=s.inv[7]>=2
   fn=act.bind("water")
 v.fit(606,291,info,313,14,g.ASH)
 if label!="":v.button(604,361,316,41,label,fn,true,enabled,"",14)
 if phase>=5 and r.offer and not s.home90.wrench:
  v.button(604,409,316,39,"领养扳手",act.bind("adopt"),false,true,"heart",14,"带它回家园，不消耗物资")
 if phase>=5:
  v.fit(606,489,"旧桥记录     "+r.outcome+"    /    "+r.witness,313,13,g.ASH)

func draw():
 var r=g.s.radio90
 var v=g.book.view
 r.new=0
 if r.phase==3 and r.read_at<0:r.read_at=g.s.clock
 v.header("公路频道","车友消息   /   单机","radio")
 messages(r)
 var n=g.ui
 v.ink(Rect2(586,143,350,439),Color("1b1d28"))
 var hero=Rect2(586,143,350,88)
 g.cabin.panorama(n,"radio",hero,Vector2(0.12,0.5))
 g.skin.mist(hero,Color("190f1a00"),Color("10111af1"))
 v.text(605,214,"北向的灯",15,g.IVORY,true)
 g.numeral(918,214,"%.2f km"%r.km,14,g.IVORY,1)
 var title=["正在搜台","旧桥路况","路牌交换","紧急求援","等待回信","路上重逢","沿途消息","最后一箱水"][r.phase]
 v.text(605,262,title,16,g.FIRE if r.phase==3 else g.IVORY,true)
 if r.phase in [1,2,3,5,7]:
  v.text(918,261,"剩余 %d 秒"%maxi(0,ceili(r.at-g.s.clock)),13,g.BRASS,false,1)
 if r.phase==3:rescue(r)
 else:exchange(r)
 v.line(604,518,315)
 v.text(605,546,"信任  %d"%r.trust,14,g.JADE if r.trust>=60 else g.IVORY,true)
 v.text(917,546,"同行支援    伤害 +5%" if r.trust>=60 else "满 60 解锁伤害 +5%",13,g.JADE if r.trust>=60 else g.ASH,false,1)
 g.box(n,605,559,312,4,g.IRON)
 g.box(n,605,559,312*clampf(r.trust/60.0,0,1),4,g.JADE)
