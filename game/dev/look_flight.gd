extends Node
## Flies each jet through standard tests without a picture and prints the numbers (tools/run.sh ... res://dev/look_flight.tscn).


func fresh(p: Dictionary, h: float, v: float, dir := Vector3.FORWARD) -> Craft:
	var c := Craft.new()
	add_child(c)
	c.set_wings(p)
	c.position = Vector3(0, h, 0)
	c.speed = v
	c.face(dir)
	return c


func _ready() -> void:
	const DT := 1.0 / 60.0
	for p: Dictionary in Planes.fleet([]):
		var out: String = p.name + ": "
		# hands off
		var c := fresh(p, 1000, p.cruise)
		for i in 1200:
			c.want = Vector2.ZERO
			c.fly(DT)
		out += "cruise %.0f m/s, drift %.0f m  | " % [c.speed, c.position.y - 1000]
		# by hand, hands off, level and banked
		c = fresh(p, 1000, p.cruise)
		c.auto = false
		for i in 60:
			c.stick = Vector2(1.0 if i < 22 else 0.0, 0)
			c.fly(DT)
		var tilt := rad_to_deg(c.bank)
		var y0 := c.position.y
		var a0 := c.ahead()
		for i in 600:
			c.stick = Vector2.ZERO
			c.fly(DT)
		out += "bank %.0f held %.0f, 10 s drift %.0f m, turned %.0f deg | " % [tilt, rad_to_deg(c.bank), c.position.y - y0, rad_to_deg(Vector2(a0.x, a0.z).angle_to(Vector2(c.ahead().x, c.ahead().z)))]
		# top speed at three heights
		for h: float in [50.0, 6000.0, 12000.0, 17000.0, 24000.0]:
			c = fresh(p, h, 280)
			c.push = 1.0
			var over := -1.0
			for i in 60 * (150 if h < 20000.0 else 320):      # (thin air: it takes its time)
				c.want = Vector2(0, clampf((h - c.position.y) * 0.002 - c.vel.y * 0.004, -0.3, 0.3))
				c.fly(DT)
				if over < 0.0 and c.mach > 1.0:
					over = i * DT
			out += "%d m: %.0f m/s M%.2f (M1 after %.0f s) | " % [h, c.speed, c.mach, over]
		print("AB ", out)
		out = "    "
		# hardest turn
		c = fresh(p, 1000, p.corner * 1.15)
		c.push = 1.0
		var worst := 0.0
		var turned := 0.0
		var was := c.ahead()
		var t9 := -1.0
		for i in 60 * 12:
			c.want = Vector2(1.0, clampf((1000 - c.position.y) * 0.003 - c.vel.y * 0.006, -0.3, 0.3))
			c.fly(DT)
			worst = maxf(worst, c.gee)
			turned += was.angle_to(c.ahead())
			was = c.ahead()
			if t9 < 0.0 and turned > PI:
				t9 = i * DT
		out += "turn: %.1f G at most, half circle in %.1f s, after 12 s %.0f m/s %.1f G height %.0f | " % [worst, t9, c.speed, c.gee, c.position.y]
		# roll
		c = fresh(p, 1000, 200)
		c.auto = false
		var r := 0.0
		for i in 60:
			c.stick = Vector2(1, 0)
			c.fly(DT)
			r += absf(c.rates.z) * DT
		out += "roll %.0f deg in 1 s | " % rad_to_deg(r)
		# straight up with everything
		c = fresh(p, 200, 280, Vector3(0, 1, -0.6).normalized())
		c.push = 1.0
		var best := 0.0
		var t12 := -1.0
		for i in 60 * 200:
			c.aim_at(Vector3(0, 0.75, -0.66), 2.0)
			c.fly(DT)
			best = maxf(best, c.position.y)
			if t12 < 0.0 and c.position.y > 12000.0:
				t12 = i * DT
		out += "climb: 12 km after %.0f s, best %.0f m | " % [t12, best]
		# speed first, then up
		c = fresh(p, 11000, 300)
		c.push = 1.0
		for i in 60 * 90:
			c.want = Vector2(0, clampf((11500 - c.position.y) * 0.002 - c.vel.y * 0.004, -0.3, 0.3))
			c.fly(DT)
		var v0 := c.mach
		best = 0.0
		for i in 60 * 120:
			c.aim_at(Vector3(0, 0.8, -0.6), 2.0)
			c.fly(DT)
			best = maxf(best, c.position.y)
		out += "zoom from M%.2f: %.0f m | " % [v0, best]
		# stall: brake and pull
		c = fresh(p, 2000, 130)
		c.auto = false
		c.brake = true
		var low := 999.0
		for i in 60 * 14:
			c.stick = Vector2(0, 1.0 if i < 400 else 0.0)
			c.brake = i < 400
			c.push = 0.0 if i < 400 else 1.0
			c.fly(DT)
			low = minf(low, c.speed)
		out += "stall: down to %.0f m/s, ends %.0f m/s at %.0f m, nose %.2f stalled %s" % [low, c.speed, c.position.y, c.ahead().y, c.stalled]
		print("AB ", out)
	get_tree().quit()
