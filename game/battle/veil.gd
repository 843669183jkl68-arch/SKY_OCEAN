extends RefCounted
## Screen-space battle ornaments, shared by the command and escort views.
const UI := preload("res://ui/nautical.gd")
const INK := Color("0c1024db")
const SILVER := Color("f3f4ff")
const GOLD := Color("f3dfaf")
const LILAC := Color("c4caff")
const LINE := Color("d8ddff73")
const DIM := Color("0c102400")
const HP := Color("98e4cb")
const MP := Color("95bdff")


static func wash(c: CanvasItem, r: Rect2, color := INK, fringe := 0.24) -> void:
	var w := r.size.x * fringe
	var clear := Color(color,0)
	UI.fade(c,Rect2(r.position,Vector2(w,r.size.y)),clear,color)
	c.draw_rect(Rect2(r.position.x+w,r.position.y,r.size.x-2*w,r.size.y),color)
	UI.fade(c,Rect2(r.end.x-w,r.position.y,w,r.size.y),color,clear)


static func hairline(c: CanvasItem, x: float, y: float, width: float, color := LINE) -> void:
	wash(c,Rect2(x,y,width,1),color,0.34)


static func focus(c: CanvasItem, r: Rect2, active: bool, time: float) -> void:
	if not active:
		wash(c,r,Color("10142b89"),0.13)
		hairline(c,r.position.x,r.end.y,r.size.x,Color("c1c8f14a"))
		return
	var a := r.position
	var m := r.get_center()
	var w := r.size.x
	wash(c,r.grow(4),Color("8893ff3a"),0.22)
	wash(c,r,Color("434981ec"),0.08)
	wash(c,Rect2(a.x,m.y-1,w,r.size.y/2),Color("13193791"),0.17)
	hairline(c,a.x-7,a.y,w+14,SILVER)
	hairline(c,a.x-7,r.end.y,w+14,LILAC)
	var p := Vector2(a.x+3*sin(time*3.8),m.y)
	UI.star(c,p,10,SILVER)
	UI.star(c,p,5,GOLD)
	c.draw_line(a+Vector2(4,4),Vector2(a.x+4,r.end.y-4),LINE,1,true)


static func gauge(c: CanvasItem, r: Rect2, value: int, total: int, tint: Color) -> void:
	c.draw_rect(r.grow(1),Color("050819ce"))
	c.draw_rect(r,Color("34364e"))
	r.size.x *= clampf(float(value)/maxi(1,total),0,1)
	if r.size.x < 0.1:
		return
	UI.fade(c,r,tint.darkened(0.33),tint)
	c.draw_line(r.position,Vector2(r.end.x,r.position.y),Color(tint.lightened(0.38),0.85),1.0)
	c.draw_line(r.end-Vector2(0,r.size.y),r.end,SILVER,1.3)


static func sky(c: CanvasItem) -> void:
	UI.fade(c,Rect2(0,0,1280,183),Color("050919b5"),DIM,true)
	UI.fade(c,Rect2(0,435,1280,285),DIM,Color("060820e8"),true)


static func victory(c: CanvasItem, font: Font, title: String, y: float, time: float) -> void:
	var alpha := smoothstep(0,0.12,time)
	wash(c,Rect2(274,y-46,732,83),Color(INK,0.74*alpha),0.32)
	for dir: int in [-1,1]:
		var x := 640.0+dir*(124+19*smoothstep(0,0.55,time))
		UI.star(c,Vector2(x,y-3),7,Color(GOLD,alpha))
		hairline(c,x+(10 if dir > 0 else -131),y-3,121,Color(GOLD,alpha))
	c.draw_string_outline(font,Vector2(420,y+8),title,HORIZONTAL_ALIGNMENT_CENTER,440,32,4,Color(INK,alpha))
	c.draw_string(font,Vector2(420,y+8),title,HORIZONTAL_ALIGNMENT_CENTER,440,32,Color(SILVER,alpha))
