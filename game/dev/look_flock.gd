extends Node
## Pictures of the new planes that are only drawn so far (tools/flock.py): res://dev/look_flock.tscn -- --out DIR [--only puffin] [--look 1] [--day afternoon] [--w 1280 --h 800]

const FLOCK: Array[String] = ["cormorant", "kite", "puffin", "petrel", "magpie", "swallow", "goshawk", "stork", "owl", "x37b"]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	var out: String = arg.call("--out", "/tmp")
	Look.begin(a)
	Snd.deaf = true
	add_child(Snd.new())
	var sv := SubViewport.new()
	sv.size = Vector2i(int(arg.call("--w", "1280") as String), int(arg.call("--h", "800") as String))
	sv.own_world_3d = true
	sv.msaa_3d = Look.of(Look.EDGES)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var g := Game.new()
	g.tall_px = sv.size.y
	sv.add_child(g)
	var pane := CanvasLayer.new()
	sv.add_child(pane)
	g.begin(-1)
	pane.add_child(g.war.grade)
	Look.spill(g.cam.environment, sv.size.y)
	g.state = "demo"
	g.steps = []
	g.world.set_day(arg.call("--day", "afternoon") as String)
	g.world.raise_clouds(2300.0)
	Models.mesh("merlin")
	Models._load("flock")
	g.player.visible = false
	for who: String in (arg.call("--only", ",".join(FLOCK)) as String).split(","):
		for k in 4:
			var mi := Models.make(who, 1.0, 1.0)
			g.add_child(mi)
			var low := who == "petrel"
			mi.position = Vector3(2600, 6.5, 9200) if low else (Vector3(2100, 620, 9300) if who != "x37b" else Vector3(2100, Trident.ORBIT, 9300))
			mi.rotation = Vector3(0.0, 0.0, 0.0) if low else [Vector3(0.05, 0.0, 0.22), Vector3(0.03, 0.0, -0.15), Vector3(0.0, 0.0, 0.9), Vector3.ZERO][k] as Vector3
			var r := mi.mesh.get_aabb().size.length() * 0.5
			var dir := [Vector3(0.80, 0.34, -1.0), Vector3(-0.85, 0.42, 0.95), Vector3(0.30, -0.42, -1.0), Vector3(1.0, 0.05, -0.05)][k] as Vector3
			if low and k == 2:
				dir = Vector3(-0.9, 0.16, -0.7)
			var sun := g.world.sun()                  # (the sun has to be on the side one sees)
			var turn := Vector2(sun.x, sun.z).angle_to(Vector2(dir.x, dir.z)) + (0.5 if k != 1 else -0.5)
			mi.rotation.y = 0.0
			var all := Basis(Vector3.UP, turn)
			mi.basis = all * mi.basis
			dir = all * dir
			var mid := mi.position + mi.basis * mi.mesh.get_aabb().get_center()
			g.cam.fov = 30.0
			g.cam.position = mid + dir.normalized() * r * (2.35 if not low else 2.6)
			g.cam.look_at(mid)
			for i in 26:
				if low:                               # what it blows out of the sea
					for s: float in [-1.0, 1.0]:
						for n in 3:
							g.fx.puff(mi.position + all * Vector3(s * randf_range(7.0, 12.0), -5.5, randf_range(2.0, 18.0)), all * Vector3(s * randf_range(3, 9), randf_range(3, 9), 26.0), 1.6, 7.0, randf_range(0.7, 1.5), Color(0.95, 0.98, 1.0), 4, -4.0, 1.0)
				g.world.breathe(g.cam.position, 0.03)
				g.world.tick(0.03)
				g.fx.now = g.world.clock
				g.world.view(30.0, sv.size.y, g.cam.position)
				g.sun_cam.tick()
				g.war._picture(0.0)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			sv.get_texture().get_image().save_png("%s/%s_%d.png" % [out, who, k])
			mi.queue_free()
	get_tree().quit()
