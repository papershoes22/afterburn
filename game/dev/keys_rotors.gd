extends "res://dev/keys_eyes.gd"
## The part of the control test (keys.gd) about the helicopters and the OSPREY: all four ways of steering, rockets, missiles, the gunners, every seat,
## landing, repairs, and the rotors that turn.


func _rotors() -> void:
	if pad:
		await _both_sticks()
	await _goes_with()
	Snd.opt.heli = 2                                  # (from here on it listens to STEERING)
	await _cobra_helped()
	await _cobra_arms()
	await _cobra_circle()
	await _cobra_alone()
	await _cobra_lands()
	await _doors()
	await _tilts()
	Snd.opt.steer = 1
	Snd.opt.heli = 1
	alone = false


## Both sticks, with and without a computer along (rotor.gd: _both_sticks). How well it flies is measured by look_both.tscn; here: every control does its job.
func _both_sticks() -> void:
	Snd.opt.heli = 1
	Snd.opt.steer = 3
	await _take("cobra")
	var g := m.game
	var p := g.player
	var q := p.rotor
	await wait(0.6)
	check("both sticks: that is what the pad does now", g.grip() == "both" and q.own and q.aid and not p.guided)
	var at := p.position
	await wait(3.0)
	check("hands off: it stands (%.1f m in 3 s)" % at.distance_to(p.position), at.distance_to(p.position) < 3.0)
	lean("up", true)
	await wait(1.5)
	lean("up", false)
	check("left stick up: it climbs, and turns nowhere", p.position.y > at.y + 8.0 and absf(p.rates.y) < 0.05)
	await wait(2.2)
	check("let go: it keeps that height (%.1f m/s)" % p.vel.y, absf(p.vel.y) < 0.6)
	var y := p.position.y
	lean("down", true)
	await wait(1.5)
	lean("down", false)
	check("left stick down: it sinks", p.position.y < y - 5.0)
	var f := q.ahead()
	lean("right", true)
	await wait(0.8)
	lean("right", false)
	check("left stick right: the tail turns it", f.cross(q.ahead()).y < -0.3 and p.speed < 9.0)
	await shot("both_tail")
	for up_dives: bool in [false, true]:
		Snd.opt.invert = up_dives
		_stop(300.0)
		await wait(0.3)
		await sight("up", 1.2)
		check("right stick away: nose down, whatever STICK UP says (%.0f km/h)" % (p.speed * 3.6), q.flat_speed() > 3.0)
	Snd.opt.invert = false
	_stop(300.0)
	await wait(0.3)
	lean("right", true, LOOK)
	await wait(1.0)
	check("right stick right: it leans (%.0f deg)" % rad_to_deg(q._tilt()), q._tilt() > 0.6)
	lean("right", false, LOOK)
	await wait(1.2)
	check("let go: it leans back until it has stopped (%.0f deg)" % rad_to_deg(q._tilt()), q._tilt() < 0.1)
	await wait(4.5)
	check("and stands level (%.0f km/h)" % (p.speed * 3.6), absf(q._tilt()) < 0.05 and p.speed < 1.5)
	lean("up", true, LOOK)
	await wait(3.0)
	await shot("both_forward")
	await wait(2.0)
	lean("up", false, LOOK)
	put("brake", true)
	await wait(5.0)
	check("L1 held: it stops (%.0f km/h)" % (p.speed * 3.6), p.speed < 4.0)
	put("brake", false)
	put("flap_down", true)
	await sight("right", 0.6)
	check("d-pad down held: the right stick turns his head", g.head.x > 0.3 and absf(q._tilt()) < 0.1)
	put("flap_down", false)
	await wait(0.6)
	put("zoom", true)
	await wait(0.5)
	check("zoomed in: gentler", q.fine < 0.6 and g.aim.zoom > 0.9)
	put("zoom", false)
	var held: bool = g.crew.hold
	await tap("swap")
	check("d-pad right: a word to the gunners", g.crew.hold != held)
	await tap("swap")
	var flares := g.flare_t
	await tap("swap_back")
	check("d-pad left: flares, and no word to the gunners", g.flare_t > flares and g.crew.hold == held)
	await tap("seat")
	check("the stick pressed in: he stays where he is", g.seats.at == "pilot")
	await tap("flap_up")
	check("d-pad up: at the gun", g.seats.at == "chin" and g.grip() == "gun")
	Snd.opt.invert = true
	y = g.seats.hold
	lean("up", true)
	await wait(1.0)
	lean("up", false)
	check("there the left stick up climbs, also with STICK UP: DIVES", g.seats.hold > y + 5.0)
	Snd.opt.invert = false
	await tap("seat")
	await wait(0.3)
	check("the stick pressed in: back to the pilot", g.seats.at == "pilot" and g.grip() == "both")
	put("view", true)
	await wait(0.6)
	put("view", false)
	await wait(0.2)
	check("binoculars: the computer holds it", g.spy.on and q.halt)
	await tap("view")
	m.pause(true)
	await wait(0.4)
	m.screens.show_options("pause")
	m.screens.sel = m.screens.items.find("HELICOPTER")
	await wait(0.4)
	await shot("both_option")
	var before: int = Snd.opt.heli
	await tap("left")
	check("the option changes it in flight", int(Snd.opt.heli) == before - 1 and g.grip() == "both")
	m.screens.show_controls("pause")
	m.screens.sheet = 3
	await wait(0.4)
	await shot("both_page")
	await tap("no")
	await tap("no")
	Snd.opt.heli = 0
	await wait(0.4)
	check("and he flies on", not m.paused and not m.screens.up)
	_stop(500.0)
	await wait(0.3)
	check("nobody helps", not q.aid)
	lean("right", true, LOOK)
	await wait(0.35)
	lean("right", false, LOOK)
	await wait(0.3)
	var tilt := q._tilt()
	await wait(1.5)
	check("it stays leaning (%.0f deg)" % rad_to_deg(tilt), tilt > 0.2 and absf(q._tilt() - tilt) < 0.05)
	put("brake", true)
	await wait(4.0)
	put("brake", false)
	check("L1: level, and it stands (%.0f km/h)" % (p.speed * 3.6), absf(q._tilt()) < 0.05 and p.speed < 4.0)
	Snd.opt.heli = 1
	await _pulls()
	await _take("cobra")                              # down beside the runway, and off again
	g = m.game
	p = g.player
	q = p.rotor
	p.position = g.field + Vector3(36, 26, 40)
	p.vel = Vector3.ZERO
	p.face(Vector3.FORWARD)
	q.ready_in_the_air()
	q.keep = 0.0
	lean("down", true)
	for i in 150:
		await wait(0.1)
		if p.wheels:
			break
	lean("down", false)
	check("down beside the runway (%.1f m/s)" % g.touch_v, p.wheels and g.state == "fly" and g.touch_v < 5.0)
	await wait(6.0)
	check("it stays down with the lever in its middle", p.wheels)
	lean("up", true)
	await wait(4.5)
	lean("up", false)
	check("and up again", not p.wheels and p.low > 5.0)
	Snd.opt.steer = 1


## One of theirs, standing still in the air ahead, and a missile sent after it with the lock on. The look button is down from then on.
func _sent_after(far: float) -> Foe:
	var g := m.game
	alone = false
	for f in g.foes:
		if f.kind == "air" and f.side == 1:
			f.position = g.player.position + Vector3(5000, 1500, 0)
	var who: Foe = g.spawn("viper", g.player.position - g.player.att.z * far, Vector3.FORWARD)
	var had := g.rack
	g.lock = 0.0
	for i in 400:
		if not is_instance_valid(who):
			return null
		var to := g.seats.tail_dir() if g.seats.at != "pilot" else (g.aim.dir() if g.aim.on() else -g.player.att.z)
		who.position = g.player.position + to * far
		who.vel = Vector3.ZERO
		if g.lock >= 1.0 and i > 100 and g.mark == who:
			break
		await m.get_tree().process_frame
	await tap("rocket")
	check("a missile leaves", g.rack < had - 0.8 and g.strike.dart is Missile)
	put("look", true)
	await wait(0.35)
	return who


## The camera that goes with a missile or a rocket (strike.gd: sent, arrived), from a helicopter, from its gunner's seat, and from a jet.
func _goes_with() -> void:
	Snd.opt.heli = 1
	await _take("cobra", 140.0)
	var g := m.game
	var s := g.strike
	await wait(0.8)
	var y := g.player.position.y
	put("fire", true)
	await wait(0.4)
	put("fire", false)
	check("rockets are on their way", s.dart is Shot)
	lean("up", true)                                  # (still held from flying)
	put("look", true)
	await wait(0.3)
	check("B held: the camera goes with the last rocket (%.0f m from it)" % g.cam.position.distance_to(s.head), s.watching and s.with_dart and not s.by_hand and g.cam.position.distance_to(s.head) < 45.0)
	await shot("rocket_camera")
	for i in 80:
		if s.dart == null:
			break
		await wait(0.05)
	check("down it comes", s.dart == null and s.hit_age < 0.3)
	await wait(1.4)
	check("it stays and shows what it did: %s" % [s.report.map(func(r: Array) -> String: return r[0])], s.watching and g.cam.position.distance_to(s.hit_at) < 260.0 and not s.report.is_empty())
	await shot("rocket_hit")
	lean("up", false)
	await wait(0.2)
	var turn := s.turn
	if pad:
		lean("right", true)
		await wait(0.6)
		lean("right", false)
	else:
		await sight("right", 0.6)
	check("the left stick (or the mouse) takes the camera round", s.by_hand and absf(wrapf(s.turn - turn, -PI, PI)) > 0.2)
	if not pad:                                       # (pressed anew, the keys do bring it nearer)
		turn = s.far
		lean("up", true)
		await wait(0.5)
		lean("up", false)
		check("the arrow keys bring it nearer or further (%.0f m, then %.0f)" % [turn, s.far], absf(s.far - turn) > 8.0)
	put("look", false)
	await wait(0.3)
	check("let go: back behind the COBRA, which has kept its place (%.1f m)" % (g.player.position.y - y), not s.watching and g.cam.position.distance_to(g.player.position) < 110.0 and absf(g.player.position.y - y) < 6.0 and g.player.speed < 4.0 and (g.grip() == "both" or not pad))
	await wait(3.4)
	put("look", true)
	await wait(0.3)
	check("later the button only shows him the target", not s.watching)
	put("look", false)
	_stop(400.0)
	await wait(0.4)
	var who := await _sent_after(1400.0)
	check("B held: the camera goes with the missile (%.0f m)" % g.cam.position.distance_to(s.head), s.watching and s.dart is Missile and g.cam.position.distance_to(s.head) < 45.0)
	await shot("missile_camera")
	for i in 120:
		if s.dart == null:
			break
		await wait(0.05)
	await wait(0.5)
	check("and shows what it hit: %s" % [s.report.map(func(r: Array) -> String: return r[0])], s.watching and not s.report.is_empty() and "VIPER" in str(s.report[0][0]).to_upper())
	await shot("missile_hit")
	put("look", false)
	await wait(0.4)
	_stop(400.0)
	await tap("flap_up" if pad else "seat")           # (by keys that is another one, and the tap below would have put him there instead of back)
	await wait(0.6)
	check("at the gun", g.seats.at == "chin")
	who = await _sent_after(1200.0)
	check("from the gunner's seat, too", s.watching and s.with_dart and g.cam.position.distance_to(s.head) < 45.0)
	for i in 120:
		if s.dart == null:
			break
		await wait(0.05)
	await wait(0.4)
	put("look", false)
	await wait(0.4)
	check("and back at the gun", g.seats.at == "chin" and not s.watching)
	await tap("seat")
	for how: int in [3, 1]:                           # a jet, by the circle and by the stick
		Snd.opt.steer = how
		await _take("merlin", 1500.0)
		g = m.game
		s = g.strike
		y = g.player.position.y
		who = await _sent_after(1500.0)
		check("a jet, %s: the camera goes with its missile (%.0f m)" % [["", "assisted", "", "AIM"][how], g.cam.position.distance_to(s.head)], s.watching and s.dart is Missile and g.cam.position.distance_to(s.head) < 45.0)
		for i in 120:
			if s.dart == null:
				break
			await wait(0.05)
		await wait(1.5)
		check("what it hit: %s" % [s.report.map(func(r: Array) -> String: return r[0])], s.watching and not s.report.is_empty())
		check("the jet flew on by itself", g.state == "fly" and absf(g.player.position.y - y) < 200.0)
		await shot("jet_missile_hit")
		put("look", false)
		await wait(0.3)
		check("let go: back in the plane", not s.watching and g.cam.position.distance_to(g.player.position) < 140.0)
		var r := g.rack
		await tap("rocket")                           # at nobody
		put("look", true)
		await wait(0.4)
		check("one at nobody can be followed, too", g.rack < r and s.watching and s.with_dart)
		for i in 180:
			if s.dart == null:
				break
			await wait(0.05)
		await wait(0.3)
		check("until it has burnt out: %s" % [s.report.map(func(q: Array) -> String: return q[0])], s.dart == null and not s.report.is_empty())
		put("look", false)
		await wait(0.3)
	for i in 6:                                       # a bomb, while a missile is still on its way: the picture belongs to the bomb
		if g.arm == "bomb":
			break
		await tap("swap")
	_put_up(g.player, 180.0)
	g.player.position.y = maxf(World.solid_y(g.player.position.x, g.player.position.z), 0.0) + 700.0
	await wait(0.2)
	g.arm = "missile"
	await tap("rocket")
	g.arm = "bomb"
	await tap("rocket")
	check("a missile and then a bomb are on their way", s.dart != null and s.drops.size() > 0)
	put("look", true)
	await wait(0.5)
	check("the camera goes with the bomb", s.watching and not s.with_dart and s.eye != null)
	for i in 200:
		if s.dart == null:
			break
		await wait(0.05)
	await wait(0.2)
	check("the missile has burnt out, and the picture is still the bomb's", s.dart == null and s.watching and (s.eye != null or s.hit_kind in Bomb.KINDS))
	for i in 200:
		if s.drops.is_empty():
			break
		await wait(0.05)
	await wait(0.4)
	check("and shows where it came down", s.watching and s.hit_kind in Bomb.KINDS and s.hit_age < 3.0)
	put("look", false)
	await wait(0.3)
	Snd.opt.steer = 1
	alone = true


## The same with the lift on the triggers: everything else has to find another place.
func _pulls() -> void:
	Snd.opt.pull = true
	var g := m.game
	var p := g.player
	var q := p.rotor
	_stop(300.0)
	await wait(0.4)
	var y := p.position.y
	var had := g.pods.left()
	put("fire", true)                                 # (R2)
	await wait(1.2)
	put("fire", false)
	check("lift on the triggers: R2 is up, and fires nothing", p.position.y > y + 5.0 and g.pods.left() == had)
	await wait(2.2)
	y = p.position.y
	put("zoom", true)                                 # (L2)
	await wait(1.2)
	put("zoom", false)
	check("L2 is down, and zooms nothing", p.position.y < y - 4.0 and g.aim.zoom < 0.05)
	await wait(1.5)
	y = p.position.y
	var f := q.ahead()
	left_now = Vector2(0.75, -0.65)
	await wait(0.8)
	left_now = Vector2.ZERO
	check("the left stick is only the tail", f.cross(q.ahead()).y < -0.2 and absf(p.position.y - y) < 1.0)
	put("rocket", true)                               # (R1)
	await wait(0.5)
	put("rocket", false)
	check("R1: rockets, no missile", g.pods.left() < had and g.rack == float(g.plane.rack))
	put("less", true)                                 # (L1)
	await wait(0.4)
	check("L1: zoom", g.aim.zoom > 0.9 and q.fine < 0.6)
	put("less", false)
	await sight("up", 2.5)
	put("seat", true)
	await wait(4.0)
	check("L3 held: it stops, and he stays in his seat (%.0f km/h)" % (p.speed * 3.6), p.speed < 4.0 and g.seats.at == "pilot")
	put("seat", false)
	var v := g.view
	await tap("stick")
	check("R3: the next view", g.view != v)
	g.set_view("chase")
	await wait(1.0)
	put("stick", true)
	await wait(0.6)
	put("stick", false)
	await wait(0.2)
	check("R3 held: binoculars", g.spy.on)
	await tap("stick")
	check("... and away again", not g.spy.on)
	v = g.view
	var said := g.feed.size()
	var rack := g.rack
	await tap("view")
	check("Y: the missile, not the view", g.view == v and (g.rack < rack or g.feed.size() >= said))
	Snd.opt.pull = false


## In the air, standing still, nobody about.
func _take(id: String, high := 300.0) -> void:
	m.save.plane = id
	m.game.plane = Planes.find(id)
	m.fly(-1)
	await wait(1.8)
	var g := m.game
	g.skill = 0.0
	g.safe = 9999.0
	alone = true
	if g.player.rotor:
		_stop(high)
	else:
		_put_up(g.player, 118.0)
		g.player.position.y = maxf(World.solid_y(g.player.position.x, g.player.position.z), 0.0) + high


func _stop(high: float) -> void:
	var p := m.game.player
	p.position = m.game.field + Vector3(700, 0, 0)
	p.position.y = maxf(World.solid_y(p.position.x, p.position.z), 0.0) + high
	p.face(Vector3.FORWARD)
	p.speed = 0.0
	p.vel = Vector3.ZERO
	if p.rotor:
		p.rotor.ready_in_the_air()
		p.rotor.keep = 0.0
		p.lever = p.rotor.level_lever() if p.bare else Rotor.REST


func _cobra_helped() -> void:
	Snd.opt.steer = 1
	m.screens.show_hangar(-1)
	await wait(0.4)
	for i in m.screens.fleet.size():
		if m.game.plane.id == "cobra":
			break
		await tap("right")
	check("the COBRA stands in the hangar", m.game.plane.id == "cobra" and m.screens.page == "hangar")
	await wait(0.6)
	await shot("hangar_cobra")
	await tap("no")
	await _take("cobra")
	var g := m.game
	var p := g.player
	await wait(1.0)
	var at := p.position
	await wait(4.0)
	check("assisted, hands off: it stands in the air (%.1f m in 4 s)" % at.distance_to(p.position), at.distance_to(p.position) < 8.0)
	await shot("cobra_stands")
	put("boost", true)
	await wait(2.0)
	put("boost", false)
	check("more: up (%.1f m in 2 s)" % (p.position.y - at.y), p.position.y > at.y + 4.0)
	await wait(1.6)
	check("let go: it keeps that height", absf(p.vel.y) < 0.8)
	at = p.position
	put("less", true)
	await wait(2.0)
	put("less", false)
	check("less: down", p.position.y < at.y - 5.0)
	await wait(1.2)
	var f := p.rotor.ahead()
	if pad:
		await sight("right", 1.0)
	else:
		put("rud_right", true)
		await wait(1.0)
		put("rud_right", false)
	check("the pedals turn it on the spot", f.cross(p.rotor.ahead()).y < -0.4 and p.speed < 6.0)
	lean("down" if not Snd.opt.invert else "up", true)
	await wait(4.0)
	check("nose down: forward (%.0f km/h)" % (p.speed * 3.6), p.rotor.flat_speed() > 12.0)
	await wait(2.0)
	lean("down" if not Snd.opt.invert else "up", false)
	await wait(0.6)
	var v := p.rotor.flat_speed()
	await wait(2.0)
	check("let go: it keeps that speed (%.0f, then %.0f km/h)" % [v * 3.6, p.rotor.flat_speed() * 3.6], v > 14.0 and absf(p.rotor.flat_speed() - v) < 5.0)
	if pad:                                           # (there the left bumper is "down")
		lean("up" if not Snd.opt.invert else "down", true)
		await wait(4.5)
		lean("up" if not Snd.opt.invert else "down", false)
		await wait(2.5)
	else:
		put("brake", true)
		await wait(6.0)
		put("brake", false)
	check("%s stops it (%.0f km/h)" % ["the nose up" if pad else "the brake", p.speed * 3.6], p.speed < 7.0)
	Snd.opt.steer = 0
	_stop(300.0)
	await wait(0.5)
	f = p.rotor.ahead()
	lean("right", true)
	await wait(1.0)
	lean("right", false)
	check("simple: the stick turns it", f.cross(p.rotor.ahead()).y < -0.3)
	at = p.position
	lean("up", true)
	await wait(1.6)
	lean("up", false)
	check("and makes it climb (%.1f m in 1.6 s)" % (p.position.y - at.y), p.position.y > at.y + 2.5)
	put("boost", true)
	await wait(5.0)
	check("the throttle is how fast (%.0f km/h)" % (p.speed * 3.6), p.rotor.flat_speed() > 13.0)
	put("boost", false)
	await wait(9.0)
	check("let go: it stops and stands", p.speed < 6.0)
	Snd.opt.steer = 1


func _cobra_arms() -> void:
	var g := m.game
	_stop(140.0)
	await wait(0.6)
	var n := g.pods.left()
	check("38 rockets, and the ring shows where they would go", n == 38 and not g.pods.ring.is_empty())
	put("fire", true)
	await wait(0.7)
	await shot("cobra_rockets")
	put("fire", false)
	check("the trigger lets go of them one after another", g.pods.left() < n - 2 and g.pods.left() > n - 9)
	await tap("swap")
	check("the gunner holds his fire", g.crew.hold)
	await tap("swap_back")
	check("and fires at will again", not g.crew.hold)
	await _missile("from the front seat")
	await tap("seat")
	await wait(0.7)
	check("into the gunner's seat under the nose", g.seats.at == "chin" and g.grip() == "gun")
	await shot("cobra_gunner")
	var y := g.seats.yaw
	await sight("left", 0.5)
	check("the turret turns", wrapf(g.seats.yaw - y, -PI, PI) > 0.1)
	var up := g.player.position.y
	var f := g.fired
	put("fire", true)
	await wait(0.6)
	put("fire", false)
	check("it fires", g.fired > f + 4)
	put("zoom", true)
	await wait(0.8)
	check("the sight goes close", g.cam.fov < 14.0)
	await shot("cobra_gunner_close")
	put("zoom", false)
	await _missile("from the gunner's seat")
	await wait(1.0)
	check("meanwhile it hovers by itself", g.player.speed < 6.0 and absf(g.player.position.y - up) < 12.0)
	lean("right", true)
	var way := g.player.rotor.ahead()
	await wait(1.2)
	lean("right", false)
	check("and the stick still turns it", way.cross(g.player.rotor.ahead()).y < -0.15)
	await tap("seat")
	await wait(0.5)
	check("and back to the pilot", g.seats.at == "pilot" and g.player.body.visible)


## Holds one of their fighters in front of the sight until it is locked, and fires.
func _missile(from: String) -> void:
	var g := m.game
	alone = false
	var who: Foe = null
	for f in g.foes:
		if f.kind == "air" and f.side == 1 and f.alive():
			who = f
	if who == null:
		who = g.spawn("viper", g.player.position + Vector3(0, 20, -700), Vector3.FORWARD)
	var had := g.rack
	g.lock = 0.0
	for i in 240:
		if not is_instance_valid(who):
			who = g.spawn("viper", g.player.position + Vector3(0, 20, -700), Vector3.FORWARD)
		var to := g.seats.tail_dir() if g.seats.at != "pilot" else (g.aim.dir() if g.aim.on() else -g.player.att.z)
		who.position = g.player.position + to * 700.0
		who.vel = Vector3.ZERO
		if g.lock >= 1.0 and i > 100:
			break
		await m.get_tree().process_frame
	await tap("rocket")
	check("a missile leaves %s" % from, g.rack < had - 0.8)
	if is_instance_valid(who):
		who.position += Vector3(6000, 1500, 0)
	alone = true


func _cobra_circle() -> void:
	Snd.opt.steer = 3
	await _take("cobra")
	var g := m.game
	var p := g.player
	await wait(0.6)
	g.aim.reset()
	await wait(1.0)
	var at := p.position
	await wait(3.0)
	check("AIM, the circle level: it stands (%.1f m in 3 s)" % at.distance_to(p.position), at.distance_to(p.position) < 8.0)
	await sight("down", 0.35)
	await wait(4.5)
	check("the circle low: forward (%.0f km/h, circle %.0f degrees)" % [p.speed * 3.6, rad_to_deg(g.aim.pitch)], p.rotor.flat_speed() > 15.0)
	await shot("cobra_aim")
	put("zoom", true)
	await wait(0.4)
	var v := p.rotor.flat_speed()
	await wait(2.0)
	check("while he zooms in it keeps its speed", p.rotor.steady and absf(p.rotor.flat_speed() - v) < 7.0)
	put("zoom", false)
	at = p.position
	if pad:
		lean("up", true)
	else:
		put("boost", true)
	await wait(2.4)
	if pad:
		lean("up", false)
	else:
		put("boost", false)
	check("more engine: up", p.position.y > at.y + 6.0)
	var f := p.rotor.ahead()
	await sight("right", 0.5)
	await wait(2.0)
	check("it turns to the circle", f.cross(p.rotor.ahead()).y < -0.2)
	if not pad:
		_stop(300.0)
		g.aim.reset()
		await wait(0.5)
		lean("up", true)
		await wait(3.5)
		lean("up", false)
		check("W is how fast, whatever the circle does", p.rotor.flat_speed() > 12.0)
	_stop(300.0)
	g.aim.reset()
	await wait(0.6)
	var aside := p.rotor.ahead().cross(Vector3.UP)
	at = p.position
	lean("right", true)
	await wait(2.5)
	lean("right", false)
	check("sideways it slides", (p.position - at).dot(aside) > 5.0)


## Full real: the lever stays where it is, and nobody helps.
func _cobra_alone() -> void:
	Snd.opt.steer = 2
	var p := m.game.player
	_stop(500.0)
	await wait(0.4)
	var was := p.lever
	put("boost", true)
	await wait(0.4)
	put("boost", false)
	await wait(0.5)
	check("full real: the lever stays where he puts it (%.2f, before %.2f)" % [p.lever, was], p.bare and p.lever > was + 0.1)
	await wait(0.8)
	check("and up it goes (%.1f m/s)" % p.vel.y, p.vel.y > 1.0)
	_stop(500.0)
	await wait(0.2)
	lean("down" if not Snd.opt.invert else "up", true)
	await wait(0.6)
	lean("down" if not Snd.opt.invert else "up", false)
	check("the stick tips its nose down", p.att.z.y > 0.05)
	Snd.opt.steer = 1


## Beside the runway, on its skids; the ground crew; and off again.
func _cobra_lands() -> void:
	await _take("cobra")
	var g := m.game
	var p := g.player
	p.position = g.field + Vector3(36, 26, 40)
	p.vel = Vector3.ZERO
	p.speed = 0.0
	p.face(Vector3.FORWARD)
	p.rotor.ready_in_the_air()
	p.rotor.keep = 0.0
	g.hull = 60.0
	g.load_now["rocket"] = 5
	for i in 200:
		put("less", p.low > 9.0 or p.vel.y > -1.5)
		await wait(0.1)
		if p.wheels:
			break
	put("less", false)
	check("down beside the runway (%.1f m/s)" % g.touch_v, p.wheels and g.state == "fly" and g.touch_v < 5.0)
	await shot("cobra_down")
	await wait(6.0)
	check("repaired, and new rockets", g.hull > 90.0 and g.pods.left() == 38)
	put("boost", true)
	await wait(4.5)
	put("boost", false)
	check("and up again", not p.wheels and p.low > 5.0)
	await wait(1.4)


func _doors() -> void:
	Snd.opt.steer = 1
	await _take("heron", 120.0)
	var g := m.game
	await wait(0.8)
	await shot("heron")
	for id: String in ["left", "right"]:
		await tap("seat")
		await wait(0.7)
		var way := g.seats.tail_dir()
		var side := g.player.att.x * (1.0 if id == "right" else -1.0)
		check("HERON, at the door on the %s: he looks out that way" % id, g.seats.at == id and way.dot(side) > 0.8)
		var y := g.seats.yaw
		await sight("left", 0.3)
		check("the gun turns", wrapf(g.seats.yaw - y, -PI, PI) > 0.08)
		var f := g.fired
		put("fire", true)
		await wait(0.5)
		await shot("heron_" + id)
		put("fire", false)
		check("and fires", g.fired > f + 5)
	await tap("seat")
	await wait(0.4)
	check("and back to the pilot", g.seats.at == "pilot")


func _up_now(secs: float) -> void:
	if g_hovers():
		lean("up", true)
	else:
		put("boost", true)
	await wait(secs)
	if g_hovers():
		lean("up", false)
	else:
		put("boost", false)


func g_hovers() -> bool:
	return m.game.hovers()


func _tilts() -> void:
	await _take("osprey", 420.0)
	var g := m.game
	var p := g.player
	await tap("flap_down")
	check("OSPREY: one tap, and the computer turns the rotors up", p.hop == 1)
	for i in 300:
		await wait(0.1)
		if p.speed < 4.0 and p.nozzle > 0.9:
			break
	await wait(2.0)
	check("it stands in the air (%.1f m/s)" % p.speed, p.speed < 5.0 and p.hover > 0.9)
	await shot("osprey_stands")
	var at := p.position
	await _up_now(1.6)
	await wait(1.0)
	check("up", p.position.y > at.y + 5.0)
	for id: String in ["belly", "tail"]:
		await tap("seat")
		await wait(0.6)
		check("into the seat: %s" % id, g.seats.at == id)
		var f := g.fired
		put("fire", true)
		await wait(0.5)
		await shot("osprey_" + id)
		put("fire", false)
		check("its guns fire", g.fired > f + 5)
	await tap("seat")
	await wait(0.4)
	check("and to the pilot", g.seats.at == "pilot")
	await tap("fire")
	check("the trigger: hold fire", g.crew.hold)
	await tap("fire")
	check("and fire at will", not g.crew.hold)
	var had := g.bombs
	await _up_now(1.0)
	await wait(1.0)
	at = p.position
	await tap("flap_up")
	check("one tap: off again", p.hop == 2)
	await wait(2.5)
	await shot("osprey_turns")
	for i in 200:
		await wait(0.1)
		if p.hop == 0:
			break
	check("and it has not sunk (%.0f m)" % (p.position.y - at.y), p.position.y > at.y - 15.0)
	await wait(4.0)
	check("rotors forward: a plane (%.0f km/h)" % (p.speed * 3.6), p.nozzle < 0.05 and p.speed > 70.0 and g.state == "fly")
	await shot("osprey_flies")
	for i in 3:
		if String(g.kind) == "iron" and g.arm == "bomb":
			break
		await tap("swap")
	await tap("rocket", 0.05)
	await wait(0.3)
	check("and it drops a bomb", g.bombs == had - 1)
