extends Node2D

var SAVE="user://road-v5.json"
var cockpit=preload("res://cockpit10.gd").new()
var book=preload("res://campaign10.gd").new()
var east=preload("res://expedition98.gd").new()
var rider95=preload("res://rider95.gd").new()
var profiles=preload("res://profile95.gd").new()
const NAMES=["普通摩托车", "赤焰 · 巡航重机", "赤焰 · 突击四轮", "赤焰皮卡", "赤焰 · 破障", "赤焰 · 重锤", "赤焰 · 铁骑", "赤焰 · 熔炉", "赤焰 · 破军", "赤焰 · 天罚", "电动三轮车", "黄沙 · 厢式三轮", "黄沙 · 微型宿营车", "黄沙房车", "黄沙 · 营地", "黄沙 · 堡垒", "黄沙 · 远行", "黄沙 · 绿洲", "黄沙 · 天穹", "黄沙 · 方舟", "山地摩托车", "蓝隼 · 拉力摩托", "蓝隼 · 沙丘越野", "蓝隼跑车", "蓝隼 · 疾风", "蓝隼 · 流星", "蓝隼 · 逐光", "蓝隼 · 掠影", "蓝隼 · 飞翼", "蓝隼 · 光梭"]
const ITEMS=["尾弩","机枪","装甲底架","节油器","涡轮","风铃","子弹","零件","核心","食物","药品","汽油","弩箭"]
const DESC=["后向攻击 10","双向攻击 7 · 连射","伤害降低 35%","油耗降低 30%","车速提高 15%","车内装饰","机枪专用 · 一次一发","改装与制造","升级与精密制造","饱食 +30 · 也可赠予车友","治疗疾病 · 恢复 25 生命","油箱容量 12 L","尾弩专用 · 一次一支"]
const TECH=["底盘","稀有筛选","组合槽","危险弃箱","快速拾取","双武器","乘员舱","农场","密友支援","救援舱"]
const RECIPES=[[0,"7.7.7..7.","基础"],[6,"...777...","基础"],[2,"7777.7.7.","铁匠上车"],[3,".7.787.7.","获得核心"],[4,"7.7.8.7.7","稀有箱图纸"],[1,"778.67.7.","通关学校"],[5,".7..7..7.","阿遥好感 20"],[12,".7..7....","基础"]]
const GOLD=Color("ffcb76")
const INK=Color("171d29")
const PALE=Color("e7e4d9")
const MUTED=Color("a1b1c6")
const LATE_WIDTH=[320, 332, 344, 355, 308, 316, 314, 320, 319, 331, 340, 350]
const LATE_WHEELS=[[[-119.51, 27.86], [-57.69, 27.86], [83.37, 27.86]], [[-123.6, 28.87], [-59.99, 28.87], [85.71, 28.87]], [[-146.07, 27.32], [-91.44, 27.32], [-36.34, 27.32], [24.77, 27.32], [79.4, 27.32]], [[-151.59, 28.3], [-97.39, 28.3], [-44.14, 28.3], [16.79, 28.3], [71.48, 28.3]], [[-84.61, 23.73], [-28.2, 23.73], [96.25, 23.73]], [[-97.31, 23.41], [-35.33, 23.41], [98.61, 23.41]], [[-114.14, 19.94], [-70.86, 19.94], [-27.16, 19.94], [35.22, 19.94], [93.78, 19.94]], [[-115.33, 20.19], [-73.66, 20.19], [-32.0, 20.19], [27.7, 20.19], [73.66, 20.19]], [[-89.68, 23.13], [88.81, 23.13]], [[-103.3, 23.99], [-55.31, 23.99], [96.63, 23.99]], [[-118.15, 22.94], [-71.81, 22.94], [93.83, 22.94]], [[-114.09, 22.02], [-70.98, 22.02], [-28.82, 22.02], [100.97, 22.02]]]
var art=[]
var icons=[]
var boxes=[]
var cast_sheet
func face(node,id,r):
 node.draw_texture_rect_region(cast_sheet,r,Rect2(id%3*512+15,int(id/3)*512+15,482,482))

var font=SystemFont.new()
var desk=Window.new()
var ui=Control.new()
var s={}
var road_hits=[]
var desk_hits=[]
var tab=0
var selected=7
var ingredient=7
var recipe=0
var board="........."
var reset_until=0
var paused=false
var mini=false
var large_window=true
var cabin=preload("res://cabin91.gd").new()
var armor_shop=preload("res://patch90.gd").new()
var home=preload("res://home90.gd").new()
var motion=preload("res://motion99.gd").new()
var habitat=preload("res://habitat99.gd").new()
var radio=preload("res://radio90.gd").new()
var trip=preload("res://journey90.gd").new()
func give_patch(id:int):
 armor_shop.give(id)
func adopt_pet():
 home.adopt()
func model(i):
 return 0 if demo or not s.eq[i] else Loot.model(worn(i))
func variant(i,j):return not demo and s.eq[i] and model(i)==j
func go90(i):
 if demo or s.is_empty() or s.dead:return
 trip.report_ready=false
 page(i)
 open_desk()

var shift=0.0
var cx=480.0
var flash=0.0
var hit=0.0
var toast=""
var show_time=0.0
var timer=0.0
var bag_page=0
var wheels=[[[-88, 23], [82, 23]], [[-89, 25], [73, 25]], [[-116, 25], [-59, 25], [65, 25]], [[-80, 22], [91, 22]], [[-74, 23], [90, 23]], [[-84, 21], [-33, 21], [103, 21]], [[-86, 23], [89, 23]], [[-91, 22], [78, 22]], [[-65, 21], [85, 21]]]

const RIG = preload("res://rig/rig.gd")
const BEAST = preload("res://beasts/beasts.gd")
const EFFECT = preload("res://fx/combat.gd")
var rig=RIG.new()
var beast=BEAST.new()
var fx=EFFECT.new()
var mixer98=preload("res://sound98.gd").new()
var old_save={}
var demo=false
var snapshot={}
var prev_pause=false
var prev_mini=false
var demo_load=0
var view82=preload("res://scenery.gd").new()
var dash=preload("res://terminal.gd").new()
var next_draw=0.0
var next_terminal=0.0
const SCENES=Route.AREAS+["废弃学校","服务站","军火商","车友营地","风蚀峡谷","霓虹港湾","碧潭飞瀑","极光雪岭","熔铁工厂","月下高架"]
func trail83():
 return book.area()+(10 if fposmod(book.row().km,12.0)>=6.0 else 0) if book.valid() else Route.region(s.d)
func area82():
 if demo:return demo_region
 match s.event:
  "入口","学校":return 6
  "站":return 7
  "军火商":return 8
  "阿遥":return 9
 return trail83()
var demo_region=0
var demo_kind=0
var demo_gap=0.0
var demo_id=0
var garage=0
var music_off=false
var reduced=false
var t=0.0
var freeze=0.0
var trauma=0.0
var shake=Vector2.ZERO
var recoil=Vector2.ZERO
var sockets=[Vector2.ZERO,Vector2.ZERO]
var beast_flash=0.0
var push=0.0
var car_push=0.0
var dying=0.0
var death_at=Vector2.ZERO
var victim=0
var last_hurt=0.0
var grab=0.0
var opened_rare=false
var drops=[]
var swap=0.0
var wind_sound=false
var speed_fx=0.0
var pitch97=0.0
var heave97=0.0
var compression97=0.0
var menu_clock=0.0

var aim=Vector2.ZERO


var width_table=[178,207,231,206,221,255,173,204,232]
const ROUTE=["进攻","生存","速度"]
const PAINT=[Color("ff916c"),Color("ffcc70"),Color("75c9ff")]
const DARK=Color("10151f")
const LIGHT=Color("fff4d9")
const HP=Color("87d4b8")
const BOOST=[0.90,0.94,0.97,1.0,1.05,1.10]
const COST=[4,108,396,990,1880,3220,5500,8990,13300]
var bike_wheels=[[[-58, 27, 26.4], [61, 27, 26.4]], [[-69, 28, 26.7], [74, 28, 26.7]], [[-82, 33, 32.1], [67, 33, 32.1]], [[-55, 22, 21.9], [78, 22, 21.9]], [[-59, 23, 22.2], [86, 23, 22.2]], [[-79, 25, 25.1], [74, 25, 25.1]], [[-59, 29, 28.3], [56, 29, 28.3]], [[-65, 33, 31.6], [69, 33, 31.6]], [[-87, 29, 27.8], [77, 29, 27.8]]]
const Loot=preload("res://gear.gd")
const Route=preload("res://route.gd")
const Storage=preload("res://saves.gd")
var current_uid=0
var gear_sort=0
var compare=false
var confirm_uid=0
var confirm_until=0
var gear_idx={}
var effects={}
var sort_cache=[]
var safety_note=""
var post_run=false
var notice_log=[]
var storage_failure=false
func init8(d):
 Loot.initialize(d)
 Route.seed_route(d)
 if d.get("version",0)<5:
  if d.n>0:d.route.next=minf(d.route.next,d.d+0.62)
  else:d.route.next=0.08
 d.version=6 if d.has("trail") else 5
 if not d.has("policy"):d.policy={}
 var defaults={"pilot":1,"chest":1,"repair":1,"fuel":false,"gifts":false,"shop":false,"gate":false,"protect":true,"reserve":10,"scrap":0,"auto_level":false}
 for k in defaults:
  if not d.policy.has(k):d.policy[k]=defaults[k]
  if typeof(defaults[k])==TYPE_INT:d.policy[k]=int(d.policy[k])
 for k in ["kills","wins","bolts","boxes","rescues","pity"]:
  d[k]=int(d.get(k,0))
 d["hint_left"]=int(d.get("hint_left",0))
 trip.seed_state(d)
 return d
func reindex():
 habitat.reset()
 motion.reset()
 home.ensure()
 armor_shop.ensure()
 radio.ensure()
 east.ensure()
 book.ensure()
 cell_signature=[]
 gear_idx={}
 for g in s.gear:gear_idx[g.id]=g
 rebuild()
 current_uid=s.slots[selected] if selected in range(6) else 0
 compare=false
 confirm_uid=0
func rebuild():
 book.spoils.invalidate()
 effects.clear()
 sort_cache.clear()
 for i in 6:
  var g=worn(i)
  if g.is_empty():continue
  var props=Loot.summary(g)
  for k in props:effects[k]=effects.get(k,0)+props[k]
func worn(i):
 if demo or s.is_empty() or not s.has("slots"):return {}
 return gear_idx.get(s.slots[i],{})
func bonus(key):
 if demo:return 0.0
 return float(effects.get(key,0))*0.01+outside_bonus(key)
func outside_bonus(key):
 if demo:return 0.0
 var extra=0.0
 if key in ["节能","伤害","减伤"]:extra+=radio.bonus(key)
 if key in ["节能","伤害","维修"]:extra+=home.bonus(key)
 return extra
func unique_effect(i):return worn(i).get("grade",-1)==6
func dmg(i):
 return Loot.POWER[i][model(i)]*power()
func cooldown(i):
 return Loot.DELAY[i][model(i)]/(1+bonus("攻速"))
func fog_speed():
 if east.live():return east.wave_fog(s.east98.active,s.east98.hard)
 return book.fog()-(0.05 if s.k==2 and s.lv>=6 else 0)
func log8(msg):
 notice_log.push_front(msg)
 if notice_log.size()>6:notice_log.pop_back()
func duplicate_drop(g,data=null):
 if data==null:data=s
 if g.locked or g.grade>=data.policy.scrap or g.grade>1 or g.get("plus",0)>0 or data.inv[g.kind]==0:return false
 for owned in data.gear:
  if Loot.covers(owned,g):return true
 return false
func roll_item96(data,kind,grade,gold,drop):
 if grade<0:
  grade=book.rarity(data,gold)
  if drop:
   data.pity+=1
   if data.pity>=10:grade=max(grade,3)
   if grade>=3:data.pity=0
 if grade==6:
  for other in data.gear:
   if other.kind==kind and other.grade==6:grade=5
 data.serial+=1
 var g=Loot.create(data.serial,kind,grade,data.lv)
 g.model=randi_range(0,2) if grade!=6 and data.n>1 and drop else 0
 if g.grade==6:g.model=0
 return g
func award(kind,grade=-1,gold=false,drop=false,deliberate=false):
 var g=roll_item96(s,kind,grade,gold,drop)
 if drop and not deliberate and pilot() and duplicate_drop(g):
  s.inv[7]+=Loot.yield_parts(g)
  log8("自动分解 "+Loot.name_of(g))
  return "分解 "+Loot.name_of(g)
 if drop:
  trip.record(g)
  recent_loot=g
  recent_time=menu_clock
 s.gear.append(g)
 gear_idx[g.id]=g
 s.inv[kind]+=1
 sort_cache.clear()
 var label=Loot.GRADES[g.grade]+" · "+Loot.name_of(g)
 log8(label)
 return label
func pick_item(uid):
 var g=gear_idx.get(uid)
 if g==null:return
 selected=g.kind
 current_uid=uid
 compare=false
 confirm_uid=0
func first_of(i):
 if s.slots[i]:return s.slots[i]
 var best=0
 for g in s.gear:
  if g.kind==i and (not best or g.grade>gear_idx[best].grade):best=g.id
 return best
func equip(i):
 if i<0 or i>5 or not s.inv[i]:return
 wear(first_of(i))
func wear(uid):
 if not gear_idx.has(uid):return
 var g=gear_idx[uid]
 var i=g.kind
 var remove=s.slots[i]==uid
 var prev=replacing(i)
 if prev>=0:
  s.eq[prev]=false
  s.slots[prev]=0
 s.slots[i]=0 if remove else uid
 s.eq[i]=not remove
 pick_item(uid)
 rebuild()
 banner(("卸下 " if remove else "装上 ")+Loot.name_of(g))
 fx.sound("loot")
 save_game()
func lock_gear(uid):
 if not gear_idx.has(uid):return
 var g=gear_idx[uid]
 g.locked=not g.locked
 book.spoils.invalidate()
 confirm_uid=0
 save_game()
func improve(uid):
 if not gear_idx.has(uid):return
 var g=gear_idx[uid]
 if g.plus>=15 or s.inv[7]<Loot.cost(g):return
 s.inv[7]-=Loot.cost(g)
 g.plus+=1
 rebuild()
 banner("强化成功  ·  "+Loot.name_of(g))
 fx.sound("upgrade")
 save_game()
func dismantle(uid):
 if not gear_idx.has(uid):return
 var g=gear_idx[uid]
 if g.locked or uid in s.slots:return
 if confirm_uid!=uid or Time.get_ticks_msec()>confirm_until:
  confirm_uid=uid
  confirm_until=Time.get_ticks_msec()+3000
  return
 s.inv[g.kind]-=1
 s.inv[7]+=Loot.yield_parts(g)
 s.gear.erase(g)
 gear_idx.erase(uid)
 rebuild()
 confirm_uid=0
 category=0
 selected=7
 current_uid=0
 banner("已分解　零件 +%d"%Loot.yield_parts(g))
 save_game()
func pilot():
 return not demo and not s.is_empty() and not s.dead and (s.policy.pilot==2 or (mini and s.policy.pilot==1))
func safety(reason):
 if not pilot() or not s.policy.protect:return
 paused=true
 safety_note=reason
 log8(reason)
 save_game()
func autopilot():
 var p=s.policy
 if s.event in ["回执","急送"] or book.battle.arena():return
 if s.event=="改装":
  east.cancel_fit()
  return
 if s.event=="战报":
  east.leave_report()
  return
 if s.event=="岔路":
  east.fork(false)
  return
 if s.event=="站":
  service()
  return
 trip.automate()
 if paused:return
 if p.repair and s.hp<=hpmax()*[0.0,0.40,0.65][p.repair] and s.journey.kits>0:
  repair()
  log8("自动维修  +30")
 if s.hp<=hpmax()*0.22 and (s.journey.kits==0 or not p.repair):safety("耐久过低，请维修")
 if s.inv[11]<=0 and s.event=="" and s.journey.refuel<=0:safety("能源耗尽，请求援")
 if s.gap<0.5 and s.event=="学校":safety("黑雾逼近，请处理")
 if paused:return
 if p.auto_level and east.ready_upgrade() and s.inv[7]>=p.reserve+COST[s.lv-1] and not combat():upgrade()
 match s.event:
  "箱":
   if s.gap<1.0+fog_speed()*trip.pick_seconds()/60.0 or p.chest==0 or (p.chest==2 and not s.gold) or (s.lv>=2 and s.opts[0] and not s.gold):
    depart()
   elif s.n==1 or (book.auto_arm()):
    take()
    if s.n==1 and not s.eq[0] and not s.eq[1] and s.inv[0]>0:equip(0)
   else:depart()
  "阿遥":
   if p.gifts and s.inv[9]>3 and s.friend<100:resolve("阿遥","gift")
   else:depart()
  "军火商":
   if p.fuel and s.inv[11]<2.4 and s.inv[7]>=p.reserve+2:resolve("军火商","fuel")
   elif p.shop and s.inv[7]>=p.reserve+2 and ((s.eq[0] and s.inv[12]<12) or (s.eq[1] and s.inv[6]<24 and not unique_effect(1))):resolve("军火商","ammo")
   else:depart()
  "入口":
   if p.gate and book.SITE[book.area()]>=0 and east.data().clears[east.gate()]>0 and s.hp>=hpmax()*0.85 and s.gap>=5 and ((s.eq[1] and (s.inv[6]>=40 or unique_effect(1))) or (s.eq[0] and s.inv[12]>=18)):resolve("入口","enter")
   else:depart()
func set_pilot(value):
 if value<0 or value>2 or s.is_empty() or s.dead:return
 s.policy.pilot=value
 chrome_dirty=true
 if not pilot() and safety_note!="":safety_note=""
 save_game()
 ui.queue_redraw()

func cycle_policy(key):
 var p=s.policy
 if key=="reserve":p.reserve=(p.reserve+5)%25
 elif key in ["pilot","repair","chest","scrap"]:p[key]=(p[key]+1)%3
 else:p[key]=not p[key]
 save_game()
func tow_price():
 if s.rescues==0:return 0
 return mini(15+book.area()*9,ceili(s.inv[7]*0.10))

func tow():
 if s.is_empty() or not s.dead:return
 var fee=tow_price()
 s.inv[7]=maxi(0,s.inv[7]-fee)
 s.rescues+=1
 s.dead=false
 s.hp=maxf(s.hp,hpmax()*0.70)
 s.gap=maxf(4.0,s.gap)
 s.inv[11]=maxf(3.0,s.inv[11])
 s.journey.guard=trip.max_guard()
 s.journey.food=maxf(50.0,s.journey.food)
 s.journey.driver=maxf(65.0,s.journey.driver)
 s.journey.sick=0
 s.journey.sick_time=0.0
 s.journey.refuel=0.0
 s.journey.wait=0.0
 s.journey.since_hit=0.0
 s.event=""
 s.left=0.0
 s.cause=""
 s.east98.active=-1
 s.east98.cool=0
 s.east98.hunt=false
 s.route.next=maxf(s.route.next,s.d+0.09)
 s.journey.next_threat=maxf(s.journey.next_threat,s.d+0.18)
 if not east.armed() and (s.eq[0] or s.eq[1]):book.resupply(s,14,22)
 book.wreck()
 resume_run()
 reset_until=0
 paused=false
 post_run=false
 safety_note=""
 say("车队送回公路" if not fee else "车队送回公路　·　零件 −%d"%fee)
 mixer98.cue("horn")
 save_game()

func abandon_trip():
 if not s.dead or not post_run:return
 if reset_until<Time.get_ticks_msec():
  reset_until=Time.get_ticks_msec()+4200
  return
 reset_until=0
 post_run=false

func show_end():
 book.battle.view.bg(self,"shelter",Rect2(0,0,1200,450),0.70)
 dash.mist(Rect2(0,0,1200,450),Color("0f0d190c"),Color("0c0d19ab"))
 dash.mist(Rect2(360,0,840,450),Color("16111c00"),Color("0e101afc"),true)
 dash.mist(Rect2(0,284,730,166),Color("110c1c00"),Color("181019e0"))
 var rt=0.0 if reduced else menu_clock
 dash.light(247,330,529,113,BRASS,0.32)
 book.battle.view.bus(231,340,373)
 shadow(self,Vector2(439,398),162,9)
 car_image95(self,s.k,stage(),258,211,356,193)
 cockpit.panel(self,Rect2(628,37,534,375))
 var price=tow_price()
 var confirm=reset_until>Time.get_ticks_msec()
 label82(657,82,book.REGIONS[book.area()]+"    /    %.1f km"%s.d,16,BRASS)
 label82(1133,82,"Lv.%d"%s.lv,16,IVORY,1)
 label82(655,141,"车队赶到了",33,IVORY)
 label82(657,183,("驾驶员昏迷" if s.journey.driver<=0 else s.get("cause","车辆损毁"))+"　·　连胜中断",17,FIRE)
 label82(657,221,"保留车辆、装备、居民与已开放的路线。",16,IVORY,0,false)
 box(self,657,246,469,1,IRON)
 if confirm:label82(657,282,"再次确认将放弃本次旅程，仅保留家园和驾驶员。",15,FIRE)
 else:label82(657,282,("修复车体，照料驾驶员　·　零件 −%d"%price) if price else "本次免费救援，修复车体并照料驾驶员。",15,JADE)
 road_btn(22,16,126,36,"档案  F2",profiles.open)
 road_btn(661,321,158,51,"确认放弃" if confirm else "另起旅程",abandon_trip,"",false)
 road_btn(832,321,296,51,"接受救援   Enter",tow,"repair",true,true,17)
 if mini:road_btn(177,16,159,36,"恢复大窗",mode,"wheel")
 if not reduced:
  for j in 12:
   var u=fposmod(rt*0.17+j*0.37,1.0)
   box(self,roundf(23+46*j+sin(3*u)*19),roundf(354-224*u),2,2,Color(BRASS,0.72*sin(u*PI)))

func ordered_gear():
 if sort_cache.is_empty():
  sort_cache=s.gear.duplicate()
  sort_cache.sort_custom(func(a,b):
   if gear_sort==0 and a.grade!=b.grade:return a.grade>b.grade
   if gear_sort==1 and a.kind!=b.kind:return a.kind<b.kind
   if gear_sort==2 and a.level!=b.level:return a.level>b.level
   return a.id>b.id)
 return sort_cache
func sort_gear():
 gear_sort=(gear_sort+1)%4
 sort_cache.clear()
 bag_page=max(0,int(ordered_gear().find(gear_idx[current_uid])/30.0)) if gear_idx.has(current_uid) else 0

func compare_gear(g):
 var other=replacing(g.kind)
 if other<0:other=g.kind
 if g.id==s.slots[other]:return {}
 return worn(other)
func flip_compare():compare=not compare
const BRASS=Color("dbaf70")
const IVORY=Color("eee5d5")
const ASH=Color("c0b4af")
const SLATE=Color("938c92")
const IRON=Color("464349")
const COAL=Color("131318")
const JADE=Color("81e1bf")
const FIRE=Color("ff9369")
var skin=preload("res://terminal.gd").new()
var focus_car=-1
var switched_at=-1.0
var hover_tip=""
var last_press=Vector2(-10,-10)
var pressed_at=-1.0
func hot(r):return focus82<0 and not testing() and r.has_point(ui.get_local_mouse_position())
func bind_hit(r,fn,tip=""):
 desk_hits.append([r,fn])
 if (hot(r) or focus82==desk_hits.size()-1) and tip!="":hover_tip=tip

func slab(r,fn,label,primary=false,enabled=true,mark="",size=15,tip=""):
 cockpit.action(ui,r,label,primary,enabled,mark,size,hot(r),focus82==desk_hits.size())
 if enabled:bind_hit(r,fn,tip)
 elif hot(r) and tip!="":hover_tip=tip
# Navigation retains the original numeric routes and shortcuts.
const GARAGE94=[0,1,2,5,3]
const TRAVEL94=[9,10,12,8,4]
const PAGES94=["背包","制造","载具","进化","驾驶","装甲","频道","家园","状态","地图","任务","模组","据点","随车指南"]
const TITLE94=17
const BODY94=15
const NOTE94=14
const INSET94=24
func nav_link94(x,w,title,target,on,major):
 var r=Rect2(x,7,w,48)
 var c=BRASS if on else (IVORY if hot(r) else (IVORY if major else ASH))
 if hot(r):box(ui,x+3,10,w-6,42,Color("302e33"))
 ui_type(x+w/2.0,37,title,TITLE94 if major else BODY94,c,on,0.5)
 if on:box(ui,x+12,50,w-24,2,BRASS)
 bind_hit(r,page.bind(target))
func nav81():cockpit.nav()

func road_state94():
 if safety_note!="":return "保护停车"
 if paused:return "已暂停"
 if reading10():return "停车查阅中"
 if choice():return "车辆与黑雾已暂停"
 if s.event=="箱":return "等待开箱，雾仍在追"
 if s.event=="学校":return "副本剩余 %d 秒"%ceili(s.left)
 if combat():return "交战中"
 if s.inv[11]<=0 and s.journey.refuel<=0:return "能源耗尽"
 if s.journey.wait>0:return "停车 %d 秒"%ceili(s.journey.wait)
 if s.journey.refuel>0:return "补能 %d 秒"%ceili(s.journey.refuel)
 return "行驶中" if moving() else "停车中"

func footer81():
 var urgent=choice() or s.event=="箱" or combat() or s.gap<0.8 or s.inv[11]<=0 or safety_note!=""
 var can_level=not book.caliper.active() and (tab in [2,3,5] or (tab==0 and east.ready_upgrade())) and s.lv<10 and s.lv<book.limit() and not choice() and s.event!="箱"
 box(ui,0,599,960,81,COAL)
 box(ui,0,599,960,1,IRON)
 ui_type(INSET94,635,road_state94(),BODY94,FIRE if urgent else IVORY,true)
 ui_type(INSET94,658,"雾距 %.2f km"%s.gap,NOTE94,FIRE if s.gap<=2 else ASH)
 if can_level:
  var cost=COST[s.lv-1]
  ui_type(220,635,"%s   Lv.%d"%[NAMES[s.k*10+stage()],s.lv],BODY94,IVORY,true)
  ui_type(220,658,"零件 %d / %d     核心 %d / %d"%[s.inv[7],cost,s.inv[8],book.CORE_COST[s.lv-1]],NOTE94,ASH)
  slab(Rect2(470,619,290,40),east.offer,"升级 Lv.%d   ·   %s"%[s.lv+1,slot_info(s.k,s.lv+1)],not urgent,not combat() and east.ready_upgrade(),"",NOTE94)
 else:
  var msg="耐久 %d%%     %s %d%%"%[roundi(100.0*s.hp/hpmax()),"电量" if electric() else "油量",roundi(100*s.inv[11]/12.0)]
  if not combat() and Time.get_ticks_msec()<notice_end and not (tab==7 and bag_notice==east.camp.note):msg=bag_notice.left(32)
  elif tab in [2,3,5] and s.lv>=book.limit() and s.lv<10:msg="本区底盘上限 Lv.%d　·　击败%s后继续改装"%[s.lv,book.BOSS[book.frontier()]]
  elif book.caliper.active():msg="移植将拆除选中的备件" if book.caliper.mode else "选择一条属性精调    ·    显示基础值"
  elif not urgent and tab==7:msg+="      %.2f km"%s.d
  ui_type(220,645,msg,14,ASH)
  if tab in [4,6,8,9,10] and font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<400:
   slab(Rect2(635,619,136,40),book.coach.open_manual,"指南   F1",false,true,"compass",14)
 slab(Rect2(786,619,150,40),desk.hide,"返回公路",urgent,true,"",BODY94)
var focus_rect94=Rect2()
func draw_hover():
 if hover_tip=="" or desk_hits.is_empty():return
 var m=desk_hits[focus82][0].get_center() if focus82>=0 and focus82<desk_hits.size() else ui.get_local_mouse_position()
 var w=font.get_string_size(hover_tip,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+24
 var x=clampf(m.x-w/2,12,948-w)
 var y=m.y+22 if m.y<530 else m.y-49
 skin.pad(Rect2(x,y,w,34),Color("111017fa"),BRASS,5)
 ui_type(x+12,y+23,hover_tip,14,IVORY)

func draw_desk():
 focus_rect94=desk_hits[focus82][0] if focus82>=0 and focus82<desk_hits.size() else Rect2()
 desk_hits.clear()
 if profiles.screen>=0:
  hover_tip=""
  profiles.draw()
  draw_hover()
  if focus82>=0 and focus82<desk_hits.size():skin.edge(desk_hits[focus82][0].grow(2),BRASS)
  return
 if s.is_empty() or s.dead or demo:return
 hover_tip=""
 box(ui,0,0,960,680,COAL)
 ui.draw_texture_rect_region(art[41],Rect2(0,62,960,538),Rect2(0,100,1536,861),Color("d8acb3"))
 box(ui,0,62,960,538,Color("0c0d1792"))
 match tab:
  0:draw_bag()
  1:draw_bench()
  2:draw_stats()
  3:draw_garage()
  4:driver81()
  5:armor_shop.draw()
  6:radio.draw()
  7:home.draw()
  8:trip.draw()
  9,10,11,13:book.draw()
  12:east.view.road_map()
 if not reduced and menu_clock-switched_at<0.19:
  box(ui,0,62,960,537,Color(COAL,0.55*pow(1.0-(menu_clock-switched_at)/0.19,2)))
 nav81()
 footer81()
 if focus82>=0 and focus82<desk_hits.size():skin.edge(desk_hits[focus82][0].grow(2),Color("ffe4a2"))
 draw_hover()
 var phase=(menu_clock-pressed_at)/0.28
 if phase<1 and not reduced:
  ui.draw_arc(last_press,4+phase*20,0,TAU,32,Color(BRASS,0.75*(1-phase)),1.8,true)
func section(x,y,w,label):
 ui_type(x,y,label,16,BRASS,true)
 var a=x+strong.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+14
 skin.gem(a,y-6,3,BRASS)
 box(ui,a+5,y-6,x+w-a-5,1,IRON)
var policy_open94=false
func toggle_policy94():
 policy_open94=not policy_open94
 focus82=-1

func driver81():
 var p=s.policy
 cockpit.driver(p,policy_open94)
 if not policy_open94:return
 var lines=[
 ["chest","开箱策略",["全部跳过","按机械臂设置","仅稀有箱"][p.chest],"首箱之后需要机械臂，雾距不足时弃箱。","chest"],
 ["repair","自动维修",["关闭","耐久 ≤ 40%","耐久 ≤ 65%"][p.repair],"使用维修包恢复耐久。","repair"],
 ["protect","危急停车","","能源耗尽、无法维修且耐久过低或副本雾距过低时暂停。","shield"],
 ["gate","副本策略","已通关且安全" if p.gate else "全部绕过","仅进入已通关的普通据点，要求耐久 ≥85%、雾距 ≥5 km 且弹药充足。","gate"],
 ["auto_level","自动升级","","只升级载具，不强化或替换装备。","up"],
 ["reserve","保留零件","%d 件"%p.reserve,"自动交易、升级及铁匠维修时保留的零件数量。","parts"],
 ["fuel","低能补充","","能源低于 20% 时，花 2 零件购买补给。","fuel"],
 ["shop","购买弹药","","弹药不足时用 2 零件换取弩箭与子弹。","ammo"],
 ["gifts","阿遥赠礼","","至少保留 3 份食物，满好感后停止。","gift"],
  ["scrap","掉落分解",["关闭","仅普通","普通和优良"][p.scrap],"只分解更弱的同型号装备，保留更高等级与更好的词条。","scrap"]]
 for col in 2:
  var x=20+col*467
  skin.frame(Rect2(x,229,453,315))
  section(x+18,259,416,["行车与避险","补给与物资"][col])
  for j in 5:
   var row=lines[col*5+j]
   var y=294+j*54
   var r=Rect2(x+9,y-26,435,52)
   var c=BRASS if hot(r) else ASH
   if j:box(ui,x+18,y-27,416,1,Color("3e333a"))
   if hot(r):skin.pad(r,Color("ae703c25"))
   skin.icon(row[4],x+32,y,22,c)
   ui_type(x+57,y+6,row[1],16,IVORY,true)
   if row[2]=="":
    var on=p[row[0]]
    var a=x+376
    skin.pad(Rect2(a,y-12,53,24),Color("654224") if on else COAL,BRASS if on else Color("645961"),12)
    var cx=a+(40 if on else 13)
    if on:skin.light(cx,y,42,39,BRASS,0.38)
    ui.draw_circle(Vector2(cx,y),9,Color("ffcf79") if on else Color("857c82"),true,-1,true)
    if on:skin.icon("check",cx,y,13,Color("553311"))
    ui_type(a-11,y+5,"开启" if on else "关闭",14,BRASS if on else SLATE,false,1)
   else:
    ui_type(x+404,y+6,row[2],15,BRASS if row[2]!="关闭" else SLATE,true,1)
    skin.icon("right",x+422,y,15,BRASS)
   bind_hit(r,cycle_policy.bind(row[0]),row[3])
 skin.pad(Rect2(20,553,920,36),Color("16161dec"),IRON)
 skin.icon("info",41,571,17,BRASS)
 ui_type(58,576,hover_tip if hover_tip!="" else "自动领取服务站补给，战斗和物资消耗照常。",14,IVORY if hover_tip!="" else ASH)
 if hover_tip=="":ui_type(923,576,"最近    "+notice_log.front() if not notice_log.is_empty() else "暂无行车记录",13,BRASS,false,1)
 hover_tip=""

func clear_visuals():
 book.film.current=-1
 motion.reset()
 habitat.reset()
 recent_loot={}
 fx.clear()
 fx.position=Vector2.ZERO
 dying=0.0
 last_hurt=0.0
 hit=0
 beast_flash=0.0
 recoil=Vector2.ZERO
 push=0
 car_push=0
 flash=0
 trauma=0
 grab=0
 freeze=0
 shake=Vector2.ZERO
 drops.clear()
 aim=Vector2.ZERO
 shift=0
 speed_fx=0
 pitch97=0.0
 heave97=0.0
 compression97=0.0
 swap=0
 show_time=0
 sockets=[Vector2.ZERO,Vector2.ZERO]
func car_width():
 if stage()>=6:return LATE_WIDTH[s.k*4+stage()-6]
 return width_table[s.k*3+stage()] if stage()<3 else 300
func vehicle_rect():
 var w=car_width()
 var tex=art[car(s.k,stage())]
 var h=w*float(tex.get_height())/tex.get_width()
 var travel=0.0 if reduced else heave97
 var height=round(h)+travel
 return Rect2(round(cx+car_push-w*0.5),381-height,w,height)

func read_data(file):
 var data=Storage.read(file)
 if data.is_empty() or data.get("empty",false):return {}
 for k in ["k","lv","n","crew"]:data[k]=int(data[k])
 if data.get("version",0)<5:data.gap=clampf(data.gap,0,30)
 for i in 11:data.inv[i]=int(data.inv[i])
 if data.inv.size()==12:data.inv.append(24 if data.inv[0]>0 else 0)
 data.inv[12]=int(data.inv[12])
 return init8(data)
func load_old():
 s=old_save.duplicate(true)
 s.lv=min(10,s.lv+3)
 s.hp=min(hpmax(),s.hp+15)
 resume_run()
 save_game()
 say("原车已接续　·　旧存档保留")
func resume_run():
 clear_visuals()
 reindex()
 post_run=s.dead
 garage=s.k
 selected=0 if s.inv[0]>0 else 7
 cx=480.0
 if combat() and not book.delivery.active() and not s.has("top_hp"):
  var hp=s.enemy
  fight(s.event)
  s.enemy=hp
func restore_opt():
 var opts=ConfigFile.new()
 if opts.load(profiles.sound_path())==OK:
  music_off=opts.get_value("options","quiet",false)
  mixer98.quiet=opts.get_value("options","score_off",false)
  reduced=opts.get_value("options","soft",false)
  large_window=bool(opts.get_value("options","large_window",true))
 fx.muted=music_off or mini or testing()
func settings(key):
 if key==3:
  if mini:
   mode()
   return
  large_window=not large_window
  size_road()
  if desk.visible:size_terminal()
 elif key==0:music_off=not music_off
 elif key==2:
  mixer98.quiet=not mixer98.quiet
  say("配乐已关闭，保留音效" if mixer98.quiet else "配乐已开启")
 else:reduced=not reduced
 fx.muted=music_off or mini or testing()
 if not testing():
  var opts=ConfigFile.new()
  opts.set_value("options","quiet",music_off)
  opts.set_value("options","soft",reduced)
  opts.set_value("options","large_window",large_window)
  opts.set_value("options","score_off",mixer98.quiet)
  opts.save(profiles.sound_path())
func preview(k,j):
 if not demo:
  save_game()
  prev_mini=mini
  snapshot=s.duplicate(true)
  prev_pause=paused
  demo_load=0
  demo_kind=0
  demo_region=trail83() if not s.is_empty() else 0
 demo=true
 if mini:mode()
 desk.hide()
 demo_id=10*k+j
 s=fresh(k)
 s.lv=j+1
 s.hp=hpmax()
 s.inv[6]=999;s.inv[12]=999
 paused=false
 equip_preview()
func equip_preview():
 clear_visuals()
 s.event=""
 s.hp=hpmax()
 s.inv[6]=999;s.inv[12]=999
 s.eq=[[true,false,true,false,false,true],[false,true,false,false,true,true],[true,true,false,true,false,false],[false,false,false,false,false,false]][demo_load].duplicate()
 demo_gap=0.4
 cx=480.0
func close_preview():
 demo=false
 s=snapshot.duplicate(true)
 if not s.is_empty():reindex()
 paused=prev_pause
 if mini!=prev_mini:
  demo=true
  mode()
  demo=false
 clear_visuals()
 if not s.is_empty() and not s.dead:
  if combat():cx=720
  else:cx=480
  open_desk()
func cycle_demo(n):
 var id=posmod(demo_id+n,30)
 preview(int(id/10),id%10)
func change_demo_load():
 demo_load=(demo_load+1)%4
 equip_preview()
func cycle_land():
 demo_region=(demo_region+1)%SCENES.size()
 queue_redraw()
func change_demo_enemy():
 demo_kind=1-demo_kind
 equip_preview()
func do_preview(dt):
 if paused:return
 if combat():
  combat_tick(dt)
 elif dying<=0:
  demo_gap-=dt
  if demo_gap<=0:
   s.hp=hpmax()
   s.inv[6]=999;s.inv[12]=999
   fight("雾犬" if demo_kind==0 else "野猪")
   demo_gap=0.7
func fresh(k):
 return init8({"k":k,"lv":1,"hp":[100,145,85][k],"inv":[0,0,0,0,0,0,0,0,0,2,1,8.0,0],"eq":[false,false,false,false,false,false],"d":0.0,"gap":12.0,"n":0,"event":"","left":0.0,"gold":false,"clock":0.0,"friend":0,"crew":0,"core":false,"plan":false,"gun":false,"rescue":false,"opts":[false,true,true],"today":0.0,"date":Time.get_date_string_from_system(),"dead":false})
func fight(ev):
 motion.begin_wave()
 motion.echo_at=-10.0
 motion.parry_at=-10.0
 east.dead_boss=-1
 if s.has("east98"):
  s.east98.cool=0.0
  s.east98.hunt=false
 recent_loot={}
 s.event=ev
 s.left={"学校":37.0,"雾犬":14.0,"野猪":8.0}[ev]
 s.enemy=(26.0 if s.n<=2 else (32.0 if s.k==0 else 36.0)) if ev!="学校" else (52.0 if s.friend>=60 and s.lv>=9 else 92.0)
 s.shield=unique_effect(2) or (s.lv>=6 and s.k==1)
 s.tethered=false
 s.guard_return=false
 if not demo:
  s.journey.battles+=1
  if variant(2,2):s.journey.guard=minf(trip.max_guard(),s.journey.guard+6)
 if not demo:
  s.enemy*=1.0+book.area()*0.25
  if ev=="学校" and s.friend>=60 and s.lv<9:s.enemy*=0.80
 s.top_hp=s.enemy
 s.attack=3.15 if ev=="野猪" else 3.0
 if book.guide_counter():
  # Leave one clear window between the first bolt and the next reload.
  s.attack=2.58
  s.enemy=41.0
  s.top_hp=s.enemy
 s.fire=1.17
 s.machine=0.98
 s.age=0.0
 wind_sound=false
 push=0.0
 dying=0.0
 beast_flash=0.0
 last_hurt=0.0
func foe_pos():
 var front=s.event=="野猪"
 var dir=1.0 if front else -1.0
 var distance=car_width()*0.5
 var jump=clampf((0.46-s.attack)/0.46,0,1)
 var at_rest=cx+dir*(distance+(146.0 if front else 178.0))
 var contact=cx+dir*(distance+(88 if east.boss() else 28))
 var entry=clampf(s.age/0.86,0,1)
 var px=lerpf(1300.0 if front else -96.0,at_rest,1-pow(1-entry,3))
 var py=381.0
 var sway=3.0 if east.boss() else 12.0
 var windup=clampf((1.05-s.attack)/0.59,0,1)
 px-=dir*sway*sin(s.age*3)*(1.0-windup)
 if not reduced:px+=dir*windup*13.0
 if s.attack<=0.46:
  px=lerpf(px,contact,smoothstep(0.0,1.0,jump))
  if not front:
   if east.boss() and s.east98.active==1:py-=sin(jump*PI)*8
   elif east.boss() and s.east98.active==2:
    px=lerpf(at_rest+(dir*13.0 if not reduced else 0.0),contact,0.12*sin(jump*PI))
    py-=sin(jump*PI)*19
   else:py-=sin(jump*2.80)*(70 if east.boss() else 88)
 var pos=motion.retreat(Vector2(px,py))
 return pos+Vector2(dir*motion.kick,0)

func impact_point():
 var p=foe_pos()
 if east.boss():
  var high=13 if s.attack<=0.46 else 0
  return p+[Vector2(28,-79-high),Vector2(23,-82),Vector2(24,-86)][s.east98.active]
 return p+Vector2(-15 if s.event=="野猪" else 14,-47)

func strike_fx(amount,heavy=false):
 if not reduced:freeze=maxf(freeze,0.052 if heavy else 0.017)
 trauma=max(trauma,amount)
func floating(pos,num,color):
 drops.append([pos,str(int(round(num))),color,0.0])
func shoot(i):
 var front=s.event=="野猪"
 var ammo_index=12 if i==0 else 6
 if not s.eq[i] or (s.inv[ammo_index]<=0 and not (i==1 and unique_effect(1))) or (i==0 and front):return
 var dir=1 if front else -1
 var origin=sockets[i]
 if origin==Vector2.ZERO:origin=Vector2(cx,vehicle_rect().position.y)
 var dst=impact_point()
 var dmg=dmg(i)
 if i==0 and variant(0,2) and not s.get("tethered",false):
  s.tethered=true
  s.attack+=1.4
 if i==1 and variant(1,1):
  if origin.distance_to(foe_pos()-Vector2(0,36))<165:dmg*=1.4

  if s.get("tethered",false):dmg*=1.2
 var crit=randf()<min(0.70,bonus("暴击"))
 if i==0:
  s.bolts+=1
  if unique_effect(0) and s.bolts%3==0:crit=true
 if crit:dmg*=2
 if east.armored():dmg*=0.65
 if i==0 or not unique_effect(1):s.inv[ammo_index]-=1
 s.enemy-=dmg
 if i==1:recoil.y=1
 else:recoil.x=1
 fx.shoot(origin,dst,i==1,model(i))
 fx.impact(dst,dir,"blood")
 floating(dst-Vector2(0,32),dmg,FIRE if crit else GOLD)
 if crit:drops.back()[1]="暴击  "+drops.back()[1]
 beast_flash=0.105
 last_hurt=0.185
 push=min(39,push+(15 if i==1 else 28))
 strike_fx(5.6 if crit else (2.7 if i else 4.4),crit)
func crash():
 var front=s.event=="野猪"
 var dir=-1 if front else 1
 var damage=(18 if front else 14)*armor()*(1+book.area()*0.14)
 var point=Vector2(cx-dir*(car_width()*0.5-10),350 if front else 319)
 if east.live():
  damage*=1.0+0.22*s.east98.active+(0.22 if east.boss() else 0.0)+(0.28 if s.east98.hard else 0.0)
 var avoided=not demo and randf()<trip.evade()
 if avoided:
  damage=0
  if variant(4,1):s.journey.boost=6.0
 elif s.get("shield",false):
  damage=0
  s.shield=false
 elif not demo:
  var blocked=minf(damage,s.journey.guard)
  s.journey.guard-=blocked
  if blocked>0 and variant(2,2) and variant(3,1) and not s.get("guard_return",false):
   s.guard_return=true
   s.inv[11]=minf(12,s.inv[11]+0.1)
   drops.append([point-Vector2(0,70),"偏转回能",JADE,0.0])
  damage-=blocked
  if damage>0:damage=armor_shop.mitigate(damage,front)
 s.hp-=damage
 if not demo:
  s.journey.since_hit=0.0
  if damage>0 and s.hp<hpmax()*0.30:trip.expose(2)
  if front and variant(2,1) and not avoided:
   s.enemy-=18
   if s.enemy<=0:s.kills+=1
   s.inv[7]+=2
   fx.impact(foe_pos()-Vector2(0,35),1,"metal")
   floating(point-Vector2(0,82),18,BRASS)
 if damage<=0:
  if not reduced:car_push=-dir*7
  drops.append([point-Vector2(0,40),"闪避" if avoided else "格挡",JADE,0.0])
 else:
  hit=0.22
  car_push=dir*14.0
  fx.impact(point,dir,"metal" if front else "claw")
  drops.append([Vector2(cx+51,260),"耐久 −%d"%maxi(1,roundi(damage)),Color("ff886b"),0.0])
  strike_fx(7.8,true)
 if front:
  dying=0.46
  victim=1
  death_at=foe_pos()
  s.event=""
 else:
  motion.recover(foe_pos())
  east.boss_hit(damage)
  s.attack=[3.4,3.9,3.2][s.east98.active] if east.boss() else 4.5
  wind_sound=false
func combat_tick(dt):
 s.left-=dt
 s.age+=dt
 s.fire-=dt
 s.machine-=dt
 var before_attack=s.attack
 s.attack-=dt
 if before_attack>1.05 and s.attack<=1.05 and not demo and not pilot() and s.get("east98",{}).get("cool",0)<=0 and s.enemy>0:
  mixer98.cue("alert")
 if s.attack<=0.46 and not wind_sound:
  wind_sound=true
  fx.sound("jump")
  fx.impact(foe_pos(),1 if s.event=="野猪" else -1,"dust")
 if s.fire<=0 and s.eq[0] and s.inv[12]>0 and s.event!="野猪" and s.enemy>0:
  s.fire=cooldown(0)
  shoot(0)
 if s.machine<=0 and s.eq[1] and (s.inv[6]>0 or unique_effect(1)) and s.enemy>0:
  s.machine=cooldown(1)
  shoot(1)
 if s.enemy<=0:
  victim=1 if s.event=="野猪" else 0
  death_at=foe_pos()
  dying=0.55
  strike_fx(5.0,true)
  fx.sound("death")
  if not demo:
   s.kills+=1
   if variant(5,0):s.hp=minf(hpmax(),s.hp+1)
   if s.kills%5==0:give_patch(randi_range(0,5))
   if east.live():
    east.win_wave()
    return
   if s.east98.hunt:
    s.inv[7]+=5
    s.east98.hunt=false
    drops.append([death_at-Vector2(10,52),"猎获  +5 零件",JADE,0.0])
   if book.valid():
    book.row().kills+=1
    book.add_signal(1)
   s.inv[7]+=1+(2 if east.build(1,0) else 0)+int(randf()<min(1.0,bonus("战利零件")))
   if unique_effect(5):s.hp=min(hpmax(),s.hp+8)
   if s.event=="学校":
    s.gun=true
    s.wins+=1
    award(1,-1,true,true)
    s.inv[8]+=2
    s.core=true
    s.inv[9]+=3
    say("清理学校　·　学会机枪工艺")
   elif s.n>2 and randf()<0.065:say("追兵掉落　·　"+award(randi_range(0,5),-1,false,true))
   else:say("击退追兵　·　回收零件")
  s.event=""
 elif s.attack<=0:crash()
 elif s.left<=0.00001:
  if east.live():east.abort()
  s.event=""
func animate(dt):
 t+=dt
 motion.tick(dt)
 recoil=recoil.move_toward(Vector2.ZERO,dt*6.7)
 grab=max(0,grab-dt)
 last_hurt=max(0,last_hurt-dt)
 if demo or s.event=="战报":dying=max(0,dying-dt)
 hit=max(0,hit-dt)
 beast_flash=max(0,beast_flash-dt)
 push=lerpf(push,0.0,min(1,dt*9))
 car_push=lerpf(car_push,0.0,min(1,dt*12))
 swap=max(0,swap-dt)
 for f in drops:f[3]+=dt
 while drops.size()>0 and drops.front()[3]>0.65:drops.pop_front()
 var target_speed=velocity() if moving() else 0.0
 if book.delivery.active():target_speed=0.0 if book.delivery.data().hold else book.delivery.data().speed/245.0
 var acceleration=target_speed-speed_fx
 speed_fx=lerpf(speed_fx,target_speed,1.0-exp(-dt*7.0))
 if speed_fx<0.001:speed_fx=0.0
 if reduced:
  pitch97=0.0
  heave97=0.0
  compression97=0.0
 else:
  var rough=1.0 if area82() in [0,3,4,10,13] else 0.62
  var rear=suspension97(shift)
  var front=suspension97(shift+car_width()*0.61)
  var weight=clampf(speed_fx,0,1)*rough
  var target_pitch=clampf(-acceleration*3.8+(rear-front)*weight,-2.5,2.5)
  pitch97=lerpf(pitch97,target_pitch,1.0-exp(-dt*12))
  var ride=(rear+front)*0.7*weight+0.23*sin(t*9.2)
  var step=minf(dt,0.04)
  compression97+=(ride-heave97)*step*195
  compression97*=exp(-step*15)
  heave97=clampf(heave97+compression97*step,-1.8,1.8)
 shift+=dt*245*speed_fx
 var cruise_x=410.0 if s.event=="战报" else 480.0
 if s.event=="箱" or grab>0:
  cruise_x=minf(cruise_x,600.0-car_width()*0.5)
 if book.battle.active():cruise_x=book.battle.view.car_x()
 elif s.event=="回执":cruise_x=347.0
 elif combat() or dying>0:cruise_x=720.0
 if not reduced and (book.battle.arena() or east.live()) and moving():
  # A little camera lag on rolling roads. All sockets and contacts use cx.
  cruise_x+=8.0*sin(shift/166.0)+3.0*sin(shift/69.0)
 cx=lerpf(cx,cruise_x,min(dt*5,1.0))
var last_wall_ms=0
func reading10():
 return desk.visible and not demo and (profiles.screen>=0 or book.caliper.active() or book.prep.active() or not pilot())
func _process(dt):
 var now_ms=Time.get_ticks_msec()
 if last_wall_ms and not testing():
  var wall=(now_ms-last_wall_ms)*0.001
  dt=wall if wall<3 else 0.0
 last_wall_ms=now_ms
 menu_clock+=dt
 timer+=dt
 show_time-=dt
 if timer>=30:
  timer=0
  if not s.is_empty() and not demo and s.date!=Time.get_date_string_from_system():
   s.today=0
   s.date=Time.get_date_string_from_system()
  if not s.is_empty():save_game()
 if not paused and not demo:safety_note=""
 book.film.pulse()
 if fx.paused!=paused:fx.paused=paused
 mixer98.update(dt)
 if book.film.active():
  chrome.visible=false
  queue_redraw()
  return
 if book.delivery.waiting():
  request_chrome()
  queue_redraw()
  if desk.visible:ui.queue_redraw()
  return
 if not paused and not reading10() and not s.is_empty() and not s.dead:
  trauma=move_toward(trauma,0,dt*36)
  shake=Vector2(sin(menu_clock*181),cos(menu_clock*153))*trauma*(0.0 if reduced else (0.48 if mini else 1.0))
  fx.position=shake
  var hold=minf(freeze,dt)
  freeze-=hold
  var simulation=dt-hold
  if simulation>0:animate(simulation)
  if demo:do_preview(min(simulation,0.06))
  else:
   var remaining=simulation
   while remaining>0.000001:
    if pilot():autopilot()
    if paused or s.dead or choice():break
    var step=minf(remaining,0.05 if combat() else 0.15)
    var was=s.event
    tick(step*0.32 if book.guide_slow() else step)
    remaining-=step
    if was!=s.event and not s.dead:save_game()
    if s.dead or choice():break
 book.coach.advance()
 request_chrome()
 if (not paused and not s.is_empty() and not s.dead) or menu_clock>=next_draw:
  next_draw=menu_clock+1.0/20
  queue_redraw()
 if desk.visible and menu_clock>=next_terminal:
  next_terminal=menu_clock+(1.0/30 if not reduced and tab in [0,1,4,5,6,7,8,9,10,11,12] else 0.083)
  ui.queue_redraw()

func _ready():
 Engine.max_fps=120
 add_child(fx)
 add_child(chrome)
 chrome.z_index=20
 chrome.draw.connect(render_chrome)
 restore_opt()
 strong.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
 strong.font_weight=700
 digits.font_names=PackedStringArray(["Bahnschrift","Segoe UI"])
 digits.font_weight=600
 font.font_names=PackedStringArray(["Microsoft YaHei","SimHei","Noto Sans CJK SC"])
 for i in 42:
  var path="res://assets/%d.png"%i
  var tex
  if FileAccess.file_exists(path+".import") or not FileAccess.file_exists(path):
   tex=load(path)
  else:
   tex=ImageTexture.create_from_image(Image.load_from_file(path))
  if testing() and FileAccess.file_exists(path):tex.set_meta("check_source97",path)
  art.append(tex)
 view82.init(art[0])
 for j in 12:art.append(view82.load_art("series/car%d"%j))
 for i in 52:icons.append(view82.load_art("series/item%d"%i))
 for i in 4:boxes.append(view82.load_art("series/east99/supply%d"%i))
 rig.prepare(view82)
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 ui.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 cast_sheet=view82.load_art("series/cast")
 cabin.init(view82)
 for mod in [cockpit,trip,armor_shop,radio,home,profiles,east,habitat,motion,book]:mod.init(self)
 if not testing():
  if not profiles.trial:old_save=read_data("user://road-v1.json")
  if old_save.get("dead",false):old_save={}
  var source=SAVE
  if not profiles.trial and profiles.slot==0 and not FileAccess.file_exists(SAVE) and not FileAccess.file_exists(SAVE+".bak"):
   for ver in [4,3,2]:
    source="user://road-v%d.json"%ver
    if FileAccess.file_exists(source) or FileAccess.file_exists(source+".bak"):break
  s=read_data(source)
  var recovered=false
  if Storage.future(source):
   storage_failure=true
  elif s.is_empty() and Storage.read(source).is_empty() and (FileAccess.file_exists(source) or FileAccess.file_exists(source+".bak")):
   s=read_data(source+".bak")
   recovered=not s.is_empty()
   storage_failure=not recovered
  if not s.is_empty():
   resume_run()
   profiles.login(recovered)
   if recovered:say("已从备份恢复旅程")
 get_window().gui_embed_subwindows=false
 get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 if not testing() and not mini and DisplayServer.get_name()!="headless":size_road()
 if profiles.trial:get_window().title="雾线以东　/　独立试玩　0.10.1"
 desk.title="雾线以东    /    车载终端    0.10.1"+("　独立试玩" if profiles.trial else "")
 desk.visible=false
 desk.size=Vector2i(960,680)
 desk.content_scale_size=desk.size
 desk.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 desk.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 add_child(desk)
 desk.add_child(ui)
 skin.init(ui)
 dash.ui=self
 dash.glyphs=skin.glyphs
 dash.glow=skin.glow
 skin.prepare_sound()
 ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 ui.draw.connect(draw_desk)
 ui.focus_mode=Control.FOCUS_ALL
 ui.gui_input.connect(func(e):
  if e is InputEventMouseButton:focus82=-1
  if tab==5 and armor_shop.has_method("input") and armor_shop.call("input",e):
   ui.queue_redraw()
   return
  terminal_key(e)
  if e is InputEventKey or e is InputEventJoypadButton:ui.accept_event()
  else:click(e,desk_hits))
 desk.close_requested.connect(desk.hide)
 desk.visibility_changed.connect(sync_profile95)
 mixer98.init(self)
 if testing():call_deferred("test_game")

var focus82=-1
func terminal_key(e):
 if not desk.visible:return
 if e is InputEventMouseMotion and e.relative.length_squared()>0.1:
  ui.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if desk_hits.any(func(h):return h[0].has_point(e.position)) else Control.CURSOR_ARROW
  focus82=-1
  ui.queue_redraw()
  return
 if not (e is InputEventKey or e is InputEventJoypadButton) or not e.pressed:return
 var code=e.keycode if e is InputEventKey else -1
 if e.is_echo() and code in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:return
 if code==KEY_F11 and not e.is_echo():
  settings(3)
  ui.queue_redraw()
  return
 if code in [KEY_M,KEY_N] and not e.is_echo():
  settings(0 if code==KEY_M else 2)
  ui.queue_redraw()
  return
 if code==KEY_F2:
  if profiles.screen>=0:profiles.close()
  else:profiles.open()
  return
 if e.is_action_pressed("ui_cancel") or code==KEY_ESCAPE:
  if profiles.screen>=0:
   profiles.back()
   ui.queue_redraw()
   return
  if book.prep.active():book.prep.back()
  elif book.caliper.active():book.caliper.back()
  elif tab==5 and armor_shop.try_on:armor_shop.cancel_preview94()
  elif tab==4 and policy_open94:toggle_policy94()
  elif tab==7 and home.back():
   ui.queue_redraw()
   return
  elif book.spoils.is_asking():book.spoils.cancel()
  elif compare:compare=false
  elif confirm_uid and confirm_until>Time.get_ticks_msec():confirm_uid=0
  else:desk.hide()
  focus82=-1
 elif profiles.screen>=0 and code not in [KEY_TAB,KEY_ENTER,KEY_KP_ENTER,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and not e is InputEventJoypadButton:return
 elif code>=KEY_1 and code<=KEY_9:page(code-KEY_1)
 elif code in [KEY_B,KEY_I,KEY_G,KEY_P,KEY_F,KEY_J]:page({KEY_B:0,KEY_I:0,KEY_G:5,KEY_P:6,KEY_F:7,KEY_J:8}[code])
 elif code==KEY_F1:book.coach.open_manual()
 elif code==KEY_K:page(4)
 elif code==KEY_R:book.open_map()
 elif code==KEY_Q:book.open_log()
 elif code==KEY_C:page(11)
 elif code==KEY_X:book.open_map(6)
 elif code==KEY_L:book.open_map(7)
 elif code==KEY_T:east.forge.enter()
 elif code==KEY_U:east.level_up()
 elif code==KEY_SPACE:pause_run()
 elif e.is_action_pressed("ui_accept") and focus82>=0 and focus82<desk_hits.size():
  var fn=desk_hits[focus82][1]
  if fn!=book.spoils.confirm_sale:book.spoils.cancel()
  if fn!=book.caliper.commit and fn!=book.caliper.back:book.caliper.cancel()
  fn.call()
  if not fx.muted:skin.tick(false)
 elif code==KEY_TAB:
  if focus82<0 and e.shift_pressed:focus82=0
  focus82=posmod(focus82+(-1 if e.shift_pressed else 1),max(1,desk_hits.size()))
 else:
  var dir=Vector2.ZERO
  for i in 4:
   if e.is_action_pressed(["ui_left","ui_right","ui_up","ui_down"][i],true):dir=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][i]
  if dir==Vector2.ZERO:return
  if focus82<0 or focus82>=desk_hits.size():focus82=0
  else:
   var origin=desk_hits[focus82][0].get_center()
   var best=INF
   for i in desk_hits.size():
    var offset=desk_hits[i][0].get_center()-origin
    if offset.dot(dir)<5:continue
    var score=offset.length()+abs(offset.cross(dir))*2.6
    if score<best:
     best=score
     focus82=i
 ui.queue_redraw()


func testing():
 return "--road-test" in OS.get_cmdline_user_args() or "--road-ui" in OS.get_cmdline_user_args()
func sync_profile95():
 if not desk.visible:
  book.prep.showing=false
  profiles.screen=-1
  book.caliper.clear()
  book.spoils.cancel()

func reset_profile95():
 paused=false
 safety_note=""
 storage_failure=false
 clear_visuals()
 trip.report_ready=false
 trip.panel=0
 home.enter(-1)
 home.note=""
 home.playing_until=0.0
 armor_shop.try_on=false
 armor_shop.selected=0
 armor_shop.kind=0
 post_run=false
 notice_log.clear()
 notice_end=0
 show_time=0
 timer=0
 selected=7
 category=0
 current_uid=0
 bag_page=0
 active_slot=-1
 reset_until=0
 recipe=0
 board="........."
 tab=0
 policy_open94=false
 focus82=-1
 chrome_dirty=true
 desk_hits.clear()

func save_game(leaving=false):
 if testing() or demo:return false
 if storage_failure and s.is_empty():return false
 if not s.is_empty():profiles.stamp(leaving)
 if not Storage.write(SAVE,s):
  say("存档写入失败，保留上次进度")
  return false
 return true
func _exit_tree():
 book.release()
 for branch in [east.forge,east.salvage,east.view]:branch.e=null

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and not s.is_empty():save_game(true)
func start(k):
 if storage_failure and s.is_empty():
  profiles.open()
  profiles.message="当前档案已损坏或版本较新，请使用其他档案"
  return
 if profiles.screen>=0:desk.hide()
 profiles.screen=-1
 policy_open94=false
 armor_shop.try_on=false
 home.enter(-1)
 focus82=-1
 reset_until=0
 clear_visuals()
 var legacy_home=s.get("home90",{}).duplicate(true) if s.get("dead",false) else {}
 var look=profiles.clean(s.get("driver95",profiles.prestart))
 var pending_seconds=profiles.seconds(s.get("bank95",0))
 var previous_logs=s.get("logs97",[]).duplicate(true)
 var unclaimed=s.get("pending96",[]).duplicate()
 s=fresh(k)
 east.begin()
 book.begin()
 s.pending96=unclaimed
 s.logs97=previous_logs
 if not previous_logs.is_empty():s.report96=previous_logs[0].duplicate()
 s.driver95=look
 s.bank95=pending_seconds
 if legacy_home.size():s.home90=legacy_home
 trip.report_ready=false
 post_run=false
 safety_note=""
 notice_log.clear()
 reindex()
 garage=k
 s.hp=hpmax()
 paused=false
 board="........."
 tab=0
 selected=7
 category=0
 bag_page=0
 cx=480.0
 say("落日荒原　·　等车的人")
 save_game()
func say(msg):
 toast=msg
 show_time=3.5
func electric():return s.k==1 and s.lv<=2
func hpmax():return (35 if book.won(1) else 0)+(25 if east.build(1,1) else 0)+[100,145,85][s.k]+5*(s.lv-1)+[0,4,10,20,23,26][min(5,stage())]
func cruise82(turbo,boost,special,m=0):return [1.0,0.95,1.15][s.k]*BOOST[min(5,stage())]*([1.15,1.08,1.10][m] if turbo else 1.0)*(1+boost+(0.12 if special else 0.0))*trip.speed_scale(m if turbo else -1)
func speed_debuff():
 if book.battle.active() and book.battle.state().link>0:return 0.67
 return 0.68 if book.battle.arena() or east.live() else 1.0
func velocity():return cruise82(s.eq[4],bonus("车速"),unique_effect(4),model(4))*speed_debuff()
func burn82(eco,efficiency,m=0):return (0.85 if east.build(0,1) else 1.0)*[0.13,0.12,0.10][s.k]*[0.70,0.80,0.90,1.0,0.96,0.91][min(5,stage())]*([0.7,0.85,0.9][m] if eco else 1.0)*1.22*max(0.4,1.0-efficiency)
func fuel():return burn82(s.eq[3],bonus("节能"),model(3))*(1.0-0.01*book.rack_bonus(5))
func protection82(plate,resist,m=0):return maxf(0.25,(0.75 if s.k==1 else 0.95)*([0.65,0.75,0.8][m] if plate else 1.0)*maxf(0.40,1.0-resist))
func armor():return protection82(s.eq[2],bonus("减伤"),model(2))*(1.0-0.1*east.forge.level(1))
func force82(extra):return (1.18 if east.build(0,0) else 1.0)*(1+extra)*(1.1 if s.lv>=6 and s.k!=2 else 1.0)*(1+0.06*min(5,stage()))*(1.3 if s.k==0 else 1.0)*(1.4 if s.crew==2 else 1.0)
func power():return force82(bonus("伤害"))
func prospective82(old,g):
 var eq=s.eq.duplicate()
 eq[old.kind]=false
 eq[g.kind]=true
 var delta=effects.duplicate()
 var prev=Loot.summary(old)
 var after=Loot.summary(g)
 for key in Loot.AFFIX:
  delta[key]=(delta.get(key,0)-prev.get(key,0)+after.get(key,0))*0.01+outside_bonus(key)
 var m=Loot.model(g)
 var boost=g.grade==6 if g.kind==4 else (eq[4] and unique_effect(4))
 var rows=[]
 if g.kind<=1:
  var first=dmg(old.kind)/cooldown(old.kind)
  var later=force82(delta["伤害"])*Loot.POWER[g.kind][m]/Loot.DELAY[g.kind][m]*(1+delta["攻速"])
  rows.append(["武器秒伤",first,later,"%.1f"])
 else:
  rows.append(["伤害减免",100*(1-armor()),100*(1-protection82(eq[2],delta["减伤"],m if g.kind==2 else model(2))*(1.0-0.1*east.forge.level(1))),"%.1f%%"])
 rows.append(["车速",velocity(),cruise82(eq[4],delta["车速"],boost,m if g.kind==4 else model(4))*speed_debuff(),"%.2f"])
 rows.append(["续航",s.inv[11]/fuel(),s.inv[11]/(burn82(eq[3],delta["节能"],m if g.kind==3 else model(3))*(1.0-0.01*book.rack_bonus(5))),"%.1f km"])
 return rows
func car(k,j):
 if j>=6:return 42+k*4+j-6
 return 26+3*k+j if j<3 else (5+k if j==3 else 16+2*k+j)
func stage():return clampi(s.lv-1,0,9)
const CHOICES=["站","阿遥","军火商","入口","岔路","战报","改装"]
const DUAL=[3,5,6]
const PART=["尾部武器","旋转武器","前装甲","燃油系统","涡轮增压","驾驶室"]
const RARE=[Color("8cdfad"),Color("c6a1ff"),Color("83c7ff"),Color("83c7ff"),Color("c6a1ff"),Color("8cdfad"),Color("dfb783"),Color("b2bfd1"),Color("eab4ff"),Color("ebac7b"),Color("86d2bb"),Color("e38e71"),Color("dfb783")]
const CF=Color("181f2c")
const DEEP=Color("101620")
var category=0
var bag_notice=""
var notice_end=0
func banner(msg):
 bag_notice=msg
 notice_end=Time.get_ticks_msec()+3100
func choice():
 return not demo and not s.is_empty() and (s.event in CHOICES or s.event=="回执")
func dual():
 return s.lv>=DUAL[s.k]
func reserve(i):
 return max(0,s.inv[i]-int(s.eq[i])) if i<6 else s.inv[i]
func mount_group(i):
 if i<2:return i if dual() else 0
 if i==5:return 5
 if s.lv>=3 and ((s.k==1 and i==2) or (s.k==2 and i==4)):return 6
 return 2
func group_name(i):
 if i<2:return PART[i] if dual() else "通用武器"
 if i==5:return PART[i]
 if mount_group(i)==6:return PART[i]+"专槽"
 return "通用改装"
func replacing(i):
 if i<6 and not s.eq[i]:
  for j in 6:
   if i!=j and s.eq[j] and mount_group(i)==mount_group(j):return j
 return -1
func service():
 if s.event!="站":return
 s.event=""
 var joined=east.camp.recruit(1)
 s.east98.intel=true
 s.inv[11]=min(12,s.inv[11]+(3.5 if joined else 1.2))
 s.journey.kits+=1
 s.journey.reserve=minf(9.0,s.journey.reserve+(1 if variant(3,2) else 0.4))
 s.journey.driver=minf(100.0,s.journey.driver+15)
 s.journey.guard=trip.max_guard()
 if s.inv[10]<1:s.inv[10]+=1
 s.hp=min(hpmax(),s.hp+10*(1+bonus("维修")))
 s.inv[7]+=2
 s.inv[8]+=int(joined)
 book.resupply(s,16 if joined else 9,24 if joined else 18)
 var gift=s.inv[0]==0 and not s.get("rescue_bow",false)
 if gift:
  selected=0
  category=0
  award(0,0)
  s.rescue_bow=true
  if not s.eq[1]:equip(0)
 s.core=true
 fx.sound("loot")
 if joined:book.story(6,"小林","车上有空地吗？有口水，我就能把这几棵苗救活。")
 say("小林接手菜园　·　按 F 管理家园" if joined else "补给完成　·　能源 +1.2"+("　·　赠送首把尾弩" if gift else ""))
 save_game()
func slot_info(k,lv):
 if lv==3:return ["双武器","独立护板槽","独立涡轮槽"][k]
 if k==1 and lv==5:return "快速拾取 + 双武器"
 if lv==DUAL[k]:return "双武器"
 if lv==6:return "强化武器架"
 return TECH[lv-1]
func resolve(ev,what):
 if s.event!=ev or demo:return
 match what:
  "supply":service()
  "auto":
   s.auto_stop=true
   service()
  "gift":
   if s.inv[9]<1:return
   trade(0)
   say("阿遥接手观星台　·　开始制作弹药" if east.camp.recruit(0) else "阿遥　·　药品 +1　好感 +20")
  "scout":
   if ev!="阿遥":return
   s.friend=min(100,s.friend+5)
   s.hint_left=2
   depart()
   say("阿遥  ·  透露前方路况，好感 +5")
  "ammo":
   if ev!="军火商" or s.inv[7]<2:return
   s.inv[7]-=2
   s.inv[6]+=36
   s.inv[12]+=18
   depart()
   say("补充弩箭 +18　子弹 +36")
  "buy":
   if s.inv[7]<3:return
   trade(1)
   say("交易完成　·　机枪 +1　子弹 +36")
  "fuel":
   if s.inv[7]<2 or s.inv[11]>=12:return
   trade(2)
   say("补能完成")
  "enter":
   if book.SITE[book.area()]<0:
    if book.blocked(1)=="":book.depart(1)
    else:book.open_map(1)
    return
   var gate=east.gate()
   if east.blocked(gate,false)!="":
    east.map()
    return
   east.enter(gate)
  "loot":east.manual_take()
  "leave":depart()
 save_game()
func encounter_panel():
 var ev=s.event
 if ev=="回执":
  book.battle.view.report()
  return
 if ev=="箱" and s.n==1 and book.data().guide:
  book.view.first_box()
  return
 if ev=="改装":
  east.view.plans()
  return
 if ev=="战报":
  if motion.finishing():return
  if s.east98.report.get("finale",false):east.view.finale()
  else:east.view.report()
  return
 if ev=="岔路":
  east.view.fork_view()
  return
 book.stops.paint(ev)

func station_option():
 s.auto_stop=not s.get("auto_stop",false)
 if s.auto_stop and s.event=="站":service()
 save_game()
func fog_layer():
 motion.fog()

func advance(dt):
 var before=int(s.clock/180)
 s.clock+=dt
 if int(s.clock/180)>before:
  if s.lv>=8:s.inv[9]+=1
  if s.crew==1 and s.inv[7]>(s.policy.reserve if pilot() else 0) and s.hp<hpmax():
   s.inv[7]-=1
   s.hp=min(hpmax(),s.hp+10*(1+bonus("维修")))
func take():
 if s.event!="箱":return
 var cost=trip.pick_seconds()
 s.event=""
 if s.lv>=4 and s.opts[2] and s.gap<0.8+cost*fog_speed()/60:
  save_game()
  say("危险弃箱")
  return
 grab=0.6
 opened_rare=s.gold
 fx.sound("loot")
 s.journey.wait=float(cost)
 if variant(3,1):s.inv[11]=minf(12,s.inv[11]+0.12)
 if variant(5,1):s.inv[7]+=2
 var starter=s.n==1
 if not starter and (s.gold or s.boxes%4==0):give_patch(randi_range(0,5))
 var item=0 if starter else randi_range(0,5)
 var result=""
 if starter or s.gold or randf()<0.21:
  result=award(item,1 if starter else -1,s.gold,true)
 if starter:
  current_uid=s.serial
  selected=0
  category=0
  bag_page=0
 var rewards=book.boxed(s,starter,s.gold)
 if result=="":result="零件 +%d　·　补充弹药"%rewards[0]
 say("拾取　"+result+("　·　核心 +1" if rewards[1] else ""))
 save_game()
func arrive():
 var tag=Route.advance(s)
 s.event="箱" if tag=="金箱" else tag
 if s.hint_left>0:s.hint_left-=1
 s.left=30
 match s.event:
  "箱":
   s.left=300
   s.gold=tag=="金箱" or (variant(5,1) and randf()<0.16)
   if pilot():
    east.approach()
    return
   if s.lv>=2 and s.opts[0] and not s.gold:s.event=""
   elif book.auto_arm():take()
  "雾犬","野猪":fight(s.event)
  "站":
   if s.get("auto_stop",false):service()
 east.approach()
 if choice() or s.event=="箱":pitch97=1.5 if not reduced else 0.0
func moving():
 # The arena selects the scene. Only an actual stop should brake the vehicle.
 if s.event in ["急送","箱"] or choice() or (s.event=="学校" and not east.live()):return false
 return s.journey.wait<=0 and s.journey.refuel<=0 and s.inv[11]>0
func combat():return s.event in ["学校","野猪","雾犬","追猎","守关","急送"]
func tick(dt):
 if s.dead or choice() or paused:return
 if book.delivery.active():
  book.delivery.tick(dt)
  return
 if s.has("east98"):east.tick(dt)
 dying=maxf(0.0,dying-dt)
 advance(dt)
 var dist=velocity()*dt/60 if moving() else 0.0
 # A mapped fight runs on a side road. Keep the upcoming encounter queued
 # at its original distance, even when saving and resuming mid-wave.
 if dist>0 and (book.battle.arena() or east.live()):
  s.route.next=maxf(s.route.next,s.d+0.06)+dist
  s.journey.next_threat=maxf(s.journey.next_threat,s.d+0.12)+dist
 trip.tick(dt,dist)
 radio.tick(dt)
 home.tick(dt)
 if unique_effect(3) and int((s.d+dist)/5.0)>int(s.d/5.0):s.inv[11]=min(12,s.inv[11]+0.3)
 if s.has("east98"):east.salvage.advance(dist)
 s.d+=dist
 book.tick(dist)
 s.today+=dist
 s.inv[11]=max(0,s.inv[11]-dist*fuel())
 s.gap=clampf(s.gap+dist-dt*fog_speed()/60,0.0,30.0)
 if s.gap<=0:s.journey.driver=maxf(0,s.journey.driver-1.4*dt)
 if s.event=="":
  if moving():
   if s.d>=s.route.next:
    arrive()
    if combat():trip.plan_threat()
   elif s.n>=2 and (not s.has("east98") or (not east.first_east() and s.east98.branch==0)) and s.d>=s.journey.next_threat and dying<=0:
    if randf()<0.09 and book.area()<=1 and book.data().risk==0:fight("野猪")
    else:book.battle.begin(0)
    trip.plan_threat()
 else:
  if book.battle.active():book.battle.tick(dt)
  elif combat():combat_tick(dt)
  else:s.left-=dt
  if (s.left<=0.00001 and not choice() and not book.battle.active()) or (s.event=="箱" and s.opts[2] and s.lv>=4 and s.gap<0.8):
   if east.live():east.abort()
   s.event=""
 if s.hp<=0 or s.journey.driver<=0:
  if s.lv==10 and not s.rescue and s.journey.driver>0:
   s.hp=60
   s.rescue=true
  else:
   s.cause="黑雾侵蚀" if s.gap<=0 else ("求援耗尽耐久" if s.inv[11]<=0 else "车辆损毁")
   if s.journey.driver<=0:
    s.cause="驾驶员昏迷" if s.gap>0 else "黑雾侵蚀"
   s.dead=true
   book.wreck()
   post_run=true
   desk.hide()
   save_game()
func mode(restoring=false):
 mini=not mini
 if not restoring and not demo and not s.is_empty() and not s.dead:
  if mini:trip.reset_report()
  else:trip.report_ready=true
  save_game()
 fx.muted=mini or music_off or testing()
 Engine.max_fps=60 if mini else 120
 get_window().always_on_top=mini
 desk.always_on_top=mini
 get_window().borderless=mini
 size_road()
 if desk.visible and not testing():desk.grab_focus()

# OS work areas may start at a negative coordinate on a secondary monitor.
# Keep an exact 8:3 road and 24:17 panel so input remains in design units.
static func road_extent(screen:Vector2i,small:bool,large:bool):
 var width=880 if small else 1200
 if not small and large:width=clampi(roundi(screen.x*5.0/6.0),1200,2400)
 var room=screen if small else screen-Vector2i(34,78)
 var unit=maxi(1,mini(roundi(float(width)/8.0),mini(room.x/8,room.y/3)))
 return Vector2i(unit*8,unit*3)

static func terminal_extent(screen:Vector2i,large:bool):
 var steps=clampi(roundi(screen.y/20.8),40,80) if large else 40
 var unit=maxi(1,mini(steps,mini((screen.x-34)/24,(screen.y-70)/17)))
 return Vector2i(unit*24,unit*17)

func size_road():
 var w=get_window()
 if w.is_embedded():return
 var area=DisplayServer.screen_get_usable_rect(w.current_screen)
 if area.size.x<256 or area.size.y<200:area=Rect2i(0,0,1300,800)
 if w.mode!=Window.MODE_WINDOWED:w.mode=Window.MODE_WINDOWED
 var wanted=road_extent(area.size,mini,large_window and not testing())
 if testing():wanted=Vector2i(880,330) if mini else Vector2i(1200,450)
 var external="--position" in OS.get_cmdline_args() or not area.intersects(Rect2i(w.position,w.size))
 w.size=wanted
 var offset=area.size-wanted
 if testing():w.position=Vector2i(-4500,-3100)
 elif not external:w.position=area.position+Vector2i(offset.x/2,offset.y if mini else offset.y/2)

func size_terminal():
 var w=get_window()
 var area=DisplayServer.screen_get_usable_rect(w.current_screen)
 var wanted=terminal_extent(area.size,large_window)
 if testing() or area.size.x<256 or area.size.y<200:wanted=Vector2i(960,680)
 desk.size=wanted
 if testing() or not area.intersects(Rect2i(w.position,w.size)):
  desk.position=Vector2i(-4500,-3100)
 else:desk.position=area.position+(area.size-wanted)/2

func _input(e):
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
  settings(3)
  queue_redraw()
  return
 if book.film.active():
  if e is InputEventKey and e.pressed and not e.echo:
   if e.keycode in [KEY_M,KEY_N]:settings(0 if e.keycode==KEY_M else 2)
   else:book.film.key(e.keycode)
  elif e is InputEventMouseButton:click(e,road_hits)
  if not e is InputEventMouseMotion:return
 if e is InputEventMouseMotion:
  var mouse=e.position
  var over=chrome_hits.any(func(h):return h[0].has_point(mouse)) or road_hits.any(func(h):return h[0].has_point(mouse))
  Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over else Input.CURSOR_ARROW)
  chrome_dirty=true
  queue_redraw()
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode in [KEY_M,KEY_N]:
   settings(0 if e.keycode==KEY_M else 2)
   queue_redraw()
   return
  if e.keycode==KEY_F2 and not demo:
   profiles.open()
   return
  if s.is_empty() or s.dead:
   if mini and e.keycode==KEY_ESCAPE:
    mode()
    return
   if post_run:
    if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:tow()
    elif e.keycode==KEY_ESCAPE:reset_until=0
   elif e.keycode in [KEY_LEFT,KEY_RIGHT]:
    start_index=posmod((max(start_index,0)-1) if e.keycode==KEY_LEFT else start_index+1,3)
   elif e.keycode==KEY_ENTER and start_index>=0:start(start_index)
   queue_redraw()
   return
  if not demo and book.delivery.active():
   book.delivery.key(e.keycode)
   return
  if not demo and book.stops.key_down(e.keycode):return
  if not demo and s.event=="改装":
   if e.keycode in [KEY_1,KEY_2]:
    east.fit(e.keycode-KEY_1)
    return
   if e.keycode==KEY_ESCAPE:
    east.cancel_fit()
    return
  if not demo and book.battle.active():
   if e.keycode in [KEY_1,KEY_2,KEY_3]:
    book.rack.use(e.keycode-KEY_1)
    return
   if e.keycode==KEY_D:
    book.battle.burst()
    return
   if e.keycode==KEY_TAB:
    book.battle.next_target()
    return
   if e.keycode==KEY_ESCAPE:
    book.battle.retreat()
    return
  if e.keycode==KEY_SPACE:pause_run()
  if not demo and e.keycode in [KEY_B,KEY_I]:go90(0)
  if not demo and e.keycode in [KEY_P,KEY_J,KEY_G,KEY_F]:go90({KEY_P:6,KEY_J:8,KEY_G:5,KEY_F:7}[e.keycode])
  if not demo and e.keycode==KEY_F1:book.coach.open_manual()
  if not demo and e.keycode==KEY_K:go90(4)
  if not demo and e.keycode==KEY_R:book.open_map()
  if not demo and e.keycode==KEY_X:book.open_map(6)
  if not demo and e.keycode==KEY_L:book.open_map(7)
  if not demo and e.keycode==KEY_Q:book.open_log()
  if not demo and e.keycode==KEY_C:go90(11)
  if not demo and e.keycode==KEY_U:east.level_up()
  if not demo and e.keycode==KEY_T:east.forge.enter()
  if not demo and e.keycode==KEY_V:book.spoils.quick()
  if not demo and e.keycode==KEY_Z:book.decoy.trigger()
  if not demo and e.keycode==KEY_E:
   if s.event=="箱":east.manual_take()
   elif s.event=="回执":book.battle.view.move_on()
   elif book.battle.active():book.battle.parry()
   elif combat():east.counter()
   elif s.event=="战报":
    if s.east98.report.get("finale",false):east.close_finale()
    else:east.leave_report()
   elif s.event=="站":service()
   elif s.event=="入口":resolve("入口","enter")
   elif s.event=="阿遥":resolve("阿遥","gift")
   elif s.event=="":east.salvage.collect()
  if not demo and s.event=="岔路" and e.keycode in [KEY_1,KEY_2]:east.fork(e.keycode==KEY_2)
  if e.keycode==KEY_ESCAPE:
   if demo:close_preview()
   elif mini:mode()
  if e.keycode==KEY_H:settings(1)
  if demo:
   if e.keycode==KEY_LEFT:cycle_demo(-1)
   if e.keycode==KEY_RIGHT:cycle_demo(1)
   if e.keycode==KEY_E:change_demo_enemy()
   if e.keycode==KEY_Q:change_demo_load()
   if e.keycode==KEY_R:cycle_land()
 if e is InputEventMouseButton and not s.is_empty() and not s.dead and not book.delivery.active() and (e.position.y<49 or e.position.y>=413):
  click(e,chrome_hits)
 else:click(e,road_hits)
func click(e,list):
 if e is InputEventMouseButton and e.pressed:
  queue_redraw()
  chrome_dirty=true
  if list==desk_hits and (e.button_index!=1 or not book.spoils.SALE.has_point(e.position) or profiles.screen>=0 or tab!=0 or compare):book.spoils.cancel()
  if list==desk_hits and book.caliper.active():
   if not book.caliper.COMMIT.has_point(e.position) or e.button_index!=1:
    if not book.caliper.PREVIEW.has_point(e.position):book.caliper.cancel()
   if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    book.caliper.browse(book.caliper.offset+(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1))
    ui.queue_redraw()
    return
  if list==desk_hits and profiles.screen<0 and tab==0 and not compare and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   stack_change(bag_page+(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1))
   ui.queue_redraw()
   return
  for h in list:
   if h[0].has_point(e.position):
    if e.button_index==1:
     cockpit.press(h[0],list==desk_hits)
     if list!=desk_hits and not fx.muted:skin.tick(false)
     if list==desk_hits:
      if not fx.muted:skin.tick(e.position.y<62)
      pressed_at=menu_clock
      last_press=e.position
     h[1].call()
     if list==desk_hits:ui.queue_redraw()
    elif e.button_index==2 and h.size()>2:h[2].call()
    break
func txt(node,x,y,msg,size=16,col=PALE):
 node.draw_string(font,Vector2(x,y),str(msg),HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func box(node,x,y,w,h,col):
 node.draw_rect(Rect2(x,y,w,h),col)
func vehicle95(k,j,pose=0):
 var state=snapshot if demo else s
 var look=profiles.clean(state.get("driver95",profiles.prestart))
 return rider95.texture(profiles,art[car(k,j)],k*10+j,look,pose)
func car_image95(node,k,j,x,y,w,h):
 stamp83(node,vehicle95(k,j),x,y,w,h)
func image(node,id,x,y,w,h):
 stamp83(node,art[id],x,y,w,h)
func stamp83(node,tex,x,y,w,h):
 var z=min(float(w)/tex.get_width(),float(h)/tex.get_height())
 var sz=tex.get_size()*z
 node.draw_texture_rect(tex,Rect2(Vector2(x+w*0.5,y+h*0.5)-sz*0.5,sz),false)
func button(node,x,y,w,label,fn,active=false,enabled=true,h=34):
 var r=Rect2(x,y,w,h)
 cockpit.action(node,r,label,active,enabled,"",15,hot(r) if node==ui else r.has_point(get_local_mouse_position()))
 if enabled:
  var list=road_hits if node==self else desk_hits
  list.append([r,fn])
func open_desk():
 if demo:return
 profiles.screen=-1
 if trip.report_ready and not desk.visible:
  trip.report_ready=false
  page(8)
  trip.switch(2)
 if tab==0 and (selected<0 or s.inv[selected]<=0):bag_filter(category)
 if selected<6 and selected>=0 and gear_idx.get(current_uid,{}).get("kind",-1)!=selected:pick_item(first_of(selected))
 present95()
func present95():
 if not desk.visible:
  desk.always_on_top=mini
  focus82=-1
  size_terminal()
  desk.visible=true
  if testing():
   ui.grab_focus()
   return
 desk.grab_focus()
 ui.grab_focus()
func tile(node,r,col,cut=9):
 var x=r.position.x
 var y=r.position.y
 var w=r.size.x
 var h=r.size.y
 node.draw_colored_polygon(PackedVector2Array([Vector2(x+cut,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h),Vector2(x,y+cut)]),col)
func pill(node,x,y,w,label,cb,bright=false):
 var r=Rect2(x,y,w,30)
 var over=r.has_point(node.get_local_mouse_position())
 tile(node,r,GOLD if over else (Color("59432f") if bright else Color("28313e")),5)
 txt(node,x+10,y+21,label,14,DARK if over else (GOLD if bright else PALE))
 var hits=road_hits if node==self else desk_hits
 hits.append([r,cb])
func meter(x,y,w,ratio,color):
 var target=chrome if in_chrome else self
 box(target,x,y,w,5,Color("39404b"))
 box(target,x,y,w*clamp(ratio,0,1),5,color)
func shadow(node,pos,rx,ry):
 node.draw_set_transform(pos,0,Vector2(rx,ry))
 node.draw_circle(Vector2.ZERO,1.0,Color(0.09,0.05,0.1,0.53))
 node.draw_set_transform(Vector2.ZERO)
var chrome=Node2D.new()
var chrome_hits=[]
var chrome_key=[]
var chrome_dirty=true
var in_chrome=false
func render_chrome():
 chrome_hits.clear()
 if s.is_empty() or s.dead:return
 in_chrome=true
 dash.ui=chrome
 hud()
 cockpit.chrome_hint()
 dash.ui=self
 in_chrome=false
func request_chrome():
 var running=not book.film.active() and not s.is_empty() and not s.dead and not book.delivery.active()
 chrome.visible=running
 if not running:
  chrome_hits.clear()
  chrome_dirty=true
  return
 var key=[roundi(s.d*100),roundi(s.gap*100),int(s.hp*10),int(s.inv[11]*100),s.event,ceili(s.left),s.inv[6],s.inv[12],s.hint_left,s.lv,s.k,safety_note,toast if show_time>0 else "",paused,(0 if demo else radio.unread()),ceili(s.journey.wait),ceili(s.journey.refuel),int(s.journey.guard),trip.warning(),music_off,mini,demo,demo_load,demo_kind,demo_region,pilot(),s.eq[0],s.eq[1]]
 if mini and not demo:
  key.append([mini_quiet94(),ceili(s.journey.boost),radio.pending(),ceili(s.radio90.at-s.clock) if radio.pending() else 0])
 if book.battle.active():key.append([int(book.battle.state().item_cd*10),book.battle.state().parry,book.battle.state().kills,book.data().stock.duplicate(),book.data().charge,book.battle.siege.ready()])
 if not demo:key.append([book.journal.ready_count(),profiles.ready_count(),east.camp.count(),menu_clock-cockpit.down_at<0.115])
 if chrome_dirty or chrome_key!=key:
  chrome_key=key
  chrome_dirty=false
  chrome.queue_redraw()
func label82(x,y,words,size=16,c=IVORY,align=0.0,bold=true):
 var face=strong if bold else font
 var origin=Vector2(round(x-align*face.get_string_size(str(words),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x),y)
 var target=chrome if in_chrome else self
 target.draw_string(face,origin,str(words),HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func road_btn(x,y,w,h,label,fn,mark="",accent=false,enabled=true,size=15):
 var r=Rect2(x,y,w,h)
 var over=enabled and r.has_point(cockpit.cursor())
 cockpit.action(chrome if in_chrome else self,r,label,accent,enabled,mark,size,over)
 if enabled:
  var handlers=chrome_hits if in_chrome else road_hits
  handlers.push_front([r,fn])
func paint_start():
 cockpit.intro()
var start_index=0
var recent_loot={}
var recent_time=0.0
func loot_fx():
 book.spoils.road_drop()
func inspect_drop():
 book.spoils.review(recent_loot.get("id",-1))

func draw_scene():
 if book.battle.arena() or (not demo and s.event=="回执"):
  book.battle.view.ground()
  if s.event!="回执":fog_layer()
  return
 if east.live() or (not demo and s.event=="战报"):
  var id=int(s.east98.report.id) if s.event=="战报" else s.east98.active
  east.view.backdrop(self,id+1,Rect2(0,45,1200,371),0.74)
  motion.arena(id)
  if east.live():view82.combat_road(self,book.area(),shift)
  dash.mist(Rect2(0,276,1200,137),Color("13111b00"),Color("130f19b0"))
  if s.event=="战报" and not motion.finishing():dash.mist(Rect2(0,49,1200,364),Color("25162511"),Color("15111ccc"),true)
 else:
  var branch=-1
  if not demo and s.has("east98") and s.event=="入口" and east.gate()>0:branch=east.gate()+1
  elif not demo and s.has("east98") and s.east98.branch>0 and s.event not in ["站","入口","阿遥","军火商"]:branch=7 if s.east98.route=="追踪兽群" else 6
  var scenic=east.view.scene[branch] if branch>0 else null
  if not demo and s.event=="入口" and book.SITE[book.area()]<0:
   scenic=book.battle.view.pics[book.battle.view.scenery(1,book.area())]
  view82.road(self,area82(),shift,t,reduced,dash,scenic)
  motion.verge(area82(),shift)
  motion.highway(area82(),shift)
 fog_layer()
func suspension97(px):
 return sin(px/18.3)*0.53+sin(px/44.6)*0.61+sin(px/7.9)*0.19

# Only the upper body pitches. Both tyre contact points stay on the asphalt.
func shell97(node,tex,r,tilt,tint=Color.WHITE):
 if absf(tilt)<0.02:
  node.draw_texture_rect(tex,r,false,tint)
  return
 var down=Vector2(0,tilt)
 var corners=PackedVector2Array([r.position-down,Vector2(r.end.x,r.position.y)+down,r.end,Vector2(r.position.x,r.end.y)])
 node.draw_polygon(corners,PackedColorArray([tint]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),tex)

func tracks97(node,points,center,bottom,factor):
 var zone=area82()
 var snow=zone in [3,13]
 var wet=motion.wet()
 var power=clampf(speed_fx,0.0,1.35)
 var color=Color("d4f4ff") if snow else (Color("a2c8ea") if wet else Color("dba277"))
 if snow or wet:
  var x=center+points[0][0]*factor
  var width=minf(x,390)
  node.draw_line(Vector2(x-width,bottom),Vector2(x,bottom),Color("201d32",0.32*power),4)
  for k in 25:
   var offset=fposmod(shift+16*k,400)
   node.draw_line(Vector2(x-offset,bottom-1),Vector2(x-offset-7,bottom+1),Color(color,0.38*(1-offset/400)*power),2)
 if reduced or power<0.08:return
 for i in points.size():
  var x=center+points[i][0]*factor
  if i>0 and not wet and not snow:continue
  for j in (9 if i==0 else 5):
   var a=fposmod(shift*0.008+j*0.317+i*0.41,1.0)
   var vx=(46+36*sin(j*13.0))*power
   var vy=(9+6*cos(j*7.0))*(1.45 if wet else 0.85)*power
   var y=bottom-1-vy*(4*a*(1-a) if wet or snow else a)
   var start=Vector2(x-vx*a-3,y)
   var alpha=(1-a)*minf(power,1.0)
   if wet:node.draw_line(start,start+Vector2(3,2-4*a),Color(color,0.74*alpha),1.4)
   elif snow:node.draw_rect(Rect2(start,Vector2(2,2)),Color(color,0.8*alpha))
   else:node.draw_circle(start,1.6+a*4.5,Color(color,0.31*alpha))

func wheel_points():
 var st=stage()
 return bike_wheels[s.k*3+st] if st<3 else (wheels[s.k*3+st-3] if st<6 else LATE_WHEELS[s.k*4+st-6])

func draw_vehicle(node,r,live):
 var st=stage()
 var bottom=r.end.y
 var center=r.get_center().x
 var idx=s.k*10+st
 var arm_phase=sin(PI*grab/0.6) if live and s.event!="箱" else 0.0
 if live and book.auto_arm() and east.salvage.flying>t:arm_phase=sin(PI*clampf((east.salvage.flying-t)/0.51,0.0,1.0))
 var points=wheel_points()
 var factor=r.size.x/car_width()
 if live:motion.under(r,idx)
 shadow(node,Vector2(center,bottom-2),r.size.x*0.48,5.0)
 if live:
  for wheel in points:
   var contact=Vector2(round(center+wheel[0]*factor),bottom)
   shadow(node,contact,wheel[1]*factor*0.80,3.0*factor)
   shadow(node,contact-Vector2(0,1),wheel[1]*factor*0.54,2.0*factor)
 if live:tracks97(node,points,center,bottom,factor)
 if live and st>=6 and speed_fx>0.15 and not reduced:
  var tint=[Color("ff681d"),Color("ffcb74"),Color("49d9ff")][s.k]
  var size=clampf(speed_fx,0.0,1.6)
  var rear=r.position.x
  var source_y=bottom-(33 if s.k==2 else 43)
  var pulse=0.65+0.2*sin(t*15.0)
  if s.k!=1:
   dash.light(center,bottom+2,r.size.x*0.87,16,tint,pulse*0.4)
   if s.eq[4] or s.lv==10:
    for i in 6:
     var p=fposmod(t*(1.6+i%3*0.4)+i*0.23,1)
     var at=Vector2(rear-11-p*99*size,source_y+sin(13*i+t*3)*(4+p*11))
     node.draw_line(at,at-Vector2(5+size*12,0),Color(tint,0.74*(1-p)),1.7)
  else:dash.light(center,bottom-73,127,59,tint,0.09)
 var tilt=pitch97 if live and not reduced else 0.0
 var paint95=vehicle95(s.k,st,rider95.pose97(self,tilt) if live else 0)
 shell97(node,paint95,r,tilt)
 if live and not reduced and motion.wet():
  var seat=rider95.SEATS[s.k*10+st]
  if seat[1]!="":
   var b=seat[0]
   var scale97=r.size/paint95.get_size()
   var pivot=r.position+Vector2(b[2]+3,b[3])*scale97
   var blade=Vector2.UP.rotated(0.55+0.65*sin(t*5))*scale97.y*(b[3]-b[1])*0.88
   node.draw_line(pivot,pivot+blade,Color("181522"),1.8)
   node.draw_line(pivot+blade*0.58,pivot+blade,Color("c9e3ed"),0.8)
 if live:motion.wheels(node,paint95,r,points,idx)
 for i in 6:
  rig.grades[i]=clampi(s.lv-3,0,6) if demo else (worn(i).get("grade",0) if s.eq[i] else 0)
 if not demo:
  armor_shop.paint(node,r,live)
  home.paint(node,r,live)
 for i in 6:rig.variants[i]=model(i)
 rig.pitch97=tilt
 var mounts=rig.paint(node,r,s.k,st,s.eq,s.lv>=3 if demo else book.arm(),aim+shake if live and aim!=Vector2.ZERO else Vector2.ZERO,recoil if live else Vector2.ZERO,arm_phase,t,live and book.battle.active())
 if live:
  motion.lamps(r,idx)
  sockets=[mounts[0]-shake,mounts[1]-shake]
  if hit>0.125 or swap>0.42:
   shell97(node,paint95,r,tilt,Color(2.8,2.2,1.8,0.68 if not reduced else 0.13))
func draw_monster():
 if not combat() and dying<=0:return
 var pos=foe_pos() if combat() else death_at
 var kind=(1 if s.event=="野猪" else 0) if combat() else victim
 var state="run"
 var phase=fposmod(t*2.55,1)
 if dying>0:
  state="dead"
  phase=clamp(1-dying/0.55,0,1)
  pos=death_at+Vector2((65 if kind else -105)*phase,-41*sin(phase*PI))
 elif s.attack<=0.46:
  state="strike"
  phase=1-s.attack/0.46
 elif s.attack<=1.05:
  state="windup"
  phase=clampf((1.05-s.attack)/0.59,0,1)
 elif last_hurt>0:
  state="hurt"
  phase=1-last_hurt/0.185
 elif motion.returning():
  state="hurt"
  phase=clampf((s.age-motion.return_at)/0.41,0,1)
 var king=(state=="dead" and east.dead_boss>=0) or (state!="dead" and east.boss())
 var lift=clampf((381-pos.y)/100,0,1)
 var spread=(116 if king else 56)*(1.0-lift*0.38)
 dash.light(pos.x+shake.x,380+shake.y,spread*2.6,26,Color("080818"),0.84-lift*0.45)
 shadow(self,Vector2(pos.x,381)+shake,spread,5-lift*1.5)
 if combat():motion.target_mark(pos+shake,state,phase,king,kind==1)
 if king:east.view.enemy(pos+shake,state,phase)
 else:beast.paint(self,kind,pos+shake,state,phase,clamp(beast_flash/0.1,0,1)*(0.13 if reduced else 0.53))
 if combat() and not east.live():
  var x=clampf(pos.x,64,1136)
  var y=maxf(164.0,pos.y-116)
  var incoming="冲撞！" if kind else "扑击！"
  var nameplate="野猪" if kind else "雾犬"
  dash.light(x,y-10,184,66,Color("0b0a16"),0.95)
  label82(x,y-7,incoming if state=="windup" else nameplate,14,BRASS if state=="windup" else IVORY,0.5)
  meter(x-41,y,82,s.enemy/s.top_hp,Color("ff7560"))

func _draw():
 road_hits.clear()
 if book.film.active():
  book.film.draw()
  return
 if book.delivery.active():
  book.delivery.view.draw()
  return
 if s.is_empty() or s.dead:
  if not s.is_empty() and s.dead and post_run:show_end()
  else:paint_start()
  return
 motion.scene_sync()
 draw_set_transform(shake)
 draw_scene()
 if not demo and s.has("east98"):east.salvage.paint()
 draw_set_transform(Vector2.ZERO)
 var r=vehicle_rect()
 motion.character()
 book.decoy.roadside()
 motion.approaching_case(r)
 if book.battle.active():
  book.battle.view.behind()
  aim=book.battle.view.center(book.battle.focus())
 else:aim=impact_point() if combat() else Vector2.ZERO
 draw_vehicle(self,Rect2(r.position+shake,r.size),true)
 if book.battle.active() or book.battle.ghosts.size() or not book.battle.siege.bullets.is_empty():book.battle.view.actors()
 if not book.battle.active():
  motion.old_wave()
  draw_monster()
  motion.discharge()
 east.salvage.trail()
 if not demo and s.event not in ["战报","改装","岔路","回执"]:road_hits.append([r.grow(16),go90.bind(0)])
 if s.event=="箱" or (grab>0 and not choice()):
  var opening=s.event!="箱"
  var rare=opened_rare if opening else s.gold
  var c=min(674,r.end.x+94)
  var phase=clampf(1-grab/0.6,0,1) if opening else 0.0
  var a=smoothstep(0.52,1.0,phase)
  var glow=Color("8cddff") if rare else BRASS
  shadow(self,Vector2(c,373),42*(1-a),5)
  dash.light(c,340,137,126,glow,(0.42+0.37*sin(phase*PI))*(1-a))
  for j in (12 if opening and not reduced else 6):
   var p=phase if opening else fposmod(j*0.383+(0 if reduced else t*0.55),1.0)
   var lift=91*sin(p*2.6)*(0.62+0.38*sin(3.7*j)) if opening else 65*p
   dash.star(c+(46+21*phase)*cos(j*2.9),345-lift,4.0*(1-a),Color(glow,1.0-p))
  var sz=clampf(1.82*(c-r.end.x-3),36.0,76.0)*(1-a)
  var ratio=0.665 if opening else 0.473
  var top=374-sz*ratio-a*60
  if a>=0.98:sz=0
  if sz>=1:stamp83(self,boxes[(2 if rare else 0)+int(opening)],c-sz*0.5-a*59,top,sz,sz*ratio)
  if not opening:road_hits.append([Rect2(c-43,291,86,103),east.manual_take])
 if not east.live() and not book.battle.arena() and s.event not in ["战报","回执"]:motion.verge(area82(),shift,true)
 motion.damage_text()
 if swap>0 and not reduced:
  for j in 16:
   var u=1-swap/0.6
   var p=r.get_center()+Vector2.RIGHT.rotated(j*PI/8)*(80+u*120)
   box(self,p.x,p.y,6,3,Color(1,0.76,0.32,1-u))
 if not demo:
  if book.battle.active():book.battle.view.paint_ui()
  elif combat():
   if book.guide_counter():book.view.first_parry()
   else:east.view.battle()
  else:book.view.objective()
  if choice() or s.event=="箱":encounter_panel()
  loot_fx()
  book.decoy.result_tag()
func pause_run():
 if book.delivery.waiting():return
 if paused and safety_note!="" and pilot() and s.policy.protect:
  if (s.hp<=hpmax()*0.22 and (s.journey.kits==0 or not s.policy.repair)) or (s.inv[11]<=0 and s.event=="" and s.journey.refuel<=0) or (s.gap<0.5 and s.event=="学校"):
   say("先处理险情，或在自动驾驶中关闭危急停车")
   safety_note="请处理险情，或在自动驾驶中关闭危急停车"
   return
 paused=not paused
 if not paused:safety_note=""
 save_game()
func mini_link94(x,w,title,fn,accent=false):
 var r=Rect2(x,0,w,48)
 label82(x+w/2.0,31,title,19,BRASS if accent else IVORY,0.5,false)
 if accent:box(chrome,x+18,40,w-36,2,BRASS)
 chrome_hits.push_front([r,fn])

func mini_header94():
 label82(22,32,"%.2f km"%s.d,21,IVORY)
 for i in 2:
  var x=194+220*i
  var ratio=clampf(s.inv[11]/12.0 if i else float(s.hp)/hpmax(),0,1)
  var col=FIRE if ratio<=0.24 else (BRASS if i else JADE)
  label82(x,31,("电量" if electric() else "油量") if i else "耐久",18,IVORY,0,false)
  box(chrome,x+54,20,126,7,IRON)
  box(chrome,x+54,20,round(126*ratio),7,col)
  if not i and s.journey.guard>0:box(chrome,x+54,31,126*clampf(s.journey.guard/trip.max_guard(),0,1),3,Color("88d9ff"))
 label82(646,31,"雾距 %.2f km"%s.gap,20,FIRE if s.gap<=1 else IVORY)
 mini_link94(849,88,"自动" if pilot() else "手动",go90.bind(4))
 mini_link94(937,84,"频道",go90.bind(6),radio.unread()>0)
 mini_link94(1021,84,"继续" if paused else "暂停",pause_run,paused)
 mini_link94(1105,92,"大窗",mode)

func mini_quiet94():
 return not paused and moving() and s.event=="" and s.gap>1 and safety_note=="" and show_time<=0 and not radio.pending() and not trip.warning() and s.journey.boost<=0 and s.hint_left<=0 and not variant(5,2)

func hud():
 box(chrome,0,0,1200,49,COAL)
 if mini and not demo:
  mini_header94()
  if mini_quiet94():return
 else:
  dash.mist(Rect2(0,0,1200,48),Color("54363c59"),Color("170e2000"))
  box(chrome,0,48,1200,1,Color("8a5d40"))
 box(chrome,0,413,1200,37,COAL)
 box(chrome,0,413,1200,1,IRON)
 if demo:
  label82(18,31,"试车场",18,BRASS)
  label82(110,31,"Lv.%d   %s"%[s.lv,NAMES[demo_id]],16)
  road_btn(334,7,92,35,"上一辆",cycle_demo.bind(-1),"left")
  road_btn(434,7,92,35,"下一辆",cycle_demo.bind(1),"right")
  road_btn(535,7,190,35,["换装  ·  尾弩＋护板","换装  ·  机枪＋涡轮","换装  ·  双武器","换装  ·  空车"][demo_load],change_demo_load,"swap")
  road_btn(734,7,148,35,"换敌  ·  "+("雾犬" if demo_kind==0 else "野猪"),change_demo_enemy,"target")
  road_btn(891,7,149,35,SCENES[demo_region]+"  R",cycle_land,"map")
  road_btn(1050,7,134,35,"退出试车场",close_preview,"",true)
  label82(20,438,"试装模式    /    不消耗背包物资，不计里程",15,ASH)
  meter(954,431,216,s.hp/hpmax(),HP)
  return
 if not mini:
  cockpit.header()
 if book.battle.active():
  book.battle.view.bottom()
  return
 var status=""
 var mark="wheel"
 var col=ASH
 if choice() or s.event=="箱":
  status=("拾取需停 %d 秒    ·    黑雾仍在靠近"%trip.pick_seconds() if trip.pick_seconds()>0 else "即时拾取    ·    黑雾仍在靠近") if s.event=="箱" else "停车中"
  mark="chest" if s.event=="箱" else "map"
  col=BRASS
  if s.event=="回执":
   status="关口已通车" if book.data().receipt.first else ("战利品已入库" if book.data().receipt.won else "整备后可重试")
   col=JADE if book.data().receipt.won else FIRE
  if s.event=="战报":
   status=east.PLACES[int(s.east98.report.id)]+"    ·    据点已清理"
   col=JADE
 elif safety_note!="":
  status="保护停车   /   "+safety_note
  mark="shield"
  col=FIRE
 elif combat():
  mark="target"
  col=BRASS
  status="弩箭 %d    子弹 %s"%[s.inv[12],"∞" if unique_effect(1) else str(s.inv[6])]
  if not s.eq[0] and not s.eq[1]:status=s.event+"   /   未装武器"
  elif not (s.eq[0] and s.inv[12]>0) and not (s.eq[1] and (s.inv[6]>0 or unique_effect(1))):
   status=s.event+"   /   弹药耗尽，前往制造台补充"
   col=FIRE
  elif s.event=="野猪" and not s.eq[1]:status="野猪冲撞   /   尾弩无法向前射击"
  if s.event=="学校":
   if not east.live():label82(465,438,"剩余 %d 秒"%ceili(s.left),15,FIRE if s.left<10 else IVORY,1)
   road_btn(485,417,98,29,"撤离",leave98,"left",false,true,14)
 elif s.journey.wait>0 or s.journey.refuel>0:
  status=(("现场维修  %d 秒" if s.radio90.result=="help" and s.clock-s.radio90.resolved_at<5 else "停车拾取  %d 秒")%ceili(s.journey.wait)) if s.journey.wait>0 else "补能中  %d 秒"%ceili(s.journey.refuel)
  col=BRASS
 elif radio.pending():
  status="赴约  ·  距一路向北 %.2f km    余 %d 秒"%[maxf(0,s.radio90.place-s.d),maxi(0,ceili(s.radio90.at-s.clock))]
  col=BRASS
  mark="radio"
 elif s.journey.boost>0:
  status="矢量喷口   /   闪避加速"
  col=JADE
 elif trip.warning():
  status="驾驶员需要照料    ·    按 J 查看车况"
  col=FIRE
 elif show_time>0:
  status=toast
  mark="bag"
  col=BRASS
 else:
  status=NAMES[10*s.k+stage()]+"    /    "+("暂停" if paused else ("停车" if not moving() else "巡航 %.0f km/h"%(60*velocity())))
 if mini and s.gap<=1 and s.event=="" and moving() and not paused and show_time<=0 and not radio.pending() and not trip.warning():
  status="黑雾正在伤害驾驶员" if s.gap<=0 else "黑雾逼近"
  col=FIRE
 if not mini and s.event=="" and font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<450:
  var manual=Rect2(536,414,129,35)
  var hot_help=manual.has_point(cockpit.cursor())
  cockpit.icon(chrome,"compass",Vector2(558,432),22)
  label82(578,437,"指南",13,BRASS if hot_help else ASH)
  cockpit.keycap(chrome,Vector2(636,432),"F1",hot_help,34)
  chrome_hits.append([manual,book.coach.open_manual])
 dash.icon(mark,27,432,18,col)
 label82(46,438,status,17 if mini and status.length()<=23 else 15,col,0,false)
 if s.inv[11]<=0 and s.event=="" and s.journey.refuel<=0:
  road_btn(885,417,292,29,"求援补能　耐久 −10",trade.bind(3),"fuel",true)
 else:
  var words=("自动驾驶    ·    " if pilot() else "")+(east.PLACES[s.east98.active] if east.live() else SCENES[area82()])+"    /    雾速 %.2f"%fog_speed()
  if s.event=="回执":words="里程和黑雾暂停"
  elif s.event=="战报":words="补给已入库    ·    黑雾暂停"
  elif s.event=="入口":words=book.name_at(1)+"    /    雾速 %.2f"%fog_speed()
  elif east.live():words=("自动驾驶    ·    " if pilot() else "")+"雾速 %.2f km/min"%fog_speed()
  elif s.hint_left>0 or variant(5,2):words="前方    ·    "+str(s.route.queue[0])+"  →  "+str(s.route.queue[1])
  if mini and not (s.hint_left>0 or variant(5,2)):
   if combat() and not s.eq[0] and not s.eq[1]:road_btn(983,416,194,31,"查看背包  B",go90.bind(0),"",false,true,17)
   elif s.gap<=1:label82(1177,438,"黑雾已追上" if s.gap<=0 else "雾距不足 1 km",17,FIRE,1)
  else:label82(1177,438,words,15,JADE if pilot() else ASH,1,false)
func leave98():
 if s.event=="学校":
  depart()
  save_game()

func depart():
 if not demo and s.has("east98"):east.abort()
 s.event=""
 show_time=0
 last_hurt=0


func trade(i):
 if variant(5,2) and i!=3:s.inv[12]+=6
 match i:
  0:
   s.inv[9]-=1
   s.friend=min(100,s.friend+20)
   s.inv[10]+=1
  1:
   s.inv[7]-=3
   award(1)
   s.inv[6]+=36
  2:
   s.inv[7]-=2
   s.inv[11]=min(12,s.inv[11]+4)
  3:
   if s.inv[11]>0 or s.event!="":return
   s.inv[11]=4
   s.hp-=10
 s.event=""
 if i==3:save_game()
func unlocked(i):return [true,true,s.crew==1,s.core,s.plan,s.gun,s.friend>=20,true][i]
func can_make():
 if not unlocked(recipe) or board!=RECIPES[recipe][1]:return false
 for i in [6,7,8]:
  if board.count(str(i))>s.inv[i]:return false
 return true
func craft():
 if not can_make():return
 for i in [6,7,8]:s.inv[i]-=board.count(str(i))
 selected=RECIPES[recipe][0]
 if selected<6:
  var made=award(selected)
  current_uid=s.serial
  banner("制成 "+made)
 else:s.inv[selected]+=12
 board="........."
 save_game()
func upgrade():
 if not east.ready_upgrade():return
 east.previous_level=s.lv
 east.reveal_until=menu_clock+3.1
 var old=hpmax()
 var branch=east.AT.find(s.lv+1)
 if branch>=0 and s.has("east98") and s.east98.tunes[branch]==-1:
  s.east98.tunes[branch]=[0,1,1][s.k]
 s.inv[7]-=COST[s.lv-1]
 s.inv[8]-=book.CORE_COST[s.lv-1]
 s.lv+=1
 s.hp+=hpmax()-old
 armor_shop.ensure()
 swap=0.6
 fx.sound("upgrade")
 say("改装完成　·　"+NAMES[s.k*10+stage()])
 save_game()
func repair():
 if s.journey.kits and s.hp<hpmax():
  s.hp=min(hpmax(),s.hp+30*(1+bonus("维修")))
  s.journey.kits-=1
  save_game()

func choose(i):
 selected=i
 current_uid=0
 compare=false
 confirm_uid=0
func page(i):
 book.caliper.clear()
 book.spoils.cancel()
 profiles.screen=-1
 armor_shop.try_on=false
 policy_open94=false
 if i==7:home.enter(-1)
 focus82=-1
 if tab!=i:switched_at=menu_clock
 compare=false
 tab=i
 book.page(i)
 if i==8:trip.panel=0
 if i==12:east.select(east.gate())
 if i==3:focus_car=stage() if garage==s.k else 0
 if i==2:
  active_slot=-1
  stat_mode=0


func item_icon(i,grade=0):
 var ix=i+6*grade if i<6 else [44,45,46,48,49,42 if electric() else 47,43][i-6]
 return icons[ix]
func item_art(i,x,y,w,h,grade=0):
 stamp83(ui,item_icon(i,grade),x,y,w,h)
func item_name(i):
 if electric() and i==11:return "电池"
 if electric() and i==3:return "节能器"
 return ITEMS[i]
func info(i):
 if i==11 and electric():return "服务站可充电，升级时保留百分比"
 if i==3 and electric():return "耗电量降低 30%"
 if i==0:return "后向射击　·　%.1f 伤害 / %.2f 秒"%[dmg(0),cooldown(0)]
 if i==1:return "双向射击　·　%.1f 伤害 / %.2f 秒"%[dmg(1),cooldown(1)]
 return DESC[i]
func classify(i):
 if i<6:return 1
 return 2 if i in [6,12,7,8] else 3
func bag_filter(i):
 cell_signature=[]
 choose(-1)
 category=i
 bag_page=0
 if i in [0,1] and not s.gear.is_empty():
  pick_item(ordered_gear()[0].id)
  return
 for j in [0,1,2,3,4,5,7,8,12,6,9,10,11]:
  if (i==0 or classify(j)==i) and s.inv[j]>0:
   selected=j
   if j<6:pick_item(first_of(j))
   return
 selected=-1
func stack_change(p):
 bag_page=clampi(p,0,max(0,ceili(visible_cells.size()/30.0)-1))
 if visible_cells.size()>bag_page*30:
  var cell=visible_cells[bag_page*30]
  if cell[0]<6:pick_item(cell[1].id)
  else:choose(cell[0])
var visible_cells=[]

func stack_qty(i,n):
 if i==11:return "%d%%"%round(n/12.0*100) if electric() else "%.1f L"%n
 return str(n)
func orbit(cx,cy,c,scale=1.0):
 var p=Vector2(cx,cy)
 skin.light(cx,cy,280*scale,186*scale,c,0.23)
 skin.light(cx,cy,168*scale,135*scale,c,0.23)
 var spin=0.0 if reduced else menu_clock*0.12
 for j in 3:
  ui.draw_arc(p,(61+j*8)*scale,0,TAU,80,Color(c,0.43 if j==1 else 0.16),1.0,true)
 for j in 4:
  var a=PI*j/2+spin
  ui.draw_arc(p,77*scale,a+0.34,a+1.22,21,Color(c,0.52),1.65,true)
  var tip=p+Vector2.RIGHT.rotated(a)*69*scale
  skin.star(tip.x,tip.y,5,Color(c,0.9))
 for j in 16:
  var a=j*2.4+spin
  var pt=p+Vector2(cos(a)*(82+j%5*13),sin(a)*(55+j%4*6))*scale
  skin.gem(pt.x,pt.y,(1.0+fmod(j*0.56,1.4))*scale,Color(c,0.24+0.44*abs(sin(a*3.0))))
func seal(x,y,w,label,c):
 skin.pad(Rect2(x,y,w,23),Color(c,0.12),Color(c,0.34),5)
 ui_type(x+w/2,y+16,label,13,c,true,0.5)
func exhibit(i,x,y,c,sz,grade=0,gear={}):
 orbit(x,y,c,sz/134.0)
 var bob=0 if reduced else 1.8*sin(menu_clock*2.4)
 shadow(ui,Vector2(x,y+sz*0.48),sz*0.35,5)
 if gear.is_empty():item_art(i,x-sz/2,y-sz/2+bob,sz,sz,grade)
 else:book.spoils.icon(ui,gear,x-sz/2,y-sz/2+bob,sz)
func detail81(g,x,other,readonly=false):
 var c=Color(Loot.COLORS[g.grade])
 var m=x+173
 var id=g.id
 var mounted=id in s.slots
 var pal=Loot.GRADES[g.grade]
 var r=Rect2(x,76,346,510)
 skin.frame(r)
 view82.plinth(ui,Rect2(x+3,79,340,205),true)
 skin.mist(Rect2(x+3,79,340,80),Color("100918da"),Color("130c1700"))
 skin.mist(Rect2(x+3,212,340,75),Color("21182000"),Color("1a1720"))
 skin.mist(Rect2(x+3,79,340,196),Color(c,0.085),Color(c,0))
 skin.light(m,77,290,9,c,0.64)
 box(ui,x+92,76,162,1,c)
 skin.gem(m,77,4,c)
 seal(x+16,91,52,pal,c)
 numeral(x+81,108,"LV.%02d"%g.level,15,ASH)
 ui_type(x+329,108,("当前装配" if mounted else ("候选装备" if compare else group_name(g.kind))),14,JADE if mounted else ASH,true,1)
 exhibit(g.kind,m,172,c,116,g.grade,g)
 if not readonly and g.grade>=2 and not g.mods.is_empty():
  var available=book.caliper.available()
  var lock_note="交战中暂时无法精调" if combat() else "清理旧小学后可精调稀有及以上装备"
  slab(Rect2(x+241,205,88,37),book.caliper.open.bind(id),"精调",false,available and not combat(),"bench",14,"提升已有属性，或从备件移植一个副词条" if available and not combat() else lock_note)
 ui_type(m,265,Loot.name_of(g),22,c,true,0.5)
 ui_type(m,289,Loot.trait_text(g),14,ASH,false,0.5)
 box(ui,x+20,302,306,1,IRON)
 var props=Loot.summary(g)
 var prev=Loot.summary(other)
 var keys=[]
 for key in Loot.AFFIX:
  if props.has(key) or prev.has(key):keys.append(key)
 var step=min(22,119.0/max(1,keys.size()-1))
 var top=324
 var metrics=["target","speed","bolt","shield","fuel","wheel","repair","parts","vib"]
 var plain=not compare and keys.size()==1 and props.get(keys[0],0)==0 and prev.get(keys[0],0)==0
 if plain:
  skin.icon("parts",x+30,323,16,BRASS)
  ui_type(x+48,329,"额外加成",14,ASH)
  ui_type(x+320,329,"暂无",14,ASH,false,1)
  skin.icon("swap",x+30,354,16,BRASS)
  ui_type(x+48,360,"装备位置",14,ASH)
  ui_type(x+320,360,("替换"+item_name(other.kind)) if not other.is_empty() else ("已装备" if mounted else "空闲槽位"),14,IVORY,true,1)
 for j in (0 if plain else keys.size()):
  var key=keys[j]
  var y=round(top+j*step)
  skin.icon(metrics[Loot.AFFIX.find(key)],x+30,y-5,15,c)
  ui_type(x+48,y,key,14,ASH)
  var delta=props.get(key,0)-prev.get(key,0)
  var show_diff=not other.is_empty() and not readonly
  var offset=234 if show_diff else 320
  if props.get(key,0)>0:numeral(x+offset,y,"+%d%%"%props[key],16,IVORY,1)
  else:ui_type(x+offset,y,"—",14,SLATE,false,1)
  if show_diff and delta!=0:numeral(x+320,y,"%+d%%"%delta,16,JADE if delta>0 else FIRE,1)
 if keys.size()<=3 and not compare:
  skin.pad(Rect2(x+18,384,310,59),Color("100e16be"),Color("40333a"))
  ui_type(x+31,407,"强化预览" if g.plus<15 else "强化已满",13,BRASS,true)
  if g.plus<15:
   var up=g.duplicate()
   up.plus+=1
   var main=["伤害","伤害","减伤","节能","车速","战利零件"][g.kind]
   ui_type(x+313,407,"%s  +%d%%  →  +%d%%"%[main,props[main],Loot.summary(up)[main]],14,IVORY,true,1)
  for j in 15:skin.pad(Rect2(x+31+j*19,422,16,5),BRASS if j<g.plus else (Color("926139") if j==g.plus else IRON),Color.TRANSPARENT,1)
 if g.grade==6:ui_type(m,467,"专属   ·   "+Loot.PERKS[g.kind],14,BRASS,true,0.5)
 elif g.kind<2:
  var ammo=("弩箭  × %d"%s.inv[12]) if g.kind==0 else ("子弹  × %d"%s.inv[6])
  ui_type(m,467,ammo,13,ASH,false,0.5)
 if readonly:
  box(ui,x+22,481,302,1,IRON)
  var rows=prospective82(g,other)
  for j in rows.size():
   var row=rows[j]
   var y=507+j*25
   var first=row[3]%row[1]
   var last=row[3]%row[2]
   ui_type(x+22,y,row[0],14,ASH)
   ui_type(x+186,y,first,14,IVORY,true,1)
   skin.icon("right",x+207,y-6,15,BRASS)
   ui_type(x+320,y,last,14,IVORY if first==last else JADE if row[2]>row[1] else FIRE,true,1)
  if hot(Rect2(x+16,484,312,87)):hover_tip="车速单位为 km/min。秒伤只计该武器的持续射击，不含暴击与特殊触发。"
  return
 var label="卸下" if mounted else ("替换"+item_name(other.kind) if not other.is_empty() else "装配")
 slab(Rect2(x+16,482,144,39),wear.bind(id),label,true,true,"swap" if not other.is_empty() else "check")
 slab(Rect2(x+168,482,162,39),improve.bind(id),"强化　%d 零件"%Loot.cost(g) if g.plus<15 else "强化已满",false,g.plus<15 and s.inv[7]>=Loot.cost(g),"up",14,"强化上限 +15，强化必定成功")
 var ask=confirm_uid==id and confirm_until>Time.get_ticks_msec()
 slab(Rect2(x+16,532,92,37),lock_gear.bind(id),"解锁" if g.locked else "锁定",false,true,"unlock" if g.locked else "lock",14)
 slab(Rect2(x+116,532,86,37),flip_compare,"返回" if compare else "对比",false,not other.is_empty(),"swap",14)
 var salvage="已锁定" if g.locked else ("先卸下" if mounted else ("确认分解" if ask else "分解 +%d"%Loot.yield_parts(g)))
 slab(Rect2(x+210,532,120,37),dismantle.bind(id),salvage,ask,not mounted and not g.locked,"scrap",14,"分解返还零件，需二次确认")
func supply81(i,x):
 var m=x+173
 skin.frame(Rect2(x,76,346,510))
 if i<0:
  orbit(m,239,BRASS,1.15)
  image(ui,4,m-68,174,136,130)
  ui_type(m,365,"这里暂时没有物品",19,IVORY,true,0.5)
  ui_type(m,397,"沿途开箱或在制造台打造装备" if category==1 else "沿途开箱或前往服务站获取补给",14,ASH,false,0.5)
  if category==1:slab(Rect2(x+65,453,216,42),page.bind(1),"前往制造台",true,true,"forge")
  return
 var c=RARE[i]
 view82.plinth(ui,Rect2(x+3,79,340,269),false)
 skin.mist(Rect2(x+3,269,340,86),Color("21182000"),Color("1a1720"))
 skin.mist(Rect2(x+3,79,340,144),Color("170e179b"),Color("170e1700"))
 seal(x+18,92,82,["","","制造物资","旅途补给"][classify(i)],c)
 exhibit(i,m,213,c,158)
 ui_type(m,334,item_name(i),24,IVORY,true,0.5)
 ui_type(m,363,info(i),15,ASH,false,0.5)
 skin.pad(Rect2(x+22,387,302,99),COAL,IRON)
 ui_type(x+39,418,"当前持有",14,ASH)
 ui_type(x+306,418,stack_qty(i,s.inv[i]),17,c,true,1)
 box(ui,x+39,434,267,1,IRON)
 ui_type(x+39,465,"获取途径",14,ASH)
 ui_type(x+306,465,["补给箱、军火商、制造台","追兵、服务站、补给箱","补给箱、据点、服务站","补给箱、车载农场","补给箱、车友交易","服务站、军火商","补给箱、服务站、制造台"][i-6],13,IVORY,false,1)
 var r=Rect2(x+23,517,300,43)
 if i==10:slab(r,trip.heal,"治疗驾驶员",true,trip.can_heal(),"heart")
 elif i==9:slab(r,trip.eat,"进食  ·  饱食 +30",true,s.inv[9]>0 and s.journey.food<95,"heart")
 elif i==11:slab(r,page.bind(8),"查看储备能源",true,true,"fuel")
 elif i in [6,7,8,12]:slab(r,page.bind(1),"前往制造台",true,true,"forge")
 else:ui_type(m,546,"行驶时自动消耗" if i==11 else "遇见阿遥后可赠送食物",14,BRASS,false,0.5)
func slot81(r,i,g,n):
 var x=r.position.x
 var y=r.position.y
 if i<0:
  skin.pad(r,Color("141419"),Color("29282f"),3)
  return
 var gear=i<6
 var chosen=(selected==i and (not gear or current_uid==g.id))
 var c=Color(Loot.COLORS[g.grade]) if gear else RARE[i]
 skin.pad(r,COAL.lerp(c,0.10 if gear else 0.045),BRASS if chosen else (ASH if hot(r) else IRON),3)
 if gear:
  box(ui,x+25,y+2,30,2,c)
  if g.grade>=3:skin.gem(x+40,y+4,4,c)
 if chosen:
  skin.edge(r.grow(2),BRASS)
  skin.light(x+40,y+37,80,64,c,0.18)
 var side=54 if gear else 55
 if hot(r) and not reduced:side+=2
 if gear:book.spoils.icon(ui,g,x+40-side/2.0,y+29-side/2.0,side)
 else:item_art(i,x+40-side/2.0,y+34-side/2.0,side,side)
 if gear:
  if Loot.model(g)>0:
   skin.pad(Rect2(x+3,y+28,18,16),COAL,Color(c,0.5),3)
   numeral(x+12,y+40,["","II","III"][Loot.model(g)],11,c,0.5)
  skin.mist(Rect2(x+2,y+42,76,28),Color("09081200"),Color("090812ed"))
  ui_type(x+40,y+66,Loot.GRADES[g.grade]+(" +%d"%g.plus if g.plus>0 else ""),12,c,true,0.5)
  if g.id in s.slots:
   skin.pad(Rect2(x+2,y+2,20,17),JADE,COAL,4)
   skin.icon("check",x+12,y+10,15,COAL)
  if g.locked:
   skin.pad(Rect2(x+58,y+2,20,19),Color("130f18cd"),Color.TRANSPARENT,4)
   skin.icon("lock",x+68,y+11,14,BRASS)
  bind_hit(r,pick_item.bind(g.id),Loot.name_of(g)+("  ·  已装配" if g.id in s.slots else "  ·  "+group_name(i)) if not chosen else "")
 else:
  var count=stack_qty(i,n)
  var w=12+count.length()*8
  skin.pad(Rect2(x+78-w,y+49,w,20),Color("0d0c16ee"),Color.TRANSPARENT,4)
  numeral(x+72,y+65,count,15,IVORY,1)
  bind_hit(r,choose.bind(i),item_name(i)+"   × "+stack_qty(i,reserve(i)) if not chosen else "")
func draw_bag():
 if book.caliper.active():
  book.caliper.draw()
  return
 if selected in range(6) and gear_idx.get(current_uid,{}).get("kind",-1)!=selected:pick_item(first_of(selected))
 var g=gear_idx.get(current_uid,{}) if selected in range(6) else {}
 var other=compare_gear(g) if not g.is_empty() else {}
 if compare and not other.is_empty():
  detail81(other,72,g,true)
  detail81(g,542,other)
  skin.light(480,325,126,220,BRASS,0.23)
  skin.gem(480,325,35,BRASS)
  skin.gem(480,325,33,COAL)
  skin.icon("swap",480,325,25,BRASS)
  slab(Rect2(429,377,102,34),flip_compare,"返回背包",false,true,"",14)
  return
 compare=false
 var signature=[s.serial,s.gear.size(),gear_sort,category,s.inv[6],s.inv[7],s.inv[8],s.inv[9],s.inv[10],ceil(s.inv[11]*10),s.inv[12]]
 if signature!=cell_signature:
  cell_signature=signature
  visible_cells=make_cells82()
  var found=false
  for ix in visible_cells.size():
   var cell=visible_cells[ix]
   if cell[0]==selected and (selected>=6 or cell[1].id==current_uid):
    bag_page=ix/30
    found=true
    break
  if not found:
   if visible_cells.is_empty():choose(-1)
   else:stack_change(0)
   g=gear_idx.get(current_uid,{}) if selected in range(6) else {}
   other=compare_gear(g) if not g.is_empty() else {}
 var cells=visible_cells
 var pages=max(1,ceili(cells.size()/30.0))
 bag_page=clampi(bag_page,0,pages-1)
 draw_grid82(cells,pages,g,other)
var cell_signature=[]
func make_cells82():
 var cells=[]
 if category in [0,1]:
  for item in ordered_gear():cells.append([item.kind,item,0])
 for i in [12,6,7,8,9,10,11]:
  if category!=0 and classify(i)!=category:continue
  var n=reserve(i)
  if n>0:cells.append([i,{},n])
 return cells
func draw_grid82(cells,pages,g,other):
 skin.frame(Rect2(18,76,562,510))
 skin.pad(Rect2(28,82,55,54),COAL,Color("836244"),7)
 stamp83(ui,icons[50],31,85,49,48)
 ui_type(90,106,"随车背包",19,IVORY,true)
 ui_type(91,126,"%d 项"%cells.size(),14,ASH)
 skin.pad(Rect2(223,89,338,39),COAL,IRON,8)
 for j in 4:
  var r=Rect2(226+j*83,92,83,33)
  if j==category:skin.pad(r,Color("5a3b2a"),Color("a4794d"))
  elif hot(r):skin.pad(r,Color("382d30"))
  ui_type(r.get_center().x,114,["全部","装备","材料","补给"][j],15,Color("ffda92") if j==category else ASH,true,0.5)
  bind_hit(r,bag_filter.bind(j))
 for j in 30:
  var idx=bag_page*30+j
  var cell=cells[idx] if idx<cells.size() else [-1,{},0]
  slot81(Rect2(36+j%6*89,144+int(j/6)*79,80,72),cell[0],cell[1],s.inv[11] if cell[0]==11 else cell[2])
 box(ui,36,542,526,1,IRON)
 skin.icon("sort",47,563,19,BRASS)
 ui_type(65,569,"排序   ·   "+["品质","类型","等级","最新"][gear_sort],14,BRASS,true)
 bind_hit(Rect2(32,546,130,34),sort_gear)
 for j in 2:
  var x=239 if not j else 353
  var next=bag_page+(1 if j else -1)
  var r=Rect2(x-18,547,36,32)
  var enabled=next>=0 and next<pages
  skin.icon("right" if j else "left",x,563,19,BRASS if enabled else IRON)
  if enabled:bind_hit(r,stack_change.bind(next))
 ui_type(296,569,"%d / %d"%[bag_page+1,pages],14,ASH,true,0.5)
 book.spoils.tidy()
 if g.is_empty():supply81(selected,596)
 else:detail81(g,596,other)

func select_recipe(i):
 recipe=i
 board="........."
func place(i,right=false):
 var ch="." if right or board[i]==str(ingredient) else str(ingredient)
 board=board.substr(0,i)+ch+board.substr(i+1)
func set_mat(i):ingredient=i
func draw_bench():
 box(ui,18,76,225,510,COAL)
 section(36,108,185,"制造图纸")
 for i in RECIPES.size():
  var kind=RECIPES[i][0]
  var y=126+56*i
  var r=Rect2(28,y,205,52)
  var off=not unlocked(i)
  if i==recipe or hot(r):
   skin.pad(r,Color("4f3629") if i==recipe else Color("382c31"),Color("a47750") if i==recipe else IRON)
  elif i>0:box(ui,39,y-2,177,1,Color("3d3138"))
  item_art(kind,38,y+5,42,42)
  ui_type(92,y+32,item_name(kind),16,BRASS if i==recipe else (SLATE if off else IVORY),true)
  if off:skin.icon("lock",211,y+26,16,SLATE)
  elif i==recipe:skin.icon("right",211,y+26,16,BRASS)
  bind_hit(r,select_recipe.bind(i))
 var rec=RECIPES[recipe]
 var result=rec[0]
 var ready=can_make()
 var known=unlocked(recipe)
 box(ui,255,76,687,510,Color("19191fee"))
 skin.icon("forge",290,109,25,BRASS)
 ui_type(315,116,item_name(result),22,IVORY,true)
 ui_type(918,114,("已学会" if known else "解锁条件   ·   "+rec[2]),14,JADE if known else FIRE,true,1)
 box(ui,277,136,643,1,IRON)
 ui_type(421,166,"材料摆放",16,ASH,true,0.5)
 view82.plinth(ui,Rect2(627,145,289,285),false)
 skin.mist(Rect2(627,345,289,85),Color("17171f00"),Color("17171f"))
 box(ui,627,428,289,2,IRON)
 skin.pad(Rect2(298,178,246,246),Color("10161d"),Color("615358"),8)
 var grid_c=Color("8fc4cb24")
 for n in 15:
  var a=308+n*16
  line7(a,187,a,415,grid_c)
  line7(307,a-120,535,a-120,grid_c)
 for i in 9:
  var x=307+i%3*77
  var y=187+int(i/3)*77
  var cell=Rect2(x,y,74,74)
  var match_item=board[i]==rec[1][i]
  var ghost=board[i]=="." and rec[1][i]!="."
  var fill=board[i]!="."
  var edge=(JADE if match_item else FIRE) if fill else (Color("749095") if ghost else Color("39404b"))
  skin.pad(cell,Color("31424ba8") if ghost else Color("0e111bcc"),BRASS if hot(cell) else edge,5)
  if ghost:
   item_art(int(rec[1][i]),x+12,y+12,50,50)
   skin.pad(cell.grow(-1),Color("16202fb8"),Color.TRANSPARENT,5)
  elif fill:
   item_art(int(board[i]),x+8,y+8,58,58)
   skin.icon("check" if match_item else "swap",x+64,y+10,14,edge)
  else:skin.gem(x+37,y+37,3,IRON)
  desk_hits.append([cell,place.bind(i),place.bind(i,true)])
 skin.icon("right",587,298,31,BRASS)
 skin.icon("right",599,298,31,BRASS)
 exhibit(result,771,288,BRASS if known else SLATE,132)
 var count=12 if result in [6,12] else 1
 ui_type(771,395,item_name(result)+"   × %d"%count,19,IVORY,true,0.5)
 ui_type(771,419,"材料齐全" if ready else ("图纸尚未解锁" if not known else ("材料不足" if board==rec[1] else "按虚影放入材料")),14,JADE if ready else ASH,false,0.5)
 for j in 3:
  var id=[7,8,6][j]
  var x=277+217*j
  var r=Rect2(x,442,208,55)
  var count_mat=board.count(str(id))
  var chosen=ingredient==id
  skin.pad(r,Color("47322a") if chosen else COAL,BRASS if chosen or hot(r) else IRON)
  item_art(id,x+12,450,40,38)
  ui_type(x+60,475,item_name(id),15,IVORY,true)
  numeral(x+194,475,"%d / %d"%[count_mat,s.inv[id]],16,FIRE if count_mat>s.inv[id] else BRASS,1)
  bind_hit(r,set_mat.bind(id),"已摆放 / 当前持有。选中材料后左键放置，右键移除。")
 slab(Rect2(277,520,184,44),func():board=rec[1],"按图摆放",false,known,"map")
 slab(Rect2(471,520,129,44),func():board=".........","清空")
 slab(Rect2(621,520,299,44),craft,"制造   × %d"%count,true,ready,"forge")
func garage_page(j):
 garage=j
 focus_car=stage() if j==s.k else 0
func pick_car(j):focus_car=j
func draw_garage():
 if focus_car<0:focus_car=stage()
 var k=garage
 var st=focus_car
 var c=PAINT[k]
 ui.draw_texture_rect_region(art[41],Rect2(0,62,960,405),Rect2(0,175,1536,648))
 skin.mist(Rect2(0,62,960,121),Color("100e19f4"),Color("100e1900"))
 skin.mist(Rect2(0,62,378,403),Color("15111cfe"),Color("0b0b1500"),true)
 skin.mist(Rect2(0,319,960,148),Color("100e1800"),Color("100e18ff"))
 for j in 3:
  var x=24+j*140
  var r=Rect2(x,77,130,37)
  if k==j or hot(r):skin.pad(r,Color("291e20ec"),PAINT[j])
  skin.icon(["target","shield","speed"][j],x+22,95,18,PAINT[j])
  ui_type(x+43,101,ROUTE[j]+"路线",15,PAINT[j] if k==j else IVORY,true)
  bind_hit(r,garage_page.bind(j))
 ui_type(924,101,"进化预览    /    %02d   —   10"%(st+1),14,IVORY,true,1)
 var id=car(k,st)
 var w=min(432.0,202.0*art[id].get_width()/art[id].get_height())
 var h=w*art[id].get_height()/art[id].get_width()
 var cx=565
 shadow(ui,Vector2(cx,440),w*0.48,11)
 car_image95(ui,k,st,cx-w/2,441-h,w,h)
 numeral(36,186,"LEVEL   %02d"%(st+1),17,c)
 ui_type(35,228,NAMES[k*10+st],26,IVORY,true)
 box(ui,36,247,57,2,c)
 ui_type(36,284,slot_info(k,st+1),17,IVORY,true)
 ui_type(36,313,"武器槽  × %d"%(2 if st+1>=DUAL[k] else 1),15,ASH)
 slab(Rect2(35,366,194,45),preview.bind(k,st),"进入试车场",true,true,"wheel")
 box(ui,0,467,960,132,Color("14121bf9"))
 box(ui,0,467,960,1,IRON)
 for j in 10:
  var x=18+93*j
  var r=Rect2(x,478,87,109)
  var on=j==st
  skin.pad(r,COAL.lerp(c,0.18 if on else 0.035),c if on or hot(r) else IRON,6)
  if on:skin.edge(r.grow(1),c)
  skin.light(x+44,532,85,61,c,0.29 if on else 0.1)
  car_image95(ui,k,j,x+3,503,81,54)
  numeral(x+8,497,"LV.%02d"%(j+1),13,c if on else ASH)
  if j==stage() and k==s.k:skin.icon("check",x+73,491,16,JADE)
  var title=NAMES[k*10+j]
  ui_type(x+43,577,title.get_slice(" · ",1) if " · " in title else title,14,IVORY if on else ASH,true,0.5)
  bind_hit(r,pick_car.bind(j))
func gear_tile(x,y,i):
 var r=Rect2(x,y,192,74)
 var mount=s.eq[i]
 var tint=Color(Loot.COLORS[worn(i).grade]) if mount else SLATE
 var active=active_slot==i
 if active or hot(r):
  box(ui,x,y,192,74,Color("25232be8"))
  box(ui,x if x<480 else x+189,y+7,3,60,BRASS if active else ASH)
 if s.inv[i]:
  book.spoils.icon(ui,worn(i) if mount else gear_idx[first_of(i)],x+10,y+10,54)
 else:skin.icon(["target","ammo","shield","fuel","speed","gift"][i],x+37,y+37,28,IRON)
 ui_type(x+78,y+28,(Loot.GRADES[worn(i).grade]+"   +%d"%worn(i).plus) if mount else PART[i],13,tint)
 var label=(Loot.RELICS[i] if unique_effect(i) else Loot.base_name(worn(i))) if mount else (("可替换" if replacing(i)>=0 else "可装配") if s.inv[i] else "空置")
 ui_type(x+78,y+54,label,17,IVORY if mount or s.inv[i] else SLATE,true)
 bind_hit(r,focus_mount.bind(i))
func draw_stats():
 cabin.panorama(ui,"garage",Rect2(0,62,960,269))
 skin.mist(Rect2(0,62,378,269),Color("10101bfa"),Color("10101b00"),true)
 skin.mist(Rect2(582,62,378,269),Color("10101b00"),Color("10101bfa"),true)
 skin.mist(Rect2(0,62,960,100),Color("100e19ef"),Color("100e1900"))
 skin.mist(Rect2(0,279,960,52),Color("100e1900"),COAL)
 for j in 6:gear_tile(18 if j<3 else 750,77+j%3*83,[0,2,5,1,3,4][j])
 ui_type(480,97,NAMES[s.k*10+stage()],21,IVORY,true,0.5)
 ui_type(480,119,east.fitted(),14,BRASS,true,0.5)
 var tex=art[car(s.k,stage())]
 var w=min(392.0,(128.0 if s.eq[0] and s.eq[1] else 153.0)*tex.get_width()/tex.get_height())
 var h=w*tex.get_height()/float(tex.get_width())
 draw_vehicle(ui,Rect2(480-w/2,297-h,w,h),false)
 bind_hit(Rect2(480-w/2,297-h,w,h),page.bind(5),"在车身上安装贴片")
 ui_type(235,318,ROUTE[s.k]+"型    ·    Lv.%d"%s.lv,14,IVORY,true)
 ui_type(724,318,"武器槽   %d / %d"%[int(s.eq[0])+int(s.eq[1]),2 if dual() else 1],14,IVORY,true,1)
 box(ui,0,331,960,268,COAL)
 var i=active_slot
 if i>=0:
  var g=worn(i)
  ui_type(37,371,Loot.base_name(g) if not g.is_empty() else item_name(i),16,BRASS,true)
  var stats=[]
  if not g.is_empty():
   var summary=Loot.summary(g)
   for key in summary:stats.append(key+"+%d%%"%summary[key])
  ui_type(152,371,"  ".join(stats) if stats.size() else group_name(i)+"   /   "+info(i),13 if stats.size()>4 else 15,IVORY)
  slab(Rect2(756,347,166,34),show_gear.bind(i),"管理装备" if s.inv[i]>0 else "尚未获得",true,s.inv[i]>0,"bag",14)
 else:
  skin.icon("target",49,365,21,BRASS)
  ui_type(70,371,"双武器已解锁" if dual() else "Lv.%d 解锁双武器"%DUAL[s.k],16,BRASS,true)
  ui_type(245,371,["进攻车可更早同时挂载尾弩和机枪","Lv.3 获得独立护板槽，防护和动力可共存","Lv.3 获得独立涡轮槽，提速同时可带护板"][s.k],15,ASH)
  ui_type(918,371,"选择两侧部位查看装备",13,ASH,false,1)
 box(ui,36,428,887,1,IRON)
 slab(Rect2(508,389,127,33),trip.open_build,"改装流派",false,true,"forge",14)
 slab(Rect2(646,389,127,33),page.bind(5),"贴片工坊",false,true,"shield",14)
 slab(Rect2(784,389,138,33),repair,"维修包  ×%d"%s.journey.kits,false,s.hp<hpmax() and s.journey.kits>0,"repair",14)
 for j in 2:
  var r=Rect2(32+j*126,392,116,37)
  var on=stat_mode==j
  ui_type(r.get_center().x,416,["整车参数","随车配置"][j],16,BRASS if on else (IVORY if hot(r) else ASH),true,0.5)
  if on:box(ui,r.position.x+5,427,106,2,BRASS)
  bind_hit(r,stat_panel.bind(j))
 if stat_mode==1:
  ui_type(41,470,"自动化",15,ASH,true)
  for j in 3:
   var has=book.arm() if j==1 else s.lv>=j+2
   var opt=("回收臂" if has else "击败拦路者") if j==1 else TECH[j+1]+"  Lv.%d"%(j+2)
   slab(Rect2(128+j*200,445,187,37),switch_opt.bind(j),opt,s.opts[j] and has,has,"check" if s.opts[j] and has else "",14)
  slab(Rect2(728,445,192,37),station_option,"自动补给" if s.get("auto_stop",false) else "服务站停车",s.get("auto_stop",false),true,"fuel",14)
  ui_type(41,523,"乘员",15,ASH,true)
  for j in 2:
   var pos=128+j*200
   var r=Rect2(pos,489,187,54)
   var on=s.crew==j+1
   var can=s.lv>=7
   skin.pad(r,Color("382828") if on else COAL,BRASS if on or (can and hot(r)) else IRON)
   face(ui,j,Rect2(pos+4,493,46,46))
   ui_type(pos+59,510,["铁匠","士兵"][j],15,BRASS if on else IVORY,true)
   ui_type(pos+59,531,["消耗零件修车","攻击提高 40%"][j] if can else "Lv.7 解锁",13,ASH)
   if on:skin.icon("check",pos+164,505,16,JADE)
   if can:bind_hit(r,set_crew.bind(j+1))
  slab(Rect2(528,498,187,37),book.toggle_assist,"自动反制" if book.won(2) else "应急制动",book.data().assist,not combat(),"shield",14,"公路上自动反制和齐射，关口仍由你掌控" if book.won(2) else "自动驾驶遭遇精英或耐久低时，尝试挡住首击")
  slab(Rect2(728,498,192,37),restart,"再次确认清空本局" if reset_until>Time.get_ticks_msec() else "重新选车",false,true,"swap",14)
  slab(Rect2(724,546,196,37),go90.bind(4),"驾驶与避险",false,true,"speed",14)
  return
 var lines=[
 ["车体耐久","%d / %d"%[ceil(s.hp),hpmax()]],["伤害减免","%.1f%%"%((1-armor())*100)],["雾距","%.2f km"%s.gap],["今日里程","%.1f km"%s.today],
 ["巡航速度","%.2f km/min"%velocity()],["电耗" if electric() else "油耗","%.2f%%/km"%(fuel()/12*100) if electric() else "%.3f L/km"%fuel()],["预计续航","%.1f km"%(s.inv[11]/fuel())],["阿遥好感","%d / 100"%s.friend],
 ["尾弩伤害","%.1f"%dmg(0) if s.eq[0] else "未装配"],["机枪伤害","%.1f"%dmg(1) if s.eq[1] else "未装配"],["弩箭","%d 支"%s.inv[12]],["机枪子弹","%d 发"%s.inv[6]]]
 for j in 3:
  var x=43+j*306
  if j:box(ui,x-24,450,1,116,IRON)
  for k in 4:
   var idx=j*4+k
   var y=461+32*k
   skin.icon(["heart","shield","map","map","speed","fuel","wheel","gift","target","target","bolt","ammo"][idx],x+7,y-5,16,BRASS)
   ui_type(x+27,y,lines[idx][0],14,ASH)
   ui_type(x+258,y,lines[idx][1],15,[JADE,Color("8bc8f8"),BRASS][j] if k==0 else IVORY,true,1)

func set_crew(i):
 s.crew=i
 save_game()
func switch_opt(i):
 s.opts[i]=not s.opts[i]
 save_game()
func restart():
 if reset_until<Time.get_ticks_msec():
  reset_until=Time.get_ticks_msec()+3500
  return
 desk.hide()
 s={}
 save_game()
var strong=SystemFont.new()
var digits=SystemFont.new()
var active_slot=-1
var stat_mode=0
func ui_type(x,y,text,size,col,heavy=false,align=0):
 var f=strong if heavy else font
 if align!=0:x-=f.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*align
 ui.draw_string(f,Vector2(round(x),round(y)),str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func numeral(x,y,v,size,col,align=0):
 var text=str(v)
 x-=digits.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*align
 ui.draw_string(digits,Vector2(round(x),y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func line7(x,y,x2,y2,c,w=1):
 ui.draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)
func panel7(r,col,border,cut=7):
 tile(ui,r,border,cut)
 tile(ui,r.grow(-1),col,cut)
func fill7(r,c1,c2,steps=24):
 for j in steps:
  var y0=floor(r.size.y*j/steps)
  var y1=floor(r.size.y*(j+1)/steps)
  box(ui,r.position.x,r.position.y+y0,r.size.x,y1-y0,c1.lerp(c2,j/float(steps-1)))
func logo(x,y):
 for j in 7:
  var span=sqrt(18*18-pow(3*j,2))
  box(ui,x-span,y-18+j*3,span*2+1,2,GOLD.lerp(Color("e96a3e"),j/6.0))
 for sign_x in [-1,1]:
  line7(x+sign_x*4,y,x+sign_x*18,y+12,LIGHT,2.0)
  line7(x+sign_x*14,y+3,x+sign_x*27,y+3,GOLD,2.0)
 for j in 3:box(ui,x-1,y+3+j*4,2,2,LIGHT)

func focus_mount(i):
 active_slot=i
 if first_of(i):pick_item(first_of(i))
func show_gear(i):
 tab=0
 category=1
 if first_of(i):
  pick_item(first_of(i))
  bag_page=max(0,int(ordered_gear().find(gear_idx[current_uid])/30.0))
 else:bag_filter(1)
func stat_panel(mode):stat_mode=mode

func capture(label,on_desk=false):
 request_chrome()
 if DisplayServer.get_name()=="headless":
  queue_redraw()
  ui.queue_redraw()
  await get_tree().process_frame
  await get_tree().process_frame
  return
 queue_redraw()
 ui.queue_redraw()
 await get_tree().process_frame
 if DisplayServer.get_name()=="headless":await get_tree().process_frame
 else:await RenderingServer.frame_post_draw
 var win=desk if on_desk else get_viewport()
 win.get_texture().get_image().save_png("user://test8-"+label+".png")
func verify_profile95():
 var d={"bank95":600,"inv":[0,0,0,0,0,0,0,0,0,0,0,8,0],"pending96":[]}
 assert(profiles.payout(d) and d.inv[7]==1 and d.inv[6]==2 and d.inv[12]==3)
 assert(not profiles.payout(d))
 assert(profiles.clean([1,9,9,9,9,9])==[1,9,9,9,9,9])
 assert(profiles.clean([-2,11,-8,null,0,4])==[0,9,0,0,0,4])
 var prior=s
 var was_mini=mini
 var was_paused=paused
 var was_note=safety_note
 var was_demo=demo
 s=fresh(0)
 paused=false
 demo=false
 safety_note=""
 mini=false
 s.policy.pilot=1
 assert(not profiles.eligible())
 mini=true
 assert(profiles.eligible())
 paused=true
 assert(not profiles.eligible())
 paused=false
 mini=false
 s.policy.pilot=2
 assert(profiles.eligible())
 s.driver95=[1,9,8,7,6,5]
 profiles.stamp(true)
 assert(s.away95>0)
 profiles.stamp(false)
 assert(s.away95==0)
 s=prior
 mini=was_mini
 paused=was_paused
 demo=was_demo
 safety_note=was_note
 print("PROFILE95 checks passed")

func verify_offline96():
 start(0)
 s.policy.pilot=2
 var before=s.duplicate(true)
 var forecast=profiles.OFFLINE.forecast(self)
 assert(forecast.boxes==1 and is_equal_approx(forecast.km,8.0/fuel()) and s==before)
 var v=velocity()
 var burn=v*fuel()
 var next=s.route.next
 var at=s.radio90.at
 s.journey.check=0.1
 s.away95=1000
 s.sync96=true
 profiles.settle(s,1300)
 assert(is_equal_approx(s.clock,60.0) and is_equal_approx(s.d,v))
 assert(s.logs97.size()==1 and s.logs97[0].away==300 and s.logs97[0].common==0)
 assert(is_equal_approx(s.inv[11],8.0-burn) and is_equal_approx(s.gap,before.gap+v-0.25))
 assert(is_equal_approx(s.route.next-s.d,next) and is_equal_approx(s.radio90.at-s.clock,at))
 assert(s.journey.check==0.1 and s.journey.sick==0 and s.journey.battles==0 and s.event=="")
 profiles.settle(s,2000)
 assert(is_equal_approx(s.clock,60.0))
 s.away95=2000
 profiles.settle(s,1500)
 assert(s.away95==0 and is_equal_approx(s.clock,60.0))
 s.progress96=9.999
 s.away95=2000
 profiles.settle(s,2010)
 assert(profiles.ready_count()==1 and s.n==1 and s.journey.wait>0)
 assert(s.logs97.size()==2 and s.logs97[0].common==1)
 var temp="user://offline96-check.json"
 assert(Storage.write(temp,s))
 var copy=read_data(temp)
 assert(copy.away95==0 and copy.pending96.size()==1 and copy.report96.km>0)
 assert(profiles.payout(copy) and copy.inv[0]==1 and not profiles.payout(copy))
 assert(Storage.write(temp,copy))
 var claimed=read_data(temp)
 assert(claimed.inv[0]==1 and not profiles.payout(claimed))
 assert(profiles.ready_count()==1)
 s.journey.wait=0
 s.inv[11]=0.001
 s.away95=2010
 profiles.settle(s,3010)
 assert(paused and s.inv[11]==0 and not s.dead)
 paused=false
 safety_note=""
 s.policy.protect=false
 s.inv[11]=0.001
 s.gap=0.001
 s.away95=3010
 profiles.settle(s,4010)
 assert(s.dead and s.gap==0)
 start(1)
 s.policy.pilot=2
 s.policy.fuel=true
 s.inv[11]=1.0
 s.journey.sick=1
 s.journey.sick_time=200.0
 s.journey.check=0.1
 s.sync96=true
 s.away95=1000
 profiles.settle(s,1045)
 assert(is_zero_approx(s.journey.reserve) and is_equal_approx(s.inv[11],4.0))
 assert(s.journey.driver==100 and s.journey.sick_time==200 and s.journey.check==0.1)
 assert(is_zero_approx(s.d) and s.gap<12.0)
 print("OFFLINE96_OK")
 get_tree().quit()

func verify_visual97():
 assert(home.hulls97.size()==6)
 for hull in home.hulls97:assert(hull.get_size()==Vector2(374,164))
 var checked=0
 for k in 3:
  start(k)
  for lv in range(1,11):
   s.lv=lv
   armor_shop.ensure()
   for index in armor_shop.zones().size():
    var tex=armor_shop.surface97(index,index%6)
    assert(tex.get_width()>0 and tex.get_height()>0)
    checked+=1
   for pose in 4:
    assert(vehicle95(k,lv-1,pose).get_size()==art[car(k,lv-1)].get_size())
   for step in 12:
    animate(0.016)
    assert(absf(vehicle_rect().end.y-381.0)<0.001)
 assert(checked==172)
 print("VISUAL97_OK")
 get_tree().quit()

func test_game():
 verify_profile95()
 if "--verify10" in OS.get_cmdline_user_args():
  preload("res://check10.gd").new().run(self)
  return
 if "--gallery10" in OS.get_cmdline_user_args():
  await preload("res://gallery10.gd").new().render(self)
  return
 if "--verify99" in OS.get_cmdline_user_args():
  preload("res://check99.gd").new().run(self)
  return
 if "--verify98" in OS.get_cmdline_user_args() or "--gallery98" in OS.get_cmdline_user_args():
  var checks=preload("res://check98.gd").new()
  await checks.run(self,"--gallery98" in OS.get_cmdline_user_args())
  return
 if "--verify97" in OS.get_cmdline_user_args():
  verify_visual97()
  return
 if "--verify96" in OS.get_cmdline_user_args():
  verify_offline96()
  return
 if "--draw90" in OS.get_cmdline_user_args():
  await draw_test90()
  return
 if "--measure90" in OS.get_cmdline_user_args():
  measure90()
  return
 if "--verify90" in OS.get_cmdline_user_args():
  verify90()
  return
 if "--gallery" in OS.get_cmdline_user_args() and "--road-ui" in OS.get_cmdline_user_args():
  await gallery83()
  return
 if "--probe" in OS.get_cmdline_user_args() and "--road-ui" in OS.get_cmdline_user_args():
  await probe82()
  return
 seed(9217)
 if "--road-ui" in OS.get_cmdline_user_args():
  await demo_ui()
  return
 var old=read_data("user://road-v3.json")
 if not old.is_empty():
  s=old
  resume_run()
  for i in 6:
   assert(s.inv[i]==s.gear.filter(func(g):return g.kind==i).size())
   assert(s.eq[i]==(not worn(i).is_empty()))
  print("MIGRATED ",s.gear.size()," items, km ",s.d)
 start(0)
 var max_station=0
 var max_boxes=0
 var max_gate=0
 for n in 10000:
  Route.advance(s)
  max_station=max(max_station,s.route.fuel)
  max_boxes=max(max_boxes,s.route.box)
  max_gate=max(max_gate,s.route.gate)
  assert(s.route.battle<=2 and s.route.fuel<=9 and s.route.box<=7 and s.route.gate<=12)
 print("ROUTE 10000  gaps ",[max_station,max_boxes,max_gate])
 for k in 3:
  start(k)
  arrive()
  take()
  take()
  assert(s.inv[0]==1 and s.inv[12]==24)
  equip(0)
  assert(s.eq[0])
  award(0,4)
  var second=s.serial
  pick_item(second)
  wear(second)
  assert(s.slots[0]==second and s.inv[0]==2)
  preview(k,0)
  close_preview()
  desk.hide()
  var old_slot=worn(0)
  var future=prospective82(old_slot,gear_idx[1])
  assert(s.slots[0]==old_slot.id)
  wear(1)
  assert(is_equal_approx(future[0][2],dmg(0)/cooldown(0)))
  assert(is_equal_approx(future[1][2],velocity()))
  assert(is_equal_approx(future[2][2],s.inv[11]/fuel()))
  wear(second)
  s.inv[7]=300
  improve(second)
  assert(worn(0).plus==1 and s.gear[1].plus==1)
  dismantle(second)
  dismantle(second)
  assert(s.inv[0]==2)
  wear(1)
  dismantle(second)
  dismantle(second)
  assert(s.inv[0]==2)
  lock_gear(second)
  dismantle(second)
  dismantle(second)
  assert(s.inv[0]==1)
  s.policy.scrap=2
  s.policy.pilot=2
  var first_model=Loot.model(s.gear[0])
  assert(not duplicate_drop({"locked":false,"kind":0,"grade":0,"model":(first_model+1)%3}))
  award(0,0,false,true)
  s.policy.pilot=1
  assert(s.inv[0]==1)
  recipe=3
  board=RECIPES[3][1]
  craft()
  assert(s.inv[3]==1)
  award(1,3)
  s.lv=DUAL[k]
  equip(1)
  assert(s.eq[1] and s.eq[0])
  s.inv[12]=1
  s.inv[6]=2
  fight("雾犬")
  shoot(0)
  shoot(0)
  assert(s.bolts==1 and s.inv[12]==0 and s.inv[6]==2 and s.inv[0]==1)
  shoot(1)
  assert(s.inv[6]==1)
  fight("学校")
  var gap=s.gap
  tick(0.1)
  assert(s.gap<gap and s.d==0)
  s.event=""
  for ev in CHOICES:
   s.event=ev
   var before=s.duplicate(true)
   tick(60)
   assert(before==s)
   s.policy.pilot=2
   autopilot()
   assert(s.event=="")
   s.policy.pilot=1
  s.hp=0
  tick(0.1)
  assert(s.dead)
  tow()
  assert(not s.dead and s.rescues==1 and s.lv==DUAL[k] and s.eq[1])
  s.hp=0
  tick(0.1)
  tow()
  assert(not s.dead and s.rescues==2 and s.lv==DUAL[k])
  print("GEAR RESCUE OK ",k)
 start(0)
 s.policy.scrap=2
 award(0,0)
 award(0,0,false,true)
 assert(s.inv[0]==2 and not s.policy.fuel)
 s.policy.pilot=2
 s.hp=14
 s.journey.kits=0
 s.event="站"
 autopilot()
 assert(s.hp==24 and not paused)
 s.hp=10
 s.journey.kits=0
 autopilot()
 assert(paused)
 s.journey.kits=1
 pause_run()
 autopilot()
 assert(not paused and s.hp==40 and s.journey.kits==0)
 start(0)
 var path="user://validation-08.json"
 award(4,6)
 equip(4)
 assert(Storage.write(path,s))
 s.d=99
 assert(Storage.write(path,s))
 var check=read_data(path)
 assert(check.d==99 and check.gear[0].locked)
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_string("broken")
 f.close()
 assert(read_data(path).is_empty())
 assert(read_data(path+".bak").d==0)
 assert(Storage.write(path,s))
 print("BACKUP OK")
 start(1)
 s.lv=7
 s.inv[7]=200
 s.inv[8]=60
 s.inv[6]=60
 s.plan=true
 s.friend=60
 s.crew=1
 s.core=true
 s.gun=true
 for j in RECIPES.size():
  recipe=j
  var kind=RECIPES[j][0]
  var have=s.inv[kind]
  board=RECIPES[j][1]
  assert(can_make())
  craft()
  assert(s.inv[kind]==have+(1 if kind<6 else 12))
 assert(s.gear.size()==6)
 s.pity=9
 award(2,-1,false,true)
 assert(s.gear.back().grade>=3)
 for j in 6:
  award(j,6)
  equip(j)
  assert(unique_effect(j))
  award(j,6)
  assert(s.gear.back().grade==5)
 assert(Storage.write(path,s))
 print("CRAFT x8 / RELICS x6 OK")
 for k in 3:
  start(k)
  s.policy.pilot=2
  s.policy.auto_level=true
  s.policy.reserve=0
  s.policy.shop=true
  for i in 36000:
   autopilot()
   if paused or s.dead:break
   tick(0.2)
  print("AUTO 120m route=",k," d=",s.d," lv=",s.lv," gear=",s.gear.size()," hp=",s.hp," paused=",paused," kills=",s.kills," fuel=",s.inv[11])
  assert(not s.dead and s.d>10)
  assert(Storage.write(path,s))
 print("ROAD8_LOGIC_OK")
 get_tree().quit()
func demo_ui():
 start(0)
 s.lv=4
 s.hp=hpmax()
 s.inv[7]=75
 s.inv[8]=10
 s.inv[6]=70
 s.inv[12]=31
 s.core=true
 paused=true
 for i in 6:award(i,[2,3,1,2,2,1][i])
 equip(0)
 equip(1)
 equip(2)
 equip(5)
 award(0,4)
 improve(s.serial)
 pick_item(s.serial)
 award(4,5)
 award(5,6)
 for i in 4:award(i)
 notice_end=0
 open_desk()
 await capture("bag",true)
 compare=true
 await capture("compare",true)
 page(4)
 switched_at=-1
 await capture("pilot",true)
 page(2)
 switched_at=-1
 await capture("vehicle",true)
 active_slot=1
 stat_mode=1
 await capture("crew",true)
 page(1)
 switched_at=-1
 recipe=0
 board=RECIPES[0][1]
 await capture("bench",true)
 page(3)
 switched_at=-1
 await capture("garage",true)
 page(0)
 switched_at=-1
 choose(7)
 await capture("parts",true)
 desk.hide()
 s.event="阿遥"
 await capture("talk")
 s.event=""
 s.d=143.25
 s.kills=17
 s.boxes=14
 s.wins=2
 s.cause="车辆损毁"
 s.dead=true
 post_run=true
 await capture("end")
 await verify81()
 print("ROAD8_UI_OK")
 get_tree().quit()
func press81(x,y,button_id=1):
 var e=InputEventMouseButton.new()
 e.pressed=true
 e.button_index=button_id
 e.position=Vector2(x,y)
 click(e,desk_hits)
 switched_at=-1
 pressed_at=-1
 ui.queue_redraw()
 await get_tree().process_frame
 if DisplayServer.get_name()=="headless":await get_tree().process_frame
 else:await RenderingServer.frame_post_draw
func verify81():
 for i in 6:east.camp.recruit(i)
 s.dead=false
 post_run=false
 open_desk()
 await get_tree().process_frame
 if DisplayServer.get_name()=="headless":await get_tree().process_frame
 else:await RenderingServer.frame_post_draw
 await press81(129,34)
 assert(tab==7)
 for i in 6:
  var point=home.DOCK94[i]
  await press81(point[0]+169,point[1]+55)
  assert(home.room==i)
  await keys82(KEY_ESCAPE)
  assert(home.room==-1 and focus82==i)
 await press81(480,328)
 assert(home.mode92==3)
 await keys82(KEY_ESCAPE)
 assert(home.mode92==0)
 await press81(285,34)
 assert(tab==9)
 await press81(503,34)
 assert(tab==4)
 await press81(806,248)
 assert(policy_open94)
 await press81(859,348)
 assert(s.policy.fuel)
 await press81(859,348)
 assert(not s.policy.fuel)
 await keys82(KEY_ESCAPE)
 assert(tab==4 and not policy_open94 and desk.visible)
 await press81(51,29)
 assert(tab==0)
 await press81(460,29)
 assert(tab==1)
 await press81(509,533)
 assert(board==".........")
 await press81(340,209)
 assert(board[0]=="7")
 await press81(340,209,2)
 assert(board==".........")
 await press81(123,269)
 assert(recipe==2 and not unlocked(recipe))
 await capture("locked",true)
 await press81(119,152)
 await press81(361,539)
 assert(can_make())
 var before_count=s.inv[0]
 await press81(707,542)
 assert(s.inv[0]==before_count+1)
 await press81(532,36)
 assert(tab==2)
 await press81(812,113)
 assert(active_slot==1)
 await press81(813,363)
 assert(tab==0 and selected==1 and current_uid==s.slots[1])
 await press81(645,25)
 assert(tab==3)
 await press81(341,96)
 await press81(897,512)
 assert(garage==2 and focus_car==9)
 await press81(140,380)
 assert(demo and demo_id==29)
 close_preview()
 await capture("returned",true)
 page(0)
 for j in 36:award(0,0)
 gear_sort=0
 bag_filter(1)
 await capture("overflow",true)
 await press81(355,563)
 assert(bag_page==1)
 await press81(71,171)
 assert(selected==0 and gear_idx[current_uid].grade==0)
 await capture("common",true)
 var oldplus=gear_idx[current_uid].plus
 await press81(851,502)
 assert(gear_idx[current_uid].plus==oldplus+1)
 await press81(675,553)
 assert(gear_idx[current_uid].locked)
 await press81(748,550)
 assert(compare)
 await press81(659,500)
 assert(not compare and current_uid==s.slots[0])
 start(1)
 paused=true
 notice_end=0
 open_desk()
 bag_filter(1)
 await capture("empty",true)
 page(1)
 switched_at=-1
 select_recipe(0)
 board=RECIPES[0][1]
 assert(not can_make())
 await capture("poor",true)
 var old=read_data("user://road-v3.json")
 if not old.is_empty() and not old.dead:
  s=old
  resume_run()
  paused=true
  page(0)
  switched_at=-1
  notice_end=0
  bag_filter(0)
  await capture("legacy",true)
 print("TERMINAL81_CLICK_OK")


func tap82(x,y):
 var e=InputEventMouseButton.new()
 e.pressed=true
 e.button_index=MOUSE_BUTTON_LEFT
 e.position=Vector2(x,y)
 get_viewport().push_input(e,true)
 e.pressed=false
 get_viewport().push_input(e,true)
 await get_tree().process_frame
 if DisplayServer.get_name()=="headless":await get_tree().process_frame
 else:await RenderingServer.frame_post_draw
func bench82(tag):
 for rep in 3:
  var times=[]
  var last=Time.get_ticks_usec()
  for i in 205:
   await get_tree().process_frame
   var stamp=Time.get_ticks_usec()
   if i>=25:times.append(stamp-last)
   last=stamp
  times.sort()
  print("BENCH ",tag," med_us ",times[90]," p95_us ",times[171])
func probe82():
 seed(822)
 Engine.max_fps=0
 var tag="opt-"
 await capture(tag+"start")
 await tap82(140,390)
 assert(not s.is_empty() and s.k==0)
 s.d=0.0799
 tick(0.2)
 await capture(tag+"chest")
 await tap82(816,319)
 assert(s.inv[0]==1 and s.event=="")
 await capture(tag+"reward")
 await tap82(600,100)
 assert(current_uid==s.gear[0].id)
 recent_loot={}
 desk.hide()
 await tap82(481,326)
 assert(desk.visible)
 assert(s.eq[0])
 await press81(656,505)
 assert(not s.eq[0])
 equip(0)
 desk.hide()
 s.lv=4
 s.hp=hpmax()
 s.inv[6]=60
 award(1,3)
 equip(1)
 s.route.next=10
 s.d=1.5
 shift=437
 speed_fx=1
 show_time=0
 await capture(tag+"road")
 if "--timing" in OS.get_cmdline_user_args():await bench82("road")
 var st=Time.get_ticks_usec()
 fight("雾犬")
 print("FIRST FIGHT us ",Time.get_ticks_usec()-st)
 tick(0.88)
 cx=720
 await capture(tag+"track")
 tick(0.128)
 await capture(tag+"fight")
 tick(0.175)
 await capture(tag+"hit")
 s.event=""
 clear_visuals()
 cx=480
 paused=true
 for i in 5:
  s.d=101+i*100
  shift=537
  await capture(tag+"region"+str(i+1))
 s.event="入口"
 await capture(tag+"enter")
 s.event="学校"
 fight("学校")
 cx=720
 s.age=2.5
 await capture(tag+"school")
 s.event=""
 s.d=12.7
 cx=480
 for ev in ["阿遥","军火商","站"]:
  s.event=ev
  await capture(tag+ev)
 s.event=""
 for i in 29:award(i%6,i%6)
 pick_item(s.serial)
 notice_end=0
 open_desk()
 await capture(tag+"full",true)
 if "--timing" in OS.get_cmdline_user_args():await bench82("paused_bag")
 await keys82(KEY_5)
 assert(tab==4)
 await keys82(KEY_TAB)
 assert(focus82>=0)
 await keys82(KEY_ENTER)
 assert(s.policy.pilot==2)
 await keys82(KEY_ESCAPE)
 assert(not desk.visible)
 await keys82(KEY_B,false)
 assert(desk.visible and tab==0)
 desk.hide()
 preview(2,5)
 await keys82(KEY_R,false)
 assert(demo_region==11)
 await capture(tag+"demo")
 close_preview()
 desk.hide()
 assert(not demo and s.d==12.7)
 paused=true
 s.policy.pilot=0
 mode()
 await capture(tag+"mini")
 mode()
 s.dead=true
 post_run=true
 await capture(tag+"end")
 await tap82(971,342)
 assert(not s.dead and s.rescues==1)
 s.dead=true
 post_run=true
 await capture(tag+"last")
 await tap82(706,344)
 assert(post_run)
 await tap82(706,344)
 assert(not post_run)
 await tap82(411,242)
 assert(start_index==2)
 await tap82(118,394)
 assert(s.k==2 and not s.dead)
 if "--sizes" in OS.get_cmdline_user_args():await test_scale82()
 print("PROBE_OK")
 get_tree().quit()

func keys82(code,on_desk=true):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 var window=desk if on_desk else get_window()
 window.push_input(e,true)
 e.pressed=false
 window.push_input(e,true)
 await get_tree().process_frame
 if DisplayServer.get_name()=="headless":await get_tree().process_frame
 else:await RenderingServer.frame_post_draw
func test_scale82():
 var win=get_window()
 var oldsize=win.size
 for size82 in [Vector2i(1280,720),Vector2i(2560,1080),Vector2i(1080,2340)]:
  win.size=size82
  await get_tree().process_frame
  await get_tree().process_frame
  await capture("size-"+str(size82.x))
  print("SIZE ",win.size," viewport ",get_viewport_rect().size)
  assert(get_viewport_rect().size.x>=1198 and get_viewport_rect().size.y>=448)
 win.size=oldsize

func gallery83():
 seed(838)
 for k in 3:
  start(k)
  paused=true
  for j in 6:award(j,6-j)
  for j in 10:
   s.lv=j+1
   assert(art[car(k,stage())].get_width()>0)
   s.hp=hpmax()
   if j<6:continue
   for idx in [0,1,2,4,5]:
    if not s.eq[idx]:equip(idx)
   assert(s.eq[0] and s.eq[1])
   s.inv[6]=75
   s.inv[12]=24
   s.d=[50,350,250,150,550,450][(k*4+j-6)%6]+4.2
   s.crew=1
   show_time=0
   await capture("ride%d%d"%[k,j])
  open_desk()
  page(3)
  switched_at=-1
  notice_end=0
  await capture("garage%d"%k,true)
  page(2)
  stat_mode=1
  switched_at=-1
  await capture("crew%d"%k,true)
  page(4)
  switched_at=-1
  await capture("pilot%d"%k,true)
  desk.hide()
 for ev in ["阿遥","军火商","站","箱"]:
  s.event=ev
  if ev=="箱":cx=600-car_width()*0.5
  s.gold=true
  s.friend=70
  s.left=300
  await capture("stop"+ev)
 take()
 grab=0.41
 await capture("open83")
 s.event=""
 grab=0
 for j in 6:
  for q in [5,4,3,2]:award(j,q)
 open_desk()
 page(0)
 category=1
 pick_item(first_of(0))
 switched_at=-1
 notice_end=0
 await capture("treasure",true)
 print("GALLERY83_OK")
 get_tree().quit()

func measure90():
 for k in 3:
  var cnt=0
  var killed=0
  var time_fighting=0
  var elapsed=0
  var runs=0
  var total_km=0.0
  var stops=0
  for j in 34:
   if k==2 and j>=32:break
   seed(k*100+j+2701)
   runs+=1
   start(k)
   s.policy.pilot=2
   s.policy.auto_level=true
   s.policy.reserve=0
   s.policy.shop=true
   for i in 9000:
    autopilot()
    if paused or s.dead:
     stops+=1
     break
    elapsed+=1
    var was=combat()
    if was:time_fighting+=1
    var dt=0.2
    while dt>0.00001:
     var part=minf(dt,0.15)
     var ev=s.event
     tick(part)
     dt-=part
     if s.event!=ev or s.dead:break
    if not was and combat():cnt+=1
   total_km+=s.d
   killed+=s.kills
  print("ROUTE ",k," runs=",runs," fights/30min=",cnt/float(runs)," kills/30min=",killed/float(runs)," battle %=",100.0*time_fighting/max(1,elapsed)," km/30min=",total_km/runs," stalled=",stops)
 get_tree().quit()

func verify90():
 seed(900)
 for k in 3:
  start(k)
  var orig=fresh(k)
  orig.version=4
  orig.erase("journey")
  orig.d=55.0
  var temp="user://upgrade90.json"
  assert(Storage.write(temp,orig))
  s=read_data(temp)
  resume_run()
  assert(s.version==6 and s.d==55 and s.journey.kits>0)
  assert(Storage.write(temp,s))
  s=read_data(temp)
  resume_run()
  assert(s.d==55)
  start(k)
  arrive()
  var start_clock=s.clock
  take()
  assert(s.clock==start_clock and not moving())
  var before=s.gap
  for i in 30:tick(0.1)
  assert(s.gap<before and s.d==0 and absf(s.clock-3)<0.01)
  assert(s.journey.wait<0.001)
  assert(s.inv[0]==1)
  equip(0)
  s.inv[7]=150
  s.lv=7
  s.hp=hpmax()
  for i in range(1,6):
   award(i,1)
   equip(i)
  for i in 6:
   if s.eq[i]:
    var g=worn(i)
    for j in [1,2]:
     trip.convert(g.id,j)
     assert(model(i)==j)
     assert(Loot.base_name(g)==Loot.MODELS[i][j])
  for i in 3:trip.toggle_aux(i)
  assert(s.journey.aux.size()==2 and trip.evade()>=0.08)
  s.journey.food=20
  trip.eat()
  assert(s.journey.food==50)
  s.journey.sick=2
  s.journey.driver=60
  trip.heal()
  assert(s.journey.sick==0 and s.journey.driver==100)
  s.route.next=20
  s.journey.next_threat=20
  var previous=s.inv[11]
  trip.refuel()
  for i in 30:tick(0.1)
  trip.refuel()
  assert(absf(s.inv[11]-previous-1)<0.02)
  s.event="阿遥"
  var held=s.duplicate(true)
  tick(10)
  assert(held==s)
  depart()
  give_patch(1)
  adopt_pet()
  assert(Storage.write(temp,s))
  s=read_data(temp)
  resume_run()
  assert(s.journey.aux.size()==2 and model(0)==2)
  home.act(0)
  home.act(6)
  home.act(2)
  home._mount(0)
  home._mount(1)
  home._mount(2)
  assert(home._used()==2 and not s.home90.mobile_cooler)
  assert(s.home90.pet and s.home90.ride and s.home90.wheat and s.home90.wrench)
  var held_food=s.inv[9]
  paused=true
  home.act(4)
  assert(held_food==s.inv[9])
  paused=false
  s.policy.pilot=2
  s.route.next=0.9
  s.journey.next_threat=0.6
  s.gap=6
  var road=s.duplicate(true)
  var record=[]
  for view in [7,0]:
   s=road.duplicate(true)
   resume_run()
   tab=view
   seed(35671+k)
   for i in 6000:
    autopilot()
    tick(0.1)
   var stats=[s.d,s.gap,s.hp,s.inv.duplicate(),s.journey.battles,s.home90.duplicate(true)]
   if view==7:record=stats
   else:assert(record==stats)
  assert(not paused and not s.dead and s.d>7 and s.home90.food>0)
  print("HOME 600s parity km / gap / battles ",s.d," / ",s.gap," / ",s.journey.battles)
  tab=7
  s.gap=0.001
  s.opts[2]=false
  s.event="箱"
  s.left=100
  var driver=s.journey.driver
  for i in 50:tick(0.1)
  assert(s.gap==0 and s.journey.driver<driver)
  s.opts[2]=true
  tick(0.1)
  assert(s.event=="")
  s.dead=true
  start(k)
  assert(s.home90.wheat and s.home90.wrench)
  print("v5 / clock / pickup / supplies / home / builds : ",k," OK")
 verify_story90()
 verify_armor90()
 print("VERIFY90_OK")
 get_tree().quit()

func verify_links94(n):
 var expected=[0,7,6,9]
 if n in GARAGE94:expected.append_array(GARAGE94)
 if n in TRAVEL94:expected.append_array(TRAVEL94)
 var back_found=false
 var pause_found=false
 for hit in desk_hits:
  var action=hit[1]
  if action==desk.hide:back_found=true
  if action==pause_run:pause_found=true
  if hit[0].position.y<62 and action.get_method()==&"page":
   var args=action.get_bound_arguments()
   if args.size()==1:expected.erase(args[0])
 assert(expected.is_empty() and back_found and pause_found)
 if n==7:assert(desk_hits.size()>=15)

func draw_test90():
 start(0)
 paused=true
 open_desk()
 for k in 3:
  start(k)
  paused=true
  s.inv[7]=150
  for i in 6:
   award(i,3)
   equip(i)
  for lv in range(1,11):
   s.lv=lv
   s.hp=hpmax()
   armor_shop.ensure()
   armor_shop.fill()
   for n in 10:
    page(n)
    await capture("check",true)
    verify_links94(n)
   page(7)
   home.act(0)
   home.act(2)
   home.rack=true
   await capture("rack",true)
   home.rack=false
   await capture("dog",true)
   trip.open_build()
   await capture("build",true)
   print("DRAW ",k,"/",lv," hits ",desk_hits.size())
 start(0)
 paused=true
 page(6)
 s.inv[7]=50
 for j in 12:
  s.clock=s.radio90.at
  radio.tick(0.1)
  await capture("channel",true)
  if s.radio90.phase==2:radio.act("trade")
  if s.radio90.phase==3:radio.act("relay")
  if s.radio90.phase==5:radio.act("adopt")
  if s.radio90.phase==7:radio.act("water")
 print("UI90_DRAW_OK")
 get_tree().quit()

func verify_story90():
 for path in ["help","relay","send","pass","late","missed","self"]:
  start(0)
  s.inv[7]=20
  for j in 3:
   s.clock=s.radio90.at
   radio.tick(0.1)
   if j==1 and path in ["help","missed","self"]:
    radio.act("trade")
    radio.act("trade")
    assert(s.inv[7]==18)
  assert(s.radio90.phase==3)
  if path in ["help","missed"]:
   radio.act("commit")
   radio.act("commit")
   assert(s.journey.kits==1)
   assert(Storage.write("user://radio90.json",s))
   s=read_data("user://radio90.json")
   resume_run()
   assert(radio.pending())
  if path=="help":
   s.d=s.radio90.place
   radio.tick(0.1)
   assert(s.journey.kits==1 and s.journey.wait==5)
  elif path in ["late","missed","self"]:
   s.clock=s.radio90.at
   radio.tick(0.1)
   assert(s.journey.kits==2)
   if path=="self":assert(s.radio90.outcome=="密封胶自救")
   if path=="late":assert(s.radio90.read_at==-1 and s.radio90.trust==0)
   if path=="missed":assert(s.radio90.trust==10)
  else:
   radio.act(path)
   radio.act(path)
   if path=="send":assert(s.inv[7]==17)
  assert(s.radio90.phase==4)
  var outcome=s.radio90.outcome
  assert(Storage.write("user://radio90.json",s))
  s=read_data("user://radio90.json")
  resume_run()
  s.clock=s.radio90.at
  radio.tick(0.1)
  assert(s.radio90.offer and s.radio90.outcome==outcome)
  radio.act("adopt")
  radio.act("share")
  radio.act("share")
  assert(s.home90.wrench and s.inv[9]==4)
  print("STORY ",path," ",outcome)
 print("STORY90_OK")

func verify_armor90():
 for k in 3:
  start(k)
  s.lv=10
  armor_shop.ensure()
  for i in 6:give_patch(i)
  var preview_before=s.patch90.duplicate(true)
  armor_shop.pick(0)
  armor_shop.choose(1)
  assert(armor_shop.try_on and s.patch90==preview_before)
  armor_shop.cancel_preview94()
  assert(not armor_shop.try_on and s.patch90==preview_before)
  var count=0
  for pile in s.patch90.stock:count+=pile.size()
  armor_shop.fill()
  armor_shop.pick(0)
  var saved=s.patch90.slots[0][1]
  var through=armor_shop.mitigate(12.0,false)
  assert(through<12 and s.patch90.slots[0][1]<saved)
  assert(Storage.write("user://plates90.json",s))
  s=read_data("user://plates90.json")
  resume_run()
  s.inv[7]=1
  armor_shop.repair()
  assert(s.inv[7]==0 and s.patch90.slots[0][1]==saved)
  for j in range(9,0,-1):
   s.lv=j
   armor_shop.ensure()
   var after=s.patch90.slots.size()-s.patch90.slots.count([])
   for pile in s.patch90.stock:after+=pile.size()
   assert(after==count)
 print("ARMOR90_OK")
