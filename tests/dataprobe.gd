extends SceneTree
func _init() -> void:
	var d := load("res://src/gdata.gd")
	print("areas ", d.AREAS.size())
	for a in d.AREAS:
		var rows: Array = d.AREAS[a]["rows"]
		var w: int = rows[0].length()
		for r in rows:
			if r.length() != w:
				push_error("ragged row in " + a)
		print(a, " rows=", rows.size(), " w=", w, " npcs=", d.AREAS[a]["npcs"].size(), " enemies=", d.AREAS[a]["enemies"].size(), " exits=", d.AREAS[a]["exits"].size())
	print("quests ", d.QUESTS.size(), " items ", d.ITEMS.size())
	print("tile village 0,0=", d.tile_at(d.AREAS["village"], 0, 0), " solid=", d.solid(d.AREAS["village"], 0, 0))
	quit(0)
