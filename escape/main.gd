extends "res://escape/hud.gd"

func game_draw() -> void:
	if inside():
		var room = current_room()
		var floor := active_floor()
		room.draw(u,floor,actors,r.look,mouse,not move_vec().is_zero_approx(),equipped(),s.reduced,guard.paint_world.bind(self,u),{"worn":r.worn,"fits":r.fits,"bow":Inv.weapon(r),"loaded":arrow_loaded()>0,"kick":r.recoil/0.22})
		for drop in r.ground:
			if not drop.get("indoor",false) or drop.items.is_empty() or not room.visible_drop(floor,drop): continue
			var at:Vector2=hero_pos()+drop.pos-floor.pos
			var close:bool=room.visible_drop(floor,drop,true)
			var mark:=U.MINT if close else U.GOLD
			var shift:=Vector2(0,-46) if floor.pos.distance_to(drop.pos)<38 else Vector2.ZERO
			u.glow(at,Vector2(92,60),Color(mark,0.50))
			u.line(at+Vector2(0,6),at+shift,mark,2)
			u.cut(Rect2(at+shift-Vector2(18,18),Vector2(36,36)),U.PANEL,mark)
			u.icon(drop.items[0].kind,Rect2(at+shift-Vector2(14,14),Vector2(28,28)))
	else: road_view()
	draw_feedback()
	hud()
	if layer!="":
		u.dim(0.34)
		match layer:
			"bag","search":
				if layer=="bag" and not rack_open:
					book.equipment(self)
				else:
					bag.draw(u,r,_bag_context())
				if layer=="search" and r.protected and r.step in ["open_water","return"]:
					var label:="水已入包 · 取走材料后关闭搜索" if r.step=="open_water" else "按 B 收起背包，回到车旁"
					u.txt(label,214,632,15,U.GOLD,772,1,true)
			"map": atlas.draw(u,r.world,r.time,ride_speed(),_map_ctx())
			"floor":
				current_room().draw_map(u,active_floor())
				u.txt(FieldState.vehicle(r)+"   ·   世界时间继续    /    Esc 暂停",240,596,13,U.GOLD,709,1)
			"bike": _bike_view()
			"junction": _junction_view()
			"door": _door_view()
			"npc": _npc_view()
			"guard": guard.draw(self,u)
			"chapter": _chapter_view()

		if layer in ["search","map"] and not r.protected:
			u.txt("时间仍在流逝    /    Esc 暂停",829,640,13,U.SOFT,344,2)
	if layer=="" and not paused and confirm=="": crosshair()

func _bike_view() -> void:
	if bike_tab in ["storage","sleep"]:
		book.bind(self)
		book.header(1)
		book.panel_left(1)
		book._cycle()
		u.dim(.64)
		u.reset()
		u.panel(Rect2(42,85,1118,532),"车边整理" if bike_tab=="storage" else "避风休息","自行车    /    停车服务",false)
		u.button("book_back",Rect2(1030,100,106,39),"返回改装")
		u.cut(Rect2(67,185,341,209),Color("17292f"),U.LINE)
		actors.paint(self,Vector2(233,374),r.look,{"mode":"park","scale":1.39,"rack":r.rack,"cargo":not r.cargo.is_empty(),"t":r.time,"fits":r.fits,"worn":r.worn})
		u.txt("自行车    Lv. %02d"%Workshop.level(r),86,415,21,U.PAPER,221)
		u.txt("已上锁" if r.vehicle.locked else "未上锁",294,419,14,U.GOLD,98,2)
		u.txt("车况   %d / %d"%[ceili(r.dur),r.max_dur],87,462,16,U.PAPER,298)
		u.bar(Rect2(87,500,300,6),r.dur/maxf(r.max_dur,1),U.MINT)
		u.button("unlock_vehicle" if r.vehicle.locked else "lock_vehicle",Rect2(78,541,310,45),"解开车锁" if r.vehicle.locked else "锁上自行车")
		if bike_tab=="storage":_storage_view()
		else:
			_shelter_view()
			_rest_view()
		u.txt("时间流逝中   /   Esc 暂停",842,638,14,U.GOLD,312,2)
	else:book.crafting(self)

func _storage_view() -> void:
	var x:=443
	var haul:Dictionary=r.last_haul
	u.txt("最近一次撤离",x,180,20,U.PAPER,260,0,true)
	if haul.has("items"):
		u.txt(Halls.NAMES[haul.site]+"   ·   用时 "+C.remain(haul.seconds)+"   ·   搜索 %d   ·   损失 %d"%[haul.searches,haul.losses],x,221,15,U.MINT,667)
		u.para(Salvage.manifest(haul.items,10),Rect2(x,259,665,83),15,U.PAPER)
		if haul.loss: u.txt(haul.loss,x,342,13,U.RED,654)
	else:
		u.txt("从建筑带回的物资、用时和车边损失会记录在这里。",x,252,15,U.SOFT,646)
	u.line(Vector2(x,379),Vector2(1115,379))
	var grid:=Inv.grid("cargo",r)
	u.txt("货架   %d / %d 格     %.1f / %.1f kg"%[Inv.used(r.cargo),grid.x*grid.y,Inv.weight(r.cargo),r.cargo_cap] if r.rack else "先在部件升级中安装简易货架",x,401,17,U.PAPER,660,0,true)
	u.para("只卸下改装材料。随身保留饮食、药品、武器、防具、弩箭和任务件。",Rect2(x,452,672,77),15,U.SOFT)
	u.button("unload",Rect2(x,541,236,45),"一键卸材料","primary",r.rack)
	u.button("manage_cargo",Rect2(690,541,212,45),"转移物品","normal",r.rack)
	u.button("unmount" if r.rack else "rack",Rect2(914,541,207,45),"拆下简易货架" if r.rack else "去安装货架","normal",Workshop.rank_of(r,2)<=1)

func _junction_view() -> void:
	u.reset()
	u.pic("fork",Rect2(0,0,1200,675),Color("a5a0a0"))
	u.dim(0.44)
	u.cut(Rect2(130,112,940,452),Color("0a1822ed"),Color("73837d"),10)
	u.box(Rect2(166,151,52,3),U.GOLD)
	u.txt("岔路口",166,176,18,U.GOLD,150,0,true)
	u.txt("主路继续向东",166,214,31,U.PAPER,380,0,true)
	u.para("旧渡口从侧堤分出，路牌指向南侧的旧河床。主路不会掉头，过场结束后继续向右骑行即可。",Rect2(166,278,390,112),18,U.PAPER)
	u.line(Vector2(166,415),Vector2(1012,415),U.LINE)
	var origin:=Vector2(656,384)
	u.line(origin,origin+Vector2(300,0),U.MINT,8)
	u.line(origin,origin+Vector2(-78,108),Color("a88670"),5)
	u.line(origin+Vector2(220,-9),origin+Vector2(300,0),U.MINT,3)
	u.line(origin+Vector2(-48,72),origin+Vector2(-78,108),Color("a88670"),2)
	u.txt("主路 · 向右",842,347,16,U.MINT,150,1,true)
	u.txt("旧渡口 · 侧堤支线",560,525,14,Color("d3a37d"),210,1)
	u.txt("过场说明",166,452,14,U.SOFT,120,0,true)
	u.txt("这一段路线只改变呈现方式，不会改变已确认的距离和物资。",286,452,14,U.SOFT,680)
	u.button("junction_continue",Rect2(782,493,232,47),"E   继续向右","primary")
	u.txt("也可以按 D 或 Enter 继续",786,552,13,U.SOFT,226,1)

func _shelter_view() -> void:
	u.line(Vector2(688,177),Vector2(688,588))
	u.txt("休息方式",442,184,17,U.PAPER,222,0,true)
	var text:="不用寻找屋檐。停车并回到自行车旁即可休息，车就是移动避风点。屋檐地点会更安静，车边短休会提示可能被动静提前惊醒。"
	u.para(text,Rect2(442,231,215,145),15,U.SOFT)
	u.txt("车边遇袭风险",442,387,14,U.SOFT,218)
	u.txt("每分钟 %.1f%%"%(Vehicle.chance(r)*100),442,421,16,U.GOLD,216,0,true)
	u.txt("提示",442,470,14,U.SOFT,218)
	u.para("野外可以先休息 15 分钟。上锁和防盗改装能降低车边风险。",Rect2(442,501,215,92),14,U.MINT)

func _door_view() -> void:
	var site:String=r.get("site","clinic")
	var art_key:String="clinic" if site=="clinic" else ("station" if site=="east" else "depot")
	u.panel(Rect2(200,112,800,443),Halls.NAMES.get(site,"建筑"),"西门" if r.door=="west" else "侧门")
	u.icon(art_key,Rect2(234,222,297,195))
	u.txt("两层   /   有活动声",573,209,19,U.GOLD,370)
	u.txt("距黑雾吞噬   "+C.remain(eta_here()),574,251,16,U.PAPER,364)
	var hint:String={"clinic":"二楼药房 · 密封敷料","east":"行李、路单和调度柜","depot":"工具、轴承和安保柜"}.get(site,"可能找到补给与升级材料")
	u.txt(hint,575,290,15,U.SOFT,364)
	var icons:Array={"clinic":["med","tool","bandage"],"east":["water","food","paper"],"depot":["tool","gear","bearing"]}.get(site,["med","tool","scrap"])
	for i in 3: u.icon(icons[i],Rect2(574+i*64,326,48,48))
	var tally:=Salvage.progress(r,site,1)+Salvage.progress(r,site,2)
	u.txt("楼内已搜 %d/%d   ·   个人战力 %d   ·   货架留在车旁"%[tally.x,tally.y,Inv.power(r)],236,422,16,U.PAPER,723)
	if not equipped(): u.txt("！尚未装备武器",575,384,15,U.RED,342)
	u.button("bag",Rect2(235,476,210,44),"检查随身物品")
	u.button("enter",Rect2(658,476,303,44),"E   进入"+Halls.NAMES.get(site,"建筑"),"primary")

func _chapter_view() -> void:
	u.reset()
	var report:Dictionary=r.chapter_result if not r.chapter_result.is_empty() else chapter_summary()
	if r.chapter_complete:
		u.pic("ridgepost",Rect2(0,0,1200,675))
		draw_texture_rect(u.smooth,Rect2(1200,0,-684,675),false,Color("050e18e8"))
		u.cut(Rect2(685,86,454,504),Color("0c1923e9"),Color("788b83"))
		u.box(Rect2(717,120,47,3),U.GOLD)
		u.txt("第一章已完成     /     章节过渡",718,143,15,U.GOLD,386,0,true)
		u.txt("山脊之后",714,185,40,U.PAPER,385,0,true)
		u.para(chapter_epilogue(report),Rect2(718,266,385,92),18,U.PAPER)
		u.line(Vector2(718,350),Vector2(1104,350))
		u.txt("第二章尚未开放",718,376,17,U.MINT,382,0,true)
		u.para("第一章的物资、装备与路线已保存。你可以回到公路继续探索。",Rect2(718,415,383,76),14,U.SOFT)
		u.button("chapter_back",Rect2(718,511,190,46),"返回第一章")
		u.button("chapter_home",Rect2(921,511,182,46),"保存并回首页","primary")
		return
	u.pic("ridgepost",Rect2(0,0,1200,675))
	u.dim(0.50)
	u.panel(Rect2(58,60,1084,555),"第一章   /   此行结算","远东公路 · 查看结算期间，时间与黑雾暂停",false)
	u.txt("第一次逃亡",92,153,26,U.PAPER,405,0,true)
	u.txt("骑行 %.2f km    ·    耗时 %s"%[report.distance/1000.0,C.remain(report.elapsed)],94,202,15,U.SOFT,382)
	var rows:=[["搜索完成","%d 个容器"%report.searches],["击杀","%d 只"%report.kills],
		["个人战力","%d   /   穿戴 %d 件"%[report.power,report.gear]],
		["自行车","车况 %d / %d"%[roundi(report.dur),roundi(report.max_dur)]],
		["整车状态",("有货架" if report.rack else "无货架")+"  ·  %d 项改装"%report.upgrades],
		["车边损失","%d 次"%report.losses if report.losses else "无损失"]]
	for i in rows.size():
		var y:=253+i*38
		u.txt(rows[i][0],93,y,14,U.SOFT,134)
		u.txt(rows[i][1],225,y,15,U.PAPER,239,2,true)
		u.line(Vector2(94,y+29),Vector2(464,y+29),U.LINE)
	if report.losses and report.loss: u.txt("最近一次  "+report.loss,94,485,13,U.RED,372)
	u.line(Vector2(494,153),Vector2(494,503))
	var manifest:Dictionary=report.items
	var ids:Array=manifest.keys()
	var pages:=maxi(1,ceili(ids.size()/12.0))
	var index:=clampi(result_page,0,pages-1)
	u.txt("带回物资   ·   %d 种"%ids.size(),528,159,18,U.MINT,312,0,true)
	if pages>1:
		u.button("results_prev",Rect2(938,147,47,37),"‹","quiet",index>0)
		u.txt("%d/%d"%[index+1,pages],985,156,14,U.PAPER,66,1)
		u.button("results_next",Rect2(1051,147,47,37),"›","quiet",index<pages-1)
	for n in 12:
		var j:=index*12+n
		if j>=ids.size(): break
		var id:String=ids[j]
		var pos:=Vector2(528+n%3*193,206+floori(n/3.0)*69)
		u.cut(Rect2(pos,Vector2(185,62)),Color("1a2c35"),U.LINE,4)
		u.icon(id,Rect2(pos+Vector2(7,7),Vector2(47,47)))
		u.txt(Inv.title(id),pos.x+61,pos.y+8,14,U.PAPER,116)
		u.txt("× %d"%manifest[id],pos.x+61,pos.y+34,13,U.GOLD,116,0,true)
	if ids.is_empty(): u.txt("这次轻装抵达",528,257,16,U.SOFT,442)
	var clues:Array=report.get("clues",[])
	u.txt("本轮确认线索",529,492,13,U.SOFT,561)
	if clues.is_empty():
		u.txt("还没有留下地点线索 · 继续探索可在旅途手记中回看",529,514,12,U.SOFT,561)
	else:
		for i in mini(3,clues.size()): u.txt("· "+str(clues[i]),529,514+i*16,12,U.PAPER,561)
	u.button("chapter_back",Rect2(92,560,370,48),"掉头 · 回客车继续探索")
	u.button("chapter_continue",Rect2(528,560,570,48),"E    完成第一章，进入下一章过渡","primary")

func _npc_view() -> void:
	var npc:Dictionary=r.npc
	u.panel(Rect2(131,102,938,486),npc.name+"   ·   "+npc.job,"%s    /    好感 %d"%[npc.faction,npc.favor])
	u.cut(Rect2(164,196,250,254),Color("20343c"),U.LINE)
	actors.portrait(self,Rect2(168,201,242,249),npc.look,"smile" if npc.status=="done" else "tired")
	u.txt("最后一包敷料",451,202,23,U.GOLD,553)
	var words:="我把急救包落在楼上了。西门还开着，别让雾堵了退路。有人在等这包敷料，我不敢再上去一次。"
	match npc.status:
		"active": words="二楼药柜旁有扇窗。听见抓门声就走。"
		"ready": words="你找到了？他们还在等，我可以用水和弩箭换。"
		"done": words="谢谢。拿着，东边的路还长。"
		"lost": words="我听说你用掉那包敷料了。希望它救了你。"
	u.para(words,Rect2(453,254,555,112),17,U.PAPER)
	if not npc.status in ["lost","done"]:
		u.icon("bandage",Rect2(451,368,50,50))
		u.txt("×1    →",508,380,16,U.SOFT,86)
		u.icon("water",Rect2(600,368,44,48))
		u.txt("×2",651,380,16,U.MINT,49)
		u.icon("bolt",Rect2(719,368,46,48))
		u.txt("×4      好感 +5",775,380,16,U.MINT,211)
	u.txt("零钱 %d   ·   饮水库存 %d"%[r.credits,npc.stock],169,466,14,U.SOFT,340)
	if count("watch")>0: u.button("sell_watch",Rect2(812,455,216,39),"出售怀表   +45 零钱","selected")
	if npc.status=="fresh": u.button("accept",Rect2(165,515,181,44),"我去找","primary")
	elif npc.status in ["active","ready"]: u.button("deliver",Rect2(165,515,181,44),"交付敷料" if count("bandage") else "需随身携带敷料","primary",count("bandage")>0)
	u.button("buy_water",Rect2(361,515,220,44),"换点水   −%d"%r.price,"normal",npc.stock>0 and r.credits>=r.price)
	u.button("gift",Rect2(596,515,205,44),"赠送兽皮  ×1","normal",count("hide")>0)
	u.button("decline",Rect2(816,515,211,44),"我得先走")


func _rest_view() -> void:
	var plan:=rest_plan(rest_minutes)
	var x:=720
	u.txt("避风小睡",x,182,21,U.PAPER,172)
	u.txt(C.FATIGUE[C.fatigue_stage(r.fatigue)],x+170,188,14,U.GOLD,186,2,true)
	for i in 3:
		var minutes:int=[15,30,60][i]
		u.button("rest%d"%minutes,Rect2(x+i*122,226,111,41),"%d 分钟"%minutes,"selected" if minutes==rest_minutes else "normal")
	var lines:=[["预计醒来",plan.time],["疲劳恢复","%.0f → %.0f  (−%.0f)"%[r.fatigue,r.fatigue-plan.restore,plan.restore]],
		["饥渴消耗","水分 −%.1f   饱食 −%.1f"%[plan.water,plan.food]],["醒来距黑雾",C.remain(plan.margin)]]
	for i in lines.size():
		u.txt(lines[i][0],x,287+36*i,14,U.SOFT,127)
		u.txt(lines[i][1],x+127,287+36*i,15,U.MINT if i==1 else U.PAPER,229,2,true)
	var shelter:String=plan.get("shelter","")
	var text:String=shelter+" · 可能提前惊醒" if plan.risk else "屋檐内休息安全，按 E 可随时醒来"
	u.para(plan.reason if plan.reason else text,Rect2(x,446,356,60),15,U.RED if plan.reason else (U.GOLD if plan.risk else U.SOFT))
	u.button("nap",Rect2(x,514,356,45),"开始休息" if not plan.reason else "暂不能休息","primary",plan.reason=="")
