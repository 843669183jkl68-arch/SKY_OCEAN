extends RefCounted
const UI := preload("res://ui/nautical.gd")
const Rules := preload("res://talents.gd")
const Combat := preload("res://battle/oath.gd")
const Oath := preload("res://oath/director.gd")
const GOLD := Color("f4d198")
const PAPER := Color("f6f1e7")
const DIM := Color("c4c5d8")
const TEAL := Color("91e0cd")
const APPLY := Rect2(807,521,348,52)
const BACK := Rect2(1090,16,138,39)
const CANCEL := Rect2(545,521,206,52)
const SWITCH := Rect2(596,16,210,39)
const PREVIOUS := Rect2(691,575,122,43)
const NEXT := Rect2(1054,575,122,43)
const PAGE_SIZE := 6
const CHECKS := {"diplomacy":"交涉","survival":"乡野生存","law":"法律知识"}
const FEAT_EFFECTS := {
	"reflex":"交锋时反应更快，反击更有力。",
	"keen":"能辨认细微痕迹，突刺也更精准。",
	"diplomacy":"谈判时更善于把握分寸。",
	"survival":"善于追迹，也懂得利用周围的地形。",
	"magic":"更容易察觉周围以太的变化。"
}
var selected := 0
var confirm := false
var origin := "walk"
var feedback := ""
var showing_lesson := false
var page := 0


func open(app) -> void:
	origin = app.mode
	confirm = false
	feedback = ""
	selected = 0
	showing_lesson = false
	page = 0
	app._change("talents")


func _row(i: int) -> Rect2:
	return Rect2(63,169+i*84,349,72)


func _back(app) -> void:
	if confirm:
		confirm = false
	else:
		app._change(origin)


func _select(app, i: int) -> void:
	if selected == i or confirm: return
	feedback = ""
	selected = i
	app.audio.play_fx("select")


func _activate(app) -> void:
	var hero: Dictionary = app.party.heroes[0]
	var id: String = Rules.IDS[selected]
	if Rules.known(hero,id) or Rules.points(hero)==0: return
	if not confirm:
		confirm = true
	elif Rules.learn(hero,id):
		confirm = false
		feedback = "掌握了「%s」，后续检定自动生效。" % Rules.NAMES[selected]
		app.audio.play_fx("bell")


func _unlocked(app) -> bool:
	return app.chapter != null and app.chapter.oath != null and Combat.ARTS.has(app.party.heroes[0].get("sword_art",""))


func _today(app) -> Array:
	return app.chapter.oath.v.get("checks_today",[]) if _unlocked(app) else []


func _pages(total: int) -> int:
	return maxi(1,ceili(total/float(PAGE_SIZE)))


func _page_rows(records: Array) -> Array:
	var rows := []
	var first := records.size()-1-page*PAGE_SIZE
	for i in range(first,maxi(-1,first-PAGE_SIZE),-1):
		rows.append(records[i])
	return rows


func _read_input(app,event: InputEvent) -> bool:
	if confirm or not _unlocked(app): return false
	var flip := false
	var step := 0
	if event is InputEventKey and event.pressed and not event.echo:
		flip = event.keycode==KEY_TAB
		if showing_lesson:
			match event.keycode:
				KEY_K, KEY_ESCAPE: _back(app)
				KEY_LEFT, KEY_UP, KEY_PAGEUP: step = -1
				KEY_RIGHT, KEY_DOWN, KEY_PAGEDOWN: step = 1
	elif event is InputEventMouseButton and event.pressed:
		var left: bool = event.button_index==MOUSE_BUTTON_LEFT
		flip = left and SWITCH.has_point(event.position)
		if showing_lesson:
			if event.button_index==MOUSE_BUTTON_RIGHT or (left and BACK.has_point(event.position)): _back(app)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN or (left and NEXT.has_point(event.position)): step = 1
			elif event.button_index==MOUSE_BUTTON_WHEEL_UP or (left and PREVIOUS.has_point(event.position)): step = -1
	if flip:
		showing_lesson = not showing_lesson
		page = 0
		app.audio.play_fx("click")
		return true
	if step!=0:
		var next := clampi(page+step,0,_pages(_today(app).size())-1)
		if next!=page: app.audio.play_fx("select")
		page = next
	return showing_lesson


func input_event(app,event: InputEvent) -> void:
	if _read_input(app,event): return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if key in [KEY_ESCAPE,KEY_K]: _back(app)
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F]: _activate(app)
		elif key in [KEY_DOWN,KEY_S,KEY_UP,KEY_W]:
			_select(app,posmod(selected+(1 if key in [KEY_DOWN,KEY_S] else -1),Rules.IDS.size()))
		elif key>=KEY_1 and key<KEY_1+Rules.IDS.size(): _select(app,key-KEY_1)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT: _back(app)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if BACK.has_point(event.position) or (confirm and CANCEL.has_point(event.position)): _back(app)
			elif APPLY.has_point(event.position): _activate(app)
			else:
				for i in Rules.IDS.size():
					if _row(i).has_point(event.position): _select(app,i)


func paint(app) -> void:
	var hero: Dictionary = app.party.heroes[0]
	var id: String = Rules.IDS[selected]
	var learned := Rules.known(hero,id)
	var points := Rules.points(hero)
	var mouse: Vector2 = app.get_local_mouse_position()
	var unlocked := _unlocked(app)
	UI.backdrop(app)
	UI.heading(app,"剑术与检定" if showing_lesson else "冒险专长")
	app._txt("%s    ·    %s    Lv.%d" % [hero.name,hero.get("build_name","均衡"),hero.level],282,44,19,PAPER,302)
	app._txt("可用专长点    %d" % points,820,44,20,GOLD,225,true)
	UI.button(app,BACK,BACK.has_point(mouse))
	app._txt("Esc    返回",1090,42,17,PAPER,138,true)
	if unlocked and not confirm:
		UI.button(app,SWITCH,SWITCH.has_point(mouse))
		app._txt("Tab　冒险专长" if showing_lesson else "Tab　剑术与检定",596,42,17,GOLD,210,true)
		if showing_lesson:
			_lesson(app,hero,mouse)
			return
	app._txt("已掌握   %d / %d" % [hero.get("talents",[]).size(),Rules.IDS.size()],69,132,21,GOLD,-1,false,true)
	UI.rule(app,68,148,338)
	for i in Rules.IDS.size():
		var r := _row(i)
		var owns := Rules.known(hero,Rules.IDS[i])
		UI.button(app,r,i==selected)
		if owns: UI.star(app,r.position+Vector2(36,36),10,TEAL)
		else: app._txt("0%d" % (i+1),r.position.x+25,r.position.y+43,16,DIM)
		app._txt(Rules.NAMES[i],r.position.x+73,r.position.y+44,22,PAPER,-1,false,true)
		app._txt("已掌握" if owns else "未习得",r.position.x+252,r.position.y+42,16,TEAL if owns else DIM)
	UI.panel(app,Rect2(464,103,751,515),Color("0f1125d4"),Color("ecddb085"))
	UI.crest(app,Vector2(555,182),68)
	app._txt(Rules.NAMES[selected],612,178,30,GOLD,-1,false,true)
	app._txt(Rules.CATEGORIES[selected],613,209,17,DIM)
	UI.rule(app,520,242,642)
	app._txt(Rules.NOTES[selected],522,285,20,PAPER)
	var covered: bool = app.chapter.oath.has(id) and not learned if unlocked else id=="bluff" and Rules.known(hero,"ancient")
	var value := 3 if unlocked else Rules.BONUS
	var bonus := value if learned or covered else 0
	app._txt("基础检定值",522,342,17,DIM)
	app._txt("%d    =    等级 %d  +  专长 %d" % [hero.level+bonus,hero.level,bonus],522,381,23,GOLD)
	app._txt(("往日检定" if unlocked else "最近检定")+"    /    " + Rules.summary(hero,id),522,427,17,DIM)
	UI.rule(app,520,454,642)
	var hint := "掌握后，对应检定值增加 %d 点。" % value
	if covered: hint = "已有专长提供同等加值，相同加值不叠加。"
	if confirm:
		hint = "已有同等加值，仍花费 1 点学习？" if covered else "花费 1 点掌握「%s」？确认后本局不能重选。" % Rules.NAMES[selected]
	app._txt(feedback if feedback!="" else hint,522,494,17,TEAL if feedback!="" else PAPER)
	if confirm:
		UI.button(app,CANCEL,CANCEL.has_point(mouse))
		app._txt("Esc   取消",545,554,18,PAPER,206,true)
	var enabled := not learned and points>0
	var action := ("Enter    确认学习" if confirm else "Enter    学习专长    /    1 点") if enabled else ("已掌握" if learned else "升级后获得专长点")
	UI.button(app,APPLY,enabled)
	app._txt(action,807,555,19,GOLD if enabled else DIM,348,true,true)
	app._txt("↑ ↓  或  1–5  选择       Enter  预览与确认       Esc  返回",48,701,16,DIM)
	app._txt("每升一级获得 1 点专长",898,701,16,DIM,330,true)


func _lesson(app,hero: Dictionary,mouse: Vector2) -> void:
	var art: Dictionary = Combat.ARTS[hero.sword_art]
	var mastery := clampi(int(hero.get("mastery",0)),0,100)
	UI.panel(app,Rect2(53,103,541,536),Color("111529e8"),Color("e8cd957e"))
	UI.crest(app,Vector2(130,185),85)
	app._txt("导师授艺　·　单手剑",202,160,17,DIM)
	app._txt(art.name,201,203,32,GOLD,-1,false,true)
	var cost := Rect2(421,171,125,38)
	UI.panel(app,cost,Color("1b2d3bc9"),Color(TEAL,.6),false)
	app._txt("%d MP" % art.mp,421,197,18,TEAL,125,true)
	UI.rule(app,95,241,455)
	app._txt("战斗指令　7",94,285,19,GOLD)
	app._txt(art.tip,94,324,17,PAPER,465)
	app._txt("单手剑熟练度",94,385,18,PAPER)
	app._txt("%d / 100" % mastery,438,385,19,TEAL,109,true)
	var bar := Rect2(95,403,453,9)
	app.draw_rect(bar,Color("040916"))
	if mastery>0:
		bar.size.x *= mastery*.01
		UI.fade(app,bar,Color("306a81"),TEAL)
		UI.star(app,Vector2(bar.end.x,407),6.,TEAL)
	var feat: String = hero.get("feat","")
	if Oath.FEATS.has(feat):
		app._txt("初阶专长",94,473,17,DIM)
		app._txt(Oath.FEATS[feat],210,473,22,GOLD,-1,false,true)
		app._txt(FEAT_EFFECTS[feat],94,507,17,PAPER)
	if hero.get("sense",false):
		UI.rule(app,95,536,455)
		UI.star(app,Vector2(109,575),10,TEAL)
		app._txt("以太感知",135,581,20,TEAL)
		app._txt("初步感知",428,581,17,PAPER,120,true)
	_history(app,mouse)
	app._txt("Tab   冒险专长　　　方向键或滚轮   翻页　　　Esc   返回",53,701,16,DIM)


func _history(app,mouse: Vector2) -> void:
	var records := _today(app)
	var pages := _pages(records.size())
	UI.panel(app,Rect2(627,103,599,536),Color("0f1125df"),Color("ecddb085"))
	app._txt("今日检定",675,162,26,GOLD,-1,false,true)
	app._txt("共 %d 次　·　最近在前"%records.size(),980,160,17,DIM,194,true)
	UI.rule(app,674,186,505)
	if records.is_empty():
		UI.star(app,Vector2(926,330),14,GOLD)
		app._txt("今日尚无检定记录",628,397,23,DIM,597,true,true)
		return
	app._txt("幕次",680,223,16,DIM)
	app._txt("检定",786,223,16,DIM)
	app._txt("得分 / 难度",920,223,16,DIM,123,true)
	app._txt("结果",1076,223,16,DIM,96,true)
	var y := 262.
	for entry: Dictionary in _page_rows(records):
		var id: String = entry.id
		var skill: String = Rules.NAMES[Rules.IDS.find(id)] if id in Rules.IDS else CHECKS.get(id,"能力")
		var tint := TEAL if entry.success else Color("ffb3a1")
		app._txt("第 %d 幕"%entry.act,680,y,17,DIM)
		app._txt(skill,786,y,19,PAPER)
		app._txt("%d / %d"%[entry.score,entry.dc],920,y,19,GOLD,123,true)
		app._txt("通过" if entry.success else "未通过",1076,y,18,tint,96,true)
		app.draw_line(Vector2(675,y+16),Vector2(1178,y+16),Color(DIM,.15))
		y += 51.
	if pages>1:
		UI.button(app,PREVIOUS,page>0 and PREVIOUS.has_point(mouse))
		UI.button(app,NEXT,page<pages-1 and NEXT.has_point(mouse))
		app._txt("上一页",691,603,17,PAPER if page>0 else DIM,122,true)
		app._txt("下一页",1054,603,17,PAPER if page<pages-1 else DIM,122,true)
		app._txt("%d / %d"%[page+1,pages],825,603,17,DIM,215,true)
