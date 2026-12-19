extends RefCounted
# Pure simulation checks for continuity and pose selection. Actual rendering
# is also exercised by the visual gallery.
var count=0
var failures=0
var peak=0.0

func expect(ok,what):
 count+=1
 if not ok:
  failures+=1
  printerr("FAILED99 ",what)

func ride(g):
 for k in 3:
  g.s={}
  g.start(k)
  for j in 10:
   g.s.lv=j+1
   g.s.hp=g.hpmax()
   var id=10*k+j
   var r=g.vehicle_rect()
   var nose=g.motion.socket(r,id)
   var tail=g.motion.socket(r,id,true)
   expect(nose.x>r.get_center().x and tail.x<r.get_center().x,"swapped sockets "+str(id))
   expect(r.grow(12).has_point(nose) and r.grow(12).has_point(tail),"outside body "+str(id))
   var axes=g.wheel_points()
   expect(axes.size()>=2 and axes.size()<=5,"axle count")
   var prior=r.position.x-10
   for wheel in axes:
    var x=r.get_center().x+wheel[0]
    var y=r.end.y-wheel[1]
    expect(x>prior and r.has_point(Vector2(x,y)),"axle origin "+str(id))
    expect(absf(y+wheel[1]-381.0)<0.01,"ground")
    prior=x
   var x0=g.shift
   g.animate(1/60.0)
   expect(g.shift>x0 and g.vehicle_rect().end.y==381.0,"drive "+str(id))
   g.s.event="箱"
   for n in 90:g.animate(1/60.0)
   var stop=g.shift
   g.animate(1/60.0)
   expect(g.shift==stop,"brakes")
   g.s.event=""

func crew(g):
 var a=g.habitat
 var op=g.east.camp
 expect(a.workers.get_size()==Vector2(832,1488),"crew sheet")
 expect(a.faces.get_size()==Vector2(1152,648),"portrait sheet")
 expect(g.motion.span.get_size()==Vector2(1536,387),"dam")
 expect(g.motion.roadside.get_size()==Vector2(948,406),"verge")
 expect(g.motion.miasma.get_size()==Vector2(682,682),"black fog")
 for i in 6:
  op.recruit(i)
  var list=[]
  for n in 200:
   var frame=a.pose(i,n*0.05,true)
   if not frame in list:list.append(frame)
  expect(list.size()==4,"missing poses "+str(i))
  expect(a.pose(i,0.55,false)==0,"rest "+str(i))
  expect(a.activity(i),"start "+str(i))
  op.state().store[i]=op.cap(i)
  expect(not a.activity(i),"storage limit "+str(i))
 g.reduced=true
 for i in 6:expect(a.pose(i,1.4,true)==0,"reduced "+str(i))
 g.reduced=false
 for j in [0,2]:
  expect(g.boxes[j].get_width()==g.boxes[j+1].get_width(),"supply size")
  expect(g.boxes[j].get_height()<g.boxes[j+1].get_height(),"lid")
 expect(g.habitat.GOODS==[12,9,11,7,8,10],"goods")

func prepare_region(g,id):
 var region=g.east.REGION[id]
 var trail=g.book.data()
 for old in region:trail.zones[old].wins=maxi(1,trail.zones[old].wins)
 trail.area=region
 trail.zones[region].km=maxf(trail.zones[region].km,g.east.MILES[id])

func combat(g):
 var e=g.east
 for id in 3:
  for parry in [false,true]:
   g.s={}
   g.start(id)
   var s=g.s
   prepare_region(g,id)
   s.lv=e.LEVEL[id]
   s.d=[0.82,2.7,5.5][id]
   s.hp=g.hpmax()
   s.inv[0]=1
   s.eq[0]=true
   s.inv[12]=250
   s.east98.intel=true
   s.east98.clears=[1,1,1]
   e.enter(id)
   if not e.live():
    expect(false,"enter "+str(id))
    continue
   s.east98.wave=e.waves()-1
   e.begin_wave()
   g.cx=720.0
   s.age=1.8
   s.attack=1.15
   s.fire=90
   s.machine=90
   var begin_hp=s.hp
   var guard=s.journey.guard
   var last=g.foe_pos()
   var hit=false
   for n in 121:
    if s.attack<=0.21 and parry and not hit:
     var impact=g.impact_point()
     e.counter()
     hit=true
     expect(impact.distance_to(g.motion.parry_target)<0.1,"counter target")
     expect(s.east98.counters==1,"perfect")
    g.animate(1/60.0)
    g.tick(1/60.0)
    var p=g.foe_pos()
    var step=p.distance_to(last)
    peak=maxf(peak,step)
    expect(step<16.0,"discontinuity %d %d %.2f"%[id,n,step])
    expect(p.y<=381.01 and p.y>250.0,"contact height")
    expect(g.impact_point().y<p.y-60,"aim")
    last=p
   expect(g.combat() and s.attack>1.05,"recovery")
   if parry:
    expect(s.hp==begin_hp,"counter: vehicle")
    expect(absf(s.journey.guard-minf(g.trip.max_guard(),guard+5))<0.001,"counter: guard")
   else:
    expect(s.hp+s.journey.guard<begin_hp+guard,"unblocked damage")
    if s.journey.guard>0:expect(s.hp==begin_hp,"guard absorbed damage")
   g.leave98()

func run(g):
 g.set_process(false)
 seed(71415)
 g.reduced=false
 ride(g)
 crew(g)
 combat(g)
 print("CHECK99 ",count," / failed ",failures," / peak attack step ",snappedf(peak,0.01)," px at 60 Hz")
 if failures==0:print("MOTION99_OK")
 g.get_tree().quit(0 if failures==0 else 3)
