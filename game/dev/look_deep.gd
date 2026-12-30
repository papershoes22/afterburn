extends Node
## Under water (deep.gdshader, World.under): pictures from eight places, or with --cost what one of them costs beside the land from the air.
## tools/run.sh 60 1280 800 res://dev/look_deep.tscn -- --out DIR [--look 2] [--plane dipper] [--cost]

const FROM: Array = [
	# where (from Haven: east, south), how deep, looks towards (degrees), up or down, when
	["slope", 14.0, 200.0, -0.10, "noon"], ["slope", 7.0, 20.0, 0.42, "noon"], ["mid", 34.0, 70.0, -0.16, "noon"], ["mid", 30.0, 300.0, 0.95, "noon"],
	["far", 60.0, 120.0, -0.05, "noon"], ["mid", 16.0, 250.0, 0.05, "sunset"], ["slope", 12.0, 200.0, -0.05, "night"], ["mid", 22.0, 160.0, -0.35, "storm"]]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1] if a.has("--out") else ""
	Look.set_level(int(a[a.find("--look") + 1]) if a.has("--look") else 0)
	var tall: int = 400 if Look.level == 0 else (720 if Look.level == 2 else 800)
	var sv := SubViewport.new()
	sv.size = Vector2i(int(tall * 1.6), tall)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	var w := World.new()
	sv.add_child(w)
	var c := Camera3D.new()
	c.far = 30000.0
	c.fov = 60
	sv.add_child(c)
	w.ready_to_dive()
	var p := Planes.find(a[a.find("--plane") + 1] if a.has("--plane") else "swallow")
	var j := Craft.new()
	sv.add_child(j)
	j.set_wings(p)
	j.dress_plane(p)
	for i in 40:
		await get_tree().process_frame
	for k in FROM.size():
		var f: Array = FROM[k]
		if not World.DAYS.has(f[4]):
			f = f.duplicate()
			f[4] = "noon"
		w.set_day(f[4])
		var at := _place(f[0], float(f[1]))
		var b := Basis(Vector3.UP, deg_to_rad(float(f[2]))) * Basis(Vector3.RIGHT, float(f[3]))
		c.transform = Transform3D(b, at)
		j.position = at + b * Vector3(9, -6, -46)
		j.face(b * Vector3(-0.55, 0.0, -0.8))
		j.show_body(0.1, 1.0)
		w.view(60, sv.size.y, at)
		w.under(at)
		w.tick(0.4)
		var gpu := 0.0
		for i in 40 if a.has("--cost") else 4:
			w.tick(0.016)
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid())
		if a.has("--cost"):
			print("AB under water, view %d (%s, %d m): %.2f ms" % [k, f[0], int(f[1]), gpu / 40.0])
		if out != "":
			sv.get_texture().get_image().save_png("%s/deep_%d.png" % [out, k])
	if a.has("--cost"):
		var up := _place("mid", -400.0)
		c.transform = Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.RIGHT, -0.12), up)
		w.view(60, sv.size.y, up)
		w.under(up)
		var gpu := 0.0
		for i in 60:
			w.tick(0.016)
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid()) if i >= 20 else 0.0
		print("AB the same place from 400 m up: %.2f ms" % (gpu / 40.0))
	get_tree().quit()


## A place in the sea near Haven: on the slope of the coast, further out, or where it is deepest.
func _place(what: String, deep: float) -> Vector3:
	var want: Vector2 = {"slope": Vector2(-32, -20), "mid": Vector2(-52, -40), "far": Vector2(-80, -66)}[what]
	for n in 9000:
		var q := Vector3(World.home.x, 0, World.home.y) + Vector3(600.0 + n * 0.9, 0, 0).rotated(Vector3.UP, n * 2.39996)
		var y := World.land(q.x, q.z)
		if y < want.x or y > want.y:
			continue
		if -deep > y + 5.0 or deep < 0.0:
			return Vector3(q.x, -deep, q.z)
	return Vector3(World.home.x, -deep, World.home.y)
