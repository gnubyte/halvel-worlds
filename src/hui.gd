extends RefCounted
class_name HVUI

const SELF := preload("res://src/hui.gd")

## Retro RPG UI chrome: 9-patch pixel panels, HP bars, chunky buttons,
## the dialogue box, and toast popups. Built from code-drawn NinePatch
## textures and theme overrides — no font assets, Godot default bitmap font.

const INK := Color8(24, 20, 37)
const PAPER := Color8(255, 241, 209)
const GOLD := Color8(216, 174, 96)
const HP_FULL := Color8(96, 200, 110)
const HP_MID := Color8(216, 174, 96)
const HP_LOW := Color8(200, 80, 70)

static func panel_tex() -> ImageTexture:
	var im := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 8:
			var c := PAPER
			if x == 0 or y == 0 or x == 7 or y == 7:
				c = INK
			elif x == 1 or y == 1 or x == 6 or y == 6:
				c = GOLD
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)

static func dark_tex() -> ImageTexture:
	var im := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 8:
			var c := Color8(40, 34, 56)
			if x == 0 or y == 0 or x == 7 or y == 7:
				c = INK
			elif x == 1 or y == 1 or x == 6 or y == 6:
				c = Color8(110, 76, 92)
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)

static func panel(size: Vector2, dark: bool = false) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = size
	var st := StyleBoxTexture.new()
	st.texture = dark_tex() if dark else panel_tex()
	for s in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		st.set_texture_margin(s, 2.0)
	st.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", st)
	return p

static func hp_bar(w: int, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(w, h)
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color8(30, 26, 44)
	bg.border_color = INK
	bg.set_border_width_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = HP_FULL
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b

static func button(text: String, w: int = 120, cb: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 30)
	b.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color8(58, 48, 84)
	normal.border_color = INK
	normal.set_border_width_all(2)
	normal.set_content_margin_all(4)
	var hover := normal.duplicate()
	hover.bg_color = Color8(80, 66, 110)
	var down := normal.duplicate()
	down.bg_color = Color8(30, 24, 48)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_hover_color", Color8(255, 255, 255))
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_font_size_override("font_size", 12)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b

static func label(txt: String, size: int = 10, col: Color = PAPER) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline", 2)
	l.add_theme_color_override("font_outline_color", INK)
	return l

## Fullscreen dialogue box, bottom band, typewriter reveal, SPACE/ENTER/click.
class Dialogue extends Control:
	signal finished
	signal shop_requested
	var lines: Array = []
	var li := 0
	var chars := 0.0
	var speaker := ""
	var lbl: Label
	var nm: Label
	var hint: Label
	var shop_btn: Button
	var done := false
	var shop := false
	var _built := false

	func _build() -> void:
		if _built:
			return
		_built = true
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var band := SELF.panel(Vector2(616, 92), false)
		band.position = Vector2(12, 360 - 92 - 12)
		add_child(band)
		nm = SELF.label("", 11, SELF.GOLD)
		nm.position = Vector2(24, 8)
		band.add_child(nm)
		lbl = SELF.label("", 11, SELF.INK)
		lbl.position = Vector2(24, 28)
		lbl.size = Vector2(560, 40)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		band.add_child(lbl)
		hint = SELF.label("SPACE / ENTER / click to continue", 8, Color8(150, 140, 170))
		hint.position = Vector2(430, 70)
		band.add_child(hint)
		shop_btn = SELF.button("SHOP", 70, _on_shop)
		shop_btn.position = Vector2(330, 62)
		shop_btn.visible = false
		band.add_child(shop_btn)

	func setup(who: String, msgs: Array, with_shop := false) -> void:
		_build()
		speaker = who
		lines = msgs
		shop = with_shop
		li = 0
		chars = 0.0
		done = false
		nm.text = who
		shop_btn.visible = shop
		hint.visible = true
		visible = true
		_fill()

	func _fill() -> void:
		if li >= lines.size():
			done = true
			return
		lbl.text = ""
		chars = 0.0

	func _process(delta: float) -> void:
		if done or li >= lines.size():
			return
		var target: String = lines[li]
		if chars < target.length():
			chars += delta * 45.0
			lbl.text = target.substr(0, int(chars))
		elif lbl.text != target:
			lbl.text = target

	func advance() -> void:
		if li < lines.size():
			var t: String = lines[li]
			if chars < t.length():
				chars = t.length()
				lbl.text = t
				return
			li += 1
			if li >= lines.size():
				done = true
				visible = false
				finished.emit()
			else:
				_fill()
		else:
			done = true
			visible = false
			finished.emit()

	func close() -> void:
		done = true
		visible = false
		finished.emit()

	func _on_shop() -> void:
		shop_requested.emit()

	func _unhandled_input(event: InputEvent) -> void:
		if not visible or done:
			return
		if event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
			advance()

	func _gui_input(event: InputEvent) -> void:
		_unhandled_input(event)

static func toast(text: String, col: Color = GOLD) -> Label:
	var l := label(text, 12, col)
	l.name = "Toast"
	return l

static func hp_fill_for(ratio: float) -> Color:
	if ratio > 0.5:
		return HP_FULL
	if ratio > 0.2:
		return HP_MID
	return HP_LOW
