extends RefCounted
const Poses := preload("res://actors/poses.gd")
const Oath := preload("res://battle/oath.gd")
const Actors := preload("res://actors.gd")
const Veil := preload("res://battle/veil.gd")
const UI := preload("res://ui/nautical.gd")
const SCENE := "res://art/oath/boars.jpg"
const IDS := ["hero","lia","boar","tusk","edgar"]
const FEET := [Vector2(446,399),Vector2(268,460),Vector2(760,429),Vector2(1054,419),Vector2(145,354)]
const TERRAIN := [Rect2(27,100,171,39),Rect2(208,100,165,39)]
const ART_BUTTON := Rect2(32,500,301,42)
var sizes := [Vector2.ZERO,Vector2.ZERO,Vector2(171,134),Vector2(225,229),Vector2(125,100)]
var native := {}
var pulse_time := -20.0


func _init(b) -> void:
	for i in range(2,5):
		var path := "res://art/oath/%s.png" % IDS[i]
		var texture: Texture2D
		if ResourceLoader.exists(path):
			texture = load(path)
			native[i] = true
			sizes[i] = texture.get_size()*(sizes[i].y/texture.get_height())
		else:
			texture = Actors.texture_for("gray" if i == 4 else "wolf",0)
		b.frames[IDS[i]] = [texture,texture,texture,texture,texture]


static func brief(b) -> void:
	b.draw_rect(Rect2(0,0,1280,720),Color("060a2059"))
	Veil.wash(b,Rect2(130,141,1020,399),Color("090e25ec"),0.15)
	var ambush: bool = b.rules.oath != null
	b._mid("林间的突袭者" if ambush else "林中遭遇",640,209,30,b.IVORY,570)
	Veil.hairline(b,312,237,656,b.GOLD)
	b._mid("击退两头野兽，保护受伤的埃德加。" if ambush else "狂暴魔狼",640,286,23,b.GOLD,740)
	b._mid("1 – 6   行动指令        Q   强化        方向键   选择        Enter   确认",640,348,18,b.IVORY,800)
	if ambush:
		var art: String = b.rules.oath.art
		var text := ("7   %s         " % Oath.ARTS[art].name) if art else ""
		b._mid(text+"R   推落倒木         T   借坡闪避         地形行动占用一次出手机会",640,398,18,b.SEA,819)
	Veil.focus(b,b.CONFIRM,true,b.clock)
	b._mid("Enter    确认    ·    F1    战斗说明",640,493,18,b.IVORY,332)


func art_button(b, rect: Rect2, selected: bool) -> void:
	var skill: Dictionary = Oath.ARTS[b.rules.oath.art]
	var tint: Color = b.GOLD if selected else b.SEA
	b._text("7",47,528,16,tint)
	UI.star(b,Vector2(79,521),10,tint)
	b._text(skill.name,104,529,20,b.IVORY if b.rules.units[0].mp >= skill.mp else b.MUTED)
	b._text("%d MP"%skill.mp,251,527,16,tint,65,HORIZONTAL_ALIGNMENT_RIGHT)


func condition(o: Oath, i: int) -> String:
	if o.dazed(i):
		return ""
	if i == Oath.TUSK:
		if o.off_balance == o.round_no:
			return " · 失衡"
		return " · 碎甲" if o.shattered else " · 晶甲"
	return ""


func scene(b) -> void:
	var o: Oath = b.rules.oath
	var p: Vector2 = FEET[4]
	var size: Vector2 = sizes[4]
	var hit: bool = b.state == b.Phase.MOTION and b.landed and b.actor >= 2 and 4 in b.recipients and not o.intercepted
	var tint := Color.WHITE
	if hit:
		p.x -= 11*(1-b._since_hit())
		tint = Color("ff9078").lerp(Color.WHITE,b._since_hit())
	# Edgar stands behind the left-hand watercolour plate.
	if not b.cutin.right:
		tint.a = 1.0-smoothstep(0.0,0.68,b.cutin.alpha)
	b.draw_set_transform(p,0,Vector2(1,0.2))
	b.draw_circle(Vector2.ZERO,53,Color("11131d",0.53*tint.a))
	b.draw_set_transform(Vector2.ZERO)
	var pose := "idle"
	if hit:
		pose = "hurt"
	elif b.state == b.Phase.MOTION and 4 in b.recipients and b.actor < 2:
		pose = "recover" if b.landed else "signal"
	elif b.state == b.Phase.TARGET and b.options[b.focus] == 4:
		pose = "signal"
	Poses.draw(b,"edgar",pose,p,size.y,false,tint)
	if b.state == b.Phase.TARGET and b.options[b.focus] == 4:
		UI.star(b,p-Vector2(0,size.y+11),10,b.GOLD)
	if o.barrier:
		var a := Vector2(511,361)
		var z := Vector2(595,447)
		b.draw_line(a,z,Color("201623"),32,true)
		b.draw_line(a,z,Color("704530"),27,true)
		for j in range(-2,3):
			var shift := Vector2(4,-4)*j
			b.draw_line(a+shift,z+shift,Color("e7b67299"),1.7,true)
		b.draw_circle(z,14,Color("e5bc80"))
		b.draw_arc(z,9,0,TAU,24,Color("8c532d"),2,true)
	elif o.slope >= 0:
		var center: Vector2 = FEET[o.slope]
		for n in 3:
			b.effects.cut(b,center-Vector2(65,31+n*13),center-Vector2(0,-21),center+Vector2(92,-9+n*17),4,b.SEA,0.82)


func hud(b) -> void:
	var o: Oath = b.rules.oath
	var ally: Dictionary = b.rules.units[Oath.EDGAR]
	var tint: Color = b.PINK if ally.hp < 30 else Veil.HP
	Veil.wash(b,Rect2(16,353,222,53),Color("11152ddc"))
	b._text("埃德加",45,377,17,b.IVORY)
	b._text("%d / %d"%[ally.hp,ally.max_hp],118,377,16,tint,83,HORIZONTAL_ALIGNMENT_RIGHT)
	Veil.gauge(b,Rect2(46,386,151,4),ally.hp,ally.max_hp,tint)
	if b.state == b.Phase.COMMAND:
		for i in 2:
			var r: Rect2 = TERRAIN[i]
			var enabled := o.terrain_blocked(i == 0).is_empty()
			var hover: bool = enabled and r.has_point(b.get_local_mouse_position())
			Veil.wash(b,r,Color("151835c9"),0.09)
			Veil.focus(b,r,hover,b.clock)
			b._mid("R   推落倒木  ×%d"%o.logs if i == 0 else "T   借坡闪避",r.get_center().x,126,16,b.GOLD if enabled else b.MUTED,r.size.x-10)
	if o.parrying or o.exposed:
		b._mid("招架" if o.parrying else "破绽",446,423,17,b.IVORY,83)


func attack(b, p: Vector2, t: float, target: int) -> void:
	var o: Oath = b.rules.oath
	var heavy: bool = b.actor == Oath.TUSK and o.rush()
	var dodge := heavy and target == o.slope
	var center: Vector2 = b._bounds(b.actor).get_center()+b.effects.motion(b,b.elapsed)
	var fade := smoothstep(-0.3,-0.10,t)*(1-smoothstep(0.0,0.26,t))
	for k in 9:
		var q := center+Vector2(45+k%4*9,k*31%78-26)
		b.draw_line(q,q+Vector2(52+k*11,5),Color(b.GOLD,fade*0.57),1+k%2,true)
	if o.barrier:
		p = Vector2(550,395)
	var guarded: bool = target < 2 and (b.rules.guards[target] or b.rules.covering or (o.parrying and not heavy))
	if guarded:
		b.effects._ward(b,p+Vector2(40,0),b.effects.ICE,fade)
	for k in 2:
		var start := p+Vector2(134,20+k*14)
		b.effects.cut(b,start,p+Vector2(-14,24),p+Vector2(-77,-30-k*29),11 if heavy else 7,b.PINK,fade,smoothstep(-0.12,0.045,t))
	if not dodge:
		b.effects.burst(b,p,t,b.effects.ICE if guarded else b.GOLD,1.15 if heavy else 0.73)
	if b.landed and o.counter:
		var q := p+Vector2(90,-33)
		b.effects.cut(b,p+Vector2(-24,33),q,q+Vector2(45,-89),18,b.effects.ICE,fade,smoothstep(0,0.075,t))
		b.effects.burst(b,q,t-0.05,b.effects.ICE)
		b._mid("反击  −%d"%o.counter,q.x+52,q.y-76,23,b.GOLD,210)


func feedback(b) -> void:
	var t: float = b.clock-pulse_time
	if t < 0.40:
		var p: Vector2 = b._bounds(0).get_center()
		if b.actor == 0:
			p += b.effects.motion(b,b.elapsed)
		for k in 2:
			b.draw_arc(p,48+t*315+k*14,-1.94,1.94,60,Color(b.effects.ICE,0.68*(1-t/0.40)),2.4,true)


func pulse(b) -> void:
	pulse_time = b.clock
	var audio := b.get_tree().get_first_node_in_group("audio") as Node
	if not audio or audio.get("silent") or audio.get("muted"):
		return
	var beat := AudioStreamWAV.new()
	beat.format = AudioStreamWAV.FORMAT_16_BITS
	beat.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(17640)
	for n in 8820:
		var t := n/22050.0
		var phase := t if t < 0.15 else t-0.15
		var v: float = sin(TAU*phase*(84-76*phase))*exp(-28*phase)*(1.0 if t < 0.15 else 0.64)
		bytes.encode_s16(n*2,roundi(v*19000))
	beat.data = bytes
	var player := AudioStreamPlayer.new()
	audio.add_child(player)
	player.stream = beat
	player.finished.connect(player.queue_free)
	player.play()
