extends "res://escape/book/kit.gd"
const Rules=preload("res://escape/guard/loadout.gd")
const FloorArt=preload("res://escape/clinic/clinic_art.gd")
const Layout=preload("res://escape/clinic/layout.gd")
const Sight=preload("res://escape/clinic/sight.gd")
const Space=preload("res://escape/clinic/spatial.gd")
const PAPER_INK:=Color("493720")
const RED_INK:=Color("96351f")
const TEAL:=Color("10242b")
const CARDS:={"pierce":"i_tip","fork":"i_limb","fast":"i_pulley","fire":"oil","shard":"gear","duty":"i_stock","cable":"wire","brace":"i_frame","stock":"scrap","parts":"tool","charge":"bolt"}
var g:Dictionary
var b:Dictionary
var nav:Space
var offset:Vector2

func _tag(t:String,at:Vector2,w:float,col:=G) -> void:
	if at.y<112 or at.y>567 or at.x<w/2 or at.x>1200-w/2:return
	pic("ward_base_marker",Rect2(at.x-w/2,at.y-13,w,26))
	center(t,at.x,at.y,w-14,12,col,true)

func _outpost() -> void:
	if g.phase in ["done","ready","offer"]:return
	for id in g.fixed:
		var x:Dictionary=g.fixed[id]
		if not Sight.visible(b,nav,x.pos):continue
		var pos:Vector2=x.pos+offset
		var tint:=Color.WHITE if Rules.live(x) else Color("7c7067af")
		if x.flash>0:tint=Color(1.35,0.68,0.57)
		match x.type:
			"block":
				u.glow(pos+Vector2(0,6),Vector2(120,54),Color("000910d9"))
				pic("ward_barrier",Rect2(pos-Vector2(44,19),Vector2(88,38)),tint)
			"bow":
				u.glow(pos+Vector2(0,10),Vector2(110,76),Color("09141df2"))
				icon("cache_crate",Rect2(pos-Vector2(35,27),Vector2(70,57)),tint)
				u.c.draw_set_transform(pos-Vector2(0,6),x.face.angle()+PI/2,Vector2.ONE)
				icon("bow",Rect2(-29,-21,58,42),tint,true)
				u.c.draw_set_transform(Vector2.ZERO)
			"wire","spike":
				u.line(pos-Vector2(53,-4),pos+Vector2(53,4),INK,12)
				for j in 12:
					var p:=pos+Vector2(j*9-50,2*(j%2))
					if x.type=="wire":
						u.c.draw_arc(p,8,0,TAU,9,Color("a9c6bf"),1.5)
						u.line(p+Vector2(-4,-6),p+Vector2(4,6),D,2)
					else:
						u.line(p+Vector2(0,4),p-Vector2(1,8),G if x.hp>0 else L,4)
						u.box(Rect2(p-Vector2(2,9),Vector2(2,4)),tint)
		if (id=="duty" and g.phase in ["prep","break"]) or g.phase=="prep":
			_tag(Rules.MARK[id],pos+Vector2(0,-37),88,M)
		if x.type!="wire" and x.hp<Rules.HEALTH[x.type]:
			var frac:float=x.hp/Rules.HEALTH[x.type]
			u.bar(Rect2(pos+Vector2(-27,20),Vector2(54,4)),frac,M if frac>.33 else R)
	for area in g.fires:
		if not Sight.visible(b,nav,area.pos):continue
		var c:Vector2=area.pos+offset
		for i in 13:
			var p:Vector2=area.pos+Vector2.from_angle(i*2.4)*area.radius*sqrt(i/13.0)
			if not Sight.visible(b,nav,p) or not Space.clear(area.pos,p,nav.solids):continue
			p+=offset
			u.glow(p,Vector2(56,48),Color("f34d2574"))
			var h:=5 if u.reduced else 5+roundi(2*sin(u.t*14+i))
			u.box(Rect2(p.x,p.y-h,4,h+2),Color("ff9a45"))
			u.box(Rect2(p.x,p.y,2,3),P)
	for line in g.traces:
		if line.type=="main" or not Sight.visible(b,nav,line.p):continue
		var col:=M if line.type in ["bow","aide"] else G
		var to:Vector2=line.q
		if not Sight.visible(b,nav,to):to=line.p.move_toward(to,72)
		u.line(line.p+offset,to+offset,Color(col,0.78),1.5)

func _patients(active:bool) -> void:
	# Reveal only the transfer strip. No change to the fog mask / exploration,
	# no drawing of undiscovered props, loot or actors behind the ward.
	if g.sent>=3 or g.phase=="done" or (not active and not Sight.visible(b,nav,Rules.LIN) and not Sight.visible(b,nav,Rules.FROM)):return
	var slide:float=smoothstep(0,1,g.trip) if g.carrying else 0.15
	var at:Vector2=Rules.FROM.lerp(Rules.SAFE,slide)+offset
	if at.y>700 or at.y<0:return
	var bob:=0 if not g.carrying or u.reduced else roundi(2.0*sin(g.trip*PI*14))
	# The manned stretcher route has its own task light. Only bare floor tiles
	# are drawn under it, without disclosing rooms, objects or hostiles in fog.
	var start:Vector2=Rules.FROM+offset
	for j in 9:
		var x:float=start.x-105+j*52
		var q:=Rect2(x,start.y-40,51,82)
		u.box(q,Color("20373ca3") if j%2==0 else Color("1d3037a3"))
		u.box(Rect2(x,start.y+30,15,2),Color("9b814e9e"))
	u.glow(at,Vector2(338,158),Color("ffbe6160"))
	u.glow(at+Vector2(0,6),Vector2(194,65),Color("0b1216df"))
	pic("ward_stretcher",Rect2(at-Vector2(72,34)+Vector2(0,bob),Vector2(144,68)))
	pic("ward_helper",Rect2(at-Vector2(119,46)+Vector2(0,-bob),Vector2(92,92)))
	if g.carrying:
		var left:bool=g.carried_by=="lin"
		pic("ward_bearer" if left else "ward_helper",Rect2(at+Vector2(26,-46+bob),Vector2(92,92)))
		_tag("转移中  〉",at+Vector2(0,-46),98,M)

func _aide(active:bool) -> void:
	var at:Vector2=Rules.LIN+offset
	if g.phase=="done" or g.phase=="settle" or g.wave==4:
		var q:=Rules.DESK+offset
		if not Sight.visible(b,nav,Rules.DESK):return
		icon("cache_medicine" if not g.box.is_empty() else "paper",Rect2(q-Vector2(24,22),Vector2(48,44)))
		if not g.box.is_empty():_tag("署名箱",q-Vector2(0,36),87,M)
		return
	if g.lost or (g.carrying and g.carried_by=="lin") or not Sight.visible(b,nav,Rules.LIN):return
	u.glow(at+Vector2(0,8),Vector2(102,76),Color("020711db"))
	if g.down>0:
		u.c.draw_set_transform(at,PI*0.43)
		pic("ward_aide",Rect2(-49,-49,98,98),Color("da947f"))
		u.c.draw_set_transform(Vector2.ZERO)
		_tag("救援  %ds"%ceili(g.down),at+Vector2(0,-48),111,R)
	else:
		pic("ward_bearer",Rect2(at-Vector2(52,52),Vector2(104,104)))
		if active and g.medic<40:u.bar(Rect2(at.x-24,at.y+33,48,4),g.medic/40.0,M)
		if not active and b.pos.distance_to(Rules.LIN)>92 and g.visit!="refused":_tag("护工小林",at+Vector2(0,-46),96,G)

func _enemies() -> void:
	for x in g.fallen:
		if not Sight.visible(b,nav,x.pos):continue
		var q:Vector2=x.pos+offset
		u.glow(q,Vector2(82,64),Color("602c24b2"))
		if u.reduced:continue
		for i in 6:
			var pos:=q+Vector2.from_angle(1.12*i)*(0.38-float(x.left))*73.0
			u.box(Rect2(pos,Vector2(4,3)),Color("cc6043"))
	for m in g.enemies:
		if not Sight.visible(b,nav,m.pos):continue
		var q:Vector2=m.pos+offset
		if m.entry>0:
			u.c.draw_arc(q,24,0,TAU,16,Color(R,0.68),2)
			u.line(q+Vector2(0,-13),q+Vector2(0,6),R,4)
			u.box(Rect2(q.x-2,q.y+10,4,4),R)
			continue
		if m.role=="dog":
			FloorArt._dog(u,m,offset,nav,u.reduced)
			continue
		var elite:bool=m.role=="brute"
		var frame:int=6 if m.wind>0 else (int(m.step*6)%6 if m.walk and not u.reduced else 1)
		var n:float=96 if elite else 76
		if m.wind>0:
			var fraction:float=1.0-m.wind/(1.5 if elite else 0.43)
			var dist:=Space.cast(m.pos,m.face,112 if elite else 42,nav.solids)
			u.line(q,q+m.face*dist,Color("ec653a52"),30 if elite else 22)
			u.line(q,q+m.face*dist,Color("ff9c63c4"),2)
			u.c.draw_arc(q,n*.39,-PI/2,-PI/2+TAU*maxf(0.01,fraction),26,R,2)
		u.glow(q+Vector2(0,6),Vector2(97,75),Color("060a12db"))
		var tint:=Color.WHITE
		if m.hurt>0 and not u.reduced:tint=Color(1.68,1.04,0.91)
		u.c.draw_set_transform(q.round(),m.face.angle())
		u.c.draw_texture_rect_region(tex("ward_mobs"),Rect2(-n/2,-n/2,n,n),Rect2(40*frame,40 if elite else 0,40,40),tint)
		u.c.draw_set_transform(Vector2.ZERO)
		u.glow(q+m.face*20,Vector2(35,27),Color("ff642071"))
		if elite:
			_tag("重击 · 侧闪" if m.wind>0 else ("破绽" if m.rest>2.5 else "破障者"),q-Vector2(0,57),115,R)
			u.bar(Rect2(q.x-34,q.y-44,68,5),m.hp/63.0,R)

func world(app) -> void:
	bind(app)
	g=r.guard
	if g.anchors.is_empty() or (not g.begun and not a.guard.eligible(app)):return
	b=r.clinic
	nav=a.clinic._geometry(b.levels[0])
	offset=Layout.offset(b.pos)
	var active:=Rules.supply(r)
	_patients(active)
	var at:Vector2=g.anchors.ward+offset
	if active or Sight.visible(b,nav,g.anchors.ward-Vector2(0,15)):
		u.glow(at,Vector2(215,122),Color("d8422499") if g.core_flash>0 else Color("ffc45a58"))
		if active:
			pic("ward_barrier",Rect2(at-Vector2(52,18),Vector2(104,36)),Color("ec936a") if g.core<=45 else Color.WHITE)
			var col:=R if g.core<=45 else G
			_tag("留观区门  %d%%"%ceili(g.core/1.5),at+Vector2(-117 if absf(b.pos.x-g.anchors.ward.x)<92 and absf(b.pos.y-g.anchors.ward.y)<100 else 0,-33),151,col)
			if at.y>152 and at.y<594:u.bar(Rect2(at.x-56,at.y-23,112,4),g.core/150.0,col)
	_outpost()
	_aide(active)
	_enemies()

func _button(key:String,rect:Rect2,text:String,primary:=false,enabled:=true) -> void:
	button("ward_"+key,rect,text,"",primary,enabled)
	if enabled and not g.confirm and not a.key_focus and a.u.focus=="" and g.selected==0 and key=={"offer":"accept","prep":"auto","break":"walk","settle":"end"}.get(g.phase,""):
		edge(rect.grow(2),M,9,1.5)

func _header(t:String,subtitle:String) -> void:
	u.dim(0.52)
	u.cut(Rect2(80,64,1040,549),Color("0b181ffb"),Color("887753"),12)
	pic("linen",Rect2(84,68,1032,95),Color("a8b6ba"))
	sym("heartplus",133,112,39,G)
	label(t,175,110,458,31,P,0,true)
	label(subtitle,657,111,416,15,D,2)
	u.line(Vector2(105,158),Vector2(1095,158),Color("5b5c49"))
	label("旧诊所   /   一层 · 留观区",110,589,309,13,D)
	label("方向键选择   ·   Enter 确认   ·   Esc 暂停",532,589,556,13,D,2)

func _floor_plan(box:Rect2,build:bool) -> void:
	pic("trim9",box)
	var bounds:=Rect2(80,96,1568,768)
	var k:float=minf((box.size.x-32)/bounds.size.x,(box.size.y-42)/bounds.size.y)
	var origin:=box.get_center()-bounds.get_center()*k
	u.box(Rect2(bounds.position*k+origin,bounds.size*k),Color("163338"),Color("7a9186"),2)
	for wall in b.levels[0].walls:
		u.box(Rect2(origin+wall.position*k,wall.size*k),Color("8da49b"))
	for prop in b.levels[0].props:
		u.box(Rect2(origin+Vector2(prop[1],prop[2])*k,Vector2(prop[3],prop[4])*k),Color("324949"))
	for id in ["store_w","store_e","ward"]:
		var pos:Vector2=origin+g.anchors[id]*k
		var ward:bool=id=="ward"
		u.line(pos-Vector2(10,0),pos+Vector2(10,0),G if ward else R,4)
		center({"store_w":"A ↓","store_e":"B ↓","ward":"留观区"}[id],pos.x,pos.y+(25 if ward else -25),69,14,G if ward else R,true)
	for id in ["west","side"]:
		var at:=Layout.exit_pos(id)*k+origin
		center("◀ 西门" if id=="west" else "侧门 ▶",at.x+(35 if id=="west" else -35),at.y,65,12,M,true)
	if build:
		for id in Rules.MARK:
			var point:Vector2=origin+g.sites[id]*k
			var delta:Vector2={"left":Vector2(-9,5),"wire":Vector2(22,-3),"duty":Vector2(-19,5),"west":Vector2(-21,-3)}.get(id,Vector2.ZERO)
			var at:=point+delta
			var sel:bool=g.slot==id
			var hover:bool=u.hit("ward_map_"+id,Rect2(at-Vector2(11,11),Vector2(22,22)))
			var cc:=G if sel or hover else (M if id in g.fixed else D)
			if delta.length()>10:
				u.line(at,point,cc,1.4)
				u.c.draw_circle(point,2.3,cc)
			u.c.draw_circle(at,10,INK)
			u.c.draw_arc(at,9,0,TAU,16,cc,2)
			center("门" if id=="core" else ("值" if id=="duty" else str(Rules.MARK.keys().find(id)+1)),at.x,at.y,17,11,cc,true)
	else:
		var hero:Vector2=origin+b.pos*k
		u.c.draw_circle(hero,5,M)
		u.c.draw_arc(hero,8,0,TAU,16,Color(M,.58),1)

func _offer() -> void:
	var bow:=I.weapon(r)
	var dmg:=I.damage(bow,r)
	var safe_time:bool=a.eta_here()>180
	_header("最后一副担架","护工小林   /   自愿委托   ·   约 2–3 分钟")
	pic("trim9",Rect2(107,181,247,303))
	u.glow(Vector2(228,265),Vector2(251,202),Color("d1894652"))
	pic("ward_aide_portrait",Rect2(154,183,158,158))
	center("小林   /   护工",231,362,216,18,G,true)
	center("“ 还有三副担架要转移。",231,405,216,15,P)
	center("替我看住走廊，箭我管够。”",231,437,221,15,P)
	_floor_plan(Rect2(369,181,407,230),false)
	center("守住病房门，清完三波。",572,435,391,17,P,true)
	center("两侧出口按住 E 1 秒撤退 · 会受伤，死亡结束本轮",572,467,399,13,R)
	label("生命  %d / %d"%[ceili(r.hp),r.max_hp],803,204,278,21,P,0,true)
	label("普通箭无限   ·   每次拉弦一支",803,245,288,15,M)
	label(("轻弩  %d 伤害   ·   %.2f 秒 / 箭"%[dmg,I.reload_time(r)]) if dmg>0 else "请先按 B 装备轻弩",803,277,284,15,G)
	if dmg>0:label("击倒感染者 / 犬 / 破障者    %d / %d / %d 箭"%[ceili(7/dmg),ceili(14/dmg),ceili(63/dmg)],803,306,282,13,D)
	u.line(Vector2(803,329),Vector2(1087,329))
	label("三波报酬",803,357,179,15,D)
	icon("gauze",Rect2(804,375,37,37))
	label("纱布 ×2",847,393,93,16,P,0,true)
	icon("water",Rect2(939,375,35,35))
	label("水瓶 ×1",979,393,101,16,P,0,true)
	label(("黑雾预计先到！  " if not safe_time else "时间流逝中   ·   黑雾 ")+C.remain(a.eta_here()),803,446,287,15,G if safe_time else R,0,true)
	_button("refuse",Rect2(111,506,199,52),"谢绝委托")
	_button("later",Rect2(328,506,233,52),"先搜一圈")
	_button("accept",Rect2(771,502,318,60),"进去布防",true,dmg>0)


func _planning() -> void:
	var prep:bool=g.phase=="prep"
	var message:String=("建议 30 秒  ·  已过 %d 秒，不自动开战"%int(g.elapsed)) if prep else ("下一波  %d 秒   ·   时间流逝中"%ceili(g.time))
	_header("布防留观区" if prep else "间歇整备",message)
	label("工料  %d"%g.scrap,115,191,151,20,G,0,true)
	label("病房门  %d / 150"%ceili(g.core),271,192,180,15,M)
	label("背包废铁  %d  ·  已预留 %d"%[a.count("scrap"),g.reserved],450,192,218,14,P,2)
	_floor_plan(Rect2(108,218,555,255),true)
	label("友方箭可越过拒马  ·  按住左键持续拉弦  ·  撤退按住 E",115,488,555,14,D)
	var ids:=Rules.MARK.keys()
	for i in ids.size():
		var slot:String=ids[i]
		var item:Dictionary=g.fixed.get(slot,{})
		var desc:="空"
		if not item.is_empty():
			desc=Rules.NAMES[item.type]+(" %d"%ceili(item.hp) if item.type!="wire" else "")
			if not Rules.live(item):desc="已损毁"
		if slot=="core":desc="%d / 150"%ceili(g.core)
		var box:=Rect2(694+197*(i%2),172+40*floori(i/2.0),190,37)
		var selected:bool=g.slot==slot
		var hover:bool=u.hit("ward_place_"+slot,box)
		u.cut(box,Color("203d40") if selected else TEAL,G if selected else (M if hover else L),4)
		label(Rules.MARK[slot],box.position.x+9,box.position.y+18,76,13,G if selected else P,0,true)
		label(desc,box.position.x+81,box.position.y+18,99,13,M if selected else D,2)
	_button("invest",Rect2(891,292,190,37),"投入废铁  ·  +1 工料",false,g.spent+g.reserved<2 and a.count("scrap")>g.reserved)
	var place:String=g.slot
	var desc:String=Rules.MARK[place]+"  ·  "
	var object:Dictionary=g.fixed.get(place,{})
	if place=="core":desc+="守住病房，间歇可维修"
	elif not object.is_empty():desc+=Rules.NAMES[object.type]+("  ·  已损毁" if not Rules.live(object) else "")
	else:desc+="空位"
	label(desc,698,358,378,16,G,0,true)
	if place in Rules.SOCKET and object.is_empty():
		var allowed:Array=Rules.SOCKET[place]
		for i in allowed.size():
			var kind:String=allowed[i]
			_button("build_"+kind,Rect2(695+192*i,392,185,48),Rules.NAMES[kind]+"   /   %d 工料"%Rules.COST[kind],false,g.scrap>=Rules.COST[kind])
		var explanation:String={"wire":"铁丝网减速 40% / 地刺每击 7 点，共 12 次","left":"80 耐久，截住 A 口进攻","right":"80 耐久，拖住 B 口雾犬","west":"每 2.8 秒射击 1 支，伤害 7","east":"每 2.8 秒射击 1 支，伤害 7"}[place]
		label(explanation,698,467,379,14,D)
	else:
		if place in Rules.SOCKET:
			var refund:int=0 if not Rules.live(object) else floori(Rules.COST[object.type]*(1 if prep else 0.5))
			_button("remove",Rect2(695,392,184,48),"拆除  ·  退 %d 工料"%refund)
		if not prep:
			_button("repair",Rect2(884,392,197,48),"修复 25  ·  1 工料",false,g.scrap>=1 and Rules.repairable(g,place))
		label("拉闸前可无损拆除  ·  值班弩固定" if prep else "拆除退还一半工料  ·  废墟须先清理",698,467,379,14,D)
	if prep:
		_button("cancel",Rect2(108,511,144,46),"取消布防")
		_button("auto",Rect2(263,511,257,46),"一键布防 · 双拒马与铁丝网")
	_button("walk",Rect2(532,511,178,46),"查看现场  /  B 背包" if prep else "回到现场")
	_button("go",Rect2(779,503,310,60),"亲自拉闸" if prep else "提前开波",true)
	if g.confirm:
		u.reset()
		u.dim(.72)
		pic("trim9",Rect2(337,220,526,236))
		center("动用私人废铁？",600,265,458,24,G,true)
		center("随身库存  %d → %d    ·    工料  %d → %d"%[a.count("scrap")-g.reserved,a.count("scrap")-g.reserved-1,g.scrap,g.scrap+1],600,312,468,16,P)
		center("拉闸时扣除，取消布防不扣材料。" if prep else "本次立即扣除，剩余工料不能带走。",600,344,463,14,D)
		_button("back",Rect2(365,377,196,52),"返回")
		_button("invest_yes",Rect2(579,377,248,52),"确认投入一件",true)

func _draft() -> void:
	_header("临场强化  ·  三选一","累计击倒 %d   /   选卡期间世界暂停"%g.killed)
	for i in g.draft.size():
		var k:String=g.draft[i]
		var info:Array=Rules.DECK[k]
		var lvl:int=g.cards.get(k,0)
		var rect:=Rect2(112+i*331,184,312,359)
		var over:bool=u.hit("ward_card_%d"%i,rect)
		var selected:bool=(g.selected==i and (a.key_focus or a.u.at(a.mouse)=="")) or over
		var col:=G if selected else M
		pic("trim9",rect,Color(1.12,1.18,1.12) if selected else Color.WHITE)
		if selected:edge(rect,G,23,3)
		var cx:=rect.get_center().x
		center("第 %d 阶   /   共 %d 阶"%[lvl+1,info[1]],cx,216,261,14,col,true)
		u.glow(Vector2(cx,299),Vector2(226,163),Color(col,.23))
		u.c.draw_arc(Vector2(cx,292),56,0,TAU,32,Color(col,.46),1.5)
		icon(CARDS[k],Rect2(cx-45,247,90,90),Color.WHITE,true)
		center(info[0],cx,381,286,24,P,true)
		u.line(Vector2(cx-111,407),Vector2(cx+111,407),L)
		center(info[3] if lvl>0 and info[3]!="" else info[2],cx,434,276,16,col,true)
		center(info[4],cx,470,274,14,D)
		center("◆   确认选择   ◆" if selected else "点击选取",cx,514,239,13,G if selected else D)

func _finish() -> void:
	_header("已转移  3 / 3  副担架","基础报酬已锁定  ·  黑雾 "+C.remain(a.eta_here()))
	pic("trim9",Rect2(106,180,474,297))
	if g.lost:icon("paper",Rect2(128,199,91,91))
	else:pic("ward_aide_portrait",Rect2(125,191,105,105))
	label("病房门后的字条" if g.lost else "小林   /   护工",244,219,301,18,G,0,true)
	label("“谢谢你把他们送出去。”" if g.lost else ("“你回头拉我那一下，我记得。”" if g.rescued else "“蓝布窗前敲两下，他们认这个。”"),244,262,314,15,P)
	u.line(Vector2(128,306),Vector2(555,306))
	label("本人  %d   ·   弩塔  %d   ·   陷阱  %d   ·   同伴  %d"%[g.by.self,g.by.bow,g.by.trap,g.by.aide],133,342,417,16,P)
	label("手射 %d 支   ·   空箭 %d   ·   私人废铁 %d"%[g.shots,g.miss,g.spent],133,385,414,15,D)
	label("随身消耗   "+(Rules.manifest(g.consumed) if not g.consumed.is_empty() else "无"),133,432,420,14,D)
	label("署名交付箱",617,208,356,22,G,0,true)
	label(Rules.manifest(g.box),617,253,437,21,P,0,true)
	label("背包放不下的物资留在原地，可分次领取。",617,291,456,15,D)
	u.line(Vector2(615,318),Vector2(1076,318))
	label("可选   /   再守冷藏药箱",617,349,450,18,M,0,true)
	label("另守三批，共 27 只。小林已经离开。",617,387,467,15,P)
	label("加奖纱布 ×2 和急救包 ×1。失守只损失加奖。",617,420,463,15,P)
	label("世界继续推进，死亡仍会结束本轮。",617,456,467,15,R)
	_button("end",Rect2(111,502,465,59),"领取并结束",true)
	_button("extra",Rect2(609,505,477,54),"领取基础报酬，再守三批")

func panel(app) -> void:
	bind(app)
	b=r.clinic
	g=r.guard
	u.reset()
	match g.phase:
		"offer":_offer()
		"prep","break":_planning()
		"choice":_draft()
		"settle":_finish()
