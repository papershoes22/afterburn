class_name Crew
extends RefCounted
## Gunners of ours who shoot by themselves while the player flies: under the nose of the COBRA, in the doors of the HERON, in the belly and the tail
## of the OSPREY (Planes: crew). Each looks about in his own arc (Seats.DOMES), takes what the player has picked if he can see it, otherwise whoever
## is dangerous and near, and fires short bursts: well, but not as well as a player who sits down there himself. One word from the player and they
## hold their fire.

const TURNS := 1.9                # radians a second that a gun can turn
const SPEAKS := 2.4               # a site this far off its best is not worth it: bullets do nothing to thick walls

var g: Game
var hold := false                 # told to hold their fire
var fires := false                # somebody of them has fired in this moment
var eager := 0.0                  # the pilot's own trigger (PETREL, ROC): for so long all of them who can fire at his target, and without a pause
var men := {}                     # seat -> what he is doing


func _init(game: Game) -> void:
	g = game


func has() -> bool:
	return g.plane.has("crew")


## The player's word: hold fire, or fire at will.
func order() -> void:
	hold = not hold
	g.used["crew"] = true
	Snd.play("tick", -5.0, 0.8 if hold else 1.1)
	g.say_feed("%s: %s" % ["GUNNER" if (g.plane.crew as Dictionary).size() == 1 else "GUNNERS", "HOLD FIRE" if hold else "FIRE AT WILL"], Pix.PAPER)


## Is anybody of them shooting right now?
func busy() -> bool:
	return men.values().any(func(m: Dictionary) -> bool: return m.who != null and is_instance_valid(m.who))


static func eye_of(game: Game, seat: String) -> Vector3:
	return game.player.position + game.player.pose() * ((game.plane[seat + "_seat"] as Vector3) * float(game.plane.size))


## Which way that is from the machine itself: (to the left, up), in radians.
static func angles(p: Craft, dir: Vector3) -> Vector2:
	var l := p.att.inverse() * dir.normalized()
	return Vector2(atan2(-l.x, -l.z), asin(clampf(l.y, -1.0, 1.0)))


static func in_arc(seat: String, a: Vector2) -> bool:
	var k: Dictionary = Seats.DOMES[seat]
	return absf(wrapf(a.x - float(k.get("mid", PI)), -PI, PI)) < float(k.side) and a.y > float(k.low) and a.y < float(k.high)


func tick(dt: float) -> void:
	if not has() or g.state != "fly":
		return
	var p := g.player
	eager = maxf(eager - dt, 0.0)
	fires = false
	for seat: String in g.plane.crew:
		if not men.has(seat):
			men[seat] = {"who": null, "look": randf() * 0.4, "at": Vector2(float(Seats.DOMES[seat].get("mid", PI)), -0.08), "burst": 0, "gap": 0.0, "off": Vector2.ZERO, "wander": randf() * 9.0}
		var m: Dictionary = men[seat]
		if g.seats.at == seat:                        # the player sits here
			m.at = angles(p, g.seats.tail_dir())
			m.who = null
		else:
			_man(seat, m, g.plane.crew[seat], dt)
		if seat == "chin":
			p.gun_yaw = (m.at as Vector2).x
			p.gun_pitch = (m.at as Vector2).y
	if g.plane.has("mounts"):                         # (their barrels turn with them: craft.gd)
		for i in g.plane.seats.size():
			var at: Vector2 = men[g.plane.seats[i]].at
			p.aims[i] = Vector3(at.x, at.y, float(Seats.DOMES[g.plane.seats[i]].get("mid", PI)))


## The pilot's trigger, as long as he holds it.
func fire() -> void:
	eager = 0.12


## Whom the pilot means: the one he has picked, or the one in his sights.
func his() -> Foe:
	return g.choice.who if is_instance_valid(g.choice.who) else (g.mark if is_instance_valid(g.mark) else null)


func _man(seat: String, m: Dictionary, k: Dictionary, dt: float) -> void:
	var p := g.player
	var from := eye_of(g, seat)
	var heavy := k.has("shell")
	if eager > 0.0 and his() != null and m.who != his() and _worth(his(), seat, from, k):
		m.who = his()
		m.off = Vector2(randfn(0.0, 0.012), randfn(0.0, 0.010))
		m.look = 0.45
	m.look = float(m.look) - dt
	if m.who != null and (not is_instance_valid(m.who) or not _worth(m.who, seat, from, k)):
		m.who = null
	if float(m.look) <= 0.0:
		m.look = 0.45
		var was: Variant = m.who
		m.who = _find(seat, from, k)
		if m.who != was:                              # he has to get his eye in on a new one
			m.off = Vector2(randfn(0.0, 0.035), randfn(0.0, 0.025))
	var rest := Vector2(float(Seats.DOMES[seat].get("mid", PI)), -0.08)
	var to := rest
	if m.who != null:
		var f: Foe = m.who
		var lead := f.position + Vector3.UP * (f.box.size.y * 0.3 if f.kind in ["sea", "site"] else f.box.size.y * 0.35 if f.kind == "bot" else 0.0) - from
		lead += (f.vel - p.vel) * (lead.length() / (Stage.GUN_FAST if not heavy else float(Seats.GUNS[k.shell].fast)))
		m.off = (m.off as Vector2).lerp(Vector2.ZERO, 1.0 - exp(-0.9 * dt))
		m.wander = float(m.wander) + dt
		var loose := 0.007 + 0.006 * clampf(p.speed / 80.0, 0.0, 1.0) + (0.006 if g.veil.dim() else 0.0)
		to = angles(p, lead) + (m.off as Vector2) + Vector2(sin(float(m.wander) * 1.7), cos(float(m.wander) * 2.3)) * loose * (0.6 if eager > 0.0 else 1.0)
	elif eager > 0.0 and in_arc(seat, angles(p, g.kit.nose())):      # (nobody there: straight ahead, and he sees that they do as he says)
		to = angles(p, g.kit.nose())
	var at: Vector2 = m.at
	at.x = wrapf(at.x + clampf(wrapf(to.x - at.x, -PI, PI), -TURNS * dt, TURNS * dt), -PI, PI)
	at.y = move_toward(at.y, to.y, TURNS * dt)
	m.at = at
	m.gap = float(m.gap) - dt
	if m.who == null and (eager <= 0.0 or to == rest) and not (heavy and g.goal_of == "raze") or m.who == null and heavy and g.goal_of != "raze" or hold and eager <= 0.0 or p.wheels and p.speed > 3.0 and not g.kit.afloat() or float(m.gap) > 0.0:
		return
	if absf(wrapf(to.x - at.x, -PI, PI)) + absf(to.y - at.y) > 0.05 and m.who != null:
		return
	fires = true
	if heavy:
		if m.who == null:                             # (houses are what has to go today)
			var there := _house(from, k)
			m.gap = float(k.gap) * (0.45 if eager > 0.0 else 1.2)      # (nobody has to take aim: twice as fast)
			if there != Vector3.INF:
				g.seats.shell_to(from + (there - from).normalized() * 6.0, there, int(k.shell), true, p.vel, 0.006)
			return
		var f: Foe = m.who
		m.gap = float(k.gap) * (1.0 if eager > 0.0 else 1.6)
		g.seats.shell_to(from + (f.position - from).normalized() * 6.0, Choice.middle(f) + f.vel * (from.distance_to(f.position) / float(Seats.GUNS[k.shell].fast)), int(k.shell), true, p.vel, 0.004)
		return
	m.burst = int(m.burst) - 1
	if int(m.burst) <= 0 and eager <= 0.0:            # a pause between two bursts
		m.burst = randi_range(6, 12)
		m.gap = randf_range(0.5, 1.2)
		return
	m.gap = float(k.gap)
	var dir := (p.att * -(Basis(Vector3.UP, at.x) * Basis(Vector3.RIGHT, at.y)).z).normalized()
	shoot(g, from + dir * 2.0, dir, float(k.dmg) * (0.8 if eager <= 0.0 else 1.0), float(k.far), seat)


## One round from one of these guns.
static func shoot(game: Game, from: Vector3, dir: Vector3, dmg: float, far: float, seat: String, his := false) -> void:
	var s := Shot.new()
	s.pos = from
	s.vel = (dir + Fx.anywhere() * (0.0055 if not his else 0.0035)).normalized() * Stage.GUN_FAST + game.player.vel
	s.life = far / Stage.GUN_FAST
	s.dmg = dmg
	s.fat = 0.45 + 0.05 * dmg
	s.tall = 13.0
	s.col = Color(1.0, 0.80, 0.42)
	s.counts = his
	s.by = "crew"
	if his and seat == "chin":                        # (through the sight he would see nothing but his own tracers)
		s.pos += dir * 35.0
		s.life -= 35.0 / Stage.GUN_FAST
		s.fat = 0.24
	game.shots.append(s)
	game.veil.noise(1.2)
	if seat == "chin" and not his:                    # (from behind his own sight it would hide what he shoots at)
		game.fx.puff(from + dir * 5.0, game.player.vel, 1.2, 2.0, 0.045, Color(1.0, 0.86, 0.4), 5, 0.0, 0.01)
	Snd.play("gun", (-9.0 if his else -15.0) + (2.0 if seat == "chin" else 0.0), randf_range(0.70, 0.76) if seat == "chin" else randf_range(1.05, 1.14))


func _worth(f: Foe, seat: String, from: Vector3, k: Dictionary) -> bool:
	if f.side == 0 or not f.alive() or f.shut or f.kind == "boss" or f.t.has("flat") and not (k.has("shell") and f.meant(g.goal_of)) or f.fled or g.kit.spares(f):
		return false
	if k.has("shell"):                                # (a shell is for what is below, thick walls too)
		if not f.kind in Foe.GROUND:
			return false
	elif f.kind == "site" and (float(f.t.get("armor", 1.0)) < 0.5 or f.type in Foe.BUILDINGS):
		return false
	var to := f.position + Vector3.UP * 2.0 - from
	return to.length() < float(k.far) * (g.veil.murk if g.veil.dim() else 1.0) and in_arc(seat, angles(g.player, to))


## Whom to shoot at: what the player has picked, then what shoots back, then what is near.
func _find(seat: String, from: Vector3, k: Dictionary) -> Foe:
	var best: Foe = null
	var least := 1e9
	for f in g.foes:
		if not _worth(f, seat, from, k):
			continue
		var d := f.position.distance_to(from)
		if f == g.choice.who:
			d -= 1e6
		elif k.has("shell"):
			d *= 0.4 if f.meant(g.goal_of) else 1.0
		elif f.kind == "air" or f.type in ["flak", "roof_gun", "gun_truck", "sam", "roof_sam", "gunboat"]:
			d *= 0.55
		elif float(f.t.get("armor", 1.0)) < 0.4:      # (tanks: only when there is nothing else)
			d *= 2.5
		if d < least and _free(from, f.position + Vector3.UP * minf(f.box.size.y * 0.5, 6.0)):
			least = d
			best = f
	return best


## A house within reach below, when houses have to go: one that is damaged or small, so that every shell or two brings one down (Vector3.INF: none).
func _house(from: Vector3, k: Dictionary) -> Vector3:
	var best := Vector3.INF
	var least := INF
	for q in g.town.around(Vector3(from.x, 0, from.z), float(k.far) * 0.7):
		if q.hp > 0.0 and not q.ours and q.kind != "c_trees":
			var d := q.hp * (0.5 if q.hp < q.full else 1.0) + randf() * 40.0
			if d < least:
				least = d
				best = q.at + Vector3.UP * q.top * 0.45
	return best


## Nothing in between: no hill, no roof.
func _free(a: Vector3, b: Vector3) -> bool:
	for i in range(1, 12):
		var q := a.lerp(b, i / 12.5)
		if q.y < World.solid_y(q.x, q.z) or (q.y < g.town.roofs and g.town.roof_at(q.x, q.z, 2.0) > q.y):
			return false
	return true
