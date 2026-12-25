extends Node
## What the world looks like from far up (--out DIR, --day dawn): the same place at rising heights, straight ahead and looking down.
## Prints what each picture costs the graphics chip.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var day: String = a[a.find("--day") + 1] if a.has("--day") else "dawn"
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 400)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var w := World.new()
	sv.add_child(w)
	w.set_day(day)
	w.tick(0.1)
	var c := Camera3D.new()
	c.far = 24000.0
	c.fov = 66
	sv.add_child(c)
	w.view(66, 400)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	var f: Array = World.sites.field
	var home := Vector3(f[0], 0, f[1])
	var n := 0
	for q: Array in [[9000, -0.35], [16000, -0.5], [22000, -0.6], [30000, -0.7], [45000, -0.6], [45000, -1.4], [70000, -0.45], [100000, -0.30], [100000, -0.9], [100000, -1.45], [140000, -0.40], [100000, 0.3]]:
		c.position = home + Vector3(4000, float(q[0]), 9000)
		c.rotation = Vector3(float(q[1]), 0.5, 0)
		var ms := 0.0
		for i in 8:
			await get_tree().process_frame
			ms = RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid())
		print("AB %d m, nose %.2f: %.2f ms" % [q[0], q[1], ms])
		sv.get_texture().get_image().save_png("%s/%02d.png" % [out, n])
		n += 1
	get_tree().quit()
