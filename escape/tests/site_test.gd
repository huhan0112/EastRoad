extends SceneTree
## Headless contract for the two large interiors added in 0.11.
const Halls = preload("res://escape/clinic/halls.gd")
const Clinic = preload("res://escape/clinic.gd")
const Sites = preload("res://escape/sites.gd")

const Space=preload("res://escape/clinic/spatial.gd")

func validate_floor(c:RefCounted,b:Dictionary,f:Dictionary) -> void:
	var geo:=Space.new()
	geo.prepare(f)
	check(geo.free_at(b.stairs),"stairs free "+b.site)
	for m in f.mobs:
		check(geo.free_at(m.pos) and geo.free_at(m.patrol),"patrol "+b.site+str(m.home))
	for door in f.doors: door.open=true
	f.revision+=1
	geo.prepare(f)
	b.floor=f.id
	for box in f.boxes:
		var found:=false
		for other in f.boxes:
			if box.id!=other.id: check(not box.rect.intersects(other.rect),"overlap "+box.id)
		for prop in f.props:
			check(not box.rect.intersects(Rect2(prop[1],prop[2],prop[3],prop[4])),"prop collision "+box.id)
		for wall in f.walls: check(not box.rect.intersects(wall),"wall collision "+box.id)
		check(not Halls.L.stair_rect(b).intersects(box.rect),"stair collision "+box.id)
		for d in [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP]:
			b.pos=box.rect.get_center()+d*68.0
			if geo.free_at(b.pos) and c.prompt(b).get("id")==box.id and not geo.path(b.stairs,b.pos).is_empty():
				found=true
				break
		check(found,"reachable prompt "+box.id)

var checks := 0
var failures := 0

func check(ok:bool, message:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 20: push_error("site: "+message)

func _initialize() -> void:
	for id in ["clinic","east","depot"]:
		for seed in range(20):
			var c:=Clinic.new()
			var b:Dictionary=Halls.make(id,seed) if id!="clinic" else c.generate(seed)
			if id=="clinic": b.site="clinic"
			check(b.site==id,"site id "+id)
			check(b.levels.size()==2,"two floors "+id)
			check(b.levels[0].boxes.size()==6 and b.levels[1].boxes.size()==6,"search points "+id)
			check(b.levels[0].mobs.size()>=2 and b.levels[1].mobs.size()>=1,"threats "+id)
			c.enter(b,"west")
			check(b.floor==1 and b.entry=="west" and b.pos.distance_to(Halls.L.exit_pos("west"))<90,"west entrance "+id)
			check(c.return_seconds(b)>=0,"return estimate "+id)
			var ids:={}
			for box in c.boxes(b):
				check(not ids.has(box.id),"unique box "+box.id)
				ids[box.id]=true
				check(box.floor in [1,2] and box.seconds>0,"box metadata "+box.id)
			for door in ["west","side"]:
				c.enter(b,door)
				check(b.entry==door,"door entry "+id+" "+door)
				check(c.prompt(b).is_empty() or c.prompt(b).type in ["exit","stairs","box","door","trap"],"prompt contract "+id)
			check(ids.size()==12,"enough search points "+id)
			for f in b.levels: validate_floor(c,b,f)
	check(ResourceLoader.exists("res://escape/art/station12.png"),"clean station art imported")
	check(ResourceLoader.exists("res://escape/art/depot12.png"),"clean depot art imported")
	print("SITE checks=%d failures=%d"%[checks,failures])
	quit(1 if failures>0 or checks==0 else 0)
