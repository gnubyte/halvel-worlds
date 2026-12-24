extends SceneTree
# Quick API sanity check for String.chr etc.
func _init() -> void:
	print("chr=", String.chr(65))
	var im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	print("ok")
	quit(0)
