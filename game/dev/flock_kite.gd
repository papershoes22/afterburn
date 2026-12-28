extends RefCounted
## KITE's part of the control test (keys_flock.gd): the wheels that stay out, the dive with its brakes, where the bomb falls, how it pulls out by itself and gives the
## stick back, the siren and the crews, the gunner, take-off and landing.

const WAYS: Array[String] = ["simple", "assisted", "full real", "circle"]

var k: RefCounted
var g: Game
var p: Craft


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.steer = 3
	if Main.args.has("--step"):                       # --step lands: only that piece
		await call("_" + Main.args[Main.args.find("--step") + 1])
		return
	await _hangar()
	await _wheels()
	for steer in 4:
		await _dives(steer)
	await _takes_hold()
	await _siren()
	await _views()
	await _gunner()
	await _again()
	await _lands()
	Snd.opt.steer = 1
	k.alone = false


func _take(high := 1500.0) -> void:
	await k._take("kite", high)
	g = k.m.game
	p = g.player


## Nose down, so steep, so high, at the speed it dives with.
func _down(high: float, deg := 82.0, v := 115.0) -> void:
	var a := deg_to_rad(deg)
	p.position = Vector3(5920, World.floor_y(5920, 6700) + high, 6700)
	p.speed = v
	p.att = Basis(Vector3.RIGHT, -a)
	p.frame = p.att
	p.vel = -p.att.z * v
	p.rates = Vector3.ZERO
	p.wheels = false
	g.kit.fresh()
	g._like_new()
	g.aim.look_at_dir(-p.att.z)


func _hangar() -> void:
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "kite":
			break
		await k.tap("right")
	k.check("KITE stands in the hangar, with its one line (%s)" % k.m.game.plane.card, k.m.game.plane.id == "kite" and str(k.m.game.plane.card).length() <= 26)
	await k.wait(0.5)
	await k.shot("kite_hangar")
	await k.tap("no")


func _wheels() -> void:
	await _take()
	k.check("it has the big bomb in its hand, no missiles", g.arm == "bomb" and g.kind == "deep" and g.rack == 0.0)
	await k.wait(1.6)
	k.check("in the air its wheels stay out, and nothing on the panel says so", p.gear > 0.9 and not p.gear_out and not k.m.hud.levers().any(func(e: Array) -> bool: return "WHEEL" in str(e[0])))
	await k.tap("gear")
	k.check("the wheels button: a friendly line (%s)" % g.feed.back()[0], "STAY OUT" in str(g.feed.back()[0]) and p.gear > 0.9)
	var v := p.speed
	k.put("brake", true)
	await k.wait(2.0)
	k.put("brake", false)
	k.check("in level flight the brake brakes (%d, then %d km/h)" % [int(v * 3.6), int(p.speed * 3.6)], p.speed < v - 12.0)


## With the real buttons: brakes held, steady; the button, and it falls where the nose points; the plane comes out by itself.
func _dives(steer: int) -> void:
	Snd.opt.steer = steer
	await _take()
	var how := WAYS[steer]
	_down(1900.0)
	k.put("brake", true)
	await k.wait(4.5)
	var v := p.speed
	await k.wait(1.2)
	k.check("%s: with its brakes out it dives at a steady speed (%d, then %d km/h, %d deg)" % [how, int(v * 3.6), int(p.speed * 3.6), int(rad_to_deg(asin(p.att.z.y)))], absf(p.speed - v) < 4.0 and p.speed > 105.0 and p.speed < 135.0 and p.att.z.y > 0.93)
	k.check("%s: the siren howls (%.2f)" % [how, g.kit.howl], g.kit.howl > 0.9)
	var ring: Vector3 = g.drop_at[0]
	var line := p.position - p.att.z * (p.position.y - ring.y) / p.att.z.y
	k.check("%s: the ring is where the nose points (%.0f m off, from %d m)" % [how, line.distance_to(ring), int(p.position.y - ring.y)], line.distance_to(ring) < 30.0)
	k.put("rocket", true)
	await k.wait(0.06)
	k.put("rocket", false)
	await k.m.get_tree().process_frame
	var b: Bomb = g.strike.drops.back() if not g.strike.drops.is_empty() else null
	k.check("%s: the big bomb is on its way" % how, b != null and b.kind == "deep" and int(g.load_now.deep) == 0)
	await k.wait(0.3)
	k.check("%s: it pulls out by itself, although the brake is still held" % how, g.kit.pulls and not p.brake)
	var end := Vector3.INF
	var most := 0.0
	var low := 1e9
	for i in 1100:
		await k.m.get_tree().process_frame
		if b and is_instance_valid(b):
			end = b.position
		most = maxf(most, p.gee)
		low = minf(low, p.position.y - World.solid_y(p.position.x, p.position.z))
		if not g.kit.pulls and (b == null or not is_instance_valid(b)):
			break
	k.check("%s: the bomb fell where the ring was (%.1f m off)" % [how, Vector2(end.x - ring.x, end.z - ring.z).length()], Vector2(end.x - ring.x, end.z - ring.z).length() < 9.0)
	k.check("%s: out of it with %.1f G, %d m above the ground, level, and the stick is his again" % [how, most, int(low)], not g.kit.pulls and most < 6.6 and low > 80.0 and p.vel.y > -4.0 and g.state == "fly")
	k.check("%s: the small ones are in his hand next" % how, g.kind == "iron" and g.arm == "bomb")
	k.check("%s: the brake counts for nothing until it is let go once" % how, not p.brake and (Snd.easy() or p.lever > 0.95))
	k.put("brake", false)
	await k.wait(1.5)
	k.check("%s: hands off it flies on (%d km/h, %.0f m/s up)" % [how, int(p.speed * 3.6), p.vel.y], p.vel.y > -12.0 and g.state == "fly")
	k.put("brake", true)
	await k.wait(0.5)                                 # (on a pad the same button is less engine first)
	k.check("%s: pressed anew, it brakes" % how, p.brake)
	k.put("brake", false)


## He takes the stick before it is level.
func _takes_hold() -> void:
	for steer: int in [1, 3]:
		Snd.opt.steer = steer
		await _take()
		_down(1500.0)
		await k.wait(0.3)
		await k.tap("rocket", 0.05)
		k.check("%s: it is pulling out" % WAYS[steer], g.kit.pulls)
		if steer == 3:
			await k.sight("right", 0.5)
		else:
			k.lean("right", true)
			await k.wait(0.5)
			k.lean("right", false)
		k.check("%s: he takes hold, and has it at once" % WAYS[steer], not g.kit.pulls and g.state == "fly")
	Snd.opt.steer = 1                                 # what he held when he let go of the bomb is not taking hold
	await _take()
	_down(1500.0)
	k.lean("down" if not Snd.opt.invert else "up", true)
	await k.wait(0.2)
	await k.tap("rocket", 0.05)
	await k.wait(0.6)
	k.check("the stick still pushed forward from the dive: it pulls out all the same", g.kit.pulls)
	k.lean("down" if not Snd.opt.invert else "up", false)
	await k.wait(0.5)


func _siren() -> void:
	Snd.opt.steer = 3
	await _take()
	g.skill = 0.6
	k.alone = true
	var guns: Array[Foe] = []
	for q: Array in [["flak", 0.0, 60.0], ["flak", 170.0, -40.0], ["sam", -150.0, 60.0]]:
		var f := g.spawn(q[0], Vector3(5920 + q[1], 0, 6600 + q[2]), Vector3.FORWARD)
		f.settle()
		guns.append(f)
	var ship := g.spawn("destroyer", Vector3(5920, 0, 6330), Vector3.FORWARD)
	ship.cruise = 0.0
	guns.append(ship)
	_down(1400.0)
	k.put("brake", true)
	await k.wait(1.6)
	k.check("the crews of both flak guns and of the ship take cover (%.1f, %.1f, %.1f s), a launcher has none" % [guns[0].ducks, guns[1].ducks, ship.ducks], guns[0].ducks > 0.0 and guns[1].ducks > 0.0 and ship.ducks > 0.0 and guns[2].ducks <= 0.0)
	await k.wait(0.4)
	k.check("%d guns in cover: that is what the panel counts" % g.kit.hidden, g.kit.hidden == 3)
	await k.shot("kite_siren")
	var shots := 0
	for i in 90:
		await k.m.get_tree().process_frame
		shots += int(guns[0].burst > 0 or guns[1].burst > 0 or ship.burst > 0)
	k.check("not one of them shoots meanwhile", shots == 0)
	k.check("their barrels have sunk", guns[0].guns[0].global_basis.z.normalized().y > 0.05)
	await k.tap("rocket", 0.05)
	k.put("brake", false)
	for i in 100:
		await k.wait(0.1)
		if guns[1].ducks <= 0.0 and not g.kit.pulls:
			break
	k.check("after some seconds they are back at their guns", guns[1].ducks <= 0.0)
	_down(1300.0)
	await k.wait(1.5)
	k.check("and the same crew doesn't fall for it again right away", guns[1].ducks <= 0.0 and g.kit.howl > 0.5)
	p.position.y += 600.0


## In every view, and with the bomb camera out: it comes out of its dive.
func _views() -> void:
	Snd.opt.steer = 3
	for v: String in ["cockpit", "top", "camera"]:
		await _take()
		if v != "camera":
			g.set_view(v)
			await k.wait(1.0)
		_down(1150.0)
		await k.wait(0.4)
		await k.tap("rocket", 0.05)
		if v == "camera":
			k.put("look", true)
			await k.wait(0.4)
			k.check("the camera goes with the bomb", g.strike.watching)
		await k.wait(5.0)
		k.put("look", false)
		k.check("%s: out of the dive, %d m above the ground" % [v, int(p.position.y - World.solid_y(p.position.x, p.position.z))], g.state == "fly" and (p.vel.y > -15.0 or v == "top") and p.position.y - World.solid_y(p.position.x, p.position.z) > 150.0 and not g.kit.pulls)
		await k.wait(0.3)


func _gunner() -> void:
	Snd.opt.steer = 3
	await _take(900.0)
	await k.tap("seat")
	await k.wait(0.6)
	k.check("the seat button: back to back with the pilot (%s)" % g.seats.at, g.seats.at == "rear" and g.seats.tail_dir().dot(p.att.z) > 0.9)
	await k.shot("kite_gunner")
	await k.sight("down", 1.2)
	var low := asin(g.seats.tail_dir().y)
	k.check("he can't shoot down through his own plane (%.0f deg)" % rad_to_deg(low), low > -0.30)
	await k.sight("up", 1.6)
	k.check("but nearly straight up (%.0f deg)" % rad_to_deg(asin(g.seats.tail_dir().y)), g.seats.tail_dir().y > 0.6)
	g.seats.pitch = 0.1
	await k.sight("right", 1.6)
	var a := Crew.angles(p, g.seats.tail_dir())
	k.check("and to the side only so far (%.0f deg from straight back)" % rad_to_deg(absf(wrapf(a.x - PI, -PI, PI))), absf(wrapf(a.x - PI, -PI, PI)) < 1.5)
	var n := g.fired
	k.put("fire", true)
	await k.wait(0.4)
	k.put("fire", false)
	k.check("he shoots", g.fired > n + 3)
	await k.tap("seat")
	await k.wait(0.3)
	k.check("and back to the pilot", g.seats.at == "pilot")
	# ---- by himself
	k.alone = false
	for f in g.foes.duplicate():
		g.drop(f)
	for q: Array in [[Vector3(0, 60, 420), true], [Vector3(0, -260, 330), false]]:
		var f := g.spawn("viper", p.position + q[0], p.ahead())
		f.shut = false
		var hp := f.hp
		var shots := 0
		for i in 150:
			await k.m.get_tree().process_frame
			if not is_instance_valid(f):
				shots += 1
				break
			f.position = p.position + p.att * (q[0] as Vector3)
			f.vel = p.vel
			f.rest = 5.0
			shots += int(g.shots.any(func(s: Shot) -> bool: return s.mine and not s.counts))
		k.check("alone he shoots at whoever comes from behind and above, not from below: %s" % q[1], (shots > 0) == bool(q[1]) and hp > 0.0)
		if is_instance_valid(f):
			g.drop(f)
		await k.wait(1.3)                             # (until his last round is gone)
	k.alone = true


## A crash in the middle of it, and a new one: nothing is left of the dive.
func _again() -> void:
	await _take()
	_down(1300.0)
	await k.wait(0.3)
	await k.tap("rocket", 0.05)
	k.check("pulling out, and then it is gone", g.kit.pulls)
	g._smash(p.position, false)
	for i in 80:
		await k.wait(0.1)
		if g.state == "fly":
			break
	k.check("the next one flies like new: bombs, wheels, nobody pulls", g.state == "fly" and not g.kit.pulls and g.kind == "deep" and int(g.load_now.deep) == 1 and g.kit.howl == 0.0)
	await k.wait(1.0)
	k.check("and its wheels are out", p.gear > 0.5 and p.gear_out == false)
	k.m.pause(true)
	await k.wait(0.3)
	await k.tap("no")
	await k.wait(0.3)
	k.check("paused, and on", not k.m.paused and g.state == "fly")


func _lands() -> void:
	Snd.opt.steer = 1
	await _take()
	var side := g.way_in if g.way_in != 0.0 else 1.0
	p.position = g.field + Vector3(0, p.leg + 0.8 + 16.0, side * 720.0)
	p.speed = 50.0
	p.face(Vector3(0, -0.055, -side).normalized())
	p.lever = 0.3
	p.rpm = 0.3
	g.hull = 60.0
	g.load_now["iron"] = 1
	await k.wait(0.2)
	k.check("coming in over the runway: the gates know that it wants to land", p.gear_out)
	for i in 120:
		await k.wait(0.1)
		if p.wheels:
			break
	k.check("down, on its wheels, with %.1f m/s" % g.touch_v, p.wheels and g.state == "fly")
	await k.tap("gear")
	k.check("no brake parachute", not p.para and "PARACHUTE" in str(g.feed.back()[0]))
	k.put("brake", true)
	for i in 100:
		await k.wait(0.1)
		if p.speed < 1.0:
			break
	k.put("brake", false)
	k.check("it stands", p.speed < 4.0)
	p.position.z = g.field.z + side * 380.0
	p.lever = 0.0
	for i in 60:
		await k.wait(0.1)
		if g.service < 0.0:
			break
	k.check("repaired, four small ones and the big one", g.hull > 100.0 and int(g.load_now.iron) == 4 and int(g.load_now.deep) == 1)
	await k.shot("kite_ground")
	p.face(Vector3(0, 0, -side))
	k.put("boost", true)
	for i in 160:
		await k.wait(0.1)
		if p.speed > 38.0:
			break
	k.lean("up", true)
	for i in 80:
		await k.wait(0.1)
		if not p.wheels and p.position.y > g.field.y + 14.0:
			break
	k.lean("up", false)
	k.put("boost", false)
	k.check("and off again (%d km/h)" % int(p.speed * 3.6), not p.wheels and g.state == "fly" and p.gear > 0.9)
	await k.wait(0.3)
