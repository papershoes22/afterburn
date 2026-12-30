extends Node
## The Mariana Trench: first whether trench.gd says the same as the picture's own sums (so many places measured both ways), then pictures from its mouth to its bottom, or with --cost what they cost.
## tools/run.sh 90 1280 800 res://dev/look_trench.tscn -- --out DIR [--look 2] [--cost] [--only N]

## along it, how deep, off the middle (share of its half width), looks along it (degrees: 0 = north), up or down, sonar's wave
const FROM: Array = [
	[600.0, 40.0, 1.35, 60.0, -0.45, 0.0], [300.0, 130.0, 0.0, 10.0, -0.35, 0.0], [-200.0, 330.0, 0.2, 200.0, -0.10, 0.0], [500.0, 760.0, -0.3, 30.0, -0.25, 0.0], [900.0, 1500.0, 0.3, 330.0, -0.05, 0.0],
	[-300.0, 2300.0, 0.0, 20.0, -0.10, 260.0], [100.0, 4200.0, -0.5, 100.0, -0.10, 0.0], [-700.0, 6050.0, 0.0, 0.0, 0.0, 300.0], [0.0, 8500.0, 0.6, 250.0, -0.30, 0.0], [200.0, 10880.0, 0.0, 40.0, -0.10, 330.0],
	[200.0, 10890.0, 0.3, 200.0, 0.05, 0.0]]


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
	_same()
	var j := Craft.new()
	sv.add_child(j)
	var p := Planes.find(a[a.find("--plane") + 1] if a.has("--plane") else "dipper")
	j.set_wings(p)
	j.dress_plane(p)
	for i in 40:
		await get_tree().process_frame
	w.set_day("noon")
	var me := Vector3(Trench.AT.x, 0, Trench.AT.y)
	for k in FROM.size():
		if a.has("--only") and k != int(a[a.find("--only") + 1]):
			continue
		var f: Array = FROM[k]
		var d: float = f[1]
		var at := me + Vector3(Trench.mid(f[0], d) + Trench.wide(d) * float(f[2]), -d, f[0])
		var b := Basis(Vector3.UP, deg_to_rad(-float(f[3]))) * Basis(Vector3.RIGHT, float(f[4]))
		print("AB view %d: %d m down, %.0f m of free water" % [k, int(d), Trench.room(at)])
		c.transform = Transform3D(b, at)
		j.position = at + b * Vector3(7, -6, -40)
		j.face(b * Vector3(-0.25, -0.05, -0.95))
		j.show_body(0.1, 1.0)
		w.view(60, sv.size.y, at)
		w.under(at)
		w.lamps(j.position + j.att * Vector3(0, 0, -11), -j.att.z, 1.5, 0.0062)
		w.ping(j.position, float(f[5]))
		w.tick(0.4)
		var gpu := 0.0
		for i in 40 if a.has("--cost") else 5:
			w.tick(0.016)
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid())
		if a.has("--cost"):
			print("AB in the trench, view %d (%d m): %.2f ms" % [k, int(d), gpu / 40.0])
		if out != "":
			sv.get_texture().get_image().save_png("%s/trench_%02d.png" % [out, k])
	get_tree().quit()


## The shader's sums on the graphics card, into a picture, beside ours.
func _same() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.use_hdr_2d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var r := ColorRect.new()
	r.size = Vector2(64, 64)
	var s := Shader.new()
	s.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\n#include \"res://trench.gdshaderinc\"\nvoid fragment() {\n\tvec2 k = floor(UV * 64.0);\n\tvec3 p = vec3(k.x * 19.0 - 600.0, -(k.y * 173.0 + 3.0), k.x * 71.0 - 2200.0 + k.y * 7.0);\n\tCOLOR = vec4(tr_gap(p) / 1000.0, 0.0, 0.0, 1.0);\n}"
	var m := ShaderMaterial.new()
	m.shader = s
	r.material = m
	vp.add_child(r)
	for i in 4:
		await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	var worst := 0.0
	var off := 0
	for y in 64:
		for x in 64:
			var mine := Trench.gap(Vector3(x * 19.0 - 600.0, -(y * 173.0 + 3.0), x * 71.0 - 2200.0 + y * 7.0))
			var d := absf(mine - im.get_pixel(x, y).r * 1000.0)
			worst = maxf(worst, d)
			off += int(d > 2.0)
	var land := -99.0
	for z in range(-2700, 2701, 40):
		for x in range(-760, 761, 40):
			land = maxf(land, World.land(Trench.AT.x + x, Trench.AT.y + z))
	print("AB %s nothing but deep sea over it: %.0f m at the highest" % ["ok " if land < -60.0 else "BAD", land])
	print("AB %s the picture and the game mean the same walls: %d of 4096 places more than 2 m apart, %.2f m at the most" % ["ok " if off < 12 else "BAD", off, worst])
	vp.queue_free()
