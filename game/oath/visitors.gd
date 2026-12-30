extends RefCounted
## A temporary scene at the inn. The front edge ends before the road (z=16.6),
## leaving the interaction point and the east alley clear of all geometry.
const STABLE := Vector2(21,18)
const Field := preload("res://field.gd")
const Masonry := preload("res://field/masonry.gd")
const Actors := preload("res://actors.gd")
const People := preload("res://field/people.gd")
const BRUSH := preload("res://art/poses/edgar_walk.png")
const OAK := Color("633923")
const PLANK := Color("996238")
const IRON := Color("38353b")
const BRASS := Color("eab55d")
const BLUE := Color("274265")
const BAY := Color("82472a")
const DARK := Color("341f20")
var site: Node3D
var squire: Node3D
var sign: MeshInstance3D
var timbers: Masonry
var groom: Sprite3D
var lantern: OmniLight3D


func sync(app) -> void:
	if not is_instance_valid(app.field) or not app.chapter or not app.chapter.oath or app.chapter.oath.act_index!=20 or app.chapter.v.get("search_departed",false):
		dispose()
		return
	var field: Field = app.field
	if is_instance_valid(site) and site.get_parent()!=field: dispose()
	if not is_instance_valid(site): _build(field)
	var p := field._position()
	# Follow the outdoor facades' cutaway when seen from behind the row.
	site.visible = field.room.is_empty() and (p.y>16.1 or (absf(p.x-STABLE.x)>3.5 and p.y>7.75))
	if not site.visible: return
	var t: float = field._time
	sign.visible = not field.scenery_only and not app.chapter.v.get("events",{}).has("stable") and app.mode=="walk"
	sign.position.y = 3.03+.065*sin(3.*t)
	var frame: int = [0,1,2,3,0,0][int(t*6.)%6]
	groom.region_rect.position.x = 192.*frame
	lantern.light_energy = .52+.07*sin(8.*t)


func dispose() -> void:
	if is_instance_valid(site):
		var field := site.get_parent() as Field
		if is_instance_valid(field) and is_instance_valid(squire): field._cast.erase(squire)
		site.hide()
		site.queue_free()
	site = null
	squire = null
	sign = null
	timbers = null
	groom = null
	lantern = null


func _build(field: Field) -> void:
	site = Node3D.new()
	site.name = "Stable"
	field.add_child(site)
	timbers = Masonry.new()
	site.add_child(timbers)
	timbers.position = Vector3(20.84,0,14.68)
	timbers.begin()
	timbers.paint.set_shader_parameter("stone",preload("res://art/folio/masonry.jpg"))
	timbers.paint.set_shader_parameter("shingles",preload("res://art/folio/roof.jpg"))
	timbers.paint.set_shader_parameter("road",preload("res://art/folio/lane.jpg"))
	timbers.paint.set_shader_parameter("turf",preload("res://art/folio/turf.jpg"))
	_shelter()
	_horse()
	timbers.flush("TackAndHorse")
	_groom(field)


func _shelter() -> void:
	var m := timbers
	# Lean-to built against the inn, half-height sides and a sloped roof.
	for side: float in [-1.,1.]:
		for end: float in [-1.,1.]:
			var base := Vector3(side*1.46,0.,end*1.05-.48)
			m.drum(base,.213,.178,.38,Color("928478"),1,7)
			m.box(base+Vector3.UP*1.63,Vector3(.185,3.25-.29*end,.185),OAK,3)
			for height: float in [.42,2.75]:
				m.box(base+Vector3.UP*height,Vector3(.22,.12,.22),IRON)
			m.beam(base+Vector3.UP*2.48,base+Vector3(-side*.54,3.07,0.),.12,PLANK)
		for k in 3:
			m.box(Vector3(side*1.46,.47+.33*k,-.42),Vector3(.093,.18,2.08),PLANK,3)
	for i in 16:
		m.box(Vector3((i-7.5)*.18,1.73,-1.55),Vector3(.165,3.44,.127),OAK.lightened(.045*(i%3)),3)
	m.box(Vector3(0.,3.14,.59),Vector3(3.26,.22,.2),PLANK,3)
	var slope := Basis(Vector3.RIGHT,.28)
	m.box(Vector3(0.,3.51,-.49),Vector3(3.52,.17,2.99),Color("485674"),2,slope)
	for i in 7:
		m.box(Vector3((i-3)*.546,3.61,-.49),Vector3(.07,.057,3.02),BLUE,2,slope)
	m.box(Vector3(0.,3.13,.973),Vector3(3.54,.126,.121),OAK,3)
	# Bran bucket, water trough and straw stems.
	var p := Vector3(-.08,.0,1.22)
	m.drum(p,.24,.343,.51,PLANK,3)
	for y: float in [.09,.445]: m.drum(p+Vector3.UP*y,.257+y*.2,.261+y*.2,.047,IRON)
	m.drum(p+Vector3.UP*.51,.287,.279,.02,Color("73b0af"),0)
	p = Vector3(1.03,.37,1.16)
	m.box(p,Vector3(.78,.64,.55),OAK,3)
	for i in 5:
		m.box(p+Vector3(.164*(i-2),0,.28),Vector3(.146,.63,.05),PLANK,3)
	for i in 38:
		var stem := p+Vector3(m.randf_between(-.32,.32),.27,m.randf_between(-.22,.22))
		m.beam(stem,stem+Vector3(m.randf_between(-.1,.1),m.randf_between(.14,.37),.03),.035,BRASS.lightened(m.randf_between(0,.24)))
	for y: float in [.17,.58]:
		m.box(Vector3(p.x,y,p.z+.32),Vector3(.84,.055,.067),IRON)
	var light := Vector3(-1.37,2.35,.95)
	m.beam(light,light+Vector3.UP*.81,.047,IRON)
	m.drum(light,.127,.119,.28,Color("ffcb6c"),0,6)
	m.drum(light,.171,.166,.052,IRON,0,6)
	m.drum(light+Vector3.UP*.29,.175,.042,.12,OAK,0,6)
	lantern = OmniLight3D.new()
	m.add_child(lantern)
	lantern.position = light+Vector3(.11,.08,.15)
	lantern.omni_range = 2.74
	lantern.light_color = Color("ffb557")
	var badge := Sprite3D.new()
	badge.texture = People.insignia()
	badge.pixel_size = .52/badge.texture.get_width()
	badge.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	badge.position = Vector3(-.75,2.94,1.06)
	m.add_child(badge)


# Small faceted forms share the same street surface as the woodwork.
func _shape(center: Vector3, radii: Vector3, color: Color, angle := 0., pitch := 0.) -> void:
	var axis := Basis(Vector3.RIGHT,pitch) * Basis(Vector3.BACK,angle)
	var ring := PackedVector3Array()
	for j in 7:
		var phi := (j/6.-.5)*PI
		var row := PackedVector3Array()
		for i in 11:
			var a := i*TAU/10.
			var vertex := Vector3(cos(a)*cos(phi),sin(phi),sin(a)*cos(phi))*radii
			row.append(center+axis*vertex)
			if j>0 and i>0:
				timbers.quad(ring[i-1],row[i-1],row[i],ring[i],color,0)
		ring = row


func _horse() -> void:
	var m := timbers
	var hide := BAY.lightened(.055)
	for end: float in [-1.,1.]:
		for side: float in [-1.,1.]:
			var hip := Vector3(end*.72,1.22,side*.24)
			var knee := hip+Vector3(.1*end,.0,0.)-Vector3.UP*.61
			var foot := knee+Vector3(.13*side,-.5,0.)
			m.beam(hip,knee,.216,BAY,0)
			_shape(knee,Vector3(.122,.141,.123),BAY.darkened(.17))
			m.beam(knee,foot,.144,DARK,0)
			m.drum(foot-Vector3.UP*.09,.136,.108,.164,IRON,0,7)
		_shape(Vector3(end*.68,1.37,0.),Vector3(.413,.507,.433),BAY)
	_shape(Vector3(.01,1.409,.0),Vector3(.964,.463,.435),hide)
	# Lower the muzzle towards the hay, clear of the speech balloon.
	_shape(Vector3(.83,1.526,.358),Vector3(.295,.612,.31),BAY,-.32,1.12)
	_shape(Vector3(1.065,1.41,.96),Vector3(.238,.435,.22),hide,.33,-.51)
	_shape(Vector3(1.176,1.09,1.143),Vector3(.168,.193,.186),DARK,.33,-.51)
	for side: float in [-1.,1.]:
		m.drum(Vector3(.98+side*.124,1.708,.845),.077,.012,.194,DARK,0,6)
		var eye := Vector3(1.06+side*.166,1.507,1.067)
		_shape(eye,Vector3(.04,.054,.036),IRON)
		_shape(eye+Vector3(.006,.016,.032),Vector3(.013,.013,.012),Color.WHITE)
	for i in 8:
		var root := Vector3(.53+.049*i,1.837+.078*sin(i*.46),.106*i)
		_shape(root,Vector3(.112,.128,.14),DARK,-.37)
	m.beam(Vector3(-.9,1.67,.04),Vector3(-1.24,1.13,.05),.18,DARK,0)
	m.beam(Vector3(-1.24,1.18,.05),Vector3(-1.21,.48,.1),.2,DARK,0)
	# Saddle blanket, stirrup and brass-trimmed bridle.
	_shape(Vector3(-.104,1.721,.0),Vector3(.638,.234,.49),BLUE)
	m.box(Vector3(-.1,1.475,.422),Vector3(1.013,.49,.083),BLUE)
	m.box(Vector3(-.1,1.238,.472),Vector3(.995,.042,.026),BRASS)
	m.box(Vector3(-.08,1.615,.49),Vector3(.084,.584,.042),OAK)
	_shape(Vector3(-.12,1.9,.023),Vector3(.48,.139,.407),OAK)
	m.beam(Vector3(-.08,1.4,.51),Vector3(-.08,1.06,.51),.044,IRON)
	m.box(Vector3(-.08,1.06,.51),Vector3(.15,.066,.081),BRASS)
	var bit := Vector3(.97,1.238,1.124)
	m.beam(bit,Vector3(.785,1.683,.898),.045,OAK)
	m.beam(bit,Vector3(.546,1.42,.763),.036,DARK)
	m.beam(Vector3(.546,1.42,.763),Vector3(.36,1.91,.412),.038,DARK)
	m.beam(Vector3(1.01,1.239,1.22),Vector3(1.345,1.239,1.216),.044,OAK)
	_shape(bit,Vector3(.074,.074,.04),BRASS)


func _groom(field: Field) -> void:
	squire = Node3D.new()
	squire.name = "埃德加"
	# Stand at the near flank, leaving the horse's head and the road clear.
	squire.position = Vector3(STABLE.x-1.01,.0,16.19)
	site.add_child(squire)
	field._cast.append(squire)
	# Full-body brushing cycle. The stable and horse stay in world space.
	groom = Sprite3D.new()
	groom.name = "Body"
	groom.texture = BRUSH
	groom.region_enabled = true
	groom.region_rect = Rect2(0,0,192,128)
	groom.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	groom.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	groom.pixel_size = 1.9/85.
	groom.position = Vector3(0,63.*groom.pixel_size,.108)
	squire.add_child(groom)
	squire.add_child(Actors._contact_shadow(.88))
	sign = field._land.make_sign(squire,1)
	sign.position = Vector3(0.,3.03,.09)
