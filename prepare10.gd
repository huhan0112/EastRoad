extends RefCounted
# The pre-flight sheet only references live equipment. The save contains
# normal gear transactions, never a temporary loadout or a cached DPS value.
const GOLD=Color("ffbf65")
const SKY=Color("8de3c5")
const RED=Color("ff9273")
const PAPER=Color("fff0d8")
const DIM=Color("cbc1b3")
const RULE=Color("4b4143")
const INK=Color("14141e")
const FOCUS=[0,0,1,3,0,1]
const BREAKS=["绞盘发亮时点它，或按 E 断链。","撞角冲过来时按 E，撕开铁甲。","先点幼虫，别让蜂后靠孵化回血。","鹿角蓄满电前按 E，把雷弹回去。","先点亮起的炮塔，泄压时按 D 齐射。","认准两盏闪灯，点中真正的信号车。"]
var g
var b
var v
var showing=false
var last_left=-1
var loaded_zone=-1
var picked_at=-10.0
var bright_row=-1

func init(owner):
 b=owner
 g=b.g
 v=b.view

func active():return showing and g.tab==9 and b.valid() and loaded_zone==b.area()

func open(percent=-1):
 if not b.valid() or g.s.dead or g.s.event not in ["","入口"]:return
 b.open_map(4)
 loaded_zone=b.area()
 showing=true
 last_left=percent
 picked_at=-10.0
 g.focus82=-1
 g.ui.queue_redraw()

func back():
 showing=false
 b.pick(4)

func safe():
 return active() and not g.s.dead and g.s.event in ["","入口"] and not g.combat()

func go():
 if not safe() or b.blocked(4)!="":return
 showing=false
 b.depart(4)

func power(i):
 # Sustained direct fire on an unarmoured target. Critical hits, stance
 # effects, charge shots, jam and the fourth-shot bonus remain situational.
 if not g.s.eq[i]:return 0.0
 return g.dmg(i)/g.cooldown(i)*b.battle.mastery()*(1.0+b.rack_bonus(0)*0.01)

func free_ammo(i):return i==1 and g.unique_effect(1)
func ammo(i):return g.s.inv[12 if i==0 else 6]
func reload_needed():
 for i in 2:
  if g.s.eq[i] and not free_ammo(i) and ammo(i)<(92+16*g.s.lv if i==0 else 176+36*g.s.lv):return true
 return false
func warn_ammo():
 for i in 2:
  if g.s.eq[i] and not free_ammo(i) and ammo(i)*g.cooldown(i)<36.0:return true
 return false

func feedback(i):
 picked_at=g.menu_clock
 bright_row=i
 g.chrome_dirty=true
 g.ui.queue_redraw()

func load_ammo():
 if not safe() or not reload_needed():return
 var s=g.s
 var d=b.data()
 if d.stock[2]>0:d.stock[2]-=1
 elif s.inv[7]>=3:s.inv[7]-=3
 else:return
 # Identical to the emergency magazine, which can exceed the scavenging cap.
 s.inv[12]+=18
 s.inv[6]+=32
 g.fx.sound("loot")
 g.banner("装入 18 支弩箭和 32 发子弹")
 feedback(4)
 g.save_game()

func mend():
 if not safe() or g.s.hp>=g.hpmax():return
 if g.s.journey.kits>0:g.repair()
 else:
  if g.s.inv[7]<4:return
  g.s.inv[7]-=4
  g.s.hp=minf(g.hpmax(),g.s.hp+32)
  g.save_game()
 g.fx.sound("metal")
 g.banner("已检修车身")
 feedback(3)

func upgrade(i,uid):
 if not safe() or g.s.slots[i]!=uid or not g.gear_idx.has(uid):return
 var piece=g.worn(i)
 if piece.plus>=15 or g.s.inv[7]<g.Loot.cost(piece):return
 g.improve(uid)
 feedback(i)

func put_on(i,uid):
 if not safe() or g.s.eq[i] or not g.gear_idx.has(uid) or g.gear_idx[uid].kind!=i:return
 g.wear(uid)
 feedback(i)

func hunt(i):
 if not safe():return
 b.hunt.select(i)
 b.open_map(6)

func mid():
 # Only one actionable recommendation competes with the launch control.
 if not g.s.eq[0] and not g.s.eq[1]:return ["先装上武器，追缉能指定部位。",1]
 if warn_ammo():return ["余弹撑不到 36 秒，先装一匣。",-1]
 if g.s.hp<g.hpmax()*0.7:return ["耐久偏低，出发前修好车。",-1]
 if g.dual() and (not g.s.eq[0] or not g.s.eq[1]):return ["双武器槽已开放，再装一把。",0 if not g.s.eq[0] else 1]
 if not g.s.eq[2]:return ["车头缺甲，装上能减轻撞击。",2]
 var lowest=15
 for i in 2:
  if g.s.eq[i]:lowest=mini(lowest,g.worn(i).plus)
 if lowest<mini(11,3+2*b.area()):
  return ["单炮位也能强化，先把火力提上来。" if not g.dual() else "强化任一武器，两把都能增伤。",-1]
 var mod=FOCUS[b.area()]
 if not b.rack_bonus(mod):return ["试试"+b.rack.PARTS[mod]+"，对付"+b.BOSS[b.area()]+"。",10+mod]
 if b.data().charge<4:return ["路上攒满四格电，带着齐射进场。",-1]
 return ["电量够了，留一轮齐射打断蓄力。",-1]

func shine(i,r):
 var t=g.menu_clock-picked_at
 if i!=bright_row or t>0.55 or t<0:return
 g.skin.mist(r,Color(SKY,0.22*(1-t/0.55)),Color(SKY,0),true)

func line_item(i,y):
 var s=g.s
 var r=Rect2(448,y,490,78)
 var uid=int(s.slots[i])
 var live=uid!=0
 if not live:uid=g.first_of(i)
 var piece=g.gear_idx.get(uid,{})
 var c=Color(g.Loot.COLORS[piece.grade]) if live else DIM
 var x=526
 v.ink(r,Color("211f28"))
 g.skin.mist(r,Color(c,0.10 if live else 0.04),Color(c,0),true)
 shine(i,r)
 g.box(g.ui,r.position.x,r.position.y+5,3,68,c if live else RULE)
 if not piece.is_empty():b.spoils.icon(g.ui,piece,458,y+8,60)
 else:g.cockpit.icon(g.ui,"shield" if i==2 else "attack",Vector2(486,y+39),39,Color("9d8c7f"))
 if live:
  v.fit(x,y+31,g.Loot.name_of(piece),186,17,c,true)
  var note=""
  if i<2:
   var count=("无限" if free_ammo(i) else str(ammo(i)))
   note="秒伤 %.1f    %s %s"%[power(i),"箭" if i==0 else "弹",count]
  else:note="车身减伤  %d%%"%roundi((1.0-g.armor())*100)
  v.text(x,y+57,note,14,DIM)
  g.bind_hit(Rect2(450,y,274,78),b.spoils.review.bind(uid),"打开装备详情    ·    "+g.Loot.trait_text(piece))
  var cost=g.Loot.cost(piece)
  var mark="已满级" if piece.plus>=15 else "强化  ·  %d 零件"%cost
  var hint="已强化至上限" if piece.plus>=15 else "强化到 +%d，花费 %d 零件"%[piece.plus+1,cost]
  if piece.plus<15 and s.inv[7]<cost:hint="还差 %d 零件"%(cost-s.inv[7])
  v.button(770,y+18,154,42,mark,upgrade.bind(i,uid),false,piece.plus<15 and s.inv[7]>=cost,"",15,hint)
 else:
  var prev=g.replacing(i)
  var note="空槽"
  if prev>=0:note="替换"+g.Loot.base_name(g.worn(prev))
  if i<2 and not g.dual() and prev>=0:note+="   ·   Lv.%d 双武器"%g.DUAL[s.k]
  v.fit(x,y+31,g.PART[i] if piece.is_empty() else g.Loot.name_of(piece),206,17,DIM,true)
  v.fit(x,y+57,note,227,14,GOLD if prev>=0 else DIM)
  if not piece.is_empty():v.button(770,y+18,154,42,"换上" if prev>=0 else "装上",put_on.bind(i,uid),false,true,"",15,note)
  else:v.button(770,y+18,154,42,"定向追缉",hunt.bind(i),false,true,"",15,"将"+g.PART[i]+"设为回报")

func draw():
 if not safe():
  showing=false
  v.map_screen()
  return
 var a=b.area()
 var s=g.s
 var n=g.ui
 var art=b.battle.view
 v.ink(Rect2(0,62,960,537),INK)
 art.bg(n,art.scenery(4,a),Rect2(0,62,427,350),0.5)
 g.skin.mist(Rect2(0,62,427,151),Color("100d18ed"),Color("100d1800"))
 g.skin.mist(Rect2(0,280,427,132),Color("120f1900"),Color("121019"))
 v.ink(Rect2(0,412,427,187),Color("121019"))
 g.shadow(n,Vector2(213,319),162,11)
 var u=0.0 if g.reduced else sin(g.menu_clock*3.3)
 var factor=[0.94,1.0,0.91,1.06,0.86,0.94][a]
 art.king(n,a,Vector2(212,317+u*(4.0 if a==2 else 1.0)),0,factor)
 v.text(27,100,b.GATES[a],16,GOLD,true)
 v.text(25,142,b.BOSS[a],30,PAPER,true)
 if last_left>=0:v.text(398,99,"上次剩余 %d%%"%last_left,15,RED,true,1)
 v.fit(27,362,BREAKS[a],385,17,PAPER,true)
 v.line(27,386,369,RULE)
 var tip=mid()
 g.cockpit.icon(n,"repair",Vector2(44,429),32)
 v.fit(70,436,tip[0],339,16,GOLD,true)
 var mission=FOCUS[a]
 if tip[1]>=10:mission=tip[1]-10
 var wanted=2
 if tip[1]>=0 and tip[1]<6:wanted=tip[1]
 elif s.eq[2]:
  wanted=1
  if s.eq[1] and (not s.eq[0] or g.worn(0).grade<g.worn(1).grade):wanted=0
 v.button(27,464,175,42,b.rack.PARTS[mission],b.open_rack.bind(mission),false,true,"forge",15,b.rack.desc(mission)+"    ·    查看模组与补给")
 v.button(214,464,182,42,"追缉"+g.PART[wanted],hunt.bind(wanted),false,true,"",15,"先选好回报，再决定是否出发")
 v.button(27,529,369,46,"返回关口",back,false,true,"map",16,"回到区域地图    Esc")
 v.line(448,129,488)
 v.text(451,97,"出发整备",19,PAPER,true)
 if b.data().guide:v.text(452,119,"先看武器和护甲，再按需维修、补弹。",13,DIM)
 var value=power(0)+power(1)
 v.text(692,97,"秒伤  %.1f"%value,16,SKY,true,0.5)
 var rates=Rect2(609,74,154,49)
 if g.hot(rates):g.hover_tip="两把武器的常态秒伤，含地区增伤和穿甲箭头，未计暴击与敌方护甲"
 g.stamp83(n,g.item_icon(7),801,81,30,30)
 v.text(838,101,"%d"%s.inv[7],16,GOLD,true)
 for i in 3:line_item(i,142+86*i)
 var kits=s.journey.kits
 var packs=b.data().stock[2]
 var hp=s.hp<g.hpmax()
 var loadable=reload_needed()
 v.text(452,436,"耐久  %d / %d"%[ceili(s.hp),roundi(g.hpmax())],15,PAPER,true)
 v.text(702,436,"弩箭  %d    子弹  %d"%[s.inv[12],s.inv[6]],15,PAPER,true)
 var heal="维修  ·  1 维修包" if kits>0 else "维修  ·  4 零件"
 var mag="装填  ·  1 弹匣" if packs>0 else "装填  ·  3 零件"
 var message="维修包库存 %d    ·    修复 %.1f 耐久"%[kits,30*(1+g.bonus("维修"))] if kits>0 else "用 4 零件修复 32 点耐久"
 v.button(448,451,236,44,heal if hp else "车身完好",mend,false,hp and (kits>0 or s.inv[7]>=4),"repair",15,message if hp else "")
 v.button(700,451,237,44,mag if loadable else "无需补弹",load_ammo,false,loadable and (packs>0 or s.inv[7]>=3),"pouch",15,("弹匣库存 %d    ·    补充 18 箭和 32 弹"%packs) if loadable else "")
 shine(3,Rect2(449,451,234,44))
 shine(4,Rect2(701,451,235,44))
 var reason=b.blocked(4)
 v.button(448,526,490,53,"挑战"+b.BOSS[a] if reason=="" else reason,go,true,reason=="","turn" if reason=="" else "lock",18)
