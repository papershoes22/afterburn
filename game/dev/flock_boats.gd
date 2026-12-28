extends RefCounted
## What the checks of CORMORANT and PUFFIN share: a wide piece of sea, ships to shoot at, and putting the plane where a check wants it.

const WAYS: Array[String] = ["simple", "assisted", "full real", "the circle"]

var k: RefCounted                 # the control test (keys.gd): its hands
var g: Game
var at := Vector3.ZERO            # the middle of the water
var way := Vector3.FORWARD        # and where there is most of it


## The same plane, a new sky, over the sea.
func _new(id: String, steer: int) -> void:
	Snd.opt.steer = steer
	await k._take(id)
	g = k.m.game
	g.world.set_day("noon")
	_water()


## The widest water near here.
func _water() -> void:
	var best := 0.0
	for s: Array in World.sites.sea:
		var c := World.near(Vector3(s[0], 0, s[1]), g.player.position)
		for i in 16:
			var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0)
			var far := 0.0
			while far < 5200.0 and _deep(c + d * far):
				far += 100.0
			var back := 0.0
			while back < 1500.0 and _deep(c - d * back):
				back += 100.0
			if minf(back, 1200.0) + far > best:
				best = minf(back, 1200.0) + far
				at = c - d * minf(back, 1100.0)
				way = d


func _deep(p: Vector3) -> bool:
	var a := p + Vector3(150, 0, 0)
	var b := p - Vector3(150, 0, 0)
	return World.land(p.x, p.z) < -5.0 and World.land(a.x, a.z) < -5.0 and World.land(b.x, b.z) < -5.0


## Flying over the water: so far along, so high, so fast (m/s), and up or down.
func _put(along: float, high: float, v: float, up := 0.0, flaps := 0) -> void:
	var p := g.player
	p.wheels = false
	p.gear_out = false
	p.gear = 0.0
	p.position = at + way * along + Vector3.UP * high
	p.speed = v
	p.face((way + Vector3.UP * up / v).normalized())
	p.vel = way * v + Vector3.UP * up
	p.steer = Vector2.ZERO
	p.air_t = 20.0
	p.ias = v                                         # (or the computer takes the flaps in for the speed it had before)
	g.hands.fresh_in_the_air()
	p.notch = flaps
	p.flap = Craft.NOTCH[flaps]
	p.lever = p.lever_for(v)
	p.rpm = p.lever
	g.a_lag = p.frame
	g.b_lag = p.frame
	g.safe = 9999.0
	if g.kit is FishKit and "hull" in g.kit:
		g.kit.hull.on = false
		g.kit.hull.slam_t = 0.0
	g.aim.reset()


## Wheels and flaps out, just before the southern end of the runway and a little above it, engine idling: this is how a landing ends. Returns where it stood still.
func _comes_in(v: float) -> Vector3:
	var p := g.player
	p.wheels = false
	p.gear_out = true
	p.gear = 1.0
	p.position = g.field + Vector3(0, 7.0 + p.leg, 480)
	p.speed = v
	p.face(Vector3(0, -0.05, -1).normalized())
	p.ias = v
	g.hands.fresh_in_the_air()
	p.gear_out = true
	p.gear = 1.0
	p.notch = 3
	p.flap = 1.0
	p.air_t = 20.0
	p.lever = 0.0
	p.rpm = 0.0
	g.aim.reset()
	await _until(func() -> bool: return p.wheels or g.state != "fly", 8.0)
	k.put("brake", true)
	await _until(func() -> bool: return p.speed < 0.5, 14.0)
	k.put("brake", false)
	return p.position


func _ship(type: String, far: float, beside := 0.0, sails := 0.0) -> Foe:
	var f := g.spawn(type, at + way * far + way.cross(Vector3.UP) * beside, way.cross(Vector3.UP))
	f.position.y = 0.0
	f.cruise = sails
	f.speed = sails
	f.rest = 1e9
	return f


## He pulls (or lets go), whichever way his stick works.
func _pull(on: bool) -> void:
	k.lean("up" if not Snd.opt.invert else "down", on)


## Full throttle on the ground, whatever that is with this way of steering.
func _full(on: bool) -> void:
	if Snd.aims() and k.pad:
		k.lean("up", on)
	else:
		k.put("boost", on)


func _clear() -> void:
	for f in g.foes.duplicate():
		g.drop(f)
	g.feed.clear()


## Has this been said on the screen?
func _said(what: String) -> bool:
	return g.feed.any(func(e: Array) -> bool: return (e[0] as String).contains(what))


## Waits until something is so, or so many seconds are over. Returns how long it took (-1: it never was).
func _until(what: Callable, most: float) -> float:
	var t := 0.0
	while t < most:
		if what.call():
			return t
		await k.wait(0.05)
		t += 0.05
	return -1.0
