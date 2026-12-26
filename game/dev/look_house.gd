extends Node
## Houses from close up, as one sees them from a gun or a runway: the game's walk of the ray against the slow, exact one (CARE).
## res://dev/look_house.tscn -- --out DIR [--look 0]. Prints how many pixels are clearly wrong, and the cost.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Look.begin(a)
	var out: String = a[a.find("--out") + 1]
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720) if Look.rich() else Vector2i(640, 400)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	var w := World.new()
	sv.add_child(w)
	w.set_day("afternoon")
	var c := Camera3D.new()
	c.far = 20000.0
	c.near = 0.5
	c.fov = 62.0
	sv.add_child(c)
	c.current = true
	w.view(c.fov, sv.size.y)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var spots := []
	var f: Array = World.sites.field
	for n in 60000:                                   # places with a house 28 to 60 m ahead, and none where we stand
		var cell := Vector2i(floori((f[0] + r.randf_range(-5000, 5000)) / 30.0), floori((f[1] + r.randf_range(-5000, 5000)) / 30.0))
		var h := World.house(cell.x, cell.y)
		if h.is_empty():
			continue
		var turn := r.randf() * TAU
		var at := h[0] as Vector3 - Vector3(sin(turn), 0, -cos(turn)) * r.randf_range(28.0, 60.0)
		if World.house(floori(at.x / 30.0), floori(at.z / 30.0)).is_empty() and World.land(at.x, at.z) > 6.0:
			spots.append([Vector2(at.x, at.z), turn])
		if spots.size() == 8:
			break
	var wrong := [0, 0]
	for i in spots.size():
		var p: Vector2 = spots[i][0]
		c.position = Vector3(p.x, World.floor_y(p.x, p.y) + 4.5, p.y)
		c.rotation = Vector3(0.0, -float(spots[i][1]), 0.0)
		var pics := []
		for exact in 2:
			Look.tried = {} if exact == 0 else {"float CARE": 0.12, "int STEPS": 3000}
			Look.lands.clear()
			w.mat.shader = Look.land_shader(true)
			var ms := 0.0
			for k in 40:
				await RenderingServer.frame_post_draw
				ms = RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid())
			pics.append(sv.get_texture().get_image())
			if exact == 0:
				print("AB house %d: %.3f ms" % [i, ms])
			(pics[exact] as Image).save_png("%s/house_%d_%s.png" % [out, i, ["game", "exact"][exact]])
		for y in sv.size.y:
			for x in sv.size.x:
				var d := (pics[0] as Image).get_pixel(x, y) - (pics[1] as Image).get_pixel(x, y)
				wrong[0] += int(absf(d.r) + absf(d.g) + absf(d.b) > 0.45)
				wrong[1] += 1
	print("AB clearly wrong: %.3f percent of the pixels" % (100.0 * wrong[0] / wrong[1]))
	get_tree().quit()
