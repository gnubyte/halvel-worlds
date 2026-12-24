extends SceneTree
func _init() -> void:
	var d = load("res://src/gdata.gd")
	var a: Dictionary = d.AREAS["forest"]
	for n in a["npcs"]:
		print("npc ", n["id"], " at ", n["x"], ",", n["y"], " tile=", d.tile_at(a, n["x"], n["y"]))
	for e in a["enemies"]:
		print("enemy ", e["skin"], " hp=", e["hp"], " atk=", e["atk"], " xp=", e["xp"])
	quit(0)
