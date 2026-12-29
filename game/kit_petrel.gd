extends Kit
## PETREL, a ship that flies: a hundred tonnes on the cushion of air between its wings and the water. Nothing of it goes through craft.gd: `flies` moves it by a model
## of its own (_ride), nearly the same in all four ways of steering, because there is not much to choose: left and right, and a few metres up and down.
## It lies in the water like a ship, comes up with all its engines after a long run, and rides 3 to 12 m high, the faster the higher. Pulled up with all engines it leaves the cushion
## and climbs, up to CEIL, slower and seen by everybody; let go, it sinks back. Land it gets over by itself (_over): the computer pulls it up in the last moment there is, and keeps
## it off the ground until there is water again. What is too steep for that is a wall, and that is what LAND AHEAD means.
## Its place in the world is `at`, `yaw`, `v`, `rise`; the player is only told where that is (_show). Whoever puts the player somewhere else (a new jet, the way
## there skipped) has put this one there, too: it looks for the nearest water with room (_put_down).
## Every radar looks over it (seen). Six big missiles for whatever stands or floats, in tubes on its back; its crew loads a new one every 40 seconds, and at home (berth) it gets all of them. They go for what he has picked,
## however far off its nose that is. Two small ones for planes, which load again by themselves; two turrets (crew.gd), and his trigger turns both on his target.

const KEEL := 2.6                 # so far its keel lies below its middle (metres, as big as it is drawn)
const DRAFT := 1.7                # ... and that deep in the water when it lies still
const RISES := 58.0               # fast enough for the cushion to carry it (m/s)
const LOW := 3.0                  # so high over the water it rides then, and at full speed (metres under the keel)
const HIGH := 12.0
const CEIL := 440.0               # so high over the sea all its engines carry it,
const OVER_ALL := 630.0           # (the computer goes higher if there is land ahead: over every mountain it can still get up to in time)
const CLIMBS := 28.0              # so fast it gets there (m/s),
const PULLS := 9.0                # ... and so hard it is pulled up (m/s2)
const CARRIES := 66.0             # and slower than this nothing does without the cushion
const OVER := 26.0                # so far it keeps from hills it flies over (over flat sand 8 m are enough)
const FULL := 150.0
const TURNS := Vector2(21.0, 14.5)      # degrees in a second: slow, and at full speed
const TURNS_IN := 7.5             # seconds: closer to a coast than that it has hardly room to turn away
const REVERSE := 3.0              # backwards, to get off a beach
const GIVES_BACK := 12.0          # ... and with less than this he gets his hands back, whatever he is looking at
const SAFE_S := 28.0              # the autopilot is content with a way that stays on the water so many seconds
const LEAN := 0.42                # how far it leans into a turn (radians)
const NEAR := 420.0               # so near its berth it is at home
const GAP := 1.3                  # seconds between two missiles
const FLYING: Array[String] = ["air", "drone", "path", "part"]
const FLIES := 9500.0             # so far one of the big ones gets
const DARTS := 2                  # the small ones, for planes,
const DART_S := 20.0              # and so long until there is another
const DART_FAR := 2600.0
const SHOWS := 6.0                # so long a missile that has left gives it away
const GIVES_UP := 25.0            # a fighter that has not seen it for so long flies home
## The sorties it is no use in: tried by the test pilot (dev/bot_petrel.gd), who won all the others.
const NOT_THERE := {
	"dam": "IT BREAKS THE DAM, BUT IT CAN'T BURN A TOWN", "streets": "SIX MISSILES ARE NOT ENOUGH FOR A CITY", "free": "SIX MISSILES ARE NOT ENOUGH FOR A CITY", "colossus": "SIX MISSILES ARE NOT ENOUGH FOR COLOSSUS", "canyon": "THE CANYON IS TOO NARROW FOR IT",
}

static var _berths := {}          # an airfield -> where it lies there

var at := Vector3.ZERO
var yaw := 0.0
var path := 0.0                   # which way it really goes: a moment behind its nose
var v := 0.0
var rise := 0.0
var spin := 0.0                   # so fast it turns, to the right (radians a second)
var lean := 0.0
var tip := 0.0
var up := false                   # it is out of the water
var leak := 0.0                   # how much of the cushion the land has taken
var lift := 0.0                   # so fast it has to climb now for what lies ahead (m/s; 0: only water)
var lift_t := 0.0
var lifts := false                # the computer has pulled it up
var darts := float(DARTS)
var moved := 0.0                  # full real: so far from its own height he has put it
var clear := 0.0                  # metres of air under its keel now
var flown := -9.0
var shows := 0.0
var next_t := 0.0
var wall := INF                   # metres to the land ahead
var side := 0.0                   # ... and to which side there is more room
var look_t := 0.0
var wash_t := 0.0
var horn_t := 0.0
var away_ones: Array = []         # its missiles on their way: [missile, where it was]
var lost := {}                    # fighters that look for it: how long already
var pool := Vector3.INF           # behind the menus it goes round here
var alone_t := 0.0
var auto_x := 0.0                 # how the autopilot turns
var auto_n := 0
var auto_best := 0.0              # ... the best of the turns it has looked at so far, and for how many seconds that one stays on the water
var auto_most := 0.0
var runs_out := INF               # for how many seconds the autopilot still has water, if it knows no way out (INF: it does)
var yours := false                # it has given him back the wheel, and he still holds the button for the camera
var tows := 0.0                   # how fast the tug turns it (radians a second), and where to (INF: no tug)
var tow_to := INF
var tight := false                # little water round it: slower then, it needs less of it to turn


func _init(game: Game) -> void:
	super(game)
	lock_wide = 0.50                                       # (it turns like a ship: its missiles do that for it, 60 degrees to either side, and all round for what he has picked)
	lock_far = 3.4
	lock_round = true


# ---------------------------------------------------------------- where it can go

static func no_use(about: Dictionary) -> String:
	return NOT_THERE.get(about.get("id", ""), "") if not about.has("isle") else ""


## Water that is deep and wide enough for it.
static func _wet(x: float, z: float) -> bool:
	if World.land(x, z) > -2.0:
		return false
	for i in 8:
		var e := Vector2.from_angle(i * TAU / 8.0) * 48.0
		if World.land(x + e.x, z + e.y) > -2.0:
			return false
	return true


## So many metres of open water lie ahead from here, at most `far`.
static func _open(from: Vector3, d: Vector3, far: float) -> float:
	var s := d.cross(Vector3.UP) * 26.0
	var on := 0.0
	while on < far:
		on += 50.0
		var q := from + d * on
		if World.land(q.x, q.z) > -1.0 or World.land(q.x + s.x, q.z + s.z) > -1.0 or World.land(q.x - s.x, q.z - s.z) > -1.0:
			return on - 50.0
	return far


## How far it is from here to water it can use (INF: further than 2 km). A pond doesn't count.
static func to_water(p: Vector3) -> float:
	var r := 0.0
	while r <= 2000.0:
		for i in maxi(int(r / 14.0), 1):
			var q := p + Vector3(r, 0, 0).rotated(Vector3.UP, i * TAU / maxi(int(r / 14.0), 1))
			if _wet(q.x, q.z) and range(12).any(func(k: int) -> bool: return _open(q, Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12.0), 1200.0) >= 1200.0):
				return r
		r += 60.0
	return INF


## The nearest place with room to start from: [where, which way]. way: better in this direction, if there is a choice (or Vector3.ZERO).
static func room_near(p: Vector3, way := Vector3.ZERO) -> Array:
	var r := 0.0
	while r < 9000.0:
		var n := maxi(int(r / 20.0), 1)
		for i in n:
			var q := p + Vector3(r, 0, 0).rotated(Vector3.UP, i * TAU / n)
			if not _wet(q.x, q.z):
				continue
			var best := Vector3.ZERO
			var most := 0.0
			for k in 24:
				var d := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 24.0)
				var long := _open(q, d, 3000.0)
				if long >= 1900.0 and long * (1.0 + 0.8 * d.dot(way)) > most:
					most = long * (1.0 + 0.8 * d.dot(way))
					best = d
			if best != Vector3.ZERO:
				return [Vector3(q.x, 0, q.z), best]
		r += 80.0
	return [Vector3(p.x, 0, p.z), Vector3.FORWARD]


static func _berth_at(field: Vector3) -> Array:
	var k := Vector2i(int(field.x), int(field.z))
	if not _berths.has(k):
		_berths[k] = room_near(field)
	return _berths[k]


func berth() -> Vector3:
	return _berth_at(g.field)[0]


func _home() -> bool:
	var b := berth()
	return Vector2(b.x - at.x, b.z - at.z).length() < NEAR


# ---------------------------------------------------------------- how it flies

func flies(dt: float) -> bool:
	var p := g.player
	if p.position.distance_to(at) > 60.0 or g.clock - flown > 0.4:
		_put_down()
	flown = g.clock
	at = p.position                                   # (a storm may have pushed it)
	var hand := _hand()
	_over(dt)
	_ride(dt, hand, maxf(_power(), 1.0 if lifts and lift > -4.0 else 0.0), p.brake and not lifts)
	_tug(dt)
	_show(dt, hand)
	if up:
		p.air_t += dt
	else:
		p.air_t = 0.0
	p.wheels = not up and absf(v) < 4.0 and _home()
	return true


## Lying still at home it has its nose to the shore, and there is no room to turn a ship. A tug brings it round to the open water, and lets go as soon as he wants his engines.
func _tug(dt: float) -> void:
	var p := g.player
	var asks: bool = p.lever > 0.12 if p.by_lever else p.push > 0.0
	if up or absf(v) > 1.5 or asks or not _home():
		tows = 0.0
		tow_to = INF
		return
	if tow_to == INF:
		var way: Vector3 = _berth_at(g.field)[1]
		var room := room_near(at, way)
		if (room[0] as Vector3).distance_to(Vector3(at.x, 0.0, at.z)) < 60.0:
			way = room[1]
		tow_to = atan2(-way.x, -way.z)
		if absf(wrapf(tow_to - yaw, -PI, PI)) > 0.2:
			g.say_feed("A TUG TURNS YOU TO THE OPEN SEA", Pix.DIM)
	var off := wrapf(tow_to - yaw, -PI, PI)
	tows = move_toward(tows, clampf(off * 1.2, -0.35, 0.35), dt * 0.25)
	yaw = wrapf(yaw + tows * dt, -PI, PI)
	path = yaw
	if Snd.aims():                                    # (his circle goes round with it, or it would steer back to the shore)
		g.aim.yaw = wrapf(g.aim.yaw + tows * dt, -PI, PI)


## Somebody has put it somewhere: on our runway, or in the air. It belongs on the water.
func _put_down() -> void:
	var p := g.player
	var was := p.position
	var b := _berth_at(g.field) if p.wheels else room_near(p.position, p.ahead())
	at = b[0]
	yaw = atan2(-(b[1] as Vector3).x, -(b[1] as Vector3).z)
	path = yaw
	rise = 0.0
	spin = 0.0
	lean = 0.0
	tip = 0.0
	leak = 0.0
	moved = 0.0
	lift = 0.0
	lifts = false
	up = not p.wheels
	v = maxf(p.speed, 110.0) if up else 0.0
	at.y = KEEL + (_rides() if up else -DRAFT)
	if up:
		p.rpm = 0.8
		p.lever = 0.85
		p.air_t = 9.0
	_show(0.0, Vector2.ZERO)
	g.aim.reset()
	g.a_lag = p.frame
	g.b_lag = p.frame
	if up and was.distance_to(at) > 400.0 and g.clock > 1.0:
		g.cut = 1.0


## So high it rides by itself at this speed.
func _rides() -> float:
	return lerpf(LOW, HIGH, clampf((v - RISES) / (FULL - RISES), 0.0, 1.0)) * smoothstep(46.0, RISES, v)


## What he wants, whichever way he steers: x to the right, y up.
func _hand() -> Vector2:
	var p := g.player
	if g.strike.watching or g.spy.on:                 # nobody has his hands on anything
		return _by_itself()
	var s: Vector2 = g.pad.steer
	if g.from_above():                                # seen from above the stick points where to go
		var f := Vector2(p.ahead().x, p.ahead().z).normalized()
		return Vector2(clampf(f.angle_to(Vector2(s.x, -s.y)) * 2.3, -1.0, 1.0) if s.length() > 0.25 else 0.0, 0.0)
	if Snd.aims():                                    # the circle: which way, and a little higher or lower
		var to := g.aim.dir()
		var off := wrapf(yaw - atan2(-to.x, -to.z), -PI, PI)
		var high := g.aim.pitch
		return Vector2(clampf(s.x + clampf(off * 2.6 - spin * 1.6, -1.0, 1.0), -1.0, 1.0), clampf(s.y + signf(high) * maxf(absf(high) - 0.03, 0.0) * 7.0, -1.0, 1.0))
	return Vector2(clampf(s.x + g.pad.rudder, -1.0, 1.0), s.y)


## Along the coast, never into it. As it turns now, if that leaves a way out, or else the nearest turn that does; one of them every frame, for they cost something.
func _by_itself() -> Vector2:
	auto_n = (auto_n + 1) % 12
	if auto_n == 0:
		auto_most = -1.0
		auto_best = auto_x
	if auto_n < 6 and auto_most < SAFE_S:
		var x: float = auto_x if auto_n == 0 else [0.0, 0.5, -0.5, 1.0, -1.0][auto_n - 1]
		var secs := _way_out(x)
		if secs > auto_most + (0.0 if auto_n == 0 else 1.0):
			auto_most = secs
			auto_best = x
		if auto_n == 5 or auto_most >= SAFE_S:
			auto_x = auto_best
			tight = auto_most < 26.0
			runs_out = auto_most if auto_most < SAFE_S else INF
	return Vector2(auto_x, 0.0)


## Turning like this for four seconds, and then whichever way is best: so many seconds from now it would run on to land (at most half a minute).
func _way_out(x: float) -> float:
	var a := _run_on(at, path, spin, x, 4.0, 0.0)
	var most: float = a[0]
	if most < 4.0:
		return most
	for then: float in [x, 1.0, -1.0, 0.0]:
		most = maxf(most, 4.0 + float(_run_on(a[1], a[2], a[3], then, 26.4, 4.0)[0]))
		if most >= SAFE_S:
			break
	return most


## The same if it goes on turning like this all the time.
func _dry_after(x: float) -> float:
	return _run_on(at, path, spin, x, 30.4, 0.0)[0]


## So fast it turns at most (radians a second).
func _most(fast: float) -> float:
	return deg_to_rad(lerpf(TURNS.x, TURNS.y, clampf((fast - 60.0) / 90.0, 0.0, 1.0)))


## From there, turning like this for `secs` seconds: [how long it stays on the water, where it is then, its path, its turn]. t0: how far ahead of now that is.
func _run_on(q: Vector3, way: float, turn: float, x: float, secs: float, t0: float) -> Array:
	var most := _most(v) * 0.92
	var high := maxf(at.y - KEEL - 1.0, 0.2)
	var sand := 0.0
	var t := 0.0
	while t < secs:
		turn = lerpf(turn, x * most, 0.7)
		way -= turn * 0.8
		var d := Vector3.FORWARD.rotated(Vector3.UP, way)
		q += d * v * 0.8
		var far := minf(18.0 + (t0 + t) * 6.0, 70.0)      # (close to the shore already it still has to find the way that leads off it)
		var y := World.solid_y(q.x, q.z)
		sand = sand + 0.8 if y > 0.05 and high < HIGH + 4.0 else 0.0
		if sand > 1.7 or maxf(y, maxf(World.solid_y(q.x + d.z * far, q.z - d.x * far), World.solid_y(q.x - d.z * far, q.z + d.x * far))) > high:      # (a little low sand it rides over)
			break
		t += 0.8
	return [minf(t, secs), q, way, turn]


## How much of its engines is asked for: 0 to 1.
func _power() -> float:
	var p := g.player
	var hold := clampf(pow(v / float(g.plane.top), 2.0) + ((80.0 if tight and (g.strike.watching or g.state == "won") else float(g.plane.cruise)) - v) * 0.05, 0.0, 1.0) if up else 0.0
	if g.strike.watching or g.state == "won":
		return hold
	if p.by_lever:
		return minf(p.lever, 1.0)
	return 1.0 if p.push > 0.3 else (hold if not p.brake else 0.0)


## One moment. hand: _hand. power: how far the lever is open. brake: in the air flaps, in the water engines the other way round.
func _ride(dt: float, hand: Vector2, power: float, brake: bool) -> void:
	var p := g.player
	p.rpm = move_toward(p.rpm, power, dt / float(g.plane.lag) * (0.35 + 0.9 * p.rpm))
	p.thrust = 0.05 + 0.95 * pow(p.rpm, 1.25)
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, path)
	var ground := maxf(World.floor_y(at.x, at.z), World.floor_y(at.x + ahead.x * 24.0, at.z + ahead.z * 24.0))
	clear = at.y - KEEL - ground
	var dry := ground > 0.3
	leak = move_toward(leak, 1.0 if dry else 0.0, dt / (3.5 if dry else 1.2))
	# ---- the engines against air and water
	var push := float(g.plane.mil) * p.thrust
	var wet := (1.0 - smoothstep(20.0, RISES, absf(v))) * clampf(-clear / 0.5, 0.0, 1.0)
	push -= float(g.plane.mil) * pow(v / float(g.plane.top), 2.0) * signf(v) + 1.3 * smoothstep(HIGH, HIGH + 25.0, at.y - KEEL) + (4.2 if brake and up else 0.0)      # (out of the cushion it has to carry itself)
	push -= wet * (0.080 * v + 3.0 * exp(-pow((v - 27.0) / 10.0, 2.0)))      # (the hill of water it pushes up before it: only all of its engines get it over that)
	push -= 1.4 * absf(hand.x) * smoothstep(20.0, 90.0, v) + Craft.G * rise / maxf(v, 40.0)
	if brake and not up:
		push = -3.6 if v > -REVERSE else 0.0
	elif v < 0.0:
		push = maxf(push, 1.5)
	v = clampf(v + push * dt, -REVERSE, 190.0)
	if not brake and not up and power <= 0.02 and absf(v) < 2.5:      # (idling it lies still)
		v = move_toward(v, 0.0, dt * 1.2)
	if v > RISES or v > 52.0 and hand.y > 0.3:
		if not up:
			Snd.play("whoosh", -6.0, 0.7)
			Snd.rumble(0.3, 0.5, 0.4)
		up = true
	elif v < 48.0 and clear < 1.0:
		if up:
			_splash_down()
		up = false
	_height(dt, hand.y)
	# ---- the nose first, the path after it
	var most := _most(v) * (1.25 if brake else 1.0) if up else deg_to_rad(9.0 + 5.0 * smoothstep(0.0, 25.0, v)) * clampf(p.rpm * 6.0 + absf(v) * 0.15, 0.3, 1.0)      # (its flaps down on one side only: with the brake it goes round tighter still)
	spin = lerpf(spin, hand.x * most, 1.0 - exp(-dt / (0.6 if up else 1.2)))
	yaw = wrapf(yaw - spin * dt, -PI, PI)
	path = yaw - wrapf(yaw - path, -PI, PI) * exp(-2.4 * dt)
	var far := LEAN * clampf(spin / most, -1.0, 1.0) if up else -0.03 * clampf(spin / most, -1.0, 1.0)
	if not p.bare:                                    # (a computer keeps the wingtips out of the water)
		far = clampf(far, -maxf(clear + 1.0, 0.5) / 17.0, maxf(clear + 1.0, 0.5) / 17.0)
	elif up and clear + 1.0 < 16.0 * sin(absf(far)):      # (without one he drags them through it)
		v -= 5.0 * dt
		g.shake = maxf(g.shake, 0.3)
		_foam(Vector3(signf(far) * 11.0, 0, 2.0), 7.0)
	lean = lerpf(lean, far, 1.0 - exp(-2.2 * dt))
	ahead = Vector3.FORWARD.rotated(Vector3.UP, path)
	at += ahead * v * dt
	at.y += rise * dt


## What lies ahead on the way it is turning now, for 15 seconds: how fast it has to climb to get over it. It waits as long as it can: he may want to turn away, and up there everybody
## sees him. Once it is over land it stays over it.
func _over(dt: float) -> void:
	lift_t -= dt
	if not up or lift_t > 0.0:
		lifts = lifts and up
		return
	lift_t = 0.1
	lift = -INF
	var need := 0.0                                   # ... as a share of the most it could climb until then
	var alt := at.y - KEEL
	var way := path
	var turn := spin
	var q := at
	var last := 0.0
	var soon := false
	var gets_there := maxf(CLIMBS - rise, 0.0) / PULLS      # (so long until it climbs as fast as it can)
	var tall := g.foes.filter(func(f: Foe) -> bool: return f.kind in ["site", "sea"] and f.dying < 0.0 and not f.t.has("flat") and f.position.distance_squared_to(at) < 3.2e6)      # (towers, tanks and ships, ours too)
	for i in 26:
		var t := i * i * 0.025                        # (close steps first: 0 to 15 s)
		way -= turn * (t - last)
		var d := Vector3.FORWARD.rotated(Vector3.UP, way)
		q += d * v * (t - last)
		last = t
		var top := maxf(g.solid(q.x, q.z), maxf(g.solid(q.x + d.z * 20.0, q.z - d.x * 20.0), g.solid(q.x - d.z * 20.0, q.z + d.x * 20.0)))
		for f: Foe in tall:
			var to := Vector2(f.position.x + f.vel.x * t - q.x, f.position.z + f.vel.z * t - q.z)
			if to.length_squared() < pow(Vector2(f.box.size.x, f.box.size.z).length() * 0.5 + 24.0 + v * 0.02 * i, 2.0):
				top = maxf(top, f.position.y + f.box.end.y - 6.0)
		if top > 0.3:
			soon = soon or t < 2.6 and (alt > HIGH or top > alt - 5.0)
			var more := top + lerpf(8.0, OVER, clampf(top / 40.0, 0.0, 1.0)) - alt
			lift = maxf(lift, more / maxf(t - 0.4, 0.5))
			var can := rise * t + 0.5 * PULLS * t * t if t < gets_there else CLIMBS * t - 0.5 * (CLIMBS - rise) * gets_there
			need = maxf(need, more / maxf(can, 1.0))
	if lift == -INF:
		lift = 0.0
		lifts = false
		return
	var was := lifts
	if need > 0.75:
		lift = CLIMBS * 1.25
	lifts = need > (0.55 if not lifts else 0.35) or soon      # (once up it stays up as long as there is land below it or right ahead; for the next island it climbs again)
	if lifts and not was and alt < HIGH + 4.0:
		Snd.play("whoosh", -7.0, 0.8)
		g.used["kit_petrel_over"] = true


## Up and down: a cushion that gets harder the more it is pressed, and over it only as much as its engines and its speed give.
func _height(dt: float, pull: float) -> void:
	var p := g.player
	if not up:                                        # like a ship: the faster, the higher in the water
		rise = 0.0
		var to := -DRAFT * (1.0 - smoothstep(18.0, 52.0, absf(v))) + sin(g.clock * 1.1 + at.x * 0.01) * 0.16 * (1.0 + 2.0 * float(g.data.get("gusts", 0.0)))
		at.y += (to - clear) * (1.0 - exp(-1.6 * dt))
		return
	var alt := at.y - KEEL
	var own := _rides() * (1.0 - leak)
	var may := smoothstep(CARRIES, CARRIES + 22.0, v)      # (what its wing gives without the cushion)
	var add := 0.0
	if pull > 0.08 or lifts or alt > HIGH + 1.5:
		moved = 0.0
		var want := pull * CLIMBS if pull > 0.08 else -clampf((alt - HIGH) * 0.30, 0.8, 13.0) * (1.0 - 0.7 * pull)
		if lifts:
			want = maxf(want, minf(lift, CLIMBS * 1.25))
		want = minf(want, ((CEIL if not lifts else OVER_ALL) - alt) * 0.35) if want > 0.0 else want
		want = lerpf(-9.0 if alt > HIGH else 0.0, want, may) if want > 0.0 else want
		add = clampf((want - rise) * 2.0, -8.0, PULLS)
	else:
		if p.bare and not leak > 0.0:                 # full real: where he leaves it, it stays
			moved = clampf(moved + pull * 7.0 * dt, 2.0 - own, HIGH - own)
			own += moved * smoothstep(46.0, RISES, v)
		else:
			moved = 0.0
		var goal := lerpf(own, minf(own, 2.0), -minf(pull, 0.0))
		add = clampf((goal - clear) * 0.85 - rise * 1.75, -3.0, 4.2)
	if clear < 3.5 and rise < 0.0:
		add += (3.5 - clear) * 1.6 * (1.0 - leak) * smoothstep(46.0, RISES, v)
	p.gee = 1.0 + add / Craft.G
	rise += add * dt
	if clear <= 0.0 and rise < 0.0 and leak <= 0.0:   # it touches the water
		if rise < -7.0:
			g.hit_me(float(g.plane.hull) * 0.03 * (-rise - 6.0), at + Vector3.DOWN * 9.0, true, "hard landing")
			_splash_down()
		rise = 0.4
		v -= 9.0 * dt
		_foam(Vector3(randf_range(-3.0, 3.0), 0, randf_range(-10.0, 12.0)), 9.0)
		g.shake = maxf(g.shake, 0.25)


func _splash_down() -> void:
	g.touch_v = maxf(-rise, 0.0)
	Snd.play("splash", -4.0, 0.7)
	Snd.rumble(0.4, 0.8, 0.3)
	g.shake = maxf(g.shake, 0.4)
	for i in 10:
		_foam(Vector3((i % 2) * 6.0 - 3.0, 0, 14.0 - i * 3.0), 11.0)


## The player is where this is.
func _show(dt: float, hand: Vector2) -> void:
	var p := g.player
	p.position = at
	p.speed = absf(v)
	p.vel = Vector3.FORWARD.rotated(Vector3.UP, path) * v + Vector3.UP * rise
	var to := 0.035 + rise / maxf(v, 60.0) + 0.03 * hand.y if up else 0.012 * sin(g.clock * 0.9) + 0.05 * exp(-pow((v - 30.0) / 12.0, 2.0))
	tip = lerpf(tip, to, 1.0 - exp(-2.2 * dt)) if dt > 0.0 else to
	p.frame = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tip)
	p.att = p.frame * Basis(Vector3.BACK, -lean)
	p.bank = -lean
	p.rates = Vector3(0, -spin, 0)
	p.steer = p.steer.lerp(hand, 1.0 - exp(-5.0 * dt))
	p.mach = p.speed / Craft.sound(0.0)
	p.ias = p.speed
	p.aoa = 0.05
	p.slip = 0.0
	p.stalled = false
	p.boost = false
	p.hold_now = 1.0
	p.ground = at.y - KEEL - clear
	p.gear_out = false
	p.gear = 0.0
	p.notch = 0
	p.flap = 0.0


# ---------------------------------------------------------------- what stands in its way

func touch() -> bool:
	g.pull_up = false                                 # (it can't pull up. What it needs is said by _warn)
	g.impact = 99.0
	var p := g.player
	var b := p.att * float(g.plane.size)
	var bow := at + b * Vector3(0, -0.2, -float(g.plane.nose))
	var stern := at + b * Vector3(0, 0.6, float(g.plane.tail))
	var tips := [at + b * Vector3(11.0, 0.3, 0.0), at + b * Vector3(-11.0, 0.3, 0.0)]
	if clear < 0.2 and leak > 0.0 and World.floor_y(at.x, at.z) > 0.3 or not up and World.land(bow.x, bow.z) > -0.8:
		if v > 12.0:
			g._smash(bow, false)
			return true
		if v > 0.0:                                   # it has run on to the beach, gently
			v = 0.0
			at = p.position - Vector3(p.vel.x, 0, p.vel.z) * 0.1
			p.position = at
			Snd.play("clunk", -4.0, 0.6)
			g.shake = maxf(g.shake, 0.3)
			g.hands.say("AGROUND.  HOLD %s: BACK" % Main.key("brake"), Pix.GOLD)
	for q: Vector3 in [bow] + tips:
		if World.land(q.x, q.z) > 0.3 and q.y < World.roof_y(q.x, q.z) - 0.6 or g._in_a_building(q):
			g._smash(q, false)
			return true
		var block := g.town.inside(q)
		if block != null and block.kind != "c_trees":
			g.town.hurt(block, 260.0, q)
			g._smash(q, false, "building")
			return true
	for f in g.foes:
		if f.alive() and f.position.distance_squared_to(at) < 60000.0 and not f.t.has("flat") and (f.struck(bow, stern) != null or f.struck(tips[0], tips[1]) != null):
			g.harm(f, 320.0, at)
			g._smash(at, f.kind == "sea", f.type)
			return true
	return true


## How far it is to land it can't pass, and to which side it is further. (What it can climb over in time is no wall: _over.)
func _warn(dt: float) -> void:
	look_t -= dt
	if look_t > 0.0:
		return
	look_t = 0.2
	var fast := maxf(v, 30.0)
	var d := Vector3.FORWARD.rotated(Vector3.UP, path - spin * 1.5)
	wall = _wall(d, fast * 14.0)
	if wall < INF:
		var left := minf(_wall(d.rotated(Vector3.UP, 0.7), fast * 14.0), 9999.0) + minf(_wall(d.rotated(Vector3.UP, 1.4), fast * 14.0), 9999.0)
		var right := minf(_wall(d.rotated(Vector3.UP, -0.7), fast * 14.0), 9999.0) + minf(_wall(d.rotated(Vector3.UP, -1.4), fast * 14.0), 9999.0)
		if left == right:
			left = _open(at, d.rotated(Vector3.UP, 0.9), 2000.0)
			right = _open(at, d.rotated(Vector3.UP, -0.9), 2000.0)
		if absf(left - right) > 200.0 or side == 0.0:      # (no to and fro when both are as good)
			side = 1.0 if right >= left else -1.0
		horn_t -= 0.2
		if v > 25.0 and wall < v * TURNS_IN and horn_t <= 0.0:
			horn_t = 0.9
			Snd.play("alarm", -17.0)
	else:
		side = 0.0


## So many metres it is to such land in this direction (INF: further than `far`).
func _wall(d: Vector3, far: float) -> float:
	var alt := at.y - KEEL
	var fast := maxf(v, 30.0)
	var on := 0.0
	while on < far:
		on += 40.0
		var q := at + d * on
		var y := maxf(World.solid_y(q.x, q.z), maxf(World.solid_y(q.x + d.z * 18.0, q.z - d.x * 18.0), World.solid_y(q.x - d.z * 18.0, q.z + d.x * 18.0)))
		if y > (minf(alt + CLIMBS * 0.85 * maxf(on / fast - 1.2, 0.0), OVER_ALL) - 5.0 if up and v > CARRIES else 0.2):
			return on
	return INF


# ---------------------------------------------------------------- every moment

func stick(s: Vector2) -> Vector2:
	if g.pad.gear:
		g.pad.gear = false
		g.hands.say("IT HAS NO WHEELS. IT LANDS ON THE WATER", Pix.DIM)
	if g.pad.flaps != 0:
		g.pad.flaps = 0
		g.hands.say("ITS FLAPS LOOK AFTER THEMSELVES", Pix.DIM)
	return s


func tick(dt: float) -> void:
	shows = maxf(shows - dt, 0.0)
	if g.crew.fires:                                  # (whoever shoots is seen)
		shows = maxf(shows, 4.0)
	next_t = maxf(next_t - dt, 0.0)
	darts = minf(darts + dt / DART_S * (2.0 if g.plenty else 1.0), float(DARTS))
	_warn(dt)
	_spray(dt)
	_they_give_up(dt)


## Fighters circle where they think it is. If they don't find it they fly home: nobody has to shoot down what can't see him. (Not those that were sent after
## somebody else.)
func _they_give_up(dt: float) -> void:
	for f in g.foes:
		if f.kind != "air" or f.side == 0 or not f.alive() or f.tag != "" or is_instance_valid(f.prey) or f.mode == "takeoff":
			continue
		var id := f.get_instance_id()
		lost[id] = float(lost.get(id, 0.0)) + dt if f.knows <= 0.0 else 0.0
		if float(lost[id]) > GIVES_UP:
			f.fled = true
			lost.erase(id)
			g.say_feed("%s CAN'T FIND YOU AND TURNS HOME" % f.t.title, Pix.GREEN)
			return


## Every radar looks over it. Ships see it when it is close, everybody else when it is nearly on top of them (Veil.CLOSE). A missile on its way up shows them where it
## is, and so do its guns, and height.
func seen(f: Foe) -> float:
	if shows > 0.0 or clear > HIGH + 6.0:
		return 1.0
	return 0.34 if f.kind == "sea" else 0.0


## White water: from the engines while they push it out, and from the ends of the wing.
func _spray(dt: float) -> void:
	wash_t -= dt
	if wash_t > 0.0 or leak > 0.0 or absf(v) < 5.0 and g.player.thrust < 0.3:
		return
	wash_t = 0.035 if v < 90.0 else 0.022
	var hard := g.player.thrust * (1.0 - smoothstep(45.0, 95.0, v))
	for s: float in [-1.0, 1.0]:
		if up:
			_foam(Vector3(s * 11.0, 0, 5.0), 5.5 + 3.0 * (1.0 - clear / HIGH))
		else:
			_foam(Vector3(s * randf_range(2.0, 4.5), 0, -12.0 + 9.0 * randf()), 3.0 + v * 0.06)
		if hard > 0.2:
			_foam(Vector3(s * randf_range(2.0, 7.0), 0, randf_range(-4.0, 10.0)), 4.0 + 6.0 * hard)


## A puff of spray at a place on the plane, down on the water. big: how big it gets.
func _foam(where: Vector3, big: float) -> void:
	var q := at + Basis(Vector3.UP, yaw) * (where * float(g.plane.size))
	if World.land(q.x, q.z) > 0.0:
		return
	g.fx.puff(Vector3(q.x, 0.6, q.z), g.player.vel * 0.12 + Basis(Vector3.UP, yaw) * Vector3(signf(where.x) * randf_range(2.0, 9.0), 0, 0) + Vector3.UP * randf_range(3.0, 7.0) * (0.6 + big * 0.06), 1.6, big, randf_range(0.7, 1.4), Color(0.95, 0.98, 1.0), 4, -5.0, 1.1)


func sounds(_dt: float) -> void:
	var near: bool = g.player.visible and g.state == "fly" and not g.strike.watching
	var wash := smoothstep(2.0, 30.0, absf(v)) * (1.0 if not up else 0.35 * (1.0 - clear / (HIGH * 2.0)))
	Snd.loop("hullwash", -60.0 if not near or wash <= 0.02 else -26.0 + 17.0 * wash, 0.8 + 0.5 * clampf(v / RISES, 0.0, 1.0))


func away() -> void:
	Snd.loop("hullwash", -60.0, 1.0)


func always(dt: float) -> void:
	_flap(dt)
	_hands_back()
	for q: Array in away_ones.duplicate():
		if is_instance_valid(q[0]) and not (q[0] as Node).is_queued_for_deletion():
			q[1] = (q[0] as Missile).position
			continue
		away_ones.erase(q)                            # half a tonne goes off
		var there: Vector3 = q[1]
		g.fx.boom(there, 34.0)
		g.fx.light(there + Vector3.UP * 8.0, 220.0, 0.7)
		g.bang(there, 1.5)
		if there.y < 14.0 and World.land(there.x, there.z) < 0.0:
			g.fx.splash(Vector3(there.x, 1.0, there.z), 34.0)
	if g.state == "demo":
		_for_the_hangar(dt)
	elif g.state == "won" or g.state == "lost" and g.player.visible:      # it flies on along the coast, whatever craft.gd has done to it just now
		g.player.position = at
		_over(dt)
		_ride(dt, _by_itself() if up else Vector2.ZERO, maxf(_power(), 1.0 if lifts else 0.0), false)
		_show(dt, Vector2.ZERO)


## He is with his missile, or behind his binoculars, and the autopilot sees no way that stays on the water: then it is his again, while there is time.
func _hands_back() -> void:
	if not (g.strike.watching or g.spy.on):
		runs_out = INF
	elif runs_out < GIVES_BACK and wall < INF and up and g.state == "fly":      # (what it can climb over it climbs over)
		yours = g.strike.watching
		g.spy.shut()
		g.hands.say("LAND AHEAD. IT'S YOURS", Pix.GOLD)
		Snd.play("alarm", -12.0)
		runs_out = INF
	yours = yours and g.pad.look
	if yours:
		g.pad.look = false                            # (strike.gd: _watch comes right after this)


## Behind the menus: round and round on open water, low, the way it is meant to be seen.
func _for_the_hangar(dt: float) -> void:
	if pool == Vector3.INF:
		for q: Array in World.sites.sea:
			pool = Vector3(q[0], 0, q[1])
			if range(24).all(func(i: int) -> bool: return World.land(pool.x + cos(i * TAU / 24.0) * 800.0, pool.z + sin(i * TAU / 24.0) * 800.0) < -12.0):
				break
	alone_t += dt
	var a := alone_t * 0.14
	at = pool + Vector3(cos(a), 0, sin(a)) * 800.0
	v = 112.0
	up = true
	clear = 6.0 + sin(alone_t * 0.7) * 0.8
	at.y = KEEL + clear
	yaw = -a - PI
	path = yaw
	rise = 0.0
	spin = 0.14
	lean = 0.12
	_show(dt, Vector2(0.5, 0.0))
	if g.showing:
		_spray(dt)


## The big flaps are down as long as it is slow. (Not Craft.flap: the panel would tell him about flaps he can't move.)
func _flap(dt: float) -> void:
	for m: Dictionary in g.player.moving:
		if m.kind != "flap":
			continue
		var now := move_toward(float(m.get("down", 0.0)), 0.62 * (1.0 - smoothstep(60.0, 105.0, absf(v))), dt * 0.4)
		m["down"] = now
		var t := Transform3D(Basis(m.axis as Vector3, now), Vector3.ZERO)
		t.origin = (m.at as Vector3) - t.basis * (m.at as Vector3)
		(m.node as Node3D).transform = t


# ---------------------------------------------------------------- six missiles

func fresh() -> void:
	next_t = 0.0
	shows = 0.0
	darts = float(DARTS)
	runs_out = INF
	yours = false
	lost.clear()


func needs() -> bool:
	return g.rack < float(g.plane.rack)


func hunts(f: Foe) -> bool:
	return f.kind in Foe.GROUND or f.kind in FLYING


func lock_reach(f: Foe) -> float:
	return lock_far if f.kind in Foe.GROUND else DART_FAR / Choice.LOCK


func cuts_runways() -> bool:
	return true


## His trigger: both turrets, as many of them as can turn there, at whoever he has picked or has in his sights. (Left alone they shoot by themselves, with pauses.)
func trigger(_dt: float) -> bool:
	g.crew.fire()
	g.used["kit_petrel_guns"] = true
	return true


## Whom the next missile is for: the one he has picked, wherever that is; the one the sights have found; else whatever stands or floats before its nose.
func _prey() -> Foe:
	if is_instance_valid(g.choice.who) and g.choice.who.alive():
		return g.choice.who
	if is_instance_valid(g.mark) and g.mark.alive() and (g.lock >= 1.0 or g.mark.kind in Foe.GROUND):
		return g.mark
	var best: Foe = null
	var least := 0.6
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind in Foe.GROUND and not f.t.has("flat") and f.position.distance_to(at) < FLIES * 0.7:
			var a := Vector2(g.player.ahead().x, g.player.ahead().z).angle_to(Vector2(f.position.x - at.x, f.position.z - at.z))
			if absf(a) * (1.0 if f.kind == "sea" else 1.3) < least:
				least = absf(a) * (1.0 if f.kind == "sea" else 1.3)
				best = f
	return best


## The button: a big one for what stands or floats, a small one for what flies.
func release() -> bool:
	if next_t > 0.0:
		return true
	if g.player.wheels:
		g.hands.say("ONLY AWAY FROM HOME", Pix.DIM)
		Snd.play("empty", -8.0)
		return true
	var f := _prey()
	if f != null and f.kind in FLYING:
		_dart(f)
	elif g.rack < 1.0:
		Snd.play("empty", -8.0)
		g.hands.say("THE NEXT BIG ONE IN %d S" % ceili((1.0 - g.rack) * float(g.plane.reload)), Pix.GOLD)
	elif f == null:
		Snd.play("empty", -8.0)
		g.hands.say("NOBODY AHEAD.  %s: PICK A TARGET" % Main.key("next"), Pix.GOLD)
	elif f.position.distance_to(at) > FLIES:
		Snd.play("empty", -8.0)
		g.hands.say("TOO FAR: %s" % AirMap.km(f.position.distance_to(at)), Pix.GOLD)
	else:
		_big(f)
	return true


func _big(f: Foe) -> void:
	next_t = GAP
	shows = SHOWS
	g.used["missile"] = true
	g.used["bomb"] = true
	var n := int(plane_rack() - g.rack)               # the first pair stands furthest back
	g.rack -= 1.0
	var m := Skimmer.new()
	m.at_sea = g
	m.position = at + g.player.att * (Vector3(0.86 if n % 2 == 0 else -0.86, 3.0 + 0.4 * (n / 2), 5.0 - 6.2 * (n / 2) - 4.0) * float(g.plane.size))
	m.vel = (g.player.ahead() + Vector3.UP * 0.55).normalized() * maxf(v, 60.0)
	m.speed = maxf(v, 60.0) + 25.0
	m.punch = g.plane.punch
	m.target = f
	g.add_child(m)
	g.rockets.append(m)
	away_ones.append([m, m.position])
	g.strike.sent(m, f, Vector3.INF)
	g.veil.noise(2.5)
	g.shake = maxf(g.shake, 0.55)
	for i in 12:                                      # smoke all over its back
		g.fx.puff(m.position + g.player.att.z * i * 1.4, g.player.vel * 0.5 + g.player.att.z * randf_range(10.0, 34.0) + Vector3.UP * randf_range(1.0, 7.0), 2.4, 10.0, randf_range(1.2, 2.4), Color(0.90, 0.90, 0.92), 0, 2.0, 1.3)
	g.fx.puff(m.position, g.player.vel, 5.0, 8.0, 0.14, Color(1.0, 0.86, 0.5), 5, 0.0, 0.01)
	Snd.play("missile", 0.0, 0.72)
	Snd.play("boom1", -9.0, 1.5)
	Snd.rumble(0.8, 1.0, 0.35)
	g.say_feed("MISSILE AWAY: %s" % f.t.title, Pix.PAPER)


## A small one, for a plane: it needs to see it (a lock, or picked and near enough).
func _dart(f: Foe) -> void:
	var far := f.position.distance_to(at)
	if darts < 1.0:
		Snd.play("empty", -8.0)
		g.hands.say("THE NEXT SMALL ONE IN %d S" % ceili((1.0 - fmod(darts, 1.0)) * DART_S), Pix.GOLD)
		return
	if far > DART_FAR:
		Snd.play("empty", -8.0)
		g.hands.say("TOO FAR FOR A SMALL ONE: %s" % AirMap.km(far), Pix.GOLD)
		return
	next_t = 0.6
	shows = maxf(shows, SHOWS * 0.5)
	g.used["missile"] = true
	darts -= 1.0
	var s := 1.0 if int(darts) % 2 == 0 else -1.0     # (from the left, from the right)
	var m := Missile.new()
	var up_to := ((f.position - at).normalized() + Vector3.UP * 0.35).normalized()
	m.position = at + g.player.att * (Vector3(s * 2.55, 2.4, -1.6) * float(g.plane.size))
	m.vel = up_to * (v + 40.0)
	m.speed = v + 40.0
	m.top = 560.0
	m.turn = 2.5
	m.life = 8.0
	m.target = f
	g.add_child(m)
	g.rockets.append(m)
	g.strike.sent(m, f, Vector3.INF)
	g.veil.noise(1.5)
	g.shake = maxf(g.shake, 0.25)
	for i in 4:
		g.fx.puff(m.position - up_to * i * 1.4, g.player.vel * 0.6 - up_to * randf_range(5.0, 18.0), 1.4, 5.0, randf_range(0.6, 1.2), Color(0.90, 0.90, 0.92), 0, 2.0, 1.3)
	Snd.play("missile", -3.0, 1.05)
	Snd.rumble(0.3, 0.5, 0.2)


func plane_rack() -> float:
	return float(g.plane.rack)


## As long as a truck. Up out of its tube, over, down to the water, and along it to the ship. Over land it keeps clear of whatever stands there.
class Skimmer extends Missile:
	const SKIMS := 7.0                # so high over the water
	const PEAK := 1.3                 # seconds on its way up

	var at_sea: Game
	var age := 0.0

	func _ready() -> void:
		super()
		for c in get_children():
			(c as Node3D).scale *= 1.6
			(c as Node3D).position *= 1.6
		life = 32.0
		top = 330.0

	func step(dt: float, fx: Fx) -> bool:
		age += dt
		life -= dt
		speed = minf(speed + 95.0 * dt, top)
		var flat := Vector3(vel.x, 0, vel.z).normalized()
		if not is_instance_valid(target) or not (target as Foe).alive():
			target = _first_ahead(flat)
		var left := INF
		var end := 0.0
		if target:
			var to := target.global_position - position
			end = to.y + (target as Foe).box.size.y * 0.28
			to.y = 0.0
			left = to.length()
			to += target.vel * minf(left / speed, 6.0)
			flat = flat.rotated(Vector3.UP, clampf(flat.signed_angle_to(to.normalized(), Vector3.UP), -1.15 * dt, 1.15 * dt))
		var slope := 0.62 if age < PEAK else 0.0
		if age >= PEAK:
			var low := 0.0
			var steep := -INF
			for i in 9:                               # (land and houses on the way: how steeply it has to climb over them)
				var on := speed * (0.12 + 0.28 * i)
				var q := position + flat * on
				if on < left - 60.0 and World.land(q.x, q.z) > 0.0:
					steep = maxf(steep, (at_sea.solid(q.x, q.z) + 16.0 - position.y) / on)
			for f in at_sea.foes:                     # (somebody else's ship in its way: over it)
				if f != target and f.kind == "sea" and f.alive() and f.side == 1:
					var to := (f.position - position) * Vector3(1, 0, 1)
					if to.length() < minf(speed * 1.6, left) and absf(flat.cross(to).y) < f.box.size.length() * 0.5 + 12.0 and flat.dot(to) > -40.0:
						low = maxf(low, f.box.end.y + 6.0)
			var high := low + SKIMS - position.y
			slope = clampf(maxf(high / (speed * 0.55), steep), -0.42, 1.6)
			if left < speed * 1.1:                    # the last second: straight into its side
				slope = end / maxf(left, 1.0)
		var was := vel.y / maxf(Vector2(vel.x, vel.z).length(), 1.0)      # (only up and down is smoothed. Its turn was, too, once: that ate nearly all of it, and it flew past whatever did not lie right ahead)
		var dir := (flat + Vector3.UP * lerpf(was, slope, 1.0 - exp(-(4.5 if left > speed else 16.0) * dt))).normalized()
		vel = dir * speed
		position += vel * dt
		basis = Basis.looking_at(dir, Vector3.UP)
		puff_t -= dt
		if puff_t <= 0.0:
			puff_t = 0.016
			fx.puff(position - dir * 9.0, vel * 0.05 + Fx.anywhere() * 1.5, 2.4, 6.5, randf_range(1.0, 1.8), Color(0.93, 0.93, 0.96), 0, 0.6, 1.8)
			if position.y < 16.0 and World.land(position.x, position.z) < 0.0:
				fx.puff(Vector3(position.x, 0.6, position.z), Vector3.UP * 6.0 + Fx.anywhere() * 3.0, 1.4, 6.0, 0.9, Color(0.95, 0.98, 1.0), 4, -5.0, 1.2)
		return life <= 0.0

	## The one it was for is gone: the first ship in its way, or whatever else stands there.
	func _first_ahead(flat: Vector3) -> Foe:
		var best: Foe = null
		var far := 4200.0
		for f in at_sea.foes:
			if f.side == 1 and f.alive() and not f.shut and f.kind in Foe.GROUND and not f.t.has("flat"):
				var to := (f.position - position) * Vector3(1, 0, 1)
				if to.length() < far and flat.dot(to.normalized()) > 0.80:
					far = to.length()
					best = f
		return best


# ---------------------------------------------------------------- what he reads

func tips() -> Array:
	var way := Main.key("climb") if not Snd.aims() else Main.key("aim") + " UP"
	return [["kit_petrel_run", 0.6 if not up else 1e9, "HOLD %s: ALL EIGHT ENGINES" % Main.key("boost")],
		["kit_petrel_low", 9.0 if up else 1e9, "NO RADAR SEES YOU DOWN HERE"],
		["kit_petrel_up", 20.0 if up else 1e9, "%s: UP, OVER AN ISLAND.  LET GO: DOWN AGAIN" % way],
		["kit_petrel_six", 32.0 if up else 1e9, "%s: PICK ONE.  %s: THE MISSILE FINDS IT" % [Main.key("next"), Main.key("rocket")]],
		["kit_petrel_guns", 46.0 if up else 1e9, "HOLD %s: BOTH TURRETS AT YOUR TARGET" % Main.key("fire")],
		["gear", 1e9, "LIE STILL INSIDE THE GREEN RING"], ["boost", 1e9, "HOLD %s: ALL EIGHT ENGINES" % Main.key("boost")],
		["pull", 1e9, "KEEP GOING. IT COMES UP BY ITSELF"], ["bomb", 1e9, "%s: PICK A TARGET.  %s: ONE OF SIX MISSILES" % [Main.key("next"), Main.key("rocket")]], ["gun", 1e9, "HOLD %s: BOTH TURRETS" % Main.key("fire")],
		["missile", 1e9, "%s: A SMALL ONE FOR PLANES, A BIG ONE FOR THE REST" % Main.key("rocket")]]


func on_top() -> bool:
	return true


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	var mid := Vector2(w * 0.5, h * 0.34)
	var home := g.landing or g.hull < float(g.plane.hull) * 0.4
	var o := Vector2(98, 4)                           # the small ones
	Pix.panel(c, Rect2(o, Vector2(96, 13)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, o + Vector2(4, 3), "FOR PLANES", Pix.PAPER if darts >= 1.0 else Pix.DIM)
	for i in DARTS:
		hud._mini_rocket(c, o + Vector2(68 + i * 12, 6), clampf(darts - i, 0.0, 1.0))
	if home:
		_ring_of_home(hud, c)
	if lifts and lift > 2.0 and wall > v * 5.0:
		Pix.text(c, mid, "OVER IT", Pix.GREEN, 1, 1)
	elif wall < INF and v > 25.0:                     # land ahead that is too steep for it, and to which side: gold as long as there is time, then red
		if wall > v * TURNS_IN or fmod(hud.seen, 0.5) < 0.34:
			Pix.text(c, mid, "<<  LAND AHEAD" if side < 0.0 else "LAND AHEAD  >>", Pix.GOLD if wall > v * TURNS_IN else Pix.RED, 1, 1)
	elif not up and g.player.rpm > 0.3 and v > 3.0:
		var weak := g.player.rpm < 0.9 and v > 14.0 and v < 40.0
		Pix.text(c, mid, "ALL ENGINES, OR IT STAYS IN THE WATER" if weak else "%d OF %d MPH" % [Pix.mph(v), Pix.mph(RISES)], Pix.GOLD, 1, 1)
	elif home and _home() and g.service <= 0.0:
		Pix.text(c, mid, "STOP HERE, IN THE WATER" if absf(v) > 4.0 else ("ENGINES OFF" if g.player.lever > 0.12 and g.player.by_lever else ""), Pix.GREEN, 1, 1)
	if hud.k < 0.35 and (g.veil.watched > 0 or not g.player.wheels and g.foes.any(func(f: Foe) -> bool: return f.side == 1 and f.alive() and f.position.distance_squared_to(at) < 1.6e7)):      # over the panel: does anybody see him?
		var say := "UNSEEN"
		var col := Pix.GREEN
		if g.veil.watched > 0:
			say = "SEEN BY %d" % g.veil.watched
			col = Pix.RED
		elif shows > 0.0:
			say = "YOUR FIRE IS SEEN"
			col = Pix.GOLD
		elif clear > HIGH + 6.0:
			say = "THEY SEE YOU UP HERE"
			col = Pix.GOLD
		Pix.text(c, Vector2(w - 9.0, h - 71.0), say, col, 1, 2)


## Where the boats with fuel and missiles wait.
func _ring_of_home(hud: Hud, c: Control) -> void:
	var b := berth()
	if Vector2(b.x - at.x, b.z - at.z).length() > 5000.0:
		return
	for i in 40:
		var q := hud._see(b + Vector3(NEAR * 0.7, 1.0, 0).rotated(Vector3.UP, i * TAU / 40.0))
		if q.z > 0.0:
			c.draw_rect(Rect2(Vector2(q.x, q.y).round(), Vector2(2, 1)), Pix.GREEN)
