extends RefCounted
## The control test's part about HORNBILL (kit_hornbill.gd): the claw down and up in every way of steering, what it holds and what is too heavy, letting go, setting down, swinging, the pilots it
## fetches, the man at the back window, and what happens when the crane itself is lost. How whole sorties go, and the guns it carries in the island war: the test pilot (bot_hornbill.gd).

var k: RefCounted                 # keys.gd
var g: Game
var s: Kit
var p: Craft
var here := Vector3.ZERO          # level ground


func run(test: RefCounted) -> void:
	k = test
	_where()
	_rules()
	Snd.opt.heli = 2                                  # (first the four ways of the planes)
	for way in [1, 0, 2, 3]:
		Snd.opt.steer = way
		await _take()
		await _down_and_up(["simple", "assisted", "full real", "circle"][way])
		await _by_itself(["simple", "assisted", "full real", "circle"][way])
	if k.pad:
		for help in [1, 0]:
			Snd.opt.steer = 1 if help == 1 else 2
			Snd.opt.heli = help
			await _take()
			await _down_and_up("both sticks, help %d" % help)
			await _by_itself("both sticks, help %d" % help)
		Snd.opt.heli = 2
	Snd.opt.steer = 1
	await _take()
	await _lifts()
	await _drops()
	await _sets_down()
	await _heavy()
	await _rocks()
	await _from_its_feet()
	await _swings()
	await _fetches()
	await _aft()
	await _lost()
	Snd.opt.steer = 1
	Snd.opt.heli = 1


func _where() -> void:
	var it := Planes.find("hornbill")
	var no := Sorties.LIST.filter(func(q: Dictionary) -> bool: return Planes.why_not(it, q) != "").map(func(q: Dictionary) -> String: return q.id)
	k.check("no use where only planes fly or ships have to go: %s" % str(no), "patrol" in no and "fleet" in no and not "supply" in no and not "streets" in no and not "runway" in no and not "free" in no)


## The order to carry a gun, as far as the map is concerned.
func _rules() -> void:
	var w := Isles.fresh(1, 5)
	var two := -1
	for i in range(1, Isles.MANY):
		if two < 0 and w.beside(0).has(i):
			two = i
	k.check("one island alone: nobody has a gun for it", Supply.claw_from(w, 0) == -1)
	w.d.isles[two].own = Isles.OURS
	w.d.isles[two].strip = 1.0
	w.d.isles[two].posts = []
	var had: int = w.d.isles[0].posts.size()
	k.check("two: the guns come from the first one", Supply.claw_from(w, two) == 0)
	var says := []
	Supply.carried(w, two, {"moved": 0, "to": [120, -240]}, says)
	k.check("carried: one less here, one there, where he put it: %s" % says[0][0], w.d.isles[0].posts.size() == had - 1 and w.d.isles[two].posts.size() == 1 and int(w.d.isles[two].posts[0][1]) == 120)
	says = []
	Supply.carried(w, two, {"moved": 1}, says)
	k.check("dropped on the way: it is gone: %s" % says[0][0], w.d.isles[0].posts.size() == had - 2 and w.d.isles[two].posts.size() == 1)
	says = []
	Supply.carried(w, two, {}, says)
	k.check("he never took one: nothing has changed", w.d.isles[0].posts.size() == had - 2)


func _take() -> void:
	await k._take("hornbill", 120.0)
	g = k.m.game
	s = g.kit
	p = g.player
	k.alone = false
	g.step_t = -9999.0
	s.next_s = 9999.0                                 # (nobody waits out there)
	for f in g.foes.duplicate():
		g.drop(f)
	here = Vector3.INF
	for n in 4000:
		var q := g.field + Vector3(260.0 + n * 0.5, 0, 0).rotated(Vector3.UP, n * 2.39996)
		if _level(q):
			here = Vector3(q.x, World.floor_y(q.x, q.z), q.z)
			break
	_over(here, 90.0)
	await k.wait(0.3)


func _level(q: Vector3) -> bool:
	var y := World.land(q.x, q.z)
	if y < 3.0:
		return false
	for i in 24:
		var o := q + Vector3(18.0 + 42.0 * (i % 3), 0, 0).rotated(Vector3.UP, i * 0.7)
		if absf(World.land(o.x, o.z) - y) > 1.6 or World.treetops(o.x, o.z) > 0.0 or World.village(o.x, o.z) or g.town and g.town.roof_at(o.x, o.z, 6.0) > 0.0:
			return false
	return true


## Standing in the air over there, so high above the ground, with nobody at the sticks.
func _over(q: Vector3, high: float) -> void:
	p.position = Vector3(q.x, maxf(World.floor_y(q.x, q.z), 0.0) + high, q.z)
	p.vel = Vector3.ZERO
	p.speed = 0.0
	p.rates = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.rotor.ready_in_the_air()
	p.rotor.keep = 0.0
	g.aim.reset()
	s.at = Vector3.INF


## So high that the open claw is right over something this tall.
func _claw_over(f: Foe) -> float:
	return 17.0 + s.GRIP + 0.6 + f.foot.end.y + 1.0


func _tap() -> void:
	await k.tap("seat" if not Snd.both() else "flap_up")


## Nobody finds the boulders for a while (or finds them again).
func _no_rocks(gone: bool) -> void:
	for q: Array in s.rocks:
		if q[0] != null and is_instance_valid(q[0]) and q[0] != s.held:
			(q[0] as Foe).shut = gone


## Fifty metres beside a truck he pulls the trigger once and touches nothing: the crane goes there, takes it and hangs there with it. Its own gunner has left the truck alone.
func _by_itself(way: String) -> void:
	_no_rocks(true)
	var f := _truck(0.0)
	_over(here + Vector3(38.0, 0, 34.0), 44.0)
	await k.wait(2.0)
	k.check("%s: %d m beside a truck, the man at the back doesn't shoot at it (%d of %d)" % [way, int(Vector2(p.position.x - f.position.x, p.position.z - f.position.z).length()), int(f.hp), int(f.full)], is_instance_valid(f) and f.hp >= f.full)
	await k.tap("fire")
	var secs := 0.0
	while secs < 16.0 and s.held == null:
		await k.wait(0.1)
		secs += 0.1
	k.check("%s: the trigger once, hands off: on the hook after %.0f s" % [way, secs], s.held == f and f.hp >= f.full)
	if way == "assisted":
		await k.shot("hornbill_grabbed")
	await k.wait(3.5)
	k.check("%s: wound up by itself, and it hangs still (%.0f km/h, %.0f m up)" % [way, p.speed * 3.6, p.low], s.held == f and s.long < s.UP_L + 0.1 and p.speed < 3.0 and g.state == "fly")
	await k.tap("fire")
	await k.wait(4.0)
	k.check("%s: the trigger again: it is gone" % way, s.held == null)
	_no_rocks(false)
	if is_instance_valid(f) and f.alive():
		g.drop(f)


func _down_and_up(way: String) -> void:
	_no_rocks(true)
	k.check("%s: the claw is wound up, right under it" % way, s.long <= s.UP_L + 0.01 and not s.down and s.claw.visible)
	await _tap()
	await k.wait(2.4)
	k.check("%s: down: %.0f m of cable, straight below (%.1f m aside)" % [way, s.long, Vector2(s.at.x - p.position.x, s.at.z - p.position.z).length()], s.long > 16.5 and p.position.y - s.at.y > 15.0 and g.seats.at == "pilot")
	if way == "assisted":
		await k.shot("hornbill_chase")
	await _tap()
	await k.wait(2.6)
	k.check("%s: and up again" % way, s.long < s.UP_L + 0.1)
	_no_rocks(false)


func _truck(aside := 0.0, type := "lorry") -> Foe:
	var f := g.spawn(type, here + Vector3(aside, 0, 0), Vector3.FORWARD)
	if f.kind == "site":
		f.settle()
	else:
		f.halt = 9999.0
	return f


## Over it, the claw down, and it has it.
func _grab(f: Foe) -> void:
	_over(f.position, 40.0 + _claw_over(f))
	s.just_t = 0.0
	s.down = true
	s.long = 17.0
	await k.wait(0.2)
	_over(f.position, _claw_over(f))
	for i in 30:
		await k.wait(0.1)
		if s.held:
			break


func _lifts() -> void:
	var f := _truck()
	await _grab(f)
	k.check("over a truck: it is on the hook", s.held == f and f.shut and f.alive())
	for i in 25:
		_over(here, 20.0)
		await k.wait(0.05)
	k.check("still on the ground, with the cable loose: it does not let go again", s.held == f)
	_over(here, _claw_over(f))
	await k.wait(0.3)
	await k.shot("hornbill_truck")
	k.put("boost", true)
	await k.wait(3.0)
	k.put("boost", false)
	k.check("up, and the truck comes along (%.0f m over the ground)" % (f.position.y - World.land(f.position.x, f.position.z)), f.position.y - World.land(f.position.x, f.position.z) > 8.0 and s.held == f)
	await k.wait(1.6)
	k.check("wound up, it hangs right under its belly (%.0f m of cable)" % s.long, s.long < s.UP_L + 0.1 and s.held == f)
	await k.shot("hornbill_carries")
	var turned := false
	for i in 40:
		p.vel = Vector3(0, 0, -30.0)
		await k.wait(0.05)
		turned = turned or absf(s.at.z - p.position.z) > 0.2
	k.check("flying on it hangs back a little, and nothing breaks", turned and s.held == f and f.position.is_finite())


func _drops() -> void:
	var f: Foe = s.held
	var other := _truck(0.0, "panzer")
	_over(other.position, 90.0)
	await k.wait(1.5)
	var had := g.score
	var kills := g.kills
	await k.tap("fire")
	k.check("the trigger: it falls", s.held == null and s.loose.size() == 1)
	await k.wait(0.9)
	await k.shot("hornbill_falls")
	await k.wait(3.5)
	k.check("a truck on a tank: both are gone (%d points)" % (g.score - had), (not is_instance_valid(f) or not f.alive()) and (not is_instance_valid(other) or not other.alive()) and g.kills == kills + 2 and g.score > had + 300)


func _sets_down() -> void:
	var f := _truck()
	await _grab(f)
	_over(here, 60.0)
	await k.wait(1.0)
	k.check("another one, 25 m up", s.held == f and f.position.y > here.y + 12.0)
	_over(here, 34.0)
	await _tap()
	for i in 120:
		p.vel = Vector3.ZERO
		await k.wait(0.05)
		if s.held == null:
			break
	await k.wait(0.5)
	k.check("let down until it stands: the claw opens by itself, and the truck is whole", s.held == null and is_instance_valid(f) and f.alive() and not f.shut and f.mode != "led" and f.hp > f.full * 0.8)
	g.drop(f)
	_over(here, 90.0)


## What he has let go of has come down.
func _down() -> void:
	for i in 160:
		await k.wait(0.05)
		if s.loose.is_empty():
			break
	await k.wait(0.8)


func _heavy() -> void:
	var up := {}
	for what: String in ["", "panzer"]:
		if what != "":
			var f := _truck(0.0, what)
			await _grab(f)
		_over(here, 90.0)
		await k.wait(0.8)
		var y := p.position.y
		k.put("boost", true)
		await k.wait(3.0)
		k.put("boost", false)
		up[what] = p.position.y - y
	k.check("with a tank on the hook it climbs slower, but it climbs (%.0f m in 3 s, without it %.0f)" % [up.panzer, up[""]], up.panzer < up[""] * 0.85 and up.panzer > 6.0 and s.held != null)
	await k.tap("fire")
	await _down()
	k.check("the tank has come down, and the crane is whole (%d) %s" % [int(g.hull), "" if g.hurt_by.is_empty() else str(g.hurt_by)], g.state == "fly" and g.player == p)
	var walks := g.spawn("strider", here, Vector3.FORWARD)
	walks.halt = 9999.0
	await _grab(walks)
	_over(here, 90.0)
	await k.wait(1.0)
	var y2 := p.position.y
	k.put("boost", true)
	await k.wait(3.0)
	k.put("boost", false)
	k.check("even a STRIDER comes up with it (%.0f m in 3 s)" % (p.position.y - y2), s.held != null and s.held == walks and p.position.y - y2 > 5.0 and p.position.y - y2 < up[""] * 0.9)
	await k.shot("hornbill_strider")
	await k.tap("fire")
	await _down()
	for type: String in ["parked", "tank"]:           # big ones: what does that look like?
		var f := _truck(0.0, type)
		await _grab(f)
		_over(here, 70.0)
		await k.wait(1.5)
		k.check("a %s hangs there" % f.t.title, s.held == f)
		await k.shot("hornbill_%s" % type)
		await k.tap("fire")
		await _down()
	var big := g.spawn("hive", here, Vector3.FORWARD)
	big.settle()
	_over(here, big.foot.end.y + 17.0 + s.GRIP + 1.0)
	s.down = true
	s.long = 17.0
	await k.wait(1.2)
	var said := str(g.hands.line[0]) if not g.hands.line.is_empty() else "nothing said, %s, hurt by %s" % [g.state, str(g.hurt_by)]
	k.check("a HIVE is too heavy: %s" % said, s.held == null and "HEAVY" in said)
	g.drop(big)


func _rocks() -> void:
	var lie: Array = s.rocks.filter(func(q: Array) -> bool: return q[0] != null)
	k.check("boulders lie about near the target and at home (%d), and nobody counts them" % lie.size(), lie.size() >= 4 and lie.all(func(q: Array) -> bool: return not q[0] in g.foes and absf((q[0] as Foe).position.y - World.floor_y((q[0] as Foe).position.x, (q[0] as Foe).position.z)) < 1.0))
	var q: Array = lie[0]
	var f: Foe = q[0]
	# ---- the way it went wrong for a player: down with 12 m/s when the claw gets there, and he waits a second before he pulls up. And he pulls the trigger to grab with
	var burst := 0
	for n in 6:
		if q[0] == null or not is_instance_valid(q[0]):
			break
		f = q[0]
		_over(f.position, _claw_over(f) + 14.0)
		s.just_t = 0.0                                # (as when he presses the button)
		s.down = true
		s.long = 17.0
		p.vel = Vector3.DOWN * (4.0 + 2.0 * n)
		for i in 60:
			await k.wait(0.05)
			if s.held == f:
				break
		k.check("a boulder, down on it with %d m/s: on the hook" % (4 + 2 * n), s.held == f)
		await k.tap("fire")
		k.check("the trigger pulled to grab: it stays on the hook: %s" % str(g.hands.line[0]), s.held == f)
		await k.wait(1.3)
		_over(f.position, 22.0)
		await k.wait(0.3)
		await k.tap("fire")                         # from some ten metres: now it falls
		await k.wait(2.0)
		if q[0] == null or not is_instance_valid(q[0]):
			burst += 1
	k.check("taken six times and dropped from low down: not one has burst", burst == 0 and s.held == null)
	f = q[0]
	_over(f.position, _claw_over(f) + 8.0)
	await k.wait(0.4)
	await k.tap("fire")
	for i in 60:
		await k.wait(0.05)
		if s.held:
			break
	await k.wait(1.4)
	_over(f.position, 30.0)
	await k.tap("fire")
	for i in 60:
		await k.wait(0.05)
		if s.loose.is_empty():
			break
	_over(f.position, _claw_over(f) + 8.0)
	await k.tap("fire")
	for i in 40:
		await k.wait(0.05)
		if s.held:
			break
	k.check("just dropped, and he pulls the trigger again: it takes the same one, not another", s.held == f)
	await k.wait(1.4)
	_over(f.position, 22.0)
	await k.tap("fire")
	await k.wait(2.0)
	f = q[0]
	await _grab(f)
	k.check("one of them is on the hook", s.held == f)
	k.check("a boulder is no gun of ours: CARRY A GUN HERE doesn't go on because of it", not s.step({"k": "hang"}))
	g.goal_of = ""
	await k.shot("hornbill_boulder")
	var one := _truck(0.0, "panzer")
	_over(here, 40.0)
	await k.wait(1.2)
	k.check("a tank right below: the ring is red", s.lands_on == one)
	await k.shot("hornbill_ring")
	await k.tap("fire")
	await k.wait(3.4)
	k.check("from 40 m: the tank is gone, the boulder is not", (not is_instance_valid(one) or not one.alive()) and q[0] == f and is_instance_valid(f) and not f.shut)
	await _grab(f)
	_over(here, 44.0)
	for i in 40:                                      # (until the load flies along)
		p.vel = Vector3(0, 0, -20.0)
		await k.wait(0.05)
	var ring: Vector3 = s.lands
	await k.tap("fire")
	var last := f.position
	for i in 90:
		if is_instance_valid(f):
			last = f.position
		if s.loose.is_empty():
			break
		await k.wait(0.05)
	k.check("let go at 72 km/h: it comes down where the ring was (%.1f m beside it)" % Vector2(last.x - ring.x, last.z - ring.z).length(), s.loose.is_empty() and Vector2(last.x - ring.x, last.z - ring.z).length() < 9.0)
	for i in 200:                                     # (if it broke: until there is another)
		if q[0] != null and is_instance_valid(q[0]):
			break
		await k.wait(0.1)
	f = q[0]
	await _grab(f)
	var it := _truck(0.0, "panzer")
	_over(here, 95.0)
	await k.wait(1.2)
	await k.tap("fire")
	await k.wait(4.8)
	k.check("on a tank: that was a tank", not is_instance_valid(it) or not it.alive())
	q[2] = 0.3
	await k.wait(1.0)
	k.check("and where it lay there is another one", q[0] != null and is_instance_valid(q[0]) and (q[0] as Foe).position.distance_to(q[1]) < 3.0)


func _from_its_feet() -> void:
	var n := 0
	for type: String in ["jet", "flak", "sam"]:
		var f := _truck(n * 45.0 - 45.0, type)      # (not where the one before has just come down)
		n += 1
		await _grab(f)
		k.check("a %s comes off the ground, too" % f.t.title, s.held == f)
		s._open()
		s.down = false                                # (or after four seconds it takes the same one again)
		await k.wait(0.6)
		var stands: bool = is_instance_valid(f) and f.alive() and not f.shut
		var had := g.hull
		await k.wait(4.4)
		k.check("and stands again (%s): nobody shoots from it yet, the crane is whole (%d, then %d)" % [stands, int(had), int(g.hull)], stands and g.state == "fly" and g.player == p and g.hull > had - 30.0)
		p = g.player
		if is_instance_valid(f) and f.alive():
			g.drop(f)


func _swings() -> void:
	var f := _truck(0.0, "panzer")
	await _grab(f)
	k.check("the tank is on the hook (%s, claw %s, %.1f m of cable)" % [s.held.type if s.held else "nothing", "down" if s.down else "up", s.long], s.held == f)
	_over(here, 27.0)
	s.long = 17.0
	s.at = p.position + Vector3.DOWN * 17.0
	await k.wait(0.05)
	var it := _truck(9.0, "gun_truck")
	var had: bool = s.held == f
	s.v = Vector3(26.0, 0, 0)
	var near := 999.0
	var low := 999.0
	for i in 32:
		await k.wait(0.05)
		if is_instance_valid(it) and it.alive():
			near = minf(near, absf(s.at.x - it.position.x))
			low = minf(low, s.at.y - s._tall() - it.position.y)
	k.check("a tank swinging into a gun truck: that was one (on the hook %s, %.1f m beside it, %.1f m over its wheels)" % [had, near, low], not is_instance_valid(it) or not it.alive())
	_over(here, 90.0)
	var far := 0.0
	s.at = p.position + Vector3(9.0, -14.0, 0)
	for i in 160:
		await k.wait(0.05)
		if i > 120:
			far = maxf(far, Vector2(s.at.x - p.position.x, s.at.z - p.position.z).length())
	k.check("left alone it hangs still again (%.1f m aside)" % far, far < 2.5)
	await k.tap("fire")
	await k.wait(4.0)


func _fetches() -> void:
	s._wait_there(here)
	k.check("one of ours on the ground, and his smoke", s.men.size() == 1)
	_over(here, 40.0)
	await k.wait(0.6)
	await k.shot("hornbill_pilot")
	var had := g.score
	s.down = true
	s.long = 17.0
	_over(here, 24.0)
	for i in 60:
		await k.wait(0.1)
		if not s.rider.is_empty():
			break
	k.check("the claw beside him: he holds on", not s.rider.is_empty() and s.men.is_empty())
	await k.wait(0.8)
	await k.shot("hornbill_rider")
	await k.wait(4.0)
	k.check("up he goes, and he is aboard (+%d)" % (g.score - had), s.rider.is_empty() and s.saved == 1 and g.score - had >= 800)


func _aft() -> void:
	var f := _truck()
	await _grab(f)
	_over(here, 70.0)
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	await k.wait(0.5)
	k.check("held: he sits at the window at the back", g.seats.at == "aft")
	g.seats.pitch = -1.2
	await k.wait(0.4)
	await k.shot("hornbill_aft")
	k.put("fire", true)
	await k.wait(0.5)
	k.put("fire", false)
	k.check("his gun shoots", g.shots.any(func(q: Shot) -> bool: return q.mine) or g.seats.fired > 0)
	await k.tap("rocket")
	k.check("and he lets go of the load from there", s.held == null)
	await k.tap("seat")
	await k.wait(0.4)
	k.check("tapped: back at the sticks", g.seats.at == "pilot")
	await k.wait(3.0)


func _lost() -> void:
	var f := _truck()
	await _grab(f)
	_over(here, 80.0)
	await k.wait(0.5)
	g.safe = 0.0
	g._smash(p.position, false)
	await k.wait(0.4)
	k.check("the crane is lost, and what hung there falls", s.held == null and not s.claw.visible)
	await k.wait(1.6)
	await k.tap("fire")
	for i in 70:
		await k.wait(0.1)
		if g.state == "fly":
			break
	p = g.player
	await k.wait(0.6)
	k.check("a new one: an empty claw, wound up, and the air is still air", g.state == "fly" and s.held == null and s.long < s.UP_L + 0.2 and s.at.is_finite() and g.world.air.is_finite())
