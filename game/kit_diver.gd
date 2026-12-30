class_name Diver
extends Kit
## What every plane that swims can do (DIPPER: kit_dipper.gd, EMPEROR: kit_emperor.gd; only the numbers under "what differs" are their own). Over the sea it dives in (by itself with the trick button, or by hand:
## it just flies into it) and flies on down there: slower, with a screw. Up again: the button, or a hard pull at the surface, and it leaps out.
## The sea floor is 70 m down, but for one place: the Mariana Trench (trench.gd). In there `_off_the_walls` keeps it from the rock, and it gets as deep as its hull can stand (`crush`).
## Nobody sees it under water. But whoever hunts submarines listens: the faster it swims and the nearer it is, the better they hear it (`_listen`), and then barrels come down (`charges`).
## Its torpedoes run at a ship's keel and look for her themselves (`eels`). What it looks like down there: deep.gdshader, World.under; ships show the red part of their hulls (`keels`).

const SHALLOW := -9.0             # so deep the water has to be
const TOO_FAST := 205.0           # m/s: harder than that the water is like a wall
const FLOOR := 7.0                # so far it keeps from the ground by itself
const PEEPS := -3.6               # as high as it can swim without coming out
const LEAPS_FROM := -20.0         # from here on, nose up, everything it has goes into the leap ...
const LEAPS := 124.0              # ... out of the water at this speed
const HIDDEN := -8.0              # deeper than this nobody sees it at all
const KEEPS := 17.0               # ... and so far from the trench's walls
const ROLLS_IN := -18.0           # sent down by the button it levels out about here
const LOW := 300.0                # below this the button doesn't fly it down like a plane: over it goes, in one bend, like a dolphin (_bends)
const BENDS := 1.10               # rad/s, that bend
const STAYS := 1.5                # s: so long he has it in the air, in the leap that comes back by itself
const SEA := Color(0.98, 1.22, 1.55)      # white water: spray is lit like smoke, golden in the sun and brown in the shade, and this takes it back
const KNOWS_S := 7.0              # s after a leap: what he has picked its missiles take wherever it is
const STEEPLY := 0.75             # from here on, nose down in the deep, its own weight pulls it along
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

# ---- what differs
var name_is := "dipper"           # what its tips are called in the save
var pace := Vector2(8.0, 64.0)    # m/s, slowest and fastest under water
var turns := 0.95                 # rad/s, the stick (it leans into the turn) ...
var tail := 1.05                  # ... and the rudder on top of it: also when it creeps
var rises := 0.80
var steep := 1.15                 # its nose, at the most
var weight := 46.0                # so much faster it is on its way straight down into the trench
var tubes_n := 4
var loads_s := 16.0               # one more torpedo
var crush := 4000.0               # metres: deeper its hull can't go
var lamp_k := 1.0                 # its lamps: how strong ...
var lamp_weak := 0.0095           # ... and how fast they get weaker on their way
var gauge_top := 78.0             # where the depth begins on the panel
var out_says := ""                # what the panel says about getting out, if it isn't the button
var feet := Vector3(0, 0.12, 8.6) # where the bubbles come from

var under := false
var needles: Array[Shot] = []      # EMPEROR's rounds under water (game.gd draws them with the other tracers)
var by_itself := 0                # -1: it dives by itself, 1: it comes up by itself
var returns := false              # this leap goes back in by itself
var bends := false                # it is on that bend now: yaw, pitch and fast are its own in the air, too
var bend_v := 0.0
var levels := false               # sent down: it levels out by itself, until he takes the stick
var turn_v := 0.0                 # how fast it is turning
var lever_was := -1.0             # where his throttle stood before the leap
var crossed := 9.0                # since the eye went through the surface
var eye_was := false
var pearls := []                  # drops on the glass: [x, y, how fast, how long]
var push := 0.0                   # so far the camera is pushed to his side of the surface (eye_at), ...
var push_from := 0.0
var pushed_under := false
var scope_is: Periscope
var yaw := 0.0
var pitch := 0.0
var fast := 0.0
var since := 9.0                  # since it went in or came out
var tubes := 4.0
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
var sinks_k := 0.0                # how much its weight pulls it along by now
var in_trench := false
var zone := -1                    # the deepest zone of this dive (Trench.ZONES)
var deepest := 0.0                # metres, in this sortie
var scrape_t := 0.0
var creak_t := 12.0
var makes_room := 0.0             # so far down the panels have moved (_below_the_radio)
var gripped := 0.0                # something has it (held_by)


func _init(game: Game) -> void:
	super(game)
	scope_is = Periscope.new(game)


func tricky() -> bool:
	return true


func deep() -> bool:
	return under and (g.state in ["fly", "won"] or g.state in ["crash", "lost"] and g.wreck.y < -100.0)


## A beast has it: hardly anything of its own speed is left, and it turns the way it is turned.
func held_by(_who: Beast, dt: float) -> void:
	fast = move_toward(fast, 5.0, 90.0 * dt)
	yaw += sin(g.clock * 1.7) * dt * 0.5
	pitch = clampf(pitch + sin(g.clock * 1.1) * dt * 0.3, -steep, steep)
	g.shake = maxf(g.shake, 0.22)
	gripped = 0.3


## Hit hard: off it goes. (hard 0: it has been crushed, and this is what one sees of that.)
func shoved(way: Vector3, hard: float) -> void:
	var p := g.player
	if hard > 0.0:
		var v := (_way() * fast + way * hard * 1.6).normalized()
		yaw = atan2(-v.x, -v.z)
		pitch = clampf(asin(clampf(v.y, -1.0, 1.0)), -steep, steep)
		return
	var at := p.position
	g.fx.puff(at, Vector3.ZERO, 26.0, 1.0, 0.22, Color(1.0, 0.98, 0.9), 5)
	for i in 60:
		var d := Fx.anywhere()
		g.fx.puff(at + d * 5.0, d * randf_range(4, 26) + Vector3.UP * 5.0, 1.4, randf_range(3.0, 10.0), randf_range(1.0, 5.0), Color(0.86, 0.96, 1.0), 4, 15.0, 1.6)
	g._scatter(at, p.vel * 0.2, 13)
	Snd.play("deepone", 0.0, 1.8)


## Lost in the trench: the eye stays there with what is left of it.
func rig(which: String) -> Array:
	if which != "crash" or g.wreck.y > -100.0:
		return []
	var a := 0.6 + g.state_t * 0.25
	var q := g.wreck + Vector3(cos(a), 0.35, sin(a)) * (30.0 + g.state_t * 5.0)
	return [q, Basis.looking_at(g.wreck + Vector3.UP * (4.0 + g.state_t * 3.0) - q, Vector3.UP), 60.0]


## Water deep enough to dive into.
func swims(at: Vector3) -> bool:
	return World.land(at.x, at.z) < SHALLOW


func fresh() -> void:
	tubes = float(tubes_n)


func again() -> void:
	if g.wreck.y < -100.0:                            # lost in the trench: the next one is sent down to where he was, a little higher
		_sent_down()
		return
	under = false
	for f in g.player.flames:
		f.visible = true
	by_itself = 0
	since = 9.0
	heard.clear()
	_forget()


## Nothing of the last way in or out is left.
func _forget() -> void:
	returns = false
	bends = false
	levels = false
	turn_v = 0.0
	lever_was = -1.0
	scope_is.gone()


func _sent_down() -> void:
	var p := g.player
	var o := g.wreck - Trench.here(g.wreck)
	var d := maxf(-o.y - 170.0, 40.0)
	p.position = Trench.here(g.wreck) + Vector3(Trench.mid(o.z, d), -d, o.z)
	under = true
	by_itself = 0
	since = 5.0
	_forget()
	pitch = -0.35
	fast = pace.y * 0.6
	yaw = 0.0 if o.z > 0.0 else PI
	p.face(_way())
	p.spread = 1.0
	p.swing = 1.0
	tubes = float(tubes_n)
	zone = Trench.zone(d)
	g.safe = 5.0
	g.a_lag = Basis(Vector3.UP, yaw)
	g.b_lag = g.a_lag
	g.aim.look_at_dir(_way())
	g.say_feed("SENT DOWN TO YOU", Pix.BLUE)


func needs() -> bool:
	return tubes < tubes_n - 0.5


func away() -> void:
	under = false
	g.beasts.clear()
	if is_instance_valid(buoy):
		buoy.queue_free()
	Snd.muffle(false)
	scope_is.gone()
	for q: Dictionary in eels + charges:
		(q.n as Node3D).queue_free()
	eels.clear()
	charges.clear()


# ---------------------------------------------------------------- the hands

## Tapped: up and out, or down and in. Held down there: out, over the top, and in again by itself.
func trick(held: bool) -> void:
	var p := g.player
	if p.wheels:
		g.hands.say("FIRST INTO THE AIR", Pix.DIM)
		return
	if under:
		scope_is.drop(false)
		by_itself = 1 if by_itself != 1 or held and not returns else 0
		returns = held and by_itself == 1
		levels = false
		g.used["kit_%s_up" % name_is] = true
		if returns:
			g.used["kit_%s_leap" % name_is] = true
		g.hands.say(("OUT, AND BACK IN" if returns else "UP AND OUT") if by_itself == 1 else "STAYS DOWN", Pix.BLUE)
	elif by_itself == -1 or returns:
		by_itself = 0
		returns = false
		bends = false
		g.hands.say("STAYS UP", Pix.DIM)
	elif _way_in() == Vector3.INF:
		g.hands.say("NO DEEP WATER AHEAD", Pix.GOLD)
		Snd.play("empty", -8.0)
		return
	else:
		by_itself = -1
		g.used["kit_%s_in" % name_is] = true
		g.hands.say("DOWN INTO THE SEA", Pix.BLUE)
	Snd.play("detent", -3.0, 0.9)


## Where it would go in if it dived now: straight ahead, twenty degrees down; from low above the water as steeply as the depth there allows. INF: no water there, or not deep enough.
func _way_in() -> Vector3:
	var p := g.player
	var on := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	for down: float in ([0.36, 0.55, 0.8] if p.position.y > LOW else [0.80, 0.58, 0.40, 0.26]):
		var far := maxf(p.position.y, 0.0) / tan(down)
		if p.position.y <= LOW and World.land(p.position.x + on.x * far, p.position.z + on.z * far) > -(16.0 + 46.0 * (1.0 - cos(down)) / 0.30):      # (room for the bend under water)
			continue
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
	if p.position.y < 0.9 and p.vel.y < 0.5:
		_goes_in()
		return true
	return p.position.y < 3.0


func _goes_in() -> void:
	var p := g.player
	under = true
	levels = by_itself == -1
	by_itself = 0
	returns = false
	bends = false
	since = 0.0
	turn_v = 0.0
	pressed = g.pad.fire                              # (the gun was talking: that is no order for a torpedo)
	var way := p.vel.normalized() if p.vel.length() > 5.0 else p.ahead()
	yaw = atan2(-way.x, -way.z)
	pitch = clampf(asin(clampf(way.y, -1.0, 1.0)), -steep, 0.0)
	fast = p.speed
	if lever_was >= 0.0 and p.lever > 0.95 and p.lever <= 1.0:      # as quiet as it was before the leap
		p.lever = lever_was
	lever_was = -1.0
	if g.view == "top":                               # (from high above down to him: a flight, not a cut)
		g.view_was = "top"
		g.view_t = 0.0
	var at := Vector3(p.position.x, 0.8, p.position.z)
	_crown(at, way, 1.0)
	Snd.play("splash", 1.0, 0.8)
	Snd.rumble(0.9, 0.7, 0.3)
	g.shake = maxf(g.shake, 0.7)
	g.used["kit_%s_in" % name_is] = true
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
	var asked := by_itself == 1
	by_itself = 0
	since = 0.0
	scope_is.drop(false)
	var way := _way()
	var lean := atan2(p.att.x.y, p.att.y.y)
	p.speed = maxf(fast, 100.0)
	p.vel = way * p.speed
	p.face(way)
	p.att = (p.frame * Basis(Vector3.BACK, lean)).orthonormalized()      # (it comes out leaning the way it did below)
	p.rates = Vector3.ZERO
	lever_was = p.lever if p.lever < 0.95 else -1.0
	p.lever = maxf(p.lever, 1.0)
	p.rpm = 1.0                                       # (the push builds up from there by itself: the camera's distance hangs on it)
	p.hop = 0
	p.hop_in = false
	p.notch = 0
	for f in p.flames:
		f.visible = true
	if asked or not g.aim.on():                       # (his own circle stays where he has put it)
		g.aim.look_at_dir(way)
	if g.view == "top":
		g.view_was = "chase"
		g.view_t = 0.0
	var at := Vector3(p.position.x, 0.8, p.position.z)
	g.fx.puff(at, Vector3.ZERO, 20.0, 62.0, 0.7, Color(0.9, 0.97, 1.0), 2)
	_crown(at, way, 0.8)
	for i in 12:                                      # it takes a piece of the sea along
		g.fx.puff(at + way * i * 1.6, way * randf_range(40, 95) + Fx.anywhere() * 6.0, 1.2, randf_range(2.0, 4.0), randf_range(0.4, 0.9), SEA, 4, -14.0, 1.1)
	Snd.play("splash", 2.0, 1.1)
	Snd.play("light", -4.0)
	Snd.rumble(1.0, 0.6, 0.35)
	g.shake = maxf(g.shake, 0.6)
	g.used["kit_%s_up" % name_is] = true


## The water it throws up, to both sides and ahead: never back, where the eye comes through a moment later.
func _crown(at: Vector3, way: Vector3, hard: float) -> void:
	var on := Vector3(way.x, 0, way.z).normalized()
	var side := on.cross(Vector3.UP)
	for i in 34:
		var s := -1.0 if i % 2 == 0 else 1.0
		var out := side * s * randf_range(9, 34) + on * randf_range(-4, 26)
		g.fx.puff(at + side * s * randf_range(1.0, 5.0) + on * randf_range(-5, 14), (out + Vector3.UP * randf_range(8, 34)) * hard, 1.6, randf_range(2.6, 6.0), randf_range(0.5, 1.3), SEA, 4, -18.0, 1.3)
	for i in 14:                                      # and what stays on the water, white
		g.fx.puff(Vector3(at.x, 0.4, at.z) + side * randf_range(-9, 9) + on * randf_range(-12, 16), Fx.anywhere() * 1.5, 2.0, randf_range(4.0, 7.0), randf_range(2.0, 4.5), SEA, 4, 0.0, 0.5)


func _way() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func flies(dt: float) -> bool:
	since += dt
	if under:
		_swim(dt)
		return true
	if returns and since > STAYS and by_itself == 0:
		by_itself = -1
	if by_itself == -1:
		return _dives(dt)
	return false


## It flies itself down to the water. Whoever takes the stick has it back (on the bend from a leap only by pulling up: he may still be aiming).
func _dives(dt: float) -> bool:
	var p := g.player
	var to := _way_in()
	var s: Vector2 = g.pad.steer
	var his := s.length() > 0.45 if not bends else s.y > 0.75
	if to == Vector3.INF or his:
		by_itself = 0
		returns = false
		bends = false
		g.hands.say("NO DEEP WATER AHEAD" if to == Vector3.INF else "YOU HAVE IT", Pix.GOLD if to == Vector3.INF else Pix.DIM)
		return false
	if bends or p.position.y < LOW:
		_bend(to, s, dt)
		return true
	p.auto = true
	p.guided = false
	p.gear_out = false
	p.push = 0.0
	p.brake = p.speed > 150.0
	var off := to - p.position
	p.aim_at(off.normalized(), 2.2)
	p.fly(dt)
	return true


## Over the top and down: one bend in the air, the same in every way of steering, and the stick still turns it to the side.
func _bend(to: Vector3, s: Vector2, dt: float) -> void:
	var p := g.player
	if not bends:
		bends = true
		var v := p.vel.normalized()
		yaw = atan2(-v.x, -v.z)
		pitch = clampf(asin(clampf(v.y, -1.0, 1.0)), -1.4, 1.4)
		fast = p.speed
		bend_v = 0.0
	var off := to - p.position
	var down := -atan2(maxf(p.position.y, 0.0), maxf(Vector2(off.x, off.z).length(), 1.0))
	var secs := p.position.y / maxf(fast * sin(-down), 1.0)
	if fast - 34.0 * secs > TOO_FAST - 20.0:          # low and very fast: it brakes first, or the water would be a wall
		down = clampf((maxf(p.position.y, 25.0) - p.position.y) * 0.02, 0.0, 0.2)
	bend_v = move_toward(bend_v, clampf((down - pitch) * 3.0, -BENDS, BENDS), 4.5 * dt)
	turn_v = lerpf(turn_v, s.x * 0.7 + p.rudder * 0.5, 1.0 - exp(-8.0 * dt))
	pitch = clampf(pitch + bend_v * dt, -1.4, 1.4)
	yaw = wrapf(yaw - turn_v * dt, -PI, PI)
	_circle_along(pitch, dt)
	fast = move_toward(fast, clampf(fast, 118.0, 150.0), (34.0 if fast > 150.0 else 14.0) * dt) - 9.81 * sin(pitch) * dt
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	p.auto = true
	p.guided = false
	p.gear_out = false
	p.brake = false
	p.frame = b
	p.att = p.att.slerp(b * Basis(Vector3.BACK, -turn_v * 0.9), 1.0 - exp(-10.0 * dt)).orthonormalized()
	p.vel = _way() * fast
	p.speed = fast
	p.position += p.vel * dt
	p.rates = Vector3.ZERO
	p.aoa = 0.0
	p.slip = 0.0
	p.stalled = false
	p.gee = clampf(1.0 + bend_v * fast / 9.81, -2.5, 5.0)
	p.mach = fast / Craft.sound(p.position.y)
	p.ias = fast * sqrt(Craft.air(p.position.y))
	p.air_t += dt
	p.low = p.position.y - World.floor_y(p.position.x, p.position.z)
	p.steer = p.steer.lerp(Vector2(turn_v, 0.0), 1.0 - exp(-8.0 * dt))


## A moment under water: no wing carries it and no air holds it, it goes where its nose points. All ways of steering are the same here but one: in AIM the nose comes after the circle.
## The stick turns it as a plane turns, the rudder swings its tail round: both together it turns nearly on the spot, and the rudder also works when it creeps.
func _swim(dt: float) -> void:
	var p := g.player
	var s: Vector2 = g.pad.steer
	var turn := s.x
	var rise := s.y
	var foot := p.rudder
	if absf(foot) > 0.4:
		g.used["kit_%s_tail" % name_is] = true
	if g.aim.on():
		foot = clampf(foot + s.x, -1.0, 1.0)
		g.aim.yaw = wrapf(g.aim.yaw - foot * tail * dt, -PI, PI)      # (the circle goes along, or it would pull the nose back)
		var to := g.aim.dir()
		var off := -wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
		turn = clampf(off * 2.4, -1.0, 1.0)
		foot = clampf(foot + off * 1.3, -1.0, 1.0)
		rise = clampf((asin(clampf(to.y, -1.0, 1.0)) - pitch) * 2.6, -1.0, 1.0)
		if by_itself == 1 and not returns and (g.pad.aim as Vector2).length() + (g.pad.aim_mouse as Vector2).length() * 40.0 > 0.6:
			by_itself = 0
	elif by_itself == 1 and absf(s.y) > 0.5 and not (returns and s.y > 0.0):
		by_itself = 0
		returns = false
	if by_itself == 1:
		_circle_along(pitch, dt)
	if levels:                                        # sent down: it finds its depth
		if absf(s.y) > 0.3 or since > 6.0 or (g.pad.aim as Vector2).length() + (g.pad.aim_mouse as Vector2).length() * 40.0 > 0.3 or absf(pitch) < 0.03 and since > 1.0:
			levels = false
		else:
			_circle_along(pitch, dt)
			rise = clampf((clampf((ROLLS_IN - p.position.y) * 0.05, -0.5, 0.5) - pitch) * 3.0, -1.0, 1.0)
	if scope_is.goes:
		_circle_along(0.0, dt)
		rise = scope_is.rise(s.y if not g.aim.on() else 0.0, dt)
	# ---- how fast
	var share: float = clampf(p.push, 0.0, 1.0) * 0.65 + 0.35 if Snd.easy() else clampf(p.lever, 0.0, 1.0)
	var to_go := lerpf(pace.x, pace.y, share)
	if g.pad.brake:
		to_go = pace.x
	var floor_here := World.land(p.position.x, p.position.z)
	in_trench = Trench.over(p.position)
	var no_room := floor_here > SHALLOW + 1.0
	to_go = _rush(to_go) if not scope_is.goes else scope_is.pace(to_go)
	sinks_k = move_toward(sinks_k, smoothstep(STEEPLY, steep, -pitch) if p.position.y < -60.0 else 0.0, dt * 0.6)      # (nothing to feel over a floor at 70 m)
	to_go += weight * sinks_k
	if by_itself == 1 or no_room:
		rise = clampf((0.72 - pitch) * 3.0, -1.0, 1.0)
		to_go = maxf(pace.y, to_go)
	var firm := smoothstep(3.0, 26.0, fast)
	var quick := 1.0 + smoothstep(pace.y * 1.1, 130.0, fast)      # (fresh from the air it is twice as fast, and has to bend as tightly)
	turn_v = lerpf(turn_v, (turn * turns * lerpf(0.30, 1.0, firm) + foot * tail * lerpf(0.75, 1.0, firm)) * lerpf(1.0, quick, 0.5), 1.0 - exp(-14.0 * dt))
	yaw -= turn_v * dt
	if since < 0.8 and pitch > -0.20 and p.position.y > -5.0 and by_itself == 0:      # flat on to the water: it slips in, it doesn't skip
		rise = minf(rise, -0.5)
	pitch = clampf(pitch + rise * rises * lerpf(0.45, 1.0, firm) * quick * dt, -steep, steep)
	if absf(rise) < 0.05 and not g.aim.on():          # hands off: level. Fresh from the air it first goes as deep as nobody sees it
		var to_level := clampf((-14.0 - p.position.y) * 0.05, -0.34, 0.0) if since < 3.5 and floor_here < -26.0 else 0.0
		pitch = move_toward(pitch, to_level, dt * lerpf(0.9, 0.22, smoothstep(1.5, 3.5, since)))
	# ---- the ground: it lifts its nose by itself, as late as it can
	var way := _way()
	var need := 0.0
	if in_trench:
		_off_the_walls(way, dt)
	for i in range(0, 8 if not in_trench else 0):
		var secs := 0.35 * i
		var q := p.position + way * fast * secs
		need = maxf(need, (World.land(q.x, q.z) + FLOOR - q.y) / maxf(fast * maxf(secs, 0.3), 4.0))
	if need > 0.0:
		pitch = move_toward(pitch, minf(maxf(pitch, 0.0) + need, steep), dt * (1.2 + need * 2.0))
		if p.position.y < floor_here + 3.0:
			p.position.y = floor_here + 3.0
	if -p.position.y > crush * 0.985 and not Snd.full():      # as deep as it gets: its computer holds it there
		pitch = maxf(pitch, clampf((-p.position.y - crush * 0.985) / (crush * 0.010), 0.0, 0.3) - 0.02)
	# ---- the surface
	var leaves := pitch > 0.24 and p.position.y > LEAPS_FROM and not scope_is.goes and since > 0.4
	if leaves:
		fast = move_toward(fast, maxf(fast, LEAPS), 105.0 * dt)
	elif fast < to_go:
		fast = move_toward(fast, to_go, 24.0 * dt)
	else:                                             # what it has brought with it from the air carries it on for a while
		var holds := (12.0 + minf(fast, pace.y) * 0.35 + maxf(fast - pace.y, 0.0) * 0.5) * (2.2 if g.pad.brake else 1.0)
		fast = move_toward(fast, to_go, holds * lerpf(0.3, 1.0, smoothstep(0.0, 0.5, since)) * dt)
	way = _way()
	var was := p.vel
	var v := way * fast
	p.position += v * dt
	if in_trench:
		_out_of_the_rock(dt)
	if p.position.y > -0.6 and since > 0.6:
		_comes_out()
		return
	if p.position.y > PEEPS and since > 0.9:
		if (pitch <= 0.24 or scope_is.goes) and need <= 0.0 and not no_room and by_itself != 1:
			p.position.y = move_toward(p.position.y, PEEPS, dt * 6.0)
			pitch = minf(pitch, 0.0) if not g.aim.on() else minf(pitch, 0.10)
	_like_a_plane(v, (v - was) / maxf(dt, 0.001), turn, foot, 26.0 if leaves else 7.0, dt)
	told_t -= dt
	gripped -= dt
	if no_room and told_t <= 0.0:
		told_t = 4.0
		g.hands.say("TOO SHALLOW: UP AND OUT", Pix.GOLD)


## How fast it goes with everything it has (EMPEROR).
func _rush(v: float) -> float:
	return v


## In the trench: its nose turns away from the rock by itself, as late as it can, and whoever pushes it on scrapes along.
func _off_the_walls(way: Vector3, dt: float) -> void:
	var p := g.player
	var to := way
	for i in range(1, 6):
		var q := p.position + way * (fast * 0.32 * i + 5.0)
		var r := Trench.room(q)
		if r < KEEPS:
			to = (way + Trench.away(q) * clampf((KEEPS - r) / KEEPS, 0.0, 1.7) * (1.35 - 0.17 * i)).normalized()
			break
	if to != way:
		var hard := dt * (1.1 + 2.6 * turns)
		yaw += clampf(wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI), -hard, hard) if Vector2(to.x, to.z).length() > 0.05 else 0.0
		pitch = clampf(move_toward(pitch, asin(clampf(to.y, -1.0, 1.0)), hard), -steep, steep)
	scrape_t -= dt


## Never into the rock, however hard he pushes: it slides along, and that takes its speed.
func _out_of_the_rock(dt: float) -> void:
	var p := g.player
	for i in 4:
		var here := Trench.room(p.position)
		if here >= FLOOR * 0.7:
			return
		p.position += Trench.away(p.position) * (FLOOR * 0.7 - here + 0.3) * 0.8
		if i == 0 and here < 3.5 and fast > 25.0:
			fast = maxf(fast - 70.0 * dt, 20.0)
			if scrape_t <= 0.0:
				scrape_t = 0.5
				Snd.play("clank", -6.0, 0.7)
				Snd.rumble(0.6, 0.4, 0.2)
				g.shake = maxf(g.shake, 0.35)


## Everything the rest of the game asks of a plane, for one that swims.
func _like_a_plane(v: Vector3, _pull: Vector3, turn: float, foot: float, close: float, dt: float) -> void:
	var p := g.player
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	p.frame = b
	p.att = p.att.slerp(b * Basis(Vector3.UP, -foot * 0.10) * Basis(Vector3.BACK, -turn * 0.62 - foot * 0.10), 1.0 - exp(-close * dt)).orthonormalized()      # (the stick leans it, the rudder swings its nose out)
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
	p.spread = move_toward(p.spread, 1.0, dt * 1.1)
	p.rpm = clampf(fast / pace.y, 0.1, 1.0) * 0.35
	p.thrust = move_toward(p.thrust, 0.0, dt * 2.0)
	p.steer = p.steer.lerp(Vector2(turn, 0.0), 1.0 - exp(-8.0 * dt))
	p.air_t += dt
	p.low = Trench.room(p.position)
	p.auto = Snd.easy()
	for f in p.flames:                                # (nothing burns down here)
		f.visible = false


# ---------------------------------------------------------------- every moment

func tick(dt: float) -> void:
	if not g.pad.fire:
		pressed = false
	scope_is.tick(dt)
	lock_round = not under and since < KNOWS_S and is_instance_valid(g.choice.who)
	if not under:
		g.player.spread = move_toward(g.player.spread, 0.0, dt * 1.1)
		if since < 1.3:
			_streams_off()
	if tubes < tubes_n:
		tubes = minf(tubes + dt / loads_s, float(tubes_n))
	_look_for()
	if under:
		_bubbles(dt)
		_listen(dt)
		_how_deep(dt)
	elif not heard.is_empty() and since > 4.0:
		heard.clear()
		hears = null


## What the water is called down here, and what its hull says to it.
func _how_deep(dt: float) -> void:
	var d := -g.player.position.y
	deepest = maxf(deepest, d)
	creak_t -= dt
	if not in_trench or d < 90.0:
		if d < 60.0:
			zone = -1
		return
	var now := Trench.zone(d)
	if now > zone:
		zone = now
		if now > 0:
			g.beasts.toast = [str(Trench.ZONES[now][1]), "%d M" % int(Trench.ZONES[now][0]), 0.0]
			Snd.play("creak", -5.0, 1.0)
	if d > crush * 0.95:
		if creak_t <= 0.0:
			creak_t = 7.0
			Snd.play("creak", -2.0, 0.8)
			if crush < Trench.FLOOR:
				g.hands.say("%d M: ITS HULL CAN'T GO DEEPER" % int(crush), Pix.GOLD)
	elif creak_t <= 0.0:
		creak_t = randf_range(9.0, 22.0)
		Snd.play("creak", -13.0 + 7.0 * clampf(d / crush, 0.0, 1.0), randf_range(0.8, 1.2))
	if d > crush + 15.0:                              # (full real: nobody holds it)
		g.hit_me((3.0 + (d - crush) * 0.05) * dt * 2.0, g.player.position + Vector3.UP * 9.0, true, "the depth")


func always(dt: float) -> void:
	g.world.ready_to_dive()
	g.beasts.warm()
	g.beasts.tick(dt)
	for q: Dictionary in eels.duplicate():
		if _runs(q, dt):
			eels.erase(q)
			(q.n as Node3D).queue_free()
	for q: Dictionary in charges.duplicate():
		if _sinks(q, dt):
			charges.erase(q)
			(q.n as Node3D).queue_free()
	crossed += dt
	if g.world.deep != eye_was:
		eye_was = g.world.deep
		crossed = 0.0
		_wets()
	_show_keels()
	_show_motes()
	if deep():
		g.world.lamps(g.player.position + g.player.att * Vector3(0, 0, -11.0), -g.player.att.z, lamp_k, lamp_weak if in_trench else 0.017)
	Snd.muffle((deep() or since < 1.0) and g.cam.position.y < 0.0)


# ---------------------------------------------------------------- the eye goes through the surface with him

func _tube() -> Periscope:
	return scope_is if deep() else null


## The camera (game.gd). It follows him in or out along his own way, and only what is left of that is pushed: half a second, not one picture.
func eye_at(at: Vector3) -> Vector3:
	if g.spy.on and deep():
		return at
	var to := 0.0                                     # so far it has to be pushed to be on his side of the surface
	if deep():
		at = Trench.clear_of(at, 3.4)
		to = minf(-1.5 - at.y, 0.0)
	else:
		to = maxf(World.floor_y(at.x, at.z) + 4.0 - at.y, 0.0)
	if under != pushed_under:
		pushed_under = under
		push_from = push
	# (in: quickly after him, or for a moment he is nowhere to be seen)
	push = lerpf(push_from, to, smoothstep(0.0, 0.40 if under else 0.55, since)) if g.state == "fly" else to
	at.y += push
	return at


## In AIM the camera looks at the circle: while it flies or swims by itself the circle comes along, at its own pace.
func _circle_along(up: float, dt: float) -> void:
	if g.aim.on():
		g.aim.yaw = lerp_angle(g.aim.yaw, yaw, 1.0 - exp(-5.0 * dt))
		g.aim.pitch = lerpf(g.aim.pitch, up, 1.0 - exp(-5.0 * dt))


## Out of the water: drops on the glass, that run down it.
func _wets() -> void:
	pearls.clear()
	if eye_was or g.state != "fly":
		return
	for i in 34:
		pearls.append([randf(), randf_range(-0.15, 0.95), randf_range(0.05, 0.55), randf_range(0.5, 1.7)])


func on_the_glass(c: Control, w: float, h: float) -> void:
	if g.state != "fly" or crossed > 1.8:
		return
	if crossed < 0.22:                                # white water, for a moment
		var a := 1.0 - crossed / 0.22
		var rng := RandomNumberGenerator.new()
		rng.seed = int(g.clock * 45.0)
		c.draw_rect(Rect2(0, 0, w, h), Color(0.80, 0.93, 1.0, a * a * 0.45))
		for i in 90:                                  # foam: round, in heaps, most of it at the edges
			var out := Vector2.from_angle(rng.randf() * TAU) * (0.35 + 0.75 * sqrt(rng.randf()))
			var q := (Vector2(0.5, 0.5) + out * Vector2(0.62, 0.62)) * Vector2(w, h)
			c.draw_circle(q.round(), rng.randf_range(0.006, 0.045) * h * (0.6 + 0.8 * a), Color(0.93, 0.98, 1.0, a * rng.randf_range(0.25, 0.75)))
	for q: Array in pearls:
		var left := 1.0 - crossed / float(q[3])
		if left > 0.0:
			var y := (float(q[1]) + float(q[2]) * crossed * crossed) * h
			var one := maxf(roundf(h / 270.0), 1.0)
			var at := Vector2(float(q[0]) * w, y).round()
			c.draw_rect(Rect2(at, Vector2(2.0, 3.0) * one), Color(0.86, 0.95, 1.0, 0.55 * left))
			c.draw_rect(Rect2(at - Vector2(0.0, float(q[2]) * 26.0 * one), Vector2(one, float(q[2]) * 26.0 * one)), Color(0.86, 0.95, 1.0, 0.20 * left))


## What it has brought up with it runs off its wings.
func _streams_off() -> void:
	var p := g.player
	if randf() > 0.75:
		return
	var a := 1.0 - since / 1.3
	for i in 2:
		var at := p.position + p.att * Vector3(randf_range(-6.5, 6.5), -0.5, randf_range(-3.0, 8.0)) * float(g.plane.size)
		g.fx.puff(at, p.vel * randf_range(0.70, 0.92) + Fx.anywhere() * 1.5, 0.4, randf_range(0.8, 1.7), randf_range(0.4, 0.9) * a + 0.15, SEA, 4, -16.0, 0.8)


func _bubbles(dt: float) -> void:
	air_t -= dt
	if air_t > 0.0:
		return
	air_t = lerpf(0.16, 0.035, clampf(fast / pace.y, 0.0, 1.0))
	var p := g.player
	var back := p.position + p.att * feet * float(g.plane.size)
	g.fx.puff(back + Fx.anywhere() * 0.9, p.vel * 0.25 + Fx.anywhere() * 2.0, 0.35, randf_range(0.7, 1.5), randf_range(0.8, 1.9), Color(0.80, 0.94, 1.0), 4, 5.0, 1.4)
	if since < 2.4:                                   # what it has torn down with it
		for i in 3:
			g.fx.puff(p.position + p.att * Vector3(randf_range(-6, 6), randf_range(-1, 2), randf_range(-12, 12)), p.vel * 0.15 + Fx.anywhere() * 3.0, 0.4, randf_range(0.8, 1.9), randf_range(0.7, 1.6), Color(0.88, 0.97, 1.0), 4, 9.0, 1.5)


# ---------------------------------------------------------------- the trench's own missions (sorties.gd: "trench", "dive")

var mark_at := Vector3.INF        # where he should go, and what stands there
var mark_says := ""
var deep_to := 0.0                # so deep he should go: a mark on the gauge
var sent := {}                    # who has been sent -> its Beast
var buoy: Node3D
var tender: Node3D
var was_deep := false
var ends_t := 0.0


## The middle of the trench at this place along it, that deep.
func _mid(z: float, d: float) -> Vector3:
	return Trench.here(g.player.position) + Vector3(Trench.mid(z, d), -d, z)


func step(s: Dictionary) -> bool:
	var p := g.player
	var d := -p.position.y
	match String(s.k):
		"scene":
			_scene()
			return true
		"under":
			if under:
				mark_at = Vector3.INF
			return under
		"down":                                       # he has to get that deep
			deep_to = s.m
			if under and d >= float(s.m) - 3.0:
				deep_to = 0.0
				return true
			return false
		"up":
			deep_to = s.m
			if d <= float(s.m):
				deep_to = 0.0
				return true
			return false
		"out":
			deep_to = 0.0
			return not under and p.position.y > 25.0
		"free": return _free_dive()
	return _story(s)


## (EMPEROR's.)
func _story(_s: Dictionary) -> bool:
	return true


## Above: a buoy with a lamp, and the ship that has lowered things into this hole for years.
func _scene() -> void:
	var o := Trench.here(g.player.position)
	buoy = Models.make("buoy", 1.8, 0.0)
	g.beasts.add_child(buoy)
	buoy.position = o + Vector3(Trench.mid(900.0, 0.0), 0.4, 900.0)
	var t := g.spawn("freighter", buoy.position + Vector3(190, 0, 60), Vector3(0.2, 0, -1).normalized())
	t.position.y = 0.0
	t.side = 0
	t.mode = "led"
	t.shut = true                                     # (scenery: no name over it, eleven kilometres up)
	tender = t
	mark_at = buoy.position
	mark_says = "THE TRENCH"


## No orders: until he has been down there and come out again, and wants to go home.
func _free_dive() -> bool:
	if under:
		mark_at = Vector3.INF
		was_deep = was_deep or -g.player.position.y > 120.0
		ends_t = 0.0
		if g.goal_text != "FIND WHAT LIVES DOWN THERE":
			g.goal_text = "FIND WHAT LIVES DOWN THERE"
		return false
	if not was_deep or g.state != "fly" or g.player.position.y < 20.0:
		return false
	g.goal_text = "HOLD %s: HOME.  OR DIVE AGAIN" % Main.key("look")
	ends_t = ends_t + g.step_dt if g.pad.look else 0.0
	return ends_t > 1.1


func tally(out: Dictionary) -> void:
	if deepest > 90.0:
		out["dive"] = [deepest, g.beasts.found_now.size(), Beasts.how_many()]


# ---------------------------------------------------------------- torpedoes

func can_hit(f: Foe) -> bool:
	return is_instance_valid(f) and f.side == 1 and f.kind in ["sea", "beast"] and f.alive() and (not f.shut or f.type == "sub") and not f.fled


## Whom one would go for: the ship he has picked, or the one nearest to where the nose points.
func _look_for() -> void:
	prey = null
	if not under:
		return
	var p := g.player
	if g.spy.on:                                      # through the periscope: whoever lies under the cross
		var f := scope_is.under_cross(0.05)
		prey = f if f != null and can_hit(f) and f.position.distance_to(p.position) < EEL_FAR else null
		return
	if is_instance_valid(g.choice.who) and can_hit(g.choice.who) and g.choice.who.position.distance_to(p.position) < EEL_FAR * 1.3:
		prey = g.choice.who
		return
	var least := 0.62
	for f in g.foes:
		if can_hit(f):
			var to := f.position - p.position
			if to.length() < EEL_FAR:
				var a := Vector2(_way().x, _way().z).angle_to(Vector2(to.x, to.z)) if f.kind == "sea" else _way().angle_to(to)
				a = absf(a) + to.length() * 0.00006
				if a < least:
					least = a
					prey = f


func _torpedo() -> void:
	if tubes < 1.0:
		Snd.play("empty", -7.0)
		g.hands.say("TUBES EMPTY: ONE MORE IN %d S" % ceili((1.0 - tubes) * loads_s), Pix.RED)
		return
	tubes -= 1.0
	var p := g.player
	var n := Models.make("tin_fish", 1.35, 0.0)
	add_child(n)
	var side := 1.0 if int(tubes) % 2 == 0 else -1.0
	n.position = p.position + p.att * Vector3(side * 0.6, -1.2, -5.4) * float(g.plane.size)
	n.basis = p.att
	eels.append({"n": n, "v": -p.att.z * maxf(fast + 14.0, 34.0), "t": 0.0, "f": prey})
	g.used["kit_%s_eel" % name_is] = true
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
	var f: Foe = q.f if is_instance_valid(q.f) and can_hit(q.f) else null
	if f == null and q.t > 0.5:                       # sent off after nobody, or that one is gone: it looks for somebody itself
		f = _somebody(n.position, now)
		q.f = f
	var lives := f is Beast                           # (what swims round him needs a quicker one)
	var speed := move_toward(v.length(), EEL if not lives else EEL * 1.5, 30.0 * dt if not lives else 60.0 * dt)
	if lives and q.t > 0.4 and (f as Beast).reach_to(n.position) < 5.0:
		_into_it(f, n.position)
		return true
	if f and q.t > 0.35:
		var goal := f.position
		goal.y = -draught(f) * 0.75 if f.kind == "sea" and (f.type != "sub" or f.position.y > -4.0) else f.position.y
		goal += f.vel * minf(n.position.distance_to(goal) / speed, 12.0 if not lives else 1.0)
		var to := (goal - n.position).normalized()
		var a := now.angle_to(to)
		if a > 0.001:
			now = now.slerp(to, minf(1.0, EEL_TURNS * (1.0 if not lives else 2.6) * dt / a)).normalized()
	v = now * speed
	var before := n.position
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
		if not can_hit(s):
			continue
		if s.kind == "beast":
			var hit: Variant = s.struck(before, n.position)
			if hit != null:
				_into_it(s, hit)
				return true
			continue
		if s.type == "sub" and s.shut:
			if s.position.distance_to(n.position) < 17.0:
				g.convoy.subs.shaken(s.position, 60.0, true)
				_bursts(n.position, s)
				return true
		elif n.position.y > -draught(s) - 3.0 and TinFish.under(s, n.position - s.position):
			_strikes(s, n.position)
			return true
	if Trench.room(n.position) < 0.5:
		_bursts(n.position, null)
		return true
	return q.t > EEL_S


## Whom a torpedo without a target sees before it.
func _somebody(at: Vector3, way: Vector3) -> Foe:
	var best: Foe = null
	var least := 260.0
	for s in g.foes:
		if can_hit(s):
			var to := s.position - at
			var d := to.length()
			if d < least and way.angle_to(to) < 0.9:
				least = d
				best = s
	return best


## Into something that lives.
func _into_it(f: Foe, at: Vector3) -> void:
	_bursts(at, f)
	g.landed += 1
	g.bombs_in += 1
	g.harm(f, HURTS, at)
	if is_instance_valid(f) and f.alive():
		g.say_feed("%s HIT: %d%% LEFT" % [f.t.title, maxi(int(f.hp / f.full * 100.0), 1)], Pix.GOLD)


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
	if p.position.y < -260.0:                         # (nobody listens as far down as that)
		heard.clear()
		return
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
				g.used["kit_%s_ears" % name_is] = true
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
	Snd.loop("deep", -15.0 if on else -60.0, 0.9 + 0.25 * clampf(fast / pace.y, 0.0, 1.0))
	Snd.loop("screw", -26.0 + 13.0 * clampf(fast / pace.y, 0.0, 1.0) if on else -60.0, 0.6 + 0.6 * clampf(fast / pace.y, 0.0, 1.2))


## The small map: in the trench nothing is far away.
func reach() -> float:
	return 520.0 if in_trench and under and g.player.position.y < -90.0 else super()


func tips() -> Array:
	return [["kit_%s_in" % name_is, 4.0, "OVER THE SEA, %s: IT DIVES IN.  OR JUST FLY INTO IT" % Main.key("seat")]] if not under else [
		["kit_%s_eel" % name_is, 0.0, "%s: TORPEDO.  IT FINDS THE SHIP AHEAD" % Main.key("rocket")], ["kit_%s_up" % name_is, 14.0, "%s: UP, AND OUT WITH A LEAP" % Main.key("seat")],
		["kit_%s_tail" % name_is, 8.0, "%s: RUDDER.  ALSO WHEN YOU CREEP" % Main.key("tail")], ["kit_%s_scope" % name_is, 20.0, "HOLD %s: THE PERISCOPE" % Main.key("view")],
		["kit_%s_leap" % name_is, 26.0, "HOLD %s: A LEAP, AND BACK IN" % Main.key("seat")]]


# ---------------------------------------------------------------- what he reads

## Somebody is talking up there: the panels make room for it.
func _below_the_radio() -> float:
	var to := 0.0
	if not g.saying.is_empty():
		to = maxf(17.0 + Pix.wrap(g.saying.text, 36).size() * 9.0, 34.0) + 6.0
	makes_room = lerpf(makes_room, to, 0.25)
	return roundf(makes_room)


## On his way into the sea by hand, and too fast for it: said while there is still time.
func _too_hard(c: Control, w: float, h: float) -> void:
	var p := g.player
	if g.state != "fly" or p.wheels or p.vel.y > -8.0 or p.speed < TOO_FAST or p.position.y / -p.vel.y > 3.0 or not swims(p.position + p.vel * (p.position.y / -p.vel.y)):
		return
	if fmod(g.clock, 0.3) < 0.2:
		Pix.text(c, Vector2(roundf(w * 0.5), roundf(h * 0.30)), "TOO FAST FOR THE WATER", Pix.RED, 1, 1)


## A name, small and high up: what it belongs to stays in the picture.
func _announce(c: Control, w: float) -> void:
	var q := g.beasts.toast
	if q.is_empty() or not g.saying.is_empty() or makes_room > 3.0:
		return
	var k := clampf(float(q[2]) * 5.0, 0.0, 1.0) * clampf((3.4 - float(q[2])) * 2.5, 0.0, 1.0)
	Pix.text(c, Vector2(roundf(w * 0.5), 99.0 - 4.0 * (1.0 - k)), q[0], Color(Pix.GOLD, k), 2, 1)
	Pix.text(c, Vector2(roundf(w * 0.5), 116.0), q[1], Color(Pix.PAPER, k), 1, 1)


## Where he should go: a name and how far, or an arrow at the edge.
func _way_there(c: Control, w: float, h: float) -> void:
	if not mark_at.is_finite() or g.state != "fly":
		return
	var hud := c.get_parent() as Hud
	var q := hud._see(mark_at)
	var d := mark_at.distance_to(g.player.position)
	if q.z > 0.0 and q.x > 12.0 and q.x < w - 12.0 and q.y > 12.0 and q.y < h - 40.0:
		hud._bracket(c, Vector2(q.x, q.y).round(), 8.0, Pix.GOLD, 3.0)
		Pix.text(c, Vector2(q.x, q.y + 12.0).round(), "%s  %d M" % [mark_says, int(d)], Pix.GOLD, 1, 1)
	else:
		hud._edge(c, q, Pix.GOLD, w, h, 6.0)


func draw(c: Control, w: float, h: float) -> void:
	_way_there(c, w, h)
	if not deep():
		_too_hard(c, w, h)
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
	var under_talk := _below_the_radio()
	var y0 := gauge_top + under_talk
	var y1 := h - 92.0
	var most := maxf(-World.land(p.position.x, p.position.z), 12.0) if not in_trench or p.position.y > -66.0 else Trench.FLOOR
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
	if most > 1000.0:                                 # the trench: its zones, how far this one can go, and what the water weighs
		for i in range(1, Trench.ZONES.size() - 1):
			c.draw_rect(Rect2(x - 1.0, lerpf(y0, y1, float(Trench.ZONES[i][0]) / most), 5, 1), Pix.BLUE)
		if crush < most:
			c.draw_rect(Rect2(x - 3.0, lerpf(y0, y1, crush / most), 9, 1), Pix.RED)
		Pix.text(c, Vector2(x - 12.0, me + 7.0), "%d BAR" % Trench.bar(-p.position.y), Pix.DIM, 1, 2)
		if deep_to > 0.0:                             # where he should be
			var to := roundf(lerpf(y0, y1, clampf(deep_to / most, 0.0, 1.0)))
			for i in 4:
				c.draw_rect(Rect2(x + 9.0 - i, to - 3.0 + i, 1, 7 - i * 2), Pix.GOLD if fmod(g.clock, 0.8) < 0.55 else Pix.PAPER)
	# ---- tubes, and who hears him
	var o := Vector2(w - 168.0, 34.0 + under_talk)
	Pix.panel(c, Rect2(o, Vector2(164, 35)), Color(0.03, 0.09, 0.13, 0.62), Color(0.3, 0.45, 0.55, 0.7))
	Pix.text(c, o + Vector2(5, 5), "TORPEDOES", Pix.DIM)
	for i in tubes_n:
		var full := clampf(tubes - i, 0.0, 1.0)
		var each := floorf(60.0 / tubes_n)
		c.draw_rect(Rect2(o.x + 72.0 + i * each, o.y + 6.0, each - 3.0, 4), Color(0.25, 0.29, 0.34))
		c.draw_rect(Rect2(o.x + 72.0 + i * each, o.y + 6.0, roundf((each - 3.0) * full), 4), Pix.PAPER if full >= 1.0 else Pix.DIM)
	var word := "NOBODY HEARS YOU"
	var col := Pix.GREEN
	if hears != null and is_instance_valid(hears):
		word = "%s HEARS YOU" % str(hears.t.title).left(14)
		col = Pix.RED if fmod(g.clock, 0.5) < 0.35 else Pix.FIRE
	elif p.position.y > HIDDEN:
		word = "THEY CAN SEE YOU: DEEPER"
		col = Pix.GOLD
	Pix.text(c, o + Vector2(5, 15), word, col)
	var how := "%s: UP AND OUT" % Main.key("seat") if out_says == "" else out_says
	if in_trench and -p.position.y > 90.0:            # (far down the way out is no news: where he is, is)
		how = Trench.ZONES[Trench.zone(-p.position.y)][1]
	Pix.text(c, o + Vector2(5, 25), how if by_itself != 1 else "GOING UP", Pix.PAPER if by_itself != 1 else Pix.BLUE)
	_announce(c, w)
	# ---- whom the next one goes for
	if prey != null and is_instance_valid(prey):
		var at := prey.position
		at.y = -draught(prey) * 0.6 if prey.kind == "sea" and prey.type != "sub" else prey.position.y
		var q := hud._see(at)
		if q.z > 0.0 and q.x > 8.0 and q.x < w - 8.0 and q.y > 8.0 and q.y < h - 8.0:
			var r := clampf(prey.foot.size.z * 0.5 / maxf(g.cam.position.distance_to(at) * tan(deg_to_rad(g.cam.fov * 0.5)), 1.0) * h * 0.5, 9.0, 60.0)      # (the usual frame is there already)
			var says := "%s: TORPEDO" % Main.key("rocket") if tubes >= 1.0 else "LOADING: %d S" % ceili((1.0 - tubes) * loads_s)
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
