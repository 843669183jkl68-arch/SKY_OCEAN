extends RefCounted
## P01-10. Keep the finish behind an explicit player action, even in fast tests.
const SHATTER := 5.65
const OPENING := 6.9
const HIT := 0.59
const FREEZE := 0.095
const FALL := 1.93
const STILL := 2.0
const BOTTLE_START := Vector2(282, 356)
const SLAB := Vector2(586, 422)
const THROW := preload("res://art/powder.jpg")
const DUST := Color("ffe483")
const GLASS := Color("d9ffff")
const EDGE := Color("0b0d20")
const Veil := preload("res://battle/veil.gd")
const DOWN := "res://art/folio/wolf_down.png"
var resting: Texture2D
const HERO := Vector2(426, 394)
const LIA := Vector2(225, 450)
const BEAST := Vector2(825, 432)
const READY := Vector2(474, 395)
const RUN := preload("res://actors/hero_motion.png")
const GRIP_FRACTION := 0.843
const SWORD_SIZE := 108.0
const END_BEAST := Vector2(758, 429)

var armed: bool
var blade: Texture2D
var waiting := false
var fast_forward := false
var striking := false
var elapsed := 0.0
var music: AudioStreamPlayer
var original_db := 0.0


func _init(has_sword: bool, texture: Texture2D = null) -> void:
	if ResourceLoader.exists(DOWN):
		resting = load(DOWN)
	armed = has_sword
	blade = texture


func strike() -> void:
	if waiting:
		waiting = false
		striking = true
		elapsed = 0.0


func step(b, delta: float) -> bool:
	if waiting:
		return false
	var last: float = elapsed
	elapsed += maxf(delta, 0.4) if fast_forward else delta
	if not striking:
		if last < 0.72 and elapsed >= 0.72:
			b._fx("guard" if armed else "hit")
		if last < SHATTER and elapsed >= SHATTER:
			b._fx("guard")
		if last < SHATTER + 0.22 and elapsed >= SHATTER + 0.22:
			b._fx("wolf")
		if elapsed >= OPENING:
			waiting = true
			elapsed = OPENING
		return false
	if last < HIT and elapsed >= HIT:
		b.rules.finish_wolf()
		b._fx("hit")
		var audio = b.get_tree().get_first_node_in_group("audio")
		if audio:
			music = audio.get("music")
			if music:
				original_db = music.volume_db
				music.volume_db = -80
	if elapsed >= FALL + STILL:
		restore_music()
		return true
	return false


func restore_music() -> void:
	if is_instance_valid(music):
		music.volume_db = original_db
		music = null


func camera() -> Transform2D:
	if not striking:
		return Transform2D.IDENTITY
	var hit_time := elapsed - HIT
	var close := smoothstep(0.05, HIT, elapsed) * (1.0 - smoothstep(0.16, 1.16, hit_time))
	var zoom := 1.0 + close * 0.53
	var aim := Vector2(607, 314)
	var offset := Vector2(640, 280).lerp(aim, close)
	var shift := Vector2(640, 353) - offset * zoom
	if hit_time > 0.0 and hit_time < 0.24:
		shift += Vector2(sin(hit_time * 95), cos(hit_time * 120)) * 5.5 * pow(1.0 - hit_time / 0.24, 2)
	return Transform2D(0, Vector2.ONE * zoom, 0, shift)


func _bars(b) -> void:
	b.draw_set_transform(Vector2.ZERO)
	if striking:
		b.draw_rect(Rect2(0,0,1280,68),EDGE)
		b.draw_rect(Rect2(0,652,1280,68),EDGE)
		return
	Veil.sky(b)


func paint(b) -> void:
	_bars(b)
	var hero_name: String = b.rules.units[0].name
	var lia_name: String = b.rules.units[1].name
	if striking:
		b.cutin.ornaments(b)
		_last_hit(b)
		_bars(b)
		return
	var t := elapsed
	if t >= 2.0 and t < 4.82:
		b.draw_texture_rect(THROW,Rect2(0,0,1280,720),false)
		Veil.sky(b)
		if t < 3.86:
			_caption(b, lia_name, hero_name + "！闭上眼睛！")
		else:
			_caption(b, hero_name, "什么？！")
		return
	var leap := smoothstep(0.08, 0.68, t)
	var recoil := smoothstep(0.76, 1.59, t)
	var sidestep := smoothstep(0.27, 0.64, t)
	var hero := HERO + Vector2(-19, -38) * sidestep + Vector2(67, 39) * recoil
	if not armed:
		# Step inside the foreleg's reach instead of striking from sword range.
		var counter := smoothstep(0.39, 0.72, t) * (1.0 - smoothstep(0.72, 1.18, t))
		hero += Vector2(85, 34) * counter
	var wolf := BEAST + Vector2(-202, -17) * leap + Vector2(135, 14) * recoil
	wolf.y -= sin(leap * PI) * 76
	wolf.x += 7.0 * sin(b.clock * 32.0) if t > SHATTER else 0.0
	var stoop := sin(smoothstep(1.38, 2.65, t) * PI)
	var toss := smoothstep(4.72, SHATTER, t)
	var lia := LIA + Vector2(21, 0) * toss
	var recovering := t >= SHATTER
	_sprite(b, "wolf", wolf, 2 if t < 1.5 else (4 if recovering else 0), true)
	_sprite(b, "lia", lia, 1 if stoop > 0.1 else (2 if toss > 0 else 0), false, 1.0 - 0.12 * stoop)
	var slip := sin(smoothstep(0.7, 1.3, t) * PI)
	var angle := lerpf(-1.12, 0.46, smoothstep(0.45, 0.76, t)) + slip * 0.46
	angle -= 1.20 * smoothstep(1.42, 1.94, t)
	_hero(b, hero, 3 if t < 1.44 else (4 if recovering and not waiting else 0), angle, 1.0, slip)
	if t >= 0.72 and t < 1.04:
		_sparks(b, Vector2(513, 343), (t - 0.72) / 0.32)
	if t >= 4.82 and t < SHATTER:
		var bottle := BOTTLE_START.lerp(SLAB, toss)
		bottle.y -= 176 * sin(toss * PI)
		_bottle(b, bottle, toss * TAU)
	if recovering:
		_powder(b, t - SHATTER)
	if t < 1.95:
		_caption(b, "", "剑锋擦过魔狼的前腿，长剑险些脱手。" if armed else "侧身避开猛扑，反击只擦过了魔狼的前腿。")
	elif t < 3.86:
		_caption(b, lia_name, hero_name + "！闭上眼睛！")
	elif t < 4.85:
		_caption(b, hero_name, "什么？！")
	elif waiting:
		_caption(b, lia_name, "就是现在！")
		Veil.focus(b,Rect2(424,623,432,60),true,b.clock)
		b._mid("Enter / 点击    ·    " + ("挥剑追击" if armed else "徒手追击"), 640, 662, 22, b.SEA, 490)
		b._diamond(Vector2(757, 197 + 5 * sin(b.clock * 4)), 9, 16, b.GOLD)
		b._panel(Rect2(682, 448, 152, 42), b.INK, b.GOLD)
		b._mid("魔狼失衡", 758, 476, 19, b.GOLD, 150)
	else:
		_caption(b, "", "玻璃瓶砸向石板，淡黄色的药粉猛地散开。" if recovering else "莉娅掷出了手里的玻璃瓶。")


# Action time pauses at the instant the edge makes contact, while the camera,
# chips of crystal and dust continue on real time.
func _last_hit(b) -> void:
	var t := elapsed - clampf(elapsed - HIT, 0.0, FREEZE)
	var impact := elapsed - HIT
	var recoil := smoothstep(HIT, 1.36, t)
	var collapse := smoothstep(1.25, FALL - FREEZE, t)
	var breath := 1.0 + smoothstep(1.02, 1.48, t) * 0.016 * sin(t * 7.6)
	var wolf := END_BEAST + Vector2(236 * recoil, -absf(sin(recoil * PI * 2)) * 16)
	var hero := _position(t)
	var pose := 0
	if t > 1.18:
		pose = 1
	elif t > 0.93:
		pose = 3
	elif t > 0.44:
		pose = -4
	elif t > 0.24:
		pose = -3
	elif t > 0.075:
		pose = 3
	var tint := Color.WHITE.darkened(0.39 * collapse)
	if impact >= 0.0:
		tint = tint.lerp(Color("ffc890"), 1.0 - smoothstep(0, 0.18, impact))
	b.draw_set_transform_matrix(camera())
	if armed and t < HIT:
		_takeup_glow(b, t)
	_sprite(b, "lia", Vector2(246,450), 0)
	_wolf_fall(b, wolf, recoil, collapse, tint)
	if t > 0.24 and t < 0.76:
		_dirt(b, READY, (t - 0.24) / 0.52, -1)
	if collapse > 0.15:
		_dirt(b, wolf, (collapse - 0.15) / 0.85, 1)
	if armed and t > 0.46 and t < 0.91:
		_afterimage(b, t)
	_hero(b, hero, pose, _angle(t), breath)
	if elapsed < HIT + 0.48:
		_powder(b, 1.25 + elapsed)
	if impact >= 0.0 and impact < 0.56:
		_contact(b, impact)


func _position(t: float) -> Vector2:
	var windup := smoothstep(0.0, 0.24, t)
	var drive := smoothstep(0.24, 0.67, t)
	var stride := Vector2(117 if armed else 144, 15)
	var release := smoothstep(0.9, 1.24, t)
	return READY + Vector2(-13, 6) * windup + drive * stride + Vector2(-12 * release, -13 * sin(PI * drive))


func _angle(t: float) -> float:
	var raise := smoothstep(0.05, 0.36, t)
	var arc := smoothstep(0.42, 0.705, t)
	var settle := smoothstep(0.82, 1.57, t)
	return -0.74 - 0.63 * raise + 1.98 * arc - 0.31 * settle + 0.035 * settle * sin(t * 7.6)


func _takeup_glow(b, t: float) -> void:
	var amount := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.42, HIT, t))
	b.draw_rect(Rect2(-100, -100, 1480, 900), Color(0.02, 0.10, 0.17, 0.23 * amount))


func _afterimage(b, t: float) -> void:
	# The trail samples the moving wrist and blade, not a fixed circle.
	var previous := Vector2.ZERO
	var inner := Vector2.ZERO
	for i in 17:
		var ratio := i / 16.0
		var past := maxf(0.44, t - (1.0 - ratio) * 0.175)
		var hand := _position(past) + Vector2(36, -82.5)
		var axis := Vector2.from_angle(_angle(past))
		var tip := hand + axis * (SWORD_SIZE * GRIP_FRACTION)
		var root := hand + axis * lerpf(88.0, 28.0, ratio)
		if i > 0 and tip.distance_squared_to(previous) > 0.02:
			var opacity := ratio * (1.0 - smoothstep(0.7, 0.90, t))
			b.draw_line(previous, tip, Color(GLASS, opacity * 0.87), 3.0, true)
			b.draw_line(inner, root, Color(DUST, opacity * 0.7), 1.75, true)
			b.draw_line((previous + tip) * 0.5, (inner + root) * 0.5, Color(GLASS, opacity * 0.24), previous.distance_to(tip) + 1.0, true)
		previous = tip
		inner = root


func _contact(b, t: float) -> void:
	var center := Vector2(661, 330) if armed else Vector2(630, 332)
	# The edge continues through the contact during the existing hit stop.
	var fade := 1.0-smoothstep(0.13,0.39,t)
	var progress := smoothstep(-0.04,0.12,t)
	if armed:
		b.effects.cut(b,center+Vector2(-159,-191),center+Vector2(61,-45),center+Vector2(119,151),32,DUST,fade,progress)
		b.effects.cut(b,center+Vector2(-99,-188),center+Vector2(93,-12),center+Vector2(101,119),7,GLASS,fade,progress)
	else:
		for k in 3:
			var offset := Vector2(0,32*k-32)
			b.effects.cut(b,center+offset-Vector2(151,0),center-offset*0.31,center+Vector2(166,-14)+offset,9,DUST,fade,progress)
	b.effects.burst(b,center,t*0.87,DUST,1.57,true)


func _dirt(b, origin: Vector2, p: float, sign_x: int) -> void:
	for i in 15:
		var point := origin + Vector2(sign_x * (28 + 6 * i) * p, -sin(p * PI) * (6 + 4 * (i % 6)))
		b.draw_circle(point, 2 + 8 * p, Color(Color("c99763"), (1.0 - p) * 0.48))


func _wolf_fall(b, foot: Vector2, recoil: float, collapse: float, tint: Color) -> void:
	if collapse == 0 or not b.frames.has("wolf"):
		var frame := 4 if recoil < 0.05 else (2 if recoil < 0.68 else 3)
		_sprite(b, "wolf", foot, frame, true, 1.0, tint)
		return
	# One complete resting pose, facing left. Switch behind the impact dust.
	if collapse < 0.38 or not resting:
		_sprite(b,"wolf",foot,3,true,1.0,tint)
		return
	var world := camera()
	b.draw_set_transform_matrix(world * Transform2D(0.0,Vector2(1,0.17),0.0,foot))
	b.draw_circle(Vector2.ZERO,126,Color("07091d88"))
	b.draw_set_transform_matrix(world)
	var dims := resting.get_size() * (308.0/resting.get_width())
	var p := foot - Vector2(dims.x*0.5,dims.y+11*(1-collapse))
	b.draw_texture_rect(resting,Rect2(p,dims),false,tint)


func _caption(b, who: String, line: String) -> void:
	Veil.wash(b,Rect2(62,513,1156,102),Color("090c20ac"))
	if not who.is_empty():
		b._mid(who, 640, 548, 19, b.GOLD, 650)
	b._mid(line, 640, 593, 24, b.IVORY, 1110)


func _sprite(b, id: String, foot: Vector2, frame: int, flip := false, vertical := 1.0, tint := Color.WHITE) -> void:
	var size := Vector2(288, 208) if id == "wolf" else Vector2(120, 144)
	var world := camera()
	b.draw_set_transform_matrix(world * Transform2D(0, Vector2(1, 0.25), 0, foot + Vector2(0, -3)))
	b.draw_circle(Vector2.ZERO, size.x * 0.36, Color("07112077"))
	b.draw_set_transform_matrix(world * Transform2D(0, Vector2(-1 if flip else 1, vertical), 0, foot.round()))
	if id == "hero" and frame < 0:
		# The forward stride has the fist raised and the shoulder rotated into the cut.
		b.draw_texture_rect_region(RUN, Rect2(-84, -144, 168, 144), Rect2(-frame * 112, 192, 112, 96))
	elif b.frames.has(id):
		b.draw_texture_rect(b.frames[id][frame], Rect2(-size.x * 0.5, -size.y, size.x, size.y), false, tint)
	else:
		b.draw_circle(Vector2(0, -36), 36, tint)
	b.draw_set_transform_matrix(world)


func _hero(b, foot: Vector2, pose: int, angle: float, breath := 1.0, slip := 0.0) -> void:
	_sprite(b, "hero", foot, pose, false, breath)
	if not armed:
		return
	# Anchors are measured from the frame's bottom centre in source pixels.
	var wrist := Vector2(17, -32)
	match pose:
		-3: wrist = Vector2(23, -59)
		-4: wrist = Vector2(24, -55)
		3: wrist = Vector2(11, -34)
	var hand := foot.round() + wrist * Vector2(1.5, 1.5 * breath)
	var world := camera()
	var pivot := world * Transform2D(angle + PI * 0.5, hand)
	b.draw_set_transform_matrix(pivot)
	var tip_y := -SWORD_SIZE * GRIP_FRACTION - 4.5 * slip
	if blade:
		var w := SWORD_SIZE * blade.get_width() / float(blade.get_height())
		b.draw_texture_rect(blade, Rect2(-w / 2, tip_y, w, SWORD_SIZE), false)
	else:
		# The untextured silhouette is only needed for standalone battle tests.
		b.draw_colored_polygon(PackedVector2Array([Vector2(-5, -12), Vector2(-4, -79), Vector2(0, tip_y), Vector2(4, -79), Vector2(5,-12)]), GLASS)
		b.draw_rect(Rect2(-13, -14, 26, 5), DUST)
		b.draw_rect(Rect2(-3, -9, 6, 23), Color("56342a"))
		b.draw_circle(Vector2(0, 14), 4, DUST)
	if striking and elapsed < 0.44:
		var fraction := smoothstep(0.07, 0.43, elapsed)
		var sparkle := sin(PI * fraction)
		var glint := Vector2(-3, lerpf(-25, tip_y + 5, fraction))
		b._diamond(glint, sparkle * 2.5, sparkle * 13, Color.WHITE)
		b._diamond(glint, sparkle * 8, sparkle * 1.8, GLASS)
	# Wrap the knuckles over the leather after drawing the hilt behind them.
	b.draw_rect(Rect2(-5,-6,10,12), Color("392837"))
	b.draw_rect(Rect2(-4,-5,8,10), Color("bd7050"))
	for i in 3:
		b.draw_rect(Rect2(-2, -5 + i*3, 6, 2), Color("ffcea1"))
	b.draw_rect(Rect2(-5, -4, 4, 7), Color("eaa477"))
	b.draw_rect(Rect2(-4, -5, 3, 3), Color("ffe2b6"))
	b.draw_set_transform_matrix(world)


func _bottle(b, pos: Vector2, angle: float) -> void:
	b.draw_set_transform(pos, angle)
	b.draw_rect(Rect2(-5,-21,10,14), GLASS)
	b.draw_rect(Rect2(-6,-23,12,6), Color("ae6740"))
	b.draw_circle(Vector2.ZERO, 14, EDGE)
	b.draw_circle(Vector2.ZERO, 12, GLASS)
	b.draw_circle(Vector2(0, 2), 10, DUST)
	b.draw_circle(Vector2(-6, -6), 3, Color.WHITE)
	b.draw_set_transform(Vector2.ZERO)


func _powder(b, seconds: float) -> void:
	var fade := 1.0 - smoothstep(0.5, 1.70, seconds)
	for i in 22:
		var v := Vector2(-165 + i * 17, -172 - (i % 5) * 39)
		var point := SLAB + v * seconds + Vector2(0, 480 * seconds * seconds)
		if point.y < SLAB.y + 8:
			b.draw_line(point, point + Vector2(4, 9).rotated(i * 1.71), GLASS, 2.5, true)
	for i in 58:
		var radius := 1.0 - exp(-seconds * 4.8)
		var angle := i * 2.4
		var cloud := Vector2(cos(angle) * 115, sin(angle) * 80) * (0.3 + (i % 8) * 0.10)
		var center := SLAB + (cloud + Vector2(50, -86)) * radius - Vector2(0, seconds * 40)
		b.draw_circle(center, (17 + (i % 7) * 5) * radius, Color(DUST, 0.26 * fade))
		b.draw_circle(center + cloud * 0.38, 2.5, Color(b.IVORY, fade))


func _sparks(b, point: Vector2, progress: float) -> void:
	var fade := 1.0 - progress
	if fade < 0.02: return
	for i in 16:
		var ray := Vector2.from_angle(i * 2.4 + .18 * sin(i * 3.74))
		var length := 14.0 + (i * 31 % 55)
		var tip := point + ray * (length + progress * (63 + (i % 3) * 31))
		var tail := tip - ray * length * fade
		var width := (2.0 + i % 4) * fade
		var core := tail.lerp(tip, .28)
		var tint := GLASS if i % 4 == 0 else Color("ffb550")
		b.draw_line(tail, core, Color(tint, .54 * fade), width * 1.6, true)
		b.draw_line(core, tip, Color(tint, .86 * fade), width, true)
		b.draw_line(tail, tip, Color(Color.WHITE, fade), .95, true)
