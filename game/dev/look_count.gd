extends Node
## How many buildings each place of the war has: res://dev/look_count.tscn


func _ready() -> void:
	Snd.deaf = true
	add_child(Snd.new())
	for i in Sorties.LIST.size():
		var s: Dictionary = Sorties.LIST[i]
		var at := {}
		for q: Dictionary in s.steps:
			if q.has("targets") or q.has("town"):
				at = q
		if at.is_empty():
			continue
		var g := Game.new()
		add_child(g)
		g.begin(i)
		g._step(at)
		var kinds := {}
		for b in g.town.blocks:
			kinds[b.kind] = int(kinds.get(b.kind, 0)) + 1
		var houses := 0
		var c := g.middle
		for x in range(floori((c.x - 900.0) / 30.0), floori((c.x + 900.0) / 30.0)):
			for z in range(floori((c.z - 900.0) / 30.0), floori((c.z + 900.0) / 30.0)):
				if not World.house(x, z).is_empty():
					houses += 1
		print("AB %-10s targets %d, town %d, village houses within 900 m %d  %s" % [s.id, (at.get("targets", []) as Array).size(), g.town.blocks.size(), houses, kinds if g.town.blocks.size() < 300 else ""])
		g.queue_free()
		await get_tree().process_frame
	get_tree().quit()
