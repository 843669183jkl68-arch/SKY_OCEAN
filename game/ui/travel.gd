extends RefCounted
## Both pages read the live field and retain no progression state.

const UI := preload("res://ui/nautical.gd")
const Field := preload("res://field.gd")
const Mini := preload("res://ui/minimap.gd")
const IVORY := Color("f4f3fc")
const GOLD := Color("ead3a2")
const MINT := Color("aec2ff")
const DUST := Color("c0c1d8")
const THREAD := Color("bdbcd387")
const INK := Color("111124")
const BACK := Rect2(1106, 14, 127, 42)
const OTHER := Rect2(952, 14, 142, 42)
# Actual sites come from the field. These are only the label anchors, placed
# on alternate sides of the road to leave the player and route visible.
const LABELS := {
	"apothecary":["风车街药房",Vector2(221,116)],
	"home":["山坡小屋",Vector2(385,116)],
	"workshop":["铁匠工坊",Vector2(702,116)],
	"mill":["村西磨坊",Vector2(235,537)],
	"inn":["酒馆",Vector2(594,277)],
	"shop":["杂货店",Vector2(261,277)],
	"gray":["格雷",Vector2(686,260)],
	"gate":["东村口",Vector2(837,264)],
	"herb":["月露草",Vector2(941,298)],
	"ruin":["石拱门",Vector2(961,117)],
	"slime":["草丛",Vector2(1048,269)],
	"tower":["古灯塔",Vector2(1132,115)],
	"wolf":["塔门",Vector2(1184,269)]
}
static var _paper: Texture2D


static func _point(p: Vector2) -> Vector2:
	var x := 74.0+(minf(p.x,30.0)+24.0)*14.1+maxf(p.x-30,0.0)*4.86
	return Vector2(x,199+p.y*7.84)


static func _streets(app) -> void:
	if not _paper and ResourceLoader.exists("res://art/village/chart.jpg"):
		_paper = load("res://art/village/chart.jpg")
	if _paper: UI.fit(app,_paper,UI.SCREEN)
	else: app.draw_rect(UI.SCREEN,Color("efe5d4"))
	UI.fade(app,Rect2(0,0,1280,109),Color("080817ff"),Color("19132c00"),true)
	UI.fade(app,Rect2(0,505,1280,94),Color("14132900"),Color("101025ee"),true)
	UI.fade(app,Rect2(0,599,1280,121),Color("101025ee"),Color("060713ff"),true)
	for stroke in [[Color("977c59"),15.0],[Color("e4c998"),12.0],[Color("fff3d2"),7.0]]:
		for z in [0,20,38]:
			app.draw_line(_point(Vector2(-24,z)),_point(Vector2(103 if z==0 else 30,z)),stroke[0],stroke[1],true)
		for x in [-20,4,26]:
			app.draw_line(_point(Vector2(x,0)),_point(Vector2(x,38)),stroke[0],stroke[1],true)
	for x in [-20,4,26]:
		for z in [0,20,38]:
			app.draw_circle(_point(Vector2(x,z)),7,Color("fff3d2"))
	for x in [887,894]:
		app.draw_line(Vector2(x-4,210),Vector2(x+4,188),Color("876641"),2,true)


static func _header(app, is_map: bool) -> void:
	if is_map:
		_streets(app)
	else:
		app.draw_texture_rect(preload("res://art/storm/journal.jpg"),UI.SCREEN,false)
		UI.fade(app,Rect2(0,0,1280,144),Color("071723d9"),Color("07172300"),true)
	UI.heading(app, "白帆村与东部丘陵" if is_map else "旅途手记")
	app.clicked["walk"] = BACK
	app.clicked["quest" if is_map else "map"] = OTHER
	var mouse: Vector2 = app.get_local_mouse_position()
	UI.button(app, BACK, BACK.has_point(mouse))
	UI.button(app, OTHER, OTHER.has_point(mouse))
	app._txt("Esc   返回", BACK.position.x, 41, 17, IVORY, BACK.size.x, true)
	app._txt("J   旅途手记" if is_map else "M   区域地图", OTHER.position.x, 41, 17, IVORY, OTHER.size.x, true)


static func _route_line(app, route: PackedVector2Array) -> void:
	for i in range(1,route.size()):
		var a := _point(route[i-1])
		var b := _point(route[i])
		if a.distance_to(b) < 1: continue
		app.draw_line(a,b,Color("533318"),7,true)
		app.draw_line(a,b,Color("efb446"),4,true)
		var d := (b-a).normalized()
		var side := d.orthogonal()*6
		for offset in range(30,int(a.distance_to(b))-10,58):
			var p := a+d*offset
			app.draw_colored_polygon(PackedVector2Array([p+d*7,p-d*5+side,p-d*5-side]),INK)


static func _pin(app, id: String, pos: Vector2, active: bool) -> void:
	var tint := GOLD if active else (MINT if Field.DOORS.has(id) else IVORY)
	var label: String = LABELS[id][0]
	var width := float(label.length() * 18 + 32)
	var center: Vector2 = LABELS[id][1]
	app.draw_line(pos, center, Color("041421cd"), 4, true)
	app.draw_line(pos, center, tint, 1.2, true)
	var r := Rect2(center - Vector2(width / 2.0, 19), Vector2(width, 38))
	UI.button(app, r, active)
	app._txt(label, r.position.x, center.y + 6, 18, IVORY if active else tint, width, true)
	var radius := 14 if active else 8
	app._diamond(pos, radius + 2, INK)
	app._diamond(pos, radius, tint)
	if active:
		app._diamond(pos, 5, INK)


static func map_page(app) -> void:
	_header(app, true)
	var stage: int = app.stage
	var goal: String = Field.NEXT[stage]
	var field = app.field
	var inside: bool = not field.room.is_empty()
	var player := _point(field.outdoor_point())
	var target := _point(Field.SITES[goal])
	var points := Mini.path(app)
	if not inside: _route_line(app,points)
	for id: String in LABELS:
		if id == goal:
			continue
		if id == "herb" and (app.harvested or stage < 2):
			continue
		if (id == "slime" and stage >= 4) or (id == "wolf" and stage < 5):
			continue
		if Field.DOORS.has(id):
			_pin(app,id,_point(Field.DOORS[id]),false)
		elif Field.SITES.has(id):
			_pin(app,id,_point(Field.SITES[id]),false)
	# The workshop is only a few steps from Gray. Keep his quest pin on top.
	_pin(app, goal, target, true)
	var pulse: float = 17.0 + 2.0 * sin(app.clock * 3.5)
	app.draw_arc(player, pulse, 0, TAU, 40, INK, 5, true)
	app.draw_arc(player, pulse, 0, TAU, 40, MINT, 2.5, true)
	app.draw_circle(player, 9, INK)
	app.draw_circle(player, 6, MINT)
	UI.panel(app,Rect2(890,377,342,116),Color("12152aed"),Color("c0ad89d4"),false)
	app._txt("路线指引",915,413,19,GOLD,-1,false,true)
	app._txt("先从南侧出口离开房间" if inside else Mini.direction(points,false),915,446,17,IVORY)
	app._txt("图上标记为房屋入口" if inside else "东村口以东缩短显示",915,475,15,DUST)
	app._txt("当前位置", 62, 607, 17, DUST)
	app._txt(app.field.location_name(), 62, 646, 25, MINT, -1, false, true)
	app._txt("主线目标", 503, 607, 17, DUST)
	app._txt(app.GOAL[stage], 503, 646, 25, GOLD, -1, false, true)
	app._txt("浅蓝圆点   当前位置　　 金线   主线路线　　 金色菱形   主线目标　　 浅蓝地名   可入内", 0, 700, 16, DUST, 1280, true)


static func _route(app) -> void:
	var stage: int = app.stage
	var top := 526.0 if stage == 0 else 319.0
	# The map remains intact behind the heading; only the task list is shaded.
	UI.fade(app, Rect2(0,top-182,800,160), Color("0a0a1800"), Color("0b0a1b94"),true)
	UI.fade(app, Rect2(0,top-22,800,690-top), Color("0b0a1b94"), Color("0b0a1bd9"),true)
	app._txt(app.QUEST[mini(stage, 1)], 82, top-97, 32, IVORY, -1, false, true)
	app._txt(app.field.location_name(), 84, top-63, 18, MINT)
	var inside: bool = not app.field.room.is_empty()
	var hint := "从南侧出口离开房间" if inside else Mini.direction(Mini.path(app),false)
	app._txt(hint,385,top-63,16,IVORY,350,true)
	app._txt("主线行程", 79, top, 24, GOLD, -1, false, true)
	app._txt("已完成  %d / %d" % [stage, app.GOAL.size()], 582, top, 17, DUST, 160, true)
	UI.rule(app, 80, top + 17, 659, THREAD)
	var count: int = 1 if stage == 0 else app.GOAL.size()
	for i in count:
		var y := top + 58 + i * 49
		var color := GOLD if i == stage else (MINT if i < stage else DUST)
		var status := "进行中" if i == stage else ("已完成" if i < stage else "待进行")
		if i == stage:
			UI.button(app, Rect2(69, y - 30, 671, 43), true)
		app._diamond(Vector2(92, y - 6), 7 if i == stage else 4, color)
		app._txt(status, 114, y, 17, color)
		app._txt(app.GOAL[i], 214, y, 20, IVORY if i == stage else color)


static func _record(app, label: String, y: int, found: int, total: int) -> void:
	var full := found == total
	app._txt(label, 848, y, 18, IVORY)
	app._txt("%d / %d" % [found, total], 1104, y, 18, MINT if full else GOLD, 94, true)
	app.draw_line(Vector2(848, y + 17), Vector2(1198, y + 17), Color("38394f"), 4)
	if found > 0:
		var end := Vector2(848 + 350.0 * found / maxi(total, 1), y + 17)
		app.draw_line(Vector2(848, y + 17), end, MINT, 4)
		app._diamond(end, 4, MINT)


static func journal(app) -> void:
	_header(app, false)
	_route(app)
	UI.fade(app, Rect2(800,68,480,600), Color("102630ac"), Color("091c25df"))
	app._txt("沿途见闻", 846, 132, 27, GOLD, -1, false, true)
	UI.rule(app, 846, 151, 352, THREAD)
	# Dialogue, readings and automated story cues share inspected. Count only
	# the registered optional interactions, once per location or speaker.
	var talks := 0
	for id: String in app.TALKS:
		if app.seen.has(id):
			talks += 1
	var inside := {}
	for objects: Dictionary in Field.OBJECTS.values():
		inside.merge(objects)
	var rooms := 0
	var outdoor := 0
	var room_total := 0
	for id: String in app.READINGS:
		var visited: bool = app.field.inspected.has(id)
		if inside.has(id):
			room_total += 1
			if visited:
				rooms += 1
		elif visited:
			outdoor += 1
	_record(app, "村中交谈与见闻", 199, talks, app.TALKS.size())
	_record(app, "室外调查", 269, outdoor, app.READINGS.size() - room_total)
	_record(app, "室内调查", 339, rooms, room_total)
	UI.rule(app, 846, 400, 352, THREAD)
	app._txt("可选事项", 846, 450, 24, GOLD, -1, false, true)
	for i in 2:
		var done: bool = app.trained if i == 0 else app.harvested
		var status := "已完成" if done else ("待进行" if app.stage > i else "未开启")
		app._txt("装备练习" if i == 0 else "采集月露草", 848, 503 + i * 52, 19, IVORY)
		app._txt(status, 1104, 503 + i * 52, 17, MINT if done else DUST, 94, true)
	app._txt("以上见闻和事项均可略过。", 848, 616, 16, DUST)
	app._txt("M   查看区域地图　　　　J   收起手记　　　　Esc   返回探索", 0, 700, 16, DUST, 1280, true)
