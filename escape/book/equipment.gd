extends "res://escape/book/frame.gd"
const Bag=preload("res://escape/bag_ui.gd")
var bag
var ctx:Dictionary

func equipment(app)->void:
	bind(app)
	bag=a.bag
	ctx=a._bag_context()
	bag.book_layout=true
	header(0)
	panel_left(0)
	var goal:int=bag._goal(r,ctx)
	if ctx.step in ["equip_bow","use_water"]:bag.selected=goal
	var item:Dictionary=bag._item(r,ctx,bag.selected)
	if item.is_empty():bag.selected=0
	var hovered:Dictionary={}
	var grid:=Bag.GridLayout.new("bag",r,true)
	if not r.protected and not bag.dragging() and not bag._confirm and bag._menu.is_empty():
		for entry in r.bag:
			if grid.rect(Vector2i(entry.x,entry.y),I.size_of(entry)).has_point(u.mouse) and entry.kind in O.PARTS:
				hovered=entry
				break
	var live:Dictionary=hovered if hovered else item
	var source:String=bag._source(r,ctx,live.get("id",0))
	var clothes:bool=live.get("kind","") in O.PARTS
	var trying:bool=clothes and source=="bag" and (not hovered.is_empty() or bag.show_preview)
	var slot:int=O.PARTS[live.kind][O.SLOT] if clothes else -1
	_subject(O.forecast(r,live) if trying else r,trying,slot)
	_backpack(grid,live.get("id",0))
	_detail(live,source,trying)
	hint(140,"mouse","拖放物品",105)
	chip("R",Rect2(250,639,24,22),D)
	label("拖动时旋转",281,650,100,14,D)
	hint(389,"hand","右键操作",106)
	hint(501,"mouse","滚轮切换武器 / 空手",217)
	bag._focus=Rect2()
	if r.protected:
		var target:String={"select_bow":"item_%d"%goal,"select_water":"item_%d"%goal,"equip_bow":"equip","use_water":"use"}.get(ctx.step,"close")
		if not target in u.regions:target="close"
		var rect:Rect2=u.regions.get(target,Rect2(1156,12,40,40))
		u.reset()
		u.hit(target,rect)
		bag._focus=rect
		u.spot([rect,Rect2(855,226,333,389)],.42)
		u.mark(rect,G,false)
		u.box(Rect2(114,628,828,46),INK)
		var note:String={"select_bow":"点亮背包中的轻弩","select_water":"点击水瓶","equip_bow":"确认装备轻弩","use_water":"确认饮水","close_bag":"按 B 收起背包，准备迎战"}.get(ctx.step,"按 B 收起背包，回到自行车旁")
		center(note,529,650,740,17,G,true)
	else:
		if bag._confirm or not bag._menu.is_empty():u.reset()
		bag._overlay(u,r,ctx)

func _subject(who:Dictionary,trying:bool,slot:int)->void:
	figure(who,Rect2(84,66,345,492))
	var weapon:Dictionary=I.weapon(r)
	var guides:=[
		[Vector2(99,209),Vector2(122,209),Vector2(166,163),Vector2(210,163),Vector2(234,141)],
		[Vector2(418,265),Vector2(385,265),Vector2(359,238),Vector2(331,238)],
		[Vector2(98,309),Vector2(138,309),Vector2(163,334),Vector2(181,334)],
		[Vector2(418,455),Vector2(394,455),Vector2(375,475),Vector2(356,475)],
		[Vector2(99,418),Vector2(114,418),Vector2(139,391) if weapon else Vector2(179,339)]]
	for k in 5:
		var it:Dictionary=O.piece(r,k) if k<4 else weapon
		var box:Rect2=bag._slot_rect(k) if k<4 else bag._weapon_rect(0)
		var at:=box.get_center()-Vector2(0,9)
		var on:bool=slot==k or (not it.is_empty() and it.id==bag.selected)
		if k!=4 or weapon:aim_link(PackedVector2Array(guides[k]),M if on else E,on)
		pic("trim3" if on else ("trim4" if it else "trim2"),box.grow(1))
		u.cut(Rect2(at-Vector2(29,27),Vector2(58,48)),Color("153131") if on else Color("12232c"),L,3)
		if it:
			icon(it.kind,Rect2(at-Vector2(26,24),Vector2(52,42)),Color.WHITE,true)
			hit("item_%d"%it.id,box,true,M)
		elif k<4:
			pic("vacant%d"%k,Rect2(at-Vector2(22,23),Vector2(40,38)))
			sym("plus",at.x+20,at.y+11,15,M if on else D)
			hit("empty_slot_%d"%k,box,true,M)
		else:
			sym("hand",at.x,at.y-4,32,D)
			hit("hands" if r.equip else "tab_workshop",box)
		center(O.SLOTS[k] if k<4 else ("轻弩" if weapon else "空手"),at.x,at.y+29,62,14,M if on else P,true)
		if on:edge(box,M)
	center("%d / 2"%r.equip.size(),65,480,90,15,P,true)
	label(r.name,29,105,189,30,P,0,true)
	u.line(Vector2(31,132),Vector2(83,132),G)
	for n in 3:u.line(Vector2(87+n*7,136),Vector2(92+n*7,128),G,3)
	preview(492,"试穿预览" if trying else "当前外观",trying)
	if slot>=0:hit("compare",Rect2(387,86,108,35),true,M)
	sym("power",34,592,24,G)
	label("个人战力",55,592,68,15,P,0,true)
	label(str(I.power(r)),125,592,49,23,E,0,true)
	for j in 3:
		var x:=192+108*j
		var col:Color=[M,Color("8fddf4"),G][j]
		var value:float=[r.sta,r.water,r.food][j]
		sym(["bolt","water","food"][j],x+8,585,18,col)
		label(["体力","水分","饱食"][j],x+22,585,33,14)
		label(str(roundi(value)),x+54,585,33,16,col,2,true)
		u.bar(Rect2(x,601,86,5),value/(float(r.max_sta) if j==0 else 100.),col)

func _cell(box:Rect2,key:String,qty:int,on:bool,quick:=false)->void:
	pic("trim1" if on else "trim0",box,Color.WHITE if key else Color("b8c3cc"))
	if key:
		icon(key,box.grow(-5),Color.WHITE if qty>0 else Color("88969999"),true)
		if qty>1 or qty==0:
			var w:=26 if qty>=10 else 16
			u.cut(Rect2(box.end-Vector2(w,18),Vector2(w,18)),Color("0b1921dd"),Color.TRANSPARENT,3)
			center(str(qty),box.end.x-w/2.,box.end.y-9,w-2,14,P if qty>0 else R,true)
	else:sym("plus",box.get_center().x,box.get_center().y,11,L)
	if on:
		edge(box,M)
		if not quick:
			for j in 2:u.c.draw_circle(box.position+Vector2(9+j*7,9),2.5,M)

func _backpack(grid,mark:int)->void:
	sym("bag",553,103,23)
	label("随身背包",575,103,91,21,P,0,true)
	label("%d / 20 格"%I.used(r.bag),672,103,76,16,E,0,true)
	button("arrange",Rect2(752,87,71,32),"整理","sort")
	for y in 4:
		for x in 5:_cell(grid.rect(Vector2i(x,y)),"",0,false)
	for it in r.bag:
		var box:Rect2=grid.rect(Vector2i(it.x,it.y),I.size_of(it))
		_cell(box,it.kind,it.n,mark==it.id)
		hit("item_%d"%it.id,box,true,M)
	subhead(541,395,"快捷栏")
	label("右键清除",701,395,121,13,D,2)
	for j in 5:
		var box:Rect2=bag._quick_rect(j)
		_cell(box,r.quick[j],I.count(r.bag,r.quick[j]),false,true)
		u.box(Rect2(box.position,Vector2(16,18)),Color("0c1820be"))
		center(str(j+1),box.position.x+8,box.position.y+9,15,13,E,true)
		hit("quick_%d"%j,box)
	u.line(Vector2(541,495),Vector2(822,495),L)
	var weapon:=I.weapon(r)
	sym("bow",554,527,22)
	if r.equip.size()>1 or (not weapon and r.equip):
		for j in r.equip.size():
			var box:=Rect2(570+j*64,509,60,36)
			chip("弩 "+str(j+1),box,M if j==r.slot else D)
			if j!=r.slot:hit("item_%d"%r.equip[j].id,box)
			else:hit("inspect_bow",box)
		button("hands",Rect2(701,510,58,34),"空手")
	elif weapon:
		label("轻弩",575,527,40,16,P,0,true)
		label("已装 %d  /  备用 %s"%[a.arrow_loaded(),a.arrow_reserve_text()],618,527,142,14,D)
		hit("inspect_bow",Rect2(539,504,222,46))
	else:label("从背包中装备轻弩",575,527,190,14,D)
	label("工坊  ›",765,527,54,15,M,2,true)
	hit("tab_workshop",Rect2(766,504,60,46))
	button("survival",Rect2(541,561,135,43),"生存能力","bolt")
	button("storage",Rect2(686,561,136,43),"车边整理","store",false,ctx.near)

func _detail(it:Dictionary,src:String,trying:bool)->void:
	var main:=Rect2(869,555,306,51)
	if not it:
		pic("rim",Rect2(938,100,170,170))
		portrait(Vector2(1023,185),64,"hurt" if r.hp<=r.max_hp*.25 else "calm")
		center(r.name,1023,277,302,24,P,true)
		center("旅人档案   /   本轮状态",1023,312,306,14,E)
		var rows:=[["受击减伤","%d%%"%O.points(r,O.DAMAGE_REDUCTION)],["步行速度","%d%%"%roundi(O.walk(r)*I.speed_factor(r,false)*100)],["搜索效率","%d%%"%roundi(100./O.search_time(r))],["疲劳增速","%d%%"%roundi(100*O.factor(r,O.FATIGUE))],["闪避消耗","%d 体力"%O.dodge(r)]]
		for j in rows.size():
			var y:=351+36*j
			u.line(Vector2(869,y-18),Vector2(1175,y-18),L)
			label(rows[j][0],879,y,153,15,D)
			label(rows[j][1],1042,y,121,16,M,2,true)
		center("点选物品查看用途，拖到槽位即可装备",1023,539,307,14,E)
		button("hands" if r.equip else "arrange_alt",main,("切换空手" if I.weapon(r) else "切回轻弩") if r.equip else "整理背包","hand" if r.equip else "sort",true)
		return
	var armor:bool=it.kind in O.PARTS
	var is_bow:bool=it.kind=="bow"
	var current:bool=src=="worn"
	var cat:String=O.SLOTS[O.PARTS[it.kind][0]]+"防具" if armor else ("武器" if is_bow else ("补给" if it.kind in I.QUICK else ("任务物品" if it.kind=="bandage" else "物资")))
	var quality:Color=QUAL[it.grade]
	pic("rim",Rect2(938,76,170,170))
	if is_bow:equipped_bow(Rect2(905,91,229,139),it,r.fits)
	else:icon(it.kind,Rect2(955,101,135,124),Color.WHITE,true)
	center(I.title(it.kind)+("  ×%d"%it.n if it.n>1 else ""),1022,254,310,24,P,true)
	chip(I.GRADES[it.grade],Rect2(899,279,46,23),quality)
	label(cat,958,291,69,14)
	label("%.2f kg"%(I.grams(it)/1000.),1036,291,72,14,P,1,true)
	var dim:=I.size_of(it)
	label("%d×%d 格"%[dim.x,dim.y],1113,291,63,14,D)
	u.line(Vector2(869,315),Vector2(1175,315),L)
	if armor:
		var s:int=O.PARTS[it.kind][0]
		var old:=O.piece(r,s)
		var compare:=O.forecast(r,it)
		var before:=I.power(r)
		var after:=I.power(compare)
		label("当前"+O.SLOTS[s],869,342,89,15,D)
		label(I.title(old.kind) if old else "未穿戴",961,342,214,15,P,2,true)
		u.cut(Rect2(869,364,306,119),Color("132630"),L,4)
		for j in 3:
			var y:=385+39*j
			var left:String=["%d%%"%O.points(r,2),str(before),"%.2f"%I.carried(r)][j]
			var right:String=["%d%%"%O.points(compare,2),str(after),left][j]
			var cl:=M if (O.points(compare,2)>=O.points(r,2) if j==0 else after>=before) else R
			if j==2:cl=P
			if j:u.line(Vector2(881,y-20),Vector2(1164,y-20),L)
			sym(["def","power","bag"][j],891,y,18)
			label(["受击减伤","个人战力","随身负重"][j],910,y,74,15,P,0,true)
			label(left,984,y,51,16,D,2,true)
			center("→",1056,y,31,17,cl)
			label(right,1082,y,55,17,cl,0,true)
			if j==1 and after!=before:label("%+d"%(after-before),1132,y,38,14,cl,1,true)
			if j==2:label("kg",1140,y,31,14,D)
		var cells:=dim.x*dim.y
		var note:String=I.desc(it.kind).split(" · ")[-1]
		if current:note="脱下后占 %d 格  ·  "%cells+note
		elif not old and it.kind=="helmet":note="穿戴后腾出 %d 格，随身负重不变"%cells
		elif old:note="替换"+I.title(old.kind)+"  ·  "+note
		sym("grid",880,518,17)
		if u.measure(note,u.px(15))<=270:label(note,898,518,274,15,E)
		else:u.para(note,Rect2(898,497,274,50),15,E)
		if not current and not r.protected:
			chip("还原" if trying else "试穿",Rect2(868,86,64,32),M)
			hit("try_on",Rect2(868,86,64,32))
	elif is_bow:
		var prev:=I.weapon(r)
		var power:float=I.damage(it,r)
		var stats:=[["单箭伤害",I.damage(prev,r),power,"%.0f"],["装填用时",I.reload_for(r,prev),I.reload_for(r,it),"%.2f 秒"],["稳瞄散布",rad_to_deg(I.spread_for(prev,true,r)),rad_to_deg(I.spread_for(it,true,r)),"%.2f°"]]
		for j in 3:
			var row:Array=stats[j]
			var y:=337+j*33
			label(row[0],874,y,92,15,D)
			if prev and it.id!=prev.id:label((row[3]%row[1])+"  →",963,y,105,14,D,2)
			label(row[3]%row[2],1074,y,97,16,M,2,true)
		label("  ·  ".join(it.mods) if it.mods else ("本轮通用改良  ·  前往弩具工坊"),872,438,302,14,E)
		for j in 2:
			var k:String=["sight","hide"][j]
			var on:bool=it.has(I.PARTS[k])
			button("scope" if not j else "grip",Rect2(869+j*158,460,148,35),("拆下" if on else "安装")+["瞄具","兽皮握把"][j],"",false,on or I.count(r.bag,k)>0)
	else:
		subhead(869,347,"物品用途")
		var note:=I.desc(it.kind)
		if it.kind in ["med","herb","bandage"] and r.get("aid",false):note+="  ·  包扎训练额外恢复 8 点"
		u.para(note,Rect2(870,380,303,74),16,P)
		label("同类随身  ×%d"%I.count(r.bag,it.kind),870,466,298,14,D)
		if it.kind in I.QUICK:label("点快捷格绑定，也可拖入 1–5 格",870,505,300,14,E)
	var options:Array=bag._actions(r,ctx,it)
	var ops:Array=[]
	for action in options:
		if action[0]=="drop":
			if not r.protected: u.button("drop",Rect2(1096,86,79,34),"放下","danger")
		else:ops.append(action)
	if src in ["bag","cargo"] and dim.x!=dim.y and not r.protected:
		var ry:=127 if armor else 86
		u.button("rotate",Rect2(867 if not armor else 1106,ry,68,30),"旋转","quiet")
	if ops.size()>1 and not r.protected:
		var op:Array=ops[1]
		if is_bow:u.button(op[0],Rect2(870,505,304,36),op[1])
		else:u.button(op[0],Rect2(867,180,80,33),op[1])
	if ops:
		var key:String={"wear":"coat","equip":"bow","transfer":"store","use":"hand","unequip":"return"}.get(ops[0][0],"tools")
		button(ops[0][0],main,ops[0][1],key,true)
	elif src=="bag":button("arrange_alt",main,"整理背包","sort",true)
