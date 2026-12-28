class_name Turntable
extends RefCounted
## The camera of the page where a plane is picked (game.table_cam): it goes slowly round the plane, and the right stick, the mouse or I J K L turn it. The page says where in the picture the plane has
## room (`stands`), and picker.gd passes on what the hands do.

const STAYS := 5.0                # so long it stays where he has turned it, before it goes on by itself

var turned := Vector2.ZERO        # how far he has turned it: round the plane, and up
var stay_t := 0.0
var round_t := 0.0
var stands := Vector2(0.0, 0.41)  # where the plane stands: 0 = the middle, 1 = at the edge (right, up)
var apart := 1.0                  # ... and how far away it is


func turn(stick: Vector2, mouse: Vector2, dt: float) -> void:
	if stick.length() > 0.05 or mouse.length() > 0.0005:
		stay_t = STAYS
		turned.x = wrapf(turned.x + stick.x * dt * 2.6 + mouse.x * 2.2, -PI, PI)
		turned.y = clampf(turned.y + stick.y * dt * 1.6 + mouse.y * 1.4, -0.80, 1.05)
	stay_t -= dt
	if stay_t <= 0.0:
		round_t += dt


## Place, basis and angle, like every other rig (Game.rig).
func rig(g: Game) -> Array:
	var a := round_t * 0.30 + 0.9 + turned.x
	var up := clampf(0.30 + 0.05 * sin(round_t * 0.4) + turned.y, -0.55, 1.35)
	var far: float = maxf(g.plane.nose + g.plane.tail, (g.plane.tips as Vector3).x * 1.6) * 2.45 * apart
	var b := Basis.looking_at(-Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)), Vector3.UP)
	var half := tan(deg_to_rad(22.0)) * far           # (half the picture's height, there where the plane is)
	var seen := g.get_viewport().get_visible_rect().size
	return [g.player.position + b.z * far - b.x * stands.x * half * seen.x / maxf(seen.y, 1.0) - b.y * stands.y * half, b, 44.0]
