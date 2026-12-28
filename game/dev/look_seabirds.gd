extends Node
## How the two propeller planes with torpedoes turn, start and stop, beside two jets, without a picture: tools/run.sh ... res://dev/look_seabirds.tscn [-- --only cormorant,swift]
## Turns: from 1.15 times its corner speed, everything it has, level. radius and rate: the tightest and quickest moment, and what is left after 20 s.

const DT := 1.0 / 60.0


func fresh(p: Dictionary, h: float, v: float) -> Craft:
	var c := Craft.new()
	add_child(c)
	c.set_wings(p)
	c.leg = float(p.leg) * float(p.size)
	c.position = Vector3(0, h, 0)
	c.speed = v
	c.face(Vector3.FORWARD)
	return c


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var who: String = a[a.find("--only") + 1] if a.has("--only") else "cormorant,puffin,swift,harpy,merlin,shrike"
	for id in who.split(","):
		var p := Planes.find(id)
		_turns(p)
		_starts(p)
		_stalls(p)
	get_tree().quit()


func _turns(p: Dictionary) -> void:
	var c := fresh(p, 600, float(p.corner) * 1.15)
	c.push = 1.0
	var was := Vector2(c.vel.x, c.vel.z)
	var tight := 1e9
	var quick := 0.0
	var turned := 0.0
	var half := -1.0
	var whole := -1.0
	var last := [0.0, 0.0, 0.0]
	for i in 60 * 24:
		c.want = Vector2(1.0, clampf((600 - c.position.y) * 0.003 - c.vel.y * 0.006, -0.3, 0.3))
		c.fly(DT)
		var v := Vector2(c.vel.x, c.vel.z)
		var rate := absf(was.angle_to(v)) / DT
		was = v
		turned += rate * DT
		if half < 0.0 and turned > PI:
			half = i * DT
		if whole < 0.0 and turned > TAU:
			whole = i * DT
		if i > 40:
			quick = maxf(quick, rate)
			tight = minf(tight, v.length() / maxf(rate, 0.001))
		if i > 60 * 20:
			last = [v.length() / maxf(rate, 0.001), rate, v.length()]
	print("AB %-10s turn: half circle %.1f s, whole %.1f s | tightest %.0f m, quickest %.0f deg/s | after 24 s: %.0f m, %.0f deg/s at %.0f km/h, %.1f G, height %.0f" % [p.name, half, whole, tight, rad_to_deg(quick), last[0], rad_to_deg(last[1]), last[2] * 3.6, c.gee, c.position.y])
	c.queue_free()


## Assisted: pulled up with the engine idling until it is too slow to fly, then hands off and full throttle. How long, and how much height, until it flies again?
func _stalls(p: Dictionary) -> void:
	var out: Array[String] = []
	for hard: float in [0.3, 0.6]:
		var c := fresh(p, 1500, float(p.cruise) * 0.8)
		c.auto = false
		c.by_lever = true
		var secs := 0.0
		while secs < 60.0 and not c.stalled:
			c.lever = 0.0
			c.stick = Vector2(0, hard)
			c.fly(DT)
			secs += DT
		var top := c.position.y
		var low := top
		var back := -1.0
		for i in 60 * 40:
			c.lever = 1.0
			c.stick = Vector2.ZERO
			c.fly(DT)
			low = minf(low, c.position.y)
			if back < 0.0 and not c.stalled and c.speed > c.stall_speed() * 1.3:
				back = i * DT
		out.append("stick %.0f%%: too slow after %.0f s, flies again %.0f s later, %.0f m lower" % [hard * 100.0, secs, back, top - low])
		c.queue_free()
	print("AB %-10s stall: %s" % [p.name, " | ".join(out)])


func _starts(p: Dictionary) -> void:
	var c := fresh(p, 0.0, 0.0)
	c.wheels = true
	c.gear_out = true
	c.gear = 1.0
	c.notch = 2
	c.flap = 0.6
	c.auto = false
	c.by_lever = true
	c.ground = 0.0
	var secs := 0.0
	while c.wheels and secs < 60.0:
		c.lever = 1.1
		c.stick = Vector2(0, 1.0 if c.speed > c.off_at else 0.0)
		c.fly(DT)
		secs += DT
	var off := -c.position.z
	var at := c.speed
	for i in 60 * 8:
		c.stick = Vector2(0, 0.12 if c.vel.y < 6.0 else 0.0)
		c.fly(DT)
	var up := c.position.y
	c.queue_free()
	c = fresh(p, 0.0, 0.0)
	c.notch = 3
	c.flap = 1.0
	c.gear_out = true
	c.gear = 1.0
	var slowest := c.stall_speed()
	c.wheels = true
	c.speed = slowest * 1.25
	c.face(Vector3.FORWARD)
	c.brake = true
	c.auto = false
	c.by_lever = true
	secs = 0.0
	while c.speed > 0.5 and secs < 60.0:
		c.lever = 0.0
		c.fly(DT)
		secs += DT
	print("AB %-10s start: off after %.0f m at %.0f km/h, %.0f m high 8 s later | stalls at %.0f km/h with landing flaps, stops in %.0f m from 1.25 times that" % [p.name, off, at * 3.6, up, slowest * 3.6, -c.position.z])
	c.queue_free()
