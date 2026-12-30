class_name Periscope
extends RefCounted
## A diver's eye above the water (kit_diver.gd). Hold the view button under water: it comes up to periscope depth by itself, creeps along there, hidden, and up goes the tube. Then the picture is the binoculars'
## (spy.gd: right stick or mouse looks round, d-pad or wheel nearer), with a ring beside it that shows what is all around. The "next" button turns the glass to the next one it can see and picks him; the trigger
## sends a torpedo at whatever lies under the cross, wherever the bow points. What he has picked the missiles have at once when it leaps (Diver: lock_round).
## Down again: the view button, the stick up or down, or the button for the leap.

const DEPTH := -9.5               # so deep it swims meanwhile: nobody sees it there (Diver.HIDDEN)
const HEAD := 2.3                 # the glass, over the water
const CREEPS := 12.0              # m/s: faster than that the tube would bend
const FROM := 140.0               # so deep it can be, to come up for this by itself
const SHALLOW := -17.0            # ... and so deep the sea has to be
const STEPS: Array[float] = [1.5, 4.0, 10.0]
const REACH := 7000.0

var g: Game
var d: RefCounted                 # (the Diver, as something that can be gone)
var goes := false                 # he wants it up: on its way there, or up
var up := 0.0                     # 0: in its well, 1: right up
var against := 0.0                # how long he has been pushing the stick against it
var seen: Array[Foe] = []         # what it can see from here: no hill between
var look_t := 0.0
var turn_i := 0
var to_yaw := INF                 # it is turning to somebody
var to_pitch := 0.0
var foam_t := 0.0


func _init(game: Game) -> void:
	g = game


func diver() -> Diver:
	return g.kit as Diver


## The view button, held.
func ask() -> void:
	if goes:
		drop()
		return
	var p := g.player
	var deep := -p.position.y
	if deep > FROM:
		g.hands.say("TOO DEEP FOR THE PERISCOPE: UP TO %d M FIRST" % int(FROM), Pix.GOLD)
		Snd.play("empty", -8.0)
		return
	if World.land(p.position.x, p.position.z) > SHALLOW:
		g.hands.say("TOO SHALLOW FOR THE PERISCOPE", Pix.GOLD)
		Snd.play("empty", -8.0)
		return
	goes = true
	against = 0.0
	diver().by_itself = 0
	g.used["kit_%s_scope" % diver().name_is] = true
	g.hands.say("PERISCOPE DEPTH", Pix.BLUE)
	Snd.play("detent", -4.0, 0.8)


func drop(aloud := true) -> void:
	if not goes and up <= 0.0:
		return
	goes = false
	to_yaw = INF
	if g.spy.on:
		g.spy.shut()
	if aloud:
		g.hands.say("PERISCOPE DOWN", Pix.DIM)


## Out, or just coming: then there is something to look through.
func out() -> bool:
	return up > 0.0 or goes and g.spy.on


## So far the round glass is open (hud.gd).
func iris() -> float:
	return clampf(up * 1.6 - 0.2, 0.0, 1.0) if g.spy.on else 0.0


## Is it there, so that the tube can go up?
func there() -> bool:
	return absf(g.player.position.y - DEPTH) < 1.8 and diver().fast < CREEPS + 9.0


func gone() -> void:
	goes = false
	up = 0.0
	seen.clear()
	to_yaw = INF


## Up and down is the computer's while the tube is out, or on its way. Whoever really pushes has it back.
func rise(his: float, dt: float) -> float:
	against = against + dt if absf(his) > 0.6 else 0.0
	if against > 0.22:
		drop()
		return his
	var k := diver()
	return clampf((clampf((DEPTH - g.player.position.y) * 0.055, -0.6, 0.66) - k.pitch) * 3.6, -1.0, 1.0)


func pace(v: float) -> float:
	return minf(v, CREEPS) if absf(g.player.position.y - DEPTH) < 9.0 else maxf(v, diver().pace.y * 0.8)


func tick(dt: float) -> void:
	var k := diver()
	if goes and (not k.under or k.by_itself == 1 or g.state != "fly"):
		drop(false)
	if goes and up > 0.3 and not g.spy.on:            # (he has put it down with the button)
		drop()
	if goes and not g.spy.on and there():
		up = 0.0
		g.spy.open(0, Vector3(-sin(k.yaw), 0.0, -cos(k.yaw)))
		Snd.play("gear", -9.0, 1.5)
	up = move_toward(up, 1.0 if goes and g.spy.on else 0.0, dt / (0.75 if goes else 0.35))
	if up <= 0.0:
		return
	_look_round(dt)
	if not g.spy.on:
		return
	if g.pad.next:
		g.pad.next = false
		_next_one()
	if (g.pad.aim as Vector2).length() + (g.pad.aim_mouse as Vector2).length() * 40.0 > 0.15:
		to_yaw = INF
	if to_yaw != INF:                                 # it turns to him, and stays with him until he takes the stick
		if is_instance_valid(g.choice.who):
			_aim_at(g.choice.who)
		var close := 7.0 if absf(wrapf(g.spy.yaw - to_yaw, -PI, PI)) > 0.05 else 16.0      # (there it holds on to him)
		g.spy.yaw = lerp_angle(g.spy.yaw, to_yaw, 1.0 - exp(-close * dt))
		g.spy.pitch = lerpf(g.spy.pitch, to_pitch, 1.0 - exp(-close * dt))
	g.spy.pitch = clampf(g.spy.pitch, -0.30, 1.30)
	foam_t -= dt
	if foam_t <= 0.0 and up > 0.9 and k.fast > 4.0:   # the tube's own small white line
		foam_t = 0.16
		var way := Vector3(k.g.player.vel.x, 0, k.g.player.vel.z)
		g.fx.puff(Vector3(g.player.position.x, 0.2, g.player.position.z) - way.normalized() * 3.0, way * 0.1, 0.5, 1.5, 3.0, Color(0.94, 0.99, 1.0), 4, 0.0, 0.4)


## Which of them it can see: one after the other, so that it costs nothing.
func _look_round(dt: float) -> void:
	look_t -= dt
	if look_t > 0.0:
		return
	look_t = 0.03
	seen = seen.filter(func(f: Variant) -> bool: return is_instance_valid(f) and _counts(f))
	for i in 3:
		if g.foes.is_empty():
			return
		turn_i = (turn_i + 1) % g.foes.size()
		var f := g.foes[turn_i]
		if not _counts(f):
			continue
		var there_is := clear_to(Choice.middle(f))
		if there_is and not f in seen:
			seen.append(f)
		elif not there_is:
			seen.erase(f)


func _counts(f: Foe) -> bool:
	return f.alive() and not f.shut and not f.fled and f.kind in ["air", "drone", "path", "sea", "boss"] and f.position.distance_to(g.player.position) < REACH


## Nothing but air between the glass and that place?
func clear_to(at: Vector3) -> bool:
	var o := Vector3(g.player.position.x, HEAD, g.player.position.z)
	var n := int(clampf(o.distance_to(at) / 90.0, 6.0, 60.0))
	for i in range(1, n):
		var q := o.lerp(at, float(i) / n)
		if World.solid_y(q.x, q.z) > q.y:
			return false
	return true


func _bearing(f: Foe) -> float:
	var to := f.position - g.player.position
	return atan2(-to.x, -to.z)


func _aim_at(f: Foe) -> void:
	var to := Choice.middle(f) - g.spy.eye()
	to_yaw = atan2(-to.x, -to.z)
	to_pitch = clampf(asin(clampf(to.normalized().y, -1.0, 1.0)), -0.30, 1.30)


## Whoever lies under the cross and isn't picked yet; otherwise the next one round to the right.
func _next_one() -> void:
	var ours: Array[Foe] = seen.filter(func(f: Foe) -> bool: return g.choice.can(f))
	if ours.is_empty():
		Snd.play("empty", -9.0)
		g.hands.say("NOTHING TO SEE", Pix.DIM)
		return
	var best := under_cross(0.035)
	if best == null or best == g.choice.who or not g.choice.can(best):
		best = null
		var least := 99.0
		for f in ours:
			var off := fposmod(g.spy.yaw - _bearing(f), TAU)      # to the right, all the way round
			if f == g.choice.who:
				off += TAU
			elif off < 0.02:
				off += TAU * 0.5
			if off < least:
				least = off
				best = f
	g.choice.take(best)
	_aim_at(best)


## The one the cross lies on, no further off than this.
func under_cross(wide: float) -> Foe:
	var best: Foe = null
	var least := wide
	var way := Basis(Vector3.UP, g.spy.yaw) * Basis(Vector3.RIGHT, g.spy.pitch) * Vector3.FORWARD
	var eye := g.spy.eye()
	for f: Variant in seen:
		if is_instance_valid(f):
			var to: Vector3 = Choice.middle(f) - eye
			var a := maxf(way.angle_to(to) - atan((f as Foe).box.size.length() * 0.35 / maxf(to.length(), 1.0)), 0.0) + to.length() * 0.0000005
			if a < least:
				least = a
				best = f
	return best


## The glass: out of the hull, through the surface, and a little restless up there.
func eye() -> Vector3:
	var p := g.player
	var k := smoothstep(0.0, 1.0, up)
	return Vector3(p.position.x, lerpf(p.position.y + 3.0, HEAD + sin(g.clock * 1.3) * 0.16 + sin(g.clock * 2.1) * 0.07, k), p.position.z)


# ---------------------------------------------------------------- what he sees in it

func draw(c: Control, w: float, h: float) -> void:
	if up < 0.75:
		return
	var hud := c.get_parent() as Hud
	var mid := (Vector2(w, h) * 0.5).round()
	var big := h * 0.485
	var dark: bool = g.world.day in ["night", "burning"]
	var ink := Color(0.03, 0.06, 0.07, 0.85) if not dark else Color(1.0, 0.55, 0.32, 0.85)
	hud._chord(c, mid, big, mid, true, 6.0, ink)
	hud._chord(c, mid, big, mid, false, 6.0, ink)
	var per := h * 0.5 / tan(deg_to_rad(g.cam.fov * 0.5)) * tan(deg_to_rad(1.0))      # pixels for one degree
	var each := 5.0
	for e: float in [0.5, 1.0, 2.0, 5.0]:
		if e * per >= 7.0:
			each = e
			break
	for i in range(-30, 31):
		var x := i * each * per
		if i != 0 and absf(x) < big - 6.0:
			var z := 2.0 if i % 5 else 5.0
			c.draw_rect(Rect2(roundf(mid.x + x), mid.y - z, 1, z * 2.0 + 1.0), ink)
			if absf(x) < big * 0.5:
				c.draw_rect(Rect2(mid.x - z, roundf(mid.y + x), z * 2.0 + 1.0, 1), ink)
	_compass(c, mid, big, per)
	_contacts(c, hud, mid, big)
	_all_round(c, Vector2(roundf((mid.x - big - 5.0) * 0.5), roundf(h * 0.50)), minf((mid.x - big - 5.0) * 0.5 - 6.0, 34.0))
	_boat(c, roundf(mid.x + big + 9.0), roundf(h * 0.36))
	if g.spy.since < 8.0 and g.saying.is_empty():
		var a := Color(Pix.PAPER, clampf(8.0 - g.spy.since, 0.0, 1.0))
		var lines := ["%s: ROUND   %s: NEARER" % ["R STICK" if Main.by_pad else "MOUSE", "DPAD" if Main.by_pad else "WHEEL"], "%s: NEXT ONE   %s: DOWN" % [Main.key("next"), Main.key("view")]]
		for i in 2:
			var y := mid.y + big * 0.60 + i * 11.0
			c.draw_rect(Rect2(mid.x - Pix.wide(lines[i]) * 0.5 - 3.0, y - 2.0, Pix.wide(lines[i]) + 6.0, 11), Color(0.02, 0.05, 0.07, 0.6 * a.a))
			Pix.text(c, Vector2(mid.x, y), lines[i], a, 1, 1)


## Which way the glass looks, and where the bow is.
func _compass(c: Control, mid: Vector2, big: float, per: float) -> void:
	var y := roundf(mid.y - big * 0.80)
	var now := rad_to_deg(-g.spy.yaw)
	var half := big * 0.52
	c.draw_rect(Rect2(mid.x - half - 3.0, y - 3.0, half * 2.0 + 6.0, 16), Color(0.02, 0.05, 0.07, 0.62))
	var each := 30.0
	for e: float in [1.0, 2.0, 5.0, 10.0]:
		if e * per >= 27.0:
			each = e
			break
	for i in range(-4, 5):
		var v := (roundf(now / each) + i) * each
		var x := roundf(mid.x + (v - now) * per)
		if absf(x - mid.x) < half - 8.0:
			var deg := posmod(int(v), 360)
			Pix.text(c, Vector2(x + 1.0, y), {0: "N", 90: "E", 180: "S", 270: "W"}.get(deg, "%03d" % deg), Pix.PAPER, 1, 1)
			c.draw_rect(Rect2(x, y + 9.0, 1, 3), Pix.PAPER)
	var bow := rad_to_deg(wrapf(g.spy.yaw - diver().yaw, -PI, PI))      # the bow, so many degrees to the right
	var at := roundf(mid.x + clampf(bow * per, -half, half))
	for i in 4:
		c.draw_rect(Rect2(at - i, y + 13.0 + i, i * 2 + 1, 1), Pix.GOLD)


func _contacts(c: Control, hud: Hud, mid: Vector2, big: float) -> void:
	var it := under_cross(0.05)
	if is_instance_valid(g.choice.who) and (it == null or g.choice.who in seen and under_cross(0.012) != it):
		it = g.choice.who if g.choice.who in seen else it
	for f: Variant in seen:
		if not is_instance_valid(f):
			continue
		var at := Choice.middle(f)
		var q := hud._see(at)
		var o := Vector2(q.x, q.y).round()
		if q.z < 0.0 or o.distance_to(mid) > big - 6.0:
			continue
		var foe := f as Foe
		var r := clampf(foe.box.get_longest_axis_size() * 0.5 / maxf(g.cam.position.distance_to(at) * tan(deg_to_rad(g.cam.fov * 0.5)), 1.0) * c.size.y * 0.5, 4.0, 46.0) + 2.0
		hud._bracket(c, o, r, _colour(foe), 3.0)
		if foe != it:
			continue
		var far := g.player.position.distance_to(foe.position)
		var says := "%s  %s" % [foe.t.title, "%d M" % (int(far / 10.0) * 10) if far < 3000.0 else AirMap.km(far)]
		var y := minf(o.y + r + 6.0, mid.y + big * 0.42)
		Pix.panel(c, Rect2(roundf(o.x - Pix.wide(says) * 0.5) - 3.0, y - 2.0, Pix.wide(says) + 6.0, 11.0), Color(0.02, 0.05, 0.07, 0.66), Color(_colour(foe), 0.6))
		Pix.text(c, Vector2(o.x, y), says, Color.WHITE, 1, 1)
		var k := diver()
		var what := ""
		var col := Pix.GOLD
		if foe == k.prey:
			what = "%s: TORPEDO" % Main.key("fire") if k.tubes >= 1.0 else "LOADING: %d S" % ceili((1.0 - k.tubes) * k.loads_s)
		elif foe.kind == "sea" and foe.side == 1:
			what = "TOO FAR FOR A TORPEDO"
			col = Pix.DIM
		elif foe.side == 1:
			what = "%s: PICK HIM" % Main.key("next") if foe != g.choice.who else "PICKED. NOW LEAP"
		if what != "":
			c.draw_rect(Rect2(roundf(o.x - Pix.wide(what) * 0.5) - 3.0, y + 9.0, Pix.wide(what) + 6.0, 11.0), Color(0.02, 0.05, 0.07, 0.66))
			Pix.text(c, Vector2(o.x, y + 11.0), what, col, 1, 1)


func _colour(f: Foe) -> Color:
	return Pix.BLUE if f.side == 0 else (Color.WHITE if f == g.choice.who else (Pix.GOLD if f.meant(g.goal_of) else Pix.RED))


## Beside the glass: everything round about, the bow up. Ships are squares, planes are points.
func _all_round(c: Control, o: Vector2, r: float) -> void:
	if r < 14.0:
		return
	var k := diver()
	c.draw_circle(o, r + 3.0, Color(0.03, 0.09, 0.13, 0.9))
	for i in 72:
		c.draw_rect(Rect2((o + Vector2.from_angle(i * TAU / 72.0) * (r + 2.0)).round(), Vector2.ONE), Color(0.4, 0.6, 0.7, 0.9 if i % 18 == 0 else 0.55))
	for i in 20:
		c.draw_rect(Rect2((o + Vector2.from_angle(i * TAU / 20.0) * r * 0.5).round(), Vector2.ONE), Color(0.4, 0.6, 0.7, 0.35))
	var bow := -PI * 0.5
	var sight := bow - wrapf(g.spy.yaw - k.yaw, -PI, PI)
	var half := deg_to_rad(g.cam.fov * 0.5) * g.cam.get_viewport().get_visible_rect().size.aspect() * 0.62
	for side: float in [-half, half]:
		Pix.line(c, o, (o + Vector2.from_angle(sight + side) * r).round(), Color(Pix.PAPER, 0.45))
	Pix.line(c, o + Vector2(0, 3), o + Vector2(0, -4), Pix.GOLD)
	Pix.line(c, o + Vector2(-2, -1), o + Vector2(2, -1), Pix.GOLD)
	var ships := 0
	var planes := 0
	for f: Variant in seen:
		if not is_instance_valid(f):
			continue
		var foe := f as Foe
		var far := Vector2(foe.position.x - g.player.position.x, foe.position.z - g.player.position.z).length()
		var q := (o + Vector2.from_angle(bow - wrapf(_bearing(foe) - k.yaw, -PI, PI)) * r * sqrt(clampf(far / REACH, 0.0, 1.0))).round()
		if foe.kind == "sea":
			c.draw_rect(Rect2(q - Vector2.ONE, Vector2(3, 3)), _colour(foe))
			ships += int(foe.side == 1)
		else:
			c.draw_rect(Rect2(q, Vector2(2, 2)), _colour(foe))
			planes += int(foe.side == 1)
	Pix.text(c, o + Vector2(0, -r - 14.0), "ALL ROUND", Pix.DIM, 1, 1)
	Pix.text(c, o + Vector2(0, r + 8.0), "SHIPS %d" % ships, Pix.RED if ships > 0 else Pix.DIM, 1, 1)
	Pix.text(c, o + Vector2(0, r + 18.0), "PLANES %d" % planes, Pix.RED if planes > 0 else Pix.DIM, 1, 1)


## On the other side: the zoom, the tubes, and whether somebody listens.
func _boat(c: Control, x: float, y: float) -> void:
	var k := diver()
	Pix.text(c, Vector2(x, y), "ZOOM %s" % ("%.1f" % STEPS[g.spy.step] if g.spy.step == 0 else "%d" % int(STEPS[g.spy.step])), Pix.PAPER)
	Pix.text(c, Vector2(x, y + 14.0), "TORPEDOES", Pix.DIM)
	for i in k.tubes_n:
		var full := clampf(k.tubes - i, 0.0, 1.0)
		c.draw_rect(Rect2(x + i * 12.0, y + 25.0, 10, 4), Color(0.25, 0.29, 0.34))
		c.draw_rect(Rect2(x + i * 12.0, y + 25.0, roundf(10.0 * full), 4), Pix.PAPER if full >= 1.0 else Pix.DIM)
	Pix.text(c, Vector2(x, y + 38.0), "%d M DEEP" % int(-g.player.position.y), Pix.GREEN)
	if k.hears != null and is_instance_valid(k.hears):
		Pix.text(c, Vector2(x, y + 52.0), "THEY HEAR", Pix.RED if fmod(g.clock, 0.5) < 0.35 else Pix.FIRE)
		Pix.text(c, Vector2(x, y + 62.0), "YOU", Pix.RED if fmod(g.clock, 0.5) < 0.35 else Pix.FIRE)
	else:
		Pix.text(c, Vector2(x, y + 52.0), "NOBODY", Pix.GREEN)
		Pix.text(c, Vector2(x, y + 62.0), "HEARS YOU", Pix.GREEN)
