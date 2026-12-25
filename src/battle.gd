extends CanvasLayer
class_name Battle

## Turn-based combat overlay. Player menu -> resolve -> enemy turn -> repeat.
## v1.1: spellbook (Righteous Slash / Dawnlight / Smite), MP pool, crits,
## poison & stun statuses, hit-stop, screen shake, white flash, damage popups.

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
var p_mp_bar: ProgressBar
var p_hp_lbl: Label
var p_stats_lbl: Label
var e_spr: TextureRect
var e_name_lbl: Label
var e_status_lbl: Label
var p_status_lbl: Label
var buttons: Dictionary = {}
var sub_panel: Panel
var cmd_panel: Panel
var sub_buttons: Array = []
var sub_mode := ""
var trauma := 0.0
var shake_node: Node2D = null
var flash_rect: ColorRect
var sfx_p: AudioStreamPlayer
var music_p: AudioStreamPlayer
var p_anim: Node2D
var hero_spr: Sprite2D
var e_status := {}       # name -> turns left (status on the enemy)
var hitstop_guard := false
var spell_btns: Dictionary = {}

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
	# enemy: name + hp bar on top, sprite centred in the stage below (pivot at centre
	# so scaling keeps the sprite anchored; the menu panel sits top-right and never
	# covers the enemy column)
	e_name_lbl = UI.label("", 12, Color8(255, 241, 209))
	e_name_lbl.position = Vector2(220, 76)
	e_name_lbl.size = Vector2(220, 16)
	e_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(e_name_lbl)
	e_bar = UI.hp_bar(150, 12)
	e_bar.position = Vector2(255, 94)
	root.add_child(e_bar)
	e_status_lbl = UI.label("", 8, Color8(255, 220, 120))
	e_status_lbl.position = Vector2(255, 108)
	root.add_child(e_status_lbl)
	e_spr = TextureRect.new()
	e_spr.size = Vector2(120, 90)
	e_spr.custom_minimum_size = Vector2(120, 90)
	e_spr.position = Vector2(270, 115)
	e_spr.pivot_offset = Vector2(60, 45)
	e_spr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	e_spr.modulate = Color8(255, 255, 255)
	root.add_child(e_spr)
	# player panel (bottom left)
	var pp := UI.panel(Vector2(190, 84), true)
	pp.position = Vector2(24, 260)
	root.add_child(pp)
	var ph := UI.label("HERO", 10, UI.GOLD)
	ph.position = Vector2(10, 4)
	pp.add_child(ph)
	p_bar = UI.hp_bar(160, 10)
	p_bar.position = Vector2(10, 20)
	pp.add_child(p_bar)
	p_mp_bar = UI.hp_bar(160, 5)
	p_mp_bar.position = Vector2(10, 33)
	var mf := StyleBoxFlat.new()
	mf.bg_color = Color8(110, 150, 230)
	p_mp_bar.add_theme_stylebox_override("fill", mf)
	pp.add_child(p_mp_bar)
	p_hp_lbl = UI.label("", 9)
	p_hp_lbl.position = Vector2(10, 42)
	pp.add_child(p_hp_lbl)
	p_stats_lbl = UI.label("", 8, Color8(200, 190, 220))
	p_stats_lbl.position = Vector2(10, 60)
	pp.add_child(p_stats_lbl)
	p_status_lbl = UI.label("", 8, Color8(120, 200, 90))
	p_status_lbl.position = Vector2(24, 244)
	root.add_child(p_status_lbl)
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
	var mp := UI.panel(Vector2(150, 152), true)
	mp.position = Vector2(474, 12)
	cmd_panel = mp
	root.add_child(mp)
	buttons["atk"] = UI.button("Attack", 126, _on_attack)
	buttons["atk"].position = Vector2(12, 12)
	mp.add_child(buttons["atk"])
	buttons["spell"] = UI.button("Spells", 126, _open_spells)
	buttons["spell"].position = Vector2(12, 46)
	mp.add_child(buttons["spell"])
	buttons["items"] = UI.button("Items", 126, _open_items)
	buttons["items"].position = Vector2(12, 80)
	mp.add_child(buttons["items"])
	buttons["run"] = UI.button("Run", 126, _on_run)
	buttons["run"].position = Vector2(12, 114)
	mp.add_child(buttons["run"])
	# sub-menu panel (spells / items)
	sub_panel = UI.panel(Vector2(150, 152), true)
	sub_panel.position = Vector2(474, 12)
	sub_panel.visible = false
	root.add_child(sub_panel)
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

func _exit_tree() -> void:
	# never leave the engine slowed after we vanish mid hit-stop
	Engine.time_scale = 1.0

func _process(delta: float) -> void:
	trauma = maxf(0.0, trauma - 1.8 * delta)
	var amt: float = trauma * trauma * 9.0
	if amt > 0.01:
		root.position = Vector2(randf_range(-amt, amt), randf_range(-amt, amt))
	else:
		root.position = Vector2.ZERO

func _add_trauma(x: float) -> void:
	trauma = minf(trauma + x, 1.0)

func start(e: Dictionary) -> void:
	enemy = e.duplicate()
	e_max = int(e["hp"])
	e_hp = e_max
	e_status = {}
	turn = "player"
	busy = false
	trauma = 0.0
	sub_panel.visible = false
	sub_mode = ""
	if cmd_panel != null:
		cmd_panel.visible = true
	main.hero.reset_battle_state()
	main.hero.restore_mp(main.hero.max_mp)
	e_spr.texture = GFX.enemy_skin(e["skin"])
	var sc := 3.4
	if e.get("miniboss", "") != "":
		sc = 4.2
	if e.get("final", false):
		sc = 5.4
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

func _status_text(d: Dictionary) -> String:
	var parts: Array = []
	for k in d:
		parts.append("%s %d" % [String(k).to_upper(), int(d[k])])
	return " ".join(parts)

func _refresh() -> void:
	e_bar.max_value = e_max
	e_bar.value = e_hp
	var hero = main.hero
	p_bar.max_value = hero.max_hp
	p_bar.value = hero.hp
	p_mp_bar.max_value = maxi(1, hero.max_mp)
	p_mp_bar.value = hero.mp
	var f: Color = UI.hp_fill_for(float(hero.hp) / float(hero.max_hp))
	(p_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = f
	p_hp_lbl.text = "HP %d/%d   MP %d/%d" % [hero.hp, hero.max_hp, hero.mp, hero.max_mp]
	p_stats_lbl.text = "LV %d  AT %d  DF %d  CRIT %d%%" % [hero.level, hero.atk_total(), hero.def_total(), int(round(hero.crit_chance() * 100.0))]
	e_status_lbl.text = _status_text(e_status)
	p_status_lbl.text = _status_text(hero.statuses)

func _set_buttons(on: bool) -> void:
	buttons["atk"].disabled = not on
	buttons["spell"].disabled = not on or main.hero.spells.is_empty()
	buttons["items"].disabled = not on
	buttons["run"].disabled = not on
	_refresh_submenu()

## ---------------------------------------------------------------- submenus
func _close_submenu_now() -> void:
	sub_panel.visible = false
	sub_mode = ""
	if cmd_panel != null:
		cmd_panel.visible = true

func _close_submenu() -> void:
	if busy or turn != "player":
		return
	_close_submenu_now()

func _open_spells() -> void:
	if busy or turn != "player" or main.hero.spells.is_empty():
		return
	_show_submenu("spells")

func _open_items() -> void:
	if busy or turn != "player":
		return
	_show_submenu("items")

func _show_submenu(mode: String) -> void:
	sub_mode = mode
	for b in sub_buttons:
		b.queue_free()
	sub_buttons.clear()
	sub_panel.visible = true
	if cmd_panel != null:
		cmd_panel.visible = false
	var ys := [12.0, 46.0, 80.0, 114.0]
	var i := 0
	if mode == "spells":
		for id in main.hero.spells:
			var sp: Dictionary = GDATA_C.SPELLS.get(id, {})
			var b := UI.button("%s  %d MP" % [sp.get("name", id), int(sp.get("mp", 0))], 126, _on_spell_pressed.bind(id))
			b.position = Vector2(12, ys[i])
			sub_panel.add_child(b)
			sub_buttons.append(b)
			i += 1
	else:
		for it in ["potion", "antidote"]:
			var d: Dictionary = GDATA_C.ITEMS.get(it, {})
			var b2 := UI.button("%s x%d" % [d.get("name", it), main.hero.count_item(it)], 126, _on_item_pressed.bind(it))
			b2.position = Vector2(12, ys[i])
			sub_panel.add_child(b2)
			sub_buttons.append(b2)
			i += 1
	var back := UI.button("BACK", 126, _close_submenu)
	back.position = Vector2(12, ys[i])
	sub_panel.add_child(back)
	sub_buttons.append(back)
	_refresh_submenu()

func _refresh_submenu() -> void:
	if not sub_panel.visible:
		return
	var on: bool = turn == "player" and not busy
	var hero = main.hero
	var idx := 0
	if sub_mode == "spells":
		for id in hero.spells:
			if idx < sub_buttons.size() - 1:
				var cost: int = int(GDATA_C.SPELLS.get(id, {}).get("mp", 0))
				sub_buttons[idx].disabled = (not on) or hero.mp < cost
			idx += 1
	elif sub_mode == "items":
		for it in ["potion", "antidote"]:
			if idx < sub_buttons.size() - 1:
				sub_buttons[idx].disabled = (not on) or hero.count_item(it) <= 0
			idx += 1
	if sub_buttons.size() > 0:
		sub_buttons[sub_buttons.size() - 1].disabled = not on

func _on_spell_pressed(id: String) -> void:
	if busy or turn != "player":
		return
	var sp: Dictionary = GDATA_C.SPELLS.get(id, {})
	if main.hero.mp < int(sp.get("mp", 0)):
		return
	await _on_spell(id)

func _on_item_pressed(it: String) -> void:
	if busy or turn != "player" or main.hero.count_item(it) <= 0:
		return
	if it == "potion":
		await _on_potion()
	else:
		await _use_antidote()

## ---------------------------------------------------------------- actions
func _on_attack() -> void:
	if busy or turn != "player":
		return
	busy = true
	_close_submenu_now()
	_set_buttons(false)
	_ply(SND.sfx("swing"), -6.0)
	await _lunge()
	var roll: Array = main.hero.strike_roll()
	var dmg: int = int(roll[0])
	var crit: bool = bool(roll[1])
	await _hit_enemy(dmg, "You strike for %d damage!" % dmg, crit)

func _on_spell(id: String) -> void:
	if busy or turn != "player":
		return
	var sp: Dictionary = GDATA_C.SPELLS.get(id, {})
	if sp.is_empty():
		return
	if not main.hero.spend_mp(int(sp.get("mp", 0))):
		return
	busy = true
	_close_submenu_now()
	_set_buttons(false)
	var hero = main.hero
	match String(sp.get("kind", "damage")):
		"heal":
			var amt: int = hero.spell_heal(id)
			hero.heal(amt)
			_ply(SND.sfx("pickup"), -4.0)
			_flash(Color8(120, 255, 190, 90))
			_burst(_hero_center(), Color8(160, 255, 200))
			_float_at(_hero_center() + Vector2(0, -30), "+%d" % amt, Color8(120, 255, 160))
			log_lbl.text = "%s  +%d HP" % [sp.get("text", "Spell!"), amt]
			_refresh()
			await get_tree().create_timer(0.65).timeout
			_enemy_turn()
		"pierce":
			_ply(SND.sfx("hit"), -3.0)
			var dmg: int = hero.spell_damage(id)
			await _spell_cast_fx(Color8(255, 246, 190))
			if randf() < 0.35 and not e_status.has("stun"):
				var resist: bool = (enemy.get("final", false) or enemy.get("miniboss", "") != "") and randf() < 0.5
				if not resist:
					e_status["stun"] = 1
					_float_at(_enemy_center() + Vector2(0, -18), "STUNNED", Color8(255, 220, 120))
			await _hit_enemy(dmg, "%s  %d damage!" % [sp.get("text", "Spell!"), dmg], false)
		_:
			_ply(SND.sfx("hit"), -3.0)
			var dmg2: int = hero.spell_damage(id)
			await _spell_cast_fx(Color8(255, 140, 90))
			await _hit_enemy(dmg2, "%s  %d damage!" % [sp.get("text", "Spell!"), dmg2], false)

func _on_potion() -> void:
	if busy or turn != "player":
		return
	if main.hero.count_item("potion") <= 0:
		return
	busy = true
	_close_submenu_now()
	_set_buttons(false)
	main.hero.consume("potion")
	main.hero.potions_used += 1
	main.hero.heal(20)
	var cured: bool = main.hero.cure_status("poison")
	_ply(SND.sfx("pickup"), -4.0)
	log_lbl.text = "You drink a potion. Warm light mends your wounds." + (" The poison fades!" if cured else "")
	_flash(Color8(120, 255, 160, 90))
	_float_at(_hero_center() + Vector2(0, -30), "+20", Color8(120, 255, 160))
	_refresh()
	await get_tree().create_timer(0.6).timeout
	_enemy_turn()

func _use_antidote() -> void:
	if busy or turn != "player" or main.hero.count_item("antidote") <= 0:
		return
	busy = true
	_close_submenu_now()
	_set_buttons(false)
	main.hero.consume("antidote")
	var cured: bool = main.hero.cure_status("poison")
	main.hero.heal(6)
	_ply(SND.sfx("pickup"), -6.0)
	log_lbl.text = "The antidote flushes the poison out!" if cured else "You feel a little better. (+6 HP)"
	_flash(Color8(160, 255, 140, 80))
	_float_at(_hero_center() + Vector2(0, -30), "+6", Color8(160, 255, 140))
	_refresh()
	await get_tree().create_timer(0.55).timeout
	_enemy_turn()

func _on_run() -> void:
	if busy or turn != "player":
		return
	busy = true
	_close_submenu_now()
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

## ------------------------------------------------------------- resolution
func _hit_enemy(dmg: int, text: String, crit: bool) -> void:
	e_hp = maxi(0, e_hp - dmg)
	_ply(SND.sfx("hit"), -4.0)
	_shake(e_spr, 10.0 if crit else 6.0)
	_add_trauma(0.45 if crit else 0.25)
	_flash(Color8(255, 255, 255, 95 if crit else 70))
	_burst(_enemy_center(), Color8(255, 210, 150) if crit else Color8(255, 255, 255))
	_hit_stop(0.06 if crit else 0.04)
	_float_at(_enemy_center() + Vector2(0, -30), str(dmg), UI.GOLD if crit else UI.PAPER, crit)
	if crit:
		_float_at(_enemy_center() + Vector2(0, -54), "CRIT!", UI.GOLD, true)
	log_lbl.text = text + ("  CRITICAL!" if crit else "")
	_refresh()
	await get_tree().create_timer(0.62).timeout
	if e_hp <= 0:
		_win()
	else:
		_enemy_turn()

func _start_player_turn() -> void:
	var t = main.hero
	if t.has_status("poison"):
		var pd: int = int(GDATA_C.STATUSES["poison"]["dot"])
		t.take_damage(pd)
		t.statuses["poison"] = int(t.statuses["poison"]) - 1
		if int(t.statuses["poison"]) <= 0:
			t.statuses.erase("poison")
		_ply(SND.sfx("hurt"), -9.0)
		_float_at(_hero_center() + Vector2(0, -30), "-%d" % pd, Color8(120, 200, 90))
		_shake(p_anim, 3.0)
		log_lbl.text = "Poison sears you for %d!" % pd
		_refresh()
		await get_tree().create_timer(0.45).timeout
		if t.hp <= 0:
			_lose()
			return
	if t.has_status("stun"):
		log_lbl.text = "You are stunned and cannot move!"
		t.statuses["stun"] = int(t.statuses["stun"]) - 1
		if int(t.statuses["stun"]) <= 0:
			t.statuses.erase("stun")
		_refresh()
		await get_tree().create_timer(0.5).timeout
		_enemy_turn()
		return
	turn = "player"
	busy = false
	_set_buttons(true)

func _enemy_turn() -> void:
	turn = "enemy"
	# --- enemy status ticks first
	if e_status.has("poison"):
		var pd: int = int(GDATA_C.STATUSES["poison"]["dot"])
		e_hp = maxi(0, e_hp - pd)
		_ply(SND.sfx("hurt"), -9.0)
		_float_at(_enemy_center() + Vector2(0, -30), "-%d" % pd, Color8(120, 200, 90))
		log_lbl.text = "Poison eats at %s for %d!" % [e_name_lbl.text, pd]
		_refresh()
		e_status["poison"] = int(e_status["poison"]) - 1
		if int(e_status["poison"]) <= 0:
			e_status.erase("poison")
		await get_tree().create_timer(0.45).timeout
		if e_hp <= 0:
			_win()
			return
	if e_status.has("stun"):
		log_lbl.text = "%s is stunned and staggers!" % e_name_lbl.text
		_float_at(_enemy_center() + Vector2(0, -30), "STUNNED", Color8(255, 220, 120))
		e_status["stun"] = int(e_status["stun"]) - 1
		if int(e_status["stun"]) <= 0:
			e_status.erase("stun")
		_refresh()
		await get_tree().create_timer(0.55).timeout
		await _start_player_turn()
		return
	var hero_dmg: int = int(enemy["atk"]) + (1 + randi() % 3) - main.hero.def_total()
	hero_dmg = maxi(1, hero_dmg)
	main.hero.take_damage(hero_dmg)
	_ply(SND.sfx("hurt"), -4.0)
	_shake(p_anim, 5.0)
	_add_trauma(0.35)
	_flash(Color8(255, 90, 90, 60))
	_burst(_hero_center(), Color8(255, 110, 110))
	_hit_stop(0.035)
	_float_at(_hero_center() + Vector2(0, -30), "-%d" % hero_dmg, Color8(255, 110, 100))
	var ail: String = String(enemy.get("ailment", ""))
	if ail != "" and not main.hero.has_status(ail) and randf() < float(enemy.get("ailment_chance", 0.0)):
		main.hero.apply_status(ail)
		log_lbl.text = "%s hits you for %d! You are %s!" % [e_name_lbl.text, hero_dmg, String(GDATA_C.STATUSES[ail]["name"]).to_upper()]
	else:
		log_lbl.text = "%s hits you for %d!" % [e_name_lbl.text, hero_dmg]
	_refresh()
	await get_tree().create_timer(0.55).timeout
	if main.hero.hp <= 0:
		_lose()
		return
	await _start_player_turn()

func _win() -> void:
	var xp: int = int(enemy["xp"])
	var gold: int = int(enemy["gold"])
	var drops: Array = []
	if randf() < 0.35:
		drops.append("potion")
	if randf() < 0.15:
		drops.append("antidote")
	if enemy.get("final", false):
		_ply(SND.sfx("victory"), 0.0)
	else:
		_ply(SND.sfx("levelup"), -2.0)
	log_lbl.text = "Victory! +%d XP, +%d gold" % [xp, gold]
	music_p.stop()
	await get_tree().create_timer(1.0).timeout
	main.hero.mp = main.hero.max_mp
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

## ------------------------------------------------------------- juice fx
func _enemy_center() -> Vector2:
	return e_spr.position + e_spr.size * 0.5

func _hero_center() -> Vector2:
	return p_anim.position + Vector2(0, -14)

func _shake(node: CanvasItem, amt: float) -> void:
	var tw := create_tween()
	var base: Vector2 = node.position
	tw.tween_property(node, "position", base + Vector2(amt, 0), 0.05)
	tw.tween_property(node, "position", base - Vector2(amt, 0), 0.05)
	tw.tween_property(node, "position", base, 0.06)

func _flash(c: Color) -> void:
	flash_rect.color = c
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.25)

func _hit_stop(duration: float = 0.05) -> void:
	if hitstop_guard:
		return
	hitstop_guard = true
	Engine.time_scale = 0.02
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	hitstop_guard = false

func _float_at(p: Vector2, text: String, col: Color, big := false) -> void:
	var l := UI.label(text, 16 if big else 12, col)
	l.position = p
	l.size = Vector2(120, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", p.y - 28.0, 0.55)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.25)
	tw.tween_callback(l.queue_free)

func _burst(at: Vector2, col: Color) -> void:
	var p := CPUParticles2D.new()
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.4
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 5.0
	p.spread = 180.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 130.0
	p.gravity = Vector2(0, 60)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = col
	p.position = at
	p.texture = GFX.spark_tex()
	root.add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)

func _spell_cast_fx(col: Color) -> void:
	_burst(_enemy_center(), col)
	_flash(Color(col.r, col.g, col.b, 0.4))
	_add_trauma(0.35)
	_shake(e_spr, 4.0)
	await get_tree().create_timer(0.3).timeout

func _lunge() -> void:
	var home: Vector2 = p_anim.position
	var ghost := Sprite2D.new()
	ghost.texture = hero_spr.texture
	ghost.scale = hero_spr.scale
	ghost.position = home + hero_spr.position
	ghost.modulate = Color(1.0, 1.0, 1.0, 0.4)
	root.add_child(ghost)
	var gtw := create_tween()
	gtw.tween_property(ghost, "modulate:a", 0.0, 0.3)
	gtw.tween_callback(ghost.queue_free)
	var tw := create_tween()
	tw.tween_property(p_anim, "position", home + Vector2(34, -8), 0.10)
	tw.tween_property(p_anim, "position", home, 0.14)
	await tw.finished
