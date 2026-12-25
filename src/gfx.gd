extends RefCounted
class_name GFX

## Pixel-art factory. Every sprite/tile in the game is drawn here from tiny
## ASCII maps, character = palette index, with auto outline and shading pass.
## One locked 24-colour palette keeps the whole game visually coherent.

const PAL := [
	Color8(24, 20, 37),      # 0 outline (near-black violet)
	Color8(255, 241, 209),   # 1 paper highlight
	Color8(196, 168, 128),   # 2 skin
	Color8(150, 111, 79),    # 3 skin shade / hair brown
	Color8(74, 57, 44),      # 4 hair dark
	Color8(96, 169, 141),    # 5 tunic green
	Color8(66, 122, 105),    # 6 tunic shade
	Color8(216, 174, 96),    # 7 gold
	Color8(158, 118, 62),    # 8 gold shade / wood
	Color8(255, 255, 255),   # 9 white
	Color8(126, 206, 232),   # A sky / crystal light
	Color8(66, 155, 185),    # B water deep
	Color8(230, 240, 245),   # C snow
	Color8(176, 196, 222),   # D snow shade
	Color8(110, 76, 92),     # E violet dark (shadow)
	Color8(168, 110, 134),   # F violet mid (shadow)
	Color8(88, 140, 98),     # G grass green
	Color8(56, 96, 70),      # H grass shade
	Color8(34, 28, 48),      # I cave dark
	Color8(64, 52, 86),      # J cave stone
	Color8(150, 180, 255),   # K crystal blue
	Color8(255, 200, 120),   # L fire / lava glow
	Color8(70, 66, 84),      # M stone grey
	Color8(120, 112, 132),   # N stone light
]

# sprite(b,w): pixels '.'=skip, '0'..'N' palette index, uppercase hex ok
static func sprite(w: int, rows: Array) -> ImageTexture:
	var h: int = rows.size()
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var r: String = rows[y]
		for x in mini(w, r.length()):
			var c := r[x]
			if c == '.' or c == ' ':
				continue
			var idx := _hex(c)
			var col: Color = PAL[idx % PAL.size()]
			im.set_pixel(x, y, col)
	return _texture(im)

static func outlined(rows: Array) -> ImageTexture:
	# Draw, then add a 1px dark outline around non-empty pixels.
	var w: int = 0
	for r in rows:
		w = max(w, r.length())
	var h: int = rows.size()
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if ch == '.':
				continue
			im.set_pixel(x, y, PAL[_hex(ch) % PAL.size()])
	# outline pass
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			if im.get_pixel(x, y).a > 0.5:
				out.set_pixel(x, y, im.get_pixel(x, y))
				continue
			var near := false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and im.get_pixel(nx, ny).a > 0.5:
					near = true
					break
			if near:
				out.set_pixel(x, y, PAL[0])
	return _texture(out)

static func _hex(c: String) -> int:
	if c == "":
		return 0
	var u := c.unicode_at(0)
	if u >= 48 and u <= 57:
		return u - 48
	if u >= 97 and u <= 122:
		return u - 87
	if u >= 65 and u <= 90:
		return u - 55
	return 0

static func _texture(im: Image) -> ImageTexture:
	var t := ImageTexture.create_from_image(im)
	return t

# ---------------------------------------------------------------- tiles 16x16
static func tile_grass(v: int = 0) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + v
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[17 - (v % 2)])  # G / H alternating
	for i in 10:
		var x := rng.randi_range(0, 15)
		var y := rng.randi_range(0, 15)
		var blade := 2 + (i % 2)
		for k in blade:
			if y - k >= 0:
				im.set_pixel(x, y - k, PAL[5 if v % 3 == 0 else 6])
	return _texture(im)

static func tile_path(v: int = 0) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + v
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[8])
	for i in 26:
		var x := rng.randi_range(0, 15)
		var y := rng.randi_range(0, 15)
		im.set_pixel(x, y, PAL[3 if (x + y + v) % 2 == 0 else 2])
	return _texture(im)

static func tile_water(phase: int = 0) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[11])
	for y in 16:
		for x in 16:
			var wave := sin((x * 0.6) + (y * 0.4) + phase * 0.9)
			if wave > 0.55:
				im.set_pixel(x, y, PAL[10])
			elif wave < -0.55:
				im.set_pixel(x, y, PAL[13 - 12])  # sparkle darker
	return _texture(im)

static func tile_tree() -> ImageTexture:
	return outlined([
		"....4444........",
		"...444444.......",
		"..4G4444G4......",
		".4GGG44GGG4.....",
		"4GGGGGGGGGG4....",
		"4GGGG5GGGGG4....",
		"4GGG555GGGG4....",
		".4GGGGGGGG4.....",
		"..44H44H44......",
		"....888.........",
		"....888.........",
		"...88888........",
		"..8888888.......",
		"............3433",
		"...........33433",
		"..........33434.",
	])

static func tile_pine() -> ImageTexture:
	return outlined([
		"......66........",
		".....6666.......",
		"....666666......",
		"...66666666.....",
		"..6666666666....",
		".666666666666...",
		"66666666666666..",
		"..6666666666....",
		".666666666666...",
		"66666666666666..",
		"...888..........",
		"...888..........",
		"..88888.........",
		"............3433",
		"...........33433",
		"..........33434.",
	])

static func tile_house(wall: int = 5, roof: int = 14) -> ImageTexture:
	var w := 3 if wall == 5 else 8
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[17])
	# walls 48x28 y16..43
	for y in range(16, 48):
		for x in 48:
			var edge := x < 2 or x > 45 or y > 45
			var plank := (y % 6) < 2
			var c: Color = PAL[wall]
			if plank:
				c = PAL[wall].darkened(0.15)
			if edge:
				c = PAL[0]
			im.set_pixel(x, y, c)
	# door
	for y in range(30, 46):
		for x in range(20, 28):
			var c: Color = PAL[8]
			if x == 20 or x == 27 or y == 45:
				c = PAL[0]
			if y == 31 and x > 21 and x < 26:
				c = PAL[7]  # knob row hint
			im.set_pixel(x, y, c)
	# windows
	for wx in [6, 34]:
		for y in range(24, 32):
			for x in range(wx, wx + 8):
				var c: Color = PAL[10]
				if x == wx or x == wx + 7 or y == 24 or y == 31:
					c = PAL[0]
				im.set_pixel(x, y, c)
	# roof triangle rows 0..16
	for y in range(0, 17):
		var inset: int = maxi(0, 8 - y) * 2
		for x in range(inset, 48 - inset):
			var c: Color = PAL[roof]
			if (x + y) % 5 == 0:
				c = PAL[roof].lightened(0.12)
			if x == inset or x == 47 - inset or y == 16 or y == 0 and x < 40 and x > 8:
				c = PAL[0]
			im.set_pixel(x, y, c)
	return _texture(im)

static func tile_fountain() -> ImageTexture:
	return outlined([
		"................",
		"......9999......",
		".....9AAAA9.....",
		"....9AAAAAA9....",
		"...9AAAAAAAA9...",
		"...NMMMMMMMNN...",
		"..NMMMMMMMMMNN..",
		".NMMAAAAAAAMMNN.",
		".NMABABABABAMNN.",
		".NMMBBBBBBBBMNN.",
		".NMMBABABABBNNN.",
		".NMMBBBBBBBBMNN.",
		"..NMMMMMMMMMNN..",
		"...NNMMMMMMNN...",
		"....NNNNNNNN....",
		"................",
	])

static func tile_flower(kind: int = 0) -> ImageTexture:
	var petal: int = [7, 14, 10, 12, 1][kind % 5]
	var center: int = [1, 7, 9, 9, 7][kind % 5]
	return outlined([
		"................",
		"................",
		"................",
		"................",
		"................",
		"......ooo.......",
		".....oCCCoo.....",
		"....oCCdddCo....",
		"....oCd99dCo....",
		"....oCCdddCo....",
		".....oCCCoo.....",
		"......ooo.......",
		".......55.......",
		".......5........",
		"......55........",
		"................",
	]).duplicate()

static func tile_mushroom() -> ImageTexture:
	return outlined([
		"................",
		"................",
		"................",
		"................",
		"................",
		".....LLLLL......",
		"....L7LLL7L.....",
		"...LL7LLL7LL....",
		"..LLLLLLLLLLL...",
		"..L7LLLLLLL7L...",
		"...LLLLLLLLL....",
		"....9999999.....",
		".....99999......",
		".....99999......",
		".....99999......",
		"................",
	])

static func tile_crystal(bright: bool = true) -> ImageTexture:
	var k := 20 if bright else 10
	return outlined([
		"................",
		"................",
		"......KKK.......",
		".....KKKKK......",
		"....KKKKKKK.....",
		"....KKkKKKK.....",
		"...KKKKkKKKK....",
		"...KKKKkKKKK....",
		"..KKKKKkKKKKK...",
		"..KKKKKkKKKKK...",
		"..KKKKKkKKKKK...",
		"...KKKKkKKKK....",
		"...KKKKkKKKK....",
		"....KKKkKKK.....",
		".....KKKKK......",
		"......KKK.......",
	]).duplicate()

static func tile_rock() -> ImageTexture:
	return outlined([
		"................",
		"................",
		"................",
		"................",
		"................",
		"................",
		"................",
		"....MMMM........",
		"...MNNNMMM......",
		"..MNNNNNNMMM....",
		".MNNNNNNNNMMM...",
		".MNNMMMMMMMMM...",
		".MMMMMMMMMMMM...",
		"................",
		"................",
		"................",
	])

static func tile_snow() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[12])
	for i in 8:
		var x := rng.randi_range(0, 15)
		var y := rng.randi_range(0, 15)
		im.set_pixel(x, y, PAL[13])
		if x + 1 < 16:
			im.set_pixel(x + 1, y, PAL[13].lightened(0.1))
	return _texture(im)

static func tile_ice() -> ImageTexture:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[10])
	for y in 16:
		for x in 16:
			if (x * 2 + y) % 7 == 0:
				im.set_pixel(x, y, PAL[9])
			elif (x + y * 2) % 9 == 0:
				im.set_pixel(x, y, PAL[13])
	return _texture(im)

static func tile_stone_floor(v: int = 0) -> ImageTexture:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[22 + (v % 2)])  # M/N
	for y in 16:
		for x in 16:
			if y % 8 == 0 or (x + (y / 8) * 4) % 8 == 0:
				im.set_pixel(x, y, PAL[0])
	return _texture(im)

static func tile_cave_floor(v: int = 0) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13 + v
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[18])
	for i in 14:
		var x := rng.randi_range(0, 15)
		var y := rng.randi_range(0, 15)
		im.set_pixel(x, y, PAL[19])
	return _texture(im)

static func tile_cave_wall() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[18])
	for y in 16:
		for x in 16:
			var n := (x * 7 + y * 13) % 5
			if n == 0:
				im.set_pixel(x, y, PAL[19])
			elif n == 3:
				im.set_pixel(x, y, PAL[22])
	return _texture(im)

static func tile_castle_floor(v: int = 0) -> ImageTexture:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[14])
	for y in 16:
		for x in 16:
			if y % 4 == 0:
				im.set_pixel(x, y, PAL[15].darkened(0.4))
			elif (x + y) % 6 == 0:
				im.set_pixel(x, y, PAL[22].lightened(0.08))
	return _texture(im)

static func tile_castle_wall() -> ImageTexture:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[22])
	for y in 16:
		var off: int = (y / 4) * 4
		for x in 16:
			if y % 4 == 0 or (x + off) % 8 == 0:
				im.set_pixel(x, y, PAL[0])
	return _texture(im)

# Big structure tiles (48x48), auto-enclosed by grass background
static func structure_tower() -> ImageTexture:
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[12])
	for y in range(4, 48):
		for x in range(12, 36):
			var c: Color = PAL[22]
			if y % 5 == 0:
				c = PAL[0]
			if x == 12 or x == 35:
				c = PAL[0]
			im.set_pixel(x, y, c)
	for y in range(0, 5):
		for x in range(10, 38):
			var c: Color = PAL[13]
			if x == 10 or x == 37 or y == 0:
				c = PAL[0]
			im.set_pixel(x, y, c)
	for y in range(20, 34):
		for x in range(20, 28):
			var c: Color = PAL[18]
			if x == 20 or x == 27 or y == 33:
				c = PAL[0]
			im.set_pixel(x, y, c)
	return _texture(im)

static func structure_gate() -> ImageTexture:
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	_fill(im, PAL[22])
	for y in 48:
		for x in 48:
			var edge := x < 2 or x > 45 or y < 2 or y > 45
			var c: Color = PAL[0 if edge else 22]
			im.set_pixel(x, y, c)
	for y in range(14, 48):
		for x in range(16, 32):
			var c: Color = PAL[14]
			if x == 16 or x == 31 or y == 47:
				c = PAL[0]
			im.set_pixel(x, y, c)
	for y in range(14, 48):
		for x in range(16, 32):
			if y % 9 == 0 and x % 4 == 0:
				im.set_pixel(x, y, PAL[21])
	return _texture(im)

static func _fill(im: Image, c: Color) -> void:
	for y in im.get_height():
		for x in im.get_width():
			im.set_pixel(x, y, c)

static func chest_closed() -> ImageTexture:
	return outlined([
		"..77777777..",
		".7888888887.",
		"788888888887",
		"788888888887",
		"788888888887",
		"788777777887",
		"788888888887",
	])

static func chest_open() -> ImageTexture:
	return outlined([
		".7........7.",
		".7777777777.",
		"788888888887",
		"788888888887",
		"799999999997",
		"788888888887",
		"788888888887",
	])

static func tile_fountain_alt() -> ImageTexture:
	return outlined([
		"................",
		"......9999......",
		".....9AAAA9.....",
		"....9AAAAAA9....",
		"...9AAAAAAAA9...",
		"...NMMMMMMMNN...",
		"..NMMMMMMMMMNN..",
		".NMMAAAAAAAMMNN.",
		".NMABABABABAMNN.",
		".NMMBBBBBBBBMNN.",
		".NMMABABBABANNN.",
		".NMMBBBBBBBBMNN.",
		"..NMMMMMMMMMNN..",
		"...NNMMMMMMNN...",
		"....NNNNNNNN....",
		"................",
	])

static func signpost() -> ImageTexture:
	return outlined([
		"...888...........",
		"..8777778........",
		".878888878.......",
		"..88888888.......",
		"....88...........",
		"....88...........",
		"....88...........",
		"....88...........",
		"...888...........",
	])

static func exit_pad() -> ImageTexture:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	_fill(im, Color8(0, 0, 0, 0))
	for y in 16:
		for x in 16:
			var d: int = absi(y - 8) + absi(x - 8)
			if d < 7:
				var a := 0.55 + 0.2 * sin(x * 0.7 + y * 0.5)
				im.set_pixel(x, y, Color8(255, 241, 209, int(a * 255)))
			if d == 7:
				im.set_pixel(x, y, Color8(216, 174, 96, 180))
	return _texture(im)

# ------------------------------------------------------------ characters 16x24
# Returns {"down","up","side"} textures. side faces RIGHT; flip for left.
static func human(tunic: int, hair_c: int, skin: int = 2, hat: int = -1) -> Dictionary:
	# Placeholders: o outline, H hat/hair, f/s/S skin+face, T/t tunic, b boots
	var m := {"o": 0, "H": (hat if hat >= 0 else hair_c), "f": skin, "s": skin, "S": 1, "T": tunic, "t": tunic, "b": 8}
	var down := outlined(_sub([
		"................",
		".....oooooo.....",
		"....oHHHHHHo....",
		"...oHHHHHHHHo...",
		"...oHffffffHo...",
		"...oHf0ss0fo....",
		"...oHfssssfo....",
		"...oHfsSSsfo....",
		"....oHffffo.....",
		".....oooooo.....",
		"...ooTTTTTToo...",
		"..oTtTTTTTTtTo..",
		"..oTTTTTTTTTTo..",
		"...oTTTTTTTTo...",
		"...oTtTTTTtTo...",
		"....oTTTTTTo....",
		".....ob.ob.o....",
		".....ob..obo....",
		"......oo..oo....",
	], m))
	var up := outlined(_sub([
		"................",
		".....oooooo.....",
		"....oHHHHHHo....",
		"...oHHHHHHHHo...",
		"...oHHHHHHHHo...",
		"...oHHHHHHHHo...",
		"...oHHHHHHHHo...",
		"...oHHHHHHHHo...",
		"....oHHHHHHo....",
		".....oooooo.....",
		"...ooTTTTTToo...",
		"..oTtTTTTTTtTo..",
		"..oTTTTTTTTTTo..",
		"...oTTTTTTTTo...",
		"...oTTTTTTTTo...",
		"....oTTTTTTo....",
		".....ob.ob.o....",
		".....ob..obo....",
		"......oo..oo....",
	], m))
	var side := outlined(_sub([
		"................",
		"....ooooooo.....",
		"...oHHHHHHHo....",
		"..oHHHHHHHHHo...",
		"..oHffffffffo...",
		"..oHf0sss0sfo...",
		"..oHffsssssfo...",
		"...oHfssssfo....",
		"....ooooooo.....",
		"...ooTTTTTToo...",
		"..oTTTtTTTTTo...",
		".oTTTTTTTTTTo...",
		".oTTTTTTTTTTo...",
		".oTtTTTTTTtTo...",
		"..oTTTTTTTTo....",
		"...ob..ob.......",
		"...ob..obo......",
		"....oo..oo......",
	], m))
	return {"down": down, "up": up, "side": side}

static func _sub(rows: Array, m: Dictionary) -> Array:
	# Palette indices 0..31 as single chars: '0'-'9' = 0..9, 'a'-'v' = 10..31
	# (_hex() maps a-z back to 10..35, so indices up to 31 round-trip).
	var hexd := "0123456789abcdefghijklmnopqrstuv"
	var out: Array = []
	for r in rows:
		var s := ""
		for ch in String(r):
			if ch == ".":
				s += "."
			else:
				var v: int = m.get(ch, 0)
				s += hexd[v % hexd.length()]
		out.append(s)
	return out

# Preset villagers.
static func elder() -> Dictionary:
	return human(13, 3, 2, 22)   # grey robe, helmet-grey hair

static func guardman() -> Dictionary:
	return human(22, 4, 2, 22)   # steel armour + helmet

static func shopkeep() -> Dictionary:
	return human(7, 4, 2)        # gold apron

static func villager_woman() -> Dictionary:
	return human(10, 3, 2)       # sky-blue dress

static func kid() -> Dictionary:
	return human(5, 3, 2)        # green tunic like the hero

static func spirit() -> ImageTexture:
	return outlined([
		"................",
		"................",
		"................",
		"......9999......",
		".....9AAAA9.....",
		"....9AAAAAA9....",
		"...9AA9AA9AA9...",
		"...9AAAAAAAA9...",
		"..9AAAAAAAAAA9..",
		"..9AA9AAAA9AA9..",
		"..9AAAAAAAAAA9..",
		"...9AAAA9AAA9...",
		"....9AAAAAA9....",
		".9..9AA9AA9..9..",
		"..99.9AAA9.99...",
		"...9..999..9....",
	])

static func dragon() -> ImageTexture:
	return outlined([
		"....55......55..........",
		"...5665....5665.........",
		"..56666555566665........",
		"..56GGGGGGGGGG65........",
		"...5GGGGGGGGGG5.........",
		"..5GGG7GGGG7GGG5........",
		".5GGGGGGGGGGGGGG5.......",
		"5GGGG55GGGG55GGGG5......",
		"5GGGGGGGGGGGGGGGG5......",
		".5GGGGGGGGGGGGGG5.......",
		"..5GGGGGGGGGGGG5........",
		"...5GGGGGGGGGG5.........",
		"....55GGGGGG55..........",
		"......555555............",
		".....5GGGGGG5...........",
		"....5GGGGGGGG5..........",
		"...5GGGGGGGGGG5.........",
		"..5GGGGGGGGGGGG5........",
		".5GGGGGGGGGGGGGG5.......",
		"5GGGGGGGGGGGGGGGGG5.....",
	])

static func shadowking() -> ImageTexture:
	return outlined([
		"...77........77...",
		"..714444444417....",
		".71444444444417...",
		".7144K4444K4417...",
		".71444444444417...",
		"..714444444417....",
		"..71444444441 7...",
		".71444444444441...",
		"714444444444441...",
		"714444444444417...",
		".714444444441 7...",
		"..77144444417.....",
		"....77144177......",
		"......7777........",
	])

static func enemy_blob() -> ImageTexture:
	return outlined([
		"................",
		"................",
		"................",
		"................",
		"......FFFF......",
		".....FFFFFF.....",
		"....FF0FF0FF....",
		"...FFFFFFFFFF...",
		"..FFFFFFFFFFFF..",
		"..FFFgFFFFgFFF..",
		"..FFFFFFFFFFFF..",
		"...FFFFFFFFFF...",
		"....FFFFFFFF....",
		"................",
	])

static func enemy_bat() -> ImageTexture:
	return outlined([
		"................",
		"................",
		"..F..........F..",
		".FFF........FFF.",
		".FFFF......FFFF.",
		"..FFFFFFFFFFFF..",
		"...FF0FFFF0FF...",
		"...FFFFFFFFFF...",
		"....FFFggFFF....",
		".....FFFFFF.....",
		"......FFFF......",
		"................",
	])

static func enemy_skin(k: String) -> ImageTexture:
	match k:
		"blob":
			return enemy_blob()
		"bat":
			return enemy_bat()
		"golem":
			return enemy_golem()
		"wraith":
			return enemy_wraith()
		"knight":
			return enemy_knight()
		"dragon":
			return dragon()
		"king":
			return shadowking()
	return enemy_blob()

static func enemy_golem() -> ImageTexture:
	return outlined([
		"................",
		".....MMMM.......",
		"....MNNNNNM.....",
		"...MNN0NN0NM....",
		"...MNNNNNNNM....",
		"..MMNNNNNNNMM...",
		".MMNNNNNNNNNMM..",
		".MMNnNNNNNnNMM..",
		".MMNNNNNNNNNMM..",
		"..MMNNNNNNNMM...",
		"...MMNNNNNMM....",
		"..MMNNNNNNNMM...",
		".MMnNNNNNNNnMM..",
		"MMNNNNNNNNNNNMM.",
		"MMMMMMMMMMMMMMM.",
		"................",
	])

static func enemy_wraith() -> ImageTexture:
	return outlined([
		"................",
		"................",
		".....000000.....",
		"....0EFFFF0.....",
		"...0EFFFFFF0....",
		"...0EF0FF0F0....",
		"...0EFFFFFF0....",
		"..0EEFFFFFFE0...",
		"..0EFFFFFFFF0...",
		"..0EEFFFFFFE0...",
		"...0E0E0E0E0....",
		"....0.0.0.0.....",
		"................",
	])

static func enemy_knight() -> ImageTexture:
	return outlined([
		"................",
		".....MMMM.......",
		"....MNNNNNM.....",
		"...MNN0NN0NM....",
		"...MNNNNNNNM....",
		"....MMMMMMM.....",
		"...MNNNNNNNM....",
		"..MMNnNNNnNMM...",
		".MMNNNNNNNNNMM..",
		".MMnNNNNNNNnMM..",
		"..MMNNNNNNMM....",
		"...MMNNNNMM.....",
		"..MMNNMMNNMM....",
		".MMNNM..MNNMM...",
		"..MMM....MMM....",
	])



# ---------------------------------------------------------------- v1.1 additions
## Iron brazier with a living flame, used in the castle courtyard.
static func tile_brazier() -> ImageTexture:
	return outlined([
		"................",
		"......LL........",
		".....LLL........",
		"....L7LLL.......",
		"....LL7LL.......",
		"...L7LLLLL......",
		"...LLLLL7L......",
		"....LLLLLL......",
		"....MMMMMM......",
		"...MNNNNNNM.....",
		"...MNMMMMNM.....",
		"....MNNNNM......",
		"......MM........",
		".....MMM........",
		"....MMMMM.......",
		"....MNMNM.......",
	])

## Dig-site crack decal: freshly disturbed soil with a glint.
static func tile_dig_crack() -> ImageTexture:
	return outlined([
		"................",
		"................",
		"................",
		"................",
		"......ooo.......",
		".....o888o......",
		"....o888888o....",
		"...o88888888o...",
		"....o888888o....",
		".....o8888o.....",
		"......o88o......",
		".......oo.......",
		"................",
		"................",
		"................",
		"................",
	])

## Small status badge: poison droplet / stun star.
static func status_icon(kind: String) -> ImageTexture:
	if kind == "stun":
		return outlined([
			"....o......",
			"...o7o.....",
			"..o777o....",
			"...o7o.....",
			"....o......",
		])
	return outlined([
		"....o......",
		"...oGo.....",
			"..oGGGo....",
			"..oGGGo....",
			"...oGo.....",
			"....o......",
	])

## Small 9x9 spark texture used for spell / crit bursts (white so modulate works).
static func spark_tex() -> ImageTexture:
	var im := Image.create(5, 5, false, Image.FORMAT_RGBA8)
	for y in 5:
		for x in 5:
			if x == 2 or y == 2 or (x == 1 and y == 1) or (x == 3 and y == 1) or (x == 1 and y == 3) or (x == 3 and y == 3):
				im.set_pixel(x, y, Color(1, 1, 1, 1))
	return _texture(im)
