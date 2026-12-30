extends Control

const Director := preload("res://chapter/director.gd")
var chapter: Director

const UI := preload("res://ui/nautical.gd")
const Dialogue := preload("res://ui/dialogue.gd")
const Mini := preload("res://ui/minimap.gd")
const Travel := preload("res://ui/travel.gd")
const Field := preload("res://field.gd")
const Battle := preload("res://battle.gd")
const Sound := preload("res://audio.gd")
const Actors := preload("res://actors.gd")
const People := preload("res://field/people.gd")
const INK := Color("0a2130f6")
const LINE := Color("b59c68")
const TEXT := Color("fff6df")
const GOLD := Color("ffdb91")
const AQUA := Color("92e6d6")
const SOFT := Color("b4cbd3")
const SCREEN := Rect2(0,0,1280,720)
const NAMES := {
	"mill":"进入村西磨坊","inn":"进入酒馆","shop":"进入杂货店","mar":"药师玛莎",
	"mill1":"查看磨盘与粮袋","mill2":"查看炉灶","mill3":"查看旧毯子",
	"inn1":"查看酒桶","inn2":"查看吧台","inn3":"查看餐桌",
	"shop1":"查看布匹","shop2":"购买补给","shop3":"查看行囊",
	"wife":"农夫的妻子","henry":"村长老亨利","tree":"查看树上的刻痕","wood":"翻阅冒险故事集","flowers":"看看村长家的驴","anchor":"查看古代船锚",
	"home":"进入山坡小屋","workshop":"进入铁匠工坊","apothecary":"进入药房","exit":"返回村庄",
	"home1":"在床边休息","home2":"阅读旅行笔记","home3":"打开木箱",
	"workshop1":"查看炉火","workshop2":"检查铁砧","workshop3":"查看武器架",
	"apothecary1":"翻阅草药图鉴","apothecary2":"使用研钵","apothecary3":"打开药柜",
	"gray":"铁匠格雷","farmer":"农夫","shepherd":"牧羊人","child1":"村中孩童","child2":"另一个孩童","merchant":"旅行商人","traveler":"外乡冒险者","gate":"在东村口交谈","herb":"采集月露草","ruin":"查看旧港遗迹","slime":"接近史莱姆","tower":"调查古灯塔","wolf":"走向塔门"}
const TALKS := {
	"farmer":[364,366,368],"wife":[364,366,368],"shepherd":[168],
	"child1":[375,377,379,380,382],"child2":[375,377,379,380,382],
	"merchant":[388,390,392,394],"traveler":[401,403,405,406,407],
	"henry":[421,423,425,426,428,430],"flowers":[356]
}
const READINGS := {
	"mill1":"磨盘　·　堆放着几袋谷物。","mill2":"炉灶　·　锅架下可以生火。","mill3":"旧狗窝　·　里面铺着毯子。",
	"inn1":"酒桶　·　木板由几道箍圈固定。","inn2":"酒馆吧台　·　向贝莎打听餐食。","inn3":"餐桌　·　桌上放着餐具。",
	"shop1":"布匹　·　按颜色分开摆放。","shop3":"行囊　·　装着旅行用品。",
	"wood":"《银翼冒险团远征记》里夹着几张手绘地图。有一张把帝都画在了白帆村隔壁，骑马半个钟头就能到。",
	"tree":"树干上留着歪歪扭扭的刻痕。最下面两道刻着你和莉娅的名字，是小时候比身高留下的。",
	"anchor":"一只大得惊人的铁锚，表面覆满了锈迹。怎样庞大的船才需要它？底部还依稀能辨出几枚失传的古代文字。",
	"home1":"阳光把被子晒得暖洋洋的。小憩片刻，队伍的生命与魔力都恢复了。",
	"home2":"旅行笔记夹着一张公会传单。登记费、车费、旅馆……每一笔开销旁边都画着铁矿石，合计得搬上两个月。",
	"home3":"木箱里只剩下一块蓝格子包布，面包已经带上了。",
	"workshop1":"炉火舔着铁坯。旁边排着一溜等着修补的农具，难怪格雷今天走不开。",
	"workshop2":"铁砧边缘有六道深浅不一的凿痕。每熬过一年练习，格雷就准你在这儿留下一道。",
	"workshop3":"剑架最底下一排挂着一柄小木剑，握柄已经磨得发亮。你一只手就能把它握住了。",
	"apothecary1":"月露草的叶片入夜便会凝结露水。剪下最底下两片叶子以上的部分，留下根，过些日子还会长出来。",
	"apothecary2":"研钵里还留着淡淡的草香。一株月露草能磨出一剂回复药水。",
	"apothecary3":"标着「出门带上」的那一格已经空了。"
}
const REPLIES := {
	-7:[["放心交给我吧。",479,481],["这算是冒险者的委托吗？",484,486],["只有史莱姆吗？",489,491]],
	-8:[["那就交给我保护你吧。",654],["你是不是早就打算跟着来了？",657]]
}
var growth := preload("res://growth.gd").new()
var people := People.new()
var creator := preload("res://ui/creator.gd").new()
var talent_book := preload("res://ui/talent_book.gd").new()
var inventory := preload("res://inventory.gd").new()
var naming := LineEdit.new()
var reading := ""
var wounded := false
var skipping := false
const QUEST := ["平凡的一天","老灯塔的麻烦"]
const GOAL := ["去村里的铁匠铺找格雷","与同伴前往白帆村东口","沿小路向东，调查旧港的石拱门","清理山丘小路上的三只史莱姆","前往村东山顶的白色灯塔","走向灯塔入口，查看异响"]
const SWORDS := ["未装备","老旧的铁剑","精制铁剑"]
const INTRO := [83,85,87,89,101,103,105,114,116,118,128,130,132,134,169,171,189,191,193,-1,-2,228,229,238,243,246,248,250,252,257,259,261,263,273,275,277,279,281,287,289,291,293,295,300,306]
const GRAY := [452,454,456,461,463,465,467,468,473,474,-7,495,496,498,500,506,514,516,518,519,536,541,543,545,547,553,554,559,561,563,565,-3,580,581]
const GATE := [614,619,621,623,625,627,632,634,640,642,644,646,648,649,-8,663]
const TUTORIAL := {
	0:["平凡的一天","WASD 移动，按住 Shift 奔跑，F 互动。西边是药房，向东去铁匠铺。","Tab 切换带队人　 M 地图　 B 背包　 C 养成　 F1 操作说明"],
	1:["装备教学   ·   格雷的心意","已自动装备精制铁剑，旧剑已放入背包。按 B 打开背包，选中武器并确认，就能换装或卸下。","练习目标　查看背包并操作一次武器栏。即使空手也能出村。"],
	2:["并肩作战   ·   莉娅","战斗中分别指挥两人，探索时按 Tab 切换带队人。路边的月露草可按 F 采集。","在背包用月露草配制药水，给受伤伙伴恢复生命。战斗中也可用药。"]
}
var audio := Sound.new()
var field: Field
var battle: Battle
var font: Font
var title_font: Font
var art := {}
var script_lines: Dictionary
var party: Dictionary
var checkpoint: Dictionary
var stage := 0
var weapon := 1
var harvested := false
var trained := false
var clock := 0.0
var age := 0.0
var mode := "title"
var lines: Array = []
var next_event := ""
var scene_art := ""
var line_id := 0
var encounter := 0
var cursor := 0
var note := ""
var flash := 0.0

var clicked := {}
var intro := false
var seen := {}

var auto_read := false
var _windowed_mode := Window.MODE_WINDOWED

func _fit_screen() -> void:
	if DisplayServer.get_name() == "headless": return
	var window := get_window()
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	if window.mode == Window.MODE_WINDOWED and (usable.size.x < window.size.x or usable.size.y < window.size.y + 36):
		var scale_factor := minf(1.5, minf((usable.size.x-16)/1280.0, (usable.size.y-48)/720.0))
		window.size = Vector2i(Vector2(1280,720)*scale_factor)
		window.position = usable.position + (usable.size-window.size)/2

func _fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func _toggle_display() -> void:
	if DisplayServer.get_name() == "headless": return
	if _fullscreen():
		get_window().mode = _windowed_mode
	else:
		_windowed_mode = get_window().mode
		get_window().mode = Window.MODE_FULLSCREEN
	queue_redraw()


var closing := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_fit_screen()
	var ui := SystemFont.new()
	ui.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	font = ui
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["STZhongsong","SimSun","Noto Serif CJK SC","Microsoft YaHei"])
	serif.font_weight = 700
	title_font = serif
	theme = Theme.new()
	theme.default_font = font
	for id in ["key","wake","forge","past","fall","dawn","tower","prairie","hero_card","lia_card","whales","firmament","tease","gift","heal","atlas","kids","henry","blacksmith"]:
		art[id] = load("res://art/" + id + ".jpg")
	art.blade = preload("res://art/blade.png")
	art.moondew = preload("res://art/moondew.png")
	script_lines = JSON.parse_string(FileAccess.get_file_as_string("res://script.json"))
	add_child(audio)
	naming.position = Vector2(437,307)
	naming.size = Vector2(406,62)
	naming.max_length = 6
	naming.alignment = HORIZONTAL_ALIGNMENT_CENTER
	naming.add_theme_font_size_override("font_size",26)
	naming.add_theme_color_override("font_color",TEXT)
	naming.add_theme_color_override("font_placeholder_color",SOFT)
	naming.add_theme_color_override("caret_color",GOLD)
	var name_style := StyleBoxFlat.new()
	name_style.bg_color = Color("061624")
	name_style.border_color = LINE
	name_style.border_width_bottom = 2
	naming.add_theme_stylebox_override("normal",name_style)
	naming.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	naming.placeholder_text = "输入名字，最多六字"
	naming.text_submitted.connect(_name_ok)
	naming.hide()
	add_child(naming)
	_reset()

func _name_ok(value:String) -> void:
	if mode=="create":
		naming.release_focus()
		creator.focus = 6
		return
	party.heroes[0].name = value.strip_edges().left(6) if not value.strip_edges().is_empty() else "主角"
	_change("title")

func open_talents() -> void:
	if mode=="growth" and growth.confirming: return
	if mode in ["walk","growth"]: talent_book.open(self)

func _exit_tree() -> void:
	if chapter: chapter.dispose()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		_quit_game()

func _quit_game() -> void:
	if closing: return
	closing = true
	var tree := get_tree()
	audio.shutdown()
	# Allow the audio mixer to release active WAV playbacks before teardown.
	if DisplayServer.get_name() != "headless":
		await tree.create_timer(0.12,true,false,true).timeout
	tree.quit()

func _reset() -> void:
	Actors.look = {}
	if chapter:
		chapter.dispose()
		chapter = null
	intro = false
	flash = 0
	auto_read = false
	party = {"heroes":[
		{"name":"主角","job":"见习剑士","hp":110,"max_hp":110,"mp":18,"max_mp":18,"atk":18,"def":6,"level":1,"xp":0},
		{"name":"莉娅","job":"见习药师","hp":86,"max_hp":86,"mp":26,"max_mp":26,"atk":14,"def":4,"level":1,"xp":0}
	],"potions":3,"grass":0,"gel":0,"coins":0,"shards":0,"bread":0,"ether":0}
	stage = 0
	weapon = 1
	harvested = false
	trained = false
	auto_read = false
	seen.clear()
	wounded = false
	if field:
		field.queue_free()
		field = null
	audio.switch_to("village")
	_change("title")

func _change(value: String) -> void:
	mode = value
	naming.visible = mode in ["name","create"]
	if mode=="people": people.open(self)
	if mode=="bag": inventory.open(self)
	if mode=="growth": growth.open(self)
	clicked.clear()
	cursor = 0
	if value in ["quest","map"] and chapter and chapter.free: chapter.focus_stop()
	age = 0
	note = ""
	if field:
		if field.scenery_only: field.scenery_only = false
		field.active = (mode == "walk")
		field.visible = mode not in ["battle","retreat","drill","title","ending","oath_end","lost"]
	queue_redraw()

func _start() -> void:
	intro = true
	audio.play_fx("whale")
	_talk(INTRO,"opening")

func _talk(ids: Array, after: String, image := "") -> void:
	lines = ids.duplicate()
	next_event = after
	scene_art = image
	_change("talk")
	_advance()

func _advance() -> void:
	age = 0
	if lines.is_empty():
		_end_talk()
		return
	line_id = lines.pop_front()
	if REPLIES.has(line_id):
		if skipping:
			_advance()
		else:
			_change("choice")
		return
	if intro:
		if line_id < 0: scene_art = "wake" if line_id==-2 else "key"
		elif line_id <= 105: scene_art = "past"
		elif line_id <= 118: scene_art = "fall"
		elif line_id <= 134: scene_art = "dawn"
		elif line_id == 169: scene_art = "whales"
		elif line_id <= 193: scene_art = "firmament" if line_id==171 else "kids"
		elif line_id in [238,243,246]: scene_art = "tease"
		else: scene_art = "wake"
	match line_id:
		134: audio.play_fx("bell")
		169: audio.play_fx("whale")
		831:
			scene_art = "heal"
			var h: Dictionary = party.heroes[0]
			h.hp = mini(h.hp+12,h.max_hp)
			audio.play_fx("heal")
		-1: audio.play_fx("whale")
		-3:
			_equip(2)
			audio.play_fx("guard")
		-4:
			audio.play_fx("tower")
			field.set_stage(5)
			scene_art = ""
		-5:
			field.reveal_wolf()
			audio.play_fx("wolf")
	queue_redraw()

func _end_talk() -> void:
	intro = false
	scene_art = ""
	match next_event:
		"opening":
			if not field:
				field = Field.new()
				add_child(field)
			_progress(0)
		"gift": _progress(1)
		"join": _progress(2)
		"arch": _progress(3)
		"first": _battle(1)
		"tower": _progress(5)
		"elite": _battle(2)
		_: _change("walk")

func _progress(step: int) -> void:
	stage = step
	field.set_stage(step)
	_change("guide" if TUTORIAL.has(step) else "walk")

func _investigate(id: String) -> void:
	reading = READINGS[id]
	var first := not field.inspected.has(id)
	match id:
		"home1":
			for h in party.heroes:
				h.hp = h.max_hp
				h.mp = h.max_mp
			audio.play_fx("heal")
		"home3":
			if first:
				party.bread += 2
				reading = "掀开箱盖，蓝格子包布里裹着两个麦香扑鼻的面包。    获得面包 ×2"
		"apothecary3":
			if first:
				party.ether += 1
				reading = "药瓶上系着莉娅的字条。「万一施法太累，记得分我一口。」    获得魔力药水 ×1"
		"apothecary2":
			if party.grass > 0:
				party.grass -= 1
				party.potions += 1
				reading = "把月露草研碎，滤掉草渣。莉娅往瓶里滴了一点蜂蜜。    月露草 −1　回复药水 +1"
				audio.play_fx("magic")
	field.inspected[id] = true
	if first: audio.play_fx("bell")
	_talk([-9],"walk")

func _buy(index: int) -> void:
	if index == 3: return
	var price: int = [2,4,5][index]
	if party.coins < price:
		chapter.say("杂货店","铜币不足。")
		return
	party.coins -= price
	var item: String = ["bread","potions","ether"][index]
	party[item] += 1
	audio.play_fx("bell")
	chapter.say("杂货店","获得%s ×1　·　剩余 %d 铜币" % [["面包","回复药水","魔力药水"][index],party.coins])


func _ambient_allowed(id: String) -> bool:
	# The search has its own villagers. Old chapter events must stay closed,
	# including the mill doorway, whose resident shares its interaction ID.
	if not chapter or not chapter.oath: return true
	return id in ["exit","shop2"] or READINGS.has(id) or (field.room.is_empty() and Field.DOORS.has(id))


func _interact() -> void:
	People.observe(self,field.nearby(),chapter.nearby() if chapter else "")
	if chapter and chapter.interact(): return
	if chapter and not chapter.free: return
	var id := field.nearby()
	if id.is_empty() or not _ambient_allowed(id):
		return
	if id in ["mar","inn"] and field.room != "":
		_notice("风车街药房　·　玛莎" if id == "mar" else "井边酒馆　·　贝莎")
		return
	if id == "shop2":
		if not chapter:
			_notice("杂货店　·　暂未营业")
			return
		chapter.ask("杂货店　·　持有 %d 铜币" % party.coins,["面包　2 铜币","回复药水　4 铜币","魔力药水　5 铜币","离开"],_buy)
		chapter.advance()
		return
	if id=="exit" or Field.DOORS.has(id):
		field.use_door(id)
		if id == "shop": _notice("井西　·　杂货店")
		audio.play_fx("guard")
		return
	if READINGS.has(id):
		_investigate(id)
		return
	if TALKS.has(id):
		field.inspected[id] = true
		seen[id] = true
		_talk(TALKS[id],"walk")
		return
	match id:
		"gray":
			if stage == 0:
				audio.play_fx("hammer")
				_talk(GRAY,"gift")
			else: _talk([5810],"walk")
		"gate":
			if stage == 0: _notice("格雷还在铁匠铺等你。")
			else: _talk(GATE,"join")
		"herb":
			harvested = true
			field.harvest()
			party.grass += 2
			audio.play_fx("heal")
			_talk([725,727,729],"walk")
			_notice("月露草 ×2")
		"ruin":
			reading = "石拱门旁，一只巨大的船锚半埋在土里。"
			_talk([-9,737,739,741,742,744,746,748],"arch")
		"slime": _talk([-6,770,772,774,775,781,783],"first")
		"tower": _talk([868,870,872,877,878,-4,887,889,897],"tower","tower")
		"wolf": _talk([-5,912,914,920,922,928],"elite")

func _notice(message: String) -> void:
	note = message
	flash = 3.2

func _equip(id: int) -> void:
	party.heroes[0].atk += [0,6,12][id] - [0,6,12][weapon]
	weapon = id

func _battle(which: int) -> void:
	People.meet(self,["","slime","wolf","wolves","tusk"][which])
	encounter = which
	checkpoint = party.duplicate(true)
	_change("battle")
	audio.switch_to("battle")
	battle = Battle.new()
	add_child(battle)
	battle.finished.connect(_finish_battle)
	battle.begin(which,party)

func _finish_battle(won: bool) -> void:
	var used: bool = battle.art_used
	var effective: bool = battle.art_effective
	battle.queue_free()
	battle = null
	audio.switch_to("village")
	if not won:
		party = checkpoint.duplicate(true)
		field.set_stage(stage)
		_change("lost")
		return
	if encounter == 4:
		chapter.oath.won(used,effective)
		return
	if weapon==2: party.used_refined = true
	if encounter == 3:
		chapter.hunt_result()
		return
	if encounter == 2:
		_begin_chapter()
		return
	wounded = party.heroes[0].hp < checkpoint.heroes[0].hp
	for h: Dictionary in party.heroes:
		h.xp += 36
		if h.xp >= 30:
			h.xp -= 30
			h.level += 1
			h.atk += 3
			h.def += 1
			h.max_hp += 12
			h.max_mp += 3
			h.hp = maxi(1,h.hp) + 12
			h.mp = h.max_mp
	party.gel += 3
	party.coins += 12
	party.shards += 1
	field.set_stage(4)
	stage = 4
	_change("loot")

func _begin_chapter(preview := false, morning := false) -> void:
	if preview:
		field = Field.new()
		add_child(field)
		_equip(2)
		for h in party.heroes:
			h.level=2
			h.atk+=3
			h.def+=1
			h.max_hp+=12
			h.hp=h.max_hp
			h.max_mp+=3
			h.mp=h.max_mp
		party.coins=12
		party.gel=3
		party.shards=1
		party.used_refined=true
		trained=true
	chapter=Director.new(self)
	chapter.quests.preview = preview
	if morning:
		chapter.v.merge({"medicine":true,"meal":true,"water":true,"tools":true,"report":true,
			"lock":true,"cautious":true,"dish":"酒馆晚餐","MILL_REPAIRED":1},true)
		for id in ["gray","slime","wolf","guardian","mill"]: People.meet(self,id)
		chapter.begin_oath()
	else: chapter.start()

func _confirm() -> void:
	match mode:
		"title":
			match cursor:
				0: creator.open(self,false)
				1: _change("help_title")
				2:
					_change("name")
					naming.text = "" if party.heroes[0].name=="主角" else party.heroes[0].name
					get_viewport().set_input_as_handled()
					naming.grab_focus()
					naming.select_all()
				3: _quit_game()
		"choice":
			var reply: Array = REPLIES[line_id][cursor]
			var decision := Dialogue.capture_choice(self,"你的回答",[reply[0]],0)
			lines = reply.slice(1) + lines
			_change("talk")
			_advance()
			Dialogue.resolve_choice(self,decision)
		"talk": _advance()
		"walk": _interact()
		"guide","help","map","quest": _change("walk")
		"help_title": _change("title")
		"loot":
			var follow := [800,802,804,806,808,810]
			if wounded: follow.append_array([827,829,831,838,840,842,844])
			_talk(follow,"walk")
		"lost": _battle(encounter)
		"ending": chapter.begin_oath()
		"pause":
			match cursor:
				0: _change("walk")
				1: _change("help")
				2: _reset()

func _input(event: InputEvent) -> void:
	if closing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.alt_pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]):
			_toggle_display()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		audio.toggle()
		return
	if mode in ["battle","drill"]: return
	if chapter and chapter.handle(event): return
	if mode=="create":
		creator.input_event(self,event)
		return
	if mode=="people":
		people.input_event(self,event)
		return
	if mode=="talents":
		talent_book.input_event(self,event)
		return
	if mode=="name":
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: _change("title")
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if Rect2(440,405,184,50).has_point(event.position): _change("title")
			elif Rect2(656,405,184,50).has_point(event.position): _name_ok(naming.text)
		return
	if mode=="bag":
		inventory.input_event(self,event)
		return
	if mode=="growth":
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_K:
			open_talents()
			return
		growth.input_event(self,event)
		return
	if event is InputEventMouseMotion:
		for key in clicked:
			if clicked[key].has_point(event.position) and key is int and cursor != key:
				cursor = key
				audio.play_fx("select")
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for key in clicked:
			if clicked[key].has_point(event.position):
				if key is int:
					cursor = key
					_confirm()
				else: _shortcut(key)
				return
		if mode not in ["bag","title","pause","walk","choice"]: _confirm()
		return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var k: int = event.keycode
	if mode=="title" and k==KEY_O:
		creator.open(self,true,true)
		return
	if mode=="title" and k==KEY_N:
		creator.open(self,true)
		return
	if mode=="walk" and k in [KEY_K,KEY_P,KEY_L]:
		_shortcut({KEY_K:"talents",KEY_P:"people",KEY_L:"skills"}[k])
		return
	if mode=="choice":
		var count: int = REPLIES[line_id].size()
		if k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
			cursor = posmod(cursor + (1 if k in [KEY_DOWN,KEY_S] else -1),count)
		elif k in [KEY_ENTER,KEY_SPACE,KEY_F]: _confirm()
		elif k>=KEY_1 and k<KEY_1+count:
			cursor = k-KEY_1
			_confirm()
		return
	if k==KEY_F3 and mode=="walk":
		field.scenery_only = not field.scenery_only
		clicked.clear()
		queue_redraw()
		return
	if k==KEY_TAB and mode=="walk":
		if field.tower_lock: return
		field.swap_leader()
		_notice("当前带队    ·    "+("莉娅" if field.lia_leads else str(party.heroes[0].name)))
		return
	if mode == "talk":
		if k == KEY_ESCAPE:
			if intro and line_id < 228 and line_id != -2:
				lines.assign(INTRO.slice(INTRO.find(-2)))
				_advance()
			else:
				skipping = true
				while mode == "talk": _advance()
				skipping = false
		elif k == KEY_R: auto_read = not auto_read
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_F,KEY_SPACE,KEY_J]: _advance()
		return
	if k == KEY_ESCAPE:
		if mode=="lost" and encounter==4:
			chapter.v.search_departed = false
			chapter.oath.act_index = 20
			chapter.oath.roam()
		elif mode == "walk": _change("pause")
		elif mode in ["pause","guide","map","bag","quest","help","lost"]: _change("walk")
		elif mode == "help_title": _change("title")
		return
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_F,KEY_SPACE]:
		audio.play_fx("click")
		_confirm()
		return
	if mode in ["title","bag","pause"] and k in [KEY_DOWN,KEY_S,KEY_UP,KEY_W]:
		cursor = posmod(cursor + (1 if k in [KEY_DOWN,KEY_S] else -1),4 if mode=="title" else 3)
		audio.play_fx("select")
	if mode in ["walk","bag","map","quest","help"]:
		match k:
			KEY_C: _shortcut("growth")
			KEY_B,KEY_I: _shortcut("bag")
			KEY_M: _shortcut("map")
			KEY_J: _shortcut("quest")
			KEY_F1: _shortcut("help")

func _shortcut(id: String) -> void:
	audio.play_fx("click")
	if id=="chapter": creator.open(self,true)
	elif id=="oath": creator.open(self,true,true)
	elif id=="talents": open_talents()
	elif id=="skills":
		_change("growth")
		growth.learning = true
	elif id == "fullscreen": _toggle_display()
	elif id == "interact": _interact()
	else: _change("walk" if mode == id else id)

func _process(delta: float) -> void:
	age += delta
	clock += delta
	flash -= delta
	if mode == "battle": return
	if chapter and chapter.oath and chapter.oath.act_index==20:
		chapter.oath.visitors.sync(self)
	if mode=="story" and auto_read and age > maxf(2.6,chapter.page.words.length()*0.135): chapter.advance()
	if mode=="walk" and stage==2 and field.room=="" and not field.scenery_only:
		var x: float = field._position().x
		if x>=39 and not field.inspected.has("travel"):
			field.inspected.travel = true
			_talk([695,697,699,701,703,705,707],"walk")
		elif x>=43 and not harvested and not field.inspected.has("leaves"):
			field.inspected.leaves = true
			_talk([715,716],"walk")
	if mode == "talk" and ((line_id in [169,171] and age>3.1) or auto_read and age > maxf(2.5, _words().length()*0.135)):
		_advance()
	queue_redraw()

func _words() -> String:
	match line_id:
		-1: return "新历 1287 年　·　初夏　　神圣瓦莱里亚帝国东部边境　·　白帆村"
		-2: return "白帆村南侧　·　牧草坡"
		-3: return "格雷亲手打造的单手剑。长度、重量与平衡恰到好处。握住剑柄的那一刻，手指刚好落在新缠的皮革上。"
		-4: return "塔里传来一声闷响。脚下的石板微微震动，惊起了一群飞鸟。"
		-5: return "石墙后传来喘息声。魔狼踏上石板，颈间的结晶泛着蓝光。"
		-6: return "几只淡蓝色的史莱姆正挤在草丛里，啃食着草叶。"
		-9: return reading
		783:
			if weapon!=2: return "正好，让我试试这几年的练习有没有白费。"
		810:
			if weapon!=2: return "是挺划算的。不过在你把它们全都变成午饭之前，记得先把身上的凝胶擦干净。"
	return str(script_lines[str(line_id)][1]).replace("[玩家姓名]",party.heroes[0].name)

func _txt(s: String,x: float,y: float,px:=20,c:=TEXT,w:float=-1.0,center:=false,serif:=false) -> void:
	var f: Font = title_font if serif else font
	var align := HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(f,Vector2(x+1,y+2),s,align,w,px,Color("04152288"))
	draw_string(f,Vector2(x,y),s,align,w,px,c)

func _box(r: Rect2,c:=INK,border:=LINE) -> void:
	UI.panel(self,r,c,border,r.size.y>=78)

func _diamond(p: Vector2,r: float,c:=GOLD) -> void:
	UI.star(self,p,r,c)

func _list(labels: Array,x:int,y:int,w:int,h:int) -> void:
	for i in labels.size():
		var r := Rect2(x,y+i*(h+6),w,h)
		clicked[i] = r
		var focus := cursor == i
		var center := r.get_center()
		if focus:
			UI.fade(self,r,Color("525485ed"),Color("25274640"))
			for offset in [-1,1]:
				UI.fade(self,Rect2(x,center.y + offset*h*.5,w,1.2),GOLD,Color(GOLD,0))
			_diamond(Vector2(x+12+sin(clock*4)*2,center.y),10)
			draw_circle(Vector2(x+12+sin(clock*4)*2,center.y),2.2,TEXT)
		_txt(labels[i],x+38,center.y+8,22,GOLD if focus else TEXT,w-48,false,true)

func _picture(id: String) -> void:
	var size_up := 7.0*(1.0-cos(clock*0.23))
	draw_texture_rect(art[id],SCREEN.grow(size_up),false)

func _motifs() -> void:
	for i in 32:
		var x := fposmod(i*219.0+10.0*sin(i+clock*0.45),1280.0)
		var y := fposmod(i*57.0-clock*(3+i%9),720.0)
		draw_circle(Vector2(x,y),0.9+(i%3)*0.3,Color(1,0.96,0.78,0.4+0.25*sin(i+clock)))

func _display_button() -> void:
	var r := Rect2(1083,28,162,42)
	clicked["fullscreen"] = r
	UI.button(self,r,r.has_point(get_local_mouse_position()))
	_txt("F11    " + ("窗口模式" if _fullscreen() else "全屏显示"),1083,55,16,TEXT,162,true)

func _title() -> void:
	draw_texture_rect(UI.folio("title",art.key),SCREEN,false)
	var ink := Color("292039")
	var seal := Color("985432")
	UI.fade(self,Rect2(0,0,532,720),Color("fff5deab"),Color("fff7dc00"))
	var letters := "苍穹之下"
	for j in letters.length():
		draw_string(title_font,Vector2(54+j*94,193+sin(j*2.7)*6),letters[j],HORIZONTAL_ALIGNMENT_LEFT,-1,89,ink)
	draw_string(font,Vector2(60,228),"B E N E A T H   T H E   F I R M A M E N T",HORIZONTAL_ALIGNMENT_LEFT,-1,14,seal)
	UI.rule(self,61,252,331,Color("966335b6"))
	draw_string(title_font,Vector2(62,290),"序 章    ·    鲸群游过故乡的天空",HORIZONTAL_ALIGNMENT_LEFT,-1,20,ink)
	var items := ["开始旅程","操作说明","更改姓名    "+str(party.heroes[0].name),"退出游戏"]
	for i in items.size():
		var r := Rect2(34,350+i*48,338,43)
		clicked[i] = r
		if cursor==i:
			UI.fade(self,r,Color("221f3afa"),Color("433556ce"))
			UI.star(self,Vector2(53,r.get_center().y),8,GOLD)
			draw_line(r.position,r.position+Vector2(r.size.x,0),GOLD)
		draw_string(title_font,Vector2(74,r.position.y+29),items[i],HORIZONTAL_ALIGNMENT_LEFT,-1,21,TEXT if cursor==i else ink)
	for i in 2:
		var shortcut := Rect2(38,552+i*45,332,39)
		clicked[["chapter","oath"][i]] = shortcut
		UI.fade(self,shortcut,Color("402b39ef"),Color("5a3f4bdb"))
		_txt(["N　魔狼战后　·　第六幕","O　剑与誓言　·　第十五幕"][i],38,shortcut.position.y+26,17,GOLD if shortcut.has_point(get_local_mouse_position()) else TEXT,332,true,true)
	UI.fade(self,Rect2(0,639,1280,81),Color("17162800"),Color("161526ef"),true)
	_txt("白帆村    /    序章体验版   v"+str(ProjectSettings.get_setting("application/config/version")),44,697,15,TEXT)
	_txt("↑ ↓   选择      Enter   确认",1012,697,16,TEXT,238,true)
	_display_button()

func _keycap(at: Vector2,code: String,lit:=false) -> void:
	var r := Rect2(at-Vector2(15,14),Vector2(30,28))
	draw_rect(r,Color("f7d499") if lit else Color("122e3cc9"))
	draw_rect(r,Color("ebcb8c") if lit else Color("e4d7b795"),false,1)
	_txt(code,r.position.x,at.y+6,16,Color("071d2c") if lit else TEXT,30,true)

func _hud() -> void:
	var inside := not field.room.is_empty()
	Mini.paint(self)
	UI.fade(self,Rect2(0,0,520,128),Color("031525ec"),Color("071b2e00"))
	UI.crest(self,Vector2(56,54),63)
	var heading: String = "室内调查" if inside else QUEST[mini(stage,1)]
	if chapter:
		heading = ("磨坊里的幽灵" if chapter.v.get("tomorrow",false) else "磨坊里的客人") if chapter.free else "老灯塔的麻烦"
		if chapter.oath: heading = "苍鹫的目光"
		elif not chapter.quests.heading().is_empty(): heading = chapter.quests.heading()
	_txt(heading,100,49,24,GOLD,-1,false,true)
	UI.fade(self,Rect2(100,58,248,1),LINE,Color(LINE,0))
	_txt(chapter.goal() if chapter else (Field.ROOM_NAMES[field.room] if inside else GOAL[stage]),100,84,18,TEXT)
	_txt(field.target_direction(),40,109,22,GOLD,32,true)
	UI.fade(self,Rect2(0,603,1280,117),Color("03132200"),Color("041524ef"),true)
	for i in 8:
		var x := 28+i*99
		var id: String = ["bag","growth","map","quest","help","skills","talents","people"][i]
		var rect := Rect2(x,646,96,56)
		clicked[id] = rect
		var hover := rect.has_point(get_local_mouse_position())
		_keycap(Vector2(x+17,674),["B","C","M","J","F1","L","K","P"][i],hover)
		_txt(["背包","养成","地图","任务","帮助","技能","专长","人物"][i],x+41,681,17,GOLD if hover else TEXT)
	_txt("Shift  奔跑      Tab  换人      Q / E  远近",912,681,16,Color("f5f0de"),342,true)
	var near := field.nearby()
	var site := ""
	var action: String = NAMES.get(near,"")
	if inside and near == "inn": action = "酒馆贝莎"
	if chapter and not chapter.oath and field.room == "mill" and near in ["mill1","mill2"]: action = "修缮、调药与做饭"
	if chapter:
		site = chapter.nearby()
		if site!="" or not chapter.free: action = "照护莱因哈特" if site=="mill" and not chapter.oath else chapter.label(site)
		elif not _ambient_allowed(near): action = ""
	if not action.is_empty() and not People.paint(self,near,site):
		var w := maxf(192,font.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+103)
		var rect := Rect2(640-w*.5,571,w,48)
		clicked["interact"]=rect
		UI.panel(self,rect,Color("161429d9"),Color("d2c6a1bd"),false)
		_keycap(Vector2(rect.position.x+31,595),"F",true)
		_txt(action,rect.position.x+58,602,20,TEXT,w-72,true)
		_diamond(Vector2(640,565+sin(clock*4)*2),5)
	if stage>=1 and not trained and not chapter:
		UI.fade(self,Rect2(0,126,362,37),Color("052435e5"),Color("06223800"))
		_txt("装备练习   ·   按 B 操作武器栏",38,151,16,AQUA)

func _dialog() -> void:
	if line_id == 725 and age < 1.25: return
	if not scene_art.is_empty(): _picture(scene_art)
	elif intro: draw_rect(SCREEN,Color("020f1c"))
	if line_id in [169,171]:
		_motifs()
		return
	if line_id in [-1,-2]:
		UI.fade(self,Rect2(0,369,1280,351),Color("04162900"),Color("031321fa"),true)
		UI.rule(self,382,566,516)
		_txt(_words(),40,625,21,TEXT,1200,true,true)
	else:
		var who: String = script_lines[str(line_id)][0] if line_id>0 else "白帆村"
		var portrait: int = ["主角","莉娅","格雷"].find(who)
		if who=="主角": who = party.heroes[0].name
		if line_id == -3: who = "获得装备   ·   精制铁剑"
		elif line_id < 0: who = field.location_name()
		elif who == "旁白": who = "往昔"
		Dialogue.paint(self,who,_words(),portrait)

func _choice() -> void:
	if scene_art!="": _picture(scene_art)
	var labels := []
	for reply in REPLIES[line_id]: labels.append(reply[0])
	Dialogue.choices(self,"你的回答",labels,cursor)

func _help() -> void:
	UI.backdrop(self)
	UI.crest(self,Vector2(67,37),58)
	_txt("旅行指南",108,50,36,TEXT,-1,false,true)
	var back := Rect2(1110,14,135,44)
	clicked["title" if mode=="help_title" else "walk"] = back
	UI.button(self,back,back.has_point(get_local_mouse_position()))
	_txt("Esc    返回",1110,42,17,TEXT,135,true)
	var sections := [
		["探索与队伍",["WASD / 方向键","移动"],["Shift","按住奔跑"],["F","交谈、进屋、调查或采集"],["Tab","切换领队"],["Q / E","拉远 / 拉近镜头"],["B / C","背包 / 队伍养成"],["M / J","地图 / 旅途手记"]],
		["战斗与阅读",["1 – 6","选择战斗指令"],["Q","消耗两格蓄能强化行动"],["Enter / 空格","确认、推进或追击"],["Esc","取消目标或跳过本段对白"],["R","切换自动阅读"],["F1","查看帮助或战斗教学"],["F2 / F3","静音 / 探索时隐藏界面"]]]
	for j in 2:
		var x := 55+j*604
		UI.panel(self,Rect2(x,105,566,475))
		_txt(sections[j][0],x,164,27,GOLD,566,true,true)
		UI.rule(self,x+35,188,496)
		for i in 7:
			var row: Array = sections[j][i+1]
			var y := 234+i*49
			_txt(row[0],x+44,y,18,AQUA)
			_txt(row[1],x+226,y,19,TEXT)
			if i<6: draw_line(Vector2(x+42,y+16),Vector2(x+524,y+16),Color("b6c6dd24"))
	_txt("L  技能学习      K  冒险专长      P  人物册      F11  全屏      ·      回到标题会清除进度",0,639,18,GOLD,1280,true)
	_txt("空格 / 点击   返回",0,689,17,SOFT,1280,true)

func _name_page() -> void:
	draw_texture_rect(UI.folio("title",art.key),SCREEN,false)
	draw_rect(SCREEN,Color("111027b9"))
	UI.panel(self,Rect2(330,194,620,312))
	UI.crest(self,Vector2(640,194),94)
	_txt("冒险者的名字",330,280,30,TEXT,620,true,true)
	for i in 2:
		var x := 440+i*216
		UI.button(self,Rect2(x,405,184,50),i==1)
		_txt("Esc   取消" if i==0 else "Enter   确认",x,438,19,TEXT,184,true)

func _pause() -> void:
	draw_texture_rect(UI.folio("map",art.atlas),SCREEN,false)
	draw_rect(SCREEN,Color("20193040"))
	UI.fade(self,Rect2(0,0,546,720),Color("101020f9"),Color("100e2200"))
	UI.fade(self,Rect2(838,0,442,720),Color("14122600"),Color("100d20f8"))
	_txt("旅途小憩",43,85,39,TEXT,-1,false,true)
	UI.rule(self,46,112,278)
	_list(["继续探索","操作说明","放弃进度，返回标题"],28,172,339,46)
	for i in 2:
		var h: Dictionary = party.heroes[i]
		var y := 153+i*132
		UI.fade(self,Rect2(924,y-23,356,114),Color("17132650"),Color("18152ce1"))
		UI.fit(self,Actors.texture_for("hero" if i==0 else "lia"),Rect2(927,y-10,104,91))
		_txt(h.name,1036,y+13,19,TEXT,-1,false,true)
		_txt("Lv. "+str(h.level),1188,y+13,16,GOLD)
		for j in 2:
			var key := "hp" if j==0 else "mp"
			var value := int(h[key])
			var cap := int(h["max_"+key])
			var base := y+39+j*27
			_txt(key.to_upper(),1037,base,13,SOFT)
			_txt("%d / %d"%[value,cap],1102,base,15,TEXT)
			draw_rect(Rect2(1037,base+5,191,3),Color("191328"))
			draw_rect(Rect2(1037,base+5,191.*value/cap,3),AQUA if j==0 else Color("979ffa"))
	_txt("铜币    %d" % party.coins,1080,465,19,GOLD)
	UI.fade(self,Rect2(0,573,1280,147),Color("100e1f00"),Color("100e1ff7"),true)
	_txt(field.location_name(),43,645,21,TEXT,-1,false,true)
	_txt("返回标题将清除本次旅途进度",43,685,16,SOFT)
	_display_button()

func _loot() -> void:
	UI.fade(self,Rect2(0,0,872,720),Color("111024e8"),Color("17112b00"))
	_txt("战斗成果",52,143,48,TEXT,-1,false,true)
	_txt("山丘小路　 /　 首战告捷",56,185,19,GOLD,-1,false,true)
	var names := ["铜币","经验　·　每人","史莱姆凝胶","魔力碎屑"]
	for i in 4:
		var y := 227+i*43
		UI.fade(self,Rect2(0,y,522,41),Color("19162dbb"),Color("18162b00"))
		_txt(names[i],64,y+29,19,TEXT,-1,false,true)
		_txt("+ %d"%[12,36,3,1][i],283,y+29,20,GOLD)
	for i in 2:
		var h: Dictionary = party.heroes[i]
		var y := 459+i*69
		_txt(h.name,64,y,19,TEXT,-1,false,true)
		_txt("Lv. %d　　成长点 +1"%int(h.level),248,y,17,AQUA)
		UI.fade(self,Rect2(56,y+11,379,1),LINE,Color(LINE,0))
	UI.fade(self,Rect2(0,599,1280,121),Color("16122500"),Color("161225f4"),true)
	_txt("C　打开养成分配成长点",51,682,16,TEXT)
	_txt("空格 / 点击　继续",1062,682,18,TEXT,-1,false,true)

func _message() -> void:
	if mode == "loot":
		_loot()
		return
	if mode == "lost":
		UI.backdrop(self)
		_motifs()
	else:
		draw_rect(SCREEN,Color("04192688"))
	UI.panel(self,Rect2(143,185,994,354),Color("081d2df9"))
	UI.crest(self,Vector2(640,181),102)
	var rows:Array
	if mode=="guide": rows=TUTORIAL[stage]
	elif mode=="lost": rows=["队伍倒下了","重试将恢复这场战斗之前的生命、魔力与药水。","按 Esc 回到战斗前的场景。"]
	if mode=="lost" and encounter==4: rows=["林间的突袭者","没能守住林道。","Enter　重试　　　　Esc　返回林道"]

	_txt(rows[0],143,287,31,GOLD,994,true,true)
	UI.rule(self,269,312,742)
	_txt(rows[1],161,368,20,TEXT,958,true)
	_txt(rows[2],161,417,19,AQUA,958,true)
	UI.button(self,Rect2(521,459,238,48),true)
	_txt("空格 / 点击     "+("重试" if mode=="lost" else "继续"),521,490,18,TEXT,238,true)

func _ending() -> void:
	draw_texture_rect(chapter._art("patrol"),SCREEN,false)
	draw_rect(SCREEN,Color("031123b8"))
	_motifs()
	UI.crest(self,Vector2(640,130),120)
	_txt("苍 穹 之 下    /    序 章 第十四幕",0,229,21,GOLD,1280,true)
	_txt("不速之客",0,320,56,TEXT,1280,true,true)
	UI.rule(self,357,359,566)
	_txt(chapter.archive["2200"],0,415,20,TEXT,1280,true,true)
	_txt(chapter.archive["2202"],0,452,20,TEXT,1280,true,true)
	_txt("志向　"+str(chapter.v.PLAYER_IDEAL)+"       ·       导师　莱因哈特",0,525,18,AQUA,1280,true)
	for i in 3:
		if i==1 and chapter.v.get("tomorrow",false): continue
		var r:=Rect2(179+316*i,588,290,49)
		clicked[["oath","next_day","return_title"][i]]=r
		UI.button(self,r,r.has_point(get_local_mouse_position()))
		_txt(["Enter　继续 · 剑与誓言","T　次日支线 · 磨坊里的幽灵","Esc　返回标题"][i],r.position.x,619,18,TEXT,290,true)

func _draw() -> void:
	clicked.clear()
	if mode=="walk" and field.scenery_only: return
	match mode:
		"title": _title()
		"create": creator.paint(self)
		"talents": talent_book.paint(self)
		"people": people.paint_book(self)
		"walk": _hud()
		"talk": _dialog()
		"bag": inventory.paint(self)
		"growth": growth.paint(self)
		"choice": _choice()
		"name": _name_page()
		"story","answer": chapter.paint()
		"map","quest":
			if chapter: chapter.paint_route()
			elif mode=="map": Travel.map_page(self)
			else: Travel.journal(self)
		"pause": _pause()
		"help","help_title": _help()
		"guide","loot","lost": _message()
		"ending": _ending()
		"oath_end": chapter.oath.end_page()
	if flash>0 and not note.is_empty():
		var w := minf(740,font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+94)
		var y := 143 if mode=="walk" else 40
		UI.panel(self,Rect2(640-w*.5,y,w,46),INK,GOLD,false)
		_txt(note,640-w*.5,y+30,18,GOLD,w,true)
