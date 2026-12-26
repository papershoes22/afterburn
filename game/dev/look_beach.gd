extends Node
## Every island of the war: where ships can land, how many guns find room. res://dev/look_beach.tscn (needs no picture: --headless)


func _ready() -> void:
	var w := World.new()
	add_child(w)
	for site: String in Isles.NAMES:
		var c := Stage.site_at(site)
		var from := Time.get_ticks_msec()
		var b := Beach.find(c)
		var ms := Time.get_ticks_msec() - from
		var war := Isles.fresh(1, 1)
		war.d.isles[1] = {"site": site, "own": 1, "guns": 1.0, "strip": 1.0, "works": 1, "head": true}
		from = Time.get_ticks_msec()
		Orders.give(war, {"at": 1, "plan": "blind"})
		var all := {}
		for s: Dictionary in Orders.data.steps:
			if s.has("targets"):
				for q: Array in s.targets:
					all[q[0]] = all.get(q[0], 0) + 1
		print("BEACH %-12s way %4d deg, edge %5d m, open %5d m, lanes %s, %d ms | flak %d sam %d mast %d hq %d works %d, %d ms" % [site, int(rad_to_deg((b[0] as Vector2).angle())), int(b[1]), int(b[2]), Beach.LANES.map(func(o: float) -> int: return int(Beach.edge_of(c, b[0], o, b[2]))), ms,
			all.get("flak", 0), all.get("sam", 0), all.get("mast", 0), all.get("hq", 0), all.get("works", 0), Time.get_ticks_msec() - from])
	get_tree().quit()
