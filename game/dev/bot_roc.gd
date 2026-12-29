extends RefCounted
## The test pilot in ROC (kit_roc.gd): flies her to where the others are, drops out in the small one as soon as somebody is near, fights in it like in any fighter (bot.gd), goes back
## into the claw when it is shot up, and lays her over the runway in the end. --stay: he never drops out.

var throttles := false
var b: RefCounted
var log_t := 0.0


func _init(bot: RefCounted) -> void:
	b = bot


func play(g: Game, dt: float) -> bool:
	var k := g.kit
	var p := g.pad
	log_t -= dt
	if b.o.has("log") and log_t <= 0.0:
		log_t = 5.0
		print("AB  t%4d %s she %3d km/h %4d m up, hull %3d, %d WRENs, ready in %d | he %4d m off, hull %3d | %s %d left, %d kills" % [int(b.clock), k.act if k.act != "" else "aboard", int(k.v * 3.6), int(k.at.y) if k.at != Vector3.INF else 0,
			int(k.stand_in.hp if is_instance_valid(k.stand_in) else g.hull), k.young, int(k.wait), int(g.player.position.distance_to(k.at)) if k.at != Vector3.INF else 0, int(g.hull), g.goal_of, g.hostiles(), g.kills])
		if g.landing and k.act == "":
			print("AB       moored %s wheels %s lever %.2f by_lever %s push %.1f brake %s service %.2f, %d m from her place, %d too high" % [k.moored, g.player.wheels, g.player.lever, g.player.by_lever, g.player.push, g.player.brake, g.service, int(Vector2(k.at.x - k._berth_at().x, k.at.z - k._berth_at().z).length()), int(k.at.y - k._berth_at().y)])
	if k.act in ["drop", "hook"]:
		return true
	if k.act == "out":
		if (g.hull < float(g.plane.hull) * 0.4 or g.landing or g.goal_of == "home") and g.player.position.distance_to(k.at) < k.REACH * 0.9 and k.out_t > 4.0:
			p.trick = 1
			return true
		return false
	if g.player.wheels and not g.landing and not b.home:
		_go(g, g.middle - g.player.position, 1.0)
		return true
	if g.landing or b.home or g.goal_of == "home":
		var to: Vector3 = k._berth_at() - g.player.position
		var far := Vector2(to.x, to.z).length()
		_go(g, to, 0.0 if far < k.v * k.v / 5.0 + 60.0 else 1.0)
		if far < 300.0 and k.v < 4.0 and far > 200.0:
			p.more = 0.4
		return true
	var near: Foe = null
	var least := 3600.0
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.position.distance_to(g.player.position) < least:
			least = f.position.distance_to(g.player.position)
			near = f
	if near and not b.o.has("stay") and k.young > 0 and k.wait <= 0.0:
		p.trick = 1
		return true
	_go(g, (near.position if near else g.middle) - g.player.position, 0.6 if near and least < 900.0 else 1.0)
	return true


## Turns her there, with so much of her engines.
func _go(g: Game, to: Vector3, power: float) -> void:
	var k := g.kit
	var off := wrapf(k.yaw - atan2(-to.x, -to.z), -PI, PI)
	g.pad.steer = Vector2(clampf(off * 1.8 - k.spin * 3.0, -1.0, 1.0), clampf(to.y * 0.01, -0.3, 0.3))
	if Snd.aims():
		g.aim.yaw = atan2(-to.x, -to.z)
		g.aim.pitch = clampf(to.y * 0.002, -0.4, 0.4)
		g.pad.steer = Vector2.ZERO
	b.want_push = power
	b.want_brake = power <= 0.0
	g.player.lever = move_toward(g.player.lever, power, 0.02)
