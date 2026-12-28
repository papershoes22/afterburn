class_name XPlane
extends Node3D
## The X-1B: carried up and dropped by PELICAN, four rocket chambers that are lit one by one, little fuel, small jets of gas that turn it
## where the air is too thin, the heat on the way back, and the steps of its sortie. The flying itself is in craft.gd (rocket).
##
## The real one had an XLR11 with four chambers and burned out after less than five minutes. This one pushes about four times as hard.

const HANG := Vector3(0.0, -2.75, -1.6)     # where it hangs under PELICAN, in the model's own metres
const CARRY_V := 150.0                      # m/s
const FROM := 74000.0                       # so far from Haven it is let go
const SPACE := 80000.0                      # m: here the Air Force gives you your wings
const HOT := 640.0                          # the skin's temperature (C) from which it does damage
const GAS_S := 75.0                         # seconds the small jets can blow
const STEP := 0.42                          # between two chambers while the throttle is held
const BACK_AT := 30000.0                    # where the way back should reach this height: so far from Haven
const BACK_H := 32000.0

var g: Game
var mother: Craft
var leash: Node3D
var held := false
var since := 0.0                  # since the drop
var tap_t := 0.0
var peak := 0.0
var skin := 0.0                   # Celsius
var hot_t := 0.0
var spun := Vector3.ZERO          # how it turned a moment ago: what the small jets have to do
var pushing := Vector3.ZERO
var glow: MeshInstance3D
var fire := 0.0                   # how much of it there is: 0..1
var fastest := 0.0                # for the results: m/s, and the hottest skin
var hottest := 0.0
var puff_t := 0.0
var trail_t := 0.0
var faced := 0.0                  # how long the nose has pointed where it should
var blew := 0.0                   # the small jets are at work
var quick := false                # out in space, coasting: time runs four times as fast (the roll button)


func _init(game: Game) -> void:
	g = game


func on() -> bool:
	return g.plane.has("rocket")


## The last one is gone: a new one, and PELICAN takes it up from the start.
func again() -> void:
	if on():
		g.step_i = 0
		g.step_t = 0.0
		g.goal_text = ""
		g.goal_of = ""
		g.landing = false
		g.radio.clear()
		hang(9200.0)


func _exit_tree() -> void:
	if is_instance_valid(mother):
		mother.queue_free()


# ---------------------------------------------------------------- under the bomber

## Under PELICAN's belly, far out over the sea, on the way to Haven.
func hang(high: float) -> void:
	var p := g.player
	if is_instance_valid(mother):
		mother.queue_free()
	var from := g.field + Vector3(0, 0, FROM).rotated(Vector3.UP, randf_range(-0.5, 0.5))
	from.y = high
	mother = Craft.new()
	g.add_child(mother)
	var d := Planes.find("pelican")
	mother.set_wings(d)
	mother.dress_plane(d)
	mother.cruise = CARRY_V
	mother.slow = CARRY_V
	mother.fast = CARRY_V
	mother.speed = CARRY_V
	mother.position = from
	mother.face(Vector3(g.field.x - from.x, 0, g.field.z - from.z).normalized())
	mother.rpm = 1.0
	mother.doors = 1.0
	leash = Models.make("leash", 1.0)
	mother.body.add_child(leash)
	leash.position = HANG
	held = true
	since = 0.0
	peak = 0.0
	skin = -20.0
	p.lit = 0
	p.fuel = 1.0
	p.gas = 1.0
	p.lever = 0.0
	p.thrust = 0.0
	p.wheels = false
	p.gear_out = false
	p.gear = 0.0
	p.notch = 0
	p.flap = 0.0
	g.used["high1"] = true
	g.used["high2"] = true
	g.used["mach1"] = true
	quick = false
	fire = 0.0
	hottest = 0.0
	fastest = 0.0
	for k: String in ["ready", "drop", "chamber", "smalljets", "quick"]:
		g.used.erase(k)
	_hold(0.0)
	p.att = mother.att
	p.frame = mother.frame
	g.a_lag = p.frame
	g.b_lag = p.frame
	g.aim.reset()


func _hold(dt: float) -> void:
	var p := g.player
	mother.want = Vector2(sin(g.clock * 0.21) * 0.02, sin(g.clock * 0.33) * 0.015 + clampf(-mother.ahead().y * 2.0, -0.1, 0.1))
	mother.glide(dt)
	mother.show_body(dt, g.fx.now)
	p.position = mother.position + mother.att * (HANG * float(g.plane.size))
	p.att = mother.att
	p.frame = mother.frame
	p.vel = mother.vel
	p.speed = mother.speed
	p.rates = Vector3.ZERO
	p.gee = 1.0
	p.mach = p.speed / Craft.sound(p.position.y)
	p.ias = p.speed * sqrt(Craft.air(p.position.y))
	p.steer = p.steer.lerp(Vector2(p.stick.x, p.stick.y) if not p.auto else p.want, 1.0 - exp(-9.0 * dt))      # the stick is free: try it
	p.bank = mother.bank


## Every moment instead of the player's own flying, while he hangs there.
func carry(dt: float) -> void:
	_hold(dt)
	if g.pad.rocket or (g.pad.more > 0.6 and g.state_t > 4.0 and g.used.has("ready")):
		g.pad.rocket = false
		_let_go()


func _let_go() -> void:
	var p := g.player
	held = false
	since = 0.0
	tap_t = 1.2
	g.used["drop"] = true
	p.vel = mother.vel - mother.att.y * 7.0
	Snd.play("release", 2.0, 0.6)
	Snd.play("clunk", 0.0, 0.7)
	Snd.rumble(0.9, 0.6, 0.3)
	g.shake = maxf(g.shake, 0.55)
	g.aim.reset()
	leash.queue_free()


## The bomber turns away, and the doors close.
func _mother_goes(dt: float) -> void:
	if not is_instance_valid(mother):
		return
	mother.want = Vector2(clampf((since - 2.0) * 0.12, 0.0, 0.5), clampf(-mother.ahead().y * 2.0, -0.2, 0.2))
	mother.doors = clampf(1.0 - (since - 3.0) * 0.4, 0.0, 1.0)
	mother.glide(dt)
	mother.show_body(dt, g.fx.now)
	if mother.position.distance_to(g.player.position) > 9000.0:
		mother.queue_free()
		mother = null


# ---------------------------------------------------------------- the engine

## The throttle's rail has four notches: one for each chamber. The bomb button lights the next one.
func power(dt: float) -> void:
	var p := g.player
	tap_t -= dt
	p.by_lever = true
	p.brake = g.pad.brake
	var was := p.lit
	if held:                                          # (the button lets him go: carry)
		p.lit = 0
		return
	if p.wheels:
		p.lit = 0
	elif Snd.easy():                                  # simple: as far as the trigger is pulled
		p.lit = ceili(float(g.pad.more) * 4.0 - 0.05) if since > 1.0 else 0
	else:
		if g.pad.rocket:
			p.lit = mini(p.lit + 1, 4)
			tap_t = STEP
		elif g.pad.more > 0.3 and tap_t <= 0.0:
			p.lit = mini(p.lit + 1, 4)
			tap_t = STEP
		elif g.pad.less > 0.3 and tap_t <= 0.0 and p.lit > 0:
			p.lit -= 1
			tap_t = STEP
	g.pad.rocket = false
	if p.fuel <= 0.0:
		if was > 0:
			g.say_feed("FUEL GONE", Pix.GOLD)
			Snd.play("empty", 0.0, 0.7)
		p.lit = 0
	if p.lit == 0 and was == 0 and g.pad.less > 0.3 and tap_t <= 0.0:      # nothing burns any more: the same button is the air brake (on a pad there is no other one outside AIM)
		p.brake = true
	if p.lit > was:
		g.used["chamber"] = true
		Snd.play("light", -2.0, 0.85 + 0.08 * p.lit)
		Snd.rumble(0.7, 0.4, 0.2)
		g.shake = maxf(g.shake, 0.5)
		if p.lit < 4 or was < 3:
			g.hands.say("CHAMBER %d LIT" % p.lit, Pix.FIRE)
		else:
			g.hands.say("ALL FOUR CHAMBERS", Pix.FIRE)
	elif p.lit < was and p.fuel > 0.0:
		Snd.play("detent", -4.0, 0.8)
		g.hands.say("%d CHAMBERS" % p.lit if p.lit > 0 else "ENGINE OFF", Pix.PAPER)
	p.lever = p.lit * 0.25
	p.rpm = p.lever


## Seconds of fuel left at what burns now (or with all four, when nothing does).
func fuel_left() -> float:
	return g.player.fuel * float(g.plane.burn_s) * 4.0 / maxf(g.player.lit, 1.0 if g.player.lit > 0 else 4.0)


## How high it will coast from here if the engine stopped now.
func apex() -> float:
	var p := g.player
	return p.position.y + (p.vel.y * p.vel.y / (2.0 * Craft.G) if p.vel.y > 0.0 else 0.0)


# ---------------------------------------------------------------- every moment

func tick(dt: float) -> void:
	if not on():                                      # (then the fire is somebody else's: kit_x37b.gd)
		return
	if g.state != "fly":
		if glow:
			glow.visible = false
		return
	var p := g.player
	if held:
		return
	since += dt
	_mother_goes(dt)
	if p.lit > 0:
		p.fuel = maxf(p.fuel - dt * p.lit * 0.25 / float(g.plane.burn_s), 0.0)
		g.shake = maxf(g.shake, 0.10 + 0.05 * p.lit * Craft.air(p.position.y))
	peak = maxf(peak, p.position.y)
	fastest = maxf(fastest, p.speed)
	hottest = maxf(hottest, skin)
	_long_way(dt)
	_heat(dt)
	_small_jets(dt)
	_exhaust(dt)
	_homeward(dt)


## Coasting takes minutes. Whoever has seen enough of it lets them pass faster.
func _long_way(dt: float) -> void:
	var p := g.player
	var may := p.lit == 0 and p.position.y > 62000.0 and p.fuel <= 0.0
	if not may:
		quick = false
		return
	if g.pad.roll:
		g.pad.roll = false
		quick = not quick
		g.used["quick"] = true
		g.hands.say("TIME x4" if quick else "TIME AS USUAL", Pix.PAPER)
		Snd.play("tick", -4.0)
	if quick:
		for i in 3:
			p.fly(dt)
			g.clock += dt


## The skin follows the heat of the air that piles up in front of it: fast air is hot air, but very thin air has little of it to give.
func _heat(dt: float) -> void:
	var p := g.player
	var thick := Craft.air(p.position.y)
	var touch := clampf(thick / 0.05, 0.0, 1.0)
	var out := maxf(15.0 - 0.0065 * p.position.y, -56.0)
	var to := out + 0.9 * p.speed * p.speed / 2010.0
	skin = lerpf(skin, to, 1.0 - exp((-0.55 if p.vel.y < 0.0 else -0.20) * touch * dt))      # (on the way up the cold tanks help)
	skin = lerpf(skin, -90.0, 1.0 - exp(-0.010 * (1.0 - touch) * dt))      # it glows its heat away into space
	show_fire(smoothstep(240.0, 680.0, to) * sqrt(touch) * (1.25 if p.vel.y < 0.0 else 0.35))
	hot_t -= dt
	if skin > HOT and hot_t <= 0.0:
		hot_t = 0.6
		g.hit_me(float(g.plane.hull) * clampf((skin - HOT) / 900.0, 0.03, 0.12), p.position + p.ahead() * 20.0, true, "heat")
		g.hands.say("TOO HOT. NOSE UP, SLOW DOWN" if p.lit == 0 else "TOO HOT. CLIMB STEEPER, OR LESS ENGINE", Pix.RED)


## The air burns in front of it: so much (0: not at all).
func show_fire(k: float) -> void:
	if not is_instance_valid(glow):
		glow = MeshInstance3D.new()
		glow.mesh = Fx.cone_mesh()
		var m := ShaderMaterial.new()
		m.shader = preload("res://reentry.gdshader")
		glow.material_override = m
		g.player.body.add_child(glow)
	fire = k
	glow.visible = k > 0.03 and g.seated() < 0.3
	(glow.material_override as ShaderMaterial).set_shader_parameter("k", k)
	if glow.visible:
		_lay_fire()
	if k > 0.2:
		g.shake = maxf(g.shake, 0.10 + 0.25 * k)


## The fire stands where the air comes from: under the belly, if he does it right.
func _lay_fire() -> void:
	var p := g.player
	var way := (p.pose().inverse() * p.vel).normalized()
	var broad := sqrt(1.0 - way.z * way.z)                        # (falling flat, the plane is wider)
	glow.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK).scaled_local(Vector3(lerpf(2.4, 5.6, broad), lerpf(2.4, 6.2, broad), lerpf(9.0, 10.0, broad)))
	glow.position = way * lerpf(7.2, 2.6, broad)


## White puffs at the nose, the tail and the wingtips, and the gas they cost.
func _small_jets(dt: float) -> void:
	var p := g.player
	pushing = pushing.lerp((p.rates - spun) / maxf(dt, 0.001), 1.0 - exp(-10.0 * dt))
	var turn := pushing
	spun = p.rates
	blew = maxf(blew - dt, 0.0)
	if p.firm > 0.85 or p.gas <= 0.0:
		return
	var hard := turn.length()
	if hard < 0.07:                                   # (that much is only trembling)
		return
	g.used["smalljets"] = true
	var was := p.gas
	p.gas = maxf(p.gas - dt / GAS_S * clampf(hard * 2.0, 0.0, 1.0), 0.0)
	if was > 0.2 and p.gas <= 0.2:
		g.say_feed("LITTLE GAS LEFT FOR THE SMALL JETS", Pix.GOLD)
	puff_t -= dt
	if puff_t > 0.0:
		return
	puff_t = 0.035
	blew = 0.12
	var b := p.pose() * float(g.plane.size)
	var out: Array = []                               # [place, way]
	if absf(turn.x) > 0.05:                           # nose up: the tail jets blow upwards
		out.append([Vector3(0, 0.3 * signf(turn.x), 4.7), Vector3(0, signf(turn.x), 0)])
	if absf(turn.y) > 0.05:
		out.append([Vector3(-0.45 * signf(turn.y), 0, 4.6), Vector3(-signf(turn.y), 0, 0)])
	if absf(turn.z) > 0.08:
		for s: float in [-1.0, 1.0]:
			out.append([Vector3(4.15 * s, 0, 0), Vector3(0, -s * signf(turn.z), 0)])
	for q: Array in out:
		g.fx.puff(p.position + b * (q[0] as Vector3), p.vel + b * (q[1] as Vector3) * 9.0, 0.35, 2.6, 0.30, Color(0.96, 0.98, 1.0), 0, 0.0, 0.0)
	Snd.play("chute", -22.0, 2.2)


## What the chambers leave behind: white and thick low down, wide and thin high up, nothing at all in space.
func _exhaust(dt: float) -> void:
	var p := g.player
	trail_t -= dt
	if p.lit == 0 or trail_t > 0.0 or p.position.y > 46000.0:
		return
	trail_t = 0.018
	var thin := smoothstep(12000.0, 46000.0, p.position.y)
	var at := p.position + p.att.z * 13.0
	for i in 2:
		g.fx.puff(at - p.vel * dt * 0.5 * i, p.att.z * 60.0 + Fx.anywhere() * 2.0, 1.6 + 0.25 * p.lit + 2.0 * thin, 9.0 + 26.0 * thin, randf_range(4.0, 7.0) * (1.0 - 0.6 * thin), Color(0.97, 0.98, 1.0), 0, 0.0, 0.5)


## A rocket roars or is silent. Outside, sound needs air: up there only the pilot in his seat hears it, through the frame.
func sounds() -> void:
	var p := g.player
	var on_it: bool = g.state == "fly" and p.visible
	var seat := g.view == "cockpit"
	var air := 1.0 if seat else smoothstep(0.02, 0.4, Craft.air(g.cam.position.y))
	Snd.loop("engine", -60.0, 1.0)
	Snd.loop("props", -13.0 if on_it and is_instance_valid(mother) and mother.position.distance_to(p.position) < 400.0 else -60.0, 1.05)
	Snd.loop("burner", linear_to_db(maxf(air * (0.10 + 0.075 * p.lit), 0.001)) if on_it and p.lit > 0 else -60.0, 0.72 + 0.05 * p.lit)


## The way back should end near Haven, however he flew. Out here nothing shows how far we are: the path slides a little, slower than
## the ground seems to pass anyway.
func _homeward(dt: float) -> void:
	var p := g.player
	var k := smoothstep(52000.0, 66000.0, p.position.y)
	if k <= 0.0 or p.fuel > 0.0 and p.lit > 0:
		return
	var drop := p.vel.y + sqrt(maxf(p.vel.y * p.vel.y + 2.0 * Craft.G * (p.position.y - BACK_H), 0.0))
	var t := drop / Craft.G
	var there := p.position + p.vel * t
	var off := Vector3(there.x - g.field.x, 0, there.z - g.field.z)
	var way := Vector3(p.vel.x, 0, p.vel.z)
	way = way.normalized() if way.length() > 20.0 else -p.frame.z
	var goal := -way * BACK_AT                        # before Haven, seen the way we are going
	var slide := Vector3(goal.x - off.x, 0, goal.z - off.z)
	p.position += slide.limit_length(minf(slide.length() / maxf(t * 0.5, 3.0), 1500.0)) * dt * k


# ---------------------------------------------------------------- the story

## The steps of its sortie. True = go on.
func step(s: Dictionary) -> bool:
	var p := g.player
	match String(s.x):
		"hang":
			hang(s.m)
		"ready":
			g.used["ready"] = true
		"dropped":
			return not held
		"lit":
			return p.lit >= int(s.n) or p.fuel < 0.7
		"above":                                      # ... or it falls again, and will never get there
			return p.position.y > float(s.m) or _falls_short(s.m)
		"spent":
			return p.fuel <= 0.0 or p.position.y > 60000.0 or _falls_short(90000.0)
		"space":                                      # high enough? If not, PELICAN takes him up again
			if peak > SPACE:
				g.score += int(peak * 0.05)
				return true
			if _falls_short(SPACE) or p.position.y < peak - 3000.0:
				g.say("xs")
				g.say_feed("%d KILOMETERS" % int(peak / 1000.0), Pix.GOLD)
				g.cut = 1.0
				g.step_i = -1                         # (the runner adds one: back to the first step)
				return true
			return false
		"face":                                       # turn the nose there and hold it
			var to := -p.att.z
			var good := false
			match String(s.to):
				"earth": good = to.y < -0.80
				"sun": good = to.dot(g.world.sun()) > 0.955
				"horizon": good = absf(to.y) < 0.24 and p.att.y.y > 0.6
			faced = faced + g.step_dt if good else maxf(faced - g.step_dt, 0.0)
			if faced > float(s.get("secs", 1.2)) or p.position.y < float(s.get("until", 50000.0)):
				faced = 0.0
				return true
			return false
		"below":
			return p.position.y < float(s.m) or (s.has("slow") and p.position.y < 32000.0 and p.speed < float(s.slow) and p.vel.y > -300.0)
	return true


## Out of fuel, on the way down (or never going to make it) and lower than this.
func _falls_short(m: float) -> bool:
	var p := g.player
	return since > 6.0 and p.lit == 0 and p.vel.y < -5.0 and peak < m and (p.fuel <= 0.0 or p.position.y < 5000.0)
