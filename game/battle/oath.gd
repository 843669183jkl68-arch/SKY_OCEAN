extends RefCounted
## Local state of the roadside ambush. Only the two player heroes persist.
const BOAR := 2
const TUSK := 3
const EDGAR := 4
const ARTS := {
	"heavy":{"name":"重击", "mp":4, "power":1.95, "tip":"蓄力挥出重击。可压制失衡目标，收招时防御降低。"},
	"pierce":{"name":"精准突刺", "mp":3, "power":1.62, "tip":"直刺单体，穿透大部分护甲。"},
	"parry":{"name":"招架反击", "mp":2, "gain":1, "tip":"本轮拦截近身攻击并反击，蓄能 +1。"}
}
const LOG := {"name":"推落倒木", "mp":0}
const SLOPE := {"name":"借坡闪避", "mp":0}
var art := ""
var mastery := 0
var feat := ""
var sense := false
var art_used := false
var art_effective := false
var round_no := 0
var logs := 1
var barrier := false
var slope := -1
var parrying := false
var exposed := false
var shattered := false
var off_balance := -1
var stunned := {}
var counter := 0
var intercepted := false


func _init(units: Array) -> void:
	var hero: Dictionary = units[0]
	art = hero.get("sword_art","")
	if not ARTS.has(art):
		art = ""
	mastery = clampi(int(hero.get("mastery",0)),0,100)
	feat = hero.get("feat","")
	sense = hero.get("sense",false)
	logs = 2 if feat == "survival" else 1
	units.append({"name":"受惊的野猪", "hp":84, "max_hp":84, "def":3})
	units.append({"name":"晶化獠牙兽", "hp":236, "max_hp":236, "def":15})
	units.append({"name":"埃德加", "hp":60, "max_hp":86, "def":3})


func start_turn(turn: int) -> void:
	round_no = turn
	barrier = false
	slope = -1
	parrying = false
	exposed = false
	counter = 0
	intercepted = false


func rush() -> bool:
	return round_no % 2 == 1


func dazed(i: int) -> bool:
	return stunned.get(i,-1) == round_no


func enemy_action(i: int) -> String:
	if dazed(i):
		return "倒地"
	if i == BOAR:
		return "乱撞"
	return "冲锋" if rush() else "獠牙横挑"


func target(i: int, units: Array, cover: bool) -> int:
	var charge := i == TUSK and rush()
	if charge and slope >= 0 and units[slope].hp > 0:
		return slope
	if units[0].hp > 0 and (cover or (parrying and not charge)):
		return 0
	var schedule := [EDGAR,1,0] if i == BOAR else [0,EDGAR,EDGAR,1,1,EDGAR]
	var aimed: int = schedule[(round_no-1)%schedule.size()]
	if units[aimed].hp <= 0:
		aimed = 1 - aimed
	return aimed


func terrain_blocked(is_log: bool) -> String:
	if barrier or slope >= 0:
		return "本轮已借用地形。"
	if is_log and logs == 0:
		return "倒木已用尽。"
	return ""


func prepare(id: String, actor: int) -> void:
	counter = 0
	intercepted = false
	if ARTS.has(id):
		art_used = true
	match id:
		"log":
			logs -= 1
			barrier = true
		"slope":
			slope = actor
		"parry":
			parrying = true
		"heavy":
			exposed = true


func multiplier(id: String, i: int) -> float:
	var training := 1.0+mastery*0.0018
	match id:
		"heavy":
			return training*(1.5 if off_balance == round_no and i == TUSK else 1.0)
		"pierce":
			var precise := 1.12 if feat == "keen" else 1.0
			return training*precise*(1.23 if i == TUSK and (rush() or off_balance == round_no) else 1.0)
	return 1.0


func armor(id: String, i: int, defense: int) -> int:
	if id == "pierce" or (id == "heavy" and i == TUSK and off_balance == round_no):
		return floori(defense*0.2)
	if id == "ember":
		return floori(defense*0.5)
	return defense


func on_hit(id: String, i: int, target_unit: Dictionary) -> String:
	if id == "pierce" and i == TUSK:
		art_effective = true
		return "穿透  "
	if id == "heavy" and i == TUSK and off_balance == round_no:
		art_effective = true
		shattered = true
		target_unit.def = 4
		stunned[i] = round_no
		return "碎晶  "
	return ""


func strike(r, i: int, victim: int) -> Dictionary:
	counter = 0
	var unit: Dictionary = r.units[victim]
	var charge := i == TUSK and rush()
	intercepted = barrier or (charge and victim == slope)
	if intercepted:
		if charge:
			off_balance = round_no+1
		r.dodged = true
		return {victim:"撞上倒木" if barrier else "避开"}
	var strength := 24 if i == BOAR else (56 if charge else 32)
	var loss := maxi(1,strength-int(unit.def))
	var tag := ""
	if parrying and victim == 0 and not charge:
		loss = 0 if i == BOAR else ceili(loss*0.25)
		counter = roundi(unit.atk*(1.55+mastery*0.003))+(8 if feat == "reflex" else 0)
		if i == BOAR:
			stunned[i] = round_no+1
		r.units[i].hp = maxi(0,r.units[i].hp-counter)
		art_effective = true
		tag = "招架"
	elif victim < 2 and r.guards[victim]:
		loss = ceili(loss*0.25)
		tag = "防御"
	elif victim == 0 and r.covering:
		loss = ceili(loss*(100-int(r.skill(0,r.SUPPORT).reduction))/100.0)
		tag = "掩护"
	elif victim == 0 and exposed:
		loss = ceili(loss*1.2)
		tag = "破绽"
	unit.hp = maxi(0,unit.hp-loss)
	return {victim:tag+("  −%d"%loss if loss > 0 else "")}
