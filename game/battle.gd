extends Control

signal finished(won: bool)

const UI := preload("res://ui/nautical.gd")
const Rules := preload("res://battle/encounter.gd")
const Oath := preload("res://battle/oath.gd")
const OathView := preload("res://battle/oath_view.gd")
const Poses := preload("res://actors/poses.gd")
var ambush: OathView
var art_used: bool:
	get: return rules != null and rules.oath != null and rules.oath.art_used
var art_effective: bool:
	get: return rules != null and rules.oath != null and rules.oath.art_effective
const Duet := preload("res://battle/duet.gd")
const Veil := preload("res://battle/veil.gd")
const IVORY := Veil.SILVER
const GOLD := Veil.GOLD
const SEA := Veil.LILAC
const PINK := Color("ffb39b")
const MUTED := Color("c2c9e1")
const INK := Veil.INK
const FRAME := Veil.LINE
const HELP := Rect2(1128, 656, 128, 46)
const ENERGY := Rect2(355, 501, 298, 42)
const BACK := Rect2(940, 656, 153, 46)
const CONFIRM := Rect2(460, 463, 360, 46)
const TIME := 0.82
const IMPACT := 0.32
const ANCHORS := [Vector2(426, 394), Vector2(225, 450), Vector2(746, 415), Vector2(923, 349), Vector2(1102, 434)]
const LESSONS := [
	[
		["行动顺序", "先选指令，再选目标。敌人脚下显示冲撞目标，击倒它就能阻止冲撞。"],
		["群体攻击", "横扫可击中全部史莱姆。用强化横扫破防，再让莉娅集火一只。"],
		["防御回魔", "防御可减少本回合 75% 的伤害，同时恢复 3 MP。"]
	],
	[
		["预警与格挡", "看准魔狼的目标。格挡减伤 75% 并回 3 MP，剑士可闪避单次猛扑。"],
		["反击与弱点", "猛扑后弱点暴露，破晶斩和焰种威力提高 60%。连续扑击无法闪避。"],
		["伙伴支援", "掩护可替莉娅受击。春雨、急救和药水都能救起同伴。两人倒地则战败。"]
	]
]
const TACTICS := [
	["共享蓄能", "普攻、防御或掩护积 1 格。按 Q 消耗 2 格强化攻击或治疗技，威力 +50%。"],
	["破防协击", "强化攻击使敌人破防。队友下次行动打中它，无视防御并追加 8 点伤害。"]
]

enum Phase { GUIDE, COMMAND, TARGET, MOTION, END, DUET }
var state := Phase.END
var before_guide := Phase.COMMAND
var rules: Rules
var font: Font
var stage_layer: Node2D
var frames := {}
var elapsed := 0.0
var clock := 0.0
var actor := 0
var cmd := 0
var options: Array[int] = []
var focus := 0
var recipients: Array[int] = []
var captions := {}
var follow_ups: Array[int] = []
var landed := false
var just_revived: Array[int] = []
var sequence: Duet
var speech: Array[Dictionary] = []
var first_dodge := true
var first_wound := true
var crystal_time := -10.0
var rescuing := false
var armed := true
var boosting := false
var boost_notice := ""
var notice_until := 0.0
var portraits: Array[Texture2D] = []
var icons: Texture2D
var effects := preload("res://battle/impact.gd").new()
const Cutin := preload("res://battle/cutin.gd")
var cutin: Cutin


func begin(encounter: int, party: Dictionary) -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	font = get_theme_default_font()
	rules = Rules.new(encounter, party)
	portraits = [preload("res://art/folio/hero_1.jpg"), preload("res://art/folio/lia_1.jpg")]
	if ResourceLoader.exists("res://art/ui/commands.png"):
		icons = load("res://art/ui/commands.png")
	armed = get_parent().get("weapon") != 0
	if rules.elite:
		_say(1, "小心！它要扑过来了！", 2.6)
	var path := "res://art/beacon.jpg" if rules.elite else "res://art/grove.jpg"
	if (rules.forest_wolf or rules.oath) and ResourceLoader.exists("res://art/c1s2/forest.jpg"):
		path = "res://art/c1s2/forest.jpg"
	if rules.oath and ResourceLoader.exists(OathView.SCENE):
		path = OathView.SCENE
	if ResourceLoader.exists(path):
		stage_layer = Node2D.new()
		stage_layer.show_behind_parent = true
		add_child(stage_layer)
		var scene := Sprite2D.new()
		scene.texture = load(path)
		var dims := scene.texture.get_size()
		var fit := maxf(1280.0 / dims.x, 720.0 / dims.y)
		scene.scale = Vector2.ONE * fit
		scene.position = Vector2(640, 418 - dims.y * fit * 0.245)
		if path == OathView.SCENE:
			scene.position.y = 360
		elif path == "res://art/c1s2/forest.jpg":
			scene.position.y = 166
		scene.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var lens := ShaderMaterial.new()
		lens.shader = preload("res://battle/distance.gdshader")
		# Keep the fighting plane fixed. Extend the near ground to the window edge.
		var h := dims.y*fit
		var top := scene.position.y - h*0.5
		var extent := maxf(720-top,h)
		scene.scale.y = extent / dims.y
		scene.position.y = top + extent*0.5
		lens.set_shader_parameter("depth_scale",extent/h)
		scene.material = lens
		stage_layer.add_child(scene)
	cutin = Cutin.new(self)
	if ResourceLoader.exists("res://actors.gd"):
		var art: Script = load("res://actors.gd")
		for id in ["hero", "lia", "slime", "wolf"]:
			frames[id] = []
			for frame in 5:
				frames[id].append(art.call("texture_for", id, frame))
	if rules.oath:
		ambush = OathView.new(self)
	set_process_input(true)
	set_process(true)
	_round()
	if state != Phase.END:
		_guide()


func _fx(id: String) -> void:
	get_tree().call_group("audio", "play_fx", id)


func _say(speaker: int, line: String, seconds: float) -> void:
	# Keep a new warning visible immediately, even if the previous one is still up.
	if speech.size() >= 2:
		speech.pop_front()
	speech.append({"who": rules.units[speaker].name, "line": line, "time": seconds})


func _exit_tree() -> void:
	if sequence:
		sequence.restore_music()


func _round() -> void:
	if rules.lost():
		_finish(false)
		return
	rules.new_round()
	just_revived.clear()
	_advance(-1)
	if rules.charging() or rules.heavy_bite():
		_fx("wolf")


func _advance(previous: int) -> void:
	boosting = false
	notice_until = 0.0
	for i in range(previous + 1, rules.fighters()):
		if rules.oath and rules.oath.dazed(i):
			continue
		if rules.units[i].hp <= 0 or i in just_revived:
			continue
		actor = i
		cmd = 0
		if actor < 2:
			state = Phase.COMMAND
		else:
			_start_motion(rules.targets(actor, cmd))
		return
	_round()


func _finish(won: bool) -> void:
	state = Phase.END
	set_process_input(false)
	set_process(false)
	finished.emit(won)


func _guide() -> void:
	before_guide = state
	state = Phase.GUIDE


func _choose() -> void:
	if sequence:
		if sequence.waiting:
			sequence.strike()
			state = Phase.DUET
		return
	if rescuing:
		# A brief, safe window to help the fallen partner up, even without potions.
		rules.units[1 - actor].hp = 1
		rescuing = false
		_begin_duet()
		return
	if state == Phase.GUIDE:
		state = before_guide
		_fx("click")
	elif state == Phase.COMMAND:
		if not rules.blocked(actor, cmd).is_empty():
			_fx("select")
			return
		options = rules.targets(actor, cmd)
		if options.is_empty():
			return
		_fx("click")
		if rules.is_group(actor, cmd) or rules.action_id(actor,cmd) in ["guard", "cover", "parry"]:
			_start_motion(options)
		else:
			state = Phase.TARGET
			focus = 0
	elif state == Phase.TARGET:
		_fx("click")
		_start_motion([options[focus]])


func _terrain(which: int) -> void:
	if not ambush or state != Phase.COMMAND:
		return
	var reason := rules.blocked(actor,which)
	if reason:
		boost_notice = reason
		notice_until = clock+1.5
		_fx("select")
		return
	cmd = which
	_start_motion([actor])
	_fx("click")


func _toggle_boost() -> void:
	if boosting or rules.charge >= Rules.SPEND:
		boosting = not boosting
		notice_until = 0.0
		_fx("click")
	else:
		var sources := "普攻、防御、掩护或回锋" if rules.branch(0, Rules.SKILL) else "普攻、防御或掩护"
		boost_notice = "蓄能不足，强化需要 2 格。" if ambush or rules.forest_wolf else "蓄能不足  ·  %s积 1 格，需要 2 格才能强化。" % sources
		notice_until = clock + 1.8
		_fx("select")


func _back() -> void:
	if state == Phase.TARGET:
		boosting = false
		state = Phase.COMMAND
		_fx("click")
	elif state == Phase.GUIDE:
		_choose()
	elif state == Phase.COMMAND and boosting:
		_toggle_boost()


func _start_motion(ids: Array[int]) -> void:
	boosting = boosting and rules.can_boost(actor, cmd)
	recipients = ids
	state = Phase.MOTION
	elapsed = 0.0
	landed = false
	captions = {}
	follow_ups.clear()
	if actor < 2 and not _friendly():
		for i in recipients:
			if rules.follow_up(actor,i):
				follow_ups.append(i)


func _apply() -> void:
	landed = true
	var previous_hp: int = rules.units[recipients[0]].hp
	var already_enraged := rules.enraged
	for i in recipients:
		if i < 2 and rules.units[i].hp == 0:
			just_revived.append(i)
	var sensed := art_effective
	captions = rules.resolve(actor, cmd, recipients, boosting)
	if ambush and not sensed and art_effective and rules.oath.sense:
		ambush.pulse(self)
	if rules.elite:
		if not already_enraged and rules.enraged:
			crystal_time = clock
			_fx("wolf")
			_say(1, "它越来越急躁了，别跟它硬碰硬！先引它扑过来，等它落地之后再动手！", 4.8)
		if rules.dodged and first_dodge:
			_say(0, "好快……刚才差一点就被咬到了。", 2.9)
			first_dodge = false
		if actor == 2 and previous_hp - int(rules.units[recipients[0]].hp) >= 18 and first_wound:
			_say(1, "先稳住，别急着往前冲！我马上替你处理伤口！", 3.5)
			first_wound = false
	if rules.healing(actor, cmd):
		_fx("heal")
	elif cmd in [Rules.BLOCK, Rules.SUPPORT] or (actor >= 2 and recipients[0] < 2 and (rules.guards[recipients[0]] or rules.covering or (ambush and rules.oath.counter > 0))):
		_fx("guard")
	elif ambush and cmd >= Rules.ART:
		_fx("hammer" if cmd == Rules.LOG or rules.action_id(actor,cmd) == "heavy" else "hit")
	elif actor < 2 and cmd in [Rules.SPECIAL, Rules.SKILL]:
		_fx("magic")
	else:
		_fx("hit")


func _begin_duet() -> void:
	actor = 0
	state = Phase.DUET
	sequence = Duet.new(armed)
	_fx("wolf")


func _process(delta: float) -> void:
	if rules == null or state == Phase.END:
		return
	clock += delta
	if sequence:
		if sequence.step(self, delta):
			_finish(true)
			return
		if stage_layer:
			stage_layer.transform = sequence.camera()
		if sequence.waiting:
			state = Phase.COMMAND
		cutin.sync(self)
		queue_redraw()
		return
	if state != Phase.GUIDE:
		for i in range(speech.size() - 1, -1, -1):
			speech[i].time -= delta
			if speech[i].time <= 0.0:
				speech.remove_at(i)
	if state == Phase.MOTION:
		elapsed += delta
		if elapsed >= IMPACT and not landed:
			_apply()
		if elapsed >= TIME:
			if rules.alive(false).is_empty():
				_finish(true)
				return
			if rules.lost():
				_finish(false)
				return
			if actor == 2 and rules.double_strike and cmd == Rules.ATTACK and rules.units[recipients[0]].hp > 0:
				cmd = Rules.SKILL
				_start_motion(recipients)
			else:
				if actor == 2 and rules.double_strike:
					rules.combo_seen = true
				if rules.staggered():
					if rules.alive(true).size() < 2:
						actor = rules.alive(true)[0]
						rescuing = true
						state = Phase.COMMAND
					else:
						_begin_duet()
				else:
					_advance(actor)
	cutin.sync(self)
	queue_redraw()


func test_turn() -> void:
	if sequence or rescuing:
		if state == Phase.COMMAND:
			_choose()
		else:
			sequence.fast_forward = true
		return
	if state == Phase.MOTION:
		elapsed = TIME
		return
	if state == Phase.COMMAND:
		cmd = Rules.ATTACK
		if ambush:
			if actor == 1 and rules.oath.rush() and rules.turn > 1 and rules.units[3].hp > 0:
				_terrain(Rules.SLOPE)
				return
			if actor == 1 and rules.units[4].hp <= 42 and not rules.blocked(1,Rules.SUPPORT):
				cmd = Rules.SUPPORT
			elif actor == 0 and not rules.blocked(0,Rules.SPECIAL):
				cmd = Rules.SPECIAL
			elif actor == 1 and not rules.blocked(1,Rules.SKILL):
				cmd = Rules.SKILL
			boosting = rules.can_boost(actor,cmd)
		elif rules.charging() and actor == rules.marked:
			cmd = Rules.BLOCK
		elif actor == 1 and rules.units[0].hp < 30 and rules.blocked(1, Rules.SUPPORT) == "":
			cmd = Rules.SUPPORT
		elif rules.elite and actor == 0 and rules.blocked(0, Rules.SPECIAL) == "":
			cmd = Rules.SPECIAL
		elif rules.blocked(actor, Rules.SKILL) == "":
			cmd = Rules.SKILL
	if ambush and state == Phase.TARGET and cmd == Rules.SUPPORT and 4 in options:
		focus = options.find(4)
	if state in [Phase.GUIDE, Phase.COMMAND, Phase.TARGET]:
		_choose()


func _input(event: InputEvent) -> void:
	# The root handles display and audio shortcuts in every combat phase.
	if event is InputEventKey:
		if event.keycode in [KEY_F2, KEY_F11] or (event.alt_pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]):
			return
	if not is_visible_in_tree() or state == Phase.END:
		return
	if sequence or rescuing:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_choose()
		elif event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			var key: int = event.keycode
			if key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_F, KEY_J, KEY_Z, KEY_E] or (key >= KEY_1 and key <= KEY_6):
				_choose()
		return
	if event is InputEventMouseMotion:
		_point(event.position, false)
		return
	if event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_LEFT:
			_point(event.position, true)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_back()
	elif event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var k: int = event.keycode
		if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J, KEY_Z, KEY_E, KEY_F]:
			_choose()
		elif k in [KEY_ESCAPE, KEY_K, KEY_X, KEY_BACKSPACE]:
			_back()
		elif ambush and k in [KEY_R,KEY_T] and state == Phase.COMMAND:
			_terrain(Rules.LOG if k == KEY_R else Rules.SLOPE)
		elif k == KEY_Q and state in [Phase.COMMAND, Phase.TARGET]:
			_toggle_boost()
		elif k == KEY_F1:
			if state == Phase.GUIDE:
				_back()
			elif state in [Phase.TARGET, Phase.COMMAND]:
				_guide()
		elif state in [Phase.COMMAND, Phase.TARGET]:
			var move := 0
			if k in [KEY_RIGHT, KEY_D]:
				move = 1
			elif k in [KEY_LEFT, KEY_A]:
				move = -1
			elif k in [KEY_DOWN, KEY_S]:
				move = 3 if state == Phase.COMMAND else 1
			elif k in [KEY_UP, KEY_W]:
				move = -3 if state == Phase.COMMAND else -1
			if move != 0:
				_focus(_selected() + move)
			elif k >= KEY_1 and k < KEY_1 + _count():
				_focus(k - KEY_1)
				_choose()


func _count() -> int:
	if state == Phase.TARGET:
		return options.size()
	return 7 if ambush and actor == 0 and rules.oath.art != "" else 6


func _selected() -> int:
	return focus if state == Phase.TARGET else cmd


func _focus(index: int) -> void:
	var next := posmod(index, _count())
	if next != _selected():
		_fx("select")
		notice_until = 0.0
	if state == Phase.TARGET:
		focus = next
	else:
		cmd = next


func _point(pos: Vector2, click: bool) -> void:
	if state == Phase.GUIDE:
		if click and CONFIRM.has_point(pos):
			_choose()
		return
	if state == Phase.MOTION:
		return
	if click and ambush and state == Phase.COMMAND:
		for i in 2:
			if OathView.TERRAIN[i].has_point(pos):
				_terrain(Rules.LOG+i)
				return
	if click and HELP.has_point(pos):
		_guide()
		return
	if click and ENERGY.has_point(pos):
		_toggle_boost()
		return
	if click and state == Phase.TARGET and BACK.has_point(pos):
		_back()
		return
	for i in _count():
		if _button_rect(i).has_point(pos) or (state == Phase.TARGET and _bounds(options[i]).has_point(pos)):
			_focus(i)
			if click:
				_choose()
			return


func _button_rect(index: int) -> Rect2:
	if state == Phase.TARGET:
		var width := 630.0 / _count()
		return Rect2(35 + index * width, 550, width - 8, 89)
	if index == Rules.ART:
		return OathView.ART_BUTTON
	return Rect2(35 + (index % 3) * 210, 548 + floori(index / 3.0) * 49, 199, 43)


func _sprite_id(i: int) -> String:
	if ambush and i >= 2:
		return OathView.IDS[i]
	return ("hero" if i == 0 else "lia") if i < 2 else ("wolf" if rules.is_wolf() else "slime")


func _foot(i: int) -> Vector2:
	if ambush:
		return OathView.FEET[i]
	if rules.forest_wolf:
		return [Vector2(492,411), Vector2(343,449), Vector2(855,432)][i]
	return Vector2(825, 432) if i == 2 and rules.elite else ANCHORS[i]


func _bounds(i: int) -> Rect2:
	var dims := Vector2(120, 144) if i < 2 else (Vector2(288, 208) if rules.is_wolf() else Vector2(128, 96))
	if ambush and i >= 2:
		dims = ambush.sizes[i]
	return Rect2(_foot(i) - Vector2(dims.x / 2, dims.y), dims)

# Rendering. The game supplies a shared Chinese font and a 1280 × 720 viewport.
func _draw() -> void:
	if rules == null or state == Phase.END:
		return
	if sequence:
		sequence.paint(self)
		if sequence.striking and sequence.elapsed > Duet.FALL:
			Veil.victory(self,font,"战 斗 胜 利",555,sequence.elapsed-Duet.FALL)
		return
	if not stage_layer:
		draw_rect(Rect2(0,0,1280,720),Color("375f76"))
	Veil.sky(self)
	for n in 28:
		var mote := Vector2(fposmod(74*n+sin(clock*0.43+n)*22,1280),fposmod(135*n-clock*(6+n%7),530))
		var light := 0.5+0.5*sin(clock*1.3+n)
		draw_circle(mote,0.6+light,Color(GOLD,light*0.66),true,-1,true)
	if state == Phase.MOTION and boosting:
		var strength := sin(PI*clampf(elapsed/TIME,0,1))
		draw_rect(Rect2(0,0,1280,720),Color("100b32",0.38*strength*(1-0.72*cutin.alpha)))
	cutin.ornaments(self)
	if ambush:
		ambush.scene(self)
	for i in rules.fighters():
		if state != Phase.MOTION or i != actor:
			_unit(i)
	if state == Phase.MOTION:
		_unit(actor)
		effects.paint(self)
		if ambush:
			ambush.feedback(self)
	if rescuing:
		_panel(Rect2(236, 521, 808, 130), INK, GOLD)
		_mid("魔狼失衡，趁现在扶起%s！" % rules.units[1 - actor].name, 640, 575, 24, GOLD, 780)
		_mid("按 Enter 或点击    ·    扶起同伴", 640, 619, 19, SEA, 760)
		return
	if state == Phase.GUIDE:
		_lesson()
		return
	_header()
	_party_panel()
	if ambush:
		ambush.hud(self)
	if state == Phase.MOTION:
		if landed and rules.alive(false).is_empty():
			Veil.victory(self,font,"战 斗 胜 利",590,elapsed-IMPACT)
		else:
			_action_title()
	else:
		_commands()
	for i in speech.size():
		var bark: Dictionary = speech[i]
		var text: String = "%s   「%s」" % [bark.who,bark.line]
		var width := minf(872,font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+90)
		var y := 125 + 38*i
		Veil.wash(self,Rect2(494-width*0.5,y-24,width,35),Color("0b1025ba"),0.11)
		_mid(text,494,y,17,IVORY,width-60)


func _action_name() -> String:
	var branch := rules.branch(actor, cmd)
	return rules.label(actor, cmd) + ("  ·  " + branch if branch else "")


func _action_title() -> void:
	var title := ("强化   ·   " if boosting else "") + _action_name()
	Veil.wash(self,Rect2(363,541,554,77),Color("070b20a6"))
	_mid(title,640,577,24,IVORY,436)
	_mid("%s    /    蓄能  %d" % [rules.units[actor].name,rules.charge],640,605,15,GOLD,450)


func _text(s: String, x: float, y: float, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if width > 0:
		while px > 12 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			px -= 1
	draw_string_outline(font, Vector2(x,y+1), s, align, width, px, 3, Color("07091b99"))
	draw_string(font, Vector2(x, y), s, align, width, px, color)


func _mid(s: String, x: float, y: float, px: int, color: Color, width: float) -> void:
	_text(s, x - width / 2.0, y, px, color, width, HORIZONTAL_ALIGNMENT_CENTER)


func _panel(rect: Rect2, fill := INK, line := FRAME) -> void:
	Veil.wash(self,rect,fill,0.14)
	Veil.hairline(self,rect.position.x,rect.position.y,rect.size.x,line)
	Veil.hairline(self,rect.position.x,rect.end.y,rect.size.x,Color(line,0.45))


func _diamond(p: Vector2, w: float, h: float, color: Color) -> void:
	if w < 0.4 or h < 0.4:
		return
	draw_colored_polygon(PackedVector2Array([p - Vector2(0,h), p + Vector2(w,0), p + Vector2(0,h), p - Vector2(w,0)]), color)


func _header() -> void:
	var site := "灯塔山顶" if rules.elite else "风铃草坡"
	UI.fade(self,Rect2(0,14,475,76),Color("060b20b4"),Veil.DIM)
	_text("第 %02d 回合" % rules.turn,29,45,20,IVORY)
	_text("旧石墙" if ambush else ("森林深处" if rules.forest_wolf else site),30,71,15,GOLD)
	Veil.hairline(self,121,51,335)
	var x := 170.0
	for i in rules.fighters():
		if (rules.units[i].hp <= 0 and i != actor) or i in just_revived:
			continue
		var active := i == actor
		var center := Vector2(x,51)
		var r := 27 if active else 21
		var hue := SEA if i < 2 else PINK
		if active:
			for k in 4:
				draw_circle(center,r+2+k*2,Color(SEA,0.058),true,-1,true)
		draw_circle(center,r,Color("25294bf1") if i < 2 else Color("321f35ef"),true,-1,true)
		draw_arc(center,r,-PI/2,PI*1.5,40,IVORY if active else Color(hue,0.6),1.4,true)
		var id := _sprite_id(i)
		var size_px := Vector2(36,43) if i < 2 else Vector2(40,30)
		if active:
			size_px *= 1.28
			draw_arc(center,r+4,0.29,PI-0.29,30,GOLD,1.5,true)
			UI.star(self,center+Vector2(0,r+4),5,GOLD)
		if frames.has(id):
			var rect := Rect2(center-size_px/2,size_px)
			if i >= 2 and (not ambush or not ambush.native.has(i)):
				rect.size.x *= -1
			draw_texture_rect(frames[id][0],rect,false,Color("9297b3") if i < actor else Color.WHITE)
		if i >= 2 and not rules.is_wolf() and not ambush:
			_mid(rules.units[i].name.right(1),x+16,72,14,IVORY,19)
		x += 64 if active else 56
	var heading := "行动顺序"
	var hint := "普通史莱姆"
	var hue := GOLD
	if ambush:
		heading = "林间的突袭者"
		hint = "保护埃德加"
	elif rules.is_wolf():
		heading = rules.intent(2)
		if rules.forest_wolf:
			hint = "狂暴魔狼"
		elif rules.charging():
			hint = "连续扑咬" if rules.double_strike else "躁动的魔狼"
		else:
			hint = "弱点暴露"
		hue = PINK if rules.charging() or rules.heavy_bite() else SEA
	else:
		heading = "弹跳冲撞"
	Veil.wash(self,Rect2(446,15,471,68),Color("090d20a8"),0.22)
	_mid(heading,681,44,19,hue,375)
	Veil.hairline(self,520,53,322)
	_mid(hint,681,74,15,IVORY,369)


func _portrait(i: int, center: Vector2, hue: Color) -> void:
	var tex := portraits[i]
	var tint := Color.WHITE if rules.units[i].hp > 0 else Color("808698")
	var frame := Rect2(center-Vector2(26,26),Vector2(52,52))
	draw_texture_rect(tex,frame,false,tint)
	draw_rect(frame.grow(1),hue,false,1.25,true)
	draw_rect(frame.grow(4),Color(hue,.42),false,1,true)


func _party_panel() -> void:
	for i in 2:
		var unit: Dictionary = rules.units[i]
		var y := 13+i*88
		var active := i == actor
		var hue := SEA if active else GOLD
		UI.fade(self,Rect2(914,y,366,83),Veil.DIM,Color("090d23ea"))
		Veil.wash(self,Rect2(972,y,330,83),Color("1117317b"))
		if active:
			Veil.wash(self,Rect2(986,y,302,30),Color("6164a690"))
		_portrait(i,Vector2(1003,y+41),hue)
		_text(unit.name,1044,y+22,18,IVORY,134)
		var status := "Lv.%d" % unit.level
		if unit.hp == 0:
			status = "倒地"
		elif rules.guards[i]:
			status = rules.label(i,Rules.BLOCK)
		elif i == 0 and rules.covering:
			status = "掩护"
		elif (rules.charging() or rules.heavy_bite()) and rules.targets(2, Rules.ATTACK)[0] == i:
			status = "锁定"
		elif active:
			status = "行动中"
		_text(status,1182,y+22,15,PINK if status in ["倒地","锁定"] else hue,68,HORIZONTAL_ALIGNMENT_RIGHT)
		for j in 2:
			var value: int = unit.hp if j == 0 else unit.mp
			var maximum: int = unit.max_hp if j == 0 else unit.max_mp
			var tint := (PINK if value*3 <= maximum else Veil.HP) if j == 0 else Veil.MP
			var baseline := y+44+24*j
			_text("HP" if j == 0 else "MP",1045,baseline,13,tint)
			Veil.gauge(self,Rect2(1076,baseline-8,89,5),value,maximum,tint)
			_text("%d / %d" % [value,maximum],1169,baseline,16,IVORY,81,HORIZONTAL_ALIGNMENT_RIGHT)
		Veil.hairline(self,968,y+82,330,Color(hue,0.38))


func _energy() -> void:
	var ready := rules.charge >= Rules.SPEND
	var tint := GOLD if boosting else (SEA if ready else MUTED)
	if boosting:
		Veil.wash(self,ENERGY,Color("4b528aa4"))
	_text("蓄能",397,530,15,IVORY)
	for i in Rules.CAP:
		var p := Vector2(452+i*23,524)
		var filled := i < rules.charge
		draw_circle(p,8,Color("0e1027"),true,-1,true)
		draw_arc(p,7.8,0,TAU,20,tint if filled else FRAME,1.3,true)
		if filled:
			UI.star(self,p,8,GOLD)
	var label := "Q   强化  −2" if ready else "还需 %d 格" % (Rules.SPEND-rules.charge)
	if boosting:
		label = "Q   取消强化" if rules.boostable(actor,cmd) else "Q   待强化"
	_text(label,516,530,16,tint,134,HORIZONTAL_ALIGNMENT_RIGHT)


func _preview(i: int) -> String:
	if rules.healing(actor, cmd):
		var restored := mini(rules.recovery(actor, cmd, boosting), rules.units[i].max_hp - rules.units[i].hp)
		return "恢复  +%d" % restored
	return ""


func _detail(aim: bool) -> String:
	if notice_until > clock:
		return boost_notice
	if rules.forest_wolf or ambush:
		return ("强化  +50%    " if boosting and rules.boostable(actor,cmd) else "") + rules.tip(actor,cmd)
	if boosting and not rules.boostable(actor, cmd):
		return "此指令保留蓄能。" + rules.tip(actor, cmd)
	if boosting:
		if rules.healing(actor, cmd):
			return "治疗量 +50%%，每人最多恢复 %d HP" % rules.recovery(actor, cmd, true)
		if actor == 0 and cmd == Rules.SKILL and rules.branch(actor, cmd):
			return "威力 +50%。强化横扫不积蓄能，目标破防后队友可协击。"
		return "威力 +50%。目标破防后，队友下次命中可协击。"
	if not aim and rules.skill(actor, cmd).has("power") and actor in rules.openings.values():
		return "协击机会    ·    命中破防目标可无视防御，追加 %d 点伤害。" % rules.break_bonus(actor, cmd)
	if aim and rules.follow_up(actor, options[focus]):
		return "协击    ·    攻击破防目标，无视防御并追加 %d 点伤害。" % rules.break_bonus(actor, cmd)
	return rules.tip(actor, cmd)


func _commands() -> void:
	var aim := state == Phase.TARGET
	var heading: String = "选择目标   /   " + rules.label(actor, cmd) if aim else rules.units[actor].name + "   /   行动指令"
	Veil.wash(self,Rect2(-62,495,799,161),Color("0e142d72"),0.13)
	if aim or _count() != 7:
		_text(heading,43,530,19,GOLD,302)
	_energy()
	for i in _count():
		var selected := i == _selected()
		var rect := _button_rect(i)
		Veil.focus(self,rect,selected,clock)
		var a := rect.position
		if not aim and i == Rules.ART:
			ambush.art_button(self,rect,selected)
			continue
		if aim:
			var target: Dictionary = rules.units[options[i]]
			var mid := rect.get_center().x
			_mid(target.name,mid,a.y+26,20,IVORY,rect.size.x-14)
			if rules.friendly(options[i]):
				_mid("HP   %d / %d" % [target.hp,target.max_hp],mid,a.y+51,16,MUTED,rect.size.x)
				_mid(_preview(options[i]),mid,a.y+75,17,GOLD if selected else SEA,rect.size.x)
			else:
				_mid(rules.intent(options[i]),mid,a.y+60,16,GOLD if selected else MUTED,rect.size.x-12)
			continue
		var disabled := rules.blocked(actor,i) != ""
		var color := Color("93a3af") if disabled else IVORY
		_text(str(i+1),a.x+14,a.y+28,14,GOLD if selected else MUTED)
		_icon(i,a+Vector2(45,21),color)
		_text(rules.label(actor,i),a.x+68,a.y+29,19,color,64)
		if not rules.branch(actor, i).is_empty():
			UI.star(self,a+Vector2(60,10),5,GOLD if not disabled else MUTED)
		var note: String = ["蓄能 +1","","+3 MP","","蓄能 +1","× %d" % rules.party.potions][i]
		var mp := rules.price(actor,i)
		if mp > 0:
			note = "%d MP" % mp
		var bright := rules.weak(actor,i) or (boosting and rules.boostable(actor,i))
		if bright and not disabled:
			note = "强化" if mp == 0 else ("弱点 " if rules.weak(actor,i) else "强化 ")+note
		_text(note,a.x+128,a.y+27,14,GOLD if bright and not disabled else MUTED,66,HORIZONTAL_ALIGNMENT_RIGHT)
	var reason := rules.blocked(actor,cmd)
	var detail := reason if reason else _detail(aim)
	var estimate := _preview(options[focus]) if aim and rules.friendly(options[focus]) else ""
	Veil.wash(self,Rect2(667,519,603,120),Color("0e112c9c"),0.13)
	_text(_action_name(),722,552,21,GOLD)
	_text(estimate,998,552,17,SEA,201,HORIZONTAL_ALIGNMENT_RIGHT)
	Veil.hairline(self,695,565,537)
	draw_multiline_string(font,Vector2(722,592),detail,HORIZONTAL_ALIGNMENT_LEFT,486,17,2,PINK if reason else IVORY,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)
	Veil.hairline(self,9,658,1262)
	var shortcut := "数字键   选择目标" if aim else "1 – %d   快捷指令"%_count()
	_text("方向键   选择       Enter   确认       "+shortcut,42,692,16,MUTED)
	if aim:
		_mid("Esc   取消目标",BACK.get_center().x,692,16,GOLD,146)
	_mid("F1   战斗说明" if rules.forest_wolf or ambush else "F1   战斗教学",HELP.get_center().x,692,16,IVORY,121)


func _icon(index: int, p: Vector2, color: Color) -> void:
	if icons:
		var cell := Vector2(icons.get_width() / 6.0, icons.get_height())
		var dims := cell * (28.0 / maxf(cell.x, cell.y))
		var tint := Color.WHITE if color != Color("93a3af") else Color("98acbfaa")
		draw_texture_rect_region(icons, Rect2(p-dims/2, dims), Rect2(Vector2(cell.x*index, 0), cell), tint)
		return
	match index:
		0:
			draw_line(p+Vector2(-10,10), p+Vector2(10,-10), color, 3.5, true)
			draw_line(p+Vector2(-11,0), p+Vector2(0,11), color, 2.5, true)
		1:
			_diamond(p, 5, 13, color)
			_diamond(p, 12, 4, color)
		2:
			draw_polyline(PackedVector2Array([p+Vector2(0,-11),p+Vector2(10,-7),p+Vector2(8,5),p+Vector2(0,12),p+Vector2(-8,5),p+Vector2(-10,-7),p+Vector2(0,-11)]), color, 2.5, true)
		3:
			draw_arc(p, 10, 0, TAU, 24, color, 2.0, true)
			_diamond(p, 4, 14, color)
		4:
			draw_line(p-Vector2(0,11),p+Vector2(0,11),color,5)
			draw_line(p-Vector2(11,0),p+Vector2(11,0),color,5)
		5:
			draw_arc(p+Vector2(0,3), 9, -PI/3, PI*4/3, 22, color, 2.5, true)
			draw_line(p-Vector2(0,5),p-Vector2(0,11),color,6)
			draw_line(p+Vector2(-6,5),p+Vector2(6,5),color,4)


func _lesson() -> void:
	if rules.forest_wolf or ambush:
		OathView.brief(self)
		return
	draw_rect(Rect2(0,0,1280,720),Color("060a2099"))
	Veil.wash(self,Rect2(46,110,1188,436),Color("090e25db"),0.15)
	Veil.hairline(self,96,110,1088,GOLD)
	Veil.hairline(self,96,546,1088,GOLD)
	var title := "精英战    /    躁动的魔狼" if rules.elite else "首战    /    普通史莱姆 × 3"
	_mid(title,640,177,27,IVORY,441)
	for x in [427,853]:
		UI.star(self,Vector2(x,167),8,GOLD)
	Veil.hairline(self,194,205,892)
	var lines: Array = LESSONS[1 if rules.elite else 0] + TACTICS
	if rules.branch(0, Rules.SKILL):
		lines[-2] = ["共享蓄能", "普攻、防御、掩护或未强化横扫积 1 格。Q 消耗 2 格，攻击或治疗威力 +50%。"]
	if rules.break_bonus(1, Rules.SKILL) != Rules.BREAK_BONUS:
		lines[-1] = ["破防协击", "强化攻击使敌人破防。队友下次命中无视防御，通常追加 %d 点，焰种追加 %d 点。" % [Rules.BREAK_BONUS, rules.break_bonus(1, Rules.SKILL)]]
	for i in lines.size():
		var y := 241+i*44+(14 if i >= 3 else 0)
		if i == 3:
			Veil.hairline(self,194,y-34,892)
		_text(lines[i][0],226,y,18,GOLD if i >= 3 else SEA)
		_text(lines[i][1],342,y,18,IVORY,722)
	Veil.focus(self,CONFIRM,true,clock)
	_mid("Enter    确认    ·    F1    随时回看",640,493,18,IVORY,330)


func _enemy_info(i: int, foot: Vector2, selected: bool) -> void:
	var unit: Dictionary = rules.units[i]
	var w := 248 if rules.is_wolf() or ambush else 158
	var y := foot.y+4
	var broken := rules.openings.has(i)
	Veil.wash(self,Rect2(foot.x-w/2.0-12,y,w+24,54),Color("0b0d20b5"),0.18)
	var title: String = unit.name
	if rules.elite and rules.enraged:
		title += " · 喘息" if rules.winded else " · 急躁"
	if ambush:
		title += ambush.condition(rules.oath,i)
	_mid(title,foot.x,y+19,16,GOLD if selected else IVORY,w-8)
	var line := rules.intent(i)
	if rules.elite and not rules.charging():
		line = "弱点暴露   ·   " + line
	if state == Phase.MOTION and actor >= 2 and i <= actor:
		line = "行动结束" if i < actor else rules.label(i,cmd)
	_mid(line,foot.x,y+46,14,SEA if rules.elite and not rules.charging() else GOLD,w-5)
	if broken:
		var p := Vector2(foot.x+(139 if rules.is_wolf() else 58),foot.y-45)
		Veil.wash(self,Rect2(p.x-39,p.y-15,78,29),Color("34356ad9"))
		_mid("破防",p.x,p.y+5,16,IVORY,54)


func _party_pose(i: int) -> String:
	if rules.units[i].hp <= 0:
		return "kneel"
	var guarded: bool = rules.guards[i] or (i == 0 and (rules.covering or (ambush != null and rules.oath.parrying)))
	if state == Phase.MOTION:
		var t := elapsed-IMPACT
		if actor == i:
			var action := rules.action_id(i,cmd)
			if i == 1:
				return Poses.alchemy(action,t)
			match action:
				"guard","cover","parry": return "guard"
				"potion": return "kneel" if t < 0.2 else "idle"
				"slope": return "dash" if t < 0.12 else "crouch"
				"log": return "charge" if t < 0 else "crouch"
				_: return Poses.swing(action,t,armed)
		if actor >= 2 and i in recipients:
			if ambush and rules.oath.slope == i and actor == Oath.TUSK and rules.oath.rush():
				return "dash"
			if ambush and landed and i == 0 and rules.oath.counter > 0 and t < 0.34:
				return Poses.swing("shatter",t-0.05,armed)
			if landed and not guarded and t < 0.245 and not (ambush and rules.oath.intercepted):
				return "hurt"
	if guarded:
		return "guard"
	return "stance" if i == 1 and actor == 1 else "idle"


func _unit(i: int) -> void:
	var unit: Dictionary = rules.units[i]
	var motion := state == Phase.MOTION
	var impacted := motion and landed and i in recipients
	var dead: bool = unit.hp <= 0
	if dead and i >= 2 and not impacted:
		return
	var foot := _foot(i)
	var rect := _bounds(i)
	var id := _sprite_id(i)
	var frame := 1 if sin(clock * 3.1 + i) > 0.6 else 0
	if i == 2 and (rules.charging() or rules.heavy_bite()):
		frame = 3 if fmod(clock, 1.3) < 0.92 else 1
	elif i == 2 and rules.winded:
		frame = 1 if sin(clock * 7.0) < 0 else 4
		rect.position.y += 12.0 + sin(clock * 7.0) * 5.0
		rect.size.y = foot.y - rect.position.y
	elif fmod(clock + i * 0.47, 4.5) < 0.12:
		frame = 4
	var color := Color.WHITE
	var offset := Vector2.ZERO
	if i == 2 and (rules.enraged or rules.heavy_bite()):
		color = Color("ffbcac")
	if motion and actor == i and not _friendly():
		offset = effects.motion(self,elapsed)
		frame = 2
	if i == 0 and motion and actor == 2 and i in recipients and rules.charging() and rules.guards[0] and not rules.double_strike:
		var dodge := sin(PI * clampf(elapsed / TIME, 0, 1))
		offset += Vector2(-73, -36) * dodge
		frame = 3
	elif ambush and motion and actor >= 2 and i in recipients and rules.oath.slope == i and actor == Oath.TUSK and rules.oath.rush():
		offset += Vector2(-61,-24)*sin(PI*clampf(elapsed/TIME,0,1))
		frame = 3
	elif impacted and not _friendly() and not (ambush and rules.oath.intercepted):
		var t := _since_hit()
		var force := 0.45 if i < 2 and (rules.guards[i] or rules.covering) else (1.35 if boosting else 1.0)
		var recoil := (1.0-smoothstep(0.15,0.96,t))*force
		offset.x += recoil*(1 if i >= 2 else -1)*(22+sin(t*TAU*3)*9)
		offset.y -= sin(PI*smoothstep(0.02,0.69,t))*11*force
		color = color.lerp(Color("ff8168"), 1-smoothstep(0.12,0.51,t))
		color += Color(1,1,1,0)*(1.0-smoothstep(0,0.19,t))*1.75
	if ambush and i >= 2:
		if rules.oath.dazed(i):
			rect.position.y += rect.size.y*0.24
			rect.size.y *= 0.76
		if motion and landed and actor == i and rules.oath.counter > 0:
			offset.x += 35*(1-_since_hit())
			color = Color("ff8979").lerp(Color.WHITE,_since_hit())
	if dead:
		if i < 2:
			color = Color("727e92ae")
			frame = 1
		else:
			color.a = 1.0 - _since_hit()
			offset.y += 25 * _since_hit()
	rect.position += offset.round()
	var selected := state == Phase.TARGET and options[focus] == i
	var active := state == Phase.COMMAND and actor == i
	var radius := rect.size.x * 0.36
	var ground := Vector2(offset.x,0)
	if motion and actor == i and not _friendly():
		ground = effects.motion(self,elapsed,true)
	draw_set_transform(foot + ground + Vector2(0,-4), 0, Vector2(1, 0.27))
	draw_circle(Vector2.ZERO, radius, Color("01152176"))
	if selected or active:
		var tint := SEA if active else GOLD
		draw_arc(Vector2.ZERO,radius+8,0,TAU,64,Color(tint,0.2),11,true)
		draw_arc(Vector2.ZERO,radius+8,0,TAU,64,tint,3,true)
	draw_set_transform(Vector2.ZERO)
	if i < 2:
		var stance := _party_pose(i)
		var breath := 1.2*sin(clock*3.1+i) if stance in ["idle","stance","guard"] else 0.0
		Poses.draw(self,"hero_unarmed" if i == 0 and not armed else id,stance,foot+offset,Poses.HEIGHT+breath,false,color)
	elif frames.has(id):
		if i >= 2 and (not ambush or not ambush.native.has(i)):
			rect.size.x = -rect.size.x
		draw_texture_rect(frames[id][frame], rect, false, color)
	else:
		draw_circle(rect.get_center(), radius, SEA if i < 2 else PINK)
	if selected or active:
		var p := Vector2(foot.x, _bounds(i).position.y - 18 + 4 * sin(clock * 5))
		var arrow := PackedVector2Array([p+Vector2(-10,-5),p+Vector2(0,3),p+Vector2(10,-5)])
		draw_polyline(arrow,INK,5,true)
		draw_polyline(arrow,SEA if active else GOLD,2.8,true)
		UI.star(self,p-Vector2(0,9),5,IVORY)
	var in_impact := motion and actor < 2 and i in recipients and elapsed > 0.21 and elapsed < 0.64
	if i >= 2 and not dead and not in_impact:
		_enemy_info(i, foot, selected)
	if i < 2 and rules.guards[i]:
		draw_arc(foot + offset + Vector2(-12,-72), 80, -1.05, 1.05, 38, Color("bdfcfdbb"), 6, true)
	if i == 2 and rules.elite and not dead:
		foot += offset
		var falling := clock - crystal_time
		if falling < 1.25:
			for n in 13:
				var p := foot + Vector2(-50, -125) + Vector2((n-6)*20.0*falling, 275*falling*falling - (n%4+1)*36*falling)
				if p.y < foot.y:
					_diamond(p, 4, 9, Color("94dcff"))
		for n in (4 if rules.enraged else 12):
			var fraction := fmod(clock * 0.75 + n * 0.37, 1.0)
			var point := foot + Vector2(cos(n * 1.64)*139, -30 - fraction * 185)
			var size_px := sin(fraction*PI)*8
			_diamond(point, 0.45*size_px, size_px, Color("6fe7ff") if rules.charging() else GOLD)
			if fraction > 0.65:
				_diamond(point + Vector2((fraction-0.65)*62, -10), size_px*0.25, size_px*0.6, IVORY)


func _friendly() -> bool:
	return actor < 2 and rules.friendly(recipients[0])


func _since_hit() -> float:
	return clampf((elapsed - IMPACT) / (TIME - IMPACT), 0.0, 1.0)
