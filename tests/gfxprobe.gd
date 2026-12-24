extends SceneTree
func _init() -> void:
	var c := load("res://src/gfx.gd")
	var t: ImageTexture = c.tile_grass(0)
	var im: Image = t.get_image()
	print("grass ", im.get_width(), "x", im.get_height())
	var h: Dictionary = c.human(5, 3, 2)
	print("hero down ", h["down"].get_width(), "x", h["down"].get_height())
	var e: ImageTexture = c.shadowking()
	print("king ", e.get_width(), "x", e.get_height())
	quit(0)
