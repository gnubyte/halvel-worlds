extends SceneTree
func _init() -> void:
	var w = load("res://src/world.gd")   # compile check only
	print("world script loaded ", w != null)
	var g := load("res://src/gfx.gd")
	print("signpost ", g.signpost().get_width())
	print("pad ", g.exit_pad().get_width())
	print("fountain alt ", g.tile_fountain_alt().get_width())
	quit(0)
