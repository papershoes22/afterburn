class_name Hull
extends RefCounted
## A flying boat on the water: how it comes down, floats, taxies, rides up on its step and gets off again. (kit_puffin.gd asks; on a runway it is a plane like the others.)
## Afloat it counts as standing on its wheels (Craft.wheels), so that the rest of the game treats it like a plane on the ground, but it is moved from here.

const KEEL := 2.05                # its keel lies so far under its middle,
const FEET := 3.7                 # ... and its wheels, if they are out
const SITS := 0.55                # floating, its middle is so high above the water,
const RIDES := 1.60               # ... and when it is fast enough to skim over it on the step of its hull
const HARD := 5.5                 # sinking so fast (m/s) it slams, ...
const BREAKS := 9.0               # ... and so fast it breaks
const FAST := 72.0                # the same over the water (260 km/h)
const TOO_FAST := 92.0
const NOSE_IN := -0.16            # the nose so far down, and it digs in
const TILT := Vector2(0.34, 0.62) # one wing so low: the float strikes, and it goes over
const ROUGH := 1.7                # a sea like this (World.DAYS: swell) is too much for it
const CUSHION := 11.0             # so near the water its long wing presses the air together under it, and that lets it down gently ...
const LETS_DOWN := 2.4            # ... to about so many m/s
const SHORE := 15.0               # its bow is so far ahead of its middle

var g: Game
var on := false                   # it floats
var since := 0.0
var nose := 0.0
var slam_t := 0.0
var foam_t := 0.0
var wake_t := 0.0
var aground := 0.0


func _init(game: Game) -> void:
	g = game


## A storm, or a sea that looks like one.
func rough() -> bool:
	return g.data.has("gusts") or float(World.DAYS[g.world.day].swell) > ROUGH


func height() -> float:
	return g.player.position.y - World.floor_y(g.player.position.x, g.player.position.z)


# ---------------------------------------------------------------- coming down

## Slow and close above the water: the air under its wing.
func cushion(dt: float) -> void:
	var p := g.player
	var k := (1.0 - clampf((height() - KEEL) / CUSHION, 0.0, 1.0)) * (1.0 - smoothstep(60.0, 80.0, p.speed)) * clampf(p.att.y.y, 0.0, 1.0)
	if k > 0.0 and p.vel.y < -LETS_DOWN and World.wet(p.position.x, p.position.z):
		p.vel.y += (-LETS_DOWN - p.vel.y) * (1.0 - exp(-1.5 * k * dt))


## Every moment in the air. True = its hull, its nose or its wheels are in the water, and that has been seen to.
func comes_down(dt: float) -> bool:
	slam_t = maxf(slam_t - dt, 0.0)
	var p := g.player
	if slam_t > 0.0 or not World.wet(p.position.x, p.position.z):
		return false
	var bow: float = (p.att * Vector3(0, -0.2, -float(g.plane.nose)) * float(g.plane.size)).y
	if height() - maxf(maxf(KEEL, FEET if p.gear > 0.6 else 0.0), -bow) > 0.0 or p.vel.y > 1.0:
		return false
	var into := maxf(-p.vel.y, 0.0)
	var flat := Vector3(p.vel.x, 0, p.vel.z).length()
	var tilt := absf(atan2(p.att.x.y, p.att.y.y))
	var up := asin(clampf(-p.att.z.y, -1.0, 1.0))
	var why := ""
	if rough():
		why = "THE SEA IS TOO ROUGH"
	elif into > BREAKS:
		why = "DOWN TOO HARD: %d M/S" % int(into)
	elif up < NOSE_IN:
		why = "NOSE FIRST INTO THE WATER"
	elif flat > TOO_FAST:
		why = "TOO FAST FOR THE WATER"
	elif tilt > TILT.y:
		why = "A WING IN THE WATER"
	var at := Vector3(p.position.x, World.floor_y(p.position.x, p.position.z), p.position.z)
	if why != "":
		g.say_feed(why, Pix.RED)
		g._smash(at, true, "the water")
		return true
	var slam := maxf(maxf((into - HARD) / (BREAKS - HARD), (flat - FAST) / (TOO_FAST - FAST)), maxf((tilt - TILT.x) / (TILT.y - TILT.x), 0.5 if p.gear > 0.6 else 0.0))
	if slam <= 0.0:
		_settles(into, flat, up)
		return true
	slam_t = 0.35                                     # it slams, and is thrown up again
	g.fx.splash(at + Vector3.UP, 7.0 + 9.0 * slam)
	Snd.play("crash", -6.0, 0.75)
	Snd.play("splash", 0.0, 0.8)
	g.hit_me(float(g.plane.hull) * (0.06 + 0.26 * slam), at, true, "hard on the water")
	if g.state != "fly":
		return true
	g.say_feed("WHEELS IN THE WATER" if p.gear > 0.6 and slam <= 0.5 else "HARD ON THE WATER", Pix.RED)
	if p.gear_out:
		g._gear(false)
	p.gear = minf(p.gear, 0.5)
	p.position.y = at.y + KEEL + 0.5
	p.vel = Vector3(p.vel.x * 0.90, 1.2 + into * 0.35, p.vel.z * 0.90)
	if flat < p.stall_speed() * 1.1:                  # too slow to be thrown up: that was the landing
		_settles(into, flat * 0.90, up)
	return true


func _settles(into: float, flat: float, up: float) -> void:
	var p := g.player
	on = true
	since = 0.0
	nose = up
	p.wheels = true
	p.gear_out = false
	p.gear = 0.0
	p.speed = flat
	g.touch_v = into
	var at := Vector3(p.position.x, World.floor_y(p.position.x, p.position.z) + 1.0, p.position.z)
	for side: float in [-1.0, 1.0]:
		g.fx.splash(at + p.frame.x * side * 5.0 - p.frame.z * 4.0, 3.2 + into * 0.3)      # (small ones: he has to see where he is going)
	Snd.play("splash", 1.0, 0.85)
	Snd.play("touch", -6.0, 0.7)
	Snd.rumble(0.5, 0.8, 0.3)
	g.shake = maxf(g.shake, 0.22 + into * 0.05)
	g.say_feed("LIKE A FEATHER" if into < 2.4 else "DOWN ON THE WATER", Pix.GREEN)


## What is wrong with the way he is coming down now: "" = nothing.
func words() -> String:
	var p := g.player
	if rough():
		return "TOO ROUGH TO LAND ON THE WATER"
	if p.gear_out:
		return "WHEELS UP FOR THE WATER.  %s" % Main.key("gear")
	if absf(atan2(p.att.x.y, p.att.y.y)) > TILT.x * 0.8:
		return "WINGS LEVEL"
	if p.speed > FAST - 2.0:
		return "TOO FAST FOR THE WATER" + (".  HOLD %s" % Main.key("brake") if Snd.easy() else "")
	if -p.vel.y > HARD - 0.5 and height() < 32.0:
		return "TOO FAST DOWN"
	if p.att.z.y > 0.09:
		return "NOSE UP"
	return ""


# ---------------------------------------------------------------- afloat

## Moves it while it floats.
func floats(dt: float) -> void:
	var p := g.player
	since += dt
	p.air_t = 0.0
	p.hover = 0.0
	p.drop_side = 0.0
	p.foot_off = 0.0
	p.foot_was = 0.0
	if Snd.easy():                                    # (simple steering sets them, and it only thinks of runways)
		p.notch = 2
	p._surfaces(dt)
	var v := p.speed
	var side := p.want.x if p.auto else clampf(p.stick.x + p.rudder, -1.0, 1.0)
	var pull := clampf(p.want.y * 2.0 if p.auto else p.stick.y, 0.0, 1.0)
	if v > p.stall_speed() * 1.34 and not p.bare:     # fast enough: it wants to go by itself
		pull = maxf(pull, 0.8)
	p.steer = p.steer.lerp(Vector2(side, pull), 1.0 - exp(-7.0 * dt))
	# ---- the engines against the water: worst halfway, where it climbs its own bow wave; then it rides on its step, and there is little left in the way
	var b := 1.0 + p.ram * p.mach
	if p.by_lever:
		p._engine_on_the_ground(dt, b)
	else:
		p.thrust = lerpf(p.thrust, minf(p.push / 0.6, 1.0) / b, 1.0 - exp(-2.2 * dt))
		p.rpm = clampf(p.push / 0.6, 0.0, 1.0)
	var step := smoothstep(9.0, 24.0, v)
	var idle := p.thrust < 0.10
	var wet := lerpf(0.15 + 0.020 * v * v, 1.5 + 0.055 * v, step) + (1.4 * step if idle else 0.0) + (3.2 * clampf(v / 6.0, 0.0, 1.0) if p.brake else 0.0)
	p.speed = maxf(v + (maxf(p.thrust - 0.06, 0.0) * p.burn * b - wet) * dt, 0.0)
	# ---- a rudder in the water, and standing still the engines turn it, one more than the other
	var rate := 0.55 * clampf(v / 5.0, 0.0, 1.0) / (1.0 + v / 16.0) + 0.24 * clampf(p.thrust * 2.0, 0.0, 1.0) * (1.0 - clampf(v / 7.0, 0.0, 1.0))
	var flat := Vector3(-p.att.z.x, 0, -p.att.z.z).normalized().rotated(Vector3.UP, -p.steer.x * rate * dt)
	# ---- the waves
	var sea := float(World.DAYS[g.world.day].swell)
	var beat := 1.0 + v * 0.10
	var t := g.clock
	nose = lerpf(nose, 0.24 * step * (1.0 - step) + 0.17 * p.steer.y * clampf((v - 16.0) / 11.0, 0.0, 1.0), 1.0 - exp(-2.8 * dt))
	var pitch := nose + 0.014 * sea * sin(t * 1.1 * beat + 0.8)
	var lean := 0.016 * sea * sin(t * 0.83) * (1.0 - step) - p.steer.x * 0.05 * step
	var high := lerpf(SITS, RIDES, step) + 0.16 * sea * sin(t * 1.27 * beat)
	p.vel = flat * p.speed
	p.position += p.vel * dt
	var level := World.floor_y(p.position.x, p.position.z)
	p.position.y = lerpf(p.position.y, level + high, 1.0 - exp(-6.0 * dt))
	p.att = (Basis.looking_at(flat * cos(pitch) + Vector3.UP * sin(pitch), Vector3.UP) * Basis(Vector3.BACK, lean)).orthonormalized()
	p.rates = Vector3.ZERO
	p.aoa = nose + 0.03
	p.gee = 1.0
	p.slip = 0.0
	p.stalled = false
	p.mach = p.speed / Craft.sound(p.position.y)
	p.ias = p.speed * sqrt(Craft.air(p.position.y))
	p.ground = p.position.y - p.leg                   # (for whoever takes it from here: Game._cruise)
	p._level(dt)
	if v > 14.0:
		g.shake = maxf(g.shake, 0.05 * sea + v * 0.0018)
	_foam(dt, flat, step)
	_meets(dt, flat)
	if on and 0.6125 * Craft.air(p.position.y) * p.speed * p.speed * p.grip * p.more_lift() * p._wing(p.aoa / Craft.STALL) > Craft.G * 1.03:
		_off()


func _off() -> void:
	var p := g.player
	on = false
	slam_t = 0.6
	p.wheels = false
	p.vel.y = 2.0
	p.position.y += 0.3
	g.say_feed("OFF THE WATER", Pix.PAPER)
	Snd.play("splash", -7.0, 1.2)


## The shore, and ships: fast it breaks, slowly it only stops, and drifts back a little.
func _meets(dt: float, flat: Vector3) -> void:
	var p := g.player
	var bow := p.position + flat * SHORE
	var hit := not World.wet(bow.x, bow.z) or World.land(bow.x, bow.z) > -0.7 and World.land(bow.x, bow.z) < 10.0
	for f in g.foes:
		if f.kind == "sea" and f.alive() and not f.shut and f.position.distance_squared_to(p.position) < 40000.0 and minf(f.gap_to(bow), f.gap_to(p.position)) < 5.0:
			hit = true
	aground = maxf(aground - dt, 0.0)
	if not hit:
		return
	if p.speed > 15.0:
		on = false
		p.wheels = false
		g._smash(bow, true, "the shore")
		return
	if aground <= 0.0:
		g.say_feed("NO WATER AHEAD.  TURN ROUND", Pix.GOLD)
		Snd.play("clank", -8.0, 0.7)
	aground = 4.0
	p.speed = 0.0
	p.position -= flat * 1.6 * dt


## What the bow throws aside, and the white street behind it.
func _foam(dt: float, flat: Vector3, step: float) -> void:
	var p := g.player
	var v := p.speed
	foam_t -= dt
	wake_t -= dt
	var right := flat.cross(Vector3.UP)
	var y := World.floor_y(p.position.x, p.position.z) + 0.6
	if v > 5.0 and foam_t <= 0.0:
		foam_t = 0.035
		for side: float in [-1.0, 1.0]:
			var at := p.position + flat * lerpf(7.0, 1.0, step) + right * side * 2.0
			at.y = y
			g.fx.puff(at, right * side * (3.0 + v * 0.26) + Vector3.UP * randf_range(2.0, 4.0 + v * 0.16) + p.vel * 0.35, 0.9, 2.2 + v * 0.10, randf_range(0.6, 1.1), Color(0.95, 0.99, 1.0), 4, -6.0, 1.2)
	if v > 2.5 and wake_t <= 0.0:
		wake_t = clampf(2.0 / v, 0.05, 0.6)
		var at := p.position - flat * 13.0
		at.y = y
		for i in 2:
			g.fx.puff(at + right * randf_range(-1.8, 1.8), Vector3.ZERO, 1.2, randf_range(2.6, 4.0), 5.0, Color(0.93, 0.98, 1.0), 4, 0.0, 0.4)
		for side: float in [-1.0, 1.0]:               # and the two waves that run away from it
			g.fx.puff(at + right * side * 3.0, right * side * (0.8 + v * 0.05), 1.0, 2.6, 3.6, Color(0.93, 0.98, 1.0), 4, 0.0, 0.2)
