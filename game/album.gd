class_name Album
extends SubViewport
## A small picture of every plane, for the page where one is picked (picker.gd): taken from the planes themselves, all of them at once, while the game starts and the screen is still black. Always at noon
## and always with their dark edges, whatever the time of day and the graphics are. That takes half a second, so the sheet is kept (user://planes_....png) until a model changes. As coarse as the lettering, so that both are of one kind.

const W := 35                     # one picture
const H := 26
const ROW := 8                    # so many side by side
const GAP := 10                   # ... and so far apart: long wings must not reach into the next picture
const FOV := 4.0                  # from far away: all of them seen from the same side
const POINT := 0.08               # ... as models no longer than a car, or the haze would lie over them: so many metres for one point of the picture

static var sheet: Texture2D       # null = there are none: then the board shows its shelves without pictures
static var ready_now := false     # tried, whatever came of it: nobody waits any longer
static var place := {}            # id -> where on the sheet
static var took := 0              # so many milliseconds longer it was black for this


## Runs once. main: its day is put back afterwards.
static func take(main: Main) -> void:
	if ready_now:
		return
	var all := Planes.LIST.filter(func(p: Dictionary) -> bool: return not p.has("ship"))
	for i in all.size():
		place[all[i].id] = Rect2(Vector2(i % ROW * (W + GAP), i / ROW * (H + GAP)) + Vector2(GAP, GAP) * 0.5, Vector2(W, H))
	var kept := "planes_%s.png" % _mark(all)
	if FileAccess.file_exists("user://" + kept):
		var img := Image.load_from_file("user://" + kept)
		if img and img.get_width() == ROW * (W + GAP):
			sheet = ImageTexture.create_from_image(img)
			ready_now = true
			return
	var a := Album.new()
	main.add_child(a)
	await a._shoot(main, all)
	a.queue_free()
	ready_now = true
	if sheet == null or DisplayServer.get_name() == "headless":
		return
	for f in DirAccess.get_files_at("user://"):       # (those of an older version)
		if f.begins_with("planes_") and f.ends_with(".png"):
			DirAccess.remove_absolute("user://" + f)
	sheet.get_image().save_png("user://" + kept)


## Changes with the planes and their models.
static func _mark(all: Array) -> String:
	var what := [W, H, GAP, all.map(func(p: Dictionary) -> Array: return [p.id, p.size, p.tips])]
	for f in ["models", "rotors", "flock", "trident", "abyss"]:
		var file := FileAccess.open("res://data/%s.bin.gz" % f, FileAccess.READ)
		what.append(file.get_length() if file else 0)
	return "%x" % hash(what)


func _shoot(main: Main, all: Array) -> void:
	var since := Time.get_ticks_msec()
	var cell := Vector2(W + GAP, H + GAP)
	size = Vector2i(ROW * int(cell.x), ceili(all.size() / float(ROW)) * int(cell.y))
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var day := main.game.world.day
	main.game.world.set_day("noon")
	RenderingServer.global_shader_parameter_set("lavish", 0.0)
	var cam := Camera3D.new()
	cam.fov = FOV
	cam.far = 8000.0
	add_child(cam)
	var far := size.y * 0.5 / tan(deg_to_rad(FOV * 0.5)) * POINT
	cam.position = Vector3(0, 2000, 0) + Vector3(-0.62, 0.62, -0.70).normalized() * far
	cam.look_at(Vector3(0, 2000, 0))
	for i in all.size():
		var p: Dictionary = all[i]
		var c := Craft.new()
		add_child(c)
		c.set_wings(p)
		c.dress_plane(p)
		c.spun = 0.0
		c.show_body(0.05, 0.0)
		for m in c.mats:                              # (so small, spots are only noise)
			m.set_shader_parameter("camo", 0.3)
			if m.next_pass:                           # (its dark edge, also from so far away)
				(m.next_pass as ShaderMaterial).set_shader_parameter("reach", 1000.0)
		for t: Array in c.trail_a:
			t.clear()
		var big := float(W) / (((float(p.nose) + float(p.tail)) * 0.62 + (p.tips as Vector3).x * 1.24) * float(p.size) * 1.10) * POINT
		var at := Vector2(i % ROW, i / ROW)
		c.scale = Vector3.ONE * big
		c.position = Vector3(0, 2000, 0) + cam.basis.x * ((at.x + 0.5) * cell.x - size.x * 0.5) * POINT - cam.basis.y * ((at.y + 0.5) * cell.y - size.y * 0.5) * POINT - Vector3(0, 0, (float(p.tail) - float(p.nose)) * 0.5 * float(p.size) * big)
	for i in 4:
		await main.get_tree().process_frame
	var img := get_texture().get_image()
	sheet = ImageTexture.create_from_image(img) if img and not img.is_empty() else null
	main.game.world.set_day(day)
	took = Time.get_ticks_msec() - since
	RenderingServer.global_shader_parameter_set("lavish", 1.0 if Look.heavy() else 0.0)
