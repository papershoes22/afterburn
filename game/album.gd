class_name Album
extends SubViewport
## A small picture of every plane, taken from the plane itself: one at each picture of the game, the first time somebody wants them. (picker.gd shows them.) As coarse as the lettering, so that both are
## of one kind.

static var pics := {}             # id and size -> its picture; they stay for the whole evening

var todo := []
var cam: Camera3D
var craft: Craft
var key := ""
var shown := 0


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	cam = Camera3D.new()
	cam.fov = 20.0
	cam.far = 4000.0
	add_child(cam)


static func of(id: String, wide: int, high: int) -> Texture2D:
	return pics.get("%s %d %d" % [id, wide, high])


func want(planes: Array, wide: int, high: int) -> void:
	for p: Dictionary in planes:
		var k := "%s %d %d" % [p.id, wide, high]
		if not pics.has(k) and not todo.any(func(q: Array) -> bool: return q[0] == k):
			todo.append([k, p, wide, high])


func tick() -> void:
	if craft:
		shown += 1
		if shown < 3:
			return
		var img := get_texture().get_image()
		pics[key] = ImageTexture.create_from_image(img)
		craft.queue_free()
		craft = null
	if todo.is_empty():
		return
	var q: Array = todo.pop_front()
	key = q[0]
	var p: Dictionary = q[1]
	size = Vector2i(q[2], q[3])
	craft = Craft.new()
	add_child(craft)
	craft.set_wings(p)
	craft.dress_plane(p)
	craft.spun = 0.0
	for m in craft.mats:                              # (so small, spots are only noise)
		m.set_shader_parameter("camo", 0.3)
	craft.position = Vector3(0, 900, 0)
	for i in 3:
		craft.show_body(0.05, i * 0.05)
	for t: Array in craft.trail_a:
		t.clear()
	var long: float = float(p.nose) + float(p.tail)
	var span: float = (p.tips as Vector3).x * 2.0
	var dir := Vector3(-0.62, 0.62, -0.70).normalized()
	var far: float = (long * 0.62 + span * 0.62) * float(p.size) * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) / (float(q[2]) / q[3]) * 1.02
	cam.position = craft.position + dir * far
	cam.look_at(craft.position + Vector3(0, 0, (float(p.tail) - float(p.nose)) * 0.5 * float(p.size)))
	shown = 0
