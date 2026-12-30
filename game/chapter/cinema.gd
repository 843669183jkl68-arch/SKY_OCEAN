extends RefCounted
## C1S2 局部光效。坐标按 1344 × 756 插画量取，整张图共用一个时间轴。

const ICE := Color("8deaff")
const PEARL := Color("f3ffff")
const FIRE := Color("ffb04e")
const SHARDS := [
	Vector2(535,149),Vector2(622,189),Vector2(716,242),Vector2(776,292),
	Vector2(842,352),Vector2(861,401),Vector2(902,475),Vector2(917,526)
]
static var _halo: GradientTexture2D
static var _last_image := ""
static var _last_words := ""
static var _line_start := 0.0
static var _alarm := false
static var _alarm_start := 0.0


static func paint(app, image: String, who: String, words: String, elapsed: float) -> void:
	if image != _last_image or elapsed < _line_start:
		_alarm = image == "guardian" and _last_image == "rescue"
		_last_image = image
		_line_start = 0.0
		_alarm_start = 0.0
	elif words != _last_words:
		_line_start = elapsed
	_last_words = words
	var page := maxf(0.0, elapsed - _line_start)
	app.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (1280.0 / 1344.0))
	if image in ["guardian","rescue","clash","sever","bridge1","bridge2","bridge3","bridge4"]:
		_rain(app,elapsed)
	match image:
		"clash": _contact(app,elapsed,Vector2(702,346))
		"kneel": _guardian(app,elapsed,page,true)
		"sever": _sever(app, elapsed)
		"rescue":
			if who == "古代石桥" or words.contains("四周骤然一静"):
				_contact(app, elapsed)
		"altar":
			if words.contains("红"):
				var next := not (words.contains("重新变蓝") or words.contains("锁扣"))
				if next != _alarm:
					_alarm_start = elapsed
					_alarm = next
			_altar(app, elapsed, page if not _alarm else elapsed - _alarm_start, words.contains("锁扣"))
		"guardian":
			var release := words.contains("转回蓝") or words.contains("恢复成蓝")
			if release:
				_alarm = false
			elif words.contains("红光") or words.contains("变为红"):
				_alarm = true
			_guardian(app, elapsed, page, release)
		"beacon": _beacon(app, elapsed, page, who == "东方群山")
		"hearth": _hearth(app, elapsed)
		"patrol": _patrol(app, elapsed)
		"mill": _dust(app, elapsed, Vector2(401, 118), Vector2(210, 305), Color("ffe7ad"))
		"forest":
			_glow(app, Vector2(678, 428), 86, ICE, 0.18 + 0.08 * sin(elapsed * 2.0))
			_dust(app, elapsed, Vector2(548, 320), Vector2(370, 190), ICE)
		"wound":
			if words.contains("绿色") or words.contains("绿光"):
				var fade := 1.0 - smoothstep(0.0, 0.55, page) if words.contains("绿光") else smoothstep(0, 0.7, page)
				_glow(app, Vector2(705, 390), 96, Color("a5ffd2"), 0.6 * fade)
			if words.contains("金纹") or words.contains("金色"):
				_glow(app, Vector2(623, 443), 94, FIRE, 0.5 * exp(-1.1 * page))
	app.draw_set_transform(Vector2.ZERO)


static func _glow(app, p: Vector2, radius: float, tint: Color, strength: float) -> void:
	if strength < 0.005 or radius < 0.5:
		return
	if _halo == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0, 0.14, 0.42, 0.72, 1])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.28),
			Color(1, 1, 1, 0.07), Color(1, 1, 1, 0)])
		_halo = GradientTexture2D.new()
		_halo.width = 128
		_halo.height = 128
		_halo.gradient = ramp
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1, 0.5)
	var r := Vector2.ONE * radius
	app.draw_texture_rect(_halo, Rect2(p - r, r * 2.0), false, Color(tint, strength))


# 剑气沿图上两段弧线掠过。冲击与碎片只在切镜时发生一次。
static func _cut(u: float) -> Vector2:
	return Vector2(152,82).bezier_interpolate(Vector2(638,41),Vector2(972,405),Vector2(914,690),u)


static func _sever(app, t: float) -> void:
	if t < 0.83:
		var head := t / 0.45
		var trail := PackedVector2Array()
		var edge := PackedColorArray()
		var haze := PackedColorArray()
		for n in 73:
			var u := n / 72.0
			var a := smoothstep(0.0, 0.08, u) * smoothstep(0, 0.04, head - u) * (1.0 - smoothstep(0, 0.8, head - u))
			trail.append(_cut(u))
			edge.append(Color(PEARL, 0.94 * a))
			haze.append(Color(ICE, 0.32 * a))
		app.draw_polyline_colors(trail, haze, 13.0, true)
		app.draw_polyline_colors(trail, edge, 3.0, true)
		_glow(app, _cut(clampf(head, 0, 1)), 62, PEARL, 0.82 * (1.0 - smoothstep(0.45, 0.65, t)))
	if t > 2.5:
		return
	for i in SHARDS.size():
		var origin: Vector2 = SHARDS[i]
		var age := t - 0.18 - (origin.y - 240.0) * 0.0008
		if age <= 0:
			continue
		_glow(app, origin, 66.0, ICE, 0.8 * exp(-5.4 * age))
		for n in 8:
			var k := i * 8 + n
			var life := 1.44 + 0.52 * cos(k * 9.1)
			if age >= life:
				continue
			var velocity := Vector2.from_angle(k * 2.4) * (60.0 + 42.0 * sin(k * 4.3))
			var p := origin + velocity * (1.0 - exp(-2.3 * age)) + Vector2(12, -36) * age
			if p.x < 516 or (p.x > 968 and p.y < 187):
				continue
			var alpha := (1.0 - smoothstep(0.2, life, age)) * (0.8 + 0.2 * sin(18 * age + k))
			var tail := velocity * 0.18 * exp(-4.0 * age) + Vector2(0.4, -1.1)
			_glow(app, p, 11, ICE, alpha * 0.64)
			app.draw_line(p - tail, p, Color(PEARL, alpha), 1.8, true)


static func _rain(app,t: float) -> void:
	for i in 138:
		var velocity := 450.+fposmod(i*93.2,324.)
		var drop := Vector2(fposmod(49.62*i*i-t*velocity*.54,1380.), fposmod(i*124.7+t*velocity,800.)-24.)
		app.draw_line(drop,drop+Vector2(-.54,1)*(velocity*.028),Color("dcecf72e"),1.1,true)


static func _contact(app, t: float, clash := Vector2(845,303)) -> void:
	if t > 0.88:
		return
	_glow(app, clash, 130, Color("fff1b0"), 0.9 * exp(-6 * t))
	for i in 24:
		var age := t - 0.004 * i
		if age <= 0.0:
			continue
		var v := Vector2.from_angle(2.4 * i) * (282.0 + 110.0 * sin(i * 7.3))
		var p := clash + v * age + Vector2.DOWN * 310.0 * age * age
		if p.x > 550:
			app.draw_line(p, p - (v + Vector2.DOWN * 620 * age) * 0.035,
				Color(Color("ffe6a2"), 1.0 - smoothstep(0.1, 0.75, age)), 1.4, true)


static func _altar(app, t: float, page: float, locking: bool) -> void:
	var center := Vector2(671, 250)
	var red := smoothstep(0.0, 1.25, page) if _alarm else 0.0
	if locking:
		red = 1.0 - smoothstep(0.0, 0.8, page)
	var tint := Color("5ce8ff").lerp(Color("af2718"), red)
	for ring in [Vector2(246, 95), Vector2(197, 72)]:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i in 97:
			var angle := TAU * i / 96.0
			var pos: Vector2 = Vector2.from_angle(angle) * ring
			var intensity := pow(0.5 + 0.5 * cos(3.0 * angle - t * 2.4), 6.0)
			# Keep the gold brackets in front of the inner rim.
			var mask := 1.0
			if ring.x < 200 and ((absf(pos.x) < 32 and pos.y > 0) or (absf(pos.x) > 118 and pos.y < -32)):
				mask = 0.0
			points.append(center + pos)
			colors.append(Color(tint, (0.26 + 0.52 * intensity + 0.12 * red) * mask))
		app.draw_polyline_colors(points, colors, 3.4, true)
	for i in 3:
		var p := center + Vector2.from_angle(0.8 * t + i * TAU / 3.0) * Vector2(246, 95)
		_glow(app, p, 43, tint, 0.5)
	_glow(app, center, 166, tint, 0.13 + 0.10 * sin(t * 3.2) + 0.18 * red)


static func _guardian(app, t: float, page: float, release: bool) -> void:
	var eye := Vector2(834,203) if release else Vector2(979,163)
	var chest := Vector2(947,384) if release else Vector2(995,327)
	var tint := ICE if release else Color("ff4921")
	var energy := (1.-smoothstep(1.4,3.1,t)) if release else .76+.17*sin(t*3.3)
	if release and page == t:
		tint = Color("ff4921").lerp(ICE,smoothstep(0.,.65,t))
	_glow(app,eye,61,tint,.69*energy)
	_glow(app,chest,49,tint,.34*energy)


# 以秒为单位的短脉冲，柔化透镜发光的边缘。
static func _pulse(t: float, start: float, duration: float) -> float:
	var u := t - start
	return smoothstep(0, 0.10, u) * (1.0 - smoothstep(duration - 0.14, duration, u))


static func _signal(t: float) -> float:
	var u := fposmod(t, 4.8)
	return _pulse(u, 0.0, 1.0) + _pulse(u, 1.23, 0.42) + _pulse(u, 1.86, 0.42) + _pulse(u, 2.5, 1.0)


static func _beam(app, p: Vector2, q: Vector2, width: float, energy: float) -> void:
	var normal := (q - p).normalized().orthogonal()
	for side in [-1, 1]:
		var edge := normal * float(side)
		app.draw_polygon(PackedVector2Array([p, q, q + edge * width, p + edge * 5]),
			PackedColorArray([Color(PEARL, energy), Color(ICE, energy * 0.36), Color(ICE, 0), Color(ICE, 0)]))
	_glow(app, p, width * 1.9, ICE, energy * 0.85)
	_glow(app, p, width * 0.6, PEARL, energy)


static func _beacon(app, t: float, page: float, reply: bool) -> void:
	var lens := Vector2(298, 266)
	var power := _signal(t)
	var sky := Vector2(851, 36 + 9 * sin(t * 0.8))
	_beam(app, lens, sky, 69, 0.21 + 0.60 * power)
	_glow(app, sky, 121, PEARL, 0.29 * power)
	if reply:
		var response := _pulse(page, 0.14, 0.42) + _pulse(page, 0.77, 0.42) + _pulse(page, 1.4, 1.0)
		# Keep the reply above the dialogue gradient, on the distant cloud bank.
		var horizon := Vector2(944, 426)
		_glow(app, horizon, 81, ICE, 0.74 * response)
		_glow(app, horizon, 17, PEARL, response)
		app.draw_line(horizon, horizon - Vector2(2, 97), Color(ICE, 0.62 * response), 2, true)


static func _hearth(app, t: float) -> void:
	var heat := 0.6 + 0.20 * sin(5.9 * t) + 0.11 * sin(9.3 * t) + 0.09 * sin(13.8 * t)
	_glow(app, Vector2(1215, 525), 204, FIRE, heat * 0.43)
	_glow(app, Vector2(1223, 532 - heat * 19), 58, Color("ffde71"), heat * 0.67)
	_glow(app, Vector2(501, 474), 76, FIRE, 0.25 + 0.14 * heat)
	for i in 14:
		var u := fposmod(t * (0.46 + 0.18 * sin(i * 3.6)) + i * 0.618, 1.0)
		var p := Vector2(1210 + 22 * sin(i * 7.2) + 6 * sin(i + 10 * u), 542 - 162 * u)
		var alpha := sin(PI * u)
		_glow(app, p, 8.0, FIRE, alpha * 0.52)
		app.draw_line(p, p + Vector2(0.5, 2.6), Color(Color("ffde8a"), alpha), 1.25, true)


static func _patrol(app, t: float) -> void:
	_beam(app, Vector2(1120, 238), Vector2(805, 256 + 13 * sin(0.6 * t)), 35, 0.18 + 0.48 * _signal(t))
	for i in 18:
		var p := Vector2(888 + 76 * sin(i * 2.8) + 6 * sin(i + 0.85 * t), 340 + i * 0.98)
		var alpha := pow(maxf(0, sin(1.8 * t + 2.1 * i)), 4) * 0.5
		app.draw_line(p, p + Vector2(9 + 3 * sin(t + i), 0), Color(PEARL, alpha), 1, true)


static func _dust(app, t: float, start: Vector2, span: Vector2, tint: Color) -> void:
	for i in 32:
		var u := fposmod(i * 0.618 + t * 0.1, 1.0)
		var x := 0.5 + 0.47 * sin(i * 35.3) + 0.09 * sin(i + t * 0.67)
		var p := start + Vector2(x, 1.0 - u) * span
		var alpha := sin(PI * u) * (0.39 + 0.22 * sin(t * 2.8 + i))
		_glow(app, p, 9, tint, 0.43 * alpha)
		app.draw_circle(p, 1.1, Color(tint, alpha))
