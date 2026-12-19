extends RefCounted

# Equipment built here occupies its own slot and never replaces a rolled item.
const NAMES=["拾荒风铃","铸轨撞角","雷角电池"]
const HUE=[Color("ffaa75"),Color("ffd479"),Color("76dcff")]
const BONUS=[["公路宝箱额外获得 1 零件","公路宝箱额外获得 3 零件"],["受到的撞击伤害减少 10%","受到的撞击伤害减少 20%"],["家园排班生产速度 +25%","家园排班生产速度 +50%"]]
const PRICE=[4,10]
const CORES=[1,2]
var g
var e
var sheet
var note=""
var until=0.0

func init(game,expedition):
 g=game
 e=expedition
 sheet=g.view82.load_art("series/east98/relic")

func reset():
 note=""
 until=0.0

func level(i):
 if g.demo or not g.s.has("east98"):return 0
 return int(e.data().rigs[i])

func parts():
 return [0,1,3][level(0)]

func status(i):
 var n=level(i)
 var d=e.data()
 if n>=2:return "已精制"
 if d.clears[i]==0:return "清理"+e.PLACES[i]
 if n==1 and d.stars[i]==0:return "挑战深雾"
 if n==1 and g.s.home90.rooms[e.RESIDENT[i]].level<2:return "扩建"+g.home.ROOMS[e.RESIDENT[i]]
 if g.s.inv[7]<PRICE[n] or g.s.inv[8]<CORES[n]:return "缺少材料"
 return ""

func available():
 for i in 3:
  if status(i)=="":return true
 return false

func enter():
 if g.s.is_empty() or g.s.dead or g.demo:return
 g.go90(7)
 g.home.view(6)
 g.ui.queue_redraw()

func perform(i,expected):
 if g.s.dead or g.demo or expected!=level(i) or expected>=2:return
 var n=level(i)
 var d=e.data()
 if d.clears[i]==0 or (n==1 and d.stars[i]==0):
  g.page(12)
  e.select(i)
  e.hard=n==1
  g.ui.queue_redraw()
  return
 var room=e.RESIDENT[i]
 if n==1 and g.s.home90.rooms[room].level<2:
  g.home.enter(room)
  g.home.view(1)
  g.ui.queue_redraw()
  return
 if status(i)!="":return
 g.s.inv[7]-=PRICE[n]
 g.s.inv[8]-=CORES[n]
 d.rigs[i]+=1
 note=NAMES[i]+(" 已装车　·　" if n==0 else " 已精制　·　")+BONUS[i][n]
 until=g.menu_clock+5.0
 g.fx.sound("upgrade")
 g.say(note)
 g.save_game()
 g.ui.queue_redraw()

func icon(node,i,tier,r,lit=true):
 node.draw_texture_rect_region(sheet,r,Rect2(192*i,192*clampi(tier-1,0,1),192,192),Color.WHITE if lit else Color("827d81"))

func text(x,y,msg,sz=15,c=Color("fff2d7"),bold=true,align=0.0):
 g.ui_type(x,y,msg,sz,c,bold,align)

func draw():
 var s=g.s
 var a=e.data()
 var u=g.ui
 g.box(u,0,62,960,537,Color("10111b"))
 g.slab(Rect2(26,78,106,37),g.home.enter.bind(-1),"家园",false,true,"left",15)
 text(157,105,"守卫工坊",23)
 text(930,104,"零件  %d      核心  %d"%[s.inv[7],s.inv[8]],16,g.BRASS,true,1)
 for i in 3:
  var x=26+306*i
  var n=level(i)
  var tier=mini(n+1,2)
  var locked=a.clears[i]==0
  var color=g.ASH if locked else HUE[i]
  var r=Rect2(x,135,296,397)
  g.skin.pad(r,Color("1a1923"),Color("453a42"),7)
  e.view.backdrop(u,i+1,Rect2(x+1,136,294,191))
  g.skin.mist(Rect2(x+1,136,294,191),Color("0d0e1b88"),Color("1a1923"))
  if not locked:g.skin.light(x+148,244,238,196,color,0.39)
  text(x+18,163,e.PLACES[i],14,color)
  text(x+278,163,["待装配" if not locked else "未获得","已装车","精制"][n],14,color,true,1)
  var dy=0 if g.reduced or g.paused else 3*sin(g.menu_clock*1.4+i)
  icon(u,i,tier,Rect2(x+72,171+dy,152,152),not locked)
  text(x+148,346,NAMES[i]+("  II" if tier==2 else ""),21,g.IVORY,true,0.5)
  text(x+148,376,BONUS[i][tier-1],15,color,true,0.5)
  var state=status(i)
  var room=e.RESIDENT[i]
  var hint="清理守卫取得图纸" if locked else "由"+g.home.NAMES[room]+"组装"
  if n==1:hint="深雾 %d/1  ·  %s Lv.%d / 2"%[mini(1,a.stars[i]),g.home.ROOMS[room],s.home90.rooms[room].level]
  if n==2:hint="已生效　/　无需占用装备槽"
  text(x+148,409,hint,14,g.ASH,false,0.5)
  if n<2:text(x+148,435,"零件 ×%d     核心 ×%d"%[PRICE[n],CORES[n]],15,g.BRASS,true,0.5)
  var label=state if state!="" else ("装配上车" if n==0 else "精制升级")
  g.slab(Rect2(x+16,463,264,47),perform.bind(i,n),label,state=="",state!="缺少材料" and n<2,"",16)
 var info="每种设备都有独立安装位。通过深雾挑战、扩建对应舱室，可将设备精制到二阶。"
 if g.menu_clock<until:info=note
 text(32,574,info,15,g.JADE if g.menu_clock<until else g.ASH,false)
