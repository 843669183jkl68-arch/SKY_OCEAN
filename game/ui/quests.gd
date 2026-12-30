extends RefCounted
## P19 · 手记只读已发生的事件。目标使用主控的交互点，不把剧情中提到的地点当坐标。
const Journal := preload("res://chapter/journal.gd")
const UI := preload("res://ui/nautical.gd")
const GOLD := Journal.GOLD
const PAPER := Journal.IVORY
const MINT := Journal.MINT
const DUST := Color("cacedb")
const SEA := Color("a3dff7")
const FAINT := Color("e8d6af57")
const ROWS := 8
var preview := false
var selected := ""
var following := ""
var _chapter_act := -1
var _traps := 0
var _heading := ""
var _goal := ""
var _from := ""
var _cursor := 0
var _offset := 0
var _focus := false
var _before := {}


static func _entry(id: String, title: String, state: String, source: String, story: String,
		progress: Array, task := "", target := "", where := "") -> Dictionary:
	return {"id":id,"title":title,"state":state,"source":source,"story":story,
		"progress":progress,"task":task,"target":target,"where":where}


func entries(c) -> Array:
	var v: Dictionary = c.v
	var book := []
	if c.oath: _oath(c,book)
	if c.free or c.oath or v.get("mentor",false):
		var past: bool = c.oath != null or v.get("tomorrow",false) or v.get("mentor",false)
		var steps := Journal._steps(c)
		var done := 0
		var rows := []
		for step in steps:
			if step[1]: done += 1
			rows.append([step[1],step[0] + "　" + step[2]])
		book.append(_entry("care","磨坊里的客人","已完成" if past else "主线",
				"村西磨坊　·　莱因哈特","伤员在磨坊休养。入夜前的准备已完成 %d / 6 项。" % done, rows,
				"" if past else ("入夜，与莱因哈特交谈" if c.ready() else "备齐照护物资，修好磨坊门窗"),
				"mill" if c.ready() and not past else "", "村西磨坊" if c.ready() else "各项筹备可分别查看"))
		if v.get("ghost",false) or (v.get("tomorrow",false) and not c.oath) or v.get("candy_due",false):
			var completed: bool = v.get("ghost",false)
			book.append(_entry("ghost","磨坊里的幽灵","已完成" if completed else "进行中",
					"磨坊外　·　村中孩童","孩子们见到夜里的灯光，想知道旧磨坊里发生了什么。",
					[[completed,"孩子们的疑问已解决" if completed else ("糖果待交" if v.get("candy_due",false) else "与孩子们交谈")]],
					"" if completed else "与托比、艾米和彼得交谈","" if completed else "kids","村西磨坊外"))
		if v.get("map_stage",0) > 0 or v.get("port",false):
			book.append(_port(v))
		if v.get("wolf_offer",false) or v.get("trail",0) or v.get("wolves",false):
			book.append(_wolves(v))
		var traps: int = v.get("traps",0)
		if traps:
			book.append(_entry("traps","检查猎人陷阱","已完成" if traps >= 3 else "进行中",
					"东村口　·　猎人罗恩","罗恩请我查看林中的陷阱，事后会给我一份兔肉。",
					[[traps>=2,"检查陷阱"],[traps>=3,"向罗恩交差，领取兔肉"]],
					["","查看罗恩的陷阱","回报陷阱情况",""][traps],
					["","forest","hunter",""][traps],"村东林地" if traps == 1 else "东村口"))
		_supplies(c,book)
	else:
		var seen: bool = v.get("talked",false)
		book.append(_entry("tower","老灯塔的麻烦","主线","旧灯塔　·　战斗之后",
				"结晶上散出的蓝光，沿地面流向布满藤蔓的石台。" if seen else "塔门前的魔狼已经倒下，它身上的结晶还在发光。",
				[[true,"击败魔狼"],[seen,"与莉娅交谈"]],"沿着蓝光调查石台" if seen else "查看魔狼身上的结晶","","旧灯塔"))
	_lore(c,book)
	for entry in book:
		if entry.target == "": continue
		# 第 20 幕的孩子、药房等与昨天共用坐标，事件互不相通。
		if c.oath and (entry.id != "search" or c.oath.act_index != 20 or entry.target not in c.oath.destinations()):
			entry.target = ""
			if entry.state in ["进行中","待汇报"]: entry.state = "暂缓"
			entry.where += "　·　本阶段暂不可前往"
	return book


static func _port(v: Dictionary) -> Dictionary:
	if not v.get("port",false):
		return _entry("port","没有海的港口","进行中","村长老亨利　·　古代航海图",
				"老亨利出示了一张旧航海图，上面画着海岸、航道和港口。他想弄清白塔原来的位置。",
				[[true,"查看老亨利的航海图"],[false,"对照图上的地标与今天的白帆村"]],
				"继续比对航海图","henry","村井东南　·　找老亨利比图")
	var n: int = v.get("terrain",0)
	var boundary: bool = v.get("boundary",false)
	var rubbing: bool = v.get("rubbing",false)
	var complete: bool = v.get("port_entrance",false)
	var count := n + int(boundary) + int(rubbing)
	var task := "向老亨利汇报五处调查结果"
	if n < 3: task = "调查遗迹　·　" + ["村中旧井","干涸河道","牧场边缘的石阶"][n]
	elif not boundary: task = "寻找古代港口界碑"
	elif not rubbing: task = "收集灯塔附近的文字拓片"
	var where := "村井东南　·　找老亨利展开航海图"
	if complete:
		task = "后续未开放　·　寻找地下遗迹入口"
		where = "老亨利正在研究余下的文字"
	return _entry("port","没有海的港口","已完成" if complete else ("待汇报" if count == 5 else "进行中"),
			"老亨利　·　航海图比对　　取证 %d / 5" % count,
			"老亨利出示的航海图显示，白塔是伊斯卡尔港的引航灯塔。港区可能埋在村下。拓片是纸上拓印的铭文，无需交魔力碎屑。",
			[[n>=1,"村中旧井"],[n>=2,"干涸河道"],[n>=3,"牧场边缘的石阶"],
			[boundary,"田埂旁的古代港口界碑"],[rubbing,"灯塔附近的古文字拓片"],[complete,"向老亨利汇报"]],
			task,"" if complete else "henry",where)


static func _wolves(v: Dictionary) -> Dictionary:
	var n: int = v.get("trail",0)
	var resolved: bool = v.get("wolves",false)
	var reported: bool = v.get("wolf_reported",false)
	var story := "狼群离开了栖息地，向村庄迁徙。罗恩担心林子深处出了事，想查清它们从哪里逃来。"
	var detail := "听罗恩讲述狼群迁徙"
	if n >= 2: detail = "成狼和幼狼的足迹都指向森林外"
	if n >= 3: detail = "狼穴里的蓝色结晶与灯塔魔狼身上的相似"
	if n >= 4: detail = "林中结晶越来越多，草木也异常茂盛"
	if n >= 5: detail = "地下通道破裂，以太从深处渗出"
	var action: String = ["听取罗恩的委托","查看森林入口的狼群足迹","搜寻被遗弃的狼穴",
			"调查狼群迁徙的原因","调查林中通道","处理受影响的魔物"][n]
	var state := "暂缓" if n == 0 else "进行中"
	if n == 0: action = "向罗恩确认是否接受委托"
	if resolved:
		detail = {"fight":"狂暴魔狼已消灭，裂口仍在","repel":"狼群暂时散去，裂口仍在",
				"seal":"以太裂口已封堵"}.get(v.get("wolf_method",""),"已处理受影响的魔物")
		action = "" if reported else "向罗恩汇报调查结果"
		state = "已完成" if reported else "待汇报"
	var forest := n > 0 and not resolved
	var progress := [[true,detail],[n>0,"接受罗恩的委托"]]
	if n>0: progress.append([n>=5,"林中追踪　%d / 4" % (n-1)])
	if n>=5: progress.append([resolved,"处理受影响的魔物"])
	if resolved: progress.append([reported,"回报猎人罗恩"])
	return _entry("wolves","狼群离开的地方",state,"东村口　·　猎人罗恩",story,progress,
			action,"" if reported else ("forest" if forest else "hunter"),
			"村东林地　·　森林入口的「追踪狼群」" if forest else "东村口　·　猎人罗恩")


static func _supplies(c, book: Array) -> void:
	var v: Dictionary = c.v
	var steps := Journal._steps(c)
	var ready: bool = steps[0][1]
	var medic := "mar"
	if v.get("redroot",false) and c.app.party.grass > 0: medic = "mill"
	elif v.get("herb_recipe",false) or v.silver < 4: medic = "forest"
	var herbs: String = steps[0][3]
	var notes := [[ready,steps[0][2]]]
	if herbs != "": notes.append([true,herbs])
	if v.get("holy_wound",false): notes.append([true,"玛莎已检查伤口"])
	if v.get("martha_paid",false): notes.append([true,"已向玛莎结清药款"])
	book.append(_entry("medicine","药师的眼睛","已完成" if ready else "筹备",
			"风车街药房　·　玛莎","莱因哈特有伤在身，需要止血药和绷带。药房的药价为 4 银。",notes,
			"" if ready else "备妥治疗物资","" if ready else medic,Journal._title(medic)))
	var dinner: bool = steps[1][1]
	var water: bool = steps[2][1]
	var meal := "" if dinner else ("mill" if v.get("eggs",false) or v.get("greens",false) or v.get("rabbit",false) else "inn")
	if meal == "inn" and v.silver < 3: meal = "mill" if c.app.party.bread > 0 else "forest"
	var provisions := [[dinner,steps[1][2]],[water,steps[2][2]]]
	if steps[1][3] != "": provisions.append([true,steps[1][3]])
	if dinner and not water: meal = "well"
	book.append(_entry("meal","一顿像样的晚餐","已完成" if dinner and water else "筹备",
			"村西磨坊　·　照护","伤员还需要晚餐和饮水。酒馆的晚餐卖 3 银，农户的菜蛋卖 2 银。",provisions,
			"取饮用水" if dinner and not water else ("备好晚餐" if not dinner else ""),meal,Journal._title(meal)))
	var repaired: bool = steps[5][1]
	var work := [[steps[3][1],steps[3][2]],[steps[4][1],steps[4][2]],[repaired,steps[5][2]]]
	var tools: bool = steps[4][1]
	book.append(_entry("hammer","格雷的旧钉锤","已完成" if repaired else "筹备",
			"铁匠工坊　·　格雷","格雷在等灯塔的消息。磨坊的门窗也需要修补。",work,
			"" if repaired else ("修好磨坊的门窗" if tools else ("借用修缮工具" if steps[3][1] else "向格雷汇报灯塔的情况")),
			"" if repaired else ("mill" if tools else "gray"),"村西磨坊" if tools else "北街铁匠工坊"))


func _lore(c, book: Array) -> void:
	var v: Dictionary = c.v
	var port: bool = v.get("port",false)
	var log_read: bool = v.get("EASTERN_SIGNAL",0) >= 1
	# HISTORY_DISCOVERY 还包括 S04 的两次加点，不能直接当成石台成功。
	var altar: bool = v.get("HISTORY_DISCOVERY",0) > int(port) + int(v.get("port_entrance",false))
	var records := []
	if not preview: records.append([true,"石拱门下，莉娅转述了村长的旧港传闻"])
	if c.app.field.inspected.has("anchor"): records.append([true,"旧港遗迹的铁锚上刻着古代文字"])
	if v.get("carving",false): records.append([true,"古代石台上刻着驶入港口的船只"])
	if altar: records.append([true,"石台铭文　·　船只、准许通行、守卫"])
	if port: records.append([true,"老亨利的旧航海图　·　伊斯卡尔港"])
	if log_read: records.append([true,"村长家的第一份灯语记录　·　伊斯卡尔港"])
	if not records.is_empty():
		var title := "伊斯卡尔港" if port or log_read else "古代港口"
		var source := "老亨利的灯语记录" if log_read else ("古代航海图" if port else "白帆村与旧灯塔")
		var story := "据老亨利说，这一带曾有一座港口，远方的船只在塔下停靠。"
		if port or log_read: story = "旧灯塔曾为伊斯卡尔港引航。"
		elif altar: story = "石台上有几个熟悉的符号。老亨利曾在一本古老的游记里讲过它们的含义。"
		elif preview: story = "在旧灯塔周围发现了古代航海的痕迹。"
		var known := port or log_read or altar
		var visit: bool = c.free and not c.oath and not v.get("map_stage",0)
		book.append(_entry("history",title,"已获知" if known else "传闻",source,story,records,
				"向老亨利打听旧港" if visit else "","henry" if visit else "","村井东南　·　村长老亨利"))
	var shards: int = c.app.party.get("shards",0)
	var receipts := [[true,"预设前情带入　×1" if preview else "山丘小路　·　史莱姆战后获得 ×1"]]
	if v.get("loot",false): receipts.append([true,"灯塔前　·　调查魔狼残骸获得 ×1"])
	if shards > 0 or v.get("loot",false):
		var story := "背包里的魔力碎屑是战利品。"
		if port: story += "老亨利要核实的是地貌、界碑和铭文，碎屑不计入遗迹调查。"
		book.append(_entry("shards","魔力碎屑","已获知","随身物品　·　现有 %d 份" % shards,story,receipts))
	if c.free or c.oath:
		var known := PackedStringArray()
		if v.get("GREY_KNOWS",0): known.append("格雷")
		if v.get("MARTHA_KNOWS",0): known.append("玛莎")
		if v.get("CHILDREN_KNOW",0): known.append("孩子们")
		var info := [[true,"历史发现　%d" % v.get("HISTORY_DISCOVERY",0)],
				[true,"冒险约定　" + ("已约定" if v.get("ADVENTURE_PROMISE",0) else "未约定")]]
		book.append(_entry("village","村中见闻","已获知","白帆村　·　旅途记录",
				"知情者　" + ("、".join(known) if not known.is_empty() else "暂无"),info))


static func _oath(c, book: Array) -> void:
	var o = c.oath
	var v: Dictionary = c.v
	var act: int = o.act_index
	if v.get("oath_complete",false):
		book.append(_entry("next",v.next_quest,"后续未开放","老亨利　·　航海图与灯语",
				"灯语译出的舰名是「归乡者号」。旧海域如今已是陆地。",
				[[true,"已译出求救讯号"]],"再见莱因哈特","","本次旅程在此结束"))
	if act >= 24:
		var log_read: int = v.get("EASTERN_SIGNAL",0)
		book.append(_entry("signal","来自东方的讯息","已完成" if log_read == 4 else "主线",
				"莉娅　·　村长家","旧灯塔亮起后，东方也有灯光回应。莉娅想弄清信号的含义。",
				[[log_read>=1,"灯语记录　%d / 3" % mini(log_read,3)],[log_read==4,"翻译灯语"]],
				"" if log_read==4 else ("查看航海图" if log_read==3 else "查阅老亨利的记录")))
	if act >= 23:
		var notes := []
		if v.get("REINHARDT_NOTEBOOK",false): notes.append([true,"收到一本破旧的剑术笔记"])
		if v.get("practice_repetitions",0): notes.append([true,"与老师约定次晨练习五十遍"])
		book.append(_entry("night","剑刃的另一面","已完成" if act>23 else "主线",
				"村西磨坊　·　莱因哈特","夜里回到磨坊，与莱因哈特交谈。",notes))
	if act >= 22:
		var outcome := []
		if v.get("henry_witness",false): outcome.append([true,"老亨利来到磨坊门外作证"])
		if v.get("ISABELLE_MEETING",false): outcome.append([true,"伊莎贝尔已与莱因哈特会面"])
		if v.get("mill_watch",false): outcome.append([true,"骑士团在磨坊外留人看守"])
		if v.get("escort_delayed",false): outcome.append([true,"押送暂缓"])
		var settled: bool = v.get("search_complete",false)
		book.append(_entry("verdict","骑士团的搜查","已完成" if settled else "主线",
				"白帆村　·　伊莎贝尔","从林道回到村里，骑士团的搜查还在继续。",outcome,
				"" if settled else "留意骑士团的动向"))
	if act >= 21:
		var saved: bool = v.get("EDGAR_RESCUED",false)
		book.append(_entry("rescue","林道上的异动","已完成" if saved else "主线",
				"白帆村西侧　·　林口","村西林道传来异动。",[[saved,"已救下埃德加" if saved else "调查林道的情况"]],
				"" if saved else "查看林道上的情况"))
	if act >= 18:
		var warned: bool = v.get("warned",false)
		var report := []
		var replies: Array = v.get("inquiry_record",[])
		if v.get("PLAYER_REPORTED_REINHARDT",false): report.append([true,"已向伊莎贝尔说明莱因哈特的下落"])
		elif 1592 in replies: report.append([true,"暂未告知住处，仍需考虑"])
		elif 1362 in replies or 1432 in replies: report.append([true,"愿意谈及旅人的去向，尚未告知住处"])
		if warned: report.append([true,"已向莱因哈特报信"])
		if v.get("private_meeting_requested",false): report.append([true,"莱因哈特希望单独见伊莎贝尔"])
		if v.get("isabelle_acquainted",false): report.append([true,"伊莎贝尔认识莱因哈特"])
		var task := ""
		var story := "骑士团来到村中，正在调查旧灯塔附近发生的事。"
		var target := ""
		if act==18:
			task = "留意来访的骑士团"
			story = "一队身披深蓝色披风的骑士来到白帆村。"
		elif act==19: task = "回应伊莎贝尔的询问"
		elif act==20:
			target = "trail" if warned else "mill"
			task = "查看村西林道的异动" if warned else "将骑士团到来的消息告诉莱因哈特"
		book.append(_entry("search","苍鹫的目光","已完成" if act>20 else "主线",
				"白帆村　·　帝国苍鹫骑士团",story,report,task,target,o.label(target)))
		if act >= 20:
			var logs := []
			for id: String in v.get("events",{}):
				if v.events[id] and o.ledger.NOTES.has(id): logs.append([true,o.ledger.NOTES[id]])
			book.append(_entry("visits","搜查期间的见闻","已获知","白帆村　·　自由走访",
					"骑士团在村中问话。这里记下我亲眼见到的事。" if logs else "尚无走访记录。",logs))
	var training := []
	if v.get("FIRST_COMBAT_SKILL",""):
		training.append([true,"已习得　·　"+str(o.ARTS.get(v.FIRST_COMBAT_SKILL,"单手剑术"))])
	if v.get("AETHER_SENSE",false): training.append([true,"初次感知以太"])
	book.append(_entry("lesson","剑与风","已完成" if act>=18 else "主线",
			"莱因哈特　·　剑术指导","莱因哈特答应传授剑术。",training,"" if act>=18 else "参加剑术训练"))


func clear_tracking() -> void:
	following = ""
	_heading = ""
	_goal = ""


func before_visit(c, site: String) -> void:
	_before.clear()
	if c.oath or site not in ["henry","hunter","forest"]: return
	for item in entries(c):
		if item.id in ["port","wolves","traps"]: _before[item.id] = item


func after_visit(c, site: String) -> String:
	if c.oath: return ""
	var receipt := ""
	var related: Array = {"henry":["port"],"hunter":["wolves","traps"],"forest":["wolves","traps"],
			"mar":["medicine"],"gray":["hammer"],"well":["meal"],"inn":["meal"],"mill":["care"]}.get(site,[])
	if _traps != c.v.get("traps",0):
		_traps = c.v.traps
		related = ["traps"]
	var book := entries(c)
	for item in book:
		if item.id in related:
			selected = item.id
			if item.id in ["port","wolves","traps"] and item != _before.get(item.id,{}):
				var next: String = item.state if item.target == "" else item.task
				receipt = "手记　·　" + item.title + "　　" + next
			break
	if following.is_empty(): return receipt
	for item in book:
		if item.id != following: continue
		if item.target == "":
			clear_tracking()
		else:
			c.tracked = item.target
			_goal = item.task + "　·　" + c.label(item.target)
		break
	return receipt


func goal(c) -> String:
	if following.is_empty() or c.oath or not c.free: return ""
	return _goal


func heading() -> String:
	return _heading


func _pick(book: Array) -> int:
	for i in book.size():
		if book[i].id == selected: return i
	return 0


func _preview(c, item: Dictionary) -> void:
	# 只移动地点列表的高亮，保留已追踪路线和对白的原始游标。
	selected = item.id
	_focus = true
	if _from == "" and c.free and item.target != "": c.focus_stop(item.target)


func _track(c, item: Dictionary) -> void:
	if _from != "" or item.target == "": return
	if c.oath:
		c.oath.track(item.target)
	else:
		c.visit_stop(item.target)
		following = item.id
		_heading = item.title
		_goal = item.task + "　·　" + c.label(item.target)
	_focus = false


func handle(c, event: InputEvent) -> bool:
	var app = c.app
	var k := 0
	if event is InputEventKey and event.pressed and not event.echo: k = event.keycode
	# 剧情页仅查阅，保留原页、未确认的选项和游标。
	if app.mode in ["story","answer","ending","oath_end"] and k == KEY_J:
		_from = app.mode
		if _from == "oath_end": selected = "next"
		_cursor = app.cursor
		_focus = false
		app._change("quest")
		return true
	if app.mode != "quest": return false
	var book := entries(c)
	var index := _pick(book)
	var step := 0
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT: k = KEY_ESCAPE
		elif event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			step = 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		elif event.button_index == MOUSE_BUTTON_LEFT:
			for key in app.clicked:
				if not app.clicked[key].has_point(event.position): continue
				if key == "q_close": k = KEY_ESCAPE
				elif key == "q_map": k = KEY_M
				elif key == "q_track":
					_track(c,book[index])
					return true
				elif str(key).begins_with("entry_"):
					selected = str(key).trim_prefix("entry_")
					_preview(c,book[_pick(book)])
					return true
				else:
					_focus = false
					return false
				break
	if k in [KEY_Q,KEY_PAGEUP]: step = -1
	if k in [KEY_E,KEY_PAGEDOWN]: step = 1
	if step:
		_preview(c,book[posmod(index+step,book.size())])
		return true
	if _from != "":
		if k in [KEY_ESCAPE,KEY_J]:
			app._change(_from)
			app.cursor = _cursor
			_from = ""
			_focus = false
		return true
	if k == KEY_R or (_focus and k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_F]):
		_track(c,book[index])
		return true
	if k:
		_focus = false
		if k in [KEY_TAB,KEY_M] and c.free:
			var old: int = app.cursor
			app._change("map")
			app.cursor = old
			return true
		if k in [KEY_J,KEY_ESCAPE]:
			if not c.oath: c.waiting = false
			app._change("walk")
			return true
	return false



static func _tone(state: String) -> Color:
	if state == "已完成": return MINT
	if state in ["传闻","暂缓","后续未开放"]: return DUST
	if state in ["已获知","筹备"]: return SEA
	return GOLD


func paint(c) -> void:
	var app = c.app
	var book := entries(c)
	if c.oath and c.oath.act_index != _chapter_act:
		_chapter_act = c.oath.act_index
		clear_tracking()
		selected = ""
		_offset = 0
	var index := _pick(book)
	var item: Dictionary = book[index]
	var browsing: bool = _from != "" or not c.free
	app.draw_texture_rect(c._art("journal"),UI.SCREEN,false)
	UI.fade(app,Rect2(0,0,1280,720),Color("081625b5"),Color("051123dc"),true)
	UI.fade(app,Rect2(0,0,370,720),Color("081927ef"),Color("0b152741"))
	UI.fade(app,Rect2(865,0,415,720),Color("09162437"),Color("09101eeb"))
	UI.fade(app,Rect2(0,0,1280,120),Color("081327ea"),Color("08132700"),true)
	UI.heading(app,"旅途手记")
	app._txt("J　任务",282,44,18,GOLD,-1,false,true)
	app.draw_line(Vector2(275,66),Vector2(355,66),GOLD,2)
	if not browsing:
		app._txt("M　区域地图",394,44,17,DUST)
		app.clicked.q_map = Rect2(378,10,143,53)
	if c.free or c.oath:
		app._txt("任务钱袋　%d 银" % c.v.get("silver",0),853,45,17,GOLD,206,true)
	app._txt("Esc　返回",1118,44,17,PAPER,126,true)
	app.clicked.q_close = Rect2(1118,10,126,50)
	UI.fade(app,Rect2(336,92,1,553),FAINT,Color(FAINT,.12),true)
	UI.fade(app,Rect2(870,92,1,553),FAINT,Color(FAINT,.12),true)
	_directory(app,book,index)
	_detail(app,item,browsing)
	if browsing:
		app._txt("当前记录",924,116,23,PAPER,-1,false,true)
		UI.rule(app,924,138,288,FAINT)
		app._txt("本章结束" if _from in ["ending","oath_end"] else ("正在阅读剧情" if _from else "旧灯塔"),924,189,20,GOLD)
		app._txt("可查阅任务进展与见闻。",924,232,18,PAPER)
		app._txt("返回后继续当前进度。",924,264,18,PAPER)
	elif c.oath:
		var ids: Array = c.oath.destinations()
		c.oath.ledger._list(c.oath,ids,app.cursor,ids[0])
	else:
		Journal._destinations(c,clampi(app.cursor,0,Journal.PLACES.size()-1),c.tracked)
	var help := "Q / E 或滚轮　切换任务　　　点击条目　查看详情　　　J / Esc　返回"
	if not browsing:
		help = "Q / E 或滚轮　切换任务　　 R　追踪任务　　 方向键 / Enter　选择地点　　 数字键　追踪地点　　 Tab　地图　　 F　到场互动"
	app._txt(help,0,700,16,PAPER,1280,true)


func _directory(app, book: Array, index: int) -> void:
	_offset = clampi(_offset,maxi(0,index-ROWS+1),mini(index,maxi(0,book.size()-ROWS)))
	app._txt("任务与见闻",44,113,22,PAPER,-1,false,true)
	app._txt("%02d / %02d" % [index+1,book.size()],207,111,16,SEA,102,true)
	UI.rule(app,44,132,260,FAINT)
	for i in range(_offset,mini(_offset+ROWS,book.size())):
		var item: Dictionary = book[i]
		var r := Rect2(32,144+(i-_offset)*61,287,57)
		var active := i == index
		var tint := _tone(item.state)
		if active or r.has_point(app.get_local_mouse_position()):
			UI.fade(app,r,Color("ba925761") if active else Color("a5d5ff22"),Color("a5d5ff03"))
			app.draw_line(r.position,Vector2(r.position.x,r.end.y),GOLD if active else SEA,3)
		if active: UI.star(app,r.position+Vector2(18,27),7,GOLD)
		else: app._diamond(r.position+Vector2(18,27),3,tint)
		app._txt(item.title,r.position.x+35,r.position.y+23,19,GOLD if active else PAPER,-1,false,true)
		app._txt(item.state,r.position.x+36,r.position.y+46,14,tint)
		if following == item.id and item.target != "":
			app._txt("追踪中",227,r.position.y+46,14,MINT)
		app.clicked["entry_"+item.id] = r
	if book.size() > ROWS:
		var length := 481.0*ROWS/book.size()
		app.draw_rect(Rect2(321,146,2,481),Color("f3ddb52b"))
		app.draw_rect(Rect2(321,146+481.0*_offset/book.size(),2,length),GOLD)


static func _detail(app, item: Dictionary, browsing: bool) -> void:
	var x := 367
	var ink := _tone(item.state)
	app._txt(item.title,x,129,32,PAPER,-1,false,true)
	app._txt(item.state,719,124,16,ink,117,true)
	app._txt(item.source,x,168,17,SEA)
	app.draw_multiline_string(app.font,Vector2(x,213),item.story,HORIZONTAL_ALIGNMENT_LEFT,467,17,3,PAPER)
	UI.rule(app,x,295,467,FAINT)
	app._txt("调查记录" if item.id == "port" else "进展与线索",x,330,19,GOLD,-1,false,true)
	var y := 362
	for step in item.progress:
		var done: bool = step[0]
		var p := Vector2(x+9,y-6)
		app.draw_arc(p,7,0,TAU,20,MINT if done else FAINT,1.5,true)
		if done: app.draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,3),p+Vector2(5,-4)]),MINT,1.7,true)
		app._txt(step[1],x+27,y,16,MINT if done else PAPER)
		y += 29
	UI.fade(app,Rect2(353,537,502,111),Color("24445b98"),Color("11263997"))
	UI.fade(app,Rect2(353,537,502,1),FAINT,Color(FAINT,0))
	var enabled: bool = not browsing and item.target != ""
	var hint := "当前目标" if item.task != "" else "记录状态"
	var task: String = item.task if item.task != "" else item.state
	if item.state == "已完成" and item.task != "": hint = "后续"
	if item.state == "后续未开放": hint = "后续目标"
	app._txt(hint,x,564,15,SEA)
	app._txt(task,x,596,19,GOLD,-1,false,true)
	if item.task != "": app._txt(item.where,x,627,16,DUST)
	if enabled:
		var r := Rect2(720,556,121,46)
		UI.button(app,r,r.has_point(app.get_local_mouse_position()))
		app._txt("R  追踪",r.position.x,r.position.y+30,18,GOLD,r.size.x,true,true)
		app.clicked.q_track = r

