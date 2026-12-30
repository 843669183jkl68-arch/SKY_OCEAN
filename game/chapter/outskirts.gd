extends RefCounted
## P11，c.lines 取原稿物理段，c.extra 取编剧补完稿 v0.1 物理行。


func visit(c, id: String) -> void:
	match id:
		"henry": _henry(c)
		"hunter": _hunter(c)
		"forest": _forest(c)
		"kids": _kids(c)


# S04 没有海的港口。DLG21 邀请与比图，DLG22 分次取证。
func _henry(c) -> void:
	if c.v.get("port", false):
		_survey(c)
		return
	if not c.v.get("map_stage", 0):
		c.v.map_stage = 1
		c.extra("老亨利", [1385], "henry")
		c.extra("", [1387], "henry")
		c.extra("老亨利", [1389, 1391], "henry")
		c.lines("老亨利", [1680, 1682], "study")
		c.say("", "老人小心翼翼地将一张泛黄的地图铺在桌面上。", "map")
		c.lines("老亨利", [1686], "study")
		c.say("", "他愤愤不平地哼了一声。", "study")
		c.lines("老亨利", [1690], "study")
	c.say("", "地图上标记着旧世界的海岸线、航道与数座港口。", "map")
	_landmarks(c)


func _landmarks(c) -> void:
	c.ask("第一处比对　·　选取地标", ["比对如今的村路。", "比对山脉轮廓。", "暂时收起航海图。"], _compare.bind(c))


func _mismatch(c) -> void:
	if c.v.get("map_retry", false):
		c.extra("", [1421], "map")
	else:
		c.v.map_retry = true
		c.extra("老亨利", [1409], "study")
		c.extra("", [1411], "map")
		c.extra("老亨利", [1413], "map")
	_landmarks(c)


func _compare(i: int, c) -> void:
	if i == 1:
		c.ask("第二处比对　·　确认古代遗迹与白塔的位置", ["将白塔与港口最外围的引航标记重合。", "将白塔与港口主体重合。", "暂时收起航海图。"], _locate.bind(c))
	elif i == 0:
		_mismatch(c)


func _locate(i: int, c) -> void:
	if i != 0:
		if i == 1:
			_mismatch(c)
		return
	c.v.port = true
	c.v.map_stage = 2
	c.v.HISTORY_DISCOVERY += 1
	c.say("", "白帆村所在的区域，曾经是一座名为「伊斯卡尔港」的古代港口。", "map")
	c.say("", "而目前所见的白色灯塔，实际上只是港口最外围的一座引航灯塔。真正的港口主体，应当位于今天的白帆村地下。", "map")
	c.lines("老亨利", [1712], "study")
	c.say("", "老人兴奋地用手指敲着地图。", "study")
	c.lines("老亨利", [1716, 1718, 1720], "study")
	c.extra("老亨利", [1447], "study")
	c.extra("", [1449], "map")
	c.extra("老亨利", [1451, 1453], "study")
	c.say("世界知识", "已解锁阿卡迪亚帝国、古代港口文明。", "map")


func _survey(c) -> void:
	if c.v.get("port_entrance", false):
		c.say("没有海的港口", "港口遗址考证完成。地下遗迹入口待查。", "map")
		return
	c.say("古代航海图", "调查进度　·　异常地貌 %d / 3　·　界碑 %d / 1　·　拓片 %d / 1" % [c.v.get("terrain", 0), int(c.v.get("boundary", false)), int(c.v.get("rubbing", false))], "map")
	var site: String = ["村中旧井", "干涸河道", "牧场边缘的石阶", "地貌调查已完成"][c.v.get("terrain", 0)]
	c.ask("没有海的港口", [site, "寻找古代港口界碑。", "收集灯塔附近的文字拓片。", "向老亨利汇报调查结果。", "稍后再来。"], _survey_action.bind(c))


func _survey_action(i: int, c) -> void:
	match i:
		0:
			var site: int = c.v.get("terrain", 0)
			match site:
				0: c.extra("", [1463, 1465, 1467, 1469, 1471], "hamlet")
				1: c.extra("", [1481, 1483, 1485, 1487, 1489], "mill_out")
				2: c.extra("", [1499, 1501, 1503, 1505, 1507], "gate")
				_: return
			c.v.terrain = site + 1
		1:
			if not c.v.get("boundary", false):
				c.extra("", [1515, 1517, 1519, 1521], "meadow")
				if c.v.get("port", false):
					c.extra("", [1527, 1529], "map")
			c.v.boundary = true
			c.say("调查记录", "古代港口界碑已标记。", "meadow")
		2:
			if not c.v.get("rubbing", false):
				c.extra("", [1539, 1541, 1543], "altar")
			c.v.rubbing = true
			c.say("调查记录", "古代文字拓片已收集。", "altar")
		3:
			var found: int = c.v.get("terrain", 0) + int(c.v.get("boundary", false)) + int(c.v.get("rubbing", false))
			if found == 0:
				c.say("调查记录", "地貌、界碑与拓片的记录还不完整。", "map")
			elif found < 5:
				c.extra("老亨利", [1551], "study")
				c.extra("", [1553], "map")
				c.extra("老亨利", [1555], "study")
			else:
				# 沿用旧字段作为本阶段结束标记。补稿 1577 明确保留后续寻找入口。
				c.v.port_entrance = true
				c.v.HISTORY_DISCOVERY += 1
				c.extra("", [1563], "map")
				c.extra("老亨利", [1565, 1567, 1569], "study")
				c.extra("", [1571], "study")
				c.extra("老亨利", [1573], "study")
				c.extra("", [1575], "map")
				c.extra("老亨利", [1577], "study")


# S02 的陷阱与 S05 狼群线可以独立进行。
func _hunter(c) -> void:
	c.say("森林调查", "狼群迁徙与陷阱检查", "hunt")
	var returning: bool = c.v.get("wolves", false) and not c.v.get("wolf_reported", false)
	c.ask("猎人罗恩", ["回报调查结果。" if returning else "调查狼群迁徙。", "检查陷阱，换取兔肉。", "离开。"], _hunt.bind(c))


func _hunt(i: int, c) -> void:
	if i == 0:
		if c.v.get("wolves", false):
			_return_to_hunter(c)
		elif not c.v.get("trail", 0):
			if not c.v.get("wolf_offer", false):
				c.v.wolf_offer = true
				c.extra("主角", [1603], "hunt")
				c.extra("", [1607], "hunt")
				c.extra("罗恩", [1609], "hunt")
				c.extra("主角", [1613], "hunt")
				c.extra("罗恩", [1617], "hunt")
				c.lines("罗恩", [1755, 1757, 1759], "hunt")
				c.extra("主角", [1631], "hunt")
				c.extra("罗恩", [1635], "hunt")
				c.extra("", [1637], "hunt")
				c.extra("罗恩", [1639, 1641], "hunt")
			c.ask("狼群离开的地方", [c.supplement["1645"], c.supplement["1646"]], _accept_track.bind(c))
		else:
			c.say("追踪", "前往森林继续调查。", "hunt")
	elif i == 1:
		if c.v.get("traps", 0) == 2:
			c.v.traps = 3
			c.v.rabbit = true
			# 当前陷阱为固定捕获。空收版 992、996 互斥，不在本路线播放。
			c.extra("主角", [980], "hunt")
			c.extra("", [984], "hunt")
			c.extra("罗恩", [986, 1004], "hunt")
			c.say("一顿像样的晚餐", "拿到了罗恩答应给的兔肉。", "hunt")
		elif c.v.get("traps", 0) == 3:
			c.say("陷阱检查", "已经领取兔肉。", "hunt")
		else:
			if not c.v.get("traps", 0):
				c.v.traps = 1
				c.extra("主角", [960], "hunt")
				c.extra("罗恩", [964], "hunt")
				c.extra("", [966], "hunt")
				c.extra("罗恩", [968, 970], "hunt")
			c.say("陷阱检查", "去森林检查陷阱，再向罗恩换取兔肉。", "hunt")


func _accept_track(i: int, c) -> void:
	if i == 0:
		c.v.trail = 1
		c.extra("罗恩", [1652], "hunt")
	else:
		c.extra("罗恩", [1658], "hunt")


func _forest(c) -> void:
	c.say("森林", "采集材料，或调查狼群的迁徙路线。", "grove")
	c.ask("森林入口", ["采集月露草与红蓟根。", "采摘野菜。", "检查罗恩的陷阱。", "追踪狼群。", "离开。"], _gather.bind(c))


func _gather(i: int, c) -> void:
	match i:
		0:
			if c.v.get("medicine", false):
				c.say("采药", "已备妥止血药。", "grove")
				return
			# 已有旧草药时优先用背包，若被其他功能消耗则可再补齐。
			if c.app.party.grass < 1: c.app.party.grass += 1
			c.v.redroot = true
			c.say("采药", "月露草与红蓟根已备齐。", "grove")
		1:
			c.v.greens = true
			c.say("采集", "野菜 ×1", "grove")
		2:
			if not c.v.get("traps", 0):
				c.say("陷阱检查", "这是猎人罗恩的陷阱，暂时没有检查的委托。", "grove")
			elif c.v.traps < 3:
				c.v.traps = 2
				c.say("陷阱检查", "检查完成，回去找罗恩换取兔肉。", "grove")
			else: c.say("陷阱检查", "已完成委托。", "grove")
		3:
			if c.v.get("wolves", false):
				c.say("狼群离开的地方", "已完成调查。", "grove")
			elif not c.v.get("trail", 0):
				if c.v.get("wolf_offer", false):
					c.say("狼群离开的地方", "罗恩的委托尚未接下。", "grove")
				else:
					c.say("狼群离开的地方", "罗恩还不知道灯塔附近发生了什么。", "grove")
			else: _track(c)


func _track(c) -> void:
	if c.v.trail < 5:
		var step: String = ["", "调查森林入口的狼群足迹。", "搜寻被遗弃的狼穴。", "寻找狼群迁徙的原因。", "潜行调查渗出蓝色以太的通道。"][c.v.trail]
		c.ask("狼群离开的地方", [step, "暂时撤离。"], _track_step.bind(c))
	else:
		c.ask("处理受影响的魔物", ["消灭狂暴魔狼。", "消耗一瓶回复药水，驱散狼群。", "封堵以太裂口，恢复生态。", "暂时撤离。"], _resolve_wolves.bind(c))


func _track_step(i: int, c) -> void:
	if i != 0: return
	match c.v.trail:
		1:
			c.extra("", [1666, 1668, 1670, 1672], "rift")
			c.extra("莉娅", [1678], "rift")
		2:
			c.extra("", [1686, 1688, 1690, 1692, 1694], "forest")
		3:
			c.extra("", [1702, 1704, 1706, 1708], "rift")
		4:
			c.extra("", [1723, 1725, 1727, 1729, 1731, 1733], "rift")
			c.extra("莉娅", [1739, 1741], "rift")
	c.v.trail += 1
	_track(c)


func _resolve_wolves(i: int, c) -> void:
	if c.v.get("wolves", false):
		return
	match i:
		0:
			c.v.wolf_method = "fight"
			c.wolf_fight()
		1:
			if c.app.party.potions <= 0:
				c.say("药剂不足", "换用其他方法，或补充药剂后再来。", "rift")
				_track(c)
				return
			c.app.party.potions -= 1
			hunt_report(c, 1)
		2:
			hunt_report(c, 2)


# DLG24。战斗胜利回调与非战斗路线共用此处。现场只播森林反馈。
func hunt_report(c, i: int) -> void:
	var method: String = ["fight", "repel", "seal"][i]
	if c.v.get("wolf_feedback", false) or (c.v.get("wolves", false) and c.v.get("wolf_method", method) != method):
		return
	c.v.wolf_method = method
	c.v.wolves = true
	c.v.wolf_feedback = true
	match i:
		0: c.extra("", [1767, 1769, 1771, 1773], "rift")
		1: c.extra("", [1799, 1801, 1803, 1805], "rift")
		2: c.extra("", [1831, 1833, 1835, 1837, 1839, 1841], "grove")


func _return_to_hunter(c) -> void:
	if c.v.get("wolf_reported", false):
		c.say("狼群离开的地方", "裂口已封堵，生态恢复。" if c.v.wolf_method == "seal" else "受影响的魔物已处理，裂口仍在。", "hunt")
		return
	c.v.wolf_reported = true
	match c.v.wolf_method:
		"fight":
			c.extra("主角", [1781], "hunt")
			c.extra("罗恩", [1785], "hunt")
			c.extra("", [1787], "hunt")
			c.extra("罗恩", [1789, 1791], "hunt")
		"repel":
			c.extra("主角", [1813], "hunt")
			c.extra("罗恩", [1817], "hunt")
			c.extra("", [1819], "hunt")
			c.extra("罗恩", [1821, 1823], "hunt")
		"seal":
			c.extra("主角", [1849], "hunt")
			c.extra("", [1853], "hunt")
			c.extra("罗恩", [1855, 1857, 1859], "hunt")
			c.extra("", [1861], "hunt")
			c.extra("罗恩", [1863], "hunt")


# S06 磨坊里的幽灵。入住次日独立触发，不列入第一夜任务条件。
func _kids(c) -> void:
	if not c.v.get("tomorrow", false):
		c.say("磨坊里的幽灵", "入住次日开放。", "squad")
		return
	if c.v.get("ghost", false):
		c.say("磨坊里的幽灵", "已完成。", "squad")
		return
	if not c.v.get("candy_due", false):
		c.say("磨坊里的幽灵", "村中的几个孩子发现，原本废弃的磨坊里在夜晚出现了灯光。他们坚信磨坊里住着幽灵，准备带上木剑、锅盖和从教堂偷来的圣水，组织一支讨伐队。", "squad")
		c.lines("托比", [1799], "squad")
		c.lines("主角", [1803], "squad")
		c.lines("托比", [1807], "squad")
	c.ask("孩子们的讨伐队", [c.supplement["1893"], c.supplement["1941"], c.supplement["1989"],
		c.supplement["2059"], c.supplement["2158"]], _ghost.bind(c))


func _ghost(i: int, c) -> void:
	match i:
		0:
			c.extra("托比", [1897], "squad")
			c.extra("", [1899], "squad")
			c.extra("主角", [1903, 1905], "squad")
			c.extra("彼得", [1909], "squad")
			c.extra("主角", [1913], "squad")
			c.extra("", [1915], "squad")
			c.extra("艾米", [1919], "squad")
			c.extra("托比", [1923], "squad")
			c.extra("", [1925], "squad")
			c.extra("托比", [1927], "squad")
			c.extra("", [1933], "squad")
		1:
			c.extra("托比", [1945], "squad")
			c.extra("主角", [1949], "squad")
			c.extra("艾米", [1953], "squad")
			c.extra("托比", [1957], "squad")
			c.extra("彼得", [1961], "squad")
			c.extra("主角", [1965], "squad")
			c.extra("", [1969], "squad")
			c.extra("托比", [1971, 1973], "squad")
		2:
			if not c.v.get("candy_due", false):
				c.extra("", [1993, 1995], "squad")
				c.extra("托比", [1999], "squad")
				c.extra("艾米", [2003], "squad")
				c.extra("彼得", [2007], "squad")
				c.extra("托比", [2011], "squad")
				c.extra("主角", [2017], "squad")
				c.extra("", [2019], "squad")
				c.extra("艾米", [2023], "squad")
				c.extra("彼得", [2027], "squad")
				c.extra("", [2029], "squad")
				c.extra("托比", [2033], "squad")
				c.extra("", [2035], "squad")
			c.extra("托比", [2037], "squad")
			if not c.v.get("candy", false):
				c.v.candy_due = true
				c.say("糖果不足", "身上没有糖果。", "squad")
				return
			c.v.candy = false
			c.extra("托比", [2045], "squad")
		3:
			c.extra("托比", [2063], "squad")
			c.extra("主角", [2067], "squad")
			c.extra("艾米", [2071], "squad")
			c.extra("彼得", [2075], "squad")
			c.extra("托比", [2079], "squad")
			c.ask("秘密冒险据点", [c.supplement["2085"], c.supplement["2086"]], _hideout.bind(c))
			return
		4:
			c.extra("托比", [2162], "squad")
			c.extra("主角", [2166], "squad")
			c.extra("艾米", [2170], "squad")
			c.extra("主角", [2174], "squad")
			c.extra("", [2176], "squad")
			c.extra("托比", [2180], "squad")
			_teach(c)
	_finish_ghost(c, i)


func _hideout(i: int, c) -> void:
	if i == 0:
		c.extra("主角", [2094, 2096], "squad")
		c.extra("托比", [2100], "squad")
		c.extra("主角", [2104], "squad")
		c.extra("艾米", [2108], "squad")
		c.extra("托比", [2112], "squad")
	else:
		c.extra("托比", [2120], "squad")
		c.extra("彼得", [2124], "squad")
		c.extra("主角", [2128], "squad")
	c.extra("托比", [2136], "squad")
	c.extra("", [2138], "squad")
	c.extra("托比", [2140], "squad")
	_finish_ghost(c, 3)


func _finish_ghost(c, i: int) -> void:
	c.v.erase("candy_due")
	c.v.ghost = true
	c.v.ghost_method = i


func _teach(c) -> void:
	c.v.CHILDREN_KNOW = 1
	c.v.MILL_SUSPICION += 1
	c.v.village_bond = true
	c.say("", "莱因哈特已经坐在木箱上，孩子们围在他的身边。", "lesson")
	c.say("", "他正拿着一根木棍，纠正托比握剑的姿势。", "lesson")
	c.lines("莱因哈特", [1829], "lesson")
	c.lines("托比", [1833], "lesson")
	c.lines("莱因哈特", [1837,1839], "lesson")
	c.say("", "孩子们满怀期待地看着他。", "lesson")
	c.lines("莱因哈特", [1845], "lesson")
	c.say("磨坊里的幽灵", "孩子们见到了磨坊里的客人。", "lesson")
