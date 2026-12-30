extends RefCounted
## 第十八、十九幕。证词按原稿段号留存，只有 1591 交出地址。

const CAPTAIN := "伊莎贝尔"
const OPENING := [1358,1359,1360,1361,1362]
const TOPICS := [1498,1499,1500,1501]
const WHERE := [1429,1430,1431,1432]


func begin(o) -> void:
	o.act_index = 18
	o.scene("arrival")
	o.say("", o.t(1161) + o.t(1163) + o.t(1165))
	o.say("", o.t(1167) + o.t(1169) + o.t(1171))
	o.say("", o.t(1173) + o.t(1175))
	o.lines("托比", [1181])
	o.lines("村中农夫", [1185])
	o.lines("旅行商人", [1189])
	o.lines("村民", [1193])
	o.say("", o.t(1199) + o.t(1201) + o.t(1203))
	o.say("", o.t(1205) + o.t(1211))
	o.lines("老亨利", [1215])
	o.lines("", [1219])
	o.lines(CAPTAIN, [1221,1223])
	o.lines("", [1225])
	o.lines(CAPTAIN, [1227])
	o.say("", o.t(1233) + o.t(1235))
	o.lines("格雷", [1241])
	o.lines("", [1245])
	o.lines(CAPTAIN, [1247])
	o.lines("格雷", [1251])
	o.lines(CAPTAIN, [1255])
	o.lines("", [1259])
	o.lines(CAPTAIN, [1263])
	o.say("", o.t(1269) + o.t(1271) + o.t(1273) + o.t(1275))
	o.lines("莉娅", [1279])
	o.act(_profile.bind(o))


func _profile(o) -> void:
	o.meet("isabelle")
	o.say(o.t(1285), o.t(1287) + "\n" + o.t(1289) + "\n" + o.t(1291))
	o.say(o.t(1285), o.t(1293) + o.t(1295))
	o.act(_question.bind(o))


func _question(o) -> void:
	o.act_index = 19
	o.v.inquiry_record = []
	o.v.inquiry_additions = []
	o.v.lied = false
	o.scene("question")
	o.say("", o.t(1305) + o.t(1307))
	o.lines(CAPTAIN, [1326])
	match o.app.weapon:
		0: o.extra("", [2248])
		1, 2: o.lines("", [1328])
		_: o.extra("", [2244])
	o.lines(CAPTAIN, [1330,1332])
	o.lines("", [1338])
	o.lines(CAPTAIN, [1348,1350])
	o.ask("骑士的询问", OPENING, _opening.bind(o))


# 题签和作者括注不能作为主角对白。部分选项的文字自带引号。
func _quote(o, id: int) -> String:
	var text: String = o.t(id).get_slice("（",0).strip_edges()
	if text.begins_with("["): text = text.get_slice("]",1).strip_edges()
	return text.trim_prefix("“").trim_suffix("”")


func _say(o, id: int) -> void:
	o.v.inquiry_record.append(id)
	o.say("主角", _quote(o,id))


func _opening(i: int, o) -> void:
	var id: int = OPENING[i]
	_say(o,id)
	match id:
		1358: _admit(o)
		1359: _deny(o)
		1360:
			o.evidence("encounter")
			o.v.official_charges = true
			o.lines(CAPTAIN, [1494])
			o.ask("军事法庭的指控", TOPICS, _topic.bind(o))
		1361:
			o.lines("主角", [1555])
			o.v.aid_assurance = o.check("diplomacy",5)
			if o.v.aid_assurance: o.lines(CAPTAIN, [1561,1563])
			else: o.lines(CAPTAIN, [1571,1573])
			_continue(o,1362)
		1362: _pledge(o)


func _admit(o) -> void:
	o.evidence("encounter")
	o.lines("", [1370])
	o.lines(CAPTAIN, [1372])
	o.lines("主角", [1376])
	o.act(o.meet.bind("victor"))
	o.lines("维克多", [1380])
	o.lines(CAPTAIN, [1384])
	o.ask("古代守卫", [1390,1391], _account.bind(o))


func _account(i: int, o) -> void:
	o.v.inquiry_record.append(1390 + i)
	o.v.detailed_account = i == 0
	if o.v.detailed_account:
		o.lines("", [1399,1401,1403])
		o.lines(CAPTAIN, [1407])
		o.lines("主角", [1411])
		o.lines("", [1413])
		o.lines(CAPTAIN, [1417])
	o.lines(CAPTAIN, [1425])
	o.ask("战斗之后", [_quote(o,1429),1430,1431,1432], _where.bind(o))


func _where(i: int, o) -> void:
	var id: int = WHERE[i]
	_say(o,id)
	match id:
		1429:
			o.v.inquiry_evasion = true
			o.extra(CAPTAIN, [1633])
			o.extra("", [1635])
			o.extra(CAPTAIN, [1637,1639])
			o.ask("旅人的伤势", [o.x(1645),o.x(1646),o.x(1647),o.x(1648)], _injury.bind(o))
			return
		1430:
			_departure(o)
			return
		1431: _refuse(o)
		1432:
			_pledge(o)
			return
	_close(o)


func _injury(i: int, o) -> void:
	var id: int = [1645,1646,1647,1648][i]
	o.v.inquiry_additions.append(id)
	# 最后见面时的伤情不能证明伤员现在住在磨坊。
	o.v.injury_reply = id
	match id:
		1645:
			o.extra("主角", [1645])
			o.extra(CAPTAIN, [1656])
		1646:
			o.extra("主角", [1646])
			o.extra("", [1662])
			o.extra(CAPTAIN, [1666])
		1647:
			o.extra("主角", [1647])
			o.v.refused_location = true
			o.extra(CAPTAIN, [1674])
		1648:
			o.extra("主角", [1648])
			_pledge(o)
			return
	_close(o)


func _departure(o) -> void:
	o.v.lied = true
	o.v.departure_bluff = o.check("bluff",5)
	if o.v.departure_bluff:
		o.extra(CAPTAIN, [1493])
		o.extra("", [1495])
		o.extra(CAPTAIN, [1497])
		o.extra("维克多", [1501])
		o.extra(CAPTAIN, [1505])
		o.extra("", [1507])
		o.extra(CAPTAIN, [1509])
		_close(o)
		return
	_suspect(o)
	o.extra(CAPTAIN, [1527])
	o.extra("", [1529])
	o.extra(CAPTAIN, [1531])
	if o.v.detailed_account: o.extra(CAPTAIN, [1533])
	else: o.extra(CAPTAIN, [1539])
	o.extra(CAPTAIN, [1545])
	o.ask("旅人的去向", [o.x(1551),o.x(1552),o.x(1553)], _revise.bind(o))


func _revise(i: int, o) -> void:
	var id: int = [1551,1552,1553][i]
	o.v.inquiry_additions.append(id)
	match id:
		1551:
			o.extra("主角", [1551])
			o.evidence("contradiction")
			_refuse(o)
		1552:
			o.extra("主角", [1552])
			_pledge(o)
			return
		1553:
			o.extra("主角", [1553])
			o.extra(CAPTAIN, [1615])
	_close(o)


func _refuse(o) -> void:
	o.v.refused_location = true
	o.lines(CAPTAIN, [1440])
	o.lines("", [1442])
	o.lines(CAPTAIN, [1444,1446])


func _suspect(o) -> void:
	o.v.SEARCH_SUSPICION += 1
	o.v.ISABELLE_TRUST -= 1


func _deny(o) -> void:
	o.v.lied = true
	o.v.denial_bluff = o.check("bluff",6)
	if o.v.denial_bluff:
		o.lines(CAPTAIN, [1458])
		o.lines("", [1460])
		o.lines(CAPTAIN, [1462])
		_close(o)
		return
	_suspect(o)
	o.lines("", [1470])
	o.lines(CAPTAIN, [1472,1474])
	o.lines("", [1476])
	o.lines(CAPTAIN, [1478])
	o.ask("骑士的询问", [o.x(1571),o.x(1572),o.x(1573)], _reconsider.bind(o))


func _reconsider(i: int, o) -> void:
	o.v.denial_reply = ["recant","insist","silent"][i]
	o.v.inquiry_additions.append([1571,1572,1573][i])
	if i == 0:
		o.evidence("contradiction")
		o.extra("主角", [1571])
		o.v.inquiry_record.append(1358)
		_admit(o)
		return
	if i == 1:
		o.extra("主角", [1572])
		o.extra(CAPTAIN, [1589])
		o.extra("", [1591])
		o.extra(CAPTAIN, [1593,1615])
	else:
		o.extra("", [1601,1603,1605])
		o.extra(CAPTAIN, [1609])
	_close(o)


func _topic(i: int, o) -> void:
	_say(o,TOPICS[i])
	match i:
		0: o.lines(CAPTAIN, [1509,1511,1513])
		1:
			o.lines("", [1521])
			o.lines(CAPTAIN, [1523,1525])
		2: o.lines(CAPTAIN, [1533,1535])
		3:
			o.v.isabelle_acquainted = true
			o.lines(CAPTAIN, [1543])
			o.lines("", [1545])
			o.lines(CAPTAIN, [1547])
	_continue(o,1432)


func _continue(o, id: int) -> void:
	o.ask("骑士的询问", [id,"结束询问"], _next.bind(o,id))


func _next(i: int, o, id: int) -> void:
	if i == 0:
		_say(o,id)
		_pledge(o)
	else:
		_close(o)


func _pledge(o) -> void:
	o.lines(CAPTAIN, [1585,1587])
	o.ask("旅人的去向", [1591,1592], _confirm.bind(o))


func _confirm(i: int, o) -> void:
	_say(o,1591 + i)
	if i == 0:
		o.v.PLAYER_REPORTED_REINHARDT = true
		o.v.ESCAPE_LOCATION_KNOWN = true
		o.v.mill_watch = true
		o.v.ISABELLE_TRUST += 1
		o.evidence("encounter")
	_close(o)


func _close(o) -> void:
	o.lines(CAPTAIN, [1609])
	o.lines("", [1611])
	o.lines(CAPTAIN, [1613])
	if 1358 not in o.v.inquiry_record: o.act(o.meet.bind("victor"))
	o.lines("维克多", [1617])
	o.lines("莉娅", [1623])
	o.lines("", [1625])
	o.lines("莉娅", [1627])
	o.act(o.search_start)
