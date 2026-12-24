extends SceneTree
func _init() -> void:
	for p in ["res://src/main.gd", "res://src/hero.gd"]:
		var s = load(p)
		print(p, " ok=", s != null)
	quit(0)
