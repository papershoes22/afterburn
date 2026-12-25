extends Node
## What the levers do, plane by plane, without a picture: throttle, flaps, trim, full real, spins, the jump jet. Prints numbers
## (tools/run.sh 120 640 400 res://dev/look_hands.tscn --).

const DT := 1.0 / 60.0


func fresh(p: Dictionary, h: float, v: float, full := false, dir := Vector3.FORWARD) -> Craft:
	var c := Craft.new()
	add_child(c)
	c.set_wings(p)
	c.position = Vector3(0, h, 0)
	c.speed = v
	c.face(dir)
	c.auto = false
	c.bare = full
	c.by_lever = true
	c.lever = c.lever_for(v)
	c.rpm = c.lever
	c.trim_level()
	return c


## Holds the height with the stick, the way a pilot would.
func level(c: Craft, h: float) -> void:
	var up := clampf((h - c.position.y) * 0.01 - c.vel.y * 0.03, -0.25, 0.25)
	c.stick = Vector2(clampf(atan2(c.att.x.y, c.att.y.y) * 1.5, -0.5, 0.5), up)


func _ready() -> void:
	for p: Dictionary in Planes.fleet([]):
		var out: String = p.name + ": level at "
		for l: float in [0.3, 0.5, 0.7, 1.0, 1.1]:
			var c := fresh(p, 300, p.cruise)
			c.lever = l if p.get("burner", true) else minf(l, 1.0)
			for i in 60 * 70:
				level(c, 300)
				c.fly(DT)
			out += "%d%% %.0f m/s  " % [int(l * 100), c.speed]
		var c := fresh(p, 300, p.cruise)
		c.lever = 0.0
		c.rpm = 0.0
		c.lever = 1.0
		var t := 0.0
		while c.rpm < 0.95 and t < 20.0:
			c.fly(DT)
			t += DT
		out += "| idle to full in %.1f s | flies down to " % t
		c = fresh(p, 0, 100)
		for n in 4:
			c.flap = Craft.NOTCH[n]
			out += "%.0f " % (c.stall_speed() * 3.6)
		out += "km/h"
		print("AB ", out)
		out = "    "
		# full real, trimmed, hands off for a minute
		c = fresh(p, 1500, p.cruise, true)
		var lo := 9999.0
		var hi := 0.0
		for i in 60 * 60:
			c.stick = Vector2.ZERO
			c.fly(DT)
			lo = minf(lo, c.position.y)
			hi = maxf(hi, c.position.y)
		out += "hands off 60 s: %.0f..%.0f m, %.0f m/s, bank %.0f | " % [lo, hi, c.speed, rad_to_deg(c.bank)]
		c = fresh(p, 1500, p.cruise, true)
		c.lever = 1.0
		for i in 60 * 12:
			c.fly(DT)
		out += "full power 12 s: %.0f m/s, climbing %.0f, %.1f G | " % [c.speed, c.vel.y, c.gee]
		c = fresh(p, 1500, p.cruise, true)
		c.trim.x += 0.10
		var most := 0.0
		for i in 60 * 6:
			c.fly(DT)
			most = maxf(most, c.gee)
		out += "trim +10: %.1f G | " % most
		# pull as hard as it goes, fast
		c = fresh(p, 1500, minf(300.0, p.top), true)
		most = 0.0
		for i in 40:
			c.stick = Vector2(0, 1)
			c.fly(DT)
			most = maxf(most, c.gee)
		out += "full stick at 300: %.1f G of %.1f | " % [most, p.gmax]
		print("AB ", out)
		out = "    "
		# a spin and out of it
		c = fresh(p, 4000, c.stall_speed() * 1.7, true)
		c.lever = 0.0
		var y0 := 0.0
		for i in 60 * 7:
			c.stick = Vector2(0, 1)
			c.fly(DT)
			if i == 60 * 3:
				y0 = c.position.y
		out += "stick back 7 s: stalled %s, spin %.2f, turning %.1f rad/s, fell %.0f m | " % [c.stalled, c.drop_side, c.rates.length(), y0 - c.position.y]
		var way := signf(c.drop_side)
		t = 0.0
		y0 = c.position.y
		while (c.drop_side != 0.0 or c.stalled) and t < 25.0:
			c.stick = Vector2(0, -0.3)
			c.rudder = way
			c.lever = 1.0
			c.fly(DT)
			t += DT
		out += "out of it in %.1f s and %.0f m | " % [t, y0 - c.position.y]
		c = fresh(p, 9000, 230.0)
		c.lever = 1.1 if p.get("burner", true) else 1.0
		c.auto = true
		most = 0.0
		for i in 60 * 40:
			c.aim_at(Vector3(0, -0.75 if c.position.y > 3000.0 else 0.0, -0.66), 2.0)
			c.fly(DT)
			most = maxf(most, c.mach)
		out += "dive: M%.2f | " % most
		c = fresh(p, 1500, p.cruise)
		var a0 := c.ahead()
		for i in 60 * 5:
			c.rudder = 1.0
			c.fly(DT)
		out += "rudder 5 s: nose %.0f deg off, turned %.0f deg, bank %.0f | " % [rad_to_deg(c.slip), rad_to_deg(Vector2(a0.x, a0.z).angle_to(Vector2(c.vel.x, c.vel.z))), rad_to_deg(c.bank)]
		# the flaps in a slow turn
		for n in 2:
			c = fresh(p, 1500, float(p.corner) * 0.72)
			c.lever = 1.1 if p.get("burner", true) else 1.0
			c.notch = n
			c.flap = Craft.NOTCH[n]
			c.auto = true
			var was := c.ahead()
			var turned := 0.0
			t = 0.0
			while turned < PI and t < 30.0:
				c.want = Vector2(1.0, clampf((1500 - c.position.y) * 0.003 - c.vel.y * 0.006, -0.3, 0.3))
				c.fly(DT)
				turned += was.angle_to(c.ahead())
				was = c.ahead()
				t += DT
			out += "half circle, flaps %s: %.1f s, ends at %.0f m/s | " % [["up", "combat"][n], t, c.speed]
		print("AB ", out)
	_jump()
	get_tree().quit()


func _jump() -> void:
	var p := Planes.find("kingfisher")
	for full: bool in [false, true]:
		var c := fresh(p, 0, 0, full)
		c.leg = 4.0
		c.position.y = 4.0
		c.wheels = true
		c.gear_out = true
		c.gear = 1.0
		c.nozzle_to = 0.918
		c.nozzle = 0.918
		c.lever = 0.0
		c.rpm = 0.0
		c.low = 0.0
		var t := 0.0
		var up := -1.0
		for i in 60 * 12:
			c.lever = minf(c.lever + DT * 0.5, 0.95)
			c.fly(DT)
			c.low = c.position.y - c.leg
			t += DT
			if up < 0.0 and not c.wheels:
				up = t
		print("AB jump jet, full %s: off the ground after %.1f s, after 12 s %.0f m up, climbing %.1f m/s, moved %.0f m, nose %.0f deg, bank %.0f, thrust %.2f" % [full, up, c.position.y, c.vel.y, Vector2(c.position.x, c.position.z).length(), rad_to_deg(asin(c.ahead().y)), rad_to_deg(c.bank), c.thrust])
		if full:
			continue
		c.lever = 0.55
		for i in 60 * 6:
			c.fly(DT)
		var at := c.position
		for i in 60 * 20:
			c.fly(DT)
		print("AB   lever in the middle for 20 s: moved %.1f m, height %+.1f m, %.1f m/s, stalled %s, hover %.2f" % [Vector2(c.position.x - at.x, c.position.z - at.z).length(), c.position.y - at.y, c.speed, c.stalled, c.hover])
		var f := c.ahead()
		for i in 60 * 4:
			c.stick = Vector2(1, 0)
			c.fly(DT)
		c.stick = Vector2.ZERO
		print("AB   stick right 4 s: turned %.0f deg, %.1f m/s, height %+.1f" % [rad_to_deg(f.angle_to(c.ahead())), c.speed, c.position.y - at.y])
		var y := c.position.y
		c.gear_out = false
		c.lever = 1.0
		for n in [0.612, 0.306, 0.0]:
			c.nozzle_to = n
			for i in 60 * 4:
				c.fly(DT)
			print("AB   nozzles %.0f deg for 4 s: %.0f m/s, height %+.0f, climbing %.1f, nose %.0f" % [rad_to_deg(n * Craft.NOZZLE), c.speed, c.position.y - y, c.vel.y, rad_to_deg(asin(c.ahead().y))])
		c = fresh(p, 400, 180)
		c.lever = 0.55
		c.nozzle_to = 0.918
		t = 0.0
		var low := 999.0
		var high := 0.0
		while c.speed > 6.0 and t < 90.0:
			c.fly(DT)
			t += DT
			low = minf(low, c.position.y)
			high = maxf(high, c.position.y)
		print("AB   from 180 m/s, nozzles down: standing after %.0f s and %.0f m, height between %.0f and %.0f" % [t, absf(c.position.z), low, high])
		c.lever = 0.0
		c.gear_out = true
		var most := 0.0
		c.low = 60.0
		c.leg = c.position.y - 60.0
		var floor_y := c.leg
		while c.position.y > floor_y and t < 200.0:
			c.low = c.position.y - floor_y
			c.fly(DT)
			t += DT
			most = c.vel.y
		print("AB   lever back: down on the ground after %.0f s at %.1f m/s" % [t, most])
