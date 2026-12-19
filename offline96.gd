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
 var arm=s.lv>=3
 if s.has("trail"):arm=s.trail.arm or s.trail.zones[0].wins>0
 if not first and (not arm or not s.opts[1]):return false
 return s.policy.chest!=0 and (gold or (s.policy.chest!=2 and (s.lv<2 or not s.opts[0])))

# A local projection with the same 1 s cadence as settlement. No mutation of
# the save, route RNG or pending loot. Workshop output is not assumed. A
# self-sustaining setup shows a lower bound after 24 real hours. Only the
# gauge is bounded. The offline run still settles the entire absence.
const HORIZON=24.0*3600*RATE
static func forecast(g):
 var s=g.s
 var j=s.journey
 var protect=bool(s.policy.protect)
 var reserve=float(j.reserve if s.policy.fuel and j.reserve>=0.1 else 0.0)
 var amount=float(s.inv[11])
 var cost=maxf(0.001,g.fuel())
 var fog=g.fog_speed()/60.0
 var gap=float(s.gap)
 var hp=float(j.driver)
 var care=bool(j.auto_care)
 var food=float(j.food)
 var stock=int(s.inv[9])
 var clock=float(s.clock)
 var rations=s.lv>=8
 var filters=s.home90.get("mobile_filter",false)
 var turbo=g.model(4) if s.eq[4] else -1
 var speed=g.velocity()/maxf(0.01,g.trip.speed_scale(turbo))/60.0
 var boost=float(j.boost)
 var regen=g.unique_effect(3)
 var collector=g.variant(3,1)
 var path=float(s.d)
 var wait=maxf(0,j.wait)
 var refuel=maxf(0,j.refuel)
 if refuel>0:reserve=float(j.reserve)
 var progress=clampf(s.get("progress96",0.0),0,INTERVAL)
 var index=int(s.get("passes96",0))
 var first=s.n==0
 var boxes=0
 var elapsed=0.0
 var low=gap
 var warning=""
 var critical=s.hp<=g.hpmax()*0.22
 var allow_reserve=bool(s.policy.fuel)
 while elapsed<HORIZON:
  if allow_reserve and amount<2.4 and reserve>=0.1 and refuel<=0 and wait<=0:refuel=minf(3.0,reserve)*3.0
  if amount<=0 and refuel<=0:break
  if (protect and (hp<20 or critical)) or hp<=0:
   warning="黑雾逼近" if gap<=0 else ("需进食或治疗" if hp<20 else "危急停车")
   break
  if care and food<30 and stock>0:
   food+=30
   stock-=1
  var dt=minf(1.0,HORIZON-elapsed)
  if refuel>0:dt=minf(dt,refuel)
  if wait>0:dt=minf(dt,wait)
  var step=0.0
  if refuel<=0 and wait<=0:
   var v=speed*(0.95 if turbo!=2 and food<20 else 1.0)*(1.18 if turbo==1 and boost>0 else 1.0)
   dt=minf(dt,amount/cost/v)
   step=v*dt
  if rations and int((clock+dt)/180.0)>int(clock/180.0):stock+=1
  clock+=dt
  elapsed+=dt
  wait-=dt
  boost-=dt
  food=maxf(0.0,food-step*0.35)
  if food<=0:hp-=dt*0.20
  if refuel>0:
   var supply=minf(dt/3.0,minf(reserve,12-amount))
   amount+=supply
   reserve-=supply
   refuel-=dt
   if reserve<0.001 or amount>=11.999:refuel=0
  if regen and int((path+step)/5.0)>int(path/5.0):amount=minf(12,amount+0.3)
  path+=step
  amount=maxf(0,amount-step*cost)
  if amount<0.00000001:amount=0
  gap=clampf(gap+step-fog*dt,0,30)
  low=minf(low,gap)
  if gap<=0:hp-=1.4*dt
  progress+=step
  if progress+0.00000001>=INTERVAL:
   progress=maxf(0.0,progress-INTERVAL)
   index=(index+1)%4
   var gold=index==0 and not first
   var delay=g.trip.pick_seconds(gold)
   if accepts(s,first,gold) and gap>=1.0+fog*delay:
    boxes+=1
    first=false
    wait=float(delay)
    if collector:amount=minf(12,amount+0.12)
 var floor_only=elapsed>=HORIZON and amount>0
 if warning=="":
  warning="雾距不足" if low<1 else ("预计超过一天" if floor_only else ("断能保护停车" if protect else "断能后黑雾仍追赶"))
 if filters and warning=="需进食或治疗":warning+="    ·    未计净水器产出"
 return {"km":path-s.d,"seconds":elapsed/RATE,"boxes":boxes,"risk":warning,"floor":floor_only}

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
   s.cause="黑雾侵蚀" if s.gap<=0 else "驾驶员昏迷"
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
