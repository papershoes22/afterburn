extends Node
## Test pictures of the city: res://dev/look_city.tscn -- --out DIR [--place 1] [--day ash] [--hurt 12] [--thermal] [--tall 400] [--bots]
## --place N: another town (Sorties.PLACES).
## --hurt N: N big shells and bombs fall on it first. --bots: hives, robots, striders and the colossus stand in it.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var hurt := int(a[a.find("--hurt") + 1]) if a.has("--hurt") else 0
	var tall := int(a[a.find("--tall") + 1]) if a.has("--tall") else 400
	Snd.deaf = true
	add_child(Snd.new())
	seed(3)
	var sv := SubViewport.new()
	sv.size = Vector2i(tall * 16 / 10, tall)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var g := Game.new()
	g.tall_px = tall
	sv.add_child(g)
	Sorties.place = int(a[a.find("--place") + 1]) if a.has("--place") else 0
	g.begin(Sorties.FREE)
	if a.has("--day"):
		g.world.set_day(a[a.find("--day") + 1])
	g.world.raise_clouds(1500.0)
	g._step({"town": "here"})
	if a.has("--bots"):
		g._step({"hives": [[-10, -276], [-265, -276]], "every": 999.0})
		g._step({"bots": {"marcher": 14, "crawler": 3, "strider": 2, "colossus": 1}, "at": [[70, -120], [70, -30], [-70, 134], [200, -224]]})
	g.state = "demo"
	g.player.visible = false
	var c := g.town.centre
	g.player.position = c + Vector3(0, 900, 0)
	for n in 5:
		await get_tree().process_frame
	g.cam.position = c + Vector3(-250, 330, 260)
	for i in hurt:
		var q: Town.Block = g.town.blocks.pick_random()
		if q.hp > 0.0:
			g.town.hurt(q, 9999.0, q.at + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30)))
		g.strike.blast(q.at, 400.0, 200.0, 60.0, false, 0.8)
		g.ground.burn(q.at, 30.0)
	var views := [["wide", Vector3(900, 420, 900), Vector3.ZERO], ["down", Vector3(-250, 330, 260), Vector3(60, 0, -150)], ["street", Vector3(-70, 9, 60), Vector3(-70, 40, -300)], ["low", Vector3(420, 90, 330), Vector3(0, 20, -60)], ["top", Vector3(1, 900, 2), Vector3.ZERO], ["gunner", Vector3(-900, 900, 300), Vector3(-10, 0, -200)]]
	for t in 150 if hurt > 0 or a.has("--bots") else 6:
		g.world.tick(1.0 / 30.0)
		g.fx.now = g.world.clock
		g._foes(1.0 / 30.0)
		g.strike.tick(1.0 / 30.0)
		g.town.tick(1.0 / 30.0)
		g.ground.tick(1.0 / 30.0)
		if t % 3 == 0:
			await get_tree().process_frame
	for v: Array in views:
		for n in 200 if hurt > 0 else 0:
			g.world.tick(1.0 / 30.0)
			g.fx.now = g.world.clock
			g.strike.tick(1.0 / 30.0)
			g.town.tick(1.0 / 30.0)
		g.cam.position = c + (v[1] as Vector3)
		g.cam.look_at(c + (v[2] as Vector3), Vector3.UP if v[0] != "top" else Vector3.FORWARD)
		g.cam.fov = 60.0 if v[0] != "gunner" else 25.0
		g.world.view(g.cam.fov, tall)
		RenderingServer.global_shader_parameter_set("thermal", 1.0 if v[0] == "gunner" and a.has("--thermal") else 0.0)
		for n in 6:
			g.world.tick(0.02)
			g.fx.now = g.world.clock
			g.strike.tick(0.02)
			g.town.tick(0.02)
			g.fx.show_lights(0.02, g.cam.position)
			g.sun_cam.tick()
			g.world.flash = 0.0
			await get_tree().process_frame
		sv.get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
	print("AB blocks %d, standing %d, puffs %d, fires %d, burning %d, lights %d, cam %s first fire %s clock %.1f now %.1f" % [g.town.blocks.size(), g.town.blocks.size() - g.town.down, g.fx.next, g.strike.fires.size(), g.town.burning.size(), g.fx.lights.size(), g.cam.position, g.strike.fires[0] if not g.strike.fires.is_empty() else [], g.world.clock, g.fx.now])
	get_tree().quit()
