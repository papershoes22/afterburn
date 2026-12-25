class_name World
extends Node3D
## The sea of islands: the maps, the one full-screen square that draws them, the time of day, and how high the
## ground is anywhere (for flying into it).

const W := 16384.0
const N := 2048

## Times of day. sun = compass angle and height in degrees; the colours are what the light does to white.
const DAYS := {
	"dawn": {
		"sun": [95.0, 13.0], "sun_col": Color(1.0, 0.72, 0.50), "amb": Color(0.46, 0.44, 0.60),
		"top": Color(0.24, 0.35, 0.68), "mid": Color(0.72, 0.60, 0.74), "hor": Color(1.0, 0.76, 0.58),
		"fog": 5200.0, "night": 0.0, "swell": 0.8, "tall": 1.0, "cloud_y": 400.0,
	},
	"noon": {
		"sun": [150.0, 56.0], "sun_col": Color(0.80, 0.76, 0.66), "amb": Color(0.46, 0.50, 0.57),
		"top": Color(0.13, 0.38, 0.80), "mid": Color(0.40, 0.69, 0.95), "hor": Color(0.74, 0.89, 0.96),
		"fog": 6800.0, "night": 0.0, "swell": 1.0, "tall": 1.0, "cloud_y": 430.0,
	},
	"afternoon": {
		"sun": [235.0, 33.0], "sun_col": Color(0.92, 0.78, 0.55), "amb": Color(0.42, 0.46, 0.56),
		"top": Color(0.15, 0.37, 0.74), "mid": Color(0.47, 0.70, 0.90), "hor": Color(0.93, 0.89, 0.78),
		"fog": 6200.0, "night": 0.0, "swell": 1.2, "tall": 1.15, "cloud_y": 440.0,
	},
	"sunset": {
		"sun": [265.0, 9.0], "sun_col": Color(1.0, 0.52, 0.28), "amb": Color(0.44, 0.36, 0.52),
		"top": Color(0.17, 0.17, 0.44), "mid": Color(0.72, 0.36, 0.50), "hor": Color(1.0, 0.60, 0.34),
		"fog": 5600.0, "night": 0.0, "swell": 0.9, "tall": 1.1, "cloud_y": 420.0,
	},
	"storm": {
		"sun": [200.0, 48.0], "sun_col": Color(0.30, 0.34, 0.40), "amb": Color(0.42, 0.47, 0.54),
		"top": Color(0.17, 0.21, 0.28), "mid": Color(0.29, 0.35, 0.42), "hor": Color(0.44, 0.51, 0.57),
		"fog": 3300.0, "night": 0.0, "swell": 2.6, "tall": 1.7, "cloud_y": 520.0,
	},
	"night": {
		"sun": [130.0, 38.0], "sun_col": Color(0.30, 0.38, 0.52), "amb": Color(0.22, 0.27, 0.42),
		"top": Color(0.02, 0.03, 0.10), "mid": Color(0.05, 0.08, 0.20), "hor": Color(0.13, 0.18, 0.33),
		"fog": 5200.0, "night": 1.0, "swell": 0.8, "tall": 1.0, "cloud_y": 430.0,
	},
	"ash": {                                          # the morning after: smoke over everything
		"sun": [235.0, 33.0], "sun_col": Color(0.72, 0.53, 0.36), "amb": Color(0.43, 0.41, 0.43),
		"top": Color(0.30, 0.30, 0.34), "mid": Color(0.52, 0.46, 0.43), "hor": Color(0.80, 0.60, 0.42),
		"fog": 4200.0, "night": 0.0, "swell": 0.9, "tall": 1.3, "cloud_y": 620.0, "shade": "afternoon",
	},
	"burning": {                                      # night over a city on fire
		"sun": [130.0, 38.0], "sun_col": Color(0.32, 0.38, 0.52), "amb": Color(0.25, 0.26, 0.38),
		"top": Color(0.03, 0.03, 0.08), "mid": Color(0.13, 0.08, 0.13), "hor": Color(0.42, 0.20, 0.12),
		"fog": 4800.0, "night": 1.0, "swell": 0.7, "tall": 1.0, "cloud_y": 430.0, "shade": "night",
	},
}

static var ground := PackedFloat32Array()      # heights in metres, N x N (kept between scenes)
static var woods := PackedByteArray()          # three bytes a spot; the second is how thick the forest is, the third how rocky it is
static var world_tex: ImageTexture
static var cloud_tex: ImageTexture
static var noise_tex: ImageTexture
static var cone_tex: ImageTexture
static var shades := {}                       # a day's mountain shadows, read when that day first comes up
static var home := Vector2.ZERO
static var noise_img: Image
static var cloud_img: Image
static var shade_img := {}
static var sites := {}
static var fallen := {}                       # houses that are gone (ground.gd), by the square they stood in

var mat: ShaderMaterial
var day := "noon"
var clock := 0.0
var cloud_y := 430.0
var cloud_tall := 1.0
var cloud_off := Vector2.ZERO
var flash := 0.0
var lightning := false
var strike_in := 4.0


func _ready() -> void:
	if world_tex == null:
		_load()
	mat = ShaderMaterial.new()
	mat.shader = preload("res://terrain.gdshader")
	mat.set_shader_parameter("world_map", world_tex)
	mat.set_shader_parameter("cloud_map", cloud_tex)
	mat.set_shader_parameter("noise_map", noise_tex)
	mat.set_shader_parameter("cone_map", cone_tex)
	mat.set_shader_parameter("home", home)
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = mat
	m.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	set_day("noon")


static func _load() -> void:
	var raw := FileAccess.get_file_as_bytes("res://data/world.bin.gz").decompress(N * N * 8, FileAccess.COMPRESSION_GZIP)
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RGBAH, raw)
	var one := img.duplicate() as Image
	one.convert(Image.FORMAT_RF)
	ground = one.get_data().to_float32_array()
	one = img.duplicate() as Image
	one.convert(Image.FORMAT_RGB8)
	woods = one.get_data()
	img.generate_mipmaps()
	world_tex = ImageTexture.create_from_image(img)
	cloud_img = Image.new()
	cloud_img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/clouds.pix"))
	cloud_img.convert(Image.FORMAT_RG8)
	var mip := cloud_img.duplicate() as Image
	mip.generate_mipmaps()
	cloud_tex = ImageTexture.create_from_image(mip)
	var ni := Image.new()
	ni.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/noise.pix"))
	ni.generate_mipmaps()
	noise_tex = ImageTexture.create_from_image(ni)
	noise_img = ni
	var ci := Image.new()
	ci.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/cones.pix"))
	cone_tex = ImageTexture.create_from_image(ci)
	sites = JSON.parse_string(FileAccess.get_file_as_string("res://data/sites.json"))
	home = Vector2(sites.field[0], sites.field[1])


func set_day(which: String) -> void:
	day = which
	var d: Dictionary = DAYS[which]
	_glob("sun_dir", sun())
	_glob("sun_col", _v(d.sun_col))
	_glob("amb_col", _v(d.amb))
	_glob("sky_top", _v(d.top))
	_glob("sky_mid", _v(d.mid))
	_glob("sky_hor", _v(d.hor))
	_glob("fog_len", d.fog)
	_glob("night", d.night)
	cloud_y = d.cloud_y
	cloud_tall = d.tall
	lightning = which == "storm"
	mat.set_shader_parameter("cloud_y", cloud_y)
	mat.set_shader_parameter("cloud_tall", cloud_tall)
	mat.set_shader_parameter("swell", d.swell)
	if not shades.has(which):
		var im := Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/shade_%s.pix" % d.get("shade", which)))
		shades[which] = ImageTexture.create_from_image(im)
		shade_img[which] = im
	mat.set_shader_parameter("shade_map", shades[which])


## Clouds at another height than this time of day usually has them.
func raise_clouds(y: float) -> void:
	cloud_y = y
	mat.set_shader_parameter("cloud_y", cloud_y)


func sun() -> Vector3:
	var d: Dictionary = DAYS[day]
	var a := deg_to_rad(float(d.sun[0]))
	var e := deg_to_rad(float(d.sun[1]))
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))


func fog_len() -> float:
	return DAYS[day].fog


func tick(dt: float) -> bool:
	## Returns true the moment lightning strikes.
	clock = fmod(clock + dt, 3600.0)
	cloud_off += Vector2(2.1, 6.0) * dt
	cloud_off = Vector2(fposmod(cloud_off.x, W), fposmod(cloud_off.y, W))
	_glob("now_s", clock)
	mat.set_shader_parameter("cloud_off", -cloud_off)
	var struck := false
	flash = maxf(flash - dt * 3.2, 0.0)
	if lightning:
		strike_in -= dt
		if strike_in < 0.0:
			strike_in = randf_range(3.5, 11.0)
			flash = randf_range(0.55, 1.0)
			struck = true
	_glob("flash", flash * flash)
	return struck


func view(fov_deg: float, tall_px: float) -> void:
	mat.set_shader_parameter("px_ang", 2.0 * tan(deg_to_rad(fov_deg) * 0.5) / tall_px)


## The map repeats every 16,384 m. Far from home each copy is a little different (the shader has the same sums).
static func far_k(x: float, z: float) -> float:
	return smoothstep(11000.0, 24000.0, home.distance_to(Vector2(x, z)))


static func sunk(x: float, z: float) -> float:
	var k := far_k(x, z)
	if k <= 0.0:
		return 0.0
	return k * clampf(110.0 + 190.0 * sin(x / 9100.0 + 1.3) * sin(z / 7700.0 + 0.4) + 130.0 * sin(x / 23000.0 - z / 17000.0 + 2.0), 0.0, 420.0)


static func thin(x: float, z: float) -> float:
	var k := far_k(x, z)
	if k <= 0.0:
		return 1.0
	return lerpf(1.0, clampf(0.75 + 1.1 * sin(x / 14000.0 + 2.0) * sin(z / 19000.0 + 1.0) + 0.6 * sin((x + z) / 31000.0), 0.0, 1.15), k)


## Height of the land here (below 0 = sea floor).
static func land(x: float, z: float) -> float:
	return _map(x, z) - sunk(x, z)


static func _map(x: float, z: float) -> float:
	var fx := fposmod(x, W) / 8.0 - 0.5
	var fz := fposmod(z, W) / 8.0 - 0.5
	var ix := floori(fx)
	var iz := floori(fz)
	fx -= ix
	fz -= iz
	var x0 := posmod(ix, N)
	var x1 := posmod(ix + 1, N)
	var z0 := posmod(iz, N) * N
	var z1 := posmod(iz + 1, N) * N
	return lerpf(lerpf(ground[z0 + x0], ground[z0 + x1], fx), lerpf(ground[z1 + x0], ground[z1 + x1], fx), fz)


static func floor_y(x: float, z: float) -> float:
	return maxf(land(x, z), 0.0)


## The height of whatever is solid here: ground, sea or treetops.
static func solid_y(x: float, z: float) -> float:
	var y := floor_y(x, z)
	if y > 6.0 and woods[(posmod(floori(z / 8.0), N) * N + posmod(floori(x / 8.0), N)) * 3 + 1] > 112:
		y += 6.0
	return y


func in_cloud(p: Vector3) -> bool:
	if p.y < cloud_y - 20.0 * cloud_tall or p.y > cloud_y + 76.0 * cloud_tall:
		return false
	var c := cloud_img.get_pixel(posmod(int((p.x - cloud_off.x) / 4.0), 4096), posmod(int((p.z - cloud_off.y) / 4.0), 4096)).r
	var top := c * 127.5 * cloud_tall * thin(p.x, p.z)
	return top > 1.5 and p.y < cloud_y + top and p.y > cloud_y - 0.32 * top


## How much sun reaches this place: clouds and mountains in the way.
func sun_at(p: Vector3) -> float:
	var s := sun()
	var k := 1.0
	if p.y < cloud_y:
		var q := p + s * (cloud_y - p.y) / maxf(s.y, 0.22)
		var c := cloud_img.get_pixel(posmod(int((q.x - cloud_off.x) / 4.0), 4096), posmod(int((q.z - cloud_off.y) / 4.0), 4096)).r * 127.5 * cloud_tall * thin(q.x, q.z)
		k = 1.0 - 0.7 * smoothstep(1.5, 11.0, c)
	if p.y < 520.0:
		var top: float = (shade_img[day] as Image).get_pixel(posmod(int(p.x / 16.0), 1024), posmod(int(p.z / 16.0), 1024)).r * 510.0
		k *= smoothstep(-7.0, 9.0, p.y + sunk(p.x, p.z) - top + 2.0)
	return k


static func _hash(cx: int, cy: int) -> float:
	var n := ((cx & 4095) * 1597334677 & 0xFFFFFFFF) ^ ((cy & 4095) * 3812015801 & 0xFFFFFFFF)
	n = ((n ^ (n >> 15)) * 2246822519) & 0xFFFFFFFF
	return float((n ^ (n >> 13)) & 65535) / 65535.0


## The roof of a house here, or the ground: the same sums the shader builds the villages with.
static func roof_y(x: float, z: float) -> float:
	var y := solid_y(x, z)
	if y < 7.0 or y > 62.0:
		return y
	if not village(x, z):
		return y
	var cx := floori(x / 30.0)
	var cz := floori(z / 30.0)
	var r := _hash(cx + 1200, cz + 1200)
	if r < 0.52 or fallen.has(Vector2i(posmod(cx, 1024), posmod(cz, 1024))):
		return y
	var q := Vector2(x, z) - Vector2(cx + 0.5 + 0.2 * (fposmod(r * 31.0, 1.0) - 0.5), cz + 0.5 + 0.2 * (fposmod(r * 77.0, 1.0) - 0.5)) * 30.0
	if fposmod(r * 13.0, 1.0) > 0.5:
		q = Vector2(q.y, q.x)
	var half := Vector2(5.0 + 2.0 * fposmod(r * 19.0, 1.0), 7.0 + 4.0 * fposmod(r * 53.0, 1.0))
	if absf(q.x) > half.x or absf(q.y) > half.y:
		return y
	return y + 4.4 + 3.4 * (1.0 - absf(q.x) / half.x)


## Is this where the shader builds villages? (Its function of the same name.)
static func village(x: float, z: float) -> bool:
	var i := (posmod(floori(z / 8.0), N) * N + posmod(floori(x / 8.0), N)) * 3 + 1
	if woods[i] > 64 or woods[i + 1] > 76:            # forest, or rock (the bases count as a little rocky: world_gen.py)
		return false
	var y := floor_y(x, z)
	return y > 7.0 and y < 62.0 and noise_img.get_pixel(posmod(int(floorf(x / 8.0)), 256), posmod(int(floorf(z / 8.0)), 256)).g > 0.60


## The house in this square of 30 m: where its middle is and how big it is (half), or nothing.
static func house(cx: int, cz: int) -> Array:
	var r := _hash(cx + 1200, cz + 1200)
	if r < 0.52 or fallen.has(Vector2i(posmod(cx, 1024), posmod(cz, 1024))):
		return []
	var c := Vector2(cx + 0.5 + 0.2 * (fposmod(r * 31.0, 1.0) - 0.5), cz + 0.5 + 0.2 * (fposmod(r * 77.0, 1.0) - 0.5)) * 30.0
	if not village(c.x, c.y):
		return []
	return [Vector3(c.x, floor_y(c.x, c.y), c.y), 8.5]


## The nearest copy of a place to where we are (the world repeats every 16,384 m).
static func near(place: Vector3, me: Vector3) -> Vector3:
	return Vector3(me.x + fposmod(place.x - me.x + W * 0.5, W) - W * 0.5, place.y, me.z + fposmod(place.z - me.z + W * 0.5, W) - W * 0.5)


static func _glob(what: String, v: Variant) -> void:
	RenderingServer.global_shader_parameter_set(what, v)


static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
