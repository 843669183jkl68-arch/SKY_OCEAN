extends RefCounted
## The editable draft is isolated from party state until the player departs.
const UI := preload("res://ui/nautical.gd")
const Actors := preload("res://actors.gd")
const Appearance := preload("res://actors/appearance.gd")
const Talents := preload("res://talents.gd")
const TRAITS := ["均衡", "强攻", "坚韧", "凝神"]
const MODS := [[0,0,0,0], [0,0,2,-1], [12,0,-1,0], [-8,4,0,0]]
const ABOUT := ["保留见习剑士的基础能力。","攻击 +2　　防御 −1","生命 +12　　攻击 −1","魔力 +4　　生命 −8"]
const CHANNELS := ["hair","scarf","coat"]
const SWATCHES := [
	["87442b","283556","f2bb60","bcbcc5","c35633"],
	["3c6bc4","9e3547","40866d","dea13d","865cc5"],
	["855335","344d78","6a7843","872b40","504d57"]
]
const ROWS := ["发色","围巾","衣装","体质","专长"]
const START := Rect2(930,594,268,49)
const BACK := Rect2(640,594,171,49)
const NAME := Rect2(797,121,382,43)
const INK := Color("111123e6")
const GOLD := Color("f4d39b")
const PAPER := Color("fff7e4")
const DUST := Color("c8c7d9")
const MINT := Color("99e3cc")
const PREVIEW := Rect2(200,460,182,37)
var preview := false
var oath_start := false
var focus := 6
var walking := false
var selected := [0,0,0,0,0]
var sprite: Sprite2D


func open(app, shortcut: bool, morning := false) -> void:
	preview = shortcut
	oath_start = morning
	selected = [0,0,0,0,0]
	focus = 6
	walking = false
	app._change("create")
	var h: Dictionary = app.party.heroes[0]
	app.naming.text = "" if h.name == "主角" else h.name
	app.naming.position = NAME.position
	app.naming.size = NAME.size
	app.naming.add_theme_font_size_override("font_size",21)
	app.naming.placeholder_text = "主角　·　点击输入，最多六字"
	if not is_instance_valid(sprite):
		sprite = Sprite2D.new()
		sprite.hframes = 8
		sprite.vframes = 3
		sprite.scale = Vector2(3,3)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position = Vector2(291,312)
		app.add_child(sprite)
	sprite.show()
	_refresh()


func _look() -> Dictionary:
	return {"hair":selected[0],"scarf":selected[1],"coat":selected[2]}


func _refresh() -> void:
	sprite.texture = Appearance.texture(Actors.MOTION.hero, _look())


func _stats(app) -> Array:
	var h: Dictionary = app.party.heroes[0]
	var delta: Array = MODS[selected[3]]
	return [h.max_hp+delta[0]+(12 if preview else 0), h.max_mp+delta[1]+(3 if preview else 0),
		h.atk+delta[2]+(9 if preview else 0), h.def+delta[3]+(1 if preview else 0)]


func _close(app, commit: bool) -> void:
	if app.mode != "create": return
	var entered: String = app.naming.text.strip_edges().left(6)
	app.naming.release_focus()
	sprite.hide()
	app.naming.position = Vector2(437,307)
	app.naming.size = Vector2(406,62)
	app.naming.placeholder_text = "输入名字，最多六字"
	app.naming.add_theme_font_size_override("font_size",26)
	if not commit:
		app._change("title")
		return
	var h: Dictionary = app.party.heroes[0]
	h.name = entered if not entered.is_empty() else "主角"
	h.look = _look()
	Actors.look = h.look
	h.build_name = TRAITS[selected[3]]
	var delta: Array = MODS[selected[3]]
	h.max_hp += delta[0]
	h.hp = h.max_hp
	h.max_mp += delta[1]
	h.mp = h.max_mp
	h.atk += delta[2]
	h.def += delta[3]
	if selected[4] > 0: Talents.learn(h,Talents.IDS[selected[4]-1])
	if preview: app._begin_chapter(true,oath_start)
	else: app._start()


func _row(i: int) -> Rect2:
	return Rect2(630,180+i*62+(35 if i==4 else 0),570,52)


func _cycle(app, i: int, step: int) -> void:
	focus = i+1
	var count: int = [Appearance.HAIR.size(),Appearance.SCARF.size(),Appearance.COAT.size(),TRAITS.size(),Talents.IDS.size()+1][i]
	selected[i] = posmod(selected[i]+step,count)
	if i<3: _refresh()
	app.audio.play_fx("select")


func _swatch(i: int, j: int) -> Rect2:
	return Rect2(777+42*j, _row(i).position.y+9,36,34)


func input_event(app, event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if app.naming.has_focus():
			if key in [KEY_ESCAPE, KEY_TAB, KEY_DOWN]:
				app.naming.release_focus()
				app.get_viewport().set_input_as_handled()
				focus = 1
			return
		if key == KEY_ESCAPE: _close(app,false)
		elif key in [KEY_DOWN,KEY_UP,KEY_TAB,KEY_W,KEY_S]:
			focus = posmod(focus + (-1 if key in [KEY_UP,KEY_W] or event.shift_pressed else 1),7)
		elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D] and focus in range(1,6):
			_cycle(app,focus-1,-1 if key in [KEY_LEFT,KEY_A] else 1)
		elif key == KEY_R: walking = not walking
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			app.get_viewport().set_input_as_handled()
			if focus==0:
				app.naming.grab_focus()
				app.naming.select_all()
			elif focus==6: _close(app,true)
			else: _cycle(app,focus-1,1)
	if not (event is InputEventMouseButton and event.pressed): return
	var pos: Vector2 = event.position
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_close(app,false)
		return
	if event.button_index != MOUSE_BUTTON_LEFT: return
	if NAME.has_point(pos):
		focus = 0
		return
	app.naming.release_focus()
	if START.has_point(pos): _close(app,true)
	elif BACK.has_point(pos): _close(app,false)
	elif PREVIEW.has_point(pos): walking = not walking
	else:
		for i in 5:
			if not _row(i).has_point(pos): continue
			if i<3:
				for j in 5:
					if _swatch(i,j).has_point(pos):
						_cycle(app,i,j-selected[i])
						return
			_cycle(app,i,-1 if pos.x<770 else 1)
			return


func _showcase(app) -> void:
	var center := Vector2(291,307)
	for r in [163,174,196]:
		app.draw_arc(center,r,0,TAU,100,Color("e9c88970") if r!=174 else Color("eee5b9b0"),1.0,true)
	for i in 60:
		var dir := Vector2.RIGHT.rotated(TAU*i/60.)
		app.draw_line(center+dir*177,center+dir*(189 if i%5==0 else 181),Color("ffebb1ab"),1.2,true)
	for i in 4:
		UI.star(app,center+Vector2.RIGHT.rotated(i*PI*.5)*174,10,GOLD)
	sprite.frame = 16+int(app.clock*11)%8 if walking else Actors.FieldActor.IDLE[int(app.clock*4)%Actors.FieldActor.IDLE.size()]
	app.draw_set_transform(Vector2(300,448),0,Vector2(1,.12))
	app.draw_circle(Vector2.ZERO,90,Color("0b112992"))
	app.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	UI.panel(app,PREVIEW,Color("101125f9"),GOLD if PREVIEW.has_point(app.get_local_mouse_position()) else Color("ac936e"),false)
	app._txt("R    "+("切换待机" if walking else "预览奔跑"),PREVIEW.position.x,485,16,GOLD,PREVIEW.size.x,true)
	var player_name: String = app.naming.text.strip_edges()
	app._txt(player_name if player_name!="" else "主角",40,548,32,PAPER,506,true,true)
	app._txt("见习剑士     /     Lv.%d     ·     %s" % [2 if preview else 1, TRAITS[selected[3]]],40,580,18,GOLD,506,true)
	UI.rule(app,81,596,423,Color("dcc8a17b"))
	var values := _stats(app)
	for i in 4:
		var x := 83+i*105
		app._txt(["生命","魔力","攻击","防御"][i],x,621,15,DUST,101,true)
		app._txt(str(values[i]),x,651,23,MINT if MODS[selected[3]][i]>0 else PAPER,101,true,true)


func paint(app) -> void:
	app.draw_texture_rect(UI.folio("map",app.art.key),Rect2(0,0,1280,720),false)
	app.draw_rect(Rect2(0,0,1280,720),Color("11112c62"))
	UI.fade(app,Rect2(0,0,1280,720),Color("10142b49"),Color("0e0d21fb"),true)
	UI.fade(app,Rect2(0,0,1280,100),Color("100f22fa"),Color("17132600"),true)
	UI.heading(app,"创建角色")
	app._txt("剑与誓言　·　第十五幕" if oath_start else ("从魔狼战后开始" if preview else "从序章开始"),932,43,18,GOLD,290,true,true)
	_showcase(app)
	UI.panel(app,Rect2(580,90,658,571),INK,Color("ceb99f9f"),true)
	app._txt("姓　名",651,150,20,GOLD if focus==0 else PAPER,-1,false,true)
	var names := [Appearance.HAIR,Appearance.SCARF,Appearance.COAT,TRAITS,["稍后选择"]+Talents.NAMES]
	var mouse: Vector2 = app.get_local_mouse_position()
	for i in 5:
		var row := _row(i)
		var y := row.position.y+33
		if focus==i+1 or row.has_point(mouse):
			UI.fade(app,row,Color("545697a5"),Color("20294a92"))
			UI.star(app,Vector2(633,y-6),7,GOLD)
		app._txt(ROWS[i],651,y,20,PAPER,-1,false,true)
		app._txt("‹",726,y+1,24,GOLD,40,true)
		app._txt("›",1152,y+1,24,GOLD,40,true)
		if i<3:
			for j in 5:
				var cell := _swatch(i,j)
				var p := cell.get_center()
				app.draw_circle(p,12,Color(SWATCHES[i][j]))
				app.draw_arc(p,15,0,TAU,28,GOLD if selected[i]==j else Color("c9bfa942"),2 if selected[i]==j else 1,true)
			app._txt(names[i][selected[i]],1003,y,18,PAPER,124,true)
		else:
			app._txt(names[i][selected[i]],771,y,22,GOLD,371,true,true)
		if i<3: app.draw_line(Vector2(650,y+25),Vector2(1187,y+25),Color("e1cfa536"))
	app._txt(ABOUT[selected[3]],620,443,16,MINT,587,true)
	var tip: String = "保留 1 点专长，探索时按 K 选择。" if selected[4]==0 else Talents.NOTES[selected[4]-1]
	app._txt(tip,615,541,16,MINT,588,true)
	UI.rule(app,633,569,566,Color("dfce9d86"))
	UI.button(app,BACK,BACK.has_point(mouse))
	UI.button(app,START,focus==6 or START.has_point(mouse))
	app._txt("Esc    返回",BACK.position.x,625,18,PAPER,BACK.size.x,true)
	app._txt("开始旅程    →",START.position.x,625,21,GOLD,START.size.x,true,true)
	app._txt("↑ ↓  选择       ← →  调整       Enter  确认       R  动作预览",41,701,16,DUST)
	app._txt("外观仅影响像素角色",958,701,16,DUST,274,true)
