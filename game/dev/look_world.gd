extends Node
## Test pictures of the world only (tools/run.sh ... res://dev/look_world.tscn -- --out DIR).


func _ready() -> void:
	var out := "/tmp"
	var a := OS.get_cmdline_user_args()
	if a.has("--out"):
		out = a[a.find("--out") + 1]
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 400)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var w := World.new()
	sv.add_child(w)
	var c := Camera3D.new()
	c.far = 20000.0
	c.near = 0.5
	sv.add_child(c)
	c.current = true
	var f: Array = World.sites.field
	var shots := [
		["noon_chase", "noon", Vector3(f[0] - 200, 640, f[1] + 2300), -8.0, 20.0, 62.0],
		["noon_top", "noon", Vector3(f[0] - 900, 760, f[1] + 1100), -90.0, 0.0, 40.0],
		["noon_low", "noon", Vector3(f[0] - 700, 95, f[1] + 1750), 2.0, 10.0, 62.0],
		["dawn", "dawn", Vector3(6000, 560, 9800), -6.0, -90.0, 62.0],
		["afternoon", "afternoon", Vector3(6400, 700, 7000), -14.0, 180.0, 62.0],
		["sunset", "sunset", Vector3(8400, 420, 8000), -3.0, 90.0, 62.0],
		["storm", "storm", Vector3(6400, 380, 11000), -4.0, 30.0, 62.0],
		["night", "night", Vector3(f[0], 520, f[1] + 2600), -7.0, 0.0, 62.0],
		["beach", "afternoon", Vector3(6900, 60, 9700), -3.0, 60.0, 62.0],
		["high3", "noon", Vector3(f[0], 3000, f[1] + 5000), -18.0, 10.0, 62.0],
		["high11", "noon", Vector3(f[0], 11000, f[1] + 9000), -14.0, 30.0, 62.0],
		["high22", "afternoon", Vector3(f[0], 22000, f[1] + 9000), -10.0, 60.0, 62.0],
	]
	for i in 6:
		await get_tree().process_frame
	for s: Array in shots:
		w.set_day(s[1])
		c.position = s[2]
		c.rotation_degrees = Vector3(s[3], s[4], 0)
		c.fov = s[5]
		w.view(c.fov, 400)
		w.tick(0.5)
		w.flash = 0.0
		for i in 3:
			await get_tree().process_frame
		var img := sv.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, s[0]])
	get_tree().quit()
