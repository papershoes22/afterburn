extends Kit
## POTOO, the ghost bird: half OSPREY, half AC-130, and hard to see (Planes: stealth; veil.gd). It flies like OSPREY. Whoever sits down at its guns has a helicopter that hangs in the air by itself, with its
## left side to the place he is looking at (`_hang`): the left stick slides it round that place, and up and down. The three guns are the AC-130's (seats.gd). The button for missiles sends one of eight
## out of its mouth to wherever the sight lies.
## Every shot gives it away for a moment, the small gun much less than the big one (`bang`). Hanging still and silent it is seen even less.

const KEEPS := Vector2(430.0, 950.0)      # so near and so far from the place it hangs (metres, on the flat). Nearer than 420 anybody sees it (Veil.CLOSE)
const SLIDES := 27.0              # m/s, round the place
const LIFTS := 13.0
const STOPS := 15.0               # m/s2: from the wing's speed to standing still
const TURNS := 0.85               # rad/s
const LEAST := 85.0               # over whatever stands or rises below
const MOST := 1300.0              # over the place, like the AC-130: higher up nothing could reach it, and it everything
const HOVER := 0.918              # the rings, upright
const BANGS: Array[float] = [0.32, 0.60, 1.0]      # how much of a gunshot each of the three gives away
const STILL := 0.65               # so much of the usual is seen of it while it hangs there and says nothing
const REACH := 2200.0             # further away than this nobody is worth sitting at the guns for
const AGAIN_S := 0.7              # from one missile to the next
const NEAR := 45.0                # a missile takes whoever is so near the sight

var hangs := false
var v := Vector3.ZERO
var yaw := 0.0
var wait := 0.0
var last := 0                     # which gun has shot last
var alone_t := 0.0                # so long nobody has been in reach of the guns


func bang() -> float:
	return BANGS[last]


func seen(_f: Foe) -> float:
	return STILL if hangs and v.length() < 8.0 and g.veil.loud <= 0.0 else 1.0


func flies(dt: float) -> bool:
	if g.seats.at != "guns" or g.player.wheels:
		if hangs:
			_hand_back()
		return false
	if not hangs:
		hangs = true
		v = g.player.vel
		yaw = atan2(-g.player.att.z.x, -g.player.att.z.z)
		g.used["kit_potoo_hang"] = true
	_hang(dt)
	return true


## His hands are back on the sticks: it stands in the air, and stays there.
func _hand_back() -> void:
	hangs = false
	var p := g.player
	p.vel = v
	p.speed = v.length()
	p.to_hover()
	p.hop_in = true
	p.rates = Vector3.ZERO
	g.aim.reset()


## A moment of hanging there: its left side to the place, never too near and never too far, and over every hill.
func _hang(dt: float) -> void:
	var p := g.player
	var s: Vector2 = g.pad.steer
	if Snd.opt.invert:                                # (that is for flying; here up is up)
		s.y = -s.y
	var to := (g.seats.spot - p.position) * Vector3(1, 0, 1)
	var far := maxf(to.length(), 1.0)
	var on := to / far
	var ahead := on.rotated(Vector3.UP, -PI * 0.5)
	var want := ahead * s.x * SLIDES + on * (clampf(far - KEEPS.y, 0.0, 22.0) - clampf(KEEPS.x - far, 0.0, 16.0))
	var under := maxf(World.solid_y(p.position.x, p.position.z), g.town.roof_at(p.position.x, p.position.z, 20.0) if g.town else 0.0)
	for i in range(1, 7):                             # (and what it is sliding towards)
		var q := p.position + v * i * 0.8
		under = maxf(under, maxf(World.solid_y(q.x, q.z), g.town.roof_at(q.x, q.z, 20.0) if g.town else 0.0))
	want.y = s.y * LIFTS
	var top := g.seats.spot.y + MOST - p.position.y
	if top < 40.0:
		want.y = minf(want.y, clampf(top * 0.4, -LIFTS, LIFTS))
	var room := p.position.y - under - LEAST
	if room < 40.0:
		want.y = maxf(want.y, clampf(-room * 0.4, -LIFTS, LIFTS * 1.4))
	var was := v
	v = v.move_toward(want, STOPS * dt)
	p.position += v * dt
	yaw += clampf(wrapf(atan2(-ahead.x, -ahead.z) - yaw, -PI, PI) * 1.6, -TURNS, TURNS) * dt
	var b := Basis(Vector3.UP, yaw)
	var pull := b.inverse() * ((v - was) / maxf(dt, 0.001))      # it leans into what it does
	p.frame = b
	p.att = p.att.slerp(b * Basis(Vector3.RIGHT, clampf(pull.z / 30.0, -0.22, 0.22)) * Basis(Vector3.BACK, clampf(-pull.x / 30.0, -0.22, 0.22)), 1.0 - exp(-3.0 * dt)).orthonormalized()
	p.bank = 0.0
	p.rates = Vector3.ZERO
	p.vel = v
	p.speed = v.length()
	p.mach = p.speed / Craft.sound(p.position.y)
	p.ias = p.speed
	p.gee = 1.0
	p.aoa = 0.0
	p.slip = 0.0
	p.stalled = false
	p.boost = false
	p.hop = 1
	p.hop_in = p.speed < 40.0
	p.hover = 1.0 - smoothstep(20.0, 60.0, p.speed)
	p.nozzle_to = HOVER
	p.nozzle = move_toward(p.nozzle, HOVER, dt * 0.30)
	p.rpm = lerpf(p.rpm, 0.72, 1.0 - exp(-1.5 * dt))
	p.thrust = p.rpm
	p.gear_out = false
	p.gear = move_toward(p.gear, 0.0, dt * 0.6)
	p.air_t += dt
	p.doors_t = maxf(p.doors_t - dt, 0.0)
	p.doors = move_toward(p.doors, 1.0 if p.doors_t > 0.0 else 0.0, dt * (4.5 if p.doors_t > 0.0 else 1.4))


func tick(dt: float) -> void:
	wait -= dt
	if g.seats.at != "guns":
		last = 0
		return
	if g.pad.fire and int(g.seats.left[g.seats.gun]) > 0:
		last = g.seats.gun
	_too_far(dt)
	if g.pad.rocket:
		g.pad.rocket = false
		_hell()


## He has sat down too early: from here nobody is in reach, and hanging there it hardly gets on.
func _too_far(dt: float) -> void:
	var near := 1e9
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and (f.kind in Foe.GROUND or f.kind == "sea"):
			near = minf(near, Vector2(f.position.x - g.player.position.x, f.position.z - g.player.position.z).length())
	alone_t = alone_t + dt if near < 1e9 and near > REACH else 0.0
	if alone_t > 3.0:
		alone_t = -9.0
		g.hands.say("NOBODY NEARER THAN %.1f KM.  %s: FLY CLOSER" % [near / 1000.0, Main.key("seat")], Pix.GOLD)


## One out of its mouth, to whoever is nearest to the sight, or to the place itself.
func _hell() -> void:
	if wait > 0.0:
		return
	if g.rack < 1.0:
		Snd.play("empty", -8.0)
		return
	wait = AGAIN_S
	var it: Foe = null
	var least := NEAR
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and not f.t.has("flat"):
			var d := f.gap_to(g.seats.spot) if f.kind in Foe.GROUND else f.position.distance_to(g.seats.spot)
			if d < least:
				least = d
				it = f
	if it == null:
		g.choice._new_spot(null, g.seats.spot)
		it = g.choice.spot
	last = 1
	g.used["kit_potoo_hell"] = true
	g.mark = it
	g.lock = 1.0
	g.missile_away()
	var m: Missile = g.rockets.back()
	m.position = g.player.position + g.player.att * Vector3(0, -1.1, -6.6) * float(g.plane.size)
	m.vel = v + (-g.player.att.z * 0.35 + (it.position - g.player.position).normalized() + Vector3.UP * 0.22).normalized() * 55.0
	m.speed = 70.0
	m.turn = 4.2                                      # (they come out beside the way they have to go)
	m.life = 10.0


func again() -> void:
	hangs = false
	alone_t = 0.0
	v = Vector3.ZERO


func tips() -> Array:
	return [["kit_potoo_hang", 4.0, "%s: AT THE GUNS IT HANGS THERE BY ITSELF" % Main.key("seat")]]
