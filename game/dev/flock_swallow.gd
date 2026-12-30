extends RefCounted
## SWALLOW's part of the control test (keys_flock.gd): the flip, tapped and held, in all four ways of steering and in every view; what it costs; when it says no; shooting
## and a missile the other way; the circle and the camera afterwards; the nozzles; and that no angle makes it spin.

const WAYS: Array[String] = ["simple", "assisted", "full real", "circle"]

var k: RefCounted
var g: Game
var p: Craft


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.steer = 3
	if Main.args.has("--step"):                       # --step missile: only that piece
		await call("_" + Main.args[Main.args.find("--step") + 1])
		return
	await _hangar()
	for steer in 4:
		await _flips(steer)
	await _views()
	await _shoots()
	await _missile()
	await _says_no()
	await _changes()
	await _slow()
	await _wins()
	Snd.opt.steer = 1
	k.alone = false


func _take(high := 1500.0, v := 200.0) -> void:
	await k._take("swallow", high)
	g = k.m.game
	p = g.player
	k._put_up(p, v)
	await k.wait(0.3)


func _hangar() -> void:
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "swallow":
			break
		await k.tap("right")
	k.check("SWALLOW stands in the hangar, with its one line (%s)" % k.m.game.plane.card, k.m.game.plane.id == "swallow" and str(k.m.game.plane.card).length() <= 26)
	await k.wait(0.5)
	await k.shot("swallow_hangar")
	await k.tap("no")


func _round() -> float:
	return rad_to_deg((-p.att.z).angle_to(-p.vel))


func _flips(steer: int) -> void:
	Snd.opt.steer = steer
	var how := WAYS[steer]
	await _take()
	# ---- tapped: one figure, round and round
	var v := p.speed
	var way := p.vel.normalized()
	k.put("seat", true)
	await k.wait(0.08)
	k.put("seat", false)
	k.check("%s: it begins at once, not when he lets go" % how, g.kit.act == "round")
	var t := 0.0
	var looks := -1.0
	var past := -1.0
	var bend := 0.0
	var began := g.clock
	while g.kit.act != "" and t < 5.0:
		await k.m.get_tree().process_frame
		t = g.clock - began
		bend = maxf(bend, way.angle_to(p.ahead()))
		if looks < 0.0 and _round() < 12.0:
			looks = t
		if looks >= 0.0 and past < 0.0 and _round() > 60.0:
			past = t
	k.check("%s: tapped, it looks back after %.2f s, and is round after %.2f s" % [how, looks, t], looks > 0.3 and looks < 0.75 and t < 1.8)
	k.check("%s: all the while it flies on the way it went (%.0f deg off)" % [how, rad_to_deg(bend)], bend < 0.25)
	k.check("%s: %d km/h before, %d after (%.0f%%)" % [how, int(v * 3.6), int(p.speed * 3.6), p.speed / v * 100.0], p.speed > v * 0.36 and p.speed < v * 0.48)
	k.check("%s: it looks where it flies again, wings level, and nothing turns it" % how, (-p.att.z).angle_to(p.vel) < 0.25 and absf(atan2(p.att.x.y, p.att.y.y)) < 0.2 and absf(p.drop_side) < 0.01)
	if steer == 3:
		k.check("the circle lies on the nose (%.1f deg)" % rad_to_deg(g.aim.dir().angle_to(-p.att.z)), g.aim.dir().angle_to(-p.att.z) < 0.12)
	var y := p.position.y
	await k.wait(2.0)
	k.check("%s: hands off it flies on: %.0f m lower after 2 s, %d km/h, no stall, no spin" % [how, y - p.position.y, int(p.speed * 3.6)], y - p.position.y < 90.0 and not p.stalled and absf(p.drop_side) < 0.01 and g.state == "fly")
	# ---- held: as long as he holds, up to a limit
	k._put_up(p, 200.0)
	await k.wait(0.2)
	k.put("seat", true)
	began = g.clock
	await k.wait(1.35)
	k.check("%s: held, it goes on looking back (%.0f deg from it)" % [how, _round()], g.kit.act == "back" and _round() < 12.0)
	k.put("seat", false)
	await k.wait(0.1)
	k.check("%s: let go, it turns home" % how, g.kit.act == "home")
	await k.wait(0.9)
	k._put_up(p, 200.0)
	await k.wait(0.2)
	k.put("seat", true)
	began = g.clock
	while g.kit.act != "home" and g.clock - began < 5.0:
		await k.m.get_tree().process_frame
	t = g.clock - began
	await k.wait(1.0)
	k.check("%s: held for ever, it catches itself after %.1f s, and doesn't begin again" % [how, t], t > 1.9 and t < 2.5 and g.kit.act == "")
	k.put("seat", false)
	await k.wait(0.3)


## The picture: behind the plane all the way round with the horizon level, from the seat with the horizon in it, from above without turning.
func _views() -> void:
	for steer: int in [1, 3]:
		Snd.opt.steer = steer
		for v: String in ["chase", "cockpit", "top"]:
			await _take()
			if v != "chase":
				g.set_view(v)
				await k.wait(1.2)
				k._put_up(p, 200.0)
				await k.wait(0.3)
			k.put("seat", true)
			var tilt := 0.0
			var up := 0.0
			var step := 0.0
			var was := g.cam.global_basis
			var sees := 9.0
			for i in 20:
				if g.kit.act != "":
					break
				await k.m.get_tree().process_frame
			while g.kit.act != "":
				await k.m.get_tree().process_frame
				var b := g.cam.global_basis
				tilt = maxf(tilt, absf(rad_to_deg(atan2(b.x.y, b.y.y))))
				up = maxf(up, absf(rad_to_deg(asin(clampf(-b.z.y, -1.0, 1.0)))))
				step = maxf(step, rad_to_deg(was.get_rotation_quaternion().angle_to(b.orthonormalized().get_rotation_quaternion())))
				was = b.orthonormalized()
				if g.kit.act == "back" and g.kit.t > 0.4:
					sees = minf(sees, (-b.z).angle_to(-p.vel))
				if g.kit.act == "back" and g.kit.t > 1.0:
					k.put("seat", false)
			var jump := 0.0                           # (the biggest step from one picture to the next, while the usual camera takes over)
			var at := g.clock
			while g.clock < at + 0.35:
				var before := g.clock
				was = g.cam.global_basis.orthonormalized()
				await k.m.get_tree().process_frame
				jump = maxf(jump, rad_to_deg((-was.z).angle_to(-g.cam.global_basis.z)) / maxf((g.clock - before) * 90.0, 1.0))
			if v == "top":
				k.check("%s, from above: the picture stays as it is (%.1f deg)" % [WAYS[steer], step], step < 3.0)
			else:
				k.check("%s, %s: the camera looks back along the way it came (%.0f deg off), tilts by %.0f deg at most, never more than %.0f deg up or down" % [WAYS[steer], v, rad_to_deg(sees), tilt, up], sees < 0.25 and tilt < (6.0 if v == "chase" else 36.0) and up < 28.0)
				k.check("%s, %s: and hands over without a jump (%.1f deg from one picture to the next at most)" % [WAYS[steer], v, jump], jump < 3.0)
			k.put("seat", false)


func _chaser(what: String, far: float) -> Foe:
	k.alone = false
	for f in g.foes.duplicate():
		g.drop(f)
	var f := g.spawn(what, p.position - p.ahead() * far + p.att.x * 40.0 + Vector3.UP * 12.0, p.ahead())
	f.speed = p.speed
	f.vel = p.vel
	return f


## Whoever sits behind it has it in front of him all of a sudden.
func _shoots() -> void:
	for steer in 4:
		Snd.opt.steer = steer
		await _take()
		var f := _chaser("viper", 420.0)
		var hp := f.hp
		k.put("seat", true)
		k.put("fire", true)
		var tailed := 0.0
		for i in 400:
			await k.m.get_tree().process_frame
			if not is_instance_valid(f) or not f.alive() or i > 10 and g.kit.act == "":
				break
			tailed = maxf(tailed, f.tailed)
		k.put("fire", false)
		k.put("seat", false)
		var gone := not is_instance_valid(f) or not f.alive()
		k.check("%s: a viper 420 m behind it: %s" % [WAYS[steer], "shot down" if gone else "%d of its %d left" % [int(f.hp), int(hp)]], gone or f.hp < hp * 0.6)
		k.check("%s: and it never knew that somebody was aiming at it" % WAYS[steer], tailed < 0.05)
		await k.wait(0.4)


func _missile() -> void:
	Snd.opt.steer = 3
	await _take()
	var f := _chaser("hornet", 700.0)
	var had := g.rack
	k.put("seat", true)
	for i in 300:
		await k.m.get_tree().process_frame
		if g.kit.act == "back" and g.lock >= 1.0:
			break
	k.check("looking back, the lock finds it", g.lock >= 1.0 and g.mark == f)
	k.put("rocket", true)
	await k.wait(0.06)
	k.put("rocket", false)
	k.check("and a missile leaves that way", g.rack < had - 0.5 and not g.rockets.is_empty() and g.rockets.back().vel.dot(p.ahead()) < 0.0 and g.rockets.back().target == f)
	k.put("seat", false)
	for i in 90:
		await k.wait(0.1)
		if not is_instance_valid(f) or not f.alive() or f.hp < f.full:
			break
	k.check("it hits", not is_instance_valid(f) or not f.alive() or f.hp < f.full)
	k.alone = true


func _says_no() -> void:
	Snd.opt.steer = 1
	await _take()
	for q: Array in [[80.0, 1500.0, "SLOW"], [170.0, 11500.0, "THIN"]]:
		k._put_up(p, q[0])
		p.position.y = q[1]
		await k.wait(0.1)
		await k.tap("seat")
		k.check("%d km/h, %d m up: it says why not (%s)" % [int(q[0] * 3.6), int(q[1]), g.hands.line[0]], g.kit.act == "" and q[2] in str(g.hands.line[0]))
	p.position = g.field + Vector3(0, 0.8 + p.leg, 200)
	p.speed = 60.0
	p.face(Vector3.FORWARD)
	p.wheels = true
	p.ground = g.field.y + 0.8
	await k.wait(0.1)
	await k.tap("seat")
	k.check("nor on the ground (%s)" % g.feed.back()[0], g.kit.act == "" and "GROUND" in str(g.feed.back()[0]))
	p.wheels = false


## In the middle of it: a pause, a crash, a barrel roll before it, the stick still held from a turn.
func _changes() -> void:
	Snd.opt.steer = 1
	await _take()
	k.put("seat", true)
	await k.wait(1.0)
	k.m.pause(true)
	await k.wait(0.3)
	var at := p.att
	await k.wait(0.3)
	k.check("paused in the middle: everything stands still", p.att.is_equal_approx(at) and g.kit.act == "back")
	k.put("seat", false)
	await k.tap("no")
	await k.wait(1.2)
	k.check("and on: it comes round", g.kit.act == "" and g.state == "fly" and (-p.att.z).angle_to(p.vel) < 0.3)
	k._put_up(p, 200.0)
	await k.wait(0.2)
	k.put("seat", true)
	await k.wait(0.5)
	g._smash(p.position, false)
	k.put("seat", false)
	for i in 80:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(0.3)
	k.check("crashed in the middle: the next jet flies straight on", g.kit.act == "" and (-p.att.z).angle_to(p.vel) < 0.2)
	k._put_up(p, 200.0)
	await k.wait(0.2)
	k.put("roll", true)
	await k.wait(0.05)
	k.put("roll", false)
	await k.wait(0.1)
	k.put("seat", true)
	await k.wait(0.1)
	k.check("in a barrel roll it waits for its end", p.spin > 0.0 and g.kit.act == "")
	for i in 60:
		await k.wait(0.05)
		if g.kit.act != "":
			break
	k.put("seat", false)
	k.check("and then it flips", g.kit.act == "round" and p.spin <= 0.0)
	await k.wait(2.0)
	k._put_up(p, 200.0)
	await k.wait(0.2)
	k.lean("right", true)                             # still held from a turn
	await k.wait(0.2)
	k.put("seat", true)
	await k.wait(1.2)
	k.check("the stick held from before doesn't push its nose aside (%.0f deg)" % _round(), _round() < 10.0)
	k.lean("right", false)
	await k.wait(0.1)
	k.put("seat", false)
	await k.wait(1.2)
	Snd.opt.steer = 3
	k._put_up(p, 200.0)
	await k.wait(0.2)
	k.put("seat", true)
	await k.wait(0.75)
	await k.sight("right", 0.4)
	k.check("AIM: the circle moves the nose while it looks back (%.0f deg)" % _round(), _round() > 6.0 and g.kit.act == "back")
	k.put("seat", false)
	await k.wait(1.2)
	# ---- the nozzles
	Snd.opt.steer = 1
	k._put_up(p, 200.0)
	await k.wait(0.6)
	var still := p.vane.x
	k.lean("up" if not Snd.opt.invert else "down", true)
	await k.wait(0.6)
	k.check("he pulls, and the nozzles turn up (%.0f, then %.0f deg)" % [rad_to_deg(still), rad_to_deg(p.vane.x)], p.vane.x < still - 0.15)
	k.lean("up" if not Snd.opt.invert else "down", false)
	await k.wait(0.5)


## The last enemy falls while it looks backwards: the mission is won, and it still has to come round.
func _wins() -> void:
	Snd.opt.steer = 3
	await _take()
	k.put("seat", true)
	await k.wait(1.0)
	g.win()
	k.put("seat", false)
	var bend := 0.0
	var way := p.vel.normalized()
	for i in 100:
		await k.m.get_tree().process_frame
		bend = maxf(bend, way.angle_to(p.vel))
	await k.wait(1.0)
	k.check("won while it looks back: it comes round all the same and flies on (%.0f deg off its way at most, %d km/h)" % [rad_to_deg(bend), int(p.speed * 3.6)], g.state == "won" and g.kit.act == "" and bend < 0.5 and (-p.att.z).angle_to(p.vel) < 0.4)


## Full real, the stick all the way back until it hangs on its nozzles.
func _slow() -> void:
	Snd.opt.steer = 2
	await _take(3000.0, 130.0)
	p.position.y = 3000.0
	k.lean("up" if not Snd.opt.invert else "down", true)
	k.put("boost", true)
	var most := 0.0
	var spun := 0.0
	for i in 60:
		await k.wait(0.1)
		most = maxf(most, rad_to_deg(p.aoa))
		spun = maxf(spun, absf(p.drop_side))
	k.lean("up" if not Snd.opt.invert else "down", false)
	k.check("full real, the stick back for 6 s: %.0f degrees to the wind, and no spin" % most, most > 45.0 and spun == 0.0)
	await k.wait(5.0)
	k.put("boost", false)
	k.check("let go, it flies on (%d km/h)" % int(p.speed * 3.6), g.state == "fly" and p.speed > 45.0 and not p.stalled)
