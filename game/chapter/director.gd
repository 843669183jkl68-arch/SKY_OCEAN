extends RefCounted
## Chapter 1 scene 2. One queue entry is an original line, a prompt, or a
## transition. A skip drains only lines, never an unanswered choice.
const Dialogue := preload("res://ui/dialogue.gd")
const Talents := preload("res://talents.gd")
const People := preload("res://field/people.gd")
const UI := preload("res://ui/nautical.gd")
const Journal := preload("res://chapter/journal.gd")
const Retreat := preload("res://battle/retreat.gd")
const Cinema := preload("res://chapter/cinema.gd")
# 这里只接入 S04–S06 的新绘景。古代航海图 map 与现代区域地图同名，须保留旧稿。
const FOLIO_SCENES := {
	"study":"henry", "hunt":"grove", "rift":"forest", "squad":"kids", "lesson":"hearth"
}
const Field := preload("res://field.gd")
const Oath := preload("res://oath/director.gd")
var oath: Oath
const STOPS := {
	"stable":Oath.Visitors.STABLE,"trail":Vector2(-23,36),"practice":Vector2(-22,18),"tower":Field.SITES.tower,
	"mill":Field.DOORS.mill, "well":Field.SITES.well, "inn":Field.DOORS.inn,
	"mar":Field.DOORS.apothecary, "gray":Field.DOORS.workshop, "farmer":Field.SITES.farmer,
	"hunter":Field.SITES.hunter, "forest":Field.SITES.forest, "henry":Field.SITES.henry,
	"kids":Field.SITES.child1, "shop":Field.DOORS.shop, "traveler":Field.DOORS.inn, "home":Field.DOORS.home
}
const ROOMS := {"mill":"mill","mar":"apothecary","gray":"workshop","inn":"inn","shop":"shop","home":"home","traveler":"inn"}
var tracked := ""
var quests := preload("res://ui/quests.gd").new()
var visiting := ""
var bedside: Array = []
var cinematic := false
var village := preload("res://chapter/village.gd").new()
var stranger := preload("res://chapter/stranger.gd").new()
var finale := preload("res://chapter/finale.gd").new()
var app
var v := {"LEO_TRUST":0,"LIA_AFFINITY":0,"GREY_KNOWS":0,"MARTHA_KNOWS":0,
	"CHILDREN_KNOW":0,"MILL_REPAIRED":0,"MILL_SUSPICION":0,"GUARDIAN_DAMAGE":0,
	"HISTORY_DISCOVERY":0,"PLAYER_IDEAL":"","ADVENTURE_PROMISE":0,"silver":0,
	"unhurt":false,"observant":false,"insight":false,"teaching":false,"cautious":false}
var free := false
var waiting := false
var retreat: Control
var queue: Array = []
var page := {}
var image := ""
var since := 0.0
var archive: Dictionary
var supplement: Dictionary
var gallery := {}

func _init(owner) -> void:
	app = owner
	supplement = JSON.parse_string(FileAccess.get_file_as_string("res://chapter/supplement.json"))
	archive = JSON.parse_string(FileAccess.get_file_as_string("res://chapter/text.json"))

func dispose() -> void:
	if oath:
		oath.visitors.dispose()
		oath = null
	queue.clear()
	bedside.clear()
	page.clear()
	gallery.clear()

func say(who: String, words: String, art := "") -> void:
	queue.append({"who":who,"words":words,"art":art})

func lines(who: String, ids: Array, art := "") -> void:
	for id in ids:
		assert(archive.has(str(id)), "Missing C1S2 paragraph %s" % id)
		say(who, archive[str(id)], art)

func extra(who: String, ids: Array, art := "") -> void:
	for id in ids:
		assert(supplement.has(str(id)), "缺少编剧回稿行 %s" % id)
		say(who, supplement[str(id)], art)

func ask(prompt: String, labels: Array, callback: Callable) -> void:
	assert(labels.size() in range(1,7))
	queue.append({"prompt":prompt,"labels":labels,"on_pick":callback})

func act(callback: Callable) -> void:
	queue.append({"action":callback})

func advance(skip := false) -> void:
	while not queue.is_empty():
		page = queue.pop_front()
		if page.has("action"):
			page.action.call()
			if waiting: return
			continue
		if page.has("oath"):
			if image != page.art:
				image = page.art
				since = app.clock
			if page.has("labels"):
				app._change("answer")
				return
			if skip: continue
			app._change("story")
			return
		if page.has("labels"):
			app._change("answer")
			return
		# Meals and water can be collected in any order. The patient's replies
		# belong at his bedside when the player next interacts with him.
		if (visiting == "mar" or (visiting in ["inn","well"] and page.who != "任务")) and page.art in ["mill","hearth","wound"]:
			bedside.append(page)
			continue
		if free and not cinematic and page.art != "lesson":
			image = ""
		elif not page.art.is_empty() and image != page.art:
			image = page.art
			since = app.clock
			var cue: String = {"guardian":"wolf","sever":"hit","beacon":"tower","rescue":"guard","wound":"magic","patrol":"hammer"}.get(image,"")
			if cue != "" and not skip: app.audio.play_fx(cue)
		if skip: continue
		app._change("story")
		return
	page = {}
	if visiting == "kids" and v.get("tomorrow",false):
		if not v.get("ghost",false):
			village.visit(self,"kids")
			advance()
			return
		ending()
		return
	if not waiting:
		if visiting != "" and (tracked == visiting or tracked == "" or ready()):
			tracked = recommended()
		var update := ""
		if visiting != "": update = quests.after_visit(self,visiting)
		visiting = ""
		image = ""
		app._change("walk")
		if update != "": app._notice(update)

func pick(i: int) -> void:
	if not page.has("labels") or i<0 or i>=page.labels.size(): return
	var decision := Dialogue.capture_choice(app,page.prompt,page.labels,i)
	var callback: Callable = page.on_pick
	var chosen: String = page.labels[i] if page.has("oath") else ""
	page = {}
	callback.call(i)
	# Where the answer itself is a line of dialogue, the next page is the reply.
	if chosen != "" and not queue.is_empty() and queue[0].get("who","") == "主角":
		var spoken: String = queue[0].words
		if chosen.ends_with(spoken) or chosen.ends_with("“"+spoken+"”"):
			queue.pop_front()
	advance()
	Dialogue.resolve_choice(app,decision)

func start() -> void:
	app.stage = 6
	app.field.set_stage(6)
	app.field.after_wolf()
	app._change("walk")
	app._notice("魔狼已倒下")

func interact() -> bool:
	if oath: return oath.visit()
	var id := nearby()
	if id.is_empty():
		if free and app.field.room == "mill" and app.field.nearby() in ["mill1","mill2"]:
			visiting = "mill"
			village.visit(self,"bench")
			advance()
			return true
		return false
	if id == "wolf_drop":
		v.loot = true
		app.party.shards += 1
		app.audio.play_fx("bell")
		app._notice("获得魔力碎屑 ×1")
		if v.get("talked",false): return true
	if id in ["altar","wolf_drop"]:
		if not v.get("talked",false):
			v.at_altar = id == "altar"
			lines("莉娅",[34,38])
			ask("战斗之后", [archive["42"],archive["43"],archive["44"],archive["45"]],_promise)
		else: _altar()
	else: _visit(id)
	advance()
	return true

func _promise(i: int) -> void:
	v.talked = true
	lines("主角",[42+i])
	match i:
		0: lines("莉娅",[53,57])
		1:
			lines("莉娅",[65])
			v.LIA_AFFINITY += 1
		2:
			lines("莉娅",[77,79,83])
			v.ADVENTURE_PROMISE = 1
	lines("莉娅",[93,95,103,105])
	lines("",[113,115],"altar")
	act(app.audio.play_fx.bind("tower"))
	lines("",[119,121],"altar")
	act(app.audio.play_fx.bind("bell"))
	act(app.field._land.startle_birds)
	lines("",[127,129],"altar")
	lines("莉娅",[135],"altar")
	if v.at_altar: _altar()

func _altar() -> void:
	lines("古代石台",[151,153],"altar")
	say("古代石台", archive["155"]+archive["157"]+archive["159"]+archive["161"],"altar")
	_examine()

func _examine() -> void:
	var labels := [archive["167"],archive["168"],archive["169"],archive["170"],archive["171"]]
	for i in 2:
		if Talents.known(Talents.hero(self), Talents.IDS[i]):
			labels[i+1] += "  +%d" % Talents.BONUS
	ask("布满藤蔓的石台",labels,_read)

func _read(i: int) -> void:
	match i:
		0:
			v.carving = true
			lines("",[179,181,183,185,187])
		1:
			var clue: bool = app.seen.has("henry") or v.get("carving",false) or app.field.inspected.has("anchor")
			if Talents.check(self, "ancient", clue):
				v.HISTORY_DISCOVERY = 1
				lines("古代知识　·　通过",[197,199,201,203])
				say("获得知识条目","古代港口")
			else: lines("历史　·　未通过",[209,211])
		2:
			if Talents.check(self, "arcane", app.harvested or v.get("coin",false) or v.get("loot",false)):
				v.aether = true
				lines("魔法　·　成功",[221,223,225,227])
			else: extra("魔法　·　未通过",[601,603,605])
		3:
			v.coin = true
			lines("莉娅",[235,237])
		4:
			v.observant = Talents.check(self,"observe",v.get("carving",false) or app.field.inspected.has("home2"))
			v.insight = Talents.check(self,"insight",v.get("aether",false) or v.HISTORY_DISCOVERY>0,false)
			say("天潮",archive["255"]+archive["257"]+archive["259"],"altar")
			lines("莉娅",[265])
			say("",archive["267"]+archive["269"])
			say("",archive["271"]+archive["273"]+archive["275"])
			say("",archive["293"]+archive["295"]+archive["297"],"guardian")
			lines("古代港口守卫",[301])
			lines("",[307])
			lines("莉娅",[313])
			say("古代港口守卫","「失落纪元的青铜卫士」　　等级 ？？？　　极度危险")
			act(_retreat)
			return
	_examine()

func _retreat() -> void:
	People.meet(app,"guardian")
	waiting = true
	app._change("retreat")
	app.audio.switch_to("battle")
	retreat = Retreat.new()
	app.add_child(retreat)
	retreat.finished.connect(_escaped, CONNECT_ONE_SHOT)
	retreat.begin(app.party, app.weapon != 0)

func _escaped(won: bool, unhurt: bool, damaged: bool) -> void:
	retreat.queue_free()
	retreat = null
	waiting = false
	app.audio.switch_to("village")
	if not won:
		ask("两人失去行动能力",["重新撤离","返回石台"],_retry)
	else:
		v.unhurt = unhurt
		v.GUARDIAN_DAMAGE = int(damaged)
		say("古代石桥",archive["396"]+archive["398"]+archive["400"],"guardian")
		say("",archive["402"]+archive["404"]+archive["406"])
		lines("莉娅",[412])
		say("",archive["414"]+archive["416"]+archive["418"])
		say("",archive["420"]+archive["422"]+archive["424"])
		ask("最后的关头", [archive["430"] if app.weapon else "取出随身旧剑，挡在莉娅身前。",archive["431"],archive["432"],archive["433"]],_bridge)
	advance()

func _retry(i: int) -> void:
	if i == 0: act(_retreat)

func _bridge(i: int) -> void:
	v.bridge = i
	say("古代石桥",page_action(i),"bridge%d" % (i+1))
	say("",archive["439"]+archive["441"]+archive["445"]+archive["447"])
	say("",archive["449"]+archive["451"]+archive["453"]+archive["455"])
	stranger.rescue(self)

func page_action(i: int) -> String:
	return "取出随身旧剑，挡在莉娅身前。" if not app.weapon and i==0 else archive[str(430+i)]

func free_village() -> void:
	# The party has heard his name and accepted the errand by this point.
	People.meet(app,"mill")
	free = true
	cinematic = true
	v.silver = 15
	tracked = recommended()
	app.field.tower_lock = false
	app.field._place_party(STOPS.mill+Vector2(0,1))
	say("磨坊里的客人",archive["1384"]+"\n"+archive["1386"],"mill_out")
	say("磨坊里的客人",archive["1388"]+archive["1390"]+archive["1392"],"mill_out")
	act(_open_map)

func _open_map() -> void:
	cinematic = false
	visiting = ""
	waiting = true
	image = ""
	app._change("quest")

func ready() -> bool:
	return v.get("medicine",false) and v.get("meal",false) and v.get("water",false) and v.get("report",false) and v.MILL_REPAIRED>0

func nearby() -> String:
	if oath: return oath.nearby()
	if app.field.room != "":
		var resident: String = app.field.nearby()
		if free and resident in ["gray","mill","mar","inn"]: return resident
		return ""
	var p: Vector2 = app.field._position()
	if not free:
		if not v.get("loot",false) and p.distance_to(Vector2(99,0))<=2.65: return "wolf_drop"
		if p.distance_to(Vector2(92,0))<=2.65: return "altar"
		return ""
	var id := ""
	var radius := 2.3
	for site: String in STOPS:
		if site in ["stable","trail","practice","tower"]: continue
		if ROOMS.has(site): continue
		if site=="kids" and not v.get("tomorrow",false): continue
		var d := p.distance_to(STOPS[site])
		if site == "kids":
			d = minf(d,minf(p.distance_to(Field.SITES.child2),p.distance_to(Field.SITES.peter)))
		if d < radius:
			radius = d
			id = site
	return id

func label(id: String) -> String:
	if oath: return oath.label(id)
	if id=="altar": return "调查古代石台"
	if id=="wolf_drop": return "调查魔狼与结晶"
	for p in Journal.PLACES:
		if p[0]==id: return p[1]
	return ""

func recommended() -> String:
	if v.get("tomorrow",false): return "kids"
	if not v.get("medicine",false):
		if v.get("redroot",false) and app.party.grass > 0: return "mill"
		return "mar" if v.silver >= 4 else "forest"
	if not v.get("meal",false):
		if v.get("rabbit",false) or v.get("greens",false) or v.get("eggs",false): return "mill"
		if v.silver >= 3: return "inn"
		return "mill" if app.party.bread > 0 else "forest"
	if not v.get("water",false): return "well"
	if not v.get("report",false) or not v.get("tools",false): return "gray"
	return "mill"

func outdoor_route(id: String) -> PackedVector2Array:
	return app.field.route_to(STOPS[id]) if STOPS.has(id) else PackedVector2Array()

func route() -> PackedVector2Array:
	var f = app.field
	if not free: return f.route_to(f.SITES.tower)
	if not STOPS.has(tracked): return PackedVector2Array()
	if f.room == "": return outdoor_route(tracked)
	var goal: Vector2 = f.EXIT
	if f.room == ROOMS.get(tracked,""):
		goal = f.inside_point("merchant" if tracked=="shop" else tracked)
	return PackedVector2Array([f._position(),goal])

func goal() -> String:
	var task_goal: String = quests.goal(self)
	if not task_goal.is_empty(): return task_goal
	if oath: return oath.goal()
	if not free:
		if not v.get("talked",false): return "塔门前　·　查看魔狼身上的结晶"
		return "旧灯塔　·　沿着蓝光调查石台"
	if not STOPS.has(tracked): return "磨坊里的客人"
	var room: String = app.field.room
	var house: String = ROOMS.get(tracked,"")
	var task: String = {"mar":"备止血药","inn":"备晚餐","well":"取饮水","gray":"汇报并借工具",
		"mill":"入夜交谈" if ready() else "修缮与照护","kids":"磨坊里的幽灵","shop":"补给","traveler":"交谈"}.get(tracked,"前往")
	if room == "" and house != "": return task + "　·　" + Field.ROOM_NAMES[house]
	return task + "　·　" + label(tracked)

func speaker(who: String) -> Node3D:
	var id: String = {"格雷":"gray","玛莎":"mar","贝莎":"inn","罗恩":"hunter","猎人罗恩":"hunter",
		"莱因哈特":"mill","陌生的男人":"mill","托比":"child1","彼得":"peter","艾米":"child2",
		"老亨利":"henry","农户":"farmer"}.get(who,"")
	var actor: Node3D = app.field._villagers.get(id)
	if actor and actor.is_visible_in_tree(): return actor
	return Dialogue._speaker(app,who,-1)

func _visit(id: String) -> void:
	waiting = false
	visiting = id
	quests.before_visit(self,id)
	image = ""
	if id == "mill":
		if not bedside.is_empty():
			if bedside.any(func(line): return line.who == "玛莎"):
				var martha: Node3D = app.field._villagers.mar
				martha.position = Vector3(.95,0,-.15)
				martha.show()
				bedside.append({"action":app.field._refresh_visibility})
			queue.append_array(bedside)
			bedside.clear()
		since = app.clock
		var opts := ["修缮、调药、料理与照护","调查随身物品","入夜　·　壁炉旁的谈话" if ready() else "查看入夜条件","离开磨坊"]
		ask("村西磨坊　·　%d 银" % v.silver,opts,_mill)
		return
	if id == "kids" and not v.get("tomorrow",false): return
	village.visit(self,id)


func _mill(i: int) -> void:
	match i:
		0: village.visit(self,"bench")
		1:
			v.clues = true
			say("随身物品","航海日志　·　信件",image)
		2:
			if ready():
				cinematic = true
				finale.fireside(self)
			else: act(_open_map)

func wolf_fight() -> void:
	waiting = true
	app._battle(3)

func hunt_result() -> void:
	waiting = false
	v.wolves = true
	v.wolf_method = "fight"
	say("狼群离开的地方","狂暴魔狼已消灭。","rift")
	village.outskirts.hunt_report(self,0)
	advance()

func ending() -> void:
	waiting = true
	app.audio.play_fx("whale")
	app._change("ending")

func begin_oath() -> void:
	if oath: return
	gallery.clear()
	oath = Oath.new(app)
	oath.begin()

func tomorrow() -> void:
	v.tomorrow = true
	cinematic = false
	visiting = ""
	app.field.room = ""
	app.field._place_party(STOPS.mill+Vector2(0,2.5),true)
	waiting = false
	image = ""
	visit_stop("kids")

func visit_stop(id: String) -> void:
	if not free or not STOPS.has(id): return
	if id=="kids" and not v.get("tomorrow",false):
		app._notice("次日开放")
		return
	quests.clear_tracking()
	tracked = id
	image = ""
	waiting = false
	app._change("walk")
	app._notice("追踪　·　" + label(id))

func _art(key: String) -> Texture2D:
	if gallery.has(key): return gallery[key]
	if oath:
		var path := "res://art/oath/"+key+".jpg"
		if ResourceLoader.exists(path):
			gallery[key] = load(path)
			return gallery[key]
	if FOLIO_SCENES.has(key):
		var scene := UI.folio(key)
		if scene: return scene
		return _art(FOLIO_SCENES[key])
	var path := "res://art/storm/"+key+".jpg"
	if not ResourceLoader.exists(path): path = "res://art/c1s2/"+key+".jpg"
	if not ResourceLoader.exists(path): path = "res://art/"+key+".jpg"
	if ResourceLoader.exists(path):
		gallery[key] = load(path)
		return gallery[key]
	return app.art.get(key,app.art.tower)

func paint() -> void:
	if not image.is_empty():
		var pic := _art(image)
		var size: Vector2 = pic.get_size()
		var width := maxf(1280.0/size.x,720.0/size.y)
		var dims := size*width
		app.draw_texture_rect(pic,Rect2((Vector2(1280,720)-dims)*0.5,dims),false)
		if not oath: Cinema.paint(app,image,page.get("who",""),page.get("words",""),app.clock-since)
	if app.mode == "answer":
		Dialogue.choices(app,page.prompt,page.labels,app.cursor)
	else:
		var who: String = page.who
		var index := ["主角","莉娅","格雷"].find(who)
		if index == 0: who = app.party.heroes[0].name
		Dialogue.paint(app,who,page.words,index,speaker(page.who) if image.is_empty() else null)

func paint_route() -> void:
	if app.mode == "quest":
		quests.paint(self)
		return
	if oath:
		oath.ledger.paint(oath,app.mode=="map")
		return
	if free:
		Journal.paint(self,app.mode=="map")
		return
	UI.backdrop(app)
	app._txt("老灯塔的麻烦",0,152,39,app.GOLD,1280,true,true)
	UI.rule(app,250,199,780)
	app._txt("白帆村东部　·　旧世界灯塔",0,252,21,app.TEXT,1280,true)
	for i in 2:
		var centre := Vector2(378+524*i,358)
		if i==0: app.draw_line(centre,centre+Vector2(524,0),Color("a49869"),2)
		UI.star(app,centre,17,app.GOLD)
		app._txt(["古代石台","魔狼残骸"][i],centre.x-130,415,22,app.TEXT,260,true)
	var t := clampf((app.field._position().x-92.0)/7,0,1)
	UI.star(app,Vector2(378+524*t,325),10,app.AQUA)
	app._txt(goal(),0,504,20,app.AQUA,1280,true)
	app._txt("Esc　返回",0,624,17,app.TEXT,1280,true)

func focus_stop(target := "") -> void:
	if target.is_empty(): target = tracked
	if oath:
		app.cursor = maxi(0,oath.destinations().find(target))
		return
	for i in Journal.PLACES.size():
		if Journal.PLACES[i][0] == target:
			app.cursor = i
			return

func handle(event: InputEvent) -> bool:
	var state: String = app.mode
	if quests.handle(self,event): return true
	if state in ["retreat","drill"]: return true
	var routes := state in ["quest","map"]
	if routes and oath: return oath.ledger.handle(oath,event)
	if not routes and state not in ["answer","story","ending","oath_end"]: return false
	var k := 0
	if event is InputEventKey and event.pressed and not event.echo: k = event.keycode
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		var click: bool = event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT: k=KEY_ESCAPE
		for key in app.clicked:
			if app.clicked[key].has_point(event.position):
				if key is int:
					app.cursor = key
					if click: pick(key)
				elif click and key=="next_day": tomorrow()
				elif click and key=="oath": begin_oath()
				elif click and key=="return_title": app._reset()
				elif click and str(key).begins_with("to_"): visit_stop(str(key).trim_prefix("to_"))
				return true
		if click and state=="story": k = KEY_ENTER
		if click and routes and not free: k=KEY_ESCAPE
	var confirm: bool = k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F]
	if state=="story":
		if confirm or k==KEY_ESCAPE: advance(k==KEY_ESCAPE)
		elif k==KEY_R: app.auto_read = not app.auto_read
	elif state=="answer":
		var n: int = page.labels.size()
		if k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
			app.cursor=posmod(app.cursor+(1 if k in [KEY_DOWN,KEY_S] else -1),n)
		elif k>=KEY_1 and k<KEY_1+n: pick(k-KEY_1)
		elif confirm: pick(app.cursor)
	elif routes:
		if k==KEY_ESCAPE or (not free and confirm) or (k==KEY_M and state=="map") or (k==KEY_J and state=="quest"):
			waiting=false
			app._change("walk")
		elif k in [KEY_TAB,KEY_J,KEY_M]:
			var focus: int = app.cursor
			app._change("quest" if state=="map" else "map")
			app.cursor = focus
		elif free:
			if k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S,KEY_A,KEY_D]:
				app.cursor=posmod(app.cursor+(1 if k in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D] else -1),Journal.PLACES.size())
			elif k>=KEY_1 and k<=KEY_9: visit_stop(Journal.PLACES[k-KEY_1][0])
			elif k==KEY_0: visit_stop("kids")
			elif confirm: visit_stop(Journal.PLACES[app.cursor][0])
	elif state=="ending":
		if k==KEY_T and not v.get("tomorrow",false): tomorrow()
		elif k==KEY_O or confirm: begin_oath()
		elif k==KEY_ESCAPE: app._reset()
	elif state=="oath_end":
		if confirm or k==KEY_ESCAPE: app._reset()
	return true
