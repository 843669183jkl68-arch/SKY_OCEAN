extends Node3D
## Each street section is baked once into one static draw surface.
## Coordinates are in field units. UV.x selects a surface treatment.

var rng := RandomNumberGenerator.new()
var surface := SurfaceTool.new()
var paint := ShaderMaterial.new()
var batches := 0

func begin() -> void:
	rng.seed = 93116
	paint.shader = preload("res://field/stonework.gdshader")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func flush(label: String) -> void:
	var model := MeshInstance3D.new()
	model.name = label
	model.mesh = surface.commit()
	model.material_override = paint
	add_child(model)
	batches += 1
	surface.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func randf_between(lo: float, hi: float) -> float:
	return rng.randf_range(lo,hi)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3, color: Color, kind: int) -> void:
	surface.set_normal((b-a).cross(c-a).normalized())
	surface.set_color(color.srgb_to_linear())
	surface.set_uv(Vector2(kind,0))
	for v: Vector3 in [a,c,b,a,d,c]:
		surface.add_vertex(v)

func box(p: Vector3, size: Vector3, shade: Color, k:=0, basis3:=Basis.IDENTITY) -> void:
	var x := basis3.x*size.x*.5
	var y := basis3.y*size.y*.5
	var z := basis3.z*size.z*.5
	quad(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,shade,k)
	quad(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,shade,k)
	quad(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,shade,k)
	quad(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,shade,k)
	quad(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,shade,k)
	quad(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,shade,k)

func beam(a: Vector3, b: Vector3, w: float, color: Color, k:=3) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.z)<.94 else Vector3.RIGHT).normalized()
	box((a+b)*.5,Vector3(w,a.distance_to(b),w),color,k,Basis(side,axis,side.cross(axis)))

func drum(p: Vector3, low: float, high: float, h: float, color: Color, k:=1, steps:=12, jag:=0.) -> void:
	var last := Vector3.RIGHT
	var first := Vector3.RIGHT
	var top := p+Vector3.UP*h
	for i in range(1,steps+1):
		var angle := i*TAU/steps
		var rim := first if i==steps else Vector3(cos(angle),0,sin(angle))*(1.+randf_between(-jag,jag))
		quad(p+low*rim,p+low*last,top+high*last,top+high*rim,color,k)
		if high>.001:
			quad(top,top+high*rim,top+high*last,top,color.lightened(.055),k)
		last=rim

func arch(p: Vector3,r: float,w: float,depth: float,shade: Color,steps:=15) -> void:
	for i in steps:
		var a := (i+.5)*PI/steps
		var at := p+Vector3(cos(a),sin(a),0)*(r+w*.5)
		var stone := shade.lightened(.09 if i%2 else .01)
		box(at,Vector3(w,(r+w*.5)*PI/steps*.97,depth),stone,0,Basis(Vector3.BACK,a))
