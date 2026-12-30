extends RefCounted
## Shared HUD navigation. Screen coordinates are 1280 × 720; world points are X/Z.
const UI := preload("res://ui/nautical.gd")
const FRAME := Rect2(932,4,336,228)
const INK := Color("0b1022")
const SILVER := Color("e9ebfa")
const GOLD := Color("ffda82")
const CYAN := Color("67edff")
const ROOFS := {"mill":"磨","inn":"酒","shop":"店","home":"家","apothecary":"药","workshop":"铁"}
const ROOM_ROW := {"mill":0,"inn":1,"shop":2,"home":3,"workshop":4,"apothecary":5}
const BRASS := Color("d6a863")
const LIGHT := Color("fff3cb")
static var _atlas := {}


static func path(app) -> PackedVector2Array:
	var field = app.field
	var start: Vector2 = field._position()
	var points := PackedVector2Array()
	if app.chapter:
		points = app.chapter.route()
	elif not field.room.is_empty():
		points = PackedVector2Array([start,field.EXIT])
	elif app.stage < field.NEXT.size():
		var id: String = field.NEXT[app.stage]
		if field.SITES.has(id): points = field.route_to(field.SITES[id])
	if not points.is_empty() and start.distance_to(points[0]) > .01:
		points.insert(0,start)
	return points


# The illustrated map is 336 × 228. Its roads are centred at y=70,133,189
# and x=41,131,214. Keep the eastern compression independent of village scale.
static func _point(p: Vector2, inside := false) -> Vector2:
	if inside: return FRAME.position + Vector2(168,116) + p*Vector2(12,17)
	var x := 26.0+(minf(p.x,30)+24)*3.75+maxf(p.x-30,0)*1.09
	return FRAME.position + Vector2(x,70+p.y*3.13)


static func _sheet(suffix: String) -> Texture2D:
	if not _atlas.has(suffix):
		var file := "res://art/village/minimap"+suffix+".svg"
		if ResourceLoader.exists(file):
			_atlas[suffix] = load(file)
		else:
			# A checkout can run before the editor imports the new SVGs.
			var image := Image.new()
			if image.load_svg_from_string(FileAccess.get_file_as_string(file)) != OK:
				push_error("无法读取小地图绘景 " + file)
				return null
			_atlas[suffix] = ImageTexture.create_from_image(image)
	return _atlas[suffix]


static func _label(app, text: String, p: Vector2, px: int, color: Color, serif := false) -> void:
	var font: Font = app.title_font if serif else app.font
	var size := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	var start := (p-Vector2(size.x*.5,0)).round()
	app.draw_string_outline(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("18242ad9"))
	app.draw_string(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


static func _compass(app) -> void:
	var p := FRAME.position + Vector2(274,148)
	app.draw_circle(p,27,Color("26393883"))
	for radius in [21,25]:
		app.draw_arc(p,radius,0,TAU,64,Color("5b3f29db"),2,true)
		app.draw_arc(p,radius,0,TAU,64,Color("ebca87"),.85,true)
	for i in 32:
		var v := Vector2.from_angle(TAU*i/32.)
		app.draw_line(p+v*21,p+v*(27 if i%8==0 else 24),LIGHT,.9,true)
	for i in 8:
		var d := Vector2.from_angle(TAU*i/8.)
		var axis := d.orthogonal()
		var point := p+d*(20 if i%2==0 else 12)
		app.draw_colored_polygon(PackedVector2Array([p,point,p+axis*4]),LIGHT)
		app.draw_colored_polygon(PackedVector2Array([p,point,p-axis*4]),BRASS)
	app.draw_colored_polygon(PackedVector2Array([p+Vector2(-4,0),p+Vector2(0,-26),p+Vector2(4,0)]),Color("ac4233"))
	app.draw_circle(p,4,INK)
	app.draw_circle(p,2.6,GOLD)
	_label(app,"北",p+Vector2(0,-29),13,LIGHT,true)


static func _streets(app) -> void:
	for id: String in app.field.DOORS:
		var p := _point(app.field.DOORS[id])
		_label(app,ROOFS.get(id,"门"),p+Vector2(0,-23),12,LIGHT)
	if app.chapter and app.chapter.free:
		var sites: Array = ["farmer","henry","hunter","forest"]
		if app.chapter.oath: sites = app.chapter.oath.destinations()
		for id: String in sites:
			if app.chapter.ROOMS.has(id): continue
			var p := _point(app.chapter.STOPS[id])
			app._diamond(p,4,INK)
			app._diamond(p,2.6,LIGHT)
	_compass(app)


static func _room(app) -> void:
	var f = app.field
	# Each atlas row is one room, with three drawings matching its object IDs.
	var furniture := _sheet("_furniture")
	var cell := furniture.get_size()/Vector2(3,6)
	var row: int = ROOM_ROW[f.room]
	for i in 3:
		var id: String = f.room+str(i+1)
		var p := _point(f.OBJECTS[f.room][id],true)
		var src := Rect2(Vector2(i,row)*cell,cell)
		app.draw_texture_rect_region(furniture,Rect2(p-Vector2(24,30),Vector2(48,42)),src)
		UI.star(app,p+Vector2(0,5),3.8,LIGHT)
	for id: String in f.RESIDENTS:
		if f.RESIDENTS[id] != f.room or not f._villagers[id].is_visible_in_tree(): continue
		var p := _point(f.inside_point(id),true)
		app._diamond(p,6,Color("55351d"))
		app._diamond(p,4.5,LIGHT)
	var exit := _point(f.EXIT,true)
	app.draw_polyline(PackedVector2Array([exit+Vector2(-6,0),exit+Vector2(0,7),exit+Vector2(6,0)]),INK,4,true)
	app.draw_polyline(PackedVector2Array([exit+Vector2(-6,0),exit+Vector2(0,7),exit+Vector2(6,0)]),LIGHT,2,true)
	_label(app,"出口",exit+Vector2(40,2),13,LIGHT)


static func _trim(app, hint: String) -> void:
	var middle := FRAME.get_center().x
	# Pair of translucent ribbons. Only the text bed is shaded, not the map.
	for y in [23,215]:
		var ink := Color("20262cbb")
		var clear := Color("22253100")
		UI.fade(app,Rect2(middle-147,y-12,81,24),clear,ink)
		UI.fade(app,Rect2(middle+66,y-12,81,24),ink,clear)
		app.draw_rect(Rect2(middle-66,y-12,132,24),ink)
		for sign_x in [-1,1]:
			var p := Vector2(middle+sign_x*111,y)
			app.draw_line(p,p+Vector2(24*sign_x,0),BRASS,1,true)
			UI.star(app,p,4,LIGHT)
	_label(app,app.field.location_name(),Vector2(middle,29),17,LIGHT,true)
	_label(app,"M",Vector2(middle+133,34),14,LIGHT,true)
	_label(app,hint,Vector2(middle,220),15,LIGHT)
	for i in 4:
		var x := 1. if i in [0,3] else -1.
		var y := 1. if i<2 else -1.
		var p := FRAME.get_center()-Vector2(155*x,102*y)
		var curve := PackedVector2Array()
		for j in 17:
			var angle := j*PI/32.
			curve.append(p+Vector2(x*(32-32*cos(angle)),y*(26-26*sin(angle))))
		app.draw_polyline(curve,Color("513627da"),2.4,true)
		app.draw_polyline(curve,Color("f9d891"),1.15,true)
		app.draw_line(curve[0],curve[0]+Vector2(0,38*y),BRASS,.85,true)
		UI.star(app,curve[8],4,LIGHT)


static func direction(points: PackedVector2Array, inside: bool) -> String:
	if points.is_empty(): return "J  手记　·　M  地图"
	if points[0].distance_to(points[-1]) <= 2.2:
		return "出口附近　·　F 离开" if inside and points[-1].distance_to(Vector2(0,3.55)) < .1 else "目标附近　·　F 互动"
	return "金线　追踪路线"


# Anchor the spacing at the far end, so the lights stay on the ground as the
# player walks. Hide the two ends of the trail to leave interaction space.
static func _lights(app, points: PackedVector2Array) -> void:
	if points.size() < 2: return
	var camera: Camera3D = app.field._camera
	var distance := 0.0
	var spacing := 1.75
	for i in range(points.size()-1,0,-1):
		var a := points[i]
		var b := points[i-1]
		var length := a.distance_to(b)
		if length < .01: continue
		if a.distance_to(points[0]) < length+16:
			var step := spacing-fposmod(distance,spacing)
			while step < length:
				var point := a.lerp(b,step/length)
				step += spacing
				if point.distance_to(points[-1]) < 2.2 or point.distance_to(points[0]) < 1.5: continue
				var pos := camera.unproject_position(Vector3(point.x,.06,point.y))
				if not Rect2(26,146,1228,395).has_point(pos) or FRAME.has_point(pos): continue
				var glow: float = .5+.5*sin(app.clock*3.+(distance+step)*.64)
				app.draw_circle(pos,8,Color("f8bc422a"))
				app.draw_circle(pos,4,Color("5f430f90"))
				UI.star(app,pos,4.2+1.4*glow,Color("ffe5a3"))
				app.draw_circle(pos,1.7,Color.WHITE)
		distance += length


static func paint(app) -> void:
	var f = app.field
	var inside: bool = not f.room.is_empty()
	var points := path(app)
	_lights(app,points)
	var artwork := _sheet("_room" if inside else "")
	app.draw_texture_rect(artwork,FRAME,false,Color(1,1,1,.90))
	if inside: _room(app)
	else: _streets(app)
	var line := PackedVector2Array()
	for p in points:
		var pin := _point(p,inside)
		if line.is_empty() or line[-1].distance_to(pin) > .01: line.append(pin)
	if line.size() > 1:
		app.draw_polyline(line,Color("56321bc9"),5.4,true)
		app.draw_polyline(line,Color("eda62d"),3.7,true)
		app.draw_polyline(line,Color("fff0a2"),1.5,true)
		for i in range(1,line.size()-1):
			app.draw_circle(line[i],2.1,LIGHT)
	if not line.is_empty():
		var end := line[-1]
		app._diamond(end,8,Color("592e13"))
		app._diamond(end,6.5,GOLD)
		app._diamond(end,3,Color("c4671f"))
		app.draw_arc(end,9,0,TAU,32,Color("fff9d6"),1.3,true)
	var player := _point(f._position(),inside)
	app.draw_arc(player,8.8+1.4*sin(app.clock*3),0,TAU,36,Color("134863d5"),1.8,true)
	app.draw_circle(player,7,Color("10314a"))
	app.draw_circle(player,5.5,CYAN)
	app.draw_circle(player,2.8,Color.WHITE)
	var hint := direction(points,inside)
	if app.chapter and app.chapter.free and not inside and not points.is_empty():
		var name: String = app.chapter.label(app.chapter.tracked)
		if not name.is_empty():
			var door: String = app.chapter.ROOMS.get(app.chapter.tracked,"")
			if door != "" and f.nearby() == door: hint = name + "　·　F 进入"
			elif app.chapter.nearby() == app.chapter.tracked: hint = name + "　·　F 互动"
			else: hint = name + "　·　追踪中"
	_trim(app,hint)
