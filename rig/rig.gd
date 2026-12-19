extends RefCounted

## A rig is painted in vehicle coordinates so that suspension, hit knockback and
## screen shake affect both the hardware and the returned projectile origins.
const ATLAS = {"gun": [1, 1, 82, 36], "bow": [85, 1, 74, 45], "bolt": [161, 1, 58, 8], "base": [1, 48, 54, 24], "pivot": [57, 48, 16, 16], "knuckle": [75, 48, 14, 14], "arm_base": [91, 48, 28, 21], "jaw": [121, 48, 17, 22], "armor": [140, 48, 44, 52], "eco": [186, 48, 41, 30], "turbo": [1, 102, 50, 29], "chime": [53, 102, 11, 25]}
const SHEET = "res://rig/workshop.png"
const INK = Color("#12121e")
const EDGE = Color("#3b3e50")
const STEEL = Color("#8c93a0")
const SILVER = Color("#e8ddbf")
const AMBER = Color("#ffc347")
const OXIDE = Color("#a15e2b")
const SHADE = Color(0.05, 0.04, 0.12, 0.48)

# Reference dimensions and sockets in side-view sprite space, for each chassis.
# Columns: size, crossbow rack, gun rack, front winch, guard, eco, turbine, charm.
const SOCKETS = [
 [[235,175],[30,80],[56,83],[174,77],[196,99],[52,100],[37,107],[154,56]],
 [[279,177],[27,64],[59,69],[214,86],[237,100],[63,110],[34,121],[167,57]],
 [[245,176],[29,70],[100,2],[208,81],[229,104],[112,120],[19,97],[170,51]],
 [[300,108],[48,26],[147,2],[247,43],[282,60],[138,60],[12,68],[181,13]],
 [[300,105],[40,29],[146,1],[237,42],[275,61],[141,61],[12,61],[182,11]],
 [[300,117],[48,23],[153,15],[226,52],[270,72],[157,70],[10,67],[183,24]],

 [[262,166],[36,56],[88,56],[201,77],[226,93],[83,86],[18,108],[185,56]],
 [[279,176],[38,42],[150,2],[226,86],[245,107],[83,100],[16,111],[199,47]],
 [[262,182],[42,3],[154,15],[222,109],[250,133],[101,112],[13,127],[180,56]],
 [[300,138],[50,1],[164,2],[263,68],[288,88],[155,89],[23,98],[229,40]],
 [[300,170],[34,37],[133,12],[258,99],[288,120],[151,116],[23,123],[231,73]],
 [[300,152],[36,32],[147,1],[260,82],[286,104],[160,100],[17,108],[232,60]],

 [[238,183],[37,78],[61,78],[173,76],[202,102],[63,98],[45,103],[157,61]],
 [[246,186],[29,49],[61,81],[183,80],[211,113],[76,104],[28,122],[150,56]],
 [[275,145],[30,11],[138,3],[226,55],[259,85],[131,87],[18,68],[158,26]],
 [[300,80],[26,3],[130,1],[238,32],[283,49],[154,47],[9,52],[167,11]],
 [[300,85],[25,1],[135,1],[237,37],[281,54],[154,52],[12,53],[164,11]],
 [[300,85],[40,2],[126,5],[237,37],[280,54],[158,54],[23,46],[169,14]]
]

const LATE = [
 [[735, 305], [112, 95], [377, 19], [575, 121], [685, 212], [402, 187], [42, 143], [420, 52]],
 [[736, 325], [104, 32], [384, 40], [580, 132], [688, 226], [397, 237], [42, 151], [439, 77]],
 [[743, 372], [109, 91], [407, 49], [565, 165], [679, 260], [339, 196], [42, 168], [433, 108]],
 [[740, 359], [109, 21], [398, 57], [552, 152], [680, 231], [177, 183], [44, 142], [439, 103]],
 [[688, 368], [136, 12], [338, 12], [584, 191], [649, 269], [380, 216], [41, 227], [465, 125]],
 [[729, 383], [86, 50], [319, 6], [612, 213], [692, 278], [386, 241], [33, 244], [518, 151]],
 [[740, 434], [117, 53], [304, 26], [643, 275], [701, 336], [369, 265], [38, 260], [563, 200]],
 [[745, 434], [76, 72], [314, 9], [637, 272], [696, 347], [359, 305], [39, 252], [538, 196]],
 [[731, 192], [101, 29], [301, 32], [551, 70], [678, 144], [323, 139], [31, 109], [349, 41]],
 [[745, 218], [114, 43], [310, 58], [569, 97], [694, 169], [365, 162], [34, 131], [393, 67]],
 [[741, 277], [123, 66], [270, 68], [564, 159], [694, 226], [357, 217], [43, 193], [387, 131]],
 [[747, 293], [135, 86], [295, 104], [557, 180], [692, 240], [403, 226], [59, 180], [389, 140]]
]
var sheet:Texture2D
var finishes:Array=[]
var variants=[0,0,0,0,0,0]
var grades=[0,0,0,0,0,0]
func prepare(loader):
 for prefix in ["bolt","gat","ram","eco","jet","bell"]:
  var row=[null]
  for i in range(1,7):row.append(loader.load_art("series/"+prefix+str(i)))
  finishes.append(row)

func trim_part(node:CanvasItem,kind:int,at:Vector2,scale_factor:float,angle:float=0,mirror:bool=false):
 var tex:Texture2D=finishes[kind][grades[kind]]
 var dimensions=[Vector2(82,40),Vector2(78,34),Vector2(43,51),Vector2(34,30),Vector2(51,28),Vector2(15,28)][kind]
 var anchors=[Vector2(0.36,0.50),Vector2(0.19,0.53),Vector2(0.42,0.55),Vector2(0.5,0.5),Vector2(0.74,0.5),Vector2(0.5,0)][kind]
 var size=tex.get_size()
 size*=minf(dimensions.x/size.x,dimensions.y/size.y)
 var r=Rect2(-anchors*size,size)
 node.draw_set_transform(at,angle,Vector2(-scale_factor if mirror else scale_factor,scale_factor))
 node.draw_texture_rect(tex,Rect2(r.position+Vector2(0,2),size),false,SHADE)
 node.draw_texture_rect(tex,r,false)
 node.draw_set_transform(Vector2.ZERO)

var pitch97=0.0
var _deployment:=0.0
var _last_time:=-1.0
var _swing_time:=-1.0
var _swing:=0.0


func _init() -> void:
 if FileAccess.file_exists(SHEET + ".import"):
  sheet=load(SHEET)
 else:
  sheet=ImageTexture.create_from_image(Image.load_from_file(SHEET))

func _part(n:CanvasItem,key:String,at:Vector2,pivot:Vector2,k:float,angle:float=0.0,mirror:bool=false,mod:Color=Color.WHITE) -> void:
 var a:Array=ATLAS[key]
 var size=Vector2(a[2],a[3])
 n.draw_set_transform(at,angle,Vector2(-k if mirror else k,k))
 n.draw_texture_rect_region(sheet,Rect2(-pivot,size),Rect2(Vector2(a[0],a[1]),size),mod)
 n.draw_set_transform(Vector2.ZERO)

func _bar(n:CanvasItem,a:Vector2,b:Vector2,k:float,w:float=6.0,fill:Color=EDGE,rim:Color=STEEL) -> void:
 var edge=(b-a).normalized().orthogonal()*k*(w*0.5-1.0)
 n.draw_line(a,b,INK,(w+2.0)*k)
 n.draw_line(a,b,fill,w*k)
 n.draw_line(a+edge,b+edge,rim,maxf(k,1.0))

func _piston(n:CanvasItem,a:Vector2,b:Vector2,k:float) -> void:
 var dir=(b-a).normalized()
 var mid=a.lerp(b,0.48)
 _bar(n,a,b,k,4.0,STEEL,SILVER)
 _bar(n,a,mid,k,9.0,OXIDE,AMBER)
 n.draw_line(a,mid,AMBER,3*k)
 _bar(n,mid-dir*3*k,mid+dir*2*k,k,10.0)
 n.draw_line(mid-dir*2*k,mid,STEEL,5*k)

func _claw(n:CanvasItem,base:Vector2,to:Vector2,k:float,g:float) -> void:
 # A two-section telescoping boom, with a hydraulic strut and parallel jaw pivots.
 var folded=base+Vector2(29,4)*k
 var head=folded.lerp(to+Vector2(0,-11),g)+Vector2(0,-42*sin(PI*g))
 var elbow=base.lerp(head,0.32)+Vector2(-4,-23-7*g)*k
 var rod=elbow.lerp(head,0.28)
 var socket=base+Vector2(6,4)*k
 _part(n,"arm_base",base+Vector2(0,2),Vector2(13,10),k,0,false,SHADE)
 _part(n,"arm_base",base,Vector2(13,10),k)
 _bar(n,base,elbow,k,9.0,OXIDE,AMBER)
 n.draw_line(base,elbow,AMBER,3*k)
 _piston(n,socket,rod,k*0.63)
 _piston(n,elbow,head,k)
 _part(n,"knuckle",base,Vector2(7,7),k)
 _part(n,"knuckle",elbow,Vector2(7,7),k)
 var jaw_k=k*(0.76+g*0.66)
 var spread=0.72*sin(g*2.32)-0.34
 _part(n,"jaw",head,Vector2(4,2),jaw_k,-spread,false)
 _part(n,"jaw",head,Vector2(4,2),jaw_k,spread,true)
 _part(n,"pivot",head,Vector2(8,8),k*0.70)

func _turbo(n:CanvasItem,socket:Vector2,k:float,clock:float) -> void:
 if grades[4]==0:_part(n,"turbo",socket+Vector2(2,2),Vector2(30,14),k,0,false,SHADE)
 for j in 2:
  var a=socket+Vector2(-34 if grades[4] else -26,-4+9*j)*k
  var plume=Vector2((16+4*sin(38*clock+j))*k,0)
  n.draw_colored_polygon(PackedVector2Array([a+Vector2(0,-3*k),a-plume,a+Vector2(0,3*k)]),Color(1.0,0.34,0.08,0.8))
  n.draw_line(a-plume*0.71,a,SILVER,2*k)
 if grades[4]:trim_part(n,4,socket,k)
 else:_part(n,"turbo",socket,Vector2(30,14),k)

func _panel(n:CanvasItem,key:String,at:Vector2,pivot:Vector2,k:float) -> void:
 _part(n,key,at+Vector2(-1.0,2.0),pivot,k,0,false,SHADE)
 _part(n,key,at,pivot,k)

func _mount(n:CanvasItem,socket:Vector2,k:float,lift:float,reach:float=0.0) -> Vector2:
 # Bolted saddle grips the chassis. The struts follow the recoil cradle.
 var pivot=socket+Vector2(reach,-lift)
 var foot=socket-Vector2(0,7)*k
 var v=Vector2(11,0)*k
 _part(n,"base",socket+Vector2(0,3*k),Vector2(27,18),k,0,false,SHADE)
 if lift<=43*k:
  _bar(n,foot-v,pivot,k,5.0)
  _bar(n,foot+v,pivot,k,5.0)
  _bar(n,foot,pivot,k,5.0,STEEL,SILVER)
 else:
  var upper=pivot+Vector2(-5,9)*k
  var lower=foot-v*0.8
  var rail=upper-lower
  var bracket=lower+rail*0.64
  _bar(n,foot+v,pivot,k,6.0,STEEL,SILVER)
  _bar(n,lower,pivot,k,8.0)
  _bar(n,lower,bracket,k,11.0)
  _bar(n,lower+rail*0.12,bracket,k,6,OXIDE,AMBER)
  _bar(n,foot+v,lower+rail*0.44,k,4)
  _bar(n,bracket,bracket+rail*0.10,k,14.0)
  _bar(n,upper,pivot+Vector2(8,8)*k,k,7.0)
  _part(n,"knuckle",bracket,Vector2(7,7),k*0.65)
  var cable=PackedVector2Array([foot-v,lower-Vector2(5,0)*k,bracket-Vector2(12,-3)*k,upper-Vector2(7,-3)*k,pivot])
  n.draw_polyline(cable,INK,3*k)
  n.draw_polyline(cable,STEEL,1*k)
 _part(n,"base",socket,Vector2(27,18),k)
 return pivot

# Mechanical fittings use the same slide transform as the aiming head.
func _fitting(n:CanvasItem,kind:int,at:Vector2,k:float,a:float,left:bool,span:float)->float:
 var v:int=variants[kind]
 if not v:return span
 n.draw_set_transform(at,a,Vector2(-k if left else k,k))
 var band=Color("ffcc74") if v==1 else Color("72ddf4")
 if kind==1:
  var count=2 if v==1 else 3
  for j in count:
   var y=(j-(count-1)*0.5)*6
   n.draw_rect(Rect2(span-23,y-3,26,6),INK)
   n.draw_rect(Rect2(span-22,y-2,22,4),EDGE)
   n.draw_rect(Rect2(span-21,y-2,20,1),STEEL)
  for off in [-15,-3]:
   n.draw_rect(Rect2(span+off,-count*3,4,count*6),INK)
   n.draw_rect(Rect2(span+off+1,-count*3+1,2,count*6-2),band)
  span+=3
 else:
  if v==1:
   for d in [-1,1]:
    n.draw_line(Vector2(-8,2*d),Vector2(span-18,d*19),INK,5*k)
    n.draw_line(Vector2(-8,2*d),Vector2(span-18,d*19),band,2*k)
    n.draw_circle(Vector2(span-18,d*19),3,STEEL)
  else:
   n.draw_circle(Vector2(-7,8),8,INK)
   n.draw_circle(Vector2(-7,8),6,band)
   n.draw_circle(Vector2(-7,8),4,EDGE)
   n.draw_line(Vector2(-6,12),Vector2(span-2,1),band,1.4)
 n.draw_set_transform(Vector2.ZERO)
 return span

func _turret(n:CanvasItem,gun:bool,pivot:Vector2,target:Vector2,k:float,recoil:float) -> Vector2:
 var left=(not gun and target==Vector2.ZERO) or (target!=Vector2.ZERO and target.x<pivot.x)
 var angle=0.028 if left else -0.045
 if target!=Vector2.ZERO:
  var vec=target-pivot
  var depression=clampf(atan2(vec.y,absf(vec.x)),-0.48,0.38)
  angle=-depression if left else depression
 var dir=Vector2.LEFT.rotated(angle) if left else Vector2.RIGHT.rotated(angle)
 var slide=pivot-dir*recoil*(7.0 if gun else 4.0)*k
 var kind=1 if gun else 0
 if grades[kind]>0:
  trim_part(n,kind,slide,k,angle,left)
  return slide+dir*_fitting(n,kind,slide,k,angle,left,63.0 if gun else 52.0)*k
 if gun:
  _part(n,"gun",slide,Vector2(27,15),k,angle,left)
 else:
  var up=Vector2.UP.rotated(angle)*k
  var bow_end=slide+dir*7.0*k
  var string=slide+dir*(-9+23*recoil)*k
  for sign_y in [-1,1]:
   n.draw_line(bow_end+up*sign_y*16,string,INK,maxf(k*2.0,1.0))
   n.draw_line(bow_end+up*sign_y*16,string,SILVER,1.0)
  _part(n,"bow",slide,Vector2(31,20),k,angle,left)
  if recoil<0.46:
   _part(n,"bolt",slide+up*2.0,Vector2(15,3),k,angle,left)
 _part(n,"pivot",pivot+Vector2(0,6)*k,Vector2(8,8),k*0.87)
 return slide+dir*_fitting(n,kind,slide,k,angle,left,54.0 if gun else 42.0)*k

func paint(node:CanvasItem, rect:Rect2, route:int, stage:int, equipped:Array, arm:bool, target:Vector2, recoil:Vector2, grab:float, time:float, swivel_bow:bool=false) -> Array:
 var idx=route*6+clampi(stage,0,5)
 var spec:Array=SOCKETS[idx] if stage<6 else LATE[route*4+stage-6]
 var ratio=rect.size/Vector2(spec[0][0],spec[0][1])
 var points=[rect.position]
 for i in range(1,spec.size()):
  var local=Vector2(spec[i][0],spec[i][1])*ratio
  local.y+=pitch97*(2.0*local.x/rect.size.x-1.0)*(1.0-local.y/rect.size.y)
  points.append((rect.position+local).round())
 var k=clampf(rect.size.x/295.0,0.70,1.0 if stage>=6 else 1.2)
 # The upswept racer fairing has very little space below the window sill.
 var panel_k=k*(0.75 if route==2 and stage>=3 else 0.91)
 if equipped[2]:
  var plate_at:Vector2=points[4]
  var fit=k*(0.57 if stage<3 else (0.65 if route==2 else 0.76))
  # A recessed sill under the equipment, shared by all armour grades.
  var sill=plate_at+Vector2(1,13)*fit
  _bar(node,sill-Vector2(17*fit,0),sill+Vector2(16*fit,0),fit,5,EDGE)
  if grades[2]:trim_part(node,2,plate_at,fit)
  else:_panel(node,"armor",plate_at,Vector2(17,24),fit)
  for side in [-1,1]:
   var pin=plate_at+Vector2(11*side,9)*fit
   node.draw_circle(pin,2.7*fit,INK)
   node.draw_circle(pin-Vector2(0,0.6),1.45*fit,SILVER)
 if equipped[3]:
  if grades[3]:trim_part(node,3,points[5],panel_k)
  else:_panel(node,"eco",points[5],Vector2(20,15),panel_k)
 if equipped[4]:
  _turbo(node,points[6],panel_k,time)
 if equipped[5]:
  if grades[5]:trim_part(node,5,points[7],k*0.88,0.18*sin(time*4.4)-0.12)
  else:_part(node,"chime",points[7],Vector2(5,0),k*0.76,0.18*sin(time*4.4)-0.12)
 if equipped[2] and variants[2]==1:
  for j in 3:
   var p=points[4]+Vector2(8+4*j,j*7-6)*k
   node.draw_colored_polygon(PackedVector2Array([p,p+Vector2(12,-4)*k,p+Vector2(2,6)*k]),SILVER)
 elif equipped[2] and variants[2]==2:
  node.draw_arc(points[4],24*k,-1.15,0.94,12,Color("81efffba"),2*k)
 if equipped[5] and variants[5]:
  var roof:Vector2=points[2]+Vector2(20,0)*k
  var tip=roof+Vector2(8,-21)*k
  node.draw_line(roof,tip,INK,3*k)
  node.draw_line(roof,tip,SILVER,k)
  node.draw_circle(tip,2.4*k,Color("68dbfb") if variants[5]==1 else AMBER)
 if arm:
  _claw(node,points[3],Vector2(minf(674.0,rect.end.x+94),rect.end.y-62),k,clampf(grab,0.0,1.0))
 var result=[Vector2.ZERO,Vector2.ZERO]
 var bow=bool(equipped[0])
 var gun=bool(equipped[1])
 var open_bike=stage<2 and not (route==1 and stage==1)
 if bow:
  var socket:Vector2=points[1]
  var swing:=0.0
  var front:=swivel_bow and target.x>rect.get_center().x
  if node is Node2D:
   var elapsed:=clampf(time-_swing_time,0,0.25)
   _swing_time=time
   _swing=move_toward(_swing,1.0 if front else 0.0,elapsed*6.9)
   swing=smoothstep(0,1,_swing)
  var height=maxf(32*k,socket.y-rect.position.y+(62.0 if gun else 23.0)*k)
  var p=_mount(node,socket,k,lerpf(32*k,height,swing),swing*13*k)
  var direction=target if target.x<p.x else Vector2.ZERO
  if front and swing>0.47:
   direction=target-Vector2(0,154.0 if gun else 130.0)
  result[0]=_turret(node,false,p,direction,k,recoil.x)
 if gun:
  var socket:Vector2=points[2]
  var lift=28*k
  var reach=0.0
  var aim=target
  if open_bike:
   if not bow:socket=points[1]
   var extension=1.0 if bow or (target!=Vector2.ZERO and target.x>socket.x) else 0.0
   if node is Node2D:
    var dt=clampf(time-_last_time,0.0,0.1)
    _last_time=time
    _deployment=move_toward(_deployment,extension,dt*5.4)
    extension=_deployment
   lift=lerpf(lift,socket.y-rect.position.y+36*k,extension)
   reach=26*k*extension
   if target==Vector2.ZERO or (target.x>socket.x and extension<0.72):
    aim=socket-Vector2(460,lift+12)
  elif bow:
   lift=maxf(lift,socket.y-points[1].y+64*k)
  var pivot=_mount(node,socket,k,lift,reach)
  result[1]=_turret(node,true,pivot,aim,k,recoil.y)
 return result
