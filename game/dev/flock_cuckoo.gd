extends RefCounted
## The control test's part about CUCKOO (kit_cuckoo.gd): it makes up its mind, every egg by its button, every egg in a bad mood, an empty one, another after a crash and after a landing.
## How often each comes, and how strong they are: look_eggs.tscn.

var k: RefCounted                 # keys.gd
var g: Game
var s: Kit


func run(test: RefCounted) -> void:
	k = test
	_where()
	for way in [1, 0, 2, 3]:
		Snd.opt.steer = way
		await _take()
		await _rolls(["simple", "assisted", "full real", "circle"][way])
	Snd.opt.steer = 1
	await _take()
	for what: String in s.EGGS:
		await _each(what)
	await _odd()
	await _empty()
	await _views()
	await _again()
	Snd.opt.steer = 1


func _where() -> void:
	var it := Planes.find("cuckoo")
	var no := Sorties.LIST.filter(func(q: Dictionary) -> bool: return Planes.why_not(it, q) != "").map(func(q: Dictionary) -> String: return q.id)
	k.check("nobody counts on an egg where walls have to go: %s" % str(no), "runway" in no and "dam" in no and not "patrol" in no and not "gunboats" in no and not "free" in no)


func _take() -> void:
	await k._take("cuckoo", 640.0)
	g = k.m.game
	s = g.kit
	k.alone = false
	g.step_t = -9999.0                                # (no wave of Endless comes)
	_nobody()
	_fresh_air()


func _nobody() -> void:
	for f in g.foes.duplicate():
		g.drop(f)
	for m in g.rockets.duplicate():
		g.rockets.erase(m)
		m.queue_free()


func _fresh_air(high := 2600.0) -> void:
	var free: Vector3 = k._sea()
	var p := g.player
	p.position = Vector3(free.x, high, free.z)
	p.speed = 178.0
	p.face(Vector3(free.y, 0, 0))
	p.vel = p.ahead() * p.speed
	g.hull = float(g.plane.hull)
	g.aim.reset()


func _put(type: String, on: float, side := 0.0, up := 0.0) -> Foe:
	var p := g.player
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	return g.spawn(type, p.position + f * on + f.cross(Vector3.UP) * side + Vector3.UP * up, f)


func _rolls(way: String) -> void:
	s.fresh()
	await k.wait(0.6)
	var early: String = s.id
	await k.tap("rocket")
	k.check("%s: in the air it makes up its mind, and nothing comes out yet" % way, early == "" and s.roll_t > 0.0 and s.id == "" and g.rockets.is_empty())
	if way == "assisted":
		await k.shot("cuckoo_rolls")
	await k.wait(1.9)
	k.check("%s: then it is %s" % [way, s.id], s.EGGS.has(s.id) and s.left != 0)
	k.check("%s: and its egg has the right colour" % way, g.player.moving.filter(func(m: Dictionary) -> bool: return m.kind == "egg" and (m.node as Node3D).visible).map(func(m: Dictionary) -> int: return int(m.side)) == [int(s.EGGS[s.id].rare)])


## Three of them ahead of him: how many does it get, by the button alone?
func _each(what: String) -> void:
	_nobody()
	_fresh_air()
	seed(11)
	s.lay(what)
	s.tame = true
	var near := 0.42 if what == "blunder" else 1.0    # (that one says itself: go close)
	var all: Array[Foe] = [_put("viper", 800.0 * near), _put("viper", 1000.0 * near, 130.0 * near, 30.0), _put("hornet", 1000.0 * near, -150.0 * near)]
	await k.wait(0.25)
	k.check("%s: it says whom it is for" % what, s.next != null)
	await k.shot("egg_%s_0" % what)
	var had: int = s.left
	var t := 0.0
	var shots := 0
	while t < 11.0 and all.any(func(f: Variant) -> bool: return is_instance_valid(f) and (f as Foe).alive()):
		k.put("rocket", true)
		await k.wait(0.1 if what != "nest" else 1.0)
		if shots == 0:
			await k.shot("egg_%s_1" % what)
		k.put("rocket", false)
		shots += 1
		if shots in [2, 7]:
			await k.shot("egg_%s_%d" % [what, shots])
		await k.wait(0.35)
		t += 0.5
		g.hull = float(g.plane.hull)
		g.player.position.y = maxf(g.player.position.y, 2400.0)
	var gone := all.filter(func(f: Variant) -> bool: return not is_instance_valid(f) or not (f as Foe).alive()).size()
	k.check("%s: %d of 3 are gone after %.0f s (%d left of %d)" % [what, gone, t, s.left, had], gone >= 1 or what == "gold")
	await k.wait(0.8)


## What each does when it does what it likes. Nobody dies of it at full strength.
func _odd() -> void:
	s.tame = false
	for what: String in s.EGGS:
		if what == "gold":
			continue
		_nobody()
		_fresh_air()
		s.lay(what)
		s.fire(what, true)
		await k.wait(0.3)
		await k.shot("odd_" + what)
		await k.wait(5.5)
		k.check("%s in a bad mood: he flies on (%d of %d)" % [what, int(g.hull), int(g.plane.hull)], g.state == "fly" and g.hull > float(g.plane.hull) * 0.3)
	_nobody()
	await k.wait(4.0)
	k.check("nothing of it is left in the air", s.balls.is_empty() and s.shells.is_empty() and s.pits.is_empty() and s.blade.is_empty() and s.flying_pit.is_empty())


func _empty() -> void:
	_fresh_air()
	s.lay("blunder")
	s.left = 1
	await k.tap("rocket")
	await k.wait(0.3)
	k.check("the last shot: it is empty", s.id == "" and s.empty_t > 20.0)
	await k.tap("rocket")
	k.check("then the button says when there is another", g.feed.any(func(l: Array) -> bool: return str(l[0]).begins_with("THE EGG IS EMPTY")))
	k.m.pause(true)
	var was: float = s.empty_t
	await k.wait(0.6)
	k.check("paused, nobody lays anything", is_equal_approx(was, s.empty_t))
	k.m.pause(false)
	await k.wait(0.3)
	s.empty_t = 0.2
	for i in 40:
		await k.wait(0.1)
		if s.id != "":
			break
	k.check("half a minute later there is another one, and never the same twice (%s)" % s.id, s.id != "" and s.id != "blunder")


func _views() -> void:
	for i in 4:
		_fresh_air()
		s.lay("bolt")
		var f := _put("viper", 700.0)
		await k.wait(0.3)
		await k.tap("rocket")
		await k.wait(0.05)
		await k.shot("cuckoo_" + g.view)
		await k.wait(0.6)
		k.check("%s view: the button works" % g.view, s.left == 11)
		if is_instance_valid(f):
			g.drop(f)
		await k.tap("view")
		await k.wait(0.9)


func _again() -> void:
	s.lay("blade")
	await k.tap("rocket")
	await k.wait(0.2)
	k.check("the blade is out", not s.blade.is_empty())
	g.jets = 3
	g.safe = 0.0
	g._smash(g.player.position, false)
	await k.wait(2.0)
	await k.tap("fire")
	for i in 60:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(2.4)
	k.check("a new plane, another egg (%s)" % s.id, g.state == "fly" and s.id != "" and s.id != "blade")
	var p := g.player
	p.position = g.field + Vector3(0, 0.8 + p.leg, 0)
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.wheels = true
	p.ground = g.field.y + 0.8
	p.lever = 0.0
	g.service = 0.0
	var had: String = s.id
	for i in 80:
		await k.wait(0.1)
		if g.service < 0.0:
			break
	k.check("at home the ground crew takes it out", s.id == "" and s.due)
	_fresh_air()
	p.wheels = false
	await k.wait(2.2)
	k.check("and off again with another one: %s, before that %s" % [s.id, had], s.id != "" and s.id != had)
