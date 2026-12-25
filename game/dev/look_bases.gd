extends Node
## Test pictures of the enemy's bases: res://dev/look_bases.tscn -- --out DIR [--only id,id] [--hurt 0.5] [--tall 400]
## Each sortie that has targets is set up, looked at from a few sides, and with --hurt that share of it is blown up first.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var hurt := float(a[a.find("--hurt") + 1]) if a.has("--hurt") else 0.0
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	var tall := int(a[a.find("--tall") + 1]) if a.has("--tall") else 400
	Snd.deaf = true
	add_child(Snd.new())
	seed(3)
	for i in Sorties.LIST.size():
		var s: Dictionary = Sorties.LIST[i]
		var at := {}
		for q: Dictionary in s.steps:
			if q.has("targets") and at.is_empty():
				at = q
		if at.is_empty() or (not only.is_empty() and not s.id in only):
			continue
		var sv := SubViewport.new()
		sv.size = Vector2i(tall * 16 / 10, tall)
		sv.own_world_3d = true
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var g := Game.new()
		g.tall_px = tall
		sv.add_child(g)
		g.begin(i)
		for q: Dictionary in s.steps:
			if q.has("targets") or q.has("town"):
				g._step(q)
		g.state = "demo"
		g.player.visible = false
		g.player.position.y = 3000.0
		var c := g.place_of(at.at)
		for n in 5:
			await get_tree().process_frame
		if hurt > 0.0:
			var sites := g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.kind in ["site", "sea"])
			for f: Foe in sites:
				if randf() < hurt:
					g.harm(f, 99999.0, f.position, false)
			for n in 260:
				g._foes(1.0 / 60.0)
				g.strike.tick(1.0 / 60.0)
				g.world.tick(1.0 / 60.0)
				g.fx.now = g.world.clock
				if n % 4 == 0:
					await get_tree().process_frame
		var views := [["wide", Vector3(430, 230, 520), 0.0], ["back", Vector3(-460, 260, -430), 0.0], ["near", Vector3(150, 60, 250), 8.0], ["top", Vector3(1, 620, 2), 0.0]]
		for v: Array in views:
			g.cam.position = c + (v[1] as Vector3)
			g.cam.look_at(c + Vector3.UP * float(v[2]), Vector3.UP if v[0] != "top" else Vector3.FORWARD)
			g.cam.fov = 55.0
			g.world.view(55.0, tall)
			g.world.tick(0.02)
			g.world.flash = 0.0
			for n in 3:
				await get_tree().process_frame
			sv.get_texture().get_image().save_png("%s/%s_%s.png" % [out, s.id, v[0]])
		sv.queue_free()
		await get_tree().process_frame
	get_tree().quit()
