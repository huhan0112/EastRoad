extends SceneTree
const Atlas = preload("res://escape/atlas.gd")
const Intel = preload("res://escape/atlas/intel.gd")
const C = preload("res://escape/rules.gd")
var atlas := Atlas.new()
var count := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	count+=1
	if not ok:
		failures+=1
		if failures<=16: push_error(label)

func reach(w: Dictionary, id: String) -> bool:
	if atlas.select(w,id,250,C.CRUISE)!="": return false
	for j in w.path.size()+1:
		var step:=atlas.advance(w,10.0,250)
		if step.get("arrived","")==id: return true
	return false

func run(seed_value:int) -> bool:
	var w:=atlas.generate(seed_value)
	var label:="%d / "%seed_value
	check(w.known.size()==1 and w.roads.is_empty(),label+"initial privacy")
	atlas.advance(w,0.776,110)
	check(w.nodes.shop.seen and w.nodes.parts.seen and not w.nodes.fork.seen,label+"trunk without branch reveal")
	check(not "trader" in atlas.plans(w,110,C.CRUISE),label+"no remote preview")
	var fresh:=Intel.read_sign(w)
	check(w.options.size()==4 and fresh.size()==4,label+"four fork options")
	check(Intel.state(w,"short")==Intel.HEARD and Intel.state(w,"house")==Intel.UNKNOWN and Intel.state(w,"trader")==Intel.FOUND,label+"distinct grades")
	for hidden in ["clinic","horizon","span","depot","ridge","east"]:
		var before:=var_to_bytes(w)
		check(Intel.state(w,hidden)==Intel.HIDDEN and not hidden in atlas.plans(w,200,20),label+"hidden "+hidden)
		check(atlas.select(w,hidden)!="" and atlas.action(w,"node_"+hidden,0,20,{}).error!="" and before==var_to_bytes(w),label+"deep link blocked "+hidden)
	for candidate in w.options:
		check(atlas.action(w,"node_"+candidate,230,20,{}).event=="choose",label+"can preview "+candidate)
		atlas.action(w,"cancel",230,20,{})
	check(w.known.size()==8 and w.options.size()==4 and not w.nodes.fork.seen,label+"preview grants no knowledge")
	var fork:=w.duplicate(true)
	var quick:=w.duplicate(true)
	if not reach(w,"trader"): return false
	check(w.nodes.fork.seen and w.nodes.trader.seen and Intel.state(w,"clinic")==Intel.HEARD,label+"arrival shows rumour")
	check(not "ridge" in atlas.plans(w,300,C.CRUISE),label+"no second ring")
	Intel.investigate(w,"trader")
	check(Intel.state(w,"clinic")==Intel.FOUND and not w.nodes.clinic.seen,label+"npc tip")
	var reloaded:Dictionary = bytes_to_var(var_to_bytes(w))
	check(reloaded==w and reach(reloaded,"clinic"),label+"resume")
	check(Intel.state(reloaded,"clinic")==Intel.VISITED and "east" in reloaded.options,label+"arrived")
	check(reach(quick,"short") and "depot" in quick.options and not Intel.visible(quick,"clinic"),label+"different route")
	check(reach(quick,"depot") and reach(quick,"east"),label+"risk route")
	check(atlas.select(fork,"ravine",1700,C.CRUISE)!="",label+"fog")
	var next:=atlas.generate(seed_value+1,reloaded.memory)
	check(next.roads.is_empty() and not Intel.visible(next,"clinic") and not next.nodes.trader.seen,label+"forget roads")
	atlas.advance(next,0.78,99)
	Intel.read_sign(next)
	check(reach(next,"trader") and Intel.state(next,"clinic")==Intel.FOUND and not next.nodes.clinic.seen,label+"new roads old knowledge")
	# Explore from the sign through real choices. Keep one reached world per junction.
	var queue: Array = [fork]
	var visited := {}
	while not queue.is_empty():
		var branch: Dictionary = queue.pop_front()
		var here: String = branch.hub
		if here in visited: continue
		visited[here] = true
		check(branch.options.size()<=4,label+"bounded frontier "+here)
		for id in branch.options:
			if branch.nodes[id].seen or id in visited: continue
			var copy:=branch.duplicate(true)
			if reach(copy,id): queue.append(copy)
	for id in fork.nodes:
		check(id in visited or fork.nodes[id].seen,label+"reachable "+id)
	return true

func _initialize() -> void:
	for s in range(1,97):
		check(run(s),"seed %d completed"%s)
	print("DISCOVERY11 seeds=96 checks=%d failures=%d"%[count,failures])
	quit(1 if failures or count<3600 else 0)
