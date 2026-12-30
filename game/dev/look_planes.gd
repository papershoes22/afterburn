extends Node
## Pictures of the player's planes with everything moving: clean, ready to land, stick over and back, seen from below.
## tools/look.sh planes, or --only swift,gannet; --nose = from close up, at the windows; --belly = at what hangs below; --big 3 = three times the size; --look 1 = the graphics level


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	Look.set_level(int(a[a.find("--look") + 1]) if a.has("--look") else 0)
	var sv := SubViewport.new()
	sv.size = Vector2i(520, 330) * (int(a[a.find("--big") + 1]) if a.has("--big") else 1)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var w := World.new()
	sv.add_child(w)
	w.set_day("noon")
	w.tick(0.1)
	var c := Camera3D.new()
	c.far = 20000.0
	c.fov = 34
	sv.add_child(c)
	w.view(34, sv.size.y)
	for p: Dictionary in Planes.LIST:
		if not only.is_empty() and not p.id in only:
			continue
		var j := Craft.new()
		sv.add_child(j)
		j.set_wings(p)
		j.dress_plane(p)
		j.light_up(p.flames, p.wide)
		j.position = Vector3(9000, 900, 6500)
		for k in 4:
			j.flap = [0.0, 1.0, 0.25, 0.0][k]
			j.nozzle = [0.0, 0.92, 0.3, 0.0][k]
			j.swing = [1.0, 0.0, 0.0, 0.0][k]
			j.brake = k == 1
			j.spun = [1.0, 0.0, 1.0, 1.0][k]           # (blades: a veil, or standing still)
			j.gun_yaw = [0.0, 0.7, -0.5, 0.0][k]
			j.gun_pitch = [0.0, -0.4, 0.2, 0.0][k]
			j.steer = [Vector2.ZERO, Vector2.ZERO, Vector2(1, 1), Vector2.ZERO][k]
			j.rudder = 1.0 if k == 2 else 0.0
			j.boost = k == 0 and j.burner
			j.thrust = 1.0 if k == 0 else 0.4
			for i in 40:
				j.show_body(0.05, i * 0.05)
			for t: Array in j.trail_a:
				t.clear()
			var far: float = maxf(p.nose + p.tail, (p.tips as Vector3).x * 2.0) * p.size * 1.75
			var dir := [Vector3(0.62, 0.50, -0.85), Vector3(-0.60, 0.42, 1.0), Vector3(0.35, 0.60, 1.0), Vector3(0.45, -0.75, 0.55)][k] as Vector3
			c.position = j.position + dir.normalized() * far
			c.look_at(j.position)
			if a.has("--nose"):
				var at := j.position + j.att * (p.eye as Vector3) * float(p.size)
				c.position = at + ([Vector3(0.62, 0.42, -0.85), Vector3(-0.95, 0.25, -0.35), Vector3(0.0, 0.55, -1.0), Vector3(0.7, 0.6, 0.6)][k] as Vector3).normalized() * 13.0
				c.look_at(at)
			if a.has("--belly"):                       # what hangs below, from close up, the gun level, half down and straight down
				j.gun_yaw = [0.0, 0.9, 0.0, 0.0][k]
				j.gun_pitch = [0.0, -0.7, -1.55, 0.0][k]
				for i in 40:
					j.show_body(0.05, i * 0.05)
				var at := j.position + Vector3(0, -1.6, 0) * float(p.size)
				c.position = at + ([Vector3(-0.95, -0.22, -0.75), Vector3(-1.0, -0.10, -0.55), Vector3(-1.0, -0.15, 0.15), Vector3(0.05, -1.0, 0.45)][k] as Vector3).normalized() * 15.0
				c.look_at(at)
			for i in 3:
				await get_tree().process_frame
			sv.get_texture().get_image().save_png("%s/%s_%d.png" % [out, p.id, k])
		j.queue_free()
	get_tree().quit()
