extends "res://escape/guard/loadout.gd"
## Resolve a salvo against a single snapshot. Secondary effects never re-enter
## shoot(), so overlapping fans cannot chain or spend the same arrow twice.

static func webbed(g:Dictionary,m:Dictionary,nav:Space) -> bool:
	var web:Dictionary=g.fixed.get("wire",{})
	return web.get("type")=="wire" and web.pos.distance_squared_to(m.pos)<=69*69 and Space.clear(web.pos,m.pos,nav.solids)

static func trail(g:Dictionary,p:Vector2,q:Vector2,kind:String) -> void:
	g.traces.append({"p":p,"q":q,"type":kind,"left":0.16})

static func strike(a,m:Dictionary,amt:float,source:String,weak:bool=false) -> bool:
	if amt<=0 or m.hp<=0:return false
	var r:Dictionary=a.r
	var g:Dictionary=r.guard
	var real:=minf(m.hp,amt)
	m.hp=maxf(0.0,m.hp-amt)
	m.hurt=0.19
	if not m.has("role"):
		m.alert=Encounter.ALERT
		m.target=r.clinic.pos
		if weak or m.hp<=0:
			m.wind=0.0
			m.dash=0.0
			m.rest=maxf(m.rest,0.45)
		if m.hp<=0:
			Salvage.record_kill(r,r.clinic,{"kill":true,"victim_id":m.id,"victim_pos":m.pos})
		return m.hp<=0
	g.damage_by[source]=g.damage_by.get(source,0)+real
	if m.role=="brute" and source=="self":
		m.weak=m.weak+1 if weak else 0
		if m.weak>=2:
			m.weak=0
			m.wind=0.0
			m.dash=0.0
			m.rest=3.0
			m.stun=1.3
			a.notice("破障者失衡 · 重击中断",1.4)
	elif m.role=="dog" and weak:
		m.wind=0.0
		m.dash=0.0
		m.rest=maxf(0.55,m.rest)
	if m.hp>0 or m.id in g.deaths:return false
	g.deaths[m.id]=source
	g.fallen.append({"pos":m.pos,"left":0.35,"role":m.role,"face":m.face})
	if g.phase=="wave":
		g.by[source]+=1
		g.killed+=1
		if a.trace and (g.killed in CUTS or g.killed in [18,42,71,98]):
			print("WARD hit ",m.id," / ",source," total=",g.killed," gate=",g.core," player=",r.hp)
	return true

static func living(g:Dictionary) -> void:
	for i in range(g.enemies.size()-1,-1,-1):
		if g.enemies[i].hp<=0:g.enemies.remove_at(i)

static func visible_hits(origin:Vector2,unit:Vector2,nav:Space,targets:Array) -> Array:
	var line:=Space.cast(origin,unit,960,nav.solids)
	var list:Array=[]
	for m in targets:
		if m.hp<=0 or m.get("entry",0)>0:continue
		var large:bool=m.get("role")=="brute"
		var body:=Encounter._intersect(origin,unit,m.pos,22 if large else Encounter.BODY_HIT)
		var head:=Encounter._intersect(origin,unit,m.pos+m.face*(23 if large else Encounter.HEAD),11 if large else Encounter.WEAK_HIT)
		var d:=minf(body,head)
		if d>=line or not Space.clear(origin,m.pos,nav.solids):continue
		var weak:bool=head<=body+1.0 or (large and m.rest>2.5 and head<line)
		list.append({"d":d,"weak":weak,"m":m})
	list.sort_custom(func(x,y):return x.d<y.d)
	return list

static func shoot(a,unit:Vector2,power:float,multiplier:float) -> Dictionary:
	var r:Dictionary=a.r
	var b:Dictionary=r.clinic
	var f:Dictionary=b.levels[0]
	var nav:Space=a.clinic._geometry(f)
	var g:Dictionary=r.guard
	var origin:Vector2=b.pos
	var playing:=supply(r)
	var cards:Dictionary=g.cards if playing else {}
	var targets:Array=g.enemies+f.mobs
	var traces:Array=[[unit,1.0]]
	if playing:
		g.shots+=1
		g.combo+=1
	for level in int(cards.get("fork",0)):
		var spread:=deg_to_rad(9.0 if level==0 else 18.0)
		for side in [-1,1]:traces.append([unit.rotated(side*spread),0.55 if level==0 else 0.45])
	var winners:Dictionary={}
	var first:Dictionary={}
	var end:=origin+unit*Space.cast(origin,unit,960,nav.solids)
	var critical:=false
	var dealt:=0.0
	b.face=unit
	Encounter.noise(b,f,origin,Encounter.CROSSBOW)
	for n in traces.size():
		var dir:Vector2=traces[n][0]
		var line:=visible_hits(origin,dir,nav,targets)
		var limit:int=1+(cards.get("pierce",0) if n==0 else 0)
		var scale:float=traces[n][1]
		if n==0 and playing and g.charged:scale*=2.0
		for j in mini(limit,line.size()):
			var hit:Dictionary=line[j]
			var m:Dictionary=hit.m
			var base:=power*(multiplier if hit.weak else 1.0)
			var boost:=1.35 if "cable" in cards and webbed(g,m,nav) else 1.0
			var damage:=maxf(1.0,roundf(base*scale*boost))
			if first.is_empty():
				dealt=damage
				critical=hit.weak
				end=origin+dir*hit.d
				first={"pos":m.pos,"id":m.id,"base":base,"main":n==0}
			if not winners.has(m.id) or damage>winners[m.id].amt:
				winners[m.id]={"victim":m,"amt":damage,"weak":hit.weak}
			scale*=0.8
		var extent:float=line[limit-1].d if line.size()>=limit else Space.cast(origin,dir,960,nav.solids)
		trail(g,origin,origin+dir*extent,"fork" if n>0 else "main")
	if playing:g.charged=false
	var kills:=0
	for hit in winners.values():
		if strike(a,hit.victim,hit.amt,"self",hit.weak):kills+=1
	if not first.is_empty():
		if "fire" in cards and g.combo%3==0:
			g.fires.append({"pos":first.pos,"radius":57.0 if cards.fire==1 else 82.0,"t":0.0,"pulses":0})
		if "shard" in cards and first.main:
			for m in targets:
				if m.hp<=0 or m.id==first.id or m.get("entry",0)>0:continue
				if m.pos.distance_to(first.pos)<=74 and Space.clear(first.pos,m.pos,nav.solids):
					trail(g,first.pos,m.pos,"shard")
					if strike(a,m,maxf(1,roundf(first.base*0.45)),"self"):kills+=1
	elif playing:g.miss+=1
	living(g)
	var hit_any:=not first.is_empty()
	b.shot={"from":origin,"to":end,"hit":hit_any,"weak":critical,"damage":dealt}
	b.flash=Encounter.SALVO
	return {"hit":hit_any,"kill":kills>0,"kills":kills,"weak":critical,"damage":dealt,"end":end+Layout.offset(origin)}

static func tick_fields(a,g:Dictionary,nav:Space,dt:float) -> void:
	for list in [g.traces,g.fallen]:
		for i in range(list.size()-1,-1,-1):
			list[i].left-=dt
			if list[i].left<=0:list.remove_at(i)
	var burning:Dictionary={}
	for i in range(g.fires.size()-1,-1,-1):
		var fire:Dictionary=g.fires[i]
		fire.t+=dt
		if fire.t+0.00001>=fire.pulses+1:
			fire.pulses+=1
			for m in g.enemies:
				if m.entry<=0 and m.hp>0 and m.pos.distance_to(fire.pos)<fire.radius and Space.clear(fire.pos,m.pos,nav.solids):
					burning[m.id]=m
		if fire.pulses==3:g.fires.remove_at(i)
	for m in burning.values():
		if m.burn<=0:
			strike(a,m,4,"self")
			m.burn=0.98
