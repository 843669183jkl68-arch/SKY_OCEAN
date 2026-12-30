extends Node3D

const Actors := preload("res://actors.gd")
const Land := preload("res://field/countryside.gd")
const Fixtures := preload("res://field/fixtures.gd")
const Paths := preload("res://field/paths.gd")
var paths := Paths.new()
const SITES := {
	"gray": Vector2(21, -1.45), "farmer": Vector2(18, 36),
	"shepherd": Vector2(10, 39), "child1": Vector2(-14, 36),
	"child2": Vector2(-16, 36.5), "merchant": Vector2(-9, 18),
	"traveler": Vector2(15, 18), "gate": Vector2(36, 0),
	"herb": Vector2(45, 2.25), "ruin": Vector2(58, 0),
	"slime": Vector2(73, 0), "tower": Vector2(92, 0), "wolf": Vector2(99, 0),
	"wife": Vector2(21, 36), "henry": Vector2(7, 22),
	"well": Vector2(0,17), "hunter": Vector2(33,-1.65), "forest": Vector2(73,0), "kids": Vector2(-14,36),
	"peter": Vector2(-15.35,35.25),
	"tree": Vector2(9.12, -2.95), "wood": Vector2(3.05, 2.9), "flowers": Vector2(-4.68, -2.45),
	"anchor": Vector2(61.30, -3.1),
}
const VILLAGERS := ["gray", "farmer", "shepherd", "child1", "child2", "merchant", "traveler", "wife", "henry"]
const NEW_CAST := {"mar":"martha","inn":"betha","mill":"knight","hunter":"ron","peter":"peter"}
const RESIDENTS := {"mar":"apothecary","inn":"inn","mill":"mill","merchant":"shop","traveler":"inn","gray":"workshop"}
const OPTIONAL := ["tree", "wood", "flowers", "anchor"]
const NEXT := ["gray", "gate", "ruin", "slime", "tower", "wolf", ""]
const EAST := [35.25, 35.25, 57.35, 71.9, 91.45, 98.0, 103.0]
const DOORS := {
	"mill": Vector2(-9,36), "inn": Vector2(15,18), "shop": Vector2(-9,18),
	"home": Vector2(-2.55, -1.55),
	"workshop": Vector2(22.8, -1.75),
	"apothecary": Vector2(-12.39, -1.55),
}
const ROOM_NAMES := {"mill":"村西磨坊", "inn":"酒馆", "shop":"杂货店", "home": "山坡小屋", "workshop": "铁匠工坊", "apothecary": "药房"}
const OBJECTS := {
	"mill": {"mill1": Vector2(-7,-1.5), "mill2": Vector2(0,-1.5), "mill3": Vector2(7,-1.5)},
	"inn": {"inn1": Vector2(-7,-1.5), "inn2": Vector2(0,-1.5), "inn3": Vector2(7,-1.5)},
	"shop": {"shop1": Vector2(-7,-1.5), "shop2": Vector2(0,-1.5), "shop3": Vector2(7,-1.5)},
	"home": {"home1": Vector2(-7.45, -1.5), "home2": Vector2(0, -1.5), "home3": Vector2(7.95, -1.5)},
	"workshop": {"workshop1": Vector2(-7.0, -1.5), "workshop2": Vector2(0.3, -1.5), "workshop3": Vector2(7.18, -1.5)},
	"apothecary": {"apothecary1": Vector2(-8.9, -1.5), "apothecary2": Vector2(-1.95, -1.5), "apothecary3": Vector2(8.9, -1.5)},
}
const EXIT := Vector2(0.0, 3.55)
const WALK := 5.6
const RUN := 9.4
const ROOM_SCALE := 1.74
const DEPTH_SCALE := 0.026
const MAX_DEPTH := 4.0
var _room_half_width := 0.0
var room := ""
var inspected := {}
var _signs := {}
var _velocity := Vector2.ZERO
var run_requested := false
var _speed := 0.0
var _room_zoom := 14.15
var active := false
var scenery_only := false:
	set(value):
		scenery_only = value
		_refresh_visibility()
var lia_leads := false
var wolf_revealed := false
var tower_lock := false:
	set(value):
		if tower_lock == value:
			return
		tower_lock = value
		if not value and _aftermath:
			_end_inspection()
var _aftermath: Node3D
var _kneeling: Node3D
var _altar_sign: MeshInstance3D
var _sparks: Array[Sprite3D] = []
var _inspection_time := 0.0
var _villagers := {}
var _cast: Array[Node3D] = []
var _stage := 0
var _herb_taken := false
var _hero: Node3D
var _lia: Node3D
var _slimes := Node3D.new()
var _wolf: Node3D
var _donkey: Node3D
var _camera := Camera3D.new()
var _marker := Node3D.new()
var _land := Land.new()
var _fixtures := Fixtures.new()
var _time := 0.0
var _zoom := 12.0


func _ready() -> void:
	add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	_land.build(self, _camera)
	_fixtures.build(self, _land)
	for id: String in VILLAGERS:
		_villagers[id] = _spawn(id, SITES[id])
		_villagers[id].call("face_right", id in ["wife", "child1", "merchant"])
	for id: String in NEW_CAST:
		var npc := Node3D.new()
		add_child(npc)
		var tex: Texture2D = load("res://art/village/" + NEW_CAST[id] + ".png")
		var height: float = {"peter":1.63,"mar":1.95,"inn":2.21,"hunter":2.32,"mill":2.42}[id]
		var body := _pose(npc,tex,height * tex.get_width() / tex.get_height())
		body.name = "Body"
		body.flip_h = id in ["mill","inn"]
		body.scale.y /= cos(deg_to_rad(Land.PITCH))
		npc.add_child(Actors._contact_shadow(.96))
		npc.add_child(SunShadow.new(body))
		_cast.append(npc)
		_villagers[id] = npc
	_hero = _spawn("hero", Vector2.ZERO)
	_lia = _spawn("lia", Vector2(1.6, -0.75))
	_donkey = _spawn("donkey", SITES.flowers)
	_wolf = _spawn("wolf", SITES.wolf)
	add_child(_slimes)
	for offset: Vector2 in [Vector2.ZERO, Vector2(1.25, -1.3), Vector2(1.6, 1.05)]:
		_spawn("slime", SITES.slime + offset).reparent(_slimes)
	add_child(_marker)
	_land.make_marker(_marker)
	for id: String in DOORS:
		_signs[id] = _land.make_sign(self, 0)
		_signs[id].position = _xyz(DOORS[id]) + Vector3.UP * 3.87
		for item: String in OBJECTS[id]:
			_signs[item] = _land.make_sign(self, 1)
			_signs[item].position = _xyz(OBJECTS[id][item]) + Vector3.UP * 5.55
	for id: String in OPTIONAL:
		_signs[id] = _land.make_sign(self, 1)
		var h: float = {"tree":4.25, "wood":0.92, "flowers":2.92, "anchor":4.39}[id]
		_signs[id].position = _xyz(SITES[id]) + Vector3.UP * h
	_signs.exit = _land.make_sign(self, 2)
	_signs.exit.position = _xyz(EXIT + Vector2(0, 1.8))
	_place_camera()
	set_stage(0)


func _spawn(id: String, p: Vector2) -> Node3D:
	var actor: Node3D = Actors.make(id)
	add_child(actor)
	actor.position = _xyz(p)
	_cast.append(actor)
	var sprite := actor.get_node("Body") as Sprite3D
	# A full billboard leans into shelves by sin(pitch) * height. In our
	# fixed-view field the upright quad keeps the head at the feet's depth.
	# Compensate for orthographic foreshortening without changing the framing.
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.scale.y /= cos(deg_to_rad(Land.PITCH))
	if id in ["hero", "lia"]:
		var width := sprite.texture.get_width() * sprite.pixel_size / sprite.hframes
		var largest := width * ROOM_SCALE * (1.0 + MAX_DEPTH * DEPTH_SCALE)
		_room_half_width = maxf(_room_half_width, largest * 0.5)
	var shadow := actor.get_node_or_null("Shadow") as Sprite3D
	if shadow:
		shadow.scale.y *= 1.25
		actor.add_child(SunShadow.new(sprite))
	return actor


## Cast the current silhouette on the actual road. The contact gradient is
## independent so the sole remains planted while the penumbra softens.
class SunShadow extends MeshInstance3D:
	var _body: Sprite3D
	var _paint := ShaderMaterial.new()
	var _frame := -1
	var _flipped := false

	func _init(body: Sprite3D) -> void:
		name = "SunShadow"
		_body = body
		var grid := Vector2(body.hframes, body.vframes)
		var size := body.texture.get_size() / grid * body.pixel_size
		var quad := QuadMesh.new()
		quad.size = size
		quad.center_offset = Vector3.UP * (size.y * .5 + body.offset.y * body.pixel_size)
		_paint.shader = preload("res://field/shadow.gdshader")
		_paint.set_shader_parameter("sheet", body.texture)
		_paint.set_shader_parameter("tiles", grid)
		_paint.render_priority = -3
		quad.material = _paint
		mesh = quad
		extra_cull_margin = size.y * 1.65
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Sync the atlas after the actor has chosen its stride and facing.
		process_priority = 1
		_process(0.)

	func _process(_delta: float) -> void:
		if _frame == _body.frame and _flipped == _body.flip_h:
			return
		_frame = _body.frame
		_flipped = _body.flip_h
		_paint.set_shader_parameter("tile", Vector2(_body.frame_coords))
		_paint.set_shader_parameter("flipped", _flipped)


func _xyz(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func _position() -> Vector2:
	return Vector2(_hero.position.x, _hero.position.z)


func set_stage(s: int) -> void:
	if s != 6:
		tower_lock = false
	if s == 5 and _stage != 5:
		_land.startle_birds()
	_stage = clampi(s, 0, 6)
	var blocks := PackedVector2Array([SITES.flowers,SITES.hunter,SITES.peter,Vector2(0,15.7)])
	for id: String in VILLAGERS:
		if not _resident(id): blocks.append(SITES[id])
	paths.rebuild(blocks)
	wolf_revealed = false
	if _stage < 6:
		_marker.position = _xyz(SITES[NEXT[_stage]])
	_refresh_visibility()
	if not tower_lock and _hero.position.distance_to(_lia.position) > 3:
		_lia.position = _xyz(_position() + Vector2(-1.1, 0.7))
	_follow(0.0)


func _refresh_visibility() -> void:
	# The entire outdoor route shares one stage. Never pop an actor at a street seam.
	var outside := _land.zone < 7
	_fixtures.show_zone(_land.zone)
	for id: String in _villagers:
		var actor: Node3D = _villagers[id]
		if _resident(id):
			actor.visible = room == RESIDENTS[id] and (id != "mill" or _stage == 6)
			actor.position = _xyz(inside_point(id))
		else:
			actor.visible = outside
			actor.position = _xyz(SITES[id])
	_donkey.visible = outside
	_slimes.visible = outside and _stage < 4
	_wolf.visible = _land.zone == 5 and ((_stage == 5 and wolf_revealed) or tower_lock)
	if _aftermath:
		_aftermath.visible = tower_lock and _land.zone == 5
		_altar_sign.visible = not scenery_only
	_land.herb.visible = _land.zone == 3 and _stage >= 2 and not _herb_taken
	_marker.visible = not scenery_only and _stage < 6 and not wolf_revealed and outside
	for id: String in _signs:
		var show_sign := false
		if room.is_empty():
			show_sign = DOORS.has(id) or id in OPTIONAL
		else:
			show_sign = id == "exit" or OBJECTS[room].has(id)
		_signs[id].visible = show_sign and not scenery_only


func use_door(id: String) -> void:
	if id == "exit" and not room.is_empty():
		var door: Vector2 = DOORS[room]
		room = ""
		_place_party(door + Vector2(0,2.55), true)
	elif room.is_empty() and DOORS.has(id):
		room = id
		_place_party(Vector2(0, 1.9), true)


func _place_party(p: Vector2, fade_in := false) -> void:
	_velocity = Vector2.ZERO
	_speed = 0.0
	if tower_lock:
		room = ""
		p.x = clampf(p.x, 87., EAST[6])
	if not room.is_empty():
		p = _room_point(p)
	var companion := p + Vector2(-1.4 if room.is_empty() else -2.12, 0.65)
	if not room.is_empty():
		companion = _room_point(companion)
	_hero.position = _xyz(p)
	if not tower_lock:
		_lia.position = _xyz(companion)
	_place_camera(0.0, fade_in)


func _room_point(p: Vector2) -> Vector2:
	var x := clampf(p.x, -10.8, 10.8)
	var front := _fixtures.room_front(room, x, _room_half_width)
	# Slide round the feet of shopkeepers instead of standing inside them.
	for id: String in RESIDENTS:
		if RESIDENTS[id] != room or not _resident(id) or (id=="mill" and _stage<6): continue
		var at := inside_point(id)
		front = maxf(front, lerpf(at.y+1.35,-2.7,smoothstep(.58,1.75,absf(x-at.x))))
	return Vector2(x, clampf(p.y, front, 3.75))


func reveal_wolf() -> void:
	wolf_revealed = true
	_wolf.show()
	_wolf.call("face_right", false)
	_marker.hide()


## 6-1. Only the chapter controller owns the loot and altar triggers.
func after_wolf() -> void:
	if tower_lock:
		return
	if lia_leads:
		swap_leader()
	if not room.is_empty() or _position().distance_to(SITES.wolf) > 2.25:
		room = ""
		_place_party(Vector2(97., 0.))
	tower_lock = true
	_inspection_time = 0.
	_aftermath = Node3D.new()
	_aftermath.name = "AfterWolf"
	add_child(_aftermath)
	_wolf.position = _xyz(SITES.wolf)
	_stand(_wolf, false)
	# Whole poses share a ground baseline with their moving counterparts.
	var corpse := _pose(_aftermath, preload("res://art/folio/wolf_down.png"), 4.35)
	corpse.position = _wolf.position + Vector3.FORWARD * .045
	_kneeling = Node3D.new()
	_aftermath.add_child(_kneeling)
	_kneeling.position = _wolf.position + Vector3(2.43, 0., .29)
	_kneeling.hide()
	_pose(_kneeling,preload("res://art/folio/lia_kneel.png"),2.25)
	_make_altar()
	_refresh_visibility()
	_inspect(0.)


func _stand(actor: Node3D, standing: bool) -> void:
	actor.set_process(standing)
	actor.get_node("Body").visible = standing
	actor.get_node("SunShadow").visible = standing


func _end_inspection() -> void:
	_aftermath.hide()
	_aftermath.queue_free()
	_aftermath = null
	_kneeling = null
	_altar_sign = null
	_sparks.clear()
	_stand(_wolf, true)
	_stand(_lia, true)
	_wolf.hide()
	if _lia.position.distance_to(_hero.position) > 3.:
		_lia.position = _hero.position + Vector3(-1.18,0.,.63)


func _pose(parent: Node3D, image: Texture2D, width: float) -> Sprite3D:
	var pose := Sprite3D.new()
	pose.texture = image
	pose.centered = false
	pose.offset = Vector2(-image.get_width() * .5,0.)
	pose.pixel_size = width/image.get_width()
	pose.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pose.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	parent.add_child(pose)
	return pose


func _stone(parent: Node3D, shape: PrimitiveMesh, pos: Vector3, tint: Color) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	shape.material = mat
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position = pos
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece


func _make_altar() -> void:
	var altar := Node3D.new()
	altar.name = "RuneStone"
	_aftermath.add_child(altar)
	altar.position = _xyz(SITES.tower)
	for tier in [[1.03, .18, .09, "514f49"], [.92, .21, .285, "93836b"], [.96, .095, .437, "ddd0ac"], [.83, .04, .50, "4a635f"]]:
		var stone := CylinderMesh.new()
		stone.top_radius = tier[0]
		stone.bottom_radius = tier[0] + .035
		stone.height = tier[1]
		stone.radial_segments = 12
		_stone(altar, stone, Vector3(0.,tier[2],0.), Color(tier[3]))
	for radius: float in [.28,.70]:
		var ring := TorusMesh.new()
		ring.inner_radius = radius-.018
		ring.outer_radius = radius+.018
		ring.rings = 32
		ring.ring_segments = 6
		_stone(altar, ring, Vector3(0.,.54,0.), Color("65eaff"))
	for i in 16:
		var angle := i*TAU/16.
		var stroke := BoxMesh.new()
		stroke.size = Vector3(.046,.026,.20 if i%4==0 else .12)
		var glyph := _stone(altar, stroke, Vector3(sin(angle)*.49,.54,cos(angle)*.49), Color("bafaff"))
		glyph.rotation.y = angle + (.0 if i%2==0 else .55)
	_altar_sign = _land.make_sign(altar, 1)
	_altar_sign.position.y = 1.76
	var radial := GradientTexture2D.new()
	radial.gradient = Gradient.new()
	radial.gradient.colors = PackedColorArray([Color("ffffff"),Color("87faff"),Color("1a99f862"),Color("095ee900")])
	radial.gradient.offsets = PackedFloat32Array([0.,.14,.37,1.])
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5,.5)
	radial.fill_to = Vector2(1.,.5)
	for i in 33:
		var spark := Sprite3D.new()
		spark.texture = radial
		spark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spark.pixel_size = (1.74 if i == 0 else .22 + .064*(i%4))/radial.get_width()
		spark.render_priority = 2
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aftermath.add_child(spark)
		_sparks.append(spark)


func _inspect(dt: float) -> void:
	_inspection_time += dt
	if not _kneeling.visible:
		_lia.position = _lia.position.move_toward(_kneeling.position, dt * WALK)
		if _lia.position.is_equal_approx(_kneeling.position):
			_lia.call("face_right", false)
			_stand(_lia, false)
			_kneeling.show()
	var t := _inspection_time
	var destination := _xyz(SITES.tower) + Vector3.UP*.59
	var source := _xyz(SITES.wolf) + Vector3(1.17,.32,.23)
	_sparks[0].position = destination
	_sparks[0].modulate.a = .74+.21*sin(t*3.6)
	_altar_sign.position.y = 1.76+.07*sin(t*3.)
	for i in range(1, _sparks.size()):
		var u := fposmod(t*(.21+.012*(i%5)) + i*.618034, 1.)
		var arc := sin(u*PI)
		var wave := Vector3(0., .15+.30*sin(u*TAU+t+i*3.4), .57*sin(u*9.+i*.58+t*.53))
		_sparks[i].position = source.lerp(destination,u) + arc*wave
		_sparks[i].modulate.a = (.67+.33*sin(i*.93+t*4.)) * smoothstep(0.,.06,u)


func swap_leader() -> void:
	var old_hero := _hero
	_hero = _lia
	_lia = old_hero
	var old_pos := _hero.position
	_hero.position = _lia.position
	_lia.position = old_pos
	lia_leads = not lia_leads


func target_direction() -> String:
	if _stage >= 6:
		return ""
	var target: Vector2 = SITES[NEXT[_stage]] if room.is_empty() else EXIT
	var delta := target - _position()
	if delta.length() <= 2.35:
		return "◆"
	if absf(delta.x) > absf(delta.y):
		return "→" if delta.x > 0 else "←"
	return "↓" if delta.y > 0 else "↑"


func harvest() -> void:
	_herb_taken = true
	_land.harvest()


func _resident(id: String) -> bool:
	return RESIDENTS.has(id) and (id != "gray" or _stage == 6)


func inside_point(id: String) -> Vector2:
	match id:
		"home": return OBJECTS.home.home2
		"traveler","mar": return Vector2(3.85,.05)
		_: return Vector2(-3.55,.05)


func outdoor_point() -> Vector2:
	return _position() if room.is_empty() else DOORS[room]


func route_to(point: Vector2) -> PackedVector2Array:
	return paths.route(outdoor_point(), point)


func nearby() -> String:
	var p := _position()
	var nearest := ""
	var distance := 2.35
	if not room.is_empty():
		var targets: Dictionary = OBJECTS[room].duplicate()
		targets.exit = EXIT
		for id: String in RESIDENTS:
			if _villagers[id].visible: targets[id] = inside_point(id)
		for id: String in targets:
			var d := p.distance_to(targets[id])
			if d <= distance:
				distance = d
				nearest = id
		return nearest
	for id: String in DOORS:
		var d := p.distance_to(DOORS[id])
		if d <= distance:
			distance = d
			nearest = id
	for id: String in SITES:
		if _resident(id): continue
		if id not in VILLAGERS and id not in OPTIONAL and id != NEXT[_stage]:
			if id == "herb" and _land.herb.visible:
				pass
			elif id != "gate" or _stage != 0:
				continue
		var d := p.distance_to(SITES[id])
		if d <= distance:
			distance = d
			nearest = id
	return nearest


func location_name() -> String:
	if not room.is_empty():
		return "白帆村 · " + ROOM_NAMES[room]
	if _hero.position.z >= 30: return "白帆村 · 磨坊与农舍"
	if _hero.position.z >= 11: return "白帆村 · 井边市街"
	if _land.zone == Land.region(DOORS.apothecary.x):
		return "白帆村 · 风车街"
	var x := _hero.position.x
	if x < 4.5: return "白帆村 · 山坡"
	if x < 17.5: return "白帆村 · 村道"
	if x < 24.5: return "白帆村 · 铁匠铺"
	if x < 32.0: return "白帆村 · 集市"
	if x < 39.0: return "白帆村 · 东村口"
	if x < 52.5: return "风铃草原"
	if x < 63.0: return "风铃草原 · 旧港遗迹"
	if x < 80.0: return "风铃草原 · 山丘小路"
	if x < 89.0: return "村东山丘"
	return "古老的灯塔"


func map_points() -> Dictionary:
	var points := {}
	for id: String in ["player", "gray", "gate", "herb", "ruin", "slime", "tower", "wolf",
		"home", "workshop", "apothecary", "wife", "henry", "tree", "wood", "flowers", "anchor"]:
		var p: Vector2
		if id == "player":
			p = _position() if room.is_empty() else DOORS[room]
		else:
			p = DOORS[id] if DOORS.has(id) else SITES[id]
		points[id] = Vector2((p.x + 29) / 138.0, 0.5 + p.y / 12.0)
	return points


func warp_to(id: String) -> void:
	if id == "exit" and not room.is_empty():
		_place_party(EXIT - Vector2(0, 1.2))
		return
	room = ""
	for key: String in OBJECTS:
		if OBJECTS[key].has(id):
			room = key
			_place_party(OBJECTS[key][id] + Vector2(0.0, 1.3))
			return
	var p := Vector2.ZERO
	if DOORS.has(id):
		p = DOORS[id] + Vector2(0.0, 1.55)
	elif SITES.has(id):
		if id in VILLAGERS:
			var side := -1.0 if SITES[id].y > 0 else 1.0
			p = SITES[id] + Vector2(-0.74, 0.99 * side)
		elif id in OPTIONAL:
			p = SITES[id] + Vector2(0.0, -0.7 if id == "wood" else 1.08)
		else:
			p = SITES[id] + Vector2(-1.25, 0.25)
	_place_party(p)


func move_speed() -> float:
	return _speed


func _process(delta: float) -> void:
	_time += delta
	_land.animate(delta)
	if tower_lock and _aftermath:
		_inspect(delta)
	_marker.position.y = 3.08 + sin(_time * 3.3) * 0.105
	var focus := nearby()
	_fixtures.animate(delta, focus, inspected)
	for id: String in _signs:
		var sign := _signs[id] as MeshInstance3D
		if sign.visible:
			var mat := sign.get_active_material(0) as ShaderMaterial
			mat.set_shader_parameter("examined", inspected.get(id, false))
			var size := 1.16 + sin(_time * 3.9) * 0.07 if focus == id else 1.0
			sign.scale = Vector3.ONE * size
	for actor in _cast:
		if not actor.is_visible_in_tree():
			continue
		# The street camera provides perspective. Only the orthographic rooms need compensation.
		var scale_factor := 1.0 if room.is_empty() else ROOM_SCALE * (1.0 + clampf(actor.position.z, -MAX_DEPTH, MAX_DEPTH) * DEPTH_SCALE)
		actor.scale = Vector3.ONE * scale_factor
	if not active:
		_velocity = Vector2.ZERO
		_speed = 0.0
		_place_camera(delta)
		return
	var dir := Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - int(Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
		int(Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")) - int(Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up")))
	var dt := minf(delta, 0.06)
	var speed := RUN if run_requested or Input.is_key_pressed(KEY_SHIFT) else WALK
	var braking := dir == Vector2.ZERO or dir.dot(_velocity) < 0
	_velocity = _velocity.move_toward(dir.normalized() * speed, dt * (83.0 if braking else 51.0))
	var step := _velocity * dt
	var p := _position()
	var outside := room.is_empty()
	if outside:
		var x := clampf(p.x + step.x, 87.0 if tower_lock else -24.0, EAST[_stage])
		var z := clampf(p.y + step.y, -3.65, 41.4)
		if _clear(Vector2(x, p.y)):
			p.x = x
		else:
			_velocity.x = 0.0
		if _clear(Vector2(p.x, z)):
			p.y = z
		else:
			_velocity.y = 0.0
	else:
		# Slide along the furniture frontage, including at running speed.
		var desired := p + step
		p = _room_point(desired)
		if p.y != desired.y:
			_velocity.y = 0.0
	_speed = p.distance_to(_position()) / maxf(delta, 0.0001)
	_hero.position = _xyz(p)
	_follow(dt)
	var zoom := int(Input.is_key_pressed(KEY_E)) - int(Input.is_key_pressed(KEY_Q))
	if outside:
		_zoom = clampf(_zoom - zoom * dt * 6.0, 9.65, 17.15)
	else:
		_room_zoom = clampf(_room_zoom - zoom * dt * 6.0, 9.65, 17.15)
	_place_camera(delta)


func _clear(p: Vector2) -> bool:
	return paths.clear(p)


func _follow(delta: float) -> void:
	if tower_lock:
		return
	var p := Vector2(_lia.position.x, _lia.position.z)
	var leader := _position()
	var v := p - leader
	var spacing := 1.48 if room.is_empty() else 2.3
	if v.length() > spacing + 0.01:
		p = p.move_toward(leader + v.normalized() * spacing, delta * (RUN + 1.6))
	elif absf(v.x) < spacing * 0.65:
		# Step sideways instead of walking through the leader on a reversal.
		var side := -1.0 if _velocity.x > 0.1 else 1.0
		if absf(_velocity.x) < 0.1:
			side = -1.0 if v.x < 0.0 else 1.0
		if not room.is_empty() and absf(leader.x + side * spacing * 0.88) > 10.8:
			side *= -1.0
		var depth := -0.68 if leader.y > 2.6 else 0.68
		p = p.move_toward(leader + Vector2(side * spacing * 0.88, depth), delta * 4.4)
	if not room.is_empty():
		p = _room_point(p)
	elif not paths.road(p):
		var old := Vector2(_lia.position.x,_lia.position.z)
		p = Vector2(p.x,old.y) if paths.road(Vector2(p.x,old.y)) else Vector2(old.x,p.y)
		if not paths.road(p): p = leader
	_lia.position = _xyz(p)


func _place_camera(delta := 0.0, fade_in := false) -> void:
	var previous := _land.zone
	_land.track(_position(), _zoom if room.is_empty() else _room_zoom, delta, room, fade_in)
	if previous != _land.zone:
		_refresh_visibility()
