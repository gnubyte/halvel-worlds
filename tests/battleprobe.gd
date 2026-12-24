extends SceneTree
func _init() -> void:
	var b = load("res://src/battle.gd")
	print("battle compiles ", b != null)
	var g = load("res://src/gfx.gd")
	for s in ["blob", "bat", "golem", "wraith", "knight", "dragon", "king"]:
		var t: ImageTexture = g.enemy_skin(s)
		print(s, " ", t.get_width(), "x", t.get_height())
	quit(0)
