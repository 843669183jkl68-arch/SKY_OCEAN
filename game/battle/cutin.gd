extends RefCounted
## Two screen-space watercolour plates behind the battlers. No timers or input.
const Rules := preload("res://battle/encounter.gd")
const WASH := preload("res://battle/watercolor.gdshader")
const GOLD := Color("ffda8a")
const PEARL := Color("fff9da")
const SAPPHIRE := Color("4f87df")
const MINT := Color("47c7aa")
const EMBER := Color("ee7344")
const SIZE := Vector2(624,396)
const PAIR := Vector2(755,286)
const HEAL_SCALE := 0.72
# Each square painting has its own eye midpoint and framing at 1280 x 720.
const HERO := {"art":preload("res://art/resolve/hero.jpg"), "eyes":Vector2(0.478,0.422), "zoom":448.0}
const SHOUT := {"art":preload("res://art/resolve/hero_shout.jpg"), "eyes":Vector2(0.504,0.425), "zoom":428.0}
const LIA := {"art":preload("res://art/resolve/lia.jpg"), "eyes":Vector2(0.586,0.400), "zoom":502.0}
const FOCUS := {"art":preload("res://art/resolve/lia_focus.jpg"), "eyes":Vector2(0.598,0.400), "zoom":502.0}
var plates: Array[Sprite2D] = []
var alpha := 0.0
var progress := 0.0
var time := 0.0
var paired := false
var right := false
var hue := SAPPHIRE


func _init(b) -> void:
	for i in 2:
		var plate := Sprite2D.new()
		plate.centered = false
		plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		plate.show_behind_parent = true
		var ink := ShaderMaterial.new()
		ink.shader = WASH
		ink.set_shader_parameter("direction",-1.0 if i == 0 else 1.0)
		plate.material = ink
		plate.hide()
		b.add_child(plate)
		plates.append(plate)


func sync(b) -> void:
	alpha = 0.0
	paired = b.sequence != null and b.sequence.striking
	var shout := paired
	if paired:
		right = false
		time = b.sequence.elapsed
		progress = smoothstep(0,0.16,time)
		alpha = smoothstep(0,0.083,time)*(1.0-smoothstep(0.36,0.566,time))
	elif not b.sequence and b.state == b.Phase.MOTION and b.actor < 2:
		var id: String = b.rules.action_id(b.actor,b.cmd)
		if b.boosting or id in ["shatter","rain","heavy","pierce"] or (id == "ember" and (b.rules.weak(b.actor,b.cmd) or not b.follow_ups.is_empty())):
			shout = id in ["shatter","heavy"]
			time = b.elapsed
			progress = smoothstep(0,0.145,time)
			alpha = smoothstep(0,0.081,time)*(1.0-smoothstep(0.297,0.56,time))
			right = b._friendly()
			hue = EMBER if id == "ember" else (MINT if id in ["rain","sweep","aid"] else SAPPHIRE)
	for i in 2:
		var plate := plates[i]
		plate.visible = alpha > 0.005 and (paired or i == b.actor)
		if not plate.visible:
			continue
		var is_right := i == 1 if paired else right
		var painting := SHOUT if shout else HERO
		if i == 1:
			painting = FOCUS if right else LIA
		var ink: ShaderMaterial = plate.material
		if plate.texture != painting.art:
			plate.texture = painting.art
			ink.set_shader_parameter("eyes",painting.eyes)
		var extent := PAIR if paired else SIZE
		var base := 66.0 if paired else (133.0 if right else 102.0)
		plate.position = Vector2(1280 if is_right else 0,base)
		plate.scale = extent/plate.texture.get_size()*Vector2(-1 if is_right else 1,1)
		# Scale the whole healing panel so the spellcaster's chin stays inside the ink.
		if right:
			plate.scale *= HEAL_SCALE
		# Keep Lia's face left of the boost ring around her sprite.
		var anchor := Vector2(149,172) if i == 0 else Vector2(114,166)
		if paired:
			anchor = Vector2(321,126)
		elif right:
			anchor = Vector2(191,172)
		anchor.x += -23*(1-progress)+18*time
		ink.set_shader_parameter("extent",extent)
		ink.set_shader_parameter("anchor",anchor)
		ink.set_shader_parameter("zoom",painting.zoom*(0.66 if paired else 1.0)*(1+time*0.14))
		ink.set_shader_parameter("slope",(0.11 if not is_right else -0.11) if paired else 0.17)
		ink.set_shader_parameter("paired",paired)
		ink.set_shader_parameter("reveal",progress)
		ink.set_shader_parameter("sweep",time*2.5-0.09)
		ink.set_shader_parameter("fade",alpha)
		ink.set_shader_parameter("pigment",(MINT if is_right else SAPPHIRE) if paired else hue)


func ornaments(b) -> void:
	if alpha < 0.01:
		return
	for plate in plates:
		if not plate.visible:
			continue
		var flip := plate.scale.x < 0.0
		var scale := HEAL_SCALE if right else 1.0
		b.draw_set_transform(plate.position,0,Vector2(-1 if flip else 1,1)*scale)
		var slope := (0.11 if not flip else -0.11) if paired else 0.17
		var span := (640 if paired else 472)*progress
		var base := 143 if paired else 198
		var half_h := 89 if paired else 148
		var center := 321 if paired else (191 if right else 149)
		var gold := Color(GOLD,alpha*0.92)
		var color := (MINT if flip else SAPPHIRE) if paired else hue
		# Filaments follow the ink edges, leaving the centre of the face clear.
		for side in [-1,1]:
			var y: float = base+side*half_h+slope*center
			var a := Vector2(0,y)
			var end_x: float = span-side*progress*((-61 if flip else 61) if paired else 92)
			var z := Vector2(end_x,y-slope*end_x)
			var bend := a.lerp(z,0.58)+Vector2(0,side*12)
			b.effects.cut(b,a,bend,z,5.5,GOLD,alpha*0.85)
			b.draw_line(a+Vector2(0,side*6),z+Vector2(0,side*6),Color(GOLD,alpha*0.7),1.0,true)
			for n in 22:
				var u := fposmod(n*0.618+time*0.19,1.0)
				var q := a.lerp(z,u)+Vector2(0,side*(sin(n*43.0)*18+9+time*17))
				var axis := Vector2.from_angle(n*3.67+time*1.7)
				var v := axis*(1+n%6)
				var w := v.orthogonal()*0.51
				var tint := Color(GOLD if n%4 else PEARL,alpha*(0.65+0.34*cos(n+time*14)))
				b.draw_primitive(PackedVector2Array([q-v,q+w,q+v,q-w]),PackedColorArray([tint]),PackedVector2Array())
			if progress > 0.24 and not paired:
				b.effects.glow(b,z,Vector2(104,29),color,alpha*0.84)
				_star(b,z,16,alpha)
		if not paired and not right:
			_compass(b,Vector2(155,182),gold)
		b.draw_set_transform(Vector2.ZERO)
	if paired:
		var a := Vector2(707,90)
		var z := Vector2(573,326)
		b.effects.cut(b,a,a.lerp(z,0.5),z,15,GOLD,alpha,progress)
		var spark := a.lerp(z,clampf(time*2.38,0,1))
		b.effects.glow(b,spark,Vector2(119,57),GOLD,alpha)
		_star(b,spark,36,alpha)


func _star(b, q: Vector2, size: float, opacity: float) -> void:
	b._diamond(q,size*0.22,size,Color(GOLD,opacity))
	b._diamond(q,size*0.78,size*0.17,Color(PEARL,opacity))
	b.effects._star(b,q,0.0,size*1.14,PEARL,opacity)
	b.effects._star(b,q,PI/2,size*1.33,GOLD,opacity)


func _compass(b, p: Vector2, gold: Color) -> void:
	var rotation := time*0.39
	for r in [172,178]:
		b.draw_arc(p,r,-1.13,-1.13+2.23*progress,60,gold,1.25,true)
	for k in 25:
		var angle := (k-12)*PI/36+rotation
		if angle > progress*2.23-1.13:
			break
		var axis := Vector2.from_angle(angle)
		b.draw_line(p+axis*179,p+axis*(189 if k%4 == 0 else 183),gold,1.1,true)
		if k%8 == 0:
			_star(b,p+axis*193,8,alpha)
	var gem := p+Vector2.from_angle(-0.35+rotation)*176
	b.effects.glow(b,gem,Vector2(62,38),GOLD,alpha*0.82)
	_star(b,gem,20,alpha)
