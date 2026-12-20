extends RefCounted
## Local coordinates are road pixels. Art pivots are the saddle, bottom bracket,
## hands, ankle and shoulder sockets. Coordinates are mirrored only at the end,
## so the aim supplied by gameplay is always in screen space.
const BIKE: Texture2D = preload("res://escape/actors/bike11.res")
const BODY: Texture2D = preload("res://escape/actors/field11.res")
const HEAD: Texture2D = preload("res://escape/actors/heads11.res")
const C = preload("res://escape/rules.gd")

const Outfit = preload("res://escape/outfit.gd")
const Wear = preload("res://escape/fieldkit/wear.gd")
const GEAR: Texture2D = preload("res://escape/fieldkit/wear.png")
const SADDLE := Vector2(-19, -86)
const CRANK := Vector2(-6, -35)
const HANDLE := Vector2(46, -98)
const FAR := Color("9991ac")
const SHADOW := Color("1513238c")

var canvas: CanvasItem
var base: Vector2
var mirror: float
var zoom: float
var v: Dictionary
var fits: Array = []
var head: String
var jacket: String
var glove: String
var shoes: String
var scope: bool
var grip_wrap: bool

func _loadout(opt: Dictionary) -> void:
	fits=opt.get("fits",[])
	head=Outfit.piece(opt,0).get("kind","")
	jacket=Outfit.piece(opt,1).get("kind","")
	glove=Outfit.piece(opt,2).get("kind","")
	shoes=Outfit.piece(opt,3).get("kind","")
	var bow:Dictionary=opt.get("bow",{})
	scope=bow.get("scope",false)
	grip_wrap=bow.has("grip")

func _part(key:String,tint:=Color.WHITE) -> void:
	var v0:Array=Wear.SPRITES[key]
	var size:=Vector2(v0[2],v0[3])
	canvas.draw_texture_rect_region(GEAR,Rect2(Vector2(v0[4],v0[5]),size),Rect2(Vector2(v0[0],v0[1]),size),tint)

func _mechanism(prefix:String,loaded:bool) -> void:
	if "brace" in fits:_part(prefix+"brace")
	if "sway" in fits:_part(prefix+"sway")
	if "fast" in fits:_part(prefix+"fast")
	if grip_wrap:_part(prefix+"grip")
	if scope:_part(prefix+"scope")
	if loaded and "broadhead" in fits:_part(prefix+"broadhead")

func _begin(c: CanvasItem, pos: Vector2, look: Dictionary, facing: float, scale: float) -> void:
	canvas = c
	base = pos.round()
	mirror = -1.0 if facing < 0.0 else 1.0
	zoom = maxf(0.01, scale)
	v = look


func _finish() -> void:
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas = null


func _transform(p: Vector2, angle := 0.0, flip := 1.0, stretch := 1.0) -> void:
	var point := (base + Vector2(mirror * p.x, p.y) * zoom).round()
	canvas.draw_set_transform(point, angle * mirror, Vector2(mirror * flip, stretch) * zoom)


func _sprite(tex: Texture2D, src: Rect2, pivot: Vector2, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect_region(tex, Rect2(-pivot, src.size), src, tint)


func _bike_back(spin: float) -> void:
	_transform(Vector2.ZERO)
	_sprite(BIKE, Rect2(112, 140, 208, 16), Vector2(104, 8))
	_sprite(BIKE, Rect2(0, 0, 208, 120), Vector2(104, 120))
	var frame := posmod(roundi(spin * 96.0 / TAU), 24)
	var spoke_uv := Rect2(frame % 8 * 68, floori(frame / 8.0) * 68 + 200, 68, 68)
	for x in [-60, 60]:
		_transform(Vector2(x, -37))
		_sprite(BIKE, spoke_uv, Vector2(34, 34))
		_sprite(BIKE, Rect2(0, 120, 80, 80), Vector2(40, 40))


func _bike_frame(phase: float, park: bool, rack: bool, cargo: bool, _opt: Dictionary = {}) -> void:
	_transform(Vector2.ZERO)
	_sprite(BIKE, Rect2(208, 0, 208, 120), Vector2(104, 120))
	if rack:
		_sprite(BIKE, Rect2(416, 0, 80, 88), Vector2(104, 116))
		if cargo:
			_sprite(BIKE, Rect2(496, 0, 80, 88), Vector2(104, 116))
	if park:
		_sprite(BIKE, Rect2(80, 120, 32, 40), Vector2(32, 40))
	if "frame_brace" in fits:_part("frame")
	if "drive" in fits:_part("drive")
	if "brake" in fits:_part("brake")
	if "patch" in fits:_part("kit")
	if "siren" in fits:_part("lock")
	if "light" in fits:_part("lamp")
	if "wide_rack" in fits:
		_part("panniers")
		if "rack3" in fits or cargo:_part("roll")
	var frame := posmod(roundi(phase * 80.0 / TAU), 16)
	_sprite(BIKE, Rect2(frame % 5 * 80, 404 + floori(frame / 5.0) * 32, 80, 32), Vector2(68, 50))


func _pedal(phase: float, far: bool) -> Vector2:
	var pedal := CRANK + Vector2.from_angle(phase) * 16.0
	var tint := FAR if far else Color.WHITE
	_transform(CRANK, phase)
	_sprite(BIKE, Rect2(112, 120, 24, 10), Vector2(4, 5), tint)
	_transform(pedal)
	_sprite(BIKE, Rect2(112, 130, 16, 8), Vector2(8, 4), tint)
	return pedal


# Planar two-bone solve. Rounding only takes place at draw time. If a pose is
# beyond reach (e.g. one arm bracing while the other shoots), both segments
# extend equally. The glove or boot stays attached to its physical target.
func _joint(a: Vector2, b: Vector2, upper: float, lower: float, bend: float) -> Vector2:
	var d := b - a
	var length := maxf(0.01, d.length())
	var along := clampf(0.5 * (length + (upper * upper - lower * lower) / length), 0.0, length)
	var height := sqrt(maxf(0.0, upper * upper - along * along))
	var unit := d / length
	return a + unit * along + Vector2(-unit.y, unit.x) * bend * height


func _segment(a: Vector2, b: Vector2, src: Rect2, length: float, tint: Color) -> void:
	var vec := b - a
	_transform(a, vec.angle() - PI * 0.5, 1.0, vec.length() / length)
	_sprite(BODY, src, Vector2(12, 9), tint)


func _leg(hip: Vector2, contact: Vector2, pitch: float, far: bool, riding: bool) -> void:
	var tint := FAR if far else Color.WHITE
	var ankle := contact - Vector2(6 if riding else 2, 9 if riding else 10).rotated(pitch)
	var knee := _joint(hip, ankle, 34.0, 32.0, -1.0)
	_segment(knee, ankle, Rect2(56, 192, 24, 52), 32.0, tint)
	if shoes!="":_part("shin_"+shoes,tint)
	_segment(hip, knee, Rect2(32, 192, 24, 52), 34.0, tint)
	_transform(ankle, pitch)
	if shoes=="":_sprite(BODY, Rect2(80, 192, 32, 22), Vector2(9, 11), tint)
	else:_part(shoes,tint)


func _arm(shoulder: Vector2, hand: Vector2, bend: float, far: bool, show_hand := true) -> void:
	var tint := FAR if far else Color.WHITE
	var elbow := _joint(shoulder, hand, 23.0, 22.0, bend)
	_segment(shoulder, elbow, Rect2(v.coat * 24, 128, 24, 40), 23.0, tint)
	if jacket=="raincoat":_part("slicker0",tint)
	_segment(elbow, hand, Rect2(240 + v.coat * 24, 128, 24, 40), 22.0, tint)
	if jacket=="raincoat":_part("slicker1",tint)
	if glove!="":_part("sleeve_"+glove,tint)
	if show_hand:
		_glove(hand, tint)


func _glove(hand: Vector2, tint := Color.WHITE) -> void:
	_transform(hand)
	if glove=="":_sprite(BODY, Rect2(112, 192, 16, 16), Vector2(8, 8), tint)
	else:_part(glove,tint)

func _head(neck: Vector2, pitch: float, side: float, t: float, effort: float, focused: bool) -> void:
	if v.hair == 7 or v.hair == 10:
		var tie := neck + Vector2(-11 * side, -33).rotated(pitch)
		var flow := side * (0.50 * effort + 0.09 * sin(t * 7.0) - 0.47)
		_transform(tie, flow, side)
		_sprite(HEAD, Rect2((v.dye + (8 if v.hair == 10 else 0)) * 40, 832, 40, 34), Vector2(35, 9))
	_transform(neck, pitch, side)
	var face_index: int = v.sex * 30 + v.face * 6 + v.skin
	var blink := fposmod(t + v.face * 0.8 + v.hair * 0.67, 4.8)
	var eyes_index: int = v.sex * 18 + v.eyes + (6 if blink >= 4.69 else (12 if focused else 0))
	var hair_index: int = v.hair * 8 + v.dye
	for id in [face_index, eyes_index + 60, hair_index + 96]:
		_sprite(HEAD, Rect2(id % 12 * 56, floori(id / 12.0) * 52, 56, 52), Vector2(25, 44))
	if head!="":_part(head)
	if effort > 0.73:
		var fall := fposmod(t * 2.4, 1.0)
		var at := Vector2(5 - 3 * fall, -15 + 8 * fall).round()
		canvas.draw_rect(Rect2(at, Vector2(1, 3)), Color(1.0, 0.96, 0.73, 1.0 - fall * 0.8))


func _torso(hip: Vector2, lean: float, side: float, neck: Vector2, t: float, riding: bool) -> void:
	_transform(hip, lean, side)
	_sprite(BODY, Rect2(v.coat * 64, v.sex * 64, 64, 64), Vector2(32, 52))
	if jacket!="":_part(jacket)
	# The shoulder harness pivots with the jacket. Keep the chest clear of straps.
	var bag := hip + Vector2(-16 * side, -21).rotated(lean)
	_transform(bag, lean - 0.06 * side, side)
	_sprite(BODY, Rect2(0, 192, 32, 44), Vector2(16, 22))
	if "quiver" in fits:_part("quiver")
	if v.coat == 0:
		var fold := posmod(floori(t * 12.0), 8)
		_transform(neck + Vector2(-7 * side, 0), (-0.08 if riding else -1.12) * side, side)
		_sprite(BODY, Rect2(fold * 48, 168, 48, 24), Vector2(45, 12))


func _crossbow(grip: Vector2, angle: float, side: float, loaded: bool, recoil: float, reload: float) -> void:
	var draw := 1.0 if loaded and recoil <= 0.0 else 0.0
	if reload >= 0.0:
		draw = smoothstep(0.21, 0.58, reload)
	var slot := roundi(draw * 8.0)
	_transform(grip, angle, side)
	_sprite(BODY, Rect2(0, 244, 72, 48), Vector2(26, 28))
	_sprite(BODY, Rect2(72 + (slot % 7) * 72, 244 + floori(slot / 7.0) * 48, 72, 48), Vector2(26, 28))
	if (reload < 0.0 and loaded and recoil <= 0.0) or reload >= 0.6:
		var lift := 1.0 - smoothstep(0.6, 0.85, reload) if reload >= 0.0 else 0.0
		_sprite(BODY, Rect2(0, 300, 44, 8), Vector2(5 * lift, 13 + lift * 8))
	_mechanism("",(reload < 0.0 and loaded and recoil <= 0.0) or reload>=0.85)
	# The arrow itself belongs to gameplay. Only draw string vibration on release.
	if recoil > 0.0:
		var x := 25.0 - 4.0 * sin(recoil * 4.0 * PI)
		canvas.draw_line(Vector2(25, -22), Vector2(x, -7), Color(1.0, 0.83, 0.52, 0.65 * recoil))
		canvas.draw_line(Vector2(x, -7), Vector2(25, 9), Color(1.0, 0.83, 0.52, 0.65 * recoil))
	_glove(grip)


func _upper(hip: Vector2, lean: float, ride: bool, opt: Dictionary, aim: Vector2,
		t: float, effort: float, stride: float) -> void:
	var armed := bool(opt.get("armed", false))
	var side := -1.0 if armed and aim.x < -0.001 else 1.0
	var recoil := clampf(float(opt.get("recoil", 0.0)), 0.0, 1.0)
	var reload := clampf(float(opt.get("reload", -1.0)), -1.0, 1.0)
	var loading := reload >= 0.0 and armed
	var lower := smoothstep(0.0, 0.18, reload) * (1.0 - smoothstep(0.82, 1.0, reload))
	var pitch := atan2(aim.y, absf(aim.x))
	if armed:
		lean = lerpf(lean, 0.38 if ride else 0.08, 0.64)
		lean += -0.32 if side < 0.0 and ride else 0.0
		lean += side * (0.16 * aim.y + 0.17 * lower - 0.09 * recoil)
		if not ride and side < 0.0:
			lean -= 0.15
		pitch = lerpf(pitch, 0.27, lower) - 0.11 * recoil
	var angle := side * pitch
	var aim_axis := Vector2(cos(pitch) * side, sin(pitch))
	var down := Vector2.DOWN.rotated(angle)
	var neck := hip + Vector2(0, -40).rotated(lean)
	var shoulder := hip + Vector2(-2 * side, -33).rotated(lean)
	var far_shoulder := hip + Vector2(6 * side, -33).rotated(lean)
	var front_hand := HANDLE if ride else hip + Vector2(-1 - stride * 21 if absf(stride) > 0.01 else -8, 10 - absf(stride) * 6)
	var far_hand := HANDLE + Vector2(5, -4) if ride else hip + Vector2(5 + stride * 21, 9 - absf(stride) * 5)
	# Tuck the stock slightly farther out at steep elevations, clearing the face.
	var hold := 30.0 + 6.0 * maxf(0.0, -sin(pitch)) - 6.0 * recoil - 13.0 * lower
	var grip := shoulder + aim_axis * hold + down * (7.0 + lower * 4.0)
	var support := grip + aim_axis * 13.0 + down * 2.0
	var steer := ride and side > 0.0 and far_shoulder.distance_to(far_hand) <= 54.0
	if loading:
		# Lift, draw the string to the latch, take a bolt, then lay it on the rail.
		var pull := smoothstep(0.21, 0.58, reload)
		var reach := smoothstep(0.53, 0.65, reload) * (1.0 - smoothstep(0.65, 0.79, reload))
		var work_hand := grip + aim_axis * (24.0 - 22.0 * pull) - down * 8.0
		work_hand = work_hand.lerp(hip + Vector2(side * 5, -10), reach)
		work_hand += aim_axis * (8.0 * smoothstep(0.65, 0.83, reload))
		var weight := smoothstep(0.04, 0.2, reload) * (1.0 - smoothstep(0.84, 0.97, reload))
		far_hand = (far_hand if steer else support).lerp(work_hand, weight)
	elif armed and not steer:
		far_hand = support
	var draw_far_last := loading and reload > 0.07 and reload < 0.96
	if not draw_far_last:
		_arm(far_shoulder, far_hand, side if not steer else 1.0, true)
	_torso(hip, lean, side, neck, t, ride)
	var nod := 0.05 + 0.09 * effort
	if armed:
		nod = side * clampf(pitch * 0.54 + 0.14 * lower, -0.61, 0.52)
	_head(neck, nod, side, t, effort, armed)
	if armed:
		_arm(shoulder, grip, side, false, false)
		_crossbow(grip, angle, side, bool(opt.get("loaded", false)), recoil, reload)
		if draw_far_last:
			_arm(far_shoulder, far_hand, side, true)
	else:
		_arm(shoulder, front_hand, 1.0, false)


func _cycle(opt: Dictionary, aim: Vector2, t: float, parked: bool) -> void:
	var speed := maxf(0.0, float(opt.get("speed", 0.0)))
	var brake := bool(opt.get("brake", false))
	var moving := bool(opt.get("moving", speed > 0.1))
	var stop := not parked and speed < 0.1 and not moving
	var coast := brake or bool(opt.get("coast", not moving and speed > 0.1))
	var effort := smoothstep(9.0, 24.0, speed) if not coast else 0.0
	var phase := float(opt.get("phase", t * speed * 0.32))
	var spin := float(opt.get("wheel_phase", 2.4 * phase))
	if parked:
		phase = float(opt.get("phase", 0.48))
		spin = 0.0
	elif stop or coast:
		phase = 0.14 if not brake else 0.36
	var rack := bool(opt.get("rack", false))
	_bike_back(spin)
	var rocking := sin(phase * 2.0) if not parked and not stop and not coast else 0.0
	var hip := SADDLE + Vector2(1 + 0.9 * rocking, -6 - rocking)
	if stop:
		hip += Vector2(6, 6)
	var far_pedal := _pedal(phase + PI, true)
	if not parked:
		_leg(hip + Vector2(2, 0), far_pedal, 0.12 - 0.25 * cos(phase), true, true)
	_bike_frame(phase, parked, rack, bool(opt.get("cargo", opt.get("loaded", false))), opt)
	var near_pedal := _pedal(phase, false)
	if parked:
		return
	var lean := 0.70 + 0.22 * effort + rocking * 0.032
	if coast or stop:
		lean = 0.54 if brake else 0.59
	if brake and speed > 1.0:
		hip.x -= 3.0
		lean = 0.58
	if stop:
		_leg(hip, Vector2(-17, -4), 0.38, false, false)
	else:
		_leg(hip, near_pedal, 0.12 + 0.25 * cos(phase), false, true)
	_upper(hip, lean, true, opt, aim, t, effort, 0.0)


func _on_foot(opt: Dictionary, aim: Vector2, t: float, walk: bool) -> void:
	var moving := walk and bool(opt.get("moving", true))
	var phase_speed:float=C.FOOT_PHASE_SPRINT if bool(opt.get("sprint", false)) else C.FOOT_PHASE_WALK
	var phase := float(opt.get("walk_phase", t * phase_speed)) if moving else 0.0
	var stride := cos(phase) if moving else 0.0
	var swing := sin(phase) if moving else 0.0
	var hip := Vector2(-2, -72 + (cos(2.0 * phase) * 2.1 if moving else sin(t * 2.5) * 0.9))
	_transform(Vector2.ZERO)
	canvas.draw_rect(Rect2(-21, -2, 42, 4), SHADOW)
	var front := Vector2(stride * 21, -maxf(0.0, -swing) * 12) if moving else Vector2(-10, 0)
	var back := Vector2(-stride * 21, -maxf(0.0, swing) * 12) if moving else Vector2(11, 0)
	_leg(hip + Vector2(2, 0), back, maxf(0.0, swing) * 0.55, true, false)
	_leg(hip, front, maxf(0.0, -swing) * 0.55, false, false)
	_upper(hip, 0.18 if moving else 0.05, false, opt, aim, t, 0.0, stride)


func paint(c: CanvasItem, pos: Vector2, look: Dictionary, opt: Dictionary) -> void:
	_begin(c, pos, look, float(opt.get("facing", 1.0)), float(opt.get("scale", 1.0)))
	_loadout(opt)
	var mode := str(opt.get("mode", "ride"))
	var t := float(opt.get("t", 0.0))
	var aim: Vector2 = opt.get("aim", Vector2(mirror, 0))
	aim.x *= mirror
	aim = aim.normalized() if aim.length_squared() > 0.00001 else Vector2.RIGHT
	if mode == "walk" or mode == "stand":
		_on_foot(opt, aim, t, mode == "walk")
	else:
		_cycle(opt, aim, t, mode == "park")
	_finish()


func overhead(c: CanvasItem, pos: Vector2, look: Dictionary, aim: Vector2, t: float, moving: bool, armed: bool, opt:Dictionary={}) -> void:
	_begin(c, pos, look, 1.0, 1.5)
	_loadout(opt)
	var angle := aim.angle() + PI * 0.5 if not aim.is_zero_approx() else 0.0
	var step := sin(t * 10.0) if moving else 0.0
	var hair: int = v.hair * 8 + v.dye
	for side in [-1.0, 1.0]:
		_transform(Vector2(6*side,10+6*side*step).rotated(angle),angle)
		if shoes=="":_sprite(BODY,Rect2(600,192,10,14),Vector2(5,7))
		else:_part("top_"+shoes)
		var hand_y: float = -8.0 if armed else 6 * side * step
		_transform(Vector2(12*side,hand_y).rotated(angle),angle)
		if glove=="":_sprite(BODY,Rect2(614,192,8,8),Vector2(4,4))
		else:_part("top_"+glove)
	_transform(Vector2.ZERO, angle)
	if jacket=="":_sprite(BODY, Rect2(160 + v.coat * 40, 192, 40, 48), Vector2(20, 24))
	else:_part("top_"+jacket)
	if "quiver" in fits:_part("top_quiver")
	if armed:
		var loaded:bool=opt.get("loaded",false)
		_transform(Vector2(0,-4+opt.get("kick",0.0)*2).rotated(angle),angle)
		_sprite(BODY, Rect2(560, 192, 40, 48), Vector2(20, 24))
		if loaded:
			c.draw_line(Vector2(0,-25),Vector2(0,-9),Color("ffc871"),1.5)
			c.draw_line(Vector2(-14,-17),Vector2(0,-9),Color("d8ad66"))
			c.draw_line(Vector2(14,-17),Vector2(0,-9),Color("d8ad66"))
		_mechanism("top_",loaded)
		_transform(Vector2.ZERO, angle)
	_sprite(HEAD, Rect2((hair % 16) * 40, 866 + floori(hair / 16.0) * 48, 40, 48), Vector2(20, 24))
	if head!="":_part("top_"+head)
	_finish()
