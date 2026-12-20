extends RefCounted
const L = preload("res://escape/ledger.gd")
const U = preload("res://escape/ui.gd")
const WORDS := ["性别","脸型","肤色","发型","发色","眼睛","外套"]
const MARKS := ["修理工","装配工","猎手","观察员","搜寻者","搬运工"]
const EMBLEMS := [4,5,0,1,6,7]
const HINT := ["比别人多修一截链条。","能让旧车再多背一些。","下一箭，往往更快。","习惯等一个破绽。","指尖能摸到夹层。","已经走惯了负重的路。"]

static func elapsed(seconds: float) -> String:
	var n:=int(seconds)
	return "%02d:%02d:%02d"%[n/3600,n/60%60,n%60]

func draw(a,u) -> void:
	var t:float=0.0 if u.reduced else u.t
	var dead:bool=a.page=="death"
	u.pic("woods" if dead else "dusk",Rect2(0,0,1200,675))
	if not dead:
		var fire:=Vector2(748,553)
		u.glow(fire,Vector2(145,112),Color(1.0,0.41,0.05,0.33+0.12*sin(t*11.1)))
		for i in 12:
			var q:=fposmod(t*(0.36+0.08*(i%4))+i*0.291,1.0)
			var pt:=fire+Vector2(sin(i*83.1+q*4)*11+q*q*35,-q*(72+i%5*7))
			u.box(Rect2(pt.round(),Vector2(2,2 if i%4 else 4)),Color(1,0.63+0.2*sin(i*15),0.23,(1.0-q)*0.68))
		for i in 4:
			u.glow(Vector2(fposmod(i*141-t*8,1330)-100,267+sin(i*24.1+t*0.14)*62),Vector2(475,72),Color(0.65,0.73,0.82,0.083))
	if a.page=="home":
		_home(a,u)
		return
	u.dim(0.52 if not dead else 0.32)
	match a.page:
		"slots": _slots(a,u)
		"offers": _offers(a,u)
		"look": _look(a,u)
		"death": _death(a,u)
		"talents": _talents(a,u)

func _home(a,u) -> void:
	u.c.draw_texture_rect(u.smooth,Rect2(0,0,636,675),false,Color("05131cc9"))
	u.box(Rect2(68,82,31,3),U.GOLD)
	u.txt("E A S T   R O A D",111,74,13,Color("ffda9b"),166,0,true)
	u.pic("wordmark",Rect2(46,103,486,109),Color("020814af"))
	u.pic("wordmark",Rect2(44,99,486,109),Color("fff1d8"))
	u.txt("第 一 次 逃 亡",70,223,17,Color("ffcd88"),230,0,true)
	var live:bool=not a.p.is_empty() and not a.p.run.is_empty()
	var memorial:bool=not a.p.is_empty() and not a.p.receipt.is_empty()
	var options: Array=[]
	if live: options.append(["resume","继续旅程",a.p.run.name+"  /  "+a.p.run.place])
	options.append(["new","新旅程",""])
	if memorial: options.append(["talents","永久天赋","余烬  %d"%a.p.embers])
	options.append_array([["slots","档案",""],["settings","设置",""],["quit","退出",""]])
	# 续档信息单独占一行，长姓名和地点仍属于同一个点击区。
	var extra:int=u.px(14)+10 if live else 0
	var top:=(317 if options.size()<=5 else 287)-floori(extra*0.5)
	var menu:=Rect2(65,top,312,options.size()*51+extra)
	for i in options.size():
		var it:Array=options[i]
		var r:=Rect2(65,top+i*51+(extra if i>0 else 0),312,44)
		var area:=r
		if it[0]=="resume":
			area.size=Vector2(maxf(312,48+u.measure(it[2],u.px(14))),44+extra)
		var hot:bool=u.hit(it[0],area)
		var on:bool=hot or (u.focus=="" and i==0 and not menu.has_point(u.mouse))
		if on:
			u.c.draw_texture_rect(u.smooth,r,false,Color("ffbd64ea"))
			u.box(Rect2(r.position,Vector2(4,44)),Color("ffda92"))
			u.txt("›",r.position.x+13,r.position.y+4,23,U.INK)
		else: u.box(Rect2(r.position+Vector2(2,20),Vector2(4,4)),Color("a18d71"))
		u.txt(it[1],r.position.x+32,r.position.y+9,18,Color("141f20") if on else Color("eee6d5"),120,0,true)
		if it[0]=="resume":
			u.txt(it[2],r.position.x+32,r.end.y+2,14,Color("fff2d4"),area.size.x-40)
		elif it[2]!="":
			u.txt(it[2],r.position.x+156,r.position.y+12,14,Color("fff2d4"),145,2)
	u.txt("0.12.0    /    Windows 试玩版",67,631,12,Color("afb7b7"),275)
	if not a.p.is_empty():
		u.txt("档案  0%d"%a.slot,998,630,13,U.PAPER,140,2)

func _slots(a,u) -> void:
	u.panel(Rect2(80,92,1040,480),"选择档案","三个独立的旅程")
	for i in 3:
		var d:Dictionary=a.profiles[i]
		var live:bool=not d.is_empty() and not d.run.is_empty()
		var damaged:bool=a.ledger.blocked.has(i+1)
		var y:=174+i*115
		u.cut(Rect2(107,y,986,102),Color("1b2d35"),U.LINE)
		u.txt("0%d"%(i+1),133,y+31,25,U.GOLD)
		u.line(Vector2(188,y+19),Vector2(188,y+82))
		var x:=201
		if not d.is_empty() and not d.appearance.is_empty():
			a.actors.portrait(u.c,Rect2(x,y+9,80,84),d.appearance)
			x+=92
		if live:
			u.txt(d.run.name,x,y+16,18,U.PAPER,565-x,0,true)
			u.txt(d.run.place,x,y+57,14,U.SOFT,548-x)
			u.txt("世界 %06d"%(d.run.seed%1000000),576,y+20,14,U.SOFT,142,2)
			u.txt("存活 "+elapsed(d.run.time),552,y+57,14,U.SOFT,166,2)
			u.button("pick:%d"%i,Rect2(740,y+29,82,44),"继续","primary")
			u.button("fresh:%d"%i,Rect2(834,y+29,122,44),"结束旅程","normal")
		else:
			var title: String="档案损坏 · 保留原件" if damaged else ("空档" if d.is_empty() else (d.draft if d.draft!="" else "尚未启程"))
			var past:bool=not d.is_empty() and not d.receipt.is_empty()
			var info_width:=(616 if past else 744)-x
			u.txt(title,x,y+16,18,U.PAPER,info_width,0,true)
			var note:String="历经 %d 次死亡   ·   余烬 %d"%[d.settled.size(),d.embers] if past else ("创建后固定三组特质" if d.is_empty() else "候选已保存")
			if not damaged: u.txt(note,x,y+57,14,U.SOFT,info_width)
			if past: u.button("memo:%d"%i,Rect2(636,y+29,122,44),"上次回执")
			if not damaged: u.button("pick:%d"%i,Rect2(770,y+29,186,44),"开始新旅程" if past else "开始第一趟旅程","primary" if i==a.slot-1 else "normal")
		if not d.is_empty():
			u.button("delete:%d"%i,Rect2(978,y+29,88,44),"删除","danger")
	u.txt("安全退出会保留当前位置。结束旅程将清空本轮，永久成长仍保留。",112,532,13,U.SOFT,944)

func _offers(a,u) -> void:
	u.panel(Rect2(31,76,1138,520),"这次，你擅长什么？","选择后锁定本轮特质")
	for i in 3:
		var traits:Array=a.p.offers[i]
		var j:int=traits[0]
		var x:=60+i*365
		var rect:=Rect2(x,162,350,374)
		var hot:bool=u.hit("picktrait:%d"%i,rect)
		u.cut(rect,Color("20363e") if hot else Color("1a2b34"),U.GOLD if hot else U.LINE)
		u.glow(Vector2(x+281,223),Vector2(144,125),Color("ffae5233"))
		u.icon("talent%d"%EMBLEMS[j],Rect2(x+249,190,64,64))
		u.txt("0%d"%(i+1),x+22,185,13,U.GOLD)
		u.txt(MARKS[j],x+22,214,25,U.PAPER,201)
		u.txt(HINT[j],x+22,262,13,U.SOFT,300)
		u.line(Vector2(x+20,302),Vector2(x+330,302))
		for k in 3:
			var trait_data:Array=(L.POS if k<2 else L.NEG)[traits[k]]
			var col:=U.MINT if k<2 else U.RED
			var y:=317+k*47
			u.txt("＋" if k<2 else "－",x+14,y+5,14,col)
			u.txt(trait_data[0],x+37,y+4,15,col,48,0,true)
			u.txt(trait_data[1],x+94,y+5,14,U.PAPER,241)
		u.button("trait:%d"%i,Rect2(x+20,471,310,43),"选择这组","primary" if hot or i==0 else "normal")
	u.txt("每组有两项优势和一项代价。返回或改名不会改变候选。",60,554,14,U.SOFT,1080)

func _look(a,u) -> void:
	u.panel(Rect2(64,38,1072,599),"上路之前","外貌可改，特质已固定")
	var v:Dictionary=a.p.appearance
	var opts:Dictionary=a.actors.options()
	var keys:=opts.keys()
	u.cut(Rect2(92,123,444,427),Color("1c3039"),U.LINE)
	u.pic("highway",Rect2(94,125,440,247),Color("928b90"))
	u.box(Rect2(94,125,440,247),Color("0c1e2940"))
	a.actors.portrait(u.c,Rect2(183,125,260,247),v)
	u.line(Vector2(93,372),Vector2(534,372),U.GOLD)
	u.txt("骑行预览",113,388,13,U.SOFT,126)
	a.actors.paint(u.c,Vector2(321,534),v,{"mode":"ride","phase":0.0 if u.reduced else u.t*3.0,"t":u.t,"speed":12,"scale":0.9})
	u.txt("姓名",584,139,15,U.SOFT,84)
	var i:=0
	for key in keys:
		var y:=184+i*51
		u.txt(WORDS[i],584,y+10,15,U.SOFT,84)
		u.button("prev:"+key,Rect2(695,y,54,41),"‹")
		u.txt(opts[key][v[key]],757,y+9,16,U.PAPER,251,1,true)
		u.button("next:"+key,Rect2(1016,y,54,41),"›")
		i+=1
	u.line(Vector2(584,550),Vector2(1070,550))
	u.button("random",Rect2(92,568,140,45),"随机外貌")
	u.button("preset",Rect2(244,568,140,45),"保存预设")
	u.button("loadpreset",Rect2(396,568,140,45),"读取预设","normal",not a.p.presets.is_empty())
	var offer:Array=a.p.offers[a.p.selected]
	u.txt(MARKS[offer[0]],584,579,16,U.GOLD,210)
	u.button("begin",Rect2(828,568,242,45),"出发    ›","primary")


func _death(a,u) -> void:
	var d:Dictionary=a.p.receipt
	u.cut(Rect2(116,85,968,504),Color("0c181ff5"),Color("715c4e"),12)
	u.box(Rect2(144,85,78,3),U.RED)
	u.txt("旅程止于"+d.place,157,124,30,U.PAPER,436)
	u.txt("%s  ·  世界 %06d"%[d.name,d.seed%1000000],159,184,16,U.SOFT,432)
	u.txt("死因   "+d.cause,159,228,19,U.RED,415)
	if not d.look.is_empty(): a.actors.portrait(u.c,Rect2(171,274,167,167),d.look,"hurt")
	for i in 4:
		var y:=282+i*41
		u.txt(["存活","骑行","击杀","遗失"][i],370,y,14,U.SOFT,74)
		u.txt([elapsed(d.get("time",0)),"%.2f km"%(d.get("meters",0.0)/1000),"%d 只"%d.get("kills",0),"%d 件 / 组"%d.get("lost",0)][i],437,y,15,U.PAPER,128,2)
	u.line(Vector2(611,129),Vector2(611,456))
	u.icon("ember",Rect2(665,124,61,63))
	u.txt("余烬  +%d"%d.total,744,135,28,U.GOLD,276)
	var row:=0
	for id in d.awards:
		u.txt(L.AWARD.get(id,"旅程"),678,211+row*40,16,U.PAPER,211)
		u.txt("+%d"%d.awards[id],901,210+row*40,17,U.GOLD,120,2,true)
		row+=1
	u.line(Vector2(678,425),Vector2(1022,425))
	u.txt("档案余额",678,442,15,U.SOFT,200)
	u.txt("%d"%a.p.embers,901,439,18,U.GOLD,120,2)
	u.txt("人、车和物资留在了雾里。",158,514,15,U.SOFT,432)
	u.button("home",Rect2(753,504,268,48),"回到首页    ›","primary")

func _talents(a,u) -> void:
	u.panel(Rect2(88,43,1024,589),"永久天赋","余烬  %d"%a.p.embers)
	var idx:int=a.talent
	for i in 6:
		var x:=187+i*164
		u.txt(L.TALENTS[2*i][0],x-58,141,17,U.PAPER,116,1,true)
		var link:=U.GOLD if i*2 in a.p.talents else U.LINE
		u.line(Vector2(x,249),Vector2(x,269),link,2)
		u.line(Vector2(x,303),Vector2(x,350),link,2)
		for j in 2:
			var k:=i*2+j
			var y:=200+128*j
			var r:=Rect2(x-41,y-10,82,75)
			var used:bool=k in a.p.talents
			var locked:bool=j==1 and not k-1 in a.p.talents
			var hot:bool=u.hit("node:%d"%k,r.grow(6))
			var col:=U.GOLD if idx==k or hot else (U.MINT if used else U.LINE)
			u.cut(r,Color("253d40") if used else Color("17252d"),col,9)
			if idx==k: u.glow(r.get_center(),Vector2(143,143),Color("ffbe6433"))
			u.icon("talent%d"%k,r.grow(-10),Color("777878") if locked else Color.WHITE)
			u.txt(L.TALENTS[k][1]+("  1/1" if used else "  0/1"),x-71,y+75,13,U.MINT if used else U.SOFT,142,1)
	u.line(Vector2(128,456),Vector2(1072,456))
	var cost:=3 if idx%2==0 else 6
	var owned:bool=idx in a.p.talents
	var lock:bool=idx%2==1 and not idx-1 in a.p.talents
	u.txt(L.TALENTS[idx][1]+"    ·    "+L.TALENTS[idx][2],136,481,18,U.PAPER,612,0,true)
	var msg: String="已习得" if owned else ("需先习得「%s」"%L.TALENTS[idx-1][1] if lock else ("本轮结束后可学习" if not a.p.run.is_empty() else ("余烬不足" if cost>a.p.embers else "下次出发时生效")))
	u.txt(msg,136,530,15,U.MINT if owned else U.SOFT,586)
	u.button("buy",Rect2(813,485,248,50),"学习   ·   %d 余烬"%cost,"primary",not lock and not owned and a.p.embers>=cost and a.p.run.is_empty())
	u.txt("首层需要 3 余烬，进阶需要 6 余烬。",136,582,13,U.SOFT,720)

func confirm(a,u) -> void:
	u.reset()
	u.dim(0.7)
	var title: String
	var desc: String
	var yes: String
	var warning:=false
	match a.confirm:
		"abandon":
			title="结束「%s」的旅程？"%a.p.run.name
			desc="本轮地图、装备、车辆和关系永久清空。\n放弃不会获得余烬，下次仍用这三组候选。"
			yes="放弃本轮"
			warning=true
		"delete":
			title="彻底删除档案 0%d「%s」？"%[a.slot,a.p.draft if a.p.draft!="" else "尚未启程"]
			desc="当前旅程、余烬、已学天赋和外貌预设\n都将随档案永久删除。此操作无法撤销。"
			yes="删除整个档案"
			warning=true
		"buy":
			title="学习「%s」？"%L.TALENTS[a.talent][1]
			desc="%s。\n花费 %d 余烬，确认后永久生效。"%[L.TALENTS[a.talent][2],3 if a.talent%2==0 else 6]
			yes="确认学习"
		"trait":
			title="选择「%s」？"%MARKS[a.p.offers[a.chosen][0]]
			desc="确认后，本轮特质固定。\n接下来可以取名和调整外貌。"
			yes="确定选择"
		_:
			title=a.confirm_data[0]
			desc=a.confirm_data[1]
			yes=a.confirm_data[2]
	var width:=clampf(ceilf(u.measure(title,u.px(23),true)),496,680)
	var x:=600-width*0.5
	u.cut(Rect2(x-34,200,width+68,275),U.PANEL,U.RED if warning else U.GOLD,9)
	u.txt(title,x,230,23,U.PAPER,width)
	u.para(desc,Rect2(x,282,width,96),16,U.SOFT)
	u.button("no",Rect2(x,395,width*0.5-12,45),"取消","selected" if warning else "normal")
	u.button("yes",Rect2(612,395,width*0.5-12,45),yes,"danger" if warning else "primary")
