extends RefCounted
# Each slot owns its own rotating autosave. Checkpoints never generate offline time.
var trial="--east-trial" in OS.get_cmdline_user_args()
var FILES=["user://road-v5.json","user://road-profile-2.json","user://road-profile-3.json"]
var INDEX="user://eastroad-profile.cfg"
const OFFLINE=preload("res://offline96.gd")
# Legacy credits earned before 0.9.6 only.
const LIMIT=28800
const PERIOD=600
const BASIS=[0,0,0,0,0,0]
const STORE=preload("res://saves.gd")
var g
var slot=0
var screen=-1
var page97=0
var draft=[]
var prestart=BASIS.duplicate()
var category=0
var prompt=""
var until=0
var message=""
var cache=[]
var manual={}
var art=[]
var dice=RandomNumberGenerator.new()
var return_to_game=false

func sound_path():
 return "user://trial10-sound.ini" if trial else "user://sound.ini"

func init(game):
 g=game
 if trial:
  for i in 3:FILES[i]="user://trial10-profile-%d.json"%(i+1)
  INDEX="user://trial10-profile.cfg"
  g.SAVE=FILES[slot]
 dice.randomize()
 for family in ["hair","head","mood","coat","legs"]:
  art.append(g.view82.load_art("series/driver95/"+family))
 if g.testing():return
 var cfg=ConfigFile.new()
 if cfg.load(INDEX)==OK:
  var id=cfg.get_value("profile","active",0)
  if typeof(id)==TYPE_INT and id>=0 and id<FILES.size():slot=id
 g.SAVE=FILES[slot]

func checkpoint():
 return ("user://trial10-checkpoint-%d.json" if trial else "user://road-checkpoint-%d.json")%(slot+1)

func clean(value):
 var result=BASIS.duplicate()
 if value is Array and value.size()==6:
  for i in 6:
   if typeof(value[i]) in [TYPE_INT,TYPE_FLOAT]:
    result[i]=clampi(int(value[i]),0,1 if i==0 else 9)
 return result

func seconds(value):
 if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return 0
 return clampi(int(value),0,LIMIT)

func settle(d,now):
 var since=d.get("away95",0)
 d.away95=0
 d.driver95=clean(d.get("driver95",[]))
 d.bank95=seconds(d.get("bank95",0))
 if not d.get("pending96") is Array:d.pending96=[]
 if typeof(since) not in [TYPE_INT,TYPE_FLOAT] or since<=0 or now<=since:return
 if not d.get("sync96",false):
  d.bank95=seconds(d.bank95+now-since)
 elif eligible():
  OFFLINE.run(g,now-since)

func eligible():
 return not g.s.is_empty() and not g.s.dead and not g.paused and g.pilot() and not g.combat() and g.moving() and g.s.gap>0 and g.safety_note==""

func stamp(leaving):
 var d=g.s
 d.mini_mode=g.mini
 d.halted=g.paused and g.safety_note!=""
 d.sync96=true
 d.saved95=int(Time.get_unix_time_from_system())
 d.away95=d.saved95 if leaving and eligible() else 0
 d.driver95=clean(d.get("driver95",[]))
 d.bank95=seconds(d.get("bank95",0))

func login(recovered=false):
 var d=g.s
 if recovered:d.away95=0
 if d.get("halted",false):
  g.paused=true
  g.safety_note="保护停车　·　请先检查补给"
 if d.get("mini_mode",false)!=g.mini:g.mode(true)
 var away=d.get("away95",0)
 settle(d,int(Time.get_unix_time_from_system()))
 prestart=d.driver95.duplicate()
 if not g.save_game():return
 if g.safety_note!="":g.say(g.safety_note+"　·　F2 查看记录")
 elif ready_count()>0:g.say("离线补给已送达，按 F2 领取")
 elif away>0 and not d.get("logs97",[]).is_empty():g.say("离线行驶 %.2f km　·　F2 查看记录"%d.logs97[0].km)

func ready_count():
 if g.s.is_empty():return 0
 return g.s.get("pending96",[]).size()+int(seconds(g.s.get("bank95",0))/PERIOD)

func payout(d):
 var n=int(seconds(d.get("bank95",0))/PERIOD)
 var boxes=d.get("pending96",[])
 if n<1 and boxes.is_empty():return false
 d.inv[7]+=n
 d.inv[12]+=n*3
 d.inv[6]+=n*2
 d.bank95=int(d.get("bank95",0))%PERIOD
 for tag in boxes:
  var gold=tag==1
  var starter=tag==2
  var kind=0 if starter else randi_range(0,5)
  if starter or gold or randf()<0.21:
   var item=g.roll_item96(d,kind,1 if starter else -1,gold,true)
   if not starter and g.duplicate_drop(item,d):
    d.inv[7]+=g.Loot.yield_parts(item)
   else:
    d.gear.append(item)
    d.inv[kind]+=1
    if starter and not d.eq[0] and not d.eq[1]:
     d.eq[0]=true
     d.slots[0]=item.id
  g.book.boxed(d,starter,gold)
 d.pending96=[]
 return true

func claim():
 if g.testing() or ready_count()==0 or g.s.is_empty():return
 stamp(false)
 var next=g.s.duplicate(true)
 if not payout(next):return
 if not STORE.write(g.SAVE,next):
  message="未能写入档案，补给仍可领取"
  return
 g.s=next
 g.reindex()
 g.cell_signature=[]
 g.focus82=-1
 g.chrome_dirty=true
 message="离线补给已入包并保存"
 reload_cards()

func read_card(path):
 if STORE.future(path):return {"broken":true}
 var data=STORE.read(path)
 if data.is_empty():
  data=STORE.read(path+".bak")
  if not data.is_empty():data.recovered95=true
 if data.is_empty() and (FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")):return {"broken":true}
 return data

func reload_cards():
 cache.clear()
 if g.testing():
  cache=[{},{},{}]
  manual={}
  return
 for path in FILES:cache.append(read_card(path))
 manual=read_card(checkpoint())

func confirm(key):
 if prompt==key and Time.get_ticks_msec()<until:
  prompt=""
  return true
 prompt=key
 until=Time.get_ticks_msec()+4000
 message="再次点击确认"
 return false

func save_point():
 if g.testing() or g.s.is_empty() or g.s.dead:return
 if not manual.is_empty() and not confirm("save"):return
 stamp(false)
 var copy=g.s.duplicate(true)
 copy.bank95=0
 copy.pending96=[]
 if STORE.write(checkpoint(),copy):
  message="手动存档已更新"
  reload_cards()
 else:message="保存失败，未替换存档"

func load_slot(id,restore=false):
 if g.testing() or id<0 or id>=3:return
 if not restore and id==slot:return
 var path=checkpoint() if restore else FILES[id]
 var card=read_card(path)
 if card.get("broken",false):
  message="档案不可读，保留原文件"
  return
 var empty=card.is_empty() or card.get("empty",false)
 if empty and restore:return
 var recovered=card.get("recovered95",false)
 var value={} if empty else g.read_data(path+(".bak" if recovered else ""))
 if not empty and value.is_empty():
  message="无法读取档案"
  return
 if not confirm("load" if restore else str(id)):return
 if not g.s.is_empty() and not g.save_game(not restore):
  message="当前档案保存失败，已取消切换"
  return
 if restore:
  value.away95=0
  value.logs97=g.s.get("logs97",[]).duplicate(true)
  if g.s.has("report96"):value.report96=g.s.report96.duplicate()
  else:value.erase("report96")
  value.pending96=g.s.get("pending96",[]).duplicate()
  value.bank95=seconds(g.s.get("bank95",0))
  if not STORE.write(g.SAVE,value):
   message="无法写入，已取消读档"
   return
 else:
  var cfg=ConfigFile.new()
  cfg.set_value("profile","active",id)
  if cfg.save(INDEX)!=OK:
   if not g.s.is_empty():g.save_game()
   message="无法记录档案位置，已取消切换"
   return
 slot=id
 g.SAVE=FILES[id]
 g.desk.hide()
 screen=-1
 g.reset_profile95()
 g.s=value
 prestart=BASIS.duplicate()
 if not value.is_empty():
  g.resume_run()
  login(recovered)
  if recovered:g.say("已恢复备份，请检查进度")
 elif g.mini:g.mode(true)
 g.queue_redraw()

func open(which=0):
 if g.demo:return
 return_to_game=g.desk.visible and not g.s.is_empty() and not g.s.dead
 screen=which
 g.desk_hits.clear()
 prompt=""
 message=""
 category=0
 draft=clean(g.s.get("driver95",prestart))
 reload_cards()
 g.focus82=-1
 g.present95()
 g.ui.queue_redraw()

func close():
 g.desk_hits.clear()
 screen=-1
 g.focus82=-1
 if not return_to_game or g.s.is_empty() or g.s.dead:g.desk.hide()
 g.ui.queue_redraw()

func back():
 if screen in [1,2]:
  screen=0
  message=""
  g.focus82=-1
 else:close()

func edit():
 draft=clean(g.s.get("driver95",prestart))
 screen=1
 category=0
 message=""
 prompt=""
 g.focus82=-1

func apply():
 if g.s.is_empty():prestart=draft.duplicate()
 else:
  var prior=g.s.get("driver95",BASIS)
  g.s.driver95=draft.duplicate()
  if not g.save_game():
   g.s.driver95=prior
   message="保存失败，请重试"
   return
  prestart=draft.duplicate()
 g.chrome_dirty=true
 back()
 message="形象已保存" if not g.s.is_empty() else "选择车辆出发后保存形象"

func set_value(i,n):draft[i]=n
func set_category(n):category=n
func roll():
 for i in range(1,6):draft[i]=dice.randi_range(0,9)

func draw():
 var n=g.ui
 g.box(n,0,0,960,680,Color("14141d"))
 g.cockpit.strip(n,Rect2(0,0,960,68))
 g.cockpit.icon(n,["book","face","map"][screen],Vector2(48,34),36)
 g.ui_type(80,43,["试玩档案" if trial else "旅程档案","驾驶员形象","离线行车记录"][screen],22,g.IVORY,true)
 g.cockpit.pin(n,Rect2(639,10,59,47),"radio",g.settings.bind(2),"恢复配乐" if g.mixer98.quiet else "关闭配乐","N",false,not g.mixer98.quiet)
 g.cockpit.pin(n,Rect2(701,10,59,47),"audio",g.settings.bind(0),"恢复声音" if g.music_off else "静音","M",false,not g.music_off)
 for j in 2:
  if g.mixer98.quiet if j==0 else g.music_off:
   var x=668+j*62
   n.draw_line(Vector2(x-12,48),Vector2(x+13,19),g.FIRE,2.6,true)
 g.slab(Rect2(790,13,138,43),back,"取消" if screen==1 else "返回",false,true,"left",15,"Esc")
 if screen==1:editor()
 elif screen==2:journal97()
 else:cards()
 g.box(n,0,622,960,58,Color("101018"))
 g.box(n,0,623,960,1,g.IRON)
 g.ui_type(32,658,message if message!="" else ("形象会同步到车内" if screen==1 else "F2   档案     /     Esc   返回"),14,g.BRASS if message!="" else g.ASH)

func portrait(v,r,h):
 var n=g.ui
 g.book.battle.view.bg(n,"coatroom",r)
 var x=r.get_center().x
 var y=r.end.y-r.size.y*0.135
 g.skin.light(x,y-h*0.45,r.size.x*0.76,h,Color("ffaf5a"),0.14)
 g.shadow(n,Vector2(x,y),h*0.215,7)
 person(n,v,x,y-h,h,0 if g.reduced else roundf(sin(g.menu_clock*2.6)*1.35))
 n.draw_rect(r,Color("614b3c"),false,1.0)

func drive_settings():
 if g.s.is_empty() or g.s.dead:return
 screen=-1
 g.focus82=-1
 g.go90(4)

func cards():
 if until<Time.get_ticks_msec() and prompt!="":
  message=""
  prompt=""
 var d=g.s
 var n=g.ui
 var cockpit=g.cockpit
 var art=g.book.battle.view
 portrait(clean(d.get("driver95",prestart)),Rect2(28,87,276,341),254)
 g.slab(Rect2(28,442,276,46),edit,"更换形象",false,true,"face",16)
 for i in cache.size():
  var y=87+95*i
  var card=d if i==slot else cache[i]
  var active=i==slot
  var bad=card.get("broken",false) or (active and g.storage_failure)
  var empty=card.is_empty() or card.get("empty",false)
  var r=Rect2(321,y,611,85)
  var c=g.BRASS if active else g.ASH
  g.box(n,321,y,611,85,Color("24212a" if active else "1c1b25"))
  if active:g.box(n,321,y,4,85,g.BRASS)
  var clear=not bad and not empty
  if clear:
   var area=int(card.get("trail",{}).get("area",0))
   var sub=Rect2(326,y+2,230,81)
   art.bg(n,"region"+str(area),sub)
   g.skin.mist(sub,Color("1b1c2200"),Color("24212a" if active else "1c1b25"),true)
   g.box(n,329,y+7,40,22,Color("130e14dd"))
   g.ui_type(349,y+23,"0%d"%(i+1),14,c,true,0.5)
   head(n,clean(card.get("driver95",BASIS)),419,y+9,79)
   g.ui_type(491,y+32,g.book.REGIONS[area],17,g.IVORY,true)
   g.book.view.fit(491,y+61,"Lv.%d   %s   /   %.1f km"%[card.lv,g.NAMES[int(card.k)*10+int(card.lv)-1],card.d],274,14,g.ASH)
  else:
   g.ui_type(353,y+50,"0%d"%(i+1),17,c,true)
   cockpit.icon(n,"warn" if bad else "turn",Vector2(421,y+42),32,Color.WHITE if bad else Color("9d8880"))
   g.ui_type(467,y+48,"无法读取 · 原件已保留" if bad else "等待出发",16,g.FIRE if bad else g.ASH)
  if active:
   g.ui_type(912,y+49,"不可写入" if bad else "当前旅程",15,c,true,1)
  else:
   g.slab(Rect2(782,y+20,138,45),load_slot.bind(i),"确认切换" if prompt==str(i) else ("新旅程" if empty else "载入档案"),prompt==str(i),not bad,"",15)
 var can_load=not manual.is_empty() and not manual.get("broken",false) and not manual.get("empty",false)
 var note="暂无记录"
 if manual.get("broken",false):note="不可读取"
 if can_load:note="%.2f km    Lv.%d"%[manual.d,manual.lv]
 g.ui_type(333,399,"手动存档",17,g.IVORY,true)
 g.ui_type(460,398,note,15,g.ASH)
 g.slab(Rect2(328,423,187,49),save_point,"确认覆盖" if prompt=="save" else "保存进度",prompt=="save",not d.is_empty() and not d.dead,"",16,"保存当前旅程，不改变自动存档")
 g.slab(Rect2(528,423,196,49),load_slot.bind(slot,true),"确认回档" if prompt=="load" else "读取进度",prompt=="load",can_load,"",16,"回档会替换当前旅程，待领补给保留")
 if prompt=="load":g.ui_type(744,454,"将替换当前进度",15,g.FIRE,true)
 var count=ready_count()
 var last=d.get("report96",{})
 var condition="行驶中退出即可挂机"
 var settings=false
 if not eligible():
  if d.is_empty() or d.dead:condition="上路后可启用"
  elif g.paused:condition="先解除暂停"
  elif not g.pilot():
   condition="当前未启用"
   settings=true
  elif d.inv[11]<=0:condition="能源耗尽"
  elif d.gap<=0:condition="黑雾已追上"
  else:condition="需恢复行驶"
 var bar=Rect2(28,508,904,98)
 g.box(n,28,508,904,98,Color("1c1e28"))
 art.bg(n,"autodash",Rect2(28,508,345,98),0.34)
 g.skin.mist(Rect2(28,508,347,98),Color("15141cd6"),Color("1c1e28"),true)
 g.ui_type(48,544,"离线行驶   ×0.2",19,g.IVORY,true)
 g.ui_type(48,578,condition,14,g.JADE if eligible() else g.ASH,true)
 if not last.is_empty():
  g.ui_type(269,543,"上次行车",14,g.ASH)
  g.ui_type(269,577,"%.2f km    %s"%[last.km,OFFLINE.duration(last.elapsed)],16,g.BRASS,true)
 elif settings:g.slab(Rect2(267,533,156,45),drive_settings,"驾驶设置",false,true,"gear",15)
 else:g.ui_type(265,562,"每 10 km 搜索一次补给",14,g.ASH)
 if not last.is_empty() and settings:g.cockpit.pin(n,Rect2(512,532,58,48),"gear",drive_settings,"开启自动驾驶")
 g.slab(Rect2(596,532,148,47),show_log97.bind(0),"行车记录",false,not d.get("logs97",[]).is_empty(),"book",15)
 g.slab(Rect2(758,532,161,47),claim,"领取 ×%d"%count if count else "暂无补给",count>0,count>0,"pouch",16)

func show_log97(i):
 screen=2
 page97=i
 g.focus82=-1
 message=""
 g.desk_hits.clear()

func journal97():
 var logs=g.s.logs97
 var a=logs[page97]
 g.cabin.panorama(g.ui,"garage",Rect2(32,90,896,162))
 g.skin.mist(Rect2(32,90,896,162),Color("140f1af5"),Color("160e1a45"),true)
 var st=g.stage()
 var tex=g.vehicle95(g.s.k,st)
 var w=minf(318,122*tex.get_size().aspect())
 var h=w/tex.get_size().aspect()
 g.shadow(g.ui,Vector2(730,232),w*0.48,7)
 g.ui.draw_texture_rect(tex,Rect2(730-w/2,232-h,w,h),false)
 g.ui_type(56,127,a.date+"    /    第 %d 条，共 %d 条"%[page97+1,logs.size()],15,g.BRASS,true)
 g.ui_type(54,181,"行驶 %.2f km"%a.km,32,g.IVORY,true)
 g.ui_type(56,224,"离开 "+OFFLINE.duration(a.away)+"    ·    游戏推进 "+OFFLINE.duration(a.elapsed),16,g.IVORY)
 var rows=[
  ["里程表","%.2f  →  %.2f km"%[a.from_km,a.to_km]],
  ["能源","消耗 %.2f    储备补入 %.2f    最后剩余 %.2f"%[a.fuel,a.transfer,a.end_energy]],
  ["黑雾距离","%.2f  →  %.2f km"%[a.start_gap,a.end_gap]],
  ["本次拾取","普通箱 %d     金箱 %d"%[a.common,a.rare]],
  ["行车状态",a.reason]]
 for i in rows.size():
  var y=298+49*i
  g.ui_type(50,y,rows[i][0],16,g.ASH)
  g.ui_type(236,y,rows[i][1],17,g.IVORY,true)
  g.box(g.ui,40,y+17,873,1,g.IRON)
 g.slab(Rect2(40,552,124,41),show_log97.bind(page97-1),"较新",false,page97>0)
 g.slab(Rect2(175,552,124,41),show_log97.bind(page97+1),"较早",false,page97+1<logs.size())
 g.ui_type(686,578,"所有行程待领 %d 份"%ready_count(),15,g.BRASS,false,1)
 g.slab(Rect2(710,552,208,41),claim,"领取全部补给",true,ready_count()>0)

func dress(i):
 var palette=[[0,0],[1,2],[3,3]]
 draft[4]=palette[i][0]
 draft[5]=palette[i][1]
 g.ui.queue_redraw()

func revert():
 draft=clean(g.s.get("driver95",prestart))
 g.ui.queue_redraw()

func editor():
 var n=g.ui
 portrait(draft,Rect2(27,92,331,439),325)
 for j in 2:g.slab(Rect2(390+111*j,95,103,44),set_value.bind(0,j),["男","女"][j],draft[0]==j)
 g.slab(Rect2(762,95,162,44),roll,"随机搭配",false,true,"swap",15)
 for i in 5:
  var r=Rect2(390+i*108,158,101,47)
  var on=category==i
  g.ui_type(r.get_center().x,188,["发型","脸型","表情","上衣","裤子"][i],17,g.BRASS if on or g.hot(r) else g.ASH,true,0.5)
  g.box(n,r.position.x+8,202,85,2,g.BRASS if on else g.IRON)
  g.bind_hit(r,set_category.bind(i))
 for j in 10:
  var r=Rect2(390+j%5*108,224+int(j/5)*149,101,139)
  var on=draft[category+1]==j
  n.draw_rect(r,Color("30262a" if on else "1c1d27"))
  if on or g.hot(r):
   g.skin.mist(r,Color("92653b33"),Color("1c182000"))
   g.skin.edge(r,g.BRASS if on else g.ASH)
   g.skin.light(r.get_center().x,r.position.y+58,96,130,g.BRASS,0.2)
  var look=draft.duplicate()
  look[category+1]=j
  if category<=2:head(n,look,r.position.x+50,r.position.y+16,89)
  else:piece(n,category,draft[0]*10+j,Rect2(r.position+Vector2(10 if category==3 else 18,11),Vector2(81 if category==3 else 67,92)))
  g.ui_type(r.position.x+50,r.position.y+123,"%02d"%(j+1),14,g.BRASS if on else g.ASH,on,0.5)
  if on:g.skin.icon("check",r.end.x-15,r.end.y-19,17,g.JADE)
  g.bind_hit(r,set_value.bind(category+1,j))
 for i in 3:
  g.slab(Rect2(28+i*112,551,106,45),dress.bind(i),["公路","机修","救护"][i],false,true,"",15,"试穿整套服装，保留你的脸型和表情")
 g.slab(Rect2(398,551,147,45),revert,"还原",false,true,"swap",15,"还原为打开更衣间时的形象")
 g.slab(Rect2(688,548,236,55),apply,"保存形象",true,true,"face",17)

# Driver sprite regions in original texture pixels. Layout units: 1000 per standing sprite.
const BOXES=[[[27, 40, 253, 219], [309, 40, 230, 214], [594, 67, 208, 186], [849, 35, 243, 221], [27, 303, 253, 216], [301, 322, 251, 199], [573, 307, 255, 213], [850, 321, 228, 198], [52, 567, 194, 228], [294, 584, 254, 214], [564, 600, 242, 205], [854, 565, 221, 249], [25, 842, 262, 221], [289, 860, 255, 208], [551, 877, 298, 194], [858, 860, 234, 194], [42, 1128, 204, 211], [295, 1096, 253, 249], [572, 1125, 228, 247], [836, 1114, 254, 213]], [[38, 12, 241, 256], [323, 12, 218, 256], [569, 16, 265, 252], [869, 13, 223, 255], [27, 292, 247, 256], [303, 293, 255, 256], [592, 286, 214, 265], [848, 290, 254, 257], [33, 569, 249, 255], [316, 569, 229, 255], [579, 579, 238, 245], [861, 576, 225, 248], [31, 847, 238, 243], [305, 850, 246, 240], [586, 848, 226, 242], [852, 849, 240, 241], [28, 1118, 244, 253], [313, 1117, 226, 254], [572, 1122, 248, 246], [848, 1116, 260, 252]], [[33, 115, 236, 130], [313, 109, 231, 136], [586, 105, 229, 142], [863, 111, 231, 136], [33, 374, 229, 156], [311, 373, 229, 141], [586, 363, 229, 167], [862, 380, 227, 131], [32, 638, 237, 135], [315, 648, 219, 135], [584, 643, 230, 130], [864, 639, 229, 134], [34, 908, 228, 132], [312, 902, 225, 136], [588, 909, 223, 145], [865, 904, 225, 136], [41, 1159, 221, 161], [311, 1178, 228, 124], [588, 1172, 224, 134], [863, 1178, 226, 135]], [[13, 23, 285, 258], [306, 23, 264, 257], [577, 24, 263, 257], [847, 19, 267, 261], [15, 297, 273, 264], [295, 297, 267, 264], [569, 297, 270, 264], [847, 294, 266, 266], [13, 577, 276, 255], [294, 577, 267, 255], [572, 580, 254, 252], [847, 582, 259, 250], [23, 846, 262, 248], [311, 840, 244, 254], [580, 845, 249, 250], [850, 844, 255, 251], [17, 1112, 265, 265], [302, 1112, 255, 265], [579, 1112, 254, 264], [853, 1112, 252, 265]], [[69, 19, 184, 251], [338, 20, 181, 251], [604, 19, 182, 252], [870, 20, 182, 251], [69, 300, 184, 250], [335, 300, 186, 250], [604, 300, 182, 250], [870, 300, 183, 250], [71, 579, 181, 249], [338, 580, 180, 248], [627, 580, 139, 248], [884, 580, 152, 248], [93, 857, 136, 249], [360, 857, 136, 249], [623, 857, 144, 249], [893, 858, 139, 248], [87, 1136, 150, 248], [363, 1136, 133, 248], [628, 1136, 136, 248], [890, 1136, 143, 248]]]
const HAIR=[[0, 0, 376, 274], [0, 9, 364, 292], [0, 31, 336, 265], [0, 0, 368, 289], [0, 0, 397, 280], [0, 18, 380, 275], [0, 0, 381, 275], [0, 7, 360, 280], [0, 0, 325, 295], [0, 0, 393, 265], [0, 11, 380, 308], [0, 0, 341, 305], [37, 0, 434, 302], [0, 0, 375, 300], [0, 16, 454, 287], [0, 12, 365, 279], [0, 8, 353, 300], [23, 0, 386, 314], [0, 6, 379, 349], [0, 0, 390, 292]]
func piece(node,layer,index,r):
 var src=BOXES[layer][index]
 node.draw_texture_rect_region(art[layer],r,Rect2(src[0],src[1],src[2],src[3]))

func part(node,i,n,x,y,z,dx,dy,w,h):
 piece(node,i,n,Rect2(round(x+(dx-w*0.5)*z),round(y+dy*z),round(w*z),round(h*z)))

func head(node,v,x,y,width):
 var z=width/450.0
 var k=v[0]*10
 var fw=310+0.75*(BOXES[1][k+v[2]][2]-240)
 var hair=HAIR[k+v[1]]
 part(node,1,k+v[2],x,y,z,0,78,fw,315)
 part(node,2,k+v[3],x,y,z,0,218,192,114)
 part(node,0,k+v[1],x,y,z,hair[0],hair[1],hair[2],hair[3])

func person(node,v,x,y,height,breath=0):
 var z=height/1000.0
 var k=v[0]*10
 part(node,4,k+v[5],x,y,z,0,597,254 if k else 303,403)
 part(node,3,k+v[4],x,y+breath,z,0,346,356 if k else 404,365)
 head(node,v,x,y+breath,450*z)
