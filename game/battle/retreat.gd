extends Control
## E03 · C1S2 7-1. Nothing in this encounter owns the caller's party.
signal finished(won: bool, unhurt: bool, damaged: bool)

const Veil := preload("res://battle/veil.gd")
const UI := preload("res://ui/nautical.gd")
const Actors := preload("res://actors.gd")
const BLADE := preload("res://art/blade.png")
var effects := preload("res://battle/impact.gd").new()
const GUARDIAN := "res://art/storm/retreat.jpg"
const GOLD := Veil.GOLD
const IVORY := Veil.SILVER
const SEA := Veil.LILAC
const RUST := Color("ff9779")
const MIST := Color("cbd2ec")
const DARK := Veil.INK
const ICE := Color("95eaff")
const ARMOR := 9999
const HIT := 0.68
const STRIKE := 1.42
const DURATION := 2.65
const TRAP := Vector2(290, 516)
const PLATE := Vector2(864, 305)
const COLUMN := Vector2(687, 451)
const ROUTE := ["灯塔平台", "断柱", "石阶", "绞盘", "桥头"]
const ACTIONS := ["疾退", "回护", "启动机关", "试攻"]
const HAZARDS := ["长戟直刺", "侧翼追击", "横扫石阶", "震地重击"]
const WARNINGS := [
	"红光锁定领队。迅速离开落点，避开直刺。",
	"莉娅落在后方。折返接应，把她拉入断墙后。",
	"长戟封住石阶。躲到矮墙后，或扳动绞盘让重锚撞向守卫。",
	"桥头就在前方。趁长戟落地前，冲出震波范围。"
]
const BARKS := [
	"别跟它硬拼！快往山下走，我们得想办法甩开它！",
	"我能自己走！你小心它后面的那只手！",
	"你要是还能听得见我说话，就赶紧跑！格雷大叔教你的剑术里总该有这一招吧！"
]
enum { DASH, HELP, TRAP_LEVER, PROBE }

var turn := 1
var accepting := false
var elapsed := 0.0
var hp: Array[int] = []
var maxima: Array[int] = []
var names: Array[String] = []
var unhurt := true
var damaged := false
var shattered := false
var guardian_hp := ARMOR
var attacks := 0
var _armed := false
var _clock := 0.0
var _font: Font
var _back: Texture2D
var _bridge := false
var _cursor := DASH
var _action := DASH
var _done := false
var _actor := 0
var _target := 0
var _hit := false
var _struck := false
var _first_miss := false
var _rescued := -1
var _loss := [0, 0]
var _bark := ""
var _hint := ""
var _hint_time := 0.0
var arrived := [false, false]


func begin(party: Dictionary, armed: bool) -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = get_theme_default_font()
	_armed = armed
	_bridge = ResourceLoader.exists(GUARDIAN)
	_back = load(GUARDIAN if _bridge else "res://art/beacon.jpg")
	for i in 2:
		var unit: Dictionary = party.heroes[i]
		names.append(unit.name)
		maxima.append(maxi(1, int(unit.max_hp)))
		hp.append(maxima[i])
	accepting = true
	set_process_input(true)
	set_process(true)
	queue_redraw()


func _fx(id: String) -> void:
	get_tree().call_group("audio", "play_fx", id)


func _rect(i: int) -> Rect2:
	return Rect2(114 + 264*i, 606, 253, 45)


func _input(event: InputEvent) -> void:
	if _done or hp.is_empty() or not is_visible_in_tree():
		return
	if event is InputEventKey:
		var k: int = event.keycode
		if not event.pressed or event.echo or k in [KEY_F2, KEY_F11] or (event.alt_pressed and k in [KEY_ENTER, KEY_KP_ENTER]):
			return
		if not accepting:
			return
		if k in [KEY_LEFT, KEY_UP, KEY_A, KEY_W]:
			_select(posmod(_cursor-1, 4))
		elif k in [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_S]:
			_select((_cursor+1) % 4)
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F, KEY_Z, KEY_J]:
			_commit(_cursor)
		elif k >= KEY_1 and k <= KEY_4:
			_commit(k-KEY_1)
		else:
			return
		get_viewport().set_input_as_handled()
	elif accepting and (event is InputEventMouseMotion or event is InputEventMouseButton):
		for i in 4:
			if _rect(i).has_point(event.position):
				_select(i)
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_commit(i)
					get_viewport().set_input_as_handled()
				return


func _select(i: int) -> void:
	if i != _cursor:
		_cursor = i
		_hint_time = 0
		_fx("select")


func _evades(action: int) -> bool:
	match action:
		DASH: return turn in [1,4]
		HELP: return turn in [2,3]
		TRAP_LEVER: return turn == 3
	return false


func _commit(action: int) -> void:
	if not accepting:
		return
	_cursor = action
	if action == TRAP_LEVER and turn != 3:
		_hint = "第三轮经过绞盘时才能启动机关。" if turn < 3 else "已越过绞盘，快到桥头了！"
		_hint_time = 2.0
		_fx("select")
		return
	_action = action
	accepting = false
	elapsed = 0
	_hit = false
	_struck = false
	_first_miss = false
	_actor = 0 if hp[0] > 0 else 1
	_target = 1 if turn == 2 and hp[1] > 0 else _actor
	_rescued = hp.find(0) if action == HELP else -1
	_loss = [0, 0]
	_bark = ""
	if action == PROBE:
		attacks += 1
		if hp[1] > 0:
			_bark = BARKS[0 if attacks == 1 else 2]
	elif action == HELP and _actor == 0:
		_bark = BARKS[1]
	elif turn == 1:
		_bark = BARKS[0]
	_fx("click")


func _player_impact() -> void:
	_hit = true
	if _rescued >= 0:
		hp[_rescued] = ceili(maxima[_rescued] * 0.65)
		_fx("heal")
	elif _action == TRAP_LEVER:
		guardian_hp -= 640
		damaged = true
		_fx("hammer")
	elif _action == PROBE:
		_fx("guard" if _armed and _actor == 0 else "magic")
	else:
		_fx("select")


func _enemy_impact() -> void:
	_struck = true
	if _evades(_action):
		_first_miss = not shattered
		shattered = true
		_fx("hammer" if _first_miss else "guard")
		return
	for i in 2:
		if turn <= 2 and i != _target:
			continue
		var rate := 0.65 if turn <= 2 else 0.55
		_loss[i] = mini(hp[i], ceili(maxima[i]*rate))
		hp[i] -= _loss[i]
	unhurt = false
	_fx("hit")


func _process(delta: float) -> void:
	if _done or hp.is_empty():
		return
	_clock += delta
	_hint_time -= delta
	queue_redraw()
	if accepting:
		return
	elapsed += delta
	if elapsed >= HIT and not _hit:
		_player_impact()
	if elapsed >= STRIKE and not _struck:
		_enemy_impact()
	var alive := hp[0] > 0 or hp[1] > 0
	if turn == 4 and alive and _struck:
		for i in 2:
			# With one incapacitated, wait for the survivor to pick up the other.
			arrived[i] = _stride(i) >= 1.0 if hp[i] > 0 else elapsed >= 2.11 and _stride(1-i) >= 1.0
	if elapsed < DURATION:
		return
	if not alive or (arrived[0] and arrived[1]):
		_done = true
		set_process_input(false)
		set_process(false)
		finished.emit(arrived[0] and arrived[1], unhurt, damaged)
		return
	if turn == 4:
		return
	turn += 1
	_cursor = DASH
	_hint_time = 0
	accepting = true


func _text(s: String, x: float, y: float, width: float, px: int, tint: Color, center := false) -> void:
	while px > 12 and _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	draw_string_outline(_font, Vector2(x,y+1),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,px,3,Color("040719ab"))
	draw_string(_font, Vector2(x,y), s, HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT, width, px, tint)


func _tag(s: String, center: Vector2, width: float, tint: Color) -> void:
	Veil.wash(self,Rect2(center.x-width/2-15,center.y-19,width+30,38),DARK)
	_text(s, center.x-width/2+7, center.y+6, width-14, 17, tint, true)


func _header() -> void:
	UI.fade(self,Rect2(0,0,702,114),Color("0a0c20c9"),Veil.DIM)
	_text("保护莉娅，抵达山下撤离点",38,46,364,22,IVORY)
	_text("两人同时失能则撤离失败",38,108,350,14,MIST)
	_text("第 %d / 4 轮" % turn,399,46,104,17,GOLD,true)
	var progress := turn-1
	if not accepting and _struck and hp[0]+hp[1] > 0 and (turn < 4 or (arrived[0] and arrived[1])):
		progress += 1
	for i in 5:
		var x := 40+i*110
		var c := GOLD if i == progress else (SEA if i < progress else MIST)
		if i < 4:
			draw_line(Vector2(x+75,78),Vector2(x+94,78),c,1,true)
		UI.star(self,Vector2(x,78),8 if i == progress else 4,c)
		_text(ROUTE[i],x+10,84,61,14,c)
	for i in 2:
		var y := 20+65*i
		var hue := Veil.HP if hp[i] > maxima[i]*0.35 else RUST
		UI.fade(self,Rect2(956,y,324,61),Veil.DIM,Color("090b21eb"))
		_text(names[i],1020,y+24,136,18,IVORY)
		_text("失能" if hp[i] == 0 else "%d / %d" % [hp[i],maxima[i]],1153,y+24,103,16,hue,true)
		Veil.gauge(self,Rect2(1022,y+38,218,5),hp[i],maxima[i],hue)
	_text("全队无伤" if unhurt else "队员受伤",1126,169,126,16,SEA if unhurt else RUST,true)
	Veil.wash(self,Rect2(729,459,452,78),Color("090b21be"),0.23)
	_text("古代港口守卫     Lv. ???",785,481,330,17,GOLD,true)
	Veil.gauge(self,Rect2(829,489,242,4),guardian_hp,ARMOR,RUST)
	_text("极度危险     %d / %d" % [guardian_hp,ARMOR],785,515,330,15,IVORY,true)


func _advice() -> String:
	if _hint_time > 0:
		return _hint
	match _cursor:
		DASH:
			return "冲出落点，倒地同伴由另一人带走。适合躲避直刺与震地重击。"
		HELP:
			return "折返扶起同伴，借矮墙躲避侧击与横扫。无法挡住直刺与震波。"
		TRAP_LEVER:
			return "释放悬锚，撞开守卫并打断横扫。" if turn == 3 else "第三轮才能接触石阶旁的绞盘。"
	return "试探青铜重甲的防御力。本轮无法躲避长戟。"


func _report() -> String:
	if not _struck:
		if _action == PROBE and _hit:
			return "敌人的防御远超你的攻击能力。"
		if _action == TRAP_LEVER and _hit:
			return "重锚撞开守卫，横扫偏离石阶！"
		return WARNINGS[turn-1]
	if hp[0]+hp[1] == 0:
		return "两人均已失去行动能力，撤离失败。"
	if turn == 4:
		if not (arrived[0] and arrived[1]):
			return "带上同伴，一起撤往桥头！"
		var result := "带上失能同伴，抵达古石桥。" if 0 in hp else "两人抵达古石桥。"
		return result + ("  全程无伤" if unhurt else "  已安全撤离") + ("  ·  机关命中" if damaged else "")
	if _first_miss:
		return "长戟落空，巨大的石柱被一击粉碎！"
	if _evades(_action):
		return "借掩体避开攻势，继续下撤。" if _action == HELP else "重锚击中守卫，横扫落空。"
	return "同伴失去行动能力！回护可扶起，疾退时可带走。" if 0 in hp else "未能避开长戟，注意下一次攻击的落点。"


func _hud() -> void:
	_header()
	UI.fade(self,Rect2(0,499,1280,221),Veil.DIM,Color("05071bed"),true)
	if accepting:
		Veil.wash(self,Rect2(66,554,1148,45),Color("0a0d21a8"))
		_text(HAZARDS[turn-1],143,583,168,20,RUST,true)
		_text(WARNINGS[turn-1],334,582,757,18,IVORY)
		for i in 4:
			var r := _rect(i)
			var color := MIST if i == TRAP_LEVER and turn != 3 else IVORY
			Veil.focus(self,r,i == _cursor,_clock)
			_text(str(i+1),r.position.x+22,r.position.y+29,23,16,GOLD)
			var label: String = ACTIONS[i]
			if i == HELP and 0 in hp:
				label = "回护救援"
			if i == TRAP_LEVER and turn != 3:
				label = "机关未到" if turn < 3 else "机关已过"
			_text(label,r.position.x+49,r.position.y+30,155,19,color,true)
		_text(_advice(),117,687,681,16,GOLD if _hint_time > 0 else MIST)
		_text("方向键选择   Enter 确认",910,687,229,15,GOLD,true)
	else:
		var info: String = ACTIONS[_action]
		if _action == PROBE and _hit:
			info = ("弹刀" if _armed and _actor == 0 else "攻击被弹开") + "   ·   敌人的防御远超你的攻击能力。"
		elif _action == TRAP_LEVER and _hit:
			info = "机关命中   ·   古代港口守卫  −640 HP"
		elif _rescued >= 0 and _hit:
			info = "扶起同伴   ·   " + names[_rescued]
		var escaped: bool = arrived[0] and arrived[1]
		if escaped:
			Veil.victory(self,_font,"撤 离 成 功",575,elapsed-STRIKE)
		else:
			_text(info,155,582,970,20,GOLD,true)
		_text(_report(),122,628,1036,19,IVORY,true)
		if _bark != "":
			_text("莉娅    「"+_bark+"」",126,678,1028,17,IVORY,true)


func _home(i: int) -> Vector2:
	return Vector2(604 - 67*(turn-1) - 106*i, 458 + 17*(turn-1) + i*27)


func _stride(i: int) -> float:
	var delay := 0.16*i
	if _action == DASH:
		return smoothstep(0.15,1.08+delay,elapsed)
	return smoothstep(1.65,2.33+delay,elapsed)


func _foot(i: int) -> Vector2:
	var start := _home(i)
	if accepting:
		return start
	var t := elapsed
	var moving := 1.0 - smoothstep(STRIKE+0.08, STRIKE+0.64, t)
	var step := _stride(i)
	var p := start + Vector2(-67,17)*step
	if _action == PROBE and i == _actor:
		var reach := smoothstep(0.05,HIT,t)*(1.0-smoothstep(HIT,HIT+0.52,t))
		var gap := 96 if _armed and _actor == 0 else 50
		p = p.lerp(PLATE+Vector2(-gap,60),reach)
		p.y -= 47*sin(PI*reach)
	elif _action == HELP and i == _actor:
		p.x += (-69 if i == 0 else 69)*smoothstep(0.04,0.59,t)*moving
	elif _action == TRAP_LEVER and i == _actor:
		p.x -= (144 if i == 0 else 38)*smoothstep(0.05,0.49,t)*moving
	if _struck and _loss[i] > 0:
		var recoil := clampf((t-STRIKE)/0.42,0,1)
		p += Vector2(-31,-16)*sin(PI*recoil)
	if hp[i] == 0 and hp[1-i] > 0:
		var carried := smoothstep(1.63,2.11,t)
		p = p.lerp(_foot(1-i)+Vector2(29,-48),carried)
	return p


func _person(i: int) -> void:
	var point := _foot(i)
	var down := hp[i] == 0
	var id := "hero" if i == 0 else "lia"
	var attacking := not accepting and _action == PROBE and i == _actor and elapsed < HIT+0.48
	var running := not down and not accepting and (elapsed > 1.68 and elapsed < 2.37 or
			(elapsed < 0.64 and (_action == DASH or i == _actor)))
	var flip := -1 if running and not attacking else 1
	var tilt := 0.0
	if down:
		tilt = -1.07
		point += Vector2(30,0)
	elif not accepting and _action == HELP and _actor == i:
		tilt = -0.19*sin(clampf(elapsed/1.76,0,1)*PI)
	var tint := Color("b2c0cf") if down else Color.WHITE
	if not accepting and _struck and _loss[i] > 0:
		tint = tint.lerp(RUST,1.0-smoothstep(STRIKE,STRIKE+0.38,elapsed))
	var camera := _camera()
	draw_set_transform_matrix(camera * Transform2D(tilt,Vector2(flip,1),0,point.round()))
	if running:
		var frame := int(elapsed*14)%8
		draw_texture_rect_region(Actors.MOTION[id],Rect2(-70,-120,140,120),Rect2(frame*112,192,112,96),tint)
	else:
		var frame := 1 if sin(_clock*3+i)>0.25 else 0
		draw_texture_rect(Actors.texture_for(id,frame),Rect2(-50,-120,100,120),false,tint)
	if i == 0 and _armed and not down and not running:
		var angle := 2.26
		if attacking:
			angle = lerpf(-0.3,1.66,smoothstep(0.43,HIT,elapsed))-1.63*smoothstep(HIT,HIT+0.19,elapsed)
		draw_set_transform_matrix(camera * Transform2D(angle+tilt, point+Vector2(23,-65)))
		draw_texture_rect(BLADE,Rect2(-13,-70,26,83),false,tint)
	draw_set_transform_matrix(camera)


func _pillar() -> void:
	var base := COLUMN
	draw_set_transform_matrix(_camera()*Transform2D(0,Vector2(1,0.21),0,base+Vector2(11,0)))
	draw_circle(Vector2.ZERO,64,Color("10101868"),true,-1,true)
	var t := elapsed-STRIKE
	var pieces := 7
	for i in pieces:
		var p := base - Vector2(0,16+32*i)
		var spin := 0.0
		if shattered and i > 0:
			var dt := clampf(t,0,1.1) if not accepting and _first_miss else 1.1
			var velocity := Vector2((93+i*16)*(-1 if i%2 else 1),-60-i*17)
			p += velocity*dt + Vector2(0,535*dt*dt)
			p.y = minf(p.y,base.y-9+i%3*4)
			spin = velocity.x*dt*0.015
		draw_set_transform_matrix(_camera() * Transform2D(spin,p))
		var width := 30.0 - i*0.65
		if i in [0,6]:
			_stone_ring(40,0,32,0.84)
			_stone_ring(43,11,8,0.68)
			_stone_ring(42,-13,7,1.07)
		else:
			_stone_ring(width,0,33,1.0)
		if i in [1,5]:
			var end := 1.0 if i==5 else -1.0
			_stone_ring(width+6,-7*end,13,0.87)
			_stone_ring(width+3,7*end,7,0.68)
		# Irregular seams, chips and hairline fractures follow the flying drum.
		for j in 15:
			var loc := Vector2(sin(i*13+j*14.3)*width*0.89,cos(i*7+j*29.0)*14)
			draw_line(loc,loc+Vector2(1.3+j%3,-0.7),Color("251d2456") if j%3 else Color("fff4d471"),1.2,true)
		var crack := Vector2(-16+((i*13)%32),-15)
		for k in 3:
			var next := crack+Vector2(sin(i*43+k*3.7)*7,4+k)
			draw_line(crack,next,Color("312d3184"),1.2,true)
			crack = next
		if i == 4:
			draw_circle(Vector2.ZERO,13,Color("564637"),true,-1,true)
			draw_circle(Vector2.ZERO,10,Color("27314a"),true,-1,true)
			UI.star(self,Vector2.ZERO,10,ICE)
		if i == 6:
			draw_set_transform_matrix(_camera()*Transform2D(spin,p)*Transform2D(0,Vector2(1,0.17),0,Vector2(0,-16)))
			draw_circle(Vector2.ZERO,41,Color("dacba6"),true,-1,true)
			draw_arc(Vector2.ZERO,34,0,TAU,30,Color("8e8368"),3,true)
	draw_set_transform_matrix(_camera())


func _stone_ring(radius: float, center: float, height: float, light: float) -> void:
	var paint := [Color("a29982"),Color("dad0ad"),Color("ebdcb6"),Color("d2c8a5"),Color("aeaa94"),Color("8b8e80"),Color("74766a"),Color("5b635c"),Color("454e4c")]
	for j in 9:
		var l := PI*j/9
		var r := PI*(j+1)/9
		var a := Vector2(-radius*cos(l),center-height/2+sin(l)*4)
		var b := Vector2(-radius*cos(r),center-height/2+sin(r)*4)
		var h := Vector2(0,height)
		var tint: Color = paint[j]*Color(light,light,light)
		draw_colored_polygon(PackedVector2Array([a,b,b+h,a+h]),tint)
		draw_line(a,b,Color("fff5cc88"),1,true)
		draw_line(a+h,b+h,Color("26242491"),1.6,true)
		if height > 20:
			draw_line(a+Vector2(1,1),a+h-Vector2(-1,3),Color("493c3948"),1.3,true)


func _sparks(origin: Vector2, t: float, tint: Color, stone := false) -> void:
	if t < 0.0 or t >= 0.78:
		return
	for i in 32:
		var speed := 75+i*43%310
		var v := Vector2.from_angle(i*2.4)*speed-Vector2(0,111)
		var p := origin+v*t+Vector2(0,420*t*t)
		var color := Color(IVORY if i%4 == 0 else tint, 1-smoothstep(0.12,0.78,t))
		if stone and i%2 == 0:
			draw_rect(Rect2(p,Vector2(6+i%7,5+i%4)),color)
		else:
			draw_line(p-v*0.05,p,color,1+i%3,true)


func _lever() -> void:
	var swing := smoothstep(0.23,HIT,elapsed) if not accepting and _action == TRAP_LEVER else 0.0
	draw_line(TRAP, TRAP-Vector2(0,42), Color("5b4026"), 14)
	draw_circle(TRAP-Vector2(0,36),23,DARK)
	for i in 6:
		var offset := Vector2.from_angle(i*PI/3+swing*PI)*31
		draw_line(TRAP-Vector2(0,36), TRAP-Vector2(0,36)+offset,GOLD,4,true)
	draw_arc(TRAP-Vector2(0,36),20,0,TAU,32,GOLD,4,true)
	draw_circle(TRAP-Vector2(0,36),8,SEA)
	if accepting:
		UI.star(self,TRAP-Vector2(0,87+sin(_clock*4)*5),10,GOLD)
	if not accepting and _action == TRAP_LEVER and elapsed < 1.14:
		var p := Vector2(622,157).lerp(PLATE,swing)
		p.y += 740*pow(maxf(0,elapsed-HIT),2)
		for j in 10:
			var q := Vector2(822,24).lerp(p,j/10.0)
			draw_line(q,q+(p-Vector2(822,24))*0.085,Color("73593a"),8,true)
		draw_set_transform_matrix(_camera() * Transform2D(swing*-0.84,p))
		draw_line(Vector2(0,-47),Vector2(0,35),DARK,16,true)
		draw_line(Vector2(-29,-24),Vector2(29,-24),GOLD,8,true)
		draw_arc(Vector2(0,-18),52,0.49,PI-0.49,24,DARK,14,true)
		draw_arc(Vector2(0,-18),52,0.49,PI-0.49,24,GOLD,3,true)
		draw_set_transform_matrix(_camera())
		_sparks(PLATE,elapsed-HIT,ICE,true)
		effects.burst(self,PLATE,elapsed-HIT,ICE,1.28,true)


func _trident() -> void:
	var t := elapsed-STRIKE
	if t < -0.48 or t > 0.54:
		return
	var target := _home(_target)-Vector2(0,36)
	if _evades(_action):
		target = COLUMN-Vector2(0,132) if _first_miss or not shattered else _home(0)+Vector2(96,-12)
	var phase := pow(clampf(1+t/0.48,0,1),3)*(1.0-smoothstep(0.1,0.54,t))
	var origin := Vector2(1050,166)
	var tip := origin.lerp(target,phase)
	var a := (origin-target).angle()
	# Cut in on the descending weapon, obscuring the resting pose behind it.
	UI.fade(self,Rect2(0,0,1280,720),Color(DARK,0.28*phase),Color(DARK,phase))
	UI.fade(self,Rect2(0,0,1280,349),Color(DARK,phase),Color(DARK,0),true)
	var light := smoothstep(-0.29,-0.04,t)*(1.0-smoothstep(0.0,0.16,t))
	for i in range(-1,2):
		var edge := tip+Vector2(32 if i else 0,i*38).rotated(a)
		effects.glow(self,edge,Vector2.ONE*71,GOLD,light)
		effects.cut(self,edge+Vector2(300,-12*i).rotated(a),edge+Vector2(133,3*i).rotated(a),edge,9,RUST,light)
	draw_set_transform_matrix(_camera() * Transform2D(a,tip))
	draw_line(Vector2(83,0),Vector2(900,0),Color("293532"),22,true)
	draw_line(Vector2(86,-6),Vector2(900,-6),GOLD,4,true)
	for k in 4:
		draw_line(Vector2(122+13*k,-14),Vector2(122+13*k,14),Color("ad7940"),6)
	for i in range(-1,2):
		var y := i*38
		var x := 32 if i != 0 else 0
		draw_line(Vector2(113,0),Vector2(78,y),Color("665032"),18,true)
		draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(60,y-11),Vector2(102,y),Vector2(60,y+11)]),GOLD)
		draw_line(Vector2(x,y),Vector2(94,y),Color("8d5d34"),3,true)
		draw_line(Vector2(x,y),Vector2(59,y-10),IVORY,3,true)
		draw_line(Vector2(13+x,y+2),Vector2(80,y+2),RUST,2,true)
	draw_set_transform_matrix(_camera())
	effects.burst(self,target,t,GOLD if _first_miss else RUST,1.22)
	if _first_miss:
		_sparks(target,t,Color("ae9975"),true)


func _camera() -> Transform2D:
	var offset := Vector2.ZERO
	if not accepting:
		var t := elapsed-STRIKE
		if _action in [PROBE,TRAP_LEVER] and t < 0:
			t = elapsed-HIT
		if t >= 0 and t < 0.3:
			offset = Vector2(sin(93*t),cos(71*t))*7*(1-t/0.3)
	return Transform2D(0,offset)


func _eye() -> void:
	var eye := Vector2(897,125)
	for i in 5:
		draw_circle(eye,8+5*i,Color("ff362026"),true,-1,true)
	draw_line(eye-Vector2(18,-1),eye+Vector2(18,-1),Color("7c1c20"),12,true)
	draw_line(eye-Vector2(17,-1),eye+Vector2(17,-1),Color("ff5736"),7,true)
	draw_line(eye-Vector2(16,-1),eye+Vector2(16,-1),Color("fff0c8"),2,true)
	Veil.hairline(self,eye.x-62,eye.y,124,Color("ff9983b6"))


func _draw() -> void:
	if not _back or _done:
		return
	draw_set_transform_matrix(_camera())
	var dims := _back.get_size()
	dims *= maxf(1300/dims.x,740/dims.y)
	draw_texture_rect(_back,Rect2(Vector2(640,341 if _bridge else 325)-dims/2,dims),false)
	if _bridge:
		for i in 85:
			var speed := 410.+fposmod(i*91.3,328.)
			var p := Vector2(fposmod(i*i*27.62-_clock*speed*.46,1340.),fposmod(i*121.9+_clock*speed,745.))
			draw_line(p,p+Vector2(-.46,1)*speed*.024,Color("d5efff2f"),1,true)
		_eye()
	Veil.sky(self)
	_pillar()
	if turn == 3:
		_lever()
	for i in 2:
		var p := _foot(i)
		draw_set_transform_matrix(_camera()*Transform2D(0,Vector2(1,0.24),0,p))
		draw_circle(Vector2.ZERO,43,Color("071b2a95"))
		if accepting and hp[i] > 0 and (turn >= 3 or i == (1 if turn == 2 else 0)):
			draw_arc(Vector2.ZERO,53+4*sin(_clock*5),0,TAU,48,RUST,6,true)
		draw_set_transform_matrix(_camera())
	_person(0)
	_person(1)
	if not accepting:
		if _action == PROBE:
			var t := elapsed-HIT
			if _armed and _actor == 0:
				effects.cut(self,PLATE+Vector2(-100,-89),PLATE+Vector2(12,-48),PLATE+Vector2(-5,24),13,GOLD,1-smoothstep(0.02,0.21,t),smoothstep(-0.13,0.015,t))
			effects.burst(self,PLATE,t,GOLD if _armed and _actor == 0 else ICE)
			if _hit and elapsed < 1.54:
				_tag("弹刀   ·   0" if _armed and _actor == 0 else "无效   ·   0",PLATE-Vector2(0,87),140,GOLD)
		elif _action == HELP and elapsed < 1.78:
			var p := _foot(_actor)-Vector2(0,66)
			draw_arc(p,79,-1.34,1.34,40,Color(SEA,0.8),6,true)
			if _rescued >= 0 and _hit:
				_sparks(_foot(_rescued)-Vector2(0,33),elapsed-HIT,SEA)
		elif _action == TRAP_LEVER and _hit:
			_tag("机关   −640",PLATE-Vector2(0,85),160,SEA)
		_trident()
		if _struck:
			for i in 2:
				if _loss[i] > 0:
					_tag("−%d HP" % _loss[i],_foot(i)-Vector2(0,153),99,RUST)
			if _first_miss:
				_tag("石柱粉碎",COLUMN-Vector2(0,235),141,GOLD)
	draw_set_transform(Vector2.ZERO)
	_hud()
