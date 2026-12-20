extends RefCounted
## Original two-pixel artwork for this clinic, drawn on a fixed pixel grid and
## packed losslessly. Tile, furniture, door and dog frames share one texture.
const Salvage=preload("res://escape/salvage.gd")
const ATLAS: Texture2D = preload("res://escape/clinic/interior.res")
const HallArt = preload("res://escape/clinic/hall_art.gd")
const Halls = preload("res://escape/clinic/halls.gd")
const Layout = preload("res://escape/clinic/layout.gd")
const Space = preload("res://escape/clinic/spatial.gd")
const Sight = preload("res://escape/clinic/sight.gd")
const Encounter = preload("res://escape/clinic/encounter.gd")
const INK := Color("09131c")
const EDGE := Color("43555c")
const WHITE := Color("f5edda")
const SOFT := Color("a6bbbb")
const GOLD := Color("ffbf64")
const MINT := Color("71d9bd")
const RED := Color("ff7869")
const MARK := Color("10212aeb")
const AREA := Rect2(0, 100, 1200, 460)


static func _sprite(c: CanvasItem, i: int, pos: Vector2, modulate: Color = Color.WHITE) -> void:
	var source := Rect2((i % 8) * 80, 1216 + floori(i / 8.0) * 96, 80, 96)
	c.draw_texture_rect_region(ATLAS, Rect2(pos.round() - Vector2(80, 96), Vector2(160, 192)), source, modulate)


static func _diamond(c: CanvasItem, p: Vector2, radius: float, color: Color) -> void:
	var x := Vector2(radius, 0)
	var y := Vector2(0, radius)
	c.draw_colored_polygon(PackedVector2Array([p + x, p + y, p - x, p - y]), color)


static func _arrow(c: CanvasItem, p: Vector2, dir: Vector2, size: float, color: Color) -> void:
	var d := dir * size
	var n := d.orthogonal() * 0.65
	c.draw_colored_polygon(PackedVector2Array([p + d, p - d * 0.62 + n, p - d * 0.26, p - d * 0.62 - n]), color)


static func _tag(u, anchor: Vector2, label: String, color: Color, width: float = 0.0) -> void:
	var w := width if width > 0 else 15.0 + label.length() * 14.0
	var left := (anchor - Vector2(roundf(w * 0.5), 12)).round()
	if not AREA.grow(-14.0).has_point(anchor):
		return
	u.box(Rect2(left, Vector2(w, 25)), MARK, Color(color, 0.50))
	u.txt(label, left.x + 4, left.y + 5, 12, color, w - 8, 1)


static func _objects(u, b: Dictionary, f: Dictionary, off: Vector2, reduced: bool) -> void:
	var c: CanvasItem = u.c
	var light := 1.0 if reduced else 0.91 + 0.09 * sin(u.t * 2.2)
	for box in f.boxes:
		var p: Vector2 = box.rect.get_center() + off
		if box.get("empty",false):
			_sprite(c,box.style,p,Color("717e81"))
			continue
		var tone:Color=Salvage.TINT[box.get("tier",0)]
		u.glow(p,Vector2(180,127),Color(tone,0.2*light))
		_sprite(c, box.style, p)
		var hi := p + Vector2(30, -49 if box.style == 3 else -30)
		_diamond(c, hi, 8, Color("3c2719"))
		_diamond(c,hi,5,tone)
		_diamond(c,hi,2,INK if box.get("state",0)==2 else WHITE)
		for i in range(box.get("tier",0)+1):
			u.box(Rect2(hi.x-7+i*4,hi.y+11,3,4),tone)
		if box.get("state",0)==1: c.draw_arc(hi,11,-PI/2,PI/2,10,MINT,2)
	var stair: Vector2 = b.stairs + off
	u.glow(stair, Vector2(275, 252), Color(0.38, 0.95, 0.74, 0.26 * light))
	_sprite(c, 4 if b.floor == 1 else 5, stair)
	for wire in f.traps:
		var a: Vector2 = wire.rect.position + off + Vector2(2, 0)
		var z: Vector2 = wire.rect.end + off - Vector2(2, 0)
		if wire.armed:
			c.draw_line(a + Vector2.RIGHT, z + Vector2.RIGHT, INK, 3.0)
			c.draw_line(a, z, Color("fc9067"), 1.0)
			var y := 0.5 if reduced else fposmod(u.t * 0.60, 1.0)
			var glint := a.lerp(z, y)
			c.draw_line(glint - Vector2(0, 4), glint + Vector2(0, 4), WHITE, 2)
			u.glow(glint, Vector2(38, 38), Color("ff403baa"))
			_sprite(c, 13, a)
			_sprite(c, 13, z)
		else:
			_sprite(c, 13, a, Color("637676"))
			_sprite(c, 13, z, Color("637676"))
			c.draw_line(a, a + Vector2(-16, 14), Color("513b3b"), 2)
			c.draw_line(z, z + Vector2(12, -20), Color("513b3b"), 2)
	if not reduced:
		# Drifting dust, lit only in the west door beam and the window shafts.
		for i in 58:
			var pos := Vector2(90 + i * 53 % 290, 435 + i * 29 % 124)
			if b.floor == 2 or i > 22:
				pos = Vector2(195 + i * 151 % 1370, 122 + i * 23 % 142)
			var pixel := pos + off + Vector2(sin(u.t * 0.52 + i) * 8.0, cos(u.t * 0.70 + i) * 5.0)
			u.box(Rect2(pixel.round(), Vector2(2, 2)), Color(0.99, 0.94, 0.75, 0.27 + 0.24 * sin(i + u.t)))


static func _landmarks(u, b: Dictionary, f: Dictionary, g: Space, off: Vector2) -> void:
	var p: Vector2 = b.pos
	if b.floor == 1:
		for key in ["west", "side"]:
			var gate := Layout.exit_pos(key)
			var west: bool = key == "west"
			if Sight.visible(b, g, gate):
				var point := gate + off + Vector2(-44 if west else 44, 0)
				_arrow(u.c, point, Vector2.LEFT if west else Vector2.RIGHT, 16, MINT)
				u.glow(gate + off, Vector2(110, 180), Color("72f7ba41"))
	for door in f.doors:
		var pt: Vector2 = door.rect.get_center()
		var visible_face := Space.nearest(door.rect, p)
		var seen := Sight.visible(b, g, visible_face)
		if not seen and not Sight.explored(f, pt):
			continue
		var state := 2 if door.broken else (1 if door.open else 0)
		var vertical: bool = door.rect.size.y > door.rect.size.x
		var tone := Color.WHITE if seen else Color("516476")
		_sprite(u.c, (9 if vertical else 6) + state, pt + off, tone)

static func _dog_frame(m: Dictionary) -> int:
	if m.hp <= 0.0:
		return 19 + mini(4, floori(m.dead * 14.0))
	if m.hurt > 0.0:
		return 16 + clampi(floori((0.20 - m.hurt) * 15), 0, 2)
	if m.wind > 0.0:
		return 8 + clampi(floori((1.0 - m.wind / Layout.WINDUP) * 4), 0, 3)
	if m.dash > 0.0:
		return 12 + clampi(floori((1.0 - m.dash / Layout.STRIKE) * 4), 0, 3)
	return floori(m.step * 8.0) % 8 if m.walk else 2


static func _dog(u, m: Dictionary, off: Vector2, g: Space, reduced: bool) -> void:
	var c: CanvasItem = u.c
	var pos: Vector2 = (m.pos + off).round()
	var frame := _dog_frame(m)
	var source := Rect2(frame % 8 * 48, 1408 + floori(frame / 8.0) * 40, 48, 40)
	var tint := Color.WHITE
	if m.hp <= 0.0:
		tint = Color("968581")
		u.glow(pos + Vector2(4, 7), Vector2(116, 75), Color("5a1516c0"))
	elif m.wind > 0.0:
		var ratio: float = 1.0 - m.wind / Layout.WINDUP
		var dist := Space.cast(m.pos, m.face, Encounter.DASH * Layout.STRIKE + Encounter.HIT_RADIUS, g.solids)
		var dst: Vector2 = pos + m.face * dist
		c.draw_line(pos, dst, Color("ff71433e"), 36.0)
		c.draw_line(pos, dst, Color("ff9d7370"), 2.0)
		c.draw_arc(pos, 36, -PI * 0.5, -PI * 0.5 + TAU * maxf(0.01, ratio), 32, RED, 3)
		_tag(u, Vector2(pos.x, maxf(116.0, pos.y - 50)), "扑咬", RED, 55)
	elif m.hurt > 0.0 and not reduced:
		tint = Color(1.55, 1.24, 1.1)
	u.glow(pos + Vector2(4, 6), Vector2(95, 73), Color("000512bb"))
	c.draw_set_transform(pos, m.face.angle(), Vector2.ONE)
	c.draw_texture_rect_region(ATLAS, Rect2(-48, -40, 96, 80), source, tint)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if m.hp > 0:
		u.glow(pos + m.face * Encounter.HEAD, Vector2(29, 27), Color("ff53179e"))
		if not m.has("role") and (m.hp < Layout.HEALTH or m.alert > 0.0):
			u.box(Rect2(pos.x - 21, pos.y - 34, 42, 5), INK)
			u.bar(Rect2(pos.x - 20, pos.y - 33, 40, 3), m.hp / Layout.HEALTH, RED)


static func _shot(u, b: Dictionary, off: Vector2, reduced: bool) -> void:
	if b.flash <= 0.0:
		return
	var shot: Dictionary = b.shot
	var point: Vector2 = shot.to + off
	var alpha: float = b.flash / Encounter.SALVO
	var tone := RED if shot.hit else GOLD
	u.c.draw_line(shot.from + off, point, Color(WHITE, alpha), 2.0)
	u.glow(point, Vector2(72, 72), Color(tone, alpha * 0.8))
	for j in 5:
		var v := Vector2.from_angle(j * TAU * 0.2)
		var q := point + v * (8.0 if reduced else 6.0 + (1.0 - alpha) * 17.0)
		u.c.draw_line(q, q + v * 5.0, Color(tone, alpha), 2.0)


static func _noise(u, b: Dictionary, off: Vector2, reduced: bool) -> void:
	if b.noise_left <= 0.0:
		return
	var strength: float = b.noise_left / Encounter.ECHO
	var col := GOLD if b.noise == Encounter.CROSSBOW else RED
	if not reduced:
		var progress := 1.0 - strength
		var extent:float=minf(117.0,b.noise*Layout.SCALE) if b.noise==Encounter.CROSSBOW else b.noise*Layout.SCALE
		var radius: float = extent * (1.0 - strength * strength)
		u.c.draw_arc(b.noise_at + off, radius + 1.0, 0, TAU, 96, Color(col, strength * 0.4), 1.5)
		if progress > 0.11:
			u.c.draw_arc(b.noise_at + off, radius * 0.86, 0, TAU, 96, Color(col, strength * 0.18), 1.0)


func paint(u, b: Dictionary, f: Dictionary, g: Space, sight: Sight, actors, look: Dictionary, face: Vector2, moving: bool, armed: bool, reduced: bool, _seconds: int, overlay:=Callable(), gear:Dictionary={}) -> void:
	var off := Layout.offset(b.pos)
	var hero: Vector2 = b.pos + off
	var c: CanvasItem = u.c
	var src := Rect2(0, 608 * (int(b.floor) - 1), 992, 608)
	if f.has("site"):
		HallArt.draw(u,b,f,off)
	else:
		c.draw_texture_rect_region(ATLAS, Rect2(off - Vector2(128, 128), Vector2(1984, 1216)), src)
	_objects(u, b, f, off, reduced)
	u.glow(hero + face * 128.0, Vector2(646, 510), Color("ffe9bb2b"))
	u.glow(hero, Vector2(246, 208), Color("ffeac62b"))
	sight.paint(c, Rect2(off, Vector2(1728, 960)))
	_noise(u, b, off, reduced)
	_landmarks(u, b, f, g, off)
	for m in f.mobs:
		if Sight.visible(b, g, m.pos) and AREA.grow(86.0).has_point(m.pos + off):
			_dog(u, m, off, g, reduced)
	if overlay.is_valid():overlay.call()
	if armed:
		var limit := Space.cast(b.pos, face, 158.0, g.solids)
		for k in range(49, floori(limit), 10):
			var q := hero + face * k
			c.draw_line(q, q + face * 3.0, Color("ffda934d"), 1.5)
		if limit < 158:
			_diamond(c, hero + face * limit, 3.0, GOLD)
	_shot(u, b, off, reduced)
	u.glow(hero + Vector2(1, 14), Vector2(82, 44), Color("061018ee"))
	c.draw_arc(hero, 32.0, face.angle() + 1.65, face.angle() + 4.63, 22, Color("9affe0bc"), 2.0)
	actors.overhead(c, hero, look, face, u.t, moving, armed, gear)

static func _map_label(u, p: Vector2, label: String, color: Color, w: int) -> void:
	u.box(Rect2(p - Vector2(w * 0.5, 12), Vector2(w, 24)), Color("0c1821ec"))
	u.txt(label, p.x - w * 0.5 + 3, p.y - 8, 12, color, w - 6, 1)


func map(u, b: Dictionary, f: Dictionary, g: Space, sight: Sight, seconds: int) -> void:
	var gate := "西门" if b.entry == "west" else "侧门"
	var title := "%s平面图    %dF" % [Halls.NAMES[b.get("site","clinic")], b.floor]
	var hint := "从%s进入   ·   返回原门约 %d 秒" % [gate, seconds]
	var panel := Rect2(84, 47, 1032, 578)
	u.dim(0.64)
	u.panel(panel, title, hint, false)
	u.button("close", Rect2(1059, 62, 36, 36), "×", "quiet")
	var scale := 0.50
	var offset := Vector2(168, 112)
	var body := Rect2(offset + Layout.AREA.position * scale, Layout.AREA.size * scale)
	u.box(body.grow(3), Color("33474d"), EDGE)
	var annotations := []
	for wall in f.walls:
		u.box(Rect2(offset + wall.position * scale, wall.size * scale), Color("91a49b"))
	for prop in f.props:
		var rect := Rect2(offset + Vector2(prop[1], prop[2]) * scale, Vector2(prop[3], prop[4]) * scale)
		u.box(rect, Color("203039"), Color("495b61"))
	for d in f.doors:
		var rect := Rect2(offset + d.rect.position * scale, d.rect.size * scale)
		if d.open:
			u.box(rect, Color("345959"), Color("669486"))
		else:
			u.box(rect, Color("c18b55"), GOLD)
	sight.paint(u.c, Rect2(offset, Vector2(1728, 960) * scale), true)
	u.box(body.grow(3), Color.TRANSPARENT, EDGE, 2.0)
	if b.floor == 1:
		for gate_name in ["west", "side"]:
			var gate_pt := Layout.exit_pos(gate_name)
			if b.entry == gate_name or Sight.explored(f, gate_pt):
				var p := offset + gate_pt * scale
				var west: bool = gate_name == "west"
				u.box(Rect2(p - Vector2(5, 25), Vector2(10, 50)), MINT)
				_map_label(u, p + Vector2(-42 if west else 42, 0), "西门" if west else "侧门", MINT, 60)
	if b.floor == 2 or Sight.explored(f, b.stairs):
		var p: Vector2 = offset + b.stairs * scale
		u.box(Rect2(p - Vector2(26, 24), Vector2(52, 48)), Color("294c4b"), MINT)
		for k in 6:
			u.box(Rect2(p + Vector2(-19, -18 + k * 7), Vector2(38, 2)), MINT)
		annotations.append([p - Vector2(0, 38), "上二楼" if b.floor == 1 else "下一楼", MINT, 72])
	for box in f.boxes:
		var center: Vector2 = box.rect.get_center()
		if Sight.explored(f, center):
			var point: Vector2 = offset + center * scale
			var completed:bool=box.get("empty",false)
			var tone:Color=SOFT if completed else Salvage.TINT[box.get("tier",0)]
			_diamond(u.c,point,6 if completed else 8,tone)
			_diamond(u.c,point,4,INK)
			var mark:String=["","◐ ","✓ ",""][box.get("state",0)]
			annotations.append([point+Vector2(0,22),"空" if completed else mark+box.title,tone,58 if completed else 110])
	for t in f.traps:
		if t.armed and Sight.explored(f, t.rect.get_center()):
			var p: Vector2 = offset + t.rect.get_center() * scale
			u.box(Rect2(p - Vector2(2, 24), Vector2(4, 48)), RED)
			annotations.append([p - Vector2(0, 38), "绊线", RED, 54])
	for note in annotations:
		_map_label(u, note[0], note[1], note[2], note[3])
	for m in f.mobs:
		if m.hp > 0.0 and Sight.visible(b, g, m.pos):
			_arrow(u.c, offset + m.pos * scale, m.face, 9.0, RED)
	var you: Vector2 = offset + b.pos * scale
	u.c.draw_circle(you, 13.0, INK)
	u.c.draw_circle(you, 13.0, WHITE, false, 1.5)
	_arrow(u.c, you, b.face, 10.0, WHITE)
	var legend := [["你的位置", WHITE], ["楼梯 ／ 出口", MINT], ["柜子", GOLD], ["危险", RED], ["已探索", Color("567681")], ["未知", Color("0b1820")]]
	for i in legend.size():
		var x := 130.0 + i * 155.0
		u.box(Rect2(x, 576, 13, 13), legend[i][1], EDGE)
		u.txt(legend[i][0], x + 22, 573, 13, SOFT, 122)
