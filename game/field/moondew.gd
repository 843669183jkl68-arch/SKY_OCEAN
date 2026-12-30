extends Node3D
## Two sprigs, each cut above its basal pair of leaves (script lines 715–716).

const FLOWER := preload("res://field/moondew.gdshader")
const BASES := [Vector3(-0.29, 0, -0.08), Vector3(0.44, 0, 0.18)]
const HEIGHTS := [1.28, 0.89]
const DURATION := 1.36

var glints := Node3D.new()
var picker := Vector3.ZERO
var _target := Vector3.ZERO
var _stems: Array[MeshInstance3D] = []
var _roots: Array[MeshInstance3D] = []
var _flecks: Array[MeshInstance3D] = []
var _clock := 0.0
var _elapsed := -1.0
var _pitch := 0.0
var _paint := StandardMaterial3D.new()


func build(pitch: float) -> void:
	name = "Moondew"
	_pitch = pitch
	glints.name = "Dew"
	add_child(glints)
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_shadow(Vector3(0.05, 0.012, 0.0), 2.45, 0.62)
	_shadow(Vector3(0.35, 0.01, 0.09), 2.96, 0.32)
	_rocks()
	var texture := load("res://art/moondew.png") as Texture2D
	for i in BASES.size():
		var height: float = HEIGHTS[i]
		var size := Vector2(height * texture.get_width() / texture.get_height(), height)
		var quad := QuadMesh.new()
		quad.size = size
		quad.center_offset = Vector3.UP * height * 0.41
		var mat := ShaderMaterial.new()
		mat.shader = FLOWER
		mat.render_priority = i + 1
		mat.set_shader_parameter("sprig", texture)
		mat.set_shader_parameter("grid", (size * 47.0).round())
		mat.set_shader_parameter("phase", float(i) * 2.7)
		mat.set_shader_parameter("mirrored", i == 1)
		quad.material = mat
		var sprig := _mesh(self, quad)
		sprig.position = BASES[i] + Vector3.UP * 0.10
		sprig.rotation.x = pitch
		_stems.append(sprig)
		var root := _mesh(self, _leaves(height))
		root.position = BASES[i]
		_roots.append(root)
	var spark := _spark()
	var petal := _petal()
	for i in 6:
		var glint := _mesh(glints, spark)
		glint.rotation.x = pitch
		glint.scale = Vector3.ONE * 0.001
	for i in 24:
		var flake := _mesh(self, spark if i % 3 == 0 else petal)
		flake.hide()
		_flecks.append(flake)


func _mesh(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece


func _shadow(p: Vector3, width: float, opacity: float) -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.09, 0.11, 0.08, opacity), Color(0.09, 0.11, 0.08, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = grad
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.50, 0.50)
	texture.fill_to = Vector2(1, 0.50)
	var shade := Sprite3D.new()
	shade.texture = texture
	shade.pixel_size = width / texture.get_width()
	shade.scale.y = 0.67
	shade.rotation.x = -PI / 2.0
	shade.position = p
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)


func _tri(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	t.set_color(color)
	t.add_vertex(a)
	t.add_vertex(b)
	t.add_vertex(c)


func _surface() -> SurfaceTool:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_material(_paint)
	return t


func _rocks() -> void:
	var t := _surface()
	for i in 7:
		var center := Vector3(0.93 * cos(i * 2.4), 0, 0.43 * sin(i * 2.4) - 0.19)
		var radius := 0.13 + 0.055 * (i % 3)
		var crown := center + Vector3(-radius * 0.24, radius * 0.83, 0)
		for n in 6:
			var a := n * TAU / 6.0 + i
			var b := a + TAU / 6.0
			var v := center + radius * Vector3(cos(a), 0, sin(a) * 0.81)
			var w := center + radius * Vector3(cos(b), 0, sin(b) * 0.81)
			var tint := Color("575c4b").lerp(Color("d2c9a1"), 0.45 - 0.4 * cos(a))
			_tri(t, v, w, crown, tint)
	_mesh(self, t.commit())


func _leaves(height: float) -> ArrayMesh:
	var t := _surface()
	var root := Vector3(0, 0.09, 0)
	for side: int in [-1, 1]:
		var ridge := root + Vector3(side * 0.19, 0.22, 0.10) * height
		var tip := root + Vector3(side * 0.43, 0.06, 0.24) * height
		var upper := ridge + Vector3(0.0, 0.052, -0.14) * height
		var lower := ridge + Vector3(0.0, -0.13, 0.12) * height
		_tri(t, root, lower, ridge, Color("174337"))
		_tri(t, ridge, lower, tip, Color("31705a"))
		_tri(t, root, ridge, upper, Color("347754"))
		_tri(t, upper, ridge, tip, Color("83af66"))
		var vein := ridge + Vector3(0, 0.018, 0.016)
		_tri(t, tip, vein, ridge, Color("e1dc92"))
		_tri(t, root, vein, ridge, Color("afc372"))
		# Silver markings at the fold, still visible after the harvest.
		var spot := ridge.lerp(lower, 0.46) + Vector3.BACK * 0.01
		_tri(t, spot, spot + Vector3(0.05, 0.01, 0.0), spot + Vector3(0.018, 0.048, 0.0), Color("c5f4df"))
		var base := Vector3(side * 0.042, 0.028, 0.06)
		var stem := Vector3(side * 0.028, 0.26, 0.04)
		_tri(t, base, stem, Vector3(0, 0.24, 0.09), Color("789949"))
		_tri(t, base, -Vector3.RIGHT * base.x + Vector3(0, 0.03, 0), stem, Color("4b7139"))
	_tri(t, Vector3(-0.03, 0.26, 0.04), Vector3(0.03, 0.26, 0.04), Vector3(0, 0.24, 0.09), Color("fff0bd"))
	return t.commit()


func _spark() -> ArrayMesh:
	var t := _surface()
	for i in 4:
		var tip := Vector3.UP.rotated(Vector3.BACK, i * PI / 2)
		var base := tip.cross(Vector3.BACK) * 0.16
		_tri(t, base, -base, tip, Color("fff8cc"))
	return t.commit()


func _petal() -> ArrayMesh:
	var t := _surface()
	var tip := Vector3(0, 0.78, 0)
	var base := Vector3(0, -0.54, 0.07)
	var ridge := Vector3(0, 0.17, 0.24)
	for side: int in [-1, 1]:
		var edge := Vector3(0.40 * side, 0.26, 0)
		_tri(t, base, ridge, edge, Color("79b9d6") if side == 1 else Color("c0eaff"))
		_tri(t, ridge, tip, edge, Color("fffbe5"))
	return t.commit()


func harvest() -> void:
	if _elapsed >= 0.0:
		return
	glints.hide()
	_elapsed = 0.0
	_target = picker + Vector3(0, 1.37, 0.36)


func animate(delta: float) -> void:
	if _elapsed >= DURATION:
		return
	if _elapsed >= 0.0:
		_elapsed = minf(DURATION, _elapsed + delta)
	elif not visible or not glints.visible:
		return
	_clock += delta
	var focus := 1.0 - smoothstep(1.95, 3.75, picker.length())
	for i in _stems.size():
		var sprig := _stems[i]
		var mat := sprig.get_active_material(0) as ShaderMaterial
		mat.set_shader_parameter("focus", focus)
		mat.set_shader_parameter("breeze", sin(_clock * 1.87 + 1.42 * i))
		if _elapsed < 0.0:
			continue
		var age := maxf(0.0, _elapsed - i * 0.14)
		var progress := smoothstep(0.09, 0.76, age)
		var start: Vector3 = BASES[i] + Vector3.UP * 0.10
		sprig.position = start.lerp(_target, progress) + Vector3.UP * 0.65 * sin(PI * progress)
		sprig.rotation.z = (0.38 if i == 0 else -0.33) * sin(PI * progress)
		sprig.scale = Vector3.ONE * maxf(0.001, 1.0 - progress)
		sprig.visible = progress < 1.0
		mat.set_shader_parameter("cut", smoothstep(0.0, 0.18, age))
		_roots[i].rotation.z = 0.24 * sin(29.0 * age) * exp(-5.0 * age)
	if _elapsed < 0.0:
		for i in glints.get_child_count():
			var spark := glints.get_child(i) as MeshInstance3D
			var angle := _clock * 1.46 + i * 4.2
			var pulse := pow(maxf(0.0, sin(2.0 * angle)), 6)
			spark.position = BASES[i % 2] + Vector3(0.55 * cos(angle), 0.83 + 0.40 * sin(angle), 0.3)
			spark.scale = Vector3.ONE * (0.001 + pulse * (0.075 + 0.053 * focus))
		return
	for i in _flecks.size():
		var petal := _flecks[i]
		var t := _elapsed - 0.1 - 0.14 * (i % 2) - 0.018 * (i % 6)
		var angle := i * 2.40
		var altitude := 0.85 + t * (2.9 + 0.8 * sin(angle)) - 4.9 * t * t
		petal.visible = t >= 0 and altitude > 0 and t < 1.0
		if not petal.visible:
			continue
		petal.position = BASES[i % 2] + Vector3(t * 1.68 * cos(angle), altitude, 0.28 + t * sin(angle))
		petal.rotation = Vector3(_pitch + t * 6.2, 0.32 * cos(angle), angle + t * 5.5)
		petal.scale = Vector3.ONE * (0.106 + 0.024 * cos(angle)) * maxf(0.01, 1.0 - smoothstep(0.36, 1.0, t))
