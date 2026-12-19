extends RefCounted
# Every roadside stop has one face, one decision and one tray of visible rewards.
# Details such as the reserve tank and fog loss belong to the hovered control.
const PAPER=Color("fff0d6")
const MINT=Color("97e2cc")
const EMBER=Color("ffb957")
const MUTED=Color("c6b8b0")
const ALERT=Color("ff875d")
const VIOLET=Color("cea4ff")
var b
var g
var tip=""
var key=""
var pos=Vector2.ZERO
func init(driver):
 b=driver
 g=driver.g

func over(r,detail,shortcut="",y=0):
 if r.has_point(g.cockpit.cursor()):
  tip=detail
  pos=Vector2(r.get_center().x,r.position.y-45 if y==0 else y)
  key=shortcut
  return true
 return false

func item(id,x,y,amount,detail="",tone=PAPER):
 var r=Rect2(x-3,y-20,82,40)
 var text=g.item_name(id) if detail=="" else detail
 var hot=over(r,text)
 if hot:g.dash.light(x+16,y,76,47,EMBER,0.42)
 g.stamp83(g,g.item_icon(id),x-1,y-17,34,34)
 g.label82(x+39,y+5,str(amount),15,EMBER if hot else tone)

func action(rect,caption,what,detail,main=false,enable=true,mark="",shortcut=""):
 var hot=over(rect,detail,shortcut)
 var text=caption+("   "+shortcut if shortcut!="" else "")
 g.cockpit.action(g,rect,text,main,enable,mark,16,hot)
 if enable:g.road_hits.push_front([rect,g.resolve.bind(g.s.event,what)])

func trade_slot(x,goods,cost,what,detail,shortcut,can):
 var r=Rect2(x,284,101,62)
 var message=detail if can else ("能源已满" if what=="fuel" and g.s.inv[11]>=12 else "还差 %d 零件"%(cost-g.s.inv[7]))
 var hot=over(r,message,shortcut)
 var tint=Color.WHITE if can else Color("817784")
 if can and hot:g.dash.light(x+47,305,145,95,EMBER,0.34)
 g.cockpit.plate(g,Rect2(x,288,101,55),"brass" if can else "steel",Color(1.36,1.31,1.18) if can and hot else tint)
 g.stamp83(g,g.item_icon(goods),x+14,296,37,37)
 g.cockpit.icon(g,"parts",Vector2(x+59,315),20,tint)
 g.label82(x+69,321,str(cost),16,EMBER if can else MUTED)
 if can:g.road_hits.push_front([r,g.resolve.bind(g.s.event,what)])

func leave(start=1043):
 var r=Rect2(start,290,1160-start,51)
 var hot=over(r,"继续赶路","Esc")
 g.cockpit.road_link(r,"离开",g.resolve.bind(g.s.event,"leave"),"right",PAPER if hot else MUTED,16)

func paint(ev):
 var idx=["阿遥","军火商","入口","站","箱"].find(ev)
 if idx<0:return
 var s=g.s
 var e=g.east
 var c=[MINT,EMBER,ALERT,MINT,VIOLET if s.gold else EMBER][idx]
 var title=["阿遥","流动军火商",b.name_at(1),"小林" if not e.camp.state().open[1] else "服务站","军用物资箱" if s.gold else "旧补给箱"][idx]
 var tag=["车友","以物易物","公路据点","服务站" if not e.camp.state().open[1] else "沿途补给","稀有" if s.gold else "路边拾获"][idx]
 tip=""
 g.motion.card(idx,c)
 g.label82(916,121,tag,14,c)
 g.label82(914,159,title,24,PAPER)
 var caption=""
 match ev:
  "站":
   var recruit=not e.camp.state().open[1]
   caption="“能搭个车吗？我会种菜。”" if recruit else "“换班前，歇一会儿吧。”"
   var boost=minf(12-s.inv[11],3.5 if recruit else 1.2)
   item(11,915,231,"+%.1f"%boost,"补能、储备补给，恢复 10 点耐久及护盾")
   item(7,1006,231,"+2","零件 +2，另得维修包 1 个")
   if recruit:item(8,1087,231,"+1","核心 +1，小林在家园种植食物")
   else:item(6,1087,231,"+18","补充子弹和弩箭，超额自动回收")
   action(Rect2(737,288,182,55),"接她上车" if recruit else "补给","supply","恢复菜园并领取本次补给" if recruit else "补充弹药、耐久与能源",true,true,"home" if recruit else "fuel","E")
   action(Rect2(928,288,128,55),"自动补给","auto","领取补给，此后经过服务站自动停靠",false,true,"","2")
   leave(1070)
  "阿遥":
   var newcomer=not e.camp.state().open[0]
   caption="“给口饭吃，我帮你做弩箭。”" if newcomer else ("“给你留的，别推辞。”" if s.friend>=60 else "“上回的药，还够用吗？”")
   item(9,915,231,"−1","持有 %d 份食物"%s.inv[9])
   g.dash.icon("right",998,231,17,c)
   item(10,1017,231,"+1","药品可在状态页使用")
   g.label82(1151,236,"+20",14,MINT,1)
   over(Rect2(1102,211,54,38),"好感  %d / 100"%s.friend)
   action(Rect2(738,288,175,55),"分口粮" if s.inv[9]>0 else "缺口粮","gift","邀请阿遥上车，在家园做弩箭" if newcomer else "交换药品并提升好感",true,s.inv[9]>0,"","E")
   action(Rect2(921,288,135,55),"问路","scout","预报前方两站，好感 +5",s.inv[9]<=0,true,"","2")
   leave(1070)
  "军火商":
   caption=["“有枪了？那就多带点子弹。”","“只收零件，别拿钱糊弄我。”","“两份零件，换你一箱弹药。”"][s.n%3]
   item(7,915,231,str(s.inv[7]),"随车零件")
   trade_slot(737,1,3,"buy","机枪 1 挺，附送 36 发子弹","1",s.inv[7]>=3)
   trade_slot(843,6,2,"ammo","子弹 36 发，弩箭 18 支","2",s.inv[7]>=2)
   trade_slot(949,11,2,"fuel","补充 4 份能源","3",s.inv[7]>=2 and s.inv[11]<12)
   leave(1064)
  "入口":
   var i=b.SITE[b.area()]
   var why=b.blocked(1) if i<0 else e.blocked(i,false)
   var waves=i+2 if i>=0 else 3
   var seconds=e.LIMIT[i] if i>=0 else 86
   var welcome=why=="" and b.row().post==0
   caption=(e.BOSS[i] if i>=0 else ["","","守林蜂群","","护炉兽群","失联车队"][b.area()])+"    ·    %d 波    %d 秒"%[waves,seconds]
   if i>=0:
    item(7,915,231,"+%d"%e.REWARD[i],"旧据点，路过时免费挑战")
    item(8,1002,231,"+%d"%(i+1),"核心")
    item(1 if i==0 and not e.data().clears[0] else 9,1089,231,"×1" if not i and not e.data().clears[0] else "+2",e.HELPS[i] if welcome else "获得装备及食物")
   else:
    item(7,915,231,"6+","随雾级和击杀数增加")
    item(8,1002,231,"1+","深雾有额外核心")
    g.cockpit.icon(g,"chip",Vector2(1107,232),36)
    g.label82(1130,237,"+1",15,PAPER)
    over(Rect2(1088,211,77,39),"随机通用模组，满阶后转为碎料")
   action(Rect2(738,287,293,55),"进入据点" if why=="" else "先整备","enter",("路过免能源    "+(e.HELPS[i] if welcome and i>=0 else "击退全部追兵")) if why=="" else why,true,true,"gate","E")
   leave()
  "箱":
   var first=s.n==1
   var cost=g.trip.pick_seconds()
   var safe=maxi(0,floori(s.gap*60/g.fog_speed()-cost))
   var time=ceili(s.left)
   caption="自动瞄准车后追兵" if first else ("必有稀有或更好的装备" if s.gold else "弹药、零件，偶尔能翻到装备")
   var plus=e.forge.parts()+(2 if g.variant(5,1) else 0)
   item(7,915,231,"+%d"%((4 if first else (6 if s.gold else 2))+plus),"零件")
   item(12,1001,231,"+%d"%(24 if first else (13 if s.gold else 5)),"弩箭，超出随车储量后折成碎料")
   item(6,1087,231,"+%d"%(24 if first or s.gold else 11),"子弹，超出随车储量后折成碎料")
   g.meter(741,270,414,s.left/300.0,ALERT if safe<10 else c)
   g.label82(1152,119,"%d:%02d"%[time/60,time%60],14,c,1)
   var dangerous=s.lv>=4 and s.opts[2] and s.gap<0.8+cost*g.fog_speed()/60
   var detail="拾取时雾距减少 %.2f km"%(cost*g.fog_speed()/60)
   if safe<60:detail+="，还能等 %d 秒"%safe
   if dangerous:detail="雾距过近，驾驶策略将自动弃箱"
   action(Rect2(738,288,291,55),"装上尾弩" if first else ("危险弃箱" if dangerous else "打开箱子"),"loot",detail,true,true,"bag","E")
   leave()
 b.view.road_text(915,192,caption,244,15,PAPER)
 if tip!="":g.cockpit.hover_label(g,pos.x,pos.y,tip,key)

func key_down(code):
 var ev=g.s.event
 if ev not in ["军火商","站","阿遥","箱","入口"]:return false
 if code==KEY_ESCAPE and not g.mini:
  g.resolve(ev,"leave")
  return true
 if ev=="军火商" and code in [KEY_1,KEY_2,KEY_3]:
  g.resolve(ev,["buy","ammo","fuel"][code-KEY_1])
  return true
 if code==KEY_2 and ev in ["站","阿遥"]:
  g.resolve(ev,"auto" if ev=="站" else "scout")
  return true
 return false
