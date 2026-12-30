extends RefCounted
## C1S2 S01–S03。lines 引用 Word 物理段号，extra 引用编剧补完稿物理行。
## 只在 c.v 记本章任务物品。面包、月露草与药水始终走队伍背包。

const Talents := preload("res://talents.gd")
var outskirts := preload("res://chapter/outskirts.gd").new()

func visit(c, id: String) -> void:
	match id:
		"mar": _martha(c)
		"inn": _inn(c)
		"farmer": _farm(c)
		"well":
			if c.v.get("water", false):
				c.say("任务", "已备好饮水。", "hamlet")
			else:
				c.v.water = true
				c.say("任务", "饮水已备齐。", "hamlet")
				if c.v.get("ordinary_served", false):
					c.extra("莱因哈特", [1068], "hearth" if c.v.MILL_REPAIRED > 0 else "mill")
		"gray": _smith(c)
		"bench": _bench(c)
		_: outskirts.visit(c, id)


func _pay(c, price: int) -> bool:
	if c.v.get("silver", 0) < price:
		c.say("任务", "银币不足。")
		return false
	c.v.silver -= price
	return true


# S01 药师的眼睛
func _martha(c) -> void:
	# DLG11-C 必须有跨日核实事件，次日孩童支线本身不构成核实。
	if c.v.get("martha_lie", false) and c.v.get("martha_verified", false) and c.v.get("tomorrow", false) and not c.v.get("martha_followup", false):
		c.v.martha_followup = true
		c.v.martha_suspicious = true
		c.extra("玛莎", [741], "martha")
		c.extra("", [743], "martha")
		c.extra("玛莎", [745,747], "martha")
		return
	if c.v.get("medicine", false):
		if c.v.get("martha_lie", false):
			c.say("任务", "物资已领。", "martha")
		elif c.v.MARTHA_KNOWS:
			c.say("任务", "玛莎知情，已备妥治疗物资。", "martha")
		else:
			c.say("任务", "治疗物资已备妥。", "martha")
		return
	if not c.v.get("pharmacy", false):
		c.v.pharmacy = true
		c.say("药师小屋", "推开木门，一股混杂着薄荷、苦艾与干燥药草的气味迎面扑来。", "martha")
		c.say("", "玛莎正坐在窗边，用一把小刀将某种深紫色的植物根茎切成薄片。她甚至没有抬头，便开口说道。", "martha")
		# 莉娅始终同行，替换原稿中她刚刚离开的招呼。
		c.extra("玛莎", [2290], "martha")
		c.extra("", [2292], "martha")
		c.extra("玛莎", [2294], "martha")
	_pharmacy(c)


func _pharmacy(c) -> void:
	var bluff: String = "已汇报" if c.v.get("report", false) else "缺少凭据"
	c.ask("药师的眼睛　·　钱袋 %d 银" % c.v.silver, [
		"玛莎奶奶，我想买些止血药，最好是效果比较强的那种。",
		"如果有人受了剑伤，而且普通的治疗魔法对他不起作用，应该怎么办？",
		"［欺骗 · %s］格雷大叔让我来取些药，村里的防卫队需要补充物资。" % bluff,
		"［坦白］有个受了重伤的人救了我和莉娅，我们需要您的帮助。",
		"您年轻的时候，是不是见过一些很厉害的魔法师？",
		"离开药房，自行采药。"
	], _mar_reply.bind(c))


func _mar_reply(i: int, c) -> void:
	match i:
		0:
			c.extra("玛莎", [649], "martha")
			c.extra("", [651], "martha")
			c.extra("玛莎", [653], "martha")
			c.extra("", [655], "martha")
			c.extra("玛莎", [657], "martha")
			c.ask("药师小屋　·　确认购买", ["付 4 银买止血药与绷带。", "再想想。"], _buy_medicine.bind(c))
		1, 3:
			if i == 1:
				c.lines("玛莎", [1460,1462,1466], "martha")
			else:
				c.v.martha_patient = true
				c.extra("", [769], "martha")
				c.extra("玛莎", [771], "martha")
				c.extra("", [773], "martha")
				c.extra("玛莎", [775], "martha")
				c.extra("主角", [779], "martha")
				c.extra("玛莎", [783], "martha")
				c.extra("", [785], "martha")
				c.extra("玛莎", [787], "martha")
			c.ask("要告诉她多少？", ["暂时保密住处，只问怎么照顾伤员。", "完全坦白，邀请玛莎前往磨坊。", "先不说了。"], _confide.bind(c))
		2:
			if not c.v.get("report", false):
				c.v.martha_suspicious = true
				c.extra("玛莎", [713], "martha")
				c.extra("", [715], "martha")
				c.extra("玛莎", [717], "martha")
				c.extra("", [719], "martha")
				c.extra("玛莎", [721,723], "martha")
				_pharmacy(c)
				return
			c.extra("玛莎", [691], "martha")
			c.extra("", [693], "martha")
			c.extra("玛莎", [695,697], "martha")
			c.v.martha_lie = true
			c.v.medicine = true
			c.v.MILL_SUSPICION += 1
			c.say("任务", "以防卫队的名义领到了物资。", "martha")
		4:
			c.extra("玛莎", [876,878], "martha")
			c.extra("", [880], "martha")
			c.extra("玛莎", [882], "martha")
			_pharmacy(c)
		5:
			_herbs(c)
			c.say("任务", "止血药方　·　月露草、红蓟根各一份。", "martha")


func _herbs(c) -> void:
	if c.v.get("herb_recipe", false): return
	c.v.herb_recipe = true
	c.extra("莉娅", [906], "grove")
	if c.app.get("harvested"):
		c.extra("莉娅", [908], "grove")
	c.extra("", [910], "grove")
	c.extra("莉娅", [912], "grove")


func _buy_medicine(i: int, c) -> void:
	if i != 0 or not _pay(c, 4):
		_pharmacy(c)
		return
	c.v.medicine = true
	c.extra("玛莎", [669], "martha")
	c.say("任务", "已购止血药和绷带。", "martha")


func _confide(i: int, c) -> void:
	if i == 0:
		c.v.martha_patient = true
		c.v.advice = true
		c.extra("主角", [801], "martha")
		c.extra("玛莎", [810], "martha")
		c.extra("", [812], "martha")
		c.extra("玛莎", [814,816], "martha")
		c.extra("", [818], "martha")
		c.extra("玛莎", [820,822], "martha")
		c.say("任务", "记下了玛莎的嘱咐，伤员的身份仍是秘密。", "martha")
	if i != 1:
		_pharmacy(c)
		return
	c.v.martha_patient = true
	c.v.martha_name = true
	c.v.martha_location = true
	c.v.martha_pursuit = true
	c.extra("主角", [802], "martha")
	c.extra("玛莎", [838], "martha")
	c.extra("", [840], "martha")
	c.extra("玛莎", [842], "martha")
	c.extra("主角", [846], "martha")
	c.extra("玛莎", [850], "martha")
	c.extra("", [852], "martha")
	c.extra("玛莎", [854,856], "martha")
	c.say("任务", "玛莎已抵达磨坊，检查伤口。", "mill")
	c.act(_diagnose.bind(c))
	c.lines("玛莎", [1488,1490,1494], "wound")
	c.lines("莱因哈特", [1498], "mill")
	c.lines("玛莎", [1502], "mill")
	c.say("任务", "玛莎成为知情者。发现线索　·　莱因哈特的伤口来自神圣力量。", "mill")


func _diagnose(c) -> void:
	c.v.MARTHA_KNOWS = 1
	c.v.holy_wound = true
	c.v.medicine = true


# S02 一顿像样的晚餐
func _inn(c) -> void:
	c.say("任务", "酒馆　·　贝莎", "tavern")
	c.ask("白帆村酒馆　·　钱袋 %d 银" % c.v.silver, [
		"带一份面包、炖肉和啤酒去磨坊。　3 银",
		"买一小包糖果。　1 银",
		"先离开。"
	], _order.bind(c))


func _order(i: int, c) -> void:
	if i == 0:
		if c.v.get("meal", false):
			c.say("任务", "晚餐已经备齐。", "tavern")
		elif _pay(c, 3):
			c.lines("贝莎", [1534,1538,1540], "tavern")
			_serve(c, "酒馆晚餐")
	elif i == 1:
		if c.v.get("candy", false):
			c.say("任务", "已购买糖果。", "tavern")
		elif _pay(c, 1):
			c.v.candy = true
			c.say("任务", "糖果 +1", "tavern")


func _farm(c) -> void:
	if c.v.get("meal", false) or c.v.get("eggs", false):
		c.say("任务", "无需再购食材。", "hamlet")
		return
	if not c.v.get("farmer_greeted", false):
		c.v.farmer_greeted = true
		c.extra("主角", [1024], "hamlet")
		c.extra("农户", [1028], "hamlet")
		c.extra("", [1030], "hamlet")
		c.extra("农户", [1032], "hamlet")
	c.ask("农舍　·　钱袋 %d 银" % c.v.silver, ["买蔬菜和鸡蛋，回磨坊下锅。　2 银", "晚点再来。"], _buy_food.bind(c))


func _buy_food(i: int, c) -> void:
	if i == 0 and _pay(c, 2):
		c.v.eggs = true
		c.say("任务", "蔬菜和鸡蛋已装好。", "hamlet")


func _serve(c, dish: String) -> void:
	c.v.meal = true
	c.v.dish = dish
	var room := "hearth" if c.v.MILL_REPAIRED > 0 else "mill"
	if c.v.get("stew", false):
		c.say("", "男人接过木碗，尝了一口。", room)
		c.say("", "他原本似乎还准备说些什么，但最终只是低下头，安安静静地将整碗食物吃完。", room)
		c.lines("莱因哈特", [1554,1556,1558], room)
		c.say("", "他将空碗递还给你。", room)
		c.lines("莱因哈特", [1562], room)
		c.v.LEO_TRUST += 1
		c.say("任务", "莱因哈特信任度提升。解锁料理　·　边境猎人炖肉", room)
	else:
		c.v.ordinary_served = true
		c.extra("莱因哈特", [1052], room)
		c.extra("", [1054], room)
		c.extra("莱因哈特", [1056,1058], room)
		c.say("任务", "已备晚餐　·　" + dish, room)
	if not c.v.get("water", false):
		c.say("任务", "水罐还是空的。", room)


func _cook(c) -> void:
	if c.v.get("meal", false):
		c.say("任务", "晚餐已经备齐。", "mill")
		return
	c.ask("磨坊的灶台", ["兔肉和野菜炖一锅。", "用农户的菜和鸡蛋煎饼。", "煮一碗野菜汤。", "烤熟兔肉。", "送出背包里的面包。", "等会儿再来。"], _recipe.bind(c))


func _recipe(i: int, c) -> void:
	match i:
		0, 2, 3:
			if i != 2 and not c.v.get("rabbit", false):
				c.say("任务", "还缺一份兔肉。", "mill")
				return
			if i != 3 and not c.v.get("greens", false):
				c.say("任务", "还缺一份野菜。", "mill")
				return
			if i != 2: c.v.rabbit = false
			if i != 3: c.v.greens = false
			if i == 0:
				c.v.stew = true
		1:
			if not c.v.get("eggs", false):
				c.say("任务", "还缺蔬菜和鸡蛋。", "mill")
				return
			c.v.eggs = false
		4:
			if c.app.party.bread <= 0:
				c.say("任务", "背包中没有面包。", "mill")
				return
			c.app.party.bread -= 1
		_: return
	_serve(c, ["边境猎人炖肉", "菜蛋饼", "野菜汤", "烤兔肉", "面包"][i])


# S03 格雷的旧钉锤。亲眼见过莱因哈特的格雷不会因主角改口而失忆。
func _smith(c) -> void:
	if c.v.get("tools", false):
		c.say("任务", "已完成锻造。", "forge")
		return
	var reported: bool = c.v.get("report", false)
	if c.v.get("grey_location", false):
		if not reported:
			c.extra("格雷", [522], "forge")
			c.extra("", [524], "forge")
			c.extra("格雷", [526,528], "forge")
			c.ask("补充汇报", [c.supplement["532"], c.supplement["533"]], _shelter_report.bind(c))
			return
		if not c.v.get("grey_revisit", false):
			c.extra("格雷", [500], "forge")
			c.extra("", [502], "forge")
			c.extra("格雷", [504], "forge")
	elif c.v.GREY_KNOWS:
		if not reported:
			c.extra("格雷", [549,551], "forge")
		elif not c.v.get("grey_revisit", false):
			c.extra("格雷", [557,559], "forge")
	elif not reported:
		c.lines("格雷", [1588,1590,1594], "forge")
	if reported:
		c.v.grey_revisit = true
		_tools(c)
	else:
		_report(c)


func _report(c) -> void:
	var clue := "缺少古代知识"
	if c.v.HISTORY_DISCOVERY > 0: clue = "有历史线索"
	elif Talents.known(Talents.hero(c),"bluff"): clue = "巧言应对"
	elif Talents.known(Talents.hero(c),"ancient"): clue = "古代知识"
	var options := ["照实说，包括救下我们的人和他的去向。", "说起剑士的战斗，省略他去了哪儿。", "只讲魔狼和灯塔。"]
	if not c.v.get("grey_suspicious", false):
		options.append("［欺骗 · %s］守卫追到半途自己停了。" % clue)
	c.ask("向格雷汇报", options, _tell.bind(c))


func _shelter_report(i: int, c) -> void:
	c.v.report = true
	c.v.grey_report = i
	_sever(c, i == 0)
	_tools(c)


func _sever(c, detailed: bool) -> void:
	if c.v.get("grey_sever", false): return
	if detailed:
		c.v.grey_sever = true
		c.lines("格雷", [1613,1615], "forge")
		c.lines("主角", [1619], "forge")
		c.lines("格雷", [1623,1627,1629,1633], "forge")
	else:
		c.extra("格雷", [1102], "forge")
		c.extra("", [1104], "forge")
		c.extra("格雷", [1106], "forge")


func _tell(i: int, c) -> void:
	if i == 3 and not Talents.check(c,"bluff",c.v.HISTORY_DISCOVERY > 0):
		c.v.grey_suspicious = true
		c.extra("格雷", [1164], "forge")
		c.extra("", [1166], "forge")
		c.extra("格雷", [1168,1170], "forge")
		_report(c)
		return
	c.v.report = true
	c.v.grey_report = i
	match i:
		0, 1:
			c.v.GREY_KNOWS = 1
			if i == 0: c.v.grey_location = true
			_sever(c, true)
		2:
			c.extra("格雷", [1122], "forge")
			c.extra("", [1124], "forge")
			c.extra("格雷", [1126,1128], "forge")
			c.extra("", [1130], "forge")
			c.extra("格雷", [1132], "forge")
		3:
			c.extra("格雷", [1146], "forge")
			c.extra("", [1148], "forge")
			c.extra("格雷", [1150,1152], "forge")
			c.extra("", [1154], "forge")
			c.extra("格雷", [1156], "forge")
	_tools(c)


func _tools(c) -> void:
	if c.v.get("hammer", false):
		_forge(c)
		return
	if c.v.get("grey_location", false):
		c.extra("格雷", [577], "forge")
		c.extra("", [579], "forge")
		c.extra("格雷", [581], "forge")
		_forge(c)
		return
	c.lines("格雷", [1641], "forge")
	c.ask("借修磨坊的工具", ["我想把那里整理成以后冒险时使用的据点。", "我和莉娅想在那里练习药剂制作。", "帮我这一次吧，格雷大叔，等事情结束我一定告诉你原因。", "其实，那位剑士现在就住在那里。"], _borrow.bind(c))


func _borrow(i: int, c) -> void:
	c.v.tool_reason = i
	match i:
		0:
			c.extra("格雷", [1195], "forge")
			c.extra("", [1197], "forge")
			c.extra("格雷", [1199,1201], "forge")
		1:
			c.extra("格雷", [1209], "forge")
			c.extra("", [1211], "forge")
			c.extra("格雷", [1213,1215], "forge")
		2:
			c.extra("", [1223], "forge")
			c.extra("格雷", [1225,1227], "forge")
			c.extra("", [1229], "forge")
			c.extra("格雷", [1231], "forge")
		3:
			if c.v.GREY_KNOWS: c.extra("主角", [1241], "forge")
			else: c.extra("主角", [1247], "forge")
			c.v.GREY_KNOWS = 1
			c.v.grey_location = true
			c.extra("", [1251], "forge")
			c.extra("格雷", [1253,1255], "forge")
			c.extra("", [1257], "forge")
			c.extra("格雷", [1259], "forge")
	_forge(c)


func _forge(c) -> void:
	if not c.v.get("hammer", false):
		c.v.hammer = true
		# 只记挡板资格，实际交付在修锁教学后。
		c.v.brace = c.v.get("grey_location", false)
		c.extra("", [1282], "forge")
		c.extra("格雷", [1288,1290], "forge")
		c.extra("", [1292], "forge")
		c.extra("格雷", [1294], "forge")
	c.ask("格雷的旧钉锤　·　制钉与修锁", ["趁铁通红锤尖、镦出钉帽，再依照示范修锁。", "先把铁放凉，直接锤尖。", "稍后再来。"], _nails.bind(c))


func _nails(i: int, c) -> void:
	if i == 1:
		c.say("任务", "铁条已经冷透，钉尖没能成形。", "forge")
		_forge(c)
	elif i == 0:
		c.extra("", [1308], "forge")
		c.extra("格雷", [1310,1312,1320,1322], "forge")
		c.extra("", [1324], "forge")
		c.extra("格雷", [1326], "forge")
		c.say("装备修理", "更换损坏的零件，按原顺序装回锁舌与锁芯。门锁修复完成。", "forge")
		c.extra("格雷", [1334,1336], "forge")
		if c.v.get("brace", false):
			c.extra("", [1346], "forge")
			c.extra("格雷", [1350], "forge")
			c.extra("", [1352], "forge")
			c.extra("格雷", [1354], "forge")
			c.extra("", [1356], "forge")
			c.extra("格雷", [1358], "forge")
		c.act(_deliver.bind(c))
		c.say("任务", "获得钉锤、木板、铁钉、门锁和铰链。解锁基础锻造与装备修理。" + ("另获内锁挡板。" if c.v.brace else ""), "forge")


func _deliver(c) -> void:
	c.v.tools = true
	c.v.smithing = true
	c.v.equipment_repair = true


func _bench(c) -> void:
	var room := "hearth" if c.v.MILL_REPAIRED > 0 else "mill"
	var parts: PackedStringArray = []
	for key in ["redroot", "greens", "eggs", "rabbit", "tools"]:
		if c.v.get(key, false):
			parts.append({"redroot":"红蓟根", "greens":"野菜", "eggs":"菜蛋", "rabbit":"兔肉", "tools":"钉锤"}[key])
	parts.append("月露草 ×%d" % c.app.party.grass)
	c.say("磨坊工作台", "手边的材料　·　" + "、".join(parts), room)
	c.ask("磨坊里的客人", ["修理门窗和门锁。", "用月露草和红蓟根调止血药。", "做饭，或送出背包里的面包。", "检查伤势。", "离开工作台。"], _work.bind(c))


func _work(i: int, c) -> void:
	match i:
		0:
			if c.v.MILL_REPAIRED > 0:
				c.say("任务", "门窗已修缮。", "hearth")
			elif not c.v.get("tools", false):
				c.say("任务", "木板、铁钉和铰链还没备齐。", "mill")
			else:
				c.ask("修复门窗与门锁", ["垫正门框，锉平锁舌，试着从里面锁住。", "先留着，回头再修。"], _lock.bind(c))
		1:
			if c.v.get("medicine", false):
				c.say("任务", "药物已经备妥。", "mill")
			elif not c.v.get("redroot", false) or c.app.party.grass < 1:
				_herbs(c)
				if c.v.get("redroot", false) or c.app.party.grass > 0:
					c.extra("莉娅", [920], "mill")
				c.say("任务", "止血药还缺材料。药方上写着月露草和红蓟根各一份。", "mill")
			else:
				c.extra("", [928], "mill")
				c.extra("莉娅", [930,932,934], "mill")
				c.app.party.grass -= 1
				c.v.redroot = false
				c.v.medicine = true
				c.v.alchemy = true
				c.say("任务", "消耗月露草和红蓟根各一份，获得止血药。解锁基础炼金。", "mill")
		2: _cook(c)
		3:
			c.say("伤势", "已确认圣痕灼伤。" if c.v.MARTHA_KNOWS else "金色纹路，治疗魔法无效。", "wound")


func _lock(i: int, c) -> void:
	if i != 0: return
	var extra: bool = c.v.get("brace", false)
	c.v.MILL_REPAIRED = 2 if extra else 1
	c.v.MILL_SUSPICION = maxi(0, c.v.MILL_SUSPICION - c.v.MILL_REPAIRED)
	c.say("磨坊修缮", "门窗和门锁已修复。" + ("已装内锁挡板。" if extra else ""), "hearth")
