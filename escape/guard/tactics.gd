extends "res://escape/guard/ballistics.gd"

const LIMIT := 26
const GATE := {"A":"store_w","B":"store_e"}
const RACK := {"A":"left","B":"right"}

static func plan_wave(g:Dictionary,wave:int) -> void:
	g.wave=wave
	g.phase="wave"
	g.time=0.0
	g.signal=0
	g.queue=[]
	g.batches=[]
	g.warn=""
	g.warn_left=0.0
	g.charged=g.charge>0
	if g.charged:g.charge-=1
	var serial:=0
	for t in TIMING[wave-1]:
		var elite:bool=wave==3 and t==15
		var walkers:int=0 if elite else [6,5,6,7][wave-1]
		var dogs:int=0 if elite else [0,1,1,2][wave-1]
		var group:Array=[]
		for i in walkers:group.append(["walker","A"])
		if elite:group.append(["brute","A"])
		if dogs:group.insert(1,["dog","B"])
		if dogs>1:group.insert(5,["dog","B"])
		g.batches.append({"at":float(t),"b":dogs>0,"elite":elite})
		for j in group.size():
			serial+=1
			g.queue.append({"id":"w%d-%02d"%[wave,serial],"role":group[j][0],"gate":group[j][1],
				"at":2.0+t+2.92*j/maxi(1,group.size()-1),"index":serial})

static func warn(a,g:Dictionary,msg:String,seconds:float,sfx:String="") -> void:
	g.warn=msg
	g.warn_left=seconds
	if sfx!="":a.sound.cue(sfx)

static func break_gate(f:Dictionary,id:String) -> void:
	var d:=door(f,id)
	if d.is_empty() or d.open:return
	d.open=true
	d.broken=true
	f.revision+=1

static func spawn_pos(b:Dictionary,g:Dictionary,nav:Space,gate:String,index:int) -> Vector2:
	# Use real door centres. The back row and the two margins are alternatives
	# when a case, an original patrol or the player occupies the preferred lane.
	var center:Vector2=g.anchors[GATE[gate]]
	var options:=[Vector2(-38,-150),Vector2(36,-168),Vector2(0,-129),Vector2(-78,-117),Vector2(81,-117),Vector2(49,-91),Vector2(-50,-91),Vector2(0,-60)]
	var best:=Vector2.ZERO
	var space:float=-1
	for i in options.size():
		var p:Vector2=center+options[(index+i)%options.size()]
		if not nav.free_at(p) or p.distance_to(b.pos)<112.0:continue
		var gap:=120.0
		for x in g.enemies+b.levels[0].mobs:
			if x.hp>0:gap=minf(gap,x.pos.distance_to(p))
		if gap>38.0:return p
		if gap>space:
			space=gap
			best=p
	return best if space>=22 else Vector2.ZERO

static func reinforce(a,g:Dictionary,b:Dictionary,nav:Space) -> void:
	var f:Dictionary=b.levels[0]
	while g.signal<g.batches.size() and g.time>=g.batches[g.signal].at:
		var cue:Dictionary=g.batches[g.signal]
		g.signal+=1
		if cue.elite:warn(a,g,"A 口 · 破障者逼近，留意沉肩",2.0,"ward_heavy")
		elif cue.b:
			var side_run:bool=(g.wave==2 and cue.at in [9.0,27.0]) or (g.wave==3 and cue.at!=10.0) or g.wave==4
			warn(a,g,"B 口碎玻璃 · 警惕绕侧" if side_run else "A 口脚步 · B 口玻璃碎裂",2.0,"ward_glass")
		else:warn(a,g,"A 口 · 储物间有动静",2.0,"door")
	while not g.queue.is_empty() and g.queue[0].at<=g.time and g.enemies.size()<LIMIT:
		var ticket:Dictionary=g.queue[0]
		var pos:=spawn_pos(b,g,nav,ticket.gate,ticket.index)
		if pos==Vector2.ZERO:break
		var id:String=GATE[ticket.gate]
		var d:=door(f,id)
		if not d.open:
			break_gate(f,id)
			nav.prepare(f)
			Encounter.noise(b,f,d.rect.get_center(),Encounter.BREACH)
			a.sound.cue("door")
		var m:=Layout._dog(pos,g.anchors[id],0.0)
		m.merge({"id":ticket.id,"role":ticket.role,"gate":ticket.gate,"entry":0.54,"index":ticket.index,
			"weak":0,"stun":0.0,"burn":0.0,"inside_web":false,"spike":0.0,"focus":"","locked":Vector2.ZERO,
			"last":pos,"stuck":0.0,"lane":false,"seen":false,"breach":0.0,"last_hurt":0.0,
			"flank":1 if ticket.role=="dog" and (g.wave==4 and ticket.index%9==6 or g.wave==3 and ticket.index in [2,17,24] or g.wave==2 and ticket.index in [8,20]) else 0},true)
		m.hp=HP[m.role]
		m.face=Vector2.DOWN
		m.target=b.pos
		m.patrol=g.anchors[id]+Vector2(0,154)
		g.queue.pop_front()
		g.enemies.append(m)
		g.spawned+=1
		g.peak=maxi(g.peak,g.enemies.size())
		if a.trace:print("WARD spawn ",m.id," ",m.gate," ",m.role," ",snappedf(g.time,0.01)," queued=",g.queue.size()," living=",g.enemies.size())

static func support(a,g:Dictionary,nav:Space,dt:float) -> void:
	var trap:Dictionary=g.fixed.get("wire",{})
	for m in g.enemies:
		m.burn=maxf(0.0,m.burn-dt)
		m.spike=maxf(0.0,m.spike-dt)
		if m.entry>0 or m.hp<=0:continue
		if trap.get("type")=="spike" and trap.hp>0:
			var entered:bool=absf(trap.pos.x-m.pos.x)<59 and absf(trap.pos.y-m.pos.y)<23 and Space.clear(trap.pos,m.pos,nav.solids)
			if entered and not m.inside_web and m.spike<=0:
				trap.hp-=1
				trap.flash=0.26
				m.spike=4.0
				strike(a,m,7,"trap")
			m.inside_web=entered
	for key in g.fixed:
		var tower:Dictionary=g.fixed[key]
		tower.flash=maxf(0,tower.flash-dt)
		if tower.type!="bow" or not live(tower):continue
		tower.cd=maxf(0,tower.cd-dt)
		if tower.cd>0:continue
		var target:Dictionary={}
		var best:=INF
		for m in g.enemies:
			if m.entry>0 or m.hp<=0:continue
			if tower.pos.distance_to(m.pos)>358 or not Space.clear(tower.pos,m.pos,nav.solids):continue
			var distance:float=nav.travel(m.pos,g.anchors.ward-Vector2(0,46))
			if distance<best:
				target=m
				best=distance
		if not target.is_empty():
			tower.cd=2.8*(0.75 if "duty" in g.cards else 1.0)
			tower.face=tower.pos.direction_to(target.pos)
			trail(g,tower.pos,target.pos,"bow")
			strike(a,target,9 if "cable" in g.cards and webbed(g,target,nav) else 7,"bow")
	# The aide cannot cover the corridor while carrying a stretcher.
	g.aid_cd=maxf(0.0,g.aid_cd-dt)
	if g.wave>3 or g.medic<=0 or g.carrying or g.aid_cd>0:return
	for m in g.enemies:
		if m.entry>0 or m.hp<=0 or m.pos.distance_to(LIN)>128 or not Space.clear(LIN,m.pos,nav.solids):continue
		trail(g,LIN,m.pos,"aide")
		strike(a,m,4,"aide")
		g.aid_cd=3.9
		break

static func hurt_structure(a,g:Dictionary,key:String,n:float) -> void:
	if g.shield:
		n*=0.5
		g.shield=false
	if key=="core":
		g.core=maxf(0.0,g.core-n)
		g.minimum=minf(g.core,g.minimum)
		g.core_flash=0.38
		if g.bell_cd<=0:
			g.bell_cd=0.8
			a.sound.cue("ward_core")
	elif g.fixed.has(key):
		var fixture_data:Dictionary=g.fixed[key]
		fixture_data.hp=maxf(0,fixture_data.hp-n)
		fixture_data.flash=0.28
		if fixture_data.hp<=0:warn(a,g,MARK[key]+"已损毁",1.6,"door")

static func hurt_lin(a,g:Dictionary,n:float) -> void:
	if g.medic<=0 or g.carrying or g.wave>3:return
	g.medic=maxf(0,g.medic-n)
	if g.medic>0:return
	if g.rescued:
		g.lost=true
		warn(a,g,"小林失救 · 同伴接手转移",3.0,"alert")
	else:
		g.down=20.0
		warn(a,g,"小林倒下 · 靠近按住 E 救援",3.0,"alert")

static func hit_player(max_hit:Dictionary,n:float,reason:String) -> void:
	if n>max_hit.get("damage",0.0):
		max_hit.damage=n
		max_hit.reason=reason

static func target_pos(g:Dictionary,b:Dictionary,key:String) -> Vector2:
	match key:
		"player":return b.pos
		"lin":return LIN
		"core":return g.anchors.ward-Vector2(0,13)
		_:return g.sites[key]

static func choose_target(m:Dictionary,g:Dictionary,b:Dictionary,nav:Space,active:bool) -> String:
	if not active:return "player"
	var block_key:String=RACK[m.gate]
	var wall:Dictionary=g.fixed.get(block_key,{})
	if live(wall) and (not m.lane or (m.pos.y<wall.pos.y+8 and absf(m.pos.x-wall.pos.x)<75)):
		return block_key
	if m.role=="dog":
		if g.medic>0 and not g.carrying and g.wave<=3 and LIN.distance_to(m.pos)<88 and b.pos.distance_to(m.pos)>120 and Space.clear(m.pos,LIN,nav.solids):return "lin"
		return "player"
	if m.role!="brute" and m.pos.distance_to(b.pos)<43 and Space.clear(m.pos,b.pos,nav.solids):return "player"
	if g.medic>0 and not g.carrying and g.wave<=3 and m.pos.distance_to(LIN)<44 and Space.clear(m.pos,LIN,nav.solids):return "lin"
	for id in g.fixed:
		var x:Dictionary=g.fixed[id]
		if x.type=="bow" and live(x) and x.pos.distance_to(m.pos)<34 and Space.clear(m.pos,x.pos,nav.solids):return id
	return "core"

static func resolve_blow(a,g:Dictionary,m:Dictionary,b:Dictionary,nav:Space,max_hit:Dictionary) -> void:
	var id:String=m.focus
	var heavy:bool=m.role=="brute"
	var is_dog:bool=m.role=="dog"
	var reach:=34.0 if is_dog else (51.0 if heavy else 48.0)
	var point:=target_pos(g,b,id)
	var delta:Vector2=point-m.pos
	if delta.length()>reach or not Space.clear(m.pos,point,nav.solids):return
	if delta.length()>12 and delta.normalized().dot(m.face)<(0.48 if heavy else -0.18):return
	match id:
		"player":
			hit_player(max_hit,Layout.BITE if is_dog else (22.0 if heavy else 8.0),"诊所雾犬扑咬" if is_dog else ("破障者重击" if heavy else "感染者挥击"))
		"lin":hurt_lin(a,g,Layout.BITE if is_dog else (22 if heavy else 8))
		_:
			if id!="core" and not live(g.fixed.get(id,{})):return
			hurt_structure(a,g,id,25 if heavy else 5)
	m.bit=true

static func recover_path(a,b:Dictionary,g:Dictionary,m:Dictionary,nav:Space,dt:float) -> void:
	if m.pos.distance_to(m.last)>12:
		m.last=m.pos
		m.stuck=0.0
		return
	m.stuck+=dt
	if m.stuck<1.4:return
	m.plan=0.0
	# Break only the door now blocking this actor, without crossing it.
	for d in b.levels[0].doors:
		if d.open or (d.id=="ward" and g.sealed):continue
		if Space.nearest(d.rect,m.pos).distance_to(m.pos)<44:
			break_gate(b.levels[0],d.id)
			nav.prepare(b.levels[0])
			m.stuck=0.0
			a.sound.cue("door")
			return
	if m.stuck<5.0 or g.phase!="wave":return
	var p:=spawn_pos(b,g,nav,m.gate,m.index)
	if p==Vector2.ZERO:return
	m.pos=p
	m.last=p
	m.stuck=0
	m.entry=1.2
	m.lane=false
	g.respawns+=1
	warn(a,g,m.gate+" 口 · 敌人重新绕入",1.3)

static func step_enemy(a,b:Dictionary,g:Dictionary,nav:Space,m:Dictionary,dt:float,max_hit:Dictionary) -> void:
	m.walk=false
	for k in ["hurt","entry","rest","stun"]:m[k]=maxf(0.0,m[k]-dt)
	if m.entry>0 or m.stun>0 or m.hp<=0:return
	var active:bool=g.phase=="wave"
	if not active:m.alert=maxf(0.0,m.alert-dt)
	var dog:bool=m.role=="dog"
	var heavy:bool=m.role=="brute"
	if m.wind>0:
		m.wind=maxf(0,m.wind-dt)
		if m.wind>0:return
		if heavy or (dog and m.focus in ["lin","player"]):
			m.dash=Layout.STRIKE if dog else 0.24
			m.bit=false
			if heavy:a.sound.cue("ward_heavy")
		else:
			resolve_blow(a,g,m,b,nav,max_hit)
			m.rest=1.57
		return
	if m.dash>0:
		var pace:=Encounter.DASH if dog else 246.0
		m.pos=nav.slide(m.pos,m.face*pace*minf(dt,m.dash))
		m.dash=maxf(0.0,m.dash-dt)
		if not m.bit:resolve_blow(a,g,m,b,nav,max_hit)
		if m.bit:m.dash=0.0
		if m.dash<=0:m.rest=Layout.REST if dog else 3.52
		return
	if m.pos.y>g.anchors[GATE[m.gate]].y+28:m.lane=true
	# Some dogs take the long way around the inner end of the eastern barricade.
	# Both turns use the original collision graph. A blocked turn sends the dog
	# back to biting the barricade. A tower or player can shoot throughout.
	if active and dog and m.lane and m.get("flank",0)>0 and live(g.fixed.get("right",{})):
		var post:Vector2=g.sites.right
		var corner:=post+Vector2(-73,-40 if m.flank==1 else 35)
		if nav.free_at(corner) and Space.clear(m.pos,corner,nav.blocks):
			Encounter._navigate(m,nav,dt,corner,Encounter.CHASE)
			if m.pos.distance_to(corner)<4:
				m.flank=2 if m.flank==1 else 0
			recover_path(a,b,g,m,nav,dt)
			return
		m.flank=0
	var key:=choose_target(m,g,b,nav,active)
	var point:=target_pos(g,b,key)
	var dist:float=m.pos.distance_to(point)
	var bite:bool=dog and key in ["player","lin"]
	var range_px:=Encounter.REACH if bite else (92.0 if heavy else 39.0)
	if dist<=range_px and Space.clear(m.pos,point,nav.solids):
		m.stuck=0.0
		if dist>0.1:m.face=m.pos.direction_to(point)
		if m.rest<=0:
			m.wind=Layout.WINDUP if bite else (1.5 if heavy else 0.43)
			m.locked=point
			m.focus=key
			m.bit=false
		return
	if dog and m.rest>1.16:return
	if not active and dist>Encounter.DETECT and m.alert<=0:
		Encounter._patrol(m,nav,dt)
		return
	if active or dist<=Encounter.DETECT:m.alert=Encounter.ALERT
	var speed:=Encounter.CHASE if dog else (56.0 if heavy else 47.0)
	if active and webbed(g,m,nav):speed*=0.6
	var goal:=point
	if active and not m.lane:goal=g.anchors[GATE[m.gate]]+Vector2((m.index%3-1)*22,48)
	Encounter._navigate(m,nav,dt,goal,speed)
	recover_path(a,b,g,m,nav,dt)

static func separate(g:Dictionary,nav:Space) -> void:
	for i in g.enemies.size():
		var m:Dictionary=g.enemies[i]
		if m.wind>0 or m.dash>0 or m.hp<=0 or m.entry>0:continue
		for j in i:
			var other:Dictionary=g.enemies[j]
			var delta:Vector2=m.pos-other.pos
			if delta.length_squared()>=28*28:continue
			var dir:=delta.normalized() if delta.length_squared()>0.01 else Vector2.RIGHT
			m.pos=nav.slide(m.pos,dir*minf(0.8,(28-delta.length())*0.4))

static func battlefield(a,g:Dictionary,b:Dictionary,dt:float,max_hit:Dictionary) -> void:
	var nav:Space=a.clinic._geometry(b.levels[0])
	tick_fields(a,g,nav,dt)
	if g.phase=="wave":
		reinforce(a,g,b,nav)
		support(a,g,nav,dt)
	living(g)
	for m in g.enemies:step_enemy(a,b,g,nav,m,dt,max_hit)
	separate(g,nav)

static func unattended(r:Dictionary,room,dt:float) -> void:
	var g:Dictionary=r.guard
	if not g.begun or g.enemies.is_empty() or here(r):return
	var nav:Space=room._geometry(r.clinic.levels[0])
	var f:={"mobs":g.enemies,"idle":g.idle}
	for m in g.enemies:m.entry=maxf(0,m.entry-dt)
	Encounter.unattended(f,nav,dt)
	g.idle=f.idle
