extends RefCounted
## The cutaway rooms and the pick-up book are native geometry. Outdoor
## architecture belongs to the landscape, never to an interior light rig.
const Land := preload("res://field/countryside.gd")
const Interior := preload("res://field/interior_village.gd")
const ROOM_LAYER := 1 << 3
const BODY_CLEARANCE := 0.56
var _zones := {}
var _zone := -1
var _props := {}
var _obstacles := {}
var _lamps := {}
var _time := 0.0


func build(parent: Node3D, _land: Land) -> void:
	var field_book := Node3D.new()
	field_book.name = "HillBook"
	parent.add_child(field_book)
	_zones[0] = field_book
	_props.wood = {"root": field_book, "zone": 0}
	_storybook()
	for zone in range(7, Land.PLATES.size()):
		var root := Node3D.new()
		root.name = "Fixtures_" + Land.PLATES[zone]
		root.hide()
		parent.add_child(root)
		_zones[zone] = root
		_obstacles[zone] = []
		var builder := Interior.new()
		builder.room(root,zone)
		for i in range(1,4):
			_prop(builder,root,zone,Land.PLATES[zone]+str(i))
		_lamps[zone] = builder.lamps


func _prop(builder: Interior, parent: Node3D, zone: int, id: String) -> void:
	var root := Node3D.new()
	root.name = id.capitalize()
	parent.add_child(root)
	var body := StaticBody3D.new()
	body.name = "Furniture"
	body.collision_layer = 0
	body.collision_mask = 0
	root.add_child(body)
	var mat := builder.finish_material()
	_props[id] = {"root":root,"zone":zone,"body":body,"materials":[mat],
		"focus":0.0,"examined":false,"flash":0.0}
	for mesh: MeshInstance3D in builder.furnish(root,id,mat):
		var bounds := mesh.transform * mesh.get_aabb()
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		var collider := CollisionShape3D.new()
		collider.name = mesh.name
		collider.shape = shape
		collider.position = bounds.get_center()
		body.add_child(collider)
		var origin := Vector2(bounds.position.x, bounds.position.z)
		_obstacles[zone].append(Rect2(origin, Vector2(bounds.size.x, bounds.size.z)))


func show_zone(zone: int) -> void:
	_zone = zone
	for z: int in _zones:
		_zones[z].visible = zone < 7 if z == 0 else z == zone
	for prop: Dictionary in _props.values():
		if prop.has("body"):
			prop.body.collision_layer = ROOM_LAYER if prop.zone == zone else 0


func room_front(room: String, x: float, half_width: float) -> float:
	# These rooms face the camera. The walkable floor is in front of the
	# nearest projecting part, including table tops, books and raised racks.
	var z := -2.7
	for rect: Rect2 in _obstacles[Land.PLATES.find(room)]:
		var dx := absf(x - clampf(x, rect.position.x, rect.end.x))
		var shoulder := maxf(0.10, BODY_CLEARANCE - dx * 0.55)
		# The entire walk/run silhouette must clear the edge, even mid-stride.
		var taper := smoothstep(half_width, half_width + 0.8, dx)
		z = maxf(z, lerpf(rect.end.y + shoulder, -2.7, taper))
	return z


func _storybook() -> void:
	var book := Node3D.new()
	_props.wood.root.add_child(book)
	book.position = Vector3(3.05, 0.075, 2.9)
	book.rotation.y = -0.31
	for row in [
		[Vector3.ZERO, Vector3(0.73, 0.05, 0.98), "41251f"],
		[Vector3(0, 0.09, 0), Vector3(0.65, 0.15, 0.92), "e5bc78"],
		[Vector3(0, 0.17, 0), Vector3(0.73, 0.055, 0.98), "82412d"],
		[Vector3(-0.32, 0.1, 0), Vector3(0.12, 0.2, 0.98), "553020"],
		[Vector3(0.04, 0.202, 0), Vector3(0.38, 0.01, 0.56), "e9ab42"],
		[Vector3(0.04, 0.209, 0), Vector3(0.32, 0.01, 0.48), "345264"],
		[Vector3(0.14, 0.07, 0.53), Vector3(0.065, 0.014, 0.28), "b72e24"],
	]:
		var mesh := BoxMesh.new()
		mesh.size = row[1]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(row[2])
		mesh.material = mat
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = row[0]
		book.add_child(node)


func animate(dt: float, focus: String, inspected: Dictionary) -> void:
	_time += dt
	if not _lamps.has(_zone):
		return
	var i := 0
	for lamp: OmniLight3D in _lamps[_zone]:
		var amount := 1. + .054*sin(_time*5.39+i*2.107)+.06*sin(_time*7.1+i*4.29)
		lamp.light_energy = float(lamp.get_meta("base")) * amount
		i += 1
	for id: String in _props:
		var item: Dictionary = _props[id]
		if item.zone != _zone:
			continue
		if inspected.get(id,false) and not item.examined:
			item.examined = true
			item.flash = 1.
		item.flash = move_toward(item.flash, 0., dt*1.7)
		var selected: bool = id == focus and not item.examined
		item.focus = move_toward(item.focus, 1. if selected else 0., dt*3.4)
		for material: ShaderMaterial in item.materials:
			material.set_shader_parameter("response",item.focus)
			material.set_shader_parameter("flash",item.flash)
