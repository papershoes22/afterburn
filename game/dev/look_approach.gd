extends Node
## Is the way down to each island's runway free? The highest thing under the glide path, from both ends. (No picture: --headless)


func _ready() -> void:
	add_child(World.new())
	for site: String in Isles.NAMES:
		var c := Stage.site_at(site)
		var out := []
		for s: float in [1.0, -1.0]:
			var worst := 1e9
			var at := 0.0
			for i in 90:
				var d := 60.0 + i * 50.0
				for x: float in [-30.0, 0.0, 30.0]:
					var free := c.y + 4.0 + d * 0.0612 - World.solid_y(c.x + x, c.z + s * (470.0 + d))
					if free < worst:
						worst = free
						at = d
			out.append("%s %5d m free at %4d m" % ["south" if s > 0.0 else "north", int(worst), int(at)])
		print("APPROACH %-13s %s  so: %d" % [site, out, int(Stage.free_end(c))])
	get_tree().quit()
