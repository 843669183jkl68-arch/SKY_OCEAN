extends RefCounted
## Shared dialogue and reply layout in the 1280 × 720 design space.

const UI := preload("res://ui/nautical.gd")
const PAPER := Color("f4f4fc")
const GOLD := Color("ead3a2")
const SOFT := Color("c8c7e0")
const MINT := Color("b6c6ff")
const SHADOW := Color("020b14a0")
const WRAP := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
const SIZE := 18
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


# Field actors use a speech tail. Off-stage lines and paintings are text only.
static func paint(app, who: String, words: String, portrait: int = -1, anchor: Node3D = null) -> void:
	_fonts()
	var width := clampf(ceilf(_body.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE).x)+4,260,724)
	var height := _height(_body,words,width,SIZE)
	var size := Vector2(width + 68, height + 40)
	var tip := _anchor(app,who,portrait,anchor)
	var side := tip != Vector2.ZERO and tip.y < size.y+72
	if side:
		# At a high camera zoom the actor's head may reach the top margin.
		# Place the sheet beside the speaker, leaving the face clear.
		width = minf(width, maxf(tip.x,1280-tip.x)-174)
		size = Vector2(width+68,_height(_body,words,width,SIZE)+40)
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
	var baseline := origin+Vector2(28,20+ceilf(_body.get_ascent(SIZE)))
	var alignment := HORIZONTAL_ALIGNMENT_CENTER if who.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	app.draw_multiline_string(_body,baseline,words,alignment,width,SIZE,-1,INK,WRAP)
	var q := origin+size-Vector2(22,17+1.5*sin(app.clock*3.3))
	app.draw_colored_polygon(PackedVector2Array([q-Vector2(6,4),q+Vector2(6,-4),q+Vector2(0,4)]),INK)
	UI.fade(app,Rect2(665,674,615,46),Color("06071900"),Color("080816df"))
	app._txt("R   自动阅读中" if app.auto_read else "R   自动阅读",805,701,14,MINT if app.auto_read else PAPER,130,true)
	app._txt("Esc   跳过本段",953,701,14,PAPER,116,true)
	app._txt("空格 / 点击   继续",1096,701,14,PAPER,138,true)


static func choices(app, prompt: String, labels: Array, selected: int) -> void:
	_fonts()
	var count := mini(6, labels.size())
	if count == 0:
		return
	var heading := prompt if not prompt.is_empty() else "你的回答"
	var width := _heading.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 56
	for i in count:
		width = maxf(width, _body.get_string_size(str(labels[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + 94)
	width = clampf(ceilf(width), 536, 782)
	var head_height := _height(_heading, heading, width - 56, 23)
	var total := head_height + 92.0
	var heights := PackedFloat32Array()
	# Reuse the measured line heights for the visual rows and mouse targets.
	for i in count:
		var height := _height(_body, str(labels[i]), width - 94, SIZE)
		heights.append(height)
		total += maxf(48, height + 14)
	var x := floorf((1280.0 - width) * 0.5)
	var y := minf(648.0 - total, 425.0 - total * 0.5)
	app.draw_rect(UI.SCREEN, Color("100d2250"))
	UI.panel(app, Rect2(x - 21, y, width + 42, total), Color("111023ed"), Color("bcb9cd90"), false)
	_text(app, _heading, heading, Vector2(x + 28, y + 17), width - 56, 23, GOLD, true)
	y += head_height + 36
	UI.rule(app, x + 18, y - 8, width - 36, Color("d4ba827a"))
	for i in count:
		var h := maxf(48, heights[i] + 14)
		var row := Rect2(x, y, width, h)
		app.clicked[i] = row
		var focus := i == selected
		var cy := row.get_center().y
		UI.button(app,row.grow_individual(0,-2,0,-2),focus)
		app._txt(str(i + 1), x + 17, cy + 6, 17, GOLD if focus else SOFT, 34, true)
		app.draw_line(Vector2(x + 54, cy - 8), Vector2(x + 54, cy + 8), Color(GOLD, 0.45))
		_text(app, _body, str(labels[i]), Vector2(x + 72, cy - heights[i] * 0.5),
			width - 94, SIZE, PAPER if focus else Color("d1d3e6"))
		y += h
	app._txt("↑ ↓   选择　　 Enter   确认　　 1–%d 或点击回答" % count, x, y + 34, 14, SOFT, width, true)
