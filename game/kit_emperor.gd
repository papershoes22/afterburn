extends Diver
## EMPEROR, the bird that dives deepest: a barrel nothing can crush. Clumsy in the air; under water it is faster than anything else we have, and it goes down to the bottom of the trench.
## What only it has down there: THE SONAR (the trick button, tapped: a wave runs out, the walls shine up for a moment, and everything that lives comes back orange), THE SHOCK (held: whoever has hold of it lets go),
## a gun that shoots needles through the water, and with the afterburner a third more speed, downwards or up (`_rush`).

const PING_FAST := 300.0          # m/s its wave
const PING_FAR := 620.0
const PING_AGAIN := 3.2
const SHOCK_FAR := 78.0
const SHOCK_AGAIN := 13.0
const NEEDLE_S := 0.105           # a needle that often ...
const NEEDLE_V := 330.0
const NEEDLE_FAR := 330.0
const NEEDLE := 9.0               # ... and what it does

var ping_at := Vector3.ZERO
var ping_r := 0.0                 # how far the wave is (0: there is none)
var ping_t := 0.0
var shock_t := 0.0
var needle_t := 0.0
var hot := 0.0
var hot_out := false
var back := 0                     # how many answered the last call
var wave_got := {}                # ... and whom the wave has got to already
var heard_at: Array[Dictionary] = []      # what else answered, for a while: {at, says, t}
var flash_t := 0.0
var steps_t := 0.0
var saved := false                # the three of LIMPET are aboard
var boat: Node3D                  # LIMPET
var boat_at := Vector3.ZERO
var hold_t := 0.0                 # how long he has been standing beside her
var look_t := 0.0                 # so long he is made to look at what has opened behind him


func _init(game: Game) -> void:
	super(game)
	name_is = "emperor"
	pace = Vector2(9.0, 88.0)
	turns = 1.25
	tail = 0.70
	rises = 1.05
	steep = 1.42
	weight = 34.0
	tubes_n = 6
	tubes = 6.0
	loads_s = 11.0
	crush = 11400.0
	lamp_k = 1.9
	gauge_top = 106.0
	out_says = "PULL UP: OUT OF THE WATER"
	lamp_weak = 0.0060
	feet = Vector3(0, 0.12, 8.0)


func again() -> void:
	super()
	hot = 0.0
	hot_out = false


## Up there the button is the same as DIPPER's. Down here it is the sonar, and held it is the shock; up and out he goes by hand.
func trick(held: bool) -> void:
	if not under:
		super(held)
		return
	if held:
		_shock()
	else:
		_ping()


func _rush(v: float) -> float:
	var p := g.player
	var on: bool = p.push > 0.6 if Snd.easy() else p.lever > 1.0
	if gripped > 0.0:
		return 6.0
	if on and by_itself != 1:
		g.used["kit_emperor_rush"] = true
		return v * (1.28 if pitch < 0.5 else 1.28 + 0.60 * smoothstep(0.5, 1.1, pitch))      # (blowing its tanks: up it goes like a cork)
	return v


# ---------------------------------------------------------------- the sonar

func _ping() -> void:
	if ping_t > 0.0:
		Snd.play("empty", -12.0)
		return
	ping_t = PING_AGAIN
	ping_at = g.player.position
	ping_r = 0.5
	wave_got.clear()
	back = 0
	g.used["kit_emperor_ping"] = true
	Snd.play("sonar", 1.0)
	Snd.rumble(0.2, 0.5, 0.12)


func _wave(dt: float) -> void:
	ping_t = maxf(ping_t - dt, 0.0)
	if ping_r <= 0.0:
		return
	var was := ping_r
	ping_r += PING_FAST * dt
	back += g.beasts.called(ping_at, was, ping_r, wave_got)
	for f in g.foes:                                  # ships and submarines answer as well
		if f.kind == "sea" and f.alive() and f.position.distance_to(ping_at) < ping_r and not wave_got.has(f.get_instance_id()):
			wave_got[f.get_instance_id()] = true
			heard_at.append({"at": f.position, "says": f.t.title, "t": 6.0})
			back += 1
			Snd.play("ping", -9.0, 1.3)
	if is_instance_valid(boat) and boat_at.distance_to(ping_at) >= was and boat_at.distance_to(ping_at) < ping_r:
		heard_at.append({"at": boat_at, "says": "LIMPET", "t": 9.0})
		Snd.play("ping", 0.0, 1.5)
		Snd.play("ping", -2.0, 1.5, 0.35)
		Snd.play("ping", -4.0, 1.5, 0.70)
	if ping_r > PING_FAR:
		ping_r = 0.0
	g.world.ping(ping_at, ping_r)


# ---------------------------------------------------------------- the shock

func _shock() -> void:
	if shock_t > 0.0:
		g.hands.say("CHARGING: %d S" % ceili(shock_t), Pix.DIM)
		Snd.play("empty", -7.0)
		return
	shock_t = SHOCK_AGAIN
	flash_t = 0.7
	g.used["kit_emperor_shock"] = true
	Snd.play("zap", 3.0)
	Snd.rumble(1.0, 1.0, 0.4)
	g.shake = maxf(g.shake, 0.8)
	g.fx.light(g.player.position + Vector3.UP * 5.0, 170.0, 0.8, false, 2)
	var n := g.beasts.shocked(g.player.position, SHOCK_FAR)
	g.hands.say("SHOCK" if n == 0 else ("IT LETS GO" if gripped > 0.0 else "SHOCK: %d HIT" % n), Pix.BLUE)
	gripped = 0.0


func _arcs() -> void:
	var p := g.player
	for i in 7:
		var a := Fx.anywhere()
		var at := p.position + a * 6.0
		for k in 5:
			at += (a * 5.0 + Fx.anywhere() * 4.0)
			g.fx.puff(at, Fx.anywhere() * 3.0, 1.5 - k * 0.18, 0.2, 0.13, Color(0.55, 0.85, 1.6), 5)


# ---------------------------------------------------------------- needles

func trigger(dt: float) -> bool:
	if not under:
		return false
	needle_t -= dt
	if hot_out or needle_t > 0.0:
		return true
	needle_t = NEEDLE_S
	hot = minf(hot + 0.020, 1.0)
	if hot >= 1.0:
		hot_out = true
		Snd.play("jam", -4.0)
		g.hands.say("NEEDLE GUN TOO HOT", Pix.RED)
		return true
	var p := g.player
	var on := _aim_for()
	for s: float in [-1.0, 1.0] if int(g.clock / NEEDLE_S) % 2 == 0 else [1.0]:
		var q := Shot.new()
		q.pos = p.position + p.att * Vector3(0.34 * s, -0.66, -9.8) * float(g.plane.size)
		q.vel = (on + Fx.anywhere() * 0.006).normalized() * NEEDLE_V + p.vel * 0.5
		q.life = NEEDLE_FAR / NEEDLE_V
		q.dmg = NEEDLE
		q.mine = true
		q.col = Color(1.3, 1.6, 1.7)
		q.tall = 5.0
		q.fat = 0.16
		needles.append(q)
	g.fired += 1
	Snd.play("needle", -8.0, randf_range(0.94, 1.06))
	Snd.rumble(0.12, 0.22, 0.05)
	g.used["kit_emperor_needles"] = true
	return true


## Straight ahead; and if something is nearly there, right at it: at what is nearest to the cross.
func _aim_for() -> Vector3:
	var p := g.player
	var on := -p.att.z if not Snd.aims() else g.aim.dir()
	if on.dot(-p.att.z) < 0.90:
		on = -p.att.z
	var best := 0.085
	var out := on
	for f in g.foes:
		if not can_hit(f):
			continue
		var at := f.position if f.kind == "beast" else f.position + Vector3.DOWN * 2.0
		if f is Beast:
			at = (f as Beast)._nearest(p.position)
		var d := at.distance_to(p.position)
		if d > NEEDLE_FAR:
			continue
		var to := at + (f.vel - p.vel * 0.5) * (d / NEEDLE_V) - p.position
		var a := on.angle_to(to)
		if a < best + minf(4.0 / d, 0.10):
			best = a
			out = to.normalized()
	return out


func _fly_needles(dt: float) -> void:
	hot = maxf(hot - dt * (0.16 if not g.pad.fire or hot_out else 0.05), 0.0)
	if hot_out and hot < 0.25:
		hot_out = false
	for s: Shot in needles.duplicate():
		s.life -= dt
		var a := s.pos
		s.pos += s.vel * dt
		var spent := s.life <= 0.0 or s.pos.y > -0.5
		if not spent:
			for f in g.foes:
				if not can_hit(f):
					continue
				var hit: Variant = f.struck(a, s.pos)
				if hit != null:
					spent = true
					g.landed += 1
					g.fx.puff(hit, Fx.anywhere() * 5.0, 0.6, 2.2, 0.5, Color(0.75, 0.16, 0.14) if f.kind == "beast" else Color(0.9, 0.98, 1.0), 4, 3.0, 1.6)
					if f is Beast and (f as Beast).act == "hold":
						(f as Beast).hurt_in_hold += s.dmg * 2.0
					g.harm(f, s.dmg * (0.45 if f.kind == "sea" else 1.0), hit)
					break
		if not spent and Trench.room(s.pos) < 0.0:
			spent = true
			g.fx.puff(a, Trench.away(a) * 6.0, 0.5, 2.8, 0.8, Color(0.62, 0.60, 0.55), 4, 1.0, 1.2)
		if spent:
			needles.erase(s)
		elif fmod(s.life, 0.05) < dt:
			g.fx.puff(s.pos, Vector3.ZERO, 0.16, 0.5, 0.45, Color(0.80, 0.94, 1.0), 4, 1.5, 1.0)


# ---------------------------------------------------------------- CHALLENGER DEEP

const BESIDE := 34.0              # so near LIMPET he has to stand still ...
const STILL := 14.0               # ... this slow (m/s)
const TAKES_S := 7.0


func _story(s: Dictionary) -> bool:
	var p := g.player
	var d := -p.position.y
	match String(s.k):
		"send":
			_send(s.what)
			return true
		"rid":                                        # driven off, or left behind
			var b: Beast = sent.get(s.what)
			return b == null or not is_instance_valid(b) or b.gone or b.leaves or b.dying >= 0.0 or d > float(s.m)
		"light":                                      # until he has found out what it is
			var b: Beast = sent.get("angler")
			if b == null or not is_instance_valid(b) or b.gone:
				return true
			mark_at = b.lure
			mark_says = "A LIGHT"
			if b.act in ["strike", "after", "shy"] or b.dying >= 0.0 or d > 2500.0:
				mark_at = Vector3.INF
				return g.step_t > 1.0
			return false
		"held":
			var b: Beast = sent.get("kraken")
			return b == null or not is_instance_valid(b) or b.gone or b.act == "hold" or b.leaves or b.dying >= 0.0 or d > 4300.0
		"loose":
			var b: Beast = sent.get("kraken")
			return b == null or not is_instance_valid(b) or b.gone or b.act != "hold"
		"beside":
			if is_instance_valid(boat):
				mark_at = boat_at                         # (from anywhere down there: the trench is five kilometres long, and dark)
				mark_says = "LIMPET"
				return boat_at.distance_to(p.position) < BESIDE + 30.0
			return true
		"aboard":
			var near := boat_at.distance_to(p.position) < BESIDE
			hold_t = clampf(hold_t + g.step_dt * (1.0 if near and fast < STILL else -0.5), 0.0, TAKES_S)
			mark_says = "LIMPET: %d OF 3 ABOARD" % mini(int(hold_t / TAKES_S * 3.0), 3) if near and fast < STILL else ("SLOWER" if near else "NEARER")
			if hold_t >= TAKES_S:
				saved = true
				mark_at = Vector3.INF
				g.score += 5000
				g.say_feed("THREE ABOARD  +5000", Pix.GREEN)
				Snd.play("accept", 0.0, 0.7)
				return true
			return false
		"wake":
			if g.beasts.eye:
				g.beasts.eye.wake()
				look_t = 3.6
			_send("serpent")
			return true
	return true


## All of it lies where the story wants it, and nobody comes by chance.
func _scene() -> void:
	super()
	g.beasts.story = true
	g.beasts.laid = true
	g.beasts.eye_told = true
	for q: Array in [["shoal", 36.0, 850.0, 0.1], ["shoal", 84.0, 500.0, -0.3], ["manta", 95.0, 300.0, 0.1], ["whale", 175.0, 500.0, 0.0], ["jelly", 370.0, 300.0, 0.1], ["string", 2150.0, 0.0, 0.2], ["jelly", 4650.0, 0.0, 0.0], ["string", 8800.0, 0.0, 0.1]]:
		g.beasts.put(q[0], q[1], q[2], q[3])
	g.beasts.things()
	var o := Trench.here(g.player.position)
	boat_at = o + Vector3(Trench.mid(-150.0, Trench.FLOOR) + 46.0, -Trench.FLOOR, -150.0)
	boat_at.y = Beasts.ground(boat_at) + 2.6
	boat = g.beasts._stands("limpet", 1.5)
	g.beasts.add_child(boat)
	boat.position = boat_at
	boat.basis = Basis(Vector3.UP, 2.3) * Basis(Vector3.BACK, 0.16) * boat.basis


func _send(what: String) -> void:
	var p := g.player
	var o := p.position - Trench.here(p.position)
	var on := -1.0 if absf(yaw) < PI * 0.5 else 1.0   # (ahead of him along the trench)
	var q := Vector3.ZERO
	match what:
		"shark": q = _mid(clampf(o.z + on * 170.0, -2000, 2000), -p.position.y + 60.0)
		"angler": q = _mid(clampf(o.z + on * 330.0, -2000, 2000), maxf(-p.position.y + 260.0, 1560.0))
		"kraken": q = _mid(clampf(o.z + on * 190.0, -2000, 2000), -p.position.y + 170.0)
		"serpent": q = _mid(clampf(o.z + on * 240.0, -2000, 2000), -p.position.y + (260.0 if not saved else -40.0))
	if sent.has(what) and is_instance_valid(sent[what]) and not (sent[what] as Beast).gone:
		g.beasts._gone(sent[what])
	var b := g.beasts.hatch(what, q)
	sent[what] = b
	if what == "angler":
		b.way = (p.position - q).normalized()
	if what in ["shark", "kraken"]:
		b.act_t = 4.0
	if what == "serpent" and saved:                   # it has heard what has woken up, and it comes up with him
		b.known = 5.0


# ---------------------------------------------------------------- every moment

func always(dt: float) -> void:
	super(dt)
	_wave(dt)
	_fly_needles(dt)
	if under:                                         # (the panel's bar for the gun is this one's now)
		g.heat = hot
		g.jammed = hot_out
	look_t = maxf(look_t - dt, 0.0)
	shock_t = maxf(shock_t - dt, 0.0)
	flash_t = maxf(flash_t - dt, 0.0)
	if flash_t > 0.25:
		_arcs()
	for q in heard_at.duplicate():
		q.t = float(q.t) - dt
		if float(q.t) <= 0.0:
			heard_at.erase(q)


func away() -> void:
	super()
	needles.clear()
	heard_at.clear()
	g.world.ping(Vector3.ZERO, 0.0)
	if is_instance_valid(boat):
		boat.queue_free()


## The hill opens: for a moment the picture is about that, and he is in front of it.
func rig(which: String) -> Array:
	if look_t <= 0.0 or g.beasts.eye == null or not which in ["chase", "cockpit", "top"]:
		return super(which)
	var p := g.player.position
	var at := g.beasts.eye.position + Vector3.UP * 16.0
	var off := (p - at) * Vector3(1, 0, 1)
	off = off.normalized() if off.length() > 1.0 else Vector3.BACK
	var from := p + off * 46.0 + Vector3.UP * 26.0
	return [from, Basis.looking_at(at.lerp(p, 0.25) - from, Vector3.UP), 62.0]


func tips() -> Array:
	if not under:
		return [["kit_emperor_in", 4.0, "OVER THE SEA, %s: IT DIVES IN.  OR JUST FLY INTO IT" % Main.key("seat")]]
	return [["kit_emperor_ping", 0.0, "%s: THE SONAR.  IT LIGHTS UP THE DARK" % Main.key("seat")], ["kit_emperor_needles", 12.0, "%s: NEEDLE GUN.  %s: TORPEDO" % [Main.key("fire"), Main.key("rocket")]],
		["kit_emperor_shock", 24.0, "HOLD %s: A SHOCK.  IT LETS GO" % Main.key("seat")], ["kit_emperor_rush", 36.0, "%s: ALL IT HAS, DOWN OR UP" % Main.key("boost")]]


func draw(c: Control, w: float, h: float) -> void:
	super(c, w, h)
	if not deep():
		return
	var hud := c.get_parent() as Hud
	var o := Vector2(w - 168.0, 71.0 + roundf(makes_room))
	Pix.panel(c, Rect2(o, Vector2(164, 25)), Color(0.03, 0.09, 0.13, 0.62), Color(0.3, 0.45, 0.55, 0.7))
	Pix.text(c, o + Vector2(5, 5), "%s: SONAR" % Main.key("seat"), Pix.PAPER if ping_t <= 0.0 else Pix.DIM)
	Pix.text(c, o + Vector2(5, 15), "HOLD: SHOCK", Pix.PAPER if shock_t <= 0.0 else Pix.DIM)
	for q: Array in [[1.0 - ping_t / PING_AGAIN, 6.0, Pix.GREEN], [1.0 - shock_t / SHOCK_AGAIN, 16.0, Pix.BLUE]]:
		c.draw_rect(Rect2(o.x + 96.0, o.y + float(q[1]), 62, 4), Color(0.25, 0.29, 0.34))
		c.draw_rect(Rect2(o.x + 96.0, o.y + float(q[1]), roundf(62.0 * clampf(q[0], 0.0, 1.0)), 4), q[2] if float(q[0]) >= 1.0 else Pix.DIM)
	for q in heard_at:                                # what has answered
		if mark_at.is_finite() and mark_at.distance_to(q.at) < 5.0:
			continue
		var p := hud._see(q.at)
		var says := "%s %d M" % [q.says, int((q.at as Vector3).distance_to(g.player.position))]
		if p.z > 0.0 and p.x > 8.0 and p.x < w - 8.0 and p.y > 8.0 and p.y < h - 8.0:
			hud._ring(c, Vector2(p.x, p.y).round(), 5.0, Pix.GREEN)
			Pix.text(c, Vector2(p.x, p.y + 9.0).round(), says, Pix.GREEN, 1, 1)
		else:
			hud._edge(c, p, Pix.GREEN, w, h, 6.0)
	# ---- the cross for the needle gun
	var at := hud._see(g.player.position - g.player.att.z * 300.0)
	if at.z > 0.0 and not Snd.aims():
		hud._ring(c, Vector2(at.x, at.y).round(), 7.0, Pix.PAPER if not hot_out else Pix.RED)
