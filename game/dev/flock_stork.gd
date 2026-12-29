extends RefCounted
## STORK by its buttons (--part flock --only stork): the ramp, men, crates, too fast, too low, what they do on the ground, more of them at home, a crash, the order to take an
## island without a ship and the one that brings crates to an island that is cut off. How it flies and how many get down is measured by look_stork.tscn.

var k: RefCounted                 # the control test (keys.gd)
var m: Main
var g: Game
var p: Craft
var it: Kit


func run(test: RefCounted) -> void:
	k = test
	m = k.m
	_hangar()
	await _jumps()
	await _ways()
	await _boxes()
	await _storm()
	await _home()
	await _from_high_up()
	await _march_on()
	await _takes_an_island()
	await _brings()
	Snd.opt.steer = 1
	k.alone = false


func _hangar() -> void:
	var stork := Planes.find("stork")
	var no := func(id: String) -> String: return Planes.why_not(stork, Sorties.LIST.filter(func(s: Dictionary) -> bool: return s.id == id)[0])
	k.check("the hangar: no use where planes or ships have to go, but where something stands on the ground", no.call("patrol") != "" and no.call("gunboats") != "" and no.call("runway") != "" and no.call("foundry") == "" and no.call("command") == "" and Planes.why_not(stork, {}) != "")
	var w := Isles.fresh(1, 5)
	var at: int = w.beside(0)[0]
	var says := []
	for plan: String in ["blind", "cut", "low"]:
		Orders.give(w, {"at": at, "plan": plan})
		says.append(Planes.why_not(stork, Orders.data))
	k.check("an island: yes, whatever the order %s" % str(says), says == ["", "", ""])


## Over level ground beside our runway.
func _take(steer: int, kmh := 270.0, high := 170.0) -> void:
	Snd.opt.steer = steer
	await k._take("stork")
	g = m.game
	p = g.player
	it = g.kit
	_put(kmh, high)
	await k.wait(0.3)


func _put(kmh: float, high: float, back := 900.0) -> void:
	p.wheels = false
	p.position = g.field + Vector3(0, high, back)
	p.speed = kmh / 3.6
	p.face(Vector3.FORWARD)
	p.air_t = 9.0
	p.lever = p.lever_for(p.speed)
	p.rpm = p.lever
	g.aim.reset()


func _men() -> int:
	return int(g.load_now.men)


func _down() -> int:
	return it.ones.filter(func(o: RefCounted) -> bool: return o.down and o.kind == "men").size()


func _jumps() -> void:
	await _take(1)
	k.check("a hundred men and eight crates, the men are in hand", g.arm == "bomb" and g.kind == "men" and _men() == 100 and int(g.load_now.crate) == 8 and "sight" in g.views())
	k.check("the ramp is shut, and there is a ring on the ground", p.doors < 0.05 and not it.spot.is_empty())
	await k.wait(0.6)
	await k.shot("stork_ring")
	await k.tap("rocket")
	k.check("the ramp opens (%.1f)" % p.doors, p.doors > 0.1 and _men() == 100)
	await k.wait(1.9)
	await k.shot("stork_jump")
	await k.wait(3.6)
	k.check("twenty have jumped, one after another (%d left, %d in the air)" % [_men(), it.hang], _men() == 80 and it.hang == 20 and g.strike.drops.is_empty())
	await k.shot("stork_chutes")
	await k.wait(4.5)
	k.check("the ramp shuts again (%.1f)" % p.doors, p.doors < 0.3)
	for i in 400:
		await k.wait(0.1)
		_put(270.0, 170.0)
		if it.hang == 0:
			break
	k.check("they stand down there (%d)" % _down(), _down() >= 18)
	p.position = g.field + Vector3(0, 40, 620)
	p.face(Vector3.FORWARD)
	p.speed = 60.0
	await k.wait(0.5)
	await k.shot("stork_ground")
	_put(420.0, 170.0)
	await k.tap("rocket")
	await k.wait(2.0)
	k.check("too fast: nobody jumps, and it says so (%s)" % it.why_not_now(), _men() == 80 and it.why_not_now().begins_with("TOO FAST"))
	_put(270.0, 70.0)
	await k.tap("rocket")
	k.check("too low: nobody jumps (%s)" % it.why_not_now(), _men() == 80 and it.queue == 0 and it.why_not_now().begins_with("TOO LOW"))
	_put(270.0, 170.0)
	await k.tap("rocket")
	await k.wait(2.6)
	_put(420.0, 170.0)
	await k.wait(1.0)
	k.check("too fast in the middle of it: the rest stays aboard (%d)" % _men(), _men() > 60 and _men() < 80 and it.queue == 0)
	var n := g.fired                                   # (his own rounds: others may be shooting)
	k.put("fire", true)
	await k.wait(0.3)
	k.put("fire", false)
	await k.tap("roll")
	k.check("no gun, but flares", g.fired == n and g.flare_t > 2.0)


func _ways() -> void:
	for how in 4:
		await _take(how)
		_put(270.0, 260.0)
		var way: String = ["SIMPLE", "ASSISTED", "FULL REAL", "AIM"][how]
		if how == 0:                                  # there the brake is all he has to get slow
			_put(480.0, 260.0)
			k.put("less", true)
			await k.wait(9.0)
		await k.tap("rocket")
		await k.wait(5.0)
		if how == 0:
			k.put("less", false)
		k.check("%s: twenty jump at %.0f km/h, %.0f m up" % [way, p.speed * 3.6, it._height_now()], _men() == 80 and p.position.y > g.field.y + 150.0 and not p.stalled)
	await _take(3)
	for i in 4:
		await k.tap("view")
		await k.wait(1.0)
		k.check("%s view: the ring is there" % g.view, not it.spot.is_empty() and (g.view != "sight" or g.scoped() > 0.9 and not g.drop_at.is_empty() and (-g.cam.global_basis.z).angle_to(it.spot[0] - g.cam.position) < 0.35))
		if g.view == "sight":                         # and they jump from there, too
			await k.tap("rocket")
			await k.wait(2.5)
			k.check("... and the button does the same there (%d left)" % _men(), _men() < 100)
		await k.shot("stork_" + g.view)


func _boxes() -> void:
	await _take(1)
	await k.tap("swap")
	k.check("the next weapon: crates", g.kind == "crate" and g.arm == "bomb")
	await k.tap("rocket")
	await k.wait(1.2)
	await k.tap("rocket")
	await k.wait(1.6)
	k.check("two crates are out (%d left)" % int(g.load_now.crate), int(g.load_now.crate) == 6 and _men() == 100)
	await k.shot("stork_crates")
	await k.tap("swap_back")
	k.check("and back to the men", g.kind == "men")
	var at: int = it.ones.size()
	m.pause(true)
	var y: float = it.ones[0].at.y
	await k.wait(1.0)
	k.check("paused: they hang where they are", absf(it.ones[0].at.y - y) < 1.0 and it.ones.size() == at)
	m.pause(false)


## A stick beside a gun.
func _storm() -> void:
	await _take(1)
	k.alone = true
	var f: Foe = g.spawn("flak", g.field + Vector3(60, 0, 120), Vector3.BACK)
	f.settle()
	for i in 8:
		var o: RefCounted = it.One.new()
		o.at = g.field + Vector3(-60 + i * 12, 12, 200)
		o.vel = Vector3.DOWN * 6.0
		o.age = 2.0
		o.open = 1.0
		it.ones.append(o)
	var t := 0.0
	while is_instance_valid(f) and f.hp > 0.0 and t < 60.0:
		_put(270.0, 400.0)
		await k.wait(0.25)
		t += 0.25
	k.check("eight men storm a gun: it is gone after %.0f s, %d of them left" % [t, _down()], t < 60.0 and _down() >= 3)


## From above the reach of any flak: they fall freely, and hang on their parachutes only for the last bit.
func _from_high_up() -> void:
	await _take(1)
	_put(270.0, 1700.0)
	await k.wait(0.3)
	k.check("1700 m up: there is a ring, %.0f s from now" % (it.spot[1] if not it.spot.is_empty() else -1.0), not it.spot.is_empty() and float(it.spot[1]) < 60.0)
	await k.tap("rocket")
	await k.wait(6.0)
	await k.shot("stork_high")
	k.check("they fall, and no parachute is open yet (%d in the air)" % it.hang, it.hang > 15 and it.ones.all(func(o: RefCounted) -> bool: return o.open <= 0.0))
	var opened := 0.0
	for i in 700:
		_put(270.0, 1700.0)
		await k.wait(0.1)
		opened += 0.1 if it.ones.any(func(o: RefCounted) -> bool: return o.open > 0.0 and not o.down) else 0.0
		if it.hang == 0:
			break
	k.check("they hang for %.0f s, and %d of them stand there" % [opened, _down()], opened > 4.0 and opened < 26.0 and _down() >= 18)


## On an island that has to be taken: a stick beside one gun goes on to the next one by itself, some stay at the runway, and nobody takes off from it.
func _march_on() -> void:
	m.isles = Isles.fresh(1, 5)
	var w := m.isles
	var at: int = w.beside(0)[0]
	w.d.isles[at].guns = 0.3
	Snd.opt.steer = 1
	await _fly_order({"at": at, "plan": "cut"})
	k.check("the order CUT THE RUNWAY: they sit down on it instead %s" % str(g.steps.filter(func(s: Dictionary) -> bool: return s.has("goal")).map(func(s: Dictionary) -> String: return s.goal)),
		g.steps.any(func(s: Dictionary) -> bool: return s.get("goal", "") == "SEIZE THE RUNWAY") and not g.steps.any(func(s: Dictionary) -> bool: return s.get("of", "") == "runway"))
	p.wheels = false
	for i in 900:
		p.position = g.middle + Vector3(0, 1700, 2500)
		p.speed = 75.0
		p.face(Vector3.FORWARD)
		await k.wait(0.1)
		if g.goal_text == "SEIZE THE RUNWAY" and it.need > 0:
			break
	k.check("over the island: %s, %d of them" % [g.goal_text, it.need], it.need == it.SEIZE)
	_set_down(50)
	var held := false
	var guns: int = g.count("flak")
	for i in 1500:
		p.position = g.middle + Vector3(0, 1700, 2500)
		p.speed = 75.0
		p.face(Vector3.FORWARD)
		g.hull = g.plane.hull
		await k.wait(0.1)
		held = held or it.sits_there()
		if g.goal_text.ends_with("MEN TO THE RUNWAY") or g.beach.taken:
			break
	k.check("they hold the runway: nobody takes off from it", held)
	k.check("and from there they silence the guns by themselves (%d of %d left)" % [g.count("flak"), guns], g.count("flak") < guns and (g.goal_text.ends_with("MEN TO THE RUNWAY") or g.beach.taken))
	await k.shot("stork_march")


func _home() -> void:
	g.load_now["men"] = 0
	g.load_now["crate"] = 0
	_put(270.0, 170.0)
	await k.tap("rocket")
	k.check("nobody left: the button says so", it.queue == 0 and g.kit.release())
	p.position = g.field + Vector3(0, 0.8 + p.leg, 0)
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.wheels = true
	p.ground = g.field.y + 0.8
	p.lever = 0.0
	g.service = 0.0
	for i in 80:
		await k.wait(0.1)
		if g.service < 0.0:
			break
	k.check("at home a hundred more climb in (%d men, %d crates)" % [_men(), int(g.load_now.crate)], _men() == 100 and int(g.load_now.crate) == 8 and g.kind == "men" and g.arm == "bomb")
	_put(270.0, 170.0)
	g.load_now["men"] = 20
	g.jets = 3
	g.safe = 0.0
	g._smash(p.position, false)
	await k.wait(2.0)
	await k.tap("fire")
	for i in 60:
		await k.wait(0.1)
		if g.state == "fly":
			break
	k.check("a new one after a crash is full again", g.state == "fly" and _men() == 100 and g.arm == "bomb")


func _fly_order(o: Dictionary) -> void:
	Orders.give(m.isles, o)
	m.save.plane = "stork"
	m.game.plane = Planes.find("stork")
	m.fly(Sorties.ISLE)
	await k.wait(1.8)
	g = m.game
	p = g.player
	it = g.kit
	g.safe = 9999.0
	k.alone = true


## So many men, down at the runway already.
func _set_down(n: int) -> void:
	for i in n:
		var o: RefCounted = it.One.new()
		o.at = g.middle + Vector3(-60 + (i % 10) * 12, 30, -60 + (i / 10) * 20)
		o.vel = Vector3.DOWN * 6.0
		o.age = 2.0
		o.open = 1.0
		it.ones.append(o)


func _takes_an_island() -> void:
	m.isles = Isles.fresh(1, 5)
	var w := m.isles
	Supply.let_command(w, false)                      # (or command builds at once with what has just come)
	var at: int = w.beside(0)[0]
	w.d.isles[at].guns = 0.3
	Snd.opt.steer = 1
	await _fly_order({"at": at, "plan": "low"})
	k.check("the same order, without ships: %s" % str(g.steps.filter(func(s: Dictionary) -> bool: return s.has("k"))), g.steps.any(func(s: Dictionary) -> bool: return s.has("k")) and not g.steps.any(func(s: Dictionary) -> bool: return s.has("landing")) and Orders.data.steps.any(func(s: Dictionary) -> bool: return s.has("landing")))
	await k.wait(1.0)
	k.check("first the guns (%s)" % g.goal_text, g.goal_text == "SILENCE THE FLAK" and g.count("flak") > 1)
	var quiet := int(int(g.count("flak")) * 0.25)
	for f in g.foes.duplicate():
		if f.type == "flak" and g.count("flak") > quiet:
			g.harm(f, 9999.0, f.position)
	await k.wait(0.8)
	k.check("then men to the runway (%s)" % g.goal_text, g.goal_text.ends_with("MEN TO THE RUNWAY") and it.need > 19)
	await k.shot("stork_isle")
	_set_down(10)
	await k.wait(8.0)
	k.check("ten are not enough (%d of %d)" % [it.at_hand(), it.need], not g.beach.taken and it.at_hand() < it.need)
	_set_down(30)
	for i in 300:
		await k.wait(0.1)
		if g.beach.taken:
			break
	k.check("with %d of them there it is ours" % it.at_hand(), g.beach.taken and g.goal_text.begins_with("LAND AT"))
	await k.shot("stork_taken")
	var r: Dictionary = g.beach.report(true)
	k.check("the report tells the rules: %s" % str(r), r.won and int(r.men) > 19 and int(r.ships) == 0)
	var told := w.after({"at": at, "plan": "low"}, r)
	k.check("and the island is ours, with %d guns and %d crates" % [w.d.isles[at].posts.size(), int(w.d.isles[at].crates)], w.ours(at) and w.d.isles[at].posts.size() == 1 + clampi(int(r.men) / 20, 0, 2) and told.any(func(l: Array) -> bool: return (l[0] as String).ends_with("IS OURS")))


## An island of ours that is cut off.
func _brings() -> void:
	m.isles = Isles.fresh(1, 5)
	var w := m.isles
	var at := -1
	for i in Isles.MANY:
		if at < 0 and i > 0 and not i in w.beside(0) and not w.d.isles[i].head:
			at = i
	w.d.isles[at].own = Isles.OURS
	w.d.isles[at].crates = 0
	w.d.isles[at].posts = [["flak", 0, 0]]
	w.d.isles[0].crates = 9
	k.check("cut off, and nothing there: Haven has eight crates for it %s" % str(Supply.by_air(w, at)), w.cut_off(at) and Supply.by_air(w, at) == [0, 8])
	m.title()
	await k.wait(1.4)
	m.screens.show_isles(at)
	m.screens.show_orders("bring")
	await k.wait(0.6)
	await k.shot("stork_order")
	k.check("the map offers it (%s)" % str(m.screens.items), m.screens.items.has("bring") and m.screens.items[m.screens.sel] == "bring")
	await k.tap("ok")
	await k.wait(0.8)
	k.check("the hangar: only STORK", m.screens.page == "hangar" and m.screens.fleet.size() == 1 and m.game.plane.id == "stork")
	await k.shot("stork_hangar")
	await _fly_order({"at": at, "plan": "bring"})
	k.check("it starts at Haven with eight crates", p.wheels and int(g.load_now.crate) == 8 and Vector2(p.position.x - g.field.x, p.position.z - g.field.z).length() < 600.0)
	p.wheels = false
	p.position = g.middle + Vector3(0, 0, 3000)
	p.position.y = g.middle.y + 400.0
	p.speed = 80.0
	p.face(Vector3.FORWARD)
	p.air_t = 9.0
	await k.wait(1.5)
	k.check("over the island: crates to the runway (%s)" % g.goal_text, g.goal_text == "CRATES TO THE RUNWAY" and g.kind == "crate")
	for i in 5:
		p.position = g.middle + Vector3(0, 150, 330 - i * 60)
		p.speed = 75.0
		p.face(Vector3.FORWARD)
		await k.tap("rocket")
		await k.wait(1.6)
	p.position = g.middle + Vector3(0, 0.8 + p.leg, 100)      # the last three he brings himself
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.wheels = true
	p.lever = 0.0
	p.ground = g.middle.y + 0.8
	for i in 300:
		await k.wait(0.1)
		if g.goal_of != "crates":
			break
	k.check("five on parachutes, three unloaded: %d" % it.landed_box, it.landed_box >= 7)
	var r: Dictionary = g.beach.report(true)
	w.after({"at": at, "plan": "bring"}, r)
	k.check("the rules: %d crates there now, one left at Haven, the day is still to come" % int(w.d.isles[at].crates), int(w.d.isles[at].crates) == it.landed_box and int(w.d.isles[0].crates) == 1 and int(w.d.day) == 1 and not Supply.may_run(w))
	k.check("and there is no second flight today", Supply.by_air(w, at).is_empty() or not Supply.may_run(w))
