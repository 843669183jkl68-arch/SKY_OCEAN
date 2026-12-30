extends RefCounted
## P01-10. Keep the finish behind an explicit player action, even in fast tests.
const SHATTER := 5.65
const OPENING := 6.9
const HIT := 0.59
const FREEZE := 0.095
const FALL := 1.93
const STILL := 2.0
const SLAB := Vector2(586, 422)
const THROW := preload("res://art/powder.jpg")
const DUST := Color("ffe483")
const GLASS := Color("d9ffff")
const EDGE := Color("0b0d20")
const Veil := preload("res://battle/veil.gd")
const Poses := preload("res://actors/poses.gd")
const DOWN := "res://art/folio/wolf_down.png"
var resting: Texture2D
const HERO := Vector2(426, 394)
const LIA := Vector2(225, 450)
const BEAST := Vector2(825, 432)
const READY := Vector2(474, 395)
const END_BEAST := Vector2(758, 429)

var armed: bool
var waiting := false
var fast_forward := false
var striking := false
var elapsed := 0.0
var music: AudioStreamPlayer
var original_db := 0.0


func _init(has_sword: bool) -> void:
	if ResourceLoader.exists(DOWN):
		resting = load(DOWN)
	armed = has_sword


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
		hero += Vector2(26, 44) * counter
	var wolf := BEAST + Vector2(-202, -17) * leap + Vector2(135, 14) * recoil
	wolf.y -= sin(leap * PI) * 76
	wolf.x += 7.0 * sin(b.clock * 32.0) if t > SHATTER else 0.0
	var toss := smoothstep(4.94, SHATTER, t)
	var lia := LIA + Vector2(21, 0) * smoothstep(4.82,4.94,t)
	var recovering := t >= SHATTER
	_wolf(b,wolf,2 if t < 1.5 else (4 if recovering else 0))
	var reagent := "stance"
	if t >= 1.38 and t < 2.0: reagent = "kneel"
	elif t >= 4.82 and t < 4.94: reagent = "ready"
	elif t >= 4.94 and t < 5.24: reagent = "throw"
	elif t >= 5.24 and t < SHATTER: reagent = "recover"
	elif recovering: reagent = "guard" if t < 6.22 else "idle"
	_party(b,"lia",lia,reagent)
	var pose := "guard"
	if t >= 0.32 and t < 0.56: pose = "dash"
	elif t >= 0.56 and t < 0.67: pose = "ready"
	elif t >= 0.67 and t < 0.82: pose = "slash" if armed else "punch"
	elif t >= 0.82 and t < 1.11: pose = "hurt"
	elif t >= 1.11 and t < 1.61: pose = "crouch"
	elif t >= 1.61 and t < SHATTER: pose = "idle"
	elif t >= 6.22: pose = "charge"
	_party(b,_hero_id(),hero,pose)
	if t >= 0.72 and t < 1.04:
		var contact := HERO + Vector2(-19,-38) + (Vector2.ZERO if armed else Vector2(26,44))
		var point := Poses.tip(_hero_id(),"slash" if armed else "punch",contact,Poses.HEIGHT)
		_sparks(b,point,(t - 0.72) / 0.32)
	if t >= 4.94 and t < SHATTER:
		var bottle := Poses.tip("lia","throw",lia,Poses.HEIGHT).lerp(SLAB,toss)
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
	var pose := _finisher(t)
	var tint := Color.WHITE.darkened(0.39 * collapse)
	if impact >= 0.0:
		tint = tint.lerp(Color("ffc890"), 1.0 - smoothstep(0, 0.18, impact))
	b.draw_set_transform_matrix(camera())
	if armed and t < HIT:
		_takeup_glow(b, t)
	_party(b,"lia",Vector2(246,450),"stance" if t < 1.3 else "idle")
	_wolf_fall(b, wolf, recoil, collapse, tint)
	if t > 0.24 and t < 0.76:
		_dirt(b, READY, (t - 0.24) / 0.52, -1)
	if collapse > 0.15:
		_dirt(b, wolf, (collapse - 0.15) / 0.85, 1)
	if armed and t > 0.46 and t < 0.91:
		_afterimage(b, t)
	_party(b,_hero_id(),hero,pose,breath)
	if armed and elapsed < 0.44:
		var sparkle := sin(PI*smoothstep(0.07,0.43,elapsed))
		var glint := Poses.tip("hero",pose,hero,Poses.HEIGHT)
		b._diamond(glint,sparkle*2.5,sparkle*13,Color.WHITE)
		b._diamond(glint,sparkle*8,sparkle*1.8,GLASS)
	if elapsed < HIT + 0.48:
		_powder(b, 1.25 + elapsed)
	if impact >= 0.0 and impact < 0.56:
		_contact(b, impact)


func _position(t: float) -> Vector2:
	var windup := smoothstep(0.0, 0.24, t)
	var drive := smoothstep(0.24, 0.67, t)
	var stride := Vector2(135 if armed else 148, 15)
	var release := smoothstep(0.9, 1.24, t)
	return READY + Vector2(-13, 6) * windup + drive * stride + Vector2(-12 * release, -13 * sin(PI * drive))


func _hero_id() -> String:
	return "hero" if armed else "hero_unarmed"


func _finisher(t: float) -> String:
	if t < 0.12: return "charge"
	if t < 0.24: return "crouch"
	if t < 0.42: return "dash"
	return Poses.swing("heavy",(t-HIT)*0.72,armed)


func _takeup_glow(b, t: float) -> void:
	var amount := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.42, HIT, t))
	b.draw_rect(Rect2(-100, -100, 1480, 900), Color(0.02, 0.10, 0.17, 0.23 * amount))


func _afterimage(b, t: float) -> void:
	# Use exactly the same cels as the freeze frame, even while the camera zooms.
	var times := [0.51,HIT,HIT+0.108]
	for n in 2:
		var a: float = times[n]
		var z: float = times[n+1]
		var fade := 1.0-smoothstep(z,z+0.21,t)
		var progress := smoothstep(a,z,t)
		var start := Poses.tip("hero",_finisher(a),_position(a),Poses.HEIGHT)
		var finish := Poses.tip("hero",_finisher(z),_position(z),Poses.HEIGHT)
		var bend := start.lerp(finish,0.64)+Vector2(48,-66 if n == 0 else 54)
		b.effects.cut(b,start,bend,finish,14,GLASS,fade*0.83,progress)
		b.effects.cut(b,start+Vector2(0,14),bend+Vector2(-18,12),finish,3,DUST,fade*0.8,progress)


func _contact(b, t: float) -> void:
	var center := Poses.tip(_hero_id(),_finisher(HIT),_position(HIT),Poses.HEIGHT)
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
		_wolf(b,foot,frame,tint)
		return
	# One complete resting pose, facing left. Switch behind the impact dust.
	if collapse < 0.38 or not resting:
		_wolf(b,foot,3,tint)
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


func _shadow(b, foot: Vector2, radius: float) -> void:
	var world := camera()
	b.draw_set_transform_matrix(world * Transform2D(0,Vector2(1,0.25),0,foot+Vector2(0,-3)))
	b.draw_circle(Vector2.ZERO,radius,Color("07112077"))
	b.draw_set_transform_matrix(world)


func _wolf(b, foot: Vector2, frame: int, tint := Color.WHITE) -> void:
	_shadow(b,foot,104)
	if b.frames.has("wolf"):
		b.draw_texture_rect(b.frames.wolf[frame],Rect2(foot-Vector2(144,208),Vector2(-288,208)),false,tint)


func _party(b, actor: String, foot: Vector2, pose: String, breath := 1.0) -> void:
	_shadow(b,foot,43)
	Poses.draw(b,actor,pose,foot,Poses.HEIGHT*breath)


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
