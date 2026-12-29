extends Kit
## THE X-37B, the small shuttle. Nobody is aboard: it is flown from a desk at Haven. TRIDENT carries it up (trident.gd), it lets go of the rocket, opens its
## back, leaves something up there, goes once round the Earth, brakes, comes down glowing and lands without an engine. The steps of its sortie: {"k": ...}.
## The last twenty kilometers it is an ordinary glider (craft.gd: rocket, a rocket whose tanks are empty). Everything before that is worked out here: the
## real way back takes an hour and half a world, this one three minutes and as much ground as the map has room for.

# ---- once round the Earth
const ROUND_S := 5400.0           # seconds
const ROUND_KM := 40000.0
const QUICK := 60.0               # so many times as fast, while he lets the time run
const V := 7650.0                 # m/s up there ...
const SHOWN := [2200.0, 10000.0]  # ... and so fast the ground really passes under it, as ever and with the time running: the numbers of the map go no further
const FROM := -500000.0           # where on the map it begins (metres east of the middle of the numbers: there they are finest)
const FLY_UP := 420.0             # so far off their satellite is when it comes in sight
const NEAR := 36.0                # so near one sees everything on it ...
const SLOW := 2.6                 # ... as long as one doesn't fly past (m/s)
const PICTURES := 3
const WAITS := 320.0              # seconds until theirs goes its own way
const PUSH := [7.0, 2.4]           # m/s in a second, far from it and near it: what its engine gives there
# ---- the engine, against the way it flies
const BRAKE_AT := 13800.0         # km before Haven
const BURN_S := 8.0               # so long it has to burn
const LONG := 9000.0              # km: an engine that has not burned at all lands it so much further on
const ON_IT := 150.0              # km: that is on Haven
const REACH := 700.0              # km: so much the way down can still make good
# ---- the way down: rows of numbers over the speed
const FAST := 7650.0              # from here (m/s) ...
const LOW := 650.0                # ... to here, where it is a glider
const ROWS := 140
const THIN_S := 8.0               # seconds until the air is there
const NOSE := 40.0                # degrees: belly first ...
const NOSE_END := -7.0            # ... and at the end, when it lies in the wind like a plane
const TURNS := [6700.0, 2600.0]   # between these the wide turns
const SPARE := 400.0              # km it has too many for those turns
const HOT := 1600.0               # C: from here on the skin gives way
const EDGE := 10.0                # km too high or too low: the edge of the scope
const RING := 0.34
const LEAN := 90.0                # degrees: its edge to the sides
const MISSED := 110.0             # km: more than that at the end, and Haven is out of reach
const SILENT := [7100.0, 3300.0]  # no radio between these (m/s)
# ---- the glider
const FINAL := 9000.0             # metres before the runway where the last, straight way in begins
const ROUND_R := 3600.0           # the bend before it
const STRAIGHT := 30000.0         # and the straight before that
const HANDED_OVER := "down"       # the camera of the way down, while the picture goes over to that of a plane
## The light, by how high the sun stands (degrees): between the days of world.gd one that has no name, and the moment before the moon takes over.
const EMBER := {"sun_col": Color(0.80, 0.36, 0.20), "amb": Color(0.20, 0.20, 0.33), "top": Color(0.03, 0.05, 0.16), "mid": Color(0.16, 0.13, 0.28), "hor": Color(1.0, 0.50, 0.30), "fog": 5400.0, "night": 0.15}
const DARK := {"sun_col": Color(0.02, 0.02, 0.03), "amb": Color(0.13, 0.15, 0.25), "top": Color(0.02, 0.03, 0.10), "mid": Color(0.05, 0.07, 0.18), "hor": Color(0.22, 0.18, 0.34), "fog": 5200.0, "night": 0.49}

static var far_of := PackedFloat32Array()      # what is still ahead at this speed: kilometers of the real way (to_go) ...
static var map_of := PackedFloat32Array()      # ... and of the map

var act := ""                     # "" ride orbit brake down glide
var t := 0.0
var hand := Vector2.ZERO          # what he holds
var asked := false                # he holds the engine's button, and there is nothing it could do
var pushed := false               # the button, just pressed
var hang: Node3D                  # what flies beside it
var stage: Node3D                 # the rocket's last piece,
var stage_fire: Trident.Stick
var stage_at := Vector3.ZERO      # (all these count from `mid`: far out on the map its numbers know no steps smaller than three centimeters)
var stage_v := Vector3.ZERO
var held := false                 # still fixed to it?
var cargo: Node3D                 # what lies in the bay, or has left it
var cells: Array[Node3D] = []
var cargo_at := Vector3.ZERO
var cargo_v := Vector3.ZERO
var gone_t := -1.0                # seconds since it left
var spy: Node3D                   # theirs
var spy_at := Vector3.ZERO
var spy_t := 0.0
var pictures := 0
var still_t := 0.0
var brought := false              # what we brought is for that one: a little engine to push it down
var caught := -1.0                # seconds since it has taken hold
var open := false                 # the bay
var sail := 0.0
var mid := Vector3.ZERO           # where it would be if nobody had touched the small jets,
var off := Vector3.ZERO           # how far beside that it is,
var drift := Vector3.ZERO         # and how fast
var goal := Basis.IDENTITY        # how the computer wants it to lie
var spun := Vector2.ZERO
var puff_t := 0.0
var crackle_t := 0.0
var at := 0.0                     # how much of the way round is done (1 = over Haven again)
var pace := 1.0                   # how fast the time runs
var quick := false
var rounds := 0
var burnt := 0.0                  # the braking engine: how much of its time it has burned
var burns := false
var miss_from := 0.0
var idle_t := 0.0
var v := FAST
var to_go := 0.0                  # km to where the glider takes over
var beside := 0.0                 # km to the side of the straight way
var dev := 0.0                    # km higher (or lower) than it should be
var ask := Vector2.ZERO           # what the ring asks for: lean (degrees), dev
var tilt := NOSE
var lean := 0.0
var course := 0.0                 # radians off the straight way: to the right
var way := 1.0
var skin := -60.0
var hottest := -60.0
var hot_t := 0.0
var good := 0.0
var all := 0.0
var path := PackedVector3Array()  # the gates to the last straight way in
var ahead_of := 0                 # the next one
var touched := 0.0
var home := false
var stop_t := 0.0
var sent := false                 # what it was sent up for is done
var sooty := 0.0


# ---------------------------------------------------------------- what the game asks

func tricky() -> bool:
	return act in ["orbit", "brake", "down", "glide"]


func holds() -> bool:
	return act in ["orbit", "brake", "down"]


func panel() -> bool:
	return act != ""


func whole() -> bool:
	return true


## The bay. Nobody opens it in the wind.
func trick(_held: bool) -> void:
	if act == "glide":
		g.hands.say("THE BAY STAYS SHUT", Pix.DIM)
		return
	if not open and act == "down":
		g.hands.say("NOT IN THIS HEAT", Pix.RED)
		return
	open = not open
	g.used["kit_x37b_bay"] = true
	Snd.play("flaps", -6.0, 0.7 if open else 0.8)
	g.hands.say("THE BAY OPENS" if open else "THE BAY CLOSES", Pix.PAPER)


func stick(s: Vector2) -> Vector2:
	if not holds():
		return s
	hand = s.limit_length(1.0)
	pushed = g.pad.rocket                             # (the story asks for it in the next moment: step)
	g.pad.rocket = false
	if g.pad.roll:
		g.pad.roll = false
		_time_key()
	return Vector2.ZERO


func trigger(_dt: float) -> bool:
	return true


func release() -> bool:
	return true


## The button that does everything here: held, or the throttle.
func _presses() -> bool:
	return g.pad.release or float(g.pad.more) > 0.5


## The engine, there and back: the throttle, and the trigger as well (there is no gun out here, and whoever looks for an engine tries that one, too).
func _push() -> float:
	return maxf(float(g.pad.more), 1.0 if g.pad.fire else 0.0) - float(g.pad.less)


func flies(dt: float) -> bool:
	if act == "glide" and float(g.pad.less) > 0.3:    # (no engine: less of it can only mean the brakes)
		g.player.brake = true
	if not holds():
		return false
	t += dt
	var p := g.player
	match act:
		"down": _down(dt)
		_: _orbit(dt)
	p.frame = Basis.looking_at(-p.att.z, Vector3.UP if absf(p.att.z.y) < 0.98 else Vector3.BACK)
	p.bank = 0.0
	p.mach = p.speed / Craft.sound(p.position.y)
	p.steer = p.steer.lerp(hand, 1.0 - exp(-8.0 * dt))
	g.mach_was = p.mach
	return true


## The sun goes round it, and with it the light on everything.
func _light() -> void:
	var a := deg_to_rad(13.0) + TAU * at
	var side := deg_to_rad(95.0)                      # (where it stands at dawn over Haven: world.gd)
	var sun := Vector3(sin(side), 0, -cos(side)) * cos(a) + Vector3.UP * sin(a)
	var high := rad_to_deg(asin(clampf(sun.y, -1.0, 1.0)))
	var low: Dictionary = World.DAYS.dawn if cos(a) > 0.0 else World.DAYS.sunset
	var keys := [[-90.0, World.DAYS.night], [-28.0, World.DAYS.night], [-19.0, DARK], [-8.0, EMBER], [13.0, low], [45.0, World.DAYS.noon], [91.0, World.DAYS.noon]]
	for i in keys.size() - 1:
		if high < float(keys[i + 1][0]):
			if high < -19.0:                          # the moon's turn
				var m: Array = World.DAYS.night.sun
				sun = Vector3(sin(deg_to_rad(m[0])) * cos(deg_to_rad(m[1])), sin(deg_to_rad(m[1])), -cos(deg_to_rad(m[0])) * cos(deg_to_rad(m[1])))
			g.world.between(keys[i][1], keys[i + 1][1], inverse_lerp(float(keys[i][0]), float(keys[i + 1][0]), high), sun)
			return


## Everything beside it, and the panel towards the sun on its back.
func always(dt: float) -> void:
	var p := g.player
	if not is_instance_valid(p) or not is_instance_valid(p.body):
		return
	if holds() and g.state == "fly":
		p.doors = move_toward(p.doors, 1.0 if open or sail > 0.05 else 0.0, dt * 0.32)
	if act == "orbit" and is_instance_valid(cargo) and gone_t < 0.0:
		cargo.visible = p.doors > 0.08                # (it lies deeper than the doors are thick)
	sail = move_toward(sail, 1.0 if open and p.doors > 0.95 and holds() else 0.0, dt * 0.30)
	for m: Dictionary in p.moving:
		if m.kind == "sail":
			var k := smoothstep(0.0, 1.0, sail)
			var n: MeshInstance3D = m.node
			n.visible = sail > 0.01
			var b := Basis.from_scale(Vector3(1.0, 1.0, maxf(k, 0.03)))
			n.transform = Transform3D(b, (m.at as Vector3) - b * (m.at as Vector3) + Vector3.DOWN * 0.75 * (1.0 - minf(k * 3.0, 1.0)))
	if holds() or act == "ride":
		_beside(dt)


# ---------------------------------------------------------------- the story

func step(s: Dictionary) -> bool:
	match String(s.k):
		"ride":                                       # it stands on TRIDENT: from here on that has the sticks (trident.gd)
			act = "ride"
			g.trident.rides = true
			open = false
		"orbit": _start_orbit()
		"off":                                        # let go of the rocket
			if held and (pushed or g.step_t > 16.0):
				_let_go()
			return not held
		"open": return g.player.doors > 0.95 and open
		"drop":                                       # he lets go of what he has brought, or it goes by itself after a while
			_shut_in()
			if gone_t < 0.0 and g.player.doors > 0.9 and (pushed or g.step_t > 30.0):
				_leave_it(false)
			return gone_t > 5.0
		"until":                                      # so much of the way round
			if at >= float(s.at):
				quick = false
				return true
			return false
		"meet":                                       # theirs comes in sight
			_meet()
		"look":                                       # pictures of it, or it is gone again
			if pictures < PICTURES and spy_t < WAITS:
				return false
			g.say("kh" if pictures >= PICTURES else "kr")
		"bring":                                      # our little engine on to it, and down it goes
			_shut_in()
			if not brought and gone_t < 0.0 and pushed and g.player.doors > 0.9:
				if _by_it():
					_leave_it(true)
				else:
					g.hands.say("NEARER FIRST, AND SLOWER", Pix.GOLD)
					Snd.play("empty", -8.0)
			return brought and gone_t > 11.0 or spy_t > WAITS + 100.0
		"far": return g.step_t > 3.0 and _far_from_it(s.get("secs", 4.0))
		"shut":
			return g.player.doors < 0.02 and not open
		"turn":                                       # tail first
			act = "brake"
			quick = false
			burnt = 0.0
			burns = false
			idle_t = 0.0
			g.used.erase("kit_x37b_brake")
		"brake": return burnt >= 1.0 or burnt > 0.0 and idle_t > 2.5
		"fire": _start_down(miss())
		"through": return v < SILENT[1]
		"glide": return act == "glide"
		"home": return _is_home()
	return true


## He wants to let something go, and the bay is shut.
func _shut_in() -> void:
	if pushed and gone_t < 0.0 and g.player.doors < 0.9:
		g.hands.say("THE BAY OPENS" if open else "THE BAY IS SHUT.  %s" % _key("seat"), Pix.GOLD)
		Snd.play("empty", -8.0)


func _on_to(what: String) -> void:
	for i in g.steps.size():
		if (g.steps[i] as Dictionary).get("k", "") == what:
			g.step_i = i
			g.step_t = 0.0
			return


## The same part once more. (While TRIDENT carries it, that one begins again: trident.gd.)
func again() -> void:
	if act == "" or act == "ride":
		return
	g.radio.clear()
	g.feed.clear()
	g.landing = false
	g.safe = 0.0
	g.set_view("chase")
	open = false
	match act:
		"glide":
			_on_to("glide")
			_start_glide(true)
		"down", "brake":                              # ... from before the engine
			_start_orbit()
			held = false
			stage.visible = false
			gone_t = 99.0
			if is_instance_valid(cargo):
				cargo.queue_free()
			at = 1.0 - (BRAKE_AT + 2600.0) / ROUND_KM
			_on_to("turn")
		_:
			_on_to("orbit")
	g.say_feed("ONCE MORE.  %d LEFT AFTER THIS" % (g.jets - 1) if g.jets > 1 else "THE LAST ONE", Pix.BLUE if g.jets > 1 else Pix.RED)


func loss(last: bool) -> String:
	return "kz" if last else "ky"


## A new one, or this one comes from the hangar.
func fresh() -> void:
	skin = -60.0
	hot_t = 0.0


func away() -> void:
	g.xplane.fire = 0.0


# ---------------------------------------------------------------- up there

func _start_orbit() -> void:
	if g.trident.rides:
		g.trident.done()
	if is_instance_valid(hang):
		hang.queue_free()
	hang = Node3D.new()
	add_child(hang)
	act = "orbit"
	t = 0.0
	at = 0.035
	pace = 1.0
	quick = false
	rounds = 0
	open = false
	held = true
	off = Vector3.ZERO
	drift = Vector3.ZERO
	stage_v = Vector3.ZERO
	gone_t = -1.0
	spy = null
	pictures = 0
	brought = false
	caught = -1.0
	sent = false
	burnt = 0.0
	g.cut = 1.0
	g.set_view("chase")
	for k: String in ["mach1", "high1", "high2"]:     # (nobody has to be told about ten thousand meters here)
		g.used[k] = true
	for k: String in ["kit_x37b_off", "kit_x37b_bay", "kit_x37b_drop", "kit_x37b_time", "kit_x37b_jets", "kit_x37b_brake"]:
		g.used.erase(k)
	mid = Vector3(FROM, Trident.ORBIT, g.field.z)
	var p := g.player
	p.wheels = false
	p.gear_out = false
	p.gear = 0.0
	p.fuel = 0.0
	p.lit = 0
	p.doors = 0.0
	goal = Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	p.att = goal
	stage = Models.make("x37b_stage", 1.0, 0.0)
	hang.add_child(stage)
	stage_fire = Trident.Stick.new("", false)         # (only its fire)
	stage_fire.position.z = -11.6
	stage.add_child(stage_fire)
	if is_instance_valid(cargo):
		cargo.queue_free()
	cargo = Node3D.new()
	p.body.add_child(cargo)
	cargo.position = Vector3(0, 0.76, -0.55)
	cargo.add_child(Models.make("x37b_sat", 1.0, 0.0))
	cells.clear()
	for s: float in [-1.0, 1.0]:
		var c := Models.make("x37b_cell", 1.0, 0.0)
		c.position.x = 0.30 * s
		c.rotation.z = 0.0 if s > 0.0 else PI
		c.scale.x = 0.02
		c.visible = false
		cargo.add_child(c)
		cells.append(c)
	_put()


func _put() -> void:
	var p := g.player
	p.position = mid + off
	p.vel = Vector3.RIGHT * float(SHOWN[0]) + drift
	p.speed = V
	p.gee = 0.0
	p.ias = 0.0
	p.rates = Vector3.ZERO


## The rocket's last piece stays behind.
func _let_go() -> void:
	held = false
	g.used["kit_x37b_off"] = true
	stage_at = off + g.player.att.z * 6.9
	stage_v = Vector3.LEFT * 1.6
	Snd.play("release", 1.0, 0.6)
	Snd.play("clunk", 0.0, 0.7)
	Snd.rumble(0.8, 0.5, 0.3)
	g.shake = maxf(g.shake, 0.4)
	g.score += 500
	for i in 10:
		g.fx.puff(stage.global_position + Fx.anywhere() * 1.5, g.player.vel + Fx.anywhere() * 5.0, 0.5, 3.0, 0.8, Color(0.95, 0.97, 1.0), 0, 0.0, 0.0)


func _time_key() -> void:
	if act != "orbit" or held or is_instance_valid(spy) and not _far_from_it(0.0):
		return
	quick = not quick
	g.used["kit_x37b_time"] = true
	g.hands.say("TIME x%d" % int(QUICK) if quick else "TIME AS USUAL", Pix.PAPER)
	Snd.play("tick", -4.0)


func _orbit(dt: float) -> void:
	var p := g.player
	var to := QUICK if quick else 1.0
	if act == "brake":                                # the computer lets the time run, and slows it down in time
		to = clampf(absf(miss()) / 80.0, 2.0, QUICK) if burnt <= 0.0 else 1.0
	pace = lerpf(pace, to, 1.0 - exp(-2.5 * dt))
	at += dt * pace / ROUND_S
	if act == "brake" and burnt <= 0.0 and miss() > REACH + 500.0:
		at -= 1.0                                     # nobody lit it: once more round
		rounds += 1
		g.say("kn")
		g.say_feed("TOO LATE.  ONCE MORE ROUND", Pix.GOLD)
	mid.x += lerpf(SHOWN[0], SHOWN[1], (pace - 1.0) / (QUICK - 1.0)) * dt
	_light()
	if act == "brake":
		_brake(dt)
	elif is_instance_valid(spy) and spy_t < 900.0 and not _far_from_it(0.0):
		_small_jets(dt)
	else:
		_turn_it(dt)
	off += drift * dt
	_put()
	p.vel.x = lerpf(SHOWN[0], SHOWN[1], (pace - 1.0) / (QUICK - 1.0)) + drift.x
	p.att = p.att.orthonormalized()


## Nothing near: the stick turns it, to look about. Let go, and a computer lays it straight again. (Full real: it stays as it is.)
func _turn_it(dt: float) -> void:
	_remind()
	drift = drift.lerp(Vector3.ZERO, 1.0 - exp(-0.6 * dt))
	var p := g.player
	var ask_for := hand * Vector2(0.7, 0.5) if not held else Vector2.ZERO
	if Snd.full():
		spun = (spun + ask_for * dt * 0.8).limit_length(0.8)
	else:
		spun = spun.lerp(ask_for, 1.0 - exp(-2.2 * dt))
	if ask_for.length() > 0.2:
		_puffs(p.att.y * signf(ask_for.y) if absf(ask_for.y) > absf(ask_for.x) else p.att.x * signf(ask_for.x), dt, true)
	p.att = p.att * Basis(Vector3.BACK, -spun.x * dt) * Basis(Vector3.RIGHT, spun.y * dt)
	if spun.length() < 0.05 and not Snd.full():
		p.att = Basis(p.att.orthonormalized().get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), 1.0 - exp(-0.5 * dt)))


## Something near: the nose stays on it, the stick moves the shuttle to the sides, up and down, the throttle there and back. A computer stops it when he
## lets go. (Full real: nobody does.)
func _small_jets(dt: float) -> void:
	var p := g.player
	var to := spy_at - off
	var far := to.length()
	var f := to / maxf(far, 1.0)
	var r := f.cross(Vector3.UP).normalized()
	var u := r.cross(f)
	p.att = Basis(p.att.orthonormalized().get_rotation_quaternion().slerp(Basis.looking_at(f, Vector3.UP).get_rotation_quaternion(), 1.0 - exp(-1.4 * dt)))
	var push := _push()
	var asks := r * hand.x + u * hand.y + f * push
	var lit := push > 0.15 and -p.att.z.dot(f) > 0.9      # the nose is on it: then it is the engine in its tail that pushes
	_burn(lit, push)
	if asks.length() > 0.3:
		g.used["kit_x37b_jets"] = true
		if not lit or hand.length() > 0.3:
			_puffs(asks if not lit else r * hand.x + u * hand.y, dt, false)
	var gives := lerpf(PUSH[1], PUSH[0], smoothstep(60.0, 220.0, far))
	if Snd.full():
		drift += asks * gives * dt
	else:
		var most := clampf((far - 24.0) * 0.16, 0.0, 40.0)
		var there := f * (push * (most if push > 0.0 else 12.0)) + (r * hand.x + u * hand.y) * clampf(far * 0.05, 3.0, 12.0)
		if far > 700.0:                               # (no further away than that)
			there += f * 8.0
		drift = drift.move_toward(there, dt * (maxf(gives, 5.0) if asks.length() > 0.1 else 8.0))
	if far < 13.0:                                    # it touches
		var into := drift.dot(f)
		if into > 0.0:
			drift -= f * into * 1.6
			Snd.play("clank", 0.0, 0.9)
			g.shake = maxf(g.shake, 0.5)
			if into > 1.5:
				g.hit_me(float(g.plane.hull) * minf(into * 0.05, 0.6), p.position + f * 8.0, true, "their satellite")


## The engine in its tail, seen and heard.
func _burn(on: bool, hard: float) -> void:
	var p := g.player
	if on and p.lit == 0:
		Snd.play("light", -7.0, 1.1)
		Snd.rumble(0.35, 0.25, 0.2)
	elif not on and p.lit > 0:
		Snd.play("empty", -9.0, 0.8)
	p.lit = int(on)
	p.thrust = 0.35 + 0.35 * hard if on else 0.0
	if on:
		g.shake = maxf(g.shake, 0.07)


## Nobody to fly to, and he looks for the engine: what there is to do now, once more.
func _remind() -> void:
	_burn(false, 0.0)
	var asks := _push() > 0.5
	if asks and not asked:
		g.used.erase(g.hint)
		g.hint_t = 7.0
		g.hands.say("NOTHING TO FLY TO YET" if not held else "THE ROCKET IS STILL ON IT", Pix.GOLD)
		Snd.play("empty", -10.0)
	asked = asks


## White puffs on the other side of where it goes, or where it turns.
func _puffs(to: Vector3, dt: float, turns: bool) -> void:
	puff_t -= dt
	if puff_t > 0.0:
		return
	puff_t = 0.05
	var p := g.player
	var from := p.position + p.att * (Vector3(0, 0.3, -6.2) if turns else Vector3(0, 0.6, 0)) - to.normalized() * 1.6
	g.fx.puff(from, p.vel - to.normalized() * 10.0, 0.3, 2.4, 0.30, Color(0.96, 0.98, 1.0), 0, 0.0, 0.0)
	Snd.play("chute", -23.0, 2.2)


# ---- what it leaves up there, and what is there already

## Ours floats out of the bay. to_them: a little engine that flies over to their satellite and pushes that one down.
func _leave_it(to_them: bool) -> void:
	gone_t = 0.0
	brought = to_them
	g.used["kit_x37b_drop"] = true
	var where := cargo.global_transform
	g.player.body.remove_child(cargo)
	hang.add_child(cargo)
	cargo.global_transform = where
	cargo_at = where.origin - mid
	cargo_v = g.player.att.y * 1.3 + drift
	Snd.play("release", -3.0, 0.9)
	Snd.play("clunk", -6.0, 1.1)
	g.score += 1000
	if not to_them:
		sent = true


## Theirs, some way ahead and a little beside.
func _meet() -> void:
	spy = Models.make("x37b_spy", 1.0, 0.0)
	hang.add_child(spy)
	spy.rotation = Vector3(-1.2, 0.5, 0.2)
	spy_t = 0.0
	still_t = 0.0
	spy_at = off + Vector3(FLY_UP * 0.96, 34.0, 120.0)
	quick = false


func _far_from_it(secs: float) -> bool:
	return not is_instance_valid(spy) or not spy.visible or g.step_t > secs and (pictures >= PICTURES or spy_t > WAITS) and not brought


func _by_it() -> bool:
	return is_instance_valid(spy) and off.distance_to(spy_at) < NEAR and drift.length() < SLOW


func _beside(dt: float) -> void:
	var p := g.player
	if is_instance_valid(stage):
		if held:
			stage.global_transform = Transform3D(p.att, p.position + p.att.z * 6.9)
			stage_fire.show_fire(0.5 if t < 2.6 else 0.0, 0.0, dt)
		else:
			stage_fire.show_fire(0.0, 0.0, dt)
			stage_at += stage_v * (1.0 + 4.0 * (pace - 1.0)) * dt
			stage.position = mid + stage_at
			stage.rotate(Vector3(0.2, 0.3, 1.0).normalized(), 0.05 * dt)
			stage.visible = stage.visible and stage_at.distance_to(off) < 900.0
	if gone_t >= 0.0 and is_instance_valid(cargo):
		_cargo_flies(dt)
	if is_instance_valid(spy) and spy.visible:
		_spy_flies(dt)


func _cargo_flies(dt: float) -> void:
	var p := g.player
	gone_t += dt * minf(pace, 4.0)
	var out := smoothstep(2.0, 6.0, gone_t)
	for c in cells:
		c.visible = gone_t > 2.0
		c.scale.x = maxf(out, 0.02)
	if brought:                                       # over to theirs, and then it burns
		if gone_t > 1.6:
			var to := spy_at + spy.basis.y * 1.6 - cargo_at
			cargo_v = cargo_v.lerp(to.limit_length(9.0), 1.0 - exp(-1.5 * dt))
			if to.length() < 2.0 and caught < 0.0:
				caught = 0.0
				Snd.play("clank", -4.0, 0.8)
				g.say_feed("IT HOLDS ON", Pix.GREEN)
	else:
		cargo_v += (Vector3.RIGHT * 1.6 + Vector3.UP * 0.5) * dt * smoothstep(9.0, 14.0, gone_t) * minf(pace, 6.0)
		if gone_t > 9.0 and gone_t < 30.0 and randf() < dt * 30.0:
			g.fx.puff(cargo.global_position + cargo.global_basis.z * 0.9, p.vel - Vector3.RIGHT * 9.0, 0.25, 1.6, 0.4, Color(0.75, 0.88, 1.0), 0, 0.0, 0.0)
	cargo_at += cargo_v * dt
	cargo.position = mid + cargo_at
	cargo.rotate(Vector3.UP, 0.10 * dt)
	if cargo_at.distance_to(off) > 1500.0 and not brought:
		cargo.queue_free()


## Theirs turns slowly. With our engine on it, it sinks away, and the air takes it.
func _spy_flies(dt: float) -> void:
	var p := g.player
	spy_t += dt * minf(pace, 8.0)
	spy.rotate(Vector3.UP, 0.035 * dt)
	if caught >= 0.0:
		caught += dt
		var k := maxf(caught - 2.5, 0.0)
		spy_at += Vector3(-3.0, -1.5 - 2.0 * k, 0) * k * dt
		if k > 0.0:
			if not sent:
				sent = true
				g.score += 1500
				Snd.play("light", -4.0, 1.1)
			g.fx.puff(cargo.global_position, p.vel + Vector3(14, 6, 0), 0.6, 4.0, 0.35, Color.WHITE, 1, 0.0, 0.0)
			cargo_at = spy_at + spy.basis.y * 1.6
	elif not brought:
		if _by_it() and pictures < PICTURES:
			still_t += dt
			if still_t > 1.5:
				still_t = 0.0
				pictures += 1
				g.score += 300
				Snd.play("click", 0.0, 1.5)
				Snd.play("detent", -5.0, 1.6)
				g.fx.light(p.position + p.att * Vector3(0, 0, -9), 40.0, 0.12)
				g.say_feed("PICTURE %d OF %d" % [pictures, PICTURES], Pix.GREEN)
		else:
			still_t = maxf(still_t - dt, 0.0)
		if pictures >= PICTURES or spy_t > WAITS:     # it has its own way to go
			spy_at += Vector3(-1.0, 0.2, 0.6) * dt * minf((spy_t - 40.0) * 0.1, 4.0) * minf(pace, 20.0)
	spy.position = mid + spy_at
	if spy_at.distance_to(off) > 2500.0:
		spy.visible = false
		if brought and is_instance_valid(cargo):
			cargo.queue_free()


# ---------------------------------------------------------------- the engine

## So many kilometers beyond Haven (minus: before it) it would come down, if the engine burned now, or as it has burned so far.
func miss() -> float:
	if burnt > 0.0:
		return miss_from + (1.0 - burnt) * LONG
	return (at - 1.0) * ROUND_KM + BRAKE_AT


func _brake(dt: float) -> void:
	var p := g.player
	drift = drift.lerp(Vector3.ZERO, 1.0 - exp(-0.6 * dt))
	var back := Basis.looking_at(Vector3.LEFT, Vector3.UP)
	if burnt >= 1.0 or idle_t > 2.5:                  # done: round again, nose up, for the air
		back = Basis.looking_at(Vector3(cos(deg_to_rad(NOSE)), sin(deg_to_rad(NOSE)), 0), Vector3.UP)
	p.att = Basis(p.att.orthonormalized().get_rotation_quaternion().slerp(back.get_rotation_quaternion(), 1.0 - exp(-0.9 * dt)))
	var was := burns
	burns = _presses() and burnt < 1.0 and idle_t < 2.5 and p.att.z.x > 0.94 and (burnt > 0.0 or absf(miss()) < 4000.0)
	if burns:
		if burnt <= 0.0:
			miss_from = miss()
		burnt = minf(burnt + dt / BURN_S, 1.0)
		idle_t = 0.0
		g.used["kit_x37b_brake"] = true
		g.shake = maxf(g.shake, 0.16)
	elif burnt > 0.0:
		idle_t += dt
	if burns and not was:
		Snd.play("light", 0.0, 0.8)
		Snd.rumble(0.6, 0.4, 0.3)
	elif was and not burns:
		Snd.play("empty", -4.0, 0.7)
	p.lit = 1 if burns else 0
	p.thrust = 0.9 if burns else 0.0


# ---------------------------------------------------------------- the way down

static func _part(u: float) -> float:
	return clampf((u - LOW) / (FAST - LOW), 0.0, 1.0)


## How hard the air slows it down at this speed (m/s in a second as they pass here), and how high it should be then (km).
static func slows(u: float) -> float:
	var x := _part(u)
	return 12.0 + 50.0 * smoothstep(0.0, 0.35, x) - 8.0 * smoothstep(0.7, 1.0, x)


static func high(u: float) -> float:
	var x := _part(u)
	return 21.0 + 57.0 * (1.9 * x - 0.9 * x * x)


## So many times faster than one sees it the real way is flown.
static func scale_of(u: float) -> float:
	return 1.0 + 9.0 * smoothstep(900.0, 4200.0, u)


static func _rows() -> void:
	if not far_of.is_empty():
		return
	far_of.append(0.0)
	map_of.append(0.0)
	var each := (FAST - LOW) / ROWS
	for i in ROWS:
		var u := LOW + each * (i + 0.5)
		map_of.append(map_of[i] + u / slows(u) * each / 1000.0)
		far_of.append(far_of[i] + u * scale_of(u) / slows(u) * each / 1000.0)


static func _read(row: PackedFloat32Array, u: float) -> float:
	var x := minf(_part(u) * ROWS, ROWS - 0.001)
	return lerpf(row[int(x)], row[int(x) + 1], x - int(x))


static func _spare(u: float) -> float:
	return SPARE * smoothstep(2300.0, TURNS[0], u)


## Kilometers beyond Haven (minus: before it), if he goes on as the ring says.
func too_far() -> float:
	return _read(far_of, v) + THIN_S * FAST * 0.01 * exp(-t / THIN_S) - to_go - _spare(v)


## The last straight line, where the glider begins, seen from the runway: it comes from the west and turns once.
func _line_z() -> float:
	var side := 1.0 if g.way_in >= 0.0 else -1.0
	return g.field.z + side * (470.0 + FINAL + ROUND_R)


func _start_down(by: float) -> void:
	_rows()
	if is_instance_valid(hang):
		hang.queue_free()
	act = "down"
	t = 0.0
	v = FAST
	to_go = far_of[ROWS] + THIN_S * FAST * 0.01 - SPARE - by
	beside = 0.0
	dev = 0.0
	ask = Vector2.ZERO
	tilt = NOSE
	lean = 0.0
	course = 0.0
	way = [-1.0, 1.0].pick_random()
	skin = -60.0
	hot_t = 0.0
	g.cut = 1.0
	g.player.lit = 0
	g.player.thrust = 0.0
	quick = false
	pace = 1.0
	_lay_it(0.0)


## A dot and a ring again: to the sides how far it leans, up and down how high it is, compared with where it should be. The ring knows how far it is to
## Haven, and moves; the stick leans it, and lifts or lowers the nose.
func _down(dt: float) -> void:
	var air := 1.0 - exp(-t / THIN_S)
	_ring(dt)
	var s := hand
	var easy := Snd.easy() or Snd.aims()
	if Snd.full():                                    # what he lays over stays over
		lean = clampf(lean + s.x * 60.0 * dt, -80.0, 80.0)
	else:
		lean += clampf(s.x * 66.0 - lean, -48.0 * dt, 48.0 * dt)
	var level := lerpf(NOSE_END, NOSE, smoothstep(700.0, 2600.0, v))
	tilt = lerpf(tilt, level + s.y * 12.0, 1.0 - exp(-3.0 * dt))
	var gust := 0.25 * sin(t * 0.7) + 0.20 * sin(t * 1.3 + 1.0)
	var pulls := (ask.y - dev) * 0.25 if easy else (-dev * 0.03 if not Snd.full() else dev * 0.04)
	var falls := 1.0 - cos(deg_to_rad(lean))
	dev = clampf(dev + (s.y * 1.9 - falls * (0.5 if easy else 1.1) + gust + pulls) * air * dt, -16.0, 16.0)
	var slow := slows(v) * exp(-dev / 18.0) * air * (1.0 + 0.12 * falls)
	v -= slow * dt
	course += sin(deg_to_rad(lean)) * (0.075 + 0.10 * (1.0 - smoothstep(900.0, 2500.0, v))) * air * dt
	course = clampf(course, -1.3, 1.3)
	to_go -= v * scale_of(v) * cos(course) / 1000.0 * dt
	beside += v * sin(course) / 1000.0 * dt
	at = 1.0 - maxf(to_go, 0.0) / ROUND_KM
	all += dt
	if off_ring() < RING:
		good += dt
	_heat(dt, air)
	_light()
	_lay_it(slow)
	if g.state != "fly":
		return
	if v <= LOW:
		if absf(too_far()) > MISSED:                  # it is somewhere, but not here
			var by := too_far()
			g.say_feed("DOWN IN THE SEA, %d KM %s" % [int(absf(by)), ("BEYOND " if by > 0.0 else "BEFORE ") + _home()], Pix.RED)
			_into_the_sea()
		else:
			_start_glide(false)


## Far from home: what comes of that one sees at the end, somewhere on open water.
func _into_the_sea() -> void:
	var p := g.player
	var to := p.position
	for i in 400:
		var q := p.position + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * i * 25.0
		if World.land(q.x, q.z) < -8.0:
			to = q
			break
	g.cut = 1.0
	g.world.set_day(g.data.day)
	g.xplane.show_fire(0.0)
	p.position = Vector3(to.x, 1.0, to.z)
	p.vel = Vector3(cos(course), -0.3, sin(course)) * 160.0
	g._smash(p.position, true, "far from Haven")


func _ring(dt: float) -> void:
	var by := too_far()
	var turn := 0.0
	if v < TURNS[0] and v > TURNS[1]:                 # from one side to the other, the wider, the more way there is too much
		var most := clampf(0.55 + by / 700.0, 0.12, 0.95)
		if absf(course) > most and course * way > 0.0:
			way = -way
		turn = way * 55.0 if most > 0.2 else -course * 110.0
	elif v <= TURNS[1]:                               # and back on to the straight line
		turn = (clampf(-beside / 18.0, -0.6, 0.6) - course) * 120.0
	var up := clampf(-by / 45.0, -3.5, 3.5)
	if v > 5200.0:                                    # (no deeper while it is that hot)
		up = maxf(up, -1.5)
	ask = ask.lerp(Vector2(clampf(turn, -55.0, 55.0), up), 1.0 - exp(-3.7 * dt))


## What the scope shows: the dot and the ring.
func dot() -> Vector2:
	return Vector2(lean / LEAN, dev / EDGE).limit_length(1.0)


func ring() -> Vector2:
	return Vector2(ask.x / LEAN, ask.y / EDGE)


func off_ring() -> float:
	return dot().distance_to(ring())


## The skin. Too low is too much air, and that is heat; an open bay lets it in.
func _heat(dt: float, air: float) -> void:
	var to := (300.0 + 1130.0 * smoothstep(900.0, 6000.0, v)) * (1.0 - dev * 0.035) * (1.0 - exp(-t / 9.0))
	skin = lerpf(skin, to, 1.0 - exp(-0.5 * dt))
	hottest = maxf(hottest, skin)
	g.xplane.show_fire(clampf(smoothstep(900.0, 3600.0, v) * air * (1.0 - dev * 0.05), 0.0, 1.15))
	sooty = maxf(sooty, clampf((skin - 700.0) / 2600.0, 0.0, 0.35))
	g.player.soot(sooty)
	hot_t -= dt
	var into := g.player.doors > 0.05 and skin > 350.0
	if hot_t > 0.0 or skin < HOT and not into:
		return
	hot_t = 0.6
	g.hit_me(float(g.plane.hull) * (0.10 if into else clampf((skin - HOT) / 900.0, 0.03, 0.14)), g.player.position - g.player.att.y * 9.0, true, "heat")
	g.hands.say("THE BAY IS OPEN: THE HEAT COMES IN.  %s" % Main.key("seat") if into else "TOO HOT.  %s: HIGHER" % Main.key("steer"), Pix.RED)


## Where it is on the map, and how it lies.
func _lay_it(slow: float) -> void:
	var p := g.player
	var was := p.position
	var sink := p.vel.y
	var h := (high(v) + 42.0 * exp(-t / THIN_S) + dev) * 1000.0
	var x := g.field.x - ROUND_R - STRAIGHT - _read(map_of, v) * 1000.0 - THIN_S * FAST * exp(-t / THIN_S)
	p.position = Vector3(x, h, _line_z() + beside * 1000.0)
	p.vel = Vector3(cos(course), 0, sin(course)) * v
	if t > 0.1 and was.distance_to(p.position) < 4000.0 and g.step_dt > 0.0:
		p.vel.y = lerpf(sink, clampf((p.position.y - was.y) / g.step_dt, -900.0, 300.0), 1.0 - exp(-0.8 * g.step_dt))
	p.speed = v
	p.gee = clampf(slow / 9.81 * 0.6, 0.0, 4.0)
	p.ias = v * sqrt(Craft.air(h))
	p.rates = Vector3.ZERO
	p.lit = 0
	var on := Vector3(cos(course), 0, sin(course))
	var b := Basis.looking_at(on, Vector3.UP) * Basis(Vector3.BACK, -deg_to_rad(lean)) * Basis(Vector3.RIGHT, deg_to_rad(tilt))
	p.att = b.orthonormalized()


# ---------------------------------------------------------------- the glider

## afresh: after a crash, from where the best of all ways down would have ended.
func _start_glide(afresh: bool) -> void:
	_rows()
	var p := g.player
	act = "glide"
	t = 0.0
	at = 1.0
	home = false
	stop_t = 0.0
	g.world.set_day(g.data.day)
	g.world.raise_clouds(g.data.get("clouds", 1500.0))
	g.xplane.show_fire(0.0)
	if afresh:
		v = LOW
		dev = 0.0
		beside = 0.0
		course = 0.0
		tilt = NOSE_END
		lean = 0.0
		g.cut = 1.0
		t = 99.0                                      # (the thin air is long behind it)
		_lay_it(0.0)
		t = 0.0
	p.vel = Vector3(cos(course), -0.20, sin(course)).normalized() * LOW
	p.speed = LOW
	p.fuel = 0.0
	p.gas = 1.0
	p.air_t = 99.0
	p.wheels = false
	p.gear_out = false
	p.gear = 0.0
	p.rates = Vector3.ZERO
	g.a_lag = p.frame
	g.b_lag = p.frame
	if g.view == "chase" and not afresh:
		g.view_was = HANDED_OVER
		g.view_t = 0.0
	g.hands.fresh_in_the_air()
	g.aim.reset()
	g.landing = true
	g.landed_ok = false
	g.goal_of = "home"
	g.shade.mesh = Models.mesh("x37b_b")              # (with its bay shut)
	_lay_path()


## The gates: straight on, once round, and down to where the runway's own gates begin. (It can glide further than that, so there is something to spare.)
func _lay_path() -> void:
	path.clear()
	ahead_of = 0
	var p := g.player.position
	var side := 1.0 if g.way_in >= 0.0 else -1.0
	var end := Vector3(g.field.x, g.field.y + 5.0 + FINAL * g.slope(), g.field.z + side * (470.0 + FINAL))
	var round_at := Vector3(end.x - ROUND_R, 0, end.z)
	var flat := PackedVector3Array()
	var from := Vector3(p.x, 0, p.z)
	var to := round_at + Vector3(0, 0, side * ROUND_R)
	var n := int(from.distance_to(to) / 1500.0)
	for i in range(1, n + 1):
		var k := float(i) / n
		flat.append(Vector3(lerpf(from.x, to.x, k), 0, lerpf(from.z, to.z, smoothstep(0.0, 1.0, k))))
	for i in range(1, 6):
		var a := i * PI * 0.5 / 5.0
		flat.append(round_at + Vector3(sin(a) * ROUND_R, 0, side * cos(a) * ROUND_R))
	var long := 0.0
	var each := [from.distance_to(flat[0])]
	for i in flat.size() - 1:
		each.append(flat[i].distance_to(flat[i + 1]))
	for q: float in each:
		long += q
	var left := long
	for i in flat.size():
		left -= each[i]
		path.append(flat[i] + Vector3.UP * lerpf(end.y, p.y, maxf(left, 0.0) / long))


## Meters above (or below) the gates, here.
func over_path() -> float:
	if ahead_of >= path.size():
		return 0.0
	var a := path[ahead_of - 1] if ahead_of > 0 else g.player.position
	var b := path[ahead_of]
	var on := Vector2(b.x - a.x, b.z - a.z)
	var k := clampf(Vector2(g.player.position.x - a.x, g.player.position.z - a.z).dot(on) / maxf(on.length_squared(), 1.0), 0.0, 1.0)
	return g.player.position.y - lerpf(a.y, b.y, k)


func tick(dt: float) -> void:
	if act != "glide":
		return
	var p := g.player
	g.service = -1.0                                  # (no trucks with missiles for this one)
	skin = lerpf(skin, 40.0, 1.0 - exp(-0.03 * dt))
	while ahead_of < path.size() and (path[ahead_of] - p.position).dot(path[mini(ahead_of + 1, path.size() - 1)] - path[maxi(ahead_of - 1, 0)]) < 0.0:
		ahead_of += 1
	if p.wheels:
		touched = maxf(touched, g.touch_v)
		if p.speed < 3.0:
			stop_t += dt
	else:
		touched = 0.0


func _is_home() -> bool:
	if stop_t < 1.2 or g.state != "fly":
		return false
	home = true
	g.landing = false
	g.landed_ok = g.on_strip(g.player.position)
	g.goal_of = ""
	g.score += 3000 if g.landed_ok else 1500
	if not g.landed_ok:
		g.say_feed("DOWN IN ONE PIECE, BUT NOT ON THE RUNWAY", Pix.GOLD)
	return true


func faults() -> float:
	if act == "":
		return 0.0
	var sloppy := 1.0 - (good + g.trident.good) / maxf(all + g.trident.all, 1.0)
	return sloppy * 14.0 + clampf((touched - 2.6) * 3.0, 0.0, 10.0) + rounds * 6.0


func tally(out: Dictionary) -> void:
	if act != "":
		out["shuttle"] = [1 + rounds, hottest, touched]


# ---------------------------------------------------------------- what one sees and hears

## Out there it has cameras of its own; the one in its nose is the "cockpit", as ever.
func rig(which: String) -> Array:
	if not holds() and which != HANDED_OVER or which == "cockpit":
		return []
	var p := g.player.position
	var about := Basis(Vector3.UP, -g.head.x * 1.2) * Basis(Vector3.RIGHT, clampf(g.head.y, -0.9, 0.9))
	var meets := is_instance_valid(spy) and not _far_from_it(0.0)
	if which == "top":                                # the Earth under it, and theirs in the picture as well
		var aside := (spy_at - off).limit_length(140.0) * 0.5 if meets else Vector3.ZERO
		return [p + Vector3(aside.x, 46.0 + aside.length() * 1.7, aside.z), Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), 60.0]
	if act == "down" or which == HANDED_OVER:
		var on := Basis(Vector3.UP, -PI * 0.5 - course) * about
		return _look(p + on * Vector3(13.0 * sin(g.clock * 0.045), 1.5, 34.0), p + on * Vector3(0, 2.0, -5.0), 60.0)
	if act == "brake":
		var on := Basis(Vector3.UP, 0.55 + t * 0.004) * about
		return _look(p + on * Vector3(0, 6.0, 38.0), p + Vector3(0, 1.0, 0), 58.0)
	if meets:
		var to := (spy_at - off).normalized()
		var on := Basis.looking_at(Vector3(to.x, to.y * 0.5, to.z), Vector3.UP) * about
		var k := smoothstep(NEAR, 170.0, (spy_at - off).length())
		return _look(p + on * Vector3(lerpf(7.0, 0.0, k), lerpf(6.5, 9.5, k), lerpf(20.0, 36.0, k)), p + on * Vector3(0, 3.0, -14.0), 60.0)
	var on := Basis(Vector3.UP, -2.45 + 0.75 * sin(t * 0.025)) * about
	return _look(p + on * Vector3(0, 11.0, 27.0), p + Vector3.UP * 1.5, 58.0)


static func _look(from: Vector3, to: Vector3, fov: float) -> Array:
	return [from, Basis.looking_at(to - from, Vector3.UP), fov]


func sounds(dt: float) -> void:
	if act == "" or act == "ride":
		return
	var on := g.state == "fly"
	Snd.loop("engine", -60.0, 1.0)                    # (it has none that runs)
	Snd.loop("burner", -13.0 if on and burns else (-19.0 if on and act == "orbit" and g.player.lit > 0 else (-32.0 + 22.0 * minf(g.xplane.fire, 1.0) if on and g.xplane.fire > 0.05 else -60.0)), 0.8 if burns else (1.1 if act == "orbit" else 0.5))
	crackle_t -= dt
	if on and silent() and crackle_t <= 0.0:          # what is left of the radio
		crackle_t = randf_range(0.03, 0.22)
		Snd.play(["click", "zip", "tick"].pick_random(), randf_range(-27.0, -16.0), randf_range(0.5, 2.4))


## No radio: the fire round it lets nothing through.
func silent() -> bool:
	return act == "down" and v < SILENT[0] and v > SILENT[1]


func tips() -> Array:
	const NEVER := 1e9                                # (the story shows them when it is time)
	return [
		["kit_x37b_off", NEVER, "%s: LET GO OF THE ROCKET" % _key("rocket")],
		["kit_x37b_bay", NEVER, "%s: %s THE BAY" % [_key("seat"), "CLOSE" if open else "OPEN"]],
		["kit_x37b_drop", NEVER, "%s: LET IT GO" % _key("rocket")],
		["kit_x37b_time", NEVER, "%s: THE TIME RUNS FASTER" % _key("roll")],
		["kit_x37b_jets", NEVER, "HOLD %s: FLY TO IT.  %s: BACK.  %s: SIDEWAYS" % [_key("boost"), _key("less"), _key("steer")]],
		["kit_x37b_brake", NEVER, "HOLD %s WHEN THE RED MARK IS ON THE H" % _key("rocket")],
		["kit_x37b_ring", NEVER, "%s: KEEP THE DOT IN THE RING.  IT MOVES" % _key("steer")],
		["kit_x37b_glide", NEVER, "NO ENGINE.  FOLLOW THE GREEN GATES.  %s: AIR BRAKE" % Main.key("brake")],
	]


## Where it comes back to. (In the island war the rocket's own island: its name would be too long.)
func _home() -> String:
	return "HAVEN" if not g.data.has("isle") else "HOME"


## (Out there the throttle lies where it always lies, also for those who fly by the circle.)
func _key(what: String) -> String:
	if what == "steer":
		return "LEFT STICK" if Main.by_pad else "ARROWS"
	return Main.KEYS[what][4] if Main.by_pad else Main.KEYS[what][3]


const BACK := Color(0.04, 0.05, 0.10, 0.62)
const FRAME := Color(0.3, 0.33, 0.42, 0.7)


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	var seat := g.seated() > 0.5
	if seat:
		_nose_camera(c, w, h)
	match act:
		"orbit", "brake":
			if not seat:
				_rows_of(c, w, h, [["HEIGHT", "%d KM" % int(g.player.position.y / 1000.0), Pix.PAPER], ["ROUND", "%d%%" % clampi(int(at * 100.0), 0, 100), Pix.PAPER], ["TIME", "x%d" % roundi(pace), Pix.GOLD if pace > 1.5 else Pix.PAPER]])
				Pix.panel(c, Rect2(6, h - 74, 68, 68), BACK, FRAME)
				_the_round(c, Vector2(40, h - 40), 30.0)
			if act == "brake":
				_brake_word(hud, c, w, h)
			elif is_instance_valid(spy) and not _far_from_it(0.0):
				_theirs(hud, c, w, h)
			elif not quick and pace < 1.5 and g.hint_t <= 0.0 and g.step_i < g.steps.size() and (g.steps[g.step_i] as Dictionary).get("k", "") == "until":
				hud._call_out(c, roundf(w * 0.5), h * (0.74 if not seat else 0.57), "%s: THE TIME RUNS FASTER" % _key("roll"), BACK)
		"down":
			hud.dot_in_ring(c, h, dot(), ring(), RING, v > TURNS[0] and hot_t <= 0.0)
			var by := too_far()
			var hot := skin > HOT * 0.94
			_rows_of(c, w, h, ([["HEIGHT", "%.1f KM" % (g.player.position.y / 1000.0), Pix.PAPER], ["SPEED", "%d KM/H" % int(v * 3.6), Pix.PAPER]] if not seat else []) + [[_home(), "%d KM" % int(maxf(to_go, 0.0) + (STRAIGHT + FINAL) / 1000.0), Pix.PAPER],
				["SKIN", "%d C" % int(skin), Pix.RED if hot else Pix.GOLD], ["TOO FAR" if by > 0.0 else "TOO SHORT", "%d KM" % int(absf(by)), Pix.GREEN if absf(by) < MISSED * 0.6 else Pix.GOLD]])
			var say := ""
			if hot and fmod(hud.seen, 0.4) < 0.26:
				say = "TOO HOT.  HIGHER"
			elif dev > EDGE * 0.75:
				say = "TOO HIGH: IT SKIPS"
			elif silent():
				say = "NO RADIO"
			if say != "":
				hud._call_out(c, roundf(w * 0.5), h * (0.74 if not seat else 0.57), say, Color(0.75, 0.08, 0.06, 0.88) if hot else BACK)
		"glide":
			_gates(hud, c)
			if not seat and not g.player.wheels:
				var high := over_path()
				var last := ahead_of >= path.size()
				_rows_of(c, w, h, [["SPEED", "%d KM/H" % int(g.player.speed * 3.6), Pix.PAPER], ["HEIGHT", "%d M" % int(g.player.position.y), Pix.PAPER], [_home(), "%.1f KM" % (Vector2(g.player.position.x - g.field.x, g.player.position.z - g.field.z).length() / 1000.0), Pix.PAPER],
					["TOO HIGH" if high > 0.0 else "TOO LOW", "%d M" % int(absf(high)), Pix.GREEN if absf(high) < 500.0 else Pix.GOLD]] if not last else [["SPEED", "%d KM/H" % int(g.player.speed * 3.6), Pix.PAPER], ["HEIGHT", "%d M" % int(g.player.position.y - g.field.y), Pix.PAPER]])


## A small panel: [what, how much, colour] in each line.
func _rows_of(c: Control, w: float, h: float, rows: Array) -> void:
	var tall := rows.size() * 10.0 + 5.0
	Pix.panel(c, Rect2(w - 112, h - tall - 6, 107, tall), BACK, FRAME)
	for i in rows.size():
		var y := h - tall - 2.0 + i * 10.0
		Pix.text(c, Vector2(w - 107, y), rows[i][0], Pix.DIM)
		Pix.text(c, Vector2(w - 9, y), rows[i][1], rows[i][2], 1, 2)


## The Earth from above its pole: Haven, the day and the night, where the shuttle is, and where it would come down.
func _the_round(c: Control, mid_at: Vector2, r: float) -> void:
	var noon := -PI * 0.5 + TAU * 0.214               # (over there the sun stands highest)
	var in_r := r * 0.70
	c.draw_circle(mid_at, in_r, Color(0.05, 0.09, 0.22))
	var pts := PackedVector2Array()
	for i in 17:
		pts.append(mid_at + Vector2.from_angle(noon - PI * 0.5 + PI * i / 16.0) * in_r)
	c.draw_colored_polygon(pts, Color(0.16, 0.42, 0.68))
	for i in 40:
		c.draw_rect(Rect2((mid_at + Vector2.from_angle(TAU * i / 40.0) * r).round(), Vector2.ONE), Color(0.6, 0.66, 0.78, 0.55))
	var haven := Vector2.from_angle(-PI * 0.5)
	Pix.line(c, mid_at + haven * (in_r - 5.0), mid_at + haven * (in_r + 1.0), Pix.GREEN)
	Pix.text(c, mid_at + Vector2(1, -in_r + 5.0), "H", Pix.GREEN, 1, 1)
	if act == "brake":
		var down := Vector2.from_angle(-PI * 0.5 + TAU * miss() / ROUND_KM)
		var near := absf(miss()) < ON_IT
		Pix.line(c, mid_at + down * (in_r - 3.0), mid_at + down * (r + 2.0), Pix.GREEN if near else Pix.RED)
	var q := (mid_at + Vector2.from_angle(-PI * 0.5 + TAU * at) * r).round()
	c.draw_rect(Rect2(q - Vector2.ONE * 2.0, Vector2.ONE * 5.0), Pix.INK)
	c.draw_rect(Rect2(q - Vector2.ONE, Vector2.ONE * 3.0), Color.WHITE)


## When to light the engine, and what has come of it.
func _brake_word(hud: Hud, c: Control, w: float, h: float) -> void:
	var by := miss()
	var x := roundf(w * 0.5)
	var where := "ON %s" % _home() if absf(by) < ON_IT else "%d KM %s %s" % [int(absf(by) / 10.0) * 10, "BEYOND" if by > 0.0 else "BEFORE", _home()]
	if burns:
		hud._call_out(c, x, h * 0.60, "KEEP HOLDING.  DOWN %s" % where, Color(0.95, 0.46, 0.10, 0.92))
		Pix.bar(c, Vector2(x - 50, h * 0.60 + 16), 20, burnt, Pix.FIRE)
	elif burnt > 0.0:
		hud._call_out(c, x, h * 0.60, "IT COMES DOWN %s" % where, Color(0.10, 0.45, 0.20, 0.88) if absf(by) < REACH else Color(0.75, 0.08, 0.06, 0.88))
	elif g.player.att.z.x < 0.94:
		hud._call_out(c, x, h * 0.60, "IT TURNS ITS TAIL FORWARD", BACK)
	elif absf(by) < ON_IT:
		if fmod(hud.seen, 0.4) < 0.28:
			hud._call_out(c, x, h * 0.60, "NOW: HOLD %s" % _key("rocket"), Color(0.95, 0.46, 0.10, 0.92))
	elif by > 0.0:
		hud._call_out(c, x, h * 0.60, "LATE!  %d KM BEYOND" % int(by), Color(0.75, 0.08, 0.06, 0.88))
	else:
		hud._call_out(c, x, h * 0.60, "WAIT.  STILL %s" % where, BACK)


## Their satellite: how far, how fast we come nearer, and what to do.
func _theirs(hud: Hud, c: Control, w: float, h: float) -> void:
	var to := spy_at - off
	var far := to.length()
	var on := drift.dot(to / maxf(far, 1.0))
	var q := hud._see(g.player.position + to)
	var near := far < NEAR
	var col := Pix.GREEN if near else Pix.GOLD
	if q.z > 0.0 and far > 26.0:
		hud._bracket(c, Vector2(q.x, q.y).round(), clampf(2600.0 / far, 7.0, 44.0), col, 4.0)
		Pix.text(c, Vector2(q.x, q.y - clampf(2600.0 / far, 7.0, 44.0) - 10.0), "%d M" % int(far), col, 1, 1)
	var say := "%d M.  %s" % [int(far), "CLOSER %.0f M/S" % on if on > 0.5 else ("AWAY %.0f M/S.  %s: CLOSER" % [-on, _key("boost")] if on < -0.5 else "HOLD %s: FLY TO IT" % _key("boost"))]
	if caught >= 0.0:
		say = "IT TAKES THEIR SATELLITE DOWN"
	elif brought:
		say = "OUR ENGINE IS ON ITS WAY"
	elif near and drift.length() >= SLOW:
		say = "TOO FAST.  HOLD %s" % _key("less") if on > 0.0 else "HOLD STILL"
	elif near:
		say = ("%s: LET THE ENGINE GO" % _key("rocket")) if g.data.has("isle") else "HOLD STILL.  %d OF %d PICTURES" % [pictures, PICTURES]
	hud._call_out(c, roundf(w * 0.5), h * (0.74 if g.seated() < 0.5 else 0.57), say, Color(0.10, 0.45, 0.20, 0.88) if near and drift.length() < SLOW else BACK)


func _gates(hud: Hud, c: Control) -> void:
	if g.player.wheels or g.view == "top":
		return
	for i in range(ahead_of, mini(ahead_of + 7, path.size())):
		var on := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		hud.gate(c, path[i], Vector3(-on.z, 0, on.x).normalized() * 110.0, 70.0, 0.85 - (i - ahead_of) * 0.10)


## Nobody sits in it. What one sees from the desk is the picture of the camera in its nose, and in the fire not even that.
func _nose_camera(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	var blind := clampf(minf((SILENT[0] - v) / 500.0, (v - SILENT[1]) / 400.0), 0.0, 1.0) if act == "down" else 0.0
	if blind > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(hud.seen * 24.0)
		for i in int(260.0 * blind):
			var q := Vector2(rng.randf() * w, rng.randf() * h * 0.62).floor()
			c.draw_rect(Rect2(q, Vector2(rng.randf_range(2.0, 26.0), 1)), Color(1, 1, 1, rng.randf_range(0.10, 0.55)) if rng.randf() < 0.6 else Color(0, 0, 0, 0.4))
	for y in range(0, int(h * 0.62), 3):
		c.draw_rect(Rect2(0, y, w, 1), Color(0, 0, 0, 0.10))
	hud._bracket(c, Vector2(w * 0.5, h * 0.31).round(), h * 0.20, Color(1, 1, 1, 0.35), 9.0)
	Pix.text(c, Vector2(8, 7), "NOSE CAMERA" if blind < 0.5 else "NOSE CAMERA: NO PICTURE", Color(1, 1, 1, 0.75) if blind < 0.5 else Pix.RED)


# ---- the screens on that desk

func pages() -> Array:
	return [_desk_round, _desk_rows]


func _desk_round(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.015, 0.03, 0.05))
	_the_round(c, Vector2(42, 41), 33.0)


func _desk_rows(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.015, 0.05, 0.045))
	var p := g.player
	var rows := [["KM/H", "%d" % int(p.speed * 3.6)], ["KM UP", "%.1f" % (p.position.y / 1000.0)], ["SKIN C", "%d" % int(skin)], ["BAY", "OPEN" if p.doors > 0.05 else "SHUT"], ["HULL", "%d%%" % int(ceilf(g.hull / float(g.plane.hull) * 100.0))]]
	if act == "brake":
		rows[2] = ["LANDS", "%+d" % int(miss())]
	for i in rows.size():
		Pix.text(c, Vector2(4, 5 + i * 14), rows[i][0], Pix.DIM, 1, 0, false)
		Pix.text(c, Vector2(80, 5 + i * 14), rows[i][1], Cabin.LED if rows[i][1] != "OPEN" else Pix.GOLD, 1, 2, false)
