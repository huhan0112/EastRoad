extends RefCounted
## 离车计时只用模拟时钟。事件的物品白名单和离车清单都要通过，任务件和装备不会被选中。
const C := preload("res://escape/rules.gd")
const Inv := preload("res://escape/inventory.gd")
const Intel := preload("res://escape/atlas/intel.gd")
const ORDINARY := ["scrap","cloth","food","water","hide","herb","bolt","tool","gear"]

static func at_bike(r: Dictionary) -> bool:
	return r.mode=="ride" or (r.mode=="foot" and absf(r.foot)<=C.NEAR_BIKE)

static func window(r: Dictionary) -> float:
	return C.RISK_WINDOW + (C.LOCK_BONUS if r.vehicle.locked else 0.0) + (25 if "siren" in r.fits else 0)

static func snapshot(r: Dictionary) -> void:
	var v: Dictionary = r.vehicle
	v.near=false
	v.manifest=[]
	if r.rack:
		for it in r.cargo: v.manifest.append({"id":it.id,"kind":it.kind,"n":it.n})
	v.at={"node":r.world.node,"edge":r.world.edge.duplicate(),"offset":r.world.offset}
	v.away=0.0
	v.alarm=0.0
	v.event="none"
	v.next_check=C.RISK_AFTER
	v.departure=int(v.get("departure",0))+1
	v.loss=""
	v.cool_until=v.get("cool_until",0.0)
	v.risk_site=nearest_site(r)

static func nearest_site(r:Dictionary) -> String:
	if r.mode=="inside": return r.get("site","clinic")
	var pair:Array=r.world.edge
	if pair.size()==2:
		return pair[1] if r.world.offset>r.world.nodes[pair[0]].links[pair[1]]*0.5 else pair[0]
	return r.world.node

static func _steal(r: Dictionary) -> String:
	var v: Dictionary=r.vehicle
	if v.locked and "siren" in r.fits: return "警报响起，来人空手逃走"
	if r.rack and not v.locked:
		for kind in ORDINARY:
			for saved in v.manifest:
				if saved.kind!=kind: continue
				var it:=Inv.find_item(r.cargo,saved.id)
				if it.is_empty() or it.kind!=kind: continue
				it.n-=1
				if it.n==0: r.cargo.erase(it)
				return "车边失窃 · "+Inv.title(kind)+" ×1"
	var old:float=r.dur
	# 上锁可以挡住翻包。车轮有实物损坏，但不会把正常车辆锁死在原地。
	r.dur=maxf(minf(old,1.0),old-(4.0 if v.locked else 12.0))
	return ("车锁挡住了偷窃" if v.locked else "车轮受损")+" · 车况 −%d"%roundi(old-r.dur)

static func restore(r:Dictionary) -> void:
	var v:Dictionary=r.vehicle
	v.merge({"away":0.0,"cool_until":0.0,"manifest":[],"departure":0,
		"risk_site":r.world.node,"event":"none","alarm":0.0,"loss":"","locked":false,
		"near":at_bike(r),"next_check":C.RISK_AFTER})
	if v.has("risk_bucket"):
		v.next_check=maxf(C.RISK_AFTER, C.RISK_AFTER+(floorf((v.away-C.RISK_AFTER)/C.RISK_INTERVAL)+1)*C.RISK_INTERVAL)
		v.erase("risk_bucket")

static func chance(r:Dictionary) -> float:
	var site:String=nearest_site(r) if at_bike(r) or r.mode=="inside" else r.vehicle.get("risk_site",r.world.node)
	var rate:float=C.RISK_CHANCE[Intel.risk(site)]
	if r.vehicle.locked: rate*=0.75
	if "siren" in r.fits: rate*=0.45
	if "guard2" in r.fits: rate*=0.7
	if "guard3" in r.fits: rate*=0.6
	return rate

static func roll(r:Dictionary,at:float) -> float:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([r.get("seed",0),"bike",r.vehicle.departure,roundi(at)])
	return rng.randf()

static func tick(r: Dictionary, dt: float) -> String:
	var v: Dictionary=r.vehicle
	if not v.has("next_check"): restore(r)
	if v.event=="alarm":
		if at_bike(r) and r.time<=v.alarm:
			v.away=0.0
			v.event="safe"
			v.loss=""
			v.cool_until=r.time+C.RISK_COOLDOWN
			return "赶走了翻找车包的人 · 物资完好"
		if r.time>=v.alarm:
			v.loss=_steal(r)
			v.event="safe" if v.locked and "siren" in r.fits else "lost"
			v.cool_until=r.time+C.RISK_COOLDOWN
			if v.event=="lost": r.losses=int(r.get("losses",0))+1
			return v.loss
	if at_bike(r):
		v.away=0.0
		return ""
	v.away+=dt
	if v.event!="none" or v.away<C.RISK_SAFE: return ""
	while v.away+0.00001>=v.next_check:
		var at:float=v.next_check
		v.next_check+=C.RISK_INTERVAL
		var t:float=r.time-(v.away-at)
		if t<v.cool_until or (r.mode!="inside" and absf(r.foot)<C.RISK_DISTANCE): continue
		if roll(r,at)<chance(r):
			v.alarm=t+window(r)
			v.event="alarm"
			return "车边有人！%d 秒内回到车旁可赶走他"%roundi(window(r))
	return ""
