extends RefCounted
## Real seconds, metres, kg, km/h. World hours are labels, not time multipliers.
const CRUISE:=20.0
const SPRINT:=34.0
const EXHAUSTED:=10.0
const ACCEL:=12.0
const RECOVER_STA:=20.0
const SPRINT_COST:=8.0
const FOOT_WALK:=4.2
const FOOT_SPRINT:=6.8
const FOOT_SPRINT_COST:=11.0
const FOOT_PHASE_WALK:=8.5
const FOOT_PHASE_SPRINT:=12.5
const CHASE_GAIN:=0.45
const RACK_COST:={"scrap":2,"cloth":1}
const NEAR_BIKE:=3.8
const FOOT_LIMIT:=65.0
const TUTORIAL_FOOT_LIMIT:=44.0
const INTERACT_STOP_DISTANCE:=20.0
const GATE_METERS:=48.0
const PLACE_HINT_RADIUS:=0.05
const SIM_STEP:=0.05
const SHOT_TRACE_WINDOW:=0.26
const RISK_DISTANCE:=16.0
const RISK_SAFE:=180.0
const RISK_AFTER:=240.0
const RISK_WINDOW:=120.0
const LOCK_BONUS:=60.0
const RISK_INTERVAL:=60.0
const RISK_COOLDOWN:=600.0
const RISK_CHANCE:=[0.05,0.10,0.20]
const BRAKE:=14.0
const WATER:=0.22
const FOOD:=0.13
const HOUR:=150.0
const REST:={15:12.0,30:22.0,60:40.0}
const FATIGUE:=["精力充沛","轻度疲劳","疲惫","筋疲力尽"]
const RECOVERY:=[1.0,0.80,0.58,0.35]
const SLEEP_HUNT:=0.18
const REST_SAFETY:=45.0
const COOLDOWN:=90.0
const SEARCH:=4.0
const FRONT:=0.12
const FOE_SPEED:=[15.0,26.0]
const FOE_HP:=[16.0,8.0]
const INTERVAL:=[2.4,1.4]
const ACCURACY:=[0.8,0.65]
const DAMAGE:=[12,4]
const DELTA:=[-10.0,0.0,5.0,10.0,20.0,30.0]
const FREQ:=[1.15,1.0,0.85,0.70,0.45,0.25]
const AIM:=[1.10,1.0,0.90,0.75,0.50,0.30]
const PICK_RANGE:=16.0
const GROUND:=Vector2(566,484)
const PPM:=15.5
const RESPAWN:=88.0
const WRECK_X:=0.105
const WATER_X:=0.210
const MAP_X:=0.780
const GUIDES := {
	"intro":["T01","追逐","两只雾犬在追你。"],
	"boost":["T02","加速","按住 D 冲刺，拉开距离。"],
	"ease":["T03","巡航","松开 D，恢复体力。"],
	"brake":["T04","刹车","按住 A 刹停，靠近侧翻车按 E。"],
	"open_bow":["T05","背包","按 B 打开随身背包。"],
	"select_bow":["T05","选中","点击背包里的轻弩。"],
	"equip_bow":["T05","装备","点击「装备」，把轻弩拿在手里。"],
	"close_bag":["T05","返回","按 B 收起背包。"],
	"aim":["T06","瞄准","鼠标对准雾犬，按左键发射。"],
	"reload":["T07","装填","按 R 拉弦，等待装填完成。"],
	"finish":["T07","击杀","瞄准受伤的雾犬，再射一箭。"],
	"drop":["T08","拾取","按 E 拾取雾犬掉落的物资。"],
	"escape":["T08","脱战","按住 D 甩掉另一只雾犬，也可以继续射击。"],
	"stop_water":["T09","停车","到旅行车附近按住 A 刹停，按 E 下车。"],
	"search":["T10","搜索","用 A / D 走到旅行车旁，按 E 搜索。"],
	"take_water":["T10","取水","取出水瓶和修车材料，再关闭搜索。"],
	"open_water":["T11","饮水","按 B 打开背包。"],
	"select_water":["T11","选择","点击随身背包里的水瓶。"],
	"use_water":["T11","使用","点击「使用」恢复 35 水分。"],
	"return":["T12","上车","收起背包，回到自行车旁按 E。"],
	"repair":["T13","维修","停车按 V，用一块废铁修理车架。"],
	"rack":["T14","货架","在载具详情中安装货架，打开背包转存重物。"],
	"scope":["T15","改造","在旧修理棚搜索新弩与瞄具，比较或改装装备。"],
	"crow":["T16","空中威胁","留意投影，仰射腐鸦或趁它爬升时加速。"],
	"map":["T17","路牌","在岔路口取得地图，按 Tab 选路。"],
	"route":["T18","选路","选择目的地后确认路线。停车时按 Q 掉头。"],
	"npc":["T19","幸存者","在红棚或诊所外和幸存者交谈。"],
	"door":["T20","建筑入口","停车下车，走到建筑入口按 E。货架留在室外。"],
	"explore":["T21","室内","用 W A S D 探索。靠近门口随时能按 E 撤离。"],
	"drawer":["T22","搜柜","靠近柜子按 E 逐格搜索，关闭面板可中断。"],
	"stairs":["T23","楼上","从楼梯上二层。先确认补给与退路，小心绊线。"],
	"extract":["T24","撤离","带回战利品。从一楼西门或侧门按 E 撤离。"],
	"east":["T25","东行","回到车旁整理物资，选好下一段路。"]
}

static func factor(delta:float,values:Array) -> float:
	if delta<=DELTA[0]: return values[0]
	for i in range(1,DELTA.size()):
		if delta<=DELTA[i]:
			return lerpf(values[i-1],values[i],inverse_lerp(DELTA[i-1],DELTA[i],delta))
	return values.back()

static func hour(t:float) -> float:
	return fposmod(17.5+t/HOUR,24.0)

static func time_label(t: float) -> String:
	var h:=hour(t)
	return "%02d:%02d"%[floori(h),floori(fposmod(h,1.0)*60)]

static func remain(t:float) -> String:
	if not is_finite(t) or t>1.0e8: return "待确认"
	var n:=maxi(0,ceili(t))
	return "%02d:%02d"%[n/60,n%60]

static func fatigue_stage(value:float) -> int:
	if value>=85: return 3
	if value>=65: return 2
	return 1 if value>=40 else 0

static func distance(meters:float) -> String:
	if not is_finite(meters) or absf(meters)>1.0e7: return "距离待确认"
	return "%d m"%ceili(absf(meters)-0.000001)

static func duration(minutes:int) -> float:
	return HOUR*float(minutes)/60.0
