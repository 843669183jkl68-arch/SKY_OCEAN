extends "res://field/masonry.gd"
## White Sail / 白帆村. Fixed-depth streets share the field's world coordinates.
## Rooftops, arches, columns, fences and vegetation are opaque, shadow-casting geometry.

const OAK := Color("5b3525")
const HONEY := Color("92613b")
const STONE := Color("a8967a")
const MOSS := Color("60652b")
const GOLD := Color("f3be62")
const SLATE := Color("4b6273")
const IRON := Color("34313c")
var focus := CameraAttributesPractical.new()
var sky := MeshInstance3D.new()
var _frontages: Array[MeshInstance3D] = []
var _opacity := {}

func build(camera: Camera3D) -> void:
	name = "WhiteSail"
	begin()
	paint.set_shader_parameter("stone",preload("res://art/folio/masonry.jpg"))
	paint.set_shader_parameter("shingles",preload("res://art/folio/roof.jpg"))
	paint.set_shader_parameter("road",preload("res://art/folio/lane.jpg"))
	paint.set_shader_parameter("turf",preload("res://art/folio/turf.jpg"))
	focus.dof_blur_amount=.069
	focus.dof_blur_far_enabled=true
	focus.dof_blur_far_distance=47.5
	focus.dof_blur_far_transition=16.
	focus.dof_blur_near_enabled=true
	focus.dof_blur_near_distance=31.6
	focus.dof_blur_near_transition=6.8
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(.59,-1,.90))
	sun.light_color=Color("ffe0ac")
	sun.light_energy=1.68
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=76.
	sun.shadow_bias=.045
	sun.shadow_normal_bias=.64
	sun.light_angular_distance=.42
	var fill := DirectionalLight3D.new()
	add_child(fill)
	fill.look_at(Vector3(-.36,-.45,-.81))
	fill.light_color=Color("b9cffd")
	fill.light_energy=.53
	var view := QuadMesh.new()
	view.size=Vector2(118,66.375)
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_texture=preload("res://art/folio/sky.jpg")
	view.material=sky_mat
	sky.mesh=view
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	follow(camera)
	for i in range(-2,7):
		var x := float(i*20)
		_verge(x)
		flush("Lane_%d" % (i+2))
	# Doors open onto the same anchors as Field.DOORS.
	for row in [[-24.,0],[-12.39,1],[-2.55,2],[13.92,3],[22.8,4]]:
		_cottage(row[0],row[1])
		flush("Cottage_%d"%row[1])
	_tree(9.12,-4.86,1.25)
	for h in 5:
		box(Vector3(9.12,1.13+h*.17,-4.31),Vector3(.29+h*.027,.041,.08),GOLD,0,Basis(Vector3.BACK,(h%3-1)*.15))
	_windmill(5.,-15.)
	_windmill(-21.,-17.)
	flush("WindmillLane")
	_market(Vector3(29.36,0,-7.21))
	_gate(37.17)
	flush("EastGate")
	_ruins()
	flush("AncientPort")
	_tower()
	flush("Watchfire")
	for i in 20:
		var x := 65.+i*1.
		_tree(x,randf_between(-15.,-6.),randf_between(.8,1.72))
	flush("HazelWood")
	_south_village()
	_north_hills()

func follow(cam: Camera3D, delta := 0.) -> void:
	sky.transform=cam.transform
	var width := maxf(62.,cam.size*5.82)
	sky.scale=Vector3.ONE*width/118.
	sky.position+=cam.basis*Vector3(-cam.position.x*.048,width*.051,-98.)
	if _frontages.is_empty(): return
	# Fade each foreground roof with its attachments. The camera lags behind
	# turns, so base the clearance on the player rather than its transform.
	var player: Vector2 = cam.get_parent().call("_position")
	paint.set_shader_parameter("north",maxf(0.,player.y-2.))
	for house in _frontages:
		var depth := house.position.z-player.y
		var side := absf(house.position.x-player.x)
		var clearance := 2.12 if house.name == "VillageWell" else 5.95
		if house.name == "Mill" and player.x < house.position.x: clearance = 8.15
		# Settle to an opaque or hidden facade even if the player pauses at
		# the corner. A position-only fade leaves permanent speckled roofs.
		var clear := depth <= -1.32 or (side>clearance+1.06 and depth<8.45)
		var target := 1. if clear else 0.
		var strength := target
		if delta>0.:
			strength = move_toward(_opacity.get(house,target),target,delta*8.7)
		_opacity[house] = strength
		house.visible = strength>.002
		if house.visible:
			house.set_instance_shader_parameter("coverage",strength)
			for child in house.get_children():
				if child is Sprite3D:
					child.visible = strength>.71
				elif child is MeshInstance3D:
					child.set_instance_shader_parameter("coverage",strength)

func _cottage(x: float, style: int, local := false) -> void:
	var abandoned := local and style==3
	var p := Vector3(x,0,0. if local else [-7.48,-6.47,-5.37,-7.23,-6.18][style])
	var dye: Color = [SLATE,Color("407369"),Color("9c452a"),SLATE,Color("673d32")][style]
	var wall: Color = [Color("e2c79a"),Color("bdbb94"),Color("f1dab0")][style%3]
	if abandoned:
		dye = Color("456466")
		wall = Color("bea27b")
	box(p+Vector3(0,2,-2.48),Vector3(7.85,4.,4.94),wall,1 if style==4 else 0)
	box(p+Vector3(0,.43,-2.48),Vector3(8.15,.9,5.24),STONE,1)
	for px: float in [-3.86,-1.4,1.4,3.86]:
		box(p+Vector3(px,2.,.12),Vector3(.26,4.2,.29),OAK,3)
		box(p+Vector3(px,.44,.12),Vector3(.45,.92,.49),STONE,1)
	for h: float in [.92,3.24,3.85]:
		box(p+Vector3(0,h,.15),Vector3(8.15,.21,.29),OAK,3)
	for side: int in [-1,1]:
		var q := p+Vector3(0,3.92,-2.46+side*1.63)
		var slope := Basis(Vector3.RIGHT,.64*side)
		if abandoned and side==1:
			_broken_roof(q+Vector3.UP*1.06,slope,dye)
		else:
			box(q+Vector3.UP*1.06,Vector3(8.58,.32,4.25),dye,2,slope)
		box(q+Vector3(0,-.21,1.67*side),Vector3(8.73,.22,.22),OAK,3)
		for edge in [-1,1]:
			box(q+Vector3(4.28*edge,1.06,0),Vector3(.16,.39,4.36),HONEY,3,slope)
		var end := p+Vector3(side*3.92,3.96,-2.46)
		quad(end+Vector3.BACK*2.5,end+Vector3.UP*2.14,end+Vector3.FORWARD*2.5,end,wall,0)
		if abandoned:
			_boarded_window(p+Vector3(side*2.58,1.43,.13),side)
		elif style!=4 or side==1:
			_aperture(p+Vector3(side*2.58,1.43,.13),dye)
		for j in 4:
			var start := p+Vector3(side*(.15+j*.95),3.25,.27)
			beam(start,start+Vector3(side*.59,.64,0),.11,OAK)
	box(p+Vector3(0,6.32,-2.46),Vector3(8.8,.25,.28),dye.lightened(.16),2)
	var flue := p+Vector3(2.95 if style%2 else -2.95,5.63,-1.72)
	box(flue,Vector3(.83,2.78,.85),STONE,1)
	box(flue+Vector3.UP*1.4,Vector3(1.,.22,1.02),OAK,1)
	# Oak door with a radiating arch, brass nail heads and ring latch.
	for j in range(-4,5):
		var h := 2.12+sqrt(.81-pow(.195*j,2))
		box(p+Vector3(j*.195,h*.5,.21),Vector3(.19,h,.2),HONEY.darkened(.09*(j%2)),3)
	arch(p+Vector3(0,2.08,.38),.89,.28,.42,STONE)
	for side: int in [-1,1]:
		box(p+Vector3(side,1.04,.39),Vector3(.28,2.08,.42),STONE,1)
	for h: float in [.65,2.05]:
		box(p+Vector3(0,h,.349),Vector3(1.73,.126,.07),IRON)
		for j in 6: box(p+Vector3(j*.29-.725,h,.395),Vector3.ONE*.052,GOLD)
	box(p+Vector3(.49,1.24,.45),Vector3(.14,.19,.11),GOLD)
	for j in 3:
		box(p+Vector3(0,.07+j*.124,1.04-j*.35),Vector3(2.8-j*.26,.19,.43),STONE.lightened(.036*j),1)
	for margin in [-1,1]:
		if not abandoned:
			_lamp(p+Vector3(1.36*margin,2.16,.62))
			_barrel(p+Vector3(3.6*margin,.0,.67),.46)
	if abandoned:
		_ivy(p+Vector3(3.48,3.86,.64))
		_ivy(p+Vector3(-1.7,3.86,.62))
		return
	match style:
		0, 2, 3:
			_dormer(p+Vector3(-1.49 if style==2 else 1.36,4.01,.38),dye)
			_ivy(p+Vector3(3.43,3.8,.34))
		1:
			_canopy(p,Color("3b7b67"),.66 if local else 1.)
			_ivy(p+Vector3(-3.82,3.92,.55))
			_dormer(p+Vector3(.14,4.16,.34),dye)
		4:
			# A brick flue, iron hood and apron replace the left window.
			var forge := p+Vector3(-2.63,0,.94)
			box(forge+Vector3.UP*1.77,Vector3(2.19,3.54,.96),STONE,1)
			box(forge+Vector3(0,1.07,.58),Vector3(1.54,1.67,.34),IRON)
			arch(forge+Vector3(0,1.44,.8),.77,.26,.37,STONE)
			drum(forge+Vector3.UP*2.57,1.57,.62,1.23,IRON,0,8)
			box(forge+Vector3.UP*4.41,Vector3(1.06,2.13,1.12),STONE,1)
			box(forge+Vector3.UP*5.51,Vector3(1.29,.24,1.29),IRON)
			for j in 19:
				drum(forge+Vector3(randf_between(-.56,.56),.52,.86),.14,.017,randf_between(.37,1.06),Color("fe611e") if j%2 else GOLD,7,5)
			box(forge+Vector3(0,.32,.72),Vector3(2.,.59,.84),STONE,1)
			var glow:=OmniLight3D.new()
			add_child(glow)
			glow.position=forge+Vector3(0,1.38,1.64)
			glow.light_color=Color("ff742f")
			glow.omni_range=4.3
			glow.light_energy=3.7
			# Crossed mallets on a projecting wrought-iron sign.
			var sign:=p+Vector3(2.39,3.21,1.19)
			box(sign,Vector3(1.53,1.39,.26),IRON)
			for side in [-1,1]:
				beam(sign+Vector3(.48*side,.71,0),sign+Vector3(.48*side,1.,-.99),.08,OAK)
				var angle:=Basis(Vector3.BACK,side*.67)
				box(sign+Vector3.BACK*.19,Vector3(.102,1.03,.08),GOLD,0,angle)
				box(sign+angle.y*.39+Vector3.BACK*.19,Vector3(.54,.27,.095),GOLD,0,angle)
func _market(p: Vector3) -> void:
	# A free-standing merchant's canopy clears the western gate pier.
	for i in 10:
		var dye := Color("a63222") if i%2 else Color("fce8af")
		box(p+Vector3(-2.34+i*.52,3.12,1.23),Vector3(.52,.09,2.55),dye,0,Basis(Vector3.RIGHT,.24))
		box(p+Vector3(-2.34+i*.52,2.71,2.46),Vector3(.519,.28,.08),dye)
	for side in [-1,1]:
		box(p+Vector3(2.48*side,1.64,.07),Vector3(.16,3.53,.16),OAK,3)
		box(p+Vector3(2.48*side,1.39,2.26),Vector3(.13,2.78,.13),OAK,3)
		_lamp(p+Vector3(2.17*side,2.19,2.35))
	for i in 3:
		box(p+Vector3(0,.41+i*.63,.06),Vector3(4.93,.31,.08),OAK,3)
	for j in 3:
		var cart:=p+Vector3(-1.49+j*1.49,.53,1.86)
		box(cart,Vector3(1.42,1.09,.92),HONEY,3)
		for i in 27:
			var fruit: Color=[Color("a12415"),GOLD,Color("81b54c")][j]
			drum(cart+Vector3(randf_between(-.57,.57),.54,randf_between(-.38,.38)),.15,.09,.21,fruit,0,6)

func _dormer(p: Vector3,dye: Color) -> void:
	box(p+Vector3(0,.54,-.81),Vector3(1.86,1.49,1.63),HONEY,3)
	box(p+Vector3(0,.59,.08),Vector3(1.32,1.18,.12),GOLD,7)
	for i in 3:
		box(p+Vector3(.4*i-.4,.58,.18),Vector3(.08,1.27,.096),OAK)
	box(p+Vector3(0,.51,.18),Vector3(1.5,.07,.095),OAK)
	quad(p+Vector3(-1,1.17,0),p+Vector3(1,1.17,0),p+Vector3(0,2.11,0),p+Vector3(0,2.11,0),OAK,3)
	for side in [-1,1]:
		var angle:=Basis(Vector3.BACK,-side*.68)
		box(p+Vector3(.54*side,1.66,-.82),Vector3(1.62,.16,2.63),dye,2,angle)
		box(p+Vector3(.54*side,1.66,.51),Vector3(1.72,.16,.08),OAK,3,angle)
	box(p+Vector3(0,-.03,.15),Vector3(2.07,.14,.51),OAK,3)

func _canopy(p: Vector3,dye: Color, length_factor := 1.) -> void:
	for i in 14:
		var color := dye if i%2 else Color("f4deab")
		box(p+Vector3(-3.64+.56*i,3.52,1.14*length_factor),Vector3(.56,.103,2.29*length_factor),color,0,Basis(Vector3.RIGHT,.28/length_factor))
		box(p+Vector3(-3.64+.56*i,3.03,2.21*length_factor),Vector3(.557,.37,.095),color)
	for side in [-1,1]:
		box(p+Vector3(3.74*side,1.66,2.14*length_factor),Vector3(.133,3.32,.13),OAK,3)

func _ivy(p: Vector3) -> void:
	for i in 8:
		var top:=p+Vector3(i*.17-.61,0,.07)
		for j in rng.randi_range(4,16):
			var q:=top+Vector3(.076*sin(i+j*.73),-j*.14,randf_between(.01,.16))
			box(q,Vector3(.17,.21,.12),MOSS.lightened(randf_between(.0,.23)),5,Basis(Vector3.BACK,i+j*.63))

func _aperture(p: Vector3, shade: Color) -> void:
	box(p+Vector3.UP*.73,Vector3(1.53,1.61,.15),OAK,3)
	box(p+Vector3(0,.73,.11),Vector3(1.31,1.39,.13),GOLD,7)
	for d: int in [-1,1]:
		box(p+Vector3(.89*d,.73,.15),Vector3(.34,1.51,.16),shade,3)
		for j in 3:
			beam(p+Vector3(-.64,.02+j*.46,.22),p+Vector3(.64,.02+j*.46,.22),.057,OAK)
	for j in 3:
		box(p+Vector3(-.35+.35*j,.73,.22),Vector3(.053,1.41,.08),OAK)
	box(p+Vector3(0,-.09,.27),Vector3(2.16,.37,.55),HONEY,3)
	for i in 20:
		var q := p+Vector3(randf_between(-.9,.9),randf_between(.04,.33),randf_between(.24,.6))
		box(q,Vector3(.18,.24,.14),MOSS,5)
		box(q+Vector3.UP*.15,Vector3.ONE*.119,Color("d44532") if i%3 else Color("fff3c8"))

func _barrel(p: Vector3,r: float) -> void:
	drum(p,r*.87,r,1.3*r,HONEY,3)
	drum(p+Vector3.UP*r*1.3,r,r*.87,1.1*r,OAK,3)
	for h: float in [.14,1.25,2.21]:
		drum(p+Vector3.UP*h*r,r*(1.05 if h==1.25 else .948),r*.945,r*.17,IRON,0)

func _lamp(p: Vector3) -> void:
	box(p,Vector3(.23,.45,.24),Color("ffb452"),7)
	for h in [-1,1]:
		box(p+Vector3.UP*.26*h,Vector3(.38,.093,.36),IRON)
	drum(p+Vector3.UP*.3,.28,.065,.2,IRON,0,6)
	for side: int in [-1,1]:
		box(p+Vector3(side*.12,0,.123),Vector3(.035,.48,.033),OAK)

func _plant(p: Vector3, span: float, crown: bool) -> void:
	var leaves := Sprite3D.new()
	leaves.texture = preload("res://art/folio/crown.png") if crown else preload("res://art/folio/wild.png")
	leaves.pixel_size = span / leaves.texture.get_width()
	leaves.position = p + Vector3.UP * leaves.texture.get_height() * leaves.pixel_size * .5
	leaves.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	leaves.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	leaves.shaded = true
	leaves.flip_h = rng.randf() < .5
	leaves.rotation.y = randf_between(-.36,.36)
	leaves.rotation.x = -.29
	add_child(leaves)

func _tree(x: float, z: float, s: float) -> void:
	var p:=Vector3(x,-.17,z)
	_plant(p+Vector3(0,2.87,2.24)*s,7.14*s,true)
	drum(p,.52*s,.22*s,4.89*s,OAK,3,8,.18)
	for i in 8:
		var a:=i*2.39
		var tip:=p+s*Vector3(cos(a)*1.52,randf_between(3.7,5.98),sin(a)*1.39)
		beam(p+Vector3.UP*s*2.64,tip,.23*s,OAK)
		var green:=Color("465729").lerp(Color("99a533"),rng.randf()*.76)
		drum(tip-Vector3.UP*s*.46,.81*s,1.52*s,s*.83,green.darkened(.31),5,7,.32)
		drum(tip+Vector3.UP*s*.37,1.47*s,.45*s,s*.72,green,5,7,.32)

func _verge(x: float) -> void:
	quad(Vector3(x-10,0,15),Vector3(x+10,0,15),Vector3(x+10,0,-19),Vector3(x-10,0,-19),STONE,4)
	for i in 18:
		var bank := randf_between(5.4,8.52) if i%2 else randf_between(-5.68,-4.4)
		var patch_x := x+randf_between(-10,10)
		var span := randf_between(1.25,2.74)
		if bank>0 and _on_crossing(patch_x,span*.5): continue
		if bank<0 and (absf(patch_x+2.55)<1.8 or absf(patch_x+12.39)<1.8 or absf(patch_x-22.8)<1.8 or absf(patch_x-96.)<1.7): continue
		_plant(Vector3(patch_x,0,bank),span,false)
	for i in 14:
		var q := Vector3(x+randf_between(-11,11),-1.2,randf_between(-23,-12))
		drum(q,randf_between(2.3,4.7),1.1,randf_between(1.45,3.13),MOSS,5,8,.24)
	for i in 3:
		_tree(x+randf_between(-11,11),randf_between(-16,-9),randf_between(.81,1.13))
	for i in 38:
		var q := Vector3(x+randf_between(-10,10),-.08,randf_between(6.9,12.) if i%2 else randf_between(-8.4,-4.93))
		var r := randf_between(.37,1.41)
		if q.z>0 and _on_crossing(q.x,r*1.25): continue
		drum(q,r,r*.55,randf_between(.32,1.45),MOSS if i%3 else STONE,5 if i%3 else 1,7,.25)
	for i in 370:
		var z := (1. if i%2 else -1.)*randf_between(3.85,9.6)
		var q := Vector3(x+randf_between(-10.,10.),.004,z)
		var grass := MOSS.lerp(Color("b19d32"),rng.randf())
		if z>0. and _on_crossing(q.x,.26): continue
		for j in 3:
			var t:=q+Vector3(randf_between(-.17,.17),randf_between(.13,.54),.04)
			var dx:=Vector3.RIGHT*randf_between(.03,.11)
			quad(q-dx,q+dx,t,t-dx*.48,grass,6)
			if i%8==0:
				var blossom:Color=[Color("ecaa40"),Color("a28bdb"),Color("fff3c5"),Color("c74b34")][i/8%4]
				quad(t-dx,t+dx,t+dx+Vector3.UP*.085,t-dx+Vector3.UP*.085,blossom,6)
	for i in 25:
		var q:=Vector3(x+randf_between(-10,10),-.02,randf_between(2.2,5.)*(1 if i%2 else -1))
		if q.z>0. and _on_crossing(q.x,.18): continue
		drum(q,.16,.11,randf_between(.05,.19),STONE,0,5,.48)
	# Break up the foreground without obstructing the walkable band.
	if x > 40.: return
	for i in 8:
		var q:=Vector3(x-9.+i*2.16,0,8.62+.5*sin(x))
		if i in [3,4] or _on_crossing(q.x+1.08,1.25): continue
		box(q+Vector3.UP*.69,Vector3(.22,1.38,.24),OAK,3)
		for h: float in [.55,1.06]:
			box(q+Vector3(1.08,h,.05),Vector3(2.2,.14,.14),HONEY,3)
		if i==1: _lamp(q+Vector3.UP*1.75)

func _windmill(x: float,z: float) -> void:
	var p:=Vector3(x,0,z)
	drum(p,1.83,1.04,6.08,Color("ddd1a7"),1)
	drum(p+Vector3.UP*6.05,1.41,.15,1.7,SLATE,2)
	var hub:=p+Vector3(0,5.,1.66)
	for i in 4:
		var a:=i*PI/2+.6
		var axis:=Vector3(cos(a),sin(a),0)
		var normal:=Vector3(-axis.y,axis.x,0)
		beam(hub,hub+axis*3.72,.132,OAK)
		box(hub+axis*2.43+normal*.33,Vector3(2.53,.65,.073),Color("eed9ae"),0,Basis(Vector3.BACK,a))
		for j in 6:
			var start:=hub+axis*(1.26+.47*j)+Vector3.BACK*.058
			beam(start,start+normal*.69,.043,HONEY)
	box(hub,Vector3.ONE*.42,IRON)

func _gate(x: float) -> void:
	var p:=Vector3(x,0,-6.56)
	for d: int in [-1,1]:
		var t:=p+Vector3.RIGHT*d*2.86
		drum(t,.9,.83,5.38,STONE,1,8)
		drum(t+Vector3.UP*5.38,1.04,.93,.35,IRON,1,8)
		drum(t+Vector3.UP*5.73,1.1,.08,1.75,SLATE,2,8)
		_lamp(t+Vector3(0,2.85,1.05))
		box(t+Vector3(.85*d,3.82,.69),Vector3(.73,2.69,.12),Color("325574"))
		box(t+Vector3(.85*d,3.96,.77),Vector3(.36,.36,.045),GOLD,0,Basis(Vector3.BACK,.785))
	arch(p+Vector3.UP*2.11,2.31,.41,.91,STONE)
	box(p+Vector3.UP*5.1,Vector3(6.,.32,1.11),OAK,3)

func _ruins() -> void:
	for i in 4:
		var p:=Vector3(53.+i*4.42,0,-6.48)
		var h:=1.86 if i==0 else 3.42
		box(p+Vector3.UP*h*.5,Vector3(1.02,h,1.18),STONE,1)
		box(p+Vector3.UP*h,Vector3(1.35,.35,1.46),STONE,1)
		if i in [1,2]:
			arch(p+Vector3(2.21,h,0),1.81,.69,1.23,STONE)
			for j in 6:
				var l:=randf_between(.24,1.85)
				drum(p+Vector3(.96+j*.27,h+1.85-l,.72),.085,.24,l,MOSS,5,5)
	# The anchor rests against the bank, behind the movement limit.
	var at:=Vector3(61.3,.04,-4.53)
	beam(at,at+Vector3(-.41,2.91,0),.26,IRON,0)
	beam(at+Vector3(-1.49,2.12,0),at+Vector3(.89,2.48,0),.19,HONEY)
	for d: int in [-1,1]:
		beam(at,at+Vector3(1.1*d,.48,0),.24,IRON,0)
		beam(at+Vector3(1.1*d,.48,0),at+Vector3(1.39*d,1.08,0),.26,IRON,0)
	arch(at+Vector3(-.43,2.84,0),.25,.125,.18,IRON,9)

func _tower() -> void:
	var p:=Vector3(96.,0,-8.9)
	drum(p,4.18,3.35,7.15,Color("c5c0a8"),1,24)
	for i in 12:
		var a:=TAU*i/12
		var out:=Vector3(sin(a),0,cos(a))
		var rot:=Basis(Vector3.UP,a)
		box(p+out*3.92+Vector3.UP*2.55,Vector3(.58,5.26,.84),STONE,1,rot)
		box(p+out*3.68+Vector3.UP*5.79,Vector3(.49,1.13,.45),IRON,0,rot)
	drum(p+Vector3.UP*7.15,3.82,3.78,.38,SLATE)
	drum(p+Vector3.UP*7.53,2.74,2.33,2.13,Color("7bc0c2"),1)
	drum(p+Vector3.UP*9.66,3.26,.16,2.8,SLATE,2)
	for j in 10:
		box(p+Vector3(-1.26+j*.28,1.49,4.568),Vector3(.265,2.92,.14),Color("53413e"),3)
	for h: float in [.34,1.8,2.68]:
		box(p+Vector3(0,h,4.68),Vector3(2.79,.119,.078),IRON)
		for j in 6: box(p+Vector3(-1.18+.47*j,h,4.73),Vector3.ONE*.071,GOLD)
	for d in [-1,1]:
		_ivy(p+Vector3(2.36*d,4.77,3.21))
	box(p+Vector3(0,1.81,4.35),Vector3(2.86,3.62,.42),IRON,3)
	arch(p+Vector3(0,2.46,4.59),1.37,.43,.36,STONE)
	for d: int in [-1,1]:
		box(p+Vector3(1.56*d,1.23,4.56),Vector3(.46,2.58,.45),STONE,1)
		_lamp(p+Vector3(1.59*d,2.51,4.86))
		for j in 4:
			var q:=p+Vector3((5.7+2.93*j)*d,-.37,1.26)
			drum(q,1.58,1.05,2.42-j*.33,STONE,1,7,.27)

func _on_crossing(x: float, margin: float) -> bool:
	return minf(absf(x+20.),minf(absf(x-4.),absf(x-26.))) < 3.4+margin


func _south_village() -> void:
	# Northern tiles already run to Z=15. Continue with the same material
	# and world UVs, keeping the route through all six crossroads open.
	for i in range(-2,3):
		var x := 20.*i
		quad(Vector3(x-10,0,64),Vector3(x+10,0,64),Vector3(x+10,0,15),Vector3(x-10,0,15),STONE,4)
		for j in 150:
			var q := Vector3(x+randf_between(-10,10),.003,randf_between(15.5,53.))
			if _on_crossing(q.x,.51) or minf(absf(q.z-20.),absf(q.z-38.))<3.91: continue
			for blade in 5:
				var tip := q+Vector3(randf_between(-.3,.3),randf_between(.13,.54),randf_between(.0,.22))
				var width := Vector3.RIGHT*randf_between(.036,.098)
				quad(q-width,q+width,tip,tip-width*.42,MOSS.lightened(randf_between(.0,.27)),6)
				if j%4==0:
					quad(tip-width,tip+width,tip+width+Vector3.UP*.09,tip-width+Vector3.UP*.09,[GOLD,Color("f4dfa9"),Color("a889c9")][j%3],6)
		for j in 16:
			var q := Vector3(x+randf_between(-10,10),0.,randf_between(15.,52.))
			if _on_crossing(q.x,1.39) or minf(absf(q.z-20.),absf(q.z-38.))<4.9: continue
			if q.x>-17. and q.x<23. and q.z<34.: continue
			_plant(q,randf_between(1.03,2.44),false)
		flush("VillageLane%d"%(i+2))
	for x: float in [-35.,39.]:
		for j in 10:
			_tree(x+randf_between(-1.84,1.84),15.+3.3*j,randf_between(.8,1.31))
		flush("GroveWest" if x<0 else "GroveEast")
	for x: float in [-9.,14.89]:
		_field_rows(Vector3(x,0.,26.),6.77,4.,false)
		_field_rows(Vector3(x,0.,46.),7.54,6.4,true)
		flush("WheatWest" if x<0 else "WheatEast")
	_well()
	_storefront("shop",Vector3(-9.,0.,15.),1)
	_storefront("inn",Vector3(15.,0.,15.),2)
	_storefront("mill",Vector3(-9.,0.,33.),3)
	_storefront("farm",Vector3(18.,0.,33.),0)


func _frontage(label: String, p: Vector3) -> MeshInstance3D:
	flush(label)
	var house := get_child(-1) as MeshInstance3D
	house.position = p
	_frontages.append(house)
	return house


func _storefront(id: String, p: Vector3, style: int) -> void:
	_cottage(0.,style,true)
	match id:
		"shop":
			for s: float in [-1.,1.]:
				var q := Vector3(2.36*s,.0,1.1)
				box(q+Vector3.UP*.43,Vector3(1.23,.86,.77),OAK,3)
				for row in 3:
					box(q+Vector3(.0,.2+row*.26,.38),Vector3(1.32,.19,.11),HONEY,3)
				for i in 13:
					drum(q+Vector3(randf_between(-.5,.5),.85,randf_between(-.27,.27)),.106,.083,.152,GOLD if s>0 else Color("c74d28"),0,6)
		"inn":
			for i in 14:
				var q := Vector3(-3.98+.602*i,3.86-.45*sin(i*PI/13.),1.19)
				var tip := q+Vector3(.25,-.49,.06)
				quad(q,tip,tip,q+Vector3.RIGHT*.51,[Color("ab3929"),GOLD,Color("266572")][i%3],0)
				beam(q,q+Vector3.RIGHT*.624,.041,HONEY)
			_barrel(Vector3(-2.54,.0,.93),.58)
			_barrel(Vector3(2.62,.0,.75),.51)
		"mill":
			_waterwheel()
			_frontage("Mill",p)
			_dry_bridge()
			_frontage("BrokenBridge",p+Vector3(6.38,0.,-.95))
			return
		"farm":
			_ivy(Vector3(-3.22,3.82,.26))
			var q := Vector3(-2.52,.76,1.05)
			box(q,Vector3(2.26,.38,.78),OAK,3)
			box(q+Vector3(0.,.12,.36),Vector3(2.31,.09,.11),HONEY,3)
			for i in 3:
				var tip := q+Vector3(-.73+i*.74,1.43,.0)
				beam(q+Vector3(-.64+i*.64,.0,.0),tip,.07,MOSS)
				for k in 8:
					var petal := Vector3(cos(k*PI/4.),sin(k*PI/4.),0.)
					drum(tip+petal*.222,.109,.073,.145,GOLD,0,5)
				box(tip,Vector3(.29,.31,.161),OAK)
	if id!="farm":
		var sign := Vector3(2.41,3.89,1.58 if id=="shop" else 1.44)
		beam(sign+Vector3(-1.05,.97,.03),sign+Vector3(1.05,.97,.03),.124,OAK)
		for side: float in [-1.,1.]:
			var bracket := sign+Vector3(.73*side,.97,.0)
			beam(bracket,Vector3(bracket.x,bracket.y,-.69),.11,OAK)
			beam(bracket,Vector3(bracket.x,3.91,.2),.078,IRON)
		var house := _frontage(id.capitalize(),p)
		var board := Sprite3D.new()
		var file := "res://art/village/"+id+"_sign.png"
		if ResourceLoader.exists(file):
			board.texture = load(file)
		else:
			board.texture = ImageTexture.create_from_image(Image.load_from_file(file))
		board.pixel_size = 2.04/board.texture.get_width()
		board.position = sign+Vector3.BACK*.108
		board.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		board.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		house.add_child(board)
	else:
		_frontage("Farm",p)


func _well() -> void:
	for row in 4:
		for i in 12:
			var axis := Basis(Vector3.UP,(i+.5*(row%2))*TAU/12)
			box(axis.z*.67+Vector3.UP*(.144+.27*row),Vector3(.34,.259,.29),STONE.lightened(.09*((i+row)%3)),1,axis)
	drum(Vector3.UP*.69,.51,.51,.04,Color("3e7988"),0)
	for side: float in [-1.,1.]:
		box(Vector3(side*.755,1.67,0.),Vector3(.15,2.72,.18),OAK,3)
		var slope := Basis(Vector3.RIGHT,.617*side)
		box(Vector3(.0,2.86,.45*side),Vector3(2.18,.15,1.16),Color("934628"),2,slope)
		box(Vector3(.0,2.53,.91*side),Vector3(2.22,.12,.114),HONEY,3)
	beam(Vector3(-.93,2.03,0.),Vector3(1.04,2.03,0.),.132,HONEY)
	beam(Vector3(1.02,2.03,0.),Vector3(1.02,1.67,0.),.079,IRON)
	beam(Vector3(0.,2.03,0.),Vector3(0.,1.21,0.),.043,GOLD)
	drum(Vector3.UP*1.06,.17,.221,.29,HONEY,3,7)
	drum(Vector3.UP*1.31,.225,.225,.045,IRON,0,7)
	# The low rim ends just outside both adjacent lane boundaries.
	_frontage("VillageWell",Vector3(0.,0.,15.7)).scale = Vector3(.70,.95,.86)


func _field_rows(p: Vector3, w: float, depth: float, wheat: bool) -> void:
	box(p,Vector3(w*2.,.034,depth),Color("77452e"),3)
	for i in 11:
		var q := p+Vector3((i-5)*w*.18,.031,0.)
		box(q,Vector3(.76,.16,depth-.16),Color("9b6941"),3)
		for j in 12:
			var shoot := q+Vector3(randf_between(-.22,.22),.06,(j-5.5)*depth*.078)
			if wheat:
				for k in 3:
					var stem := shoot+Vector3(k*.14,.0,.0)
					var tip := stem+Vector3(.13,randf_between(.54,1.08),.04)
					quad(stem,stem+Vector3.RIGHT*.058,tip+Vector3.RIGHT*.07,tip,GOLD,6)
					drum(tip,.094,.023,.243,Color("edbf56"),6,5)
			else:
				drum(shoot,.15,.282,.287,MOSS.lightened(randf_between(.02,.25)),5,6,.26)
				drum(shoot+Vector3.UP*.278,.29,.107,.16,MOSS.lightened(.35),5,6,.15)
	for s: float in [-1.,1.]:
		for i in 5:
			var q := p+Vector3((i-2)*w*.5,0.,s*depth*.51)
			box(q+Vector3.UP*.52,Vector3(.17,1.06,.18),OAK,3)
			if i<4:
				box(q+Vector3(w*.25,.64,.0),Vector3(w*.51,.14,.12),HONEY,3)


# The river changed course years ago. A stationary wheel, two rows of
# oak rims and the shuttered mill form one cutaway at the original door.
func _waterwheel() -> void:
	var hub := Vector3(-4.91,2.51,.875)
	var axis := Basis(Vector3.UP,-.055)
	var axle := axis.z
	var rim := Color("865230")
	var spoke := Color("774731")
	var brace := Color("443635")
	for i in 24:
		var a := axis*Basis(Vector3.BACK,.13+i*TAU/24.)
		var b := axis*Basis(Vector3.BACK,.13+(i+1)*TAU/24.)
		for side: float in [-1.,1.]:
			var center := hub+axle*(side*.432)
			var u := center+a.x*2.13
			var v := center+b.x*2.13
			beam(u,v,.258,rim if i%3 else HONEY)
			beam(u+axle*.132,v+axle*.132,.065,brace,0)
			if i%3==0:
				beam(center,u,.19,spoke)
				box(center+a.x*1.87,Vector3(.25,.27,.243),brace,0,a)
				box(u+axle*.196,Vector3(.101,.097,.079),Color("c19861"),0,a)
		if i in [4,10,17]: continue
		var q := hub+a.x*2.24
		box(q,Vector3(.475,.129,1.08),HONEY if i%3 else Color("ac7d52"),3,a)
		box(q+a.x*.223,Vector3(.061,.16,1.09),OAK,3,a)
		if i in [1,7,8,13,15,22]:
			box(q+axle*.52+a.x*.13,Vector3(.27,.159,.093),MOSS,5,a)
	for s: float in [-1.,1.]:
		var base := Vector3(-4.71+s*.82,.13,-.77)
		beam(base,hub-axle*.76,.32,OAK)
		box(base,Vector3(.59,.38,.61),STONE,1)
	beam(hub-axle*2.11,hub+axle*.64,.41,HONEY)
	for i in 8:
		var a := axis*Basis(Vector3.BACK,i*PI*.25)
		box(hub+axle*.36+a.x*.37,Vector3(.17,.32,.49),brace,0,a)
		box(hub+axle*.619+a.x*.37,Vector3.ONE*.085,GOLD,0,a)
	box(hub+axle*.653,Vector3(.35,.35,.13),IRON,0,axis)
	for i in 17:
		var bed := Vector3(-6.92+i*.26,.044,.76+.28*sin(3.66*i))
		drum(bed,.26,.156,.102+.081*sin(i),STONE.darkened(.28),1,6,.24)
	# Faded sheaf carving above the door replaces the old windmill emblem.
	var plaque := Vector3(0.,3.66,.88)
	box(plaque,Vector3(1.58,.84,.128),OAK,3,Basis(Vector3.BACK,-.067))
	for s: float in [-1.,1.]:
		beam(plaque+Vector3(s*.54,.3,.0),plaque+Vector3(s*.54,.64,-.73),.051,IRON)
		box(plaque+Vector3(.68*s,.0,.08),Vector3(.067,.64,.062),HONEY,3)
		for i in 3:
			var root := plaque+Vector3(.034*s,-.205+.148*i,.085)
			beam(root,root+Vector3(.175*s,.156,.0),.078,GOLD,0)
	beam(plaque+Vector3(.0,-.32,.1),plaque+Vector3(.0,.32,.1),.048,GOLD,0)


func _broken_roof(p: Vector3, angle: Basis, dye: Color) -> void:
	box(p-angle.y*.122,Vector3(8.46,.09,4.07),Color("2f2a2a"),3,angle)
	for i in 13:
		var origin := p+angle.x*((i-6)*.659)
		box(origin,Vector3(.119,.157,4.28),HONEY,3,angle)
		for j in 7:
			var q := origin+angle.z*((j-3)*.606)
			if Vector2i(i,j) in [Vector2i(1,3),Vector2i(2,2),Vector2i(2,3),Vector2i(2,4),Vector2i(3,3),Vector2i(8,5),Vector2i(9,4),Vector2i(9,5),Vector2i(10,0),Vector2i(11,0)]:
				box(q-angle.z*.152,Vector3(.668,.072,.09),OAK,3,angle)
				continue
			var shift := .032*sin(3.12*i+1.63*j)
			var tint := dye.lightened(.098*cos(i+1.83*j))
			box(q+angle.y*(.143+shift),Vector3(.657,.107,.624),tint,2,angle)
			if (i*7+j)%11==0:
				box(q+angle.y*.222,Vector3(.47,.046,.163),MOSS,5,angle)
	for i in 4:
		var q := p+angle*Vector3(1.44,.25+.052*i,1.1+i*.26)
		box(q,Vector3(2.14,.082,.22),HONEY if i%2 else OAK,3,angle*Basis(Vector3.UP,.08*i))


func _boarded_window(p: Vector3, side: int) -> void:
	box(p+Vector3.UP*.74,Vector3(1.65,1.67,.15),OAK,3)
	box(p+Vector3(0,.74,.114),Vector3(1.42,1.43,.105),Color("26212a"))
	for i in 3:
		box(p+Vector3((i-1)*.414,.73,.18),Vector3(.053,1.48,.072),HONEY,3)
	for i in 4:
		var q := p+Vector3(.057*sin(i),.23+.322*i,.221+i*.023)
		var slant := Basis(Vector3.BACK,.067*sin(i*4.)-.037)
		box(q,Vector3(1.84-.34*(i%2),.183,.069),HONEY.darkened(.084*i),3,slant)
		for s: float in [-1.,1.]:
			box(q+slant.x*(s*.68)+slant.z*.042,Vector3.ONE*.071,IRON)
	box(p+Vector3(0.,.72,.365),Vector3(2.182,.238,.124),Color("a17547"),3,Basis(Vector3.BACK,.6*side))
	box(p+Vector3(.0,-.112,.21),Vector3(1.92,.21,.57),STONE,1)


func _dry_bridge() -> void:
	# Stop the dry channel short of the two walkable lane boundaries.
	for i in 8:
		var bed := Vector3(.085*sin(i),.018,1.95-.607*i)
		box(bed,Vector3(2.64,.051,.619),Color("806755"),1)
		for s: float in [-1.,1.]:
			var q := bed+Vector3(s*1.372,.039,0.)
			drum(q,.396,.315,.214+.136*cos(1.71*i),STONE.darkened(.18),1,6,.19)
			drum(bed+Vector3(s*.86*sin(4.1*i),.036,-.14*s),.167,.119,.079,STONE,1,5,.21)
	var foot := Vector3(0.,.39,0.)
	for i in 13:
		if i in [3,4]: continue
		var a := PI*(i+.5)/13.
		var axis := Basis(Vector3.BACK,a)
		var q := foot+axis.x*1.37
		box(q,Vector3(.54,.337,1.26),STONE.darkened(.08*(i%3)),1,axis)
		if i%3==0:
			box(q+axis.z*.614,Vector3(.36,.13,.095),MOSS,5,axis)
	for s: float in [-1.,1.]:
		for i in 3:
			if s>0. and i>0: continue
			box(Vector3(s*1.79,.283+.513*i,.0),Vector3(.71,.498,1.35),STONE.darkened(.116*i),1)
		if s<0:
			_ivy(Vector3(-1.81,1.58,.67))
	for i in 4:
		box(Vector3(.44+.41*i,.254,.432*sin(i)),Vector3(.53,.51,.495),STONE,1,Basis(Vector3.BACK,.38*i))


func _north_hills() -> void:
	# At the highest Q setting the far ray reaches Z=-41, beyond the
	# original street. Continue the ground under the hills and both edges.
	quad(Vector3(-72,0,-19),Vector3(151,0,-19),Vector3(151,0,-58),Vector3(-72,0,-58),STONE,4)
	for side: float in [-50.,130.]:
		var x := -72. if side<0. else 151.
		var left := minf(x,side)
		var right := maxf(x,side)
		quad(Vector3(left,0,15),Vector3(right,0,15),Vector3(right,0,-19),Vector3(left,0,-19),STONE,4)
	quad(Vector3(-72,0,64),Vector3(-50,0,64),Vector3(-50,0,15),Vector3(-72,0,15),STONE,4)
	quad(Vector3(50,0,64),Vector3(151,0,64),Vector3(151,0,15),Vector3(50,0,15),STONE,4)
	flush("Hinterland")
	for strip in 6:
		var first := -65.+strip*36.
		for j in 6:
			var p := Vector3(first+j*6.,-.38,randf_between(-34.,-24.))
			var tint := Color("4e7752").lerp(Color("718136"),rng.randf())
			drum(p,randf_between(6.,9.),1.8,randf_between(2.6,5.1),tint,6,11,.16)
		for j in 18:
			var p := Vector3(first+randf_between(0.,36.),0.,randf_between(-28.,-18.6))
			var height := randf_between(2.3,5.1)
			var pine := Color("205244").lerp(Color("728347"),rng.randf())
			drum(p,.19,.12,height*.58,OAK,3,6)
			for k in 3:
				var r := height*(.37-.049*k)
				drum(p+Vector3.UP*height*(.19+.202*k),r,.037,height*.55,pine.lightened(.041*k),5,8,.16)
		flush("NorthernSlope%d"%strip)
