extends RefCounted
## Outdoor street and cutaway rooms share world-space actor anchors.
const PLATES := ["hamlet", "smith", "gate", "meadow", "grove", "beacon",
	"quay", "home", "workshop", "apothecary", "mill", "inn", "shop"]
const CUTS := [12.45, 28.55, 42.0, 63.5, 83.5]
const HEIGHT := 18.6
const WIDTH := HEIGHT * 16.0 / 9.0
const PITCH := 24.0
const OUTSIDE_PITCH := 34.0
const CURTAIN_TIME := 0.16

var zone := -1
var _street := preload("res://field/white_sail.gd").new()
var _birds := Node3D.new()
var _patch := preload("res://field/moondew.gd").new()
# Only this child controls interaction. Cut stems and petals outlive the prompt.
var herb: Node3D = _patch.glints
var _camera: Camera3D
var _air := ShaderMaterial.new()
var _dim := 0.0
var _x := 0.0
var _y := 0.0
var _z := 0.0
var _flight := 4.0


static func region(x: float) -> int:
	if x < -6.0:
		return PLATES.find("quay")
	for i in CUTS.size():
		if x < CUTS[i]:
			return i
	return CUTS.size()


func build(root: Node3D, camera: Camera3D) -> void:
	_camera = camera
	_camera.rotation_degrees = Vector3(-OUTSIDE_PITCH, 0, 0)
	root.add_child(_street)
	_street.build(camera)
	_air.shader = preload("res://field/atmosphere.gdshader")
	_air.render_priority = 125
	_panel(_camera, _air, -2.0, Vector2(WIDTH, HEIGHT)).name = "Sunlight"
	root.add_child(_patch)
	_patch.position = Vector3(45.0, 0.0, 2.25)
	_patch.build(deg_to_rad(-OUTSIDE_PITCH))
	root.add_child(_birds)
	_birds.hide()
	for i in 12:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://field/flock.gdshader")
		mat.set_shader_parameter("seed", float(i))
		var size := 0.50 + 0.105 * (i % 5)
		_panel(_birds, mat, 0, Vector2(size, size)).rotation.x = deg_to_rad(-OUTSIDE_PITCH)


func _panel(parent: Node3D, material: Material, depth: float, size: Vector2) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = material
	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.position.z = depth
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)
	return panel


func make_marker(parent: Node3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://field/mark.gdshader")
	mat.render_priority = 3
	_panel(parent, mat, 0, Vector2(0.98, 0.98)).rotation.x = deg_to_rad(-PITCH)


func make_sign(parent: Node3D, kind: int) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://field/sign.gdshader")
	mat.set_shader_parameter("kind", kind)
	mat.render_priority = 4
	var sign := _panel(parent, mat, 0, Vector2(0.91, 0.91))
	sign.rotation.x = deg_to_rad(-PITCH)
	return sign


func _set_zone(index: int) -> void:
	zone = index
	_patch.visible = index == 3
	_street.visible = index < 7
	_camera.rotation_degrees.x = -OUTSIDE_PITCH if index < 7 else -PITCH
	_camera.attributes = _street.focus if index < 7 else null
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE if index < 7 else Camera3D.PROJECTION_ORTHOGONAL
	_air.set_shader_parameter("grove", index == 4)
	_air.set_shader_parameter("tower", index == 5)
	_air.set_shader_parameter("interior", index >= 7)


func startle_birds() -> void:
	_flight = 0.0
	animate(0.0)


func harvest() -> void:
	_patch.harvest()


func animate(delta: float) -> void:
	_patch.animate(delta)
	if _flight >= 4.0:
		return
	_flight += delta
	_birds.visible = zone == 5 and _flight < 4.0
	for i in _birds.get_child_count():
		var t := _flight - 0.043 * i
		var bird := _birds.get_child(i) as MeshInstance3D
		bird.visible = t >= 0.0
		var x := 94.0 + sin(19.0 * i) * 2.9 - t * (3.3 + 0.29 * (i % 6))
		var h := 1.86 + (0.73 * cos(7.1 * i)) + t * (2.0 + (i % 4) * 0.43)
		bird.position = Vector3(x, h + 0.095 * sin(13 * t + i), -5.3 - t)


func track(p: Vector2, zoom: float, delta: float, room: String = "", fade_in := false) -> void:
	_patch.picker = Vector3(p.x, 0.0, p.y) - _patch.position
	var instant := delta <= 0.0 or zone < 0
	var next := region(p.x) if room.is_empty() else PLATES.find(room)
	if instant:
		_dim = 1.0 if fade_in else 0.0
		_set_zone(next)
	elif zone != next and zone < 7 and next < 7:
		_set_zone(next)
		_dim = maxf(_dim - delta / CURTAIN_TIME, 0.0)
	elif zone != next:
		_dim = minf(_dim + delta / CURTAIN_TIME, 1.0)
		if _dim >= 1.0:
			_set_zone(next)
			instant = true
	else:
		_dim = maxf(_dim - delta / CURTAIN_TIME, 0.0)
	var outside := zone < 7
	# Field keeps its original Q/E range. A wider overview is the default,
	# with the same close-up stop and room edges inside the timber shell.
	if outside:
		zoom += 2.88*smoothstep(9.65,12.,zoom)
	else:
		zoom += 1.7*smoothstep(9.65,14.15,zoom)-1.25*smoothstep(14.15,17.15,zoom)
	var limit := (HEIGHT - zoom) * .5
	var desired_x := clampf(p.x+.42,-24.,103.) if outside else limit*1.7778*tanh((p.x+.42)/(limit*1.7778))
	var target_height := zoom*.131 if outside else zoom*.164 - p.y*.13
	var weight := 1. if instant else 1.-exp(-delta*10.5)
	_x = lerpf(_x,desired_x,weight)
	_y = lerpf(_y,target_height,weight)
	_z = lerpf(_z,p.y,weight) if outside else 0.
	_camera.size = zoom
	var force := maxf(0.,1.-_flight/.86)
	var cx := _x + force*.10*sin(_flight*81.)
	var cy := _y + force*.14*sin(_flight*65.)
	var distance := 38. if outside else 28.
	if outside:
		_camera.fov = rad_to_deg(2.*atan(zoom*.5/distance))
	_camera.position = Vector3(cx,0,_z) + _camera.basis.y*cy + _camera.basis.z*distance
	if outside: _street.follow(_camera,0. if instant else delta)
	var film := _camera.get_node("Sunlight") as MeshInstance3D
	if outside:
		var span := zoom*2./distance
		film.scale = Vector3.ONE*span/HEIGHT*1.01
	else:
		film.scale = Vector3.ONE
	_air.set_shader_parameter("offset", Vector2(cx/WIDTH,(-cy+_z*.12)/HEIGHT))
	_air.set_shader_parameter("curtain", smoothstep(0.0, 1.0, _dim))
