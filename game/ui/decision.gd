extends RefCounted
## 按实际提问的回调区分同名场景。只描述当下的行动，不预演分支或计算检定。

# 每项为「来由、各项意图」。会减项、替换或重排的提问见 _intent。
const MOMENTS := {
	"gray":["格雷托你去灯塔附近调查。", ["接下格雷的委托","问起冒险者的委托","确认山上的魔物"]],
	"lia":["莉娅要和你一起上山。", ["答应保护莉娅","问她是不是早有打算"]],
	"_buy":["店主只收铜币，按件出售。", ["买一份面包 · 2 铜","买一瓶回复药水 · 4 铜","买一瓶魔力药水 · 5 铜","不买东西，离开柜台"]],
	"_promise":["魔狼倒下了，莉娅打趣说想雇你当护卫。", ["开个玩笑，谈谈条件","肯定莉娅的帮助","相约去公会登记","转而调查魔狼的异常"]],
	"_read":["石台上有雕刻和陌生的文字。", ["细看雕刻","尝试解读古文字","尝试追查魔力流向","听听莉娅的看法","结束调查，离开石台"]],
	"_retry":["你和莉娅没能撤出守卫的追击。", ["重试这次撤离","回到石台附近"]],
	"_bridge":["守卫逼近，莉娅还在桥上。", ["举剑护住莉娅","带莉娅冒险跳桥","寻找掩体躲避攻击","尝试用手势制止守卫"]],
	"pears":["陌生剑士制伏了守卫，递来山梨。", ["请教斩断魔法的剑术","向救命恩人道谢","打听剑士的身份","试探他对灯塔的了解","指出剑士在流血"]],
	"_light":["灯塔的石台上有一处凹槽。", ["把纹章放回凹槽"]],
	"_question":["莱因哈特伤重，治疗魔法没有奏效。", ["询问罪名","问他是否逃离军队","问及伤他的那个人","确认村民的风险","结束追问，先止血"]],
	"_shelter":["莱因哈特需要落脚处，骑兵正在找他。", ["救人在先，稍后再问","避开村民，去旧磨坊","以传授剑术为条件","请格雷介入此事"]],
	"_mill":["莱因哈特暂住在磨坊里。", ["去工作台照料伤员","查看他的随身物品","", "暂别莱因哈特"]],
	"_mar_reply":["为剑伤求药，玛莎还在等你开口。", ["询价，暂不付钱","只问剑伤如何医治","冒用防卫队的名义领药","向玛莎提起伤员","打听玛莎的往事","离开药房，另寻药草"]],
	"_buy_medicine":["玛莎开了价，药和绷带一共 4 银。", ["付清药钱 · 4 银","暂不购买，继续询问"]],
	"_confide":["玛莎问起受伤的人。", ["只求医嘱，保密住处","说出住处，请她出诊","暂不回答，回到问药"]],
	"_order":["贝莎备有晚餐，也卖糖果。", ["买一份晚餐 · 3 银","买一包糖果 · 1 银","离开酒馆柜台"]],
	"_buy_food":["农户有新鲜食材，可以带回磨坊。", ["买菜和鸡蛋 · 2 银","暂不购买食材"]],
	"_recipe":["该给磨坊里的伤员准备晚饭了。", ["炖肉 · 兔肉和野菜各一份","煎饼 · 一份菜蛋","煮汤 · 一份野菜","烤肉 · 一份兔肉","送出背包里的面包 ×1","暂不做饭"]],
	"_shelter_report":["格雷已见过剑士，还想听听山上的事。", ["详述石桥上的战斗","略去剑术的细节"]],
	"_tell":["格雷等着你汇报灯塔之行。", ["告诉格雷剑士的去向","说起剑士，保密去向","只谈魔狼和灯塔","试图隐瞒战斗经过"]],
	"_borrow":["格雷想知道修磨坊是为了什么。", ["以冒险据点为由","以练习制药为由","请求日后再解释","告诉格雷剑士的住处"]],
	"_nails":["格雷示范完了，轮到你动手。", ["趁热锻打，再修锁","等铁冷却再锻打","暂缓锻造"]],
	"_work":["磨坊里有工作台和灶台。", ["查看门窗修缮","调药 · 月露草和红蓟根各一份","查看晚餐的做法","查看伤员的伤势","放下手头的活"]],
	"_lock":["修缮磨坊的材料已经备齐。", ["修好门窗，试用门锁","稍后动手"]],
	"_compare":["老亨利展开了旧世界的航海图。", ["以村路为参照","以山脉为参照","暂停比对"]],
	"_locate":["古图上的港口和白塔还需要定位。", ["对准外围的引航标记","对准港口主体","暂停比对"]],
	"_survey_action":["老亨利正在考证古代港口的位置。", ["查看地貌","寻找遗址界碑","收集文字拓片","汇报手上的发现","暂停考证"]],
	"_hunt":["罗恩熟悉林中的狼群和陷阱。", ["谈谈狼群的动向","询问陷阱和兔肉","告别罗恩"]],
	"_accept_track":["罗恩请你查清狼群迁徙的原因。", ["接下调查","暂缓，先做准备"]],
	"_gather":["林中能找到食材、药草和动物踪迹。", ["采集两种药草","采摘野菜","查看猎人的陷阱","循迹调查狼群","退出森林调查"]],
	"_track_step":["你正沿着狼群离开的路线调查。", ["沿线继续调查","暂时撤离森林"]],
	"_resolve_wolves":["以太裂口附近的魔狼陷入狂暴。", ["出战，讨伐魔狼","驱散狼群 · 回复药水 ×1","尝试封堵裂口","暂避魔狼"]],
	"_ghost":["托比他们准备去有灯光的磨坊捉鬼。", ["用幽灵吓退他们","谎称磨坊要拆除","约定保密 · 一包糖果","把磨坊说成冒险据点","带孩子们去磨坊"]],
	"_hideout":["孩子们也想加入这个秘密据点。", ["先给他们一道考验","等他们长大再说"]],
	"_ideal":["壁炉旁，莱因哈特问起你的志向。", ["立志周游大陆","立志成为骑士","渴望独当一面","探索未知世界","为亲友积攒财富","坦言还没有决定"]],

	"_sword":["清晨，你在家中醒来。", ["起身查看床边"]],
	"_birch":["你和莱因哈特约好了今天练剑。", ["前往白桦林赴约"]],
	"_first":["白桦林里，莱因哈特已经开始练剑。", ["说起学剑的期待","关心老师的伤势","请教基础练习","请教斩断魔法的招式"]],
	"_background":["学新招前，先回顾已有的本领。", ["回顾成长背景","回顾基础剑术","回顾单手剑熟练度","结束回顾，继续练剑"]],
	"armor":["莱因哈特出题，面对披甲对手只能出手一次。", ["全力击穿防御","瞄准盔甲缝隙","等待破绽再反击","先试着谈判"]],
	"_try_art":["三式剑技可以试练，之后再决定。", ["试练重击","试练精准突刺","试练招架反击"]],
	"_accept_art":["这次只能正式学习一式剑技。", ["","再次试练这一式","返回，试练其他招式"]],
	"_inspect_feat":["先查看各项专长，再选一项掌握。", []],
	"_accept_feat":["本次只能选择一项初阶专长。", ["","返回查看其他专长"]],
	"_ask":["莱因哈特正在讲解战气的用法。", ["问及修习门槛","询问能否兼修魔法","问战气的威力","问昨日的那一剑","结束提问，亲身尝试"]],
	"_opening":["伊莎贝尔亮出画像，问你见过此人吗。", ["承认见过，暂不说去向","试图否认见过他","承认相遇，先问罪名","争取不受牵连的承诺","承认知情，先要安全保证"]],
	"charges":["伊莎贝尔说起军事法庭的指控。", ["追问违令的罪责","询问是否伤及无辜","追问文件的重要性","问她是否认识他"]],
	"_account":["伊莎贝尔在追问灯塔前的战斗。", ["详述剑士如何取胜","只说明守卫停下了"]],
	"_where":["伊莎贝尔问起剑士战后的去向。", ["只说后来分开了","试图谎称他已离开","明确拒绝透露下落","先问她打算如何处置他"]],
	"_injury":["伊莎贝尔追问你们分开时的伤情。", ["承认带伤，仍能行走","说明伤势严重","不再透露情况","先问她的处置打算"]],
	"_revise":["伊莎贝尔质疑他能否独自赶路。", ["改口，仍不说住处","先问如何处置他","坚持原来的说法"]],
	"_reconsider":["伊莎贝尔对你的否认起了疑心。", ["改口承认相遇","坚持没见过画像中的人","沉默，不再辩解"]],
	"_next":["伊莎贝尔答复了你，询问尚未结束。", ["谈及下落，先听她的承诺","结束询问，不说下落"]],
	"_confirm":["若他放下武器受捕，伊莎贝尔只担保押送途中的安全。", ["告诉骑士伤员在旧磨坊","暂缓，不透露住处"]],
	"warn":["骑士已进村，莱因哈特听了你的警告。", []],
	"_reason":["莱因哈特问你为什么告诉骑士他的住处。", ["相信承诺，希望他不再逃亡","不愿村庄承担风险","道歉，承认不知所措","认为他应当受审"]],
	"_settle_bill":["骑士已走，玛莎私下问起那笔领药记录。", ["承认冒领，只说有伤员","为伤员保密，补付 4 银","只保证药品用在正途","告诉玛莎姓名和住处"]],
	"_house_call":["玛莎想确认伤员是不是骑士要找的人。", ["确认身份，说明救命之恩","确认身份，说出顾虑","只谈恶化的伤势"]],
	"_intervene":["骑兵正在向托比和伙伴们问话。", ["试着引骑兵去铁匠铺","借老亨利的名义叫走孩子","试着喝止孩子们","不插话，让孩子们回答"]],
	"_squire_answer":["埃德加在马厩照看战马。", []],
	"_portrait":["埃德加说起画像中的男人。", ["问埃德加如何看他","打听抓捕计划","试探是否相识","改问别的话题","告别埃德加"]],
	"_search":["林道上有血迹，远处传来呼救声。", []],
	"edgar":["魔物倒下了，埃德加仍在路边。", ["谈起自己的剑术","先问埃德加的伤势","打趣他的骑术","问他为何独自来此"]],
	"_help":["埃德加可以用短哨召来同伴。", ["交还短哨，就地求援","亲自护送他回村","劝他离开树林再求援","先打听附近的发现"]],
	"_thanks":["埃德加获救，伊莎贝尔向你道谢。", ["表示救人理所应当","谦称只是路过","问她是否愿意相信你","询问救援报酬"]],
	"_visit_victor":["伊莎贝尔答应给报酬，尚未领取。", ["向维克多领取报酬","不领报酬，离开驻地"]],
	"crossroads":["伊莎贝尔注意到你一直在看她的剑柄。", ["说起对骑士战法的好奇","说起格雷的教导","反问她是否怀疑老师","拒绝交代私事"]],
	"door":["伊莎贝尔来到磨坊门前，要求进去。", []],
	"_refuse":["伊莎贝尔还在门前等你的决定。", ["考虑让她单独进去","继续阻拦，不许入内"]],
	"_permit":["伊莎贝尔说，等候搜查许可期间会派人守住道路。", ["等她取得许可","商议单独入内","先进去和伤员商量"]],
	"_consult":["骑士在门外，莱因哈特等着你的意见。", ["让莱因哈特自己决定","愿意再挡一晚","劝他和伊莎贝尔谈谈","确认他是否打算拔剑"]],
	"_decision":["你已和莱因哈特商量，回到门前。", ["只让伊莎贝尔进去","等正式许可，暂不放行","先确认能否得到治疗"]],
	"_explain":["伊莎贝尔质疑你对磨坊的解释。", ["说出顾虑，其他事让她亲自问","请求保证不动武","坚持要有搜查许可","保持沉默"]],
	"night":["夜里的磨坊，莱因哈特愿意听你提问。", []],
	"_motive":["莱因哈特想听听你在林中救人的理由。", ["不愿见死不救","出于本能救人","希望赢得骑士团的好感","想试试自己的本领"]],
	"_leaf":["莱因哈特把旧剑术笔记交给了你。", ["翻阅苍鹫剑术","翻阅战技断流","收起笔记，结束翻阅"]],
	"notebook":["你合上了莱因哈特的剑术笔记。", ["确认他愿意托付笔记","好奇学成后的本领","问起前几页的批注","向老师道谢"]],
	"_open_record":["老亨利拿出了古代的灯语记录。", []]
}

# 这些话题问过即从列表移除，余项的行号不固定。
const TOPICS := {
	1733:"问伊莎贝尔的本领", 1734:"追问他被追捕的缘由", 1735:"催他尽快离开",
	1736:"商量如何暂避搜查", 1737:"坦白已说出住处",
	2021:"问他入团的原因", 2022:"询问成为骑士的条件", 2023:"打听伊莎贝尔的为人", 2024:"问起追捕的原因",
	306:"追问那位长官的名字", 106:"追问他何时能成为骑士", 193:"谈起他对团长的敬佩",
	2548:"质疑搜查权限", 2549:"试图否认他住在这里", 2550:"承认有伤员，只许她进去",
	2551:"表明不愿交出救命恩人", 2552:"让开道路，允许进入",
	2991:"询问老师的过去", 2992:"询问他是否教过伊莎贝尔", 2993:"感慨相遇带来的变化",
	2994:"说起林中救人的经历", 2995:"问那份记录的内容", 2996:"结束夜谈提问，确认训练进度"
}


static func key_for(prompt: String, callback: Callable) -> String:
	var key := String(callback.get_method())
	match key:
		"_answer":
			if prompt == "你的回答": return "armor"
			return "warn" if prompt == "村西磨坊" else "crossroads"
		"_reply":
			if prompt == "磨坊门前": return "door"
			if prompt == "倒在路边的骑士": return "edgar"
			if prompt == "一本破旧的剑术笔记": return "notebook"
			return "pears"
		"_topic": return "night" if prompt == "剑刃的另一面" else "charges"
	return key


static func visible_labels(key: String, labels: Array) -> Array:
	# 只去掉误导的题签或给出检定条件的注释。原文与剧情队列不变。
	if key not in ["_opening","_mar_reply","_tell"]: return labels
	var visible := labels.duplicate()
	for i in visible.size():
		var line: String = visible[i]
		if line.begins_with("[如实告知全部] "):
			visible[i] = line.trim_prefix("[如实告知全部] ")
		elif line.begins_with("［欺骗 · "):
			visible[i] = "［欺骗］" + line.get_slice("］",1)
	return visible


static func _intent(key: String, label: String, i: int, bound: Array, v: Dictionary) -> String:
	match key:
		"door","warn","night","_squire_answer":
			var ids: Array = bound.back()
			return TOPICS[ids[i]] if i < ids.size() else "告别埃德加"
		"_inspect_feat": return "查看" + label + "，暂不选定"
		"_accept_art","_accept_feat":
			if i == 0: return "确定" + label
		"_open_record": return label + ("记录" if label.ends_with("份") else "")
		"_search": return "循声前去救人" if i == 0 else "尝试调查" + label
		"_question":
			if i == 5: return "尝试洞察他的神情" if label.begins_with("【洞察】") else "追问他随身带着的物件"
			if label.begins_with("【已问】"): return "再次" + MOMENTS[key][1][i]
		"_mill":
			if i == 2: return "结束白天的活动，入夜交谈" if label.begins_with("入夜") else "查看还有哪些事没办完"
		"_order":
			if i == 0 and v.get("meal", false): return "晚餐已备好，无需再买"
			if i == 1 and v.get("candy", false): return "已有糖果，无需再买"
		"_work":
			if i == 1 and v.get("medicine",false): return "药物已备好，无需再调配"
		"_survey_action":
			if i == 0: return "调查" + label if not label.ends_with("已完成") else label
		"_hunt":
			if i == 0 and label.begins_with("回报"): return "把调查结果告诉罗恩"
		"_leaf":
			if i in v.get("notebook_read",[]): return "重读" + ["苍鹫剑术","战技断流"][i]
	var actions: Array = MOMENTS[key][1]
	return actions[i] if i < actions.size() else label.left(16)


static func describe(app, prompt: String, labels: Array, selected: int) -> Dictionary:
	var i := clampi(selected, 0, labels.size()-1)
	var label: String = labels[i]
	var v := {}
	var bound := []
	var key := ""
	if app.mode == "choice":
		key = "gray" if app.line_id == -7 else "lia"
		# 主控确认时只传入被选中的一行。
		if labels.size() == 1: i = app.cursor
	else:
		var callback: Callable = app.chapter.page.on_pick
		key = key_for(prompt, callback)
		bound = callback.get_bound_arguments()
		v = app.chapter.v
	if not MOMENTS.has(key):
		return {"key":key, "context":"", "intent":label.left(16)}
	var context: String = MOMENTS[key][0]
	if key == "_buy_medicine": context = "玛莎备好了止血药和绷带。你有 %d 银。" % v.silver
	if key == "_settle_bill" and bound.back():
		context = "银币不够，玛莎还在等你解释。"
		if i > 0: i += 1 # 补款项已移除，沿用初次提问的意图顺序。
	if key == "_decision" and labels.size() == 2: context = "伊莎贝尔已答应让伤员接受治疗。"
	var skill := ""
	if key == "_read": skill = {1:"ancient",2:"arcane"}.get(i,"")
	if key == "_tell" and i == 3: skill = "bluff"
	if key == "_question" and label.begins_with("【洞察】"): skill = "insight"
	return {"key":key, "context":context, "intent":_intent(key,label,i,bound,v), "index":i, "skill":skill}


static func capture(app, prompt: String, labels: Array, selected: int) -> Dictionary:
	if not (app is Node) or not app.has_method("_notice"): return {}
	var choice := describe(app,prompt,labels,selected)
	if choice.context.is_empty(): return {}
	var v: Dictionary = app.chapter.v if app.chapter else {}
	choice.silver = v.get("silver",0)
	choice.checks = v.get("checks_today",[]).size()
	choice.reported = v.get("PLAYER_REPORTED_REINHARDT",false)
	choice.items = {}
	for item in ITEMS: choice.items[item] = app.party.get(item,0)
	for item in SUPPLIES: choice.items[item] = int(v.get(item,false))
	return choice


const ITEMS := {"coins":"铜币","bread":"面包","potions":"回复药水","ether":"魔力药水","grass":"月露草"}
const SUPPLIES := {"candy":"糖果","redroot":"红蓟根","greens":"野菜","rabbit":"兔肉","eggs":"菜蛋"}
const CHECKS := {"bluff":"欺骗","diplomacy":"交涉","law":"律法","survival":"生存","observe":"观察",
	"arcane":"魔力感知","ancient":"古代知识","insight":"洞察"}


static func _result(app, choice: Dictionary) -> String:
	var v: Dictionary = app.chapter.v if app.chapter else {}
	var checks: Array = v.get("checks_today",[])
	if checks.size() > choice.checks:
		var test: Dictionary = checks[choice.checks]
		var action: String = "威吓" if choice.key == "_intervene" and choice.index == 2 else CHECKS.get(test.id,"检定")
		return action + ("通过" if test.success else "未通过")
	# 只读取本次主动检定的记录。离开石台等自动检定不在提示中显示。
	var skill: String = choice.skill
	if skill != "":
		var result: Dictionary = app.party.heroes[0].get("checks",{}).get(skill,{})
		if not result.is_empty(): return CHECKS[skill] + ("通过" if result["pass"] else "未通过")
	if not choice.reported and v.get("PLAYER_REPORTED_REINHARDT",false): return "伊莎贝尔已知伤员住处"
	var changes := PackedStringArray()
	var silver: int = v.get("silver",0) - choice.silver
	if silver != 0: changes.append("银币 %+d" % silver)
	for item in ITEMS:
		var amount: int = app.party.get(item,0) - choice.items[item]
		if amount != 0: changes.append("%s %+d" % [ITEMS[item],amount])
	for item in SUPPLIES:
		var amount: int = int(v.get(item,false)) - choice.items[item]
		if amount != 0: changes.append("%s %+d" % [SUPPLIES[item],amount])
	if not changes.is_empty(): return "　".join(changes)
	if choice.key == "_buy" and choice.index < 3: return "铜币不足，未购买"
	if choice.key == "_buy_medicine" and choice.index == 0: return "银币不足，未付款"
	if choice.key == "_buy_food" and choice.index == 0: return "银币不足，未付款"
	if choice.key == "_recipe" and choice.index < 5: return "食材不足，未备餐"
	if choice.key == "_ghost" and choice.index == 2: return "没有糖果，未交付"
	if choice.key == "_resolve_wolves" and choice.index == 1: return "没有回复药水，未驱散"
	if choice.key == "_settle_bill" and choice.index == 1 and choice.silver < 4: return "银币不足，未付款"
	if choice.key == "_mar_reply" and choice.index == 2: return "已领到药品" if v.get("martha_lie",false) else "未领到药品"
	return ""


static func resolve(app, choice: Dictionary) -> void:
	if choice.is_empty() or app.mode not in ["walk","talk","story","answer"] or not app.note.is_empty(): return
	var result := _result(app,choice)
	# 柜台、灶台等可能因材料不足而失败。只确认选择，不把尝试说成完成。
	if result.is_empty(): app._notice("已选　·　" + choice.intent)
	else: app._notice(choice.intent + "　·　" + result)
