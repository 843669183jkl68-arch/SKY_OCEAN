extends RefCounted
## Shared dialogue and reply layout in the 1280 × 720 design space.

const UI := preload("res://ui/nautical.gd")
const Decision := preload("res://ui/decision.gd")
const PAPER := Color("f4f4fc")
const GOLD := Color("ead3a2")
const SOFT := Color("c8c7e0")
const MINT := Color("b6c6ff")
const SHADOW := Color("020b14a0")
const WRAP := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
const SIZE := 18
const REPLY_TITLE := 20
const ROW_INSET := 10
const TEXT_INSET := 42
const REPLY_MARGIN := 2 * ROW_INSET + TEXT_INSET + 10
const REPLY_END := Vector2(1244, 686)
const INK := Color("2a2530")
const SPEAKERS := {
	"格雷":"gray", "村中男孩":"child1", "村中女孩":"child2", "农夫亚当":"farmer",
	"农夫的妻子":"wife", "旅行商人":"merchant", "外乡冒险者":"traveler", "老亨利":"henry",
	"农户":"farmer", "玛莎":"martha", "贝莎":"beth", "罗恩":"hunter", "商人":"merchant",
	"莱因哈特":"leo", "陌生的男人":"leo", "托比":"toby", "彼得":"peter", "艾米":"amy"
}
static var _heading: SystemFont
static var _body: FontVariation


static func _fonts() -> void:
	if _body:
		return
	_heading = SystemFont.new()
	_heading.font_names = PackedStringArray(["STKaiti", "华文楷体", "KaiTi", "Kaiti SC",
		"Noto Serif CJK SC", "SimSun", "Microsoft YaHei"])
	var song := SystemFont.new()
	song.font_names = PackedStringArray(["STZhongsong", "华文中宋", "Source Han Serif SC",
		"Noto Serif CJK SC", "Songti SC", "SimSun", "Microsoft YaHei"])
	_body = FontVariation.new()
	_body.base_font = song
	_body.spacing_top = 3
	_body.spacing_bottom = 3


static func _height(font: Font, text: String, width: float, px: int) -> float:
	return ceilf(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, px, -1, WRAP).y)


static func _text(app, font: Font, text: String, origin: Vector2, width: float, px: int,
		color: Color, centered := false) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	var baseline := origin + Vector2(0, ceilf(font.get_ascent(px)))
	app.draw_multiline_string(font, baseline + Vector2.DOWN, text, align, width, px, -1, SHADOW, WRAP)
	app.draw_multiline_string(font, baseline, text, align, width, px, -1, color, WRAP)


static func _has_picture(app) -> bool:
	if app.mode == "story":
		return app.chapter != null and not app.chapter.image.is_empty()
	return app.intro or not app.scene_art.is_empty()


static func _speaker(app, who: String, portrait: int) -> Node3D:
	var field = app.field
	# Swapping leaders also swaps the two node references.
	if portrait in [0,1] or who in ["主角","莉娅"] or (portrait < 0 and not who.is_empty() and who == app.party.heroes[0].name):
		var lia := portrait == 1 or (portrait < 0 and who == "莉娅")
		if lia and is_instance_valid(field._kneeling) and field._kneeling.is_visible_in_tree():
			return field._kneeling
		return field._hero if lia == field.lia_leads else field._lia
	if who.is_empty(): return null
	var id: String = SPEAKERS.get(who, who)
	var actor: Node3D = field._villagers.get(id)
	if is_instance_valid(actor) and actor.is_visible_in_tree(): return actor
	for node: Node3D in field._cast:
		if is_instance_valid(node) and node.is_visible_in_tree() and (node.name == who or String(node.name).to_lower() == id):
			return node
	return null


static func _anchor(app, who: String, portrait: int, anchor: Node3D = null) -> Vector2:
	if not app.field: return Vector2.ZERO
	var actor := anchor
	if not is_instance_valid(actor):
		if app.mode not in ["talk","story"] or _has_picture(app): return Vector2.ZERO
		actor = _speaker(app, who, portrait)
	if not is_instance_valid(actor) or not actor.is_visible_in_tree(): return Vector2.ZERO
	var body := actor as Sprite3D
	if not body: body = actor.get_node_or_null("Body") as Sprite3D
	if not body:
		for child in actor.get_children():
			if child is Sprite3D and child.visible and child.name != "Shadow":
				body = child
				break
	var head := actor.global_position
	if body:
		if not body.is_visible_in_tree(): return Vector2.ZERO
		head = body.to_global(Vector3.UP * body.get_aabb().end.y)
	var camera: Camera3D = app.field._camera
	if camera.is_position_behind(head): return Vector2.ZERO
	var point := camera.unproject_position(head) - Vector2(0, 4)
	if not UI.SCREEN.has_point(point) and not UI.SCREEN.has_point(camera.unproject_position(actor.global_position)):
		return Vector2.ZERO
	return point.clamp(Vector2(12,12),Vector2(1268,678)).round()


static func _paper(app, r: Rect2, tip: Vector2) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.end.x
	var h := r.end.y
	var edge := PackedVector2Array([Vector2(x+9,y+1), Vector2(w-22,y-2), Vector2(w-4,y+4), Vector2(w+1,y+12)])
	var side := tip != Vector2.ZERO and tip.y <= h
	var side_y := clampf(tip.y, y+26, h-24)
	if side and tip.x > w:
		edge.append_array(PackedVector2Array([Vector2(w,side_y-9),tip,Vector2(w,side_y+9)]))
	edge.append_array(PackedVector2Array([Vector2(w-2,h-11), Vector2(w-13,h)]))
	if tip.y > h:
		var base := clampf(tip.x+18, x+34, w-36)
		edge.append_array(PackedVector2Array([Vector2(base+11,h), tip, Vector2(base-10,h)]))
	edge.append_array(PackedVector2Array([Vector2(x+15,h), Vector2(x+2,h-7)]))
	if side and tip.x < x:
		edge.append_array(PackedVector2Array([Vector2(x,side_y+9),tip,Vector2(x,side_y-9)]))
	edge.append(Vector2(x-2,y+12))
	var colors := PackedColorArray()
	var shadow := PackedVector2Array()
	for p in edge:
		colors.append(Color("fffbedf7").lerp(Color("e8decaf7"), clampf((p.y-y)/r.size.y,0,1)))
		shadow.append(p+Vector2(2,4))
	app.draw_colored_polygon(shadow,Color("0a071554"))
	app.draw_polygon(edge,colors)
	edge.append(edge[0])
	app.draw_polyline(edge, Color("6e593aab"), 1, true)
	UI.fade(app, Rect2(x+13,h-6,r.size.x-44,1), Color("9c765137"), Color("ad844000"))
	# Short dry-brush strokes at the edge of the sheet.
	for i in 6:
		var a := Vector2(w-12-i*3,y+7)
		app.draw_line(a,a+Vector2(6,6),Color("975e3127"),1,true)


# Each column was drawn as a full portrait. Keep clues and unknown speakers anonymous.
const FACES := {
	"主角":preload("res://art/poses/hero_face.png"),
	"莉娅":preload("res://art/poses/lia_face.png"),
	"莱因哈特":preload("res://art/poses/mentor_face.png"),
	"埃德加":preload("res://art/poses/edgar_face.png"),
	"伊莎贝尔":preload("res://art/poses/isabel_face.png"),
	"格雷":preload("res://art/poses/gray_face.png"),
	"老亨利":preload("res://art/poses/henry_face.png"),
	"罗恩":preload("res://art/poses/hunter_face.png"),
	"玛莎":preload("res://art/poses/martha_face.png"),
	"贝莎":preload("res://art/poses/beth_face.png")
}
const FACE_ALIASES := {"村长老亨利":"老亨利","猎人罗恩":"罗恩","铁匠格雷":"格雷","药师玛莎":"玛莎","酒馆贝莎":"贝莎"}

static func expression(who: String, words: String, line := 0) -> int:
	match line:
		228,246,541,545,842: return 1
		229,277,281,291,295,300,654,657,737,748,840: return 2
		261,287,306,403,454,461,463,467,468,489,491,495,496,514,553,554,559,580,646,701,772,774,775,781,827,831,877,878,889,897,914,922,912,920,928: return 3
	for phrase in ["小心","快跑","危险","保护好","别动","不许","放下武器","命令","逮捕","搜查","逃犯","审判","流血","伤口","魔狼","立刻","撑住","扔下","认真","以太裂口"]:
		if phrase in words: return 3
	for phrase in ["？！","！？","怎么会","难道","开玩笑吧","真的假的","你说什么","吓了","有人吗","不会吧","居然","怎么回事","天啊"]:
		if phrase in words: return 1
	for phrase in ["哈哈","呵呵","嘿嘿","说定了","真好","太好了","晕船药","很好！","好多了","笑话","脑袋值得保护","恭喜","不错","大英雄","谢谢你","好呀","跟你学习剑术"]:
		if phrase in words: return 2
	if who=="伊莎贝尔" and ("告诉我" in words or "回答" in words): return 3
	return 0


static func paint(app, who: String, words: String, portrait: int = -1, anchor: Node3D = null) -> void:
	_fonts()
	var role: String = ["主角","莉娅","格雷"][portrait] if portrait in [0,1,2] else who
	role = FACE_ALIASES.get(role,role)
	var face: Texture2D = FACES.get(role)
	var inset := 80. if face else 0.
	var width := clampf(ceilf(_body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE).x)+4,260,724)
	var height := _height(_body,words,width,SIZE)
	var size := Vector2(width+68+inset,maxf(height+40,92 if face else 0))
	var tip := _anchor(app,who,portrait,anchor)
	var side := tip != Vector2.ZERO and tip.y < size.y+72
	if side:
		# At a high camera zoom the actor's head may reach the top margin.
		# Place the sheet beside the speaker, leaving the face clear.
		width = minf(width, maxf(tip.x,1280-tip.x)-174-inset)
		height = _height(_body,words,width,SIZE)
		size = Vector2(width+68+inset,maxf(height+40,92 if face else 0))
	var origin := Vector2((1280-size.x)*.5,643-size.y)
	if side:
		var direction := 1.0 if tip.x < 640 else -1.0
		origin.x = tip.x+76 if direction > 0 else tip.x-76-size.x
		tip += Vector2(direction*38,26)
		origin.y = clampf(tip.y-38,44,654-size.y)
	elif tip != Vector2.ZERO:
		origin = Vector2(clampf(tip.x-size.x*.44,28,1252-size.x),tip.y-size.y-31)
	origin = origin.round()
	_paper(app,Rect2(origin,size),tip)
	if not who.is_empty():
		var name_width := _heading.get_string_size(who,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		var tab := Rect2(origin+Vector2(12,-22),Vector2(name_width+40,32))
		UI.panel(app,tab,Color("232034fc"),Color("decdac"),false)
		UI.star(app,tab.position+Vector2(11,16),3.5,GOLD)
		app.draw_string(_heading,tab.position+Vector2(21,22),who,HORIZONTAL_ALIGNMENT_LEFT,-1,19,PAPER)
	if face:
		var mood := expression(role,words,app.line_id if app.mode=="talk" else 0)
		var pos := origin+Vector2(17,roundf((size.y-64.)*.5)+2.)
		app.draw_texture_rect_region(face,Rect2(pos,Vector2(64,64)),Rect2(mood*80,0,80,80))
		app.draw_line(pos+Vector2(73,2),pos+Vector2(73,62),Color("8a674979"),1.)
	var baseline := origin+Vector2(28+inset,roundf((size.y-height)*.5)+ceilf(_body.get_ascent(SIZE)))
	var alignment := HORIZONTAL_ALIGNMENT_CENTER if who.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	app.draw_multiline_string(_body,baseline,words,alignment,width,SIZE,-1,INK,WRAP)
	var q := origin+size-Vector2(22,17+1.5*sin(app.clock*3.3))
	app.draw_colored_polygon(PackedVector2Array([q-Vector2(6,4),q+Vector2(6,-4),q+Vector2(0,4)]),INK)
	UI.fade(app,Rect2(665,674,615,46),Color("06071900"),Color("080816df"))
	app._txt("R   自动阅读中" if app.auto_read else "R   自动阅读",805,701,14,MINT if app.auto_read else PAPER,130,true)
	app._txt("Esc   跳过本段",953,701,14,PAPER,116,true)
	app._txt("空格 / 点击   继续",1096,701,14,PAPER,138,true)


static func capture_choice(app, prompt: String, labels: Array, selected: int) -> Dictionary:
	return Decision.capture(app, prompt, labels, selected)


static func resolve_choice(app, decision: Dictionary) -> void:
	Decision.resolve(app, decision)


static func _choice_layout(heading: String, labels: Array, scene := "", context := "") -> Dictionary:
	_fonts()
	# Use the dialogue face without the extra leading used on the paper bubbles.
	var face := _body.base_font
	var natural := _heading.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, REPLY_TITLE).x + 68
	if not context.is_empty():
		natural = maxf(368, maxf(natural, face.get_string_size(context, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 40))
	for label in labels:
		natural = maxf(natural, face.get_string_size(str(label), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + REPLY_MARGIN + 4)
	# The hearth has a gap between the two speakers. Martha stands on the right.
	var width := clampf(ceilf(natural), 308, 480 if scene in ["hearth", "apothecary"] else 568)
	var rows: Array[Rect2] = []
	var heights := PackedFloat32Array()
	var total := 0.0
	var situation := Rect2()
	var intent := Rect2()
	var title_height := 0.0
	# Keep the centre of the scene clear. Widen only if fallback fonts or very
	# long replies would take the top of the sheet outside the safe area.
	while true:
		heights.clear()
		rows.clear()
		title_height = _height(_heading, heading, width - 64, REPLY_TITLE) + 18
		total = title_height
		if not context.is_empty():
			situation = Rect2(16, total - 3, width - 32, _height(face, context, width - 32, 16))
			total = situation.end.y + 10
		for label in labels:
			var height := _height(face, str(label), width - REPLY_MARGIN, SIZE)
			heights.append(height)
			var row := Rect2(ROW_INSET, total, width - 2 * ROW_INSET, maxf(38, height + 12))
			rows.append(row)
			total = row.end.y
		if not context.is_empty():
			# Reserve one line for every cursor position so mouse movement cannot move a hit target.
			intent = Rect2(18, total + 9, width - 36, _height(face, "意图", width - 36, 16))
			total = intent.end.y
		total += 33
		if total <= REPLY_END.y - 34 or width >= 1208: break
		width = minf(width + 160, 1208)
	var panel := Rect2(REPLY_END - Vector2(width, total), Vector2(width, total))
	if scene == "hearth": panel.position.x = floorf((1280 - width) * .5)
	elif scene in ["apothecary", "squad"]: panel.position.x = 36
	for i in rows.size():
		rows[i].position += panel.position
	situation.position += panel.position
	intent.position += panel.position
	return {"panel":panel, "rows":rows, "heights":heights, "context":situation,
		"intent":intent, "title_height":title_height}


static func _reply_row(app, row: Rect2, number: int, focus: bool) -> void:
	var cy := floorf(row.get_center().y)
	var mark := Vector2(row.position.x + 21, cy)
	if focus:
		UI.fade(app, row, Color("465779"), Color("30334c"))
		for y in [row.position.y, row.end.y - 1]:
			UI.fade(app, Rect2(row.position.x, y, row.size.x, 1), GOLD, Color("e6c38430"))
		app.draw_rect(Rect2(row.position, Vector2(2, row.size.y)), GOLD)
	else:
		app.draw_line(row.position, Vector2(row.end.x, row.position.y), Color("d9d9f11c"))
	var diamond := PackedVector2Array([mark+Vector2.UP*13, mark+Vector2.RIGHT*13,
		mark+Vector2.DOWN*13, mark+Vector2.LEFT*13, mark+Vector2.UP*13])
	if focus:
		app.draw_colored_polygon(diamond.slice(0, 4), GOLD)
	app.draw_polyline(diamond, GOLD if focus else Color("c6b48f91"), 1, true)
	app.draw_string(app.font, mark+Vector2(-11, 5), str(number), HORIZONTAL_ALIGNMENT_CENTER,
		22, 14, INK if focus else GOLD)


static func choices(app, prompt: String, labels: Array, selected: int) -> void:
	if labels.is_empty(): return
	var heading := prompt if not prompt.is_empty() else "你的回答"
	var scene: String = app.chapter.image if app.mode == "answer" else app.scene_art
	if scene.is_empty() and app.field: scene = app.field.room
	var decision := Decision.describe(app, prompt, labels, selected)
	labels = Decision.visible_labels(decision.key, labels)
	var layout := _choice_layout(heading, labels, scene, decision.context)
	var panel: Rect2 = layout.panel
	UI.panel(app, panel, Color("101328eb"), Color("d2b98ac4"))
	var mid := panel.get_center().x
	var cy := floorf(panel.position.y + layout.title_height * .5)
	for side in [-1, 1]:
		var pin := Vector2(mid + side * (panel.size.x * .5 - 21), cy)
		UI.star(app, pin, 6, GOLD)
	_text(app, _heading, heading, panel.position + Vector2(32, 9), panel.size.x - 64, REPLY_TITLE, GOLD, true)
	if not decision.context.is_empty():
		var situation: Rect2 = layout.context
		_text(app, _body.base_font, decision.context, situation.position, situation.size.x, 16, PAPER, true)
		var intent: Rect2 = layout.intent
		UI.fade(app, Rect2(intent.position - Vector2(5,5), Vector2(intent.size.x+10,1)), Color("ad915960"), Color("ad915912"))
		_text(app, _body.base_font, "意图　·　" + decision.intent, intent.position, intent.size.x, 16, GOLD, true)
	for i in labels.size():
		var row: Rect2 = layout.rows[i]
		app.clicked[i] = row
		var focus := i == selected
		_reply_row(app, row, i + 1, focus)
		var origin := Vector2(row.position.x + TEXT_INSET, floorf(row.get_center().y - layout.heights[i] * .5))
		_text(app, _body.base_font, str(labels[i]), origin, panel.size.x - REPLY_MARGIN,
			SIZE, UI.PAPER if focus else PAPER)
	var hint := "↑ ↓  选择　 Enter  确认　 1–%d 或点击" % labels.size() if labels.size() > 1 else "Enter 或点击确认"
	app._txt(hint, panel.position.x, panel.end.y - 12, 14, SOFT, panel.size.x, true)
