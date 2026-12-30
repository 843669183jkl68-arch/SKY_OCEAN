extends RefCounted
## IDs follow Field's actor keys. A room, object or journal destination is
## never enough to establish that the party has met one of its residents.
const UI := preload("res://ui/nautical.gd")
const Actors := preload("res://actors.gd")
const Field := preload("res://field.gd")
const GOLD := Color("ffda93")
const PAPER := Color("fff4df")
const DUST := Color("cbbfd3")
const MINT := Color("96e5d6")
const ROSE := Color("ffac90")
const GROUPS := ["全部","村民","旅人","异兽与守卫"]
const CLOSE := Rect2(1102,14,128,42)
const BACK := Rect2(210,592,110,41)
const NEXT := Rect2(476,592,110,41)
const COLS := 3
const PAGE := 9

# Level, public identity, specialty, place, group. Store no unrevealed
# allegiances here. The patient's check value does not go on the screen.
const PROFILES := {
	"gray": [4,"铁匠格雷","锻剑与修锁","北街 · 铁匠铺",1],
	"farmer": [2,"农夫亚当","麦田耕作与酿酒","南街 · 农舍",1],
	"wife": [2,"农夫的妻子","照料农庄","南街 · 农舍",1],
	"shepherd": [1,"牧羊人","放牧","南街 · 田边",1],
	"henry": [3,"村长老亨利","旧港掌故与古航图","村井东侧",1],
	"mar": [3,"药师玛莎","草药与伤口处理","北街 · 药房",1],
	"inn": [2,"酒馆老板娘贝莎","料理与待客","井边 · 酒馆",1],
	"hunter": [3,"猎人罗恩","追踪与陷阱","东村口",1],
	"child1": [1,"村中孩童托比","木剑练习","村西 · 磨坊外",1],
	"child2": [1,"村中孩童艾米","弹弓","村西 · 磨坊外",1],
	"peter": [1,"村中孩童彼得","举盾掩护","村西 · 磨坊外",1],
	"merchant": [2,"旅行商人","行商与货物估价","井西 · 杂货店",2],
	"traveler": [3,"外乡冒险者","冒险者公会见闻","井边 · 酒馆",2],
	"mill": [8,"伤员莱因哈特","长剑剑术","村西 · 磨坊",2],
	"slime": [1,"史莱姆","弹跳冲撞","风铃草原",3],
	"wolf": [3,"躁动的魔狼","裂地猛扑","旧灯塔",3],
	"wolves": [2,"狂暴魔狼","撕咬与重咬","林中狼穴",3],
	"guardian": [0,"古代港口守卫","长戟横扫","旧灯塔 · 石阶",3],
	"isabelle": [0,"伊莎贝尔·冯·罗森","骑兵指挥","白帆村 · 东村口",2],
	"victor": [0,"骑士维克多","记录与查证","白帆村",2],
	"edgar": [0,"侍从埃德加","照料战马","白帆村",2],
	"boar": [0,"受惊的野猪","乱撞","森林边缘 · 旧石墙",3],
	"tusk": [0,"晶化獠牙兽","冲锋与獠牙横挑","森林边缘 · 旧石墙",3],
}
const OATH := ["isabelle","victor","edgar","boar","tusk"]
const ALIASES := {"ron":"hunter","martha":"mar","betha":"inn","knight":"mill","guard":"guardian","wolf_pack":"wolves"}

var _group := 0
var _cursor := 0
var _items: Array[String] = []
var _textures := {}


static func _key(id: String) -> String:
	return ALIASES.get(id,id)


static func level(id: String) -> int:
	var key := _key(id)
	return PROFILES[key][0] if PROFILES.has(key) else 0


static func title(id: String) -> String:
	var key := _key(id)
	return PROFILES[key][1] if PROFILES.has(key) else ""


static func specialty(id: String) -> String:
	var key := _key(id)
	return PROFILES[key][2] if PROFILES.has(key) else ""


static func _rank(id: String) -> String:
	return "？？？" if level(id)<=0 or _key(id)=="mill" else "Lv.%d" % level(id)


static func label(id: String) -> String:
	return _rank(id)+"　"+title(id) if PROFILES.has(_key(id)) else ""


static func meet(app, id: String) -> void:
	var key := _key(id)
	if not PROFILES.has(key): return
	if not app.party.has("people"): app.party.people = {}
	app.party.people[key] = true


static func subject(app, near: String, site: String) -> String:
	var f = app.field
	if not f or f.tower_lock: return ""
	var id := site if not site.is_empty() else near
	if id=="stable" and f.room=="":
		var visitor: Node3D = f.get_node_or_null("Stable/埃德加")
		return "edgar" if is_instance_valid(visitor) and visitor.is_visible_in_tree() else ""
	if id == "kids":
		if f.room != "": return ""
		var best := 2.31
		id = ""
		for child: String in ["child1","child2","peter"]:
			var d: float = f._position().distance_to(Field.SITES[child])
			if d < best:
				best = d
				id = child
	# 'mill' and 'inn' are shared between a door on the street and its
	# inhabitant indoors. The chapter's site has priority over idle talk.
	if f.room == "" and Field.DOORS.has(id): return ""
	if id == "slime": return id if f._slimes.is_visible_in_tree() else ""
	if id == "wolf": return id if f._wolf.is_visible_in_tree() else ""
	if not PROFILES.has(id): return ""
	var npc: Node3D = f._villagers.get(id)
	if not is_instance_valid(npc) or not npc.is_visible_in_tree(): return ""
	if f.room != "" and Field.RESIDENTS.get(id,"") != f.room: return ""
	return id


static func observe(app, near: String, site: String) -> void:
	# Only F commits the record. Opening a map, walking past or drawing a
	# badge must not mutate the party snapshot used by route and retry code.
	var id := subject(app,near,site)
	if id.is_empty(): return
	if site == "kids":
		for child: String in ["child1","child2","peter"]: meet(app,child)
	else:
		meet(app,id)


static func paint(app, near: String, site: String) -> bool:
	if not app.field or app.field.scenery_only: return false
	var id := subject(app,near,site)
	if id.is_empty(): return false
	var hue := ROSE if PROFILES[id][4]==3 else GOLD
	var detail := specialty(id)
	var verb := "交谈"
	if id == "mill": verb = "照护"
	elif id in ["wolf","slime"]: verb = "接近"
	var name_width: float = ceilf(app.font.get_string_size(title(id),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
	var skill_width: float = ceilf(app.font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	var width := name_width+skill_width+224.
	var panel := Rect2(roundf(640.-width*.5),571,width,48)
	app.clicked["interact"] = panel
	UI.panel(app,panel,Color("100f22ee"),Color(hue,.95 if panel.has_point(app.get_local_mouse_position()) else .64),false)
	var x := panel.position.x
	app._keycap(Vector2(x+30,595),"F",true)
	app._txt(verb,x+57,602,18,PAPER)
	app.draw_line(Vector2(x+108,585),Vector2(x+108,605),Color(hue,.52))
	app._txt(_rank(id),x+116,601,17,hue,56,true)
	app._txt(title(id),x+178,602,18,PAPER,name_width+2)
	UI.star(app,Vector2(x+191+name_width,595),4,hue)
	app._txt(detail,x+205+name_width,601,16,MINT,skill_width+2)
	return true

func open(app) -> void:
	_filter(app,0)


func _filter(app, group: int) -> void:
	_group = group
	_cursor = 0
	_items.clear()
	var known: Dictionary = app.party.get("people",{})
	for id: String in known:
		if not PROFILES.has(id) or not known[id]: continue
		if group==0 or PROFILES[id][4]==group: _items.push_front(id)


func _tab(i: int) -> Rect2:
	return Rect2(62+170*i,99,159,42)


func _slot(i: int) -> Rect2:
	return Rect2(62+(i%COLS)*227,158+floori(i/float(COLS))*141,216,130)


func _page() -> int:
	return floori(_cursor/float(PAGE))


func _pages() -> int:
	return maxi(1,ceili(_items.size()/float(PAGE)))


func _change_page(step: int) -> void:
	if _pages()==1: return
	_cursor = mini(posmod(_page()+step,_pages())*PAGE+_cursor%PAGE,_items.size()-1)


func input_event(app, event: InputEvent) -> void:
	var previous := Vector2i(_group,_cursor)
	if event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.keycode
		if k in [KEY_ESCAPE,KEY_P]:
			app._change("walk")
			return
		if k>=KEY_1 and k<=KEY_4:
			_filter(app,k-KEY_1)
		elif k in [KEY_TAB,KEY_PAGEDOWN,KEY_PAGEUP]:
			_change_page(-1 if k==KEY_PAGEUP or event.shift_pressed else 1)
		elif not _items.is_empty():
			var step := 0
			if k in [KEY_LEFT,KEY_A]: step = -1
			elif k in [KEY_RIGHT,KEY_D]: step = 1
			elif k in [KEY_UP,KEY_W]: step = -COLS
			elif k in [KEY_DOWN,KEY_S]: step = COLS
			_cursor = posmod(_cursor+step,_items.size())
	elif event is InputEventMouseButton and event.pressed:
		var p: Vector2 = event.position
		if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index==MOUSE_BUTTON_LEFT and CLOSE.has_point(p)):
			app._change("walk")
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_change_page(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			for i in GROUPS.size():
				if _tab(i).has_point(p): _filter(app,i)
			if BACK.has_point(p): _change_page(-1)
			if NEXT.has_point(p): _change_page(1)
			var first := _page()*PAGE
			for i in mini(PAGE,_items.size()-first):
				if _slot(i).has_point(p): _cursor = first+i
	if previous != Vector2i(_group,_cursor):
		app.audio.play_fx("select")
		app.queue_redraw()


static func oath_texture(id: String) -> Texture2D:
	if id not in OATH: return null
	var path := "res://art/oath/"+id+".png"
	if ResourceLoader.exists(path): return load(path)
	# The worktree may contain new art before the PM's next full import.
	if FileAccess.file_exists(path):
		var pixels := Image.load_from_file(path)
		if pixels and not pixels.is_empty(): return ImageTexture.create_from_image(pixels)
	return null


static func insignia(beast := false) -> Texture2D:
	# The silver bird and sword appear on the company standard in 1165.
	# A separate tusk design keeps missing wildlife art out of the company.
	var mark := """<path fill="#c4dae9" d="M58 58L25 32 9 27 25 48 13 44 34 65 23 62 48 85 52 69 60 79 72 79 80 69 84 85 109 62 98 65 119 44 107 48 123 27 107 32 74 58 73 49 82 46 72 41 64 39 59 44Z"/>
	<path fill="#ffdf99" d="M63 68H69V82H83V87H69V104L66 113 63 104V87H49V82H63Z"/>"""
	if beast:
		mark = """<path fill="#fff0cc" d="M26 43Q28 74 55 79L52 94Q20 84 26 43M106 43Q104 74 77 79L80 94Q112 84 106 43"/><path fill="#91cad9" d="M66 30L80 49 66 74 52 49Z"/>"""
	var image := Image.new()
	image.load_svg_from_string("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 132 144" width="396" height="432">
	<path fill="#1a3154" stroke="#deb976" stroke-width="3" d="M5 20L66 5 127 20 121 87Q114 109 66 138Q18 109 11 87Z"/>
	<path fill="#233e6b" d="M66 10L120 24 115 85Q110 104 66 131Z"/>"""+mark+"</svg>")
	return ImageTexture.create_from_image(image)


func _portrait(id: String) -> Texture2D:
	if not _textures.has(id):
		var pic: Texture2D
		if id in OATH:
			pic = oath_texture(id)
			if not pic:
				pic = insignia(id in ["boar","tusk"])
			elif id=="edgar":
				# Use the same bust at the stable and in the forest. His seated
				# battle pose would disclose the later injury during the search.
				var bust := AtlasTexture.new()
				bust.atlas = pic
				bust.region = Rect2(12,0,42,37)
				pic = bust
		elif Field.NEW_CAST.has(id):
			pic = load("res://art/village/"+Field.NEW_CAST[id]+".png")
		elif id=="guardian":
			pic = load("res://art/storm/guardian.jpg")
		else:
			pic = Actors.texture_for("wolf" if id=="wolves" else id)
		# Enlarge small pixel sprites once at integer scale for the portrait.
		# Changing the host Control's filter would also affect every font/CG.
		if pic.get_height()<230:
			var pixels := pic.get_image()
			if pixels and (not pixels.is_compressed() or pixels.decompress()==OK):
				var scale := ceili(350./pixels.get_height())
				pixels.resize(pixels.get_width()*scale,pixels.get_height()*scale,Image.INTERPOLATE_NEAREST)
				pic = ImageTexture.create_from_image(pixels)
		_textures[id] = pic
	return _textures[id]


func _illustrate(app, id: String, r: Rect2) -> void:
	var pic := _portrait(id)
	var size := pic.get_size()
	var ratio := minf(r.size.x/size.x,r.size.y/size.y)
	var scaled := size*ratio
	app.draw_texture_rect(pic,Rect2((r.get_center()-scaled*.5).round(),scaled.round()),false)


func _button(app, rect: Rect2, words: String, active := false) -> void:
	var lit := active or rect.has_point(app.get_local_mouse_position())
	UI.button(app,rect,lit)
	app._txt(words,rect.position.x,rect.get_center().y+6,17,GOLD if active else PAPER,rect.size.x,true)


func _card(app, id: String, index: int) -> void:
	var r := _slot(index%PAGE)
	var selected := index==_cursor
	var hover := r.has_point(app.get_local_mouse_position())
	var tint := ROSE if PROFILES[id][4]==3 else GOLD
	UI.panel(app,r,Color("352b43eb") if selected else Color("1c1c33ea"),tint if selected else Color(tint,.56 if hover else .22),false)
	var p := r.position
	if selected:
		UI.fade(app,Rect2(p,Vector2(104,130)),Color("cb9f6b2e"),Color("38294700"))
		UI.star(app,p+Vector2(197,16),6,GOLD)
	_illustrate(app,id,Rect2(p+Vector2(7,11),Vector2(76,108)))
	app._txt(_rank(id),p.x+89,p.y+44,17,tint)
	app._txt("伊莎贝尔" if id=="isabelle" else title(id),p.x+89,p.y+73,17,PAPER,124)
	app._txt(GROUPS[PROFILES[id][4]],p.x+89,p.y+101,15,DUST)


func _details(app, id: String) -> void:
	var tint := ROSE if PROFILES[id][4]==3 else GOLD
	var center := Vector2(1001,271)
	for i in 8:
		app.draw_circle(center,133.-i*12.,Color(tint,.015))
	for i in 3:
		var radius := 117.+7.*i
		app.draw_arc(center,radius,0.,TAU,96,Color(tint,.14+.08*i),1.,true)
	for i in 24:
		var v := Vector2.from_angle(i*TAU/24.)
		app.draw_line(center+v*124.,center+v*(138. if i%3==0 else 130.),Color(tint,.58),1.,true)
	_illustrate(app,id,Rect2(827,151,348,237))
	UI.rule(app,835,420,332,Color(tint,.68))
	app._txt(title(id),786,466,30,PAPER,430,true,true)
	app._txt(_rank(id)+"     ·     "+GROUPS[PROFILES[id][4]],786,499,19,tint,430,true)
	if id=="isabelle":
		app._txt("帝国苍鹫骑士团　·　第三分队队长",786,526,17,GOLD,430,true)
	for i in 2:
		var y := 553.+i*50.
		UI.star(app,Vector2(832,y-6),5,tint)
		app._txt(["擅长","所在"][i],847,y,17,DUST)
		app._txt(PROFILES[id][i+2],915,y,19,MINT if i==0 else PAPER,270)


func paint_book(app) -> void:
	UI.backdrop(app)
	UI.heading(app,"人物册")
	app._txt("本次旅途已收录　%d" % app.party.get("people",{}).size(),250,43,17,DUST)
	_button(app,CLOSE,"Esc   返回")
	UI.panel(app,Rect2(41,82,712,569),Color("111127d9"),Color("e5ce9144"),false)
	UI.panel(app,Rect2(771,82,461,569),Color("17152ce8"),Color("e5ce9177"),true)
	for i in GROUPS.size():
		_button(app,_tab(i),"%d   %s" % [i+1,GROUPS[i]],i==_group)
	if _items.is_empty():
		UI.crest(app,Vector2(1001,333),153)
		UI.rule(app,880,446,242)
		app._txt("尚未收录",771,493,22,DUST,461,true,true)
		app._txt("旅途刚刚开始" if _group==0 else "这页还没有记录",41,343,27,PAPER,712,true,true)
		app._txt("靠近人物按 F 交谈，或在旅途中遭遇对手。",41,393,18,DUST,712,true)
	else:
		var first := _page()*PAGE
		for i in range(first,mini(first+PAGE,_items.size())):
			_card(app,_items[i],i)
		if _pages()>1:
			_button(app,BACK,"上页")
			_button(app,NEXT,"下页")
		app._txt("%02d     /     %02d" % [_page()+1,_pages()],41,619,18,GOLD,712,true)
		_details(app,_items[_cursor])
	app._txt("1–4  分类　　　 方向键或点击  选中　　　 Tab / 滚轮  翻页　　　 P / Esc  返回探索",0,701,16,DUST,1280,true)

