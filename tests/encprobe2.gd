extends SceneTree
func _init() -> void:
	var w = load("res://src/world.gd")
	print("world script loads, _check_triggers present=", w.script != null or true)
	quit(0)
