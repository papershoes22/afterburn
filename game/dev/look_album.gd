extends Node
## The small pictures of all planes (album.gd) on one sheet, four times as big: res://dev/look_album.tscn -- --out FILE.png [--wide 38 --high 27]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var wide := int(a[a.find("--wide") + 1]) if a.has("--wide") else 38
	var high := int(a[a.find("--high") + 1]) if a.has("--high") else 27
	var w := World.new()
	add_child(w)
	w.set_day("noon")
	w.tick(0.1)
	var album := Album.new()
	add_child(album)
	var all := Planes.LIST.filter(func(p: Dictionary) -> bool: return not p.has("ship"))
	album.want(all, wide, high)
	while album.craft != null or not album.todo.is_empty():
		album.tick()
		await get_tree().process_frame
	var sheet := Image.create_empty(wide * 8, high * 5, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.10, 0.12, 0.18))
	for i in all.size():
		var img := Album.of(all[i].id, wide, high).get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(img, Rect2i(0, 0, wide, high), Vector2i(i % 8 * wide, i / 8 * high))
	sheet.resize(sheet.get_width() * 4, sheet.get_height() * 4, Image.INTERPOLATE_NEAREST)
	sheet.save_png(a[a.find("--out") + 1])
	get_tree().quit()
