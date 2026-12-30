extends Kit
## DIPPER, the plane that swims. Over the sea it dives in (by itself with the trick button, or by hand: it just flies into it) and flies on down there, down to seventy metres: slower, with its wings swung back
## and a screw in the ring behind its nozzle. Up again: the button, or a hard pull at the surface, and it leaps out.
## Nobody sees it under water. But whoever hunts submarines listens: the faster it swims and the nearer it is, the better they hear it (`_listen`), and then barrels come down (`charges`).
## Its torpedoes run at a ship's keel and look for her themselves (`eels`). What it looks like down there: deep.gdshader, World.under; ships show the red part of their hulls (`keels`).

const SHALLOW := -9.0             # so deep the water has to be
const TOO_FAST := 205.0           # m/s: harder than that the water is like a wall
const SWIMS := Vector2(8.0, 64.0) # m/s, slowest and fastest under water
const TURNS := 0.95               # rad/s
const RISES := 0.80
const STEEP := 1.15               # its nose, at the most
const FLOOR := 7.0                # so far it keeps from the ground by itself
const PEEPS := -3.6               # as high as it can swim without coming out
const LEAPS_FROM := -17.0         # from here on, nose up, everything it has goes into the leap ...
const LEAPS := 124.0              # ... out of the water at this speed
const HIDDEN := -8.0              # deeper than this nobody sees it at all
const TUBES := 4
const LOADS_S := 16.0             # one more torpedo
const EEL := 56.0                 # m/s
const EEL_TURNS := 0.85
const EEL_S := 38.0
const EEL_FAR := 1900.0
const HURTS := 345.0              # like every torpedo (TinFish.HURT); from below it breaks her back, so warships are no better off
const WARSHIP := {"destroyer": 0.95, "dock": 0.95, "cruiser": 0.62}
const EARS := {"destroyer": 1.0, "cruiser": 0.85, "gunboat": 0.70, "stinger": 0.70, "lander_x": 0.0, "freighter_x": 0.0}
const THROWS := 720.0             # so far they throw their barrels
const EVERY_S := 6.0
const SINKS := 9.5
const DRAUGHT := {"destroyer": 6.0, "dock": 6.0, "cruiser": 8.5, "gunboat": 2.4, "stinger": 2.0, "lander_x": 4.2, "freighter_x": 8.0, "lander": 4.2, "freighter": 8.0}
const MOTES := 90

var under := false
var by_itself := 0                # -1: it dives by itself, 1: it comes up by itself
var yaw := 0.0
var pitch := 0.0
var fast := 0.0
var since := 9.0                  # since it went in or came out
var tubes := float(TUBES)
var pressed := false
var eels: Array[Dictionary] = []  # {n: the node, v, t, f: whom it wants}
var charges: Array[Dictionary] = []      # {n, from, to, t, deep: how deep it goes off, in: is it in the water}
var heard := {}                   # a ship -> how long she has been hearing him (s)
var throw_t := {}
var ears_t := 0.0
var hears: Foe                    # the nearest who does
var keels := {}                   # a ship -> her keel
var prey: Foe                     # whom a torpedo would go for now
var motes: MultiMeshInstance3D
var air_t := 0.0
var told_t := 0.0
var sunk := 0


func _init(game: Game) -> void:
	super(game)


func tricky() -> bool:
	return true


func deep() -> bool:
	return under and g.state in ["fly", "won"]


## Water deep enough to dive into.
func swims(at: Vector3) -> bool:
	return World.land(at.x, at.z) < SHALLOW


func fresh() -> void:
	tubes = float(TUBES)


func again() -> void:
	under = false
	for f in g.player.flames:
		f.visible = true
	by_itself = 0
	since = 9.0
	heard.clear()


func needs() -> bool:
	return tubes < TUBES - 0.5


func away() -> void:
	under = false
	Snd.muffle(false)
	for q: Dictionary in eels + charges:
		(q.n as Node3D).queue_free()
	eels.clear()
	charges.clear()


# ---------------------------------------------------------------- the hands

func trick(_held: bool) -> void:
	var p := g.player
	if p.wheels:
		g.hands.say("FIRST INTO THE AIR", Pix.DIM)
		return
	if under:
		by_itself = 1 if by_itself != 1 else 0
		g.used["kit_dipper_up"] = true
		g.hands.say("UP AND OUT" if by_itself == 1 else "STAYS DOWN", Pix.BLUE)
	elif by_itself == -1:
		by_itself = 0
		g.hands.say("STAYS UP", Pix.DIM)
	elif _way_in() == Vector3.INF:
		g.hands.say("NO DEEP WATER AHEAD", Pix.GOLD)
		Snd.play("empty", -8.0)
		return
	else:
		by_itself = -1
		g.used["kit_dipper_in"] = true
		g.hands.say("DOWN INTO THE SEA", Pix.BLUE)
	Snd.play("detent", -3.0, 0.9)


## Where it would go in if it dived now: straight ahead, twenty degrees down. INF: no water there, or not deep enough.
func _way_in() -> Vector3:
	var p := g.player
	var on := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	for down: float in [0.36, 0.55, 0.8]:
		var far := maxf(p.position.y, 0.0) / tan(down)
		var q := p.position + on * far
		if swims(q) and swims(q + on * 220.0) and swims(q + on * 420.0) and World.solid_y(q.x - on.x * far * 0.5, q.z - on.z * far * 0.5) < p.position.y * 0.45:
			return Vector3(q.x, 0, q.z)
	return Vector3.INF


## Down there the trigger and the button for missiles are the same: a torpedo. Once for every pull.
func trigger(_dt: float) -> bool:
	if not under:
		return false
	if not pressed:
		pressed = true
		_torpedo()
	return true


func release() -> bool:
	if not under:
		return false
	_torpedo()
	return true


# ---------------------------------------------------------------- in and out

func touch() -> bool:
	if g.state != "fly":
		return false
	if under:
		return true
	var p := g.player
	if p.wheels or not swims(p.position):
		return false
	if since < 1.0 and p.vel.y > 0.0:
		return p.position.y < 12.0
	if p.position.y < 1.6 and p.vel.y < 0.5:
		_goes_in()
		return true
	return p.position.y < 3.0


func _goes_in() -> void:
	var p := g.player
	under = true
	by_itself = 0
	since = 0.0
	var way := p.vel.normalized() if p.vel.length() > 5.0 else p.ahead()
	yaw = atan2(-way.x, -way.z)
	pitch = clampf(asin(clampf(way.y, -1.0, 1.0)), -STEEP, -0.10)
	fast = p.speed
	p.position.y = -1.0
	var at := Vector3(p.position.x, 0.8, p.position.z)
	for i in 22:                                      # (no ring as at a ship's side: he sees it from below at once)
		var a := randf() * TAU
		g.fx.puff(at + way * randf_range(-6, 16), Vector3(cos(a), 0, sin(a)) * randf_range(4, 22) + Vector3.UP * randf_range(12, 48), 3.0, randf_range(5, 11), randf_range(0.6, 1.5), Color(0.95, 0.98, 1.0), 4, -16.0, 1.3)
	Snd.play("splash", 1.0, 0.8)
	Snd.rumble(0.9, 0.7, 0.3)
	g.shake = maxf(g.shake, 0.7)
	g.used["kit_dipper_in"] = true
	if fast > TOO_FAST:
		g.hit_me(float(g.plane.hull) * clampf((fast - TOO_FAST) / 60.0, 0.15, 1.2), at, true, "the water")
		if g.state == "fly":
			g.say_feed("%d MPH: TOO FAST FOR THE WATER" % Pix.mph(fast), Pix.RED)
		elif g.state == "crash":
			return
	for m in g.rockets:                               # nothing follows him down there
		if not m.mine and m.target == p:
			m.lost = true


func _comes_out() -> void:
	var p := g.player
	under = false
	by_itself = 0
	since = 0.0
	var way := _way()
	p.position.y = 1.2
	p.speed = maxf(fast, 105.0)
	p.vel = way * p.speed
	p.face(way)
	p.rates = Vector3.ZERO
	p.lever = maxf(p.lever, 1.0)
	p.rpm = 1.0
	p.thrust = 1.0
	p.hop = 0
	p.hop_in = false
	p.notch = 0
	for f in p.flames:
		f.visible = true
	g.aim.look_at_dir(way)
	var at := Vector3(p.position.x, 0.8, p.position.z)
	g.fx.splash(at, 24.0)
	for i in 14:                                      # it takes a piece of the sea along
		g.fx.puff(at + way * i * 2.0, way * randf_range(20, 70) + Fx.anywhere() * 7.0, 2.0, randf_range(5, 9), randf_range(0.6, 1.3), Color(0.94, 0.98, 1.0), 4, -14.0, 1.1)
	Snd.play("splash", 2.0, 1.1)
	Snd.play("light", -4.0)
	Snd.rumble(1.0, 0.6, 0.35)
	g.shake = maxf(g.shake, 0.6)
	g.used["kit_dipper_up"] = true


func _way() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func flies(dt: float) -> bool:
	since += dt
	if under:
		_swim(dt)
		return true
	if by_itself == -1:
		return _dives(dt)
	return false


## It flies itself down to the water. Whoever takes the stick has it back.
func _dives(dt: float) -> bool:
	var p := g.player
	var to := _way_in()
	if to == Vector3.INF or (g.pad.steer as Vector2).length() > 0.45:
		by_itself = 0
		g.hands.say("NO DEEP WATER AHEAD" if to == Vector3.INF else "YOU HAVE IT", Pix.GOLD if to == Vector3.INF else Pix.DIM)
		return false
	p.auto = true
	p.guided = false
	p.gear_out = false
	p.push = 0.0
	p.brake = p.speed > 150.0
	var off := to - p.position
	p.aim_at(off.normalized(), 2.2)
	p.fly(dt)
	return true


## A moment under water: no wing carries it and no air holds it, it goes where its nose points. All ways of steering are the same here but one: in AIM the nose comes after the circle.
func _swim(dt: float) -> void:
	var p := g.player
	var s: Vector2 = g.pad.steer
	var turn := s.x
	var rise := s.y
	if Snd.aims():
		var to := g.aim.dir()
		turn = clampf(-wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI) * 2.4 + s.x, -1.0, 1.0)
		rise = clampf((asin(clampf(to.y, -1.0, 1.0)) - pitch) * 2.6, -1.0, 1.0)
		if by_itself == 1 and (g.pad.aim as Vector2).length() + (g.pad.aim_mouse as Vector2).length() * 40.0 > 0.6:
			by_itself = 0
	elif by_itself == 1 and absf(s.y) > 0.5:
		by_itself = 0
	# ---- how fast
	var share: float = clampf(p.push, 0.0, 1.0) * 0.65 + 0.35 if Snd.easy() else clampf(p.lever, 0.0, 1.0)
	var to_go := lerpf(SWIMS.x, SWIMS.y, share)
	if g.pad.brake:
		to_go = SWIMS.x
	var floor_here := World.land(p.position.x, p.position.z)
	var no_room := floor_here > SHALLOW + 1.0
	if by_itself == 1 or no_room:
		rise = clampf((0.72 - pitch) * 3.0, -1.0, 1.0)
		to_go = SWIMS.y
	var firm := smoothstep(3.0, 26.0, fast)
	yaw -= turn * TURNS * firm * dt
	pitch = clampf(pitch + rise * RISES * lerpf(0.45, 1.0, firm) * dt, -STEEP, STEEP)
	if absf(rise) < 0.05 and not Snd.aims():
		pitch = move_toward(pitch, 0.0, dt * 0.22)
	# ---- the ground: it lifts its nose by itself, as late as it can
	var way := _way()
	var need := 0.0
	for i in range(0, 8):
		var secs := 0.35 * i
		var q := p.position + way * fast * secs
		need = maxf(need, (World.land(q.x, q.z) + FLOOR - q.y) / maxf(fast * maxf(secs, 0.3), 4.0))
	if need > 0.0:
		pitch = move_toward(pitch, minf(maxf(pitch, 0.0) + need, STEEP), dt * (1.2 + need * 2.0))
		if p.position.y < floor_here + 3.0:
			p.position.y = floor_here + 3.0
	# ---- the surface
	var leaves := pitch > 0.24 and p.position.y > LEAPS_FROM
	if leaves:
		fast = move_toward(fast, LEAPS, 105.0 * dt)
	else:
		fast = move_toward(fast, to_go, (24.0 if fast < to_go else 30.0 + fast * 0.9) * dt)
	way = _way()
	var was := p.vel
	var v := way * fast
	p.position += v * dt
	if p.position.y > -0.6 and since > 0.6:
		_comes_out()
		return
	if p.position.y > PEEPS and since > 0.6:
		if pitch <= 0.24 and need <= 0.0 and not no_room and by_itself != 1:
			p.position.y = move_toward(p.position.y, PEEPS, dt * 6.0)
			pitch = minf(pitch, 0.0) if not Snd.aims() else minf(pitch, 0.10)
	_like_a_plane(v, (v - was) / maxf(dt, 0.001), turn, dt)
	told_t -= dt
	if no_room and told_t <= 0.0:
		told_t = 4.0
		g.hands.say("TOO SHALLOW: UP AND OUT", Pix.GOLD)


## Everything the rest of the game asks of a plane, for one that swims.
func _like_a_plane(v: Vector3, _pull: Vector3, turn: float, dt: float) -> void:
	var p := g.player
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	p.frame = b
	p.att = p.att.slerp(b * Basis(Vector3.BACK, -turn * 0.62), 1.0 - exp(-4.5 * dt)).orthonormalized()
	p.vel = v
	p.speed = v.length()
	p.mach = 0.0
	p.ias = p.speed
	p.gee = 1.0
	p.aoa = 0.0
	p.slip = 0.0
	p.bank = 0.0
	p.rates = Vector3.ZERO
	p.stalled = false
	p.boost = false
	p.brake = false
	p.gear_out = false
	p.gear = move_toward(p.gear, 0.0, dt)
	p.flap = move_toward(p.flap, 0.0, dt)
	p.notch = 0
	p.hop = 0
	p.hop_in = false
	p.hover = 0.0
	p.swing = move_toward(p.swing, 1.0, dt * 1.3)
	p.rpm = clampf(fast / SWIMS.y, 0.1, 1.0) * 0.35
	p.thrust = 0.0
	p.steer = p.steer.lerp(Vector2(turn, 0.0), 1.0 - exp(-8.0 * dt))
	p.air_t += dt
	p.low = p.position.y - World.land(p.position.x, p.position.z)
	p.auto = Snd.easy()
	for f in p.flames:                                # (nothing burns down here)
		f.visible = false


# ---------------------------------------------------------------- every moment

func tick(dt: float) -> void:
	if not g.pad.fire:
		pressed = false
	if tubes < TUBES:
		tubes = minf(tubes + dt / LOADS_S, float(TUBES))
	_look_for()
	if under:
		_bubbles(dt)
		_listen(dt)
	elif not heard.is_empty() and since > 4.0:
		heard.clear()
		hears = null


func always(dt: float) -> void:
	g.world.ready_to_dive()
	for q: Dictionary in eels.duplicate():
		if _runs(q, dt):
			eels.erase(q)
			(q.n as Node3D).queue_free()
	for q: Dictionary in charges.duplicate():
		if _sinks(q, dt):
			charges.erase(q)
			(q.n as Node3D).queue_free()
	_show_keels()
	_show_motes()
	if deep():
		g.world.lamps(g.player.position + g.player.att * Vector3(0, 0, -11.0), -g.player.att.z)
	Snd.muffle(deep() and g.cam.position.y < 0.0)


func _bubbles(dt: float) -> void:
	air_t -= dt
	if air_t > 0.0:
		return
	air_t = lerpf(0.16, 0.035, clampf(fast / SWIMS.y, 0.0, 1.0))
	var p := g.player
	var back := p.position + p.att * Vector3(0, 0.12, 8.6) * float(g.plane.size)
	g.fx.puff(back + Fx.anywhere() * 0.9, p.vel * 0.25 + Fx.anywhere() * 2.0, 0.35, randf_range(0.7, 1.5), randf_range(0.8, 1.9), Color(0.80, 0.94, 1.0), 4, 5.0, 1.4)
	if since < 2.4:                                   # what it has torn down with it
		for i in 3:
			g.fx.puff(p.position + p.att * Vector3(randf_range(-6, 6), randf_range(-1, 2), randf_range(-12, 12)), p.vel * 0.15 + Fx.anywhere() * 3.0, 0.4, randf_range(0.8, 1.9), randf_range(0.7, 1.6), Color(0.88, 0.97, 1.0), 4, 9.0, 1.5)


# ---------------------------------------------------------------- torpedoes

func can_hit(f: Foe) -> bool:
	return is_instance_valid(f) and f.side == 1 and f.kind == "sea" and f.alive() and (not f.shut or f.type == "sub") and not f.fled


## Whom one would go for: the ship he has picked, or the one nearest to where the nose points.
func _look_for() -> void:
	prey = null
	if not under:
		return
	var p := g.player
	if is_instance_valid(g.choice.who) and can_hit(g.choice.who) and g.choice.who.position.distance_to(p.position) < EEL_FAR * 1.3:
		prey = g.choice.who
		return
	var least := 0.62
	for f in g.foes:
		if f.kind == "sea" and can_hit(f):
			var to := f.position - p.position
			if to.length() < EEL_FAR:
				var a := Vector2(_way().x, _way().z).angle_to(Vector2(to.x, to.z))
				a = absf(a) + to.length() * 0.00006
				if a < least:
					least = a
					prey = f


func _torpedo() -> void:
	if tubes < 1.0:
		Snd.play("empty", -7.0)
		g.hands.say("TUBES EMPTY: ONE MORE IN %d S" % ceili((1.0 - tubes) * LOADS_S), Pix.RED)
		return
	tubes -= 1.0
	var p := g.player
	var n := Models.make("tin_fish", 1.35, 0.0)
	add_child(n)
	var side := 1.0 if int(tubes) % 2 == 0 else -1.0
	n.position = p.position + p.att * Vector3(side * 0.6, -1.2, -5.4) * float(g.plane.size)
	n.basis = p.att
	eels.append({"n": n, "v": -p.att.z * maxf(fast + 14.0, 34.0), "t": 0.0, "f": prey})
	g.used["kit_dipper_eel"] = true
	g.fired += 1
	g.bombs_out += 1
	Snd.play("release", 0.0, 0.62)
	Snd.play("whoosh", -4.0, 0.7)
	Snd.rumble(0.5, 0.3, 0.2)
	for i in 8:
		g.fx.puff(n.position + Fx.anywhere() * 1.5, p.vel * 0.7 + Fx.anywhere() * 4.0, 0.8, randf_range(1.6, 3.0), randf_range(0.6, 1.3), Color(0.9, 0.98, 1.0), 4, 7.0, 1.4)


func draught(f: Foe) -> float:
	return float(DRAUGHT.get(f.type, clampf(f.foot.size.x * 0.30, 1.8, 11.0)))


## On its way: to her keel, a little ahead of her. True = that was all.
func _runs(q: Dictionary, dt: float) -> bool:
	var n: Node3D = q.n
	q.t += dt
	var v: Vector3 = q.v
	var now := v.normalized()
	var speed := move_toward(v.length(), EEL, 30.0 * dt)
	var f: Foe = q.f if is_instance_valid(q.f) and can_hit(q.f) else null
	if f and q.t > 0.35:
		var goal := f.position
		goal.y = -draught(f) * 0.75 if f.type != "sub" or f.position.y > -4.0 else f.position.y
		goal += f.vel * minf(n.position.distance_to(goal) / speed, 12.0)
		var to := (goal - n.position).normalized()
		var a := now.angle_to(to)
		if a > 0.001:
			now = now.slerp(to, minf(1.0, EEL_TURNS * dt / a)).normalized()
	v = now * speed
	n.position += v * dt
	if n.position.y > -1.0:                           # it doesn't jump
		n.position.y = -1.0
		v.y = minf(v.y, 0.0)
	q.v = v
	n.basis = Basis.looking_at(now, Vector3.UP if absf(now.y) < 0.97 else Vector3.BACK)
	if fmod(q.t, 0.05) < dt:
		g.fx.puff(n.position - now * 3.5, v * 0.1 + Fx.anywhere(), 0.35, randf_range(0.9, 1.7), 1.8, Color(0.86, 0.97, 1.0), 4, 4.0, 1.2)
		if n.position.y > -9.0 and g.cam.position.y > 0.0:      # seen from above: its white street
			g.fx.puff(Vector3(n.position.x, 0.4, n.position.z), Fx.anywhere() * 0.5, 0.9, randf_range(3.6, 5.6), 9.0, Color(0.94, 0.99, 1.0), 4, 0.0, 0.3)
	for s in g.foes.duplicate():
		if s.kind != "sea" or not can_hit(s):
			continue
		if s.type == "sub" and s.shut:
			if s.position.distance_to(n.position) < 17.0:
				g.convoy.subs.shaken(s.position, 60.0, true)
				_bursts(n.position, s)
				return true
		elif n.position.y > -draught(s) - 3.0 and TinFish.under(s, n.position - s.position):
			_strikes(s, n.position)
			return true
	if World.land(n.position.x, n.position.z) > n.position.y - 0.5:
		_bursts(n.position, null)
		return true
	return q.t > EEL_S


func _strikes(f: Foe, at: Vector3) -> void:
	var up := Vector3(at.x, 1.0, at.z)
	g.fx.splash(up, 46.0)
	g.ship.sea.column(up, 62.0, Color.WHITE)
	g.fx.boom(up + Vector3.UP * 5.0, 26.0)
	g.fx.debris(up + Vector3.UP * 6.0, 10, 44.0, 1.5, Color(0.30, 0.30, 0.34))
	_bursts(at, f)
	g.bang(up, 1.7)
	g.landed += 1
	g.bombs_in += 1
	g.harm(f, HURTS * float(WARSHIP.get(f.type, 1.0)), up)
	if f.alive():
		g.say_feed("%s HIT: %d%% LEFT" % [f.t.title, maxi(int(f.hp / f.full * 100.0), 1)], Pix.GOLD)
	else:
		sunk += 1


## What it looks like down there: a flash, a ball of white, and it all goes up.
func _bursts(at: Vector3, _f: Foe) -> void:
	g.fx.light(at, 90.0, 0.35)
	g.fx.puff(at, Vector3.ZERO, 5.0, 16.0, 0.16, Color(1.0, 0.98, 0.9), 5)
	for i in 26:
		var d := Fx.anywhere()
		g.fx.puff(at + d * 2.0, d * randf_range(10, 34), 1.6, randf_range(4.0, 9.0), randf_range(0.7, 2.2), Color(0.86, 0.96, 1.0), 4, 12.0, 2.2)
	if g.cam.position.y < 0.0:
		Snd.at("boom2", at, g.cam, 2.0)
		g.shake = maxf(g.shake, clampf(1.0 - at.distance_to(g.player.position) / 260.0, 0.0, 1.0) * 0.8)


# ---------------------------------------------------------------- those who listen

func hears_at() -> float:
	return (240.0 + fast * 13.5) * lerpf(1.0, 0.62, clampf(-g.player.position.y / 62.0, 0.0, 1.0))


func _listen(dt: float) -> void:
	ears_t -= dt
	var p := g.player
	for f: Variant in throw_t.keys():
		throw_t[f] = float(throw_t[f]) - dt
	if ears_t > 0.0:
		return
	ears_t = 0.25
	hears = null
	var least := 1e9
	for f in g.foes:
		if f.side != 1 or f.kind != "sea" or not f.alive() or f.shut:
			continue
		var ears := float(EARS.get(f.type, 0.0))
		if ears <= 0.0:
			continue
		var d := Vector2(f.position.x - p.position.x, f.position.z - p.position.z).length()
		var id := f.get_instance_id()
		var long := float(heard.get(id, 0.0))
		long = minf(long + 0.25, 14.0) if d < hears_at() * ears else maxf(long - 0.18, 0.0)
		heard[id] = long
		if long < 2.6:
			continue
		if d < least:
			least = d
			hears = f
			if long < 2.9 and told_t <= 0.0:
				told_t = 5.0
				g.hands.say("%s HEARS YOU: SLOW DOWN, OR AWAY" % f.t.title, Pix.RED)
				Snd.play("ping", -2.0)
				g.used["kit_dipper_ears"] = true
		if d < THROWS and float(throw_t.get(id, 0.0)) <= 0.0:
			throw_t[id] = EVERY_S / ears
			_throws(f, long)


## Three barrels: where he will be when they get that deep, more or less. The longer she has been hearing him, the better.
func _throws(f: Foe, long: float) -> void:
	var p := g.player
	var deep_at := clampf(p.position.y + randf_range(-6.0, 6.0), World.land(p.position.x, p.position.z) + 2.0, -6.0)
	var secs := 1.9 - deep_at / SINKS
	var wrong := lerpf(62.0, 16.0, clampf(long / 12.0, 0.0, 1.0))
	for i in 3:
		var n := Models.make("charge", 1.7, 0.0)
		add_child(n)
		n.position = f.position + Vector3.UP * 6.0
		var to := p.position + p.vel * secs * 0.85 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * wrong
		to.y = 0.0
		charges.append({"n": n, "from": n.position, "to": to, "t": -0.35 * i, "deep": deep_at + randf_range(-3, 3), "in": false})
	Snd.at("clank", f.position, g.cam, 2.0)


func _sinks(q: Dictionary, dt: float) -> bool:
	var n: Node3D = q.n
	q.t += dt
	n.visible = q.t > 0.0
	if q.t <= 0.0:
		return false
	n.rotate(Vector3(0.6, 0.2, 0.77).normalized(), dt * 2.6)
	if not q["in"]:
		var k: float = q.t / 1.9
		n.position = (q.from as Vector3).lerp(q.to, k) + Vector3.UP * 34.0 * sin(PI * clampf(k, 0.0, 1.0))
		if k >= 1.0:
			q["in"] = true
			n.position.y = 0.0
			g.fx.splash(q.to, 9.0)
			Snd.at("splash", q.to, g.cam, -4.0)
		return false
	n.position.y -= SINKS * dt
	if fmod(q.t, 0.12) < dt:
		g.fx.puff(n.position + Vector3.UP, Fx.anywhere(), 0.4, randf_range(0.8, 1.6), 1.6, Color(0.86, 0.96, 1.0), 4, 5.0, 1.0)
	if n.position.y > float(q.deep) and n.position.y > World.land(n.position.x, n.position.z) + 1.0:
		return false
	var at := n.position
	_bursts(at, null)
	g.ship.sea.column(Vector3(at.x, 0.5, at.z), clampf(46.0 + at.y * 0.4, 16.0, 46.0), Color.WHITE)
	var d := at.distance_to(g.player.position)
	if under and d < 40.0:
		g.hit_me(lerpf(46.0, 4.0, smoothstep(10.0, 40.0, d)), at, true, "depth charge")
		Snd.rumble(1.0, 1.0, 0.4)
	return true


# ---------------------------------------------------------------- what others see of him

func seen(_f: Foe) -> float:
	if not deep():
		return 1.0
	return 0.0 if g.player.position.y < HIDDEN else 0.12


func near() -> float:
	return 1.0 if not deep() else (0.0 if g.player.position.y < HIDDEN else 0.25)


# ---------------------------------------------------------------- how it looks

## Ships as one sees them from below. (Their models end at the water.)
func _show_keels() -> void:
	var on := deep() and g.cam.position.y < 0.0
	for id: int in keels.keys():
		var f: Variant = instance_from_id(id)
		if not on or not is_instance_valid(f) or not (f as Foe).alive() or (f as Foe).position.distance_to(g.player.position) > 700.0:
			(keels[id] as Node3D).queue_free()
			keels.erase(id)
	if not on:
		return
	for f in g.foes:
		if f.kind != "sea" or not f.alive() or f.type == "sub" or f.position.distance_to(g.player.position) > 660.0:
			continue
		var id := f.get_instance_id()
		if not keels.has(id):
			var m := Models.make("keel", 1.0, 0.0)
			add_child(m)
			keels[id] = m
		var b := Basis(Vector3.UP, atan2(f.frame.z.x, f.frame.z.z))
		(keels[id] as Node3D).global_transform = Transform3D(b.scaled_local(Vector3(f.foot.size.x * 0.94, draught(f), f.foot.size.z * 0.98)), Vector3(f.position.x, 0.02, f.position.z) + b * Vector3(f.foot.get_center().x, 0, f.foot.get_center().z))


## Small things that drift in the water: without them nobody sees how fast he is. They stay where they are, and the shader brings those he has passed round to the front again.
func _show_motes() -> void:
	var on := deep() and g.cam.position.y < 0.0
	if motes == null:
		if not on:
			return
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mm.mesh = q
		mm.instance_count = MOTES
		for i in MOTES:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf(), randf(), randf()) * 90.0))
		motes = MultiMeshInstance3D.new()
		motes.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = preload("res://motes.gdshader")
		motes.material_override = m
		motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		motes.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
		add_child(motes)
	motes.visible = on


func sounds(_dt: float) -> void:
	var on := deep()
	Snd.loop("deep", -15.0 if on else -60.0, 0.9 + 0.25 * clampf(fast / SWIMS.y, 0.0, 1.0))
	Snd.loop("screw", -26.0 + 13.0 * clampf(fast / SWIMS.y, 0.0, 1.0) if on else -60.0, 0.6 + 0.6 * clampf(fast / SWIMS.y, 0.0, 1.2))


func tips() -> Array:
	return [["kit_dipper_in", 4.0, "OVER THE SEA, %s: IT DIVES IN.  OR JUST FLY INTO IT" % Main.key("seat")]] if not under else [
		["kit_dipper_eel", 0.0, "%s: A TORPEDO.  IT FINDS THE SHIP AHEAD OF YOU" % Main.key("rocket")], ["kit_dipper_up", 14.0, "%s: UP, AND OUT WITH A LEAP" % Main.key("seat")]]


# ---------------------------------------------------------------- what he reads

func draw(c: Control, w: float, h: float) -> void:
	if not deep():
		if by_itself == -1:
			var to := _way_in()
			if to != Vector3.INF:
				var q := (c.get_parent() as Hud)._see(to)
				if q.z > 0.0:
					(c.get_parent() as Hud)._bracket(c, Vector2(q.x, q.y).round(), 9.0, Pix.BLUE, 4.0)
		return
	var hud := c.get_parent() as Hud
	var p := g.player
	# ---- from the surface to the ground, and where he is between them
	var x := w - 14.0
	var y0 := 78.0
	var y1 := h - 92.0
	var most := maxf(-World.land(p.position.x, p.position.z), 12.0)
	Pix.panel(c, Rect2(x - 5.0, y0 - 5.0, 15.0, y1 - y0 + 10.0), Color(0.03, 0.09, 0.13, 0.55), Color(0.3, 0.5, 0.6, 0.6))
	for i in int((y1 - y0) / 3.0):
		c.draw_rect(Rect2(x, y0 + i * 3.0, 1, 1), Color(Pix.BLUE, 0.7))
	c.draw_rect(Rect2(x - 3.0, y0, 9, 1), Pix.PAPER)
	c.draw_rect(Rect2(x - 3.0, y1, 9, 2), Pix.GOLD)
	var hide := lerpf(y0, y1, clampf(-HIDDEN / most, 0.0, 1.0))
	c.draw_rect(Rect2(x - 2.0, hide, 7, 1), Pix.GREEN)
	var me := lerpf(y0, y1, clampf(-p.position.y / most, 0.0, 1.0))
	for i in 4:
		c.draw_rect(Rect2(x - 5.0 - i, roundf(me) - i, 1, i * 2 + 1), Pix.PAPER)
	Pix.text(c, Vector2(x - 12.0, me - 3.0), "%d M" % int(-p.position.y), Pix.PAPER if p.position.y < HIDDEN else Pix.GOLD, 1, 2)
	# ---- tubes, and who hears him
	var o := Vector2(w - 168.0, 34.0)
	Pix.panel(c, Rect2(o, Vector2(164, 35)), Color(0.03, 0.09, 0.13, 0.62), Color(0.3, 0.45, 0.55, 0.7))
	Pix.text(c, o + Vector2(5, 5), "TORPEDOES", Pix.DIM)
	for i in TUBES:
		var full := clampf(tubes - i, 0.0, 1.0)
		c.draw_rect(Rect2(o.x + 72.0 + i * 15.0, o.y + 6.0, 12, 4), Color(0.25, 0.29, 0.34))
		c.draw_rect(Rect2(o.x + 72.0 + i * 15.0, o.y + 6.0, roundf(12.0 * full), 4), Pix.PAPER if full >= 1.0 else Pix.DIM)
	var word := "NOBODY HEARS YOU"
	var col := Pix.GREEN
	if hears != null and is_instance_valid(hears):
		word = "%s HEARS YOU" % str(hears.t.title).left(14)
		col = Pix.RED if fmod(g.clock, 0.5) < 0.35 else Pix.FIRE
	elif p.position.y > HIDDEN:
		word = "THEY CAN SEE YOU: DEEPER"
		col = Pix.GOLD
	Pix.text(c, o + Vector2(5, 15), word, col)
	Pix.text(c, o + Vector2(5, 25), "%s: UP AND OUT" % Main.key("seat") if by_itself != 1 else "GOING UP", Pix.PAPER if by_itself != 1 else Pix.BLUE)
	# ---- whom the next one goes for
	if prey != null and is_instance_valid(prey):
		var at := prey.position
		at.y = -draught(prey) * 0.6 if prey.type != "sub" else prey.position.y
		var q := hud._see(at)
		if q.z > 0.0 and q.x > 8.0 and q.x < w - 8.0 and q.y > 8.0 and q.y < h - 8.0:
			var r := clampf(prey.foot.size.z * 0.5 / maxf(g.cam.position.distance_to(at) * tan(deg_to_rad(g.cam.fov * 0.5)), 1.0) * h * 0.5, 9.0, 60.0)      # (the usual frame is there already)
			var says := "%s: TORPEDO" % Main.key("rocket") if tubes >= 1.0 else "LOADING: %d S" % ceili((1.0 - tubes) * LOADS_S)
			Pix.panel(c, Rect2(roundf(q.x - Pix.wide(says) * 0.5) - 3.0, roundf(q.y + r) + 7.0, Pix.wide(says) + 6.0, 11.0), Color(0.03, 0.09, 0.13, 0.65), Color(Pix.GOLD, 0.7))
			Pix.text(c, Vector2(q.x, q.y + r + 9.0).round(), says, Pix.GOLD if tubes >= 1.0 else Pix.DIM, 1, 1)
		else:
			hud._edge(c, q, Pix.GOLD, w, h, 5.0)
	for e: Dictionary in charges:                     # what comes down on him
		var n: Node3D = e.n
		if e["in"] and n.position.distance_to(p.position) < 160.0:
			var q := hud._see(n.position)
			if q.z > 0.0:
				hud._bracket(c, Vector2(q.x, q.y).round(), 5.0, Pix.RED, 2.0)
