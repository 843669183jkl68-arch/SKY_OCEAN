extends Node2D
## One exercise owns its clock and local stamina. It never writes the party.
signal finished(result: Dictionary)
const UI := preload("res://ui/nautical.gd")
const Poses := preload("res://actors/poses.gd")
const WOOD := [preload("res://art/gear/stump.png"),preload("res://art/gear/stump_hit.png")]
const LEAF := [preload("res://art/gear/leaf.png"),preload("res://art/gear/leaf_hit.png")]
const DUMMY := preload("res://art/gear/dummy.png")
const ARM := preload("res://art/gear/arm.png")
const ATTEMPT := ["从上方压下剑锋","直取身前的空隙","架剑护住身前","从圈边绕到他身后","按兵不动，看清木枝的去向"]
const GOLD := Color("fddd9f")
const PAPER := Color("fff8e5")
const GREEN := Color("91efd4")
const SHADE := Color("0d1421e8")
const COMMANDS := ["劈砍", "突刺", "格挡", "绕后", "等待反击"]
const ART := ["heavy", "pierce", "parry"]
const NAMES := ["重击", "精准突刺", "招架反击"]
const DURATION := 1.42
const PRACTICE_GAIN := 2
var solo := false
var app
var kind := "spar"
var sky: Texture2D
var clock := 0.
var elapsed := 0.
var moving := false
var finished_motion := false
var completed := false
var cursor := 0
var actions: Array[int] = []
var stamina := 100
var hit := false
var outside := false
var outcome := ""
var calls := {}
var shout := 0
var sound_played := false
var beats := 0
var missed := false
var saved_db := -10.
var buttons: Array[Rect2] = []


# A step around the flank opens the back. A correctly timed guard
# catches a feint. Repeating one attack lets the instructor tap the wrist.
func resolve(action: int) -> void:
	if action < 0 or action >= COMMANDS.size() or actions.size() >= 3: return
	var last: int = actions[-1] if not actions.is_empty() else -1
	var riposte := actions.size()==2 and actions[0]==4 and last==2
	shout = 0
	if action < 2 and last==3:
		if action==0:
			outside = true
			outcome = "出圈"
		else:
			hit = true
			outcome = "擦过衣角"
	elif riposte and action < 2:
		hit = true
		outcome = "擦过衣角"
	elif action < 2 and last in [0,1]:
		shout = 307
		stamina -= 12
		outcome = "轻敲手腕"
	elif action==0: outcome = "侧身避开"
	elif action==1: outcome = "拨开剑锋"
	elif action==2:
		if last==4:
			shout = 319
			outcome = "格挡成功"
		else:
			if last==2: shout = 311
			outcome = "绕至侧面"
	elif action==3:
		shout = 315
		outcome = "绕后"
	else: outcome = "假动作"
	actions.append(action)


func report() -> Dictionary:
	var attacks := actions.count(0)+actions.count(1)
	var guards := actions.count(2)+actions.count(4)
	var style := "agile" if actions.count(3)>=2 or attacks==guards else ("attack" if attacks>guards else "defense")
	return {"style":style, "hit":hit, "outside":outside, "actions":actions.duplicate()}


func start(host, exercise: String, background: Texture2D, quotes: Dictionary, alone := false) -> void:
	app = host
	solo = alone
	kind = exercise
	sky = background
	calls = quotes
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind == "sense":
		saved_db = app.audio.music.volume_db
		add_child(_pulse())
	elif kind != "spar" and not solo:
		_start_motion(ART.find(kind))


func _exit_tree() -> void:
	if kind=="sense" and is_instance_valid(app) and is_instance_valid(app.audio):
		app.audio.music.volume_db = saved_db


func _finish() -> void:
	if completed: return
	completed = true
	set_process(false)
	set_process_input(false)
	hide()
	queue_free()
	var result := report()
	if solo: result.practiced = finished_motion
	finished.emit(result)


func _start_motion(i: int) -> void:
	elapsed = 0.
	moving = true
	sound_played = false
	if kind=="spar":
		cursor = i
		resolve(i)
	else:
		outcome = ["木剑落在树桩上", "树叶中央被准确贯穿", "招架反击"][i]


func _process(delta: float) -> void:
	clock += delta
	elapsed += delta
	if kind=="sense":
		app.audio.music.volume_db = lerpf(saved_db,saved_db-16,smoothstep(0.,1.,clock))
		if get_child_count()>0:
			get_child(0).volume_db = -80. if app.audio.muted else -7.
		if beats==2 and elapsed>1.05: _finish()
	elif moving:
		if elapsed>=.51 and not sound_played:
			sound_played = true
			var cue := "guard" if outcome in ["拨开剑锋","格挡成功","招架反击"] else "hit"
			if outcome in ["绕后","假动作","侧身避开","绕至侧面"]: cue = "select"
			app.audio.play_fx(cue)
		if elapsed>=DURATION:
			moving = false
			finished_motion = kind!="spar" or actions.size()==3
	queue_redraw()


func breath() -> float:
	return .5-.5*cos(clock*TAU/2.4)


func choose(i: int) -> void:
	if completed or moving: return
	if finished_motion:
		_finish()
	elif solo:
		if i==1: _finish()
		else: _start_motion(ART.find(kind))
	elif kind=="sense":
		if beats==2: return
		if breath()>.68:
			beats += 1
			clock = 0.
			missed = false
		else: missed = true
		elapsed = 0.
	elif kind=="spar" and i in range(COMMANDS.size()):
		_start_motion(i)


func _input(event: InputEvent) -> void:
	if completed: return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if event.alt_pressed or k in [KEY_F2,KEY_F11]: return
		get_viewport().set_input_as_handled()
		if solo and not moving and k==KEY_ESCAPE: _finish()
		elif solo and not moving and not finished_motion and k==KEY_7: choose(0)
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F]: choose(0 if solo else cursor)
		elif not moving and kind=="spar" and not finished_motion:
			if k in [KEY_A,KEY_W,KEY_LEFT,KEY_UP]: cursor = posmod(cursor-1,5)
			elif k in [KEY_S,KEY_D,KEY_RIGHT,KEY_DOWN]: cursor = (cursor+1)%5
			elif k>=KEY_1 and k<=KEY_5: choose(k-KEY_1)
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		if moving: return
		for i in buttons.size():
			if not buttons[i].has_point(event.position): continue
			cursor = i
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				choose(i)
			return

# A low double pulse and the sound of air. Keep this on the exercise
# rather than the music track so leaving, muting and retrying are local.
func _pulse() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if app.audio.silent: return p
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = roundi(wave.mix_rate*2.4)
	var data := PackedByteArray()
	data.resize(wave.loop_end*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var noise := 0.
	for i in wave.loop_end:
		var t := float(i)/wave.mix_rate
		var phase := fmod(t,.8)
		noise = lerpf(noise,rng.randf_range(-1,1),.19)
		var air := sin(PI*t/1.2)
		var sample := noise*.09*air*air
		for delay: float in [0.,.18]:
			var beat := maxf(0.,phase-delay)
			sample += sin(TAU*beat*(76.-50.*beat))*exp(-beat*25.)*(.35 if delay==0 else .2)
		data.encode_s16(i*2,roundi(sample*32766.))
	wave.data = data
	p.stream = wave
	p.autoplay = true
	return p


func _label(s: String, rect: Rect2, size := 20, col := PAPER) -> void:
	var p := Vector2(rect.position.x,rect.get_center().y + size*.36)
	draw_string(app.font,p+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,Color("090c1dee"))
	draw_string(app.font,p,s,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,size,col)


func _draw() -> void:
	if not app or completed: return
	buttons.clear()
	var screen := Rect2(0,0,1280,720)
	draw_rect(screen,Color("182134"))
	if sky:
		var extent := screen if kind=="sense" else Rect2(-176,-198,1632,918)
		draw_texture_rect(sky,extent,false,Color("dbe1e4"))
	UI.fade(self,Rect2(0,0,1280,225),Color("121124e0"),Color("11152b00"),true)
	UI.fade(self,Rect2(0,380,1280,340),Color("14193100"),Color("050c1df9"),true)
	if kind=="sense":
		_sense()
		return
	var title := "第一堂课   ·   %d / 3" % mini(3,actions.size() + (0 if moving else 1))
	if kind!="spar": title = "剑术试用   ·   "+NAMES[ART.find(kind)]
	if solo: title = "白桦林   ·   "+NAMES[ART.find(kind)]
	_label(title,Rect2(320,27,640,51),29,GOLD)
	UI.rule(self,476,89,328)
	if kind=="spar":
		_label("%s    ·    体力 %d"%[app.party.heroes[0].name,stamina],Rect2(25,28,350,41),20)
		_label("莱因哈特    ·    训练",Rect2(905,28,350,41),20)
	_stage()
	if (not moving or elapsed>.55) and not outcome.is_empty():
		UI.panel(self,Rect2(511,462,258,44),SHADE,GREEN,false)
		_label(outcome,Rect2(511,462,258,44),20,GREEN)
	if shout>0 and elapsed>.55:
		UI.panel(self,Rect2(219,126,842,60),SHADE)
		_label("莱因哈特　「%s」"%calls[shout],Rect2(219,126,842,60),18)
	elif kind=="spar" and not moving and not finished_motion:
		_label("莱因哈特守在圈中，手里只有一根木枝。",Rect2(250,123,780,44),19)
	if solo:
		var mastery: int = app.party.heroes[0].get("mastery",0)
		if finished_motion:
			_label("单手剑熟练度　%d → %d / 100"%[mastery,mini(100,mastery+PRACTICE_GAIN)],Rect2(300,521,680,43),20,GOLD)
			_button(Rect2(500,605,280,54),"确认返回　　Enter",true)
		elif not moving:
			_button(Rect2(370,580,277,55),"7　演练"+NAMES[ART.find(kind)],cursor==0)
			_button(Rect2(665,580,244,55),"Esc　返回",cursor==1)
	elif finished_motion:
		if kind=="spar":
			_label("莱因哈特收起木枝，认输了。" if hit or outside else "木枝轻敲肩膀，切磋到此为止。",Rect2(300,531,680,43),20)
		_button(Rect2(500,605,280,54),"继续　　Enter",true)
	elif kind=="spar":
		for i in 5:
			_button(Rect2(103+i*217,572,205,57),"%d   %s"%[i+1,COMMANDS[i]],cursor==i)
		_label("迫使莱因哈特出圈　·　"+ATTEMPT[cursor],Rect2(245,644,790,32),17)


func _button(r: Rect2, label: String, focus: bool) -> void:
	buttons.append(r)
	UI.button(self,r,focus)
	_label(label,r,20,GOLD if focus else PAPER)


func _sense() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("071525ce"))
	var p := Vector2(640,348)
	var stage := breath()
	var glow := smoothstep(.53,.88,stage)
	var hue := GOLD.lerp(GREEN,glow)
	var r := 92.+60.*stage
	_label("初次感知",Rect2(390,65,500,60),30,GOLD)
	UI.rule(self,518,136,244)
	for i in 9:
		draw_circle(p,r+i*5.,Color(hue,.009))
	draw_arc(p,142.,0,TAU,150,Color(GREEN,.17),19,true)
	draw_arc(p,151.,0,TAU,150,Color(GREEN,.72),1,true)
	draw_arc(p,r,0,TAU,150,hue,2,true)
	for i in 12:
		var q := p+Vector2.from_angle(TAU*i/12.)*165.
		UI.star(self,q,3.+glow*2.,hue)
	var words := "吸气" if fmod(clock,2.4)<1.2 else "呼气"
	if beats>=2:
		words = "掌心微暖"
		draw_arc(p,39.+elapsed*165.,0,TAU,150,Color(GREEN,maxf(0.,.4-elapsed*.4)),1.5,true)
	elif stage>.68: words = "握紧"
	elif missed and elapsed<.52: words = "再试一次"
	_label(words,Rect2(472,287,336,77),27,hue)
	_label("%d   /   2"%beats,Rect2(530,367,220,38),20)
	if beats<2:
		_button(Rect2(460,562,360,57),"握紧拳头    ·    Space",stage>.68)
		_label("光环进入青色区域时按下，再慢慢松开",Rect2(220,639,840,35),18)


func _oval(at: Vector2, radius: float, depth: float, color: Color) -> void:
	draw_set_transform(at,0.,Vector2(1.,depth))
	draw_circle(Vector2.ZERO,radius,color)
	draw_set_transform(Vector2.ZERO)


# Whole authored poses, with the stage motion and sparks timed to the contact frame.
func _stage() -> void:
	var t := elapsed if moving else (DURATION if finished_motion else -1.)
	var spar := kind=="spar"
	var act: int = actions[-1] if spar and not actions.is_empty() else -1
	var swing := act in [0,1] or kind in ["pierce","heavy"]
	var stab := act==1 or kind=="pierce"
	var parry := act==2 or kind=="parry"
	var close := smoothstep(.14,.46,t)*(1.-smoothstep(.78,1.21,t))
	var recoil := smoothstep(.52,.64,t)*(1.-smoothstep(.83,1.13,t))
	var hero := "hero_iron" if spar else "hero_wood"
	var teacher := "mentor_branch" if spar else "mentor_wood"
	var h := Vector2(408,427)
	var m := Vector2(804,411)
	var look_left := false
	var pose := "idle"
	var counter := "idle"
	var impact := Vector2.ZERO
	var high := 170.
	var mentor_h := 188.
	if spar:
		draw_set_transform(m,0,Vector2(1,.19))
		for k in 3:
			draw_arc(Vector2.ZERO,154.+k*3,0,TAU,112,[Color("38231aae"),Color("debb8daf"),Color("55301d78")][k],3,true)
		draw_set_transform(Vector2.ZERO)
	if swing:
		if t>=.08 and t<1.14:
			if t<.21: pose="charge"
			elif t<.34: pose="dash"
			elif t<.47: pose="charge" if stab else "ready"
			elif t<.66: pose="thrust" if stab else "slash"
			elif t<.83: pose="follow"
			else: pose="guard"
		if spar:
			h.x += (286. if outcome in ["擦过衣角","出圈"] else 225.)*close
			if outcome=="出圈":
				m.x += 187.*smoothstep(.47,.78,t)
				counter = "hurt" if t>.45 and t<.9 else "idle"
			elif outcome=="侧身避开":
				m += Vector2(61,-54)*close
				if close>.3: counter="walk"
			elif outcome=="轻敲手腕":
				if t>.27 and t<.74: counter="thrust"
				if t>.54 and t<.85: pose="hurt"
			elif outcome=="拨开剑锋":
				if t>.31 and t<.75: counter="ready"
				if t>.54 and t<.75: pose="rise"
			elif outcome=="擦过衣角" and recoil>.1: counter="hurt"
			impact = Vector2(700,327) if outcome not in ["擦过衣角","出圈"] else Vector2(776,350)
		else:
			# Plant the sword tip in the leaf or in the split on the top of the stump.
			impact = Vector2(756,303) if stab else Vector2(767,352)
			var tip := Poses.tip(hero,"thrust" if stab else "slash",Vector2.ZERO,high)
			h = h.lerp(impact-tip, close)
			if t>.84 and finished_motion: pose="guard"
	elif parry or act==4:
		m.x -= (103. if act==4 else 129.)*close
		h.x += (42. if act==4 else 82.)*close
		if close>.12:
			pose = "crouch" if act==4 else "guard"
			counter = "ready" if t<.39 else ("thrust" if t<.68 else "walk")
		if kind=="parry" or shout==319:
			h.x += (118. if solo else 68.)*recoil
			if t>.6 and t<.92:
				pose = "thrust"
				counter = "hurt"
				m.x += 65.*recoil
		elif parry: m.y += 56.*close
		impact = Vector2(556,284)
	elif act==3:
		var round_step := smoothstep(.05,.6,t)*(1.-smoothstep(.83,1.3,t))
		h += Vector2(524.*round_step,-80.*sin(PI*round_step))
		m.x -= round_step*65.
		if round_step>.06: pose="dash" if round_step<.9 else "guard"
		look_left = round_step>.78
		if round_step>.25: counter="walk"
	if spar and actions.size()==3 and not (hit or outside) and t>.91 and t<1.38:
		var tap := smoothstep(.91,1.12,t)*(1.-smoothstep(1.18,1.38,t))
		m.x -= 204.*tap
		counter="thrust" if tap>.62 else "walk"
		if tap>.72: pose="hurt"
	if spar and finished_motion and outside: m.x=991.
	var back := h.y<m.y
	if back: _person(hero,pose,h,high,look_left)
	if solo and kind=="parry":
		_dummy(t)
	elif spar or kind=="parry":
		_person(teacher,counter,m,mentor_h,not look_left)
	else:
		_stump(t)
	if not back: _person(hero,pose,h,high,look_left)
	if t>=.48 and t<.86 and (swing or parry) and outcome not in ["侧身避开","绕至侧面"]:
		_flash(impact,t-.48,GREEN if stab else GOLD)
	if kind=="parry" and t>=.68 and t<.99:
		_flash(Vector2(747,310) if solo else Vector2(690,319),t-.68,GREEN)


func _person(id: String, pose: String, p: Vector2, height: float, left: bool) -> void:
	_oval(p,65,.2,Color("15122254"))
	_oval(p,46,.16,Color("100e1c67"))
	Poses.draw(self,id,pose,p,height,left)


func _flash(p: Vector2, dt: float, hue: Color) -> void:
	var t := clampf(dt/.37,0.,1.)
	var fade := 1.-t
	for i in 14:
		var ray := Vector2.from_angle(2.4*i)
		var point := p+ray*(5.+t*(32+i*3))+Vector2.DOWN*31*t*t
		draw_line(point,point+ray*(3+i%5)*fade,Color(hue,fade),1.8,true)
	for i in 4: draw_circle(p,(9.+i*7.)*fade,Color(hue,.11*fade))
	if t<.48: UI.star(self,p,17.*(1.-t*2.),Color.WHITE)


func _dummy(t: float) -> void:
	var hub := Vector2(747,310)
	var arc := smoothstep(.13,.49,t)*(1.-smoothstep(.51,.78,t))
	_oval(Vector2(770,418),75,.19,Color("15152690"))
	draw_texture_rect(DUMMY,Rect2(685,236,124,182),false)
	draw_set_transform(hub,-2.04-.99*arc)
	draw_texture_rect(ARM,Rect2(-18,-20,206,40),false)
	draw_set_transform(Vector2.ZERO)


func _stump(t: float) -> void:
	var struck := t >= .51
	_oval(Vector2(775,423),70,.18,Color("18132289"))
	draw_texture_rect(WOOD[int(kind=="heavy" and struck)],Rect2(712,325,126,101),false)
	if kind=="pierce":
		var shake := sin((t-.51)*41.)*exp(-7.*(t-.51)) if struck else .0
		draw_set_transform(Vector2(792,345),shake*.25)
		draw_texture_rect(LEAF[int(struck)],Rect2(-64,-58,72,58),false)
		draw_set_transform(Vector2.ZERO)
