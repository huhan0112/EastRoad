extends RefCounted
# A gear instance can move from a road drop or a receipt straight to its real
# mount. The icon and the swap preview are shared with the inventory screen.
const PAPER=Color("ffefd7")
const GOLD=Color("ffbd5d")
const GREEN=Color("8ae4bc")
const GRAY=Color("c2b9af")
const RED=Color("fc866e")
const SALE=Rect2(396,545,163,36)
const MAIN=["伤害","伤害","减伤","节能","车速","战利零件"]
var g
var b
var atlas
var offered=[]
var valid_until=0
var list=[]
var sig=[]
var journal_at=-200.0
var reward={}

func init(owner):
 b=owner
 g=owner.g
 atlas=g.view82.load_art("series/mile10/variants")

func clear():
 offered=[]
 valid_until=0
 list=[]
 sig=[]
 journal_at=-200.0
 reward={}

func icon(n,gear,x,y,side):
 var model=g.Loot.model(gear)
 if not model:
  g.stamp83(n,g.item_icon(gear.kind,gear.grade),x,y,side,side)
  return
 var ix=gear.kind*2+model-1
 n.draw_texture_rect_region(atlas,Rect2(roundf(x),roundf(y),side,side),Rect2(ix%4*176,ix/4*176,176,176))

func caption(item):
 var other=g.compare_gear(item)
 if other.is_empty():return "空槽可装" if item.id not in g.s.slots else "已装配"
 if other.kind!=item.kind:return "替换"+g.Loot.base_name(other)
 if item.kind<2:
  var row=g.prospective82(other,item)[0]
  if absf(row[2]-row[1])>=0.05:return "武器秒伤  %+.1f"%(row[2]-row[1])
 var key=MAIN[item.kind]
 var delta=g.Loot.summary(item).get(key,0)-g.Loot.summary(other).get(key,0)
 if delta==0:return g.Loot.base_name(other)+"  ·  查看词条"
 return key+"  %+d%%"%delta

func review(uid):
 if not g.gear_idx.has(uid):return
 g.trip.report_ready=false
 g.page(0)
 g.category=1
 g.pick_item(uid)
 var index=g.ordered_gear().find(g.gear_idx[uid])
 g.bag_page=maxi(0,index/30)
 g.compare=not g.compare_gear(g.gear_idx[uid]).is_empty()
 g.recent_loot={}
 g.open_desk()

func equip(uid):
 if g.s.dead or g.combat() or not g.gear_idx.has(uid) or uid in g.s.slots:return
 g.wear(uid)
 if uid in g.s.slots:b.coach.learn(b.coach.EQUIP,true)
 g.swap=0.6
 g.chrome_dirty=true
 if g.recent_loot.get("id",0)==uid:
  g.recent_loot={}
  g.say("装上  ·  "+g.Loot.name_of(g.gear_idx[uid]))
 g.queue_redraw()

func is_asking():return not offered.is_empty() and valid_until>=Time.get_ticks_msec()
func cancel():
 offered=[]
 valid_until=0
func invalidate():
 sig=[]
 cancel()

func choose_items():
 var keep={}
 var score={}
 for item in g.s.gear:
  var index=item.kind*3+g.Loot.model(item)
  var rank=item.grade*100000+item.plus*1000+item.level*100
  for x in item.mods.values():rank+=x
  if item.locked or item.id in g.s.slots or item.plus:rank+=2000000
  var old=score.get(index,-1)
  if rank>old:
   score[index]=rank
   keep[index]=item.id
 var out=[]
 for item in g.s.gear:
  if item.grade>1 or item.locked or item.plus!=0 or item.id in g.s.slots:continue
  var index=item.kind*3+g.Loot.model(item)
  if item.id==keep[index]:continue
  var other=g.gear_idx[keep[index]]
  if g.Loot.covers(other,item):out.append(item.id)
 return out

func confirm_sale():
 var items=choose_items()
 if items.is_empty() or g.combat() or g.s.dead or g.tab!=0 or g.compare or g.category not in [0,1]:return
 var amount=0
 for id in items:amount+=g.Loot.yield_parts(g.gear_idx[id])
 if items!=offered or valid_until<Time.get_ticks_msec():
  offered=items
  valid_until=Time.get_ticks_msec()+5500
  g.banner("重复装备 %d 件，可回收 %d 零件"%[items.size(),amount])
  return
 var scrap={}
 for uid in items:scrap[uid]=true
 var retained=[]
 for gear in g.s.gear:
  if scrap.has(gear.id):
   g.s.inv[gear.kind]-=1
   g.gear_idx.erase(gear.id)
  else:retained.append(gear)
 g.s.gear=retained
 g.s.inv[7]+=amount
 if scrap.has(g.current_uid):
  g.current_uid=0
  g.selected=7
  g.category=0
 if scrap.has(g.recent_loot.get("id",0)):g.recent_loot={}
 if scrap.has(g.confirm_uid):g.confirm_uid=0
 g.bag_page=0
 g.cell_signature=[]
 g.focus82=-1
 g.rebuild()
 g.fx.sound("metal")
 g.banner("回收完成    零件 +%d"%amount)
 g.save_game()
 clear()

func tidy():
 if g.category not in [0,1]:return
 var key=[g.s.serial,g.s.gear.size(),g.s.slots.duplicate(),g.confirm_uid]
 if key!=sig:
  list=choose_items()
  sig=key
 var asking=list==offered and valid_until>=Time.get_ticks_msec() and not list.is_empty()
 var n=list.size()
 var r=SALE
 var title=("确认回收 %d 件" if asking else "回收重复  %d")%n
 var hint="仅回收普通或优良的同型号弱件，保护已装、已锁、强化过及有更高词条的装备"
 if asking:
  var net=0
  for uid in offered:
   if g.gear_idx.has(uid):net+=g.Loot.yield_parts(g.gear_idx[uid])
  hint="再次点击回收 %d 件，获得 %d 零件"%[n,net]
 if g.combat():hint="交战中暂停回收"
 g.slab(r,confirm_sale,title,asking,n>0 and not g.combat(),"scrap",14,hint)
 if g.hot(r):g.hover_tip=hint

func footer_item(gear):
 var id=gear.id
 var c=Color(g.Loot.COLORS[gear.grade])
 var on=id in g.s.slots
 var hint=g.Loot.trait_text(gear)
 var info=caption(gear)
 var r=Rect2(617,204,379,82)
 var over=r.has_point(g.cockpit.cursor())
 g.dash.mist(r,Color(c,0.21 if over else 0.12),Color(c,0),true)
 g.box(g,617,204,3,82,c)
 g.dash.light(665,244,103,77,c,0.28)
 icon(g,gear,629,210,70)
 g.label82(709,235,g.Loot.GRADES[gear.grade]+"  ·  "+g.Loot.name_of(gear),18,c)
 b.view.road_text(709,265,info if on else info+"    ·    详情",282,14,GREEN if on else GRAY)
 g.road_hits.push_front([r,review.bind(id)])
 g.road_btn(1003,222,144,47,"已装上" if on else "装上   V",equip.bind(id),"",false,not on,16)
 if over:g.cockpit.hover_label(g,845,159,hint)
 if not g.reduced and gear.grade>=3:
  var t=g.menu_clock
  for i in 4:
   var p=Vector2(664,244)+Vector2(44,32)*Vector2.RIGHT.rotated(i*PI*0.5+t*0.75)
   g.dash.star(p.x,p.y,3+sin(t*4.1+i),Color(c,0.8))

func live_uid():
 if g.s.event=="回执":
  if g.menu_clock<b.end_at+b.receipt_delay:return 0
  return int(b.data().receipt.get("uid",0))
 if g.s.event=="战报" and not g.motion.finishing() and not g.s.east98.report.get("finale",false):return int(g.s.east98.report.get("uid",0))
 if not g.mini and g.menu_clock-g.recent_time<4.55 and g.s.event=="":return g.recent_loot.get("id",0)
 return 0

func quick():
 var uid=live_uid()
 if uid>0:equip(uid)

func pack_win(h,recap):
 journal_at=g.menu_clock
 reward={"kills":h.kills,"gain":recap.part,"intel":recap.intel,"loot":recap.loot,"charge":b.data().charge,"rare":h.rival>=0,"core":recap.core}
 if b.data().streak%5==0:g.mixer98.cue("stamp")

func road_drop():
 if g.choice() or g.combat() or g.s.event=="箱" or g.mini:return
 var item=g.recent_loot
 var now=g.menu_clock
 var loot_time=now-g.recent_time
 if not item.is_empty() and loot_time>4.55:
  g.recent_loot={}
  item={}
 if not item.is_empty() and g.gear_idx.has(item.id) and item.id not in g.s.slots:
  var c=Color(g.Loot.COLORS[item.grade])
  var y=68 if g.reduced else roundf(68+16*pow(maxf(0,1-loot_time*6),3))
  var r=Rect2(447,y,357,84)
  var detail=Rect2(447,y,241,84)
  var hot=detail.has_point(g.cockpit.cursor())
  g.dash.light(616,y+41,411,134,c,0.28)
  g.cockpit.panel(g,r)
  g.box(g,467,y,89,2,c)
  g.dash.mist(r.grow(-3),Color(c,0.16 if hot else 0.09),Color(c,0),true)
  icon(g,item,454,y+9,66)
  g.label82(523,y+33,g.Loot.GRADES[item.grade]+" · "+g.Loot.name_of(item),16,c)
  var teach=b.data().guide and not b.coach.knows(b.coach.EQUIP)
  b.view.road_text(523,y+60,"点图对比，按 V 快速装上" if teach else caption(item),166,13,PAPER)
  if hot:g.cockpit.hover_label(g,589,y+89,"查看战利品和当前装配对比")
  g.road_hits.push_front([detail,review.bind(item.id)])
  g.road_btn(688,y+22,106,41,"装上 V",equip.bind(item.id),"",true,true,15)
  if not g.reduced and loot_time<0.6 and item.grade>=2:
   for j in 9:
    var p=Vector2(487,y+42)+Vector2.RIGHT.rotated(TAU*j/9.0)*(34+50*loot_time)
    g.dash.star(p.x,p.y,4*(1-loot_time/0.6),c)
  return
 if reward.is_empty() or now-journal_at>=2.7 or g.s.event!="" or b.said.size() and now<b.burst_until:return
 var time=now-journal_at
 var count=b.data().streak
 var color=GOLD if reward.rare or count%5==0 else GREEN
 var x=1180 if g.reduced else roundf(1180+37*(1-smoothstep(0,0.19,time))+83*smoothstep(2.4,2.7,time))
 var r=Rect2(x-300,64,300,77)
 g.dash.mist(r,Color("13111c00"),Color("110e1bf4"),true)
 g.box(g,x-2,67,2,64,color)
 g.cockpit.cut(g,"hazards",6,Vector2(x-41,96),53)
 var title="精英击退" if reward.rare else "连胜  %d"%count
 g.label82(x-82,90,title,17,color,1)
 if count%5!=0:
  for j in 5:g.box(g,x-190+j*22,103,18,4,color if j<count%5 else Color("564942"))
 else:g.label82(x-82,115,"核心 +1    维修包 +1",14,PAPER,1)
 if r.has_point(g.cockpit.cursor()):g.cockpit.hover_label(g,x-136,147,"五连胜补给弹药、核心和维修包")
