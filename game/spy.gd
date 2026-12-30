class_name Spy
extends RefCounted
## The binoculars: hold the view button, and the plane is out of the picture and what is far away is near. The right stick (or the mouse) looks
## round, the d-pad (or the wheel) goes closer and back, the left stick flies on as ever. They stay up until the view button is pressed again.
## They hold still by themselves, whatever the plane does: their direction is one in the world, not one from the seat.

const STEPS: Array[float] = [3.0, 6.0, 12.0]
const WIDE := 60.0                # what the bare eye sees, in degrees

var g: Game
var on := false
var step := 1
var power := 3.0                  # how much nearer everything is, on its way to STEPS[step]
var yaw := 0.0
var pitch := 0.0
var since := 0.0
var clear := 1.0                  # good glass: it cuts through the haze


func _init(game: Game) -> void:
	g = game


func can() -> bool:
	return g.state == "fly" and g.seats.at == "pilot" and not g.strike.watching and g.view != "sight" and not g.trident.has() and (not g.kit.deep() or g.kit.tube != null and g.kit.tube.out())


## Under water it is the periscope (periscope.gd), with steps of its own.
func steps() -> Array[float]:
	return STEPS if g.kit.tube == null else Periscope.STEPS


func toggle() -> void:
	if on:
		shut()
	elif g.kit.tube != null:
		g.kit.tube.ask()
	elif can():
		open(1, g.aim.dir() if g.aim.on() else (g.player.ahead() if g.view == "top" else -g.cam.global_basis.z))
		power = 2.0
	else:
		Snd.play("empty", -9.0)


func open(at_step: int, d: Vector3) -> void:
	on = true
	since = 0.0
	step = at_step
	power = 1.0
	yaw = atan2(-d.x, -d.z)
	pitch = asin(clampf(d.y, -0.99, 0.99))
	Snd.play("whoosh", -14.0, 1.5)


func shut() -> void:
	if not on:
		return
	on = false
	g.view_t = 1.0
	Snd.play("whoosh", -16.0, 1.1)


func tick(dt: float) -> void:
	clear = lerpf(clear, 3.4, 1.0 - exp(-7.0 * dt)) if on else (lerpf(1.0, 2.6, g.aim.zoom) if g.seats.through_glass() else (g.ship.clear() if g.ship.on else g.beach.post.clear()))      # (a gun's sight is good glass, too: on the coast, at sea, and under the COBRA's nose)
	g.world.see_through(clear)
	if not on:
		return
	since += dt
	if not can():
		shut()
		return
	var way := -int(g.pad.flaps) + int(signf(float(g.pad.wheel)))      # up: closer (nobody sets flaps with binoculars before his eyes)
	g.pad.flaps = 0
	g.pad.wheel = 0.0
	if way != 0:
		var to := clampi(step + way, 0, steps().size() - 1)
		Snd.play("tick" if to != step else "empty", -8.0, 1.2)
		step = to
	power = lerpf(power, steps()[step], 1.0 - exp(-9.0 * dt))
	var s: Vector2 = g.pad.aim * dt * (2.6 / power) + g.pad.aim_mouse * (1.5 / power)
	yaw = wrapf(yaw - s.x / maxf(cos(pitch), 0.35), -PI, PI)
	pitch = clampf(pitch + s.y, -1.45, 1.2 if not g.kit.deep() else 1.3)


func eye() -> Vector3:
	if g.kit.tube != null:
		return g.kit.tube.eye()
	return g.player.position + g.player.att * (g.plane.eye as Vector3) * float(g.plane.size)


func rig() -> Array:
	return [eye(), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), rad_to_deg(2.0 * atan(tan(deg_to_rad(WIDE) * 0.5) / power))]
