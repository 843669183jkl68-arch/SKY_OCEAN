extends RefCounted
## 22 · 一扇紧闭的门。搜查结果只在实际发生后登记。
## hidden 未定址，watched 暂缓进入，meeting 搜查后会面，pledge 主动安排会面。

const DOOR := [2548,2549,2550,2551,2552]


func begin(o) -> void:
	o.act_index = 22
	o.v.door_choices = []
	if o.v.get("PLAYER_REPORTED_REINHARDT", false):
		_arranged(o)
		return
	var clues: Dictionary = o.v.SEARCH_EVIDENCE
	# 只有干河道足迹和孩子的证词指向磨坊。修缮抵达后才看见。
	var children: bool = clues.get("kids", false) and (o.v.get("kids_testimony", false) or o.v.get("confirmed_swordsman", false))
	var place := int(clues.get("tracks", false)) + int(children)
	var other: bool = clues.get("medicine", false) or clues.get("food", false) or clues.get("contradiction", false)
	if place == 0 or (place == 1 and not other):
		_crossroads(o)
		return
	var reasons := []
	if clues.get("tracks", false): reasons.append(2520)
	if children:
		if o.v.get("confirmed_swordsman", false):
			reasons.append(2528)
		else:
			reasons.append("lights")
	if clues.get("medicine", false) and o.v.get("medicine_conflict", false):
		reasons.append(2524)
	if o.v.get("MILL_REPAIRED", 0) > 0:
		o.evidence("repair")
		reasons.append(2532)
	o.v.door_reasons = reasons.slice(0, 2)
	_investigate(o, o.v.door_reasons)


func _crossroads(o) -> void:
	o.scene("question")
	o.say("", o.t(2413) + o.t(2415) + o.t(2417))
	o.lines("伊莎贝尔", [2421])
	o.lines("主角", [2425])
	o.lines("伊莎贝尔", [2429])
	o.lines("", [2431])
	o.lines("伊莎贝尔", [2433])
	o.ask("白帆村　·　西侧岔路", [2439,2440,2441,2442], _answer.bind(o))


func _answer(i: int, o) -> void:
	o.v.isabelle_impression = 2439 + i
	o.lines("主角", [2439 + i])
	o.lines("伊莎贝尔", [2448,2450])
	o.lines("", [2452])
	o.lines("伊莎贝尔", [2454,2462,2464])
	o.act(_settle.bind(o, "hidden"))


func _investigate(o, reasons: Array) -> void:
	o.scene("mill")
	o.say("", o.t(2486) + o.t(2488) + o.t(2490))
	o.say("", o.t(2492) + o.t(2494))
	o.lines("莱因哈特", [2498])
	o.lines("", [2500])
	o.lines("莱因哈特", [2502])
	o.scene("door")
	o.say("", o.t(2508) + o.t(2510) + o.t(2512))
	for reason in reasons:
		if reason is String:
			o.extra("伊莎贝尔", [683])
		else:
			o.lines("伊莎贝尔", [reason])
	o.lines("伊莎贝尔", [2540])
	_offer(o)


func _arranged(o) -> void:
	o.scene("door")
	o.lines("伊莎贝尔", [2661])
	o.lines("", [2663])
	o.lines("伊莎贝尔", [2665])
	o.lines("维克多", [2669])
	o.lines("伊莎贝尔", [2673])
	_audience(o)


func _alone(o) -> void:
	o.lines("维克多", [2617])
	o.lines("伊莎贝尔", [2621])
	o.lines("", [2623])
	o.lines("伊莎贝尔", [2625])
	_audience(o)


func _verified(o) -> bool:
	return o.v.get("confirmed_injury", false) or o.v.get("confirmed_swordsman", false)


func _offer(o, alone_first := false) -> void:
	var options := DOOR.duplicate()
	for tried in o.v.door_choices:
		options.erase(tried)
	if o.v.has("door_law"): options.erase(2548)
	if o.v.get("mill_occupied", false): options.erase(2549)
	if alone_first: options.erase(2548)
	o.ask("磨坊门前", options.duplicate(), _reply.bind(o, options))


func _reply(i: int, o, options: Array) -> void:
	var id: int = options[i]
	o.v.door_choices.append(id)
	if id != 2552:
		var words: String = o.t(id)
		o.say("主角", words.trim_prefix("[交涉]").trim_prefix("[欺骗]").strip_edges().trim_prefix("“").trim_suffix("”"))
	match id:
		2548: _authority(o)
		2549: _bluff(o)
		2550: _alone(o)
		2551:
			o.lines("伊莎贝尔", [2633,2635])
			o.lines("", [2637])
			o.lines("伊莎贝尔", [2639])
			var refusal: String = "继续阻拦" if _verified(o) else o.x(1429)
			o.ask("磨坊门前", [2575, refusal], _refuse.bind(o))
		2552: _audience(o)


func _permit(i: int, o) -> void:
	o.v.door_permit = 2574 + i
	if i != 2: o.lines("主角", [2574 + i])
	match i:
		0: o.act(_settle.bind(o, "watched"))
		1: _alone(o)
		2: _inside(o)


# 11a. Only the player goes inside. The officer outside learns there is an
# occupant, not his identity, what he said, or what was in his satchel.
func _inside(o) -> void:
	o.v.mill_occupied = true
	o.extra("主角", [978])
	o.extra("", [982])
	o.extra("伊莎贝尔", [984,986,988])
	o.extra("维克多", [992])
	o.extra("伊莎贝尔", [996])
	o.scene("mill")
	o.extra("", [1014,1016])
	o.extra("莱因哈特", [1020,1022])
	o.extra("主角", [1026,1028])
	o.extra("莱因哈特", [1032])
	o.extra("", [1034])
	o.extra("莱因哈特", [1036])
	var choices: Array = [o.x(1042),o.x(1043),o.x(1044),o.x(1045)]
	o.ask("磨坊里的决定", choices, _consult.bind(o, choices))


func _consult(i: int, o, choices: Array) -> void:
	o.v.inside_reply = i
	o.say("主角", choices[i])
	match i:
		0:
			o.extra("莱因哈特", [1053])
			o.extra("", [1055])
			o.extra("莱因哈特", [1057])
		1: o.extra("莱因哈特", [1065,1067,1069])
		2:
			o.extra("莱因哈特", [1077,1079])
			o.extra("", [1081])
			o.extra("莱因哈特", [1083])
		3:
			o.extra("莱因哈特", [1091])
			o.extra("", [1093])
			o.extra("莱因哈特", [1095,1097])
			o.extra("", [1099])
			o.extra("莱因哈特", [1101])
	o.extra("", [1107,1109,1111])
	o.extra("莱因哈特", [1115,1117])
	o.extra("", [1119])
	o.extra("莱因哈特", [1121,1123])
	o.scene("door")
	o.extra("伊莎贝尔", [1139])
	var answers: Array = [o.x(1145),o.x(1146),o.x(1147)]
	o.ask("磨坊门前", answers, _decision.bind(o, answers))


func _decision(i: int, o, answers: Array) -> void:
	o.say("主角", answers[i])
	match i:
		0:
			o.extra("伊莎贝尔", [1155])
			_alone(o)
		1:
			o.extra("伊莎贝尔", [1169,1171])
			o.extra("", [1173])
			o.extra("伊莎贝尔", [1175])
			o.act(_settle.bind(o, "watched"))
		2:
			o.v.treatment_assured = true
			o.extra("伊莎贝尔", [1187,1189,1191])
			o.ask("磨坊门前", answers.slice(0,2), _decision.bind(o, answers))


# 11b. Henry witnesses the discussion outside. His presence does not grant
# permission, nor tell him who is in the mill.
func _authority(o) -> void:
	if o.v.has("door_law"):
		_offer(o)
		return
	o.v.door_law = o.check("law" if o.has("law") else "diplomacy", 5)
	if o.v.door_law:
		o.lines("伊莎贝尔", [2562])
		o.lines("", [2564])
		o.lines("伊莎贝尔", [2566,2568])
		o.ask("搜查许可", [2574,2575,2576], _permit.bind(o))
		return
	if _verified(o):
		o.v.mill_occupied = true
		o.extra("伊莎贝尔", [1225])
		o.extra("", [1227])
		o.extra("伊莎贝尔", [1229,1231])
		o.extra("", [1233])
		o.extra("伊莎贝尔", [1235])
	else:
		o.v.henry_witness = true
		o.extra("伊莎贝尔", [1255,1257])
		o.extra("", [1259])
		o.extra("伊莎贝尔", [1261])
		o.extra("老亨利", [1277])
		o.extra("", [1279])
		o.extra("老亨利", [1281])
		o.extra("伊莎贝尔", [1285])
		o.extra("老亨利", [1289])
		o.extra("", [1291])
		o.extra("老亨利", [1293])
	_offer(o)


# 11c. A plausible explanation cannot cancel an independent eyewitness.
func _bluff(o) -> void:
	o.v.lied = true
	o.v.door_bluff = o.check("bluff", 6)
	if not o.v.door_bluff:
		o.v.ISABELLE_TRUST -= 1
		o.v.SEARCH_SUSPICION += 1
		o.lines("伊莎贝尔", [2603,2605])
		o.lines("", [2607])
		o.lines("伊莎贝尔", [2609])
		var choices: Array = [o.x(1360),o.x(1361),o.x(1362),o.x(1363)]
		o.ask("磨坊门前", choices, _explain.bind(o, choices))
	elif _verified(o):
		o.v.mill_occupied = true
		o.extra("伊莎贝尔", [1317])
		o.extra("", [1319])
		o.extra("伊莎贝尔", [1321])
		if o.v.get("confirmed_injury", false):
			o.extra("伊莎贝尔", [1329,1331])
		else:
			o.extra("伊莎贝尔", [1339,1341])
		_offer(o)
	else:
		o.lines("", [2597])
		o.act(_settle.bind(o, "watched"))


func _explain(i: int, o, choices: Array) -> void:
	o.v.door_explanation = i
	if i != 3: o.say("主角", choices[i])
	match i:
		0:
			o.v.mill_occupied = true
			o.extra("伊莎贝尔", [1371])
			_offer(o, true)
		1:
			o.extra("伊莎贝尔", [1383,1385])
			_offer(o)
		2:
			o.extra("伊莎贝尔", [1397])
			_authority(o)
		3: _offer(o)


func _refuse(i: int, o) -> void:
	o.v.stood_ground = i == 1
	if i == 0:
		o.lines("主角", [2575])
		_alone(o)
	elif _verified(o):
		o.lines("", [2645])
		if o.v.get("MILL_REPAIRED", 0) > 1:
			o.lines("", [2647])
		_audience(o)
	else:
		o.extra("主角", [1429])
		if o.v.get("MILL_REPAIRED", 0) > 0:
			o.extra("", [1433,1435])
		o.extra("伊莎贝尔", [1437,1439])
		o.extra("维克多", [1443])
		o.extra("伊莎贝尔", [1447])
		o.extra("", [1449])
		o.extra("伊莎贝尔", [1451])
		o.act(_settle.bind(o, "watched"))


func _meet(o) -> void:
	o.v.ISABELLE_MEETING = true
	o.v.ESCAPE_LOCATION_KNOWN = true


func _settle(o, result: String) -> void:
	o.v.REINHARDT_SEARCH_RESULT = result
	o.v.mill_watch = result != "hidden"
	o.v.escort_delayed = result in ["meeting","pledge"]
	o.v.record_verification = o.v.escort_delayed
	o.v.mentor_restricted = o.v.escort_delayed
	o.v.search_complete = true
	o.act(o.legacy.begin.bind(o))


func _audience(o) -> void:
	o.act(_meet.bind(o))
	o.scene("meeting")
	o.say("", o.t(2689) + o.t(2691) + o.t(2693))
	o.say("", o.t(2695) + o.t(2697) + o.t(2699))
	o.say("", o.t(2701) + o.t(2703))
	o.lines("莱因哈特", [2709])
	o.lines("伊莎贝尔", [2713])
	o.lines("莱因哈特", [2717])
	o.lines("", [2719,2721])
	o.lines("伊莎贝尔", [2725])
	o.lines("莱因哈特", [2729])
	o.say("", o.t(2733) + o.t(2735) + o.t(2737))
	o.lines("伊莎贝尔", [2749,2751])
	o.lines("", [2753])
	o.lines("伊莎贝尔", [2755])
	o.lines("莱因哈特", [2761])
	o.lines("伊莎贝尔", [2765])
	o.lines("莱因哈特", [2769])
	o.lines("伊莎贝尔", [2773])
	o.lines("莱因哈特", [2777])
	o.lines("", [2783])
	o.lines("伊莎贝尔", [2787])
	o.lines("莱因哈特", [2791])
	o.lines("", [2795,2797,2799])
	o.lines("伊莎贝尔", [2803])
	o.lines("莱因哈特", [2807,2809])
	o.lines("", [2813])
	o.lines("伊莎贝尔", [2817])
	o.lines("莱因哈特", [2821])
	o.lines("伊莎贝尔", [2825])
	o.lines("莱因哈特", [2829])
	o.lines("伊莎贝尔", [2833])
	o.lines("", [2837])
	o.lines("莱因哈特", [2841,2843,2845])
	o.say("", o.t(2853) + o.t(2855) + o.t(2857))
	o.lines("伊莎贝尔", [2865])
	o.lines("莱因哈特", [2869])
	o.lines("伊莎贝尔", [2873,2875])
	o.lines("", [2877])
	o.lines("伊莎贝尔", [2879])
	o.lines("莱因哈特", [2883])
	o.lines("伊莎贝尔", [2887])
	o.lines("", [2891])
	o.lines("莱因哈特", [2893,2895])
	o.scene("door")
	o.say("", o.t(2913) + o.t(2915))
	var neutral := false
	if o.v.get("PLAYER_REPORTED_REINHARDT", false):
		o.lines("伊莎贝尔", [2923,2925])
	elif not o.v.get("door_bluff", true) or not o.v.get("departure_bluff", true) or not o.v.get("denial_bluff", true):
		o.lines("伊莎贝尔", [2933])
		o.lines("", [2935])
		o.lines("伊莎贝尔", [2937])
	elif 2552 in o.v.door_choices and 2549 not in o.v.door_choices:
		neutral = true
		o.extra("伊莎贝尔", [2564])
		o.extra("", [2566])
		o.extra("伊莎贝尔", [2568])
	if o.v.get("EDGAR_RESCUED", false):
		if o.v.get("sword_testimony", false):
			o.lines("伊莎贝尔", [2945])
			o.lines("", [2947])
			o.lines("伊莎贝尔", [2949])
		else:
			o.extra("伊莎贝尔", [2530,2532])
			o.extra("", [2534])
			o.extra("伊莎贝尔", [2536])
	# 中立告别时，她在 2566 已经戴好了手套。
	if neutral:
		o.say("", o.t(2955).replace("重新戴好手套，", ""))
	else:
		o.lines("", [2955])
	o.lines("", [2957,2959])
	o.act(_settle.bind(o, "pledge" if o.v.get("PLAYER_REPORTED_REINHARDT", false) else "meeting"))
