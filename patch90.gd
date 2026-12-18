extends RefCounted

const TITLES=["锈铁皮","蓝路牌","轮胎胶","陶瓷甲","铜丝网","鳞钢甲"]
const TINT=["db8759","72baff","c8babc","fff0c8","e8a95a","86cfc9"]
const LIMIT=[32,43,44,48,45,58]
var g
var selected=0
var try_on=false
var spark_until=0.0
var spark_slot=-1
var surfaces97={}
var materials97={}
var body97
var chassis97=-1
var points=[]
var kind=0
func init(game):
 g=game
func ensure():
 if g.s.is_empty():return
 if not g.s.has("patch90"):
  g.s.patch90={"stock":[[32,32],[43],[44],[48],[45],[58]],"slots":[]}
  if g.s.get("eq",[]).size()>2 and g.s.eq[2]:g.s.patch90.slots.append([0,32])
 var p=g.s.patch90
 for i in p.stock.size():
  for j in p.stock[i].size():p.stock[i][j]=int(p.stock[i][j])
 for a in p.slots:
  if not a.is_empty():
   a[0]=clampi(int(a[0]),0,5)
   a[1]=clampi(int(a[1]),0,LIMIT[a[0]])
 var n=zones().size()
 while p.slots.size()<n:p.slots.append([])
 while p.slots.size()>n:
  var old=p.slots.pop_back()
  if not old.is_empty():p.stock[old[0]].append(old[1])
 selected=clampi(selected,0,n-1)
# Percentages of the cropped side view, ordered from tail to nose.
# Adjacent panels share anchors across upgrades, never item identities.
const MOUNTS=[
 [[17,51,12,7],[36,62,10,8],[56,51,13,10]],
 [[16,64,14,14],[30,65,10,10],[55,50,12,9]],
 [[19,48,12,8],[34,56,12,10],[50,72,12,8],[68,48,11,9]],
 [[12,43,16,15],[28,43,16,15],[42,54,9,17],[54,54,13,17],[66,54,10,17]],
 [[12,39,15,12],[29,39,16,12],[39,53,8,15],[50,55,11,15],[61,50,9,21],[76,37,11,9]],
 [[10,35,13,11],[26,35,14,11],[39,40,11,14],[50,55,10,14],[61,51,10,19],[74,40,11,10]],
 [[11,39,12,10],[24,39,12,10],[37,39,12,10],[50,49,10,16],[62,49,10,16],[76,38,11,9]],
 [[9,49,11,10],[22,49,13,11],[35,50,11,12],[44,57,7,10],[52,51,9,15],[63,51,10,14],[76,43,11,10]],
 [[10,35,15,8],[11,49,15,12],[25,35,12,8],[31,50,13,10],[43,55,9,6],[49,25,10,6],[62,51,10,11],[75,51,10,7]],
 [[13,57,13,6],[23,39,8,7],[29,54,10,7],[41,17,9,6],[51,25,10,6],[65,51,9,11],[75,54,8,8],[82,61,5,6]],
 [[10,54,13,14],[25,54,14,14],[39,54,12,14]],
 [[10,56,13,13],[24,56,13,13],[38,56,12,13],[60,72,9,8]],
 [[10,55,13,10],[24,55,12,10],[35,49,8,12],[36,65,10,9],[57,67,16,11]],
 [[14,54,12,12],[28,54,10,11],[38,54,9,11],[48,54,9,11],[57,54,8,11],[70,54,14,13]],
 [[13,64,10,10],[25,64,12,10],[38,64,12,10],[51,64,12,10],[63,64,9,10],[75,64,12,10]],
 [[11,61,10,10],[23,61,12,10],[36,61,12,10],[49,61,12,10],[60,61,9,10],[72,61,11,10],[83,61,8,9]],
 [[13,55,9,10],[23,55,10,10],[34,55,11,10],[46,55,11,10],[57,55,9,10],[60,68,9,10],[73,57,12,9],[83,54,7,8]],
 [[7,64,8,10],[17,66,10,9],[27,66,9,9],[37,66,10,9],[47,66,9,9],[55,66,7,9],[64,65,9,11],[76,60,10,9],[85,61,7,8]],
 [[7,67,7,7],[19,65,8,7],[28,65,9,7],[38,65,9,7],[48,65,9,7],[58,65,9,7],[69,65,9,7],[80,66,9,7],[88,67,6,6]],
 [[8,70,7,4],[17,70,9,4],[27,70,9,4],[37,70,9,4],[47,70,9,4],[57,70,9,4],[66,70,7,5],[75,64,7,8],[82,66,6,6],[88,74,5,6]],
 [[20,52,9,8],[37,59,10,10],[56,50,10,9]],
 [[12,51,14,12],[31,56,10,9],[58,48,11,10]],
 [[24,40,10,10],[37,56,12,15],[50,59,12,16],[60,57,8,12]],
 [[30,51,11,14],[40,60,9,16],[50,60,10,18],[61,60,10,18],[69,55,5,13]],
 [[30,52,11,14],[40,64,9,16],[50,59,10,22],[61,57,10,19],[70,56,7,15]],
 [[26,38,9,11],[37,56,9,17],[48,59,11,20],[60,59,11,20],[68,53,5,14]],
 [[31,50,9,14],[41,54,9,15],[51,56,10,21],[62,56,10,20],[69,49,4,13],[80,40,9,8]],
 [[31,42,8,10],[40,53,8,14],[49,56,9,18],[59,60,9,18],[68,58,7,15],[81,47,7,6]],
 [[29,57,8,8],[39,63,10,12],[49,65,9,12],[59,65,9,14],[68,66,8,10],[80,61,8,7]],
 [[30,59,8,8],[40,59,9,8],[50,65,9,11],[60,67,9,10],[69,65,8,10],[81,64,9,7]]]
const FEATURES=["通用修补  ·  拦截 22%","斜面钢板  ·  正面拦截 34%","缓冲扑击  ·  后方拦截 42%","隔热拼片  ·  火山区拦截 48%","导电铜网  ·  受击充盾 2 点","交叠甲片  ·  全向拦截 35%"]
func zones():return MOUNTS[g.s.k*10+g.stage()]
func give(id:int):
 if id>=0 and id<6:g.s.patch90.stock[id].append(LIMIT[id])
func mitigate(dmg,front):
 var slots=g.s.patch90.slots
 for j in slots.size():
  var i=slots.size()-j-1 if front else j
  var a=slots[i]
  if a.is_empty() or a[1]<=0:continue
  var k=int(a[0])
  var ratio=[0.22,0.34 if front else 0.25,0.25 if front else 0.42,0.48 if g.Route.region(g.s.d)==4 else 0.26,0.19,0.35][k]
  var blocked=minf(dmg*ratio,a[1])
  a[1]-=ceili(blocked)
  if k==4:g.s.journey.guard=minf(g.trip.max_guard(),g.s.journey.guard+2)
  return dmg-blocked
 return dmg
func rect(r,z):
 var center=r.position+r.size*Vector2(z[0],z[1])*0.01
 var size=r.size*Vector2(z[2],z[3])*0.01
 size.x=minf(size.x,2.65*size.y)
 size.y=minf(size.y,size.x*0.89)
 return Rect2((center-size/2).round(),size.round())
func paint(node,r,_live):
 if not g.s.has("patch90"):return
 var zz=zones()
 var slots=g.s.patch90.slots
 for i in mini(zz.size(),slots.size()):
  if slots[i].is_empty():continue
  var q=rect(r,zz[i])
  if _live:q.position.y+=g.pitch97*(zz[i][0]*0.02-1.0)*(1.0-zz[i][1]*0.01)
  mounted97(node,q,i,slots[i],false)
func cancel_preview94():
 try_on=false
 g.focus82=-1
func pick(i):
 selected=i
 g.focus82=-1
 try_on=false
func choose(i):
 kind=i
 try_on=not g.s.patch90.stock[i].is_empty()
 g.focus82=-1
func install():
 ensure()
 var p=g.s.patch90
 if p.stock[kind].is_empty():return
 var old=p.slots[selected]
 p.stock[kind].sort()
 p.slots[selected]=[kind,p.stock[kind].pop_back()]
 if not old.is_empty():p.stock[old[0]].append(old[1])
 _weld()
 g.banner("已铆接  ·  "+TITLES[kind])
 g.save_game()
func take_off():
 g.focus82=-1
 ensure()
 var p=g.s.patch90
 var a=p.slots[selected]
 if a.is_empty():return
 p.stock[a[0]].append(a[1])
 p.slots[selected]=[]
 try_on=false
 g.save_game()
func repair():
 ensure()
 var a=g.s.patch90.slots[selected]
 if a.is_empty() or a[1]>=LIMIT[a[0]] or g.s.inv[7]<1:return
 g.s.inv[7]-=1
 a[1]=LIMIT[a[0]]
 _weld()
 g.save_game()

func fill():
 g.focus82=-1
 try_on=false
 var p=g.s.patch90
 for j in p.slots.size():
  if not p.slots[j].is_empty():continue
  for k in [kind,5,2,1,3,4,0]:
   if p.stock[k].is_empty():continue
   p.stock[k].sort()
   if p.stock[k].back()<=0:continue
   p.slots[j]=[k,p.stock[k].pop_back()]
   break
 g.save_game()
# Cut the patch against the actual body silhouette at native resolution.
# Cache by mount and material, never by continuously changing durability.
func surface97(i,k):
 var id=g.s.k*10+g.stage()
 if chassis97!=id:
  chassis97=id
  surfaces97.clear()
  body97=g.rider95.pixels(g.art[g.car(g.s.k,g.stage())])
 var key=i*6+k
 if surfaces97.has(key):return surfaces97[key]
 if not materials97.has(k):materials97[k]=g.rider95.pixels(g.cabin.images.plates[k])
 var src=materials97[k]
 var z=zones()[i]
 var bounds=rect(Rect2(Vector2.ZERO,Vector2(body97.get_size())),z)
 var w=maxi(2,int(bounds.size.x))
 var h=maxi(2,int(bounds.size.y))
 var img=Image.create(w,h,false,Image.FORMAT_RGBA8)
 var slope=clampf((float(z[0])-46.0)/470.0,-0.065,0.085)
 for y in h:
  for x in w:
   var ax=int(bounds.position.x)+x
   var ay=int(bounds.position.y)+y
   if ax<0 or ay<0 or ax>=body97.get_width() or ay>=body97.get_height():continue
   var paint=body97.get_pixel(ax,ay)
   if paint.a<0.60:continue
   var v=(y+0.5)/h
   var u=((x+0.5)/w-0.5-slope*(v-0.5))/(0.92-0.055*v)+0.5
   var edge=minf(minf(u,1-u)*w,minf(v,1-v)*h)
   if edge<0 or (minf(u,1-u)*w+minf(v,1-v)*h)<h*0.17:continue
   var col=src.get_pixel(clampi(int(u*src.get_width()),0,src.get_width()-1),clampi(int(v*src.get_height()),0,src.get_height()-1))
   var metal=Color("393442").lerp(col,col.a).lerp(paint,0.32)
   metal=metal.darkened(clampf(v*0.17+(0.45-paint.v)*0.35,0,0.34))
   if edge<maxf(1.0,h*0.052):metal=Color("1f1825")
   elif v<0.12:metal=metal.lightened(0.26)
   elif v>0.84:metal=metal.darkened(0.38)
   var bolt=Vector2((minf(u,1-u)-0.15)*w,(minf(v,1-v)-0.23)*h)
   if bolt.length()<h*0.078:
    metal=Color("e0bb85") if bolt.y<0 and bolt.length()<h*0.054 else Color("231d26")
   metal.a=paint.a
   img.set_pixel(x,y,metal)
 if g.testing():assert(img.get_used_rect().has_area())
 img.generate_mipmaps()
 surfaces97[key]=ImageTexture.create_from_image(img)
 return surfaces97[key]

func mounted97(node,r,i,a,preview):
 var k=int(a[0])
 var tex=surface97(i,k)
 var wear=clampf(1.0-float(a[1])/LIMIT[k],0,1)
 var tint=Color.WHITE.darkened(wear*0.44)
 if preview:tint=Color(1.16,1.10,0.85,0.86)
 node.draw_texture_rect(tex,Rect2(r.position+Vector2(0,1),r.size),false,Color("241525ab"))
 node.draw_texture_rect(tex,r,false,tint)
 damage97(node,r,a,preview,wear)

func plate(node,r,a,preview=false):
 var k=int(a[0])
 var wear=clampf(1.0-float(a[1])/LIMIT[k],0,1)
 var tint=Color.WHITE.darkened(wear*0.53)
 if preview:tint=Color(1.0,0.94,0.77,0.82)
 var tex=g.cabin.images.plates[k]
 var h=maxf(1,r.size.y)
 var w=maxf(1,r.size.x)
 var edge=Rect2(r.position+Vector2(0,1),r.size)
 node.draw_texture_rect(tex,edge,false,Color("1e121cbd"))
 node.draw_texture_rect(tex,r,false,tint)
 damage97(node,r,a,preview,wear)

func damage97(node,r,a,preview,wear):
 var w=r.size.x
 var h=r.size.y
 if wear>0.35 and not preview:
  var c=r.get_center()
  var pts=PackedVector2Array([c+Vector2(-0.22*w,-h*0.45),c+Vector2(-0.05*w,-h*0.09),c+Vector2(-0.15*w,0.11*h),c+Vector2(0.13*w,0.45*h)])
  node.draw_polyline(pts,Color("261824"),maxf(1,h*0.075))
  if wear>0.7:node.draw_line(pts[1],c+Vector2(0.26*w,-0.22*h),Color("271b26"),maxf(1,h*0.06))
 if a[1]<=0:node.draw_line(r.position+Vector2(1,1),r.end-Vector2(1,1),Color("ee6c48"),maxf(1,h*0.11))

func _target(i):
 return Rect2(18+i*155,419,149,166)
func _panel(glow,center):
 g.skin.light(center.x,center.y,128,90,glow,0.16)
func _fasten(i):
 if g.reduced or g.menu_clock>=spark_until or i!=spark_slot:return
 var phase=clampf(1-(spark_until-g.menu_clock)/0.43,0,1)
 var p=points[i].get_center()
 for j in 11:
  var direction=Vector2.RIGHT.rotated(j*2.39)
  var end=p+direction*(8+phase*(16+j*2))+Vector2(0,24*phase*phase)
  g.ui.draw_line(end-direction*5,end,Color("ffe2a3",1-phase),2)
func _weld():
 g.focus82=-1
 try_on=false
 spark_until=g.menu_clock+0.43
 spark_slot=selected
func draw():
 var p=g.s.patch90
 var zz=zones()
 if p.slots.size()!=zz.size():ensure()
 selected=clampi(selected,0,zz.size()-1)
 var current=p.slots[selected]
 var empty=current.is_empty()
 var hover=-1
 for i in 6:
  if g.hot(_target(i)) or g.focus_rect94==_target(i):hover=i
 var sample=hover if hover>=0 else (kind if try_on or empty else current[0])
 var owned=not p.stock[sample].is_empty()
 var remaining=int(p.stock[sample].max()) if owned else LIMIT[sample]
 var preview=owned and (hover>=0 or try_on)
 var c=Color(TINT[sample])
 g.box(g.ui,656,76,286,330,g.COAL)
 g.cabin.panorama(g.ui,"garage",Rect2(21,79,620,324))
 g.skin.mist(Rect2(21,79,620,112),Color("100c1cfa"),Color("100c1c00"))
 g.skin.mist(Rect2(21,304,620,99),Color("100c1c00"),Color("100c1cfa"))
 g.ui_type(40,114,g.NAMES[g.s.k*10+g.stage()],20,g.IVORY,true)
 g.ui_type(622,112,"已安装  %d / %d"%[p.slots.size()-p.slots.count([]),p.slots.size()],15,g.BRASS,true,1)
 var tex=g.vehicle95(g.s.k,g.stage())
 var w=minf(569,206*tex.get_size().aspect())
 var h=w/tex.get_size().aspect()
 var r=Rect2(331-w/2,343-h,w,h)
 g.shadow(g.ui,Vector2(331,343),w*0.46,8)
 g.ui.draw_texture_rect(tex,r,false)
 points.clear()
 for i in zz.size():
  var q=rect(r,zz[i])
  points.append(q)
  var hot=g.hot(q.grow(3))
  var active=selected==i
  if active and preview:
   mounted97(g.ui,q,i,[sample,remaining],true)
  elif not p.slots[i].is_empty():
   mounted97(g.ui,q,i,p.slots[i],false)
  else:
   if active or hot:g.skin.pad(q,Color("181423ba"),Color("d2f0dc9d"),2)
   var center=q.get_center()
   g.box(g.ui,center.x-7,center.y-7,14,14,Color("11101acf"))
   g.ui.draw_line(center-Vector2(4,0),center+Vector2(4,0),g.IVORY,2)
   g.ui.draw_line(center-Vector2(0,4),center+Vector2(0,4),g.IVORY,2)
  if active or hot:
   g.skin.edge(q.grow(3),g.BRASS if active else g.IVORY)
   if active:g.skin.gem(q.get_center().x,q.position.y-10,4,g.BRASS)
  _fasten(i)
  var tip="位置 %d   ·   "%(i+1)
  var a=p.slots[i]
  g.bind_hit(q.grow(3),pick.bind(i),tip+("可安装" if a.is_empty() else TITLES[a[0]]+"  %d / %d"%[a[1],LIMIT[a[0]]]))
 var hint="先选车身位置，再选下方贴片"
 if hover>=0:hint="选择贴片后可确认安装" if owned else "这款贴片已用完"
 elif try_on:hint="试装中，确认后才消耗库存"
 g.ui_type(39,383,hint,14,g.BRASS if preview else g.IVORY)
 var supply=false
 for pile in p.stock:
  if not pile.is_empty() and pile.max()>0:supply=true
 if p.slots.has([]):g.slab(Rect2(471,359,153,32),fill,"填满空位",false,supply,"up",14)
 g.ui_type(677,111,"位置 %d    "%(selected+1)+("试装" if preview else ("空位" if empty else "已安装")),17,g.IVORY,true)
 g.ui_type(921,111,"零件  ×%d"%g.s.inv[7],14,g.BRASS,true,1)
 g.box(g.ui,676,126,245,1,g.IRON)
 var installed=not empty and hover<0 and not try_on
 if not empty or hover>=0 or try_on:
  var amount=current[1] if installed else remaining
  plate(g.ui,Rect2(677,144,104,62),[sample,amount])
  g.ui_type(798,164,TITLES[sample],18,c,true)
  g.ui_type(798,192,"耐久  %d / %d"%[amount,LIMIT[sample]] if installed or owned else "库存不足",14,g.IVORY)
  g.ui_type(677,234,FEATURES[sample],14,g.ASH)
 else:
  g.ui_type(677,172,"尚未安装贴片",18,g.IVORY,true)
  g.ui_type(677,204,"悬停下方贴片，在车上试装",14,g.ASH)
 g.box(g.ui,676,247,245,1,g.IRON)
 if not empty:
  var life=float(current[1])/LIMIT[current[0]]
  var status="当前  "+TITLES[current[0]]+"   %d / %d"%[current[1],LIMIT[current[0]]]
  g.ui_type(677,272,("已损坏" if life<=0 else "剩余耐久 %d%%"%roundi(life*100)) if installed else status,14,g.FIRE if life<=0.35 else g.IVORY,true)
  g.box(g.ui,677,280,245,4,g.IRON)
  if life>0:g.box(g.ui,677,280,245*life,4,g.JADE if life>0.35 else g.FIRE)
  g.slab(Rect2(675,295,103,34),take_off,"卸下",false,true,"",14)
  if life<1:g.slab(Rect2(787,295,137,34),repair,"修复 · 1 零件",false,g.s.inv[7]>0,"",14)
 if try_on:
  g.slab(Rect2(675,342,85,43),cancel_preview94,"取消",false,true,"",14)
  var action=("铆接 " if empty else "替换 ")+TITLES[kind]
  g.slab(Rect2(770,342,154,43),install,action,true,not p.stock[kind].is_empty(),"",15,FEATURES[kind])
 for i in 6:
  var cell=_target(i)
  var x=cell.position.x
  var col=Color(TINT[i])
  var on=try_on and kind==i
  g.skin.pad(cell,g.COAL.lerp(col,0.12 if on else 0.025),g.BRASS if on else (col if hover==i else g.IRON),3)
  if on:
   g.skin.edge(cell,g.BRASS)
   g.skin.icon("check",x+20,437,16,g.BRASS)
  if on or hover==i:_panel(col,Vector2(x+74,483))
  g.ui_type(x+134,444,"×%d"%p.stock[i].size(),14,g.IVORY,true,1)
  plate(g.ui,Rect2(x+18,451-(3 if hover==i and not g.reduced else 0),113,67),[i,LIMIT[i]])
  g.ui_type(x+74,546,TITLES[i],16,col if on or hover==i else g.IVORY,true,0.5)
  g.ui_type(x+74,569,FEATURES[i].split("  ·")[0] if not p.stock[i].is_empty() else "无库存",13,g.ASH,false,0.5)
  g.bind_hit(cell,choose.bind(i))

