extends RefCounted
## 第二十幕。地点、行走和按键由主控处理。事件只排入对白和一次返回动作。

const EVENTS := ["gray", "mar", "kids", "stable", "tower", "practice"]
const LEO := "莱因哈特"
const EDGAR := "埃德加"
const RIDER := "帝国骑兵"
const MAR := "玛莎"
const MEDICINE_COST := 4 # 前章 S01 药价，银币。
const REASONS := [1817,1818,1819,1820]


func begin(o) -> void:
	o.act_index = 20
	if not o.v.has("events"): o.v.events = {}
	if not o.v.has("warned"): o.v.warned = false
	if not o.v.has("medicine_conflict"): o.v.medicine_conflict = false
	if not o.v.has("confirmed_injury"): o.v.confirmed_injury = false
	if o.v.get("search_started", false):
		o.act(o.roam)
		return
	o.v.search_started = true
	o.scene("arrival")
	if o.v.get("PLAYER_REPORTED_REINHARDT", false):
		o.v.confirmed_injury = true # 1591 明说伤重，已知住处，不再拼凑搜查证据。
	else:
		# 1668 只认实际采购。捡到的面包、采集和猎物不算村中交易。
		if o.v.get("dish", "") in ["酒馆晚餐", "菜蛋饼"] or o.v.get("eggs", false):
			o.evidence("food")
	if o.v.get("isabelle_acquainted", false):
		o.say("苍鹫的目光", o.t(1637) + o.t(1639))
		o.lines("旅途手记", [1641])
	else:
		o.say("苍鹫的目光", o.x(2375) + o.x(2377))
		o.extra("旅途手记", [2379,2381])
	o.act(o.roam)


func visit(o, id: String) -> void:
	if o.act_index != 20 or o.v.get("search_departed", false): return
	o.scene("")
	if id == "trail" and o.v.warned:
		o.v.search_departed = true
		o.act(o.rescue_start)
		return
	if id == "mill" and not o.v.warned:
		_warn(o)
		return
	if id not in EVENTS or o.v.events.get(id, false):
		o.act(o.roam)
		return
	o.v.events[id] = true
	match id:
		"gray": _smith(o)
		"mar": _apothecary(o)
		"kids": _children(o)
		"stable": _stable(o)
		"tower": _tower(o)
		"practice": _practice(o)


func _warn(o) -> void:
	o.say("", o.t(1685) + o.t(1687) + o.t(1689))
	o.lines(LEO, [1693])
	o.lines("主角", [1697])
	o.lines("", [1703,1705])
	o.lines(LEO, [1709])
	o.lines("", [1711])
	o.lines(LEO, [1713])
	o.lines("莉娅", [1717])
	o.lines(LEO, [1721])
	o.lines("", [1723])
	o.lines(LEO, [1725,1727])
	var options := [1733,1734]
	if o.v.get("PLAYER_REPORTED_REINHARDT", false):
		options.append(1737)
	else:
		options.append_array([1735,1736])
	_topics(o, options)


func _topics(o, options: Array) -> void:
	var labels := []
	for id: int in options:
		labels.append(_quote(o, id))
	o.ask("村西磨坊", labels, _answer.bind(o, options))


func _quote(o, id: int) -> String:
	if id == 1734 and not o.v.get("official_charges", false):
		return o.x(2399) if o.v.get("heard_charges", false) else o.x(2407)
	var text: String = o.t(id).get_slice("（", 0).strip_edges()
	if text.begins_with("["): text = text.get_slice("]", 1).strip_edges()
	return text.trim_prefix("“").trim_suffix("”")


func _answer(i: int, o, options: Array) -> void:
	var id: int = options[i]
	o.say("主角", _quote(o, id))
	match id:
		1733: o.lines(LEO, [1745,1747,1749])
		1734:
			var official: bool = o.v.get("official_charges", false)
			if not official and not o.v.get("heard_charges", false):
				o.extra(LEO, [2415])
				o.extra("", [2417])
				o.extra(LEO, [2419])
			o.lines(LEO, [1757])
			o.lines("", [1759])
			if official:
				o.lines(LEO, [1761])
			else:
				# 保留 1761 的承认，只替换「从那些骑士嘴里听到」一句。
				o.say(LEO, o.t(1761).get_slice("。", 0) + "。" + o.x(2431))
			o.lines(LEO, [1763,1765])
		1735:
			o.lines(LEO, [1773,1775])
			o.lines("", [1777])
			o.lines(LEO, [1779])
		1736:
			o.lines(LEO, [1787,1789])
			o.lines("莉娅", [1793])
			o.lines(LEO, [1797])
			o.lines("", [1799])
			o.lines(LEO, [1801])
		1737:
			o.lines("", [1807,1809])
			o.lines(LEO, [1813])
			o.ask("告知下落的理由", REASONS, _reason.bind(o))
			return
	if 1737 in options:
		# 可以先询问，但不能跳过交代下落、说明理由和独见请求。
		options.erase(id)
		_topics(o, options)
	else:
		o.act(_warned.bind(o))


func _reason(i: int, o) -> void:
	o.v.report_reason = REASONS[i]
	o.lines("主角", [REASONS[i]])
	o.lines(LEO, [1824])
	o.lines("", [1826])
	o.lines(LEO, [1828,1830])
	o.lines("", [1832])
	o.lines(LEO, [1834])
	o.act(_warned.bind(o))


func _warned(o) -> void:
	o.v.warned = true
	if o.v.get("PLAYER_REPORTED_REINHARDT", false): o.v.private_meeting_requested = true
	o.act(o.roam)


# E01。格雷知情、参与修缮、装了内锁是三件事。私下的提醒不进证词。
func _smith(o) -> void:
	o.meet("victor")
	o.lines("", [1858])
	o.lines("维克多", [1862])
	o.lines("格雷", [1866])
	o.lines("维克多", [1870])
	var location: bool = o.v.get("grey_location", false)
	var knows: bool = location or o.v.get("GREY_KNOWS", 0)
	var supplied: bool = o.v.get("tools", false)
	if supplied:
		o.lines("格雷", [1888])
		o.lines("维克多", [1892])
		o.lines("格雷", [1896])
	elif knows and not location:
		o.extra("格雷", [1944,1946])
		o.evidence("encounter")
	else:
		o.lines("格雷", [1878,1880])
	if location or (knows and supplied):
		o.say("铁匠工坊", "维克多离开后")
		if location:
			o.lines("格雷", [1904,1906])
		else:
			o.extra("格雷", [1966])
			o.extra("", [1968])
			o.extra("格雷", [1970,1972])
	o.act(o.roam)


# E02。药材交易、曾经咨询、亲自诊治分开处理。来访不会替玛莎核实旧账。
func _apothecary(o) -> void:
	var v: Dictionary = o.v
	o.lines("", [1914])
	var discreet: bool = v.get("MARTHA_KNOWS", 0) or v.get("martha_location", false) or v.get("holy_wound", false)
	var consultation: bool = v.get("martha_patient", false) or v.get("martha_consulted", false)
	var claimed: bool = v.get("martha_lie", false)
	var verified: bool = claimed and (v.get("martha_verified", false) or v.get("martha_verified_today", false))
	if discreet:
		o.lines(MAR, [1920,1922])
		o.lines("", [1924])
		o.lines(MAR, [1926])
	elif consultation:
		o.lines(MAR, [1934,1936])
	elif claimed and not verified:
		o.extra(MAR, [1909])
		o.extra("", [1911])
		o.extra(MAR, [1913])
	else:
		o.extra(MAR, [1897])
		o.extra("", [1899])
		o.extra(MAR, [1901])
	if not discreet and not v.get("PLAYER_REPORTED_REINHARDT", false):
		# 自制、亲诊和冒领防卫队物资都没有个人购药记录。
		var purchase: bool = v.get("medicine", false) and v.get("pharmacy", false) \
				and not v.get("alchemy", false) and not claimed
		if purchase or consultation: o.evidence("medicine")
		# 1934 的求医证词与实际购药互证。
		if consultation and purchase: v.confirmed_injury = true
	# 2524 还需居民的公开证词与药师矛盾。私下核账和玩家改口都不能代替它。
	if verified and not v.get("martha_followup", false):
		o.say("药师小屋", "骑士离开后")
		o.act(_account.bind(o))
	else:
		o.act(o.roam)


func _account(o) -> void:
	o.v.martha_followup = true
	o.v.martha_suspicious = true
	if o.v.get("martha_verified_today", false):
		o.extra(MAR, [1713])
		o.extra("", [1715])
		o.extra(MAR, [1717,1719])
	else:
		o.c.extra(MAR, [741])
		o.c.extra("", [743])
		o.c.extra(MAR, [745,747])
	_payment_options(o)


func _payment_options(o, unpaid := false) -> void:
	var prompt := "药款 %d 银　·　持有 %d 银" % [MEDICINE_COST, o.v.get("silver", 0)]
	var labels := [o.x(1735),o.x(1736),o.x(1737),o.x(1738)]
	# 本章没有赊账系统。余额不足时按补稿 1814 返回另外三种回答。
	if unpaid: labels.remove_at(1)
	o.ask(prompt, labels, _settle_bill.bind(o, unpaid))


func _settle_bill(i: int, o, unpaid: bool) -> void:
	if unpaid and i > 0: i += 1
	match i:
		0:
			o.extra("主角", [1735])
			o.extra("", [1744])
			o.extra(MAR, [1748,1750])
			o.extra("主角", [1754])
			o.extra(MAR, [1758])
			o.extra("", [1760])
			o.extra(MAR, [1762])
			if not o.v.get("martha_patient", false):
				o.c.extra("主角", [779])
				o.c.extra(MAR, [783])
				o.c.extra("", [785])
				o.c.extra(MAR, [787])
			o.v.martha_patient = true
			if not o.v.get("advice", false) and not o.v.get("holy_wound", false):
				o.c.extra("主角", [801])
				o.c.extra(MAR, [810])
				o.c.extra("", [812])
				o.c.extra(MAR, [814,816])
				o.c.extra("", [818])
				o.c.extra(MAR, [820,822])
				o.v.advice = true
		1:
			o.extra("主角", [1736])
			o.extra(MAR, [1778])
			o.extra("", [1780])
			o.extra(MAR, [1782])
			if o.v.get("silver", 0) < MEDICINE_COST:
				_payment_options(o, true)
				return
			o.v.silver -= MEDICINE_COST
			o.v.martha_paid = true
			o.extra(MAR, [1790])
			o.extra("", [1792])
			o.extra(MAR, [1794,1796])
		2:
			o.extra("主角", [1737])
			o.extra(MAR, [1822])
			o.extra("", [1824])
			o.extra(MAR, [1826,1828])
		3:
			o.extra("主角", [1738])
			o.v.martha_patient = true
			o.v.martha_name = true
			o.v.martha_location = true
			o.v.MARTHA_KNOWS = 1
			o.extra("", [1843])
			o.extra(MAR, [1847])
			o.extra("", [1849])
			o.extra(MAR, [1851])
			var replies := [o.x(1857),o.x(1858)]
			# 未痊愈不代表比昨天更严重。
			if o.v.get("wound_worsened", false): replies.append(o.x(1859))
			o.ask("药师小屋", replies, _house_call.bind(o))
			return
	o.act(o.roam)


func _house_call(i: int, o) -> void:
	match i:
		0: o.extra("主角", [1857])
		1: o.extra("主角", [1858])
		2: o.extra("主角", [1859])
	# 第三句只说明伤势，未正面回答骑士在找谁。
	if i != 2: o.v.martha_pursuit = true
	o.extra(MAR, [1863])
	o.extra("", [1865])
	o.extra(MAR, [1867])
	if o.v.get("holy_wound", false):
		o.act(o.roam)
	elif o.v.get("mill_watch", false) and not o.v.get("martha_pass", false):
		o.v.martha_visit_pending = true
		o.act(o.roam)
	else:
		o.c.extra(MAR, [854,856])
		o.act(_diagnose.bind(o))


func _diagnose(o) -> void:
	o.scene("wound")
	o.c.lines(MAR, [1488,1490,1494], "wound")
	o.c.lines(LEO, [1498], "mill")
	o.c.lines(MAR, [1502], "mill")
	o.v.holy_wound = true
	o.act(o.roam)


# E03。灯光不等于亲见。S06 的完成方式、欠糖状态和孩子们的知情记录只读。
func _children(o) -> void:
	o.lines(RIDER, [1962])
	var method: int = o.v.get("ghost_method", -1)
	if method < 0 and o.v.get("CHILDREN_KNOW", 0) > 0: method = 4
	if o.v.get("candy_due", false): method = -1
	if method == 4:
		o.lines("托比", [1966])
		o.lines("艾米", [1970])
		o.lines("", [1972])
		o.lines("托比", [1976])
		o.lines(RIDER, [1980])
	else:
		o.extra("托比", [350])
		o.extra(RIDER, [354])
		o.extra("托比", [358])
		o.extra("彼得", [362])
		o.extra("艾米", [366])
		o.extra("", [368])
		o.extra("托比", [372])
		o.extra(RIDER, [376])
		o.extra("", [378])
		o.extra(RIDER, [380])
	o.ask("白帆村的孩子们", [1986,1987,1988,1989], _intervene.bind(o, method))


func _intervene(i: int, o, method: int) -> void:
	o.v.kids_intervention = 1986 + i
	match i:
		0:
			o.say("主角", _quote(o, 1986))
			if o.check("diplomacy", 5, 2 if method == 3 else 0):
				o.extra(RIDER, [408])
				o.extra("", [410])
				o.extra(RIDER, [412])
				o.extra("托比", [416])
				o.extra(RIDER, [420])
			else:
				o.extra(RIDER, [446])
				o.extra("", [448])
				o.extra(RIDER, [450,452])
				if method == 4:
					o.extra("托比", [478])
					o.extra("艾米", [482])
					o.extra("", [484])
					o.extra(RIDER, [488,490])
				else:
					o.extra("艾米", [460])
					o.extra("彼得", [464])
					o.extra("", [466])
					o.extra(RIDER, [470])
		1:
			o.extra("主角", [511])
			o.extra("托比", [515])
			o.extra("艾米", [519])
			o.extra("托比", [523])
			o.extra("彼得", [527])
			o.extra("", [529])
			o.extra("托比", [533])
			o.extra("", [537])
			o.extra(RIDER, [541])
		2:
			o.extra("主角", [561])
			if o.check("diplomacy", 5):
				o.extra("", [563])
				o.extra("托比", [567])
				o.extra("艾米", [571])
				o.extra("彼得", [575])
				o.extra("艾米", [579])
				o.extra(RIDER, [589])
				o.extra("", [591])
				o.extra(RIDER, [593])
			else:
				o.extra("托比", [607])
				o.extra("", [609])
				o.extra("艾米", [613])
				o.extra(RIDER, [617])
				o.extra("", [619])
				o.extra(RIDER, [621])
				_children_reply(o, method)
		3: _children_reply(o, method)
	o.act(o.roam)


# S3-07d。只把骑兵实际问出的地点作为线索，交涉失败的两种收束均已离场。
func _children_reply(o, method: int) -> void:
	var searching: bool = not o.v.get("PLAYER_REPORTED_REINHARDT", false)
	match method:
		0:
			o.extra("托比", [693])
			o.extra(RIDER, [697])
			o.extra("彼得", [701])
			o.extra("", [703])
			o.extra("彼得", [705])
			o.extra("", [709])
			o.extra(RIDER, [711])
		1:
			o.extra("艾米", [727])
			o.extra("托比", [731])
			o.extra(RIDER, [735])
			o.extra("托比", [739])
		2:
			o.extra(RIDER, [758])
			o.extra("", [760,762])
			o.extra("托比", [766])
			o.extra(RIDER, [770])
			o.extra("托比", [774])
			o.extra("", [776])
			o.extra("托比", [780])
			o.extra("", [782])
			o.extra(RIDER, [786])
		3:
			o.extra("托比", [804])
			o.extra(RIDER, [808])
			o.extra("", [810])
			o.extra("艾米", [814])
			o.extra(RIDER, [818])
			o.extra("艾米", [822])
			o.extra("彼得", [826])
			o.extra("", [828])
			o.extra("托比", [832])
		4:
			if searching and o.v.get("SEARCH_SUSPICION", 0) > 0:
				o.extra(RIDER, [886])
				o.extra("托比", [890])
				o.extra("艾米", [894])
				o.extra("托比", [898])
				o.extra("", [900])
				o.extra(RIDER, [904])
				o.extra("彼得", [908])
				o.extra("", [910,912])
				o.extra("彼得", [916])
				o.extra(RIDER, [920])
				o.extra("", [926])
				# 908 明确供出住户与地点。只能确认剑士，不能确认身份或伤势。
				o.v.confirmed_swordsman = true
				o.evidence("kids")
			else:
				o.extra(RIDER, [848])
				o.extra("", [850])
				o.extra("托比", [854])
				o.extra("艾米", [858])
				o.extra("彼得", [862])
				o.extra(RIDER, [866])
				o.extra("", [868])
		_:
			o.extra("托比", [648])
			o.extra("艾米", [652])
			o.extra("托比", [656])
			o.extra(RIDER, [660])
			o.extra("彼得", [664])
			o.extra(RIDER, [668])
			if searching:
				o.v.kids_testimony = true # 仅灯光及地点，门前用补稿 683。
				o.evidence("kids")


# E04。四问相互独立，每个话题与追问只用一次，不产生搜查证词。
func _stable(o) -> void:
	o.meet("edgar")
	o.v.edgar_met = true
	o.lines("", [2009])
	o.lines(EDGAR, [2013,2015])
	_squire_topics(o, [2021,2022,2023,2024])


func _squire_topics(o, options: Array) -> void:
	if options.is_empty():
		o.act(o.roam)
		return
	var labels := []
	for id: int in options:
		match id:
			306: labels.append(o.x(306))
			106: labels.append(o.x(106))
			193: labels.append(o.x(193))
			_: labels.append(id)
	labels.append("结束交谈")
	o.ask("酒馆外的马厩", labels, _squire_answer.bind(o, options))


func _squire_answer(i: int, o, options: Array) -> void:
	if i >= options.size():
		o.act(o.roam)
		return
	var id: int = options.pop_at(i)
	match id:
		2021:
			o.lines("主角", [2021])
			o.lines(EDGAR, [2030,2032])
			o.lines("", [2034])
			o.lines(EDGAR, [2036,2038])
			o.lines("主角", [2042])
			o.lines(EDGAR, [2046])
			o.lines("", [2048])
			o.lines(EDGAR, [2050,2052])
			options.append(306)
		306:
			o.extra("主角", [306])
			o.extra("", [310])
			o.extra(EDGAR, [312,314])
		2022:
			o.extra("主角", [60])
			o.extra(EDGAR, [64])
			o.extra("", [66])
			o.extra(EDGAR, [68,70])
			o.extra("主角", [74])
			o.extra(EDGAR, [78])
			o.extra("", [80])
			o.extra(EDGAR, [82,84])
			o.extra("主角", [88])
			o.extra(EDGAR, [92])
			o.extra("", [94])
			o.extra(EDGAR, [96,98])
			options.append(106)
		106:
			o.extra("主角", [106])
			o.extra(EDGAR, [110])
			o.extra("", [112])
			o.extra(EDGAR, [114,116])
		2023:
			o.extra("主角", [139])
			o.extra("", [143])
			o.extra(EDGAR, [145])
			o.extra("", [147])
			o.extra(EDGAR, [149])
			o.extra("主角", [153])
			o.extra(EDGAR, [157,159])
			o.extra("", [161])
			o.extra(EDGAR, [163,165,167])
			o.extra("主角", [171])
			o.extra(EDGAR, [175,177,179])
			o.extra("", [181])
			o.extra(EDGAR, [183,185])
			options.append(193)
		193:
			o.extra("主角", [193])
			o.extra(EDGAR, [197])
			o.extra("", [199])
			o.extra(EDGAR, [201])
		2024:
			o.extra("主角", [223])
			o.extra(EDGAR, [227])
			o.extra("", [229])
			o.extra(EDGAR, [231])
			o.extra("", [233])
			o.extra(EDGAR, [235,237])
			o.extra("", [239])
			o.extra(EDGAR, [241])
			o.ask("画像上的男人", [o.x(247),o.x(248),o.x(249),"返回话题","结束交谈"],
					_portrait.bind(o, options))
			return
	_squire_topics(o, options)


func _portrait(i: int, o, options: Array) -> void:
	match i:
		0:
			o.extra("主角", [247])
			o.extra("", [257])
			o.extra(EDGAR, [259,261,263,265])
		1:
			o.extra("主角", [248])
			o.extra(EDGAR, [273,275])
		2:
			o.extra("主角", [249])
			o.extra(EDGAR, [283])
			o.extra("", [285])
			o.extra(EDGAR, [287])
		4:
			o.act(o.roam)
			return
	_squire_topics(o, options)


func _tower(o) -> void:
	o.scene("tower")
	o.evidence("scars")
	o.say("灯塔附近", "骑兵调查　·　古代守卫身上的剑痕")
	# C1S2 回稿 330 明确从干河道绕往磨坊。不得挪用第 21 幕的血迹。
	if not o.v.get("PLAYER_REPORTED_REINHARDT", false) and o.v.get("cautious", false):
		o.evidence("tracks")
		o.say("山坡下", "骑兵调查　·　干河道旁的脚印")
	o.act(o.roam)


func _practice(o) -> void:
	# Other visits are consumed on entry. Practice is consumed on completion.
	o.v.events.erase("practice")
	o.act(o.lesson.practice.bind(o))
