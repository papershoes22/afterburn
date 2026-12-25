extends Node
## Test pictures of the three lands beyond the islands: from the ground, from where one flies, and from high up
## (tools/run.sh ... res://dev/look_areas.tscn -- --out DIR [--only desert] [--day polar] [--at x,y,z,turn,tilt] [--look 1] [--wide 1720 --tall 720]).
## Also prints what each picture costs the graphics chip (AB_HZ=1000 AB_GODOT=--disable-vsync, or the numbers are too high).

const SHOTS := [
	# name, land, day, [place, east, south of it], metres over the ground there (or the sea if below 0), turned by, tilted by
	["desert_1_dunes", "heat", "dune_field", -500, -1500, 60, 20, -4],
	["desert_2_canyon", "dusk", "canyon_a", 0, 300, 70, 0, 2],
	["desert_3_inside", "heat", "canyon_c", 0, 0, 55, 40, 4],
	["desert_4_mesa", "dusk", "safran", 0, 2600, 520, 25, -8],
	["desert_5_town", "heat", "safran", -300, 1100, 240, -10, -12],
	["desert_6_salt", "heat", "mesa", 4700, -1300, 420, 250, -9],
	["desert_7_high", "heat", "safran", 0, 5000, 5200, 15, -24],
	["desert_8_top", "dusk", "mesa", 0, 6000, 11000, 0, -30],
	["north_1_fjord", "polar", "pens", 150, 2600, 90, 0, 2],
	["north_2_glacier", "polar", "pens", 60, -500, 230, 12, -3],
	["north_3_plain", "polar", "ice_field", -400, 1700, 70, 15, -3],
	["north_4_coast", "whiteout", "koldvik", 700, 1500, 260, 40, -7],
	["north_5_range", "polar", "koldvik", -300, 3200, 700, 30, -7],
	["north_6_cap", "noon", "pens", -1200, 800, 900, 35, -8],
	["north_7_high", "polar", "pens", 0, 6500, 5200, 5, -26],
	["north_8_top", "noon", "pens", 0, 7000, 11000, 0, -33],
	["jungle_1_river", "steam", "mokara", -100, 900, 45, 0, 2],
	["jungle_2_gorge", "steam", "dam", 260, 1300, 120, 8, 2],
	["jungle_3_lake", "steam", "dam", 0, 700, 330, 10, -10],
	["jungle_4_towers", "dawn", "green_field", -2200, -300, 60, -60, 2],
	["jungle_5_volcano", "steam", "volcano", -2600, 2300, 420, 48, -2],
	["jungle_6_crater", "night", "volcano", -60, 420, 330, 8, -48],
	["jungle_7_high", "steam", "mokara", 1500, 5200, 5200, 0, -26],
	["jungle_8_top", "noon", "mokara", 2500, 5500, 11000, 0, -33],
	["border_1", "noon", "field", 9200, 2000, 700, -90, -6],
	["border_2", "noon", "field", 3000, 9000, 900, 180, -6],
]


func _ready() -> void:
	var out := "/tmp"
	var a := OS.get_cmdline_user_args()
	var arg := func(what: String, or_else: String) -> String: return a[a.find(what) + 1] if a.has(what) else or_else
	out = arg.call("--out", out)
	var only: String = arg.call("--only", "")
	var day: String = arg.call("--day", "")
	var sv := SubViewport.new()
	Look.begin(a)
	sv.size = Vector2i(int(arg.call("--wide", "640")), int(arg.call("--tall", "400")))
	RenderingServer.viewport_set_measure_render_time(sv.get_viewport_rid(), true)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var t0 := Time.get_ticks_msec()
	var w := World.new()
	sv.add_child(w)
	print("AB  the world took %d ms to load, memory now %.0f MB, on the graphics chip %.0f MB" % [Time.get_ticks_msec() - t0, _memory(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	var c := Camera3D.new()
	c.far = 20000.0
	c.near = 0.5
	sv.add_child(c)
	c.current = true
	for i in 6:
		await get_tree().process_frame
	var shots := SHOTS.duplicate()
	if a.has("--at"):
		var q := (arg.call("--at", "") as String).split_floats(",")
		shots = [["at", day if day != "" else "noon", "", q[0], q[2], q[1], q[3], q[4]]]
	for s: Array in shots:
		if only != "" and not (s[0] as String).begins_with(only):
			continue
		w.set_day(day if day != "" else s[1])
		var p := Vector3(s[3], s[5], s[4])
		if s[2] != "":
			var b: Array = World.sites[s[2]]
			p += Vector3(b[0], 0, b[1])
			p.y += World.floor_y(p.x, p.z)
		c.position = p
		c.rotation_degrees = Vector3(s[7], -float(s[6]), 0)
		c.fov = 62.0
		w.view(c.fov, sv.size.y)
		w.breathe(p, 0.0)
		w.tick(0.5)
		w.flash = 0.0
		var ms := 0.0
		for i in 60:
			await RenderingServer.frame_post_draw
			if i >= 20:
				ms += RenderingServer.viewport_get_measured_render_time_gpu(sv.get_viewport_rid()) / 40.0
		print("AB %-18s %.2f ms" % [s[0], ms])
		sv.get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
	get_tree().quit()


func _memory() -> float:
	return OS.get_static_memory_usage() / 1048576.0
