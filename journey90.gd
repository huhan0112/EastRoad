extends RefCounted
# Per-run simulation and the logbook. Only the shared road tick advances this clock.
var g
var panel=0
var report_ready=false
const AUX=["扰流板","医疗包","空气滤芯"]
const AUX_DESC=["闪避提高 8%","药物多恢复 15 生命","患病概率减半"]
const SICK=["健康","风寒","伤口感染"]

func init(game):
 g=game
func seed_state(s):
 var defaults={"driver":100.0,"guard":20.0,"food":80.0,"since_hit":0.0,"reserve":3.0,"refuel":0.0,"wait":0.0,"sick":0,"sick_time":0.0,"kits":2,"boost":0.0,"next_threat":s.d+0.52,"battles":0,"aux":[],"check":120.0,"auto_care":true,"aux_owned":[],"report":{}}
 if not s.has("journey"):s.journey={}
 var d=s.journey
 for key in defaults:
  if not d.has(key):d[key]=defaults[key]
 for key in ["kits","battles","sick"]:d[key]=int(d[key])
 for arr in [d.aux,d.aux_owned]:
  for j in arr.size():arr[j]=int(arr[j])
 if d.report.is_empty():d.report=baseline(s)
func baseline(s):
 return {"km":s.d,"time":s.clock,"kills":s.kills,"boxes":s.boxes,"fights":s.journey.battles,"best":"","grade":-1,"kind":0,"parts":s.inv[7],"core":s.inv[8]}
func reset_report():
 report_ready=false
 g.s.journey.report=baseline(g.s)
func record(gear):
 var r=g.s.journey.report
 if gear.grade>=r.grade:
  r.best=g.Loot.name_of(gear)
  r.grade=gear.grade
  r.kind=gear.kind
func pick_seconds(rare=null):
 var gold=g.s.gold if rare==null else rare
 return (6 if gold else 3) if g.s.lv<5 else (3 if gold else (0 if g.s.lv>=8 else 1))
func max_guard():return minf(g.hpmax()*0.4,20+(g.s.lv-1)*4)
func plan_threat():
 g.s.journey.next_threat=g.s.d+randf_range(0.42,0.76)*(1.035 if g.s.k==2 else 1.0)
func warning():
 var d=g.s.journey
 return d.sick!=0 or d.driver<35 or d.food<20
func evade():
 var v=g.bonus("闪避")+(0.08 if 0 in g.s.journey.aux else 0)
 var racer=g.s.k==2 and g.s.lv>=9
 return minf(0.5 if racer else 0.4,v+(0.08 if racer else 0))
func speed_scale(m):
 var d=g.s.journey
 return (0.95 if m!=2 and d.food<20 else 1.0)*(1.18 if m==1 and d.boost>0 else 1.0)
func expose(kind):
 var d=g.s.journey
 if d.sick or g.s.d<20 or randf()>(0.035 if 2 in d.aux else 0.07):return
 d.sick=kind
 d.sick_time=0.0
 g.say("驾驶员出现"+SICK[kind]+"，按 J 治疗")
func tick(dt,dist,offline=false):
 var s=g.s
 var d=s.journey
 d.wait=maxf(0,d.wait-dt)
 d.boost=maxf(0,d.boost-dt)
 d.since_hit+=dt
 if d.since_hit>=8 and not g.combat():d.guard=minf(max_guard(),d.guard+dt*2)
 d.food=maxf(0,d.food-dist*0.35)
 if d.food<=0:d.driver=maxf(0,d.driver-dt*0.20)
 if not offline:
  d.check-=dt
  if d.check<=0:
   d.check+=120
   if s.gap<=4 or g.Route.region(s.d)==3:expose(1)
  if d.sick:
   d.sick_time+=dt
   if d.sick_time>=180:d.driver=maxf(0,d.driver-dt*(0.05 if d.sick==1 else 0.1))
 if d.refuel>0:
  var transfer=minf(minf(dt,d.refuel)/3.0,minf(d.reserve,12-s.inv[11]))
  d.reserve=maxf(0,d.reserve-transfer)
  s.inv[11]=minf(12,s.inv[11]+transfer)
  d.refuel=maxf(0,d.refuel-dt)
  if d.reserve<0.001 or s.inv[11]>=11.999:d.refuel=0
func eat():
 if g.s.inv[9]<=0 or g.s.journey.food>=95:return
 g.s.inv[9]-=1
 g.s.journey.food=minf(100,g.s.journey.food+30)
 g.banner("已进食")
 g.save_game()
func can_heal():
 var d=g.s.journey
 return g.s.inv[10]>0 and (d.driver<100 or d.sick>0)
func heal():
 if not can_heal():return
 var d=g.s.journey
 d.driver=minf(100,d.driver+(40 if 1 in d.aux else 25))
 d.sick=0
 d.sick_time=0
 g.s.inv[10]-=1
 g.banner("已用药")
 g.save_game()
func refuel():
 var d=g.s.journey
 if d.refuel>0:d.refuel=0
 elif not g.combat() and g.s.event=="" and d.wait<=0:
  d.refuel=maxf(0,minf(3,minf(12-g.s.inv[11],d.reserve))*3)
 g.save_game()
func automate():
 var d=g.s.journey
 if d.auto_care:
  if d.food<30 and g.s.inv[9]>0:eat()
  if (d.sick or d.driver<50) and can_heal():heal()
 if g.s.policy.fuel and g.s.inv[11]<2.4 and d.reserve>=0.1 and d.refuel==0 and not g.combat() and g.s.event=="" and d.wait==0:refuel()
 if d.driver<20:g.safety("驾驶员生命过低，按 J 处理")
func toggle_care():
 g.s.journey.auto_care=not g.s.journey.auto_care
 g.save_game()
func kit():
 if g.s.inv[7]<3:return
 g.s.inv[7]-=3
 g.s.journey.kits+=1
 g.banner("制成维修包")
 g.save_game()
func toggle_aux(i):
 var d=g.s.journey
 if i in d.aux:
  d.aux.erase(i)
 elif d.aux.size()<2:
  if i not in d.aux_owned:
   if g.s.inv[7]<5:return
   g.s.inv[7]-=5
   d.aux_owned.append(i)
  d.aux.append(i)
 g.save_game()
func open_build():
 g.page(8)
 panel=1
func switch(n):panel=n
func convert(uid,index):
 if not g.gear_idx.has(uid):return
 var gear=g.gear_idx[uid]
 if g.s.inv[7]<2 or gear.grade==6 or gear.locked or not gear.id in g.s.slots or index==g.Loot.model(gear):return
 g.s.inv[7]-=2
 gear.model=index
 g.rebuild()
 g.banner("改装完成  ·  "+g.Loot.base_name(gear))
 g.save_game()

func draw():
 var s=g.s
 var d=s.journey
 var r=d.report
 var sec=maxi(0,int(s.clock-r.time))
 g.box(g.ui,18,76,924,510,g.COAL)
 g.ui_type(40,114,"旅程日志" if not panel else "流派工坊",23,g.IVORY,true)
 g.numeral(193,112,"%02d : %02d : %02d"%[sec/3600,(sec/60)%60,sec%60],17,g.BRASS)
 for i in 2:g.slab(Rect2(650+i*137,87,128,35),switch.bind(i),["旅程报告","流派改装"][i],panel==i,true,"map" if i==0 else "forge",14)
 if panel:
  build()
  return
 var sky=Rect2(32,138,896,124)
 g.view82.sky(g.ui,g.area82(),sky)
 g.skin.mist(sky,Color("100b18de"),Color("130c1800"),true)
 g.skin.mist(sky,Color("10091800"),Color("170b1bd9"))
 g.profiles.person(g.ui,g.profiles.clean(s.get("driver95",[])),676,142,116)
 g.bind_hit(Rect2(624,139,104,122),g.profiles.open.bind(1),"编辑驾驶员形象")
 g.ui_type(48,168,g.SCENES[g.area82()]+"    本段里程",15,g.IVORY,true)
 g.numeral(46,225,"%.2f km"%(s.d-r.km),37,g.IVORY)
 var vehicle=g.art[g.car(s.k,g.stage())]
 var w=minf(257,93*vehicle.get_size().aspect())
 var h=w/vehicle.get_size().aspect()
 g.shadow(g.ui,Vector2(480,250),w*0.45,6)
 g.draw_vehicle(g.ui,Rect2(480-w/2,248-h,w,h),false)
 g.slab(Rect2(778,215,136,33),reset_report,"从这里重计",false,true,"",14,"只重置报告，不影响旅程和背包")
 for j in 5:
  var x=53+j*175
  var n=[d.battles-r.fights,s.kills-r.kills,s.boxes-r.boxes,s.inv[7]-r.parts,s.inv[8]-r.core][j]
  g.ui_type(x,295,["遇敌","击退","开箱","零件净增","核心净增"][j],14,g.ASH)
  g.numeral(x+125,296,("%+d" if j>2 else "%d")%n,20,g.JADE if j>2 else g.IVORY,1)
 g.box(g.ui,38,310,882,1,g.IRON)
 g.ui_type(42,341,"驾驶员    "+SICK[d.sick],16,g.FIRE if warning() else g.IVORY,true)
 for i in 3:
  var y=371+i*32
  var v=[d.driver,d.food,d.guard][i]
  var top=max_guard() if i==2 else 100
  var c=[g.JADE,g.BRASS,Color("87d4ff")][i]
  g.ui_type(45,y,["生命","饱食","护盾"][i],14,g.IVORY)
  g.skin.pad(Rect2(98,y-10,248,7),g.IRON)
  g.box(g.ui,98,y-10,248*clampf(v/top,0,1),7,c)
  g.numeral(447,y,"%d / %d"%[ceil(v),top],15,c,1)
 g.slab(Rect2(41,452,124,36),eat,"进食 ×%d"%s.inv[9],false,d.food<95 and s.inv[9]>0,"",14)
 g.slab(Rect2(175,452,124,36),heal,"药品 ×%d"%s.inv[10],false,can_heal(),"",14)
 g.slab(Rect2(309,452,141,36),toggle_care,"自动照料" if d.auto_care else "手动照料",d.auto_care,true,"",14,"仅自动驾驶时生效")
 g.section(486,341,430,"最佳掉落")
 if r.grade<0:
  g.stamp83(g.ui,g.boxes[0],493,354,88,78)
  g.ui_type(595,398,"等待本段旅程的第一件掉落",15,g.ASH)
 else:
  var c=Color(g.Loot.COLORS[int(r.grade)])
  g.skin.light(540,394,123,96,c,0.24)
  g.stamp83(g.ui,g.icons[int(r.kind)+6*int(r.grade)],493,355,88,79)
  g.ui_type(602,382,g.Loot.GRADES[int(r.grade)],15,c)
  g.ui_type(602,413,r.best,20,g.IVORY,true)
 g.slab(Rect2(483,452,207,36),kit,"3 零件制作维修包",false,s.inv[7]>=3,"repair",14)
 g.slab(Rect2(700,452,213,36),g.repair,"维修包 ×%d"%d.kits,false,d.kits>0 and s.hp<g.hpmax(),"car",14)
 g.box(g.ui,38,504,882,1,g.IRON)
 g.cabin.picture(g.ui,"cargo",3,Rect2(42,511,56,57))
 g.ui_type(110,548,("电池储备 %.1f 份" if g.electric() else "备用油桶 %.1f L")%d.reserve,16,g.BRASS,true)
 g.ui_type(305,548,"每份补能停车 3 秒，最多连续补充 3 份",14,g.ASH)
 g.slab(Rect2(701,519,211,46),refuel,"停止补能" if d.refuel>0 else "停车补能",true,d.refuel>0 or (s.event=="" and d.wait<=0 and d.reserve>0.01 and s.inv[11]<11.99),"fuel",15)
func build():
 var d=g.s.journey
 var hint="改型需 2 零件，保留品质与强化。先解锁装备，唯一装备不可改型。"
 if g.variant(0,2) and g.variant(1,1):hint="牵引弩 × 霰弹炮    /    被牵引的目标受到额外 20% 霰弹伤害"
 elif g.variant(2,2) and g.variant(3,1):hint="偏转盾 × 回收发电机    /    每场首次用护盾吸收伤害时回收 0.1 能源"
 elif g.variant(4,1) and 0 in d.aux:hint="矢量喷口 × 扰流板    /    闪避提高 8%，成功闪避后提速 18%，持续 6 秒"
 g.ui_type(42,153,hint,14,g.ASH)
 g.ui_type(916,153,"零件 ×%d"%g.s.inv[7],15,g.BRASS,true,1)
 for i in 6:
  var y=170+i*48
  var gear=g.worn(i)
  var empty=gear.is_empty()
  var m=-1 if empty else g.Loot.model(gear)
  g.skin.icon(["target","ammo","shield","fuel","speed","gift"][i],54,y+20,21,g.BRASS)
  g.ui_type(76,y+25,g.PART[i],14,g.IVORY)
  if empty:
   g.ui_type(163,y+25,"尚未装配",14,g.SLATE)
   g.slab(Rect2(318,y,123,37),g.show_gear.bind(i),"查看背包",false,true,"bag",14)
   continue
  for j in 3:
   var r=Rect2(155+j*119,y,113,37)
   g.slab(r,convert.bind(gear.id,j),g.Loot.MODELS[i][j],j==m,j==m or (gear.grade!=6 and not gear.locked and g.s.inv[7]>=2),"",14)
   if g.hot(r):g.hover_tip=g.Loot.TRAITS[i][j]+("  ·  改型消耗 2 零件" if j!=m else "")
  g.ui_type(529,y+25,g.Loot.trait_text(gear),13,g.JADE if m else g.ASH)
 g.section(42,480,870,"配件   %d / 2      ·      闪避 %d%%"%[d.aux.size(),round(g.trip.evade()*100)])
 for i in 3:
  var active=i in d.aux
  var owned=i in d.aux_owned
  var x=42+i*296
  var ok=active or (d.aux.size()<2 and (owned or g.s.inv[7]>=5))
  var label=AUX[i]+("  ·  卸下" if active else ("  ·  装配" if owned else "  ·  5 零件制作"))
  g.skin.light(x+35,533,94,83,g.BRASS,0.13)
  g.cabin.picture(g.ui,"cargo",i,Rect2(x,499,69,66))
  g.slab(Rect2(x+76,497,204,37),toggle_aux.bind(i),label,active,ok,"",14)
  g.ui_type(x+178,559,AUX_DESC[i],14,g.ASH,false,0.5)


