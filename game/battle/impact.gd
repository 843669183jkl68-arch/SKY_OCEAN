extends RefCounted
## Read-only combat choreography. All times are seconds relative to the existing hit.
const Rules := preload("res://battle/encounter.gd")
const Poses := preload("res://actors/poses.gd")
const SUN := Color("ffbf57")
const ICE := Color("68eaff")
const JADE := Color("68ffbe")
const FIRE := Color("ff692f")
const CLAW := Color("ff4954")
const PEARL := Color("fff9e6")
const IRIS := Color("b89aff")
var halo := GradientTexture2D.new()


func _init() -> void:
	halo.width = 192
	halo.height = 192
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(1,0.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0,0.13,0.31,0.62,1])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color("ffffffdd"),Color("ffffff82"),Color("ffffff22"),Color("ffffff00")])


func glow(b: CanvasItem, p: Vector2, radii: Vector2, light: Color, alpha: float) -> void:
	if alpha > 0.01:
		b.draw_texture_rect(halo,Rect2(p-radii,radii*2),false,Color(light,alpha))


# A curved, tapered edge with a translucent skirt and a thin hot core.
func cut(b: CanvasItem, start: Vector2, bend: Vector2, end: Vector2, width: float, light: Color, alpha: float, progress := 1.0) -> void:
	if alpha < 0.01 or progress < 0.02:
		return
	var last := Vector2.ZERO
	var prev := Vector2.ZERO
	var edge := PackedVector2Array()
	var inner := PackedVector2Array()
	var outer := Color(light,0)
	var bright := Color(light,alpha*0.91)
	var uv := PackedVector2Array()
	var skirt := PackedColorArray([bright,bright,outer,outer])
	var core := PackedColorArray([Color(PEARL,alpha)])
	for n in 25:
		var u := n/24.0
		var f := u*progress
		var a := start.lerp(bend,f)
		var z := bend.lerp(end,f)
		var p := a.lerp(z,f)
		var w := (z-a).normalized().orthogonal()*width*pow(maxf(0.0,sin(PI*u)),0.8)*sqrt(progress)
		# Explicit quads can narrow to a single point at the tips.
		if n > 0:
			b.draw_primitive(PackedVector2Array([last,p,p+w*1.62,last+prev*1.62]),skirt,uv)
			b.draw_primitive(PackedVector2Array([last,p,p-w*0.62,last-prev*0.62]),skirt,uv)
			b.draw_primitive(PackedVector2Array([last,p,p+w*0.23,last+prev*0.23]),core,uv)
		edge.append(p)
		inner.append(p+w*0.79)
		last = p
		prev = w
	b.draw_polyline(edge,Color(Color.WHITE,alpha),1.35,true)
	b.draw_polyline(inner,Color(light,alpha*0.63),1.15,true)


func _star(b: CanvasItem, p: Vector2, angle: float, length: float, hue: Color, alpha: float) -> void:
	if length < 0.5:
		return
	var axis := Vector2.from_angle(angle)*length
	var side := axis.orthogonal()*0.066
	b.draw_primitive(PackedVector2Array([p-axis,p+side,p+axis,p-side]),PackedColorArray([Color(hue,alpha)]),PackedVector2Array())
	b.draw_line(p-axis,p+axis,Color(Color.WHITE,alpha),1.0,true)


func _shards(b: CanvasItem, p: Vector2, t: float, hue: Color, scale: float) -> void:
	var fade := 1.0-smoothstep(0.14,0.49,t)
	for i in 15:
		var angle := i*2.4
		var ray := Vector2.from_angle(angle)
		var s := (3+i*7%12)*fade*scale
		if s < 1.0:
			continue
		var center := p+ray*(25+(112+i*93%263)*t)*scale+Vector2(0,316*t*t-102*t)
		var v := ray.rotated(t*(4+(i%3)*5))*s
		var n := v.orthogonal()*0.39
		var rim := Color(hue,fade*0.83)
		b.draw_primitive(PackedVector2Array([center-v,center+n,center+v]),PackedColorArray([rim,Color(IRIS,fade),rim]),PackedVector2Array())
		b.draw_primitive(PackedVector2Array([center-v,center-n*0.6,center+v]),PackedColorArray([Color(PEARL,fade)]),PackedVector2Array())
		b.draw_line(center-v,center+n,Color(Color.WHITE,fade),1.25,true)


func burst(b: CanvasItem, p: Vector2, t: float, hue: Color, scale := 1.0, fracture := false) -> void:
	if t < 0.0 or t >= 0.48:
		return
	var flash := 1.0-smoothstep(0.015,0.165,t)
	var fade := 1.0-smoothstep(0.065,0.455,t)
	glow(b,p,Vector2.ONE*141*scale,hue,flash*0.96)
	glow(b,p,Vector2(215,23)*scale,PEARL,flash)
	glow(b,p,Vector2.ONE*58*scale,Color.WHITE,flash)
	for k in 4:
		_star(b,p,k*PI/4-0.17,(122 if k%2 == 0 else 57)*scale*flash,PEARL,flash)
	if fracture:
		_shards(b,p,t,ICE,scale)
		for j in 6:
			var a := j*PI/3+t
			var radius := (40+105*(1.0-exp(-8*t)))*scale
			b.draw_arc(p,radius,a,a+0.68,15,Color(ICE,fade*0.55),1+1.5*fade,true)
	if fade < 0.01:
		return
	for i in 24:
		var axis := Vector2.from_angle(i*2.4+0.27)
		var dist := (44+i*73%137)*(1.0-exp(-8.2*t))*scale
		var q := p+axis*dist+Vector2(0,340*t*t-80*t)
		var tail := axis*minf(dist,(11+i%6*6)*scale*fade)
		var color := hue if i%3 else PEARL
		b.draw_line(q-tail,q,Color(hue,0.28*fade),5.5*scale,true)
		b.draw_line(q-tail,q,Color(color,fade),1.25+i%3*0.65,true)
		if i%4 == 0:
			glow(b,q,Vector2.ONE*18,hue,fade)
			_star(b,q,0.3+t*3,7*fade,PEARL,fade)


func _aim(b, i: int) -> Vector2:
	var p: Vector2 = b._bounds(i).get_center()
	if b.ambush and i == 3:
		p += Vector2(-60,6)
	elif b.ambush and i == 2:
		p.x -= 21
	elif i >= 2 and b.rules.is_wolf():
		p += Vector2(-101,14)
	return p


func motion(b, elapsed: float, grounded := false) -> Vector2:
	if b._friendly():
		return Vector2.ZERO
	var i: int = b.actor
	var t: float = elapsed-b.IMPACT
	var drive := smoothstep(-0.265,-0.005,t)
	var release := smoothstep(0.10,0.485,t)
	var weight := drive-release
	var arc := sin(weight*PI)
	var p: Vector2 = b._foot(i)
	var goal := _aim(b,b.recipients[0])
	var height := 25.0
	if i == 1:
		goal = p+Vector2(42,0)
		height = 4
	elif i == 0:
		var hit := Poses.swing(b.rules.action_id(i,b.cmd),0,b.armed)
		goal -= Poses.tip("hero",hit,Vector2.ZERO,Poses.HEIGHT)
	elif b.ambush:
		var rush: bool = i == 3 and b.rules.oath.rush()
		if b.rules.oath.barrier:
			goal = Vector2(548,355)
		goal += Vector2(108,76) if i == 3 else Vector2(68,51)
		height = 10 if rush else 21
	elif b.rules.is_wolf():
		goal += Vector2(131,80)
		height = 79 if b.rules.charging() and b.cmd == Rules.ATTACK else 27
	else:
		goal += Vector2(43,47)
		height = 104
	var pull := sin(PI*smoothstep(-0.32,-0.155,t))*(1 if i >= 2 else -1)
	if grounded:
		return (goal-p)*weight+Vector2(pull*14,0)
	return (goal-p)*weight+Vector2(pull*14,-height*arc+absf(pull)*4)


func _edge_light(b, t: float, id: String, hue: Color) -> void:
	var alpha := smoothstep(-0.23,-0.12,t)*(1.0-smoothstep(0.15,0.30,t))
	if alpha < 0.01:
		return
	var foot: Vector2 = b._foot(0) + motion(b,b.elapsed).round()
	var tip := Poses.tip("hero",Poses.swing(id,t),foot,Poses.HEIGHT)
	glow(b,tip,Vector2.ONE*41,hue,alpha)
	_star(b,tip,PI/4+t*6,14*alpha,PEARL,alpha)
	if id == "pierce":
		# The thrust has its own forward streaks. Joining to the low windup
		# would draw a diagonal across the moving swordsman's eyes.
		return
	# Each luminous arc joins the actual tip locations of two whole cels.
	var points := [-0.14,-0.048,0.077,0.195]
	for n in 3:
		var start: float = points[n]
		var end: float = points[n+1]
		var fade := 1.0-smoothstep(end,end+0.16,t)
		if t < end or fade < 0.01:
			continue
		var a := Poses.tip("hero",Poses.swing(id,start),b._foot(0)+motion(b,b.IMPACT+start),Poses.HEIGHT)
		var z := Poses.tip("hero",Poses.swing(id,end),b._foot(0)+motion(b,b.IMPACT+end),Poses.HEIGHT)
		var bend := a.lerp(z,0.5)+(Vector2(42,-46) if n == 0 else Vector2(17,0))
		if a.distance_to(z) > 2:
			cut(b,a,bend,z,8,hue,alpha*fade*0.8)


func _melee(b, t: float, id: String, hue: Color) -> void:
	var p := _aim(b,b.recipients[0])
	var rising := id == "shatter"
	var fade := 1.0-smoothstep(0.045,0.26,t)
	if b.armed:
		_edge_light(b,t,id,hue)
	if id == "pierce":
		for n in 3:
			var start := p+Vector2(-49,22*(n-1))
			cut(b,start,p,p+Vector2(123,4*(1-n)),9 if n == 1 else 4,ICE,fade,smoothstep(-0.10,0.012,t))
	elif id == "heavy":
		cut(b,p+Vector2(-95,-171),p+Vector2(40,-42),p+Vector2(58,92),31,SUN,fade,smoothstep(-0.11,0.065,t))
		if t >= 0:
			b.draw_arc(p+Vector2(0,36),25+t*317,PI,TAU,45,Color(SUN,fade),4,true)
	elif id == "sweep":
		var finish := _aim(b,b.recipients.back())+Vector2(93,-44)
		var mid := p.lerp(finish,0.5)
		for i in 3:
			cut(b,p+Vector2(-29,-31+14*i),mid+Vector2(20,113-56*i),finish+Vector2(-25*i,-28*i),
				24 if i == 0 else 5,hue,fade*(1-i*0.19),smoothstep(-0.07,0.046,t))
	elif rising:
		cut(b,p+Vector2(-101,131),p+Vector2(38,10),p+Vector2(81,-173),28,ICE,fade,smoothstep(-0.092,0.055,t))
		cut(b,p+Vector2(-46,142),p+Vector2(43,17),p+Vector2(58,-128),6,IRIS,fade,smoothstep(-0.066,0.087,t))
		cut(b,p+Vector2(-114,-95),p+Vector2(42,-10),p+Vector2(106,97),11,PEARL,fade,smoothstep(-0.03,0.094,t))
	elif b.armed:
		cut(b,p+Vector2(-81,-127),p+Vector2(49,-15),p+Vector2(44,98),15,SUN,fade,smoothstep(-0.08,0.083,t))
	else:
		for i in 3:
			var start := p+Vector2(-32,17*i-22)
			cut(b,start,start+Vector2(44,-10),p+Vector2(55,0),5,hue,fade,smoothstep(-0.10,0,t))


func _cast(b, p: Vector2, t: float, fire: bool) -> void:
	var source := Poses.tip("lia",Poses.alchemy("attack",t),b._foot(1)+motion(b,b.elapsed),Poses.HEIGHT)
	var light := FIRE if fire else IRIS
	var wind := smoothstep(-0.32,-0.185,t)*(1.0-smoothstep(-0.09,0.06,t))
	glow(b,source,Vector2.ONE*60,light,wind)
	for j in 3:
		var a := j*TAU/3+t*7
		b.draw_arc(source,17+wind*21,a,a+1.56,18,Color(PEARL,wind),1.8,true)
	if t < 0.12:
		var last := source
		var prev_width := Vector2.ZERO
		var last_wisp := source
		for n in 18:
			var f := n/17.0
			var u := smoothstep(-0.24,0.0,t-0.141*(1-f))
			var pos := source.lerp(p,u)-Vector2(0,(87 if fire else 41)*sin(PI*u))
			var alpha := f*(1.0-smoothstep(0.0,0.12,t))*smoothstep(-0.31,-0.19,t)
			glow(b,pos,Vector2.ONE*(10+f*(53 if fire else 27)),light,alpha)
			var bead := pos+Vector2(0,sin(24*f+42*t)*(1-f)*23)
			if fire:
				var tangent: Vector2 = p-source-Vector2(0,87*PI*cos(PI*u))
				var axis := tangent.normalized().orthogonal()
				var w := axis*9*f
				var uv := PackedVector2Array()
				b.draw_primitive(PackedVector2Array([last-prev_width,pos-w,pos+w,last+prev_width]),PackedColorArray([Color(SUN,alpha)]),uv)
				b.draw_primitive(PackedVector2Array([last-prev_width*0.3,pos-w*0.3,pos+w*0.3,last+prev_width*0.3]),PackedColorArray([Color(PEARL,alpha)]),uv)
				prev_width = w
				var wisp := pos+axis*sin(5*f+23*t)*24*(1-f)
				b.draw_line(last_wisp,wisp,Color(PEARL,alpha),1.4,true)
				last_wisp = wisp
				var cinder := bead+axis*(10+n%5*5)*(1 if n%2 else -1)
				_star(b,cinder,t*4,2+n%6,SUN,alpha)
				last = pos
			else:
				b.draw_circle(bead,1+f*f*5,Color(ICE,alpha),true,-1,true)
			if n == 17:
				glow(b,pos,Vector2.ONE*22,PEARL,alpha)
				_star(b,pos,t*9,23*alpha,PEARL,alpha)
	if fire and t >= 0:
		var fade := 1.0-smoothstep(0.05,0.44,t)
		for j in 9:
			var x := (j-4)*12.0
			var q := p+Vector2(x,31-t*174)
			var h := (89+j*41%62-absf(x))*fade
			var v := sin(t*16+j*1.4)*26
			glow(b,q-Vector2(0,h/2),Vector2(43,107),FIRE,fade*0.81)
			cut(b,q,q+Vector2(v,h*-0.62),q+Vector2(-v*0.49,-h),13,SUN if j%2 else FIRE,fade)


func _ward(b, p: Vector2, hue: Color, alpha: float) -> void:
	if alpha < 0.01:
		return
	var points := PackedVector2Array()
	for n in 6:
		var v := Vector2.from_angle(n*PI/3-PI/2)*Vector2(29,63)
		points.append(p+v)
	b.draw_colored_polygon(points,Color(hue,alpha*0.21))
	points.append(points[0])
	b.draw_polyline(points,Color(hue,alpha),3,true)
	_star(b,p,PI/2,38,hue,alpha)
	_star(b,p,0,17,PEARL,alpha)
	glow(b,p,Vector2(50,124),hue,alpha*0.66)


func _support(b, p: Vector2, id: String, t: float) -> void:
	var alpha := smoothstep(-0.32,-0.06,t)*(1-smoothstep(0.17,0.48,t))
	if id in ["guard","cover","parry","log","slope"]:
		_ward(b,p+Vector2(44+17*alpha,0),ICE if id == "guard" else SUN,alpha)
		return
	var light := JADE if id == "rain" else (SUN if id == "potion" else ICE)
	glow(b,p,Vector2(99,137),light,alpha*0.55)
	for i in 22:
		var u := fposmod(1.31*t+i*0.381,1.0)
		var q := p+Vector2(i*41%134-67,0)
		if id == "rain":
			q += Vector2(29-58*u,239*u-167)
			b.draw_line(q,q+Vector2(5,-22),Color(ICE,alpha*sin(PI*u)),1.6,true)
		else:
			q.y += 68-166*u
		var size := 8*alpha*sin(PI*u)
		_star(b,q,0,size,PEARL,alpha)
		_star(b,q,PI/2,size*1.5,light,alpha)
	for j in 2:
		var ring := PackedVector2Array()
		for k in 49:
			ring.append(p+Vector2(0,66-(t+0.32)*j*135)+Vector2.from_angle(k*TAU/48)*Vector2(75,14)*alpha)
		b.draw_polyline(ring,Color(light,alpha),2,true)


func _enemy(b, p: Vector2, t: float, target: int) -> void:
	if b.ambush:
		b.ambush.attack(b,p,t,target)
		return
	var dodge: bool = b.landed and b.rules.dodged
	var block: bool = b.rules.guards[target] or b.rules.covering
	var wolf: bool = b.rules.is_wolf()
	var light := CLAW if wolf else JADE
	var center: Vector2 = b._bounds(b.actor).get_center()+motion(b,b.elapsed)
	var fade := 1.0-smoothstep(0.048,0.24,t)
	var speed := smoothstep(-0.28,-0.14,t)*(1-smoothstep(-0.045,0.033,t))
	for i in 11:
		var q := center+Vector2(i*59%110-32,i*47%103-48)
		var v := Vector2(55+i*37%164,-23 if wolf else -61)
		b.draw_line(q,q+v,Color(light,speed*0.41),1+i%3,true)
	if block and not dodge:
		p.x += 42
		_ward(b,p,ICE,smoothstep(-0.16,0.0,t)*fade)
	if wolf:
		var heavy: bool = b.rules.charging() or b.rules.heavy_bite()
		var sign_y := -1 if b.cmd == Rules.SKILL else 1
		for i in 3:
			var q := p+Vector2(19,-8)*(i-1)
			cut(b,q+Vector2(104,-108*sign_y),q+Vector2(-39,-11*sign_y),q+Vector2(-68,89*sign_y),
				15 if heavy else 9,CLAW,fade,smoothstep(-0.082,0.083,t-i*0.012))
	else:
		glow(b,center,Vector2.ONE*80,JADE,speed*0.51)
		for i in 12:
			var u := clampf((t+0.03)/0.41,0,1)
			var q := p+Vector2.from_angle(i*2.4)*u*99+Vector2(0,83*u*u-61*u)
			b.draw_circle(q,(3+i%6)*sin(u*PI),Color(JADE,0.78),true,-1,true)
	if not dodge:
		burst(b,p,t,ICE if block else light,0.79 if block or not wolf else 1.08)


func paint(b) -> void:
	var t: float = b.elapsed-b.IMPACT
	var actor: int = b.actor
	var id: String = b.rules.action_id(actor,b.cmd) if actor < 2 else "enemy"
	var hue: Color = {"sweep":JADE,"shatter":ICE,"ember":FIRE}.get(id,IRIS if actor == 1 else SUN)
	if b.boosting:
		var charge := smoothstep(-0.32,-0.20,t)*(1-smoothstep(-0.03,0.12,t))
		var origin: Vector2 = b._bounds(actor).get_center()+motion(b,b.elapsed)
		glow(b,origin,Vector2.ONE*136,IRIS,charge*0.48)
		for k in 3:
			var a := k*TAU/3+t*4.7
			var radius := 62+135*absf(t)
			var head := origin+Vector2.from_angle(a)*radius
			var tail := origin+Vector2.from_angle(a-1.56)*radius
			var bend := origin+Vector2.from_angle(a-0.78)*radius*1.4
			cut(b,tail,bend,head,5.2,IRIS,charge*0.85)
			glow(b,head,Vector2.ONE*25,SUN,charge)
			_star(b,head,a,12,PEARL,charge)
			_star(b,head,a+PI/2,7,PEARL,charge)
	if actor == 0 and not b._friendly():
		_melee(b,t,id,hue)
	for i in b.recipients:
		var p := _aim(b,i)
		if actor >= 2:
			_enemy(b,p,t,i)
		elif b.rules.friendly(i):
			_support(b,p,id,t)
		else:
			if actor == 1:
				_cast(b,p,t,id == "ember")
			var broken: bool = b.landed and b.rules.openings.has(i)
			var combo: bool = b.landed and i in b.follow_ups
			if combo:
				cut(b,p+Vector2(-92,82),p+Vector2(-16,-21),p+Vector2(126,-61),13,ICE,1-smoothstep(0.08,0.31,t),smoothstep(0,0.12,t))
			if id == "pierce":
				hue = ICE
			burst(b,p,t,hue,1.19 if b.boosting or combo or id == "heavy" else 0.83,broken or id in ["shatter","heavy"])
	if b.landed:
		for i in b.recipients:
			var label: String = b.captions[i]
			var color: Color = b.PINK if actor >= 2 else b.GOLD
			if b._friendly() or b.rules.dodged:
				color = ICE if not label.contains("+") else JADE
			elif b.rules.openings.has(i) or i in b.follow_ups:
				color = ICE
			var pos := _aim(b,i)-Vector2(122,65+42*smoothstep(0,0.29,t))
			var size := roundi(30+8*sin(PI*smoothstep(0,0.185,t)))
			var alpha := 1.0-smoothstep(0.385,0.5,t)
			b.draw_string_outline(b.font,pos,label,HORIZONTAL_ALIGNMENT_CENTER,244,size,8,Color(b.INK,alpha))
			b.draw_string(b.font,pos,label,HORIZONTAL_ALIGNMENT_CENTER,244,size,Color(color,alpha))
