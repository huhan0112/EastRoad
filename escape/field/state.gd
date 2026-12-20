extends RefCounted
## Derived UI values only. Never tick a second clock or run a full atlas search
## in the paint loop. The current planned edge already stores its route length.
const I=preload("res://escape/inventory.gd")
const O=preload("res://escape/outfit.gd")
const W=preload("res://escape/workshop.gd")
const C=preload("res://escape/rules.gd")
const Intel=preload("res://escape/atlas/intel.gd")
const Guard=preload("res://escape/guard/loadout.gd")
const Salvage=preload("res://escape/salvage.gd")
const Layout=preload("res://escape/clinic/layout.gd")
const Halls=preload("res://escape/clinic/halls.gd")
const Space=preload("res://escape/clinic/spatial.gd")
const Sight=preload("res://escape/clinic/sight.gd")
var _route_key:=0
var _landmarks:Dictionary={}
var _path_key:=0
var _path:Array=[]

static func health_warning(r:Dictionary)->bool:
	var fraction:float=r.hp/maxf(1.0,r.max_hp)
	return fraction<=0.25 or (r.get("critical",false) and fraction<=0.30)

static func treatment(r:Dictionary)->Dictionary:
	if r.hp<=0 or r.sleep>0:return {}
	var best:Dictionary={}
	for n in mini(5,r.quick.size()):
		var id:String=r.quick[n]
		if id not in I.QUICK:continue
		var heal:int=I.restore_amount(r,id) if id in ["herb","med"] else I.VITALS.get(id,{}).get("hp",0)
		if heal<=0 or I.count(r.bag,id)<=0:continue
		heal=mini(heal,ceili(r.max_hp-r.hp))
		if heal<=best.get("hp",0):continue
		best={"key":id,"slot":n,"name":I.title(id),"hp":heal}
	return best

static func hands(t:float) -> Vector3:
	var h:=C.hour(t)
	return Vector3(fposmod(h,12.0)*PI/6.,fposmod(h,1.0)*TAU,fposmod(h*60.0,1.0)*TAU)

static func dial_angle(v:float,cap:float)->float:
	return deg_to_rad(140.0+260.0*clampf(v/maxf(1,cap),0,1))

static func speed_scale(r:Dictionary)->int:
	var reach:float=C.SPRINT+5+W.DRIVE_SPRINT[W.rank_of(r,1)]
	return maxi(40,ceili(reach/10.0)*10)

static func cycle(a)->Dictionary:
	var r:Dictionary=a.r
	var stop:bool=r.speed==0.0
	var ratio:=clampf(r.dur/maxf(1,r.max_dur),0,1)
	var cap:=speed_scale(r)
	var near:bool=a.near_bike()
	var turn:bool=stop and r.mode=="ride" and a._allowed("turn")
	if turn and not a.at_horizon():
		var choices:Array=a.atlas._options(r.world,-r.world.dir)
		turn=choices.any(func(site):return not a.atlas.is_swallowed(r.world,site,r.time))
	return {"speed":r.speed,"stop":stop,"walk":r.mode=="foot","scale":cap,"angle":dial_angle(r.speed,cap),
		"condition":ratio,"near":near,"direction":0 if near else (-1 if r.foot>0 else 1),
		"distance":absf(r.foot),"turn":turn,"lock":r.vehicle.locked,
		"forward":a.ride_forward_key(),"brake":a.ride_brake_key(),"service":stop and near and a._allowed("bike")}

static func arrow(a)->Dictionary:
	var r:Dictionary=a.r
	var bow:=I.weapon(r)
	var valid:bool=not bow.is_empty()
	var loan:bool=valid and Guard.supply(r)
	var loading:bool=valid and r.reload>0 and r.load_dur>0 and r.load_id==bow.id
	var progress:float=clampf(1.0-r.reload/maxf(.001,r.load_dur),0,1) if loading else 0.0
	return {"bow":bow,"armed":valid,"loaded":a.arrow_loaded(),"reserve":a.arrow_reserve_text() if valid else "",
		"loading":loading,"progress":progress,"loan":loan,"practice":valid and not loan and (r.practice>0 or bow.get("practice",false)),
		"fast":"fast" in r.fits or "快机" in bow.get("mods",[])}

static func vehicle(r:Dictionary)->String:
	var v:Dictionary=r.vehicle
	var safe:=maxf(v.get("cool_until",0)-r.time,C.RISK_SAFE-v.away)
	match v.event:
		"alarm":return "车边有人  "+C.remain(v.alarm-r.time)
		"safe":return "车边已脱险"
		"lost":return "车辆受损" if "车况" in v.loss else "车边失窃"
	return ("车边安全  "+C.remain(safe)) if safe>0 else ("车已上锁 · 留意动静" if v.locked else "未上锁 · 留意车边")

func route(a)->Dictionary:
	var r:Dictionary=a.r
	var w:Dictionary=r.world
	var east:bool=w.dir>0
	var node:String=a.atlas.near(w,0.022)
	var parked:bool=r.mode=="foot" or r.speed==0
	var result:={"label":"第一章   /   第一次逃亡","title":"沿公路向东" if east else "沿公路向西","sub":"沿途调查路标",
		"east":east,"target":"","meters":-1.0,"progress":0.0,"parked":false,"blocked":false,"lane":0.0,"tally":Vector2i.ZERO}
	if a.at_horizon() and (east or r.gate_m>0):
		result.title="第一章出口" if east else "返回末班客车"
		result.sub="核对出口路牌" if a.exit_requirement()!="" else ("按 E 查看结算" if a.at_gate() and east else "还需骑行  "+C.distance(C.GATE_METERS-r.gate_m if east else r.gate_m))
		result.progress=clampf(r.gate_m/C.GATE_METERS,0,1)
		return result
	var next:String=a.atlas._next(w)
	var blocked:bool=w.blocked or (next in w.nodes and a.atlas.is_swallowed(w,next,r.time))
	if blocked:
		result.title="黑雾封路"
		result.sub="Tab 重新选路" if r.map else "停车后掉头"
		result.blocked=true
		return result
	if parked and node!="" and node in w.nodes and Intel.state(w,node)>=Intel.FOUND and not r.protected:
		result.parked=true
		result.progress=1.0
		result.target=node
		result.title=("搜索" if r.mode=="foot" else "抵达")+w.nodes[node].name
		result.tally=Salvage.progress(r,node)
		result.sub="已搜物资   %d / %d"%[result.tally.x,result.tally.y] if result.tally.y else ("下车探索" if r.mode=="ride" else "步行调查")
		return result
	if next=="":
		result.title="选择下一站" if r.map else ("调查路牌" if node=="fork" else "沿途寻找路标")
		result.sub="Tab  查看地图" if r.map else "停车靠近目标"
		return result
	if next not in w.nodes or (w.edge.is_empty() and not Intel.may_ride(w,w.node,next)):
		result.title="路线待确认"
		result.sub="Tab 重新选路" if r.map else "靠近路标调查"
		return result
	# The paper always identifies the *next* destination. The distance is
	# along the current road, including branch length, in metres exactly once.
	var km:float=a.atlas._distance(w,next)
	if not is_finite(km) or km<0:
		result.title="路线待确认"
		result.sub="重新选路"
		return result
	var known:bool=Intel.state(w,next)>=Intel.FOUND
	if not known:
		if w.signed:result.sub="前路尚未探明"
		return result
	result.target=next
	result.label="第一章   /   下一站"
	result.title="前往"+w.nodes[next].name
	var meters:float=maxf(0.0,km*1000.0-r.foot*w.dir)
	result.meters=meters
	result.sub=("还需骑行  " if r.mode=="ride" else "沿途距离  ")+C.distance(meters)
	var other:String=w.node if w.edge.is_empty() else w.edge[0 if east else 1]
	result.lane=clampf((w.nodes[next].lane-w.nodes[other].lane)*0.1,-1,1)
	if not w.edge.is_empty():
		var distance:float=w.nodes[w.edge[0]].links[w.edge[1]]
		result.progress=clampf(1.0-km/maxf(0.001,distance),0,1)
	return result

func known_routes(a)->Dictionary:
	# Reuse the same plan for material sources and pins. A moving bicycle can
	# refresh once per second. Route changes are always visible immediately.
	var w:Dictionary=a.r.world
	var key:=hash([a.r.id,w.dir,w.path,w.edge,w.node,w.blocked,w.signed,int(a.r.time),a.cruise_speed(),w.get("known",{}),w.get("roads",{})])
	if _route_key!=key:
		_landmarks=a.atlas.plans(w,a.r.time,a.cruise_speed())
		_route_key=key
	return _landmarks

func landmark(a,id:String)->Array:
	var w:Dictionary=a.r.world
	known_routes(a)
	if not _landmarks.has(id):return ["Tab" if a.r.map else "",w.nodes[id].name+" · 路线尚未探明"]
	var leg:Dictionary=_landmarks[id]
	if leg.error!="":return ["Tab" if a.r.map else "",w.nodes[id].name+" · "+leg.error]
	if not is_finite(leg.km):return ["Tab",w.nodes[id].name+" · 请重新选路"]
	return ["Tab" if not is_finite(a.point_m(id)) else a.ride_forward_key(),w.nodes[id].name+"   "+C.distance(leg.km*1000.0)]

func retreat(a,b:Dictionary)->Dictionary:
	var f:Dictionary=b.levels[b.floor-1]
	var nav:Space=a.current_room()._geometry(f)
	var choices:Array=[]
	if b.floor==2:choices.append(["楼梯",b.stairs])
	else:
		for k in ["west","side"]:
			var pt:=Layout.exit_pos(k)+Vector2(28 if k=="west" else -28,0)
			if k==b.entry or Sight.explored(f,pt) or Sight.visible(b,nav,pt):
				choices.append(["西门" if k=="west" else "侧门",pt])
	var id:=hash([a.r.id,a.r.site,b.floor,f.revision,b.entry,Vector2i(b.pos/16),choices])
	if id!=_path_key or _path.is_empty():
		_path_key=id
		_path=[]
		var best:=INF
		for opt in choices:
			var seconds:float=nav.travel(b.pos,opt[1])
			if seconds>=best:continue
			var route_points:=nav.path(b.pos,opt[1])
			if route_points.is_empty():
				var copy:=f.duplicate(true)
				for d in copy.doors:d.open=true
				var step:=Space.new()
				step.prepare(copy)
				route_points=step.path(b.pos,opt[1])
			var pixels:=0.0
			for j in range(1,route_points.size()):pixels+=route_points[j-1].distance_to(route_points[j])
			var meters:=maxf(0.0,pixels/Layout.SCALE)
			best=seconds
			_path=[opt[0],opt[1],meters]
	if _path.is_empty():return {}
	return {"name":_path[0],"pt":_path[1],"meters":_path[2]}

func building(a)->Dictionary:
	var r:Dictionary=a.r
	var b:Dictionary=a.active_floor()
	var f:Dictionary=b.levels[b.floor-1]
	var g:Dictionary=r.guard
	var title:String="搜索可用物资"
	var tally:=Salvage.progress(r,r.site,b.floor)
	var busy:=Guard.supply(r)
	var special:bool=a.guard.eligible(a) and g.visit!="refused"
	if busy:title="守住留观区门"
	elif special and g.phase=="prep":title="布置防线后拉闸"
	elif special and g.phase=="ready":
		var visible:=Sight.visible(b,a.clinic._geometry(f),Guard.LIN)
		title="询问护工小林" if visible else "找到求救的护工"
	elif special and g.phase=="done" and not g.box.is_empty():title="取回署名箱物资"
	elif r.site=="clinic" and (r.step=="extract" or a.count("bandage")):title="带着敷料撤离"
	elif r.site=="clinic" and r.npc.accepted and r.npc.status=="active":title="寻找密封敷料"
	elif r.step=="stairs" and b.floor==1:title="寻找上楼的楼梯"
	elif tally.x>=tally.y:title="本层已搜完"
	elif b.floor==2:title="搜索二楼物资"
	var heading:String=Halls.NAMES[r.site]+"   /   %dF    "%b.floor+Halls.room(b)
	var back:=retreat(a,b)
	var eta:float=a.current_room().return_seconds(b)+absf(r.foot)/maxf(.1,C.FOOT_WALK*I.speed_factor(r,false)*O.walk(r))
	return {"title":title,"heading":heading,"tally":tally,"mission":busy,"eligible":special,"back":back,
		"vehicle":vehicle(r),"eta":C.remain(eta),"body":b,"detail":a.room_prompt()}

func capture(a)->Dictionary:
	var r:Dictionary=a.r
	var low:=health_warning(r)
	var indoor:bool=a.inside()
	var options:Array=a.interactions()
	var info:={"low":low,"heal":treatment(r) if low else {},"time":hands(r.time),"arrow":arrow(a),"options":options,
		"alarm":r.vehicle.event=="alarm","fog":not r.protected and (a.eta_here()<110+r.warning or a.fog_dist()<C.FRONT),
		"inside":indoor,"cycle":{},"route":{},"room":{}}
	if indoor:info.room=building(a)
	else:
		info.cycle=cycle(a)
		info.route=route(a)
	return info
