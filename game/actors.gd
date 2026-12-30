extends RefCounted
## Walking and running use separate sheets. Combat portraits retain the
## original frame numbers, size and facing.

const FIELD_SCALE := 1.32
const Appearance := preload("res://actors/appearance.gd")
const MOTION := {
	"hero": preload("res://actors/hero_motion.png"),
	"lia": preload("res://actors/lia_motion.png"),
}

const SHEETS := {
	"hero": preload("res://actors/hero.png"),
	"lia": preload("res://actors/lia.png"),
	"gray": preload("res://actors/gray.png"),
	"farmer": preload("res://actors/farmer.png"),
	"wife": preload("res://actors/wife.png"),
	"henry": preload("res://actors/henry.png"),
	"donkey": preload("res://actors/donkey.png"),
	"shepherd": preload("res://actors/shepherd.png"),
	"child1": preload("res://actors/child1.png"),
	"child2": preload("res://actors/child2.png"),
	"merchant": preload("res://actors/merchant.png"),
	"traveler": preload("res://actors/traveler.png"),
	"slime": preload("res://actors/slime.png"),
	"wolf": preload("res://actors/wolf.png"),
	"whale": preload("res://actors/whale.png"),
}
const PIXEL_SIZE := {
	"hero": 0.020, "lia": 0.019, "gray": 0.0215,
	"farmer": 0.020, "shepherd": 0.0195, "child1": 0.0148,
	"wife": 0.019, "henry": 0.0178, "donkey": 0.021,
	"child2": 0.014, "merchant": 0.020, "traveler": 0.0205,
	"slime": 0.019, "wolf": 0.024, "whale": 0.11,
}
const SHADOW_WIDTH := {
	"gray": 1.08, "child1": 0.65, "child2": 0.65,
	"donkey": 1.36,
	"slime": 0.98, "wolf": 2.45,
}

static var _heroes: Array[WeakRef] = []
static var look: Dictionary = {}:
	set(value):
		look = value.duplicate()
		# Keep existing field actors in sync when restoring a different save.
		for i in range(_heroes.size() - 1, -1, -1):
			var body := _heroes[i].get_ref() as Sprite3D
			if body:
				body.texture = hero_motion()
			else:
				_heroes.remove_at(i)


static func hero_motion() -> Texture2D:
	return Appearance.texture(MOTION.hero, look)


## 0 rest, 1 breath, 2/3 strides (monsters: attack/windup), 4 blink.
## The whale cycles 0–3.
static func texture_for(id: String, frame: int = 0) -> Texture2D:
	var sheet: Texture2D = SHEETS[id]
	var count := 4 if id == "whale" else 5
	var width := sheet.get_width() / float(count)
	var tile := AtlasTexture.new()
	tile.atlas = Appearance.texture(sheet, look) if id == "hero" else sheet
	tile.region = Rect2(posmod(frame, count) * width, 0, width, sheet.get_height())
	tile.filter_clip = true
	return tile


static func make(id: String) -> Node3D:
	var actor := FieldActor.new()
	actor.name = id.capitalize()
	actor.is_whale = id == "whale"
	actor.has_motion = MOTION.has(id)
	var field_size := 1.0 if actor.is_whale else FIELD_SCALE
	var sprite := actor.sprite
	sprite.name = "Body"
	if actor.has_motion:
		if id == "hero":
			sprite.texture = hero_motion()
			_heroes.append(weakref(sprite))
		else:
			sprite.texture = MOTION[id]
		sprite.hframes = 8
		sprite.vframes = 3
	else:
		sprite.texture = SHEETS[id]
		sprite.hframes = 4 if actor.is_whale else 5
	sprite.pixel_size = PIXEL_SIZE.get(id, 0.038) * field_size
	sprite.centered = false
	# The only empty row below the soles is the one-pixel atlas gutter.
	sprite.offset = Vector2(-sprite.texture.get_width() * 0.5 / sprite.hframes, -1)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	actor.add_child(sprite)
	if not actor.is_whale:
		actor.contact = _contact_shadow(SHADOW_WIDTH.get(id, 0.86) * field_size)
		actor.add_child(actor.contact)
	return actor


static func _contact_shadow(width: float) -> Sprite3D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("211831aa"), Color("21183100")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var shadow := Sprite3D.new()
	shadow.name = "Shadow"
	shadow.texture = texture
	shadow.pixel_size = width * 1.5 / texture.get_width()
	shadow.scale.y = 0.64
	shadow.rotation.x = -PI / 2.0
	shadow.position.y = 0.018
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shadow


class FieldActor extends Node3D:
	const WALK := [2, 0, 3, 0]
	# Distances in field units for two footfalls, independent of frame rate.
	const WALK_CYCLE := 2.8
	const RUN_CYCLE := 3.95
	const IDLE := [0, 1, 2, 2, 3, 4, 5, 6, 6, 5]
	const FLIGHT := [0.0, 0.0, 0.45, 1.0]
	var sprite := Sprite3D.new()
	var contact: Sprite3D
	var is_whale := false
	var has_motion := false
	var _last := Vector3.ZERO
	var _first := true
	var _time := 0.0
	var _stride := 0.0
	var _moving_for := 0.0
	var _speed := 0.0
	var _running := false

	func _ready() -> void:
		_time = float(get_instance_id() % 199) * 0.017

	func face_right(right: bool) -> void:
		sprite.flip_h = not right

	func _locomotion(metres: float, delta: float) -> void:
		# Keep footfall phase across gait changes. Separate thresholds avoid
		# flickering between gaits as the companion accelerates and settles.
		if metres > 0.0:
			var speed := metres / maxf(delta, 0.0001)
			_speed = lerpf(_speed, speed, 1.0 - exp(-delta * 18.0)) if _speed > 0.0 else speed
			_running = _speed > (6.65 if _running else 7.65)
			var cycle := RUN_CYCLE if _running else WALK_CYCLE
			_stride = fmod(_stride + metres / cycle, 1.0)
		var flight := 0.0
		if _moving_for > 0.0:
			var phase := int(_stride * 8.0)
			sprite.frame = (16 if _running else 8) + phase
			if _running:
				flight = FLIGHT[phase % 4]
		else:
			_speed = 0.0
			_running = false
			_stride = 0.0
			var cycle_time := fmod(_time, 2.55)
			sprite.frame = 7 if cycle_time > 2.44 else IDLE[int(cycle_time * 4.0)]
		contact.modulate.a = 1.0 - flight * 0.4
		contact.scale.x = 1.0 - flight * 0.24

	func _process(delta: float) -> void:
		_time += delta
		var motion := global_position - _last if not _first else Vector3.ZERO
		_last = global_position
		_first = false
		motion.y = 0.0
		var metres := motion.length()
		_moving_for = maxf(0.0, _moving_for - delta)
		var moving := metres > 0.0004 and metres < maxf(0.15, delta * 16.0)
		if moving:
			var camera := get_viewport().get_camera_3d()
			var dx := motion.dot(camera.global_basis.x) if camera else motion.x
			if absf(dx) > metres * 0.08:
				face_right(dx > 0.0)
			_moving_for = 0.06
			if not has_motion:
				_stride = fmod(_stride + metres * 3.0, 4.0)
		if has_motion:
			_locomotion(metres if moving else 0.0, delta)
		elif is_whale:
			sprite.frame = int(_time * 2.5) % 4
		elif _moving_for > 0.0:
			sprite.frame = WALK[int(_stride)]
		elif fmod(_time, 3.61) < 0.11:
			sprite.frame = 4
		else:
			sprite.frame = int(_time * 1.9) % 2
