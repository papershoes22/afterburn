class_name Bomb
extends Node3D
## A bomb on its way down.

const DRAG := 0.00006

var vel := Vector3.ZERO
var blast := 260.0
var mine := true
var life := 60.0


func _ready() -> void:
	add_child(Models.make("bomb", 1.7, 0.0))


## Moves it. Returns true when it arrives.
func step(dt: float) -> bool:
	life -= dt
	vel = fall(vel, dt)
	position += vel * dt
	var way := vel.normalized()
	basis = basis.slerp(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.97 else Vector3.FORWARD), 1.0 - exp(-2.5 * dt)).orthonormalized()
	return life <= 0.0 or position.y < World.solid_y(position.x, position.z)


static func fall(v: Vector3, dt: float) -> Vector3:
	return v + (Vector3.DOWN * Craft.G - v * v.length() * DRAG) * dt


## Where a bomb let go now would land: [place, seconds].
static func aim(at: Vector3, v: Vector3) -> Array:
	var t := 0.0
	var dt := 0.12
	for i in 260:
		var was := at
		v = fall(v, dt)
		at += v * dt
		t += dt
		var low := World.solid_y(at.x, at.z)
		if at.y < low:
			var k := clampf((was.y - low) / maxf(was.y - at.y, 0.01), 0.0, 1.0)
			at = was.lerp(at, k)
			at.y = World.floor_y(at.x, at.z)
			return [at, t]
		if at.y > 3000.0:
			dt = 0.3
	return [at, 99.0]
