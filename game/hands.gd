class_name Hands
extends Node
## The pilot's hands on everything but the stick and the guns: throttle, flaps, nozzles, wheels, brakes, the brake parachute. And what
## the plane says when they ask too much of it: flaps and wheels that tear off, wings that come off (full real), or a computer that
## quietly puts them away in time (assisted).

const STEPS: Array[String] = ["UP", "COMBAT", "TAKE-OFF", "LANDING"]
const NOZZLES: Array[float] = [0.0, 0.306, 0.612, 0.918]      # back, 30, 60 and 90 degrees down

var g: Game
var click_t := 0.0                # the throttle rests at 100% before the afterburner
var less_t := 0.0
var strain_t := 0.0
var over_t := 0.0
var wheel_t := 0.0
var creak_t := 0.0
var flaps_gone := false
var wheels_gone := false
var line := []                    # the last word about flaps or nozzles: replaced, not piled up
var drogue: MeshInstance3D
var air_time := 0.0
var wash_t := 0.0


func _init(game: Game) -> void:
	g = game


# ---------------------------------------------------------------- how a flight begins

## In the air, all put away, at the speed it likes.
func fresh_in_the_air() -> void:
	var p := g.player
	_whole(p)
	p.notch = 0
	p.flap = 0.0
	p.nozzle_to = 0.0
	p.nozzle = 0.0
	p.hop = 0
	p.hop_in = false
	p.swing = 0.0
	p.lever = p.lever_for(maxf(p.speed, p.cruise))
	p.rpm = p.lever
	p.bare = alone()
	p.spun = 1.0
	g.aim.reset()
	if p.rotor:
		p.rotor.ready_in_the_air()
		p.low = p.position.y - p.leg - World.floor_y(p.position.x, p.position.z)


## On the runway: engine idling, flaps where they belong for the take-off.
func fresh_on_the_ground() -> void:
	var p := g.player
	_whole(p)
	p.lever = 0.0
	p.rpm = 0.0
	p.notch = 0 if p.jump else 2
	p.flap = Craft.NOTCH[p.notch]
	p.bare = alone()
	p.speed = 0.0
	p.hop = 0
	p.hop_in = false
	if p.pods:                                        # its rotors point up: there is no other way to stand
		p.nozzle_to = NOZZLES[3]
		p.nozzle = NOZZLES[3]
		p.spun = 0.35
	g.aim.reset()
	if p.rotor:
		p.rotor.ready_on_the_ground()


func _whole(p: Craft) -> void:
	flaps_gone = false
	wheels_gone = false
	p.stress = 0.0
	p.lopsided = 0.0
	p.drop_side = 0.0
	p.para = false
	over_t = 0.0
	wheel_t = 0.0


## Repaired: what was torn off is back on.
func mended() -> void:
	g.wounds.heal()
	flaps_gone = false
	wheels_gone = false
	g.player.stress = 0.0
	g.player.lopsided = 0.0


# ---------------------------------------------------------------- every moment

## Full real, and nobody helps. (HORNBILL has a computer that always does: with something swinging below it nobody hovers by himself.)
func alone() -> bool:
	return Snd.full() and not g.plane.has("lifts")


func work(dt: float) -> void:
	var p := g.player
	air_time = air_time + dt if not p.wheels else 0.0
	if alone() and not p.bare and p.jump and not p.wheels and p.nozzle > 0.3:      # (it can be changed in the pause menu:) the lever where the computer had the engine, or it falls
		var stands := p.nozzle > 0.61 and p.speed < 41.7
		p.lever = clampf(pow(maxf(Craft.G / maxf(p.dry * p.breath(Craft.air(p.position.y)), 1.0) - 0.05, 0.0) / 0.95, 0.8), 0.0, 1.0) if stands else 1.0
		p.rpm = p.lever
		if stands:
			p.nozzle_to = NOZZLES[3]
	p.bare = alone()
	p.rudder = g.pad.rudder
	p.low = p.position.y - p.leg - World.floor_y(p.position.x, p.position.z)
	if g.kit.holds():                                 # (out in space none of this does anything)
		return
	_hop()
	_power(dt)
	_flap_keys(dt)
	_wheel_keys(dt)
	_strain(dt)
	_down_wash(dt)


func say(t: String, c: Color) -> void:
	g.feed.erase(line)
	g.say_feed(t, c)
	line = g.feed.back()


## The jump jet and the OSPREY with a computer along: is it standing on its engine now? Then the sticks are a helicopter's (Main._both, Craft._stands).
func _hop() -> void:
	var p := g.player
	if not p.jump:
		return
	if p.bare or p.pods and Snd.easy():               # there nobody works the nozzles but he, or simple steering does it all
		p.hop = 0
	elif p.hop == 0 and p.nozzle_to > 0.3:            # (he has just changed over from full real, or it stands on the ground with its rotors up)
		p.to_hover()
	var was := p.hop_in
	if p.hop == 1:
		p.hop_in = p.wheels or was or p.nozzle > 0.61 and p.speed < 41.7
	else:
		p.hop_in = p.hop == 2 and was and p.nozzle > 0.61 and p.speed < 41.7
	if p.hop_in and not was:
		if p.hop == 1 and not p.wheels:
			Snd.play("detent", -7.0, 0.9)
			if not (Snd.opt.told as Dictionary).has("hopin"):
				Snd.opt.told["hopin"] = true
				g.hint = "hopin"
				g.hint_t = 9.0
	p.hop_by = Vector3.ZERO
	if g.ship.on and g.ship.foe and is_instance_valid(g.ship.foe) and g.ship.foe.position.distance_to(p.position) < 170.0:      # beside her it stands still when it sails along with her
		p.hop_by = Vector3(g.ship.foe.vel.x, 0, g.ship.foe.vel.z)


## The sticks of whatever stands on its engine with a computer along (Craft._stands). On a pad both sticks are a helicopter's. By mouse the circle turns it
## and nothing else does, W and S are ahead and back, A and D to the side; by keys the arrows are ahead, back and to the side, Q and E turn it.
func hop_stick(s: Vector2) -> Vector2:
	if g.hovers() or not Snd.aims():
		return s
	var l := g.player.frame.inverse() * g.aim.dir()
	g.player.rudder = clampf(g.player.rudder + clampf(atan2(l.x, -l.z) * 1.8, -1.0, 1.0), -1.0, 1.0)
	if Main.by_pad:                                   # (a pad, and he wants no helicopter's sticks: the circle well below the horizon is ahead, above it back)
		var up := g.aim.pitch + 0.05
		return Vector2(s.x, signf(up) * clampf((absf(up) - 0.10) * 2.5, 0.0, 1.0))
	return Vector2(s.x, s.y if Snd.opt.invert else -s.y)


## The jump jet standing on its engine: the circle turns it and leans it, the stick shifts it sideways.
func aim_hover(s: Vector2) -> Vector2:
	var l := g.player.frame.inverse() * g.aim.dir()
	return Vector2(clampf(s.x + atan2(l.x, -l.z) * 1.2, -1.0, 1.0), clampf(s.y + (g.aim.pitch + 0.05) * 1.4, -1.0, 1.0) if g.player.hop != 2 else 0.0)


## Standing on its engine in the overhead view: the stick says where to and how fast, the throttle up and down; let go, and it stands. It keeps clear of
## what lies ahead, because from above nobody sees how high that is.
func from_above(s: Vector2) -> Vector2:
	var p := g.player
	var f := Vector2(p.ahead().x, p.ahead().z).normalized()
	var off := f.angle_to(Vector2(s.x, -s.y)) if s.length() > 0.2 else 0.0
	if not Snd.easy():                                # (simple steering: there the trigger is how fast)
		p.push = s.length() * maxf(cos(off), 0.0) if s.length() > 0.2 else 0.0
	var up := p.hop_up / 11.0
	var on := Vector2(p.vel.x, p.vel.z).length()
	if on > 2.0:
		var least := 0.0
		for i in range(1, 9):
			least = maxf(least, g.solid(p.position.x + p.vel.x * i * 0.5, p.position.z + p.vel.z * i * 0.5))
		least += 30.0 * smoothstep(2.0, 12.0, on)
		if p.position.y < least:
			up = maxf(up, clampf((least - p.position.y) * 0.08, 0.0, 1.0))
	return Vector2(clampf(off * 1.6, -1.0, 1.0), up)


## His hands on the lever while the computer has the engine: up, down, and nothing in between.
func _hop_power() -> void:
	var p := g.player
	var pad := g.pad
	var by := float(pad.more) - (float(pad.less) if pad.less > 0.3 or g.grip() == "hover" else 0.0)
	if Snd.easy():                                    # simple: the stick is up and down, the trigger is how fast
		by = 0.0
	p.by_lever = not Snd.easy()
	p.push = 0.0
	if p.hop == 1 and p.hop_in:
		p.hop_up = by * (10.0 if by > 0.0 else 6.0)
		p.hop_stop = pad.brake
		p.push = pad.more if Snd.easy() else 0.0
	else:
		p.hop_up = 0.0
		p.push = 1.0 if p.hop == 2 else 0.0
		p.hop_free = p.hop == 2 and (g.aim.on() and absf(p.hop_way) > 0.25 or not Snd.aims() and absf(pad.steer.y) > 0.15)      # (he wants somewhere else: then as soon as the wing can)
	p.brake = pad.brake and p.wheels
	if p.wheels:
		if Snd.easy() and p.want.y > 0.3:             # (in the hover his stick is up and down: so it is here)
			p.push = 1.0
		p.lever = 1.0 if by > 0.2 or p.push > 0.2 else 0.0
		p.hop_h = p.position.y + 4.0


func _power(dt: float) -> void:
	var p := g.player
	var pad := g.pad
	if p.rocket:
		g.xplane.power(dt)
		return
	if p.rotor:
		_collective(dt)
		return
	if p.pods:
		p.spun = move_toward(p.spun, 1.0, dt * 0.24)
	if p.hop > 0:
		_hop_power()
		return
	if Snd.easy():                                    # simple: hold the trigger for power, let go to cruise
		p.by_lever = false
		p.push = pad.more
		p.brake = (pad.brake or pad.less > 0.3) and pad.more <= 0.0
		if not flaps_gone and not p.jump:
			p.notch = 0 if not p.gear_out else (2 if p.wheels or p.air_t < 6.0 else 3)
		return
	p.by_lever = true
	var was := p.lever
	click_t -= dt
	if pad.more > 0.05:
		var top := 1.0 if was < 1.0 or not p.burner or click_t > 0.0 else 1.1
		p.lever = minf(was + float(pad.more) * dt * (1.0 if was < 1.0 else 0.4), top)
		if was < 1.0 and p.lever >= 1.0:              # a notch in the rail: from here on it burns
			click_t = 0.22 if not Snd.aims() else 0.45
			Snd.play("detent", -7.0)
			Snd.rumble(0.25, 0.0, 0.05)
	if pad.less > (0.3 if g.grip() != "point" else 0.02):
		less_t += dt
		p.lever = maxf(was - dt * 1.15 * (float(pad.less) if g.grip() == "point" else 1.0), 0.0)
		if was > 1.0 and p.lever <= 1.0 or was > 0.0 and p.lever <= 0.0:
			Snd.play("detent", -10.0, 0.85)
	else:
		less_t = 0.0
	if p.boost and not g.used.has("lit"):
		Snd.play("light", -5.0)
		g.used["lit"] = true
	elif not p.boost:
		g.used.erase("lit")
	p.brake = pad.brake or (less_t > 0.35 and (not Snd.aims() or p.lever <= 0.0)) or (p.wheels and pad.less > 0.3)


## A helicopter's lever is the pitch of its blades. Full real: it stays where he puts it. With a computer along it says how fast up or down, and
## goes back to its middle when he lets go; simple steering does without it: there the trigger is how fast it flies.
func _collective(dt: float) -> void:
	var p := g.player
	var pad := g.pad
	p.brake = pad.brake
	if Snd.both() and not g.from_above():             # both sticks: it springs back by itself, he has it in his thumb
		p.by_lever = true
		p.rotor.power = float(pad.more) - float(pad.less)
		p.lever = Rotor.REST + p.rotor.power * ((1.0 - Rotor.REST) if p.rotor.power > 0.0 else Rotor.REST)
		return
	if Snd.easy() or g.view == "top" and not p.wheels:
		p.by_lever = false
		if Snd.easy():
			p.push = pad.more
			p.brake = pad.brake or pad.less > 0.3 and pad.more <= 0.0
		return
	p.by_lever = true
	if p.bare:
		p.lever = clampf(p.lever + (float(pad.more) * 0.62 - (0.62 if pad.less > 0.3 else 0.0)) * dt, 0.0, 1.0)
		return
	var to := Rotor.REST + float(pad.more) * (1.0 - Rotor.REST) - (float(pad.less) if pad.less > 0.3 else 0.0) * Rotor.REST
	p.lever = move_toward(p.lever, to, dt * 2.6)


## OSPREY, simple steering: nobody turns the rotors but the computer. The trigger: forward, step by step with the speed. Let go: up, and it stands.
func _turn_pods() -> void:
	var p := g.player
	var to := 0.0
	if p.push > 0.08 and p.low > 12.0:                # a little forward at once, and then only as far as the wing can carry what the rotors no longer do
		to = lerpf(0.77, 0.42, smoothstep(5.0, 45.0, p.speed))
		if p.speed > (52.0 if p.nozzle_to > 0.05 else 46.0):      # now it is a plane, until it gets slow again
			to = 0.0
	else:
		to = NOZZLES[3] if p.speed < 78.0 else NOZZLES[1]
	p.nozzle_to = to


## Down once: HOVER. Up once: FLY. The computer does the rest (Craft.to_hover, to_wing).
func _hop_key(way: int) -> void:
	var p := g.player
	g.used["flaps"] = true
	g.used["jump"] = true
	g.used["hop"] = true
	if way > 0:
		if p.hop == 1:
			say("IT DOES ALREADY.  %s: FLY" % Main.key("flap_up"), Pix.DIM)
			return
		if not p.can_stand():
			say("THE AIR IS TOO THIN TO STAND IN", Pix.GOLD)
			Snd.play("empty", -8.0)
			return
		p.to_hover()
		if p.wheels:
			p.nozzle_to = NOZZLES[3]
		Snd.play("flaps", -5.0, 1.25)
		say("TO THE HOVER" if not p.wheels else "NOZZLES DOWN", Pix.PAPER)
	elif p.wheels:
		p.hop = 0
		p.nozzle_to = 0.0
		Snd.play("flaps", -5.0, 1.0)
		say("NOZZLES BACK", Pix.PAPER)
	elif p.hop == 1:
		var with_it := g.hovers()
		p.to_wing()
		g.aim.lifted = g.aim.pitch if with_it or absf(g.aim.pitch) < 0.12 else 0.0      # (near the horizon is level; and with a helicopter's sticks the circle has only lain on the nose)
		Snd.play("flaps", -5.0, 1.0)
		say("OFF AGAIN", Pix.PAPER)
	else:
		say("IT FLIES ALREADY.  %s: HOVER" % Main.key("flap_down"), Pix.DIM)


## Down: one step more; up: one step less. In full real the jump jet turns its nozzles with the same lever, its flaps come along by themselves.
func _flap_keys(dt: float) -> void:
	var p := g.player
	var way: int = g.pad.flaps
	g.pad.flaps = 0
	if p.rotor or g.plane.has("shuttle"):
		if way != 0:
			say("IT HAS NO FLAPS", Pix.DIM)
		return
	if p.pods and Snd.easy():
		_turn_pods()
		if way != 0:
			say("SIMPLE STEERING TURNS THE ROTORS", Pix.DIM)
		return
	if p.pods and p.wheels and way < 0:
		say("ROTORS STAY UP ON THE GROUND", Pix.DIM)
		return
	if p.jump and not p.bare:
		if way != 0:
			_hop_key(way)
		return
	if p.jump:
		if way != 0:
			var at := 0
			for i in NOZZLES.size():
				if absf(NOZZLES[i] - p.nozzle_to) < 0.1:
					at = i
			at = clampi(at + way, 0, NOZZLES.size() - 1)
			p.nozzle_to = NOZZLES[at]
			g.used["flaps"] = true
			g.used["jump"] = true
			Snd.play("flaps", -5.0, 1.25)
			say("NOZZLES %s" % ["BACK", "30 DOWN", "60 DOWN", "90 DOWN: HOVER"][at] if not p.pods else "ROTORS %s" % ["FORWARD: IT IS A PLANE", "30 UP", "60 UP", "UP: IT HOVERS"][at], Pix.PAPER)
		return
	var max_of: Array = g.plane.flaps
	var fast := p.ias * 3.6
	if way != 0 and Snd.easy():
		say("SIMPLE STEERING SETS THE FLAPS", Pix.DIM)
	elif way != 0:
		var to := p.notch + way
		while to > 0 and to < 4 and int(max_of[to - 1]) == 0:      # not every plane has combat flaps
			to += way
		to = clampi(to, 0, 3)
		if flaps_gone:
			say("NO FLAPS LEFT", Pix.RED)
			Snd.play("empty", -6.0)
		elif way > 0 and to > 0 and fast > float(max_of[to - 1]) and not p.bare:
			say("TOO FAST FOR %s FLAPS: %d MPH" % [STEPS[to], Pix.limit(max_of[to - 1])], Pix.RED)
			Snd.play("empty", -6.0)
		elif to != p.notch:
			p.notch = to
			g.used["flaps"] = true
			Snd.play("flaps", -5.0, 1.0 if way > 0 else 1.12)
			say("FLAPS %s" % STEPS[to], Pix.PAPER)
	if p.notch == 0 or p.wheels:
		over_t = 0.0
		return
	var most := float(max_of[p.notch - 1])
	if fast <= most or p.flap < Craft.NOTCH[p.notch] * 0.5:
		over_t = maxf(over_t - dt, 0.0)
		return
	if not p.bare:                                    # the computer takes them in a step before they bend
		var to := p.notch - 1
		while to > 0 and float(max_of[to - 1]) < fast:
			to -= 1
		p.notch = to
		Snd.play("flaps", -7.0, 1.12)
		say("TOO FAST: FLAPS %s" % STEPS[to], Pix.GOLD)
		return
	if over_t <= 0.0:
		say("TOO FAST FOR THESE FLAPS", Pix.RED)
	if fast < most * 1.12:                            # they rattle, and hold
		g.shake = maxf(g.shake, 0.12)
		return
	over_t += dt * (1.0 + 4.0 * maxf(fast / most - 1.25, 0.0))
	g.shake = maxf(g.shake, 0.25)
	if over_t > 3.5:
		flaps_gone = true
		p.notch = 0
		p.flap = 0.0
		p.lopsided = clampf(p.lopsided + randf_range(0.10, 0.25) * [-1.0, 1.0].pick_random(), -1.0, 1.0)
		_tear("FLAPS TORN OFF")


func _tear(what: String) -> void:
	say(what, Pix.RED)
	Snd.play("rip", 0.0)
	Snd.rumble(0.8, 1.0, 0.3)
	g.hit_me(float(g.plane.hull) * 0.03, g.player.position, true, what.to_lower())
	for i in 4:
		var m := Models.make("chunk", randf_range(0.5, 1.1), 0.0)
		g.add_child(m)
		m.position = g.player.position + g.player.att.z * 6.0 + Fx.anywhere() * 3.0
		g.bits.append([m, g.player.vel * randf_range(0.6, 0.85) + Fx.anywhere() * 12.0, Fx.anywhere() * randf_range(4.0, 11.0), 6.0])
	g.fx.sparks(g.player.position + g.player.att.z * 5.0, 14, 40.0, g.player.vel * 0.8)


func _wheel_keys(dt: float) -> void:
	var p := g.player
	if p.wheels:                                      # on the ground the same button throws out the parachute
		if g.pad.gear:
			g.pad.gear = false
			if not g.plane.get("para", false):
				say("NO BRAKE PARACHUTE ON THIS ONE", Pix.DIM)
			elif p.speed > 24.0 and not p.para:
				p.para = true
				g.used["para"] = true
				Snd.play("chute", -2.0, 0.9)
				say("BRAKE PARACHUTE", Pix.PAPER)
		if p.para and p.speed < 9.0:
			p.para = false
		return
	var most := float(g.plane.wheels)
	var fast := p.ias * 3.6
	if p.rotor or p.stays:
		if g.pad.gear:
			g.pad.gear = false
			say("ITS SKIDS STAY OUT" if g.plane.id == "cobra" else "ITS WHEELS STAY OUT", Pix.DIM)
		return
	if g.pad.gear:
		g.pad.gear = false
		if wheels_gone:
			say("NO WHEELS LEFT", Pix.RED)
			Snd.play("empty", -6.0)
		elif not p.gear_out and fast > most * 1.04 and not p.bare:
			say("TOO FAST FOR THE WHEELS: %d MPH" % Pix.limit(most), Pix.RED)
			Snd.play("empty", -6.0)
		else:
			g._gear(not p.gear_out)
			g.used["gear"] = true
	elif p.gear_out and fast > most:
		if not p.bare:                                # nobody has to remember to pull them up
			g._gear(false)
			return
		if wheel_t <= 0.0:
			say("TOO FAST FOR THE WHEELS", Pix.RED)
		wheel_t += dt * (0.02 if fast < most * 1.12 else 1.0 + 4.0 * maxf(fast / most - 1.25, 0.0)) * p.gear
		g.shake = maxf(g.shake, 0.25)
		if wheel_t > 4.5:
			wheels_gone = true
			p.gear_out = false
			p.gear = 0.0
			_tear("WHEELS TORN OFF")
	else:
		wheel_t = maxf(wheel_t - dt, 0.0)


## Full real: pull far harder than it was built for, and hold it, or dive far too fast. First it creaks (that is the warning, and it is a long
## one), then the wings are gone.
func _strain(dt: float) -> void:
	var p := g.player
	creak_t -= dt
	if not p.bare or p.wheels:
		p.stress = maxf(p.stress - dt, 0.0)
		return
	var hard := p.gee / p.gmax if p.gee > 0.0 else p.gee / p.gmin
	var fast := p.ias * 3.6 / float(g.plane.vne)
	var add := maxf(hard - 1.18, 0.0) * 2.2 + maxf(fast - 1.10, 0.0) * 4.0
	if add > 0.0:
		p.stress += add * dt
		g.shake = maxf(g.shake, 0.12 + 0.4 * p.stress)
		if creak_t <= 0.0:
			creak_t = 0.6
			Snd.play("creak", -9.0 + 7.0 * p.stress, randf_range(0.85, 1.15))
	else:
		p.stress = maxf(p.stress - dt * 0.5, 0.0)
	if p.stress >= 0.6 and strain_t <= 0.0 and g.wounds.strained():      # first what sticks out into the wind
		strain_t = 1.6
		p.stress = 0.45
	strain_t -= dt
	if p.stress >= 1.0:
		g.say_feed("WINGS TORN OFF" if p.rotor == null else "BLADES TORN OFF", Pix.RED)
		Snd.play("rip", 2.0, 0.8)
		g._smash(p.position, false, "wings torn off" if p.rotor == null else "blades torn off")


## Standing on the engine close to the ground: dust, or spray, in a ring that runs outwards.
func _down_wash(dt: float) -> void:
	var p := g.player
	wash_t -= dt
	var wide := 4.0
	if p.rotor or p.pods:                             # a whole disc of air: wider, and softer
		wide = 9.0
		if p.thrust < 0.3 or p.low > 26.0 or p.speed > 28.0 or wash_t > 0.0 or p.pods and p.nozzle < 0.4:
			return
	elif not p.jump or p.nozzle < 0.4 or p.thrust < 0.25 or p.low > 42.0 or wash_t > 0.0:
		return
	wash_t = 0.03
	var strong := (1.0 - p.low / 42.0) * p.thrust
	var y := World.floor_y(p.position.x, p.position.z)
	var wet := y <= 0.05
	for i in 2:
		var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		var at := Vector3(p.position.x, y + 0.8, p.position.z) + way * randf_range(wide, wide * 2.2)
		if wet:
			g.fx.puff(at, way * randf_range(16.0, 30.0) + Vector3.UP * randf_range(2.0, 7.0), 1.4, 6.5, randf_range(0.6, 1.1), Color(0.95, 0.98, 1.0), 4, -5.0, 1.4)
		else:
			g.fx.puff(at, way * randf_range(16.0, 30.0) + Vector3.UP * randf_range(0.5, 3.0), 2.0, 5.0 + 5.0 * strong, randf_range(0.8, 1.5), Color(0.72, 0.66, 0.54) if not g.on_strip(p.position) else Color(0.80, 0.80, 0.80), 0, 1.0, 1.4)


## A helicopter. Simple: the stick turns it, and lets it climb or sink; the trigger is how fast. AIM: the circle turns it, and leans it forward when it
## lies below the horizon; the stick slides it sideways, W and S say how fast. While he zooms in, it keeps the speed it has.
func fly_rotor(s: Vector2) -> void:
	var p := g.player
	p.guided = false
	p.rotor.own = Snd.both() and not g.from_above()
	if p.rotor.own:
		p.auto = false
		p.stick = s
		p.rotor.aid = int(Snd.opt.heli) == 1 or g.plane.has("lifts")      # (the crane's computer never leaves him alone with it)
		p.rotor.halt = g.pad.brake or g.spy.on        # (nobody flies with his eyes at the binoculars)
		p.rotor.fine = lerpf(1.0, 0.5, g.aim.zoom)
		return
	if g.view == "top" and not p.wheels:                # seen from above: the stick says where to
		p.auto = true
		p.push = s.length() if s.length() > 0.2 else 0.0
		var f := Vector2(p.ahead().x, p.ahead().z).normalized()
		var high := maxf(g.solid(p.position.x + p.vel.x * 1.5, p.position.z + p.vel.z * 1.5), g.solid(p.position.x, p.position.z)) + 90.0
		p.want = Vector2(clampf(f.angle_to(Vector2(s.x, -s.y)) * 1.6, -1.0, 1.0) if s.length() > 0.2 else 0.0, clampf((high - p.position.y) * 0.05, -0.7, 1.0))
	elif Snd.easy():
		p.want = s.limit_length(1.0)
	elif Snd.aims():
		p.auto = false
		p.guided = true
		p.stick = Vector2(s.x, -s.y if Snd.opt.invert else s.y)
		if g.pad.zoom and not p.rotor.steady:
			p.rotor.keep = p.rotor.flat_speed() if p.rotor.flat_speed() > 14.0 else 0.0
		p.rotor.steady = g.pad.zoom
	else:
		p.auto = false
		p.stick = s


## A helicopter's trigger is for rockets, the button beside it for missiles; the guns have gunners of their own, and a word for them.
func arms() -> void:
	var pad := g.pad
	if pad.fire and not g.player.wheels and not g.kit.trigger(0.0) and not g.pods.fire() and g.gun_t <= 0.0:
		g.gun_t = 3.0
		g.say_feed("NO ROCKETS. LAND AT %s FOR MORE" % Sorties.home_name(g.home_at), Pix.RED)
	if pad.swap or pad.swap_back:
		pad.swap = false
		pad.swap_back = false
		g.crew.order()
	if pad.rocket and not g.player.wheels:
		g.missile_away()


## The OSPREY's trigger: he has no gun himself, but a word for those who have. Once for every pull.
func word() -> void:
	if g.gun_t <= 0.0:
		g.crew.order()
	g.gun_t = 0.25


## Everything that sounds as long as something is so: engines, wind, rain, warnings; and the spray when he skims the sea.
func sounds(dt: float) -> void:
	var near: bool = g.player.visible and g.state != "demo" and not g.strike.watching
	var push := clampf((g.player.speed - 60.0) / 260.0, 0.0, 1.0)
	if g.player.mach > 1.0 and g.view != "cockpit":       # faster than our own noise: it stays behind
		near = false
	if g.beach and g.beach.post.gun or g.ship.aboard():
		near = false
	var turns := 0.62 + 0.42 * g.player.rpm + 0.32 * push if g.player.by_lever else 0.75 + push * 0.55      # by the engine first, then by the speed
	var turning: bool = g.plane.has("rotors") or g.plane.has("pods")
	Snd.loop("engine", (-60.0 if turning else (-13.0 if near else (-24.0 if g.state in ["demo", "fly"] and not (g.beach and g.beach.post.gun or g.ship.aboard()) else -60.0))) + push * 2.0 + g.player.rpm * 2.5 - 1.0, turns + absf(g.player.steer.x) * 0.05)
	if turning:
		blades(near)
	if g.plane.has("props"):
		Snd.loop("props", -11.0 if near else (-20.0 if g.state == "fly" else -60.0), 0.85 + 0.25 * g.player.rpm)
	if not g.kit.panel() and not g.trident.has():     # (two who ask for the same sound every moment, one of them for silence: that is silence, and the big rocket's roar was)
		Snd.loop("burner", -9.0 if near and g.player.boost else -60.0, 0.9 + push * 0.2)
	var rush := clampf(0.6125 * Craft.air(g.player.position.y) * g.player.speed * g.player.speed / 60000.0, 0.0, 1.0)
	if g.plane.has("rocket"):
		g.xplane.sounds()
	if g.trident.has():
		g.trident.sounds()
	g.kit.sounds(dt)
	Snd.loop("wind", -30.0 + rush * 14.0 + g.mist * 12.0 + (8.0 if g.state in ["chute", "eject"] else 0.0), 0.8 + push * 0.5)
	var falling_one: bool = g.strike.watching and g.strike.eye != null and g.strike.eye.fuse < 0.0
	Snd.loop("whistle", -13.0 if falling_one else -60.0, 1.25 - 0.5 * clampf(g.strike.eye.age / 11.0, 0.0, 1.0) if falling_one else 1.0)
	Snd.loop("rain", -14.0 if World.DAYS[g.world.day].has("rain") else -60.0, 1.0)
	Snd.loop("warn", -13.0 if g.rockets_at_me() > 0 and g.state == "fly" else -60.0, 1.0)
	Snd.loop("pull", -13.0 if g.pull_up and g.state == "fly" and not g.player.wheels else -60.0, 1.0)
	Snd.loop("breath", -34.0 + 16.0 * smoothstep(5.0, 10.0, g.player.gee) if g.state == "fly" and g.player.gee > 5.0 else -60.0, 1.0)
	Snd.loop("tyres", -30.0 + 18.0 * clampf(g.player.speed / 80.0, 0.0, 1.0) if g.player.wheels and g.player.speed > 2.0 and not g.kit.afloat() else -60.0, 0.6 + g.player.speed / 130.0)
	Snd.loop("alarm", -19.0 if g.state == "fly" and g.hull < g.plane.hull * 0.25 else -60.0, 1.0)
	Snd.loop("seek", -26.0 if g.state == "fly" and g.choice.ready and g.lock < 1.0 else -60.0, 1.0)
	# spray when we skim the sea
	g.spray_t -= dt
	var p := g.player.position
	if g.player.visible and p.y < 34.0 and p.y > -1.0 and g.spray_t <= 0.0 and World.land(p.x, p.z) < 0.0 and not g.kit.afloat():
		g.spray_t = 0.03
		for side: float in [-1.0, 1.0]:
			g.fx.puff(Vector3(p.x, 0.5, p.z) + g.player.frame.x * side * 5.0 + g.player.frame.z * 12.0, g.player.frame.x * side * 9.0 + Vector3.UP * randf_range(5, 12), 1.4, 6.0, randf_range(0.6, 1.1), Color(0.95, 0.98, 1.0), 4, -6.0, 1.2)
	if (g.player.boost or g.shake > 0.5) and g.state == "fly":
		Snd.rumble(0.12, 0.05, 0.08)
	if g.pad.fire and not g.jammed and g.state == "fly":
		Snd.rumble(0.0, 0.28, 0.06)


## The beat of the blades and the turbines behind it. The harder they work, and the deeper it sits in its own wash, the harder they slap.
func blades(near: bool) -> void:
	var p := g.player
	var loud := -7.0 if near else (-19.0 if g.state in ["demo", "fly"] else -60.0)
	if g.beach and g.beach.post.gun:
		loud = -60.0
	var work := p.thrust
	if g.plane.has("quiet"):                          # fans in rings: air, and hardly a beat
		Snd.loop("hush", loud - 11.0 - (1.0 - p.spun) * 14.0 + work * 2.0 - (4.0 if g.view == "cockpit" else 0.0), lerpf(0.55, 1.0, p.spun) * lerpf(1.10, 0.94, p.nozzle) + work * 0.06)
		return
	var slap := clampf(p.rotor.sunk * 6.0 + maxf(p.gee - 1.2, 0.0) * 3.0, 0.0, 6.0) if p.rotor else 0.0
	var how: String = "blades_two" if g.plane.id == "cobra" else "blades"
	Snd.loop(how, loud - (1.0 - p.spun) * 16.0 + work * 3.0 + slap - (4.0 if g.view == "cockpit" else 0.0), lerpf(0.45, 1.0, p.spun) * (1.0 if p.rotor else lerpf(1.18, 1.0, p.nozzle)))
	Snd.loop("turbine", loud - 5.0 + work * 3.0 + (3.0 if g.view == "cockpit" else 0.0), lerpf(0.55, 1.0, p.spun) + work * 0.10)


# ---------------------------------------------------------------- the brake parachute

func show_drogue(dt: float) -> void:
	var p := g.player
	var on := p.para and p.wheels
	if drogue == null:
		if not on:
			return
		drogue = Models.make("chute", 0.9)
		g.add_child(drogue)
		drogue.scale = Vector3.ONE * 0.1
	var full := 0.62 if on else 0.05
	drogue.scale = drogue.scale.lerp(Vector3.ONE * full, 1.0 - exp((-5.0 if on else -9.0) * dt))
	if not on and drogue.scale.x < 0.09:
		drogue.queue_free()
		drogue = null
		return
	var back := p.att.z
	var sway := Vector3(sin(g.clock * 5.1), cos(g.clock * 3.7), 0) * 0.05
	var way := (back + Vector3.UP * (0.10 if p.speed > 20.0 else -0.25) + sway).normalized()      # the model's top points up: lay it behind us
	var at := p.position + p.att * Vector3(0, 0.6, float(g.plane.tail) * float(g.plane.size))
	var side := way.cross(Vector3.UP).normalized()
	drogue.transform = Transform3D(Basis(side, way, side.cross(way)).scaled(drogue.scale), at + way * 9.0)


# ---------------------------------------------------------------- telling the pilot, once

## A new control gets one line the first time it would help. told: what this player has read before (saved with the options).
func teach() -> void:
	var p := g.player
	if g.hint_t <= 0.0 and not p.wheels and not g.landing and not g.strike.watching and not g.spy.on:
		for q: Array in g.kit.tips():
			if air_time > float(q[1]) and not (Snd.opt.told as Dictionary).has(q[0]):
				Snd.opt.told[q[0]] = true
				if g.used.has(q[0]):                  # (he has found out by himself)
					continue
				g.hint = q[0]
				g.hint_t = 9.0
				return
	if p.rotor and not p.wheels and g.hint_t <= 0.0 and not g.landing and not g.strike.watching and not g.spy.on:
		var tips := [["blades", 3.0], ["podfire", 12.0], ["crew", 22.0], ["steady", 34.0]]
		if Snd.both():
			tips = [["bothup", 1.5], ["bothtail", 11.0], ["bothstop", 21.0], ["podfire", 31.0], ["crew", 41.0]]
		for q: Array in tips:
			if air_time > float(q[1]) and not (Snd.opt.told as Dictionary).has(q[0]) and not (q[0] == "steady" and not Snd.aims()) and not (q[0] == "podfire" and not g.pods.has()):
				Snd.opt.told[q[0]] = true
				g.used.erase(q[0])
				g.hint = q[0]
				g.hint_t = 9.0
				return
	if g.hint_t > 0.0 or p.wheels or p.rocket or p.rotor or air_time < 5.0 or g.landing or Snd.easy() or g.strike.watching or g.scoped() > 0.0 or g.spy.on:
		return
	var told: Dictionary = Snd.opt.told
	var now := ""
	if not told.has("power"):
		now = "power"
	elif p.jump and p.bare and not told.has("jump"):
		now = "jump"
	elif p.jump and not p.bare and not told.has("hop"):
		now = "hop"
	elif not told.has("flaps") and int(g.plane.flaps[0]) > 0 and air_time > 24.0 and p.gee > 3.5 and p.ias * 3.6 < float(g.plane.flaps[0]) and p.hold_now < p.gmax:
		now = "flaps"
	elif not told.has("rudder") and air_time > 45.0 and Main.by_pad and not Snd.opt.rudder and not Snd.aims():
		now = "rudder"
	if now != "":
		told[now] = true
		g.used.erase(now)
		g.hint = now
		g.hint_t = 9.0
