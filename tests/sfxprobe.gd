extends SceneTree
func _init() -> void:
	var a := load("res://src/audio.gd")
	for t in ["title", "village", "forest", "cave", "mountain", "castle", "battle"]:
		var s: AudioStreamWAV = a.track(t)
		print(t, " ", s.data.size() / 2, " samples")
	var s2: AudioStreamWAV = a.sfx("hit")
	print("hit ", s2.data.size() / 2)
	quit(0)
