extends RefCounted
## 只记录实际发生的检定。故事线索始终可替代专长，查看预览不改变进度。
const People := preload("res://field/people.gd")
const IDS := ["ancient", "arcane", "observe", "insight", "bluff"]
const NAMES := ["古代知识", "魔力感知", "细致观察", "洞悉人心", "巧言应对"]
const CATEGORIES := ["学识　·　历史", "感应　·　以太", "探索　·　观察", "交谈　·　洞察", "交谈　·　应变"]
const NOTES := [
	"辨认古老的文字和纹样，理解它们所记载的往事。",
	"察觉周围微弱的魔力波动，辨别以太流动的方向。",
	"留意容易忽略的痕迹，发现事物之间的细微差别。",
	"从语气与神情的变化中，体察对方没有说出口的心思。",
	"在紧张的交谈中保持镇定，灵活应对突如其来的追问。"
]
const BONUS := 4


static func hero(c) -> Dictionary:
	var heroes: Array = c.app.party.get("heroes", [])
	return heroes[0] if not heroes.is_empty() else {}


static func known(h: Dictionary, id: String) -> bool:
	return h.get("talents", []).has(id)


static func points(h: Dictionary) -> int:
	return maxi(0, int(h.get("level", 1)) - h.get("talents", []).size())


static func learn(h: Dictionary, id: String) -> bool:
	if not IDS.has(id) or known(h,id) or points(h) == 0: return false
	if not h.has("talents"): h.talents = []
	h.talents.append(id)
	return true


static func dc(id: String) -> int:
	match id:
		"insight": return 2 + ceili(People.level("mill") * .5)
		"bluff": return 2 + ceili(People.level("gray") * .5)
		_: return 4


static func check(c, id: String, clue: bool, record := true) -> bool:
	var h := hero(c)
	var trained := known(h,id)
	var lore := id == "bluff" and known(h,"ancient")
	var score := int(h.get("level",1)) + (BONUS if trained or lore else 0)
	var passed := clue or score >= dc(id)
	if record and not h.is_empty():
		var reason: String = "调查线索" if clue else ("古代知识" if lore and not trained else (NAMES[IDS.find(id)] if trained else "基础能力"))
		if not h.has("checks"): h.checks = {}
		h.checks[id] = {"pass":passed, "score":score, "reason":reason, "clue":clue}
	return passed


static func summary(h: Dictionary, id: String) -> String:
	var result: Dictionary = h.get("checks",{}).get(id,{})
	if result.is_empty(): return "尚无检定记录"
	var result_text := "通过" if result["pass"] else "未通过"
	if result.clue: return "通过　·　调查线索"
	return "%s　·　%s　%d / %d" % [result_text,result.reason,result.score,dc(id)]
