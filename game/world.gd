class_name World
extends Node3D
## The sea of islands: the maps, the one full-screen square that draws them, the time of day, and how high the
## ground is anywhere (for flying into it).

const W := 32768.0                # the world repeats after so many metres
const N := 4096                   # spots of 8 m along one side of it
const CLOUDS_W := 16384.0         # the clouds' map is so wide ...
const BIG := 2.5                  # ... drawn so many times as wide and as tall as it is (terrain.gdshader has the same two numbers)
const TALL := 1.9
const LEFT := 1656.0              # the islands' quarter of it: its west and north edge. Haven lies in its middle
const TOP := -3904.0
## The three lands beyond the islands, as climate() counts them.
const LANDS: Array[String] = ["desert", "north", "jungle"]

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
		"fog": 3300.0, "night": 0.0, "swell": 2.6, "tall": 1.7, "cloud_y": 520.0, "rain": 1.0,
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
	"dusk": {                                         # the desert, just before the sun is gone
		"sun": [265.0, 11.0], "sun_col": Color(1.0, 0.56, 0.26), "amb": Color(0.50, 0.38, 0.46),
		"top": Color(0.16, 0.20, 0.46), "mid": Color(0.80, 0.46, 0.44), "hor": Color(1.0, 0.66, 0.36),
		"fog": 6400.0, "night": 0.0, "swell": 0.6, "tall": 0.8, "cloud_y": 900.0, "shade": "sunset",
	},
	"heat": {                                         # the desert at noon: white sky, dust in the air
		"sun": [150.0, 56.0], "sun_col": Color(0.84, 0.77, 0.62), "amb": Color(0.46, 0.46, 0.49),
		"top": Color(0.18, 0.40, 0.72), "mid": Color(0.58, 0.72, 0.84), "hor": Color(0.96, 0.89, 0.74),
		"fog": 6200.0, "night": 0.0, "swell": 0.6, "tall": 0.8, "cloud_y": 900.0, "shade": "noon",
	},
	"polar": {                                        # the north: the sun never climbs, everything is blue and rose
		"sun": [95.0, 13.0], "sun_col": Color(0.98, 0.74, 0.58), "amb": Color(0.44, 0.52, 0.68),
		"top": Color(0.16, 0.30, 0.58), "mid": Color(0.56, 0.66, 0.84), "hor": Color(0.98, 0.82, 0.76),
		"fog": 6600.0, "night": 0.0, "swell": 0.7, "tall": 0.9, "cloud_y": 860.0, "shade": "dawn",
	},
	"whiteout": {                                     # the north in a snowstorm
		"sun": [200.0, 48.0], "sun_col": Color(0.36, 0.38, 0.42), "amb": Color(0.54, 0.58, 0.64),
		"top": Color(0.38, 0.43, 0.50), "mid": Color(0.54, 0.59, 0.66), "hor": Color(0.70, 0.74, 0.79),
		"fog": 2900.0, "night": 0.0, "swell": 1.8, "tall": 1.3, "cloud_y": 900.0, "shade": "storm", "snow": 1.0,
	},
	"steam": {                                        # the jungle after the rain
		"sun": [235.0, 33.0], "sun_col": Color(0.96, 0.84, 0.56), "amb": Color(0.40, 0.48, 0.48),
		"top": Color(0.16, 0.38, 0.62), "mid": Color(0.52, 0.72, 0.78), "hor": Color(0.86, 0.92, 0.84),
		"fog": 5000.0, "night": 0.0, "swell": 0.8, "tall": 1.5, "cloud_y": 900.0, "shade": "afternoon",
	},
	"mist": {                                         # fog off the sea
		"sun": [235.0, 33.0], "sun_col": Color(0.46, 0.46, 0.44), "amb": Color(0.56, 0.59, 0.62),
		"top": Color(0.44, 0.52, 0.60), "mid": Color(0.62, 0.67, 0.71), "hor": Color(0.77, 0.79, 0.79),
		"fog": 1150.0, "night": 0.0, "swell": 0.4, "tall": 0.7, "cloud_y": 900.0, "shade": "afternoon",
	},
	"sand": {                                         # the desert in the air
		"sun": [150.0, 56.0], "sun_col": Color(0.62, 0.48, 0.32), "amb": Color(0.52, 0.44, 0.36),
		"top": Color(0.50, 0.38, 0.26), "mid": Color(0.68, 0.52, 0.34), "hor": Color(0.80, 0.63, 0.42),
		"fog": 1500.0, "night": 0.0, "swell": 1.6, "tall": 0.6, "cloud_y": 1200.0, "shade": "noon",
	},
	"monsoon": {                                      # the jungle under a wall of rain
		"sun": [200.0, 48.0], "sun_col": Color(0.32, 0.38, 0.36), "amb": Color(0.38, 0.46, 0.44),
		"top": Color(0.17, 0.24, 0.25), "mid": Color(0.30, 0.39, 0.38), "hor": Color(0.46, 0.55, 0.52),
		"fog": 3000.0, "night": 0.0, "swell": 1.8, "tall": 1.6, "cloud_y": 1000.0, "shade": "storm", "rain": 1.0,
	},
	"rain": {                                         # the jungle at night, in the monsoon
		"sun": [130.0, 38.0], "sun_col": Color(0.26, 0.34, 0.42), "amb": Color(0.22, 0.30, 0.36),
		"top": Color(0.04, 0.06, 0.09), "mid": Color(0.08, 0.12, 0.15), "hor": Color(0.17, 0.24, 0.26),
		"fog": 3900.0, "night": 1.0, "swell": 1.4, "tall": 1.5, "cloud_y": 1100.0, "shade": "night", "rain": 1.0,
	},
}
## What the air over each land does to a day: how the horizon's colour shifts, and how far one sees.
const AIR := [[Color(1.05, 0.98, 0.86), 0.95], [Color(0.95, 0.99, 1.05), 1.12], [Color(0.95, 1.02, 0.95), 0.84]]

## The water of each land near the surface: islands, desert, north, jungle.
const WATERS: Array[Color] = [Color(0.075, 0.43, 0.56), Color(0.08, 0.56, 0.58), Color(0.11, 0.30, 0.41), Color(0.13, 0.41, 0.33)]

static var ground := PackedFloat32Array()      # heights in metres, N x N (kept between scenes)
static var woods := PackedByteArray()          # two bytes a spot: how thick the forest is, and how rocky it is
static var world_tex: ImageTexture             # heights
static var cover_tex: ImageTexture             # forest, rock, coast, ground of a kind of its own
static var cloud_tex: ImageTexture
static var noise_tex: ImageTexture
static var cone_tex: ImageTexture
static var tops_tex: ImageTexture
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
var air := Vector3.ZERO           # which land's air we are in
var mixed := {}                   # the light between two times of day (between), {} = that of the day itself ...
var lamp := Vector3.ZERO          # ... and where its sun stands
var clear := 1.0                  # so much further one sees than with the bare eye (the binoculars)
var lake_low := 0.0               # how far the water behind the dam has run out (metres)
var walks := false                # the eye is close to the ground (_tread)
var warm: MeshInstance3D          # a speck drawn with the other version of the land's shader, so that it is ready when it is needed
var warm_t := 0
var land_quad: MeshInstance3D
var sea_quad: MeshInstance3D      # ... and what is drawn instead while the eye is under water (deep.gdshader), once somebody has asked for it
var sea_mat: ShaderMaterial
var deep := false
var dark_down := 0.0              # how dark it is down there: 0 .. 1
var in_trench := false            # ... and whether the picture has the trench in it (deep.gdshader: TRENCH)
static var _deeps := {}           # that shader's two versions


func _ready() -> void:
	if world_tex == null:
		_load()
	mat = ShaderMaterial.new()
	mat.set_shader_parameter("world_map", world_tex)
	mat.set_shader_parameter("cover_map", cover_tex)
	mat.set_shader_parameter("cloud_map", cloud_tex)
	mat.set_shader_parameter("noise_map", noise_tex)
	mat.set_shader_parameter("cone_map", cone_tex)
	mat.set_shader_parameter("top_map", tops_tex)
	mat.set_shader_parameter("home", home)
	_lake()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = mat
	m.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	land_quad = m
	dress()
	set_day("noon")


static func _load() -> void:
	var raw := FileAccess.get_file_as_bytes("res://data/world.bin.zst").decompress(N * N * 2, FileAccess.COMPRESSION_ZSTD)
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RH, raw)
	var one := img.duplicate() as Image
	one.convert(Image.FORMAT_RF)
	ground = one.get_data().to_float32_array()
	img.generate_mipmaps()
	world_tex = ImageTexture.create_from_image(img)
	img = Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/cover.pix"))
	one = img.duplicate() as Image
	one.convert(Image.FORMAT_RG8)
	woods = one.get_data()
	img.generate_mipmaps()
	cover_tex = ImageTexture.create_from_image(img)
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
	var ti := Image.new()
	ti.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/tops.pix"))
	tops_tex = ImageTexture.create_from_image(ti)
	sites = JSON.parse_string(FileAccess.get_file_as_string("res://data/sites.json"))
	home = Vector2(sites.field[0], sites.field[1])
	var deep_at := near(Vector3(Trench.AT.x, 0, Trench.AT.y), Vector3(home.x, 0, home.y))      # (the copy of it that lies nearest to Haven)
	sites["trench"] = [deep_at.x, deep_at.z, 0.0]
	for q: Dictionary in sites.grounds:               # (an island of the war is asked for by its name, like every other place)
		if not sites.has(q.name):
			sites[q.name] = [q.x, q.z, q.height]


## A day's mountain shadows, ready to be used. It takes a moment: better before a flight than in it. (Some days share theirs.)
static func shade(which: String) -> void:
	if shades.has(which):
		return
	var file: String = DAYS[which].get("shade", which)
	if not shades.has(file):
		var im := Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/shade_%s.pix" % file))
		shades[file] = ImageTexture.create_from_image(im)
		shade_img[file] = im
	shades[which] = shades[file]
	shade_img[which] = shade_img[file]


func set_day(which: String) -> void:
	day = which
	mixed = {}
	var d: Dictionary = DAYS[which]
	_glob("sun_dir", sun())
	_glob("sun_col", _v(d.sun_col))
	_glob("amb_col", _v(d.amb))
	_glob("sky_top", _v(d.top))
	_glob("sky_mid", _v(d.mid))
	_breathe()
	_glob("night", d.night)
	cloud_y = d.cloud_y
	cloud_tall = d.tall
	lightning = d.has("rain")
	mat.set_shader_parameter("cloud_y", cloud_y)
	mat.set_shader_parameter("cloud_tall", cloud_tall)
	mat.set_shader_parameter("swell", d.swell)
	shade(which)
	mat.set_shader_parameter("shade_map", shades[which])


## The light half way (k) from one of these to the other, with the sun (or the moon) wherever it stands now: whoever goes once round the world
## sees it rise and set. a, b: like a day in DAYS; the clouds and the sea stay as they are.
func between(a: Dictionary, b: Dictionary, k: float, at: Vector3) -> void:
	lamp = at
	mixed = {"fog": lerpf(a.fog, b.fog, k), "night": lerpf(a.night, b.night, k)}
	for what: String in ["sun_col", "amb", "top", "mid", "hor"]:
		mixed[what] = (a[what] as Color).lerp(b[what], k)
	_glob("sun_dir", at)
	_glob("sun_col", _v(mixed.sun_col))
	_glob("amb_col", _v(mixed.amb))
	_glob("sky_top", _v(mixed.top))
	_glob("sky_mid", _v(mixed.mid))
	_glob("night", mixed.night)
	_breathe()


## Clouds at another height than this time of day usually has them.
func raise_clouds(y: float) -> void:
	cloud_y = y
	mat.set_shader_parameter("cloud_y", cloud_y)


func sun() -> Vector3:
	if not mixed.is_empty():
		return lamp
	var d: Dictionary = DAYS[day]
	var a := deg_to_rad(float(d.sun[0]))
	var e := deg_to_rad(float(d.sun[1]))
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))


func fog_len() -> float:
	return DAYS[day].fog * _air_mix(1)


## The air changes from land to land, slowly. at: the camera.
func breathe(at: Vector3, dt: float) -> void:
	if not at.is_finite():                            # one moment nowhere, and the haze would never be a number again
		return
	if deep:                                          # (the water has its own: under)
		return
	var now := climate(at.x, at.z)
	if air.distance_squared_to(now) < 0.0001:
		return
	air = air.lerp(now, 1.0 - exp(-0.5 * dt)) if dt > 0.0 else now
	_breathe()


## The binoculars look through some of the haze. (Only the picture: who can be seen or hit does not change.)
func see_through(k: float) -> void:
	if absf(k - clear) > 0.002:
		clear = k
		_breathe()


# ---------------------------------------------------------------- under water

## Somebody in this mission dives (kit_dipper.gd): everything is made ready, and a speck of it drawn for a moment, or the picture would stand still the first time.
func ready_to_dive() -> void:
	if sea_quad:
		return
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = _deep_shader(false)
	sea_mat.set_shader_parameter("world_map", world_tex)
	sea_mat.set_shader_parameter("noise_map", noise_tex)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.002
	q.center_offset = Vector3(-0.998, 0.998, 0)
	sea_quad = MeshInstance3D.new()
	sea_quad.mesh = q
	sea_quad.material_override = sea_mat
	sea_quad.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	sea_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea_quad)
	var other := sea_mat.duplicate() as ShaderMaterial      # (and the one with the trench in it)
	other.shader = _deep_shader(true)
	var speck := MeshInstance3D.new()
	speck.mesh = q.duplicate()
	(speck.mesh as QuadMesh).center_offset = Vector3(-0.994, 0.998, 0)
	speck.material_override = other
	speck.custom_aabb = sea_quad.custom_aabb
	speck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(speck)
	get_tree().create_timer(0.4).timeout.connect(speck.queue_free)
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		if is_instance_valid(sea_quad):
			(sea_quad.mesh as QuadMesh).size = Vector2(2, 2)
			(sea_quad.mesh as QuadMesh).center_offset = Vector3.ZERO
			sea_quad.visible = deep)


## Under water, with the trench or without it.
static func _deep_shader(trench: bool) -> Shader:
	if _deeps.is_empty():
		_deeps[false] = preload("res://deep.gdshader")
		var o := Shader.new()
		o.code = (_deeps[false] as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define TRENCH")
		_deeps[true] = o
	return _deeps[trench]


## The eye is so many metres under water (0 or less: it is not). Everything takes its light and its haze from the same few numbers (air.gdshaderinc), so everything is under water then.
func under(at: Vector3) -> void:
	var on := at.y < 0.0 and sea_quad != null
	if on != deep:
		deep = on
		Fx.wet = on
		sea_quad.visible = on
		land_quad.visible = not on
		if not on:
			_relight()
			return
	if not on:
		return
	var d: Dictionary = DAYS[day] if mixed.is_empty() else mixed
	var land_now := climate(at.x, at.z)
	var c := WATERS[0]
	for k in 3:
		c = c.lerp(WATERS[k + 1], land_now[k])
	var day_k := lerpf(1.0, 0.66, float(d.night))
	var sunny := clampf((float(d.sun_col.r) + float(d.sun_col.g) + float(d.sun_col.b)) / 3.0, 0.15, 1.2)
	var down := smoothstep(0.0, 62.0, -at.y)
	var left := exp(minf(at.y + 62.0, 0.0) / 270.0)   # what is left of the daylight below the sea's ordinary floor: nothing from a thousand metres on
	c = c.lerp(c * Color(0.16, 0.30, 0.46), down) * day_k * lerpf(0.6, 1.0, minf(sunny, 1.0)) * left + _dark(-at.y) * (1.0 - left)
	_glob("sky_hor", _v(c))
	_glob("sky_mid", _v(c * 1.15))
	_glob("sky_top", _v(c * 1.4))
	_glob("amb_col", _v(c * 0.9 + Color(0.10, 0.12, 0.14) * day_k * left + (_dark(-at.y) * 1.1 + Color(0.150, 0.180, 0.215)) * (1.0 - left)))
	_glob("sun_col", _v(d.sun_col * Color(0.62, 0.95, 1.0)) * exp(at.y * 0.022) * 0.95)
	_glob("fog_len", lerpf(lerpf(190.0, 118.0, down), 300.0, 1.0 - left))      # (down there the water is clear, and nobody sees it)
	_glob("night", 0.0)                               # (no windows, no lamps' glow down here)
	sea_mat.set_shader_parameter("above", _v((d.hor as Color).lerp(d.mid, 0.35)) * lerpf(1.0, 0.8, float(d.night)))
	sea_mat.set_shader_parameter("glare", _v(d.sun_col))
	dark_down = clampf(1.15 - day_k * (1.0 - 0.6 * float(d.night)) * exp(at.y * 0.020) * 1.5, 0.0, 1.0)
	sea_mat.set_shader_parameter("lit", day_k * minf(sunny, 1.0))
	sea_mat.set_shader_parameter("black", 1.0 - left)
	var trench := Trench.over(at)
	if trench != in_trench:
		in_trench = trench
		sea_mat.shader = _deep_shader(trench)
	if trench:
		sea_mat.set_shader_parameter("trench_at", Trench.here(at))
	sea_mat.set_shader_parameter("land_is", land_now)
	sea_mat.set_shader_parameter("swell", DAYS[day].swell)


## The water's colour where no daylight comes: never quite black, or nobody would see what shape the walls have. Blue, then violet, and rust at the bottom.
func _dark(d: float) -> Color:
	var c := Color(0.028, 0.105, 0.165).lerp(Color(0.090, 0.058, 0.175), smoothstep(3400.0, 5200.0, d))
	return c.lerp(Color(0.165, 0.066, 0.074), smoothstep(8200.0, 10300.0, d))


## His headlights, for everything before him (the darker it is the more one sees of them). weak: how fast they get weaker on their way.
func lamps(at: Vector3, way: Vector3, strong := 1.0, weak := 0.017) -> void:
	_glob("lamp_p", Vector4(at.x, at.y, at.z, dark_down * strong if deep else 0.0))
	_glob("lamp_w", Vector4(way.x, way.y, way.z, weak))


## The sonar's wave has come so far from here (0 = there is none).
func ping(at: Vector3, far: float) -> void:
	_glob("ping_w", Vector4(at.x, at.y, at.z, far))


## The light of this time of day again.
func _relight() -> void:
	_glob("lamp_p", Vector4.ZERO)
	_glob("ping_w", Vector4.ZERO)
	var d: Dictionary = DAYS[day] if mixed.is_empty() else mixed
	_glob("sun_col", _v(d.sun_col))
	_glob("amb_col", _v(d.amb))
	_glob("sky_top", _v(d.top))
	_glob("sky_mid", _v(d.mid))
	_glob("night", d.night)
	_breathe()


func _breathe() -> void:
	if deep:
		return
	var d: Dictionary = DAYS[day] if mixed.is_empty() else mixed
	var c: Color = d.hor * (_air_mix(0) as Color)
	_glob("sky_hor", _v(c))
	_glob("fog_len", float(d.fog) * float(_air_mix(1)) * clear)


func _air_mix(i: int) -> Variant:
	var out: Variant = Color.WHITE if i == 0 else 1.0
	for k in 3:
		out = out + (AIR[k][i] - (Color.WHITE if i == 0 else 1.0)) * air[k]
	return out


## The water behind the dam: its place on the map, and how far it has run out.
func _lake() -> void:
	var q: Array = sites.lines.lake
	var mid: Array = q[q.size() / 2]
	mat.set_shader_parameter("lake_at", Vector4(mid[0], mid[1], 3300.0, lake_low))


func drain(low: float) -> void:
	lake_low = low
	_lake()


func tick(dt: float) -> bool:
	## Returns true the moment lightning strikes.
	clock = fmod(clock + dt, 3600.0)
	cloud_off += Vector2(2.1, 6.0) * dt
	cloud_off = Vector2(fposmod(cloud_off.x, CLOUDS_W * BIG), fposmod(cloud_off.y, CLOUDS_W * BIG))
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


## eye: where the camera is, if the land is to be drawn for it (_tread).
func view(fov_deg: float, tall_px: float, eye := Vector3.INF) -> void:
	mat.set_shader_parameter("px_ang", 2.0 * tan(deg_to_rad(fov_deg) * 0.5) / tall_px)
	if eye.is_finite():
		_tread(eye)


## The land's shader comes in two versions: a fast one for the air, and a careful one for an eye close to the ground, or whole rows of trees and the mountains
## behind them get lost. It changes at 45 m, and back at 60.
func _tread(eye: Vector3) -> void:
	var low := eye.y - maxf(land(eye.x, eye.z), 0.0) < (60.0 if walks else 45.0)
	if low != walks:
		walks = low
		mat.shader = Look.land_shader(false, walks)
	if warm:
		warm_t += 1
		if warm_t > 4:
			warm.queue_free()
			warm = null


## (Again) after the player has chosen another level of graphics.
func dress() -> void:
	mat.shader = Look.land_shader(false, walks)
	if warm:
		warm.queue_free()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.002
	q.center_offset = Vector3(-0.998, -0.998, 0)
	var other := mat.duplicate() as ShaderMaterial
	other.shader = Look.land_shader(false, not walks)
	warm = MeshInstance3D.new()
	warm.mesh = q
	warm.material_override = other
	warm.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	warm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(warm)
	warm_t = 0


## The map repeats every 32,768 m. Far from home each copy is a little different (the shader has the same sums).
static func far_k(x: float, z: float) -> float:
	return smoothstep(36000.0, 56000.0, home.distance_to(Vector2(x, z)))


## Which land this is: x = the desert, y = the frozen north, z = the jungle, nothing at all = the islands (the shader has the same sums).
static func climate(x: float, z: float) -> Vector3:
	var a := fposmod(x - LEFT, W) - W * 0.5 + 260.0 * sin(z * TAU * 7.0 / W + 1.0) + 120.0 * sin(z * TAU * 23.0 / W)
	var b := fposmod(z - TOP, W) - W * 0.5 + 260.0 * sin(x * TAU * 6.0 / W + 2.0) + 120.0 * sin(x * TAU * 19.0 / W)
	var i := smoothstep(900.0, 2300.0, minf(a, W * 0.5 - a))
	var j := smoothstep(900.0, 2300.0, minf(b, W * 0.5 - b))
	return Vector3(i * (1.0 - j), (1.0 - i) * j, i * j)


static func sunk(x: float, z: float) -> float:
	var k := far_k(x, z)
	if k <= 0.0:
		return 0.0
	return k * clampf(110.0 + 190.0 * sin(x / 9100.0 + 1.3) * sin(z / 7700.0 + 0.4) + 130.0 * sin(x / 23000.0 - z / 17000.0 + 2.0), 0.0, 420.0)


static func thin(x: float, z: float) -> float:
	var c := climate(x, z)
	var most := 1.0 - 0.55 * c.x - 0.15 * c.y + 0.15 * c.z       # few clouds over the desert, tall ones over the jungle
	var k := far_k(x, z)
	if k <= 0.0:
		return most
	return most * lerpf(1.0, clampf(0.75 + 1.1 * sin(x / 14000.0 + 2.0) * sin(z / 19000.0 + 1.0) + 0.6 * sin((x + z) / 31000.0), 0.0, 1.15), k)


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


## Is this water? The sea, or the lake behind the dam (which lies flat on its own level; tools/lands.py: LAKE).
static func wet(x: float, z: float) -> bool:
	var y := land(x, z)
	if y <= 0.05:
		return true
	if absf(y - 92.0) > 0.3 or sites.is_empty():
		return false
	var q: Array = sites.lines.lake
	var mid: Array = q[q.size() / 2]
	return Vector2(fposmod(x - float(mid[0]) + W * 0.5, W) - W * 0.5, fposmod(z - float(mid[1]) + W * 0.5, W) - W * 0.5).length() < 3300.0


## How high the trees reach here above their ground, 0 = there are none. (The shader's `crown`: what one can't look through.)
static func treetops(x: float, z: float) -> float:
	if woods[(posmod(floori(z / 8.0), N) * N + posmod(floori(x / 8.0), N)) * 2] < 108:
		return 0.0
	var c := climate(x, z)
	return 13.7 if c.y > 0.5 else (18.8 if c.z > 0.5 else (9.3 if c.x > 0.5 else 7.5))


## The height of whatever is solid here: ground, sea or treetops.
static func solid_y(x: float, z: float) -> float:
	var y := floor_y(x, z)
	if y > 6.0 and woods[(posmod(floori(z / 8.0), N) * N + posmod(floori(x / 8.0), N)) * 2] > 112:
		y += 6.0 + 6.0 * climate(x, z).z              # (the jungle's trees are twice as tall)
	return y


func in_cloud(p: Vector3) -> bool:
	if p.y < cloud_y - 14.0 * cloud_tall or p.y > cloud_y + 84.0 * cloud_tall * TALL:
		return false
	var top := _cloud_top(p.x, p.z)
	return top > 3.0 and p.y < cloud_y + top and p.y > cloud_y - 0.07 * top


## How high the cloud over this place reaches above its foot (the shader: big_top).
func _cloud_top(x: float, z: float) -> float:
	return cloud_img.get_pixel(posmod(int((x - cloud_off.x) / 4.0 / BIG), 4096), posmod(int((z - cloud_off.y) / 4.0 / BIG), 4096)).r * 127.5 * cloud_tall * thin(x, z) * TALL


## How much sun reaches this place: clouds and mountains in the way.
func sun_at(p: Vector3) -> float:
	var s := sun()
	var k := 1.0
	if p.y < cloud_y:
		var q := p + s * (cloud_y - p.y) / maxf(s.y, 0.22)
		var c := _cloud_top(q.x, q.z) * 0.55
		k = 1.0 - 0.7 * smoothstep(1.5, 11.0, c)
	if p.y < 520.0:
		var top: float = (shade_img[day] as Image).get_pixel(posmod(floori(p.x / 16.0), N / 2), posmod(floori(p.z / 16.0), N / 2)).r * 510.0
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
	var form := roof_form(climate(x, z))
	return y + form.x + form.y * (1.0 - absf(q.x) / half.x)


## How the villages build: how high the walls are and how much the roof adds. Flat in the desert, steep in the north, thatch in the jungle.
static func roof_form(c: Vector3) -> Vector2:
	if c.x > 0.5:
		return Vector2(5.0, 0.0)
	if c.y > 0.5:
		return Vector2(4.0, 5.0)
	return Vector2(3.0, 4.6) if c.z > 0.5 else Vector2(4.4, 3.4)


## Is this where the shader builds villages? (Its function of the same name.)
static func village(x: float, z: float) -> bool:
	var i := (posmod(floori(z / 8.0), N) * N + posmod(floori(x / 8.0), N)) * 2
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


## The nearest copy of a place to where we are (the world repeats every 32,768 m).
static func near(place: Vector3, me: Vector3) -> Vector3:
	return Vector3(me.x + fposmod(place.x - me.x + W * 0.5, W) - W * 0.5, place.y, me.z + fposmod(place.z - me.z + W * 0.5, W) - W * 0.5)


static func _glob(what: String, v: Variant) -> void:
	RenderingServer.global_shader_parameter_set(what, v)


static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
