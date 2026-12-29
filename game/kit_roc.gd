extends Kit
## ROC, the flying carrier: an airship with guns all round, and in its claws WREN, a small fighter. The trick button, tapped: he drops out in the fighter, and the ship's crew flies on by
## itself (slowly after him) and shoots for itself. Tapped again near her: they talk him back into the claw; by hand he can do that, too. Then the little one is mended and loaded again.
## Held: the next of her seven guns. Two of them hang under her belly: a pair of light ones behind the claws, and below the cabin the heavy one (105 mm, seats.gd: shell_to), for whatever stands on
## the ground, thick walls too. Her captain's trigger is a broadside: every gun that can turn there, at his target (crew.gd: eager).
## Nothing of the ship goes through craft.gd: `flies` moves her by a model of its own (_float): she hangs in the air, turns like a ship, climbs like a lift. While he is out she is not
## `game.player`: that is WREN (Stage.change_over), an ordinary plane. The ship is `big` then, a Craft that this file moves, and `stand_in`, a Foe of our side that can be shot at.
## She never lands. At home she lies still over the runway (berth), and is mended there. Whoever loses a WREN is fished out and is back aboard, as long as she is there: three of them.

const TOP := 92.0                 # m/s
const GAINS := 3.4                # ... and so many more of them in a second
const TURNS := 10.5               # degrees in a second
const CLIMBS := 18.0              # m/s
const LEAST := 75.0               # so high over everything ahead her crew keeps her, whatever he does (m)
const CEILING := 7000.0
const BERTH := 135.0              # so high over the runway she lies at home
const NEAR := 420.0
const CLAW := Vector3(0, -10.55, 6.8)
const YOUNG := 3
const AGAIN_S := 6.0              # a WREN that has come back needs this long
const DROP_S := 2.3
const REACH := 2600.0             # from here they can talk him in
const HOOKS := 17.0               # by hand: so near the claw ...
const SOFTLY := 48.0              # ... and no faster than this past it (m/s)
const GUNS := 900.0               # her crews, while he is out: so far they shoot,
const EACH := 0.08                # so often,
const HEAVY := 2                  # and the heavy one below her: which of Seats.GUNS,
const HEAVY_FAR := 1600.0
const HEAVY_S := 9.0              # and seconds between two of its shells
const HURTS := 1.1                # what a bullet of theirs does to her
const FOLLOWS := 1300.0

var act := ""                     # "" = he is aboard, "drop", "out", "hook"
var at := Vector3.INF             # where she is, whoever flies her,
var yaw := 0.0
var v := 46.0
var rise := 0.0
var spin := 0.0
var lean := 0.0
var gas := 0.5
var moored := false
var flown := -9.0
var t := 0.0
var wait := 0.0                   # until the next one is ready
var young := YOUNG
var big: Craft                    # she, while he is out,
var left := {}                    # ... and everything else he has left aboard (Stage.change_over)
var stand_in: Foe
var from := Vector3.ZERO          # the way home: where it began, seen from her, and how fast
var fast := Vector3.ZERO
var long := 5.0
var out_t := 0.0
var gun_t := 0.0
var heavy_t := 0.0
var stir_t := 0.0
var wants_y := 900.0
var jets_were := 3
var low_t := 0.0
var low := 0.0
var trips := 0


# ---------------------------------------------------------------- what the game asks

## Nobody hides an airship.
static func no_use(about: Dictionary) -> String:
	return "NOBODY HIDES AN AIRSHIP" if about.has("low") else ""


func aboard() -> bool:
	return act == ""


func tricky() -> bool:
	return act in ["", "out"]


func trick(held: bool) -> void:
	if act == "out":
		_call_home()
	elif held:
		g.used["kit_roc_guns"] = true
		g.seats.swap()
	else:
		_drop()


func berth() -> Vector3:
	return _berth_at() if aboard() else Vector3.INF


func _berth_at() -> Vector3:
	var b := g.field
	var top := b.y
	for i in 16:                                      # (over whatever stands or rises round it)
		var q := b + Vector3(70.0, 0, 0).rotated(Vector3.UP, TAU * i / 16.0)
		top = maxf(top, World.solid_y(q.x, q.z))
	return Vector3(b.x, maxf(b.y + BERTH, top + 80.0), b.z)


func on_top() -> bool:
	return not aboard()


func reach() -> float:
	return 2600.0 if aboard() else 1700.0


func needs() -> bool:
	return aboard() and young < YOUNG


func fresh() -> void:
	if aboard():
		young = YOUNG
		wait = 0.0


func stick(s: Vector2) -> Vector2:
	if aboard():
		if g.pad.gear:
			g.pad.gear = false
			g.hands.say("SHE HAS NO WHEELS. SHE LIES STILL OVER THE RUNWAY", Pix.DIM)
		if g.pad.flaps != 0:
			g.pad.flaps = 0
			g.hands.say("NO FLAPS: SHE FLOATS", Pix.DIM)
	return s


func trigger(_dt: float) -> bool:
	if not aboard():
		return false
	g.crew.fire()
	g.used["kit_roc_broadside"] = true
	return true


func release() -> bool:
	if not aboard():
		return false
	if g.gun_t <= 0.0:
		g.gun_t = 3.0
		g.say_feed("NO MISSILES.  %s: DROP OUT IN THE FIGHTER" % Main.key("seat"), Pix.GOLD)
	return true


func cuts_runways() -> bool:
	return aboard()


## A crash of the little one is none: they fish him out (_fished_out), as long as she is there.
func fishes() -> bool:
	return act != "" and is_instance_valid(stand_in) and stand_in.alive()


func loss(_last: bool) -> String:
	return "" if act == "" else "crash1"


# ---------------------------------------------------------------- how she floats

func flies(dt: float) -> bool:
	match act:
		"drop":
			_dropping(dt)
			return true
		"hook":
			_homeward(dt)
			return true
		"out":
			return false
	var p := g.player
	if at == Vector3.INF or p.position.distance_to(at) > 60.0 or g.clock - flown > 0.4:
		_put_down()
	flown = g.clock
	at = p.position                                   # (a storm may have pushed her)
	_float(dt, _hand(), _power(), _brakes())
	_show(p, dt)
	if moored and p.brake:                            # (stopped with the brake: the lever goes back, or she would be off again)
		p.lever = 0.0
	p.wheels = moored
	p.air_t = 0.0 if moored else p.air_t + dt
	return true


## Somebody has put her somewhere: at the start of the runway, or in the air.
func _put_down() -> void:
	var p := g.player
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	yaw = atan2(-f.x, -f.z)
	moored = p.wheels
	if moored:
		at = _berth_at()
		v = 0.0
		p.lever = 0.0
		p.rpm = 0.0
	else:
		at = p.position
		at.y = maxf(at.y, _top_ahead() + LEAST + 60.0)
		v = 50.0
		p.lever = 0.6
		p.rpm = 0.6
		p.air_t = 9.0
	rise = 0.0
	spin = 0.0
	lean = 0.0
	_show(p, 0.0)
	g.aim.reset()
	g.a_lag = p.frame
	g.b_lag = p.frame


## What he wants, whichever way he steers: x to the right, y up.
func _hand() -> Vector2:
	var p := g.player
	if g.strike.watching or g.spy.on:
		return Vector2.ZERO
	var s: Vector2 = g.pad.steer
	if g.seats.gunning():                             # (up is up: he isn't flying her)
		return Vector2(s.x, -s.y if Snd.opt.invert else s.y)
	if g.from_above():
		var f := Vector2(p.ahead().x, p.ahead().z).normalized()
		return Vector2(clampf(f.angle_to(Vector2(s.x, -s.y)) * 2.3, -1.0, 1.0) if s.length() > 0.25 else 0.0, 0.0)
	if Snd.aims():                                    # the circle: which way, and how much higher or lower
		var to := g.aim.dir()
		var off := wrapf(yaw - atan2(-to.x, -to.z), -PI, PI)
		var high := g.aim.pitch
		return Vector2(clampf(s.x + clampf(off * 2.4 - spin * 3.0, -1.0, 1.0), -1.0, 1.0), clampf(s.y + signf(high) * maxf(absf(high) - 0.04, 0.0) * 4.0, -1.0, 1.0))
	return Vector2(clampf(s.x + g.pad.rudder, -1.0, 1.0), s.y)


func _power() -> float:
	var p := g.player
	if g.strike.watching or g.seats.gunning():
		return clampf(v / TOP, 0.0, 1.0)
	if p.by_lever:
		return minf(p.lever, 1.0)
	return 1.0 if p.push > 0.3 else (0.0 if p.brake else clampf(float(g.plane.cruise) / TOP, 0.0, 1.0))


func _brakes() -> bool:
	return g.player.brake and not g.seats.gunning()


## The highest thing on her way in the next half minute, and round her.
func _top_ahead() -> float:
	var f := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var top := 0.0
	for i in range(-1, 14):
		for s: float in [-1.0, 0.0, 1.0]:
			var q := at + f * (i * maxf(v, 30.0) * 2.1) + f.cross(Vector3.UP) * s * 55.0
			top = maxf(top, maxf(World.solid_y(q.x, q.z), g.town.roof_at(q.x, q.z, 20.0) if q.distance_to(at) < 900.0 else 0.0))
	return top


func _float(dt: float, hand: Vector2, power: float, brake: bool) -> void:
	gas = power
	var goal := TOP * power if not brake else 0.0
	if power < 0.04:
		goal = 0.0
	v = move_toward(v, goal, dt * GAINS * (1.0 if goal > v else 0.8 + float(brake) * 1.2))
	var most := deg_to_rad(TURNS) * lerpf(0.55, 1.0, clampf(v / 40.0, 0.0, 1.0))
	spin = lerpf(spin, hand.x * most, 1.0 - exp(-0.9 * dt))
	yaw = wrapf(yaw - spin * dt, -PI, PI)
	lean = lerpf(lean, clampf(spin / most, -1.0, 1.0) * 0.10, 1.0 - exp(-0.8 * dt))
	low_t -= dt
	if low_t <= 0.0:
		low_t = 0.3
		low = _top_ahead()
	var up := hand.y * CLIMBS
	var room := at.y - (low + LEAST)                  # her crew keeps her out of the hills
	up = maxf(up, clampf(-room * 0.4, -CLIMBS * 0.2, CLIMBS * 1.7)) if room < 30.0 else maxf(up, -maxf(room - 20.0, 0.0) * 0.4)
	up = minf(up, (CEILING - at.y) * 0.2)
	rise = lerpf(rise, up, 1.0 - exp(-0.8 * dt))
	at += Vector3.FORWARD.rotated(Vector3.UP, yaw) * v * dt + Vector3.UP * rise * dt
	at.y += sin(g.clock * 0.6) * 0.25 * dt
	var b := _berth_at()
	var was := moored
	moored = v < 3.0 and (power < 0.10 or brake) and Vector2(at.x - b.x, at.z - b.z).length() < NEAR and at.y < b.y + 420.0
	if moored:                                        # they take her lines, and pull her down to her place
		at = at.lerp(b, 1.0 - exp(-0.35 * dt))
		rise = 0.0
		if not was and aboard() and g.clock > 2.0:
			g.say_feed("THEY HAVE HER LINES", Pix.GREEN)
			Snd.play("clunk", -5.0, 0.6)


## Whoever stands for her in the picture is where she is.
func _show(p: Craft, dt: float) -> void:
	p.position = at
	p.speed = v
	p.vel = Vector3.FORWARD.rotated(Vector3.UP, yaw) * v + Vector3.UP * rise
	p.frame = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(rise / 60.0, -0.16, 0.16))
	p.att = p.frame * Basis(Vector3.BACK, -lean)
	p.bank = -lean
	p.rates = Vector3(0, -spin, 0)
	p.steer = p.steer.lerp(Vector2(clampf(spin * 5.0, -1.0, 1.0), clampf(rise / CLIMBS, -1.0, 1.0)), 1.0 - exp(-4.0 * dt))
	p.mach = v / Craft.sound(at.y)
	p.ias = v
	p.gee = 1.0
	p.aoa = 0.0
	p.slip = 0.0
	p.stalled = false
	p.boost = false
	p.rpm = lerpf(p.rpm, maxf(gas, 0.12), 1.0 - exp(-0.8 * dt))
	p.thrust = 0.1 + 0.5 * p.rpm
	p.hold_now = 1.0
	p.ground = at.y
	p.gear_out = false
	p.gear = 0.0
	p.notch = 0
	p.flap = 0.0


## She can touch a hill, but it is a slow thing: it hurts, and she gets away from it.
func touch() -> bool:
	if act in ["drop", "hook"]:
		g.pull_up = false
		return true
	if act == "out":
		return at.distance_to(g.player.position) < 75.0      # (close to her nobody crashes into her)
	g.pull_up = false
	g.impact = 99.0
	var size := float(g.plane.size)
	for q: Vector3 in [Vector3(0, -2, -30), Vector3(0, -9, 0), Vector3(0, -4, 30), Vector3(26, 4, 0), Vector3(-26, 4, 0)]:
		var w := at + g.player.att * q * size
		var y := World.roof_y(w.x, w.z)
		if w.y < y:
			at.y += minf(y - w.y, 6.0)
			g.player.position = at
			rise = maxf(rise, 6.0)
			if v > 8.0:
				g.hit_me(float(g.plane.hull) * 0.004 * v, w, true, "hill")
				v *= 0.7
				g.shake = 1.0
				Snd.play("crash", -6.0, 0.6)
	return true


# ---------------------------------------------------------------- out, and home again

func _claw() -> Vector3:
	return at + _basis() * CLAW * float(Planes.find("roc").size)


func _basis() -> Basis:
	return Basis(Vector3.UP, yaw)


func _drop() -> void:
	if young <= 0 or wait > 0.0:
		g.hands.say("NO WREN IS LEFT" if young <= 0 else "THE NEXT ONE IS READY IN %d S" % ceili(wait), Pix.GOLD)
		Snd.play("empty", -7.0)
		return
	g.used["kit_roc_drop"] = true
	trips += 1
	var hurt := g.hull
	var gear_way := v
	jets_were = g.jets
	left = g.change_over("wren")
	big = left.craft
	left["hull"] = hurt
	stand_in = g.spawn("roc", at, Vector3.FORWARD.rotated(Vector3.UP, yaw))
	stand_in.side = 0
	stand_in.mode = "led"
	stand_in.hp = hurt
	stand_in.full = float(Planes.find("roc").hull)
	stand_in.body.visible = false
	act = "drop"
	t = 0.0
	out_t = 0.0
	wants_y = maxf(at.y, 700.0)
	v = gear_way
	moored = false
	_show_young(false)
	_dropping(0.0)
	g.aim.reset()
	g.a_lag = g.player.frame
	g.b_lag = g.player.frame
	g.view = "chase" if not g.view in ["chase", "cockpit"] else g.view
	g.view_t = 1.0
	g.cut = 0.55
	g.hint = "kit_roc_home"
	g.hint_t = 9.0
	Snd.play("release", 0.0, 0.7)
	Snd.play("clunk", 0.0, 0.8)
	Snd.rumble(0.5, 0.3, 0.2)


## Down and forward from the claw, and the engine catches.
func _dropping(dt: float) -> void:
	var p := g.player
	t += dt
	g.pad.fire = false
	g.pad.rocket = false
	g.safe = maxf(g.safe, 0.5)
	var k := clampf(t / DROP_S, 0.0, 1.0)
	var way := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var fall := 26.0 * k * k + 14.0 * k
	var on := 235.0 * k * k * 0.62
	var was := p.position
	p.position = _claw() + Vector3.DOWN * fall + way * on
	var vel := (p.position - was) / dt if dt > 0.0 else way * v
	p.vel = vel
	p.speed = maxf(vel.length(), 40.0)
	p.face((way + Vector3.DOWN * 0.30 * sin(k * PI)).normalized())
	p.thrust = k
	p.rpm = k
	p.gear_out = false
	p.gear = 0.0
	p.wheels = false
	if t > 0.5 and t - dt <= 0.5:
		Snd.play("light", 0.0, 1.0)
	if t >= DROP_S:
		act = "out"
		p.speed = maxf(p.speed, 165.0)
		p.vel = p.ahead() * p.speed
		p.air_t = 9.0
		g.hands.fresh_in_the_air()
		p.lever = 0.9
		p.rpm = 0.9
		g.safe = 1.2
		g.aim.reset()


func _seen_from_her(where: Vector3) -> Vector3:
	return _basis().inverse() * (where - at)


func _call_home() -> void:
	var off := g.player.position.distance_to(at)
	if not is_instance_valid(stand_in) or not stand_in.alive():
		return
	if off > REACH:
		g.hands.say("TOO FAR FROM HER: %.1f KM" % (off / 1000.0), Pix.GOLD)
		Snd.play("empty", -8.0)
		return
	g.used["kit_roc_home"] = true
	g.spy.shut()
	act = "hook"
	t = 0.0
	from = _seen_from_her(g.player.position)
	fast = _basis().inverse() * (g.player.vel - _her_speed())
	long = clampf(off / 150.0, 4.0, 13.0)
	Snd.play("accept", -5.0)
	g.hands.say("THEY TALK YOU IN", Pix.GREEN)


func _her_speed() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, yaw) * v + Vector3.UP * rise


## A curve that ends under the claw, coming from astern, and the last bit straight up.
func _homeward(dt: float) -> void:
	var p := g.player
	t += dt
	g.pad.fire = false
	g.pad.rocket = false
	g.safe = maxf(g.safe, 0.4)
	var claw := CLAW * float(Planes.find("roc").size)
	var under := claw + Vector3(0, -13.0, 6.0)
	var k := clampf(t / long, 0.0, 1.0)
	var where: Vector3
	if t < long:
		var k2 := k * k
		var k3 := k2 * k
		var end := Vector3(0, 2.0, -16.0) * long
		where = from * (2 * k3 - 3 * k2 + 1) + fast * long * (k3 - 2 * k2 + k) + under * (3 * k2 - 2 * k3) + end * (k3 - k2)
		if from.z < 40.0:                             # he comes over her bow: round her, not through her
			var side := signf(from.x) if absf(from.x) > 1.0 else 1.0
			where += Vector3(side * 120.0, -34.0, 0.0) * sin(k * PI) * smoothstep(40.0, -80.0, from.z)
	else:
		where = under.lerp(claw, smoothstep(0.0, 1.0, (t - long) / 1.4))
	var to := at + _basis() * where
	to.y = maxf(to.y, World.solid_y(to.x, to.z) + 12.0)
	var vel := (to - p.position) / maxf(dt, 0.001)
	p.position = to
	p.vel = vel
	p.speed = vel.length()
	var her := Vector3.FORWARD.rotated(Vector3.UP, yaw)
	var slow := smoothstep(0.6, 0.97, k)
	var nose := vel.normalized() if vel.length() > 5.0 else her
	nose = nose.slerp(her, slow) if nose.dot(her) > -0.98 else her
	var turn := p.ahead().signed_angle_to(nose, Vector3.UP) / maxf(dt, 0.001)
	p.frame = p.frame.orthonormalized().slerp(Basis.looking_at(nose, Vector3.UP), 1.0 - exp(-6.0 * dt)).orthonormalized()
	p.bank = lerpf(p.bank, clampf(turn * 0.9, -0.9, 0.9) * (1.0 - slow), 1.0 - exp(-4.0 * dt))
	p.att = p.frame * Basis(Vector3.BACK, p.bank)
	p.thrust = lerpf(0.6, 0.15, slow)
	if t >= long + 1.4:
		_hooked(false)


## Back in the claw, and he is her captain again.
func _hooked(by_hand: bool) -> void:
	if by_hand:
		g.score += 500
		g.say_feed("HOOKED ON BY HAND  +500", Pix.GREEN)
	else:
		g.say_feed("HOOKED ON", Pix.GREEN)
	Snd.play("clunk", 2.0, 0.7)
	Snd.play("loaded", -4.0)
	Snd.rumble(0.6, 0.3, 0.2)
	wait = AGAIN_S
	_aboard_again()


func _aboard_again() -> void:
	if g.hint == "kit_roc_home":
		g.hint_t = 0.0
	left["hull"] = maxf(stand_in.hp, 1.0) if is_instance_valid(stand_in) else 1.0
	if is_instance_valid(stand_in):
		_nobody_hunts_her()
		g.drop(stand_in)
	stand_in = null
	act = ""
	g.change_over("roc", left)
	left = {}
	big = null
	flown = g.clock
	g.player.visible = true
	g.player.position = at
	_show(g.player, 0.0)
	g.player.lever = gas
	g.player.air_t = 9.0
	g.player.wheels = false
	_show_young(young > 0)
	g.aim.reset()
	g.a_lag = g.player.frame
	g.b_lag = g.player.frame
	g.view_t = 1.0
	g.cut = 0.7
	g.safe = maxf(g.safe, 0.6)


## His WREN is gone, he isn't.
func _fished_out() -> void:
	young -= 1
	if is_instance_valid(g.seat):
		g.seat.queue_free()
	g.seat = null
	g.in_pieces = false
	g.state = "fly"
	g.state_t = 10.0
	g.slowmo = 0.0
	g.hurt = 0.0
	g.lost_jets = maxi(g.lost_jets - maxi(jets_were - g.jets, 0), 0)
	g.jets = jets_were
	wait = 4.0
	_aboard_again()
	g.say_feed("FISHED OUT.  %s" % ("%d WREN%s LEFT" % [young, "" if young == 1 else "S"] if young > 0 else "THAT WAS THE LAST WREN"), Pix.GOLD)


## She is shot down while he is out: then she falls, and with her everything he had.
func _she_falls() -> void:
	g.say_feed("ROC IS GOING DOWN", Pix.RED)
	g.jets = jets_were
	_aboard_again()
	g.safe = 0.0
	g._smash(at, World.wet(at.x, at.z), "flak")
	for i in 6:
		g.fx.boom(at + Vector3(randf_range(-14, 14), randf_range(-8, 8), randf_range(-40, 40)), 22.0, g.player.vel * 0.5)


func again() -> void:
	at = g.player.position                           # (never nowhere: the camera asks before she has flown a moment)
	flown = -9.0
	young = YOUNG
	wait = 0.0


func away() -> void:
	if is_instance_valid(stand_in):
		g.drop(stand_in)
	stand_in = null


# ---------------------------------------------------------------- while he is out

func tick(dt: float) -> void:
	wait = maxf(wait - dt, 0.0)
	if act == "out":
		out_t += dt
		var p := g.player
		if out_t > 5.0 and p.position.distance_to(_claw()) < HOOKS and (p.vel - _her_speed()).length() < SOFTLY and p.position.y < _claw().y + 4.0:
			_hooked(true)


func always(dt: float) -> void:
	if aboard():
		if is_instance_valid(g.player) and g.plane.id == "roc":
			_show_young(young > 0 and wait <= 0.0)
		return
	if g.state in ["demo"]:
		return
	_float(dt, _her_own_mind(), clampf(_her_gas(), 0.0, 1.0), false)
	if is_instance_valid(big):
		_show(big, dt)
		big.show_body(dt, g.fx.now)
		big.visible = true
	if not is_instance_valid(stand_in) or not stand_in.alive():
		if g.state == "fly":
			_she_falls()
		return
	stand_in.position = at
	stand_in.vel = _her_speed()
	stand_in.frame = Basis(Vector3.UP, yaw)
	stand_in.att = stand_in.frame
	stand_in.body.global_transform = Transform3D(stand_in.att, at)
	if g.state in ["crash", "chute"] and g.state_t > (1.4 if g.state == "crash" else 2.2):
		_fished_out()
		return
	if g.state in ["won", "lost"]:
		return
	_under_fire(dt)
	_shoots(dt)
	_stir(dt)


## Her crew follows him, but not into the thick of it.
func _her_own_mind() -> Vector2:
	var to := g.player.position - at
	var flat := Vector2(to.x, to.z)
	var turn := 0.25
	if flat.length() > FOLLOWS:
		turn = clampf(wrapf(yaw - atan2(-to.x, -to.z), -PI, PI) * 1.5 - spin * 3.0, -1.0, 1.0)
	return Vector2(turn, clampf((wants_y - at.y) * 0.03, -1.0, 1.0))


func _her_gas() -> float:
	var off := Vector2(g.player.position.x - at.x, g.player.position.z - at.z).length()
	return 0.45 if act == "hook" else lerpf(0.5, 1.0, clampf((off - FOLLOWS) / 1500.0, 0.0, 1.0))


func _under_fire(dt: float) -> void:
	for s in g.shots:
		if s.mine or s.life <= 0.0 or s.pos.distance_squared_to(at) > 12000.0:
			continue
		var hit: Variant = stand_in.struck(s.pos - s.vel * dt, s.pos)
		if hit != null:
			s.life = 0.0
			g.fx.sparks(hit, 3, 40.0, stand_in.vel)
			g.harm(stand_in, s.dmg * HURTS, hit, false)


## Her guns, as well as their crews can.
func _shoots(dt: float) -> void:
	heavy_t -= dt
	if heavy_t <= 0.0:
		heavy_t = 0.5
		var best: Foe = null
		var least := HEAVY_FAR
		for f in g.foes:
			if f.side == 1 and f.alive() and not f.shut and f.kind in Foe.GROUND and f.position.y < at.y - 40.0 and (not f.t.has("flat") or f.meant(g.goal_of)):
				var d := f.position.distance_to(at)
				if d < HEAVY_FAR and d * (0.4 if f == g.choice.who or f.meant(g.goal_of) else 1.0) < least:
					least = d * (0.4 if f == g.choice.who or f.meant(g.goal_of) else 1.0)
					best = f
		if best:
			heavy_t = HEAVY_S
			var gun := at + _basis() * Vector3(0, -11.2, -9.0) * float(Planes.find("roc").size)
			g.seats.shell_to(gun + (best.position - gun).normalized() * 6.0, Choice.middle(best) + best.vel * (best.position.distance_to(gun) / float(Seats.GUNS[HEAVY].fast)), HEAVY, true, _her_speed(), 0.004)
	gun_t -= dt
	if gun_t > 0.0:
		return
	gun_t = EACH
	var near := g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.alive() and not f.shut and f.position.distance_to(at) < GUNS and (f.kind in ["air", "path", "drone", "sea", "bot"] or f.kind == "site" and float(f.t.get("armor", 1.0)) >= 0.5 and not f.type in Foe.BUILDINGS))
	if near.is_empty():
		return
	for i in mini(near.size(), 2):
		var f: Foe = near.pick_random()
		var muzzle := at + (f.position - at).normalized() * 16.0
		var lead := f.position + (f.vel - stand_in.vel) * (f.position.distance_to(muzzle) / Stage.GUN_FAST) - muzzle
		var s := Shot.new()
		s.pos = muzzle
		s.vel = (lead.normalized() + Fx.anywhere() * 0.014).normalized() * Stage.GUN_FAST + stand_in.vel
		s.life = GUNS / Stage.GUN_FAST
		s.dmg = 1.1
		s.fat = 0.5
		s.col = Color(1.0, 0.80, 0.42)
		s.counts = false
		s.by = "crew"
		g.shots.append(s)


## An airship is a big thing: some of theirs always go for her.
func _stir(dt: float) -> void:
	stir_t -= dt
	if stir_t > 0.0:
		return
	stir_t = 2.0
	for f in g.foes:
		if f.kind != "air" or f.side != 1 or not f.alive() or f.type in ["heli", "vulture"] or f.tag != "":
			continue
		if is_instance_valid(f.prey):
			if f.prey == stand_in and randf() < 0.15:
				f.prey = null
		elif f.position.distance_to(at) < 2400.0 and randf() < (0.35 if f.position.distance_to(at) < f.position.distance_to(g.player.position) else 0.12):
			f.prey = stand_in


func _nobody_hunts_her() -> void:
	for f in g.foes:
		if is_instance_valid(f.prey) and f.prey == stand_in:
			f.prey = null


func bait(f: Foe) -> Craft:
	return stand_in if fishes() and f.position.distance_to(at) < f.position.distance_to(g.player.position) else null


# ---------------------------------------------------------------- what one sees and hears

func _show_young(there: bool) -> void:
	for c: Craft in [g.player, big]:
		if is_instance_valid(c):
			for m: Dictionary in c.moving:
				if m.kind == "young":
					(m.node as Node3D).visible = there


## A giant needs a camera that stands further off.
func rig(which: String) -> Array:
	if act in ["drop", "hook"] and which == "chase" and (act == "hook" and t > long - 0.6 or act == "drop" and t < 1.1):      # from the side, one sees the claw let go
		var c := _claw()
		var q := c + _basis() * Vector3(44.0, -9.0, -26.0)
		return [q, Basis.looking_at(c + _basis() * Vector3(0, -2.0 - 8.0 * t * float(act == "drop"), -8.0) - q, Vector3.UP), 58.0]
	if not aboard() or not which in ["chase", "top"]:
		return []
	if which == "top":
		return [at + Vector3(0, 620, 0) + Vector3(g.player.vel.x, 0, g.player.vel.z) * 1.0, Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), 50.0]
	if g.choice.shown():
		return []
	var turn := Basis(Vector3.UP, -g.head.x * 1.3) * Basis(Vector3.RIGHT, clampf(g.head.y, -0.9, 0.9))
	var e := (Basis(Vector3.UP, atan2(-(-g.a_lag.z).x, -(-g.a_lag.z).z)) if not Snd.aims() or g.player.wheels else g.aim.eye) * turn
	return [at + e * Vector3(0, 34.0, 148.0), e * Basis(Vector3.RIGHT, -0.05), 60.0]


func keeps() -> Vector2:
	return Vector2(400, 300)


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	if aboard():
		if g.landing and not g.player.wheels:
			var b := _berth_at()
			var q := hud._see(b)
			if q.z > 0.0:
				var far := b.distance_to(at)
				var r := clampf(26000.0 / maxf(far, 1.0), 6.0, 60.0)
				for i in 28:
					var a := TAU * i / 28.0
					c.draw_rect(Rect2((Vector2(q.x, q.y) + Vector2(cos(a), sin(a)) * r).round(), Vector2.ONE * 2.0), Pix.GREEN)
				Pix.text(c, Vector2(q.x, q.y - r - 10.0), "LIE STILL HERE" if far < 900.0 else "%.1f KM" % (far / 1000.0), Pix.GREEN, 1, 1)
		return
	var hp := clampf(stand_in.hp / stand_in.full, 0.0, 1.0) if is_instance_valid(stand_in) else 0.0
	var off := at.distance_to(g.player.position)
	var col := Pix.GREEN if hp > 0.6 else (Pix.GOLD if hp > 0.3 else Pix.RED)
	var o := Vector2(98, 4)
	Pix.panel(c, Rect2(o, Vector2(118, 13)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, o + Vector2(4, 3), "ROC", col)
	Pix.bar(c, o + Vector2(24, 4), 10, hp, col, Color(0.2, 0.22, 0.28, 0.8), Vector2(3, 5))
	Pix.text(c, o + Vector2(116, 3), "%.1f KM" % (off / 1000.0), Pix.GREEN if off < REACH else Pix.DIM, 1, 2)
	if act != "out" or g.spy.on or g.strike.watching:
		return
	var there := _claw()
	var q := hud._see(there)
	if q.z < 0.0 or q.x < 12.0 or q.x > w - 12.0 or q.y < 20.0 or q.y > h * 0.94:
		hud._edge(c, q, Pix.BLUE, w, h * (0.80 if hud.k > 0.5 else 1.0), 6.0)
	else:
		var m := Vector2(q.x, q.y).round()
		var r := clampf(9000.0 / maxf(off, 1.0), 4.0, 40.0)
		for i in 5:
			Pix.line(c, m + Vector2(-r + i, -r * 0.6 + i), m + Vector2(-r + i, -r * 0.6 + i + 1), Pix.BLUE)
			Pix.line(c, m + Vector2(r - i, -r * 0.6 + i), m + Vector2(r - i, -r * 0.6 + i + 1), Pix.BLUE)
		Pix.text(c, m + Vector2(0, -r - 9.0), "ROC", Pix.BLUE, 1, 1)
		if off < 260.0:
			var past := (g.player.vel - _her_speed()).length()
			Pix.text(c, m + Vector2(0, r + 4.0), "TOO FAST" if past > SOFTLY else "INTO THE CLAW", Pix.GOLD if past > SOFTLY else Pix.GREEN, 1, 1)
	if off < REACH and (g.hull < float(g.plane.hull) * 0.5 or g.rack < 1.0 and out_t > 20.0) and fmod(hud.seen, 1.0) < 0.7:
		Pix.text(c, Vector2(w * 0.5, h * 0.33), "%s: BACK TO ROC" % Main.key("seat"), Pix.GREEN, 1, 1)


func tips() -> Array:
	if not aboard():
		return [["kit_roc_home", 6.0, "%s: BACK TO ROC, AND MENDED" % Main.key("seat")]]
	return [
		["kit_roc_drop", 4.0, "%s: DROP OUT IN THE FIGHTER" % Main.key("seat")],
		["kit_roc_broadside", 13.0, "HOLD %s: ALL HER GUNS AT YOUR TARGET.  %s: PICK ONE" % [Main.key("fire"), Main.key("next")]],
		["kit_roc_guns", 26.0, "HOLD %s: MAN HER GUNS.  TWO LOOK DOWN" % Main.key("seat")],
		["missile", 1e9, "NO MISSILES. %s: DROP OUT" % Main.key("seat")], ["bomb", 1e9, "HER HEAVY GUN BREAKS WALLS: HOLD %s" % Main.key("fire")], ["gun", 1e9, "HOLD %s: ALL HER GUNS" % Main.key("fire")],
	]


func sounds(_dt: float) -> void:
	if not aboard():
		var near := clampf(1.0 - at.distance_to(g.cam.position) / 900.0, 0.0, 1.0)
		Snd.loop("props", -34.0 + 20.0 * near if near > 0.02 and g.state == "fly" else -60.0, 0.7)
