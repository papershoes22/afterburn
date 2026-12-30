extends RefCounted
## The control test's part about the small shuttle (kit_x37b.gd): every button of its mission from the launch to the runway, in all four ways of steering, what
## happens when it is lost, and the results. (How well it can be flown home: look_shuttle.tscn.)

var k: RefCounted                 # keys.gd
var g: Game
var s: Kit


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.steer = 1
	await _launch()
	await _up_there()
	await _theirs()
	await _as_he_flies_it()
	await _brakes()
	await _down()
	for way in 4:
		await _glides(way)
	await _lost()
	await _results()
	await _in_the_war()
	Snd.opt.steer = 1
	Snd.opt.invert = false


## The story goes on from this step, and its waiting is over.
func _to(what: String, t := 0.0) -> void:
	s._on_to(what)
	g.step_t = t
	g.radio.clear()


func _launch() -> void:
	var which := 0
	while Sorties.LIST[which].id != "shuttle":
		which += 1
	var page: Screens = k.m.screens
	k.m.title(func() -> void: page.show_sorties(which))
	await k.wait(1.8)
	k.check("it stands in the list of THE WAR", page.page == "sorties" and page.items[page.sel] == "ONCE ROUND THE EARTH")
	await k.shot("list")
	k.m.title(func() -> void: page.show_hangar(which))
	await k.wait(1.8)
	k.check("the shuttle's mission has only the shuttle", page.page == "hangar" and page.fleet.size() == 1 and k.m.game.plane.id == "x37b")
	k.check("and no other mission has it", not Planes.fleet([]).any(func(p: Dictionary) -> bool: return p.id == "x37b"))
	await k.shot("hangar_x37b")
	await k.tap("ok")
	await k.wait(2.2)
	g = k.m.game
	s = g.kit
	var r := g.trident
	k.check("it stands on TRIDENT, whole (%d m up)" % int(g.player.body.global_position.y), s.act == "ride" and r.act == "base" and r.rides and g.player.moving.size() == 8 and g.player.body.global_position.y > 75.0)
	k.check("its bay is shut and its panel folded", g.player.doors < 0.01 and s.sail < 0.01)
	await k.shot("on_trident")
	await k.tap("rocket")
	k.check("the bomb button lights the rocket", r.lit_t >= 0.0)
	await k.wait(3.6)
	k.check("three seconds later it flies", r.act == "climb" and g.player.vel.y > 0.0)
	Snd.deaf = false                                  # (nobody hears it here either: how loud would it be?)
	await k.wait(1.2)
	k.check("one hears it (%d dB)" % int(_loud("burner")), _loud("burner") > -14.0)
	Snd.deaf = true
	r.t = 20.0
	r.off = Vector2.ZERO
	k.lean("right", true)
	await k.wait(0.8)
	k.lean("right", false)
	k.check("right moves the dot to the right", r.off.x > 0.15)
	r.t = Trident.CLIMB_S + 0.5
	g.player.position.y = 38000.0
	await k.wait(0.8)
	await k.tap("rocket")
	k.check("the bomb button drops the boosters", r.act == "apart" and r.dropped)
	await k.wait(1.0)
	await k.shot("boosters_off")
	g.step_t = 60.0
	await k.wait(0.5)


func _loud(what: String) -> float:
	return (Snd.me.loops[what] as AudioStreamPlayer).volume_db if Snd.me.loops.has(what) else -99.0


func _up_there() -> void:
	var p := g.player
	k.check("then it is in orbit, with the last piece of the rocket behind it", s.act == "orbit" and s.held and not g.trident.has() and p.position.y > 130000.0 and p.body.position == Vector3.ZERO)
	k.check("the stick and the throttle are its own there", g.by_itself() and g.grip() == "stick" and s.panel())
	_to("off")
	await k.wait(0.2)
	await k.tap("rocket")
	k.check("the bomb button lets go of the rocket", not s.held)
	await k.wait(1.5)
	k.check("which stays behind (%.1f m)" % s.stage_at.distance_to(s.off), s.stage_at.distance_to(s.off) > 8.0)
	_to("open")
	await k.tap("seat")
	k.check("the seat button opens the bay", s.open)
	await k.wait(4.2)
	k.check("open it is (%d%%), and the panel unfolds" % int(p.doors * 100.0), p.doors > 0.95 and s.sail > 0.05)
	await k.wait(3.0)
	await k.shot("bay_open")
	Snd.opt.steer = 3
	await k.wait(0.2)
	k.check("no circle out there, also for those who fly by it", not g.aim.on() and g.grip() == "stick")
	Snd.opt.steer = 1
	await k.tap("gear" if k.pad else "map", 0.6)
	await k.wait(0.3)
	k.check("the big map opens", k.m.screens.page == "map" and k.m.screens.up)
	await k.shot("map")
	await k.tap("no")
	await k.wait(0.4)
	k.check("and shuts, and it flies on", not k.m.screens.up and s.act == "orbit")
	s.open = false
	p.doors = 0.0
	_to("drop")
	await k.tap("rocket")
	k.check("with the bay shut nothing gets out", s.gone_t < 0.0)
	s.open = true
	p.doors = 1.0
	await k.tap("rocket")
	k.check("the bomb button lets the satellite go", s.gone_t >= 0.0 and s.sent)
	await k.wait(4.0)
	k.check("it floats out (%.1f m)" % s.cargo_at.distance_to(s.off), s.cargo_at.distance_to(s.off) > 4.0)
	await k.shot("satellite_out")
	var was: float = s.at
	await k.wait(1.0)
	var slow: float = s.at - was
	await k.tap("roll")
	k.check("the roll button makes the time run", s.quick)
	await k.wait(1.6)
	was = s.at
	await k.wait(1.0)
	k.check("%d times as fast" % roundi((s.at - was) / maxf(slow, 0.000001)), s.at - was > slow * 40.0)
	await k.shot("time_runs")
	await k.tap("roll")
	await k.wait(1.6)
	k.check("and as usual again (x%.1f)" % s.pace, not s.quick and s.pace < 3.0)
	for up_dives: bool in [false, true]:
		Snd.opt.invert = up_dives
		s.spun = Vector2.ZERO
		p.att = s.goal
		k.lean("up", true)
		await k.wait(0.8)
		k.lean("up", false)
		k.check("the stick up lifts the nose, whatever STICK UP says (%.2f)" % -p.att.z.y, -p.att.z.y > 0.05)
	Snd.opt.invert = false
	k.lean("right", true)
	await k.wait(0.8)
	k.lean("right", false)
	k.check("right leans it to the right", p.att.x.y < -0.05)
	await k.wait(7.0)
	k.check("let go: it lays itself straight again", p.att.y.y > 0.97)
	k.m.pause(true)
	was = s.at
	await k.wait(0.6)
	k.check("paused, nothing moves", is_equal_approx(s.at, was))
	k.m.pause(false)
	await k.wait(0.4)
	await k.tap("view")
	await k.wait(1.2)
	k.check("the next view is the camera in its nose", g.view == "cockpit" and s.rig("cockpit").is_empty() and not s.rig("chase").is_empty())
	await k.shot("desk")
	await k.tap("view")
	await k.wait(1.2)
	await k.shot("from_above")
	await k.tap("view")
	await k.wait(1.0)
	k.check("and once round: from outside", g.view == "chase")


func _theirs() -> void:
	for way in 3:
		Snd.opt.steer = [1, 2, 3][way]
		_to("meet")
		await k.wait(0.3)
		s.drift = Vector3.ZERO
		var far: float = s.off.distance_to(s.spy_at)
		k.put("boost", true)
		await k.wait(2.0)
		k.put("boost", false)
		var fast: float = s.drift.length()
		k.check("%s: the throttle brings it nearer (%.0f m, %.1f m/s)" % [["assisted", "full real", "circle"][way], far - s.off.distance_to(s.spy_at), fast], s.off.distance_to(s.spy_at) < far - 2.0)
		await k.wait(2.5)
		k.check("let go: %s (%.1f m/s)" % ["it stops" if way != 1 else "nobody stops it", s.drift.length()], s.drift.length() < 0.6 if way != 1 else s.drift.length() > fast * 0.8)
		var on: Vector3 = (s.spy_at - s.off).normalized().cross(Vector3.UP)
		s.drift = Vector3.ZERO
		k.lean("right", true)
		await k.wait(1.2)
		k.lean("right", false)
		k.check("right moves it to the right", s.drift.dot(on) > 0.8)
		k.put("less", true)
		await k.wait(1.6)
		k.put("less", false)
		k.check("and less engine backwards", s.drift.dot(s.spy_at - s.off) < 0.0)
	await k.shot("their_satellite")
	Snd.opt.steer = 1
	_to("look")
	s.off = s.spy_at + (s.off - s.spy_at).normalized() * 31.0
	s.drift = Vector3.ZERO
	await k.wait(5.2)
	await k.shot("pictures")
	k.check("near and still, it takes its three pictures", s.pictures == 3)


## The story as it goes by itself from the moment it hangs on the rocket, with nothing but buttons, in every way of steering and view: does every button that could be
## "more engine" do something when it says FLY UP TO THEIR SATELLITE?
func _as_he_flies_it() -> void:
	for q: Array in [[2, true, "chase"], [0, true, "chase"], [3, false, "cockpit"], [1, false, "top"]]:
		Snd.opt.steer = q[0]
		Snd.opt.invert = q[1]
		var way: String = "%s, %s" % [["simple", "assisted", "full real", "circle"][q[0]], q[2]]
		_to("orbit")
		await k.wait(4.5)
		await k.tap("rocket")
		for i in 100:
			await k.wait(0.1)
			if g.goal_text == "OPEN THE BAY":
				break
		await k.wait(0.5)
		await k.tap("seat")
		for i in 200:
			await k.wait(0.1)
			if g.goal_text == "LET THE SATELLITE GO":
				break
		await k.wait(0.5)
		await k.tap("rocket")
		for i in 400:
			await k.wait(0.1)
			if g.goal_text == "ONCE ROUND THE EARTH":
				break
		await k.wait(1.0)
		for i in 3:
			if g.view != q[2]:
				await k.tap("view")
				await k.wait(0.8)
		k.put("boost", true)
		await k.wait(0.3)
		k.put("boost", false)
		k.check("%s: more engine with nobody there: it says what there is to do (%s)" % [way, g.hint], g.hint == "kit_x37b_time" and g.hint_t > 6.0 and g.feed.any(func(l: Array) -> bool: return str(l[0]).begins_with("NOTHING TO FLY TO")))
		await k.tap("roll")
		for i in 600:
			await k.wait(0.1)
			if g.goal_text == "FLY UP TO THEIR SATELLITE":
				break
		k.check("%s: %s (%s, x%.1f)" % [way, g.goal_text, g.view, s.pace], g.goal_text == "FLY UP TO THEIR SATELLITE")
		await k.wait(0.3)
		await k.shot("fly_up_%d" % q[0])
		for what: String in ["boost", "fire"]:
			s.drift = Vector3.ZERO
			var far: float = s.off.distance_to(s.spy_at)
			k.put(what, true)
			await k.wait(3.0)
			var now: float = s.off.distance_to(s.spy_at)
			await k.shot("fly_up_%d_%s" % [q[0], what])
			k.put(what, false)
			k.check("%s: %s brings it nearer (%.0f m in 3 s, now %.1f m/s, more %.1f)" % [way, what, far - now, s.drift.length(), g.pad.more], far - now > 15.0)
			await k.wait(0.4)
	g.set_view("chase")
	Snd.opt.steer = 1
	Snd.opt.invert = false


func _brakes() -> void:
	_to("shut")
	k.check("the bay is still open", g.player.doors > 0.9)
	await k.tap("seat")
	await k.wait(8.0)
	k.check("the seat button shuts it, after the panel is in", not s.open and g.player.doors < 0.02 and s.sail < 0.01)
	s.at = 1.0 - (s.BRAKE_AT + 1500.0) / s.ROUND_KM
	_to("turn")
	await k.wait(5.0)
	k.check("a computer turns its tail forward", g.player.att.z.x > 0.94)
	k.check("and slows the time down as it comes near (x%.0f, %d km)" % [s.pace, int(s.miss())], s.pace < 30.0 and s.miss() < 0.0 and s.miss() > -1500.0)
	await k.shot("wait_for_it")
	s.at = 1.0 - (s.BRAKE_AT + 40.0) / s.ROUND_KM
	s.pace = 1.0
	k.put("rocket", true)
	await k.wait(3.0)
	k.check("held, the bomb button brakes (%d%%)" % int(s.burnt * 100.0), s.burns and s.burnt > 0.2 and s.miss() > 1000.0)
	await k.shot("burning")
	await k.wait(6.0)
	k.put("rocket", false)
	k.check("eight seconds, and it comes down on Haven (%d km)" % int(s.miss()), s.burnt >= 1.0 and absf(s.miss()) < s.ON_IT)
	s.act = "brake"
	s.burnt = 0.0
	s.idle_t = 0.0
	s.at = 1.0 - (s.BRAKE_AT - 1400.0) / s.ROUND_KM
	g.step_i = g.steps.size() - 1
	g.goal_text = ""
	await k.wait(0.3)
	k.check("too late, and it goes round once more", s.rounds == 1 and s.at < 0.0)


func _down() -> void:
	for way in 4:
		Snd.opt.steer = way
		s.burnt = 1.0
		s.miss_from = 0.0
		_to("fire")
		await k.wait(0.2)
		s.t = 40.0
		s.v = 6000.0
		s.skin = 1300.0
		s.to_go = s._read(s.far_of, s.v) - s._spare(s.v)
		await k.wait(0.3)
		k.lean("right", true)
		await k.wait(1.2)
		k.lean("right", false)
		var leans: float = s.lean
		k.check("%s: right leans it to the right (%.0f degrees)" % [["simple", "assisted", "full real", "circle"][way], leans], leans > 25.0 and g.player.att.x.y < -0.2)
		await k.wait(1.6)
		k.check("let go: %s (%.0f)" % ["it lies flat again" if way != 2 else "it stays", s.lean], absf(s.lean) < 8.0 if way != 2 else s.lean > leans - 6.0)
		s.lean = 0.0
		s.dev = 0.0
		k.lean("up", true)
		await k.wait(1.4)
		k.lean("up", false)
		k.check("up lifts the nose and the dot (%.1f km, %.0f degrees)" % [s.dev, s.tilt], s.dev > 0.6 and s.tilt > s.NOSE + 4.0)
		if way == 1:
			await k.shot("coming_down")
			Snd.deaf = false
			await k.wait(0.8)
			k.check("the air roars (%d dB)" % int(_loud("burner")), _loud("burner") > -25.0)
			Snd.deaf = true
	var hull := g.hull
	s.v = 6000.0
	s.dev = -9.0
	s.skin = 1690.0
	await k.wait(1.0)
	k.check("too deep it burns (%d of %d left)" % [int(g.hull), int(hull)], g.hull < hull)
	g.hull = float(g.plane.hull)
	s.dev = 0.0
	s.skin = 1300.0
	await k.tap("seat")
	k.check("nobody opens the bay in the fire", not s.open)
	g.player.doors = 1.0
	s.sail = 0.0
	hull = g.hull
	s.open = true
	await k.wait(0.8)
	k.check("open all the same, the heat comes in", g.hull < hull)
	await k.tap("seat")
	k.check("and the button shuts it", not s.open)
	g.hull = float(g.plane.hull)


func _glides(way: int) -> void:
	var name_of: String = ["simple", "assisted", "full real", "circle"][way]
	Snd.opt.steer = way
	s._start_glide(true)
	_to("home")
	g.goal_text = ""
	await k.wait(0.5)
	var p := g.player
	k.check("%s: now it is a glider (%d m up, %d m/s), and there are gates" % [name_of, int(p.position.y), int(p.speed)], s.act == "glide" and not g.by_itself() and s.path.size() > 20 and p.lit == 0)
	k.check("the first ones are where it is (%d m off)" % int(s.over_path()), absf(s.over_path()) < 900.0)
	var y := p.position.y
	p.position = g.field + Vector3(0, 900, 5000.0 * (1.0 if g.way_in >= 0.0 else -1.0))
	p.speed = 125.0
	p.face(Vector3(0, -0.12, -1.0 if g.way_in >= 0.0 else 1.0).normalized())
	p.vel = -p.att.z * p.speed
	g.aim.reset()
	await k.wait(0.5)
	var from := -p.att.z
	if way == 3:
		await k.sight("right", 0.7)
	else:
		k.lean("right", true)
		await k.wait(0.9)
		k.lean("right", false)
	await k.wait(0.6)
	k.check("%s: right turns it to the right (%.0f degrees)" % [name_of, rad_to_deg(from.signed_angle_to(-p.att.z, Vector3.DOWN))], from.signed_angle_to(-p.att.z, Vector3.DOWN) > 0.02 or p.att.x.y < -0.2)
	y = p.speed
	var stop := "brake" if way == 3 or not k.pad else "less"      # (on a pad they are the same button: L1)
	k.put(stop, true)
	await k.wait(1.2)
	k.check("the air brake is out", p.brake)
	k.put(stop, false)
	await k.tap("flap_down")
	k.check("it has no flaps", p.notch == 0)
	await k.tap("gear")
	k.check("the wheels come out", p.gear_out)
	await k.tap("seat")
	k.check("the bay stays shut in the air", not s.open)
	k.put("boost", true)
	await k.wait(0.5)
	k.put("boost", false)
	k.check("no engine, whatever he does", p.lit == 0 and p.thrust < 0.01)
	if way == 1:
		await k.shot("gates")
	g.safe = 9999.0
	p.position = g.field + Vector3(0, p.leg + 6.0, 330.0 * (1.0 if g.way_in >= 0.0 else -1.0))
	p.gear = 1.0
	p.gear_out = true
	p.speed = 74.0
	p.face(Vector3(0, -0.02, -1.0 if g.way_in >= 0.0 else 1.0).normalized())
	p.vel = -p.att.z * 74.0 + Vector3.DOWN * 1.0
	g.aim.reset()
	await k.wait(2.4)
	k.check("it touches down (%.1f m/s)" % g.touch_v, p.wheels and g.state == "fly")
	await k.tap("gear")
	k.check("the parachute is out", p.para)
	k.put(stop, true)
	await k.wait(6.5)
	k.put(stop, false)
	k.check("%s: it stands, and it is home" % name_of, p.speed < 1.0 and s.home)
	if way == 1:
		await k.shot("home")


func _lost() -> void:
	g.state = "fly"
	g.jets = 3
	s._start_glide(true)
	_to("home")
	g.safe = 0.0
	await k.wait(0.3)
	g._smash(g.player.position, false, "test")
	await k.wait(5.4)
	k.check("lost on the last bit: that once more", g.state == "fly" and s.act == "glide" and g.player.position.y > 15000.0 and g.jets == 2)
	s.burnt = 1.0
	s.miss_from = 0.0
	_to("fire")
	await k.wait(0.3)
	g._smash(g.player.position, false, "test")
	k.check("nobody says anything about a pilot", g.saying.get("text", "") == Sorties.LINES.ky[1] or g.radio.has("ky"))
	await k.wait(5.4)
	k.check("lost in the fire: once more from before the engine", g.state == "fly" and s.act == "brake" and s.burnt == 0.0 and s.miss() < 0.0 and g.jets == 1)
	await k.wait(1.0)
	s.burnt = 1.0
	s.miss_from = 900.0
	_to("fire")
	await k.wait(0.2)
	s.v = s.LOW + 1.0
	s.t = 60.0
	s.to_go = 0.0 - 400.0
	await k.wait(1.4)
	k.check("far from Haven at the end: it is lost, somewhere in the sea (%s)" % g.state, g.state in ["crash", "lost"] and g.jets == 0 and World.land(g.wreck.x, g.wreck.z) < 0.0 and g.wreck.y < 1.0)
	await k.shot("in_the_sea")
	await k.wait(4.5)
	k.check("the last one: the mission is over", g.state == "lost")


func _results() -> void:
	k.m.screens.show_debrief({"won": true, "sortie": g.sortie, "shuttle": [1, 1433.0, 1.9], "kills": 0, "score": 9000, "time": 590.0, "accuracy": 0.0, "jets_lost": 0, "grade": "A", "wave": 0})
	await k.wait(1.9)
	k.check("the results speak of the way round", k.m.screens.page == "debrief")
	await k.shot("shuttle_results")


## The same as an order of the island war: with their satellite up there, and without.
func _in_the_war() -> void:
	for theirs: bool in [false, true]:
		var w := Isles.fresh(1, 5)
		w.d.isles[0].merge({"gives": "launch", "fit": 1.0, "strip": 1.0, "fuel": 9, "crates": 9}, true)
		w.d.sky_theirs = 2 if theirs else 0
		k.m.isles = w
		Orders.give(w, {"at": 0, "plan": "shuttle"})
		var says := (Orders.data.steps as Array).map(func(q: Dictionary) -> String: return str(q.get("k", "")))
		k.check("in the war: %s" % ("our engine for their satellite" if theirs else "a satellite of ours"), says.has("bring") == theirs and says.has("drop") != theirs and says.has("home") and Orders.data.jets == 1 and Orders.data.only == ["x37b"])
	k.m.game.plane = Planes.find("x37b")
	k.m.fly(Sorties.ISLE)
	await k.wait(2.4)
	g = k.m.game
	s = g.kit
	k.check("it stands on its platform off the island", s.act == "ride" and g.trident.act == "base")
	g.trident.act = "apart"
	g.trident.dropped = true
	s._start_orbit()
	s.held = false
	s.open = true
	g.player.doors = 1.0
	_to("meet")
	await k.wait(0.3)
	_to("bring")
	await k.tap("rocket")
	k.check("too far away it keeps the engine", not s.brought)
	s.off = s.spy_at + (s.off - s.spy_at).normalized() * 30.0
	s.drift = Vector3.ZERO
	await k.tap("rocket")
	k.check("close to it, the bomb button lets it go", s.brought)
	await k.wait(9.0)
	k.check("it takes hold, and theirs goes down", s.caught > 0.0 and s.sent)
	await k.shot("theirs_goes_down")
	s.caught = 60.0
	await k.wait(2.0)
	k.check("until nobody sees it any more", not s.spy.visible and (not is_instance_valid(s.cargo) or s.cargo.is_queued_for_deletion()))
	var res: Dictionary = g.beach.report(false)
	k.check("lost on the way home, that has been done all the same", res.up and res.did and not res.won)
	s.home = true
	res = g.beach.report(false)
	k.check("landed, it has come home", res.won and g.beach.outcome() == "THEIR SATELLITE IS GONE")
	k.m.title()
	await k.wait(1.4)
