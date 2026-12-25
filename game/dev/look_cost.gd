extends Node
## What the city costs the graphics chip, part by part, from three places: res://dev/look_cost.tscn [-- --day ash]. Milliseconds a frame.


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)      # flat out, or the chip clocks down and every number is too high
	Engine.max_fps = 0
	var a := OS.get_cmdline_user_args()
	Snd.deaf = true
	add_child(Snd.new())
	seed(3)
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 400)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	var g := Game.new()
	g.tall_px = 400
	sv.add_child(g)
	g.begin(Sorties.FREE)
	g.world.set_day(a[a.find("--day") + 1] if a.has("--day") else "ash")
	g._step({"town": "city"})
	g.state = "demo"
	g.player.visible = false
	var c := g.place_of("city")
	g.player.position = c + Vector3(0, 900, 0)
	RenderingServer.viewport_set_measure_render_time(g.sun_cam.sv.get_viewport_rid(), true)
	var packs := g.town.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	var yards := g.town.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)
	var edges := {}
	for p: MultiMeshInstance3D in packs:
		edges[p] = p.material_override.next_pass
	for v: Array in [["over it", Vector3(-250, 330, 260), Vector3(60, 0, -150)], ["low", Vector3(420, 90, 330), Vector3(0, 20, -60)], ["far", Vector3(-1500, 500, 2300), Vector3.ZERO]]:
		g.cam.position = c + (v[1] as Vector3)
		g.cam.look_at(c + (v[2] as Vector3))
		g.cam.fov = 60.0
		g.world.view(60.0, 400)
		var line := "AB %-8s" % v[0]
		for what: String in ["all", "no edges", "no streets", "no houses", "no land", "nothing"]:
			for p: MultiMeshInstance3D in packs:
				p.visible = what in ["all", "no edges", "no streets", "no land"]
				p.material_override.next_pass = edges[p] if what != "no edges" else null
			for y: Node3D in yards:
				y.visible = what in ["all", "no edges", "no houses", "no land"]
			g.world.get_child(0).visible = not what in ["no land", "nothing"]
			var sum := 0.0
			var shade := 0.0
			for n in 900:
				g.world.tick(0.016)
				g.sun_cam.turn = 0
				g.sun_cam.tick()
				await get_tree().process_frame
				if n >= 500:
					sum += RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid())
					shade += RenderingServer.viewport_get_measured_render_time_gpu(g.sun_cam.sv.get_viewport_rid())
			line += "  %s %.3f (shadows %.3f)" % [what, sum / 400.0, shade / 400.0]
		print(line)
	get_tree().quit()
