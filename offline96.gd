extends RefCounted

const RATE=0.2
const INTERVAL=10.0
const Route=preload("res://route.gd")

static func duration(seconds):
 var minutes=int(seconds/60)
 if minutes<1:return "%d 秒"%int(seconds)
 if minutes<60:return "%d 分"%minutes
 return "%d 时 %02d 分"%[int(minutes/60),minutes%60]

static func accepts(s,first,gold):
 if not first and (s.lv<3 or not s.opts[1]):return false
 return s.policy.chest!=0 and (gold or (s.policy.chest!=2 and (s.lv<2 or not s.opts[0])))

# Conservative range at current consumption. No future pickups, purchases or regeneration.
static func forecast(g):
 var s=g.s
 var j=s.journey
 var reserve=j.reserve if s.policy.fuel and j.reserve>=0.1 else 0.0
 var km=(s.inv[11]+reserve)/g.fuel()
 var speed=maxf(0.01,g.velocity())
 var gap=s.gap
 var smallest=gap
 var left=km
 var distance=s.d
 var to_box=INTERVAL-s.get("progress96",0.0)
 var index=int(s.get("passes96",0))
 var first=s.n==0
 var count=0
 var delay=reserve*3
 var discount=0.05 if s.k==2 and s.lv>=6 else 0.0
 gap-=delay*g.fog_speed()/60.0
 smallest=minf(smallest,gap)
 while left>0.00001:
  var step=minf(left,minf(to_box,maxf(0.00001,10.0-fposmod(distance,10.0))))
  var fog=Route.speed(distance)-discount
  gap=minf(30,gap+step*(1.0-fog/speed))
  distance+=step
  left-=step
  to_box-=step
  smallest=minf(smallest,gap)
  if to_box<0.00001:
   to_box=INTERVAL
   index=(index+1)%4
   var gold=index==0 and not first
   var wait_time=g.trip.pick_seconds(gold)
   if accepts(s,first,gold) and gap>=1+fog*wait_time/60:
    count+=1
    first=false
    gap-=fog*wait_time/60
    delay+=wait_time
    smallest=minf(smallest,gap)
 var risk="雾距不足" if smallest<1 else ("断能保护停车" if s.policy.protect else "断能后黑雾仍追赶")
 if s.policy.protect and (j.driver<20 or s.hp<=g.hpmax()*0.22):
  return {"km":0.0,"seconds":0.0,"boxes":0,"risk":"危急停车"}
 return {"km":km,"seconds":(km*60.0/speed+delay)/RATE,"boxes":count,"risk":risk}

static func collect(g):
 var s=g.s
 s.passes96=(int(s.get("passes96",0))+1)%4
 var first=s.n==0
 var gold=s.passes96==0 and not first
 if not accepts(s,first,gold):return
 var cost=g.trip.pick_seconds(gold)
 if s.gap<1.0+g.fog_speed()*cost/60.0:return
 if first:Route.advance(s)
 s.journey.wait=float(cost)
 if g.variant(3,1):s.inv[11]=minf(12,s.inv[11]+0.12)
 s.pending96.append(2 if first else (1 if gold else 0))

static func run(g,real_seconds):
 var s=g.s
 var j=s.journey
 var remaining=real_seconds*RATE
 var km=s.d
 var clock=s.clock
 var gap=s.gap
 var spent=0.0
 var progress=clampf(s.get("progress96",0.0),0,INTERVAL)
 var reason="已同步"
 var was_first=s.n==0
 var start_count=s.pending96.size()
 var energy=s.inv[11]
 var storage=j.reserve
 var today=Time.get_date_string_from_system()
 var local_time=Time.get_time_dict_from_system()
 var today_window=(local_time.hour*3600+local_time.minute*60+local_time.second)*RATE
 if s.date!=today:
  s.today=0.0
  s.date=today
 while remaining>0.000001:
  if s.policy.fuel and s.inv[11]<2.4 and j.reserve>=0.1 and j.refuel<=0 and j.wait<=0:
   j.refuel=minf(3.0,j.reserve)*3.0
  if s.policy.protect and (s.inv[11]<=0 and j.refuel<=0 or j.driver<20 or s.hp<=g.hpmax()*0.22):
   reason="能源耗尽" if s.inv[11]<=0 else "状态危急"
   g.paused=true
   g.safety_note=reason+"，保护停车"
   break
  if j.auto_care and j.food<30 and s.inv[9]>0:
   j.food+=30
   s.inv[9]-=1
  var dt=minf(1.0,remaining)
  if j.refuel>0:dt=minf(dt,j.refuel)
  if j.wait>0:dt=minf(dt,j.wait)
  var cost=g.fuel()
  var dist=0.0
  if g.moving():
   var speed=g.velocity()/60.0
   dt=minf(dt,s.inv[11]/cost/speed)
   dist=speed*dt
  g.advance(dt)
  g.trip.tick(dt,dist,true)
  g.home.tick(dt)
  if g.unique_effect(3) and int((s.d+dist)/5)>int(s.d/5):s.inv[11]=minf(12,s.inv[11]+0.3)
  s.d+=dist
  s.today+=dist*clampf((today_window-remaining+dt)/dt,0.0,1.0) if dt>0 else 0.0
  spent+=dist*cost
  s.inv[11]=maxf(0,s.inv[11]-dist*cost)
  if s.inv[11]<0.00000001:s.inv[11]=0.0
  s.gap=clampf(s.gap+dist-g.fog_speed()*dt/60.0,0,30)
  if s.gap<=0:j.driver=maxf(0,j.driver-1.4*dt)
  remaining-=dt
  if j.driver<=0 or s.hp<=0:
   s.dead=true
   s.cause="黑雾侵蚀" if s.gap<=0 else "驾驶员失去生命"
   g.post_run=true
   reason=s.cause
   break
  progress+=dist
  if progress+0.00000001>=INTERVAL:
   progress=maxf(0,progress-INTERVAL)
   collect(g)
 if s.inv[11]<=0 and not s.dead and reason=="已同步":reason="能源耗尽"
 var traveled=s.d-km
 var elapsed=s.clock-clock
 s.progress96=progress
 # Keep the same distance and time to the next playable encounter.
 s.offline_km96=s.get("offline_km96",0.0)+traveled
 if was_first and s.n==1:s.route.next=0.26+s.offline_km96
 else:s.route.next+=traveled
 j.next_threat+=traveled
 s.radio90.at+=elapsed
 if s.radio90.phase==3:
  s.radio90.place+=traveled
  s.radio90.km=s.radio90.place
 s.report96={"km":traveled,"elapsed":elapsed,"fuel":spent,"fog":s.gap-gap,"reason":reason}

 var rare=0
 for idx in range(start_count,s.pending96.size()):
  if s.pending96[idx]==1:rare+=1
 var entry=s.report96.duplicate()
 entry.merge({"away":real_seconds,"from_km":km,"to_km":s.d,"start_gap":gap,"end_gap":s.gap,
  "common":s.pending96.size()-start_count-rare,"rare":rare,"start_energy":energy,"end_energy":s.inv[11],
  "transfer":storage-j.reserve,"date":Time.get_datetime_string_from_system(false,true).left(16)})
 if not s.has("logs97"):s.logs97=[]
 s.logs97.push_front(entry)
 if s.logs97.size()>5:s.logs97.resize(5)
