extends Node
## Is any land missing? Draws the same views with the game's shader and with a slow, exact one, as maps of what every
## pixel hit and how far away it is. tools/land_check.py runs this and compares them. --low: from the ground, as at a coast gun, every third view through its sight.

const SEE := "ALBEDO = pow(max(col, 0.0), vec3(2.2));"
const MAP := "ALBEDO = pow(vec3(float(hit) / 3.0, log2(t + 1.0) / 16.0, float(took) / float(STEPS)), vec3(2.2));"
const WALK := "for (int i = 0; i < STEPS; i++) {"
const DAYS := ["sunset", "noon", "dawn", "afternoon", "storm"]

var sv: SubViewport
var w: World
var c: Camera3D
var out := "/tmp"


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[a.find("--out") + 1]
	var many := int(a[a.find("--views") + 1])
	var fast := FileAccess.get_file_as_string(a[a.find("--shader") + 1])
	if a.has("--low"):
		fast = fast.replace("const float WALKS = 0.0;", "const float WALKS = 1.0;")
	var slow := RegEx.create_from_string("const int STEPS = \\d+;").sub(fast, "const int STEPS = 9000;").replace("const float CARE = 1.0;", "const float CARE = 0.1;")
	var kinds := {"fast": fast, "slow": slow, "fastmap": _map(fast), "slowmap": _map(slow)}
	sv = SubViewport.new()
	sv.size = Vector2i(640, 400)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	w = World.new()
	sv.add_child(w)
	c = Camera3D.new()
	c.far = 24000.0
	c.near = 0.4
	sv.add_child(c)
	c.current = true
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	var shaders := {}
	for k: String in kinds:
		shaders[k] = Shader.new()
		shaders[k].code = kinds[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a[a.find("--seed") + 1])
	var cost := 0.0
	var top := 0.0
	for i in many:
		# every other view is the title's: circling a jet 420 m up on its way over the airfield; the rest are flights at any height
		var at := Vector3(rng.randf() * World.W, 0, rng.randf() * World.W)
		var turn := rng.randf() * TAU
		if i % 2 == 0:
			var f: Array = World.sites.field
			at = Vector3(f[0] - 900.0, 420.0 + rng.randf_range(2, 16), f[1] + 2600.0) + Vector3(0.287, 0, -0.958) * rng.randf() * 9000.0
			c.rotation = Vector3(rng.randf_range(-0.28, 0.02), turn, 0)
			c.fov = 58.0
		else:
			at.y = rng.randf_range(60, 900) if i % 8 != 1 else rng.randf_range(2000, 16000)
			c.rotation = Vector3(rng.randf_range(-0.5, 0.3), turn, rng.randf_range(-0.7, 0.7))
			c.fov = 62.0
		var least := 20.0
		if a.has("--low"):
			var all: Array = World.sites.grounds
			var k0 := rng.randi() % all.size()
			var g: Array = World.sites.field if i % 4 == 0 else [all[k0].x, all[k0].z]
			for k in 40:
				at = Vector3(g[0] + rng.randf_range(-1300, 1300), 0, g[1] + rng.randf_range(-1300, 1300))
				if World.land(at.x, at.z) > 4.0 and [Vector2.ZERO, Vector2(30, 0), Vector2(-30, 0), Vector2(0, 30), Vector2(0, -30)].all(func(o: Vector2) -> bool: return World.treetops(at.x + o.x, at.z + o.y) <= 0.0):      # (no gun stands in a wood)
					break
			least = rng.randf_range(4.0, 14.0)
			c.rotation = Vector3(rng.randf_range(-0.03, 0.08), turn, 0)
			c.fov = 14.0 if i % 3 == 2 else 62.0
		at.y = maxf(at.y, World.floor_y(at.x, at.z) + least)
		c.position = at
		w.set_day(DAYS[i / 2 % DAYS.size()])
		w.view(c.fov, 400)
		w.tick(0.5)
		w.flash = 0.0
		for k: String in kinds:
			w.mat.shader = shaders[k]
			var t := 0.0
			var n := 12 if k == "fast" else 3
			for f in n:
				await RenderingServer.frame_post_draw
				if f >= 4:
					t += RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid())
			if k == "fast":
				cost += t / (n - 4)
				top = maxf(top, t / (n - 4))
			sv.get_texture().get_image().save_png("%s/%03d_%s.png" % [out, i, k])
	print("AB gpu %.3f ms a frame at 640x400, the heaviest view %.3f" % [cost / many, top])
	get_tree().quit()


func _map(code: String) -> String:
	return code.replace(SEE, MAP).replace(WALK, "int took = 0;\n" + WALK + " took = i;")
