extends Node
## The gunship's fire from its gunner's camera, from the pilot's seat, from behind the plane, and from the street: res://dev/look_guns.tscn --
## --out DIR [--day night] [--gun 0|1|2] [--secs 3]. Four pictures of each, half a second apart.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	var out: String = arg.call("--out", "/tmp")
	Snd.deaf = true
	add_child(Snd.new())
	seed(5)
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 400)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var g := Game.new()
	g.tall_px = 400
	g.plane = Planes.find("ac130")
	sv.add_child(g)
	var pane := CanvasLayer.new()
	sv.add_child(pane)
	pane.add_child(g.war.grade)
	g.begin(Sorties.LIST.find_custom(func(s: Dictionary) -> bool: return s.id == "free"))
	g.world.set_day(arg.call("--day", "burning"))
	g._step({"town": "city"})
	g.seats.sit("guns")
	var gun := int(arg.call("--gun", "0"))
	var spot := g.middle + Vector3(70, 0, -224)
	spot.y = World.floor_y(spot.x, spot.z)
	for i in 5:
		g.machines._walker("marcher", spot + Vector3(i * 6.0 - 12.0, 0, 8.0 * (i % 2)))
	for v: String in ["gunner", "tv", "seat", "behind", "street"]:
		g.seats.gun = gun
		g.seats.left = [270, 8, 1]
		g.seats.white = v == "gunner"
		if v == "seat" and g.seats.at == "guns":
			g.seats.sit("pilot")
			g.view = "cockpit"
		elif v in ["gunner", "tv"] and g.seats.at != "guns":
			g.seats.sit("guns")
		var t := 0.0
		var n := 0
		var last := 0.0
		while t < float(arg.call("--secs", "3.6")):
			t += 1.0 / 60.0
			for k: String in g.pad:
				if g.pad[k] is bool:
					g.pad[k] = false
			g.seats.spot = spot
			g.hull = 400.0
			if v in ["gunner", "tv"]:
				g.pad.fire = true
				if gun == 2:
					g.seats.wait[2] = minf(g.seats.wait[2], 1.0)
			else:
				last -= 1.0 / 60.0
				while last <= 0.0:
					g.seats._shoot(gun, spot + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), true)
					last += [0.0333, 0.5, 1.6][gun]
			if v == "seat":                           # out of the left window
				g.pad.look = true
				g.pad.head = Vector2(-0.62, -0.75)
			g.tick(1.0 / 60.0)
			if v == "behind":                         # beside the plane, a little behind it
				var p := g.player.position
				g.cam.position = p + g.player.att * Vector3(-26, 16, 46)
				g.cam.look_at(p + g.player.att * Vector3(-40, -22, -10))
				g.cam.fov = 62.0
				g.world.view(62.0, 400)
				g.player.body.visible = true
			elif v == "street":                       # what somebody in the city sees
				var side := ((g.player.position - spot) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, PI * 0.5)
				g.cam.position = spot + side * 900.0 + Vector3.UP * 130.0
				g.cam.look_at(spot.lerp(g.player.position, 0.45))
				g.cam.fov = 68.0
				g.world.view(68.0, 400)
				g.player.body.visible = true
			await get_tree().process_frame
			if t > 1.6 + n * 0.5 and n < 4:
				await get_tree().process_frame
				sv.get_texture().get_image().save_png("%s/%s_%d.png" % [out, v, n])
				n += 1
	print("AB rounds in the air %d, bounces %d" % [g.seats.shells.size(), g.seats.bounces.size()])
	get_tree().quit()
