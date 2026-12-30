extends Kit
## SUNBIRD, the laser plane. The trigger opens its bill, and out of its throat comes a ray that is there at once: nobody has to aim ahead of anybody. What it rests on
## burns: planes (after a moment a wing comes off), missiles on their way, guns, ships more slowly; walls only get black (bullets and light bring no house down).
## Every second of it makes heat. Too much, and it stays shut until the gills along its sides have let that out. A cloud on the way swallows the ray; haze and rain shorten it.
## The trick button, tapped: it guards him by itself: missiles that come from the front, and with its two long tail feathers those from behind and whoever sits on his tail
## (without that one fighter circled with it for twelve minutes, and neither got the other). Held: everything it has in one go, and then it has to cool.

const FAR := 2200.0               # so far it reaches in clear air (m)
const BURNS := 38.0               # what it does in a second close by; at the end of its reach half of that
const LASTS := 5.5                # seconds from cold to too hot ...
const COOLS := 8.0                # ... and back,
const WAITS := 0.35               # beginning so long after it has gone out
const AGAIN := 0.30               # too hot, it has to get down to this
const ALL_S := 1.5                # everything at once: so long,
const ALL := 5.5                  # ... and so many times as strong
const NEAR_NOSE := 15.0           # so many degrees off the cross it finds somebody by itself: a mirror turns faster than a big plane (from above: 24),
const HOLDS := 24.0               # and does not let go of him before this
const SEES := 42.0                # a missile may come from so far to the side,
const COMES := 1900.0             # and has to be so near
const MISSILE_S := 0.26           # so long that takes
const CUTS_S := 0.75              # a wing: so long on the same plane
const TAIL_FAR := 1000.0           # the feathers: so far,
const TAIL_WIDE := 40.0           # so many degrees to every side of straight back,
const TAIL := 13.0                # so strong,
const TAIL_LASTS := 10.0          # and so little heat
const FEATHER := Vector3(6.0, 0.34, 22.6)
const THROAT := Vector3(0, 0, -13.1)
const IN_CLOUD := 130.0           # metres of cloud it gets through
const SHIPS := 0.8
const TICK := 0.1                 # it burns in small bites: so often

var ray: Ray
var asks := false                 # he holds the trigger
var on := false
var guard := false
var heat := 0.0
var hot := false
var out_t := 0.0                  # seconds since it went out
var all_t := 0.0
var who: Foe                      # what it rests on,
var on_him := 0.0                 # and for how long
var shot: Missile
var on_it := 0.0
var bite_t := 0.0
var end := Vector3.ZERO
var stopped := ""                 # what the ray ends at: "" air, "cloud", "ground", "sea", "wall", "foe", "missile"
var glow := 0.0
var next: Foe                     # whom it would take now
var burnt := 0
var back: Ray                     # the ray from its tail:
var back_on := false
var back_end := Vector3.ZERO
var back_glow := 0.0
var back_side := 1.0
var back_shot: Missile
var back_who: Foe
var back_s := 0.0
var back_bite := 0.0


func _ready() -> void:
	ray = Ray.new()
	add_child(ray)
	back = Ray.new(Color(0.62, 0.45, 1.0), 0.7, 3.5)
	add_child(back)
	ray.show_from(Vector3(0, -4000, 0), Vector3(0, -4010, 0), 0.02, 0.0)      # (drawn once where nobody sees it: else the picture stands still at the first shot)


## Where walls or a runway have to go it is no use: light brings no house down (Game.gun_harm).
static func no_use(about: Dictionary) -> String:
	for s: Dictionary in about.get("steps", []):
		var what := String(s.get("half", s.get("of", "") if s.has("clear") else ""))
		if what == "runway":
			return "LIGHT CAN'T BREAK A RUNWAY"
		if what in Foe.BUILDINGS:
			return "LIGHT BRINGS NO WALLS DOWN"
	return ""


func tricky() -> bool:
	return true


func fresh() -> void:
	heat = 0.0
	hot = false
	all_t = 0.0
	who = null
	shot = null


func trigger(_dt: float) -> bool:
	asks = true
	return true


func trick(held: bool) -> void:
	if not held:
		guard = not guard
		g.used["kit_sunbird_guard"] = true
		Snd.play("accept" if guard else "detent", -7.0)
		g.hands.say("IT GUARDS YOU, IN FRONT AND BEHIND" if guard else "ONLY WHEN YOU SAY SO", Pix.GREEN if guard else Pix.PAPER)
	elif hot or heat > 0.55:
		g.hands.say("TOO HOT FOR THAT.  WAIT", Pix.GOLD)
		Snd.play("empty", -6.0)
	elif not g.player.wheels and all_t <= 0.0:
		all_t = ALL_S + 0.35                          # (the bill has to open first)
		g.used["kit_sunbird_all"] = true
		Snd.play("charge", -3.0, 1.2)
		g.hands.say("EVERYTHING AT ONCE", Pix.GOLD)


func tick(dt: float) -> void:
	var p := g.player
	all_t = maxf(all_t - dt, 0.0)
	next = _aims_at()
	var comes := _missile() if guard or asks or all_t > 0.0 else null
	var wants := (asks or all_t > 0.0 or comes != null) and not p.wheels
	if hot:
		if asks and g.gun_t <= 0.0:
			g.gun_t = 1.6
			g.hands.say("TOO HOT.  %d S" % ceili((heat - AGAIN) * COOLS), Pix.RED)
			Snd.play("empty", -8.0)
		wants = false
	asks = false
	_behind(dt)
	p.doors = move_toward(p.doors, 1.0 if wants or out_t < 0.5 and not hot else 0.0, dt * 4.5)
	var was := on
	on = wants and p.doors > 0.62
	if on:
		out_t = 0.0
		if not was:
			Snd.play("charge", -9.0, 2.0)
			Snd.rumble(0.35, 0.15, 0.12)
		_shine(comes, dt)
		heat = minf(heat + dt / (LASTS if all_t <= 0.0 else ALL_S * 1.05), 1.0)
		if heat >= 1.0:
			_too_hot()
	else:
		out_t += dt
		who = null
		shot = null
		on_him = 0.0
		on_it = 0.0
		if out_t > WAITS and not back_on:
			heat = maxf(heat - dt / COOLS, 0.0)
		if hot and heat <= AGAIN:
			hot = false
			Snd.play("detent", -5.0, 1.3)
			g.hands.say("COOL AGAIN", Pix.GREEN)


## With its feathers: a missile first, then whoever is close behind him.
func _behind(dt: float) -> void:
	var p := g.player
	var was := back_on
	back_on = false
	if not guard or hot or p.wheels or g.state != "fly":
		back_shot = null
		back_who = null
		return
	var best: Node3D = null
	var far := TAIL_FAR * lerpf(0.5, 1.0, clampf(g.veil.murk, 0.0, 1.0))
	for m in g.rockets:
		var to := m.position - p.position
		if not m.mine and not m.lost and m.target == p and to.length() < far and rad_to_deg(p.att.z.angle_to(to)) < TAIL_WIDE:
			far = to.length()
			best = m
	if best == null:
		for f in g.foes:
			var to := f.position - p.position
			if f.kind == "air" and _burns(f) and to.length() < far and rad_to_deg(p.att.z.angle_to(to)) < TAIL_WIDE:
				far = to.length()
				best = f
	if best != back_shot and best != back_who:
		back_s = 0.0
		back_side = signf((p.att.inverse() * (best.position - p.position)).x) if best else 1.0
		back_side = 1.0 if back_side == 0.0 else back_side
	back_shot = best as Missile
	back_who = best as Foe
	if best == null:
		return
	var from := _feather()
	var dir := (best.position - from).normalized()
	var had := stopped
	back_end = _ends(from, dir, from.distance_to(best.position))
	var free := stopped == ""
	stopped = had                                     # (that is the bill's own)
	back_on = true
	if not was:
		Snd.play("charge", -15.0, 2.6)
	heat = minf(heat + dt / TAIL_LASTS, 1.0)
	if heat >= 1.0:
		_too_hot()
		return
	if not free:
		return
	back_s += dt
	g.fx.sparks(best.position, 1, 26.0, best.get("vel"), Color(0.85, 0.75, 1.0))
	if back_shot:
		if back_s >= MISSILE_S * 1.8:
			_burn_missile(back_shot)
			back_shot = null
		return
	back_bite -= dt
	if back_bite <= 0.0:
		back_bite = TICK
		g.fx.light(back_who.position, 40.0, 0.14, true)
		g.gun_harm(back_who, TAIL * TICK * float(back_who.t.get("armor", 1.0)), back_who.position)


func _feather() -> Vector3:
	return g.player.position + g.player.att * (FEATHER * Vector3(back_side, 1, 1)) * float(g.plane.size)


func _too_hot() -> void:
	var p := g.player
	hot = true
	all_t = 0.0
	Snd.play("jam", -3.0, 0.8)
	g.hands.say("TOO HOT.  IT HAS TO COOL DOWN", Pix.RED)
	for s: float in [-1.0, 1.0]:                      # the gills blow it out
		for i in 5:
			g.fx.puff(p.position + p.att * Vector3(3.2 * s, 0.4, -2.0 + i * 1.9), p.vel * 0.7 + p.att.x * s * 16.0, 1.0, 6.0, 1.3, Color(0.95, 0.95, 0.97), 0, 2.0, 1.6)


# ---------------------------------------------------------------- whom, and how far

static func _burns(f: Foe) -> bool:
	return f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and not f.t.has("flat")


static func _heart(f: Foe) -> Vector3:
	return f.position + Vector3.UP * (f.box.size.y * (0.3 if f.kind == "sea" else 0.4) if f.kind in ["sea", "site"] else 0.0)


func _throat() -> Vector3:
	return g.player.position + g.player.att * THROAT * float(g.plane.size)


func reaches() -> float:
	return FAR * lerpf(0.45, 1.0, clampf(g.veil.murk, 0.0, 1.0))


## The one it rests on already, then the one he has picked himself, then whoever is nearest to the nose.
func _aims_at() -> Foe:
	var on_to := nose()
	var from := g.player.position
	var far := reaches()
	var above := g.view == "top"
	var off := func(f: Foe) -> float:
		var d := _heart(f) - from
		return rad_to_deg(on_to.angle_to(d) if not above else absf(Vector2(on_to.x, on_to.z).angle_to(Vector2(d.x, d.z))))
	if is_instance_valid(who) and _burns(who) and _heart(who).distance_to(from) < far and off.call(who) < HOLDS * (1.3 if above else 1.0):
		return who
	var best: Foe = null
	var least := NEAR_NOSE if not above else 24.0
	for f in g.foes:
		if not _burns(f) or _heart(f).distance_squared_to(from) > far * far:
			continue
		var a: float = off.call(f) * (0.5 if f == g.choice.who else 1.0)
		if a < least:
			least = a
			best = f
	return best


## The nearest missile that comes at him and that the ray can be turned to.
func _missile() -> Missile:
	var best: Missile = null
	var far := minf(COMES, reaches())
	for m in g.rockets:
		var to := m.position - g.player.position
		if not m.mine and not m.lost and m.target == g.player and to.length() < far and rad_to_deg(nose().angle_to(to)) < SEES:
			far = to.length()
			best = m
	return best


## Where a ray from here ends: at the ground, at a wall, in a cloud, or nowhere.
func _ends(from: Vector3, dir: Vector3, far: float) -> Vector3:
	stopped = ""
	var in_it := 0.0
	const STEP := 45.0
	var n := ceili(far / STEP)
	var to := from + dir * far
	for i in range(1, n + 1):
		var q := from + dir * minf(i * STEP, far)
		if g.world.in_cloud(q):
			in_it += STEP
			if in_it > IN_CLOUD:
				stopped = "cloud"
				to = q
				break
		if q.y < 900.0 and q.y < World.floor_y(q.x, q.z):
			var a := q - dir * STEP
			for k in 5:                               # (closer and closer)
				var m := (a + q) * 0.5
				if m.y < World.floor_y(m.x, m.z):
					q = m
				else:
					a = m
			stopped = "sea" if World.wet(q.x, q.z) else "ground"
			to = q
			break
	var wall := g.town.struck(from, to)
	if not wall.is_empty():
		stopped = "wall"
		to = wall[1]
	return to


# ---------------------------------------------------------------- the ray

func _shine(comes: Missile, dt: float) -> void:
	var p := g.player
	var from := _throat()
	var dir := nose()
	var strong := BURNS * (ALL if all_t > 0.0 else 1.0)
	if comes:
		dir = (comes.position - from).normalized()
	elif next:
		dir = (_heart(next) - from).normalized()
	p.gun_pitch = lerpf(p.gun_pitch, asin(clampf((p.att.inverse() * dir).y, -0.5, 0.5)) if g.seated() < 0.5 else -0.4, 1.0 - exp(-14.0 * dt))      # (the bill makes way for it. Seen from the pilot's seat its upper half would lie over whoever burns: there it stays shut)
	var far := reaches() if comes == null else from.distance_to(comes.position)
	end = _ends(from, dir, far)
	var hit: Foe = null
	if comes == null:
		var least := from.distance_to(end)
		for f in g.foes:                              # who stands in it first?
			if not (_burns(f) or f.kind == "boss" or f.shut) or f.side != 1:
				continue
			if Geometry3D.get_closest_point_to_segment(f.position, from, end).distance_to(f.position) > 60.0 + f.box.size.length():
				continue
			var at: Variant = f.struck(from, end)
			if at != null and from.distance_to(at) < least:
				least = from.distance_to(at)
				hit = f
		if hit == null and next and stopped == "" and from.distance_to(_heart(next)) < least:      # (a small one far away: the ray is wider than its box)
			hit = next
			least = from.distance_to(_heart(next))
		if hit:
			end = from + dir * least
			stopped = "foe"
	elif stopped == "":
		stopped = "missile"
	_rests_on(hit, comes if stopped == "missile" else null, dt)
	bite_t -= dt
	if bite_t <= 0.0:
		bite_t = TICK
		_bite(hit, strong * TICK * (1.0 - 0.5 * from.distance_to(end) / FAR))
		g.fx.light(end - dir * 3.0, 90.0 if stopped in ["ground", "wall", "foe"] else 40.0, 0.14, true)
		g.fx.light(from, 46.0, 0.14, true)
	g.used["gun"] = true
	g.shake = maxf(g.shake, 0.05 if all_t <= 0.0 else 0.22)


func _rests_on(f: Foe, m: Missile, dt: float) -> void:
	on_him = on_him + dt if f and f == who else 0.0
	who = f if f and _burns(f) else null
	on_it = on_it + dt * (ALL if all_t > 0.0 else 1.0) if m and m == shot else 0.0
	shot = m
	if m:
		g.fx.sparks(m.position, 1, 30.0, m.vel)
		if on_it >= MISSILE_S:
			_burn_missile(m)
	elif who and who.kind == "air" and on_him >= CUTS_S and not who.has_meta("torn"):
		Wounds.rip(g, who, true)
		Snd.at("rip", who.position, g.cam, 0.0)


func _burn_missile(m: Missile) -> void:
	burnt += 1
	g.fx.boom(m.position, 5.0, m.vel * 0.2)
	g.bang(m.position, 0.4)
	g.rockets.erase(m)
	m.queue_free()
	shot = null
	on_it = 0.0
	g.score += 50
	g.say_feed("MISSILE BURNT  +50", Pix.GREEN)


func _bite(f: Foe, dmg: float) -> void:
	var away := (_throat() - end).normalized()
	match stopped:
		"foe":
			g.fx.sparks(end, 4, 46.0, f.vel, Color(0.75, 1.0, 0.92))
			g.fx.puff(end, f.vel + Fx.anywhere() * 4.0, 1.2, 5.0, 0.9, Color(0.16, 0.16, 0.18), 0, 3.0, 1.0)
			if f.kind == "boss" or f.shut:
				Snd.at("tink", end, g.cam, -8.0)
			else:
				g.fired += 1
				g.landed += 1
				g.gun_harm(f, dmg * float(f.t.get("armor", 1.0)) * (SHIPS if f.kind == "sea" else 1.0), end)
		"wall":
			var w := g.town.struck(_throat(), end - away * 2.0)
			if not w.is_empty():
				g.town.peck(w[0], end, dmg)
			g.fx.sparks(end, 3, 30.0)
			g.fx.puff(end + away * 2.0, Vector3.UP * 6.0, 1.5, 7.0, 1.6, Color(0.14, 0.14, 0.15), 0, 5.0, 0.8)
		"ground":
			g.ground.burn(end, 3.5)
			g.fx.sparks(end + Vector3.UP, 3, 26.0)
			g.fx.puff(end, Vector3.UP * 7.0, 1.4, 7.0, 1.4, Color(0.22, 0.20, 0.17), 0, 4.0, 0.9)
		"sea":
			g.fx.puff(end + Vector3.UP, Vector3.UP * 12.0, 2.0, 11.0, 1.5, Color(0.95, 0.98, 1.0), 0, 6.0, 0.9)
		"cloud":
			g.fx.puff(end, away * 5.0, 6.0, 20.0, 0.5, Color(0.70, 1.0, 0.92), 0, 0.0, 0.5)
			if not g.used.has("kit_sunbird_cloud"):
				g.used["kit_sunbird_cloud"] = true
				g.say_feed("THE CLOUD SWALLOWS THE LIGHT", Pix.GOLD)


func always(dt: float) -> void:
	if g.state != "fly":
		on = false
		back_on = false
	back_glow = move_toward(back_glow, 1.0 if back_on else 0.0, dt * 9.0)
	back.show_from(_feather() if is_instance_valid(g.player) else Vector3.ZERO, back_end, back_glow * 0.8, dt)
	glow = move_toward(glow, (1.0 if all_t <= 0.0 else 1.6) if on else 0.0, dt * 9.0)
	if glow > 0.01 and is_instance_valid(g.player):
		var from := _throat()
		ray.mat.set_shader_parameter("wide", 1.3 if all_t <= 0.0 else 3.4)
		ray.show_from(from, end, minf(glow, 1.5), dt)
	elif g.clock > 0.7:
		ray.visible = false
	for m: Dictionary in g.player.moving:
		if m.kind == "hot":                           # its gills
			(m.node as Node3D).visible = hot and fmod(g.clock, 0.3) < 0.2 or not hot and heat > 0.5


func away() -> void:
	on = false
	back_on = false
	back_glow = 0.0
	back.visible = false
	glow = 0.0
	ray.visible = false
	Snd.loop("beam", -60.0, 1.0)


func sounds(_dt: float) -> void:
	Snd.loop("beam", linear_to_db(maxf(maxf(glow, back_glow * 0.4), 0.001)) - 9.0 if g.state == "fly" and maxf(glow, back_glow) > 0.02 else -60.0, 1.35 if all_t <= 0.0 else 0.9)


func on_top() -> bool:
	return true


func draw(c: Control, _w: float, _h: float) -> void:
	var hud := c.get_parent() as Hud
	var at := Vector2(98, 4)
	var col := Pix.RED if hot else (Pix.GOLD if heat > 0.5 else Pix.GREEN)
	Pix.panel(c, Rect2(at, Vector2(118, 13)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, at + Vector2(4, 3), "HEAT", Pix.DIM if heat < 0.02 else col)
	Pix.bar(c, at + Vector2(29, 4), 10, heat, Pix.RED if hot and fmod(hud.seen, 0.4) < 0.24 else col, Color(0.2, 0.22, 0.28, 0.8), Vector2(3, 5))
	Pix.text(c, at + Vector2(116, 3), "COOLING" if hot else ("BURNS" if on else ("GUARDS" if guard else "READY")), Pix.RED if hot else (Pix.GOLD if on else (Pix.BLUE if guard else Pix.GREEN)), 1, 2)
	if g.player.wheels or g.strike.watching or g.spy.on:
		return
	if next and not hot:                              # whom it would burn: four small corners
		var q := hud._see(_heart(next))
		if q.z > 0.0:
			var o := Vector2(q.x, q.y).round()
			var r := clampf(5200.0 / maxf(_heart(next).distance_to(g.player.position), 1.0), 5.0, 16.0) - (2.0 if on else 0.0)
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				Pix.line(c, o + s * r, o + s * r - Vector2(s.x * 3.0, 0), Color(0.55, 1.0, 0.88))
				Pix.line(c, o + s * r, o + s * r - Vector2(0, s.y * 3.0), Color(0.55, 1.0, 0.88))
	if on and stopped == "cloud":
		Pix.text(c, Vector2(_w * 0.5, _h * 0.36), "CLOUD", Pix.GOLD, 1, 1)


func first_arm() -> String:
	return "LASER"


func pages() -> Array:
	return [null, null, null, null, _heat_page]


## The bomb bay's screen: it has none, but something that has to be watched.
func _heat_page(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.015, 0.05, 0.045))
	c.draw_rect(Rect2(0, 0, c.size.x, 9), Color(0.03, 0.16, 0.12))
	Pix.text(c, Vector2(3, 1), "HEAT", Color(0.45, 1.0, 0.62), 1, 0, false)
	for i in 12:
		var full := heat * 12.0 > i
		var col := (Color(0.35, 0.90, 0.50) if i < 6 else (Pix.GOLD if i < 10 else Pix.RED)) if not hot else Pix.RED
		c.draw_rect(Rect2(6, 60 - i * 4, 30, 3), col if full else Color(0.05, 0.20, 0.14))
	Pix.text(c, Vector2(42, 20), "GUARD", Color(0.45, 1.0, 0.62), 1, 0, false)
	Pix.text(c, Vector2(42, 30), "ON" if guard else "OFF", Pix.BLUE if guard else Color(0.25, 0.55, 0.36), 1, 0, false)
	Pix.text(c, Vector2(42, 48), "HOT" if hot else ("BURNS" if on else "READY"), Pix.RED if hot else (Pix.GOLD if on else Color(0.45, 1.0, 0.62)), 1, 0, false)


func tips() -> Array:
	return [
		["kit_sunbird_ray", 3.0, "HOLD %s: THE LASER" % Main.key("fire")],
		["kit_sunbird_guard", 16.0, "%s: IT GUARDS YOU, ALSO BEHIND" % Main.key("seat")],
		["kit_sunbird_all", 32.0, "HOLD %s: EVERYTHING AT ONCE" % Main.key("seat")],
		["missile", 1e9, "NO MISSILES. %s: FLARES" % Main.key("roll")], ["bomb", 1e9, "NO BOMBS"],
	]
