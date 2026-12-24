extends SceneTree
func _init() -> void:
	var u := load("res://src/hui.gd")
	var p = u.panel(Vector2(100, 40))
	print("panel ", p.custom_minimum_size)
	var b = u.button("Test")
	print("button ", b.text)
	var d = u.Dialogue.new()
	print("dialogue ok")
	quit(0)
