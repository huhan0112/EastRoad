extends RefCounted

const Layout = preload("res://escape/clinic/layout.gd")
const Space = preload("res://escape/clinic/spatial.gd")
const Sight = preload("res://escape/clinic/sight.gd")
const PATROL := 34.0
const CHASE := 101.0
const ALERT := 5.0
const DETECT := 324.0
const HEAR := 350.0
const REACH := 82.0
const DASH := 302.0
const HIT_RADIUS := 33.0
const BODY_HIT := 17.0
const HEAD := 18.0
const WEAK_HIT := 8.0
const WIRE_HURT := 14.0
const SALVO := 0.16
const CROSSBOW := 4.0
const BREACH := 12.0
const ALARM := 9.0
const ECHO := 1.35


static func noise(b: Dictionary, f: Dictionary, source: Vector2, metres: float) -> void:
	b.noise = metres
	b.noise_at = source
	b.noise_left = ECHO
	for m in f.mobs:
		if m.hp > 0.0 and source.distance_to(m.pos) <= metres * Layout.SCALE:
			m.alert = ALERT
			m.target = source
			m.plan = 0.0


static func _contact(b: Dictionary, m: Dictionary, g: Space, dodge: bool, events: Array) -> void:
	var p: Vector2 = b.pos
	if m.bit or p.distance_to(m.pos) > HIT_RADIUS or not Space.clear(m.pos, p, g.solids):
		return
	# One contact per lunge, including a successful dodge. No second chance roll.
	m.bit = true
	if not dodge:
		b.hurt = 0.26
		events.append({"type": "hurt", "damage": Layout.BITE, "reason": "诊所雾犬扑咬"})


static func _sense(b: Dictionary, m: Dictionary, g: Space, dist: float) -> void:
	if dist <= DETECT and Space.clear(m.pos, b.pos, g.opaque):
		m.target = b.pos
		m.alert = ALERT
		m.seen = true
	else:
		m.seen = false


static func _navigate(m: Dictionary, g: Space, dt: float, goal: Vector2, speed: float) -> void:
	var p: Vector2 = m.pos
	m.plan = maxf(0.0, m.plan - dt)
	if Space.clear(p, goal, g.blocks):
		m.way = goal
		m.plan = 0.0
	elif m.plan <= 0.0 or m.path_revision != g.revision:
		m.way = g.next_point(p, goal)
		m.plan = 0.32
		m.path_revision = g.revision
	var step := p.move_toward(m.way, speed * dt) - p
	if step.length_squared() < 0.0001:
		return
	m.pos = g.slide(p, step)
	var walked := p.distance_to(m.pos)
	if walked > 0.01:
		m.face = p.direction_to(m.pos)
		m.step = fposmod(m.step + walked / 52.0, 1.0)
		m.walk = true


static func _patrol(m: Dictionary, g: Space, dt: float) -> void:
	if m.pause > 0.0:
		m.pause = maxf(0.0, m.pause - dt)
		return
	var goal: Vector2 = m.patrol if m.going_out else m.home
	var p: Vector2 = m.pos
	if p.distance_to(goal) <= 4.0:
		m.going_out = not m.going_out
		m.pause = 1.2
		m.plan = 0.0
		return
	_navigate(m, g, dt, goal, PATROL)


static func step(b: Dictionary, f: Dictionary, g: Space, dt: float, dodge: bool, events: Array) -> void:
	for trap in f.traps:
		if trap.armed and trap.rect.grow(Layout.BODY).has_point(b.pos):
			trap.armed = false
			trap.tripped = true
			b.hurt = 0.30
			noise(b, f, trap.rect.get_center(), ALARM)
			events.append({"type": "hurt", "damage": WIRE_HURT, "reason": "诊所绊线"})
			events.append({"type": "note", "text": "绊线响了，附近的雾犬会循声靠近。"})
	var p: Vector2 = b.pos
	var nearest_sound := HEAR
	var dir := Vector2.ZERO
	for m in f.mobs:
		m.walk = false
		m.hurt = maxf(0.0, m.hurt - dt)
		if m.hp <= 0.0:
			m.dead = minf(1.0, m.dead + dt)
			continue
		m.rest = maxf(0.0, m.rest - dt)
		m.alert = maxf(0.0, m.alert - dt)
		var dist := p.distance_to(m.pos)
		_sense(b, m, g, dist)
		if m.hurt > 0.08:
			continue
		if m.wind > 0.0:
			# Commit to the telegraphed line, even if the player has moved.
			m.wind = maxf(0.0, m.wind - dt)
			if m.wind == 0.0:
				m.dash = Layout.STRIKE
				m.bit = false
		elif m.dash > 0.0:
			m.pos = g.slide(m.pos, m.face * DASH * minf(dt, m.dash))
			_contact(b, m, g, dodge, events)
			m.dash = maxf(0.0, m.dash - dt)
			if m.dash == 0.0:
				m.rest = Layout.REST
		elif m.rest > 1.16:
			continue
		elif m.seen and dist <= REACH and m.rest <= 0.0 and Space.clear(m.pos, p, g.solids):
			m.face = m.pos.direction_to(p) if dist > 0.1 else m.face
			m.wind = Layout.WINDUP
		elif m.alert > 0.0:
			if dist > HIT_RADIUS - 4.0 or not m.seen:
				_navigate(m, g, dt, m.target, CHASE)
			elif dist > 0.1:
				m.face = m.pos.direction_to(p)
		else:
			_patrol(m, g, dt)
		if not m.seen and dist < nearest_sound and (m.walk or m.alert > 0.0 or not f.heard) and not Sight.visible(b, g, m.pos):
			nearest_sound = dist
			dir = p.direction_to(m.pos)
	if dir != Vector2.ZERO and b.foot <= 0.0:
		# Quantise to a direction. Never draw a marker at an unseen actor.
		b.sound = Vector2.from_angle(snappedf(dir.angle(), PI * 0.25))
		b.sound_time = 1.15
		b.foot = 3.5
		if not f.heard:
			f.heard = true
			events.append({"type": "note", "text": "附近传来异响。"})
	_separate(f, g)


static func _separate(f: Dictionary, g: Space) -> void:
	for i in f.mobs.size():
		var a: Dictionary = f.mobs[i]
		if a.hp <= 0.0 or a.wind > 0.0 or a.dash > 0.0:
			continue
		for j in range(i + 1, f.mobs.size()):
			var other: Dictionary = f.mobs[j]
			var delta: Vector2 = a.pos - other.pos
			var distance := delta.length()
			if other.hp > 0.0 and distance < 32.0:
				var push := delta.normalized() if distance > 0.01 else Vector2.LEFT
				a.pos = g.slide(a.pos, push * (32.0 - distance) * 0.5)


# Unattended floors run at coarse intervals. Cooldowns decay, living patrols
# keep moving, and a dog behind a closed door cannot cross it to get home.
static func unattended(f: Dictionary, g: Space, dt: float) -> void:
	f.idle += dt
	if f.idle < 0.25:
		return
	var elapsed: float = f.idle
	f.idle = 0.0
	for m in f.mobs:
		m.hurt = maxf(0.0, m.hurt - elapsed)
		if m.hp <= 0.0:
			m.dead = minf(1.0, m.dead + elapsed)
			continue
		m.seen = false
		m.walk = false
		if m.wind > 0.0 or m.dash > 0.0:
			m.wind = 0.0
			m.dash = 0.0
			m.rest = Layout.REST
		m.rest = maxf(0.0, m.rest - elapsed)
		m.alert = maxf(0.0, m.alert - elapsed)
		if m.alert > 0.0:
			_navigate(m, g, minf(0.25, elapsed), m.target, CHASE * 0.6)
		else:
			_patrol(m, g, minf(0.5, elapsed))


static func _intersect(a: Vector2, unit: Vector2, mid: Vector2, r: float) -> float:
	var rel := mid - a
	var along := rel.dot(unit)
	var sq := r * r - (rel.length_squared() - along * along)
	if sq < 0.0 or along + sqrt(sq) < 0.0:
		return Space.INF_DIST
	return maxf(0.0, along - sqrt(sq))


static func shoot(b: Dictionary, f: Dictionary, g: Space, unit: Vector2, damage: float, weak_factor: float) -> Dictionary:
	var origin: Vector2 = b.pos
	var distance := Space.cast(origin, unit, 960.0, g.solids)
	var victim := {}
	var weak := false
	noise(b, f, origin, CROSSBOW)
	for m in f.mobs:
		if m.hp <= 0.0:
			continue
		var body := _intersect(origin, unit, m.pos, BODY_HIT)
		var head := _intersect(origin, unit, m.pos + m.face * HEAD, WEAK_HIT)
		var impact := minf(body, head)
		if impact < distance:
			victim = m
			distance = impact
			weak = head <= body + 1.0
	var landed := not victim.is_empty()
	var kill := false
	var dealt := 0.0
	if landed:
		dealt = damage * (weak_factor if weak else 1.0)
		victim.hp = maxf(0.0, victim.hp - dealt)
		victim.alert = ALERT
		victim.target = origin
		victim.hurt = 0.20
		kill = victim.hp <= 0.0
		if kill or weak:
			victim.wind = 0.0
			victim.dash = 0.0
			victim.rest = maxf(victim.rest, 0.45)
	var end := origin + unit * distance
	b.shot = {"from": origin, "to": end, "hit": landed, "weak": weak, "damage": dealt}
	b.flash = SALVO
	return {"hit": landed, "kill": kill, "weak": weak, "end": end + Layout.offset(origin),
		"victim_id": String(victim.get("id", "")), "victim_pos": victim.get("pos", origin),
		"victim_kind": int(victim.get("kind", 0))}
