class_name Models
## The machines' meshes, read once from data/models.bin.gz, trident.bin.gz, forts.bin.gz, rotors.bin.gz, dread.bin.gz, flock.bin.gz and abyss.bin.gz (tools/models.py makes them all).

static var meshes := {}
static var _open := {}            # a shader -> the same one with OPEN
static var moves := {}            # which parts of a plane move, and about which line (data/moves.json)


static func _load(from := "models") -> void:
	var b := FileAccess.get_file_as_bytes("res://data/%s.bin.gz" % from).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var hl := b.decode_u32(0)
	var head: Dictionary = JSON.parse_string(b.slice(4, 4 + hl).get_string_from_utf8())
	for part: String in head:
		var at: int = 4 + hl + int(head[part][0])
		var n: int = head[part][1]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b.slice(at, at + n * 12).to_vector3_array()
		arr[Mesh.ARRAY_NORMAL] = b.slice(at + n * 12, at + n * 24).to_vector3_array()
		arr[Mesh.ARRAY_COLOR] = b.slice(at + n * 24, at + n * 40).to_color_array()
		arr[Mesh.ARRAY_TANGENT] = b.slice(at + n * 40, at + n * 56).to_float32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, 0)
		meshes[part] = m


static func moving(part: String) -> Array:
	if moves.is_empty():
		moves = JSON.parse_string(FileAccess.get_file_as_string("res://data/moves.json"))
		moves.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/rotors_moves.json")) as Dictionary)
		moves.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/flock_moves.json")) as Dictionary)
		moves.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/abyss_moves.json")) as Dictionary)
	return moves.get(part, [])


static func mesh(part: String) -> ArrayMesh:
	if meshes.is_empty():
		_load()
		_load("trident")
		_load("forts")
		_load("rotors")
		_load("dread")
		_load("flock")
		_load("abyss")
	return meshes[part]


## The same shader once more, able to look through holes (OPEN in toon.gdshader and outline.gdshader).
static func opened(s: Shader) -> Shader:
	if not _open.has(s):
		var o := Shader.new()
		o.code = s.code.replace("shader_type spatial;", "shader_type spatial;\n#define OPEN")
		_open[s] = o
	return _open[s]


## This material's building breaks where it is hit from now on. slot: where its rooms are written down (0 = each of many says so itself).
static func open_up(m: ShaderMaterial, p: Rooms.Plan, slot := 0.0) -> void:
	var all: Array[ShaderMaterial] = [m]
	if m.next_pass:
		all.append(m.next_pass as ShaderMaterial)
	for q in all:
		if not q.shader in _open.values():
			q.shader = opened(q.shader)
		q.set_shader_parameter("grid_lo", p.lo)
		q.set_shader_parameter("grid_cell", p.cell)
		q.set_shader_parameter("grid_n", Vector3(p.n))
		q.set_shader_parameter("slot", slot)
	m.set_shader_parameter("hall", 1.0 if p.hall else 0.0)


## A part ready to put in the scene. Its material is its own, so it can blink and burn alone.
static func make(part: String, size := 1.0, camo := 1.0, edge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(part)
	var m := ShaderMaterial.new()
	m.shader = preload("res://toon.gdshader")
	m.set_shader_parameter("camo", camo)
	if edge:
		var o := ShaderMaterial.new()
		o.shader = preload("res://outline.gdshader")
		o.set_shader_parameter("reach", maxf(mi.mesh.get_aabb().get_longest_axis_size() / 17.0, 0.6))
		m.next_pass = o
	mi.material_override = m
	mi.scale = Vector3.ONE * size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not (part.begins_with("yard_") or part.begins_with("crater") or part == "scorch"):
		mi.layers = 1 | SunCam.LAYER                  # it throws a shadow
	return mi
