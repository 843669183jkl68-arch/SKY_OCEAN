extends RefCounted
## Shared, screen-space ornament. Every coordinate uses the 1280 x 720 design space.
const GOLD := Color("ead3a2")
const EDGE := Color("aeb5d496")
const PAPER := Color("faf6e8")
const INK := Color("101125ed")
const SCREEN := Rect2(0,0,1280,720)
static var _folio := {}
static var _crest: Texture2D

static func fade(c: CanvasItem, r: Rect2, a: Color, b: Color, vertical := false) -> void:
	var p := r.position
	var q := r.end
	c.draw_polygon(PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)]),
		PackedColorArray([a,a if vertical else b,b,b if vertical else a]))

static func _shape(r: Rect2, cut: float) -> PackedVector2Array:
	var x := r.position.x
	var y := r.position.y
	var z := r.end.x
	var w := r.end.y
	return PackedVector2Array([Vector2(x+cut,y),Vector2(z-cut,y),Vector2(z,y+cut),Vector2(z,w-cut),
		Vector2(z-cut,w),Vector2(x+cut,w),Vector2(x,w-cut),Vector2(x,y+cut)])

static func _rim(c: CanvasItem, points: PackedVector2Array, edge: Color, weight := 1.0) -> void:
	var outline := points.duplicate()
	outline.append(points[0])
	c.draw_polyline(outline,edge,weight,true)

static func star(c: CanvasItem,p: Vector2,r: float,tint:=GOLD) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(i * PI / 4.0) * (r*.28 if i%2 else (r*.78 if i%4==0 else r)))
	c.draw_colored_polygon(pts,tint)

static func panel(c: CanvasItem,r: Rect2,fill:=INK,edge:=EDGE,ornate:=true) -> void:
	var cut := minf(8.0 if ornate else 4.0,r.size.y*.14)
	var points := _shape(r,cut)
	c.draw_colored_polygon(_shape(Rect2(r.position+Vector2(0,3),r.size),cut),Color("07061868"))
	var upper := Color(fill.lerp(Color("555679"),.2),fill.a)
	var lower := Color(fill.lerp(Color("09071c"),.45),fill.a)
	c.draw_polygon(points,PackedColorArray([upper,upper,upper,lower,lower,lower,lower,upper]))
	_rim(c,points,edge,.85)
	if not ornate: return
	var left := r.position+Vector2(cut,0)
	var right := r.end-Vector2(cut,0)
	for p: Vector2 in [left,right]:
		var sign_x := 1.0 if p == left else -1.0
		c.draw_line(p,p+Vector2(46*sign_x,0),GOLD,1,true)
		star(c,p,4,GOLD)


static func rule(c: CanvasItem,x: float,y: float,width: float,color:=EDGE) -> void:
	var left := Vector2(x,y)
	var right := left+Vector2(width,0)
	var mid := left.lerp(right,.5)
	c.draw_line(left,mid-Vector2(9,0),color,1,true)
	c.draw_line(mid+Vector2(9,0),right,color,1,true)
	star(c,mid,5,color)
	for p in [left,right]:
		c.draw_circle(p,1.6,color,true,-1,true)

static func button(c: CanvasItem,r: Rect2,focus: bool) -> void:
	var poly := _shape(r,minf(5.0,r.size.y*.13))
	var a := Color("393972f5") if focus else Color("191a2ae5")
	var b := Color("171731f3") if focus else Color("080917df")
	c.draw_polygon(poly,PackedColorArray([a,a,a,b,b,b,b,a]))
	_rim(c,poly,Color("c3d1ff") if focus else Color("a8a7c062"),1.0 if focus else .8)
	if not focus: return
	var light := r.grow(-4)
	fade(c,light,Color("7788ff55"),Color("564ab500"))
	for y in [r.position.y,r.end.y]:
		var rail := Rect2(r.position.x+7,y-1,r.size.x*.76,2)
		fade(c,rail,Color("d3ecff"),Color("97a0ff00"))
	var p := Vector2(r.position.x-3,r.get_center().y)
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-7),p+Vector2(7,0),
		p+Vector2(-6,7),p+Vector2(-3,0)]),GOLD)


static func folio(id: String, fallback: Texture2D = null) -> Texture2D:
	if not _folio.has(id):
		var path := "res://art/folio/%s.jpg" % id
		_folio[id] = load(path) if ResourceLoader.exists(path) else null
	return _folio[id] if _folio[id] else fallback


# Keep the image edges and source aspect ratio visible in every frame.
static func fit(c: CanvasItem, texture: Texture2D, bounds: Rect2) -> Rect2:
	if not texture: return Rect2()
	var src := texture.get_size()
	var size := (src * minf(bounds.size.x/src.x,bounds.size.y/src.y)).round()
	var frame := Rect2((bounds.get_center()-size*.5).round(),size)
	c.draw_texture_rect(texture,frame,false)
	return frame


static func backdrop(c: CanvasItem) -> void:
	var chart := folio("map")
	if not chart:
		if not _folio.has("chart_fallback"):
			_folio["chart_fallback"] = load("res://art/ui/chart.jpg")
		chart = _folio.chart_fallback
	c.draw_rect(SCREEN,Color("101021"))
	fit(c,chart,SCREEN)
	fade(c,SCREEN,Color("201d38bf"),Color("040416e8"),true)
	fade(c,SCREEN,Color("0907148a"),Color("2c245307"))


static func atlas(c, fallback: Texture2D) -> void:
	fit(c,folio("map",fallback),SCREEN)
	fade(c,Rect2(0,0,1280,158),Color("080817f8"),Color("15153000"),true)
	fade(c,Rect2(0,495,1280,111),Color("14132900"),Color("101025ed"),true)
	fade(c,Rect2(0,606,1280,114),Color("101025ed"),Color("060713ff"),true)


static func heading(c, title: String) -> void:
	var center := Vector2(57,36)
	c.draw_arc(center,10,0,TAU,24,Color("ddd6c1b0"),1,true)
	star(c,center,17.0,GOLD)
	c._txt(title,88,47,30,PAPER,-1,false,true)
	fade(c,Rect2(41,67,1198,1),Color("d9d3c5b0"),Color("c4c5df21"))
	fade(c,Rect2(0,668,1280,52),Color("0606158c"),Color("080819ee"),true)
	fade(c,Rect2(41,668,1198,1),Color("c4c5df21"),Color("d9d3c586"))


static func crest(c: CanvasItem,center: Vector2,size: float) -> void:
	if _crest == null and ResourceLoader.exists("res://art/ui/crest.png"):
		_crest = load("res://art/ui/crest.png")
	if _crest:
		var dims := _crest.get_size() * (size / float(maxi(_crest.get_width(),_crest.get_height())))
		c.draw_texture_rect(_crest,Rect2(center-dims*.5,dims),false)
	else:
		c.draw_arc(center,size*.38,0,TAU,56,GOLD,1.3,true)
		star(c,center,size*.48,GOLD)
