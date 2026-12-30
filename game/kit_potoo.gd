extends Kit
## POTOO, the ghost bird: half OSPREY, half AC-130, and hard to see and to hear (Planes: stealth, quiet; veil.gd). It flies like OSPREY. Whoever sits down at its guns has a helicopter that flies right over
## the place by itself and hangs there (`_hang`): the left stick slides it anywhere, two buttons lift it and let it down, and where he looks for longer it comes along. The three guns are the AC-130's
## (seats.gd), but in a turret under the belly that also points straight down. The button for missiles sends one of eight out of its mouth to wherever the sight lies.
## Quiet: from HUSH metres up nobody below notices the two small guns (`bang`, `near`); the big one and the missiles give it away for a moment. (At first it hung nearly 900 m beside the place, looked down
## at thirty degrees, and everybody knew where it was as soon as the 40 mm spoke: look_potoo.tscn measures all that.)

const SLIDES := 34.0              # m/s, wherever the stick says
const COMES := 95.0               # ... and by itself, over to the place
const LIFTS := 15.0
const STOPS := 17.0               # m/s2: from the wing's speed to standing still
const TURNS := 0.85               # rad/s
const LEANS := 1.15               # what lies further off than so many times its height it flies over to
const LEAST := 85.0               # over whatever stands or rises below
const HUSH := 450.0               # over the place: from here on nobody hears the small guns
const MOST := 1300.0              # over the place, like the AC-130: higher up nothing could reach it, and it everything
const HOVER := 0.918              # the rings, upright
const BANGS: Array[float] = [0.03, 0.05, 0.75]      # how much of a gunshot each of the three gives away
const STILL := 0.65               # so much of the usual is seen of it while it hangs there and says nothing
const NEAR_BY := 0.42             # nobody can miss an ordinary plane within 420 m, this one within 175
const REACH := 6000.0             # further away than this nobody is worth sitting at the guns for
const AGAIN_S := 0.7              # from one missile to the next
const NEAR := 45.0                # a missile takes whoever is so near the sight

var hangs := false
var v := Vector3.ZERO
var yaw := 0.0
var wait := 0.0
var last := 0                     # which gun has shot last
var alone_t := 0.0                # so long nobody has been in reach of the guns
var over := Vector3.ZERO          # where it wants to hang
var far_t := 0.0                  # so long he has been looking far away
var held_off := false             # his hand is on the left stick
var chose_height := false


func bang() -> float:
	return BANGS[last]


func seen(_f: Foe) -> float:
	return STILL if hangs and v.length() < 8.0 and g.veil.loud <= 0.0 else 1.0


func near() -> float:
	return NEAR_BY


func flies(dt: float) -> bool:
	if g.seats.at != "guns" or g.player.wheels:
		if hangs:
			_hand_back()
		return false
	if not hangs:
		hangs = true
		v = g.player.vel
		yaw = atan2(-g.player.att.z.x, -g.player.att.z.z)
		over = g.seats.hub
		far_t = 0.0
		chose_height = false
		g.used["kit_potoo_over"] = true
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


## A moment of hanging there: right over the place, or wherever the left stick slides it, and over every hill.
func _hang(dt: float) -> void:
	var p := g.player
	var s: Vector2 = g.pad.steer
	if Snd.opt.invert:                                # (that is for flying; here up is up)
		s.y = -s.y
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := ahead.cross(Vector3.UP)
	var spot := g.seats.spot
	var off := (spot - p.position) * Vector3(1, 0, 1)
	var tall := maxf(p.position.y - spot.y, 1.0)
	far_t = far_t + dt if off.length() > tall * LEANS else 0.0
	var want: Vector3
	if s.length() > 0.12:                             # his hand on it: where he pushes it, and there it stays
		want = (side * s.x + ahead * s.y) * SLIDES
		over = p.position + v * 0.8
		held_off = true
	else:
		if held_off:
			held_off = false
			far_t = 0.0
		if far_t > 0.7:                               # he looks far away for a while: over there
			over = spot
		var to := (over - p.position) * Vector3(1, 0, 1)
		want = to.normalized() * minf(minf(COMES, sqrt(2.0 * 9.0 * to.length())), to.length() * 0.8)
	var under := maxf(World.solid_y(p.position.x, p.position.z), g.town.roof_at(p.position.x, p.position.z, 20.0) if g.town else 0.0)
	for i in range(1, 9):                             # (and what it is sliding towards)
		var q := p.position + v * i * 0.8
		under = maxf(under, maxf(World.solid_y(q.x, q.z), g.town.roof_at(q.x, q.z, 20.0) if g.town else 0.0))
	want.y = float(g.pad.lift) * LIFTS
	if want.y == 0.0 and not chose_height:            # it settles where nobody hears it, until he says how high
		want.y = clampf((spot.y + HUSH - p.position.y) * 0.35, 0.0, LIFTS)
	chose_height = chose_height or g.pad.lift != 0.0
	var top := spot.y + MOST - p.position.y
	if top < 40.0:
		want.y = minf(want.y, clampf(top * 0.4, -LIFTS, LIFTS))
	var room := p.position.y - under - LEAST
	if room < 40.0:
		want.y = maxf(want.y, clampf(-room * 0.4, -LIFTS, LIFTS * 1.8))
		if room < -20.0:                              # (a wall right ahead: first up)
			want *= Vector3(0.3, 1, 0.3)
	var was := v
	v = v.move_toward(want, STOPS * dt)
	p.position += v * dt
	# ---- what lies off to the side it turns its nose to; from right above nothing turns
	if off.length() > tall * 0.55:
		yaw += clampf(wrapf(atan2(-off.x, -off.z) - yaw, -PI, PI) * 1.2, -TURNS, TURNS) * dt * smoothstep(0.55, 0.9, off.length() / tall)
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
	p.nozzle = move_toward(p.nozzle, HOVER if p.speed < 70.0 else HOVER * 0.6, dt * 0.30)
	p.rpm = lerpf(p.rpm, 0.72, 1.0 - exp(-1.5 * dt))
	p.thrust = p.rpm
	p.gear_out = false
	p.gear = move_toward(p.gear, 0.0, dt * 0.6)
	p.air_t += dt
	p.doors_t = maxf(p.doors_t - dt, 0.0)
	p.doors = move_toward(p.doors, 1.0 if p.doors_t > 0.0 else 0.0, dt * (4.5 if p.doors_t > 0.0 else 1.4))


## The turret under the belly points where he looks, and forward when nobody sits there (Craft: "turret", "barrel").
func _turn_guns(dt: float) -> void:
	var p := g.player
	var to := Vector2.ZERO
	if g.seats.at == "guns":
		to = Crew.angles(p, -g.seats.look.z)
	p.gun_yaw = wrapf(p.gun_yaw + clampf(wrapf(to.x - p.gun_yaw, -PI, PI), -4.0 * dt, 4.0 * dt), -PI, PI)
	p.gun_pitch = move_toward(p.gun_pitch, clampf(to.y, -PI * 0.5, 0.05), 3.0 * dt)


func tick(dt: float) -> void:
	wait -= dt
	_turn_guns(dt)
	if g.seats.at != "guns":
		last = 0
		return
	if g.pad.fire and int(g.seats.left[g.seats.gun]) > 0:
		last = g.seats.gun
	_too_far(dt)
	if g.pad.rocket:
		g.pad.rocket = false
		_hell()


## Nobody anywhere near: there is nothing to hang over.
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
	m.vel = v + (-g.player.att.z * 0.8 + (it.position - g.player.position).normalized() * 0.7).normalized() * 55.0
	m.speed = 70.0
	m.turn = 4.2                                      # (they come out beside the way they have to go)
	m.life = 10.0


func again() -> void:
	hangs = false
	alone_t = 0.0
	v = Vector3.ZERO


func tips() -> Array:
	return [["kit_potoo_over", 4.0, "%s: TO THE GUNS. IT FLIES RIGHT OVER THEM BY ITSELF" % Main.key("seat")]]
