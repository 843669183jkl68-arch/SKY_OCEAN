extends RefCounted
## Complete battle cels. Height refers to the standing character, not the cell.
## All measurements below are in source pixels, before facing and camera scale.
const Actors := preload("res://actors.gd")
const Appearance := preload("res://actors/appearance.gd")
const CELL := Vector2(192,128)
const FOOT := Vector2(96,127)
const HEIGHT := 132.0
const HERO := ["idle","ready","slash","thrust","guard","hurt","follow","crouch","dash","charge","rise","kneel"]
const MENTOR := ["idle","ready","thrust","kick","walk","guard","slash","hurt"]
const LIA := ["idle","ready","throw","recover","pray","cast","rain","hurt","stance","dash","guard","kneel"]
const EDGAR := ["idle","signal","hurt","recover"]
const FIST := ["idle","ready","slash","punch","guard","hurt","follow","crouch","dash","charge","rise","kneel"]
const TIPS := {
	"hero_iron":[Vector2(141,53),Vector2(76,34),Vector2(151,110),Vector2(163,74),
		Vector2(131,40),Vector2(144,95),Vector2(150,72),Vector2(43,118),
		Vector2(51,111),Vector2(137,91),Vector2(138,40),Vector2(142,125)],
	"hero_wood":[Vector2(140,55),Vector2(103,29),Vector2(150,109),Vector2(161,74),
		Vector2(134,35),Vector2(145,66),Vector2(148,72),Vector2(44,116),
		Vector2(49,112),Vector2(139,86),Vector2(137,36),Vector2(147,125)],
	"mentor_branch":[Vector2(44,47),Vector2(107,30),Vector2(16,54),Vector2(55,112),
		Vector2(34,65),Vector2(138,25),Vector2(32,113),Vector2(41,62)],
	"mentor_wood":[Vector2(50,45),Vector2(115,27),Vector2(20,58),Vector2(55,112),
		Vector2(37,107),Vector2(102,23),Vector2(36,106),Vector2(39,100)],
	"lia":[Vector2(120,87),Vector2(70,60),Vector2(131,69),Vector2(121,95),
		Vector2(100,80),Vector2(129,68),Vector2(96,40),Vector2(99,86),
		Vector2(117,70),Vector2(125,75),Vector2(114,62),Vector2(119,95)],
	"edgar":[Vector2(111,103),Vector2(111,72),Vector2(114,83),Vector2(121,101)],
	"hero_unarmed":[Vector2(117,65),Vector2(127,91),Vector2(133,85),Vector2(143,71),
		Vector2(115,66),Vector2(131,70),Vector2(138,73),Vector2(97,124),
		Vector2(125,76),Vector2(122,88),Vector2(119,38),Vector2(119,95)]
}
const CELS := {"hero_iron":HERO,"hero_wood":HERO,"lia":LIA,"edgar":EDGAR,
	"mentor_branch":MENTOR,"mentor_wood":MENTOR,"hero_unarmed":FIST}
const STATURE := {"hero_iron":85,"hero_wood":85,"hero_unarmed":85,"mentor_branch":94,"mentor_wood":94,"lia":84,"edgar":62}

# Exact palette keys leave steel, skin and leather alone. The hair shades also
# occur on boots, so each cel clips them just below the fringe.
const HAIR := [0x250b15,0x30111a,0x39171e,0x441d21,0x4d2425,0x572726,0x602e29,0x6b352b,0x753d2e,0x804531,0x803f2f,0x8b4a32,0x935035,0xa0593c,0xaa5f45,0xb5654a]
const SCARF := [0x202656,0x263368,0x2a3d74,0x2e467e,0x324f89,0x365995,0x3962a1]
const CLOTH := [0x593634,0x67413a,0x6f4b44,0x7a574d,0x866458,0x8f6e60,0x9b7a69,0xa4836f,0xaa8b76,0xb4937b,0xbb9c81,0xc2a488,0xc9ad90,0xcfb597,0xd7c0a1,0xe1cbab,0xe9d6b5,0xf1e0bd,0xf8e8c5]
const HAIR_END := [63,64,65,66,66,61,67,76,72,75,67,84]
static var _sheets := {}
static var _variants := {}
static var _look := {}


static func _actor(actor: String, pose: String) -> String:
	if actor == "hero_fist" or pose in ["unarmed","punch"] or pose.begins_with("fist_"):
		return "hero_unarmed"
	if actor == "hero":
		return "hero_iron"
	if actor == "mentor":
		return "mentor_branch"
	return actor


static func _index(actor: String, pose: String) -> int:
	if actor == "hero_unarmed" and pose == "thrust":
		return FIST.find("punch")
	return maxi(0,CELS[actor].find(pose.trim_prefix("fist_")))


static func _sheet(name: String) -> Texture2D:
	if not _sheets.has(name):
		var path := "res://art/poses/%s.png" % name
		if ResourceLoader.exists(path):
			_sheets[name] = load(path)
		elif FileAccess.file_exists(path):
			_sheets[name] = ImageTexture.create_from_image(Image.load_from_file(path))
		else:
			push_error("Missing battle pose sheet: " + path)
			return null
	var source: Texture2D = _sheets[name]
	if not name.begins_with("hero_") or Actors.look.is_empty():
		return source
	if Actors.look != _look:
		_variants.clear()
		_look = Actors.look.duplicate()
	if not _variants.has(name):
		_variants[name] = _recolor(source,name.ends_with("_extra"))
	return _variants[name]


static func _recolor(source: Texture2D, extra: bool) -> Texture2D:
	var palette := {}
	for part in 3:
		var chosen := Appearance._index(_look,["hair","scarf","coat"][part],5)
		if not chosen:
			continue
		var ramp: PackedStringArray = Appearance._RAMPS[part][chosen].split(" ")
		var keys: Array = [HAIR,SCARF,CLOTH][part]
		for k in keys.size():
			palette[keys[k]] = Color(ramp[roundi(k*8.0/(keys.size()-1))])
	if palette.is_empty():
		return source
	var img := source.get_image().duplicate() as Image
	if img.is_compressed():
		img.decompress()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x,y)
			if c.a == 0:
				continue
			var rgb := c.to_rgba32() >> 8
			if not palette.has(rgb):
				continue
			var slot := (8 if extra else 0) + floori(y/128.0)*4 + floori(x/192.0)
			if rgb in HAIR and y%128 > HAIR_END[slot]:
				continue
			img.set_pixel(x,y,Color(palette[rgb],c.a))
	return ImageTexture.create_from_image(img)


static func tip(actor: String, pose: String, foot: Vector2, height: float, left := false) -> Vector2:
	var id := _actor(actor,pose)
	var delta: Vector2 = TIPS[id][_index(id,pose)] - FOOT
	if left != id.begins_with("mentor_"):
		delta.x *= -1
	return foot + delta*(height/STATURE[id])


# Seconds from contact. Held frames straddle t=0 so the edge and hit stop
# agree even on slower displays. No equipped sword means a complete fist cel.
static func swing(action: String, t: float, armed := true) -> String:
	if t < -0.32 or t >= 0.402:
		return "idle"
	if t < -0.215:
		return "crouch" if action in ["shatter","heavy"] else "charge"
	if t < -0.14:
		return "ready" if action == "heavy" else "dash"
	if t < -0.048:
		match action:
			"pierce": return "charge"
			"shatter": return "slash"
			"sweep": return "crouch"
			_: return "ready"
	if t < 0.077:
		if not armed:
			return "punch"
		return "thrust" if action == "pierce" else "follow"
	if t < 0.195:
		match action:
			"shatter","sweep": return "rise"
			"pierce": return "follow"
			_: return "slash"
	if t < 0.287:
		return "kneel" if action == "heavy" else "charge"
	return "guard"


static func alchemy(action: String, t: float) -> String:
	if t > 0.36:
		return "idle"
	match action:
		"attack","ember":
			if t < -0.24: return "ready"
			return "throw" if t < 0.08 else "recover"
		"rain","aid","potion":
			if t < -0.16 or t > 0.22: return "pray"
			return "rain" if action == "rain" else "cast"
		"guard": return "guard"
		"slope": return "dash"
		_: return "cast"


static func draw(canvas: CanvasItem, actor: String, pose: String, foot: Vector2, height: float, left := false, tint := Color.WHITE) -> void:
	var id := _actor(actor,pose)
	var slot := _index(id,pose)
	var sheet := _sheet(id + ("_extra" if slot >= 8 else ""))
	if not sheet:
		return
	var src := Rect2(Vector2(slot%4,floori((slot%8)/4.0))*CELL,CELL)
	var scale: float = height/STATURE[id]
	var dst := Rect2(foot.round()-FOOT*scale,CELL*scale)
	if left != id.begins_with("mentor_"):
		dst.size.x *= -1
	canvas.draw_texture_rect_region(sheet,dst,src,tint)
