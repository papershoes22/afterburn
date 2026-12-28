extends "res://dev/keys_over.gd"
## The part of the control test (keys.gd) about what is still held down while something changes, and about flying off from the hover while he already
## wants something. (What a second reading of keys_over's repairs found: 12-27.)


func _held() -> void:
	Snd.opt.heli = 1
	Snd.opt.pull = false
	await _held_flying_off()
	await _held_at_a_gun()
	await _held_from_the_camera()
	await _held_from_above()
	await _held_map()
	await _held_look()
	Snd.opt.pull = false
	Snd.opt.heli = 1
	Snd.opt.steer = 1


## How far it goes below (and above) the height it had, over so many seconds.
func _least(secs: float) -> Vector2:
	var p := m.game.player
	var y := p.position.y
	var out := Vector2.ZERO
	for i in int(secs * 10.0):
		await wait(0.1)
		out.x = minf(out.x, p.position.y - y)
		out.y = maxf(out.y, p.position.y - y)
	return out


func _held_flying_off() -> void:
	Snd.opt.steer = 3
	await _to_hover(350.0)
	var p := m.game.player
	lean("up", true, LOOK if pad else STICK)          # AIM: ahead in the hover, and still pushed while he taps FLY
	await wait(1.5)
	await tap("flap_up")
	if not pad:
		await shove(Vector2(14, 6), 0.3)              # ... and a hand that rests on the mouse
	await wait(1.0)
	lean("up", false, LOOK if pad else STICK)
	var h := await _least(20.0)
	check("AIM, the stick still pushed at FLY: it does not sink (%.0f to %.0f m)" % [h.x, h.y], h.x > -6.0 and h.y < 50.0 and p.hop == 0)
	await _to_hover(350.0)
	p = m.game.player
	await tap("flap_up")
	await wait(2.0)
	m.game.aim.pitch += deg_to_rad(12.0)
	h = await _least(8.0)
	check("AIM, the circle raised on the way: it climbs (%.0f m)" % h.y, h.y > 35.0 and h.x > -3.0)
	Snd.opt.steer = 1
	for who: String in ["kingfisher", "osprey"]:
		await _to_hover(600.0, who)
		p = m.game.player
		await tap("flap_up")
		await wait(3.0)
		var y := p.position.y
		if pad:
			left_now = Vector2(0, -0.62)
		else:
			lean("down", true)
		await wait(9.0 if who == "kingfisher" else 13.0)
		check("ASSISTED, %s, nose held down after FLY: on its wing, and down it goes (%.0f m)" % [who, p.position.y - y], p.hop == 0 and p.position.y < y - 15.0)
		left_now = Vector2.ZERO
		lean("down", false)
	Snd.opt.steer = 3
	await _to_hover(350.0, "osprey")
	p = m.game.player
	var to := _sea()
	p.position = Vector3(to.x, p.leg + 6.0, to.z)
	p.face(Vector3(to.y, 0, 0) if to.y != 0.0 else Vector3.FORWARD)
	p.vel = Vector3.ZERO
	p.speed = 0.0
	p.hop_h = p.position.y
	m.game.aim.reset()
	await wait(1.0)
	await tap("flap_up")
	h = await _least(24.0)
	check("OSPREY from 6 m over the sea: up and away (%.0f to %.0f m, %s)" % [h.x, h.y, m.game.state], h.x > -3.0 and h.y < 60.0 and m.game.state == "fly" and p.hop == 0)
	Snd.opt.steer = 1
	await _take("kingfisher", 900.0)
	p = m.game.player
	_put_up(p, 95.0)
	await tap("flap_down")
	await wait(1.6)
	await tap("flap_up")
	h = await _least(12.0)
	check("called off while it is still fast: no leap (%.0f to %.0f m)" % [h.x, h.y], h.x > -10.0 and h.y < 30.0)
	Snd.opt.steer = 0
	await _take("osprey", 400.0)
	p = m.game.player
	_put_up(p, 60.0)
	p.position.y = maxf(World.solid_y(p.position.x, p.position.z), 0.0) + 400.0
	for i in 400:
		await wait(0.1)
		if p.nozzle > 0.9 and p.speed < 3.0:
			break
	await wait(2.0)
	p.lever = 0.0                                     # (as after a start from the ground)
	Snd.opt.steer = 2
	h = await _least(2.0)
	check("OSPREY, SIMPLE, over to FULL REAL in the hover: it stays up (%.1f m)" % h.x, h.x > -5.0 and p.lever > 0.4)
	Snd.opt.steer = 1


## Open water with nothing in the way for some kilometres: [x, which way (1 east, -1 west), z].
func _sea() -> Vector3:
	var mid := m.game.field
	for r in range(2000, 9000, 500):
		for i in 24:
			var at := mid + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
			for way: float in [1.0, -1.0]:
				var free := true
				for k in 34:
					free = free and World.solid_y(at.x + way * k * 100.0, at.z) < 1.0
				if free:
					return Vector3(at.x, way, at.z)
	return Vector3(mid.x, 0, mid.z)


## A gunner's trigger still pulled when he is the pilot again: that is not his rockets.
func _held_at_a_gun() -> void:
	Snd.opt.steer = 3
	await _take("cobra", 400.0)
	var g := m.game
	await wait(0.6)
	await tap("flap_up" if pad else "seat")
	put("fire", true)
	await wait(0.4)
	await tap("seat")
	var had := g.pods.left()
	await wait(1.0)
	check("back from the gun with the trigger still pulled: no rocket leaves", g.seats.at == "pilot" and g.pods.left() == had)
	put("fire", false)
	await wait(0.3)
	put("fire", true)
	await wait(0.4)
	put("fire", false)
	check("... pulled again they do", g.pods.left() < had)
	if not pad:
		return
	Snd.opt.pull = true
	_stop(400.0)
	await wait(0.5)
	put("rocket", true)                               # (R1: the rockets here)
	await wait(0.3)
	put("look", true)
	var turns := 0
	var was := g.strike.watching
	for i in 60:
		await m.get_tree().process_frame
		if g.strike.watching != was:
			turns += 1
			was = g.strike.watching
	check("the rockets' button held, and the camera goes with them: once, and it stays out (%d)" % turns, turns == 1 and was)
	put("rocket", false)
	put("look", false)
	await wait(0.4)
	Snd.opt.pull = false


## The weapon camera closes on an ordinary plane.
func _held_from_the_camera() -> void:
	Snd.opt.steer = 1
	await _take("merlin", 900.0)
	var g := m.game
	var p := g.player
	_put_up(p, 180.0)
	await wait(0.5)
	await tap("rocket")
	put("look", true)
	await wait(0.5)
	check("the camera is out with the missile", g.strike.watching)
	lean("down", true)
	lean("right", true)
	await wait(0.6)
	put("look", false)
	await wait(0.2)
	var y := p.position.y
	await wait(2.0)
	check("the camera closes, the stick is still over: the plane flies straight on (%.0f m)" % (p.position.y - y), absf(p.position.y - y) < 12.0 and absf(p.att.x.y) < 0.15)
	lean("down", false)
	lean("right", false)
	await wait(0.2)
	lean("right", true)
	await wait(0.5)
	lean("right", false)
	check("... pushed again it rolls", absf(p.att.x.y) > 0.3)


## The overhead view.
func _held_from_above() -> void:
	if not pad:
		return
	Snd.opt.steer = 3
	await _take("cobra", 400.0)
	var g := m.game
	var p := g.player
	p.position.y = World.floor_y(p.position.x, p.position.z) + p.leg
	p.ground = p.position.y - p.leg
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.wheels = true
	p.rotor.ready_on_the_ground()
	g.set_view("top")
	await wait(3.0)
	lean("up", true)
	var fast := 0.0
	for i in 70:
		await wait(0.1)
		fast = maxf(fast, Vector2(p.vel.x, p.vel.z).length())
	check("up off its skids with the view from above: straight up, and not away (%.1f m/s)" % fast, not p.wheels and fast < 3.0)
	lean("up", false)
	Snd.opt.pull = true
	_stop(400.0)
	await wait(0.5)
	put("seat", true)
	await wait(4.0)
	put("seat", false)
	fast = Vector2(p.vel.x, p.vel.z).length()
	check("lift on the triggers, from above: L3 held, and it stands (%.1f m/s)" % fast, fast < 1.5)
	await _to_hover(350.0)
	g = m.game
	p = g.player
	g.set_view("top")
	await wait(0.8)
	var y := p.position.y
	put("zoom", true)                                 # (L2)
	await wait(2.0)
	put("zoom", false)
	check("a jump jet from above: L2 is still down (%.0f m)" % (p.position.y - y), p.position.y < y - 4.0)
	await wait(2.5)                                   # (it has to stop sinking first)
	y = p.position.y
	put("fire", true)
	await wait(2.0)
	put("fire", false)
	check("... and R2 up (%.0f m), and it fires nothing" % (p.position.y - y), p.position.y > y + 6.0 and g.fired == 0)
	Snd.opt.pull = false


## The button that closes the map.
func _held_map() -> void:
	Snd.opt.steer = 1
	await _take("merlin", 1500.0)
	var g := m.game
	_put_up(g.player, 180.0)
	if pad:
		await tap("gear", 0.6)
	else:
		await tap("map")
	check("the map is up", m.screens.up and m.screens.page == "map")
	await tap("gear" if pad else "map")
	await wait(0.4)
	check("the same button puts it away, and does nothing else", not m.screens.up and not m.paused and not g.player.gear_out)


## He looks at his target when the landing begins: that must not skip it.
func _held_look() -> void:
	for how: int in [3, 1]:
		Snd.opt.steer = how
		await _take("merlin", 1500.0)
		var g := m.game
		_put_up(g.player, 180.0)
		var who: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 3000.0, Vector3.FORWARD)
		g.choice.take(who)
		put("look", true)
		await wait(0.4)
		g.sortie = 1
		g.steps = [{"land": true}, {"wait": 99.0}]
		g.step_i = 0
		await wait(1.8)
		check("%s: he was looking at his target when the landing began: it is not skipped" % ["", "ASSISTED", "", "AIM"][how], g.landing and g.skip_t == 0.0)
		put("look", false)
		await wait(0.2)
		put("look", true)
		await wait(1.6)
		put("look", false)
		check("... pressed again it is", not g.landing)
