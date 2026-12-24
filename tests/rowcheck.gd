extends SceneTree
func _init() -> void:
	var d := load("res://src/gdata.gd")
	for a in ["cave", "castle"]:
		var rows: Array = d.AREAS[a]["rows"]
		for i in rows.size():
			if (rows[i] as String).length() != 40:
				print(a, " row ", i, " len=", (rows[i] as String).length())
	quit(0)
