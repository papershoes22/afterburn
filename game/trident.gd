class_name Trident
extends Node3D
## TRIDENT HEAVY: three boosters side by side. Counting down on a platform in the sea, the climb, letting the two outer boosters go,
## bringing one of them home and standing it upright on its platform (the other one flies itself), and what the middle one carries to space.
## Nothing here goes through craft.gd: the player's Craft is only where it is, and this moves it. The steps of its sortie: {"t": ...}.
## Its models are in a file of their own (tools/trident.py).

const BASE := Vector3(-1900, 0, 2560)       # the platforms, seen from Haven (in the island war from `zero`): the start ...
const PADS: Array[Vector3] = [Vector3(-560, 0, 2300), Vector3(-760, 0, 2300)]      # ... and the two to land on: his, and the other one's
const DECK := 14.0                  # so high above the sea
const STAND := 28.4                 # a booster's middle above the deck when it stands on its legs
const SIT := 28.0                   # ... and when it waits in the clamps
const PAD_R := 33.0                 # how far from the middle of a platform still counts
const CLIMB_S := 55.0               # seconds until the outer two are empty
const RING := 0.34                  # the ring on the scope, as a share of all of it
const FALL := 250.0                 # m/s: faster than this the air does not let it fall low down
const ENGINE := 24.0                # m/s2 it slows down by with the engine on, gravity already taken off
const BURN_S := 40.0                # seconds of fuel for that
const HARD := 9.0                   # m/s: more than this breaks the legs
const ORBIT := 140000.0
const SEAT := 42.4                  # the small shuttle's middle, so far ahead of the rocket's
const PULL_BACK := [-0.12, 0.05]             # how the nose swings back into the ring by itself: SIMPLE, and the others (there it runs away)


## One booster on its own: its body, its fire, its legs.
class Stick extends Node3D:
	var fire: MeshInstance3D
	var legs: Array[Node3D] = []
	var lit := 0.0
	var out := 0.0

	func _init(part: String, with_legs := true) -> void:
		if part != "":
			add_child(Models.make(part, 1.0, 0.0))
		if with_legs:
			for i in 4:
				var hub := Node3D.new()
				hub.rotation.z = i * PI * 0.5
				add_child(hub)
				var leg := Models.make("trident_leg", 1.0, 0.0)
				leg.position = Vector3(0, 2.35, 21.0)
				hub.add_child(leg)
				legs.append(leg)
		fire = MeshInstance3D.new()
		fire.mesh = Fx.flame_mesh()
		var m := ShaderMaterial.new()
		m.shader = preload("res://flame.gdshader")
		m.set_shader_parameter("hot", Vector3(1.0, 0.50, 0.14))
		fire.material_override = m
		fire.position = Vector3(0, 0, 26.0)
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fire)
		show_fire(0.0, 1.0, 1.0)

	## k: how hard it burns. thin: 1 = down here, 0 = no air: there the fire spreads out.
	func show_fire(k: float, thin: float, dt: float) -> void:
		lit = lerpf(lit, k, 1.0 - exp(-9.0 * dt))
		fire.visible = lit > 0.03
		var wide := lerpf(4.6, 1.9, thin)
		fire.scale = Vector3(wide, wide, maxf(3.4 * lit * randf_range(0.93, 1.07), 0.01))

	func show_legs(dt: float, down: bool) -> void:
		out = move_toward(out, 1.0 if down else 0.0, dt / 1.6)
		for l in legs:
			l.rotation.x = deg_to_rad(121.0) * smoothstep(0.0, 1.0, out)


var g: Game
var act := ""                       # base climb apart home down orbit
var t := 0.0                        # seconds in it
var base: Node3D
var stacked: Array[Stick] = []      # left, middle, right
var mine: Stick
var other: Stick
var top: Node3D                     # the second stage
var shells: Array[Node3D] = []
var wings: Array[Node3D] = []
var ready_to := false               # he may light them
var lit_t := -1.0                   # seconds since he did
var dropped := false
var off := Vector2.ZERO             # where the nose points, beside where it should: 1 = the edge of the scope
var turning := Vector2.ZERO
var lost_t := 0.0                   # how long it has been outside everything
var good := 0.0                     # seconds inside the ring, and all of them
var all := 0.0
var fast := 0.0                     # along the way up
var fuel := 1.0
var on := false                     # the landing engine burns
var helped := false                 # the computer had to light it
var sink := 0.0                     # m/s downwards
var lean := Vector3.ZERO
var other_v := 0.0
var other_on := false
var other_down := false
var land_v := 0.0
var land_off := 0.0
var peak := 0.0
var fastest := 0.0
var gas_t := 0.0
var look := 0.0                     # he looks round it
var zero := Vector3.INF             # what the platforms are counted from
var rides := false                  # the small shuttle stands on top of it (kit_x37b.gd): then his plane stays whole,
var bed: Node3D                     # and everything of the rocket hangs on this


func _init(game: Game) -> void:
	g = game


## Is this sortie flown with it? (Once it has begun it stays so: the player's own plane has been taken apart by then, and touching that crashes.)
func has() -> bool:
	return act != "" or g.plane.has("trident")


func air() -> float:
	return Craft.air(g.player.position.y)


## The way it climbs: out to the open sea. Behind it stands the camera.
func way() -> Vector3:
	return Vector3(0, 0, 1)


## Upright or leaning: the nose at n, its flat side still to the same side of the world.
static func stand(n: Vector3) -> Basis:
	var z := -n.normalized()
	var x := Vector3.LEFT
	var y := z.cross(x).normalized()
	return Basis(y.cross(z), y, z)


# ---------------------------------------------------------------- the acts

func _platforms() -> void:
	if base:
		return
	base = Node3D.new()
	add_child(base)
	for q: Array in [["trident_base", BASE], ["trident_tower", BASE], ["trident_pad", PADS[0]], ["trident_pad", PADS[1]]]:
		var m := Models.make(q[0], 1.0, 0.0)
		m.position = at(q[1])
		base.add_child(m)


func at(q: Vector3) -> Vector3:
	if zero == Vector3.INF:
		zero = Cover.launch_sea(g.middle) if g.data.has("isle") else g.field
	return Vector3(zero.x + q.x, q.y, zero.z + q.z)


## What its parts are fixed to: his plane, of which nothing is left then, or a frame beside it.
func _on() -> Node3D:
	return g.player.body if not rides else bed


## Its passenger flies on alone: whatever is left of the rocket stays behind.
func done() -> void:
	act = ""
	rides = false
	bed.queue_free()
	g.player.position += g.player.body.position
	g.player.body.position = Vector3.ZERO
	g.dress_shade()


func _clear() -> void:
	if rides:
		if is_instance_valid(bed):
			bed.queue_free()
		bed = Node3D.new()
		g.player.add_child(bed)
	else:
		for c in g.player.body.get_children():
			g.player.body.remove_child(c)
			c.queue_free()
		g.player.mats.clear()
	for s in stacked:
		if is_instance_valid(s) and s.get_parent() == self:
			s.queue_free()
	stacked.clear()
	shells.clear()
	wings.clear()
	if is_instance_valid(other):
		other.queue_free()
	other = null
	mine = null
	top = null
	t = 0.0
	on = false
	look = 0.0
	g.player.thrust = 0.0
	g.player.boost = false
	g.player.wheels = false
	g.player.vel = Vector3.ZERO
	g.player.speed = 0.0
	g.view = "chase"
	g.view_was = "chase"


## The shadow is that of what is left of it.
func _shade(part: String) -> void:
	g.shade.mesh = Models.mesh(part)


func _start_base() -> void:
	_platforms()
	_clear()
	act = "base"
	_shade("trident")
	ready_to = false
	lit_t = -1.0
	dropped = false
	off = Vector2.ZERO
	turning = Vector2.ZERO
	lost_t = 0.0
	good = 0.0
	all = 0.0
	fast = 0.0
	fuel = 1.0
	for i in 3:
		var s := Stick.new(("trident_core" if not rides else "x37b_ride") if i == 1 else "trident_side", i != 1)
		s.position.x = (i - 1) * 5.0
		_on().add_child(s)
		stacked.append(s)
	g.player.position = at(BASE) + Vector3.UP * (DECK + SIT)
	g.player.att = stand(Vector3.UP)
	g.shaded.append([at(BASE), 200.0])
	for k: String in ["ignite", "nose", "stage", "fins", "burn"]:
		g.used.erase(k)


## One of the two, on its way back, nine kilometers over the sea.
func _start_home() -> void:
	_platforms()
	_clear()
	act = "home"
	_shade("trident_back")
	fuel = 1.0
	sink = 270.0
	lean = Vector3.ZERO
	helped = false
	other_v = 270.0
	other_on = false
	other_down = false
	mine = Stick.new("trident_back")
	g.player.body.add_child(mine)
	other = Stick.new("trident_back")
	add_child(other)
	var side := [-1.0, 1.0].pick_random() as float
	g.player.position = at(PADS[0]) + Vector3(side * randf_range(420, 620), 9000, randf_range(350, 600))
	other.position = at(PADS[1]) + Vector3(-90, 9060, 260)
	other.basis = stand(Vector3.UP)
	g.player.att = stand(Vector3.UP)
	g.player.vel = Vector3.DOWN * sink
	g.shaded.append([at((PADS[0] + PADS[1]) * 0.5), 200.0])
	g.cut = 1.0
	for k: String in ["fins", "burn"]:
		g.used.erase(k)


func _start_orbit() -> void:
	_clear()
	act = "orbit"
	g.cut = 1.0
	top = Node3D.new()
	g.player.body.add_child(top)
	top.add_child(Models.make("trident_top", 1.0, 0.0))
	mine = null
	var f := Stick.new("", false)                     # (only its fire)
	f.position.z = -13.0
	top.add_child(f)
	stacked = [f]
	for s: float in [-1.0, 1.0]:
		var hub := Node3D.new()
		hub.rotation.z = s * PI * 0.5                 # the cover opens up and down, the wings go left and right
		top.add_child(hub)
		var shell := Models.make("trident_shell", 1.0, 0.0)
		hub.add_child(shell)
		shells.append(shell)
		var wing := Models.make("trident_wing", 1.0, 0.0)
		wing.position = Vector3(1.3, 0, -3.2)
		wing.scale.x = 0.02
		wing.visible = false
		var arm := Node3D.new()
		arm.rotation.z = 0.0 if s > 0.0 else PI
		top.add_child(arm)
		arm.add_child(wing)
		wings.append(wing)
	g.player.position = g.field + Vector3(4000, ORBIT, 9000)
	g.player.att = Basis.looking_at(Vector3(0.25, 0.05, -1).normalized(), Vector3.UP)
	g.player.vel = -g.player.att.z * 2200.0
	peak = maxf(peak, ORBIT)
	fastest = maxf(fastest, 7650.0)


## The story goes on from this step.
func _on_to(what: String) -> void:
	for i in g.steps.size():
		if (g.steps[i] as Dictionary).get("t", "") == what:
			g.step_i = i
			g.step_t = 0.0
			return


## After a crash: the same part once more.
func again() -> void:
	if not has():
		return
	var back := "home" if act == "home" else "base"
	_on_to(back)
	g.goal_text = ""
	g.goal_of = ""
	g.radio.clear()
	g.feed.clear()
	g.safe = 0.0
	g.say_feed("ONCE MORE.  %d LEFT AFTER THIS" % (g.jets - 1) if g.jets > 1 else "THE LAST ONE", Pix.BLUE if g.jets > 1 else Pix.RED)


# ---------------------------------------------------------------- every moment

func fly(dt: float) -> void:
	t += dt
	var p := g.player
	look = lerpf(look, (g.pad.head as Vector2).x * -2.6, 1.0 - exp(-4.0 * dt))
	match act:
		"base": _base(dt)
		"climb", "apart": _climb(dt)
		"home": _home(dt)
		"down": _stand_there(dt)
		"orbit": _orbit(dt)
	p.frame = Basis.looking_at(Vector3.FORWARD if act != "climb" else way(), Vector3.UP)
	p.mach = p.speed / Craft.sound(p.position.y)
	peak = maxf(peak, p.position.y)
	if act != "orbit":
		fastest = maxf(fastest, p.speed)
	if rides:
		bed.basis = p.att
		p.body.position = p.att * Vector3(0, 0, -SEAT)


## The button that does everything here: held, or the throttle.
func _pressed() -> bool:
	return g.pad.release or float(g.pad.more) > 0.5


func _base(dt: float) -> void:
	var p := g.player
	if lit_t < 0.0:
		gas_t -= dt
		if gas_t <= 0.0:                              # cold gas runs down its sides
			gas_t = 0.16
			var s := randi_range(-1, 1) * 5.0
			g.fx.puff(p.position + Vector3(s, randf_range(-8, 14), 2.6), Vector3(randf_range(-1, 3), -2.5, 2.0), 0.8, 5.0, 2.4, Color(0.95, 0.97, 1.0), 0, -1.0, 0.5)
		if g.pad.rocket or ready_to and float(g.pad.more) > 0.5:      # (the button works before they have said everything)
			lit_t = 0.0
			ready_to = true
			_on_to("lit")
			_quiet()                                  # (whoever still wanted to say something is too late)
			g.used["ignite"] = true
			Snd.play("light", 2.0, 0.6)
			Snd.rumble(0.8, 0.8, 1.2)
		return
	lit_t += dt
	var k := smoothstep(0.0, 1.6, lit_t)
	g.shake = maxf(g.shake, 0.45 * k)
	for i in 3:
		stacked[i].show_fire(0.75 if lit_t > i * 0.35 else 0.0, 1.0, dt)
	_smoke_below(dt, at(BASE) + Vector3.UP * DECK, 2.2 * k)
	if lit_t > 3.0:                                   # the clamps open
		act = "climb"
		t = 0.0
		Snd.play("clunk", 2.0, 0.6)
		Snd.play("boom2", -4.0, 0.6)
		Snd.rumble(1.0, 1.0, 1.0)


## Fire that hits a deck runs out over it as white steam.
func _smoke_below(dt: float, here: Vector3, strong: float) -> void:
	gas_t -= dt
	if gas_t > 0.0 or strong <= 0.05:
		return
	gas_t = 0.03
	for i in 2:
		var a := randf() * TAU
		var d := Vector3(cos(a), 0.0, sin(a))
		g.fx.puff(here + d * randf_range(4, 14) + Vector3.UP * 2.0, d * randf_range(26, 46) * strong + Vector3.UP * randf_range(1, 7), 5.0, randf_range(17, 26) * sqrt(strong), randf_range(2.2, 3.8), Color(0.93, 0.93, 0.95), 0, 3.0, 0.9)
	if randf() < 0.3:
		g.fx.light(here + Vector3.UP * 8.0, 34.0 + 22.0 * strong, 0.10, true)


## How steep it should climb now, as an angle away from straight up.
static func tilt_at(s: float) -> float:
	return deg_to_rad(54.0) * smoothstep(9.0, 62.0, s)


func _climb(dt: float) -> void:
	var p := g.player
	var full := act == "climb" and t < CLIMB_S
	var push := lerpf(8.0, 74.0, clampf(t / CLIMB_S, 0.0, 1.0)) if full else 9.0
	fast += push * dt
	if act == "climb":
		_keep_the_nose(dt)
		fuel = clampf(1.0 - t / CLIMB_S, 0.0, 1.0)
	else:
		off = off.lerp(Vector2.ZERO, 1.0 - exp(-1.5 * dt))
	var a := tilt_at(t if act == "climb" else CLIMB_S)
	var side := way().cross(Vector3.UP)
	var n := Vector3.UP * cos(a - off.y * 0.20) + way() * sin(a - off.y * 0.20)
	n += side * off.x * 0.20
	p.att = stand(n)
	p.vel = (Vector3.UP * cos(a) + way() * sin(a) + side * off.x * 0.05).normalized() * fast
	p.speed = fast
	p.position += p.vel * dt
	var thin := air()
	g.shake = maxf(g.shake, 0.16 + 0.22 * _hard_air() if full else 0.05)
	for i in stacked.size():
		if is_instance_valid(stacked[i]) and stacked[i].get_parent() == _on():
			stacked[i].show_fire((1.0 if full else 0.0) if i != 1 else (1.0 if full else 0.7), thin, dt)
	if act == "climb" and p.position.y < 260.0:
		_smoke_below(dt, at(BASE) + Vector3.UP * DECK, 1.6 * (1.0 - p.position.y / 260.0) + 0.3)
	gas_t -= dt
	if gas_t <= 0.0 and full and p.position.y > 120.0 and p.position.y < 34000.0:
		gas_t = 0.03
		var up := smoothstep(6000.0, 34000.0, p.position.y)
		for x: float in [-5.0, 0.0, 5.0]:
			g.fx.puff(p.position + p.att * Vector3(x, 0, 58.0), -n * 40.0 + Fx.anywhere() * 4.0, 5.0 + 4.0 * up, 15.0 + 34.0 * up, randf_range(1.6, 2.6), Color(0.95, 0.95, 0.97), 0, 0.0, 0.6)
	if act == "apart":
		_let_go_of_them(dt)


## Where the air pushes hardest: 0..1.
func _hard_air() -> float:
	return clampf(air() * fast * fast / 90000.0, 0.0, 1.0) if act == "climb" else 0.0


## The wind moves the nose; he holds it in the ring.
func _keep_the_nose(dt: float) -> void:
	if t < 4.0 or t > CLIMB_S:
		off = off.lerp(Vector2.ZERO, 1.0 - exp(-1.2 * dt))
		return
	var s := (g.pad.steer as Vector2).limit_length(1.0)
	if s.length() > 0.3:
		g.used["nose"] = true
	var gust := Vector2(sin(t * 0.61) + 0.6 * sin(t * 1.43 + 1.0), 0.8 * sin(t * 0.47 + 2.0) + 0.6 * sin(t * 1.17)) * (0.13 + 0.12 * _hard_air()) * smoothstep(4.0, 12.0, t)
	turning = turning.lerp(s * 0.75, 1.0 - exp(-5.0 * dt))
	off += (turning + gust) * dt
	off = off.lerp(Vector2.ZERO, 1.0 - exp(PULL_BACK[0 if Snd.easy() else 1] * dt))
	all += dt
	if off.length() < RING:
		good += dt
	if off.length() > 1.0:
		off = off.normalized()
	lost_t = maxf(lost_t + (dt if off.length() > 0.92 else -dt * 2.0), 0.0)
	if lost_t > 1.0:
		g.shake = maxf(g.shake, 0.6)
	if lost_t > 5.0:
		g._smash(g.player.position, false, "off course")


func _drop_them() -> void:
	dropped = true
	act = "apart"
	t = 0.0
	g.used["stage"] = true
	Snd.play("release", 3.0, 0.5)
	Snd.play("clunk", 2.0, 0.5)
	Snd.rumble(1.0, 0.6, 0.4)
	g.shake = maxf(g.shake, 0.7)
	g.score += 500
	for i: int in [0, 2]:
		var s := stacked[i]
		var where := s.global_transform
		_on().remove_child(s)
		add_child(s)
		s.global_transform = where


## They fall back, turn away from each other, and are gone.
func _let_go_of_them(dt: float) -> void:
	var p := g.player
	for i: int in [0, 2]:
		var s := stacked[i]
		if not is_instance_valid(s):
			continue
		var out := -1.0 if i == 0 else 1.0
		s.position += (p.vel - p.att.z * -14.0 * t + p.att.x * out * (7.0 + 3.0 * t)) * dt
		s.basis = (s.basis * Basis(Vector3.UP, -out * dt * 0.13 * minf(t, 2.0))).orthonormalized()
		s.show_fire(0.0, 0.0, dt)
		if t < 1.6 and randf() < dt * 40.0:
			g.fx.puff(s.position + s.basis * Vector3(-out * 2.0, 0, -18.0), p.vel + p.att.x * -out * 16.0, 1.0, 7.0, 0.6, Color(0.95, 0.97, 1.0), 0, 0.0, 0.0)
		if t > 12.0:
			s.queue_free()


# ---------------------------------------------------------------- coming home

## Meters from its feet to what is below.
func height() -> float:
	return g.player.position.y - STAND - _floor(g.player.position)


func _floor(q: Vector3) -> float:
	for pad in PADS:
		if _beside(q, pad) < 36.0:
			return DECK
	return World.floor_y(q.x, q.z)


func _beside(q: Vector3, pad: Vector3) -> float:
	var o := at(pad)
	return Vector2(q.x - o.x, q.z - o.z).length()


## Falling at v: how high up the engine has to burn at the latest.
static func latest(v: float) -> float:
	return v * v / (2.0 * ENGINE)


## With the engine on, the computer holds it to this: slower and slower, and a soft last step.
static func soft(h: float) -> float:
	return 2.4 + 0.94 * sqrt(18.0 * maxf(h - 3.0, 0.0))


## One moment of falling, with or without the engine.
func _sinks(v: float, h: float, burns: bool, dt: float) -> float:
	if burns:
		var to := soft(h)
		return maxf(v - ENGINE * dt, to) if v > to else minf(v + 9.81 * dt, to)
	return v + (9.81 - 9.81 * v * v / (FALL * FALL) * Craft.air(h)) * dt


## wait, now, hold, late: what the panel says about the engine.
func cue() -> String:
	var h := height()
	if on:
		return "hold" if latest(sink) < h * 1.06 + 12.0 else "late"
	if fuel <= 0.0:
		return "empty"
	if latest(sink) > h * 1.06 + 12.0:
		return "late"
	return "now" if h < latest(sink) * 1.5 + 60.0 else "wait"


func _home(dt: float) -> void:
	var p := g.player
	var h := height()
	var was := on
	on = _pressed() and fuel > 0.0 and h < 6000.0
	if Snd.easy() and fuel > 0.0 and not on and h < latest(sink) * 1.22 + 40.0 and h > 0.5:       # SIMPLE: the computer won't watch it fall
		on = true
		if not helped and h > 60.0:
			helped = true
			g.say_feed("THE COMPUTER LIT THE ENGINE", Pix.GOLD)
	if on:
		fuel = maxf(fuel - dt / BURN_S, 0.0)
		g.used["burn"] = true
		if not was:
			Snd.play("light", 0.0, 0.7)
			Snd.rumble(0.7, 0.5, 0.3)
		if fuel <= 0.0:
			g.say_feed("OUT OF FUEL", Pix.RED)
			Snd.play("empty", 0.0, 0.6)
	sink = _sinks(sink, h, on, dt)
	var s := (g.pad.steer as Vector2).limit_length(1.0)
	if s.length() > 0.3:
		g.used["fins"] = true
	var most := clampf(4.0 + h * 0.045, 4.0, 60.0)
	var to := Vector3(s.x, 0, -s.y) * most
	if Snd.easy():                                    # SIMPLE: it leans towards the platform a little by itself
		var o := at(PADS[0]) - p.position
		to += (Vector3(o.x, 0, o.z) * 0.10).limit_length(most * 0.45) * (1.0 - 0.7 * s.length())
	var flat := Vector3(p.vel.x, 0, p.vel.z)
	var pull := ((to - flat) * 1.5).limit_length(16.0)
	flat += pull * dt
	lean = lean.lerp(pull * 0.018, 1.0 - exp(-4.0 * dt))
	p.att = stand(Vector3.UP + lean)
	p.vel = flat + Vector3.DOWN * sink
	p.speed = p.vel.length()
	p.position += p.vel * dt
	mine.show_fire((0.55 if sink < 40.0 else 0.8) if on else 0.0, air(), dt)
	mine.show_legs(dt, h < 420.0)
	_burning(p.position, h, on, dt)
	_other(dt)
	g.shake = maxf(g.shake, 0.22 if on else 0.10 * clampf(sink / FALL, 0.0, 1.0))
	h = height()
	if h > 0.0:
		return
	var out := _beside(p.position, PADS[0])
	if out > PAD_R and _beside(p.position, PADS[1]) < PAD_R:
		out = 30.0                                    # the wrong one, but it stands
	if out <= PAD_R and h > -12.0 and sink < HARD and flat.length() < 7.0:
		_down(out)
	else:
		var wet := _floor(p.position) <= 0.05
		if out <= PAD_R:
			g.say_feed("TOO FAST", Pix.RED)
		g._smash(Vector3(p.position.x, maxf(p.position.y - STAND, _floor(p.position)), p.position.z), wet, "landing")


func _burning(where: Vector3, h: float, burns: bool, dt: float) -> void:
	if not burns:
		return
	if h < 90.0:
		_smoke_below(dt, Vector3(where.x, _floor(where) + 1.0, where.z), 1.1 * (1.0 - h / 90.0) + 0.15)
	else:
		gas_t -= dt
		if gas_t <= 0.0:
			gas_t = 0.05
			g.fx.puff(where + Vector3.DOWN * 62.0, Vector3.DOWN * 20.0 + Fx.anywhere() * 3.0, 2.5, 9.0, 1.4, Color(0.90, 0.90, 0.93), 0, 0.0, 0.8)


## The other one needs nobody.
func _other(dt: float) -> void:
	if not is_instance_valid(other) or other_down:
		return
	var o := at(PADS[1])
	var h := other.position.y - STAND - DECK
	other_on = other_on or h < latest(other_v) * 1.35 + 30.0
	other_v = _sinks(other_v, h, other_on, dt)
	var to := Vector3(o.x - other.position.x, 0, o.z - other.position.z)
	other.position += to * (1.0 - exp(-0.11 * dt)) + Vector3.DOWN * other_v * dt
	if h < 500.0:
		other.position += to * (1.0 - exp(-0.8 * dt))
	other.show_fire(0.7 if other_on else 0.0, 1.0, dt)
	other.show_legs(dt, h < 420.0)
	if other_on and h < 70.0:
		_smoke_below(dt, o + Vector3.UP * (DECK + 1.0), 0.9)
	if h <= 0.0:
		other_down = true
		other.position = o + Vector3.UP * (DECK + STAND)


func _down(out: float) -> void:
	var p := g.player
	act = "down"
	t = 0.0
	land_v = sink
	land_off = out
	on = false
	p.position.y = DECK + STAND
	p.vel = Vector3.ZERO
	p.speed = 0.0
	p.att = stand(Vector3.UP)
	g.score += 2000 + int(maxf(PAD_R - out, 0.0) * 60.0) + int((HARD - sink) * 100.0)
	g.say_feed("TOUCHDOWN  %.1f M FROM THE MIDDLE" % out, Pix.GREEN)
	Snd.play("clunk", 3.0, 0.5)
	Snd.rumble(0.9, 0.5, 0.3)
	g.shake = maxf(g.shake, 0.6)


func _stand_there(dt: float) -> void:
	mine.show_fire(0.0, 1.0, dt)
	mine.show_legs(dt, true)
	_other(dt)
	if other_down:
		other.show_fire(0.0, 1.0, dt)
	if t < 5.0 and randf() < dt * 9.0:
		g.fx.puff(g.player.position + Vector3(randf_range(-2, 2), -25, randf_range(-2, 2)), Vector3(1.5, 2.0, 0), 1.6, 7.0, 2.4, Color(0.75, 0.75, 0.78), 0, 2.0, 0.6)


# ---------------------------------------------------------------- up there

func _orbit(dt: float) -> void:
	var p := g.player
	p.speed = 7650.0                                  # (what the panel says: the picture need not move so fast)
	p.position += p.vel * dt
	stacked[0].show_fire(0.55 if t < 2.4 else 0.0, 0.0, dt)
	for i in 2:                                       # its cover opens and drifts away
		var k := maxf(t - 3.6, 0.0)
		shells[i].position = Vector3(k * 2.6, 0, k * 0.5)
		shells[i].rotation.y = -0.10 * k
		shells[i].visible = k < 30.0
		wings[i].visible = t > 6.5
		wings[i].scale.x = lerpf(0.02, 1.0, smoothstep(6.5, 11.0, t))
	if t > 3.6 and t - dt <= 3.6:
		Snd.play("clunk", -8.0, 0.6)
	top.rotation.z += dt * 0.02


## The sortie is won: it goes on as it was.
func coast(dt: float) -> void:
	fly(dt)
	if g.state_t > 5.0 and g.state_t - dt <= 5.0:
		g.over.emit(g.result(true))


# ---------------------------------------------------------------- what others ask

## [place, basis, field of view]
func rig() -> Array:
	var p := g.player.position
	match act:
		"base":
			return _see_from(at(BASE) + Vector3(118.0 + t * 0.7, 22.0, 205.0).rotated(Vector3.UP, look), p + Vector3.UP * 16.0, 48.0)
		"climb":
			if t < 9.0:
				return _see_from(at(BASE) + Vector3(140, 20, 235).rotated(Vector3.UP, look), p + Vector3.UP * 8.0, 50.0)
			var a := tilt_at(t)
			var back := -way().rotated(Vector3.UP, look)
			return _see_from(p + back * 150.0 + Vector3.UP * lerpf(14.0, 74.0, a), p + (Vector3.UP + way() * a).normalized() * 12.0, 56.0)
		"apart":
			var back := -way().rotated(Vector3.UP, look)
			return _see_from(p + back * (165.0 + t * 9.0) + Vector3.UP * 88.0 + Vector3.RIGHT * t * 5.0, p, 56.0)
		"home":
			var h := height()
			var k := smoothstep(50.0, 800.0, h)
			var arm := Vector3(0, lerpf(20.0, 90.0, k), lerpf(135.0, 104.0, k)).rotated(Vector3.UP, look)
			return _see_from(p + arm, p + Vector3.DOWN * lerpf(6.0, 108.0, k), lerpf(54.0, 74.0, k))
		"down":
			var mid := at((PADS[0] + PADS[1]) * 0.5)
			var a := 0.35 - t * 0.035 + look
			return _see_from(mid + Vector3(sin(a) * 265.0, 52.0, cos(a) * 265.0), mid + Vector3.UP * 44.0, 48.0)
	var turn := 1.25 - t * 0.045 + look
	return _see_from(p + Vector3(sin(turn) * 40.0, 22.0, cos(turn) * 40.0), p + Vector3.DOWN * 3.0, 58.0)


static func _see_from(from: Vector3, to: Vector3, fov: float) -> Array:
	return [from, Basis.looking_at(to - from, Vector3.UP), fov]


## For the scope: where he is (-1..1 each way), and how wide the ring is.
func scope() -> Array:
	if act == "climb":
		return [off, RING]
	var o := g.player.position - at(PADS[0])
	var reach := clampf(height() * 0.22, 70.0, 900.0)
	return [(Vector2(o.x, -o.z) / reach).limit_length(1.0), PAD_R / reach]


## Seconds to go, as the big figure shows them; -1 = no countdown.
func count() -> int:
	if act != "base" or not ready_to:
		return -1
	return 3 if lit_t < 0.0 else clampi(ceili(3.0 - lit_t), 0, 3)


func sounds() -> void:
	var here: bool = g.state in ["fly", "won"]
	var ear := smoothstep(0.02, 0.4, Craft.air(g.cam.position.y))
	var k := 0.0
	match act:
		"base": k = 1.0 if lit_t >= 0.0 else 0.0
		"climb": k = 1.0 if t < CLIMB_S else 0.3
		"home": k = 0.6 if on else 0.0
	Snd.loop("engine", -60.0, 1.0)
	Snd.loop("burner", linear_to_db(maxf(ear * k * 0.55, 0.0011)) if here and k > 0.0 else -60.0, 0.52)


## What the results take off for a poor ring, a hard or crooked landing, and a computer that had to help.
func faults() -> float:
	var sloppy := 1.0 - good / maxf(all, 1.0)
	return sloppy * 14.0 + clampf((land_off - 5.0) * 0.6, 0.0, 14.0) + clampf(land_v - 4.0, 0.0, 6.0) + (5.0 if helped else 0.0)


# ---------------------------------------------------------------- the story

## Something more important is about to be said.
func _quiet() -> void:
	g.radio.clear()
	if not g.saying.is_empty():
		g.saying.long = g.said_t
		if Snd.me:
			Snd.me.talker.stop()


## The steps of its sortie. True = go on.
func step(s: Dictionary) -> bool:
	match String(s.t):
		"base": _start_base()
		"ready":                                      # when they have said everything
			ready_to = g.radio.is_empty()
			return ready_to
		"lit": return lit_t >= 0.0
		"off": return act == "climb"
		"above": return g.player.position.y > float(s.m)
		"dry": return act == "climb" and t > CLIMB_S
		"drop":                                       # he presses it, or it goes by itself after a while
			if act == "climb" and (_pressed() or t > CLIMB_S + 12.0):
				_drop_them()
			return act == "apart"
		"home": _start_home()
		"now":                                        # time to burn
			if act == "home" and cue() == "wait":
				return false
			_quiet()
		"down": return act == "down" and other_down
		"orbit": _start_orbit()
	return true
