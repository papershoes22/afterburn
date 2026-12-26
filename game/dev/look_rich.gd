extends Node
## Staged pictures for choosing how the game should look: the same moment in several sizes of pixels, with the ordinary or the heavy effects.
## res://dev/look_rich.tscn -- --out DIR --scene blast|night|low|street --look 0|1|2 [--sizes 480,720,1440] [--wide 2560]

const DT := 1.0 / 60.0

var g: Game
var sv: SubViewport
var c := Vector3.ZERO


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	Look.begin(a)
	var out: String = arg.call("--out", "/tmp")
	var scene: String = arg.call("--scene", "blast")
	var wide := int(arg.call("--wide", "2560"))
	var sizes := (arg.call("--sizes", "480,720,1440") as String).split(",")
	Snd.deaf = true
	add_child(Snd.new())
	seed(int(arg.call("--seed", "3")))
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	sv.msaa_3d = Look.of(Look.EDGES) if not a.has("--rough") else Viewport.MSAA_DISABLED
	_size(int(sizes[0]))
	g = Game.new()
	g.tall_px = sv.size.y
	g.plane = Planes.find({"blast": "albatross", "night": "ac130", "low": "merlin", "street": "merlin"}[scene])
	sv.add_child(g)
	var pane := CanvasLayer.new()
	sv.add_child(pane)
	g.begin(Sorties.FREE)
	pane.add_child(g.war.grade)
	g.world.set_day({"blast": "afternoon", "night": "burning", "low": "sunset", "street": "burning"}[scene])
	g.world.raise_clouds(900.0)
	g._step({"town": "city"})
	c = g.place_of("city")
	if scene in ["night", "street"]:
		g._step({"hives": [[-10, -276], [-265, -276]], "every": 999.0})
		g._step({"bots": {"marcher": 14, "crawler": 3, "strider": 2, "colossus": 1}, "at": [[70, -120], [70, -30], [-70, 134], [200, -224]]})
	g.state = "demo"
	g.war.hot = true
	g.player.position = c + Vector3(0, 900, 0)
	var s := g.world.sun()
	g.cam.position = c + {"blast": Vector3(-165, 105, 190), "night": Vector3(-330, 330, 250), "low": Vector3(-s.x, 0.2, -s.z) * 420.0, "street": Vector3(-70, 9, 60)}[scene]
	for i in 5:
		await get_tree().process_frame
	var n: int = {"blast": 9, "night": 24, "low": 16, "street": 22}[scene]
	for i in n:
		seed(100 + i * 7)                             # (the same houses whatever else was thrown about)
		var q: Town.Block = g.town.blocks[randi() % g.town.blocks.size()]
		while Vector2(q.at.x - g.cam.position.x, q.at.z - g.cam.position.z).length() < 230.0:      # (none right in front of the camera)
			q = g.town.blocks[randi() % g.town.blocks.size()]
		g.strike.blast(q.at, 260.0, 160.0, 46.0, false, 0.8)
		g.strike.fires.append([q.at + Vector3.UP * 3.0, randf_range(3.0, 5.5), 90.0, 0.0])
		g.ground.burn(q.at, 30.0)
	seed(5)
	for i in 1200:                                    # twenty seconds of burning
		_go(i % 6 == 0)
		if i % 6 == 0:
			await get_tree().process_frame
	await call("_" + scene)
	var name := "%s_%s" % [scene, ["today", "heavy", "medium"][Look.level]]
	for l in sizes:
		_size(int(l))
		g.tall_px = sv.size.y
		g.world.view(g.cam.fov, sv.size.y)
		g.cam.environment.glow_intensity = Look.glow(sv.size.y)
		for i in 4:
			g.sun_cam.tick()
			g.war._picture(0.0)
			seed(9)                                   # (flickering light, but the same in every picture)
			g.fx.show_lights(0.0, g.cam.position)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		var k := 1440 / sv.size.y
		img.resize(sv.size.x * k, sv.size.y * k, Image.INTERPOLATE_NEAREST)
		img = img.get_region(Rect2i((img.get_width() - wide) / 2, 0, wide, 1440))
		img.save_png("%s/%s_%s.png" % [out, name, l])
		print("AB fires ", g.fx.lights.size(), " ", g.world.clock)
		print("AB %s %s: gpu %.2f ms, puffs %d, lights %d" % [name, l, RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid()), g.fx.next, g.fx.lights.size()])
	get_tree().quit()


func _size(l: int) -> void:
	sv.size = Vector2i(ceili(2560.0 * l / 1440.0), l)


func _go(draw := true) -> void:
	g.world.tick(DT)
	g.fx.now = g.world.clock
	g.clock += DT
	g.strike.tick(DT)
	g.town.tick(DT)
	g.machines.tick(DT)
	g.ground.tick(DT)
	g.world.flash = 0.0
	if draw:
		g.fx.show_lights(DT * 6.0, g.cam.position)
		g.sun_cam.tick()
		g.war._picture(DT)


func _eye(from: Vector3, to: Vector3, fov: float) -> void:
	g.cam.position = from
	g.cam.look_at(to)
	g.cam.fov = fov
	g.world.view(fov, sv.size.y)


func _run(secs: float) -> void:
	for i in int(secs * 60.0):
		_go()
		await get_tree().process_frame


func _hit(at: Vector3, big: float) -> void:
	at.y = maxf(World.floor_y(at.x, at.z), g.town.roof_at(at.x, at.z))
	g.fx.crater(at, big)
	g.fx.dust(at, big * 1.6)
	g.fx.debris(at + Vector3.UP * 2.0, 14, 40.0, 1.5, Color(0.40, 0.34, 0.27), Vector3(6, 2, 6))
	g.strike.blast(at, 700.0, 420.0, 52.0, false, 0.8)
	g.war.ring(at, 0.6)


func _jet(at: Vector3, to: Vector3, bank: float) -> void:
	var p := g.player
	p.visible = true
	p.position = at
	p.face((to - at).normalized())
	p.att = p.att * Basis(Vector3.BACK, bank)
	p.boost = true
	p.thrust = 1.0
	for i in 40:
		p.show_body(0.05, g.world.clock)


## A stick of bombs walks through the middle of the city.
func _blast() -> void:
	g.player.visible = false
	_eye(c + Vector3(-165, 105, 190), c + Vector3(20, 34, -10), 58.0)
	await _run(0.3)
	_hit(c + Vector3(90, 0, -40), 26.0)
	await _run(0.45)
	_hit(c + Vector3(30, 0, 10), 26.0)
	await _run(0.45)
	_hit(c + Vector3(-25, 0, 55), 26.0)
	await _run(0.40)


## The gunship over the burning city.
func _night() -> void:
	var at := c + Vector3(-250, 235, 225)
	_jet(at, at + Vector3(0.75, 0.0, -1.0) * 100.0, 0.38)
	_eye(at + Vector3(-40, 17, 30), at + Vector3(60, -34, -52), 62.0)
	await _run(0.3)
	_hit(c + Vector3(40, 0, -60), 26.0)
	await _run(0.5)
	_hit(c + Vector3(-60, 0, 70), 30.0)
	await _run(0.42)


## Low over the roofs, into the sun.
func _low() -> void:
	var s := g.world.sun()
	var way := Vector3(s.x, 0, s.z).normalized()
	var at := c - way * 520.0 + Vector3.UP * 120.0
	_jet(at, at + way * 100.0 + Vector3.UP * 4.0, -0.5)
	_eye(at - way * 24.0 + Vector3.UP * 6.5, at + way * 60.0 + Vector3.UP * 6.0, 66.0)
	await _run(0.4)
	_hit(at + way * 210.0 + way.cross(Vector3.UP) * 88.0, 26.0)
	await _run(0.3)
	_hit(at + way * 330.0 - way.cross(Vector3.UP) * 105.0, 26.0)
	await _run(0.42)


## Down in the street, robots in the smoke.
func _street() -> void:
	g.player.visible = false
	_eye(c + Vector3(-70, 9, 60), c + Vector3(-66, 26, -120), 66.0)
	await _run(0.2)
	_hit(c + Vector3(-100, 0, -70), 22.0)
	await _run(0.6)
