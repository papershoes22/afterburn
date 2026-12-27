extends Node
## How the helicopters and the OSPREY fly, without a picture: hovering with nobody at the sticks, speeds, climb, ceiling, turns, stopping, sinking into
## their own wash, full real by hand, and the OSPREY from standing to flying and back (tools/run.sh 120 640 400 res://dev/look_rotors.tscn --).

const DT := 1.0 / 60.0


func fresh(id: String, h: float, v: float, how := "auto") -> Craft:
	var c := Craft.new()
	add_child(c)
	c.set_wings(Planes.find(id))
	c.position = Vector3(0, h, 0)
	c.speed = v
	c.face(Vector3.FORWARD)
	c.low = 500.0
	c.auto = how == "auto"
	c.bare = how == "full"
	c.guided = how == "aim"
	c.by_lever = how != "auto"
	c.guide = Vector3.FORWARD
	if c.rotor:
		c.rotor.ready_in_the_air()
	return c


func run(c: Craft, secs: float, each := Callable()) -> void:
	for i in int(secs * 60.0):
		if each.is_valid():
			each.call()
		c.fly(DT)


func _ready() -> void:
	for id: String in ["cobra", "heron"]:
		var p := Planes.find(id)
		print("AB %s" % p.name)
		for how: String in ["auto", "stick", "aim"]:
			var c := fresh(id, 300.0, 25.0, how)
			run(c, 25.0)
			var at := c.position
			run(c, 30.0)
			print("AB   %s, hands off from 90 km/h: stands after 25 s at %.2f m/s, height %+.1f m, wanders %.1f m in 30 s" % [how, c.speed, c.position.y - 300.0, at.distance_to(c.position)])
		var c := fresh(id, 300.0, 0.0)
		var t60 := -1.0
		for i in 60 * 60:
			c.push = 1.0
			c.fly(DT)
			if t60 < 0.0 and c.speed > float(p.rotors.fast) * 0.9:
				t60 = i * DT
		print("AB   flat out: %d km/h after a minute (90%% of the best after %.0f s), height %+.1f, nose %.0f deg, pitch %.2f" % [int(c.speed * 3.6), t60, c.position.y - 300.0, rad_to_deg(asin(-c.att.z.y)), c.rotor.pitch])
		var from := c.position
		var secs := 0.0
		c.push = 0.0
		while c.speed > 1.5 and secs < 60.0:
			c.fly(DT)
			secs += DT
		print("AB   and stops within %d m, %.0f s, height %+.1f" % [int(from.distance_to(c.position)), secs, c.position.y - 300.0])
		c = fresh(id, 300.0, 55.0)
		c.push = 0.7
		var a0 := c.rotor.ahead()
		secs = 0.0
		while c.rotor.ahead().dot(a0) > -0.99 and secs < 60.0:
			c.push = 0.7
			c.want = Vector2(1, 0)
			c.fly(DT)
			secs += DT
		print("AB   turns round in %.1f s at %d km/h, bank %.0f, height %+.1f" % [secs, int(c.speed * 3.6), rad_to_deg(c.bank), c.position.y - 300.0])
		c = fresh(id, 300.0, 0.0)
		run(c, 8.0, func() -> void: c.want = Vector2(1, 0))
		print("AB   on the spot: %.0f deg a second" % rad_to_deg(absf(c.rates.y)))
		for h: float in [50.0, 1500.0, 3000.0, 4500.0]:
			c = fresh(id, h, 0.0)
			run(c, 12.0, func() -> void: c.want = Vector2(0, 1))
			var up := c.vel.y
			c = fresh(id, h, 35.0)
			run(c, 12.0, func() -> void:
				c.want = Vector2(0, 1)
				c.push = 0.42)
			print("AB   at %d m: climbs %.1f m/s standing, %.1f m/s at %d km/h" % [int(h), up, c.vel.y, int(Vector2(c.vel.x, c.vel.z).length() * 3.6)])
		# full real: hover by hand, then the lever down: what happens
		c = fresh(id, 500.0, 0.0, "full")
		var lever := c.lever
		var hand := func() -> void:
			var tilt := atan2(c.att.x.y, c.att.y.y)
			var nose := asin(clampf(-c.att.z.y, -1.0, 1.0))
			c.stick = Vector2(clampf(tilt * 2.0 - c.vel.x * 0.05, -1, 1), clampf(-nose * 2.0 - c.vel.z * 0.05, -1, 1))
			c.rudder = clampf(c.rates.y * 1.5, -1.0, 1.0)
		run(c, 20.0, hand)
		print("AB   full real, by hand: lever %.2f, height %+.1f m, %.1f m/s, turning %.0f deg/s" % [lever, c.position.y - 500.0, c.speed, rad_to_deg(c.rates.y)])
		c.position.y = 1500.0
		c.lever = lever - 0.12
		run(c, 9.0, hand)
		var sink := c.vel.y
		var wash := c.rotor.sunk
		c.lever = 1.0
		run(c, 4.0, hand)
		print("AB   lever down by 0.12 for 9 s: %.1f m/s, in its own wash %.2f; then all of it for 4 s: %.1f m/s, wash %.2f" % [sink, wash, c.vel.y, c.rotor.sunk])
		c = fresh(id, 800.0, 40.0, "full")
		c.lever = 1.0
		run(c, 40.0, func() -> void:
			var nose := asin(clampf(-c.att.z.y, -1.0, 1.0))
			var tilt := atan2(c.att.x.y, c.att.y.y)
			c.lever = clampf(c.rotor.level_lever() - c.vel.y * 0.05, 0.0, 1.0)
			c.stick = Vector2(clampf(tilt * 2.0, -1, 1), clampf((-0.42 - nose) * 2.0, -1, 1)))
		print("AB   nose down by 24 deg, full real: %d km/h (never exceed %d), over %.2f" % [int(c.speed * 3.6), int(p.vne), c.rotor.over])
		# the ground
		c = fresh(id, 0.0, 0.0, "stick")
		c.wheels = true
		c.leg = float(p.leg) * float(p.size)
		c.position.y = c.leg
		c.rotor.ready_on_the_ground()
		secs = 0.0
		while (c.wheels or c.position.y < 20.0) and secs < 30.0:
			c.low = c.position.y - c.leg
			c.lever = 0.52 if secs < 1.0 else 1.0
			c.fly(DT)
			secs += DT
		print("AB   from cold: 20 m up after %.1f s" % secs)
		var hit := 0.0
		c.lever = 0.0
		secs = 0.0
		while c.position.y > c.leg and secs < 60.0:
			c.low = c.position.y - c.leg
			hit = c.vel.y
			c.fly(DT)
			secs += DT
		print("AB   and down again from 20 m in %.0f s, touching at %.1f m/s" % [secs, hit])
	_osprey()
	get_tree().quit()


func _osprey() -> void:
	var p := Planes.find("osprey")
	print("AB OSPREY")
	for how: String in ["stick", "aim", "full"]:
		var c := fresh("osprey", 300.0, 0.0, how)
		c.nozzle = 0.918
		c.nozzle_to = 0.918
		c.lever = 0.52
		c.rpm = 0.8
		c.thrust = 0.75
		c.vel = Vector3.ZERO
		var fly_level := func() -> void:
			var tilt := atan2(c.att.x.y, c.att.y.y)
			var nose := asin(clampf(-c.att.z.y, -1.0, 1.0))
			if how == "full":
				c.stick = Vector2(clampf(tilt * 1.5, -1, 1), clampf((clampf((300.0 - c.position.y) * 0.004 - c.vel.y * 0.02, -0.15, 0.25) - nose) * 2.0, -1, 1))
				if c.hover > 0.3:
					c.lever = clampf(c.lever + ((300.0 - c.position.y) * 0.02 - c.vel.y * 0.2) * DT * 0.5, 0.0, 1.0)
			elif how == "stick" and c.hover < 0.4:
				c.stick = Vector2(clampf(tilt * 1.5, -0.5, 0.5), clampf((300.0 - c.position.y) * 0.004 - c.vel.y * 0.02, -0.25, 0.25))
			else:
				c.stick = Vector2.ZERO
		run(c, 20.0, fly_level)
		var y0 := c.position.y
		var v0 := c.speed
		var low := 999.0
		var high := -999.0
		var line := ""
		for step: float in [0.612, 0.306, 0.0]:
			c.nozzle_to = step
			c.lever = 1.0 if step < 0.5 else 0.6
			for i in 60 * (6 if step > 0.0 else 30):
				fly_level.call()
				c.fly(DT)
				low = minf(low, c.position.y)
				high = maxf(high, c.position.y)
			line += " %d km/h" % int(c.speed * 3.6)
		var top := c.speed
		line += " | back:"
		c.lever = 0.0
		var secs := 0.0
		while c.speed > 92.0 and secs < 40.0:
			fly_level.call()
			c.fly(DT)
			secs += DT
		c.lever = 0.52
		for step: float in [0.306, 0.612, 0.918]:
			c.nozzle_to = step
			for i in 60 * 8:
				fly_level.call()
				c.fly(DT)
				low = minf(low, c.position.y)
				high = maxf(high, c.position.y)
			line += " %d" % int(c.speed * 3.6)
		run(c, 15.0, fly_level)
		print("AB   %s: stood at %.1f m/s, %+.1f m |%s | then %.1f m/s; height from %.0f to %.0f (began at 300), top %d km/h" % [how, v0, y0 - 300.0, line, c.speed, low, high, int(top * 3.6)])
	var c := fresh("osprey", 300.0, 0.0, "auto")
	c.nozzle = 0.918
	c.nozzle_to = 0.918
	c.vel = Vector3.ZERO
	run(c, 12.0)
	print("AB   simple, standing: %.1f m/s, %+.1f m, stall as a plane %d km/h, of %d legal" % [c.speed, c.position.y - 300.0, int(c.stall_speed() * 3.6), int(p.vne)])
