extends RefCounted
## Each container is rolled once. Its grade is visible on discovery, its contents
## only through the timed search. Independent streams keep old floor seeds stable.
const Inv=preload("res://escape/inventory.gd")
const Intel=preload("res://escape/atlas/intel.gd")
const TIERS:=["普通","精良","稀有","珍藏"]
const TINT:=[Color("e2d7bc"),Color("6dddba"),Color("adacff"),Color("ffc561")]
const STATES:=["未搜","搜索中","已搜索","已搜空"]
const PREMIUM:={
	"clinic_2_pharmacy":3,"east_2_radio":3,"depot_2_precise":3,"hold":3,
	"depot_2_weapon":2,"depot_2_bench":2,"depot_1_forklift":2,"clinic_1_store":2,
	"clinic_2_archive":2,"east_1_counter":2,"east_2_signal":2,"east_2_staff":2,
	"parts":1,"bench":2,"trunk":1,"locker":1,"satchel":1,"parcel":1,
	"survey":2,"valve":1,"driver":2,"shop_cold":1,"ridge":1,"ravine":1,
}
# Character gear and biome-specific loot. The early travel car remains a
# predictable source of supplies for the introductory search.
const SPECIAL:={
	"trunk":"beanie", "shop_shelf":"bar", "shop_cold":"sports", "parts":"tool",
	"bench":"oil", "locker":"glove","linen":"raincoat","parcel":"watch",
	"short":"spring","satchel":"hiker","valve":"wire","ridge":"cell",
	"survey":"goggles","driver":"chip","hold":"greaves","ravine":"fish",
	"clinic_1_cart":"gauze","clinic_1_cabinet":"pockets","clinic_1_store":"helmet",
	"clinic_1_fridge":"sports","clinic_2_archive":"goggles","clinic_2_shelf":"tonic",
	"clinic_2_trolley":"gauze","clinic_2_pharmacy":"bracer","east_1_luggage":"runner",
	"east_1_ticket":"watch","east_1_counter":"archer","east_1_kiosk":"tea",
	"east_2_locker":"hiker","east_2_radio":"chip","east_2_staff":"pockets","east_2_signal":"cell",
	"depot_1_pallet":"spring","depot_1_forklift":"helmet","depot_1_drums":"oil",
	"depot_2_precise":"plate","depot_2_weapon":"bracer","depot_2_bench":"chip",
	"depot_2_shelf":"greaves","depot_2_back":"tea"
}
const LIGHT:=["bar","fish","tea","wire","gauze","bolt","herb","oil"]
const FINE:=["glove","beanie","runner","raincoat","spring","cell","gear","tonic"]
const RARE:=["pockets","archer","hiker","helmet","chip","watch","sight"]
const EXCEPTIONAL:=["plate","bracer","goggles","greaves"]

static func rng_for(seed_value:int, key:String) -> RandomNumberGenerator:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(["salvage",seed_value,key])
	return rng

static func quality(id:String, site:String, seed_value:int) -> int:
	if id in PREMIUM: return PREMIUM[id]
	if id in ["wagon","shop"]: return 0
	var roll:=rng_for(seed_value,id).randi_range(1,100)
	var risk:=Intel.risk(site)
	if roll<=1+risk and "_2_" in id: return 3
	if roll<=4+risk*3: return 2
	if roll<=25+risk*9: return 1
	return 0

static func finish(r:Dictionary,id:String,site:String,created:bool) -> void:
	var box:Dictionary=r.boxes[id]
	box.site=site
	if not box.has("tier"): box.tier=quality(id,site,r.seed)
	if not created or id=="wagon": return
	var rng:=rng_for(r.seed,"items/"+id)
	var tier:int=box.tier
	var extra:String=SPECIAL.get(id,"")
	var pool:Array=[LIGHT,FINE,RARE,EXCEPTIONAL][tier]
	if extra=="" and (tier>0 or rng.randf()<0.12):
		extra=pool[rng.randi_range(0,pool.size()-1)]
	if extra!="" and Inv.count(box.items,extra)==0:
		box.items.append(Inv.make(r,extra,3 if extra=="bolt" else 1))
	if tier>=2 and box.items.size()<4:
		var bonus:String=pool[rng.randi_range(0,pool.size()-1)]
		if Inv.count(box.items,bonus)==0: box.items.append(Inv.make(r,bonus))
	box.count=box.items.size()

static func state(box:Dictionary) -> int:
	if box.is_empty(): return 0
	if box.items.is_empty(): return 3
	if box.done: return 2
	return 1 if box.spent>0.0 else 0

static func label(box:Dictionary) -> String:
	if box.is_empty(): return ""
	var progress:=state(box)
	if progress==3: return STATES[3]
	var tier:String=TIERS[box.get("tier",0)]
	if progress==2: return tier+" · 剩 %d 件"%box.items.size()
	if progress==1: return tier+" · %d/%d"%[box.shown,box.count]
	return tier

static func progress(r:Dictionary,site:String,level:int=-1) -> Vector2i:
	var result:=Vector2i.ZERO
	for box in r.boxes.values():
		if box.get("site","")!=site or (level>=0 and box.floor!=level): continue
		result.y+=1
		if box.done or box.items.is_empty(): result.x+=1
	return result

static func dog_loot(r:Dictionary,site:String,id:String) -> Array:
	var rng:=rng_for(r.seed,"hound/"+id)
	var risk:=Intel.risk(site)
	var items:=[Inv.make(r,"hide"),Inv.make(r,"bolt",rng.randi_range(1,3))]
	if rng.randf()<0.48: items.append(Inv.make(r,"scrap"))
	var draw:=rng.randf()
	if risk>0 and draw<(0.025 if risk==1 else 0.07):
		items.append(Inv.make(r,"bearing"))
	elif risk>0 and draw<(0.12 if risk==1 else 0.24):
		items.append(Inv.make(r,"tool"))
	elif risk>0 and draw<(0.32 if risk==1 else 0.55):
		items.append(Inv.make(r,"gear"))
	return items

static func record_kill(r:Dictionary,b:Dictionary,out:Dictionary) -> bool:
	var id:String="indoor_"+String(out.get("victim_id",""))
	if not out.get("kill",false) or id=="indoor_" or id in r.looted: return false
	for existing in r.ground:
		if existing.id==id: return false
	r.looted[id]="ground"
	r.ground.append({"id":id,"d":r.foot,"items":dog_loot(r,r.site,id),
		"title":"雾犬遗物","indoor":true,"site":r.site,
		"floor":b.floor,"pos":out.get("victim_pos",b.pos)})
	return true

static func totals(r:Dictionary,with_cargo:bool=false) -> Dictionary:
	var result:={}
	var items:Array=r.bag+r.equip+r.get("worn",[])
	if with_cargo: items+=r.cargo
	for it in items:
		result[it.kind]=int(result.get(it.kind,0))+int(it.n)
		if it.kind=="bow":
			if it.loaded and not it.get("practice",false): result.bolt=result.get("bolt",0)+1
			for k in Inv.PARTS:
				if it.has(Inv.PARTS[k]): result[k]=result.get(k,0)+1
	return result

static func manifest(tally:Dictionary,limit:int=4) -> String:
	var labels:=PackedStringArray()
	for k in tally:
		if labels.size()==limit: break
		labels.append("%s ×%d"%[Inv.title(k),tally[k]])
	if tally.size()>limit: labels.append("另 %d 种"%(tally.size()-limit))
	return "  ".join(labels) if not labels.is_empty() else "未带回新物资"

static func begin_trip(r:Dictionary) -> void:
	r.trip_loot=[]
	r.trip_start={"time":r.time,"items":totals(r),"searches":r.searches,"losses":r.get("losses",0),"found":{}}
	r.unloaded=false

static func acquired(r:Dictionary,ids:Array,kind:String,n:int) -> void:
	if r.mode!="inside" or n<=0: return
	for id in ids:
		if id not in r.trip_loot: r.trip_loot.append(id)
	if r.has("trip_start"):
		var found:Dictionary=r.trip_start.found
		found[kind]=found.get(kind,0)+n

static func end_trip(r:Dictionary) -> Dictionary:
	var start:Dictionary=r.get("trip_start",{})
	var brought:={}
	if not start.is_empty():
		var now:=totals(r)
		for kind in start.found:
			var n:=mini(start.found[kind],now.get(kind,0)-start.items.get(kind,0))
			if n>0: brought[kind]=n
	else:
		# A v0.11.0 save mid-expedition has IDs, no quantity baseline.
		for it in r.bag+r.equip+r.get("worn",[]):
			if it.id in r.trip_loot: brought[it.kind]=brought.get(it.kind,0)+it.n
	r.last_haul={"site":r.site,"seconds":maxf(0,r.time-start.get("time",r.time)),
		"items":brought,"searches":r.searches-start.get("searches",r.searches),
		"losses":r.get("losses",0)-start.get("losses",r.get("losses",0)),
		"loss":r.vehicle.get("loss",""),"shown":false,"at":r.time}
	r.erase("trip_start")
	return r.last_haul
