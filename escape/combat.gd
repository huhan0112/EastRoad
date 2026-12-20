extends "res://escape/journey.gd"
## Pursuit distance is measured in metres. The same pose drives the renderer and hit test.
func spawn_foe(kind:int,meters:float) -> void:
	r.foe_serial+=1
	r.foes.append({"kind":kind,"hp":C.FOE_HP[kind],"gap":meters,"id":r.foe_serial,
		"clock":0.0,"wind":0.0,"hurt":0.0,"strike":0.0,"escape":0.0,"dead":-1.0,
		"recede":0.0,"wait":1.6+r.foes.size()*1.2,"error":0.0,"impact":false,"passes":0})
	if kind==1: sound.cue("crow")
	elif not r.protected: sound.cue("growl")

func count_foes() -> int:
	var n:=0
	for f in r.foes:
		if f.hp>0: n+=1
	return n

func hero_pos() -> Vector2:
	if inside(): return current_room().screen_pos(active_floor())
	return C.GROUND+Vector2(0,-79 if r.mode=="foot" else -95)

func foe_pos(f:Dictionary) -> Vector2:
	var gap:float=f.gap
	var z:float=0.0
	if f.strike>0: z=sin(PI*clampf((0.56-f.strike)/0.56,0.0,1.0))
	var x:float=C.GROUND.x-gap*C.PPM*r.world.dir
	var y:float=C.GROUND.y-38.0-(12.0 if f.id%2==0 else -7.0)
	if f.kind==1: y=194+sin(f.clock*3.7)*24-minf(115.0,maxf(0.0,f.gap-29)*14)
	if f.wind>0: x-=sin(PI*f.wind/0.64)*13*r.world.dir
	if f.kind==0:
		y-=z*30
		x=lerpf(x,C.GROUND.x+f.error*r.world.dir,z)
	else:
		x=lerpf(x,C.GROUND.x+f.error*r.world.dir,z)
		y=lerpf(y,C.GROUND.y-81,z)
	if f.hurt>0: x-=18*sin(f.hurt/0.29*PI)*r.world.dir
	return Vector2(x,y)

func _attack(f:Dictionary,dt:float,speed:float) -> void:
	var k:int=f.kind
	var relative:float=speed-C.FOE_SPEED[k]
	f.wait-=dt
	if f.strike>0:
		var old:float=f.strike
		f.strike=maxf(0,f.strike-dt)
		if old>0.28 and f.strike<=0.28 and not f.impact:
			f.impact=true
			if absf(f.error)<47.0 and r.dodge<=0:
				r.attacks_hit+=1
				damage(C.DAMAGE[k],"腐鸦俯冲" if k else "雾犬扑咬")
			elif is_game:
				battle_text.append({"text":"避开","time":0.73,"pos":hero_pos()-Vector2(0,74),"col":U.MINT})
		if f.strike<=0:
			f.passes+=1
			if k==1: f.recede=3.6
			else: f.gap+=2.4
		return
	if f.wind>0:
		f.wind=maxf(0,f.wind-dt)
		if f.wind<=0:
			f.strike=0.56
			f.impact=false
		return
	if f.hurt>0 or f.wait>0 or f.gap>(19.0 if k else 12.0) or f.recede>0: return
	r.opportunities+=1
	f.wind=0.64
	f.wait=C.INTERVAL[k]/C.factor(relative,C.FREQ)
	# Resolve a random telegraphed landing location ONCE, before contact.
	var accuracy:float=clampf(C.ACCURACY[k]*C.factor(relative,C.AIM),0.12,1)
	f.error=combat_rng.randf_range(-47.0,47.0)/accuracy
	r.random_state=combat_rng.state
	sound.cue("crow" if k else "growl")

func hunt(dt:float,travel_speed:float) -> void:
	if inside(): return
	if not r.protected:
		r.attack_clock-=dt*(C.SLEEP_HUNT if r.sleep>0 else 1.0)
		if r.attack_clock<=0 and count_foes()==0:
			r.encounters+=1
			var bird:bool=r.encounters%3==2
			spawn_foe(1 if bird else 0,34.0)
			if r.encounters%3==0: spawn_foe(0,41.0)
			r.attack_clock=C.RESPAWN+combat_rng.randf_range(-20,28)
			r.random_state=combat_rng.state
			notice("附近传来异响",2.4)
			r.sleep=0.0
	var living:=count_foes()
	for i in range(r.foes.size()-1,-1,-1):
		var f:Dictionary=r.foes[i]
		if f.hp<=0: continue
		f.clock+=dt
		f.hurt=maxf(0,f.hurt-dt)
		f.recede=maxf(0,f.recede-dt)
		var k:int=f.kind
		var target:=8.7 if k==0 else 13.0
		if living>1 and f.id%2==0: target+=11.7
		var relative:float=travel_speed-C.FOE_SPEED[k]
		if f.recede>0: relative=travel_speed+13.0
		f.gap=maxf(target,f.gap+relative*dt/3.6)
		if f.gap<target+0.01: f.gap=target+maxf(0.0,sin(f.clock*4.1))*0.04
		if r.protected and (r.step not in ["escape","drop"] or r.kills<1):
			f.gap=minf(f.gap,30.5)
		if f.gap>35.0: f.escape+=dt
		else: f.escape=0.0
		if f.escape>=5.0 or (k==1 and f.passes>=3 and f.recede>0 and f.gap>31):
			r.foes.remove_at(i)
			living-=1
			event_log("周围恢复了安静")
			continue
		if not r.protected or r.step in ["aim","reload","finish","drop","escape"]:
			_attack(f,dt,travel_speed)
			if not is_game: return

func game_dodge() -> void:
	if r.dodge_cd>0: notice("还没站稳");return
	if r.sta<Inv.Outfit.dodge(r): notice("体力不足，先松开加速");return
	r.sta-=Inv.Outfit.dodge(r)
	r.dodge=0.34
	r.dodge_cd=1.3
	sound.cue("snap")

func _find_bolt() -> Dictionary:
	for it in r.bag:
		if it.kind=="bolt" and it.n>0: return it
	return {}

func reserve() -> int: return count("bolt")+r.practice

func arrow_loaded() -> int:
	var gun:=Inv.weapon(r)
	if gun.is_empty():return 0
	if Guard.supply(r):return r.guard.loaded if gun.id==r.guard.bow_id else 0
	return gun.loaded

func arrow_reserve_text() -> String:
	return "∞" if Guard.supply(r) and equipped() else str(reserve())

func load_time() -> float:
	var seconds:=Inv.reload_time(r)
	if Guard.supply(r):
		seconds=maxf(0.45,seconds*pow(0.85,r.guard.cards.get("fast",0)))
	return seconds

func reload_bow() -> void:
	if not equipped():
		notice("先用滚轮切回轻弩" if r.equip else ("按 B 选择并装备轻弩" if count("bow") else "需要先找到武器"))
		return
	if r.reload>0 or r.guard.phase in ["choice","settle"]:return
	Guard.sync_weapon(r)
	if arrow_loaded()>0:notice("弩槽已有一支箭");return
	if not Guard.supply(r) and reserve()<=0:
		notice("侧翻车上还有练习箭，按 E 补取" if r.protected else "无备用箭，去附近的箱子找找")
		return
	r.load_dur=load_time()
	r.reload=r.load_dur
	r.load_id=Inv.weapon(r).id
	sound.cue("reload")

func load_tick(dt:float) -> void:
	Guard.sync_weapon(r)
	var mission:=Guard.supply(r)
	var automatic:bool=mission and layer=="" and "fire" in held and equipped() and r.guard.phase not in ["settle","choice"]
	if automatic and r.reload<=0 and not arrow_loaded():reload_bow()
	if r.reload>0:
		r.reload=maxf(0,r.reload-dt)
		if r.reload>0:return
		var weapon:=Inv.weapon(r)
		if weapon.get("id",-1)!=r.load_id or arrow_loaded():return
		if mission:
			r.guard.loaded=1
		else:
			if count("bolt")>0:
				if Inv.exchange(r,{"bolt":1},[])!="":return
			elif r.practice>0:
				r.practice-=1
				weapon["practice"]=true
			else:
				notice("无备用箭")
				return
			weapon.loaded=1
			if r.step=="reload":step_to("finish" if r.hits>0 else "aim")
			if not has("loaded"):fact("loaded");lesson("reload")
		pending_save=true
	if automatic and arrow_loaded():fire()

func _ray(origin:Vector2,dir:Vector2) -> Dictionary:
	var d:=1500.0
	var index:=-1
	var is_weak:=false
	for i in r.foes.size():
		var f:Dictionary=r.foes[i]
		if f.hp<=0: continue
		var center:=foe_pos(f)
		var wh:=Vector2(71,40) if not f.kind else Vector2(56,42)
		var diff:=center-origin
		var along:=diff.dot(dir)
		if along<0 or along>=d: continue
		var closest:=origin+dir*along
		if ((closest-center)/wh).length_squared()>1.0: continue
		d=along
		index=i
		var head:=center+Vector2(42*r.world.dir,-10) if not f.kind else center+Vector2(27*r.world.dir,-3)
		is_weak=absf((head-origin).cross(dir))<=12.5 and (mouse-head).length()<=27.0
	return {"index":index,"weak":is_weak,"end":origin+dir*d}

func fire() -> void:
	if not equipped():
		if r.took_bow: notice("当前空手 · 滚轮切回轻弩" if r.equip else "尚未装备 · 按 B 选择轻弩")
		return
	if r.reload>0: return
	var gun:=Inv.weapon(r)
	Guard.sync_weapon(r)
	if r.guard.phase in ["choice","settle"]:return
	if not arrow_loaded():
		if Guard.supply(r):reload_bow();return
		if reserve()>0: notice("弩槽空了，按 R 装填",1.7)
		else: notice("侧翻车还有练习箭，按 E 补取" if r.protected else "无备用箭 · 搜索沿途物资箱")
		return
	var start:=hero_pos()
	var direction:=start.direction_to(mouse)
	if direction.is_zero_approx(): return
	# Spread is angular, the reticle stays under the pointer and never snaps to an enemy.
	var spread:=Inv.spread(r,"steady" in held,start.distance_to(mouse))
	direction=direction.rotated(combat_rng.randf_range(-spread,spread))
	r.random_state=combat_rng.state
	if Guard.supply(r):r.guard.loaded=0
	else:
		gun.loaded=0
		gun.erase("practice")
	r.shot_count+=1
	r.recoil=0.22
	sound.cue("bow")
	var hit:=false
	var kill:=false
	var critical:=false
	var kills_this_shot:=1
	var shown_damage:=-1.0
	var dmg:=Inv.damage(gun,r)
	var weak_factor:=Inv.Outfit.multiplier(r)
	var end:Vector2
	if inside():
		var combined:bool=Guard.here(r) and (Guard.supply(r) or not r.guard.enemies.is_empty())
		var out:Dictionary=Guard.shoot(self,direction,dmg,weak_factor) if combined else current_room().shoot(active_floor(),start+direction*1200,dmg,weak_factor)
		hit=out.hit
		kill=out.kill
		critical=out.weak
		end=out.end
		kills_this_shot=out.get("kills",1)
		shown_damage=out.get("damage",-1.0)
		if kill and not combined and Salvage.record_kill(r,active_floor(),out):
			notice("雾犬倒下 · 靠近遗物按 E 拾取",2.8)
	else:
		var out:=_ray(start,direction)
		hit=out.index>=0
		end=out.end
		critical=out.weak
		if hit:
			var f:Dictionary=r.foes[out.index]
			f.hp-=dmg*(weak_factor if critical else 1.0)
			f.hurt=0.29
			f.wind=0.0
			f.strike=0.0
			f.wait=maxf(f.wait,0.58)
			kill=f.hp<=0
			if kill:
				f.dead=0.0
				if r.protected and not has("first_drop"):
					r.ground.append({"id":"first","d":-minf(f.gap,11.4)*r.world.dir,"items":[Inv.make(r,"hide")],"title":"雾犬 · 兽皮"})
				else:
					var trophy: String="herb" if f.kind else "hide"
					r.ground.append({"id":"kill%d"%f.id,"d":-f.gap*r.world.dir+r.foot,"items":[Inv.make(r,trophy),Inv.make(r,"bolt",2)],"title":"散落的物资"})
	if hit:
		r.hits+=1
		sound.cue("hit")
		battle_text.append({"text":("弱点  " if critical else "")+"−%d"%roundi(shown_damage if shown_damage>=0 else dmg*(weak_factor if critical else 1.0)),"pos":end-Vector2(18,64),"col":U.GOLD if critical else U.PAPER,"time":0.9})
		if r.hits==5:
			notice("射击熟练 · 本轮装填时间缩短 5%",5)
			event_log("累计命中 5 次，装填时间缩短 5%。")
		if kill:
			r.kills+=kills_this_shot
			r.awards.kill=1
			event_log("击杀 · 累计 %d"%r.kills)
	if trace: print("SHOT ",r.shot_count," hit=",hit," weak=",critical," kills=",r.kills," arrows=",reserve())
	last_shot={"from":start,"to":end,"t":r.time,"hit":hit}
	if r.protected and r.step in ["aim","finish","reload"]:
		if r.kills>=1:
			step_to("drop")
			_remove_practice()
		else:
			step_to("reload")
			if r.shot_count==1: say("（拉开弩弦，再来一箭。）","alert")
	elif not has("loaded") and not Guard.supply(r): lesson("reload")
	if Guard.supply(r) and "fire" in held:reload_bow()
	pending_save=true

func _remove_practice() -> void:
	r.practice=0
	for it in r.equip:
		if it.get("practice",false):
			it.loaded=0
			it.erase("practice")

func cleared() -> void:
	if r.step!="escape" or count_foes()>0: return
	_remove_practice()
	step_to("stop_water")
	say("（总算能喘口气了。）","tired")
	say("（嘴里全是沙。前面那辆车里会有水吗？）","tired")
	sound.cue("notice")

func drop_in_reach(spot:Dictionary) -> bool:
	if spot.get("indoor",false)!=inside() or spot.items.is_empty(): return false
	if inside(): return current_room().visible_drop(active_floor(),spot,true)
	return absf(spot.d-r.foot)<=C.PICK_RANGE

func recover_drop(index:int) -> void:
	if index<0 or index>=r.ground.size(): return
	var spot:Dictionary=r.ground[index]
	if not drop_in_reach(spot) or r.looted.get(spot.id,"")=="taken": return
	var before:={}
	for it in r.bag: before[it.id]=it.n
	var err:=Inv.give(r,spot.items)
	var picked:Array=spot.items.duplicate()
	if err!="":
		# A large trophy need not prevent taking an arrow into an existing stack.
		picked.clear()
		for it in spot.items.duplicate():
			var reason:=Inv.give(r,[it])
			if reason=="": picked.append(it)
			else: err=reason
		if picked.is_empty():
			notice(err)
			return
	for it in picked:
		spot.items.erase(it)
		if not spot.get("personal",false) and not String(spot.id).begins_with("drop"):
			var ids:=[]
			for slot_item in r.bag:
				if slot_item.kind==it.kind and slot_item.n>before.get(slot_item.id,0):
					ids.append(slot_item.id)
			Salvage.acquired(r,ids,it.kind,it.n)
		reward(it.kind,it.n)
	if spot.id=="first":
		fact("first_drop")
		step_to("escape")
	if spot.items.is_empty():
		if String(spot.id).begins_with("indoor_"): r.looted[spot.id]="taken"
		r.ground.remove_at(index)
	else:
		notice("部分拾取 · "+err)
	cleared()
	save_now()
