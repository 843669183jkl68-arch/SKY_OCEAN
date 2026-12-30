extends RefCounted
## 20 · 苍鹫的目光。沿用村庄路网和门外坐标。选择只经 o.track 改变追踪。
const UI := preload("res://ui/nautical.gd")
const Journal := preload("res://chapter/journal.gd")
const Mini := preload("res://ui/minimap.gd")
const GOLD := Journal.GOLD
const PAPER := Journal.IVORY
const MINT := Journal.MINT
const DUST := Journal.DUST
const THREAD := Journal.THREAD
const INK := Color("11212d")
const SEA := Color("4be2f5")
const ARTS := {"heavy":"重击", "pierce":"精准突刺", "parry":"招架反击"}
# Fixed labels occupy the spaces between roads. Pins use the actual stops.
const LABELS := {
	"mar":Vector2(202,119), "gray":Vector2(628,119), "tower":Vector2(837,119),
	"practice":Vector2(121,259), "stable":Vector2(625,259),
	"kids":Vector2(196,398), "mill":Vector2(310,537), "trail":Vector2(118,537)
}
const NOTES := {
	"gray":"维克多在铁匠工坊询问了格雷。",
	"mar":"骑士团来过玛莎的药房。",
	"kids":"帝国骑兵在村里向孩子们问话。",
	"stable":"在马厩遇见了骑士侍从埃德加。",
	"tower":"骑兵查看了古代守卫身上的剑痕。",
	"practice":"在白桦林练习了今早学到的剑术。"
}


func paint(o, map: bool) -> void:
	var app = o.app
	var ids: Array = o.destinations()
	var main := "trail" if o.v.get("warned", false) else "mill"
	var focus := clampi(app.cursor, 0, maxi(0, ids.size() - 1))
	app.draw_texture_rect(o.c._art("journal"), UI.SCREEN, false)
	UI.fade(app, Rect2(0,0,528,720), Color("071e2af3"), Color("102630cd"))
	UI.fade(app, Rect2(528,0,177,720), Color("102630cd"), Color("10263000"))
	UI.fade(app, Rect2(770,0,170,720), Color("0b1c2400"), Color("0b1c24d9"))
	UI.fade(app, Rect2(940,0,340,720), Color("0b1c24d9"), Color("0b1925ee"))
	UI.fade(app, Rect2(0,0,1280,94), Color("07141edb"), Color("07141e00"), true)
	UI.fade(app, Rect2(0,535,1280,185), Color("04141b00"), Color("05151ff5"), true)
	_header(app, map)
	if map:
		_map(o, ids, focus, main)
	else:
		_journal(o)
	_list(o, ids, focus, main)
	app._txt("方向键   选择　　 数字键 / Enter / 点击   追踪　　 Tab   切页　　 Esc   返回", 0,700,16,PAPER,1280,true)


func _header(app, map: bool) -> void:
	UI.heading(app, "白帆村与近郊" if map else "旅途手记")
	for i in 2:
		var x := 294 + 134 * i
		var active := (i == 0) == map
		app._txt(["M   区域地图","J   旅途手记"][i], x,43,17,GOLD if active else DUST,122,true,true)
		if active:
			UI.fade(app,Rect2(x,65,61,2),Color(GOLD,0),GOLD)
			UI.fade(app,Rect2(x+61,65,61,2),GOLD,Color(GOLD,0))
			UI.star(app,Vector2(x+61,66),5,GOLD)
		app.clicked[["ledger_map","ledger_quest"][i]] = Rect2(x,12,122,54)
	app._txt("Esc    返回", 1128,43,17,PAPER,112,true)
	app.clicked["ledger_close"] = Rect2(1128,12,112,52)


func _journal(o) -> void:
	var app = o.app
	var v: Dictionary = o.v
	var events: Dictionary = v.get("events", {})
	var warned: bool = v.get("warned", false)
	app._txt("白帆村    /    主线", 51,106,16,GOLD,-1,false,true)
	app._txt("苍鹫的目光", 47,156,37,PAPER,-1,false,true)
	UI.fade(app,Rect2(38,176,505,40),Color("97744272"),Color("9f814100"))
	UI.star(app,Vector2(60,196),9,GOLD)
	var goal := "前往村西林道" if warned else "把骑士团到来的消息告诉莱因哈特"
	app._txt(goal, 82,203,20,GOLD,-1,false,true)
	app._txt(o.t(1637), 50,255,18,PAPER)
	if v.get("isabelle_acquainted", false):
		app._txt("伊莎贝尔认识莱因哈特。",50,286,18,PAPER)
	else:
		app._txt("伊莎贝尔正在调查灯塔附近发生的事。",50,286,18,PAPER)
	if warned:
		var request := "莱因哈特希望单独与伊莎贝尔见面。" if v.get("private_meeting_requested",false) else "莱因哈特已经知道骑士团来了。"
		app._txt(request,50,317,18,PAPER)
	elif v.get("PLAYER_REPORTED_REINHARDT",false):
		app._txt("我已将莱因哈特的下落告诉了伊莎贝尔。",50,317,18,PAPER)
	UI.fade(app,Rect2(48,341,500,1),THREAD,Color(THREAD,0))
	app._txt("村中见闻",49,380,22,GOLD,-1,false,true)
	var y := 416
	for id in events:
		if not NOTES.has(id) or not events[id]: continue
		UI.star(app,Vector2(60,y-6),5,MINT)
		app._txt(NOTES[id],81,y,17,PAPER)
		y += 30
	if y == 416: app._txt("暂无新的见闻",50,y,17,DUST)
	UI.fade(app,Rect2(48,596,503,1),THREAD,Color(THREAD,0))
	app._txt("今日习得",49,635,17,DUST)
	var art: String = o.hero.get("sword_art", "")
	app._txt(ARTS.get(art,"—"),145,637,22,PAPER,-1,false,true)
	if v.get("AETHER_SENSE", false):
		app._txt("初次感知以太",323,635,17,MINT)


func _list(o, ids: Array, focus: int, main: String) -> void:
	var app = o.app
	var tracked: String = o.c.tracked
	app._txt("目的地",951,112,23,PAPER,-1,false,true)
	UI.fade(app,Rect2(939,131,301,1),Color(THREAD,0),THREAD)
	for i in ids.size():
		var id: String = ids[i]
		var rect := Rect2(943,145+i*49,299,45)
		var p := rect.get_center()
		if focus == i:
			UI.fade(app,rect,Color("c8a35c00"),Color("d4b5715b"))
			for h in [rect.position.y,rect.end.y]:
				UI.fade(app,Rect2(rect.position.x,h,rect.size.x,1),Color(GOLD,0),Color(GOLD,.73))
			UI.star(app,Vector2(947,p.y),6,GOLD)
		var tint := MINT if tracked == id else PAPER
		app._txt(str(i+1),962,p.y+6,16,GOLD,21,true)
		app._txt(o.label(id),997,p.y+6,18,tint,170,false,true)
		if id == main: app._txt("主线",1166,p.y+5,14,GOLD,47,true)
		if id == tracked: UI.star(app,Vector2(1223,p.y),8,MINT)
		app.clicked["to_"+id] = rect
	UI.rule(app,958,554,275,THREAD)
	app._txt("正在追踪",957,593,16,DUST)
	app._txt(o.label(tracked) if tracked in ids else "未设置",957,631,23,MINT,279,false,true)


# Project both halves of the illustrated HUD map into the journal's paper
# coordinates. East of x=30 the two maps compress distance differently.
func _terrain(app) -> void:
	Journal._roads(app)
	var art := Mini._sheet("")
	if not art: return
	var scale := art.get_size() / Mini.FRAME.size
	for limits: Vector2 in [Vector2(-25.25,30), Vector2(30,118)]:
		var a := Vector2(limits.x,-11)
		var b := Vector2(limits.y,50.5)
		var box := Rect2(Journal._point(a), Journal._point(b) - Journal._point(a))
		var uv := Rect2((Mini._point(a) - Mini.FRAME.position) * scale, (Mini._point(b)-Mini._point(a))*scale)
		app.draw_texture_rect_region(art,box,uv,Color(1,1,1,.88))


func _map(o, ids: Array, focus: int, main: String) -> void:
	var app = o.app
	var stops: Dictionary = o.c.STOPS
	var tracked: String = o.c.tracked
	_terrain(app)
	for id: String in ids:
		var pin := Journal._point(stops[id])
		app.draw_line(pin,LABELS[id],Color("fcf2d5b0"),3,true)
		app.draw_line(pin,LABELS[id],Color("493426"),1.2,true)
	if tracked in ids:
		Journal._route(app,o.c.outdoor_route(tracked))
	for i in ids.size():
		var id: String = ids[i]
		var center: Vector2 = LABELS[id]
		var pin := Journal._point(stops[id])
		var box := Rect2(center - Vector2(65,17),Vector2(130,34))
		var color := MINT if id == tracked else (GOLD if id == main else PAPER)
		if i == focus: UI.button(app,box,true)
		else: UI.panel(app,box,Color("112331f1"),color,false)
		app._txt(str(i+1),box.position.x+6,center.y+6,15,color,16,true)
		app._txt(o.label(id),box.position.x+21,center.y+6,16,color,104,true,true)
		app.draw_circle(pin,8,INK)
		UI.star(app,pin,6,color)
		if id == tracked:
			app.draw_arc(pin,13,0,TAU,36,INK,3,true)
			app.draw_arc(pin,13,0,TAU,36,MINT,1.6,true)
		app.clicked["pin_"+id] = box
		app.clicked["dot_"+id] = Rect2(pin-Vector2(13,13),Vector2(26,26))
	var player := Journal._point(app.field.outdoor_point())
	app.draw_circle(player,10,INK)
	app.draw_circle(player,7,SEA)
	app.draw_circle(player,3,PAPER)
	app.draw_arc(player,16+sin(app.clock*3),0,TAU,36,Color("126979"),2,true)
	app.draw_circle(Vector2(56,625),6,SEA)
	app._txt("当前位置",76,632,16,DUST)
	app._txt(app.field.location_name(),165,634,20,PAPER,262,false,true)
	app._txt("室内以门口标示" if app.field.room != "" else "东部路段已缩短显示",475,632,16,DUST)
	app.draw_line(Vector2(747,625),Vector2(777,625),Color("a1abff"),4,true)
	app._txt("追踪路线",794,632,16,DUST)


func handle(o, event: InputEvent) -> bool:
	var app = o.app
	if app.mode not in ["quest","map"]: return false
	var ids: Array = o.destinations()
	var k := 0
	if event is InputEventKey and event.pressed and not event.echo:
		k = event.keycode
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		k = KEY_ESCAPE
	elif event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		var click := event is InputEventMouseButton
		for key in app.clicked:
			if not app.clicked[key].has_point(event.position): continue
			var id := str(key).get_slice("_",1)
			if id in ids:
				app.cursor = ids.find(id)
				if click: o.track(id)
			elif click and key == "ledger_close":
				app._change("walk")
			elif click and key in ["ledger_map","ledger_quest"] and id != app.mode:
				_switch(app,id)
			return true
		return true
	if k == KEY_ESCAPE or (k == KEY_M and app.mode == "map") or (k == KEY_J and app.mode == "quest"):
		app._change("walk")
	elif k in [KEY_TAB,KEY_J,KEY_M]:
		_switch(app,"quest" if app.mode == "map" else "map")
	elif not ids.is_empty():
		if k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S,KEY_A,KEY_D]:
			app.cursor = posmod(app.cursor + (1 if k in [KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D] else -1), ids.size())
		elif k >= KEY_1 and k < KEY_1 + ids.size():
			o.track(ids[k - KEY_1])
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F]:
			o.track(ids[clampi(app.cursor,0,ids.size()-1)])
	return true


func _switch(app, page: String) -> void:
	var focus: int = app.cursor
	app._change(page)
	app.cursor = focus
