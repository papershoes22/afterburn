extends Node
## Test pictures of the dam as it breaks and of the water on its way: res://dev/look_flood.tscn -- --out DIR [--tall 400]
## Prints how far the water has come and what it has taken with it.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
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
	for i in Sorties.LIST.size():
		if Sorties.LIST[i].id == "dam":
			g.begin(i)
	for s: Dictionary in g.steps:
		if s.has("targets") or s.has("town"):
			g._step(s)
	g.state = "demo"
	g.player.visible = false
	g.player.position.y = 3000.0
	var c := g.place_of("dam")
	var way := Vector3(sin(float(World.sites.dam[3])), 0, cos(float(World.sites.dam[3])))
	var side := Vector3(-way.z, 0, way.x)
	var town := g.town.centre
	var shot := 0
	var views := [[0.0, c + way * 420.0 + Vector3.UP * 130.0 + side * 40.0, c + Vector3.UP * 40.0], [2.0, c + way * 420.0 + Vector3.UP * 130.0 + side * 40.0, c + Vector3.UP * 40.0], [6.0, c + way * 420.0 + Vector3.UP * 130.0 + side * 40.0, c + Vector3.UP * 40.0], [11.0, c + way * 900.0 + Vector3.UP * 260.0 - side * 260.0, c + way * 500.0],
		[22.0, c + way * 900.0 + Vector3.UP * 420.0, c + way * 1700.0], [38.0, town + Vector3(-420, 170, -760), town + Vector3(-80, 0, -420)], [44.0, town + Vector3(-420, 170, -760), town + Vector3(-80, 0, -300)], [50.0, town + Vector3(520, 300, 200), town + Vector3(-80, 0, -120)],
		[60.0, town + Vector3(520, 300, 420), town + Vector3(-80, 0, 0)], [75.0, town + Vector3(-700, 420, 900), town], [100.0, c - way * 700.0 + Vector3.UP * 330.0, c + way * 300.0], [130.0, town + Vector3(-700, 420, 900), town]]
	var t := 0.0
	var broke := false
	while shot < views.size():
		var v: Array = views[shot]
		g.cam.position = v[1]
		g.cam.look_at(v[2])
		g.cam.fov = 60.0
		g.world.view(60.0, tall)
		if t > 0.1 and not broke:
			broke = true
			for f in g.foes.duplicate():
				if f.type == "dam":
					g.harm(f, 99999.0, f.position)
		g.world.tick(1.0 / 30.0)
		g.fx.now = g.world.clock
		g._foes(1.0 / 30.0)
		g.strike.tick(1.0 / 30.0)
		g.town.tick(1.0 / 30.0)
		g.ground.tick(1.0 / 30.0)
		g.fx.show_lights(1.0 / 30.0, g.cam.position)
		g.sun_cam.tick()
		if g.flood:
			g.flood.set_process(false)
			g.flood._process(1.0 / 30.0)
		t += 1.0 / 30.0
		if t >= float(v[0]):
			g.world.flash = 0.0
			for n in 3:
				await get_tree().process_frame
			sv.get_texture().get_image().save_png("%s/%02d.png" % [out, shot])
			print("AB %5.1f s: the water has come %d of %d m, %d buildings down of %d" % [t, int(g.flood.front) if g.flood else 0, int(g.flood.long) if g.flood else 0, g.town.down, g.town.total])
			shot += 1
		elif int(t * 30.0) % 3 == 0:
			await get_tree().process_frame
	get_tree().quit()
