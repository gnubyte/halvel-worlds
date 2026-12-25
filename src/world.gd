extends Node2D
class_name World

const GDATA := preload("res://src/gdata.gd")

## Overworld: builds a map from GDATA chars, moves the hero with collision,
## y-sorted actors, camera follow, NPC/exit/chest/encounter logic, ambient FX.

signal encounter(enemy: Dictionary, idx: int, area: String)
signal talk(npc: Dictionary)
signal chest(idx: int, contents: Dictionary, pos: Vector2)
signal exit_to(to: String, tx: int, ty: int)
signal sign_read(text: String)

const TS := 16
const SPEED := 92.0

var main: Node = null            # main.gd, set by creator
var area_id := ""
var area: Dictionary = {}
var player: Node2D              # holds Sprite2D child; we move this
var body: Sprite2D
var cam: Camera2D
var ysort: Node2D
var tiles: Node2D
var fx: Node2D
var light: PointLight2D
var canvas_mod: CanvasModulate
var npcs: Array = []             # {node, data}
var ENEMY_TEX := {}             # skin -> ImageTexture
var enemy_nodes: Array = []      # {node, data, idx, taken:bool}
var chests: Array = []           # {node,label,data,idx}
var digs: Array = []             # {node,data,idx,pos}
var water_phase := 0.0
var crystal_phase := 0.0
var facing := Vector2.DOWN
var moving := false
var anim_t := 0.0
var open_chests := {}            # area -> {idx:true}; persisted in main
var hero_texes: Dictionary = {}
var enabled := true

func _ready() -> void:
	ysort = Node2D.new()
	ysort.name = "YSort"
	ysort.y_sort_enabled = true
	tiles = Node2D.new()
	tiles.name = "Tiles"
	fx = Node2D.new()
	fx.name = "FX"
	canvas_mod = CanvasModulate.new()
	canvas_mod.name = "Tint"
	light = PointLight2D.new()
	light.enabled = false
	add_child(tiles)
	add_child(ysort)
	add_child(fx)
	add_child(canvas_mod)
	add_child(light)
	var gfx = load("res://src/gfx.gd")
	ENEMY_TEX["blob"] = gfx.enemy_blob()
	ENEMY_TEX["bat"] = gfx.enemy_bat()
	ENEMY_TEX["golem"] = gfx.enemy_golem()
	ENEMY_TEX["wraith"] = gfx.enemy_wraith()
	ENEMY_TEX["knight"] = gfx.enemy_knight()
	ENEMY_TEX["dragon"] = gfx.dragon()
	ENEMY_TEX["king"] = gfx.shadowking()
	hero_texes = gfx.human(5, 3, 2)
	set_process(true)

func build(id: String, hero_pos: Vector2) -> void:
	area_id = id
	area = GDATA.AREAS[id]
	_clear()
	# ---- ground tiles
	var rows: Array = area["rows"]
	var gfx = load("res://src/gfx.gd")
	var grass_a: ImageTexture = gfx.tile_grass(0)
	var grass_b: ImageTexture = gfx.tile_grass(1)
	var path_a: ImageTexture = gfx.tile_path(0)
	var path_b: ImageTexture = gfx.tile_path(1)
	var snow_a: ImageTexture = gfx.tile_snow()
	var ice_t: ImageTexture = gfx.tile_ice()
	var cf_a: ImageTexture = gfx.tile_cave_floor(0)
	var cf_b: ImageTexture = gfx.tile_cave_floor(1)
	cw_tex = gfx.tile_cave_wall()
	sf_a = gfx.tile_stone_floor(0)
	sf_b = gfx.tile_stone_floor(1)
	wall_tex = gfx.tile_castle_wall()
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var s := Sprite2D.new()
			s.centered = false
			s.position = Vector2(x * TS, y * TS)
			match r[x]:
				"G", "g":
					s.texture = grass_a if (x + y) % 2 == 0 else grass_b
				"P":
					s.texture = path_a if (x * 3 + y) % 2 == 0 else path_b
					s.modulate = Color8(255, 244, 214)
				"S":
					s.texture = snow_a
				"I":
					s.texture = ice_t
				"C":
					s.texture = cf_a if (x + y) % 2 == 0 else cf_b
				"c":
					s.texture = cw_tex
				"s":
					s.texture = sf_a if (x + y) % 3 != 0 else sf_b
				"w":
					s.texture = wall_tex
				"T":
					s.texture = grass_a
				"N":
					s.texture = grass_a
				"H":
					s.texture = grass_a
				"F":
					s.texture = grass_a
				_:
					s.texture = grass_a
			tiles.add_child(s)
	# ---- water animation texture (village fountain pool surroundings)
	water_tex_a = gfx.tile_water(0)
	water_tex_b = gfx.tile_water(3)
	# ---- structures: houses run-length scaled, trees, fountain
	var tree_t: ImageTexture = gfx.tile_tree()
	var pine_t: ImageTexture = gfx.tile_pine()
	var house_t: ImageTexture = gfx.tile_house(5, 14)
	var fountain_t: ImageTexture = gfx.tile_fountain()
	fountain_tex_b = gfx.tile_fountain_alt()
	for y in rows.size():
		var r: String = rows[y]
		var x := 0
		while x < r.length():
			var ch := r[x]
			if ch == "H":
				var x0 := x
				while x < r.length() and r[x] == "H":
					x += 1
				var w: int = x - x0
				# A house is a rectangle of H tiles spanning several rows. Draw ONE
				# sprite per house, covering the whole run, so its drawn body ends
				# exactly where the solid H tiles end (no sprite overhang onto the
				# walkable row below — that is what made houses look walk-through).
				if y > 0 and GDATA.tile_at(area, x0, y - 1) == "H":
					continue   # already drawn as part of the house above
				var h := 1
				while y + h < rows.size():
					var r2: String = rows[y + h]
					var full := true
					for cx in range(x0, x):
						if cx >= r2.length() or r2[cx] != "H":
							full = false
							break
					if not full:
						break
					h += 1
				var sp := Sprite2D.new()
				sp.texture = house_t
				sp.centered = false
				var tex_h: float = float(house_t.get_height())
				# 16px roof overhang above the first H row, then h rows of body
				sp.scale = Vector2(float(w) * TS / 48.0, (float(h) * TS + 16.0) / tex_h)
				# y-sort anchor at the bottom of the house (so the hero passes in
				# front when walking below it, and behind the roof when above)
				sp.position = Vector2(x0 * TS, (y + h) * TS)
				sp.offset = Vector2(0, -tex_h)
				ysort.add_child(sp)
				continue
			var sp2 := Sprite2D.new()
			sp2.centered = false
			sp2.position = Vector2(x * TS, y * TS)
			if ch == "T":
				sp2.texture = tree_t
				sp2.position.y = y * TS + TS - 2
				sp2.offset = Vector2(0, -30)
				ysort.add_child(sp2)
			elif ch == "N":
				sp2.texture = pine_t
				sp2.position.y = y * TS + TS - 2
				sp2.offset = Vector2(0, -30)
				ysort.add_child(sp2)
			elif ch == "F":
				fountain_node = sp2
				sp2.texture = fountain_t
				ysort.add_child(sp2)
			else:
				sp2.queue_free()
				x += 1
				continue
			x += 1
	# ---- props (flowers, mushrooms, crystals, rocks)
	for p in area.get("props", []):
		var sp := Sprite2D.new()
		sp.centered = false
		sp.position = Vector2(p.x * TS, p.y * TS)
		var kind: String = p["c"]
		if kind == "f":
			sp.texture = gfx.tile_flower(randi() % 5)
		elif kind == "m":
			sp.texture = gfx.tile_mushroom()
		elif kind == "k":
			sp.texture = gfx.tile_crystal(true)
			crystals.append(sp)
		elif kind == "r":
			sp.texture = gfx.tile_rock()
		elif kind == "b":
			sp.texture = gfx.tile_brazier()
		tiles.add_child(sp)
	# crystal tiles in-map shimmer
	_collect_char("k", crystals)
	# ---- chests
	var chest_c: ImageTexture = gfx.chest_closed()
	var chest_o: ImageTexture = gfx.chest_open()
	chests.clear()
	for i in area.get("chests", []).size():
		var c: Dictionary = area["chests"][i]
		var opened: bool = main != null and main.is_chest_open(area_id, i)
		var sp := Sprite2D.new()
		sp.centered = false
		sp.position = Vector2(c.x * TS + 2, c.y * TS + 4)
		sp.texture = chest_o if opened else chest_c
		ysort.add_child(sp)
		chests.append({"node": sp, "data": c, "idx": i, "open_tex": chest_o})
	# ---- signs
	var sign_t: ImageTexture = gfx.signpost()
	for s in area.get("signs", []):
		var sp := Sprite2D.new()
		sp.texture = sign_t
		sp.centered = false
		sp.position = Vector2(s.x * TS + 2, s.y * TS)
		ysort.add_child(sp)
		signs.append({"pos": Vector2(s.x * TS + 8, s.y * TS + 8), "text": s["text"], "node": sp})
	# ---- dig sites (hidden caches)
	digs.clear()
	var dig_t: ImageTexture = gfx.tile_dig_crack()
	for i in area.get("digs", []).size():
		var d: Dictionary = area["digs"][i]
		var dug: bool = main != null and main.is_dig_dug(area_id, i)
		var sp := Sprite2D.new()
		sp.centered = false
		sp.position = Vector2(d.x * TS, d.y * TS)
		sp.texture = dig_t
		sp.modulate = Color(1, 1, 1, 0.35 if dug else 1.0)
		sp.visible = not dug
		tiles.add_child(sp)
		digs.append({"node": sp, "data": d, "idx": i, "pos": Vector2(d.x * TS + 8, d.y * TS + 8)})
	# ---- exit pads (visual)
	for e in area.get("exits", []):
		var pad := Sprite2D.new()
		pad.centered = false
		pad.texture = gfx.exit_pad()
		pad.position = Vector2(e.x * TS, e.y * TS)
		pad.modulate = Color(1, 1, 1, 0.85)
		tiles.add_child(pad)
		pad.z_index = 1
	# ---- NPCs
	npcs.clear()
	for n in area.get("npcs", []):
		var skin: String = n["skin"]
		var texes := {}
		if skin == "spirit":
			var t: ImageTexture = gfx.spirit()
			texes = {"down": t, "up": t, "side": t}
		else:
			texes = _skin_texes(skin)
		var root := Node2D.new()
		root.position = Vector2(n.x * TS + 8, n.y * TS + 14)
		var sp := Sprite2D.new()
		sp.texture = texes["down"]
		sp.position = Vector2(0, -10)
		root.add_child(sp)
		var lbl := Label.new()
		lbl.text = n["name"].split(" ")[0]
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color8(255, 241, 209))
		lbl.add_theme_color_override("font_outline_color", Color8(24, 20, 37))
		lbl.add_theme_constant_override("outline", 2)
		lbl.position = Vector2(-12, -34)
		lbl.size = Vector2(40, 12)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(lbl)
		ysort.add_child(root)
		npcs.append({"node": root, "spr": sp, "data": n, "texes": texes, "t": randf() * 3.0})
	# ---- enemies
	enemy_nodes.clear()
	for i in area.get("enemies", []).size():
		var e: Dictionary = area["enemies"][i]
		if main != null and main.enemy_dead(area_id, i):
			continue
		var sp := Sprite2D.new()
		sp.texture = ENEMY_TEX[e["skin"]]
		sp.position = Vector2(e.x * TS + 8, e.y * TS + 10)
		if e.get("miniboss", "") != "":
			sp.scale = Vector2(1.5, 1.5)
		if e.get("final", false):
			sp.scale = Vector2(2.2, 2.2)
		ysort.add_child(sp)
		enemy_nodes.append({"node": sp, "data": e, "idx": i, "t": randf() * 6.28})
	# ---- hero
	player = Node2D.new()
	player.name = "Hero"
	body = Sprite2D.new()
	body.texture = hero_texes["down"]
	body.position = Vector2(0, -11)
	player.add_child(body)
	player.position = hero_pos
	ysort.add_child(player)
	# ---- camera
	cam = Camera2D.new()
	cam.position = player.position
	cam.zoom = Vector2(1, 1)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	add_child(cam)
	cam.make_current()
	_lim_cam()
	# ---- ambience
	var amb: Color = area.get("ambient", Color(0, 0, 0, 0))
	canvas_mod.color = Color(1, 1, 1) if amb.a <= 0.01 else Color(amb.r, amb.g, amb.b).lightened(0.55)
	if area.get("darkness", false):
		canvas_mod.color = Color(0.42, 0.42, 0.58)
		light.enabled = true
		light.texture = _light_tex()
		light.energy = 1.1
		light.texture_scale = 9.0
		_add_sparkles()
	else:
		light.enabled = false
	enabled = true

func _skin_texes(key: String) -> Dictionary:
	var gfx = load("res://src/gfx.gd")
	match key:
		"elder":
			return gfx.elder()
		"guardman":
			return gfx.guardman()
		"shopkeep":
			return gfx.shopkeep()
		"villager_woman":
			return gfx.villager_woman()
		"kid":
			return gfx.kid()
	return gfx.human(6, 4, 2)

func _clear() -> void:
	for c in tiles.get_children():
		c.queue_free()
	for c in ysort.get_children():
		c.queue_free()
	for c in fx.get_children():
		c.queue_free()
	npcs.clear()
	enemy_nodes.clear()
	chests.clear()
	digs.clear()
	crystals.clear()
	signs.clear()
	fountain_node = null

# --------------------------------------------------------------- per-frame
func _process(delta: float) -> void:
	if not enabled or player == null:
		return
	if grace > 0.0:
		grace = maxf(0.0, grace - delta)
	_animate_world(delta)
	_move_player(delta)
	_cam_follow()
	_check_triggers()

func _animate_world(delta: float) -> void:
	water_phase += delta
	crystal_phase += delta
	for cr in crystals:
		var m := 0.75 + 0.25 * sin(crystal_phase * 2.0 + cr.position.x * 0.05)
		cr.modulate = Color(m, m, m * 1.05, 1.0)
	if fountain_node != null:
		var k := int(water_phase * 2.0) % 2
		fountain_node.texture = fountain_tex_a if k == 0 else fountain_tex_b
	for e in enemy_nodes:
		var t: float = e["t"] + delta
		e["t"] = t
		var n: Node2D = e["node"]
		n.position.x = n.position.x + sin(t * 0.8) * 0.05
		n.position.y = n.position.y + cos(t * 1.7) * 0.04
	for n in npcs:
		var t2: float = n["t"] + delta
		n["t"] = t2
		var nn: Node2D = n["node"]
		nn.position.y = nn.position.y + sin(t2 * 1.4) * 0.012
	if light != null and light.enabled and player != null:
		light.position = player.position + Vector2(0, -6)

func _move_player(delta: float) -> void:
	var v := Vector2.ZERO
	if Input.is_action_pressed("mv_left"):
		v.x -= 1
	if Input.is_action_pressed("mv_right"):
		v.x += 1
	if Input.is_action_pressed("mv_up"):
		v.y -= 1
	if Input.is_action_pressed("mv_down"):
		v.y += 1
	moving = v != Vector2.ZERO
	if moving:
		v = v.normalized()
		if absf(v.x) > absf(v.y):
			facing = Vector2.RIGHT if v.x > 0 else Vector2.LEFT
		else:
			facing = Vector2.DOWN if v.y > 0 else Vector2.UP
		_set_hero_tex()
		var nx := player.position + v * SPEED * delta
		if _can_stand(nx):
			player.position = nx
		else:
			var try_x := Vector2(nx.x, player.position.y)
			if _can_stand(try_x):
				player.position = try_x
			else:
				var try_y := Vector2(player.position.x, nx.y)
				if _can_stand(try_y):
					player.position = try_y
		anim_t += delta
		body.offset.y = -11.0 + (1.0 if fmod(anim_t, 0.4) < 0.2 else 0.0)
	else:
		body.offset.y = -11.0
		anim_t = 0.0

func _set_hero_tex() -> void:
	if facing == Vector2.DOWN:
		body.texture = hero_texes["down"]
		body.flip_h = false
	elif facing == Vector2.UP:
		body.texture = hero_texes["up"]
		body.flip_h = false
	else:
		body.texture = hero_texes["side"]
		body.flip_h = facing == Vector2.LEFT

func _can_stand(p: Vector2) -> bool:
	# feet hitbox 10x8 around p
	for off in [Vector2(-4, 0), Vector2(4, 0), Vector2(0, 2), Vector2(0, -2), Vector2(-4, 2), Vector2(4, 2)]:
		var q: Vector2 = p + off
		var tx := int(floor(q.x / TS))
		var ty := int(floor(q.y / TS))
		var a: Dictionary = GDATA.AREAS[area_id]
		var ch: String = GDATA.tile_at(a, tx, ty)
		if ch == " " or GDATA.solid(a, tx, ty):
			# allow standing on exit pad chars handled separately (they are on floor chars)
			return false
	# chest / sign / npc body block
	for c in chests:
		if not main.is_chest_open(area_id, c["idx"]):
			var cp: Vector2 = c["node"].position + Vector2(6, 6)
			if p.distance_to(cp) < 7.0:
				return false
	for s in signs:
		if p.distance_to(s["pos"]) < 6.0:
			return false
	return true

func _cam_follow() -> void:
	if cam == null:
		return
	cam.position = cam.position.lerp(player.position, 0.16)
	_lim_cam()

func _lim_cam() -> void:
	var rows: int = (GDATA.AREAS[area_id]["rows"] as Array).size()
	var cols: int = (GDATA.AREAS[area_id]["rows"][0] as String).length()
	var half := get_viewport_rect().size * 0.5 / cam.zoom
	cam.position.x = clampf(cam.position.x, half.x - 8, cols * TS - half.x + 8)
	cam.position.y = clampf(cam.position.y, half.y - 8, rows * TS - half.y + 8)

func _check_triggers() -> void:
	var p := player.position
	# exits
	for e in GDATA.AREAS[area_id].get("exits", []):
		var ep := Vector2(e.x * TS + 8, e.y * TS + 8)
		if p.distance_to(ep) < 16.0:
			enabled = false
			exit_to.emit(e["to"], e["tx"], e["ty"])
			return
	# encounters
	for en in enemy_nodes:
		var n: Node2D = en["node"]
		if OS.get_environment("HVTRACE") != "" and Engine.get_process_frames() % 60 == 0:
			print("HVDBG wtrig p=", p, " en=", n.position, " d=", p.distance_to(n.position), " grace=", grace)
		if p.distance_to(n.position) < 18.0:
			if grace > 0.0:
				continue
			if main != null and main.state != "play":
				continue
			enabled = false
			encounter.emit(en["data"], en["idx"], area_id)
			return

var grace := 0.0
func set_grace(t: float) -> void:
	grace = t

func is_moving() -> bool:
	return moving

# --------------------------------------------------------------- interact
func nearest_interactable() -> Dictionary:
	var p := player.position
	var best := {}
	var bd := 34.0
	for n in npcs:
		var d: float = p.distance_to(n["node"].position)
		if d < bd:
			bd = d
			best = {"kind": "npc", "data": n["data"]}
	for c in chests:
		if main.is_chest_open(area_id, c["idx"]):
			continue
		var cp: Vector2 = c["node"].position + Vector2(6, 6)
		var d2: float = p.distance_to(cp)
		if d2 < bd:
			bd = d2
			best = {"kind": "chest", "idx": c["idx"], "data": c["data"]}
	for s in signs:
		var d3: float = p.distance_to(s["pos"])
		if d3 < bd:
			bd = d3
			best = {"kind": "sign", "text": s["text"]}
	for dg in digs:
		if main != null and main.is_dig_dug(area_id, dg["idx"]):
			continue
		var d4: float = p.distance_to(dg["pos"])
		if d4 < bd:
			bd = d4
			best = {"kind": "dig", "idx": dg["idx"], "data": dg["data"]}
	return best

func open_dig_visual(idx: int) -> void:
	for dg in digs:
		if dg["idx"] == idx:
			dg["node"].visible = false

func open_chest_visual(idx: int) -> void:
	for c in chests:
		if c["idx"] == idx:
			c["node"].texture = c["open_tex"]

# ------------------------------------------------------------ helpers/state
var crystals: Array = []
var signs: Array = []
var fountain_node: Sprite2D = null
var fountain_tex_a: ImageTexture = null
var fountain_tex_b: ImageTexture = null
var cw_tex: ImageTexture = null
var wall_tex: ImageTexture = null
var water_tex_a: ImageTexture = null
var water_tex_b: ImageTexture = null
var sf_a: ImageTexture = null
var sf_b: ImageTexture = null

func _collect_char(ch: String, into: Array) -> void:
	var rows: Array = GDATA.AREAS[area_id]["rows"]
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			if r[x] == ch:
				var sp := Sprite2D.new()
				var gfx = load("res://src/gfx.gd")
				sp.texture = gfx.tile_crystal(true)
				sp.centered = false
				sp.position = Vector2(x * TS, y * TS)
				tiles.add_child(sp)
				into.append(sp)

func _add_sparkles() -> void:
	var p := CPUParticles2D.new()
	p.amount = 14
	p.lifetime = 3.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(300, 160)
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.color = Color8(150, 180, 255)
	var dot := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	dot.fill(Color(1, 1, 1, 1))
	p.texture = ImageTexture.create_from_image(dot)
	fx.add_child(p)

var _light_cache: ImageTexture = null
func _light_tex() -> ImageTexture:
	if _light_cache != null:
		return _light_cache
	var s := 128
	var im := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := Vector2(s / 2.0, s / 2.0)
	for y in s:
		for x in s:
			var d: float = Vector2(x, y).distance_to(c) / (s / 2.0)
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			im.set_pixel(x, y, Color(1, 1, 1, a * a))
	_light_cache = ImageTexture.create_from_image(im)
	return _light_cache
