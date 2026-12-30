extends RefCounted
## Party dictionaries own the allocated ranks, so battle retries restore them too.

const UI := preload("res://ui/nautical.gd")
const Rules := preload("res://battle/encounter.gd")
const BRANCHES := ["力量", "体力", "魔力"]
const STATS := ["攻击", "生命上限", "魔力上限"]
const KEYS := ["atk", "max_hp", "max_mp"]
const GAINS := [2, 12, 4]
const SKILLS := [Rules.SKILL, Rules.SPECIAL, Rules.SUPPORT]
const SKILL_TEXT := [
	["挥剑攻击所有敌人。", "重击单个敌人，击中暴露的弱点时增伤。", "本回合替同伴受击，自身受伤减半。"],
	["投出燃烧药剂，击中暴露的弱点时增伤。", "全队各恢复 36 HP，可救起倒地队员。", "单人恢复 50 HP，可救起倒地队员。"]
]
const BONUS := Color("aec2ff")
const IVORY := Color("f4f3fc")
const GOLD := Color("ead3a2")
const DUST := Color("c0c1d8")
const THREAD := Color("bdbcd387")
const BLUE := Color("8cdbeb")
const TABS := [Rect2(461, 14, 132, 42), Rect2(601, 14, 132, 42)]
const BAG := Rect2(952, 14, 142, 42)
const CLOSE := Rect2(1106, 14, 127, 42)
const ALLOCATE := Rect2(1042, 392, 161, 42)
const YES := Rect2(657, 414, 203, 49)
const NO := Rect2(420, 414, 203, 49)
const CARD := Rect2(50, 78, 376, 579)

var member := 0
var branch := 0
var confirming := false
var _message := ""
var _until := 0.0


func points(hero: Dictionary) -> int:
	var ranks: Array = hero.get("growth", [0, 0, 0])
	return maxi(0, int(hero.level) - int(ranks[0]) - int(ranks[1]) - int(ranks[2]))


func open(app) -> void:
	member = 1 if app.field and app.field.lia_leads else 0
	branch = 0
	confirming = false
	_message = ""


func _select(app, who: int, choice: int) -> void:
	if member != who or branch != choice:
		member = who
		branch = choice
		_message = ""
		app.audio.play_fx("select")


func _preview(hero: Dictionary) -> String:
	var value: int = hero[KEYS[branch]]
	return "%s    %d   →   %d" % [STATS[branch], value, value + GAINS[branch]]


func _activate(app) -> void:
	var hero: Dictionary = app.party.heroes[member]
	if points(hero) == 0:
		confirming = false
		return
	if not confirming:
		confirming = true
		app.audio.play_fx("click")
		return
	_message = "成长完成      " + _preview(hero)
	_until = app.clock + 2.6
	if not hero.has("growth"):
		hero.growth = [0, 0, 0]
	hero.growth[branch] += 1
	hero[KEYS[branch]] += GAINS[branch]
	if branch == 1 and hero.hp > 0:
		hero.hp = mini(hero.max_hp, hero.hp + GAINS[branch])
	elif branch == 2:
		hero.mp = mini(hero.max_mp, hero.mp + GAINS[branch])
	confirming = false
	app.audio.play_fx("magic")


func _leave(app, mode: String) -> void:
	confirming = false
	app.audio.play_fx("click")
	app._change(mode)


func _back(app) -> void:
	if confirming:
		confirming = false
		app.audio.play_fx("click")
	else:
		_leave(app, "walk")


func _branch_rect(index: int) -> Rect2:
	return Rect2(483 + index * 244, 298, 232, 80)


func input_event(app, event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if key == KEY_ESCAPE:
			_back(app)
		elif key == KEY_C:
			_leave(app, "walk")
		elif key in [KEY_B, KEY_I]:
			_leave(app, "bag")
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F]:
			_activate(app)
		elif not confirming:
			if key in [KEY_TAB, KEY_Q, KEY_E]:
				_select(app, 1 - member, branch)
			elif key in [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_S]:
				_select(app, member, posmod(branch + 1, 3))
			elif key in [KEY_LEFT, KEY_UP, KEY_A, KEY_W]:
				_select(app, member, posmod(branch - 1, 3))
		return
	if event is InputEventMouseMotion:
		if not confirming:
			for i in 3:
				if _branch_rect(i).has_point(event.position):
					_select(app, member, i)
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_back(app)
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var pos: Vector2 = event.position
	if confirming:
		if YES.has_point(pos):
			_activate(app)
		elif NO.has_point(pos):
			_back(app)
		return
	if CLOSE.has_point(pos):
		_leave(app, "walk")
	elif BAG.has_point(pos):
		_leave(app, "bag")
	elif ALLOCATE.has_point(pos):
		_activate(app)
	else:
		for i in 2:
			if TABS[i].has_point(pos):
				_select(app, i, branch)
				return
		for i in 3:
			if _branch_rect(i).has_point(pos):
				_select(app, member, i)
				_activate(app)
				return


func paint(app) -> void:
	var hero: Dictionary = app.party.heroes[member]
	var available := points(hero)
	UI.backdrop(app)
	_header(app)
	UI.fade(app, Rect2(425, 68, 855, 600), Color("0c0c1e68"), Color("060518bf"))
	_portrait(app)
	_stats(app, hero)
	_growth(app, hero, available)
	_techniques(app)
	app._txt("Tab   切换队员         ←  →   选择成长方向         Enter   预览与确认         Esc   返回", 0, 700, 16, DUST, 1280, true)
	if confirming:
		_dialog(app, hero, available)


func _fit(text: String, face: Font, px: int, width: float) -> String:
	if face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
		return text
	var prefix: String = text.left(20)
	while prefix.length() > 0 and face.get_string_size(prefix + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		prefix = prefix.left(prefix.length() - 1)
	return prefix + "…"


func _button(app, rect: Rect2, text: String, selected: bool, enabled := true) -> void:
	var lit: bool = enabled and (selected or rect.has_point(app.get_local_mouse_position()))
	UI.button(app, rect, lit)
	var limit: float = rect.size.x - (36 if rect in TABS else 16)
	var px: int = 17 if app.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x <= limit else 15
	app._txt(_fit(text, app.font, px, limit), rect.position.x, rect.get_center().y + 6, px,
		IVORY if enabled else DUST, rect.size.x, true)


func _header(app) -> void:
	UI.heading(app, "队伍养成")
	for i in 2:
		var hero: Dictionary = app.party.heroes[i]
		_button(app, TABS[i], hero.name, member == i)
		if points(hero) > 0:
			app._diamond(TABS[i].position + Vector2(118, 21), 4, GOLD)
	_button(app, BAG, "B   背包装备", false)
	_button(app, CLOSE, "Esc   返回", false)


func _portrait(app) -> void:
	var id := "hero" if member == 0 else "lia"
	var tex := UI.folio(id, app.art.get(id+"_card"))
	if not tex: return
	var frame := UI.fit(app, tex, CARD)
	app.draw_rect(frame.grow(3), Color("d1c4adac"), false, 1, true)
	for p: Vector2 in [frame.position-Vector2(3,3),frame.end+Vector2(3,3)]:
		UI.star(app, p, 6, GOLD)


func _stats(app, hero: Dictionary) -> void:
	var face: Font = app.title_font
	var width: float = face.get_string_size(hero.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	var px := clampi(floori(210.0 * 36 / maxf(1, width)), 18, 36)
	var display := _fit(hero.name, face, px, 210)
	var job_x := 506 + maxf(70, face.get_string_size(display, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	app._txt(display, 481, 126, px, IVORY, -1, false, true)
	app._txt(hero.job, job_x, 123, 19, GOLD)
	app._txt("Lv. %02d" % hero.level, job_x + 112, 123, 20, BONUS)
	app._txt("攻击", 944, 122, 17, DUST)
	app._txt(str(hero.atk), 996, 124, 26, IVORY)
	app._txt("防御", 1084, 122, 17, DUST)
	app._txt(str(hero.def), 1136, 124, 26, IVORY)
	_meter(app, 483, "HP", hero.hp, hero.max_hp, BONUS)
	_meter(app, 731, "MP", hero.mp, hero.max_mp, BLUE)
	_meter(app, 979, "EXP", hero.xp, 30, GOLD)
	app._txt("装备", 483, 221, 17, DUST)
	var weapon: String = app.SWORDS[app.weapon] if member == 0 else "药剂包"
	app._txt(weapon, 545, 221, 18, IVORY)
	if member == 0 and app.weapon > 0:
		app._txt("攻击 +%d" % (int(app.weapon) * 6), 677, 221, 16, BONUS)
	UI.rule(app, 483, 242, 720, THREAD)


func _meter(app, x: float, label: String, value: int, limit: int, color: Color) -> void:
	app._txt(label, x, 165, 17, color)
	app.draw_string(app.font, Vector2(x + 56, 165), "%d / %d" % [value, limit], HORIZONTAL_ALIGNMENT_RIGHT, 168, 18, IVORY)
	app.draw_line(Vector2(x, 181), Vector2(x + 224, 181), Color("3b3b57"), 5)
	var width := clampf(value * 224.0 / maxi(1, limit), 0, 224)
	if width > 0:
		app.draw_line(Vector2(x, 181), Vector2(x + width, 181), color, 5)
		app._diamond(Vector2(x + width, 181), 4, color.lightened(0.35))


func _growth(app, hero: Dictionary, available: int) -> void:
	app._txt("能力成长", 483, 281, 25, GOLD, -1, false, true)
	app._txt("每升一级获得 1 点", 612, 279, 16, DUST)
	app._diamond(Vector2(1061, 272), 6, GOLD)
	app._txt("成长点", 1079, 278, 18, IVORY)
	app._txt(str(available), 1160, 281, 26, BONUS if available > 0 else DUST)
	var ranks: Array = hero.get("growth", [0, 0, 0])
	for i in 3:
		var rect := _branch_rect(i)
		var selected := i == branch
		var accent := BONUS if selected else GOLD
		UI.button(app, rect, selected)
		var pos := rect.position
		_icon(app, pos + Vector2(35, 40), i, accent)
		app._txt(BRANCHES[i], pos.x + 68, pos.y + 34, 22, IVORY, -1, false, true)
		app._txt("%s +%s" % [STATS[i], GAINS[i]], pos.x + 68, pos.y + 61, 16, accent)
		app._txt("已投 %d" % ranks[i], pos.x + 151, pos.y + 32, 15, DUST)
	if not _message.is_empty() and app.clock < _until:
		app._txt(_message, 483, 421, 19, BONUS)
	elif available > 0:
		app._txt("预览", 483, 420, 17, DUST)
		app._txt(_preview(hero), 550, 421, 20, BONUS)
	else:
		app._txt("本级成长点已用完，升级后可继续分配。", 483, 420, 17, DUST)
	_button(app, ALLOCATE, "Enter  分配" if available > 0 else "暂无成长点", available > 0, available > 0)
	UI.rule(app, 483, 450, 720, THREAD)


func _icon(app, center: Vector2, index: int, tint: Color) -> void:
	app.draw_circle(center, 22, Color("131326d9"))
	app.draw_arc(center, 22, 0, TAU, 40, Color(tint, 0.55), 1.0, true)
	match index:
		0:
			app.draw_line(center + Vector2(-11, 11), center + Vector2(10, -10), tint, 3, true)
			app.draw_line(center + Vector2(-11, 0), center + Vector2(0, 11), tint, 3, true)
			app._diamond(center + Vector2(-11, 11), 3, tint)
		1:
			app.draw_line(center - Vector2(0, 11), center + Vector2(0, 11), tint, 5)
			app.draw_line(center - Vector2(11, 0), center + Vector2(11, 0), tint, 5)
		2:
			app._diamond(center, 13, tint)
			app._diamond(center, 8, Color("222042"))
			app._diamond(center + Vector2(10, -9), 4, tint)


func _techniques(app) -> void:
	app._txt("职业技能", 483, 491, 25, GOLD, -1, false, true)
	for i in 3:
		var y := 532 + 46 * i
		var action: int = SKILLS[i]
		var cost: int = Rules.COSTS[member][action]
		app._txt(["技能", "特技", "支援"][i], 483, y, 16, DUST)
		app._txt(Rules.NAMES[member][action], 550, y, 21, IVORY, -1, false, true)
		app._txt(SKILL_TEXT[member][i], 651, y, 17, DUST)
		app._txt("%d MP" % cost if cost > 0 else "无消耗", 1121, y, 17, BLUE, 82, true)


func _dialog(app, hero: Dictionary, available: int) -> void:
	app.draw_rect(Rect2(0, 0, 1280, 720), Color("070617cf"))
	UI.panel(app, Rect2(346, 209, 588, 302), Color("16162bff"), GOLD)
	var display := _fit(hero.name, app.title_font, 28, 305)
	app._txt("%s    ·    提升%s" % [display, BRANCHES[branch]], 376, 272, 28, IVORY, 528, true, true)
	UI.rule(app, 416, 293, 448, THREAD)
	app._txt(_preview(hero), 376, 340, 26, BONUS, 528, true)
	app._txt("消耗 1 点，剩余 %d 点。确认后无法重置。" % (available - 1), 376, 380, 18, IVORY, 528, true)
	_button(app, NO, "Esc  取消", false)
	_button(app, YES, "Enter  确认", true)
