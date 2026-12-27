class_name DeckJet
extends RefCounted
## The jump jet on the stern of the last battleship (flagship.gd: ship.jet). The captain can take it himself: straight up from the pad, over the stern and away,
## and her crews run the ship until he is back. Coming home: the seat button anywhere near her, or by hand onto the pad, which is worth something. There is only
## the one. Whoever loses it is fished out of the water and has a ship to look after.

const PAD := Vector3(0, 7.8, 113.0)       # its middle, in the ship's own axes
const UP_S := 3.6                 # seconds from the pad until he flies
const DOWN_S := 2.4               # the last bit down to the pad
const AGAIN_S := 28.0             # fuel and new missiles
const NEAR := 1500.0              # from here on they can talk him down

var g: Game
var there := true                 # she still has it
var act := ""                     # "" = on the pad, "up", "out", "in" (somebody talks him down), "down" (onto the pad)
var t := 0.0
var wait := 0.0                   # seconds until it is ready again
var from := Vector3.ZERO          # where the way home began, as seen from the ship, and how fast
var fast := Vector3.ZERO
var long := 5.0
var by_hand := false
var out_t := 0.0
var trips := 0
var model: Node3D                 # what stands on the pad while he is aboard


func _init(game: Game) -> void:
	g = game


func reset() -> void:
	there = true
	act = ""
	wait = 0.0
	trips = 0
	model = null


## Something to look at on the pad.
func park(on_her: Node3D) -> void:
	model = Craft.new()
	on_her.add_child(model)
	(model as Craft).dress_plane(Planes.find("kingfisher"))
	model.position = PAD + Vector3.UP * 2.6 * 1.6 * 0.75
	model.rotation.y = PI


func ready_now() -> bool:
	return there and act == "" and wait <= 0.0


func launch() -> void:
	if not ready_now() or not g.ship.afloat() or g.state != "fly":
		g.say_feed("THE JET IS GONE" if not there else "THE JET NEEDS %d S" % ceili(wait), Pix.DIM)
		Snd.play("empty", -8.0)
		return
	act = "up"
	t = 0.0
	trips += 1
	g.used["shipjet"] = true
	g.ship.away = true
	g.ship.eye.shut()
	g._like_new()
	g.jets = 1                                        # (there is no other)
	g.seats.reset()
	g.seats.since = 0.0
	g.cut = 0.8
	g.mark = null
	g.pad.fire = false
	if not g.view in ["chase", "cockpit"]:
		g.view = "chase"
	var p := g.player
	p.visible = true
	p.spin = 0.0
	p.steer = Vector2.ZERO
	p.wheels = false
	p.gear_out = false
	p.gear = 1.0
	p.thrust = 1.0
	for a: Array in p.trail_a:
		a.clear()
	if model:
		model.visible = false
	_put(0.0)
	g.a_lag = p.frame
	g.b_lag = p.frame
	g.say("a60" if trips == 1 else "a61")
	Snd.play("whoosh", 0.0, 0.7)


func _pad_at() -> Vector3:
	return g.ship.foe.position + g.ship.foe.att * PAD + Vector3.UP * 3.1


## On its way up: straight at first, then the nozzles swing back.
func _put(dt: float) -> void:
	var p := g.player
	var astern := -g.ship.ahead()
	var k := clampf(t - 1.5, 0.0, UP_S)
	var speed := 48.0 * k
	var at := _pad_at() + Vector3.UP * 34.0 * smoothstep(0.35, 2.9, t) + astern * 24.0 * k * k
	var was := p.position
	p.position = at
	p.speed = maxf(speed, 1.0)
	p.face((astern + Vector3.UP * 0.10 * smoothstep(1.6, 3.2, t)).normalized())
	if dt > 0.0:
		p.vel = (at - was) / dt
	p.hop = 0
	p.hop_in = false
	p.nozzle_to = 0.0
	p.nozzle = 1.0 - smoothstep(1.5, 3.3, t)
	p.gear = 1.0 - smoothstep(1.2, 2.6, t)


## Game._fly asks: does somebody else fly it right now?
func moves(dt: float) -> bool:
	if act in ["", "out"]:
		return false
	g.pad.fire = false
	g.pad.rocket = false
	g.safe = maxf(g.safe, 0.4)
	var p := g.player
	t += dt
	match act:
		"up":
			_put(dt)
			if fmod(t, 0.05) < dt and t < 2.8:
				var deck := _pad_at() + Vector3.DOWN * 3.0
				var a := randf() * TAU
				g.fx.puff(deck + Vector3(cos(a), 0, sin(a)) * 3.0, Vector3(cos(a), 0.12, sin(a)) * randf_range(16, 34), 2.0, 8.0, 1.0, Color(0.92, 0.95, 0.98), 0, 0.5, 2.0)
				g.fx.puff(p.position + Vector3.DOWN * 2.5, Vector3.DOWN * 30.0, 1.2, 2.4, 0.16, Color(1.0, 0.86, 0.6), 1)
			g.shake = maxf(g.shake, 0.22 * (1.0 - smoothstep(1.0, 3.0, t)))
			if t >= UP_S:
				act = "out"
				out_t = 0.0
				p.gear = 0.0
				g.hands.fresh_in_the_air()
				p.lever = 1.0
				p.rpm = 1.0
				g.safe = 1.5
				g.hint = "jethome"
				g.hint_t = 7.0
		"in":
			_home(dt)
			if t >= long:
				act = "down"
				t = 0.0
				from = _seen_from_her(p.position)
				fast = Vector3.ZERO
		"down": _settle(dt)
	return true


func _seen_from_her(at: Vector3) -> Vector3:
	return g.ship.basis_of().inverse() * (at - g.ship.foe.position)


## They talk him down: a curve that ends above the pad, coming from astern, as slow as the ship.
func _home(dt: float) -> void:
	var p := g.player
	var k := clampf(t / long, 0.0, 1.0)
	var to := PAD + Vector3(0, 17.0, 9.0)
	var end := Vector3(0, -2.0, -14.0) * long
	var start := fast * long
	var k2 := k * k
	var k3 := k2 * k
	var q := from * (2 * k3 - 3 * k2 + 1) + start * (k3 - 2 * k2 + k) + to * (3 * k2 - 2 * k3) + end * (k3 - k2)
	if from.z < 60.0:                                 # he comes over her bow: round the masts, not through them
		var side := signf(from.x) if absf(from.x) > 1.0 else 1.0
		q += Vector3(side * 95.0, 26.0, 0.0) * sin(k * PI) * smoothstep(60.0, -60.0, from.z)
	var at := g.ship.foe.position + g.ship.basis_of() * q
	at.y = maxf(at.y, World.floor_y(at.x, at.z) + 12.0)
	_fly_to(at, dt, smoothstep(0.55, 0.95, k))


func _fly_to(at: Vector3, dt: float, slow: float) -> void:
	var p := g.player
	var v := (at - p.position) / maxf(dt, 0.001)
	p.position = at
	p.vel = v
	p.speed = v.length()
	var nose := v.normalized() if v.length() > 5.0 else g.ship.ahead()
	nose = nose.slerp(g.ship.ahead(), slow) if nose.dot(g.ship.ahead()) > -0.98 else g.ship.ahead()
	var turn := p.ahead().signed_angle_to(nose, Vector3.UP) / maxf(dt, 0.001)
	var now := p.frame.orthonormalized().slerp(Basis.looking_at(nose, Vector3.UP), 1.0 - exp(-6.0 * dt)).orthonormalized()
	p.frame = now
	p.bank = lerpf(p.bank, clampf(turn * 0.9, -0.9, 0.9) * (1.0 - slow), 1.0 - exp(-4.0 * dt))
	p.att = now * Basis(Vector3.BACK, p.bank)
	p.hop = 0
	p.hop_in = false
	p.nozzle_to = 0.0
	p.nozzle = slow
	p.gear = slow
	p.thrust = lerpf(0.5, 0.9, slow)


func _settle(dt: float) -> void:
	var k := clampf(t / DOWN_S, 0.0, 1.0)
	var q := from.lerp(PAD + Vector3(0, 3.1, 0), smoothstep(0.0, 1.0, k))
	_fly_to(g.ship.foe.position + g.ship.foe.att * q, dt, 1.0)
	if fmod(t, 0.05) < dt:
		var a := randf() * TAU
		g.fx.puff(_pad_at() + Vector3.DOWN * 3.0, Vector3(cos(a), 0.12, sin(a)) * randf_range(16, 30), 2.0, 7.0, 0.8, Color(0.92, 0.95, 0.98), 0, 0.5, 2.0)
	if k >= 1.0:
		_aboard()


func _aboard() -> void:
	act = ""
	wait = AGAIN_S
	Snd.play("clunk", 2.0)
	Snd.rumble(0.6, 0.3, 0.2)
	if by_hand:
		g.score += 500
		g.say_feed("LANDED BY HAND  +500", Pix.GREEN)
	g.say("a62")
	if model:
		model.visible = true
	_back(2)


## Back at the ship's posts.
func _back(i: int) -> void:
	by_hand = false
	g.player.visible = false
	g.shade.visible = false
	g.ship.away = false
	g.mark = null
	g.seats.at = "ship"
	g.ship.sit(i)


## The seat button, while he flies: home, if she is near.
func call_home() -> void:
	var off := g.player.position.distance_to(g.ship.foe.position)
	if not g.ship.afloat():
		return
	if off > NEAR:
		g.say_feed("TOO FAR FROM THE SHIP: %.1f KM" % (off / 1000.0), Pix.DIM)
		Snd.play("empty", -8.0)
		return
	by_hand = false
	g.spy.shut()
	act = "in"
	t = 0.0
	from = _seen_from_her(g.player.position)
	fast = g.ship.basis_of().inverse() * (g.player.vel - g.ship.foe.vel)
	long = clampf(off / 105.0, 3.5, 9.0)
	g.used["jethome"] = true
	Snd.play("accept", -6.0)


## Close above the pad (nobody crashes into the ship there).
func over_pad(at: Vector3) -> bool:
	if act == "" or not g.ship.afloat():
		return false
	var l := g.ship.foe.att.inverse() * (at - g.ship.foe.position) - PAD
	return absf(l.x) < 17.0 and absf(l.z) < 24.0 and l.y > 0.5


## Every frame, whether he sits in it or not.
func tick(dt: float) -> void:
	wait = maxf(wait - dt, 0.0)
	if act != "out":
		return
	out_t += dt
	if g.state in ["crash", "chute"] and g.state_t > (3.4 if g.state == "crash" else 2.6) and g.ship.afloat():
		_fished_out()
		return
	if g.state != "fly":
		return
	if g.pad.seat:
		g.pad.seat = false
		call_home()
		return
	var p := g.player
	var l := g.ship.foe.att.inverse() * (p.position - g.ship.foe.position) - PAD
	if out_t > 6.0 and Vector2(l.x, l.z).length() < 11.0 and l.y > 1.0 and l.y < 15.0 and (p.vel - g.ship.foe.vel).length() < 17.0:
		by_hand = true
		act = "down"
		t = DOWN_S * 0.35
		from = l + PAD


## It is gone, he isn't.
func _fished_out() -> void:
	there = false
	act = ""
	if is_instance_valid(g.seat):
		g.seat.queue_free()
	g.seat = null
	g.in_pieces = false
	g.state = "fly"
	g.state_t = 10.0
	g.hull = g.plane.hull
	g.jets = maxi(g.jets, 1)
	g.hurt = 0.0
	g.slowmo = 0.0
	_back(2)
	g.say("a63")
	g.say_feed("THE JUMP JET IS LOST", Pix.RED)
