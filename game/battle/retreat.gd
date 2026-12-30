extends Control
## E03 · C1S2 7-1. Nothing in this encounter owns the caller's party.
signal finished(won: bool, unhurt: bool, damaged: bool)

const Veil := preload("res://battle/veil.gd")
const UI := preload("res://ui/nautical.gd")
const Poses := preload("res://actors/poses.gd")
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
const TRAP := Vector2(223, 517)
const WHEEL := TRAP + Vector2(31,-60)
const PLATE := Vector2(864, 305)
const COLUMN := Vector2(687, 451)
const RUBBLE := [
	Vector2(81,-17), Vector2(-30,18), Vector2(48,16), Vector2(-61,-2),
	Vector2(136,7), Vector2(-90,6), Vector2(29,19), Vector2(-71,2),
	Vector2(110,22), Vector2(-44,-17)
]
const GEAR := {
	"pillar":"res://art/gear/pillar.png", "capital":"res://art/gear/capital.png",
	"ruin":"res://art/gear/ruin.png", "chip":"res://art/gear/chip.png",
	"winch":"res://art/gear/winch.png", "winch_lit":"res://art/gear/winch_lit.png",
	"handle":"res://art/gear/handle.png", "cog":"res://art/gear/cog.png",
	"anchor":"res://art/gear/anchor.png", "chain":"res://art/gear/chain.png",
	"trident":"res://art/gear/trident.png"
}
static var _props: Dictionary[String,Texture2D] = {}
const ROUTE := ["灯塔平台", "断柱", "石阶", "绞盘", "桥头"]
const ACTIONS := ["疾退", "回护", "启动机关", "试攻"]
const HAZARDS := ["长戟直刺", "侧翼追击", "横扫石阶", "震地重击"]
const WARNINGS := [
	"长戟尖端的红光停在领队身上。",
	"守卫转向落在后方的莉娅。",
	"长戟横在石阶上方。",
	"守卫在桥头高高举起长戟。"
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
	for id in GEAR:
		if _props.has(id):
			continue
		var path: String = GEAR[id]
		if ResourceLoader.exists(path):
			_props[id] = load(path)
		else:
			_props[id] = ImageTexture.create_from_image(Image.load_from_file(path))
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
		_hint = "绞盘不在近处。"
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
	_text("重甲受损" if damaged else "青铜重甲",785,508,330,15,IVORY,true)


func _advice() -> String:
	if _hint_time > 0:
		return _hint
	match _cursor:
		DASH:
			return "向桥头移动。"
		HELP:
			return "回身接应同伴。"
		TRAP_LEVER:
			return "扳动绞盘。" if turn == 3 else "附近没有绞盘。"
	return "试探守卫的铠甲。"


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
	return "同伴失去行动能力！" if 0 in hp else "未能避开长戟。"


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


func _lever_phase() -> float:
	if turn == 3:
		return smoothstep(0.28,HIT-0.12,elapsed) if not accepting and _action == TRAP_LEVER else 0.0
	return 1.0 if damaged else 0.0


func _handle_angle() -> float:
	return lerpf(-0.18,1.26,_lever_phase())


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
		var pose := ("thrust" if _armed else "punch") if i == 0 else "throw"
		var tip := Poses.tip(_actor_id(i),pose,Vector2.ZERO,Poses.HEIGHT)
		p = p.lerp(PLATE-tip,reach)
		p.y -= 47*sin(PI*reach)
	elif _action == HELP and i == _actor:
		p.x += (-69 if i == 0 else 69)*smoothstep(0.04,0.59,t)*moving
	elif _action == TRAP_LEVER:
		if i == _actor:
			var grip := WHEEL+Vector2(0,-55).rotated(_handle_angle())
			var hand := Vector2(-72,-87).lerp(Vector2(-49,-56),smoothstep(0.43,0.77,_lever_phase()))
			p = p.lerp(grip-hand,smoothstep(0.02,0.28,t)*moving)
		elif hp[i] > 0:
			p += Vector2(104,18)*smoothstep(0.04,0.32,t)*moving
	if _struck and _loss[i] > 0:
		var recoil := clampf((t-STRIKE)/0.42,0,1)
		p += Vector2(-31,-16)*sin(PI*recoil)
	if hp[i] == 0 and hp[1-i] > 0:
		var carried := smoothstep(1.63,2.11,t)
		p = p.lerp(_foot(1-i)+Vector2(29,-48),carried)
	return p


func _actor_id(i: int) -> String:
	if i == 1:
		return "lia"
	return "hero" if _armed else "hero_fist"


func _person(i: int) -> void:
	var point := _foot(i)
	var actor := _actor_id(i)
	var tint := Color.WHITE
	var pose := "idle"
	var left := false
	if hp[i] == 0:
		pose = "kneel"
		tint = Color("b2c0cf")
	elif not accepting:
		var t := elapsed-HIT
		if _struck and _loss[i] > 0 and elapsed < STRIKE+0.38:
			tint = tint.lerp(RUST,1.0-smoothstep(STRIKE,STRIKE+0.38,elapsed))
			pose = "hurt"
		elif _action == PROBE and i == _actor and elapsed < HIT+0.43:
			pose = Poses.swing("pierce",t,_armed) if i == 0 else Poses.alchemy("attack",t)
			if t < -0.32:
				pose = "dash"
		elif _action == TRAP_LEVER and i == _actor and elapsed < HIT+0.35:
			left = true
			if i == 0:
				actor = "hero_fist"
			pose = "dash" if elapsed < 0.22 else ("ready" if _lever_phase()>0.57 else ("punch" if i == 0 else "throw"))
		elif _action == HELP and i == _actor and elapsed < STRIKE+0.22:
			left = i == 0 and elapsed < 0.62
			pose = "dash" if elapsed < 0.4 else ("kneel" if _rescued >= 0 and t < 0.1 else "guard")
		elif _stride(i) > 0.0 and _stride(i) < 1.0:
			pose = "dash"
			left = true
		elif absf(elapsed-STRIKE) < 0.34:
			pose = "guard"
	Poses.draw(self,actor,pose,point,Poses.HEIGHT,left,tint)


func _prop(id: String, center: Vector2, width: float, angle := 0.0, tint := Color.WHITE) -> void:
	var tex := _props[id]
	var dims := tex.get_size() * (width/tex.get_width())
	draw_set_transform_matrix(_camera() * Transform2D(angle,center))
	draw_texture_rect(tex,Rect2(-dims/2,dims),false,tint)
	draw_set_transform_matrix(_camera())


func _shadow(at: Vector2, width: float) -> void:
	effects.glow(self,at,Vector2(width, width*0.24),Color("10121c"),0.87)


func _pillar() -> void:
	_shadow(COLUMN,94)
	var tint := Color("e7eff8")
	if not shattered:
		_prop("pillar",COLUMN-Vector2(0,110),92,0,tint)
		effects.glow(self,COLUMN-Vector2(1,136),Vector2.ONE*27,ICE,0.15+0.1*sin(_clock*3.0))
		return
	# Each piece falls once, rebounds, then remains in place on subsequent turns.
	var t := clampf(elapsed-STRIKE,0.0,1.15) if not accepting and _first_miss else 1.15
	_prop("ruin",COLUMN-Vector2(0,49),111,0,tint)
	for i in RUBBLE.size():
		var crown := i == 0
		var size_x := 111.0 if crown else 9.0+(i*17)%21
		var side := 1.0 if i%2 == 0 else -1.0
		var end: Vector2 = COLUMN + RUBBLE[i]
		var duration := 0.77 if crown else 0.51+fmod(i*0.073,0.24)
		var k := minf(1,t/duration)
		var from := COLUMN - Vector2(side*(i%3)*8,201 if crown else 94+i*9)
		var pos := from.lerp(end,k)
		pos.y -= (310+i*11)*k*(1.0-k)
		var bounce := clampf((t-duration)/0.24,0,1)
		pos += Vector2(side*12*bounce,-(16-i)*sin(bounce*PI))
		_shadow(Vector2(pos.x,end.y+size_x*0.31),size_x*0.83)
		var spin := TAU-0.34 if crown else 2.8+i*0.7
		_prop("capital" if crown else "chip",pos,size_x,side*(spin*k+0.34*bounce),tint)


func _sparks(origin: Vector2, t: float, tint: Color, stone := false) -> void:
	if t < 0.0 or t >= 0.78:
		return
	for i in 32:
		var speed := 75+i*43%310
		var v := Vector2.from_angle(i*2.4)*speed-Vector2(0,111)
		var p := origin+v*t+Vector2(0,420*t*t)
		var color := Color(IVORY if i%4 == 0 else tint, 1-smoothstep(0.12,0.78,t))
		if stone and i%2 == 0:
			_prop("chip",p,8+i%11,t*(i-8),Color(Color.WHITE,color.a))
		else:
			draw_line(p-v*0.05,p,color,1+i%3,true)


func _anchor(t: float) -> void:
	# The eye of the anchor stays on the last chain link throughout the swing.
	var pivot := Vector2(809,-34)
	var arc := smoothstep(0.24,HIT,t)
	var rebound := smoothstep(HIT,HIT+0.61,t)
	var angle := lerpf(0.83,-0.161,arc)+0.55*rebound
	var axis := Vector2.DOWN.rotated(angle)
	var center := pivot+axis*(343+8*sin(_clock*2)*(1.0-arc))
	var tilt := angle-0.32*arc*(1.-rebound)
	var eye := center-Vector2.DOWN.rotated(tilt)*61
	var opacity := 1.0-smoothstep(HIT+0.26,HIT+0.62,t)
	var tone := Color(Color.WHITE,opacity)
	var d := eye-pivot
	var pitch := d.length()/3.
	for i in 3:
		_prop("chain",pivot+d*((i+0.5)/3.0),pitch+1,d.angle(),tone)
	if arc > 0.0 and arc < 1.0:
		effects.cut(self,center+Vector2(-142,-56),center+Vector2(-64,8),center,11,ICE,0.63*sin(arc*PI))
	_prop("anchor",center,106,tilt,tone)
	effects.glow(self,center+Vector2.DOWN.rotated(tilt)*55,Vector2.ONE*29,ICE,opacity*0.42)


func _lever() -> void:
	var pulling := turn == 3 and not accepting and _action == TRAP_LEVER
	var t := elapsed if pulling else 0.0
	var swing := _lever_phase()
	var runes := TRAP+Vector2(-3,-91)
	_shadow(TRAP,93)
	draw_set_transform_matrix(_camera()*Transform2D(0,Vector2(-1,1),0,TRAP+Vector2(15,-55)))
	draw_texture_rect(_props["winch_lit" if swing > 0.62 else "winch"],Rect2(-60,-55,120,110),false)
	draw_set_transform_matrix(_camera())
	_prop("cog",WHEEL,36,PI*1.32*swing)
	var angle := _handle_angle()
	_prop("handle",WHEEL+Vector2(0,-30).rotated(angle),28,angle)
	if turn == 3 and accepting:
		var marker := TRAP-Vector2(0,151+sin(_clock*4)*5)
		effects.glow(self,marker,Vector2.ONE*22,GOLD,0.51)
		UI.star(self,marker,11,GOLD)
	if swing > 0:
		effects.glow(self,runes,Vector2.ONE*34,ICE,swing*(0.53+0.13*sin(_clock*5)))
	if turn != 3:
		return
	if t < HIT+0.62:
		_anchor(t)
	if pulling:
		_sparks(runes,t-HIT+0.12,ICE)
		_sparks(PLATE,t-HIT,ICE,true)
		effects.burst(self,PLATE,t-HIT,ICE,1.28,true)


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
		var edge := tip+Vector2(43 if i else 0,i*50).rotated(a)
		effects.glow(self,edge,Vector2.ONE*71,GOLD,light)
		effects.cut(self,edge+Vector2(300,-12*i).rotated(a),edge+Vector2(133,3*i).rotated(a),edge,9,RUST,light)
	var opacity := smoothstep(0.01,0.18,phase)
	_prop("trident",tip+Vector2(393,0).rotated(a),786,a,Color(Color.WHITE,opacity))
	effects.glow(self,tip+Vector2(172,0).rotated(a),Vector2.ONE*38,ICE,0.48*opacity)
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
	if turn >= 3:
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
