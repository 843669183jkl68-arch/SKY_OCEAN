extends RefCounted
## Selection is local to this menu. All actual quantities and stats live in the party.

const UI := preload("res://ui/nautical.gd")
const Actors := preload("res://actors.gd")
const GOLD := Color("ead3a2")
const IVORY := Color("f4f3fc")
const MINT := Color("aec2ff")
const BLUE := Color("8cdbeb")
const DUST := Color("c0c1d8")
const ROSE := Color("ffab8f")
const THREAD := Color("bdbcd387")
const BORDER := Color("d0ccde45")
const GROWTH := Rect2(952, 14, 142, 42)
const CLOSE := Rect2(1106, 14, 127, 42)
const ACTION := Rect2(438, 576, 369, 56)
const GROUPS := ["全部", "装备", "消耗", "材料"]
const GROUP_OF := [1, 1, 1, 2, 3, 3, 3, 2, 2]
const ROWS := 3
const COLS := 3
const ICONS := [
	preload("res://art/folio/old_sword.png"),preload("res://art/blade.png"),
	preload("res://art/folio/satchel.png"),preload("res://art/folio/potion.png"),
	preload("res://art/moondew.png"),preload("res://art/folio/gel.png"),
	preload("res://art/folio/shard.png"),preload("res://art/folio/bread.png"),
	preload("res://art/folio/ether.png")
]
const LABELS := ["老旧的铁剑", "精制铁剑", "药剂包", "回复药水", "月露草", "史莱姆凝胶", "魔力碎屑", "面包", "魔力药水"]
const KINDS := ["单手剑", "单手剑", "药师装备", "回复道具", "制药材料", "材料", "材料", "食物", "回复道具"]
const KEYS := ["", "", "", "potions", "grass", "gel", "shards", "bread", "ether"]
const AMOUNT := {3: 45, 7: 25, 8: 10}
const DESCRIPTION := [
	["剑刃上留着一道道练习时的磕痕。", "卸下后，剑仍会留在背包里。"],
	["格雷从去年冬天开始打造的礼物。", "握住剑柄，手指恰好落在合适的位置。"],
	["莉娅随身携带的药剂包。", "药草和玻璃小瓶分放在不同的夹层里。"],
	["为一名队员回复 45 点生命。", "探索和战斗时均可使用。"],
	["在东村口以外的小路旁采集。", "每株月露草可配制一瓶回复药水。"],
	["从史莱姆身上取得的半透明凝胶。", "封好瓶口，它还在轻轻晃动。"],
	["从魔物身上脱落的蓝色结晶，仍有微光。", "山丘小路　·　史莱姆战利品"],
	["带着麦香的松软面包。", "为一名队员回复 25 点生命。"],
	["瓶中的蓝色药液清澈透亮。", "为一名队员回复 10 点魔力。"]
]
var member := 0
var cursor := 0
var _group := 0
var _all: Array[int] = []
var _items: Array[int] = []
var _sprites := [Actors.texture_for("hero"), Actors.texture_for("lia")]
var _message := ""
var _until := 0.0
var _success := false


func open(app) -> void:
	_sprites[0] = Actors.texture_for("hero")
	member = 1 if app.field and app.field.lia_leads else 0
	cursor = 0
	_message = ""
	_all.clear()
	# Keep both swords together and the herb recipe at the end for wraparound.
	for i in [0, 1, 2, 3, 7, 8, 5, 6, 4]:
		if i == 1 and app.stage < 1:
			continue
		if i in [7, 8, 5, 6] and app.party.get(KEYS[i], 0) <= 0:
			continue
		if i == 4 and app.stage < 2 and app.party.grass <= 0:
			continue
		_all.append(i)
	_filter(app, 0, true)


func _filter(app, group: int, opening := false) -> void:
	if not opening and group == _group: return
	var previous := -1 if opening or _items.is_empty() else _items[cursor]
	_group = group
	_items.clear()
	for item in _all:
		if group == 0 or GROUP_OF[item] == group:
			_items.append(item)
	cursor = maxi(0, _items.find(previous))
	_message = ""
	if not opening: app.audio.play_fx("select")


func _step(app, stride: int) -> void:
	if not _items.is_empty():
		_select(app, posmod(cursor + stride, _items.size()), member)


func _column(app, stride: int) -> void:
	if _items.size() <= ROWS: return
	var columns := ceili(float(_items.size()) / ROWS)
	var col := posmod(floori(float(cursor) / ROWS) + stride, columns)
	var index := col * ROWS + cursor % ROWS
	_select(app, mini(index, _items.size() - 1), member)


func _next_weapon(app, item: int) -> int:
	return 0 if app.weapon == item + 1 else item + 1


func _select(app, i: int, who: int) -> void:
	if i != cursor or member != who:
		_message = ""
		cursor = i
		member = who
		app.audio.play_fx("select")


func _readout(app, text: String, success: bool, sound: String) -> void:
	_message = text
	_until = app.clock + 2.3
	_success = success
	app.audio.play_fx(sound)


func _blocked(app, item: int) -> String:
	if item == 4 and app.party.grass < 1:
		return "还需要一株月露草"
	if AMOUNT.has(item):
		if app.party.get(KEYS[item], 0) <= 0:
			return LABELS[item] + "已用完"
		var hero: Dictionary = app.party.heroes[member]
		if item == 8 and hero.mp == hero.max_mp:
			return "魔力已满，无需使用"
		if item != 8 and hero.hp == hero.max_hp:
			return "生命已满，无需使用"
	return ""


func _use(app) -> void:
	if _items.is_empty():
		_filter(app, 0)
		return
	var item: int = _items[cursor]
	var reason := _blocked(app, item)
	if not reason.is_empty():
		_readout(app, reason, false, "click")
		return
	if item < 2:
		var pick := _next_weapon(app, item)
		var training: bool = app.stage >= 1 and not app.trained
		app._equip(pick)
		app.trained = app.stage >= 1
		var verb := "已卸下" if pick == 0 else "已装备"
		_readout(app, ("装备练习完成　" if training else "") + verb + LABELS[item], true, "guard")
	elif item == 4:
		app.party.grass -= 1
		app.party.potions += 1
		_readout(app, "调配成功　回复药水 +1", true, "magic")
	elif AMOUNT.has(item):
		var hero: Dictionary = app.party.heroes[member]
		var stat := "mp" if item == 8 else "hp"
		var gain := mini(AMOUNT[item], hero["max_" + stat] - hero[stat])
		hero[stat] += gain
		app.party[KEYS[item]] -= 1
		_readout(app, "%s　%s +%d" % [_short(app, hero.name, 17, 160), stat.to_upper(), gain], true, "heal")
	elif item == 2:
		_leave(app, "growth")
	else:
		_readout(app, "已收进材料袋，无法直接使用", false, "click")


func _leave(app, destination: String) -> void:
	app.audio.play_fx("click")
	app._change(destination)


func _tab(i: int) -> Rect2:
	return Rect2(40 + i * 94, 91, 86, 38)


# Down advances one item, then enters the next column. Unfilled cells never
# participate in keyboard wrapping or mouse hits.
func _cell(i: int) -> Rect2:
	return Rect2(40 + floori(float(i) / ROWS) * 126, 151 + (i % ROWS) * 138, 116, 128)


func _card(i: int) -> Rect2:
	return Rect2(861, 128 + 223 * i, 357, 204)


func input_event(app, event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_B, KEY_I: _leave(app, "walk")
			KEY_C: _leave(app, "growth")
			KEY_M: _leave(app, "map")
			KEY_J: _leave(app, "quest")
			KEY_F1: _leave(app, "help")
			KEY_F2: app.audio.toggle()
			KEY_1, KEY_2, KEY_3, KEY_4: _filter(app, event.keycode - KEY_1)
			KEY_DOWN, KEY_S: _step(app, 1)
			KEY_UP, KEY_W: _step(app, -1)
			KEY_LEFT: _column(app, -1)
			KEY_RIGHT: _column(app, 1)
			KEY_A, KEY_D, KEY_Q, KEY_E, KEY_TAB: _select(app, cursor, 1 - member)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F: _use(app)
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	var pos: Vector2 = event.position
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_leave(app, "walk")
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var stride := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		_step(app, stride)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if CLOSE.has_point(pos):
			_leave(app, "walk")
		elif GROWTH.has_point(pos):
			_leave(app, "growth")
		elif ACTION.has_point(pos):
			_use(app)
		else:
			for i in GROUPS.size():
				if _tab(i).has_point(pos):
					_filter(app, i)
					return
			for i in _items.size():
				if _cell(i).has_point(pos):
					_select(app, i, member)
					if event.double_click:
						_use(app)
					return
			for i in 2:
				if _card(i).has_point(pos):
					_select(app, cursor, i)
					return


func _short(app, text: String, px: int, width: float) -> String:
	if app.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
		return text
	var prefix := text.left(15)
	while not prefix.is_empty() and app.font.get_string_size(prefix + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		prefix = prefix.left(-1)
	return prefix + "…"


func _icon(app, item: int, rect: Rect2) -> void:
	var tex: Texture2D = ICONS[item]
	if item == 1:
		# The new blade is a tall, narrow sprite. Turn it onto the same
		# diagonal as the old sword without cutting off the point.
		var extent := (tex.get_width() + tex.get_height()) / sqrt(2.0)
		var size := tex.get_size() * (minf(rect.size.x, rect.size.y) / extent)
		app.draw_set_transform(rect.get_center(), PI / 4.0)
		app.draw_texture_rect(tex, Rect2(-size*.5, size), false)
		app.draw_set_transform(Vector2.ZERO)
	else:
		UI.fit(app, tex, rect)


func _button(app, r: Rect2, text: String, primary := false, enabled := true) -> void:
	var lit := enabled and (primary or r.has_point(app.get_local_mouse_position()))
	UI.button(app, r, lit)
	app._txt(text, r.position.x, r.get_center().y + 6, 18 if primary else 17,
		IVORY if enabled else DUST, r.size.x, true)


func _slot(app, i: int, mouse: Vector2) -> void:
	var rect := _cell(i)
	var p := rect.position
	if i >= _items.size():
		UI.panel(app, rect, Color("14142652"), Color("c6c3df26"), false)
		UI.star(app, rect.get_center(), 4, Color("c8c6e53b"))
		return
	var item := _items[i]
	var chosen := i == cursor
	var hover := rect.has_point(mouse)
	var count: int = 1 if item < 3 else app.party.get(KEYS[item], 0)
	var worn: bool = item == 2 or (item < 2 and app.weapon == item + 1)
	UI.panel(app, rect, Color("323459e5") if hover else Color("161528d9"), BORDER, false)
	if chosen:
		UI.button(app, rect, true)
		for corner in [-1, 1]:
			var q: Vector2 = rect.get_center() + (rect.size * .5 - Vector2(3, 3)) * corner
			app.draw_polyline(PackedVector2Array([q - Vector2(16 * corner, 0), q,
				q - Vector2(0, 16 * corner)]), GOLD, 2, true)
	_icon(app, item, Rect2(p + Vector2(19, 21), Vector2(78, 78)))
	if count == 0:
		app.draw_rect(Rect2(p + Vector2(4, 22), Vector2(108, 78)), Color("10102480"))
	if worn:
		app._txt("已装", p.x + 10, p.y + 20, 14, GOLD)
	app.draw_string(app.font, p + Vector2(46, 20), "× %d" % count,
		HORIZONTAL_ALIGNMENT_RIGHT, 60, 15, IVORY if count > 0 else ROSE)
	app._txt(LABELS[item], p.x, p.y + 117, 16, IVORY if chosen or hover else DUST, rect.size.x, true, true)


func _inventory(app) -> void:
	UI.fade(app, Rect2(0, 68, 430, 600), Color("0b091ad9"), Color("100e2063"))
	var mouse: Vector2 = app.get_local_mouse_position()
	for i in GROUPS.size():
		var tab := _tab(i)
		var selected := i == _group
		if selected or tab.has_point(mouse):
			UI.button(app, tab, selected)
		app._txt("%d  %s" % [i+1, GROUPS[i]], tab.position.x, tab.get_center().y + 6,
			16, IVORY if selected else DUST, tab.size.x, true)
	for i in ROWS * COLS:
		_slot(app, i, mouse)
	UI.rule(app, 42, 580, 364, THREAD)
	var coin := Vector2(57, 615)
	app.draw_circle(coin, 10, GOLD)
	app.draw_circle(coin, 8, Color("895926"))
	app._diamond(coin, 5, GOLD)
	app._txt("铜币", 77, 621, 17, DUST)
	app._txt(str(app.party.coins), 127, 622, 22, GOLD, -1, false, true)
	app._txt("共 %d 种" % _items.size(), 306, 621, 17, DUST, 100, true)


func _comparison(app, id: int) -> Array:
	if id < 2:
		var hero: Dictionary = app.party.heroes[0]
		var pick := _next_weapon(app, id)
		# Compare against the live value, preserving growth and level bonuses.
		var after: int = hero.atk + (pick - app.weapon) * 6
		return ["攻击力    %d    →    %d" % [hero.atk, after],
			"卸下武器" if pick == 0 else "装备武器", MINT if after > hero.atk else ROSE]
	if id == 2:
		return ["莉娅专用　·　固定装备", "查看队伍养成", GOLD]
	if id == 4:
		return ["月露草 ×1    →    回复药水 ×1", "配制一瓶药水", MINT]
	if AMOUNT.has(id):
		var hero: Dictionary = app.party.heroes[member]
		var stat := "mp" if id == 8 else "hp"
		var after := mini(hero["max_" + stat], hero[stat] + AMOUNT[id])
		var target := _short(app, hero.name, 18, 166)
		return ["%s    %d    →    %d" % [stat.to_upper(), hero[stat], after],
			"给 %s 使用" % target, BLUE if id == 8 else MINT]
	return ["材料袋    × %d" % app.party[KEYS[id]], "仅供留存", DUST]


func _preview(app) -> void:
	if _items.is_empty():
		UI.star(app, Vector2(622, 245), 18, GOLD)
		app._txt("暂无" + GROUPS[_group], 422, 343, 27, IVORY, 400, true, true)
		_button(app, ACTION, "Enter    查看全部", true)
		return
	var id := _items[cursor]
	var pivot := Vector2(622, 209)
	for i in 6:
		app.draw_circle(pivot, 110 + i * 6, Color("9b9eff0a"))
	_icon(app, id, Rect2(pivot - Vector2.ONE * 106, Vector2.ONE * 212))
	for i in 2:
		var a := PI*i
		app.draw_arc(pivot,114,a-1.40,a+1.40,64,THREAD,1.0,true)
		UI.star(app,pivot+Vector2(0,-114 if i==0 else 114),6,GOLD)
	app._txt(LABELS[id], 402, 372, 30, IVORY, 440, true, true)
	var summary: String = KINDS[id]
	if id < 2:
		summary += "　·　攻击 +%d" % ((id + 1) * 6)
		summary += "　·　" + _short(app, app.party.heroes[0].name, 17, 111) + "专用"
	elif id > 2:
		summary += "　·　持有 %d" % app.party.get(KEYS[id], 0)
	app._txt(summary, 402, 406, 17, GOLD, 440, true)
	for n in 2:
		var details: String = DESCRIPTION[id][n]
		if id == 6 and n == 1 and app.chapter:
			var drop: bool = app.chapter.v.get("loot",false)
			if app.chapter.quests.preview:
				details = "随身带来一份" + ("，另从魔狼身上找到一份" if drop else "")
			elif drop:
				details = "史莱姆战后、塔前魔狼身上各取得一份"
		app._txt(details, 405, 440 + 28 * n, 18, IVORY, 434, true)
	UI.rule(app, 454, 488, 336, THREAD)
	var result := _comparison(app, id)
	app._txt(result[0], 401, 525, 23, result[2], 442, true)
	var unavailable := _blocked(app, id)
	var action: String = result[1] if unavailable.is_empty() else unavailable
	var enabled := unavailable.is_empty() and id not in [5, 6]
	if enabled:
		action = "Enter    " + action
	_button(app, ACTION, action, true, enabled)
	if not _message.is_empty() and app.clock < _until:
		app._txt(_message, 401, 556, 17, MINT if _success else ROSE, 442, true)
	elif id < 2 and app.stage >= 1 and not app.trained:
		app._txt("装备练习　·　换装或卸下任一把剑", 401, 556, 16, GOLD, 442, true)
	elif AMOUNT.has(id):
		app._txt("点击右侧人物或按 Tab 切换对象", 401, 556, 16, DUST, 442, true)


func _meter(app, p: Vector2, label: String, value: int, cap: int, tint: Color) -> void:
	app._txt(label, p.x, p.y + 5, 16, tint)
	var start := p + Vector2(36, 0)
	var width := 176.0 * clampf(float(value) / maxi(1, cap), 0, 1)
	app.draw_line(start, start + Vector2(176, 0), Color("3b3b57"), 5)
	if width > 0:
		app.draw_line(start, start + Vector2(width, 0), tint, 5)
		app._diamond(start + Vector2(width, 0), 4, tint.lightened(0.35))
	app._txt("%d / %d" % [value, cap], p.x + 220, p.y + 5, 16, IVORY, 105, true)


func _party(app) -> void:
	UI.fade(app, Rect2(825, 68, 455, 600), Color("0b091a5e"), Color("0a0a1be5"))
	var item := -1 if _items.is_empty() else _items[cursor]
	app._txt("队伍与装备", 875, 112, 24, GOLD, -1, false, true)
	app._txt("Tab   切换队员", 1088, 111, 16, DUST)
	UI.rule(app, 875, 122, 340, THREAD)
	for i in 2:
		var actor: Dictionary = app.party.heroes[i]
		var r := _card(i)
		var y := r.position.y
		var chosen := i == member
		var hover := r.has_point(app.get_local_mouse_position())
		if chosen or hover:
			UI.fade(app, r, Color("646bcc70") if chosen else Color("67648e42"), Color("67648e00"))
		if chosen:
			for line_y in [r.position.y,r.end.y]:
				UI.fade(app,Rect2(r.position.x,line_y,r.size.x,1),Color("bbcbff"),Color("acbaff00"))
			UI.star(app,Vector2(861,y+102),6,GOLD)
		UI.fit(app,_sprites[i],Rect2(874,y+9,94,96))
		app._txt(_short(app, actor.name, 21, 141), 981, y + 36, 21, IVORY)
		app._txt("Lv. %02d" % actor.level, 1132, y + 36, 17, GOLD)
		app._txt(actor.job, 981, y + 65, 16, DUST)
		if chosen and AMOUNT.has(item):
			app._txt("使用对象", 1123, y + 65, 16, MINT)
		elif (item in [0,1] and i == 0) or (item == 2 and i == 1):
			app._txt("装备角色", 1123, y + 65, 16, GOLD)
		var equipment: String = "药剂包" if i == 1 else app.SWORDS[app.weapon]
		app._txt("装备　" + equipment, 981, y + 95, 16, GOLD)
		_meter(app, Vector2(879, y + 125), "HP", actor.hp, actor.max_hp, MINT)
		_meter(app, Vector2(879, y + 151), "MP", actor.mp, actor.max_mp, BLUE)
		app._txt("攻击  %d　　 防御  %d　　 经验  %d" % [actor.atk, actor.def, actor.xp], 879, y + 186, 16, DUST)
	UI.rule(app, 875, 579, 340, THREAD)
	var hint := "按数字键或点击分类筛选物品。"
	if AMOUNT.has(item):
		hint = "点击队员或按 Tab 选择使用对象。"
	elif item == 4:
		hint = "在东村口以东的小路旁寻找月露草。"
	elif item in [0,1]:
		hint = "再次确认已装备的剑，即可卸下。"
	elif item == 2:
		hint = "药剂包为莉娅的固定装备。"
	app._txt(hint, 867, 621, 16, DUST, 356, true)


func paint(app) -> void:
	UI.backdrop(app)
	UI.heading(app, "背包与装备")
	_button(app, GROWTH, "C   队伍养成")
	_button(app, CLOSE, "Esc   返回")
	_inventory(app)
	_preview(app)
	_party(app)
	app._txt("1–4   分类　　 ↑ ↓   选物品　　 ← →   切列　　 Tab   切换队员　　 Enter / 双击   使用或装备　　 Esc   返回", 0, 700, 16, DUST, 1280, true)
