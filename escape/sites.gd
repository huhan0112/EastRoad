extends RefCounted
## 交互区使用立面上的实际像素框。道路绘图、目标条、鼠标与步行接近检测共享这个锚点。
const C := preload("res://escape/rules.gd")
const BUILDINGS := ["clinic","east","depot"]
const Y := 413.0
# 贴图、逻辑显示宽高。大型建筑的西门和远端侧门保留同一个建筑 ID。
const BODY := {
	"crash":["crash",315,166], "wagon":["wagon",344,133], "sign":["fork",151,143],
	"shop":["shop",400,221], "parts":["parts",438,207], "house":["house",396,205],
	"fork":["fork",151,143], "trader":["trader",270,179], "short":["toll",345,155],
	"clinic":["clinic",514,246], "depot":["depot",1012,233], "east":["station",998,247],
	"ridge":["lookout",215,289], "span":["tower",253,271], "horizon":["coach",428,157],
	"ravine":["ferry",436,194],
}
# 容器 ID、焦点矩形、交互文案。名称和战利品完全独立于导航图。
const POINTS := {
	"crash":[["crash",Rect2(167,77,88,89),"取下轻弩"]],
	"wagon":[["wagon",Rect2(98,27,65,92),"搜索旅行车 · 副驾"],["trunk",Rect2(256,38,54,69),"搜索后备箱"]],
	"sign":[["sign",Rect2(32,0,119,71),"查看路牌地图"]],
	"fork":[["sign",Rect2(32,0,119,71),"查看岔路地图"]],
	"shop":[["shop",Rect2(12,142,70,72),"搜索饮水架"],["shop_shelf",Rect2(137,133,100,77),"搜索食品柜"],["shop_cold",Rect2(288,83,74,123),"搜索红冰柜"]],
	"parts":[["parts",Rect2(220,139,80,62),"搜索红工具箱"],["bench",Rect2(37,94,113,102),"搜索维修架"],["locker",Rect2(362,104,49,94),"搜索铁皮柜"]],
	"house":[["house",Rect2(11,126,55,73),"搜索雨桶"],["linen",Rect2(296,155,63,46),"搜索木箱"]],
	"trader":[["trader",Rect2(31,77,63,54),"搜索摊位水箱"],["parcel",Rect2(172,82,54,48),"搜索失物箱"]],
	"short":[["short",Rect2(164,38,87,80),"搜索收费柜"]],
	"clinic":[["west",Rect2(222,147,70,97),"进入旧诊所"],["side",Rect2(455,151,55,95),"进入诊所侧门"],["clinic",Rect2(42,184,72,55),"搜索饮水箱"]],
	"depot":[["west",Rect2(366,117,200,112),"进入货运中心"],["side",Rect2(917,150,61,82),"进入装卸侧门"]],
	"east":[["west",Rect2(401,167,134,76),"进入东线客站"],["side",Rect2(770,169,59,73),"进入车道侧门"]],
	"ridge":[["look",Rect2(30,64,101,51),"查看观测镜"],["ridge",Rect2(54,212,54,56),"搜索楼梯下层"]],
	"span":[["span",Rect2(174,224,68,45),"搜索储水桶"],["valve",Rect2(30,194,55,66),"搜索阀门箱"]],
	"ravine":[["ravine",Rect2(45,78,81,75),"搜索驾驶台"],["hold",Rect2(230,112,79,44),"搜索货柜"]],
	"horizon":[["horizon",Rect2(174,106,75,45),"搜索客车行李舱"],["driver",Rect2(5,30,77,75),"搜索驾驶室"]],
}
const OUTER:={
	"wagon":[["wag_pack",-19,"pack"],["wag_tools",18,"toolbox"]],
	"shop":[["shop_crate",-27,"crate"],["shop_bag",-18,"pack"],["shop_load",21,"cooler"]],
	"parts":[["parts_tyres",-29,"tires"],["parts_drum",-19,"drum"],["parts_kit",22,"crate"],["parts_desk",32,"desk"]],
	"house":[["house_coat",-24,"case"],["house_box",0,"desk"],["house_med",21,"medicine"],["house_picnic",33,"cooler"]],
	"fork":[["fork_1",-25,"pack"],["fork_2",-12,"crate"],["fork_3",11,"panel"],["fork_4",24,"case"]],
	"trader":[["market_med",-29,"medicine"],["market_seat",-17,"crate"],["market_kit",17,"toolbox"],["market_drum",27,"drum"]],
	"short":[["satchel",14,"pack"],["toll_barricade",-17,"crate"],["toll_drawer",-27,"desk"],["toll_plate",24,"locker"],["toll_case",34,"case"]],
	"clinic":[["clinic_car",-25,"medicine"],["clinic_pack",22,"pack"]],
	"east":[["es_left",-39,"case"],["es_bench",-23,"pack"],["es_kit",7,"panel"],["es_right",39,"crate"]],
	"depot":[["dp_left",-38,"drum"],["dp_cart",-19,"crate"],["dp_fork",8,"toolbox"],["dp_right",39,"safe"]],
	"ridge":[["survey",-15,"safe"],["ridge_cell",-26,"panel"],["ridge_kit",9,"toolbox"],["ridge_bag",20,"pack"],["ridge_crate",32,"crate"]],
	"span":[["span_kit",-18,"toolbox"],["span_cell",-29,"panel"],["span_drum",17,"drum"],["span_bag",28,"pack"]],
	"ravine":[["boat_cabin",-20,"case"],["boat_life",-30,"medicine"],["boat_locker",18,"locker"],["boat_pack",30,"pack"]],
	"horizon":[["bus_tools",-24,"toolbox"],["bus_seat",11,"case"],["bus_tail",21,"crate"],["bus_bag",-34,"pack"]],
}
# 按容器独立结算。不会在离开场景、重进或切换轮回记忆时给旧容器重新填货。
const LOOT := {
	"wagon":["旅行车 · 副驾储物格",2.5,{"water":3,"scrap":3,"cloth":1,"tool":1}],
	"trunk":["旅行车 · 后备箱",3.0,{"food":2,"bolt":6,"cloth":1}],
	"shop":["商店 · 饮水架",2.0,{"water":3,"cloth":1}],
	"shop_shelf":["商店 · 食品柜",2.5,{"food":3,"water":1}],
	"shop_cold":["商店 · 红冰柜",3.0,{"herb":2,"water":1}],
	"parts":["修理棚 · 红工具箱",2.8,{"sight":1,"gear":1,"scrap":2}],
	"bench":["修理棚 · 维修架",4.0,{"bow":1,"bolt":7,"tool":1}],
	"locker":["修理棚 · 铁皮柜",3.0,{"cloth":2,"scrap":3,"water":2}],
	"house":["民居 · 雨桶",2.0,{"water":2,"herb":2}],
	"linen":["民居 · 陪嫁木箱",3.0,{"cloth":4,"food":2,"hide":1}],
	"trader":["红棚 · 水箱",2.0,{"water":2,"food":2}],
	"parcel":["红棚 · 失物箱",3.0,{"bolt":6,"gear":1}],
	"short":["河床 · 岗亭",3.0,{"bolt":8,"scrap":1}],
	"satchel":["河床 · 旧背囊",2.5,{"med":1,"gear":1}],
	"clinic":["诊所外 · 饮水箱",2.0,{"water":3,"food":1}],
	"ridge":["风脊 · 楼梯下层",3.0,{"bolt":7,"gear":2,"tool":1}],
	"survey":["风脊 · 观测箱",4.0,{"sight":1,"bow":1,"water":2}],
	"span":["水塔 · 储水桶",2.0,{"water":4,"herb":1}],
	"valve":["水塔 · 阀门箱",3.0,{"scrap":2,"tool":1,"cloth":1}],
	"ravine":["渡船 · 驾驶台",4.0,{"gear":3,"tool":1,"water":2}],
	"hold":["渡船 · 密封货柜",5.0,{"bearing":1,"bow":1,"bolt":9}],
	"horizon":["客车 · 行李舱",3.0,{"water":3,"food":2,"med":1}],
	"driver":["客车 · 驾驶室",4.0,{"gear":1,"bolt":6,"scrap":2}],
	"wag_pack":["后座背囊",2,{"gauze":1}],
	"wag_tools":["车底工具袋",2.5,{"scrap":1,"wire":1}],
	"shop_crate":["送货木箱",2.5,{"food":1}],
	"shop_bag":["店员挎包",2,{"herb":1}],
	"shop_load":["冷藏箱",2.5,{"fish":1}],
	"parts_tyres":["轮胎堆",2,{"spring":1,"scrap":1}],
	"parts_drum":["油桶",2.5,{"oil":1}],
	"parts_kit":["备用零件箱",3,{"gear":1,"wire":1}],
	"parts_desk":["工作台",2.5,{"cloth":1,"bolt":4}],
	"house_coat":["旧衣箱",2.5,{"raincoat":1}],
	"house_box":["门口鞋柜",2,{"runner":1}],
	"house_med":["药箱",3,{"gauze":1}],
	"house_picnic":["野餐篮",2,{"tea":1}],
	"fork_1":["巡路员背包",2,{"food":1}],
	"fork_2":["路标工具箱",2.5,{"scrap":1}],
	"fork_3":["信号继电器",3,{"cell":1}],
	"fork_4":["弃置行李",2,{"cloth":1}],
	"market_med":["急救箱",3,{"gauze":2}],
	"market_seat":["木凳下",2.5,{"bar":1}],
	"market_kit":["维修包",3,{"tool":1}],
	"market_drum":["饮水桶",2,{"water":1}],
	"toll_barricade":["路障箱",2.5,{"bolt":4,"gear":1}],
	"toll_drawer":["岗亭抽屉",2,{"watch":1}],
	"toll_plate":["值勤衣柜",3,{"helmet":1}],
	"toll_case":["乘客行李",2,{"food":1}],
	"clinic_car":["救护箱",3,{"gauze":2}],
	"clinic_pack":["陪护背囊",2.5,{"bar":1,"cloth":1}],
	"es_left":["站外行李",2,{"water":1}],
	"es_bench":["长椅下背包",2.5,{"food":1}],
	"es_kit":["检票机",3,{"cell":1}],
	"es_right":["广播器材",3,{"wire":1}],
	"dp_left":["废油桶",2,{"oil":1}],
	"dp_cart":["卸货车底箱",2.5,{"scrap":2}],
	"dp_fork":["叉车工具袋",2.5,{"spring":1}],
	"dp_right":["值夜保管箱",4,{"cell":1,"gear":1}],
	"ridge_cell":["备用电池",2.5,{"cell":1}],
	"ridge_kit":["观测镜架",2.5,{"sight":1}],
	"ridge_bag":["巡山背囊",2,{"bolt":4}],
	"ridge_crate":["物资箱",2,{"food":1}],
	"span_kit":["维修平台",2.5,{"tool":1}],
	"span_cell":["备用电池",3,{"cell":1}],
	"span_drum":["蓄水桶",2,{"water":2}],
	"span_bag":["值勤包",2,{"cloth":1,"sports":1}],
	"boat_cabin":["船舱行李",2.5,{"food":1}],
	"boat_life":["救生箱",3,{"gauze":1,"water":1}],
	"boat_locker":["维修柜",3,{"gear":1,"tool":1}],
	"boat_pack":["渡工背包",2,{"bolt":6}],
	"bus_tools":["车底工具袋",3,{"oil":1,"tool":1}],
	"bus_seat":["后排座椅下",2.5,{"tea":1}],
	"bus_tail":["后备箱",3,{"cloth":1,"bolt":3}],
	"bus_bag":["乘务员背囊",2.5,{"bar":1}],
}
const SIGNS := {
	"shop":"条纹雨棚 · 饮水架还在",
	"parts":"旧修理棚 · 工具箱和工作台",
	"house":"旧民居 · 雨桶与木箱",
	"trader":"红棚集市 · 可问路或交易",
	"short":"干河床 · 直通东线，岗亭可能有弩箭",
	"clinic":"旧诊所 · 进楼前先检查车锁",
	"depot":"货运中心 · 吊轨下有爪印",
	"east":"东线客站 · 进站可查后续路况",
	"span":"水塔 · 可补水休整",
	"ridge":"风脊 · 观测镜能辨认远处地标",
	"horizon":"第一章出口 · 可以下车搜客车，或骑向东侧灯牌",
	"ravine":"旧渡口 · 船舱有动静，别久留",
}

static func owner(key:String) -> String:
	for site in OUTER:
		for item in OUTER[site]:
			if item[0]==key: return site
	for site in POINTS:
		for item in POINTS[site]:
			if item[0]==key: return site
	return ""

static func offset(site: String, key: String) -> float:
	for p in OUTER.get(site,[]):
		if p[0]==key: return p[1]
	for p in POINTS[site]:
		if p[0]==key: return (p[1].get_center().x - BODY[site][1]*0.5)/C.PPM
	return 0.0

static func rect(site: String, meters: float) -> Rect2:
	var def: Array = BODY[site]
	return Rect2(roundf(C.GROUND.x+C.PPM*meters-def[1]*0.5),Y-def[2],def[1],def[2])

static func points(site: String, meters: float) -> Array:
	var list: Array = []
	var body:=rect(site,meters)
	for entry in POINTS[site]:
		var local: Rect2=entry[1]
		var key: String=entry[0]
		var pos:=body.position+local.position
		var d:float=meters+(local.get_center().x-body.size.x*0.5)/C.PPM
		var range_m:=4.55
		if key=="crash": range_m=C.PICK_RANGE
		elif key=="sign": range_m=23.0
		elif key in ["west","side"]: range_m=maxf(5.0, local.size.x/(2.0*C.PPM)+0.5)
		list.append({"key":key,"site":site,"label":entry[2],"rect":Rect2(pos,local.size),"d":d,"radius":range_m})
	for p in OUTER.get(site,[]):
		var cp:=standalone(site,p[0],meters+p[1],p[2],LOOT[p[0]][0])
		list.append(cp)
	return list

static func standalone(site:String,key:String,d:float,prop:String,title:String) -> Dictionary:
	var height:float={"locker":111,"drum":78,"panel":89,"tires":68,"pack":70,"desk":70,"crate":62,"safe":61}.get(prop,56)
	var width:float={"locker":62,"panel":66,"pack":60,"case":79,"tires":79,"drum":62,"safe":88}.get(prop,80)
	var rect:=Rect2(roundf(C.GROUND.x+C.PPM*d-width*0.5),429-height,width,height)
	return {"site":site,"key":key,"d":d,"label":"搜索"+title,"rect":rect,"radius":4.55,"sprite":"cache_"+prop}


# A lay-by belongs to a specific edge, measured from its western end. Turning
# around never changes its ID. The two objects occupy the same visible stop.
const STANDS := [
	["邮路包裹","case",{"cloth":1}],["饮水箱","cooler",{"water":1}],
	["养护工具","toolbox",{"scrap":1}],["接线盒","panel",{"wire":1}],
	["露营包","pack",{"bar":1}],["废轮胎","tires",{"spring":1}],
	["紧急药箱","medicine",{"gauze":1}],["封口木箱","crate",{"bolt":3}],
	["旧油桶","drum",{"oil":1}],["值班柜","locker",{"food":1}],
]
static func clusters(w:Dictionary) -> Dictionary:
	var result:={}
	for edge in w.edges:
		var a:String=edge[0]
		var b:String=edge[1]
		if not a in w.nodes or not b in w.nodes or b not in w.nodes[a].links: continue
		if a in ["start","shop","parts"] and b in ["shop","parts","fork"]: continue
		var length:float=w.nodes[a].links[b]*1000.0
		if length<280.0 or not is_finite(length): continue
		var stops:int=ceili(length/240.0)-1
		var key:=a+"|"+b
		var items:=[]
		var gen:=RandomNumberGenerator.new()
		gen.seed=hash([w.seed,key,"road supplies"])
		for j in stops:
			var location:=roundf(length*(j+1)/(stops+1))
			var start:=2*gen.randi_range(0,4)
			for i in 2:
				var def:Array=STANDS[start+i]
				items.append({"key":"layby_%s_%s_%d_%d"%[a,b,j,i],"title":def[0],"prop":def[1],
					"meters":location-6+12*i,"materials":def[2]})
		result[key]=items
	return result
