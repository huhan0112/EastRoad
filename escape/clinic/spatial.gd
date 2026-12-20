extends RefCounted

const Layout = preload("res://escape/clinic/layout.gd")
const GRID := 16
const INF_DIST := 100000.0

# All objects below are throwaway geometry caches. Only the floor dictionaries
# belong to a save. Opening a door invalidates pathing, cover and LOS together.
var level: Dictionary
var revision := -1
var solids: Array[Rect2] = []
var blocks: Array[Rect2] = []
var opaque: Array[Rect2] = []
var grid: AStarGrid2D
var _distances: Dictionary = {}


func prepare(f: Dictionary) -> void:
	if is_same(f, level) and revision == f.revision:
		return
	level = f
	revision = f.revision
	solids = Layout.obstacles(f, true)
	opaque = Layout.obstacles(f, false)
	blocks.clear()
	for rect in solids:
		blocks.append(rect.grow(Layout.BODY))
	grid = null
	_distances.clear()


static func nearest(r: Rect2, p: Vector2) -> Vector2:
	return p.clamp(r.position, r.end)


# Slab intersection, in world pixels. One function for shots, sight, navigation
# shortcuts and contact attacks. Touching a corner blocks the ray.
static func cast(a: Vector2, direction: Vector2, limit: float, rects: Array[Rect2]) -> float:
	var ix := 1.0 / direction.x if absf(direction.x) > 0.000001 else 100000000.0
	var iy := 1.0 / direction.y if absf(direction.y) > 0.000001 else 100000000.0
	for r in rects:
		var x0 := (r.position.x - a.x) * ix
		var x1 := (r.end.x - a.x) * ix
		if minf(x0, x1) > limit or maxf(x0, x1) < 0.0:
			continue
		var y0 := (r.position.y - a.y) * iy
		var y1 := (r.end.y - a.y) * iy
		var low := maxf(0.0, maxf(minf(x0, x1), minf(y0, y1)))
		if low < limit and low <= minf(maxf(x0, x1), maxf(y0, y1)):
			limit = low
	return limit


static func clear(a: Vector2, z: Vector2, rects: Array[Rect2]) -> bool:
	var d := (z - a).length()
	return d <= 0.01 or cast(a, (z - a) / d, d, rects) >= d - 0.01


func free_at(p: Vector2) -> bool:
	for rect in blocks:
		if rect.has_point(p):
			return false
	return true


# The largest physics slice is 1/30 s, shorter than every expanded obstacle.
# Slide each axis separately so holding a diagonal never wedges into a door.
func slide(p: Vector2, delta: Vector2) -> Vector2:
	if free_at(p + delta):
		return p + delta
	for step in [Vector2(delta.x, 0.0), Vector2(0.0, delta.y)]:
		if step == Vector2.ZERO:
			continue
		var q: Vector2 = p + step
		if free_at(q):
			p = q
		else:
			var d := cast(p, step.normalized(), step.length(), blocks)
			p += step.normalized() * maxf(0.0, d - 0.06)
	return p


func _make_grid() -> void:
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 108, 60)
	grid.cell_size = Vector2(GRID, GRID)
	grid.offset = grid.cell_size * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for rect in blocks:
		var a := Vector2i(((rect.position - grid.offset) / GRID).ceil())
		# Rect2.has_point excludes the right/bottom edge, while a ray hitting
		# that exact edge counts as blocked. Exclude tangent grid nodes too.
		var z := Vector2i(((rect.end - grid.offset) / GRID).floor()) + Vector2i.ONE
		grid.fill_solid_region(Rect2i(a, z - a).intersection(grid.region))


func _open_cell(p: Vector2) -> Vector2i:
	var cell := Vector2i((p / GRID).floor())
	if not grid.is_point_solid(cell):
		return cell
	var best := INF_DIST
	var result := cell
	for y in range(cell.y - 2, cell.y + 3):
		for x in range(cell.x - 2, cell.x + 3):
			var q := Vector2i(x, y)
			if not grid.region.has_point(q) or grid.is_point_solid(q):
				continue
			var v := grid.get_point_position(q)
			var d := p.distance_squared_to(v)
			if d < best and clear(p, v, blocks):
				best = d
				result = q
	return result


func path(a: Vector2, z: Vector2) -> PackedVector2Array:
	if clear(a, z, blocks):
		return PackedVector2Array([a, z])
	if grid == null:
		_make_grid()
	var start := _open_cell(a)
	var end := _open_cell(z)
	var result := grid.get_point_path(start, end)
	if not result.is_empty():
		result.insert(0, a)
		result.append(z)
	return result


func next_point(a: Vector2, z: Vector2) -> Vector2:
	var route := path(a, z)
	for i in range(route.size() - 1, 0, -1):
		if clear(a, route[i], blocks):
			return route[i]
	# An unreachable sound can still draw a dog up to its side of a closed
	# door. Move no farther than the first obstruction on that bearing.
	var dir := a.direction_to(z)
	var distance := cast(a, dir, a.distance_to(z), blocks)
	if distance > 1.0:
		return a + dir * (distance - 0.5)
	return a


# The estimate uses a second graph with operable doors treated as passable.
# The caller adds a small allowance for the actual 'open' interactions.
func travel(a: Vector2, z: Vector2) -> float:
	var key := Vector4i(roundi(a.x / GRID), roundi(a.y / GRID), roundi(z.x), roundi(z.y))
	if _distances.has(key):
		return _distances[key]
	var route := path(a, z)
	if route.is_empty():
		var prospect := level.duplicate(true)
		for door in prospect.doors:
			door.open = true
		var other = get_script().new()
		other.prepare(prospect)
		route = other.path(a, z)
	var cost := 0.0
	for i in range(1, route.size()):
		cost += route[i - 1].distance_to(route[i]) / Layout.WALK
		for d in level.doors:
			if not d.open and not d.rect.has_point(route[i - 1]) and d.rect.has_point(route[i]):
				cost += 0.65
	_distances[key] = cost if cost > 0.0 else a.distance_to(z) / Layout.WALK
	return _distances[key]
