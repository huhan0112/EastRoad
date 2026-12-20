extends RefCounted
## 客站和货场用各自的墙、家具、遭遇与容器。诊所布局不依赖这些数据。
const L = preload("res://escape/clinic/layout.gd")
const NAMES := {"clinic":"旧诊所","east":"东线客站","depot":"货运中心"}
const INTRO := {
	"clinic":"（大厅还有消毒水味。楼梯应该在走廊尽头。）",
	"east":"（广播早就停了。二楼调度室也许留着路单。）",
	"depot":"（吊钩还在晃。找齐机件就走，别在货架间被围住。）",
}
const UP := {
	"clinic":"（药房在西边。脚下那根线，别碰。）",
	"east":"（墙上有撤离路线。先找蓝色的调度柜。）",
	"depot":"（蓝封条没拆过。那批轴承还在里面。）",
}
const TASK := {
	"clinic":["候诊台有柜子，楼梯在东侧","去西侧药房找敷料，小心绊线"],
	"east":["搜行李和票台，沿蓝线找楼梯","进调度室翻查路单，或返回一楼"],
	"depot":["沿黄线绕过装卸区，寻找机件","西北精密库有轴承，留出 2 × 2 格"],
}
const DOOR := {
	"clinic":["两层诊所 · 中险","医疗补给，隔墙有动静","med","herb","bandage"],
	"east":["候车大厅 · 中险","行李与路单，注意售票厅的响动","food","water","paper"],
	"depot":["装卸大厅 · 高险","多只雾犬，重型零件占用四格","tool","gear","bearing"],
}

static func _case(id: String, label: String, pos: Vector2, kinds: Array, style: int, seconds:float) -> Dictionary:
	return {"id":id,"title":label,"seconds":seconds,"kinds":kinds,"rect":Rect2(pos-Vector2(40,24),Vector2(80,48)),"style":style}

static func _door(name: String, x: int, y: int, vertical:bool=false) -> Dictionary:
	var d:=L._door(name,x,y,vertical)
	d.label=name
	return d

static func _wire(id:String, x:int, y:int) -> Dictionary:
	return {"id":id,"rect":Rect2(x,y,4,114),"armed":true,"tripped":false}

static func make(id:String, value:int) -> Dictionary:
	var b:=L.make(value)
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([value,id,"rooms"])
	b.site=id
	var first:=L._floor(1)
	var second:=L._floor(2)
	b.levels=[first,second]
	first.site=id
	second.site=id
	b.stairs=Vector2(1440, 208 if rng.randi_range(0,1) else 752)
	var side:float=720.0 if b.stairs.y<480.0 else 224.0
	var jitter:=rng.randi_range(0,2)*32
	if id=="east":
		# 开放候车厅，北侧双门售票区；可从中央通道直穿，也能从候车椅后绕开。
		first.walls=[Rect2(528,96,24,216),Rect2(1144,96,24,216),
			Rect2(528,312,112,24),Rect2(736,312,224,24),Rect2(1056,312,112,24)]
		first.doors=[_door("售票厅",640,312),_door("票台东门",960,312)]
		first.props=[
			["plant",104,144,78,60],["seats",210,148,216,60],["seats",210,268,216,60],
			["kiosk",116,672,82,86],["luggage",295,786,132,65],
			["counter",577,129,171,60],["cabinet",1064,108,72,67],
			["seats",557,577,225,62],["seats",894,577,225,62],
			["seats",557,712,225,62],["seats",894,712,225,62],
			["gate",1214,322,141,45],["gate",1214,598,141,45],
			["plant",1534,108,80,56],["luggage",1514,786,123,66]]
		first.boxes=[
			_case("east_1_bags","失物行李",Vector2(338+jitter,553),["water","food","cloth"],0,2.5),
			_case("east_1_ticket","售票台",Vector2(849,151),["med","bolt","gear"],2,3.5),
			_case("east_1_kiosk","候车亭抽屉",Vector2(170,613),["water","herb"],0,3.0),
			_case("east_1_luggage","散客行李箱",Vector2(490,707),["cloth"],1,3.5),
			_case("east_1_counter","票台暗格",Vector2(1016,135),["gear","bolt"],2,4.0),
			_case("east_1_gate","闸口工具箱",Vector2(1276,546),["scrap","water"],1,3.0)]
		first.mobs=[L._dog(Vector2(1002,216),Vector2(810,232),0.8),
			L._dog(Vector2(1420,side),Vector2(1232,side),1.1)]
		# 调度室有两扇对开的门，南面敞开的行李道可绕开北侧陷阱。
		second.walls=[Rect2(538,96,24,276),Rect2(538,468,24,201),Rect2(538,765,24,99),
			Rect2(814,308,250,24),Rect2(1064,308,24,184),Rect2(772,634,358,24)]
		second.doors=[_door("调度室",538,372,true),_door("值班室",538,669,true)]
		second.props=[
			["cabinet",116,112,94,66],["kiosk",397,132,84,70],["counter",143,451,178,74],
			["plant",398,751,84,70],["gate",623,230,142,45],
			["counter",856,128,166,78],["seats",845,738,218,60],
			["plant",1194,695,83,68],["seats",1162,296,185,60],
			["luggage",1514,563,116,56]]
		second.boxes=[
			_case("east_2_radio","调度柜",Vector2(218+jitter,285),["gear","tool","bolt"],1,4.0),
			_case("east_2_staff","值班柜",Vector2(1218,443),["herb","med","water"],2,3.0),
			_case("east_2_archive","旧路单柜",Vector2(233,750),["cloth","gear"],0,3.5),
			_case("east_2_bench","调度台抽屉",Vector2(690,154),["water","scrap"],2,3.0),
			_case("east_2_locker","值班行李",Vector2(762,786),["food"],1,3.0),
			_case("east_2_signal","信号工具柜",Vector2(1555,385),["tool","bolt"],1,4.0)]
		second.traps=[_wire("gate_wire",753,321)]
		second.mobs=[L._dog(Vector2(729,546),Vector2(1005,552),0.5)]
	else:
		# 货场的中线通向出口。货架能挡住弩箭，西南工具间可以关门搜索。
		first.walls=[Rect2(80,579,234,24),Rect2(410,579,148,24),Rect2(534,603,24,261),
			Rect2(1072,96,24,231),Rect2(1072,327,151,24),Rect2(1319,327,74,24)]
		first.doors=[_door("工具间",314,579),_door("监工室",1223,327)]
		first.props=[
			["pallet",132,131,138,100],["drums",360,195,113,72],["forklift",594,187,203,98],
			["shelf",553,342,282,64],["shelf",553,552,282,64],
			["workbench",95,740,204,70],["pallet",633,695,160,117],
			["shelf",948,595,210,67],["drums",1100,740,112,77],
			["cabinet",1114,112,99,61],["drums",1530,353,90,70]]
		first.boxes=[
			_case("depot_1_tools","工具间铁柜",Vector2(394,754),["tool","gear","scrap"],1,3.5),
			_case("depot_1_dock","备货木箱",Vector2(284+jitter,368),["bolt","med","scrap"],0,3.0),
			_case("depot_1_pallet","缠膜托盘",Vector2(182,286),["cloth","food"],0,3.0),
			_case("depot_1_forklift","叉车工具格",Vector2(915,218),["tool","gear"],1,4.0),
			_case("depot_1_supervisor","监工桌柜",Vector2(1301,177),["med"],2,3.5),
			_case("depot_1_drums","装卸桶底",Vector2(856,753),["water","scrap"],0,3.0)]
		first.mobs=[L._dog(Vector2(899,476),Vector2(568,493),1.4),
			L._dog(Vector2(1390,side),Vector2(1252,side),0.3)]
		first.traps=[_wire("pallet_wire",1012,431)]
		second.walls=[Rect2(687,96,24,238),Rect2(687,430,24,96),Rect2(80,526,216,24),
			Rect2(392,526,319,24), Rect2(868,219,24,176),Rect2(866,607,362,24)]
		second.doors=[_door("精密库",687,334,true),_door("仓库后门",296,526)]
		second.props=[
			["shelf",104,129,222,70],["workbench",436,119,175,71],["pallet",422,363,136,93],
			["pallet",126,704,137,115],["drums",569,675,108,78],
			["shelf",932,141,243,69],["shelf",953,317,250,72],
			["shelf",928,722,228,72],["pallet",1527,347,99,86]]
		second.boxes=[
			_case("depot_2_precise","蓝封精密箱",Vector2(198+jitter,315),["bearing","gear","sight"],3,5.5),
			_case("depot_2_weapon","安保柜",Vector2(1180,502),["bow","bolt","gear"],1,4.0),
			_case("depot_2_crate","封存木箱",Vector2(186,614),["scrap","cloth"],0,3.5),
			_case("depot_2_bench","校准台",Vector2(499,222),["sight","gear"],2,4.0),
			_case("depot_2_shelf","高架暗格",Vector2(1050,262),["scrap","herb"],1,4.5),
			_case("depot_2_back","仓库后箱",Vector2(1580,648),["food","water"],0,3.0)]
		second.traps=[_wire("vault_wire",806,383)]
		second.mobs=[L._dog(Vector2(595,278),Vector2(392,268),0.4),
			L._dog(Vector2(992,488),Vector2(1287,475),0.6)]
		if rng.randi_range(0,1): second.mobs.append(L._dog(Vector2(334,729),Vector2(532,744),2.3))
	return b

static func room(b:Dictionary) -> String:
	var p:Vector2=b.pos
	var site:String=b.get("site","clinic")
	if site=="clinic": return L.room(b.floor,p)
	if p.x>1320 and absf(p.y-b.stairs.y)<165: return "楼梯厅"
	if site=="east":
		if b.floor==1: return "售票厅" if p.y<320 and p.x>532 and p.x<1168 else "候车大厅"
		return "调度室" if p.x<550 else "行李连廊"
	if b.floor==1: return "工具间" if p.y>590 and p.x<540 else "装卸大厅"
	return "精密库" if p.x<700 and p.y<540 else "仓储层"
