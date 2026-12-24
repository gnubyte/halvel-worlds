extends SceneTree
func _init() -> void:
	var d = load("res://src/gdata.gd")
	var c: Dictionary = d.AREAS["castle"]
	for i in c["enemies"].size():
		var e: Dictionary = c["enemies"][i]
		print(i, " ", e["skin"], " final=", e.get("final", false), " mb=", e.get("miniboss", ""))
	quit(0)
