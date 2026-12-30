extends RefCounted
## 第二十一幕。林道寻人线索与搜查磨坊的证据分开记录。

const REWARD_COINS := 6 # 补稿 2473 由任务配置决定，不动任务银币。
const TRAILS := {
	"observe": ["树林另一侧", "敏锐洞察", "找到树林另一侧遗落的骑士短剑。"],
	"survival": ["袭击痕迹", "乡野生存", "血还没有干。　野猪 ×2"],
	"arcane": ["地面结晶", "魔力敏感", "察觉地面结晶残留的以太波动。"]
}


func begin(o) -> void:
	o.act_index = 21
	o.v.edgar_clues = {}
	o.scene("boars")
	o.say("", o.t(2080) + o.t(2082))
	o.say("", o.t(2084) + o.t(2086))
	if o.v.get("edgar_met", false) and o.check("observe", 5):
		o.v.edgar_clues.horse = true
		o.say("埃德加的战马", "这是刚才由他照料的战马。")
	if o.app.party.heroes.size() > 1:
		o.lines("莉娅", [2094])
		o.lines("", [2096])
		o.lines("莉娅", [2098])
	else:
		o.extra("", [2132,2134,2136,2138,2140,2142])
	_trails(o)


func _trails(o) -> void:
	var labels := ["沿途血迹与呼救声"]
	var skills := []
	for key in TRAILS:
		if o.has(key) and not o.v.edgar_clues.has(key):
			labels.append(TRAILS[key][0])
			skills.append(key)
	o.ask(o.t(2104), labels, _search.bind(o, skills))


func _search(i: int, o, skills: Array) -> void:
	if i != 0:
		var key: String = skills[i - 1]
		o.v.edgar_clues[key] = o.check(key, 5)
		if o.v.edgar_clues[key]:
			o.say(TRAILS[key][1], TRAILS[key][2])
		_trails(o)
		return
	o.scene("rescue")
	if not o.v.get("edgar_met", false): o.meet("edgar")
	o.meet("boar")
	o.meet("tusk")
	o.say("", o.t(2123) + o.t(2125))
	o.say("", o.t(2127) + o.t(2129))
	o.lines("埃德加", [2135])
	o.lines("", [2137])
	o.lines("埃德加", [2139])
	o.say("", o.t(2143) + o.t(2145))
	o.act(o.boars)


func won(o) -> void:
	o.scene("boars")
	o.lines("", [2196])
	if o.app.party.heroes.size() > 1:
		o.lines("", [2198])
		o.lines("埃德加", [2202])
		if o.app.weapon in [1,2]: o.lines("", [2204])
		o.lines("埃德加", [2206])
	else:
		if o.app.weapon != 0: o.extra("", [2152])
		o.extra("", [2154,2158,2160,2162])
		o.extra("主角", [2168])
	# 林战中埃德加全程在场，暂按可观察处理。未亲见不能认招。
	o.v.sword_testimony = o.v.get("used_art", false) and o.v.get("edgar_observed", true)
	var replies := [2210,2211,2212,2213]
	if not o.v.sword_testimony: replies[0] = o.x(2048)
	o.ask("倒在路边的骑士", replies, _reply.bind(o))


func _reply(i: int, o) -> void:
	var id: int = [2210,2211,2212,2213][i]
	if id == 2210 and not o.v.sword_testimony:
		id = 2048
		o.extra("主角", [2048])
	else:
		o.lines("主角", [id])
	o.v.edgar_reply = id
	match id:
		2210:
			o.extra("埃德加", [2028])
			o.extra("", [2030])
			o.extra("埃德加", [2032,2034])
			o.extra("", [2036])
			o.extra("埃德加", [2038])
		2048:
			o.extra("埃德加", [2052])
			o.extra("", [2054])
			o.extra("埃德加", [2056])
		2211:
			o.extra("埃德加", [2070])
			o.extra("", [2072])
			o.extra("埃德加", [2074])
			if o.app.party.heroes.size() > 1:
				o.extra("莉娅", [2082])
				o.extra("", [2084])
				o.extra("莉娅", [2086])
				o.extra("埃德加", [2090])
		2212:
			o.extra("埃德加", [2106])
			o.extra("", [2108])
			o.extra("埃德加", [2110])
			o.extra("", [2112])
			o.extra("埃德加", [2114])
		2213: o.lines("埃德加", [2221])
	if id in [2210,2048,2213]:
		o.lines("", [2223])
		o.lines("埃德加", [2225])
	o.say("", o.t(2231) + o.t(2233))
	o.say("", o.t(2235) + o.t(2237))
	_whistle(o, [2243,2244,2245,2246])


func _whistle(o, options: Array, prompt := "银质短哨") -> void:
	o.ask(prompt, options, _help.bind(o, options))


func _help(i: int, o, options: Array) -> void:
	var id: int = options[i]
	if id != 2243:
		var words: String = o.t(id)
		o.say("主角", words.trim_prefix("[交涉]").strip_edges().trim_prefix("“").trim_suffix("”"))
	match id:
		2243:
			o.say("", o.t(2252) + o.t(2254))
			o.lines("埃德加", [2258])
			o.act(_return_to_camp.bind(o, "whistle"))
		2244:
			o.lines("埃德加", [2266])
			o.lines("", [2268])
			o.lines("埃德加", [2270])
			o.act(_return_to_camp.bind(o, "escort"))
		2245:
			o.v.edgar_diplomacy = o.check("diplomacy", 5)
			if not o.v.edgar_diplomacy:
				o.extra("埃德加", [1993])
				o.extra("", [1995])
				o.extra("埃德加", [1997,1999])
				_whistle(o, [2243,2244], "交涉未通过　·　银质短哨")
				return
			o.lines("埃德加", [2278,2280])
			o.act(_return_to_camp.bind(o, "road"))
		2246:
			o.lines("埃德加", [2288,2290])
			o.evidence("scars")
			_whistle(o, [2243,2244,2245])


func _return_to_camp(o, method: String) -> void:
	if not o.v.EDGAR_RESCUED: o.v.ISABELLE_RESPECT += 1
	o.v.EDGAR_RESCUED = true
	o.v.EDGAR_RESCUE_METHOD = method
	o.scene("question")
	o.lines("", [2304])
	o.lines("伊莎贝尔", [2308])
	o.lines("", [2310])
	o.lines("伊莎贝尔", [2312,2314])
	o.ask("伊莎贝尔的谢意", [2320,2321,2322,2323], _thanks.bind(o))


func _thanks(i: int, o) -> void:
	o.v.thanks_reply = 2320 + i
	o.lines("主角", [2320 + i])
	match i:
		0: o.lines("伊莎贝尔", [2331])
		2:
			o.lines("", [2339])
			o.lines("伊莎贝尔", [2341,2343])
		3:
			o.v.reward_promised = true
			o.lines("伊莎贝尔", [2351,2353])
	if o.v.sword_testimony:
		o.lines("", [2359])
		o.lines("埃德加", [2363,2365])
		o.lines("", [2371])
		if o.app.weapon in [1,2]: o.lines("", [2373])
		o.lines("伊莎贝尔", [2377])
	if i == 3 and not o.v.get("reward_paid", false):
		o.scene("reward")
		o.ask("临时驻地　·　维克多", [o.x(2449),"离开驻地"], _visit_victor.bind(o))
		return
	o.act(o.verdict.begin.bind(o))


func _visit_victor(i: int, o) -> void:
	if i == 0 and o.v.get("reward_promised", false) and not o.v.get("reward_paid", false):
		o.extra("主角", [2449])
		o.extra("维克多", [2453])
		o.extra("", [2455])
		o.extra("维克多", [2457])
		o.extra("", [2459])
		o.extra("维克多", [2461])
		o.extra("", [2463])
		o.extra("维克多", [2465,2467])
		o.act(_collect.bind(o))
		o.say("救援报酬", "铜币 +%d" % REWARD_COINS)
		o.extra("维克多", [2477])
	o.act(o.verdict.begin.bind(o))


func _collect(o) -> void:
	if not o.v.get("reward_promised", false) or o.v.get("reward_paid", false): return
	o.v.reward_paid = true
	o.app.party.coins += REWARD_COINS
