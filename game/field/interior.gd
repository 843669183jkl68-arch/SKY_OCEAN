extends RefCounted
## Cutaway timber rooms. The coordinate system is the field's ground plane.
## The camera looks down by 18° so the near floor must extend to z = 19.

const M := preload("res://field/interior_mesh.gd")
const FINISH := preload("res://field/interior.gdshader")
const U := Vector3.UP
const X := Vector3.RIGHT
const FRONT := Vector3.BACK
const TIMBER := "61392a"
const EDGE := "9c6037"
const BRONZE := "ce9348"
const INK := "302532"
const DARK := "39252a"
const STEEL := "758494"
const LEAF := ["58734d","8da35d","4d795e","b2b55f"]
var _random := RandomNumberGenerator.new()
var zone := 7
var pane := 0.
var _root: Node3D
var lamps: Array[OmniLight3D] = []


func finish_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	mat.set_shader_parameter("room_id",zone)
	mat.set_shader_parameter("skylight",pane)
	if zone in [9,12]:
		mat.set_shader_parameter("sunlight", Vector3(.72,.94,.91))
	elif zone == 10:
		mat.set_shader_parameter("sunlight", Vector3(.32,.47,.79))
	elif zone == 11:
		mat.set_shader_parameter("sunlight", Vector3(.92,.46,.19))
	return mat


func room(root: Node3D, index: int) -> void:
	zone = index
	_random.seed = 49238 + index
	_root = root
	pane = [0.,1.1,-1.3,8.4,7.93,0.][zone-7]
	var mat := finish_material()
	var shell := M.new()
	_floor(shell)
	_wall(shell)
	_window(shell)
	shell.finish(root,"TimberFrame",mat)
	var details := M.new()
	_rafters(details)
	_corners(details)
	details.finish(root,"Joinery",mat)
	_lights()


func _floor(m: M) -> void:
	# Offset joints. Every board is recessed over dark subflooring.
	m.box(Vector3(0,-.275,6.8),Vector3(37,.28,28.5),INK)
	var woods := ["905532","955d3d","ac7044","965831","ad7248","895237"]
	if zone == 10:
		woods = ["675455","705e57","80685b","786054","705450","7f665a"]
	elif zone == 11:
		woods = ["784028","89412a","8c4733","7a3b2c","6a3329","904c33"]
	var slabs := ["57505a","655c5b","635556","6b615d"]
	for j in 33:
		var z := -7.+(j+.5)*.83
		var cursor := -18.-_random.randf_range(0.,3.)
		while cursor < 18.:
			var w := _random.randf_range(1.4,2.6) if zone==8 else _random.randf_range(3.6,6.7)
			var colour: String = slabs[_random.randi()%slabs.size()] if zone==8 else woods[_random.randi()%woods.size()]
			m.box(Vector3(cursor+w*.5,-.098,z), Vector3(w-.019,.16,.81),colour,M.ROCK if zone==8 else M.FLOOR)
			if zone != 8 and j%2==0:
				for offset: float in [-.23,.23]:
					m.box(Vector3(cursor+.15,-.013,z+offset),Vector3(.068,.015,.064),"48332c",M.IRON)
			cursor += w
	if zone in [7,9,12]:
		var rug_colour := "863d30" if zone==7 else "195c60"
		if zone == 12:
			rug_colour = "294081"
		m.box(Vector3(0,-.005,4.),Vector3(10.,.021,8.2),rug_colour,M.RUG)
		for side: float in [-1.,1.]:
			for k in 3:
				var w := 4.9-.17*k
				var dye := "d8a453" if k!=1 else "422938"
				m.box(Vector3(w*side,.008,4.),Vector3(.09,.008,8.),dye,M.CLOTH)
				m.box(Vector3(0,.008,(w-.9)*side+4.),Vector3(w*2.,.008,.10),dye,M.CLOTH)
			for i in 77:
				m.box(Vector3((i-38)*.125,-.003,4.+4.21*side),Vector3(.059,.015,.26),"c9a566",M.CLOTH)


func _wall(m: M) -> void:
	var plaster := ["dfb57c","745c53","9eb59a","74656a","c48046","b2cebc"]
	m.box(Vector3(0,6.,-6.68),Vector3(38,14,.52),plaster[zone-7],M.PLASTER)
	if zone == 8:
		for j in 15:
			for i in 21:
				var pos := Vector3(-18.+1.8*i+.9*(j%2),.38+.77*j,-6.34)
				m.box(pos,Vector3(1.764,.739,.21),["574947","6b5350","614e48"][(i*17+j*7)%3],M.ROCK)
	else:
		for i in 51:
			m.box(Vector3((i-25)*.70,1.11,-6.22),Vector3(.678,2.34,.24),["79503a","885034","704130"][i%3],M.POST)
	for y: float in [.23,2.25,8.6,11.85]:
		m.box(Vector3(0,y,-5.99),Vector3(37,.36,.46),TIMBER,M.OAK,.065)
		m.box(Vector3(0,y+.19,-5.94),Vector3(37,.074,.54),EDGE,M.OAK,.02)
	for x: float in [-16.,-12.55,-4.67,4.67,12.55,16.]:
		m.box(Vector3(x,6.,-5.85),Vector3(.56,12.8,.7),TIMBER,M.POST,.08)
		m.box(Vector3(x-.18,6.,-5.48),Vector3(.05,12.42,.065),EDGE,M.POST)
		for y: float in [.44,2.25,8.57]:
			m.box(Vector3(x,y,-5.79),Vector3(.70,.39,.78),DARK,M.OAK,.05)
			m.peg(Vector3(x,y,-5.37),.085)
		for s: float in [-1.,1.]:
			m.beam(Vector3(x,6.05,-5.89),Vector3(x+s*2.39,8.55,-5.89),.35,.52,TIMBER,M.POST,.045)
	for side: float in [-1.,1.]:
		for z: float in [-4.,1.,6.,11.,16.]:
			m.box(Vector3(side*15.85,5.,z),Vector3(.68,10,.94),DARK,M.POST,.084)
			m.box(Vector3(side*15.85,1.,z),Vector3(.94,2.,1.12),TIMBER,M.POST,.084)
		m.box(Vector3(side*16.53,4.,5.),Vector3(.54,9.,24.),TIMBER,M.POST)


func _window(m: M) -> void:
	var ledge := 3.25 if zone != 8 else 3.88
	var height := 8.13-ledge
	var p := Vector3(pane,ledge,-5.81)
	var accent := "a46737" if zone != 9 else "487163"
	m.box(p+U*(height*.5),Vector3(4.53,height+.4,.32),DARK,M.POST,.053)
	m.box(p+U*(height*.5)+FRONT*.182,Vector3(4.1,height-.07,.06),"e9bd8a",M.WINDOW)
	for x: float in [-2.1,-1.,0.,1.,2.1]:
		m.box(p+Vector3(x,height*.5,.27),Vector3(.15 if x==0 else .11,height,.16),TIMBER,M.POST,.023)
	for y: float in [0.,height*.61,height]:
		m.box(p+Vector3(0,y,.31),Vector3(4.45,.156,.2),TIMBER,M.OAK,.031)
	m.box(p+Vector3(0,-.12,.5),Vector3(4.93,.26,.94),EDGE,M.OAK,.05)
	for s: float in [-1.,1.]:
		m.box(p+Vector3(s*2.34,height*.5,.17),Vector3(.32,height+.48,.55),accent,M.POST,.06)
		for y: float in [.08, height-.08]:
			m.peg(p+Vector3(s*2.34,y,.45),.085)
	if zone in [7,9,11,12]:
		_plant(m,p+Vector3(-1.32,0.,.58),.67)
		_bottle(m,p+Vector3(1.58,.02,.55),.69,"449f92")
		_bottle(m,p+Vector3(1.16,.02,.66),.56,"c67733")
		_curtains(m,p)


func _rafters(m: M) -> void:
	for s: float in [-1.,1.]:
		for z: float in [-4.75,.57,5.8]:
			m.beam(Vector3(15.6*s,6.8,z),Vector3(5.2*s,16.44,z),.68,.68,TIMBER,M.POST,.086)
			m.box(Vector3(13.85*s,9.12,z),Vector3(4.,.47,.6),EDGE,M.OAK,.054)
		m.box(Vector3(15.6*s,8.8,2.),Vector3(.8,.69,16.),TIMBER,M.OAK,.076)
		# The near railing leaves the centre of the floor open at all zooms.
		for i in 6:
			var x := s*(5.85+2.23*i)
			m.box(Vector3(x,1.03,14.1),Vector3(.45,2.1,.48),TIMBER,M.POST,.065)
			m.box(Vector3(x,2.12,14.1),Vector3(.58,.18,.57),EDGE,M.OAK,.056)
		m.box(Vector3(s*11.45,1.62,14.1),Vector3(11.47,.41,.54),TIMBER,M.OAK,.064)
		m.box(Vector3(s*11.45,.68,14.1),Vector3(11.47,.26,.45),DARK,M.OAK,.04)
		_lantern(m,Vector3(5.85*s,2.23,14.1),.64)
		for x in [4.67,12.55]:
			var p := Vector3(s*x,5.29,-4.8)
			m.box(p+Vector3(0,-.10,-.3),Vector3(.42,.23,1.26),TIMBER,M.OAK,.038)
			_lantern(m,p,.93)
			m.beam(p+U*1.2,p+U*3.24,.042,.046,INK,M.IRON)
		if zone == 9:
			for i in 4:
				_herbs(m,Vector3((5.37+i*.82)*s,8.47,-5.08),i%3)


func _corners(m: M) -> void:
	for s: float in [-1.,1.]:
		for p: Vector3 in [Vector3(s*13.1,0.,-3.3),Vector3(s*12.,0.,-4.9),Vector3(s*10.7,0.,13.22)]:
			_barrel(m,p,1.)
		if zone == 8:
			_bucket(m,Vector3(s*13.,1.91,-3.33))
			_bucket(m,Vector3(s*7.54,.01,13.93))
		else:
			_plant(m,Vector3(s*13.,1.91,-3.33),.92)
			_plant(m,Vector3(s*7.54,.01,13.93),1.36)
		if zone == 7:
			_household(m,s)
		elif zone == 8:
			_forge_tools(m,s)
		else:
			for i in 6:
				_herbs(m,Vector3((8.88+i*.54)*s,8.47,-5.03),i%3)
	if zone==7:
		var table := Vector3(-3.05,0.,-4.56)
		m.turn(table,[0.,.56,.16,.56,.24,.23,1.33,.14,1.6,.54],TIMBER,M.POST)
		m.turn(table,[1.6,.66,1.79,.66],EDGE,M.OAK)
		_lantern(m,table+U*1.8,.81)
		_light(table+U*2.44+FRONT*.5,3.9,1.33,"ffc583",true)
	if zone==8:
		_bucket(m,Vector3(-3.26,.0,-3.95))
		_bucket(m,Vector3(3.31,.0,-4.21))


func _bucket(m: M, p: Vector3) -> void:
	m.turn(p,[.0,.43,.88,.65,1.,.68],"56392d",M.POST,11)
	for y: float in [.14,.89]:
		var r := .51 if y<.2 else .70
		m.turn(p,[y-.064,r,y+.064,r],STEEL,M.IRON,11)
	m.turn(p,[.99,.61,1.01,.61],"201e27",M.IRON,11)
	for i in 5:
		var a := p+Vector3(-.34+.16*i,1.,.05)
		var b := a+Vector3((i-2)*.13, .72+.18*(i%3),.07)
		m.beam(a,b,.075,.09,STEEL if i%2 else EDGE,M.IRON)
		m.box(b,Vector3(.15,.20,.174),INK,M.IRON,.035)


func _curtains(m: M, sill: Vector3) -> void:
	var dyes := ["753738","a4463a","b6533a"] if zone==7 else ["17434c","275755","30756c"]
	var rail := sill + Vector3(0.,5.02,.68)
	m.box(rail, Vector3(6.86,.09,.12),BRONZE,M.BRASS)
	for s: float in [-1.,1.]:
		m.peg(rail+X*(3.45*s),.132)
		for i in 9:
			var side := (i-4.)/4.
			var wave := .12*cos(i*2.8)
			var top := rail+Vector3((2.32+side*.79)*s,0.,wave)
			var waist := rail+Vector3((2.66+side*.195)*s,-3.59,.15+wave*.28)
			var hem := rail+Vector3((2.69+side*.55)*s,-5.69+wave,.23+wave)
			var dye: String = dyes[i%3]
			m.beam(top,waist,.24,.15,dye,M.CLOTH)
			m.beam(waist,hem,.17,.14,dye,M.CLOTH)
			m.box(hem,Vector3(.16,.13,.16),BRONZE,M.CLOTH)
			m.peg(top,.061)
		var belt := rail + Vector3(2.66*s,-3.64,.13)
		m.box(belt,Vector3(.77,.16,.41),BRONZE,M.BRASS,.053)
		m.beam(belt+FRONT*.24,belt+Vector3(-.11*s,-.51,.28),.066,.066,BRONZE,M.CLOTH)
		m.turn(belt+Vector3(-.11*s,-.51,.28),[-.26,.12,.0,.04],BRONZE,M.CLOTH,7)


func _household(m: M, s: float) -> void:
	var p := Vector3(8.24*s,4.84,-5.54)
	m.box(p,Vector3(5.9,.23,1.28),EDGE,M.OAK,.048)
	for a: float in [-2.39,2.39]:
		m.beam(p+Vector3(a,-.89,-.49),p+Vector3(a,0.,.39),.169,.18,TIMBER)
	if s<0:
		for i in 7:
			var h := .76+.11*(i%3)
			var q := p+Vector3(-2.5+i*.29,.12,.13)
			m.box(q+U*h*.5,Vector3(.277,h,.64),["804529","315059","794332","883334"][i%4],M.CLOTH)
			m.box(q+Vector3(0.,.21,.33),Vector3(.254,.045,.043),BRONZE,M.BRASS)
		_plant(m,p+Vector3(1.8,.12,.18),.86)
		for i in 3:
			m.box(p+Vector3(.32,.23+i*.225,.09),Vector3(1.44,.204,.64),"8a3e2a" if i%2 else "295761",M.CLOTH,.047)
		# Two pegged field satchels under the shelf.
		for i in 2:
			var q := p+Vector3(i*1.95-.42,-1.41,-.20)
			for f: float in [-1.,1.]:
				m.beam(q+X*f*.49+U*.29,q+U*1.2,.085,.086,"8a5734")
			m.box(q,Vector3(1.36,.92,.41),"8c5231" if i==0 else "485944",M.CLOTH,.15)
			m.box(q+Vector3(0.,.16,.18),Vector3(1.31,.42,.14),TIMBER,M.CLOTH,.058)
			m.peg(q+FRONT*.28,.12)
	else:
		_plant(m,p+Vector3(-1.95,.12,.06),1.07)
		for i in 3:
			_bottle(m,p+Vector3(.78+i*.59,.13,.06),.83+.23*sin(i*2.4),["6b5334","7e3142","5b725c"][i])
		_clock(m,p+Vector3(-.24,1.55,-.24))
		for i in 3:
			_herbs(m,p+Vector3(.66+i*.71,-.12,-.20),i)


func _clock(m: M, p: Vector3) -> void:
	var out := Basis(X,PI*.5)
	m.turn(p,[0.,1.08,.31,1.09,.41,1.01],TIMBER,M.OAK,24,out)
	m.turn(p,[.41,.93,.49,.93],BRONZE,M.BRASS,24,out)
	m.turn(p,[.49,.82,.52,.82],"f0d699",M.CLOTH,24,out)
	for i in 12:
		var a := i*TAU/12.
		m.peg(p+Vector3(.67*cos(a),.67*sin(a),.52),.045,INK)
	m.beam(p+FRONT*.56,p+Vector3(-.29,.54,.56),.052,.065,INK,M.IRON)
	m.beam(p+FRONT*.56,p+Vector3(.31,.22,.56),.074,.063,INK,M.IRON)
	m.peg(p+FRONT*.62,.097)


func _forge_tools(m: M, s: float) -> void:
	var origin := Vector3(10.98*s,7.48,-5.81)
	m.box(origin,Vector3(2.73,.22,.39),TIMBER,M.OAK,.04)
	for i in 3:
		var q := origin+Vector3((i-1)*.76,0.,.24)
		m.peg(q,.08,BRONZE)
		m.beam(q,q-U*(2.73+.29*i),.13,.14,EDGE)
		m.box(q-U*.48,Vector3(.61,.33,.43),STEEL if i%2 else "43404a",M.IRON,.058)
		m.box(q-U*.49+FRONT*.22,Vector3(.075,.267,.041),BRONZE,M.BRASS)
	for row in 2:
		var q := origin-U*(4.23+row*1.14)
		for i in 11:
			var a := -2.15+.43*i
			var b := a+.45
			m.beam(q+Vector3(.59*sin(a),-.59*cos(a),.27),q+Vector3(.59*sin(b),-.59*cos(b),.27),.135,.16,"555760",M.IRON)


func _lights() -> void:
	var day := DirectionalLight3D.new()
	day.name = "WindowLight"
	day.rotation_degrees = Vector3(-48.,-31.,0.)
	day.light_color = Color(["ffe3bc","ffe3bc","e9f4ff","c7daff","ffcf92","edffff"][zone-7])
	day.light_energy = [.78,.60,.78,.54,.66,.86][zone-7]
	day.shadow_enabled = true
	day.shadow_opacity = .73
	day.directional_shadow_max_distance = 56.
	day.shadow_bias = .03
	_root.add_child(day)
	_light(Vector3(pane,5.8,-4.16),12.,2.93,["ffe0a1","ffe0a1","b6ebfd","8ac9ff","ffaf58","aff6ff"][zone-7],false)
	for s: float in [-1.,1.]:
		_light(Vector3(s*4.67,5.9,-4.),6.8,2.11,"ffae58",true)
		_light(Vector3(s*5.85,2.9,13.31),5.6,2.38,"ffae58",true)
	if zone==8:
		_light(Vector3(-7.,2.51,-.97),8.5,5.6,"ff7836",true)
	elif zone==10:
		_light(Vector3(0.,1.52,-.93),8.45,5.76,"ff7e32",true)
	elif zone==11:
		_light(Vector3(-7.93,5.82,-3.86),10.,2.48,"ffb253",false)
		_light(Vector3(.0,5.1,-2.65),6.6,1.73,"ffc676",true)


func _light(at: Vector3, radius: float, energy: float, colour: String, flutter: bool) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(colour)
	lamp.omni_range = radius
	lamp.omni_attenuation = .81
	lamp.light_energy = energy
	if not flutter:
		lamp.shadow_enabled = true
		lamp.shadow_opacity = .82
		lamp.shadow_bias = .024
	_root.add_child(lamp)
	if flutter:
		lamp.set_meta("base", energy)
		lamps.append(lamp)


func _lantern(m: M, p: Vector3, s: float) -> void:
	var axes := Basis.IDENTITY.scaled(Vector3.ONE*s)
	m.turn(p,[0.,.32,.13,.39,.20,.32,1.,.32,1.12,.39,1.38,.09],INK,M.IRON,8,axes)
	m.turn(p,[.20,.335,.27,.35,.93,.35,1.,.335],"ffb541",M.LIT,8,axes)
	for x: float in [-.249,0.,.249]:
		m.box(p+Vector3(x,.61,.36-absf(x)*.36)*s,Vector3(.038,.90,.064)*s,"77462c",M.BRASS)
	for y: float in [.27,.96]:
		m.turn(p,[y-.032,.376,y+.032,.376],BRONZE,M.BRASS,8,axes)


func _barrel(m: M, p: Vector3, s: float) -> void:
	var axes := Basis.IDENTITY.scaled(Vector3.ONE*s)
	m.turn(p,[0.,.69,.85,.81,1.87,.69],"855036",M.POST,12,axes)
	for y: float in [.23,.92,1.63]:
		var r := .84 if y==.92 else .75
		m.turn(p,[y-.07,r,y+.07,r],"50484b",M.IRON,12,axes)
	m.turn(p,[1.87,.69,1.91,.62],EDGE,M.OAK,12,axes)


func _bottle(m: M, p: Vector3, s: float, colour: String) -> void:
	var axes := Basis.IDENTITY.scaled(Vector3.ONE*s)
	m.turn(p,[0.,.182,.08,.246,.51,.24,.69,.098,.83,.092,.86,.123,.93,.12],colour,M.GLASS,8,axes)
	m.turn(p,[.913,.079,1.,.086],"bf8e57",M.OAK,8,axes)
	m.turn(p,[.23,.258,.381,.255],"e3c996",M.CLOTH,8,axes)
	m.box(p+Vector3(-.11,.47,.219)*s,Vector3(.034,.134,.023)*s,"b9e9d9",M.LIT)


func _plant(m: M, p: Vector3, s: float) -> void:
	m.turn(p,[0.,.29,.55,.43,.61,.48,.75,.46],"a24e33",M.ROCK,10,Basis.IDENTITY.scaled(Vector3.ONE*s))
	for i in 13:
		var a := i*2.40
		var v := Vector3(sin(a),0,cos(a))
		var centre := p+U*.69*s
		var tip := centre+(v*(.29+.17*(i%4))+U*(1.17-.225*(i%5)))*s
		var mid := (centre+tip)*.5+U*.22*s
		var spread := v.cross(U)*.15*s
		var c := Color(LEAF[i%4])
		m.face(centre,mid-spread,tip,mid+spread,c,M.LEAF)
		m.face(centre,mid+spread,tip,mid-spread,c,M.LEAF)
	if s>.74:
		for i in 5:
			var a := 2.4*i
			var end := p+Vector3(sin(a)*.52,1.63+.23*(i%3),cos(a)*.42)*s
			m.beam(p+U*.65*s,end,.03,.03,"40622d",M.LEAF)
			for j in 5:
				var t := j*TAU*.2
				var q := end+Vector3(sin(t)*.097,cos(t)*.097,.0)*s
				m.turn(q,[-.072*s,.04*s,0.,.084*s,.068*s,.045*s],"fdc554" if i%2 else "b9494b",M.CLOTH,5)
			m.peg(end+FRONT*.041,.07*s,"fff1ba")


func _herbs(m: M, p: Vector3, index: int) -> void:
	m.beam(p,p-U*.57,.032,.032,EDGE)
	for i in 12:
		var a := i*2.4
		var end := p+Vector3(sin(a)*.31,-1.21-.23*(i%4),cos(a)*.24)
		m.beam(p-U*.54,end,.063,.088,LEAF[i%4],M.LEAF)
		m.turn(end,[-.18,.035,.03,.108,.23,.05],["936387","a33f4d","d3ab54"][index],M.CLOTH,6)
