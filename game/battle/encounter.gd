extends RefCounted
## Heroes use IDs 0 and 1, then enemies in formation order. Party data is shared.

const Skills := preload("res://battle/skills.gd")
const Oath := preload("res://battle/oath.gd")
enum { ATTACK, SKILL, BLOCK, SPECIAL, SUPPORT, POTION, ART, LOG, SLOPE }
var oath: Oath
# Keep slot numbers for shortcuts and the growth page. Mechanics follow the skill ID.
const LOADOUT := [
	["attack", "sweep", "guard", "shatter", "cover", "potion"],
	["attack", "ember", "guard", "rain", "aid", "potion"]
]
const SKILLS := {
	"attack": {"name":"攻击", "mp":0, "power":1.0, "gain":1, "tip":"攻击单个敌人，蓄能 +1。"},
	"sweep": {"name":"横扫", "mp":3, "power":0.90, "group":true, "tip":"挥剑横扫所有敌人。"},
	"guard": {"name":"防御", "mp":0, "gain":1, "tip":"本回合减伤 75%，恢复 3 MP，蓄能 +1。"},
	"shatter": {"name":"破晶斩", "mp":5, "power":2.2, "weak":true, "tip":"重击单个敌人，魔狼弱点暴露时威力提高 60%。"},
	"cover": {"name":"掩护", "mp":0, "gain":1, "reduction":50, "tip":"替莉娅承受攻击，本回合自身减伤 50%，蓄能 +1。"},
	"ember": {"name":"焰种", "mp":3, "power":1.65, "weak":true, "tip":"投出燃烧药剂，魔狼弱点暴露时威力提高 60%。"},
	"rain": {"name":"春雨", "mp":6, "heal":36, "group":true, "tip":"全队各恢复 36 HP，可救起倒地伙伴。"},
	"aid": {"name":"急救", "mp":4, "heal":50, "tip":"单人恢复 50 HP，可救起倒地伙伴。"},
	"potion": {"name":"药水", "mp":0, "heal":45, "item":true, "tip":"消耗一瓶药水，单人恢复 45 HP，可救起倒地伙伴。"}
}
const CAP := 3
const SPEND := 2
const BOOST := 1.5
const BREAK_BONUS := 8
static var NAMES := _columns("name")
static var COSTS := _columns("mp")

static func _columns(key: String) -> Array:
	var rows := []
	for slots: Array in LOADOUT:
		var row := []
		for id: String in slots:
			row.append(SKILLS[id][key])
		rows.append(row)
	return rows

var charge := 2
# Enemy ID -> partner eligible to exploit the opening on their next action.
var openings := {}
var party: Dictionary
var units: Array = []
var _techniques: Array = []
var elite: bool # Only the lighthouse duel reserves a finisher.
var forest_wolf: bool
var turn := 0
var guards := [false, false]
var covering := false
var marked := 0
var enraged := false
var double_strike := false
var winded := false
var combo_seen := false
var dodged := false


func _init(encounter: int, team: Dictionary) -> void:
	party = team
	elite = encounter == 2
	forest_wolf = encounter == 3
	units.append_array(team.heroes)
	# A retry builds from its restored party. Never write into shared tutorial data.
	for i in LOADOUT.size():
		var row: Array[Dictionary] = []
		for id: String in LOADOUT[i]:
			row.append(Skills.technique(units[i], id, SKILLS[id]))
		_techniques.append(row)
	if encounter == 4:
		oath = Oath.new(units)
	elif elite:
		units.append({"name": "躁动的魔狼", "hp": 242, "max_hp": 242, "def": 4})
	elif forest_wolf:
		units.append({"name": "狂暴魔狼", "hp": 120, "max_hp": 120, "def": 5})
	else:
		for letter in ["A", "B", "C"]:
			units.append({"name": "史莱姆 " + letter, "hp": 36, "max_hp": 36, "def": 1})


func new_round() -> void:
	winded = double_strike
	turn += 1
	if oath:
		oath.start_turn(turn)
	double_strike = enraged and charging()
	guards = [false, false]
	covering = false
	marked = (turn - 1) % 2 if forest_wolf else (turn >> 1) % 2
	if units[marked].hp == 0:
		marked = 1 - marked


func fighters() -> int:
	return Oath.EDGAR if oath else units.size()


func friendly(i: int) -> bool:
	return i < 2 or (oath != null and i == Oath.EDGAR)


func lost() -> bool:
	return alive(true).is_empty() or (oath != null and units[Oath.EDGAR].hp <= 0)


func alive(allies: bool) -> Array[int]:
	var ids: Array[int] = []
	var start := 0 if allies else 2
	var stop := 2 if allies else fighters()
	for i in range(start, stop):
		if units[i].hp > 0:
			ids.append(i)
	return ids


func is_wolf() -> bool:
	return elite or forest_wolf


func heavy_bite() -> bool:
	return forest_wolf and turn % 2 == 0


func charging() -> bool:
	return elite and turn % 2 == 1


func staggered() -> bool:
	return elite and combo_seen and units[2].hp <= 30 and units[2].hp > 0


func finish_wolf() -> void:
	# The hero can only strike after the player commits to Lia's opening.
	if staggered():
		units[2].hp = 0


func action_id(actor: int, cmd: int) -> String:
	if cmd == ART:
		return oath.art
	if cmd >= LOG:
		return "log" if cmd == LOG else "slope"
	return LOADOUT[actor][cmd]


func skill(actor: int, cmd: int) -> Dictionary:
	if cmd == ART:
		return Oath.ARTS[oath.art]
	if cmd >= LOG:
		return Oath.LOG if cmd == LOG else Oath.SLOPE
	return _techniques[actor][cmd]


func price(actor: int, cmd: int) -> int:
	return skill(actor, cmd).mp


func branch(actor: int, cmd: int) -> String:
	return skill(actor, cmd).get("branch", "") if actor < 2 else ""


func break_bonus(actor: int, cmd: int) -> int:
	return skill(actor, cmd).get("break_bonus", BREAK_BONUS)


func label(actor: int, cmd: int) -> String:
	if actor >= 2:
		if oath:
			return oath.enemy_action(actor)
		if forest_wolf:
			return "重咬" if heavy_bite() else "撕咬"
		if double_strike:
			return "追咬" if cmd == SKILL else "连续扑击"
		return ("裂地猛扑" if charging() else "撕咬") if elite else "弹跳冲撞"
	if cmd >= ART:
		return skill(actor,cmd).name
	if LOADOUT[actor][cmd] == "guard" and elite:
		return "格挡"
	return NAMES[actor][cmd]


func tip(actor: int, cmd: int) -> String:
	if elite and actor == 0 and cmd == BLOCK:
		return "减伤 75%，闪避单次猛扑，恢复 3 MP，蓄能 +1。"
	if oath and actor == 0 and cmd == SUPPORT:
		return "本轮代替同伴及伤员受击，减伤 %d%%。" % skill(actor,cmd).reduction
	if (forest_wolf or oath) and skill(actor, cmd).has("weak"):
		if not branch(actor, cmd).is_empty():
			return Skills.BRANCHES[LOADOUT[actor][cmd]].effect
		return "重击单个敌人。" if actor == 0 else "投出燃烧药剂，攻击单个敌人。"
	return skill(actor, cmd).tip


func intent(enemy: int) -> String:
	var move := label(enemy, ATTACK)
	if oath and oath.dazed(enemy):
		return move
	if double_strike:
		move += "＋" + label(enemy, SKILL)
	return "%s → %s" % [move, units[targets(enemy, ATTACK)[0]].name]


func boostable(actor: int, cmd: int) -> bool:
	if actor >= 2:
		return false
	var data := skill(actor, cmd)
	return data.has("power") or (data.has("heal") and not data.has("item"))


func can_boost(actor: int, cmd: int) -> bool:
	return charge >= SPEND and boostable(actor, cmd)


func follow_up(actor: int, enemy: int) -> bool:
	return openings.get(enemy, -1) == actor


# Predictions and impact use exactly the same rounding and wolf HP floor.
func damage_to(actor: int, cmd: int, enemy: int, boost: bool) -> int:
	var power := float(units[actor].atk) * float(skill(actor, cmd).power)
	if weak(actor, cmd):
		power *= 1.6
	if boost and can_boost(actor, cmd):
		power *= BOOST
	var defense := int(units[enemy].def)
	if oath:
		var id := action_id(actor,cmd)
		power *= oath.multiplier(id,enemy)
		defense = oath.armor(id,enemy,defense)
	var extra := break_bonus(actor, cmd) if follow_up(actor, enemy) else -defense
	var damage := maxi(1, roundi(power) + extra)
	return mini(damage, units[enemy].hp - 1) if elite else damage


func recovery(actor: int, cmd: int, boost: bool) -> int:
	var multiplier := BOOST if boost and can_boost(actor, cmd) else 1.0
	return roundi(skill(actor, cmd).heal * multiplier)


func blocked(actor: int, cmd: int) -> String:
	if cmd >= ART:
		if not oath or (cmd == ART and (actor != 0 or oath.art == "")):
			return "未习得武技。"
		if cmd >= LOG:
			return oath.terrain_blocked(cmd == LOG)
	if price(actor, cmd) > units[actor].mp:
		if oath or forest_wolf:
			return "MP 不足。"
		return "MP 不足，防御可恢复 3 MP。"
	if skill(actor, cmd).has("item") and party.potions < 1:
		return "药水已用尽。"
	if not oath and action_id(actor,cmd) == "cover" and units[1].hp == 0:
		return "莉娅已倒地。" if forest_wolf else "莉娅已倒地，请先用药水救起她。"
	if healing(actor, cmd) and targets(actor,cmd).is_empty():
		return "全队生命已满。"
	return ""


func healing(actor: int, cmd: int) -> bool:
	return actor < 2 and skill(actor, cmd).has("heal")


func weak(actor: int, cmd: int) -> bool:
	return actor < 2 and elite and not charging() and skill(actor, cmd).has("weak")


func targets(actor: int, cmd: int) -> Array[int]:
	var ids: Array[int] = []
	if actor >= 2:
		if oath:
			ids.append(oath.target(actor,units,covering))
			return ids
		var victim := marked if is_wolf() else (actor + turn - 1) % 2
		if units[victim].hp == 0:
			victim = 1 - victim
		ids.append(0 if covering and units[0].hp > 0 else victim)
	elif healing(actor, cmd):
		for i in 2:
			if units[i].hp < units[i].max_hp:
				ids.append(i)
		if oath and units[Oath.EDGAR].hp > 0 and units[Oath.EDGAR].hp < units[Oath.EDGAR].max_hp:
			ids.append(Oath.EDGAR)
	elif not skill(actor, cmd).has("power"):
		ids.append(actor)
	else:
		ids = alive(false)
	return ids


func is_group(actor: int, cmd: int) -> bool:
	return actor < 2 and skill(actor, cmd).has("group")


# Called exactly once at impact. Return values are captions for existing UI units.
func resolve(actor: int, cmd: int, victims: Array[int], boost := false) -> Dictionary:
	dodged = false
	if oath and actor >= 2:
		return oath.strike(self, actor, victims[0])
	var captions := {}
	var enhanced := boost and can_boost(actor, cmd)
	var next_openings := {}
	if actor < 2:
		if victims.is_empty() or blocked(actor, cmd) != "":
			return {}
		var id := action_id(actor,cmd)
		if oath:
			oath.prepare(id,actor)
		units[actor].mp -= price(actor, cmd)
		if skill(actor, cmd).has("item"):
			party.potions -= 1
		if id == "guard":
			guards[actor] = true
			units[actor].mp = mini(units[actor].max_mp, units[actor].mp + 3)
		if id == "cover":
			covering = true
	for i: int in victims:
		var target: Dictionary = units[i]
		var caption := ""
		var damage := 0
		if actor >= 2:
			var strength := 13 if not elite else (61 if charging() else 28)
			if forest_wolf:
				strength = 42 if heavy_bite() else 27
			if double_strike:
				strength = 47 if cmd == ATTACK else 34
				if cmd == SKILL:
					combo_seen = true
			damage = maxi(1, strength - int(target.def))
			if i == 0 and guards[i] and charging() and not double_strike:
				# A well-timed front guard lets the swordsman sidestep the pounce.
				dodged = true
				damage = 0
				caption = "闪避"
			elif guards[i]:
				damage = ceili(damage * 0.25)
				caption = "格挡  "
			elif covering:
				damage = ceili(damage * (100 - int(skill(0, SUPPORT).reduction)) / 100.0)
				caption = "掩护  "
		elif action_id(actor,cmd) in ["guard", "cover", "log", "slope", "parry"]:
			captions[i] = label(actor, cmd)
			continue
		elif healing(actor, cmd):
			var amount := recovery(actor, cmd, enhanced)
			amount = mini(amount, target.max_hp - target.hp)
			target.hp += amount
			captions[i] = ("强化  +" if enhanced else "+") + str(amount)
			continue
		else:
			damage = damage_to(actor, cmd, i, enhanced)
			if follow_up(actor, i):
				caption = "协击  "
			elif weak(actor, cmd):
				caption = "弱点  "
			if oath:
				var result := oath.on_hit(action_id(actor,cmd),i,target)
				if result:
					caption = result
			if enhanced and target.hp > damage:
				next_openings[i] = 1 - actor
				caption = "破防  "
		if elite and i == 2:
			# The ordinary exchange ends with a stagger; reserve the kill for the duo.
			if target.hp - damage <= target.max_hp * 0.5:
				enraged = true
		target.hp = maxi(0, target.hp - damage)
		captions[i] = caption + "−" + str(damage) if damage > 0 else (caption if dodged else "失衡")
	if actor < 2:
		openings = next_openings
		charge = charge - SPEND if enhanced else mini(CAP, charge + int(skill(actor, cmd).get("gain", 0)))
	return captions
