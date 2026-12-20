extends RefCounted

const Layout = preload("res://escape/clinic/layout.gd")
const Space = preload("res://escape/clinic/spatial.gd")
const RAYS := 432
const NEAR := 360.0
const FAR := 642.0
const PX := Layout.PIXEL
const W := Layout.FOG.x
const H := Layout.FOG.y
const SHADE := 172

var _level: Dictionary
var _revision := -1
var _origin := Vector2.INF
var _direction := Vector2.ZERO
var _mask := PackedByteArray()
var _radii := PackedFloat32Array()
var _horizon := PackedFloat32Array()
var _dirs := PackedVector2Array()
var _dirty := false
var _texture: ImageTexture


static func reach(facing: Vector2, dir: Vector2) -> float:
	return NEAR + (FAR - NEAR) * smoothstep(0.54, 0.97, facing.dot(dir))


static func visible(b: Dictionary, g: Space, point: Vector2) -> bool:
	var rel: Vector2 = point - b.pos
	return rel.length() <= reach(b.face, rel.normalized()) and Space.clear(b.pos, point, g.opaque)


static func explored(f: Dictionary, point: Vector2) -> bool:
	var x := clampi(floori(point.x / PX), 0, W - 1)
	var y := clampi(floori(point.y / PX), 0, H - 1)
	return f.known[y * W + x] != 0


# One angular depth sample per ray, followed by a pixelated fog mask. The
# persisted bit per cell records only terrain. Enemies use exact LOS instead.
func refresh(b: Dictionary, f: Dictionary, g: Space) -> void:
	if is_same(f, _level) and _revision == f.revision and _origin.distance_squared_to(b.pos) < 64.0 and _direction.dot(b.face) > 0.998:
		return
	if _dirs.is_empty():
		for i in RAYS:
			_dirs.append(Vector2.from_angle(TAU * i / RAYS))
		_horizon.resize(RAYS)
		_radii.resize(RAYS)
		_mask.resize(W * H * 2)
		_mask.fill(255)
	_level = f
	_revision = f.revision
	_origin = b.pos
	_direction = b.face
	for i in RAYS:
		var dir := _dirs[i]
		_radii[i] = reach(_direction, dir)
		_horizon[i] = Space.cast(_origin, dir, _radii[i], g.opaque)
	var known: PackedByteArray = f.known
	var index := 0
	for y in H:
		var dy := y * PX + PX * 0.5 - _origin.y
		for x in W:
			var dx := x * PX + PX * 0.5 - _origin.x
			var dsq := dx * dx + dy * dy
			var alpha := SHADE if known[index] else 255
			if dsq < FAR * FAR:
				var a := roundi(atan2(dy, dx) * (RAYS / TAU))
				var dist := sqrt(dsq)
				var radius := _radii[a]
				var stop := _horizon[a]
				# Reveal the illuminated face of the wall, but nothing behind it.
				if dist <= minf(radius, stop + 23.0):
					known[index] = 1
					alpha = roundi(20.0 * smoothstep(50.0, 260.0, dist) +
						132.0 * smoothstep(radius * 0.60, radius, dist))
					if dist > stop:
						alpha = maxi(alpha, 40)
			_mask[2 * index + 1] = alpha
			index += 1
	f.known = known
	_dirty = true


func paint(canvas: CanvasItem, dest: Rect2, map: bool = false) -> void:
	if _mask.is_empty():
		return
	if _dirty:
		var img := Image.create_from_data(W, H, false, Image.FORMAT_LA8, _mask)
		if not _texture:
			_texture = ImageTexture.create_from_image(img)
		else:
			_texture.update(img)
		_dirty = false
	canvas.draw_texture_rect(_texture, dest, false, Color("0b1820" if map else "09131c"))
