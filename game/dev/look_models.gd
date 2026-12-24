extends Node
## Test pictures of every model.


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var sv := SubViewport.new()
	sv.size = Vector2i(480, 320)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var w := World.new()
	sv.add_child(w)
	w.set_day("noon")
	w.tick(0.1)
	var c := Camera3D.new()
	c.far = 20000.0
	c.fov = 40
	sv.add_child(c)
	w.view(40, 320)
	Models.mesh("merlin")
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray()
	var at := Vector3(9000, 900, 6500)
	for part: String in Models.meshes:
		if (not only.is_empty() and not part in only) or part.begins_with("cab"):
			continue
		var mi := Models.make(part, 1.0, 0.12 if part == "leviathan" else 1.0)
		sv.add_child(mi)
		mi.position = at
		var box := mi.mesh.get_aabb()
		var r := box.size.length() * 0.5
		var mid := at + box.get_center()
		for k in 3:
			var dir := [Vector3(0.75, 0.55, 1.0), Vector3(-0.8, 0.45, -1.0), Vector3(0.5, -0.5, -0.8)][k] as Vector3
			c.position = mid + dir.normalized() * r * (2.0 if r < 400 else 1.4)
			c.look_at(mid)
			for i in 2:
				await get_tree().process_frame
			var img := sv.get_texture().get_image()
			img.save_png("%s/%s_%d.png" % [out, part, k])
		mi.queue_free()
	get_tree().quit()
