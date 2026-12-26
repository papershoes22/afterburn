class_name Table
extends SubViewport
## The commander's table: one island as a model, made of the game's own heights. Seen from straight above it is a map with the north up; the right stick
## tilts and turns it like something that stands before you. fort_map.gd says what lies on it and writes on top of it, `on_glass` = where a place is seen.

const RAYS := 180                 # directions in which the guns look round (table.gdshader has the same numbers)
const STEP := 40.0
const STEPS := 76
const BLOCKS := 17                # so many guns at once; the last place belongs to the one in his hand
const NO_GO := 104                # squares across the picture of where something can stand
const NEAR := 1560.0              # half of the model that has every rise in it, and of the whole
const FAR := 3840.0
const FOV := 24.0

## The colours of the heights, from the sea to the top: the islands, the desert, the north, the jungle.
const RAMPS := [
	[Color(0.27, 0.40, 0.20), Color(0.42, 0.54, 0.25), Color(0.63, 0.64, 0.33), Color(0.79, 0.67, 0.42), Color(0.86, 0.78, 0.60), Color(0.97, 0.95, 0.90)],
	[Color(0.52, 0.31, 0.18), Color(0.66, 0.43, 0.23), Color(0.78, 0.56, 0.31), Color(0.87, 0.69, 0.42), Color(0.93, 0.81, 0.58), Color(0.99, 0.95, 0.84)],
	[Color(0.33, 0.43, 0.54), Color(0.45, 0.56, 0.66), Color(0.59, 0.69, 0.77), Color(0.73, 0.81, 0.87), Color(0.86, 0.91, 0.95), Color(1.00, 1.00, 1.00)],
	[Color(0.10, 0.29, 0.17), Color(0.20, 0.42, 0.20), Color(0.38, 0.55, 0.24), Color(0.60, 0.66, 0.31), Color(0.80, 0.76, 0.47), Color(0.95, 0.92, 0.76)],
]

var cam: Camera3D
var ramp: Array[Color] = []
var mat: ShaderMaterial
var c := Vector3.ZERO             # the island's middle in the world
var tall := 1.0                   # how much higher than it is
var top := 100.0
var lines := 10.0
var tilt := 0.0                   # 0 = from above, 1 = nearly from the side ...
var turn := 0.0                   # ... turned by so much
var near := 1.0                   # how close
var focus := Vector2.ZERO         # what lies in the middle of the picture
var now := [0.0, 0.0, 1.0, Vector2.ZERO]      # where the camera is on its way to that
var fans := PackedByteArray()
var blocks: Array[MeshInstance3D] = []
var fan_tex: ImageTexture
var no_go_tex: ImageTexture

static var _model: ArrayMesh
static var _peaks := {}           # site -> its highest places


func _init() -> void:
	own_world_3d = true
	size = Vector2i(666, 666)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	msaa_3d = Viewport.MSAA_2X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.045, 0.075)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam = Camera3D.new()
	cam.environment = env
	cam.fov = FOV
	cam.near = 50.0
	cam.far = 40000.0
	add_child(cam)
	mat = ShaderMaterial.new()
	mat.shader = preload("res://table.gdshader")
	mat.set_shader_parameter("world_map", World.world_tex)
	mat.set_shader_parameter("cover_map", World.cover_tex)
	fans.resize(STEPS * (RAYS + 2) * BLOCKS)
	fan_tex = ImageTexture.create_from_image(Image.create_from_data(STEPS, (RAYS + 2) * BLOCKS, false, Image.FORMAT_R8, fans))
	mat.set_shader_parameter("fans", fan_tex)
	no_go_tex = ImageTexture.create_from_image(Image.create_empty(NO_GO, NO_GO, false, Image.FORMAT_R8))
	mat.set_shader_parameter("no_go", no_go_tex)
	mat.set_shader_parameter("no_go_wide", NEAR)
	if _model == null:
		_model = _build()
	var m := MeshInstance3D.new()
	m.mesh = _model
	m.material_override = mat
	m.custom_aabb = AABB(Vector3(-FAR, -500, -FAR), Vector3(FAR * 2, 3500, FAR * 2))
	add_child(m)


## A square with a corner for every 8 m where the island is and for every 40 m round it; and its four sides, down to its foot. The shader lifts it.
static func _build() -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	var lay := func(from: Vector2, to: Vector2, step: float) -> void:
		var nx := int((to.x - from.x) / step)
		var nz := int((to.y - from.y) / step)
		var first := v.size()
		for z in nz + 1:
			for x in nx + 1:
				v.append(Vector3(from.x + x * step, 0, from.y + z * step))
				u.append(Vector2.ZERO)
		for z in nz:
			for x in nx:
				var i := first + z * (nx + 1) + x
				t.append_array([i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1])
	lay.call(Vector2(-NEAR, -NEAR), Vector2(NEAR, NEAR), 8.0)
	lay.call(Vector2(-FAR, -FAR), Vector2(FAR, -NEAR), 40.0)
	lay.call(Vector2(-FAR, NEAR), Vector2(FAR, FAR), 40.0)
	lay.call(Vector2(-FAR, -NEAR), Vector2(-NEAR, NEAR), 40.0)
	lay.call(Vector2(NEAR, -NEAR), Vector2(FAR, NEAR), 40.0)
	for s in 4:                                       # the sides
		var n := int(FAR * 2.0 / 40.0)
		var first := v.size()
		for i in n + 1:
			var k := -FAR + i * 40.0
			var p: Vector3 = [Vector3(k, 0, -FAR), Vector3(k, 0, FAR), Vector3(-FAR, 0, k), Vector3(FAR, 0, k)][s]
			v.append_array([p, p])
			u.append_array([Vector2(1, 0), Vector2(1, 1)])
		for i in n:
			var a := first + i * 2
			t.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = v
	all[Mesh.ARRAY_TEX_UV2] = u
	all[Mesh.ARRAY_INDEX] = t
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return out


## Another island on the table.
func lay(site: String, strip: bool) -> void:
	c = Cover.middle(site)
	top = 20.0
	for p: Array in peaks(site):
		top = maxf(top, p[1])
	lines = 40.0 if top > 330.0 else (20.0 if top > 150.0 else (10.0 if top > 75.0 else 5.0))
	tall = clampf(400.0 / top, 1.25, 4.0)
	var k := World.climate(c.x, c.z)
	ramp.clear()
	for i in 6:
		ramp.append(RAMPS[0][i] * (1.0 - k.x - k.y - k.z) + RAMPS[1][i] * k.x + RAMPS[2][i] * k.y + RAMPS[3][i] * k.z)
	mat.set_shader_parameter("ramp", ramp.map(func(q: Color) -> Vector3: return Vector3(q.r, q.g, q.b)))
	for q: Array in [["mid", Vector2(c.x, c.z)], ["tall", tall], ["top", top], ["lines", lines], ["land_kind", k], ["strip", float(strip)]]:
		mat.set_shader_parameter(q[0], q[1])


## The tops of this island: [[place, metres], ...], the highest first; none in the shade of a higher one.
static func peaks(site: String) -> Array:
	if _peaks.has(site):
		return _peaks[site]
	var c := Cover.middle(site)
	var all := []
	var n := 76
	var grid := PackedFloat32Array()
	grid.resize(n * n)
	for i in n * n:
		grid[i] = World.land(c.x + (i % n - n * 0.5) * STEP, c.z + (floorf(float(i) / n) - n * 0.5) * STEP)
	for z in range(1, n - 1):
		for x in range(1, n - 1):
			var h := grid[z * n + x]
			if h > 14.0 and [1, -1, n, -n, n + 1, n - 1, -n + 1, -n - 1].all(func(o: int) -> bool: return grid[z * n + x + o] <= h):
				all.append([Vector2(x - n * 0.5, z - n * 0.5) * STEP, h])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var out := []
	for p: Array in all:
		if out.size() < 6 and p[1] > float(all[0][1]) * 0.28 and out.all(func(o: Array) -> bool: return (o[0] as Vector2).distance_to(p[0]) > 430.0):
			out.append(p)
	_peaks[site] = out
	return out


## Turning, tilting, going closer; and there it glides.
func move(dt: float, by: Vector2, closer: float) -> void:
	turn = wrapf(turn + by.x * dt * 1.6, -PI, PI)
	tilt = clampf(tilt - by.y * dt * 1.1, 0.0, 1.0)
	near = clampf(near * exp(closer * dt * 1.3), 0.55, 3.2)
	if absf(by.x) < 0.05 and absf(turn) < 0.09:       # north snaps in
		turn = move_toward(turn, 0.0, dt * 0.2)
	var k := 1.0 - exp(-11.0 * dt)
	now[0] = lerpf(now[0], tilt, k)
	now[1] = lerp_angle(now[1], turn, k)
	now[2] = lerpf(now[2], near, k)
	now[3] = (now[3] as Vector2).lerp(focus, k)
	_look()


func snap() -> void:
	now = [tilt, turn, near, focus]
	_look()


func _look() -> void:
	var lean: float = deg_to_rad(66.0) * float(now[0])
	var far := NEAR / tan(deg_to_rad(FOV * 0.5)) / float(now[2])
	var b := Basis(Vector3.UP, -float(now[1])) * Basis(Vector3.RIGHT, -PI * 0.5 + lean)
	var down: Vector2 = Vector2(0, 1).rotated(float(now[1])) * 210.0 * float(now[0]) / float(now[2])      # (tilted, more of the far side is in the picture than of the near one)
	var at := Vector3((now[3] as Vector2).x + down.x, minf(top * tall * 0.25, 120.0) * float(now[0]), (now[3] as Vector2).y + down.y)
	cam.transform = Transform3D(b, at + b.z * far)
	var from := lerpf(-22.5, -68.0, now[0])           # north-north-west as long as it is a map; the more it is tilted, the more from the left
	var to := Vector2.UP.rotated(deg_to_rad(from) + float(now[1]))
	mat.set_shader_parameter("light", Vector3(to.x * 0.94, lerpf(0.80, 0.70, now[0]), to.y * 0.94))


## Where a place on the island is seen, as a share of the picture. up: metres above the ground.
func on_glass(p: Vector2, up := 0.0) -> Vector2:
	return cam.unproject_position(Vector3(p.x, maxf(World.land(c.x + p.x, c.z + p.y), 0.0) * tall + up, p.y)) / Vector2(size)


## A push of the stick, up is up in the picture, as a direction on the island (east, south).
func across(push: Vector2) -> Vector2:
	return Vector2(push.x, -push.y).rotated(float(now[1]))


## What one gun sees (Cover.fan), as its rows of the picture. (Runs beside the game.)
static func block(fan: Array) -> PackedByteArray:
	var out := PackedByteArray()
	var n: int = (fan[0] as PackedByteArray).size()
	for r in RAYS + 2:
		var line: PackedByteArray = fan[posmod(r - 1, RAYS)]
		for s in STEPS:
			out.append(255 * line[s * n / STEPS])
	return out


## What the guns see: all of them, [[east, south, reach, 1 water or 2 air], its block], the one in his hand last.
func guns(all: Array, hand: bool) -> void:
	var put := []
	fans = PackedByteArray()
	for i in mini(all.size(), BLOCKS):
		fans.append_array(all[i][1])
		put.append(all[i][0])
	for i in range(put.size(), BLOCKS):
		put.append(Vector4.ZERO)
	fans.resize(STEPS * (RAYS + 2) * BLOCKS)
	fan_tex.update(Image.create_from_data(STEPS, (RAYS + 2) * BLOCKS, false, Image.FORMAT_R8, fans))
	mat.set_shader_parameter("guns", put)
	mat.set_shader_parameter("many", mini(all.size(), BLOCKS))
	mat.set_shader_parameter("in_hand", hand)


## Buildings, as blocks: [[place, how big (east, up, south), colour], ...].
func put_down(all: Array) -> void:
	for n in blocks:
		n.queue_free()
	blocks.clear()
	for q: Array in all:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = q[1] * Vector3(1.0, maxf(tall * 0.6, 1.0), 1.0)
		m.mesh = box
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://block.gdshader")
		sm.set_shader_parameter("tint", q[2])
		m.material_override = sm
		m.position = Vector3(q[0].x, maxf(World.land(c.x + q[0].x, c.z + q[0].y), 0.0) * tall + box.size.y * 0.5, q[0].y)
		add_child(m)
		blocks.append(m)


func stops(where: PackedByteArray) -> void:
	mat.set_shader_parameter("stops", not where.is_empty())
	if not where.is_empty():
		no_go_tex.update(Image.create_from_data(NO_GO, NO_GO, false, Image.FORMAT_R8, where))
