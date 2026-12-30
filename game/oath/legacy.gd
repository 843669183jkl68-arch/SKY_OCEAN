extends RefCounted
## 23 · 剑刃的另一面 / 24 · 来自东方的讯息
## 航海记录、灯语译文与下一主线分开保存。分支未亲历的内容不写回角色。

const NIGHT := {
	"hidden": "旧磨坊　·　夜",
	"watched": "旧磨坊　·　外围监视",
	"meeting": "旧磨坊　·　看管中　·　照料者获准进入",
	"pledge": "旧磨坊　·　看管中　·　照料者获准进入"
}
const RECORDS := [
	[3364,3366,3368],
	[3376,3378,3380],
	[3414,3416,3418,3420,3422,3424,3426]
]
const HEADINGS := [3362,3374,3412]
const ORDINAL := ["第一份", "第二份", "第三份"]


func begin(o) -> void:
	o.act_index = 23
	o.scene("hearth")
	o.v.night_questions = []
	o.say(NIGHT[o.v.REINHARDT_SEARCH_RESULT], o.t(2977) + o.t(2979) + o.t(2981))
	o.lines("莱因哈特", [2985])
	_questions(o)


func _passage(o, ids: Array, sep := "") -> String:
	var parts := PackedStringArray()
	for id in ids:
		parts.append(o.t(id))
	return sep.join(parts)


func _questions(o) -> void:
	var ids := [2991,2992,2993]
	if o.v.get("EDGAR_RESCUED", false):
		ids.append(2994)
	if o.v.get("ISABELLE_MEETING", false):
		ids.append(2995)
	for id in o.v.get("night_questions", []):
		ids.erase(id)
	ids.append(2996)
	var labels := []
	for id in ids:
		labels.append(_question(o, id))
	o.ask("剑刃的另一面", labels, _topic.bind(o, ids))


func _question(o, id: int) -> String:
	# The hero knows what they used in battle even when Edgar didn't see it.
	if id == 2994 and not o.v.get("used_art", false): return o.x(2495)
	var words: String = o.t(id)
	return words.trim_suffix("（会面路线）").trim_prefix("“").trim_suffix("”")


func _topic(i: int, o, ids: Array) -> void:
	var id: int = ids[i]
	o.v.night_questions.append(id)
	o.say("主角", _question(o, id))
	match id:
		2991:
			o.lines("莱因哈特", [3004])
			o.lines("", [3006])
			o.lines("莱因哈特", [3008,3010,3012])
		2992:
			o.lines("莱因哈特", [3020])
			o.lines("", [3022])
			o.lines("莱因哈特", [3024,3026])
			o.lines("主角", [3030])
			o.lines("莱因哈特", [3034])
		2993:
			o.lines("莱因哈特", [3042])
			o.lines("", [3044])
			o.lines("莱因哈特", [3046,3048])
		2994:
			o.lines("莱因哈特", [3056])
			o.lines("", [3058])
			o.lines("莱因哈特", [3060])
			var choices := [3066,3067,3068,3069]
			if not o.v.get("used_art", false): choices[3] = o.x(2510)
			o.ask("森林里的决定", choices, _motive.bind(o))
			return
		2995:
			o.lines("莱因哈特", [3123,3125])
			o.lines("", [3127])
			o.lines("莱因哈特", [3129])
		2996:
			_notebook(o)
			return
	_questions(o)


func _motive(i: int, o) -> void:
	if i == 3 and not o.v.get("used_art", false):
		o.v.rescue_motive = "试胆"
		o.v.motive_response = "提醒"
		o.extra("主角", [2510])
		o.extra("莱因哈特", [2514,2516])
		o.extra("", [2518])
		o.extra("莱因哈特", [2520])
		_questions(o)
		return
	o.v.motive_response = ["肯定", "欣慰", "告诫", "严责"][i]
	o.v.rescue_motive = ["不忍", "直觉", "好感", "试招"][i]
	o.lines("主角", [3066 + i])
	match i:
		0: o.lines("莱因哈特", [3077,3079])
		1: o.lines("莱因哈特", [3087,3089])
		2: o.lines("莱因哈特", [3097,3099,3101])
		3:
			o.lines("", [3109])
			o.lines("莱因哈特", [3111,3113,3115])
	_questions(o)


func _notebook(o) -> void:
	# 2596 replaces 3137, so the introduction to the gift only plays once.
	o.extra("莱因哈特", [2592])
	o.extra("", [2594])
	o.extra("莱因哈特", [2596])
	o.lines("", [3139,3141])
	o.lines("莱因哈特", [3143,3145])
	o.lines("", [3147])
	o.lines("莱因哈特", [3149])
	if not o.v.get("REINHARDT_NOTEBOOK", false):
		o.act(_receive.bind(o))
		o.say("获得特殊道具", "《一本破旧的剑术笔记》\n" + o.t(3161))
	o.say("一本破旧的剑术笔记", o.t(3163) + o.t(3165))
	o.say("一本破旧的剑术笔记", o.t(3167) + "\n“" + o.t(3169) + "”")
	_read(o)


func _receive(o) -> void:
	if o.v.get("REINHARDT_NOTEBOOK", false): return
	o.v.REINHARDT_NOTEBOOK = true
	o.hero.notebook = true
	o.v.notebook_stage = "初学"
	o.v.notebook_clues = {"苍鹫剑术":"尚未掌握", "战技·断流":"无法理解"}
	o.v.notebook_read = []


func _read(o) -> void:
	var labels := ["苍鹫剑术　·　尚未掌握", "战技·断流　·　无法理解", "合上笔记"]
	o.ask("导师传承　·　初学", labels, _leaf.bind(o))


func _leaf(i: int, o) -> void:
	if i < 2 and i not in o.v.notebook_read:
		o.v.notebook_read.append(i)
	match i:
		0:
			o.lines("苍鹫剑术　·　尚未掌握", [3203,3205])
			_read(o)
		1:
			o.lines("战技·断流　·　无法理解", [3215,3217,3219,3221])
			_read(o)
		2: o.ask("一本破旧的剑术笔记", [3233,3234,3235,3236], _reply.bind(o))


func _reply(i: int, o) -> void:
	o.v.notebook_reply = 3233 + i
	o.lines("主角", [3233 + i])
	match i:
		0: o.lines("莱因哈特", [3244,3246])
		1: o.lines("莱因哈特", [3254])
		2:
			o.lines("莱因哈特", [3262])
			o.lines("", [3264])
			o.lines("莱因哈特", [3266])
		3:
			o.lines("", [3272,3274])
			o.lines("莱因哈特", [3278,3280,3282])
			o.lines("", [3284])
			o.lines("莱因哈特", [3286])
			o.v.practice_repetitions = 50
	o.act(_visit.bind(o))


func _visit(o) -> void:
	o.act_index = 24
	var morning: bool = o.v.get("morning_visit", false)
	var known: bool = o.v.get("henry_knows", false)
	if morning:
		o.scene("hamlet")
		o.extra("", [2629,2631,2633,2635])
		o.extra("莉娅", [2641,2643])
		o.extra("", [2645])
		o.extra("莉娅", [2647])
	else:
		o.scene("mill_out")
		o.say("旧磨坊外　·　莉娅", o.t(3298))
		o.lines("莉娅", [3302,3304])
	o.scene("study" if morning else "signal")
	o.say("村长家", _passage(o, [3310,3312,3314]))
	o.lines("老亨利", [3320])
	o.lines("", [3322])
	if morning:
		o.extra("老亨利", [2655,2657])
		if known: o.extra("莉娅", [2665])
		else: o.extra("莉娅", [2673])
	else:
		o.lines("老亨利", [3324,3326])
		o.lines("莉娅", [3330 if known else 3338])
	o.lines("老亨利", [3344])
	o.lines("", [3346])
	o.lines("老亨利", [3348])
	_records(o, 0)


func _records(o, read: int) -> void:
	var labels := ["查看" + ORDINAL[read] if read < 3 else "查看航海图"]
	for i in read:
		labels.append("重读" + ORDINAL[i])
	o.ask("古代航海灯语记录", labels, _open_record.bind(o, read))


func _open_record(i: int, o, read: int) -> void:
	if i == 0 and read == 3:
		_map(o)
		return
	var index := read if i == 0 else i - 1
	var title: String = ORDINAL[index] + "　·　" + o.t(HEADINGS[index])
	if index == 2:
		o.say(title, _passage(o, RECORDS[index].slice(0,4)))
		o.say(title, _passage(o, RECORDS[index].slice(4)))
	else:
		o.say(title, _passage(o, RECORDS[index], "\n"))
	if i == 0:
		read += 1
		o.v.EASTERN_SIGNAL = read
		if read == 2:
			_compare(o)
	_records(o, read)


func _compare(o) -> void:
	o.lines("莉娅", [3386])
	o.lines("", [3388])
	o.lines("莉娅", [3390])
	o.lines("老亨利", [3394,3396,3398])
	o.lines("", [3400])
	o.lines("老亨利", [3402])
	o.lines("", [3406])


func _map(o) -> void:
	o.say("", _passage(o, [3432,3434,3436,3438,3440]))
	o.lines("莉娅", [3446,3448])
	o.lines("老亨利", [3454])
	o.scene("map")
	o.lines("", [3456])
	o.lines("老亨利", [3458,3460])
	o.lines("", [3462])
	o.lines("老亨利", [3464])
	o.scene("study" if o.v.get("morning_visit",false) else "signal")
	o.say("", _passage(o, [3470,3472,3474,3476]))
	o.lines("老亨利", [3480])
	o.say("", _passage(o, [3486,3492,3494,3496,3498]))
	o.lines("主角", [3504])
	o.lines("老亨利", [3508])
	o.lines("莉娅", [3512])
	o.lines("", [3514])
	o.lines("老亨利", [3516])
	o.act(_name.bind(o))
	o.say("灯语记录", _passage(o, [3522,3523,3525], "\n"))
	o.lines("老亨利", [3531,3533])
	o.lines("", [3535])
	o.lines("老亨利", [3537])
	o.scene("homecoming")
	o.say("", _passage(o, [3551,3553,3555]))
	o.say("", _passage(o, [3559,3561,3563]))
	o.act(_next.bind(o))
	o.act(o.finish)


func _name(o) -> void:
	o.v.EASTERN_SIGNAL = 4
	o.v.HOMECOMING_DISCOVERED = true


func _next(o) -> void:
	o.v.oath_complete = true
	o.v.next_quest = "迟到一千年的求救"
	var intro: String
	if o.v.get("morning_visit", false):
		intro = "\n".join([o.x(2679),o.x(2681),o.x(2683)])
	else:
		intro = _passage(o, [3575,3577,3579], "\n")
	o.v.next_journal = intro + "\n" + _passage(o, [3581,3583,3585], "\n")
