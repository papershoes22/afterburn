extends Node
## What each number of the land's shader costs on MEDIUM: the same frozen views with one of them changed at a time, the middle one of many frames.
## AB_HZ=1000 AB_GODOT=--disable-vsync tools/run.sh 300 640 400 res://dev/look_medium.tscn -- --look 2 [--wide 1280 --tall 720] [--out DIR]

const VIEWS := [                                  # name, day, [place, east, south of it], metres over the ground, turned by, tilted by
	["coast", "noon", "field", -1500, 1500, 330, 25, -9],
	["low", "afternoon", "field", 900, -1700, 95, -70, -4],
	["clouds", "afternoon", "field", 2500, 3000, 1350, -30, -10],
	["snow", "polar", "koldvik", -300, 3200, 420, 30, -8],
	["jungle", "steam", "mokara", -100, 900, 120, 0, 1],
	["desert", "heat", "dune_field", -500, -1500, 300, 20, -6],
	["storm", "storm", "field", 0, 2500, 400, 0, -5],
]
const TRIES := [
	["as it is", {}], ["skip 0.5", {"float SKIP": 0.5}], ["skip 0.9", {"float SKIP": 0.9}], ["steps of 2 px", {"float PUFF_S": 2.0}], ["steps of 3 px", {"float PUFF_S": 3.0}],
	["one bump", {"int BUMPS": 1}], ["two bumps", {"int BUMPS": 2}], ["puffs 30", {"int PUFFS": 30, "float PUFF_HURRY": 20.0}], ["puffs 12", {"int PUFFS": 12, "float PUFF_HURRY": 8.0}],
	["puffs 4", {"int PUFFS": 4, "float PUFF_HURRY": 2.0}], ["no clouds", {"int PUFFS": 0}], ["as it is", {}],
]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	Look.begin(a)
	var out: String = arg.call("--out", "")
	var sv := SubViewport.new()
	sv.size = Vector2i(int(arg.call("--wide", "1280")), int(arg.call("--tall", "720")))
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	var next := Look.tried.duplicate()                # (--next light+ground: the trial looks, dev/look_next.gd)
	var w := World.new()
	sv.add_child(w)
	var c := Camera3D.new()
	c.far = 20000.0
	c.near = 0.5
	sv.add_child(c)
	c.current = true
	for q: Array in TRIES if not a.has("--one") else TRIES.slice(0, 1):
		Look.tried = (q[1] as Dictionary).merged(next)
		Look.lands.clear()
		w.mat.shader = Look.land_shader()
		var line := "AB %-24s" % q[0]
		var sum := 0.0
		for v: Array in VIEWS:
			w.set_day(v[1])
			var b: Array = World.sites[v[2]]
			c.position = Vector3(b[0] + v[3], 0, b[1] + v[4])
			c.position.y = World.floor_y(c.position.x, c.position.z) + v[5]
			c.rotation_degrees = Vector3(v[7], -float(v[6]), 0)
			c.fov = 62.0
			w.view(c.fov, sv.size.y)
			w.breathe(c.position, 0.0)
			w.flash = 0.0
			var all := []
			for i in 110:
				await RenderingServer.frame_post_draw
				if i >= 20:
					all.append(RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid()))
			all.sort()
			sum += all[30]                            # (nearly the quickest third: others use this chip, too)
			line += " %s %.3f" % [v[0], all[30]]
			if out != "" and q[0] == "as it is":
				sv.get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
		print("%s  | together %.3f" % [line, sum])
	get_tree().quit()
