class_name Ray
extends MeshInstance3D
## A ray of light from one place to another (ray.gdshader). Whoever has one calls `show_from` every moment it is there, and hides it afterwards.

var mat := ShaderMaterial.new()
var ran := 0.0


func _init(tint := Color(0.25, 1.0, 0.85), wide := 1.2, least := 5.0) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mesh = q
	mat.shader = preload("res://ray.gdshader")
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("wide", wide)
	mat.set_shader_parameter("least", least)
	material_override = mat
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visible = false


func show_from(a: Vector3, b: Vector3, power: float, dt: float) -> void:
	ran = fmod(ran + dt, 1000.0)
	visible = power > 0.01 and a.distance_squared_to(b) > 1.0
	global_transform = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, b - a), a)
	mat.set_shader_parameter("power", power)
	mat.set_shader_parameter("run", ran)
	mat.set_shader_parameter("reach", a.distance_to(b))
