extends RefCounted
## C1S3 uses the existing chapter queue.  Never hold a party snapshot across a retry.
const Visitors := preload("res://oath/visitors.gd")
const People := preload("res://field/people.gd")
const Talents := preload("res://talents.gd")
const UI := preload("res://ui/nautical.gd")
const NAMES := {"mill":"村西磨坊","gray":"铁匠工坊","mar":"风车街药房","kids":"村中孩童",
	"stable":"酒馆外马厩","tower":"旧灯塔","practice":"白桦林","trail":"村西林道"}
const FEATS := {"reflex":"战斗反射","keen":"敏锐洞察","diplomacy":"善于交涉","survival":"乡野生存","magic":"魔力敏感"}
const ARTS := {"heavy":"重击","pierce":"精准突刺","parry":"招架反击"}
var app
var c:
	get: return app.chapter
var hero: Dictionary:
	get: return app.party.heroes[0]
var v: Dictionary:
	get: return c.v
var act_index := 15
var lesson := preload("res://oath/lesson.gd").new()
var inquiry := preload("res://oath/inquiry.gd").new()
var search := preload("res://oath/search.gd").new()
var rescue := preload("res://oath/rescue.gd").new()
var verdict := preload("res://oath/verdict.gd").new()
var legacy := preload("res://oath/legacy.gd").new()
var ledger := preload("res://oath/ledger.gd").new()
var visitors := Visitors.new()
var _scene := ""
var _text: Dictionary
var _extra: Dictionary


func _init(owner) -> void:
	app = owner
	_text = JSON.parse_string(FileAccess.get_file_as_string("res://oath/text.json"))
	_extra = JSON.parse_string(FileAccess.get_file_as_string("res://oath/supplement.json"))


func begin() -> void:
	c.queue.clear()
	c.bedside.clear()
	c.visiting = ""
	c.waiting = false
	c.free = false
	c.cinematic = true
	c.tracked = ""
	app.auto_read = false
	app.stage = 6
	app.field.tower_lock = false
	app.field.set_stage(6)
	if app.field.lia_leads: app.field.swap_leader()
	app.field.room = "home"
	app.field._place_party(Vector2(0,1.9))
	# The preceding night restores health, not the consumables or currency used.
	for h: Dictionary in app.party.heroes:
		h.hp = h.max_hp
		h.mp = h.max_mp
	v.merge({"tomorrow":true,"used_refined":app.party.get("used_refined",false),
		"REINHARDT_TRAINING_01":false,"FIRST_COMBAT_SKILL":"","FIRST_FEAT":"",
		"AETHER_SENSE":false,"AURA_PROGRESS":0,"REINHARDT_NOTEBOOK":false,"TRAINING_HIT":false,
		"ISABELLE_TRUST":0,"ISABELLE_RESPECT":0,"SEARCH_EVIDENCE":{},"SEARCH_SUSPICION":0,
		"ESCAPE_LOCATION_KNOWN":false,"EDGAR_RESCUED":false,"EDGAR_RESCUE_METHOD":"",
		"PLAYER_REPORTED_REINHARDT":false,"REINHARDT_SEARCH_RESULT":"","ISABELLE_MEETING":false,
		"EASTERN_SIGNAL":0,"HOMECOMING_DISCOVERED":false,"lied":false,"henry_knows":false,
		"confirmed_injury":false,"edgar_met":false,"used_art":false,"checks_today":[]})
	lesson.begin(self)
	c.advance()


func t(id: int) -> String:
	return _text[str(id)]


func x(id: int) -> String:
	return _extra[str(id)]


func scene(key: String) -> void:
	_scene = key


func say(who: String, words: String, art := "") -> void:
	if not words.is_empty():
		c.queue.append({"who":who,"words":words,"art":_scene if art.is_empty() else art,"oath":true})


func lines(who: String, ids: Array, art := "") -> void:
	for id in ids: say(who,t(id),art)


func extra(who: String, ids: Array, art := "") -> void:
	for id in ids: say(who,x(id),art)


func ask(prompt: String, labels: Array, callback: Callable) -> void:
	var choices := []
	for item in labels: choices.append(t(item) if item is int else item)
	c.ask(prompt,choices,callback)
	c.queue.back().merge({"art":_scene,"oath":true})


func act(callback: Callable) -> void:
	c.act(callback)


func has(id: String) -> bool:
	if Talents.known(hero,id): return true
	var feat: String = hero.get("feat","")
	match id:
		"observe": return feat=="keen"
		"arcane": return feat=="magic"
		"law": return hero.get("law",false)
		_: return id==feat


func check(id: String, dc: int, extra_points := 0) -> bool:
	var score := int(hero.level) + (3 if has(id) else 0) + extra_points
	v.checks_today.append({"id":id,"score":score,"dc":dc,"act":act_index,"success":score>=dc})
	return score>=dc


func evidence(key: String) -> void:
	v.SEARCH_EVIDENCE[key] = true


func meet(id: String) -> void:
	People.meet(app,id)


func arrival() -> void:
	# S3-06a. A private morning ledger check takes place before the patrol
	# arrives. Claiming supplies and the knights visiting are not proof.
	if v.get("martha_lie",false) and not v.get("martha_verified",false) \
			and not v.get("martha_verified_today",false) and not v.get("martha_followup",false):
		scene("account")
		say("风车街药房　·　清晨","防卫队领药簿　·　玛莎与格雷核对领用记录")
		act(_verified)
	inquiry.begin(self)


func _verified() -> void:
	v.martha_verified_today = true


func search_start() -> void:
	app.field.room = ""
	app.field._place_party(Vector2(6,20))
	c.free = true
	search.begin(self)


func destinations() -> Array:
	var ids := ["trail" if v.get("warned",false) else "mill"]
	for id in ["gray","mar","kids","stable","tower","practice"]:
		if not v.get("events",{}).has(id): ids.append(id)
	return ids


func label(id: String) -> String:
	return NAMES.get(id,"")


func track(id: String) -> void:
	if id not in destinations(): return
	c.tracked = id
	app._change("walk")


func roam() -> void:
	c.waiting = true
	c.free = true
	c.visiting = ""
	c.image = ""
	c.cinematic = false
	c.page = {}
	_scene = ""
	if c.tracked not in destinations(): c.tracked = destinations()[0]
	app._change("walk")
	visitors.sync(app)


func nearby() -> String:
	if act_index!=20: return ""
	var f = app.field
	var ids := destinations()
	if f.room != "":
		var resident: String = f.nearby()
		if resident in ["mill","mar","gray"] and resident in ids: return resident
		return ""
	var pos: Vector2 = f._position()
	for id in ids:
		if c.ROOMS.has(id): continue
		if pos.distance_to(c.STOPS[id]) < 2.55: return id
		if id=="kids" and f.nearby() in ["child1","child2","peter"]: return id
	return ""


func goal() -> String:
	var text := "村西林道的异动" if v.get("warned",false) else "给莱因哈特报信"
	if c.tracked in destinations(): text += "　·　"+label(c.tracked)
	return text


func visit() -> bool:
	var id := nearby()
	if id.is_empty(): return false
	c.waiting = false
	c.cinematic = true
	c.image = ""
	c.visiting = ""
	search.visit(self,id)
	c.advance()
	return true


func rescue_start() -> void:
	c.free = false
	c.cinematic = true
	c.tracked = ""
	visitors.dispose()
	rescue.begin(self)


func boars() -> void:
	c.waiting = true
	app._battle(4)


func won(used: bool, effective: bool) -> void:
	v.used_art = used
	if effective: v.AURA_PROGRESS += 1
	hero.mastery = mini(100, int(hero.mastery)+(3 if used else 1))
	c.waiting = false
	rescue.won(self)
	c.advance()


func finish() -> void:
	c.waiting = true
	c.free = false
	app.auto_read = false
	app._change("oath_end")
	app.audio.play_fx("whale")


func end_page() -> void:
	app.draw_texture_rect(c._art("homecoming"),UI.SCREEN,false)
	UI.fade(app,UI.SCREEN,Color("060c1bfd"),Color("0c11261a"))
	UI.fade(app,Rect2(0,560,1280,160),Color("090c1500"),Color("080915e6"),true)
	app._txt("序章　　剑与誓言　　/　　第二十四幕终",88,101,19,UI.GOLD)
	app._txt(v.next_quest,82,180,46,UI.PAPER,-1,false,true)
	UI.rule(app,87,211,515)
	var y := 264
	for words: String in v.next_journal.split("\n"):
		var n := ceili(app.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x / 570.)
		app.draw_multiline_string(app.font,Vector2(88,y),words,HORIZONTAL_ALIGNMENT_LEFT,570,18,-1,UI.PAPER)
		y += 34+maxi(0,n-1)*26
	app._txt("导师传承　　一本破旧的剑术笔记",88,564,21,UI.GOLD,-1,false,true)
	app._txt("%s　 /　 %s　 /　 单手剑熟练度 %d" % [ARTS[hero.sword_art],FEATS[hero.feat],hero.mastery],88,604,18,UI.PAPER)
	var rect := Rect2(992,627,226,50)
	app.clicked.return_title = rect
	UI.button(app,rect,rect.has_point(app.get_local_mouse_position()))
	app._txt("Enter    返回标题",rect.position.x,659,18,UI.PAPER,rect.size.x,true)
