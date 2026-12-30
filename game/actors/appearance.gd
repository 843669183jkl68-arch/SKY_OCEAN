extends RefCounted
## The source sheets are indexed separately because walking and running use
## different ramps. Never tint the portrait, the NPCs, or the entire sprite.
const HAIR := ["栗棕", "乌青", "麦金", "银灰", "赤铜"]
const SCARF := ["海蓝", "酒红", "松绿", "琥珀", "紫藤"]
const COAT := ["鞍褐", "靛青", "苔绿", "绛红", "石墨"]

const _BASIC := preload("res://actors/hero.png")
const _MOTION := preload("res://actors/hero_motion.png")
const _CACHE_LIMIT := 10
const _STEPS := 9
# Darkest to brightest. Preserve the ink contours and warm reflected light.
const _RAMPS := [
	["",
	"171322 201b2e 25263a 2b3047 343d57 3d4b64 4b5d77 657a91 879ab2",
	"461f21 633327 7c442d 99592c b57332 d4913a e9ad51 f7cd71 ffe79b",
	"302438 413451 544b69 666583 8287a2 9fa8bb bccbd6 d5e1e7 f1f6ee",
	"410e20 601125 7f1d26 9c2c28 b43a2b c94c2c df622f f18244 f6a05b"],
	["",
	"340e2c 55132e 731734 921e38 aa283e c33948 dc5057 ee6c64 f58b77",
	"0f2635 123746 10474e 155b5b 157264 228976 38a18a 5db99a 80d2ae",
	"441b23 652923 843e24 a25522 be7024 d48c26 e9a735 f6c557 ffdd85",
	"291442 402064 532781 663796 7c4bae 905ebc a675d2 c08edf d7aded"],
	["",
	"121631 182546 203057 273e6b 2c4c7e 375e94 426ea6 5585b7 729fc9",
	"192025 252d29 2b3a2c 35492f 425933 526b39 617e41 82954e a5af68",
	"320f24 49152a 5d1a30 702036 84283b 993440 af4246 c65e56 de806b",
	"17141c 221e28 292733 343340 41414c 50505a 5e6068 74777d 90928e"]
]
# Each entry corresponds to a shade on the destination ramp. A few source
# shades split into two variants on the run sheet.
const _BROWN := [
	[0x390f17,0x461c1d,0x532721,0x623126,0x703c2c,0x7f4830,0x8c5034,0x9d5a42,0xb1674d],
	[0x340a15,0x43151c,0x512020,0x5f2a24,0x6d3629,0x7d422e,0x8c4d32,0x9b5b43,0xb1644b],
	[0x38141a,0x521c21,0x5c2a25,0x6d322a,0x733f2e,0x824631,0x904f33,0xa05f45,0xb7624b]
]
const _BLUE := [
	[0x1b1c49,0x232e61,0x283d73,0x2f4b82,0x355c94,0x3c69a2,0x3f75b0],
	[0x191848,0x1e255e,0x233370,0x264081,0x2d4d91,0x335da4,0x386bb5,0x3c73c0],
	[0x232464,0x22366d,0x2b357b,0x2a4389,0x354d98,0x31599c,0x3c64ac,0x4172be,0x3777b8]
]
# Highlights on the crown also occur in skin tones below the fringe.
const _CROWN := {0x893c39:5, 0x903a3a:5, 0x923c38:5, 0x9f4d44:6, 0xc76e57:8, 0xb9725e:8}
# Last hair row, then the coat's left, right, and bottom cutoffs. The same
# leather browns also appear on fingertips and boots as the arm swings.
const _POSES := [
	[31,36,56,66], [32,36,56,66], [33,35,56,66], [33,36,56,66], [31,36,56,66],
	[31,52,72,66], [30,52,72,66], [29,52,72,66], [30,52,72,66],
	[31,52,72,66], [32,52,72,66], [32,52,72,66], [31,52,72,66],
	[33,46,67,66], [34,48,69,67], [32,49,69,65], [31,48,68,64],
	[33,48,71,66], [34,48,68,67], [32,49,69,65], [31,48,69,64],
	[36,45,69,64], [39,41,66,66], [35,47,68,60], [32,47,66,57],
	[36,48,67,62], [39,47,68,64], [35,43,68,61], [32,39,65,60]
]
static var _offsets := {}
static var _variants := {}


static func texture(source: Texture2D, look: Dictionary) -> Texture2D:
	if not source or look.is_empty():
		return source
	var key := Vector3i(_index(look, "hair", HAIR.size()), _index(look, "scarf", SCARF.size()),
			_index(look, "coat", COAT.size()))
	if key == Vector3i.ZERO:
		return source
	var tile := source as AtlasTexture
	var sheet := tile.atlas if tile else source
	if sheet != _BASIC and sheet != _MOTION:
		return source
	if not _variants.has(sheet):
		_offsets[sheet] = _index_pixels(sheet)
		_variants[sheet] = {}
	var cache: Dictionary = _variants[sheet]
	if not cache.has(key):
		if cache.size() >= _CACHE_LIMIT:
			cache.erase(cache.keys()[0])
		cache[key] = {"image": _tint(sheet, key), "tiles": {}}
	var result: Texture2D = cache[key].image
	if not tile:
		return result
	var slices: Dictionary = cache[key].tiles
	var bounds := [tile.region, tile.margin, tile.filter_clip]
	if not slices.has(bounds):
		var copy := AtlasTexture.new()
		copy.atlas = result
		copy.region = tile.region
		copy.margin = tile.margin
		copy.filter_clip = tile.filter_clip
		slices[bounds] = copy
	return slices[bounds]


static func _index(look: Dictionary, part: String, size: int) -> int:
	var value = look.get(part, 0)
	if value is int or value is float:
		return int(value) if value >= 0 and value < size else 0
	return 0


static func _index_pixels(sheet: Texture2D) -> Array:
	var data := sheet.get_image().get_data()
	var groups := []
	for i in _STEPS * 3:
		groups.append(PackedInt32Array())
	var cols := 5 if sheet == _BASIC else 8
	var width := 80 if sheet == _BASIC else 112
	for row in (1 if sheet == _BASIC else 3):
		var brown := {}
		var blue := {}
		for i in _STEPS:
			brown[_BROWN[row][i]] = i
		if row == 2:
			brown[0x46241d] = 1
		for i in _BLUE[row].size():
			blue[_BLUE[row][i]] = roundi(i * 8.0 / (_BLUE[row].size() - 1))
		for col in cols:
			var frame: Array = _POSES[col if sheet == _BASIC else 5 + row * cols + col]
			for y in range(7, frame[3] + 1):
				var offset := ((row * 96 + y) * sheet.get_width() + col * width) * 4
				for x in width:
					var p := offset + x * 4
					if data[p+3] == 0:
						continue
					var rgb := (data[p] << 16) | (data[p+1] << 8) | data[p+2]
					var group := -1
					if brown.has(rgb):
						if y <= frame[0]:
							group = brown[rgb]
						elif y >= frame[0] + 4 and x >= frame[1] and x <= frame[2]:
							group = 2 * _STEPS + brown[rgb]
					elif y <= frame[0] - 11 and _CROWN.has(rgb):
						group = _CROWN[rgb]
					# The trailing scarf rises above the chin in the run poses.
					# Keep the eyes (x >= 64) their original blue.
					elif blue.has(rgb) and (y > frame[0] or (row == 2 and x < 62)):
						group = _STEPS + blue[rgb]
					if group >= 0:
						groups[group].append(p)
	return groups


static func _tint(sheet: Texture2D, key: Vector3i) -> Texture2D:
	var image := sheet.get_image()
	var pixels := image.get_data()
	var offsets: Array = _offsets[sheet]
	for part in 3:
		if key[part] == 0:
			continue
		var swatches: PackedStringArray = _RAMPS[part][key[part]].split(" ")
		for shade in _STEPS:
			var ink := Color(swatches[shade])
			var r := ink.r8
			var g := ink.g8
			var b := ink.b8
			for p in offsets[part * _STEPS + shade]:
				pixels[p] = r
				pixels[p+1] = g
				pixels[p+2] = b
	var result := Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, pixels)
	return ImageTexture.create_from_image(result)
