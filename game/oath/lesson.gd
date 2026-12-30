extends RefCounted
## C1S3, acts 15–17. Paragraphs are physical Word positions, including blanks.
const Drill := preload("res://oath/drill.gd")
const Skills := preload("res://battle/skills.gd")
const Talents := preload("res://talents.gd")
const LEO := "莱因哈特"
const FEATS := ["reflex","keen","diplomacy","survival","magic"]
const FEAT_NAMES := ["战斗反射","敏锐洞察","善于交涉","乡野生存","魔力敏感"]
const FEAT_NOTES := [777,781,785,0,789]
const ART_NOTES := [550,587,624]


func begin(o) -> void:
	o.act_index = 15
	o.scene("home")
	o.lines("",[88,90,92,94,96])
	if o.v.get("used_refined",false): o.lines("",[98])
	o.lines("",[100,102])
	if o.v.get("sword_absent",false):
		o.ask("床边",["查看床边"],_sword.bind(o))
	else:
		o.ask("床边的铁剑",["调查铁剑"],_sword.bind(o))


func _sword(_i: int,o) -> void:
	# S3-01b takes precedence. Inventory and yesterday's use are independent.
	if o.v.get("sword_absent",false):
		o.extra("",[2222,2224,2226,2228])
	else:
		if o.v.get("used_refined",false):
			o.lines("",[110,112])
		else:
			o.extra("",[2200,2202,2204])
		o.lines("",[114,116])
	o.say("任务",o.t(120))
	o.lines("",[122,124,126])
	o.ask("剑与风",["前往村西白桦林"],_birch.bind(o))


func _birch(_i: int,o) -> void:
	o.scene("birch")
	o.lines("",[151,153,155,157,159,161])
	o.say("",o.t(163)+o.t(165)+o.t(167)+o.t(169))
	o.lines("",[171])
	o.lines(LEO,[177])
	o.lines("",[179])
	o.lines(LEO,[181])
	o.ask("你的回答",[187,188,189,190],_first.bind(o))


func _first(i: int,o) -> void:
	o.v.birch_reply = i
	match i:
		0:
			o.lines(LEO,[198,200])
			o.lines("",[202])
			o.lines(LEO,[204])
		1:
			o.lines(LEO,[212])
			o.lines("",[214])
			o.lines(LEO,[216])
		2:
			o.lines(LEO,[224,226])
			o.lines("",[228])
			o.lines(LEO,[230])
		3:
			o.lines(LEO,[238])
			o.lines("",[240])
			o.lines(LEO,[242])
	o.lines(LEO,[250,252])
	o.lines("",[258,260,262])
	o.lines(LEO,[266])
	o.act(_exercise.bind(o,"spar",_review.bind(o)))


func practice(o) -> void:
	var art: String = o.hero.get("sword_art","")
	if art not in Drill.ART or o.v.events.get("practice",false):
		o.act(o.roam)
		return
	_exercise(o,art,_practiced.bind(o),true)


func _practiced(result: Dictionary,o) -> void:
	if result.get("practiced",false) and not o.v.events.get("practice",false):
		o.v.events.practice = true
		o.hero.mastery = mini(100,int(o.hero.get("mastery",0))+Drill.PRACTICE_GAIN)
	o.act(o.roam)


func _exercise(o, kind: String, callback: Callable, solo := false) -> void:
	var drill := Drill.new()
	drill.name = "Drill"
	o.c.waiting = true
	o.app._change("drill")
	o.app.add_child(drill)
	# The illustrated birch scene already contains both characters.
	var sky: Texture2D = o.c._art("sense") if kind=="sense" else preload("res://art/grove.jpg")
	drill.finished.connect(_resume.bind(o,callback),CONNECT_ONE_SHOT)
	var quotes := {} if solo else {307:o.t(307),311:o.t(311),315:o.t(315),319:o.t(319)}
	drill.start(o.app,kind,sky,quotes,solo)


func _resume(result: Dictionary,o,callback: Callable) -> void:
	o.c.waiting = false
	callback.call(result)
	o.c.advance()


func _review(result: Dictionary,o) -> void:
	o.v.TRAINING_HIT = result.hit
	o.v.training_outside = result.outside
	o.v.training_style = result.style
	o.v.training_actions = result.actions
	# Only a cutting riposte can tear the shirt. A thrust stops at contact.
	o.v.training_torn = result.hit and result.actions == [4,2,0]
	if not result.hit and not result.outside: o.lines("",[325])
	o.lines("",[335])
	match result.style:
		"attack": o.lines(LEO,[341,343])
		"defense": o.lines(LEO,[349,351])
		"agile": o.lines(LEO,[357,359])
	if result.hit:
		if not o.v.training_torn:
			o.extra(LEO,[2298])
			o.extra("",[2300])
			o.extra(LEO,[2302])
		elif o.v.birch_reply!=3:
			o.extra("",[2270,2272])
			o.extra(LEO,[2276,2278])
			o.extra("",[2280])
			o.extra(LEO,[2282])
		else:
			o.lines("",[365])
			o.lines(LEO,[367,369])
			o.lines("",[371])
		if o.v.birch_reply==3: o.lines(LEO,[373])
	o.lines(LEO,[381,383])
	o.lines("",[385])
	o.lines(LEO,[387,389])
	_record(o)


func _record(o) -> void:
	var h: Dictionary = o.hero
	var names: PackedStringArray = []
	for skill in h.get("learned_skills",{}):
		if Skills.BRANCHES.has(skill): names.append(Skills.BRANCHES[skill].name)
	for talent in h.get("talents",[]):
		if talent in Talents.IDS: names.append(Talents.NAMES[Talents.IDS.find(talent)])
	o.say("角色面板","%s　·　%s　　等级 %d　　经验 %d / 30\n生命 %d / %d　　魔力 %d / %d　　攻击 %d　　防御 %d\n单手剑熟练度 %d / 100　　技能与专长　%s"%[
			h.name,h.job,h.level,h.xp,h.hp,h.max_hp,h.mp,h.max_mp,h.atk,h.def,
			h.get("mastery",0),"、".join(names) if not names.is_empty() else "—"])
	o.ask("已有能力",["边境村庄的青年","帝国军用剑术·基础","武器熟练：单手剑","继续"],_background.bind(o))


func _background(i: int,o) -> void:
	if i==3:
		_pinecone(o)
		return
	match i:
		0: o.lines("边境村庄的青年",[415])
		1: o.lines("帝国军用剑术·基础",[419,421])
		2: o.lines("武器熟练：单手剑",[425])
	_record(o)


func _pinecone(o) -> void:
	o.act_index = 16
	o.lines("",[437,439])
	o.lines(LEO,[443])
	o.ask("你的回答",[449,450,451,452],_answer.bind(o))


func _answer(i: int,o) -> void:
	o.v.pinecone = i
	match i:
		0: o.lines(LEO,[460,462])
		1: o.lines(LEO,[470,472])
		2: o.lines(LEO,[480,482])
		3:
			o.lines("",[488])
			o.lines(LEO,[492])
			o.lines("",[494])
			o.lines(LEO,[498])
			o.lines("",[500])
			o.lines(LEO,[502,504])
	o.lines(LEO,[512,514,516])
	o.lines("",[522,524,526,528,530,532])
	o.lines(LEO,[536,538])
	o.lines("重击",[550])
	o.lines("",[563,565,567,569])
	o.lines(LEO,[573,575])
	o.lines("精准突刺",[587])
	o.lines("",[600,602,604,606])
	o.lines(LEO,[610,612])
	o.lines("招架反击",[624])
	o.lines(LEO,[639])
	o.lines("",[641])
	o.lines(LEO,[643,645])
	_select_art(o)


func _select_art(o) -> void:
	var labels := []
	for i in 3:
		var tried: bool = o.v.get("tried_arts",{}).has(Drill.ART[i])
		labels.append(Drill.NAMES[i]+("　·　已试用" if tried else ""))
	o.ask("单手剑　·　选择试用",labels,_try_art.bind(o))


func _try_art(i: int,o) -> void:
	o.act(_exercise.bind(o,Drill.ART[i],_trial_end.bind(o,i)))


func _trial_end(_result: Dictionary,o,i: int) -> void:
	if not o.v.has("tried_arts"): o.v.tried_arts = {}
	o.v.tried_arts[Drill.ART[i]] = true
	o.say(Drill.NAMES[i],o.t(ART_NOTES[i]))
	o.ask("导师授艺　·　任选一式",["学习"+Drill.NAMES[i],"再试一次","返回选择"],_accept_art.bind(o,i))


func _accept_art(choice: int,o,i: int) -> void:
	if choice==2:
		_select_art(o)
		return
	if choice==1:
		_try_art(i,o)
		return
	var id: String = Drill.ART[i]
	if not o.v.get("tried_arts",{}).has(id) or o.v.get("FIRST_COMBAT_SKILL",""):
		return
	o.hero.sword_art = id
	o.v.FIRST_COMBAT_SKILL = id
	o.say("剑术","已掌握　·　"+Drill.NAMES[i])
	match i:
		0: o.lines(LEO,[676,678])
		1: o.lines(LEO,[686])
		2:
			o.lines(LEO,[694])
			o.lines("",[696])
			o.lines(LEO,[698])
	o.lines("",[706])
	o.act(_growth.bind(o))


func _growth(o) -> void:
	var h: Dictionary = o.hero
	if not o.v.get("REINHARDT_TRAINING_01",false):
		o.v.REINHARDT_TRAINING_01 = true
		# One level's experience. Keep the previous remainder and investments.
		h.level += 1
		h.atk += 3
		h.def += 1
		h.max_hp += 12
		h.max_mp += 3
		h.hp = mini(h.max_hp,maxi(1,h.hp)+12)
		h.mp = h.max_mp
		var bonus := 12 if o.v.TRAINING_HIT or o.v.training_outside else 10
		h.mastery = clampi(int(h.get("mastery",0))+bonus,0,100)
		o.say("任务",o.t(719))
		o.say("角色成长","经验 +30　　等级 %d → %d　　单手剑熟练度 %d / 100\n生命 +12　　魔力 +3　　攻击 +3　　防御 +1"%[h.level-1,h.level,h.mastery])
	o.lines(LEO,[741,743,745,747])
	_feats(o)


func _feats(o) -> void:
	o.ask("初阶专长",FEAT_NAMES,_inspect_feat.bind(o))


func _inspect_feat(i: int,o) -> void:
	var words: String = "强化追踪、采集及野外行动" if i==3 else o.t(FEAT_NOTES[i])
	o.say(FEAT_NAMES[i],words)
	o.ask("选择专长",["掌握"+FEAT_NAMES[i],"返回选择"],_accept_feat.bind(o,i))


func _accept_feat(choice: int,o,i: int) -> void:
	if choice==1:
		_feats(o)
		return
	if o.v.get("FIRST_FEAT",""): return
	o.hero.feat = FEATS[i]
	o.v.FIRST_FEAT = FEATS[i]
	o.say("初阶专长","已掌握　·　"+FEAT_NAMES[i])
	o.act(_breakfast.bind(o))


func _breakfast(o) -> void:
	o.act_index = 17
	o.scene("birch")
	o.lines("",[799,801,803])
	if o.v.get("martha_location",false) or o.v.get("MARTHA_KNOWS",0):
		o.lines("莉娅",[809])
	else:
		o.extra("莉娅",[2327,2329])
	o.lines("",[811])
	if o.v.get("rest_promised",false):
		o.lines("莉娅",[813])
	else:
		o.extra("莉娅",[2347])
		o.extra("",[2349])
		o.extra("莉娅",[2351])
	o.lines(LEO,[817])
	o.lines("莉娅",[821])
	o.lines("",[825])
	o.lines("莉娅",[829])
	o.lines("",[831,833,835,837])
	o.lines(LEO,[841])
	o.lines("莉娅",[849,851,853])
	o.lines(LEO,[857])
	o.lines("",[859])
	o.lines(LEO,[861])
	o.lines("莉娅",[865])
	o.lines(LEO,[869])
	o.lines("",[875,877,879,881,883])
	o.lines("莉娅",[887])
	o.lines(LEO,[891])
	o.lines("",[895])
	o.lines(LEO,[899,901])
	o.lines("",[903,905])
	o.lines(LEO,[907])
	o.say("知识","战气")
	o.lines(LEO,[915,917,919,921])
	o.act(_questions.bind(o))


func _questions(o) -> void:
	o.v.aura_knowledge = true
	o.ask("战气",[927,928,929,930,931],_ask.bind(o))


func _ask(i: int,o) -> void:
	match i:
		0: o.lines(LEO,[939,941,943])
		1:
			o.lines(LEO,[951,953])
			o.lines("莉娅",[957])
			o.lines(LEO,[961])
		2: o.lines(LEO,[969,971,973,975])
		3:
			o.lines(LEO,[983])
			o.lines("",[985])
			o.lines(LEO,[987,989])
		4:
			o.lines(LEO,[997,999])
			o.scene("sense")
			o.lines("",[1016,1018,1020,1022,1024,1026,1028,1030,1032,1034])
			o.lines("主角",[1040])
			o.lines(LEO,[1044])
			o.act(_exercise.bind(o,"sense",_sensed.bind(o)))
			return
	_questions(o)


func _sensed(_result: Dictionary,o) -> void:
	o.hero.sense = true
	o.v.AETHER_SENSE = true
	o.v.AURA_PROGRESS = maxi(o.v.get("AURA_PROGRESS",0),1)
	o.scene("birch")
	o.lines(LEO,[1060])
	o.lines("主角",[1064])
	o.lines(LEO,[1068,1070])
	o.lines("战士之路·初步感知",[1078,1080])
	o.lines("",[1103,1105,1107,1109,1111,1113,1115,1117])
	o.lines(LEO,[1121])
	o.lines("莉娅",[1125])
	o.lines("",[1127])
	o.lines(LEO,[1131,1133])
	o.lines("",[1135])
	o.lines(LEO,[1137])
	o.say("任务",o.t(1141))
	o.say("任务",o.t(1143))
	o.act(o.arrival)
