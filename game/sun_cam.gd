class_name SunCam
extends Node
## The shadows of everything that stands, drives or flies: a camera that looks down along the sun's rays and only notes how far away things
## are (layer 20; toon.gdshader does the noting). The land, the streets and the machines then ask that picture whether something is in the
## way (war.gdshaderinc). It covers one place at a time: the city, a base, or the ground around the player.

const LAYER := 1 << 19

var g: Game
var sv: SubViewport
var cam: Camera3D
var mid := Vector3.INF
var half := 300.0
var turn := 0
var day := ""


func _init(game: Game) -> void:
	g = game


func _ready() -> void:
	sv = SubViewport.new()
	sv.size = Vector2i.ONE * int(Look.of(Look.SUN_SIDE))
	sv.use_hdr_2d = true
	sv.world_3d = g.get_world_3d()
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(sv)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.cull_mask = LAYER
	cam.near = 1.0
	cam.far = 4000.0
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.WHITE
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = e
	sv.add_child(cam)
	cam.current = true
	RenderingServer.global_shader_parameter_set("sun_map", sv.get_texture())


## Where it has to look now: at what is being fought over if that is near, else at the ground around us.
func _aim() -> void:
	var p := g.player.position
	var to := Vector3(snappedf(p.x + g.player.vel.x * 0.8, 40.0), 0, snappedf(p.z + g.player.vel.z * 0.8, 40.0))
	var wide := 330.0
	if g.strike and g.strike.watching:
		to = Vector3(snappedf(g.strike.look.x, 40.0), 0, snappedf(g.strike.look.z, 40.0))
	for q: Array in g.shaded:                         # [place, half its size]
		var c: Vector3 = q[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < 2400.0 + float(q[1]):
			to = Vector3(c.x, 0, c.z)
			wide = q[1]
			break
	to.y = World.floor_y(to.x, to.z)
	if to == mid and is_equal_approx(wide, half) and day == g.world.day:
		return
	mid = to
	half = wide
	day = g.world.day
	var s := g.world.sun()
	s.y = maxf(s.y, 0.27)                             # (nobody wants shadows a kilometre long)
	s = s.normalized()
	var b := Basis.looking_at(-s, Vector3.UP)
	cam.size = half * 2.0
	cam.global_transform = Transform3D(b, mid + s * 2000.0)
	var o := cam.global_position
	RenderingServer.global_shader_parameter_set("sun_u", _four(b.x / cam.size, 0.5 - o.dot(b.x) / cam.size))
	RenderingServer.global_shader_parameter_set("sun_v", _four(-b.y / cam.size, 0.5 + o.dot(b.y) / cam.size))
	RenderingServer.global_shader_parameter_set("sun_w", _four(-b.z, o.dot(b.z)))


func _four(v: Vector3, w: float) -> Vector4:
	return Vector4(v.x, v.y, v.z, w)


func tick() -> void:
	turn += 1
	if turn % 2 == 0 and not Look.heavy():                                 # half as often as the picture is plenty
		return
	_aim()
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE


## Is this place inside the picture? (Then the jet needs no other shadow.)
func covers(p: Vector3) -> bool:
	return mid != Vector3.INF and absf(p.x - mid.x) < half * 0.9 and absf(p.z - mid.z) < half * 0.9


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("sun_w", Vector4(0, 0, 0, -100000.0))
