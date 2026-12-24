extends CanvasLayer
class_name Battle

## Turn-based combat overlay. Player menu -> resolve -> enemy turn -> repeat.
## Signals report outcome back to main.gd.

signal finished(won: bool, fled: bool, xp: int, gold: int, drops: Array)

const GDATA_C := preload("res://src/gdata.gd")
const GFX := preload("res://src/gfx.gd")
const UI := preload("res://src/hui.gd")
const SND := preload("res://src/audio.gd")

var main: Node = null
var enemy: Dictionary = {}
var e_hp: int = 0
var e_max: int = 0
var turn := "player"
var busy := false
var root: Control
var log_lbl: Label
var e_bar: ProgressBar
var p_bar: ProgressBar
var p_hp_lbl: Label
var e_spr: TextureRect
var e_name_lbl: Label
var buttons: Dictionary = {}
var shake_t := 0.0
var shake_node: Node2D = null
var flash_rect: ColorRect
var sfx_p: AudioStreamPlayer
var music_p: AudioStreamPlayer
var p_anim: Node2D
var hero_spr: Sprite2D

func _ready() -> void:
	layer = 20
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color8(18, 14, 32)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	# arena backdrop bands
	for i in 3:
		var band := ColorRect.new()
		band.color = [Color8(30, 24, 52), Color8(38, 30, 62), Color8(26, 22, 44)][i]
		band.position = Vector2(0, 60 + i * 70)
		band.size = Vector2(640, 70)
		root.add_child(band)
	var floorln := ColorRect.new()
	floorln.color = Color8(70, 60, 100)
	floorln.position = Vector2(0, 268)
	floorln.size = Vector2(640, 4)
	root.add_child(floorln)
	# hero
	p_anim = Node2D.new()
	p_anim.position = Vector2(150, 250)
	hero_spr = Sprite2D.new()
	var gfx := GFX
	hero_spr.texture = gfx.human(5, 3, 2)["down"]
	hero_spr.position = Vector2(0, -12)
	hero_spr.scale = Vector2(2.4, 2.4)
	hero_spr.modulate = Color8(255, 255, 255)
	p_anim.add_child(hero_spr)
	root.add_child(p_anim)
	# enemy
	e_spr = TextureRect.new()
	e_spr.position = Vector2(420, 130)
	e_spr.custom_minimum_size = Vector2(80, 80)
	e_spr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	e_spr.modulate = Color8(255, 255, 255)
	root.add_child(e_spr)
	e_name_lbl = UI.label("", 12, Color8(255, 241, 209))
	e_name_lbl.position = Vector2(420, 96)
	root.add_child(e_name_lbl)
	# enemy hp
	e_bar = UI.hp_bar(150, 12)
	e_bar.position = Vector2(420, 224)
	root.add_child(e_bar)
	# player panel (bottom left)
	var pp := UI.panel(Vector2(190, 74), true)
	pp.position = Vector2(24, 268)
	root.add_child(pp)
	var ph := UI.label("HERO", 10, UI.GOLD)
	ph.position = Vector2(10, 4)
	pp.add_child(ph)
	p_bar = UI.hp_bar(160, 10)
	p_bar.position = Vector2(10, 22)
	pp.add_child(p_bar)
	p_hp_lbl = UI.label("", 9)
	p_hp_lbl.position = Vector2(10, 40)
	pp.add_child(p_hp_lbl)
	# log panel (right bottom)
	var lp := UI.panel(Vector2(240, 74), true)
	lp.position = Vector2(376, 268)
	root.add_child(lp)
	log_lbl = UI.label("A wild foe draws near!", 10)
	log_lbl.position = Vector2(10, 6)
	log_lbl.size = Vector2(220, 60)
	log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lp.add_child(log_lbl)
	# menu (top right)
	var mp := UI.panel(Vector2(150, 118), true)
	mp.position = Vector2(474, 12)
	root.add_child(mp)
	buttons["atk"] = UI.button("Attack", 126, _on_attack)
	buttons["atk"].position = Vector2(12, 12)
	mp.add_child(buttons["atk"])
	buttons["mag"] = UI.button("Focus", 126, _on_focus)
	buttons["mag"].position = Vector2(12, 46)
	mp.add_child(buttons["mag"])
	buttons["potion"] = UI.button("Potion", 126, _on_potion)
	buttons["potion"].position = Vector2(12, 80)
	mp.add_child(buttons["potion"])
	buttons["run"] = UI.button("Run", 126, _on_run)
	buttons["run"].position = Vector2(12, 114)
	mp.custom_minimum_size = Vector2(150, 152)
	mp.add_child(buttons["run"])
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)
	sfx_p = AudioStreamPlayer.new()
	sfx_p.bus = "Master"
	add_child(sfx_p)
	music_p = AudioStreamPlayer.new()
	music_p.bus = "Master"
	add_child(music_p)
	set_process(true)

func start(e: Dictionary) -> void:
	enemy = e.duplicate()
	e_max = int(e["hp"])
	e_hp = e_max
	turn = "player"
	busy = false
	e_spr.texture = GFX.enemy_skin(e["skin"])
	var sc := 2.6
	if e.get("miniboss", "") != "":
		sc = 3.4
	if e.get("final", false):
		sc = 4.6
	e_spr.scale = Vector2(sc, sc)
	e_name_lbl.text = e.get("label", "Foe")
	if e.get("final", false) or e.get("miniboss", "") != "":
		_ply(SND.sfx("boss_roar"), -6.0)
	else:
		_ply(SND.sfx("battle_start"), -8.0)
	music_p.stream = SND.track("battle")
	music_p.volume_db = -12.0
	music_p.play()
	_refresh()
	log_lbl.text = "%s appears!" % e_name_lbl.text
	_set_buttons(true)

func _ply(s: AudioStreamWAV, db := 0.0) -> void:
	sfx_p.stream = s
	sfx_p.volume_db = db
	sfx_p.play()

func _refresh() -> void:
	e_bar.max_value = e_max
	e_bar.value = e_hp
	var hero = main.hero
	p_bar.max_value = hero.max_hp
	p_bar.value = hero.hp
	var f: Color = UI.hp_fill_for(float(hero.hp) / float(hero.max_hp))
	(p_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = f
	p_hp_lbl.text = "HP %d/%d  AT %d  LV %d" % [hero.hp, hero.max_hp, hero.atk_total(), hero.level]

func _set_buttons(on: bool) -> void:
	for k in ["atk", "mag", "potion", "run"]:
		buttons[k].disabled = not on or (k == "potion" and main.hero.count_item("potion") <= 0)

func _on_attack() -> void:
	if busy or turn != "player":
		return
	busy = true
	_set_buttons(false)
	_ply(SND.sfx("swing"), -6.0)
	await _lunge()
	var dmg: int = main.hero.strike()
	await _hit_enemy(dmg, true)

func _on_focus() -> void:
	if busy or turn != "player":
		return
	busy = true
	_set_buttons(false)
	main.hero.focus_pending = true
	log_lbl.text = "You steady your stance. Next blow lands harder!"
	await get_tree().create_timer(0.5).timeout
	_enemy_turn()

func _on_potion() -> void:
	if busy or turn != "player":
		return
	if main.hero.count_item("potion") <= 0:
		return
	busy = true
	_set_buttons(false)
	main.hero.consume("potion")
	main.hero.heal(20)
	_ply(SND.sfx("pickup"), -4.0)
	log_lbl.text = "You drink a potion. Warm light mends your wounds."
	_flash(Color8(120, 255, 160, 90))
	_refresh()
	await get_tree().create_timer(0.6).timeout
	_enemy_turn()

func _on_run() -> void:
	if busy or turn != "player":
		return
	busy = true
	_set_buttons(false)
	var ok: bool = randf() < 0.75 or (not enemy.get("final", false))
	if ok:
		log_lbl.text = "You slip away..."
		_ply(SND.sfx("menu"), -6.0)
		await get_tree().create_timer(0.5).timeout
		_end(false, true)
	else:
		log_lbl.text = "No escape! The foe blocks the path!"
		await get_tree().create_timer(0.6).timeout
		_enemy_turn()

# ------------------------------------------------------------- resolution
func _hit_enemy(dmg: int, direct: bool) -> void:
	if main.hero.focus_pending:
		dmg = int(dmg * 1.6)
		main.hero.focus_pending = false
	e_hp = maxi(0, e_hp - dmg)
	_ply(SND.sfx("hit"), -4.0)
	_shake(e_spr, 6.0)
	_flash(Color8(255, 255, 255, 70))
	log_lbl.text = "You strike for %d damage!" % dmg
	_refresh()
	await get_tree().create_timer(0.55).timeout
	if e_hp <= 0:
		_win()
	else:
		_enemy_turn()

func _enemy_turn() -> void:
	turn = "enemy"
	var hero_dmg: int = int(enemy["atk"]) + (1 + randi() % 3) - main.hero.def_total()
	hero_dmg = maxi(1, hero_dmg)
	main.hero.take_damage(hero_dmg)
	_ply(SND.sfx("hurt"), -4.0)
	_shake(p_anim, 5.0)
	_flash(Color8(255, 90, 90, 60))
	log_lbl.text = "%s hits you for %d!" % [e_name_lbl.text, hero_dmg]
	_refresh()
	await get_tree().create_timer(0.55).timeout
	if main.hero.hp <= 0:
		_lose()
		return
	turn = "player"
	busy = false
	_set_buttons(true)

func _win() -> void:
	var xp: int = int(enemy["xp"])
	var gold: int = int(enemy["gold"])
	var drops: Array = []
	if randf() < 0.35:
		drops.append("potion")
	var bonus := 1
	if enemy.get("final", false):
		bonus = 2
		_ply(SND.sfx("victory"), 0.0)
	else:
		_ply(SND.sfx("levelup"), -2.0)
	log_lbl.text = "Victory! +%d XP, +%d gold" % [xp, gold]
	music_p.stop()
	await get_tree().create_timer(1.0).timeout
	_end(true, false, xp, gold, drops)

func _lose() -> void:
	log_lbl.text = "You fall... darkness takes you."
	_ply(SND.sfx("defeat"), 0.0)
	music_p.stop()
	await get_tree().create_timer(1.2).timeout
	_end(false, false)

func _end(won: bool, fled: bool, x := 0, g := 0, drops: Array = []) -> void:
	music_p.stop()
	finished.emit(won, fled, x, g, drops)

func close() -> void:
	music_p.stop()
	queue_free()

# ------------------------------------------------------------- juice fx
func _shake(node: CanvasItem, amt: float) -> void:
	var tw := create_tween()
	if node is Node2D:
		var base: Vector2 = node.position
		tw.tween_property(node, "position", base + Vector2(amt, 0), 0.05)
		tw.tween_property(node, "position", base - Vector2(amt, 0), 0.05)
		tw.tween_property(node, "position", base, 0.06)
	else:
		var p: Vector2 = node.position
		tw.tween_property(node, "position", p + Vector2(amt, 0), 0.05)
		tw.tween_property(node, "position", p - Vector2(amt, 0), 0.05)
		tw.tween_property(node, "position", p, 0.06)

func _flash(c: Color) -> void:
	flash_rect.color = c
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.25)

func _lunge() -> void:
	var tw := create_tween()
	var home: Vector2 = p_anim.position
	tw.tween_property(p_anim, "position", home + Vector2(26, -6), 0.12)
	tw.tween_property(p_anim, "position", home, 0.14)
	await tw.finished
