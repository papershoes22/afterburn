extends Node
## Eight frozen moments of the game, what each costs and how steady it is in flight: res://dev/look_moments.tscn -- --look 2 --w 1280 --h 720
## --out DIR [--only city,coast] [--calm]. AB_HZ=1000 and --disable-vsync for honest numbers. (The look of 12-26 was picked from these.)

const DT := 1.0 / 60.0
const SCENES: Array[String] = ["city", "coast", "blast", "night", "jungle", "cockpit", "gun", "sight"]

var g: Game
var sv: SubViewport
var cabin: Cabin
var a: PackedStringArray
var c := Vector3.ZERO


func arg(k: String, d: String) -> String:
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	Look.begin(a)
	Snd.deaf = true
	add_child(Snd.new())
	var only := arg("--only", ",".join(SCENES)).split(",", false)
	for s: String in only:
		seed(int(arg("--seed", "3")))
		await _stage(s)
		for n: String in [arg("--name", "now")]:
			var all := []
			for i in 70:
				g.sun_cam.tick()
				g.war._picture(0.0)
				seed(9)                           # (flickering light, but the same in every picture)
				g.fx.show_lights(0.0, g.cam.position)
				if cabin:
					cabin.tick(0.0, 1.0)
				await RenderingServer.frame_post_draw
				if i >= 14:
					all.append(RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid()))
			all.sort()
			var img := sv.get_texture().get_image()
			if cabin:
				img.convert(Image.FORMAT_RGBA8)
				var room := cabin.sv.get_texture().get_image()
				room.convert(Image.FORMAT_RGBA8)
				img.blend_rect(room, Rect2i(Vector2i.ZERO, room.get_size()), Vector2i.ZERO)
			img.convert(Image.FORMAT_RGB8)
			img.save_png("%s/%s_%s_%s.png" % [arg("--out", "/tmp"), s, ["normal", "heavy", "medium"][Look.level], n])
			var calm := ""
			if a.has("--calm"):                       # how much of the picture jumps when it moves by half a pixel: that is what flickers in flight (the lower, the steadier)
				var was := g.cam.transform
				var half := deg_to_rad(g.cam.fov) / sv.size.y * 0.5
				g.cam.transform.basis = was.basis * Basis(Vector3.RIGHT, half) * Basis(Vector3.UP, half)
				for i in 3:
					await RenderingServer.frame_post_draw
				var next := sv.get_texture().get_image()
				next.convert(Image.FORMAT_RGB8)
				g.cam.transform = was
				var d0 := img.get_data()
				var d1 := next.get_data()
				var jumps := 0
				var sum := 0
				for i in range(0, d0.size(), 3):
					var q := absi(d0[i] - d1[i]) + absi(d0[i + 1] - d1[i + 1]) + absi(d0[i + 2] - d1[i + 2])
					sum += q
					jumps += int(q > 90)
				calm = "  half a pixel on: %.2f of 255 on average, %.2f %% of the pixels jump" % [sum / float(d0.size()), jumps * 300.0 / d0.size()]
			print("AB %-8s %-7s %-22s gpu %.3f ms%s" % [s, ["normal", "heavy", "medium"][Look.level], n, all[all.size() / 3], calm])
		sv.queue_free()
		if cabin:
			cabin.queue_free()
			cabin = null
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().quit()


func _stage(s: String) -> void:
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.size = Vector2i(int(arg("--w", "1280")), int(arg("--h", "720")))
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv.msaa_3d = Look.of(Look.EDGES)
	add_child(sv)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	g = Game.new()
	g.tall_px = sv.size.y
	g.plane = Planes.find({"blast": "albatross", "night": "ac130", "jungle": "condor"}.get(s, "merlin"))
	sv.add_child(g)
	var pane := CanvasLayer.new()
	sv.add_child(pane)
	var town := s in ["city", "blast", "night"]
	g.begin(Sorties.FREE if town else -1)
	pane.add_child(g.war.grade)
	Look.spill(g.cam.environment, sv.size.y)
	g.world.set_day({"city": "afternoon", "coast": "afternoon", "blast": "afternoon", "night": "burning", "jungle": "steam", "cockpit": "dawn", "gun": "noon", "sight": "noon"}[s])
	g.world.raise_clouds(900.0 if s != "coast" else 620.0)
	g.state = "demo"
	g.steps = []
	g.player.position = Vector3(0, 900, 0)
	if town:
		await _city(s)
	else:
		await _alone(s)
	g.world.view(g.cam.fov, sv.size.y, g.cam.position)


# ---------------------------------------------------------------- away from the city

func _alone(s: String) -> void:
	var at: Vector3
	var head := 0.0
	match s:
		"coast":
			at = Cover.middle("field") + Vector3(900, 0, -1700)
			head = -70.0
		"jungle":
			at = Cover.middle("mokara") + Vector3(-100, 0, 900)
		"cockpit":
			at = Cover.middle("field") + Vector3(-1500, 0, 1500)
			head = 25.0
		"sight":                                      # ... and through its sight, at the place where that was slowest: every ray skims over the ground
			g.player.visible = false
			g.world.raise_clouds(860.0)
			g.cam.position = Vector3(15169.0, 28.94, -1228.0)
			g.cam.rotation = Vector3(-0.008, -2.90, 0.0)
			g.cam.fov = 13.0
			return
		"gun":                                        # where the crews would put their first coast gun, looking out to sea
			var spot: Vector2 = Cover.slots("airstrip", "coast")[0]
			var out: Vector2 = Cover.ways("airstrip")[0][0]
			var c0 := Cover.middle("airstrip")
			at = Vector3(c0.x + spot.x, 0, c0.z + spot.y)
			at.y = World.floor_y(at.x, at.z) + 11.0
			g.player.visible = false
			g.cam.position = at
			g.cam.look_at(at + Vector3(out.x, 0.02, out.y) * 100.0)
			g.cam.fov = 62.0
			for i in 60:
				_go()
				if i % 3 == 0:
					await get_tree().process_frame
			return
	at.y = World.floor_y(at.x, at.z) + float({"coast": 95.0, "jungle": 150.0, "cockpit": 260.0}[s])
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(head))
	_jet(at, at + ahead * 100.0, deg_to_rad({"coast": 22.0, "jungle": -26.0, "cockpit": -9.0}[s]))
	if s == "cockpit":
		var p := g.player
		p.lever = 0.9
		p.by_lever = true
		var hud := Hud.new(g)
		add_child(hud)
		hud.visible = false
		cabin = Cabin.new(g, hud)
		add_child(cabin)
		cabin.sv.size = sv.size
		cabin.sv.msaa_3d = Look.of(Look.EDGES)
		var r := g.rig("cockpit")
		g.cam.transform = Transform3D((r[1] as Basis).orthonormalized(), r[0])
		g.cam.fov = r[2]
		g.view = "cockpit"
		g.sun_here = 1.0
		p.body.visible = true
		g._see_from_inside(true)
	else:
		var off: Vector3 = {"coast": Vector3(8, 5, 27), "jungle": Vector3(-9, 7, 34)}[s]
		var eye := at - ahead * off.z + Vector3.UP * off.y + ahead.cross(Vector3.UP) * off.x
		g.cam.position = eye
		g.cam.look_at(eye + ahead * 100.0 + Vector3.UP * (-5.0 if s == "coast" else -9.0))
		g.cam.fov = 60.0
	for i in 60:
		_go()
		if i % 3 == 0:
			await get_tree().process_frame


# ---------------------------------------------------------------- over the city

func _city(s: String) -> void:
	g._step({"town": "city"})
	c = g.place_of("city")
	if s == "night":
		g._step({"hives": [[-10, -276], [-265, -276]], "every": 999.0})
		g._step({"bots": {"marcher": 14, "crawler": 3, "strider": 2, "colossus": 1}, "at": [[70, -120], [70, -30], [-70, 134], [200, -224]]})
	g.war.hot = true
	g.player.position = c + Vector3(0, 900, 0)
	g.cam.position = c + {"city": Vector3(-420, 190, 420), "blast": Vector3(-165, 105, 190), "night": Vector3(-330, 330, 250)}[s]
	for i in 5:
		await get_tree().process_frame
	for i in {"city": 7, "blast": 9, "night": 24}[s]:
		seed(100 + i * 7)
		var q: Town.Block = g.town.blocks[randi() % g.town.blocks.size()]
		while Vector2(q.at.x - g.cam.position.x, q.at.z - g.cam.position.z).length() < 230.0:      # (none right in front of the camera)
			q = g.town.blocks[randi() % g.town.blocks.size()]
		g.strike.blast(q.at, 260.0, 160.0, 46.0, false, 0.8)
		g.strike.fires.append([q.at + Vector3.UP * 3.0, randf_range(3.0, 5.5), 90.0, 0.0])
		g.ground.burn(q.at, 30.0)
	seed(5)
	for i in 900:
		_go(i % 6 == 0)
		if i % 6 == 0:
			await get_tree().process_frame
	if s == "city":
		var at := c + Vector3(-300, 205, 300)
		var to := c + Vector3(60, 170, -40)
		_jet(at, to, -0.32)
		var way := (to - at).normalized()
		_eye(at - way * 34.0 + Vector3.UP * 8.0 - way.cross(Vector3.UP) * 7.0, at + way * 90.0 + Vector3.DOWN * 9.0, 62.0)
		await _run(0.4)
	elif s == "blast":
		g.player.visible = false
		_eye(c + Vector3(-165, 105, 190), c + Vector3(20, 34, -10), 58.0)
		await _run(0.3)
		_hit(c + Vector3(90, 0, -40), 26.0)
		await _run(0.45)
		_hit(c + Vector3(30, 0, 10), 26.0)
		await _run(0.45)
		_hit(c + Vector3(-25, 0, 55), 26.0)
		await _run(0.40)
	else:
		var at := c + Vector3(-250, 235, 225)
		_jet(at, at + Vector3(0.75, 0.0, -1.0) * 100.0, 0.38)
		_eye(at + Vector3(-40, 17, 30), at + Vector3(60, -34, -52), 62.0)
		await _run(0.3)
		_hit(c + Vector3(40, 0, -60), 26.0)
		await _run(0.5)
		_hit(c + Vector3(-60, 0, 70), 30.0)
		await _run(0.42)


func _go(draw := true) -> void:
	g.world.tick(DT)
	g.fx.now = g.world.clock
	g.clock += DT
	g.strike.tick(DT)
	g.town.tick(DT)
	g.machines.tick(DT)
	g.ground.tick(DT)
	g.world.flash = 0.0
	if g.player.visible:
		g.player.show_body(DT, g.fx.now)
	if draw:
		g.fx.show_lights(DT * 6.0, g.cam.position)
		g.sun_cam.tick()
		g.war._picture(DT)


func _eye(from: Vector3, to: Vector3, fov: float) -> void:
	g.cam.position = from
	g.cam.look_at(to)
	g.cam.fov = fov
	g.world.view(fov, sv.size.y, g.cam.position)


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
	p.wheels = false
	p.gear = 0.0
	g._show_legs()
	p.position = at
	p.face((to - at).normalized())
	p.att = p.att * Basis(Vector3.BACK, bank)
	p.frame = p.att
	p.speed = 230.0
	p.vel = (to - at).normalized() * p.speed
	p.boost = true
	p.thrust = 1.0
	for i in 40:
		p.show_body(0.05, g.world.clock)
