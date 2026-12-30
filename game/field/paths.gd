extends RefCounted
## World x,z in metres. Foot collision and guidance share this footprint.
const BOUNDS := Rect2i(-24,-3,128,45)
var grid := AStarGrid2D.new()
var obstacles := PackedVector2Array()

static func road(p: Vector2) -> bool:
	if p.x < -24 or p.y < -3.65 or p.y > 41.4: return false
	if p.y <= 4.1: return p.x <= 103
	if p.x > 30: return false
	if absf(p.y-20) <= 3.4 or absf(p.y-38) <= 3.4: return true
	return absf(p.x+20) <= 3.4 or absf(p.x-4) <= 3.4 or absf(p.x-26) <= 3.4

func clear(p: Vector2, margin := 0.) -> bool:
	if not road(p): return false
	for point in obstacles:
		if p.distance_squared_to(point) < pow(.82+margin,2): return false
	return true

func rebuild(blockers: PackedVector2Array) -> void:
	obstacles = blockers
	grid.region = BOUNDS
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(BOUNDS.position.x, BOUNDS.end.x):
		for z in range(BOUNDS.position.y, BOUNDS.end.y):
			grid.set_point_solid(Vector2i(x,z),not clear(Vector2(x,z),.31))

func _closest(p: Vector2) -> Vector2i:
	var base := Vector2i(p.round())
	if grid.is_in_boundsv(base) and not grid.is_point_solid(base): return base
	var best := base
	var dist := INF
	for x in range(base.x-3,base.x+4):
		for z in range(base.y-3,base.y+4):
			var cell := Vector2i(x,z)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): continue
			var d := p.distance_squared_to(Vector2(cell))
			if d < dist:
				best = cell
				dist = d
	return best

func route(p: Vector2, goal: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array([p])
	var cells := grid.get_point_path(_closest(p),_closest(goal))
	for i in range(1,cells.size()-1):
		if cells[i]-cells[i-1] != cells[i+1]-cells[i]:
			result.append(cells[i])
	if not cells.is_empty() and cells[-1].distance_to(goal) > .75:
		result.append(cells[-1])
	result.append(goal)
	return result
