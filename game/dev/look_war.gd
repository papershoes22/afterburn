extends Node
## Close-up pictures of what a sortie of the war is about: res://dev/look_war.tscn -- --out DIR --sortie 13 --at lorry [--secs 8] [--far 60]
## [--tall 1080 --look 1] = as big and as fine as a picture for the project page.
## Runs the sortie without a pilot, goes to the first thing of that type and takes four pictures around it.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	var out: String = arg.call("--out", "/tmp")
	var far := float(arg.call("--far", "60"))
	var tall := int(arg.call("--tall", "400"))
	Look.begin(a)
	Snd.deaf = true
	add_child(Snd.new())
	seed(int(arg.call("--seed", "3")))
	var sv := SubViewport.new()
	sv.size = Vector2i(tall * 16 / 10 if tall == 400 else tall * 16 / 9, tall)
	sv.msaa_3d = Look.of(Look.EDGES)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var g := Game.new()
	g.tall_px = tall
	sv.add_child(g)
	g.begin(int(arg.call("--sortie", "13")))
	var pane := CanvasLayer.new()
	sv.add_child(pane)
	pane.add_child(g.war.grade)
	Look.spill(g.cam.environment, tall)
	if a.has("--theme"):                              # free fire: this theme (Siege.THEMES) comes first
		g.siege.deck = [Siege.THEMES[int(arg.call("--theme", "0"))]]
		g.siege.wave = 6
	var t := 0.0
	while t < float(arg.call("--secs", "8")):
		t += 1.0 / 60.0
		g.hull = 100.0
		g.player.position = g.middle + Vector3(0, 1800, 0)
		g._run_steps(1.0 / 60.0)
		_go(g)
		g.siege.tick(1.0 / 60.0)
		if int(t * 60.0) % 4 == 0:
			await get_tree().process_frame
	var who: Foe = null
	var want: String = arg.call("--at", "lorry")
	for f in g.foes:
		if who == null and f.type == want:
			who = f
	if who == null:
		print("AB nobody of type ", want, "; there are ", g.foes.map(func(f: Foe) -> String: return f.type))
		get_tree().quit()
		return
	print("AB %s at %s, route %d, road %d, land there %.1f" % [want, who.position, who.route.size(), g.machines.road.size(), World.land(who.position.x, who.position.z)])
	for i in 4:
		for n in 20:
			var c := who.position + Vector3.UP * who.box.size.y * 0.4
			var q: Vector3 = c + Vector3(cos(i * 1.4 + 0.6), [0.35, 0.25, 0.9, 0.5][i], sin(i * 1.4 + 0.6)) * far * [1.0, 0.7, 2.5, 6.0][i]
			q.y = maxf(q.y, g.solid(q.x, q.z) + 3.0)
			g.cam.position = q
			g.cam.look_at(c)
			g.cam.fov = 55.0
			g.world.view(55.0, tall)
			_go(g)
			g.player.position = who.position + Vector3(0, 1200, 0)
			g.sun_cam.tick()
			g.war._picture(0.0)
			await get_tree().process_frame
		sv.get_texture().get_image().save_png("%s/%s_%d.png" % [out, want, i])
	get_tree().quit()


func _go(g: Game) -> void:
	var dt := 1.0 / 60.0
	g.world.tick(dt)
	g.fx.now = g.world.clock
	g.clock += dt
	g._foes(dt)
	g._shots(dt)
	g.strike.tick(dt)
	g.town.tick(dt)
	g.machines.tick(dt)
	g.ground.tick(dt)
	g.fx.draw_tracers(g.shots)
	g.fx.show_lights(dt, g.cam.position)
	g.world.flash = 0.0
