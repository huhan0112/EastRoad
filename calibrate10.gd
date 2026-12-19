extends RefCounted

# A single replaceable secondary affix keeps each roll's identity. Improving
# a natural roll never consumes a donor or takes away its original property.
const PAPER=Color("ffefd7")
const GOLD=Color("ffc169")
const GREEN=Color("8ae4bc")
const GRAY=Color("c2b9af")
const RED=Color("ff926b")
const MAIN=[0,1,3,4,5,7]
const SYMBOL=["target","speed","bolt","shield","fuel","wheel","repair","parts","vib"]
const COMMIT=Rect2(704,522,211,46)
const PREVIEW=Rect2(439,522,252,46)
const NAMES=["零件","核心","模组碎料"]
var g
var b
var id=0
var selected=""
var mode=0
var donor=-1
var offset=0
var choices=[]
var quote=[]
var until=0
var workbench
var at=-500.0
var recent=""
var before=false
var bottom=1.0

func init(owner):
 b=owner
 g=b.g
func clear():
 id=0
 selected=""
 mode=0
 donor=-1
 offset=0
 choices=[]
 cancel()
 at=-500.0
 recent=""
 before=false

func active():return id>0 and g.tab==0 and g.gear_idx.has(id)
func item():return g.gear_idx.get(id,{})
func cancel():
 quote=[]
 until=0
func asking():return not quote.is_empty() and Time.get_ticks_msec()<until
func available():return b.valid() and (b.data().zones[0].post>0 or b.won(0))
func cap(key):return g.Loot.LIMIT[g.Loot.AFFIX.find(key)]
func ordered(gear):
 var keys=[]
 for key in g.Loot.AFFIX:
  if gear.mods.has(key):keys.append(key)
 return keys
func open(uid):
 if g.combat() or g.s.dead or not available():return
 var piece=g.gear_idx.get(uid,{})
 if piece.is_empty() or piece.grade<2 or ordered(piece).is_empty():return
 clear()
 id=uid
 before=g.compare
 g.compare=false
 g.confirm_uid=0
 b.spoils.cancel()
 g.focus82=-1
 if workbench==null:workbench=g.view82.load_art("series/mile10/caliper")
 # Anchor the visible bottom of every different silhouette to the work mat.
 var m=g.Loot.model(piece)
 if m:
  var ix=piece.kind*2+m-1
  var region=b.spoils.atlas.get_image().get_region(Rect2i(ix%4*176,ix/4*176,176,176))
  bottom=region.get_used_rect().end.y/176.0
 else:
  var size=g.item_icon(piece.kind,piece.grade).get_size()
  bottom=0.5+minf(1.0,size.y/size.x)*0.5
 var keys=ordered(piece)
 selected=keys[0]
 for key in keys:
  if piece.mods[key]<cap(key):
   selected=key
   break
 g.ui.queue_redraw()

func back():
 if asking():
  cancel()
 elif mode==1:
  mode=0
  donor=-1
  offset=0
 else:
  if g.gear_idx.has(id):
   g.pick_item(id)
   g.compare=before and not g.compare_gear(item()).is_empty()
   g.bag_page=maxi(0,g.ordered_gear().find(item())/30)
   g.cell_signature=[]
  clear()
 g.focus82=-1
 g.ui.queue_redraw()

func select(key):
 if not active() or not item().mods.has(key):return
 cancel()
 selected=key
 donor=-1
 offset=0
 mode=0
 g.focus82=-1

func editable(piece,key):
 if key not in g.Loot.AFFIX or not piece.mods.has(key) or key==g.Loot.AFFIX[MAIN[piece.kind]]:return false
 return piece.get("socket10",key)==key

func suitable(piece,other,key,target):
 if piece.id==other.id or piece.kind!=other.kind or other.locked or other.plus!=0 or other.grade==6:return false
 if other.id in g.s.slots or not other.mods.has(target) or target not in g.Loot.AFFIX:return false
 if piece.mods.has(target) and (target!=key or piece.mods[key]>=other.mods[target]):return false
 if other.mods[target]<=0 or other.mods[target]>cap(target):return false
 return editable(piece,key)

func donors():
 if not active() or not editable(item(),selected):return
 var piece=item()
 var group={}
 for other in g.s.gear:
  if other.kind!=piece.kind:continue
  for key in other.mods:
   if not suitable(piece,other,selected,key):continue
   var stat=int(other.mods[key])
   # At equal values present the lowest-quality donor. Protected and unique
   # pieces never enter this list, even if the preview outlives a lock change.
   var code=key+str(stat)
   var rank=other.grade*100+other.level
   if group.has(code) and group[code][3]<=rank:continue
   group[code]=[other.id,key,stat,rank]
 choices=group.values()
 choices.sort_custom(func(v,w):
  if v[1]==w[1]:return v[2]>w[2]
  return g.Loot.AFFIX.find(v[1])<g.Loot.AFFIX.find(w[1]))
 mode=1
 donor=0 if choices.size() else -1
 offset=0
 cancel()
 g.focus82=-1

func browse(num):
 if not active() or mode!=1 or choices.is_empty():return
 offset=clampi(num,0,(choices.size()-1)/4)
 choose(offset*4)
func choose(i):
 if i<0 or i>=choices.size():return
 cancel()
 donor=i
 g.focus82=-1

func price(piece,key,replace):
 var ratio=clampf(float(piece.mods[key])/cap(key),0.0,1.0)
 var n=piece.grade
 if replace:return [54+n*25,3+n,8+n*4]
 return [n*13+roundi(12.0+104*pow(ratio,3.0)),1+n/2+int(ratio*3),n*2+int(9*ratio)]

func funds():return [g.s.inv[7],g.s.inv[8],b.data().tokens]
func affordable(cost):
 var owned=funds()
 for i in 3:
  if owned[i]<cost[i]:return false
 return true

func operation():
 if not active() or g.s.dead or g.combat() or not available():return []
 var piece=item()
 if piece.grade<2 or not piece.mods.has(selected) or selected not in g.Loot.AFFIX:return []
 var prev=int(piece.mods[selected])
 if mode==0:
  if prev>=cap(selected):return []
  return [id,selected,prev,0,selected,prev+1,price(piece,selected,false)]
 if donor<0 or donor>=choices.size():return []
 var entry=choices[donor]
 var other=g.gear_idx.get(entry[0],{})
 if other.is_empty() or not suitable(piece,other,selected,entry[1]) or other.mods[entry[1]]!=entry[2]:return []
 return [id,selected,prev,entry[0],entry[1],entry[2],price(piece,selected,true)]

func commit():
 if g.menu_clock-at<0.20:return
 var plan=operation()
 if plan.is_empty() or not affordable(plan[6]):return
 if mode==1 and (not asking() or plan!=quote):
  quote=plan
  until=Time.get_ticks_msec()+7000
  return
 var piece=item()
 if mode==1:
  var uid=plan[3]
  var other=g.gear_idx[uid]
  g.s.inv[other.kind]-=1
  g.s.gear.erase(other)
  g.gear_idx.erase(uid)
  if g.recent_loot.get("id",0)==uid:g.recent_loot={}
  piece.mods.erase(selected)
  piece.socket10=plan[4]
 g.s.inv[7]-=plan[6][0]
 g.s.inv[8]-=plan[6][1]
 b.data().tokens-=plan[6][2]
 piece.mods[plan[4]]=plan[5]
 selected=plan[4]
 recent=("移植  " if mode==1 else "精调  ")+selected+"  +%d%%"%plan[5]
 at=g.menu_clock
 mode=0
 offset=0
 donor=-1
 choices=[]
 cancel()
 g.focus82=-1
 g.confirm_uid=0
 g.cell_signature=[]
 g.rebuild()
 g.chrome_dirty=true
 g.save_game()
 g.fx.sound("upgrade")
 g.ui.queue_redraw()

func draw():
 var n=g.ui
 var gear=item()
 var tint=Color(g.Loot.COLORS[gear.grade])
 var age=g.menu_clock-at
 n.draw_texture_rect(workbench,Rect2(0,62,960,537),false)
 g.skin.mist(Rect2(0,440,440,159),Color("12111d00"),Color("12111df9"))
 g.skin.mist(Rect2(304,62,255,537),Color("13131e00"),Color("10111ae1"),true)
 g.shadow(n,Vector2(185,451),93,11)
 g.skin.light(176,335,306,295,tint,0.22)
 b.spoils.icon(n,gear,80,roundf(451-210*bottom),210)
 if not g.reduced and age<1.1:
  for i in 21:
   var t=clampf(age*(0.90+0.12*(i%5)),0,1)
   var p=Vector2(198,326)+Vector2(cos(i*1.4)*(40+i*8)*t,-sin(PI*t)*(40+i*4)+117*t)
   g.box(n,roundi(p.x),roundi(p.y),i%3+2,2,Color(GOLD,1.0-t))
 g.slab(Rect2(19,81,119,36),back,"返回" if mode or asking() else "背包",false,true,"left")
 g.ui_type(185,509,g.Loot.GRADES[gear.grade]+"    Lv.%d"%gear.level,16,tint,true,0.5)
 g.ui_type(185,539,g.Loot.name_of(gear),26,PAPER,true,0.5)
 g.ui_type(185,570,recent if age<2.2 else g.Loot.trait_text(gear),14,GREEN if age<2.2 else GRAY,false,0.5)
 g.skin.frame(Rect2(411,76,529,510))
 g.cockpit.icon(n,"bench",Vector2(459,112),38)
 g.ui_type(492,120,"移植词条" if mode else "精调台",21,PAPER,true)
 if mode==0:
  g.ui_type(913,119,"每次提高 1%",14,GOLD,true,1)
 else:g.ui_type(913,119,"只可改动一个词条位",14,GOLD,true,1)
 g.box(n,436,146,478,1,Color("58443e"))
 if mode==0:draw_keys(gear)
 else:draw_donors(gear)
 var plan=operation()
 if not plan.is_empty():
  var pay=plan[6]
  var have=funds()
  for j in 3:
   var cx=446+j*163
   var r=Rect2(cx-10,468,149,42)
   g.cockpit.icon(n,["parts","core","chip"][j],Vector2(cx+11,490),32)
   g.ui_type(cx+35,496,"%d  /  %d"%[have[j],pay[j]],15,PAPER if have[j]>=pay[j] else RED,true)
   if g.hot(r):g.hover_tip=NAMES[j]+"   现有 %d    消耗 %d"%[have[j],pay[j]]
  var text="精调    +1%" if mode==0 else ("确认拆件" if asking() else "拆件移植")
  g.slab(COMMIT,commit,text if affordable(pay) else "材料不足",true,affordable(pay),"forge",16)
 else:
  g.ui_type(674,496,"暂无可用备件" if mode else "这条属性已满",15,GOLD,true,0.5)
  g.slab(COMMIT,commit,"移植" if mode else "已满",false,false,"forge",15)
 if mode==0:
  var change=editable(gear,selected)
  var reason="拆用同部位备件的一条属性。只影响选中的位置。" if change else ("主词条不能移植" if g.Loot.AFFIX[MAIN[gear.kind]]==selected else "仅可重复移植已改动的位置")
  g.slab(PREVIEW,donors,"移植词条" if change else ("固定主词条" if g.Loot.AFFIX[MAIN[gear.kind]]==selected else "移植位已固定"),false,change,"swap",15,reason)
  if g.hot(PREVIEW):g.hover_tip=reason
 else:g.slab(PREVIEW,back,"取消拆件" if asking() else "返回精调",false,true,"left",15)

func draw_keys(gear):
 var n=g.ui
 var keys=ordered(gear)
 var slots=keys.size()
 var gap=clampi(238/maxi(1,slots),49,66)
 for j in slots:
  var y=157+j*gap
  var key=keys[j]
  var index=g.Loot.AFFIX.find(key)
  var value=int(gear.mods[key])
  var limit=cap(key)
  var flag=key==selected
  var r=Rect2(434,y,484,gap-3)
  var c=GOLD if flag else (PAPER if g.hot(r) else GRAY)
  var row=r.get_center().y
  if flag or g.hot(r):
   g.skin.mist(r,Color(c,0.20 if flag else 0.10),Color(c,0.02),true)
   g.box(n,434,y+2,3,gap-7,c)
  g.skin.icon(SYMBOL[index],460,row,22,c)
  g.ui_type(483,row+6,key,16,c,true)
  if index==MAIN[gear.kind]:g.skin.icon("lock",566,row,15,GRAY)
  elif gear.get("socket10","")==key:g.skin.icon("swap",566,row,18,GREEN)
  g.box(n,601,row-3,170,6,Color("413a3e"))
  g.box(n,601,row-3,170.0*value/limit,6,GREEN if value>=limit else c)
  if flag and value<limit:g.box(n,601+170.0*value/limit,row-3,170.0/limit,6,GREEN)
  g.ui_type(893,row+6,"%d / %d%%"%[value,limit],15,c,true,1)
  g.bind_hit(r,select.bind(key),key+"   基础词条上限 %d%%，不含强化加成"%limit)
 var actual=gear.mods[selected]
 var detail=selected+"    +%d%%   →   +%d%%"%[int(actual),mini(cap(selected),int(actual)+1)]
 g.box(n,436,413,478,1,Color("58443e"))
 g.ui_type(674,449,detail,18,GREEN,true,0.5)

func draw_donors(gear):
 var n=g.ui
 if choices.is_empty():
  g.cockpit.icon(n,"gear",Vector2(676,245),69)
  g.ui_type(674,320,"需要同部位、带词条的备件",17,PAPER,true,0.5)
  g.ui_type(674,353,"已装、锁定、强化和唯一装备受保护",14,GRAY,false,0.5)
  return
 var pages=ceili(choices.size()/4.0)
 for j in 4:
  var i=offset*4+j
  if i>=choices.size():break
  var entry=choices[i]
  var other=g.gear_idx.get(entry[0],{})
  if other.is_empty():continue
  var y=154+j*51
  var c=Color(g.Loot.COLORS[other.grade])
  var r=Rect2(434,y,484,49)
  if i==donor or g.hot(r):
   g.skin.mist(r,Color(c,0.19),Color(c,0.02),true)
   g.box(n,434,y+2,3,45,c)
  b.spoils.icon(n,other,448,y+2,44)
  g.ui_type(501,y+30,g.Loot.name_of(other),15,c,true)
  g.ui_type(646,y+30,"Lv.%d"%other.level,14,GRAY)
  g.ui_type(891,y+30,entry[1]+"  +%d%%"%entry[2],16,PAPER,true,1)
  var stats=[]
  for key in other.mods:stats.append(key+" +%d%%"%other.mods[key])
  g.bind_hit(r,choose.bind(i),"拆件  ·  "+g.Loot.GRADES[other.grade]+g.Loot.name_of(other)+"    "+"   ".join(stats))
 for j in 2:
  var k=offset+(-1 if j==0 else 1)
  g.slab(Rect2(439+j*384,365,91,31),browse.bind(k),"上一页" if j==0 else "下一页",false,k>=0 and k<pages,"",14)
 g.ui_type(675,387,"%d / %d"%[offset+1,pages],15,GRAY,true,0.5)
 g.box(n,436,407,478,1,Color("58443e"))
 var plan=operation()
 if plan.is_empty():return
 var old=selected+" +%d%%"%gear.mods[selected]
 var new_name=plan[4]+" +%d%%"%plan[5]
 g.ui_type(674,431,old+"    →    "+new_name,16,GREEN,true,0.5)
 var src=g.gear_idx[plan[3]]
 var label="消耗 "+g.Loot.GRADES[src.grade]+g.Loot.name_of(src)+"  ·  编号 %d"%src.id
 g.ui_type(674,456,("不可撤销    " if asking() else "")+label,14,RED if asking() else GOLD,true,0.5)
