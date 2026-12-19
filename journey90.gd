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
 g.s.journey.next_threat=g.s.d+g.book.interval()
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
   if s.gap<=4 or g.book.area()==3:expose(1)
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
func switch(n):
 panel=n
 g.focus82=-1
func convert(uid,index):
 if not g.gear_idx.has(uid):return
 var gear=g.gear_idx[uid]
 if g.s.inv[7]<2 or gear.grade==6 or gear.locked or not gear.id in g.s.slots or index==g.Loot.model(gear):return
 g.s.inv[7]-=2
 gear.model=index
 g.rebuild()
 g.banner("改装完成  ·  "+g.Loot.base_name(gear))
 g.save_game()

# The headline and the highlighted action must describe the same need.
func advice():
 var s=g.s
 var d=s.journey
 if d.refuel>0:return ["正在补能","回到公路继续补充，预计还需 %.1f 秒。"%d.refuel,""]
 if s.inv[11]<=0:
  if s.event!="":return ["能源耗尽","先处理当前事件，回到公路再补能。",""]
  return ["能源耗尽","用下方储备补能，回公路等待。" if d.reserve>0.01 else "回公路点「求援补能」，消耗 10 点耐久。","fuel"]
 if d.driver<35 or d.sick:return ["驾驶员需要治疗","用药恢复生命并治好疾病。" if can_heal() else "缺少药品，留意沿途补给和家园诊所。","heal"]
 if d.food<20:return ["驾驶员饿了","吃一份食物，恢复 30 点饱食。" if s.inv[9] else "到服务站补给，或按 F 去菜园收食物。","eat"]
 if s.hp<g.hpmax()*0.45:
  if d.kits:return ["耐久偏低","使用维修包，修好车再挑战据点。","repair"]
  return ["需要维修包","用 3 个零件制作一份维修包。" if s.inv[7]>=3 else "先收集零件，凑齐 3 个就能制作维修包。","kit"]
 if s.gap<0.8:return ["黑雾逼近","回公路拉开雾距，暂时少停车。",""]
 if s.inv[11]<2.4:return ["能源偏低","用储备补能，每份需停车 3 秒。" if d.reserve>0.01 else "储备已空，留意服务站或沿途商人。","fuel"]
 return ["车况良好","护盾会在脱战后恢复。按 K 可设置自动维修。",""]

func draw():
 var v=g.book.view
 v.header(["车辆状态","流派工坊","旅程报告"][panel],g.book.REGIONS[g.book.area()]+"   /   %.2f km"%g.s.d,"shield" if panel==0 else ("forge" if panel==1 else "map"))
 for i in 3:
  var tab=[0,2,1][i]
  v.button(552+i*131,80,124,38,["车况","旅程报告","流派改装"][i],switch.bind(tab),panel==tab,true,["shield","map","forge"][i],14)
 if panel==1:
  build()
  return
 var s=g.s
 var d=s.journey
 var r=d.report
 var sec=maxi(0,int(s.clock-r.time))
 var hero=Rect2(24,143,912,150)
 g.view82.sky(g.ui,g.area82(),hero)
 g.skin.mist(Rect2(24,143,635,150),Color("100e1df5"),Color("120e1800"),true)
 g.skin.mist(hero,Color("120b180c"),Color("120d1ce9"))
 var vehicle=g.art[g.car(s.k,g.stage())]
 var w=minf(225,81*vehicle.get_size().aspect())
 var h=w/vehicle.get_size().aspect()
 g.shadow(g.ui,Vector2(644,281),w*0.45,5)
 g.draw_vehicle(g.ui,Rect2(644-w/2,279-h,w,h),false)
 g.profiles.person(g.ui,g.profiles.clean(s.get("driver95",[])),843,175,106)
 g.bind_hit(Rect2(790,164,106,121),g.profiles.open.bind(1),"编辑驾驶员形象")
 if panel==2:
  v.text(48,184,"本段里程",14,g.ASH)
  v.text(47,230,"%.2f km"%(s.d-r.km),26,g.IVORY,true)
  g.numeral(49,266,"%02d : %02d : %02d"%[sec/3600,(sec/60)%60,sec%60],16,g.BRASS)
  for j in 5:
   var x=43+j*180
   var value=[d.battles-r.fights,s.kills-r.kills,s.boxes-r.boxes,s.inv[7]-r.parts,s.inv[8]-r.core][j]
   v.text(x,346,["遇敌","击退","开箱","零件净增","核心净增"][j],14,g.ASH)
   g.numeral(x+126,347,("%+d" if j>2 else "%d")%value,18,g.JADE if j>2 else g.IVORY,1)
  v.line(35,379,890)
  v.text(43,423,"最佳掉落",15,g.BRASS,true)
  if r.grade<0:
   g.stamp83(g.ui,g.boxes[0],43,450,70,63)
   v.text(132,488,"还没有拾取装备",14,g.ASH)
  else:
   var c=Color(g.Loot.COLORS[int(r.grade)])
   g.stamp83(g.ui,g.icons[int(r.kind)+6*int(r.grade)],43,451,70,65)
   v.text(134,474,g.Loot.GRADES[int(r.grade)],14,c)
   v.fit(134,504,r.best,465,17,g.IVORY,true)
  v.button(733,531,196,43,"从这里重计",reset_report,false,true,"swap",14,"只重置报告，不影响旅程和背包")
  return
 var cue=advice()
 v.text(47,187,cue[0],19,g.IVORY if cue[0]=="车况良好" else g.BRASS,true)
 v.fit(48,219,cue[1],453,14,g.IVORY)
 for i in 2:
  var x=60+206*i
  g.cockpit.icon(g.ui,"fog" if i else "fuel",Vector2(x,260),26)
  v.text(x+22,265,("雾距   %.2f km"%s.gap) if i else ("预计续航   %.1f km"%(s.inv[11]/maxf(0.001,g.fuel()))),14,g.IVORY,true)
  if g.hot(Rect2(x-15,239,188,43)):g.hover_tip="降到 0 时，黑雾持续损伤驾驶员。" if i else "按当前能耗估算，仅计车上能源。"
 for col in 2:
  var x=40+454*col
  var tag="驾驶员" if col else "载具    Lv.%d"%s.lv
  v.text(x,329,tag,15,g.IVORY,true)
  var sub=SICK[d.sick] if col else ("维修包 ×%d"%d.kits)
  v.text(x+418,329,sub,13,g.FIRE if col and d.sick else g.ASH,false,1)
  v.line(x,341,419)
  for j in 2:
   var index=j+col*2
   var value=[s.hp,d.guard,d.driver,d.food][index]
   var cap=[g.hpmax(),max_guard(),100,100][index]
   var c=[g.JADE,Color("89cff4"),g.JADE,g.BRASS][index]
   if value<cap*0.25 and index!=1:c=g.FIRE
   var y=371+j*36
   v.text(x,y,["耐久","护盾","生命","饱食"][index],14,g.ASH)
   g.box(g.ui,x+56,y-9,249,6,g.IRON)
   g.box(g.ui,x+56,y-9,249*clampf(value/float(cap),0,1),6,c)
   g.numeral(x+418,y,"%d / %d"%[ceili(value),cap],14,c,1)
 var action=cue[2]
 v.button(38,433,195,40,"使用维修包",g.repair,action=="repair",d.kits>0 and s.hp<g.hpmax(),"repair",14,"恢复 %d 点耐久，库存 %d"%[30*(1+g.bonus("维修")),d.kits])
 v.button(242,433,218,40,"3 零件制维修包",kit,action=="kit",s.inv[7]>=3,"parts",14,"持有零件 %d"%s.inv[7])
 v.button(492,433,126,40,"进食 ×%d"%s.inv[9],eat,action=="eat",d.food<95 and s.inv[9]>0,"",14,"恢复 30 点饱食")
 v.button(626,433,124,40,"用药 ×%d"%s.inv[10],heal,action=="heal",can_heal(),"",14,"治疗疾病并恢复生命")
 v.button(758,433,157,40,"自动照料  开" if d.auto_care else "自动照料  关",toggle_care,false,true,"",14,"自动驾驶时按需进食和用药")
 v.line(35,500,890)
 v.gift_icon(["item",11],55,544,34)
 v.text(84,538,("电量" if g.electric() else "油量")+"   %.1f / 12"%s.inv[11],15,g.IVORY,true)
 v.text(84,564,"备用能源   %.1f"%d.reserve,13,g.ASH)
 v.text(288,553,"每份补能停车 3 秒，最多连续补 3 份。",14,g.ASH)
 var can=d.refuel>0 or (s.event=="" and d.wait<=0 and d.reserve>0.01 and s.inv[11]<11.99)
 v.button(722,522,195,45,"停止补能" if d.refuel>0 else "停车补能",refuel,action=="fuel",can,"fuel",14,"消耗备用能源，回到公路后开始补充")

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


