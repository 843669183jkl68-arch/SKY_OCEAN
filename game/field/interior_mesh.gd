extends RefCounted
## One indexed mesh per piece of joinery. Parts are authored directly in
## room space so the resulting bounds double as the contact geometry.

enum { OAK, POST, ROCK, CLOTH, IRON, BRASS, GLASS, LIT, EMBER, WINDOW, RUG, QUILT, LEAF, FLOOR, PLASTER, FLAME }
var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _uv := PackedVector2Array()
var _indices := PackedInt32Array()


func finish(root: Node3D, label: String, mat: ShaderMaterial) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	root.add_child(piece)
	return piece


func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, pigment: Color, kind: int) -> void:
	var k := _positions.size()
	var normal := (b-a).cross(d-a).normalized()
	var code := Vector2(float(kind), 0.)
	for p: Vector3 in [a,b,c,d]:
		_positions.append(p)
		_normals.append(normal)
		_colours.append(pigment)
		_uv.append(code)
	if c == d:
		_indices.append_array(PackedInt32Array([k,k+2,k+1]))
	else:
		_indices.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))


func box(p: Vector3, size: Vector3, colour: String, kind := OAK, bevel := 0., basis := Basis.IDENTITY) -> void:
	var h := size * .5
	var r := minf(bevel, minf(minf(h.x,h.y),h.z) * .75)
	var col := Color(colour)
	var x := basis.x*h.x
	var y := basis.y*h.y
	var z := basis.z*h.z
	if r <= .001:
		face(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,col,kind)
		face(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,col,kind)
		face(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,col,kind)
		face(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,col,kind)
		face(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,col,kind)
		face(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,col,kind)
		return
	# Eight-sided stock with a planed bevel around both ends.
	var sides := PackedVector3Array()
	var cap := PackedVector3Array()
	for v: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		var first := Vector3((h.x-r)*v.x,0,h.z*v.y)
		var second := Vector3(h.x*v.x,0,(h.z-r)*v.y)
		var corner := basis*Vector3((h.x-r)*v.x,0,(h.z-r)*v.y)
		for q: Vector3 in ([first,second] if v.x*v.y>0 else [second,first]):
			sides.append(basis*q)
			cap.append(corner.lerp(basis*q,.14))
	var mid := y-basis.y*r
	for i in 8:
		var j := (i+1)%8
		var a := sides[i]
		var b := sides[j]
		face(p+a-mid,p+b-mid,p+b+mid,p+a+mid,col,kind)
		face(p+a+mid,p+b+mid,p+cap[j]+y,p+cap[i]+y,col,kind)
		face(p+cap[i]-y,p+cap[j]-y,p+b-mid,p+a-mid,col,kind)
		face(p+y,p+cap[i]+y,p+cap[j]+y,p+cap[j]+y,col,kind)
		face(p-y,p+cap[j]-y,p+cap[i]-y,p+cap[i]-y,col,kind)


func beam(a: Vector3, b: Vector3, width: float, depth: float, colour: String, kind := POST, bevel := 0.) -> void:
	var direction := b-a
	var rotation := Basis(Quaternion(Vector3.UP,direction.normalized()))
	box((a+b)*.5,Vector3(width,direction.length(),depth),colour,kind,bevel,rotation)


# Profile is alternating height and radius, from bottom to top.
func turn(p: Vector3, profile: Array, colour: String, kind: int, steps := 10,
		axes := Basis.IDENTITY) -> void:
	var col := Color(colour)
	var prev := axes.z
	for i in steps:
		var angle := TAU*float(i+1)/steps
		var edge := axes.x*sin(angle)+axes.z*cos(angle)
		for n in range(0,profile.size()-2,2):
			var a := p+axes.y*float(profile[n])
			var b := p+axes.y*float(profile[n+2])
			var r: float = profile[n+1]
			var s: float = profile[n+3]
			face(a+prev*r,a+edge*r,b+edge*s,b+prev*s,col,kind)
			if n == 0:
				face(a,a+edge*r,a+prev*r,a+prev*r,col,kind)
			if n == profile.size()-4:
				face(b,b+prev*s,b+edge*s,b+edge*s,col,kind)
		prev = edge


func peg(p: Vector3, radius := .055, metal := "c79656") -> void:
	turn(p,[0.,radius,.035,radius*.72],metal,BRASS,6,Basis(Vector3.RIGHT,PI*.5))
