class_name Missile
extends Node3D
## A missile, ours or theirs. It turns towards its target until it is thrown off, runs out, or arrives.

var vel := Vector3.ZERO
var target: Craft
var mine := true
var speed := 180.0
var life := 6.5
var top := 430.0                  # the fastest it gets; from a very fast plane more (whoever fires it says so)
var turn := 1.9
var lost := false
var puff_t := 0.0
var by := ""
var credit := true                # what it hits counts for the player
var small := 1.0                  # a small one: so much of an ordinary one's strength, and of its size
var punch := 0.0                  # more than an ordinary one does to what stands on the ground (Planes: punch)


func _ready() -> void:
	var m := Models.make("missile", 2.0 * lerpf(0.4, 1.0, small))
	add_child(m)
	var f := MeshInstance3D.new()
	f.mesh = Fx.flame_mesh()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://flame.gdshader")
	f.material_override = fm
	f.scale = Vector3(0.8, 0.8, 0.7) * lerpf(0.4, 1.0, small)
	f.position.z = 3.4 * lerpf(0.4, 1.0, small)
	add_child(f)


## Moves it. Returns true when it is spent.
func step(dt: float, fx: Fx) -> bool:
	life -= dt
	speed = minf(speed + 330.0 * dt, top if mine else 330.0)
	var dir := vel.normalized()
	if is_instance_valid(target) and not lost:
		var to := target.global_position - position
		var lead := to + target.vel * minf(to.length() / speed, 1.5) * 0.85
		var goal := lead.normalized()
		var a := dir.angle_to(goal)
		if a > 0.001:
			dir = dir.slerp(goal, minf(1.0, turn * dt / a)).normalized()
		if a > 1.9 and to.length() < 300.0:
			lost = true
	vel = dir * speed
	position += vel * dt
	basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.BACK)
	puff_t -= dt
	if puff_t <= 0.0:
		puff_t = 0.018
		fx.puff(position - dir * 5.0, vel * 0.06 + Fx.anywhere() * 1.5, 1.3 * lerpf(0.4, 1.0, small), 3.4 * lerpf(0.4, 1.0, small), randf_range(0.8, 1.3), Color(0.93, 0.93, 0.96), 0, 0.6, 2.0)
	return life <= 0.0
