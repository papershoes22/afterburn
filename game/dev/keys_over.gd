extends "res://dev/keys_flock.gd"
## The part of the control test (keys.gd) about changing over: from one way of flying, one view, one seat or one page to another. What was held, or
## remembered, from before must not go on working afterwards. (Every check here stood for a real fault once: 12-27.)


func _over() -> void:
	Snd.opt.heli = 1
	Snd.opt.steer = 3
	Snd.opt.pull = false
	_pages_fit()
	_units()
	if pad:
		await _over_views()
		await _over_hands()
		await _over_buttons()
		await _over_circle()
	else:
		await _over_mouse()
	await _over_hover()
	await _over_off()
	await _over_pages()
	await _over_skip()
	await _over_hangar()
	Snd.opt.heli = 1
	Snd.opt.steer = 1


## At this speed, straight on, with nobody at the sticks.
func _runs(v: float) -> void:
	var p := m.game.player
	_stop(400.0)
	p.vel = p.ahead() * v
	p.speed = v
	p.rotor.keep = v
	p.rotor.was_free = true


## Every page of CONTROLS, as wide as a Steam Deck's screen, in all four ways: nothing may run off it.
func _pages_fit() -> void:
	var s := m.screens
	var was := s.sheet
	var over := []
	var mid := 213.0
	for how in 4:
		Snd.opt.steer = how
		for pull: bool in [false, true]:
			Snd.opt.pull = pull
			for n in s.SHEETS.size():
				s.sheet = n
				if s.sheet_rows().size() > 15:
					over.append([s.SHEETS[n], "%d lines" % s.sheet_rows().size()])
				for r: Array in s.sheet_rows():
					if mid - 112.0 + Pix.wide(r[1]) > 427.0 or mid - 130.0 - Pix.wide(r[0]) < 0.0:
						over.append(r)
	s.sheet = was
	Snd.opt.steer = 3
	Snd.opt.pull = false
	check("every line of the CONTROLS pages fits a Deck's screen: %s" % [over], over.is_empty())


## Every speed he reads is in miles an hour and says so (hud.gd, picker.gd): what the hangar says about each plane, and how fast it really goes.
func _units() -> void:
	var bad := []
	for p: Dictionary in Planes.LIST:
		if p.has("trident") or p.has("sea"):
			continue
		var words := " ".join(m.screens.picker._limits(p).map(func(r: Array) -> String: return " ".join(r))).to_upper()
		if "KM/H" in words or not ("MPH" in words or "HOVERS" in words):
			bad.append([p.name, words])
	check("the hangar gives every speed in MPH: %s" % str(bad), bad.is_empty())
	check("100 m/s are %d mph; a limit of 850 km/h is shown as %d" % [Pix.mph(100.0), Pix.limit(850.0)], Pix.mph(100.0) == 223 and Pix.limit(850.0) == 525)
	check("the fastest there is has room on the panel (%d of 47 wide)" % Pix.wide("4000 MPH"), Pix.wide("4000 MPH") <= 47)


func _over_views() -> void:
	await _take("cobra", 400.0)
	var g := m.game
	var p := g.player
	_runs(55.0)
	await wait(0.4)
	g.set_view("top")
	for i in 300:
		await wait(0.1)
		if p.speed < 1.2:
			break
	g.set_view("chase")
	await wait(5.0)
	check("overhead it has stopped, and back behind it it stays so (%.0f km/h)" % (p.speed * 3.6), p.speed * 3.6 < 8.0)
	_runs(55.0)
	await wait(0.4)
	put("brake", true)
	await wait(0.35)
	put("brake", false)
	var v := p.speed
	await wait(6.0)
	check("a short touch of STOP slows it down a little, and no more (%.0f, then %.0f km/h)" % [v * 3.6, p.speed * 3.6], p.speed > v - 9.0)
	_runs(55.0)                                       # the circle has not been told where the nose is since the start
	p.face(Vector3.RIGHT)
	await wait(1.0)
	Snd.opt.heli = 2
	await wait(0.1)
	check("over to LIKE A PLANE: the circle is on the nose (%.0f deg)" % rad_to_deg((-p.att.z).angle_to(g.aim.dir())), (-p.att.z).angle_to(g.aim.dir()) < deg_to_rad(9.0))
	Snd.opt.heli = 1
	Snd.opt.invert = true
	_stop(400.0)
	g.set_view("top")
	await wait(0.4)
	await tap("flap_up")
	var y := g.seats.hold
	lean("up", true)
	await wait(1.0)
	lean("up", false)
	check("STICK UP: DIVES, and in from the overhead view: at the gun up is up (%.0f m)" % (g.seats.hold - y), g.seats.at == "chin" and g.seats.hold > y + 5.0)
	Snd.opt.invert = false
	await tap("seat")
	g.set_view("chase")
	# on its skids
	p.position.y = World.floor_y(p.position.x, p.position.z) + p.leg
	p.ground = p.position.y - p.leg
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.wheels = true
	p.rotor.ready_on_the_ground()
	g.set_view("top")
	await wait(3.0)
	check("on its skids it stands, whatever the view", p.wheels and g.grip() == "both")
	lean("up", true)
	await wait(4.0)
	lean("up", false)
	check("... and the left stick lifts it off", not p.wheels)
	g.set_view("chase")


## The weapon camera closes, a gunner goes back to his stick: what the thumbs still hold from there.
func _over_hands() -> void:
	for pull: bool in [false, true]:
		Snd.opt.pull = pull
		_stop(400.0)
		var g := m.game
		var p := g.player
		await wait(0.6)
		put("rocket" if pull else "fire", true)
		await wait(0.3)
		put("rocket" if pull else "fire", false)
		put("look", true)
		await wait(0.4)
		check("the camera is out with a rocket", g.strike.watching)
		if pull:
			put("fire", true)                         # (R2: further away)
		else:
			lean("right", true)
		await wait(0.5)
		var f := p.ahead()
		var y := p.position.y
		put("look", false)
		await wait(0.9)
		if pull:
			check("lift on the triggers: R2 still held from there lifts nothing (%.1f m)" % (p.position.y - y), absf(p.position.y - y) < 1.5)
			put("fire", false)
			await wait(0.2)
			put("fire", true)
			await wait(1.2)
			put("fire", false)
			check("... pressed again it does", p.position.y > y + 3.0)
		else:
			check("the stick still held from there turns nothing (%.0f deg)" % rad_to_deg(f.angle_to(p.ahead())), f.angle_to(p.ahead()) < 0.05)
			lean("right", false)
			await wait(0.2)
			lean("right", true)
			await wait(0.8)
			lean("right", false)
			check("... pushed again it does", f.angle_to(p.ahead()) > 0.3)
	Snd.opt.pull = false


## The overhead view: his buttons stay where they are.
func _over_buttons() -> void:
	var g := m.game
	var p := g.player
	_stop(400.0)
	g.set_view("top")
	await wait(0.6)
	var held := g.crew.hold
	g.flare_t = 0.0
	await tap("swap_back")
	check("overhead: DPAD LEFT throws flares, and says nothing to the gunners", g.crew.hold == held and g.flare_t > 0.0)
	await tap("flap_up")
	check("... and DPAD UP is his gun", g.seats.at == "chin")
	await tap("seat")
	Snd.opt.pull = true
	_stop(400.0)
	await wait(0.3)
	g.set_view("chase")
	await wait(0.5)
	var seen := []
	for i in 3:
		await tap("stick")
		seen.append(g.view)
	check("lift on the triggers: R3 goes round all three views: %s" % [seen], seen == ["cockpit", "top", "chase"])
	Snd.opt.pull = false
	check("nothing of all that has hurt it", p.position.y > 100.0 and g.state == "fly")


## AIM, the stick held fully over: the circle runs ahead of the nose as far as it may, and must lie still there.
func _over_circle() -> void:
	Snd.opt.steer = 3
	await _take("merlin", 1800.0)
	var g := m.game
	var p := g.player
	_put_up(p, 210.0)
	p.position.y = 2400.0
	g.aim.reset()
	p.lever = 1.0
	await wait(0.3)
	lean("right", true, LOOK)
	await wait(2.0)
	var was := -1.0
	var most := 0.0
	var far := 0.0
	for i in 90:
		await m.get_tree().process_frame
		var a := (-g.aim.eye.z).angle_to(g.aim.dir())
		if was >= 0.0:
			most = maxf(most, absf(a - was))
		was = a
		far = maxf(far, (-p.att.z).angle_to(g.aim.dir()))
	lean("right", false, LOOK)
	check("AIM, the stick fully over: the circle does not tremble (%.2f deg from picture to picture, %.0f deg ahead)" % [rad_to_deg(most), rad_to_deg(far)], most < deg_to_rad(0.2) and far > deg_to_rad(20.0))


## Mouse and keys: the hand that was aiming a moment ago, the finger that is still down.
func _over_mouse() -> void:
	Snd.opt.steer = 3
	await _take("cobra", 140.0)
	var g := m.game
	var s := g.strike
	await wait(0.8)
	g.aim.pitch = -0.10
	await wait(0.3)
	put("fire", true)
	await wait(0.3)
	put("fire", false)
	put("look", true)
	await shove(Vector2(60, 10), 0.25)
	await wait(0.2)
	check("a mouse that was still moving does not take the camera over", s.watching and s.with_dart and not s.by_hand)
	for i in 100:
		if s.dart == null:
			break
		await wait(0.05)
	await wait(2.5)
	check("so it draws back from what it hit (%.0f m)" % g.cam.position.distance_to(s.hit_at), s.watching and not s.by_hand and g.cam.position.distance_to(s.hit_at) > 45.0)
	await shove(Vector2(120, 0), 0.3)
	check("later the mouse does take it", s.by_hand)
	put("look", false)
	await wait(0.4)


func _to_hover(high: float, who := "kingfisher") -> void:
	await _take(who, high)
	var p := m.game.player
	var best := 0.0                                   # (where nothing stands in the way for a while: a hill is no fault of the controls)
	var low := 1e9
	for i in 24:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var top := 0.0
		for k in 40:
			top = maxf(top, World.solid_y(p.position.x + way.x * k * 120.0, p.position.z + way.z * k * 120.0))
		if top < low:
			low = top
			best = TAU * i / 24.0
	p.face(Vector3.FORWARD.rotated(Vector3.UP, best))
	_put_up(p, 100.0)
	p.position.y = maxf(World.solid_y(p.position.x, p.position.z), low) + high
	await tap("flap_down")
	for i in 400:
		await wait(0.1)
		if p.hop_in and p.speed < 1.0:
			break
	await wait(1.0)


func _over_hover() -> void:
	Snd.opt.steer = 1
	await _to_hover(350.0)
	var g := m.game
	var p := g.player
	check("in the hover the panel shows the engine that carries it (%s)" % m.hud._power_word(), p.hop_in and p.rpm > 0.4 and p.rpm < 1.0 and m.hud._power_word() != "0%")
	g.set_view("top")
	await wait(1.0)
	var at := p.position
	lean("right", true)
	await wait(4.5)
	lean("right", false)
	check("overhead the stick takes it there (%.0f m), at its height (%.1f m)" % [p.position.x - at.x, p.position.y - at.y], p.position.x - at.x > 12.0 and absf(p.position.y - at.y) < 3.0)
	for i in 100:
		await wait(0.1)
		if p.speed < 1.0:
			break
	check("let go: it stands (%.1f m/s)" % p.speed, p.speed < 1.5)
	var y := p.position.y
	await _more(true, 2.0)
	check("more engine: up (%.0f m)" % (p.position.y - y), p.position.y > y + 6.0)
	g.set_view("chase")
	await wait(2.0)
	if not pad:
		y = p.position.y
		lean("down", true)                            # still held when it flies off
		await wait(0.3)
		await tap("flap_up")
		await wait(9.0)
		check("off again with S still held: it keeps its height (%.0f m)" % (p.position.y - y), p.position.y > y - 20.0 and p.speed > 40.0)
		lean("down", false)
		await _to_hover(350.0)
		g = m.game
		p = g.player
	y = p.position.y
	Snd.opt.steer = 2
	await wait(2.0)
	check("over to FULL REAL in the hover: the engine goes on carrying it (%.1f m)" % (p.position.y - y), absf(p.position.y - y) < 5.0 and p.lever > 0.4)
	Snd.opt.steer = 0
	await _to_hover(200.0)
	g = m.game
	p = g.player
	p.position.y = World.floor_y(p.position.x, p.position.z) + p.leg
	p.ground = p.position.y - p.leg
	p.wheels = true
	p.speed = 0.0
	p.vel = Vector3.ZERO
	await wait(1.0)
	lean("up", true)
	await wait(4.0)
	lean("up", false)
	check("SIMPLE: the stick lifts the jump jet off again", not p.wheels)
	Snd.opt.steer = 1


func _more(up: bool, secs: float) -> void:
	put("boost" if up else "less", true)
	await wait(secs)
	put("boost" if up else "less", false)


## Off from the hover with nobody at the stick: it must not sink, neither on the way nor in the ten seconds after. (It did, by 40 to 60 m and more.)
func _over_off() -> void:
	for who: Array in ([["kingfisher", 1], ["kingfisher", 3], ["osprey", 1], ["osprey", 3]] if not "--many" in Main.args else [["kingfisher", 1], ["kingfisher", 3], ["kingfisher", 1], ["kingfisher", 3], ["kingfisher", 1], ["kingfisher", 3], ["kingfisher", 1], ["kingfisher", 3]]):
		Snd.opt.steer = who[1]
		await _to_hover(350.0, who[0])
		var p := m.game.player
		var y := p.position.y
		await tap("flap_up")
		var least := 0.0
		var top := 0.0
		var way := []                                 # (only printed if something is wrong)
		for i in 220:
			await wait(0.1)
			if m.game.state != "fly" and (way.is_empty() or not "CRASH" in way.back()):
				var w := m.game.wreck
				way.append("CRASH at %.0f m, the ground there is %.0f m high, %s" % [w.y, World.floor_y(w.x, w.z), m.game.hurt_by])
			if i % 10 == 9:
				way.append("%.0f m %.0f km/h hop %d%s nozzle %.2f nose %.0f circle %.0f lever %.2f hand %s" % [p.position.y - y, p.speed * 3.6, p.hop, " free" if p.hop_free else "", p.nozzle, rad_to_deg(asin(-p.att.z.y)), rad_to_deg(m.game.aim.pitch), p.lever, m.game.pad.steer])
			least = minf(least, p.position.y - y)
			top = maxf(top, p.position.y - y)
		check("%s, %s: off again by itself, %.0f to %.0f m, and it flies (%.0f km/h)" % [who[0], "AIM" if who[1] == 3 else "ASSISTED", least, top, p.speed * 3.6], least > -6.0 and top < 70.0 and p.hop == 0 and m.game.state == "fly")
		if least <= -6.0 or top >= 70.0 or p.hop != 0:
			for l: String in way:
				print("AB WAY  " + l)
	Snd.opt.steer = 1


## The button that closes a page must not do its other job as well.
func _over_pages() -> void:
	Snd.opt.steer = 1
	await _to_hover(350.0)
	var g := m.game
	var p := g.player
	var at := p.position
	await tap("pause")
	check("the pause page is up", m.paused and m.screens.items[m.screens.sel] == "RESUME")
	var bombs := g.bombs
	var rack := g.rack
	put("ok" if pad else "rocket", true)              # (SPACE chooses, too)
	await wait(0.4)
	check("RESUME, and the button does nothing else: no roll, nothing fired", not m.paused and p.spin <= 0.0 and g.bombs == bombs and g.rack >= rack and at.distance_to(p.position) < 3.0)
	put("ok" if pad else "rocket", false)
	await wait(0.3)
	at = p.position
	p.wheels = true
	await tap("roll")
	check("no barrel roll on the wheels", p.spin <= 0.0)
	p.wheels = false


## The way home, with something picked: that is let go of when the landing begins, and in AIM the button that shows him a target skips nothing, and says so.
func _over_skip() -> void:
	Snd.opt.steer = 3
	await _take("merlin", 1500.0)
	var g := m.game
	_put_up(g.player, 180.0)
	var who: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 3000.0, Vector3.FORWARD)
	g.choice.take(who)
	check("a target is picked: the look button is for looking at it", g.choice.takes_look())
	g.sortie = 1                                      # (Endless has no story)
	g.steps = [{"land": true}, {"wait": 99.0}]
	g.step_i = 0
	await wait(0.4)
	check("the landing begins, and lets go of it", g.landing and g.choice.who == null and not g.choice.takes_look())
	g.choice.take(who)
	put("look", true)
	await wait(1.6)
	check("picked anew: the button shows it, and skips nothing", g.landing and g.skip_t == 0.0)
	put("look", false)
	g.choice.release(false)
	await wait(0.2)
	put("look", true)
	await wait(1.6)
	put("look", false)
	check("let go: now it skips", not g.landing)
	Snd.opt.steer = 1


## From the battleship's page to another plane: up out of the water. And one hard moment is not the whole evening.
func _over_hangar() -> void:
	m.title()
	await wait(1.6)
	var g := m.game
	if SeaFight.plan.is_empty():
		SeaFight.lay_out()
	g.show_plane("auk")
	await wait(0.3)
	g.show_plane("merlin")
	check("the next plane flies, not swims (%.0f m)" % g.player.position.y, g.player.position.y > 250.0)
	m.coarse = 1
	m._fit()
	var tall := m.sv.size.y
	await _take("merlin")
	check("each flight starts a step finer again (%d lines, then %d)" % [tall, m.sv.size.y], m.coarse == 0 and m.sv.size.y >= tall)
