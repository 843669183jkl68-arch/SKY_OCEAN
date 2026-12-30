extends RefCounted
## P13 · Both pages are read-only. Only the director can change the route.
const UI := preload("res://ui/nautical.gd")
const IVORY := Color("fff8e9")
const GOLD := Color("ffdda0")
const MINT := Color("a6f5d3")
const DUST := Color("e1dfd5")
const THREAD := Color("bdbcd387")
const INK := Color("111124")
const BLUE := Color("bfdaef")
const CHART := Rect2(32,84,896,504)
const PLACES := [
	["mill","村西磨坊","照护莱因哈特，修门窗、调药或做饭。"],
	["mar","药师玛莎","药房买药 4 银，也可坦白求助。"],
	["inn","酒馆贝莎","晚餐 3 银，糖果 1 银。"],
	["well","村井","在井边按 F 取水，不花银币。"],
	["gray","铁匠格雷","汇报灯塔之行，借锤、制钉和修锁。"],
	["farmer","农户","花 2 银买菜蛋，带回磨坊烹饪。"],
	["hunter","猎人罗恩","帮忙检查陷阱换兔肉，或打听狼群。"],
	["forest","林中狼穴","可采药、摘野菜、检查陷阱和追踪狼群。"],
	["henry","老亨利","对照古代航海图，调查旧港。"],
	["kids","村中孩童","次日调查磨坊里的幽灵。"],
	["shop","杂货店","在柜台的秤前按 F，用铜币购买补给。"],
	["home","山坡小屋","进屋调查物品，休整队伍。"],
	["traveler","冒险者","进酒馆找外乡冒险者交谈。"]
]
const INDOORS := ["mill","mar","inn","gray","shop","home","traveler"]
static var _chart: Texture2D
static var _signs := {}


static func _open(v: Dictionary, id: String) -> bool:
	return id != "kids" or v.get("tomorrow",false)


static func _title(id: String) -> String:
	for p in PLACES:
		if p[0] == id: return p[1]
	return "未设置"


static func _key(i: int) -> String:
	return str((i+1)%10) if i < 10 else "·"


# Tools are an intermediate step, not an extra end-of-day gate.
static func _steps(c) -> Array:
	var v: Dictionary = c.v
	var bag: Dictionary = c.app.party
	var herbs := "森林采集　月露草 %d/1、红蓟根 %d/1　·　回磨坊调制" % [mini(1,bag.grass),int(v.get("redroot",false))]
	var medicine := "向玛莎买药 4 银或坦白求助，也可采药自制。"
	if v.get("medicine",false):
		medicine = "已在磨坊调好止血药。" if v.get("alchemy",false) else "治疗物资已备妥。"
	elif v.get("redroot",false) and bag.grass > 0:
		medicine = "两种药草齐备，回磨坊工作台调制止血药。"
	var meal := "酒馆晚餐 3 银，或向农户买菜蛋 2 银。"
	var food := PackedStringArray()
	for item: String in ["eggs","greens","rabbit"]:
		if v.get(item,false): food.append({"eggs":"菜蛋","greens":"野菜","rabbit":"兔肉"}[item])
	if bag.bread > 0: food.append("面包")
	if v.get("meal",false):
		meal = "已备好" + str(v.get("dish","晚餐")) + "。"
	elif not food.is_empty():
		meal = "已有" + "、".join(food) + "。回磨坊" + ("送出一份面包。" if bag.bread > 0 else "在灶台做饭。")
	var tools := "汇报后向格雷借钉锤，趁热制钉，再按示范修锁。"
	if v.get("tools",false):
		tools = "钉锤、铁钉、木板、门锁和铰链已备齐。"
	elif v.get("hammer",false):
		tools = "已借钉锤，回铁匠工坊继续制钉与修锁。"
	var repair := "先取齐工具，再回磨坊工作台修门框和门锁。"
	if v.MILL_REPAIRED > 0:
		repair = "门窗和门锁已修好。" + ("已装内锁挡板。" if v.MILL_REPAIRED > 1 else "")
	elif v.get("tools",false):
		repair = "工具齐备，回磨坊工作台修好门窗并试锁。"
	return [
		["备止血药",v.get("medicine",false),medicine,herbs if not v.get("medicine",false) else ""],
		["准备晚餐",v.get("meal",false),meal,"也可回磨坊做饭、煮野菜汤或送出面包。" if not v.get("meal",false) and food.is_empty() else ""],
		["取饮用水",v.get("water",false),"饮水已备齐。" if v.get("water",false) else "到村井旁按 F 取水，不花银币。"],
		["汇报灯塔",v.get("report",false),"已向格雷汇报。" if v.get("report",false) else "去铁匠工坊找格雷，汇报灯塔之行后可借工具。"],
		["备齐工具",v.get("tools",false),tools],
		["修好门窗",v.MILL_REPAIRED > 0,repair]
	]


static func _next(steps: Array, recommended: String) -> int:
	match recommended:
		"well": return 2
		"gray": return 4 if steps[3][1] else 3
		"inn","farmer","hunter": return 1
		"mar": return 0
		"mill":
			if steps[4][1] and not steps[5][1]: return 5
	for i in steps.size():
		if not steps[i][1]: return i
	return -1


static func paint(c, is_map: bool) -> void:
	var app = c.app
	var current := clampi(app.cursor,0,PLACES.size()-1)
	var recommendation: String = c.recommended()
	var tracked: String = c.tracked
	app.draw_texture_rect(c._art("journal"),UI.SCREEN,false)
	# Keep daylight on the wheel and the beacon between the two ink washes.
	UI.fade(app,Rect2(0,0,510,720),Color("0c1e28ef"),Color("102630c4"))
	UI.fade(app,Rect2(510,0,213,720),Color("102630c4"),Color("10263000"))
	UI.fade(app,Rect2(775,0,145,720),Color("0b1c2400"),Color("0b1c24bf"))
	UI.fade(app,Rect2(920,0,360,720),Color("0b1c24bf"),Color("0c1b24e8"))
	UI.fade(app,Rect2(0,0,1280,96),Color("07141edb"),Color("07141e00"),true)
	UI.fade(app,Rect2(0,558,1280,162),Color("04141b00"),Color("05151ff5"),true)
	UI.heading(app,"白帆村与近郊" if is_map else "旅途手记")
	for i in 2:
		var x := 290 + i*126
		var selected := (i==0)==is_map
		app._txt(["M   区域地图","J   旅途手记"][i],x,43,17,GOLD if selected else DUST,120,true,true)
		if selected:
			UI.fade(app,Rect2(x,65,60,2),Color(GOLD,0),GOLD)
			UI.fade(app,Rect2(x+60,65,60,2),GOLD,Color(GOLD,0))
			app._diamond(Vector2(x+60,66),4,GOLD)
	app._txt("任务钱袋",1002,43,16,DUST)
	app._txt("%d  银" % c.v.silver,1104,45,23,GOLD,116,true,true)
	if is_map:
		_map(c,current,tracked,recommendation)
	else:
		_notes(c,recommendation)
		_destinations(c,current,tracked,recommendation)
	app._txt("方向键   选择　　　 Enter / 点击   追踪　　　 Tab   切页　　　 Esc   返回　　　 F   到场后互动",0,700,16,IVORY,1280,true)


static func _notes(c, recommendation: String) -> void:
	var app = c.app
	var v: Dictionary = c.v
	var tasks := _steps(c)
	var done := 0
	for task in tasks:
		if task[1]: done += 1
	var next := _next(tasks,recommendation)
	var tomorrow: bool = v.get("tomorrow",false)
	app._txt("白帆村    /    " + ("磨坊里的幽灵" if tomorrow else "磨坊里的客人"),51,102,16,GOLD,-1,false,true)
	app._txt("救助莱因哈特",47,149,36,IVORY,-1,false,true)
	app._txt("%d  /  6" % done,466,144,21,GOLD,97,true,true)
	for i in 6:
		var pos := Vector2(302+i*24,136)
		app.draw_arc(pos,6,0,TAU,24,MINT if tasks[i][1] else Color("e6d4b7c9"),1.4,true)
		if tasks[i][1]: UI.star(app,pos,5,MINT)
	var action := _title(recommendation)
	if tomorrow: action = "去磨坊外找孩子们"
	elif c.ready(): action = "回磨坊，与莱因哈特交谈后选择入夜"
	elif next >= 0: action += "　·　" + str(tasks[next][0])
	UI.fade(app,Rect2(38,166,508,37),Color("97744265"),Color("9f814100"))
	UI.star(app,Vector2(59,184),9,GOLD)
	app._txt("下一步    "+action,81,191,18,GOLD,-1,false,true)
	app.draw_line(Vector2(60,229),Vector2(60,498),Color("e9d4ad66"),1,true)
	var y := 214
	for i in tasks.size():
		var step: Array = tasks[i]
		var complete: bool = step[1]
		var locked: bool = (i == 4 and not tasks[3][1]) or (i == 5 and not tasks[4][1])
		var tint := MINT if complete else (GOLD if i==next else DUST)
		var note: String = step[2]
		var marker := Vector2(60,y+17)
		app.draw_circle(marker,8,Color("0a1e26"))
		if complete:
			app.draw_arc(marker,7,0,TAU,24,MINT,1,true)
			app.draw_polyline(PackedVector2Array([marker+Vector2(-4,0),marker+Vector2(-1,3),marker+Vector2(5,-3)]),MINT,2,true)
		elif locked:
			app.draw_arc(marker+Vector2(0,-2),4,PI,TAU,12,tint,1.5,true)
			app.draw_rect(Rect2(marker-Vector2(5,1),Vector2(10,7)),tint)
		elif i==next: UI.star(app,marker,10,GOLD)
		else:
			app.draw_arc(marker,5,0,TAU,20,tint,1.3,true)
		app._txt(step[0],84,y+24,19,tint if complete or i == next else IVORY,-1,false,true)
		app._txt(note,197,y+23,15,MINT if complete else IVORY)
		if step.size()>3 and step[3]!="": app._txt(step[3],197,y+45,14,DUST)
		y += 63 if i < 2 else 47
	UI.fade(app,Rect2(45,534,537,1),THREAD,Color(THREAD,0))
	app._txt("可选调查",48,568,20,GOLD,-1,false,true)
	app._txt("不影响首夜入夜条件",159,567,14,DUST)
	var port := "已考证" if v.get("port_entrance",false) else ("调查中" if v.get("port",false) else "找老亨利")
	var wolves := "已处理" if v.get("wolves",false) else ("追踪中" if v.get("trail",0) else "找罗恩")
	var ghost := "已处理" if v.get("ghost",false) else ("可调查" if tomorrow else "次日开放")
	app._txt("古港　" + port,49,602,16,IVORY)
	app._txt("狼群　" + wolves,241,602,16,IVORY)
	app._txt("磨坊幽灵　" + ghost,406,602,16,IVORY)
	var known := PackedStringArray()
	if v.GREY_KNOWS: known.append("格雷")
	if v.MARTHA_KNOWS: known.append("玛莎")
	if v.CHILDREN_KNOW: known.append("孩子们")
	app._txt("知情者　" + ("、".join(known) if not known.is_empty() else "暂无"),49,641,15,DUST)
	app._txt("历史发现　%d" % v.HISTORY_DISCOVERY,304,641,15,DUST)
	app._txt("冒险约定　" + ("已约定" if v.ADVENTURE_PROMISE else "未约定"),454,641,15,DUST)


static func _destinations(c, current: int, tracked: String, recommendation: String) -> void:
	var app = c.app
	app._txt("目的地",920,112,24,IVORY,-1,false,true)
	app._txt("追踪   "+_title(tracked),1034,110,16,MINT,205,true)
	UI.fade(app,Rect2(897,127,340,1),Color(THREAD,0),THREAD)
	for i in PLACES.size():
		var id: String = PLACES[i][0]
		var unlocked := _open(c.v,id)
		var rect := Rect2(889,134+35*i,357,33)
		var y := rect.get_center().y+6
		if i == current or (unlocked and rect.has_point(app.get_local_mouse_position())):
			UI.fade(app,rect,Color("c8a35c00"),Color("d4b57159") if i==current else Color("d4b57120"))
			for h in [rect.position.y,rect.end.y]:
				UI.fade(app,Rect2(889,h,357,1),Color(GOLD,0),Color(GOLD,.76))
			if i==current: UI.star(app,Vector2(900,y-6),7,GOLD)
		app._txt(_key(i),917,y,15,GOLD if unlocked else DUST,22,true)
		app._txt(PLACES[i][1],958,y,18,IVORY if unlocked else DUST,-1,false,true)
		if not unlocked:
			app._txt("次日开放",1153,y,15,DUST)
			continue
		if id == recommendation: app._txt("推荐",1108,y,14,GOLD)
		if id == tracked: app._txt("追踪中",1171,y,14,MINT)
		app.clicked["to_"+id] = rect
	UI.fade(app,Rect2(893,601,344,1),Color(THREAD,0),THREAD)
	app._txt(PLACES[current][2],876,637,16,IVORY,381,true)


# X/Z project into the same paper space for roads, actors and the route.
# Only the stretch east of the village uses a compressed horizontal scale.
static func _point(p: Vector2) -> Vector2:
	var x := 54.0 + (minf(p.x,30.0)+24.0)*12.8 + maxf(p.x-30.0,0.0)*2.0
	return Vector2(x,178+p.y*8.0)


static func _roads(app) -> void:
	if not _chart and ResourceLoader.exists("res://art/village/chart.jpg"):
		_chart = load("res://art/village/chart.jpg")
	if _chart: UI.fit(app,_chart,CHART)
	else: app.draw_rect(CHART,Color("ece1c8"))
	app.draw_rect(CHART.grow(-5),Color("ac895f90"),false,1,true)
	# Keep the street junctions open across all three strokes.
	for style in [[Color("977c59"),12.0],[Color("e4c998"),9.0],[Color("fff3d2"),5.0]]:
		for z in [0,20,38]:
			app.draw_line(_point(Vector2(-24,z)),_point(Vector2(103 if z==0 else 30,z)),style[0],style[1],true)
		for x in [-20,4,26]:
			app.draw_line(_point(Vector2(x,0)),_point(Vector2(x,38)),style[0],style[1],true)
	for x in [-20,4,26]:
		for z in [0,20,38]:
			app.draw_circle(_point(Vector2(x,z)),5,Color("fff3d2"))
	# Distance break on the eastbound road. Preserve the junction and markers.
	for x in [779,785]:
		app.draw_line(Vector2(x-3,189),Vector2(x+3,167),Color("725031"),2,true)
	var compass := Vector2(828,469)
	for r in [30,35]:
		app.draw_arc(compass,r,0,TAU,72,Color("967449af"),1,true)
	for i in 16:
		var d := Vector2.from_angle(PI*i/8.0)
		app.draw_line(compass+d*28,compass+d*(40 if i%2==0 else 33),Color("967449"),1,true)
	UI.star(app,compass,44,Color("886840"))
	UI.star(app,compass,29,Color("faf0d8"))
	app.draw_circle(compass,4,Color("886840"))


static func _signs_on_map(app, stops: Dictionary) -> void:
	# Reuse the signs visible on the matching facades in the field.
	for id: String in ["mill","shop","inn"]:
		if not _signs.has(id):
			var path := "res://art/village/%s_sign.png" % id
			_signs[id] = load(path) if ResourceLoader.exists(path) else null
		if _signs[id]:
			var p := _point(stops[id])
			p += Vector2(7 if id == "inn" else -20,29)
			UI.fit(app,_signs[id],Rect2(p,Vector2(40,43)))


# Candidate centres lie between streets. Shared entrances (inn and traveler)
# use different labels and the same pin. Labels never cover the central lanes.
static func _labels(stops: Dictionary) -> Dictionary:
	var candidates: Array[Vector2] = []
	for y in [116,236,278,395,437,548]:
		var columns := [106,229,352,475,598,721,844] if y in [116,548] else [180,307,492,613,812]
		for x in columns:
			candidates.append(Vector2(x,y))
	var labels := {}
	for place in PLACES:
		var id: String = place[0]
		var p := _point(stops[id])
		var best := 0
		for i in range(1,candidates.size()):
			if p.distance_squared_to(candidates[i]) < p.distance_squared_to(candidates[best]):
				best = i
		labels[id] = candidates.pop_at(best)
	return labels


static func _route(app, points: PackedVector2Array, preview: bool) -> void:
	for i in range(1,points.size()):
		var a := _point(points[i-1])
		var b := _point(points[i])
		var length := a.distance_to(b)
		if length < 1: continue
		var ink := Color("915930") if preview else Color("3a458b")
		app.draw_line(a,b,Color("fffbf3"),8,true)
		if preview: app.draw_dashed_line(a,b,ink,4,8)
		else: app.draw_line(a,b,ink,5,true)
		var direction := (b-a)/length
		var side := direction.orthogonal()*5
		for j in range(28,int(length)-12,64):
			var p := a+direction*j
			app.draw_colored_polygon(PackedVector2Array([p+direction*8,p-direction*4+side,p-direction*4-side]),ink)


static func _map(c, current: int, tracked: String, recommendation: String) -> void:
	var app = c.app
	var stops: Dictionary = c.STOPS
	var labels := _labels(stops)
	var player: Vector2 = _point(app.field.outdoor_point())
	var goal := tracked if not tracked.is_empty() else recommendation
	_roads(app)
	_signs_on_map(app,stops)
	for place in PLACES:
		var id: String = place[0]
		app.draw_line(_point(stops[id]),labels[id],Color("6b5739ce"),1.5,true)
	if stops.has(goal):
		_route(app,c.outdoor_route(goal),tracked.is_empty())
	var mouse: Vector2 = app.get_local_mouse_position()
	for i in PLACES.size():
		var id: String = PLACES[i][0]
		var unlocked := _open(c.v,id)
		var center: Vector2 = labels[id]
		var pin := _point(stops[id])
		var rect := Rect2(center-Vector2(54,17),Vector2(108,34))
		var color := MINT if id == tracked else (GOLD if id == recommendation else IVORY)
		var selected := i == current or (unlocked and rect.has_point(mouse))
		if selected:
			UI.button(app,rect,true)
		else:
			UI.panel(app,rect,Color("10132aef") if unlocked else Color("484252cd"),color,false)
		app._txt(_key(i),rect.position.x+5,center.y+6,15,color,18,true)
		app._txt(PLACES[i][1] if unlocked else "次日开放",rect.position.x+23,center.y+6,16,color,80,true,true)
		if unlocked: app.clicked["to_"+id] = rect
		app.draw_circle(pin,8,INK)
		UI.star(app,pin,6,color)
	if stops.has(goal):
		var target := _point(stops[goal])
		app.draw_arc(target,14,0,TAU,32,Color("443678"),2.5,true)
		UI.star(app,labels[goal]+Vector2(46,-15),6,GOLD)
	app.draw_circle(player,10,INK)
	app.draw_circle(player,7,Color("50ddf5"))
	app.draw_circle(player,3,IVORY)
	app.draw_arc(player,16+sin(app.clock*3),0,TAU,40,Color("266981"),2,true)
	UI.fade(app,Rect2(938,68,342,600),Color("11142a29"),Color("08071a3a"))
	app._txt("当前位置",962,116,17,DUST)
	app._txt(app.field.location_name(),962,151,23,IVORY,283,false,true)
	app._txt("室内按门口标记" if not app.field.room.is_empty() else "东部路段已缩短显示",962,182,15,DUST)
	UI.rule(app,962,202,270,THREAD)
	app._txt("正在追踪",962,241,17,DUST)
	app._txt(_title(tracked),962,276,23,MINT,-1,false,true)
	app._txt("推荐目标",962,324,17,DUST)
	app._txt(_title(recommendation),962,360,22,GOLD,-1,false,true)
	UI.rule(app,962,383,270,THREAD)
	app._txt("地图标记",962,423,19,IVORY,-1,false,true)
	app.draw_circle(Vector2(976,455),6,Color("50ddf5"))
	app._txt("当前位置",1000,461,16,DUST)
	app._diamond(Vector2(976,493),6,IVORY)
	app._txt("门口或交谈地点",1000,499,16,DUST)
	if tracked.is_empty():
		app.draw_dashed_line(Vector2(964,531),Vector2(988,531),GOLD,4,5)
	else:
		app.draw_line(Vector2(964,531),Vector2(988,531),BLUE,4)
	app._txt("棕色虚线为建议路线" if tracked.is_empty() else "蓝紫实线为追踪路线",1000,537,16,DUST)
	app._txt("按 F 进出房屋，靠近人物交谈。",962,612,16,GOLD)
	var place: Array = PLACES[current]
	app._txt(place[1],42,636,23,IVORY,-1,false,true)
	app._txt(place[2],182,635,17,DUST)
	app._txt("室内" if place[0] in INDOORS else "室外",808,635,17,GOLD,105,true)
