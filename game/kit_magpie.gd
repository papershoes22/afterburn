extends Kit
## MAGPIE, the radar thief. The trick button, tapped: its pods fill the air with noise, and whatever needs a radar near it is blind; every fighter knows then
## where it is. Held: the missile nearest to it turns round and flies back to whoever has fired it. Its own missiles fly to any radar that is switched on,
## however far to the side; what it has blinded is switched off, and no target for them.

const FAR := 2500.0               # so far its noise reaches (m)
const LASTS := 26.0               # seconds the pods can keep it up ...
const CHARGES := 34.0             # ... and how long their windmills need to fill them again
const AGAIN := 0.30               # run dry, they need so much before it goes on
const TURNS := 0.22               # what turning a missile round takes
const WAITS := 6.0                # seconds until the next one
const CATCHES := 1700.0           # so near a missile has to be for that
const PUNCH := 200.0              # what it does there: a mast takes one, a radar dome two
const DIVES := 1300.0             # up to here it flies high, then it goes down on it
const LAUNCHERS: Array[String] = ["sam", "roof_sam"]                        # blind without a radar
const GUNS: Array[String] = ["flak", "roof_gun", "destroyer", "cruiser"]      # they shoot on by eye, and badly
const SWITCHED_OFF: Array[String] = ["sam", "roof_sam", "flak", "roof_gun"]      # in the noise these switch their radar off: no target
## Everything that has a radar, and how far away (m) one of its own missiles hears that. The guns' are small.
const RADARS := {"mast": 9000.0, "radome": 9000.0, "cruiser": 9000.0, "destroyer": 7000.0, "sam": 7000.0, "roof_sam": 5000.0, "flak": 3400.0, "roof_gun": 2600.0}

var on := false
var power := 1.0
var dry := false
var turn_t := 0.0
var aim_t := 0.0
var next: Foe                     # the radar its next missile would fly to
var asked: Foe                    # ... and to which one has just been let go
var out: Array[Missile] = []      # those that are on their way
var turned: Missile               # the last one he has turned round,
var home := Vector3.ZERO          # where to (ZERO: it has come round),
var turned_t := 0.0               # and how long ago
var hum := 0.0


func tricky() -> bool:
	return true


func fresh() -> void:
	on = false
	power = 1.0
	dry = false
	turn_t = 0.0


func trick(held: bool) -> void:
	if held:
		_turn_one()
	elif on:
		_switch(false)
	elif dry:
		g.hands.say("THE PODS ARE EMPTY.  A MOMENT", Pix.GOLD)
		Snd.play("empty", -6.0)
	elif not g.player.wheels:
		_switch(true)


func _switch(to: bool) -> void:
	on = to
	g.used["kit_magpie_jam"] = true
	Snd.play("charge" if on else "detent", -9.0, 1.5 if on else 0.8)
	g.hands.say("JAMMING.  FIGHTERS SEE YOU NOW" if on else "QUIET AGAIN", Pix.GOLD if on else Pix.PAPER)


## Blind right now, because of us?
func blinds(f: Foe) -> bool:
	return on and f.side == 1 and f.type in LAUNCHERS and f.position.distance_to(g.player.position) < FAR


func seen(f: Foe) -> float:
	if not on:
		return 1.0
	return 0.0 if blinds(f) else (4.0 if f.kind == "air" else 1.0)


## Their gunners without a radar: near it they aim by eye.
func blur(f: Foe) -> float:
	return 5.0 if on and f.type in GUNS and f.position.distance_to(g.player.position) < FAR else 1.0


func tick(dt: float) -> void:
	turn_t = maxf(turn_t - dt, 0.0)
	if on:
		power = maxf(power - dt / LASTS, 0.0)
		for f in g.foes:
			if f.kind == "air" and f.side == 1:       # nobody waits for his turn any more
				f.hunt = true
			elif blinds(f):
				f.knows = 0.0
		if power <= 0.0:
			dry = true
			_switch(false)
			g.hands.say("THE PODS ARE EMPTY", Pix.RED)
		elif g.player.wheels:
			_switch(false)
	else:
		power = minf(power + dt / CHARGES, 1.0)
		dry = dry and power < AGAIN
	aim_t -= dt
	if aim_t <= 0.0:
		aim_t = 0.15
		next = _find()


# ---------------------------------------------------------------- their missiles

## The nearest one that is on its way to us, or null.
func _nearest() -> Missile:
	var best: Missile = null
	var far := CATCHES
	for m in g.rockets:
		var d := m.position.distance_to(g.player.position)
		if not m.mine and not m.lost and m.target == g.player and d < far:
			far = d
			best = m
	return best


func _turn_one() -> void:
	var m := _nearest()
	if m == null or turn_t > 0.0 or power < TURNS:
		g.hands.say("NO MISSILE NEAR ENOUGH" if m == null else ("THE PODS NEED %d S MORE" % ceili(turn_t) if turn_t > 0.0 else "NOT ENOUGH POWER FOR THAT"), Pix.DIM if m == null else Pix.GOLD)
		Snd.play("empty", -6.0)
		return
	g.used["kit_magpie_turn"] = true
	turn_t = WAITS
	power -= TURNS
	var who := _fired_by(m)
	m.mine = true
	m.credit = true
	m.target = who
	m.life = 10.0
	turned = m
	turned_t = 0.0
	home = who.position - m.position if who else -m.vel
	m.turn = 0.0
	if who and who.kind in ["site", "bot"]:           # it comes back with everything it had for us
		m.punch = PUNCH
	g.score += 200
	g.say_feed("IT TURNS ROUND" + (": BACK TO THE %s" % who.t.title if who else ""), Pix.GREEN)
	g.fx.light(m.position, 60.0, 0.25)
	Snd.play("locked", -3.0, 1.4)
	Snd.rumble(0.5, 0.2, 0.15)


## Round in a flat bend first: straight over, a low one would dive into the ground.
func _bring_round(m: Missile, dt: float) -> void:
	var flat := Vector3(m.vel.x, 0, m.vel.z).normalized()
	var off := flat.signed_angle_to(Vector3(home.x, 0, home.z), Vector3.UP)
	m.vel = (flat.rotated(Vector3.UP, clampf(off, -4.2 * dt, 4.2 * dt)) + Vector3.UP * 0.15).normalized() * m.vel.length()
	if absf(off) < 0.4:
		m.turn = 4.5
		home = Vector3.ZERO


## Who has fired it: noted when it is new (always). Gone meanwhile? Then the next of the same kind.
func _fired_by(m: Missile) -> Foe:
	var was: Variant = instance_from_id(int(m.get_meta("from", 0))) if m.has_meta("from") else null
	return was if was is Foe and (was as Foe).alive() else _next_to(m.by, m.position)


func _next_to(type: String, at: Vector3) -> Foe:
	var best: Foe = null
	for f in g.foes:
		if f.side == 1 and f.alive() and f.type == type and (best == null or f.position.distance_squared_to(at) < best.position.distance_squared_to(at)):
			best = f
	return best


# ---------------------------------------------------------------- and its own

func _is_on(f: Foe) -> bool:
	return f.side == 1 and f.type in RADARS and f.alive() and not f.shut and not f.dark and not _silenced(f)


func _silenced(f: Foe) -> bool:
	return on and f.type in SWITCHED_OFF and f.position.distance_to(g.player.position) < FAR


## The radar it hears best: near, and not too far to the side. The one he has picked himself comes first. One missile for each.
func _find() -> Foe:
	if is_instance_valid(g.choice.who) and _is_on(g.choice.who):
		return g.choice.who
	var best: Foe = null
	var least := 1e9
	for f in g.foes:
		if not _is_on(f) or out.any(func(m: Missile) -> bool: return is_instance_valid(m) and m.target == f):
			continue
		var to := f.position - g.player.position
		var worth := to.length() * (1.0 + 0.6 * g.player.ahead().angle_to(to)) + (4000.0 if f.type in GUNS and f.kind != "sea" else 0.0)      # (launchers first)
		if to.length() < float(RADARS[f.type]) and worth < least:
			least = worth
			best = f
	return best


## A radar needs no lock and no nose on it. Whatever else is in the sights gets its missile as from any other plane.
func release() -> bool:
	if g.arm != "missile" or g.lock >= 1.0 and is_instance_valid(g.mark) and not g.mark.type in RADARS:
		return false
	next = _find()
	if next == null:
		var off := is_instance_valid(g.mark) and _silenced(g.mark)
		g.hands.say("IT IS SWITCHED OFF WHILE YOU JAM" if off else "NO RADAR IS SWITCHED ON", Pix.GOLD)
		Snd.play("empty", -7.0)
		return true
	if g.rack >= 1.0:                                 # (Stage.missile_away does the rest: for whatever is locked)
		g.mark = next
		g.lock = 1.0
		asked = next
		g.used["kit_magpie_radar"] = true
	return false


func always(dt: float) -> void:
	for m in g.rockets:
		if m.mine and asked and m.target == asked and not m in out:
			m.life = 34.0
			m.top = 560.0
			m.punch = PUNCH if asked.kind == "site" else 0.0
			out.append(m)
		elif not m.mine and not m.has_meta("from"):
			var who := _next_to(m.by, m.position)
			m.set_meta("from", who.get_instance_id() if who else 0)
	asked = null
	turned_t += dt
	if is_instance_valid(turned) and turned_t < 5.0:
		turned.lost = false                           # (close to its target, and pointing away from it, any other one gives up)
		if home != Vector3.ZERO:
			_bring_round(turned, dt)
	for i in range(out.size() - 1, -1, -1):
		if not is_instance_valid(out[i]) or not out[i] in g.rockets:
			out.remove_at(i)
		else:
			_lead(out[i], dt)


## Far from its radar it keeps high, over the hills; then it goes down on it. (Somebody who switches off now is found all the same: it knows where he was.)
func _lead(m: Missile, dt: float) -> void:
	if not is_instance_valid(m.target):
		return
	var to := m.target.position - m.position
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() < DIVES:
		m.turn = 3.6
		return
	m.turn = 0.0
	var on_way := flat.normalized()
	var low := 0.0
	for i in 5:
		low = maxf(low, World.solid_y(m.position.x + on_way.x * i * 260.0, m.position.z + on_way.z * i * 260.0))
	var high := maxf(m.target.position.y + minf(flat.length() * 0.22, 1100.0), low + 170.0)
	var way := (on_way + Vector3.UP * clampf((high - m.position.y) * 0.0022, -0.5, 0.7)).normalized()
	var dir := m.vel.normalized()
	m.vel = dir.slerp(way, minf(1.0, 2.4 * dt / maxf(dir.angle_to(way), 0.001))).normalized() * m.vel.length()


# ---------------------------------------------------------------- what one sees and hears

func sounds(dt: float) -> void:
	hum = move_toward(hum, 1.0 if on and g.state == "fly" else 0.0, dt * 4.0)
	Snd.loop("beam", -30.0 + 6.0 * hum if hum > 0.02 else -60.0, 1.9 + 0.12 * sin(g.clock * 5.0))


func on_top() -> bool:
	return true


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	var at := Vector2(98, 4)
	var word := "ON" if on else ("DRY" if dry else ("FULL" if power >= 1.0 else ""))
	var col := (Pix.RED if power < 0.25 and fmod(hud.seen, 0.4) < 0.24 else Pix.GOLD) if on else (Pix.RED if dry else Pix.GREEN)
	Pix.panel(c, Rect2(at, Vector2(88, 13)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, at + Vector2(4, 3), "JAM", Pix.DIM if not on else Pix.GOLD)
	Pix.bar(c, at + Vector2(24, 4), 8, power, col, Color(0.2, 0.22, 0.28, 0.8), Vector2(3, 5))
	Pix.text(c, at + Vector2(86, 3), word, col, 1, 2)
	if g.player.wheels:
		return
	if _nearest() and turn_t <= 0.0 and power >= TURNS:
		Pix.text(c, Vector2(w * 0.5, h * 0.36 + 9.0), "HOLD %s: IT TURNS ROUND" % Main.key("seat"), Pix.GREEN, 1, 1)
	for f in g.foes:                                  # every radar he hears, also behind the hills (the guns' only when one of them is next: they are many)
		if not f.type in RADARS or f.side == 0 or not f.alive() or f.position.distance_to(g.player.position) > float(RADARS[f.type]) or f != next and f.type in GUNS and f.kind != "sea":
			continue
		var q := hud._see(Choice.middle(f))
		if q.z < 0.0 or f == g.mark and g.arm == "missile" and f != next:
			continue
		var p := Vector2(q.x, q.y).round()
		var listens := _is_on(f)
		var ink := Pix.GOLD if f == next else (Color(1.0, 0.76, 0.40, 0.65) if listens else Color(0.55, 0.60, 0.70, 0.65))
		for i in 3 if listens else 1:                 # waves, as long as it is switched on
			Pix.line(c, p + Vector2(-2 - i * 2, -4 - i * 3), p + Vector2(2 + i * 2, -4 - i * 3), ink)
		if f == next:
			Pix.text(c, p + Vector2(0, 5), "%.1f KM" % (f.position.distance_to(g.player.position) / 1000.0), ink, 1, 1)


func tips() -> Array:
	return [
		["kit_magpie_jam", 4.0, "%s: BLIND THEIR LAUNCHERS.  FIGHTERS SEE YOU THEN" % Main.key("seat")],
		["kit_magpie_radar", 16.0, "%s: THE MISSILE FINDS A RADAR BY ITSELF" % Main.key("rocket")],
		["kit_magpie_turn", 30.0, "A MISSILE COMES?  HOLD %s: IT TURNS ROUND" % Main.key("seat")],
	]


func away() -> void:
	Snd.loop("beam", -60.0, 1.0)
