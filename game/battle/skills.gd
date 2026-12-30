extends RefCounted
## One optional branch per base technique. Stable keys also identify the saved choice.
const BRANCHES := {
	"sweep": {
		"owner":0, "name":"回锋", "effect":"未强化的横扫命中后，蓄能 +1。",
		"changes":{"gain":1, "tip":"攻击全部敌人，未强化时蓄能 +1。"}
	},
	"shatter": {
		"owner":0, "name":"裂晶", "effect":"破晶斩的攻击倍率从 220% 提至 250%。",
		"changes":{"power":2.50, "tip":"以 250% 攻击力重击单体，命中弱点时伤害再提高 60%。"}
	},
	"cover": {
		"owner":0, "name":"壁垒", "effect":"掩护时的减伤从 50% 提至 70%。",
		"changes":{"reduction":70, "tip":"替莉娅受击，本回合减伤 70%，蓄能 +1。"}
	},
	"ember": {
		"owner":1, "name":"引燃", "effect":"焰种协击的追加伤害从 8 点提至 16 点。",
		"changes":{"break_bonus":16, "tip":"投出燃烧药剂。焰种协击无视防御并追加 16 点伤害。"}
	},
	"rain": {
		"owner":1, "name":"甘霖", "effect":"春雨的全队治疗量从每人 36 提至 48 HP。",
		"changes":{"heal":48, "tip":"全队各恢复 48 HP，可救起倒地伙伴。"}
	},
	"aid": {
		"owner":1, "name":"巧手", "effect":"急救的消耗从 4 MP 降至 2 MP。",
		"changes":{"mp":2}
	}
}


static func points(hero: Dictionary) -> int:
	# Level already covers the normal opening, level-ups and the chapter preset.
	return maxi(0, int(hero.get("level", 1)) - hero.get("learned_skills", {}).size())


static func learned(hero: Dictionary, id: String) -> bool:
	return hero.get("learned_skills", {}).has(id)


static func learn(hero: Dictionary, member: int, id: String) -> bool:
	if not BRANCHES.has(id) or BRANCHES[id].owner != member:
		return false
	if learned(hero, id) or points(hero) == 0:
		return false
	if not hero.has("learned_skills"):
		hero.learned_skills = {}
	hero.learned_skills[id] = true
	return true


static func technique(hero: Dictionary, id: String, base: Dictionary) -> Dictionary:
	if not BRANCHES.has(id) or not learned(hero, id):
		return base
	var result := base.merged(BRANCHES[id].changes, true)
	result["branch"] = BRANCHES[id].name
	return result
