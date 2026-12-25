extends Node
## Full real, hands off: a kick on the rudder and a jerk on the stick. Does it calm down by itself? (look_kick.tscn)


func _ready() -> void:
	const DT := 1.0 / 60.0
	for p: Dictionary in Planes.fleet([]):
		var out: String = p.name + ": "
		for v: float in [75.0, float(p.cruise)]:
			var c := Craft.new()
			add_child(c)
			c.set_wings(p)
			c.position = Vector3(0, 1500, 0)
			c.speed = v
			c.face(Vector3.FORWARD)
			c.auto = false
			c.bare = true
			c.by_lever = true
			if v < 100.0:
				c.flap = 1.0
				c.notch = 3
			c.lever = c.lever_for(v)
			c.rpm = c.lever
			c.trim_level()
			var peaks := ""
			var top := 0.0
			var pitch := 0.0
			for i in 60 * 24:
				c.rudder = 1.0 if i < 45 else 0.0
				c.stick = Vector2(0, 0.35 if i > 60 * 12 and i < 60 * 12 + 25 else 0.0)
				c.fly(DT)
				if i > 45:
					top = maxf(top, absf(rad_to_deg(c.slip)))
				if i % 120 == 119:
					peaks += "%.1f/%.0f " % [top, rad_to_deg(c.bank)]
					top = 0.0
				if i > 60 * 13:
					pitch = maxf(pitch, absf(c.gee - 1.0))
			out += "%.0f m/s: slip/bank every 2 s %s| " % [v, peaks]
		print("AB ", out)
	get_tree().quit()
