extends Kit
## CUCKOO, the test plane. The gun is a gun. The button for missiles works whatever is in the egg under its belly, and that is another thing at every take-off (and half a minute after
## one is empty): from common (grey) to very rare (gold). They are prototypes: now and then one does what it likes (`odd`, the chance at every shot).
## A new one: a line in EGGS and a function _NAME(odd). Checks: flock_cuckoo.gd; how often, how strong: look_eggs.tscn.

const EGGS := {
	"nest": {"name": "HORNETS' NEST", "rare": 0, "of": 17.0, "shots": 44, "again": 0.20, "held": true, "odd": 0.035, "say": "HOLD: SMALL ROCKETS, AND EACH FINDS SOMEBODY"},
	"blunder": {"name": "BLUNDERBUSS", "rare": 0, "of": 17.0, "shots": 16, "again": 0.85, "odd": 0.09, "say": "A CLOUD OF IRON, UP TO 1400 M. IT KICKS"},
	"ball": {"name": "RUBBER BALLS", "rare": 0, "of": 17.0, "shots": 10, "again": 1.2, "odd": 0.10, "say": "THEY BOUNCE FROM ONE TO THE NEXT"},
	"bolt": {"name": "LIGHTNING", "rare": 1, "of": 14.0, "shots": 12, "again": 3.0, "odd": 0.12, "say": "IT JUMPS FROM PLANE TO PLANE"},
	"bertha": {"name": "BIG BERTHA", "rare": 1, "of": 14.0, "shots": 6, "again": 3.6, "odd": 0.12, "say": "A SHELL AS BIG AS A CAR. HOLD ON"},
	"blade": {"name": "BOOMERANG", "rare": 2, "of": 8.0, "shots": -1, "again": 2.0, "odd": 0.10, "say": "IT COMES BACK. MOSTLY"},
	"pit": {"name": "BLACK HOLE", "rare": 2, "of": 8.0, "shots": 4, "again": 7.0, "odd": 0.12, "say": "IT EATS EVERYBODY NEAR IT. STAY AWAY"},
	"gold": {"name": "GOLDEN EGG", "rare": 3, "of": 5.0, "shots": 12, "again": 1.4, "odd": 0.0, "say": "EVERY SHOT IS ANOTHER ONE"},
}
const COLS := [Color(0.72, 0.78, 0.82), Color(0.48, 0.92, 0.50), Color(0.50, 0.68, 1.0), Color(1.0, 0.82, 0.24)]
const WORDS := ["COMMON", "UNCOMMON", "RARE", "VERY RARE"]
const ROLLS := 1.7                # seconds until it has made up its mind
const HATCH := 25.0               # an empty one: so long until there is another
const MOUTH := Vector3(0, -1.66, -2.9)
const SIGHT := 13.0               # so many degrees off the nose it finds somebody by itself
const BALL_R := 13.0
const BLAST_R := 17.0             # metres: so wide the BLUNDERBUSS' cloud is where it meets somebody
const PIT_S := 3.8                # so long it eats,
const PIT_PULLS := 1300.0         # from so far away,
const PIT_MINE := 520.0           # (him it pulls only when he is this near)
const PIT_BITES := 210.0          # and whoever is this near in the end is gone

var id := ""                      # what is in it; "" = not known yet
var last := ""
var left := 0
var wait := 0.0
var roll_t := -1.0                # seconds since it began to make up its mind (-1 = it doesn't)
var due := true
var empty_t := 0.0
var next: Foe
var fumes := 0.0                  # its own lightning in its own wires: seconds
var balls := []                   # [node, place, speed, seconds left, whom it has just hit, how often]
var shells := []                  # [node, place, speed, seconds left, a dud: seconds until it goes off after all]
var blade := []                   # [node, place, speed, seconds, does it come back?, whom it has cut this way]
var pits := []                    # [node, place, seconds]
var flying_pit := []              # [node, place, speed, seconds until it opens]
var rays: Array[Ray] = []
var ray_t: Array[float] = []
var shown := 0
var tame := false                 # (a check wants to know what it can do, not what it feels like)


func _ready() -> void:
	for i in 64:
		var r := Ray.new(Color(0.50, 0.66, 1.0), 1.1, 3.0)
		add_child(r)
		rays.append(r)
		ray_t.append(0.0)
	rays[0].show_from(Vector3(0, -4000, 0), Vector3(0, -4010, 0), 0.02, 0.0)      # (both shaders drawn once where nobody sees it)
	ray_t[0] = 0.6
	var speck := _pit_node()
	speck.position = Vector3(0, -4000, 0)
	speck.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	get_tree().create_timer(0.6).timeout.connect(speck.queue_free)


## Where a runway or thick walls have to go somebody has to bring a bomb.
static func no_use(about: Dictionary) -> String:
	for s: Dictionary in about.get("steps", []):
		var what := String(s.get("half", s.get("of", "") if s.has("clear") else ""))
		if what == "runway" or what in Foe.BUILDINGS:
			return "DON'T COUNT ON AN EGG FOR THAT"
	return ""


## A new plane, a repaired one, a reloaded one: another egg, as soon as it flies.
func fresh() -> void:
	due = true
	id = ""
	roll_t = -1.0
	wait = 0.0
	fumes = 0.0
	left = 0


func needs() -> bool:
	return id != ""                                   # (the ground crew always has another one)


static func pick(not_this := "") -> String:
	var all := 0.0
	for k: String in EGGS:
		all += float(EGGS[k].of) if k != not_this else 0.0
	var at := randf() * all
	for k: String in EGGS:
		if k == not_this:
			continue
		at -= float(EGGS[k].of)
		if at <= 0.0:
			return k
	return "nest"


func lay(what: String) -> void:
	id = what
	last = what
	left = int(EGGS[id].shots)
	wait = 0.0
	roll_t = -1.0
	due = false
	var rare := int(EGGS[id].rare)
	g.used["kit_cuckoo_egg"] = true
	g.say_feed("%s: %s" % [WORDS[rare], EGGS[id].name], COLS[rare])
	Snd.play(["accept", "accept", "bell", "bell"][rare], -4.0 + rare * 2.0, [0.9, 1.1, 1.0, 1.35][rare])
	if rare == 3:
		g.fx.light(g.player.position, 120.0, 0.6)
		Snd.rumble(0.4, 0.4, 0.4)


func tick(dt: float) -> void:
	var p := g.player
	wait = maxf(wait - dt, 0.0)
	fumes = maxf(fumes - dt, 0.0)
	if fumes > 0.0:
		p.lever = minf(p.lever, 0.35)
		if fmod(fumes, 0.12) < dt:
			g.fx.sparks(p.position + p.att * Vector3(randf_range(-3, 3), 0.8, randf_range(-6, 9)), 2, 14.0, p.vel, Color(0.6, 0.75, 1.0))
	if id == "" and not p.wheels:
		if due and roll_t < 0.0:
			roll_t = 0.0
			due = false
		elif roll_t >= 0.0:
			var was := roll_t
			roll_t += dt
			if int(_ease(was) * 19.0) != int(_ease(roll_t) * 19.0):
				shown = (shown + 1) % EGGS.size()
				Snd.play("tick", -10.0, 1.0 + 0.4 * roll_t / ROLLS)
			if roll_t >= ROLLS:
				lay(pick(last))
		else:
			empty_t -= dt
			if empty_t <= 0.0:
				due = true
	next = _finds()
	if id != "" and not p.wheels and g.pad.release and EGGS[id].get("held", false):
		_shoot()


static func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t / ROLLS, 0.0, 1.0), 2.2)


## The one he has picked, the one in the sights, or whoever is nearest to the nose.
func _finds() -> Foe:
	var best: Foe = null
	var least := SIGHT if g.view != "top" else 24.0
	var nose := nose()
	for f in g.foes:
		if not _fair(f) or f.position.distance_squared_to(g.player.position) > 3.2e6:
			continue
		var to := f.position - g.player.position
		var a := rad_to_deg(nose.angle_to(to) if g.view != "top" else absf(Vector2(nose.x, nose.z).angle_to(Vector2(to.x, to.z)))) * (0.4 if f == g.choice.who else 1.0)
		if a < least:
			least = a
			best = f
	return best


static func _fair(f: Foe) -> bool:
	return f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and not f.t.has("flat")


func _mouth() -> Vector3:
	return g.player.position + g.player.att * MOUTH * float(g.plane.size)


## Ahead of whoever it is for, for something that is so fast.
func _way(fast: float) -> Vector3:
	if next == null:
		return nose()
	var to := next.position + Vector3.UP * (next.box.size.y * 0.35 if next.kind in ["sea", "site"] else 0.0) - _mouth()
	return (to + (next.vel - g.player.vel) * (to.length() / fast)).normalized()


func release() -> bool:
	if g.arm != "missile":
		return false
	if id == "":
		g.hands.say("IT HASN'T MADE UP ITS MIND" if roll_t >= 0.0 else ("THE EGG IS EMPTY.  ANOTHER ONE IN %d S" % ceili(maxf(empty_t, 0.0)) if not due else "NOTHING IN IT YET"), Pix.GOLD)
		Snd.play("empty", -8.0)
	elif not EGGS[id].get("held", false):
		_shoot()
	return true


func _shoot() -> void:
	if wait > 0.0 or left == 0:
		return
	var e: Dictionary = EGGS[id]
	if id == "blade" and not blade.is_empty():
		g.hands.say("IT IS STILL OUT THERE", Pix.DIM)
		Snd.play("empty", -9.0)
		wait = 0.4
		return
	g.used["kit_cuckoo_shot"] = true
	g.used["missile"] = true
	g.veil.noise(1.0)
	wait = float(e.again)
	var odd := randf() < float(e.odd) and not tame
	fire(id if id != "gold" else ["blunder", "ball", "bolt", "bertha", "blade", "pit", "nest"].pick_random(), odd)
	if left > 0:
		left -= 1
	if left == 0:
		id = ""
		empty_t = HATCH
		g.say_feed("THE EGG IS EMPTY.  ANOTHER ONE IN %d S" % int(HATCH), Pix.GOLD)


## odd: this one does what it likes.
func fire(what: String, odd: bool) -> void:
	match what:
		"nest":
			for i in 1 if id != "gold" else 10:
				_nest(odd)
		"blunder": _blunder(odd)
		"ball": _ball(odd)
		"bolt": _bolt(odd)
		"bertha": _bertha(odd)
		"blade": _throw(odd)
		"pit": _pit(odd)


func _kick(by: float, shakes: float) -> void:
	var p := g.player
	p.speed = maxf(p.speed - by, 45.0)
	p.vel = p.vel.limit_length(p.speed)
	g.shake = maxf(g.shake, shakes)
	Snd.rumble(minf(shakes, 1.0), minf(shakes, 1.0), 0.25)


# ---------------------------------------------------------------- grey

## Small rockets, each for somebody else. (One in thirty likes him best.)
func _nest(odd: bool) -> void:
	var m := Missile.new()
	var p := g.player
	m.position = _mouth() + Fx.anywhere() * 1.5
	m.vel = (nose() + Fx.anywhere() * 0.30).normalized() * (p.speed + 60.0)
	m.speed = p.speed + 60.0
	m.top = maxf(430.0, p.speed + 190.0)
	m.small = 0.24
	m.turn = 3.4
	m.life = 6.0
	m.by = "nest"
	var near := g.foes.filter(func(f: Foe) -> bool: return _fair(f) and f.position.distance_to(p.position) < 2800.0 and nose().angle_to(f.position - p.position) < 1.05)
	if not near.is_empty():
		m.target = near.pick_random() if next == null or randf() < 0.55 else next
	if odd:
		m.mine = false
		m.target = p
		m.turn = 2.2
		m.vel = m.vel.rotated(Vector3.UP, 0.8)
		g.say_feed("ONE OF THEM LIKES YOU", Pix.RED)
	g.add_child(m)
	g.rockets.append(m)
	Snd.play("zip", -9.0, randf_range(0.8, 1.2))
	g.fx.puff(m.position, p.vel + Fx.anywhere() * 5.0, 0.6, 2.4, 0.3, Color(0.92, 0.92, 0.95), 0, 0.0, 0.0)


## Everything that lay about in the workshop, in one shot. Its muzzle closes the further off he is: the cloud is as wide as a plane and a half where it meets him, and it gets there up to 1400 m.
## (Before, it opened by the same 5 degrees whatever it was for: nothing at 800 m.)
func _blunder(odd: bool) -> void:
	var p := g.player
	var way := _way(Game.GUN_FAST)
	if odd:                                           # it goes off at the wrong end
		for i in 14:
			g.fx.puff(_mouth(), p.vel * 0.8 + Fx.anywhere() * 14.0, 2.0, 9.0, 1.4, Color(0.12, 0.12, 0.13), 0, 2.0, 1.0)
		_kick(-35.0, 0.8)
		g.say_feed("IT WENT OFF BACKWARDS", Pix.RED)
		Snd.play("boom2", -4.0, 1.3)
		return
	var off := next.position.distance_to(p.position) if next else 700.0
	var wide := clampf(BLAST_R / maxf(off, 1.0), 0.010, 0.085)
	for i in 40:
		var s := Shot.new()
		s.pos = _mouth()
		s.vel = (way + Fx.anywhere() * randf_range(0.0, wide)).normalized() * Game.GUN_FAST * randf_range(0.94, 1.04) + p.vel
		s.life = 1.5
		s.dmg = 6.5
		s.fat = 1.3
		g.shots.append(s)
	g.fx.boom(_mouth() + way * 5.0, 3.2, p.vel)
	Snd.play("gun105", -3.0, 1.5)
	_kick(16.0, 0.7)


## A rubber ball. From whoever it hits it jumps on to the next one, and off the ground and the water as well.
func _ball(odd: bool) -> void:
	var p := g.player
	var n := Models.make("cuckoo_ball", 2.4, 0.0)
	add_child(n)
	var way := _way(400.0)
	if odd:
		way = (way + Vector3.UP * 0.5 + Fx.anywhere() * 0.5).normalized()
		g.say_feed("THAT ONE HAS ITS OWN IDEAS", Pix.GOLD)
	balls.append([n, _mouth(), way * 400.0 + p.vel, 9.0, null, 0])
	Snd.play("whoomp", -4.0, 1.7)
	_kick(4.0, 0.25)


func _balls(dt: float) -> void:
	for b: Array in balls.duplicate():
		var was: Vector3 = b[1]
		var v: Vector3 = b[2]
		v += Vector3.DOWN * Craft.G * 0.8 * dt
		var likes := _nearest(was, 700.0, [b[4]])        # (a little it bends towards them: rubber has a mind for that)
		if likes:
			v = v.normalized().slerp((likes.position + likes.vel * (likes.position.distance_to(was) / maxf(v.length(), 1.0)) - was).normalized(), 1.0 - exp(-1.9 * dt)).normalized() * v.length()
		var at := was + v * dt
		b[3] = float(b[3]) - dt
		var low := maxf(World.floor_y(at.x, at.z), 0.0)
		var hop := Vector3.ZERO
		if at.y < low + 3.0:
			at.y = low + 3.0
			var e := 6.0
			hop = Vector3(World.floor_y(at.x - e, at.z) - World.floor_y(at.x + e, at.z), 2.0 * e, World.floor_y(at.x, at.z - e) - World.floor_y(at.x, at.z + e)).normalized()
		else:
			var wall := g.town.struck(was, at)
			if not wall.is_empty():
				at = wall[1]
				hop = Vector3(-v.x, absf(v.y) * 0.4 + 20.0, -v.z).normalized()
				g.town.peck(wall[0], at, 40.0)
		if hop != Vector3.ZERO:
			v = v.bounce(hop) * 0.86
			b[4] = null
			Snd.at("tyres", at, g.cam, -2.0)
			g.fx.puff(at, Vector3.UP * 6.0, 1.5, 6.0, 0.6, Color(0.9, 0.9, 0.9), 0, 3.0, 1.0)
		for f in g.foes:
			if not _fair(f) or f == b[4] or f.position.distance_to(at) > BALL_R + f.box.size.length() * 0.25:
				continue
			b[4] = f
			b[5] = int(b[5]) + 1
			g.fx.sparks(at, 6, 40.0, f.vel)
			Snd.at("stomp", at, g.cam, 2.0)
			g.gun_harm(f, 30.0 * lerpf(float(f.t.get("armor", 1.0)), 1.0, 0.3), at)
			var to := _nearest(at, 1300.0, [f])
			var fast := v.length()
			v = ((to.position - at + (to.vel * (to.position.distance_to(at) / maxf(fast, 1.0)))).normalized() if to else (Fx.anywhere() + Vector3.UP).normalized()) * maxf(fast, 260.0)
			b[3] = maxf(float(b[3]), 3.0)
			break
		b[1] = at
		b[2] = v
		var n: Node3D = b[0]
		n.position = at
		n.rotate(Vector3(0.6, 0.2, 0.7).normalized(), dt * 9.0)
		if float(b[3]) <= 0.0 or int(b[5]) >= 7:
			g.fx.puff(at, Vector3.ZERO, 2.0, 7.0, 0.5, Color(1.0, 0.7, 0.3), 0, 0.0, 1.0)
			n.queue_free()
			balls.erase(b)


func _nearest(at: Vector3, far: float, but: Array) -> Foe:
	var best: Foe = null
	for f in g.foes:
		if _fair(f) and not f in but and f.position.distance_to(at) < far:
			far = f.position.distance_to(at)
			best = f
	return best


# ---------------------------------------------------------------- green

## From him to the first one, from that one to the next, five times.
func _bolt(odd: bool) -> void:
	var at := _mouth()
	if odd:                                           # it takes the short way
		for i in 5:
			_spark(at, g.player.position + g.player.att * Vector3(randf_range(-10, 10), randf_range(-1, 3), randf_range(-12, 14)))
		fumes = 2.6
		g.hurt = maxf(g.hurt, 0.5)
		g.say_feed("IT STRUCK YOUR OWN WIRES", Pix.RED)
		Snd.play("thunder2", 0.0, 1.5)
		_kick(0.0, 0.6)
		return
	var hits: Array[Foe] = []
	var to := next if next and next.position.distance_to(at) < 2200.0 else null
	if to == null:
		for i in 3:
			_spark(at, at + (nose() + Fx.anywhere() * 0.25).normalized() * randf_range(350, 700))
	var dmg := 52.0
	while to and hits.size() < 6:
		var there := to.position + Vector3.UP * (to.box.size.y * 0.4 if to.kind in ["sea", "site"] else 0.0)
		_spark(at, there)
		g.fx.sparks(there, 8, 50.0, to.vel, Color(0.7, 0.8, 1.0))
		g.fx.light(there, 90.0, 0.2)
		hits.append(to)
		at = there
		g.gun_harm(to, dmg * lerpf(float(to.t.get("armor", 1.0)), 1.0, 0.35), there)
		dmg *= 0.80
		to = _nearest(at, 1100.0, hits)
	g.world.flash = maxf(g.world.flash, 0.35)
	Snd.play("thunder1", 1.0, randf_range(1.2, 1.5))
	_kick(0.0, 0.35)


## One jump of it: crooked, and a side branch now and then.
func _spark(a: Vector3, b: Vector3) -> void:
	var n := clampi(int(a.distance_to(b) / 48.0), 3, 11)
	var was := a
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		if i < n:
			q += Fx.anywhere() * a.distance_to(b) * 0.036
		_one_ray(was, q, 1.0)
		if randf() < 0.3:
			_one_ray(q, q + ((b - a).normalized() + Fx.anywhere() * 0.8).normalized() * a.distance_to(b) * 0.16, 0.5)
		was = q


func _one_ray(a: Vector3, b: Vector3, power: float) -> void:
	for i in rays.size():
		if ray_t[i] <= 0.0:
			ray_t[i] = randf_range(0.14, 0.26)
			rays[i].show_from(a, b, power, 0.0)
			return


## A shell as big as a car, and it throws him back.
func _bertha(odd: bool) -> void:
	var p := g.player
	var n := Models.make("cuckoo_shell", 1.6, 0.0)
	add_child(n)
	var way := _way(760.0)
	shells.append([n, _mouth() + way * 6.0, way * 760.0 + p.vel, 5.0, 2.2 if odd else -1.0])
	g.fx.boom(_mouth() + way * 26.0, 5.0, p.vel + way * 60.0)      # (well ahead of him: he wants to see whom it hits)
	for i in 7:
		g.fx.puff(_mouth() + way * 8.0, p.vel * 0.7 + (way + Fx.anywhere() * 0.8).normalized() * 60.0, 2.5, 12.0, 1.6, Color(0.80, 0.78, 0.74), 0, 2.0, 1.4)
	g.bang(p.position, 1.4)
	Snd.play("gun105", 4.0, 0.6)
	_kick(72.0, 1.0)


func _shells(dt: float) -> void:
	for s: Array in shells.duplicate():
		var was: Vector3 = s[1]
		var at: Vector3 = was + (s[2] as Vector3) * dt
		var n: Node3D = s[0]
		var ends := false
		s[3] = float(s[3]) - dt
		if float(s[4]) >= 0.0 and float(s[3]) < 4.4:      # a dud: it falls, and thinks about it
			s[2] = (s[2] as Vector3) * exp(-1.6 * dt) + Vector3.DOWN * 26.0 * dt
			if float(s[4]) == 2.2:
				g.say_feed("A DUD ...", Pix.GOLD)
			s[4] = float(s[4]) - dt
			ends = float(s[4]) <= 0.0
			if ends:
				g.say_feed("... NO, IT ISN'T", Pix.GREEN)
			s[4] = maxf(float(s[4]), 0.0)
			at.y = maxf(at.y, World.floor_y(at.x, at.z) + 1.0)
		else:
			for f in g.foes:
				if f.side == 1 and f.dying < 0.0 and f.position.distance_squared_to(at) < 90000.0:
					var hit: Variant = f.struck(was, at)
					if hit == null and not f.big() and Geometry3D.get_closest_point_to_segment(f.position, was, at).distance_to(f.position) < 24.0:
						hit = f.position
					if hit != null:
						at = hit
						ends = true
						break
			var wall := g.town.struck(was, at)
			if not wall.is_empty():
				at = wall[1]
				ends = true
			ends = ends or at.y < World.floor_y(at.x, at.z) or float(s[3]) <= 0.0
		s[1] = at
		n.position = at
		if (s[2] as Vector3).length() > 5.0:
			n.basis = Basis.looking_at((s[2] as Vector3).normalized(), Vector3.UP if absf((s[2] as Vector3).normalized().y) < 0.98 else Vector3.BACK).scaled(n.scale)
		g.fx.puff(at, Vector3.ZERO, 1.6, 5.0, 1.1, Color(0.85, 0.85, 0.86), 0, 1.0, 0.0)
		if ends:
			g.strike.blast(at, 620.0, 560.0, 85.0, true, 0.7)
			if at.y < World.floor_y(at.x, at.z) + 60.0:
				g.fx.giant(at, World.wet(at.x, at.z))
			else:
				g.fx.boom(at, 34.0)
			g.bang(at, 2.4)
			n.queue_free()
			shells.erase(s)


# ---------------------------------------------------------------- blue

## Out, through everybody, and back to him.
func _throw(odd: bool) -> void:
	if not blade.is_empty():
		return
	var p := g.player
	var n := Models.make("cuckoo_blade", 2.6, 0.0)
	add_child(n)
	blade = [n, _mouth(), _way(420.0) * 420.0 + p.vel, 0.0, not odd, []]
	Snd.play("whoosh", 2.0, 0.8)
	_kick(6.0, 0.3)


func _blade(dt: float) -> void:
	if blade.is_empty():
		return
	var p := g.player
	var at: Vector3 = blade[1]
	var v: Vector3 = blade[2]
	blade[3] = float(blade[3]) + dt
	var t: float = blade[3]
	const OUT := 4.2
	var fast := maxf(p.speed + 330.0, 480.0)
	if t < OUT:                                       # from one to the next, as long as it goes out
		var to := _nearest(at, 2000.0, blade[5])
		if to:
			v = v.slerp((to.position + to.vel * 0.15 - at).normalized() * fast, 1.0 - exp(-5.0 * dt))
	elif bool(blade[4]):
		if t - dt < OUT:
			(blade[5] as Array).clear()               # (they get it twice)
		var home := p.position + p.vel * minf(at.distance_to(p.position) / fast, 1.0) - at
		v = v.normalized().slerp(home.normalized(), 1.0 - exp(-minf(2.0 + (t - OUT) * 2.0, 12.0) * dt)).normalized() * fast * minf(1.0 + (t - OUT) * 0.12, 2.0)
	at += v * dt
	var low := World.solid_y(at.x, at.z)
	if at.y < low + 6.0:
		at.y = low + 6.0
		v.y = absf(v.y) * 0.5
	for f in g.foes.duplicate():
		if _fair(f) and not f in blade[5] and f.position.distance_to(at) < 22.0 + f.box.size.length() * 0.3:
			(blade[5] as Array).append(f)
			g.fx.sparks(at, 12, 60.0, f.vel)
			Snd.at("rip", at, g.cam, 2.0)
			if f.kind == "air" and not f.has_meta("torn"):
				Wounds.rip(g, f, true)
			g.harm(f, 95.0 * lerpf(float(f.t.get("armor", 1.0)), 1.0, 0.3), at)
	for m: Missile in g.rockets.duplicate():          # and missiles, too
		if not m.mine and m.position.distance_to(at) < 26.0:
			g.fx.boom(m.position, 4.0)
			g.rockets.erase(m)
			m.queue_free()
	blade[1] = at
	blade[2] = v
	var n: Node3D = blade[0]
	n.position = at
	n.rotate_y(dt * 26.0)
	if fmod(t, 0.05) < dt:
		g.fx.puff(at, Vector3.ZERO, 1.2, 3.0, 0.35, Color(0.7, 0.85, 1.0), 0, 0.0, 0.0)
	if t > OUT and bool(blade[4]) and at.distance_to(p.position) < 26.0:
		Snd.play("clank", -2.0, 1.4)
		g.hands.say("CAUGHT", Pix.GREEN)
		_no_blade()
	elif t > (12.0 if bool(blade[4]) else 4.5):
		if not bool(blade[4]):
			g.say_feed("IT DOESN'T COME BACK.  THEY MAKE ANOTHER", Pix.GOLD)
			wait = 6.0
		_no_blade()


func _no_blade() -> void:
	if not blade.is_empty():
		(blade[0] as Node3D).queue_free()
		blade = []


static func _hole_mesh() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 28
	s.rings = 14
	return s


func _pit_node() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _hole_mesh()
	var m := ShaderMaterial.new()
	m.shader = preload("res://pit.gdshader")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Something small and heavy. Out there it opens, and everybody near it falls in.
func _pit(odd: bool) -> void:
	var p := g.player
	var n := _pit_node()
	n.scale = Vector3.ONE * 1.5
	var far := clampf(next.position.distance_to(p.position), 500.0, 1300.0) if next else 1000.0
	var fast := 420.0
	var secs := far / fast
	if odd:
		secs = 0.75
		g.say_feed("TOO EARLY!  GET AWAY FROM IT", Pix.RED)
	flying_pit = [n, _mouth(), _way(fast) * fast + p.vel, secs]
	Snd.play("whoomp", 0.0, 0.6)
	_kick(10.0, 0.4)


func _pits(dt: float) -> void:
	if not flying_pit.is_empty():
		flying_pit[1] = (flying_pit[1] as Vector3) + (flying_pit[2] as Vector3) * dt
		flying_pit[3] = float(flying_pit[3]) - dt
		var at: Vector3 = flying_pit[1]
		(flying_pit[0] as Node3D).position = at
		if float(flying_pit[3]) <= 0.0 or at.y < World.floor_y(at.x, at.z) + 25.0:
			pits.append([flying_pit[0], Vector3(at.x, maxf(at.y, World.floor_y(at.x, at.z) + 40.0), at.z), 0.0])
			flying_pit = []
			Snd.at("sonic", at, g.cam, 4.0)
			g.world.flash = maxf(g.world.flash, 0.3)
	for q: Array in pits.duplicate():
		q[2] = float(q[2]) + dt
		var t: float = q[2]
		var at: Vector3 = q[1]
		var n: MeshInstance3D = q[0]
		var big := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(PIT_S - 0.25, PIT_S, t))
		n.position = at
		n.scale = Vector3.ONE * maxf(40.0 * big * (1.0 + 0.05 * sin(t * 21.0)), 0.2)
		(n.material_override as ShaderMaterial).set_shader_parameter("run", t)
		for i in 3:                                   # what it draws in
			var d := Fx.anywhere() * randf_range(60, 190)
			g.fx.puff(at + d, d.cross(Vector3.UP).normalized() * 70.0 - d * 1.6, 2.2, 0.4, 0.55, Color(0.72, 0.45, 1.0) if randf() < 0.6 else Color(1.0, 0.75, 0.45), 3, 0.0, 0.0)
		if fmod(t, 0.5) < dt:
			g.fx.light(at, 190.0, 0.5)
			Snd.at("pull", at, g.cam, 3.0)
		for f in g.foes:
			var to := at - f.position
			if not _fair(f) or f.kind in ["site", "part"] or to.length() > PIT_PULLS:
				continue
			var k := 1.0 - to.length() / PIT_PULLS
			var by := to.normalized() * (50.0 + 330.0 * k) * (1.0 if f.kind in ["air", "drone", "bot"] else (0.35 if f.kind == "path" else 0.12)) * big * dt
			if f.kind in ["sea", "bot"]:
				by.y = 0.0
			f.position += by.limit_length(maxf(to.length() - 18.0, 0.0))
		for m in g.rockets:
			var to := at - m.position
			if to.length() < PIT_PULLS:
				m.vel = (m.vel + to.normalized() * 700.0 * big * dt).limit_length(m.speed)
				m.lost = m.lost or not m.mine
		var me := g.player
		var mine := at - me.position
		if g.state == "fly" and mine.length() < PIT_MINE and not me.wheels:
			me.position += mine.normalized() * 60.0 * (1.0 - mine.length() / PIT_MINE) * big * dt
			g.shake = maxf(g.shake, 0.25 * (1.0 - mine.length() / PIT_MINE))
			if mine.length() < 34.0:
				g.hit_me(120.0 * dt, at, false, "his own black hole")
		if t >= PIT_S:
			for f in g.foes.duplicate():
				if _fair(f) and f.position.distance_to(at) < PIT_BITES:
					g.harm(f, 420.0 * lerpf(float(f.t.get("armor", 1.0)), 1.0, 0.3), f.position)
			g.strike.blast(at, 320.0, 320.0, 120.0, false, 0.3)
			g.fx.boom(at, 30.0)
			g.world.flash = maxf(g.world.flash, 0.6)
			g.bang(at, 2.2)
			n.queue_free()
			pits.erase(q)


# ---------------------------------------------------------------- what flies on, and what one sees

func always(dt: float) -> void:
	for i in rays.size():
		if ray_t[i] > 0.0:
			ray_t[i] -= dt
			rays[i].mat.set_shader_parameter("power", clampf(ray_t[i] * 8.0, 0.0, 1.0) * randf_range(0.6, 1.0) if i > 0 or ray_t[i] < 0.3 else 0.02)
			rays[i].visible = ray_t[i] > 0.0
	_balls(dt)
	_shells(dt)
	_blade(dt)
	_pits(dt)
	if g.player.wheels:
		shown = 0
	var col := int(EGGS[id].rare) if id != "" else (int((EGGS[EGGS.keys()[shown]] as Dictionary).rare) if roll_t >= 0.0 else 0)
	for m: Dictionary in g.player.moving:
		if m.kind == "egg":
			(m.node as Node3D).visible = int(m.side) == col and (id != "" or roll_t >= 0.0 or due)


func away() -> void:
	for b: Array in balls + shells + pits:
		(b[0] as Node3D).queue_free()
	balls = []
	shells = []
	pits = []
	if not flying_pit.is_empty():
		(flying_pit[0] as Node3D).queue_free()
		flying_pit = []
	_no_blade()
	for r in rays:
		r.visible = false


func first_arm() -> String:
	return "EGG"


func on_top() -> bool:
	return true


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	var at := Vector2(98, 4)
	var rare := int(EGGS[id].rare) if id != "" else 0
	var col: Color = COLS[rare]
	var words := "EMPTY  %d S" % ceili(maxf(empty_t, 0.0))
	if id != "":
		words = EGGS[id].name
	elif roll_t >= 0.0:
		var k: String = EGGS.keys()[shown]
		words = EGGS[k].name
		col = COLS[int(EGGS[k].rare)]
	elif due:
		words = "?"
		col = Pix.GOLD
	else:
		col = Pix.DIM
	Pix.panel(c, Rect2(at, Vector2(132, 13)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	var o := at + Vector2(8, 6.5)                     # a small egg
	for i in 9:
		var y := i - 4.0
		var half := roundf(3.2 * sqrt(maxf(1.0 - pow((y - 0.5) / 4.8, 2.0), 0.0)) * (1.0 + y * 0.03))
		c.draw_rect(Rect2(roundf(o.x - half), roundf(o.y + y) - 0.5, half * 2.0, 1), col)
	c.draw_rect(Rect2(o.x - 1, o.y - 2, 1, 1), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(o.x + 1, o.y + 1, 1, 1), Color(0, 0, 0, 0.5))
	Pix.text(c, at + Vector2(16, 3), words, col if roll_t < 0.0 or fmod(roll_t, 0.12) < 0.08 else Pix.PAPER)
	if id != "":
		var much := ("%d" % left if left >= 0 else ("OUT" if not blade.is_empty() else "1")) if wait < 1.0 else "%d S" % ceili(wait)
		Pix.text(c, at + Vector2(129, 3), much, Pix.PAPER if wait <= 0.0 else Pix.DIM, 1, 2)
		if fmod(hud.seen, 40.0) >= 0.0 and not g.used.has("egg_" + id):      # what it does, until he has used this one
			Pix.text(c, Vector2(w * 0.5, h * 0.30), "%s: %s" % [Main.key("rocket"), EGGS[id].say], col, 1, 1)
			if g.used.has("kit_cuckoo_shot"):
				g.used["egg_" + id] = true
				g.used.erase("kit_cuckoo_shot")
	if g.player.wheels or g.strike.watching or g.spy.on or id == "" or next == null:
		return
	var q := hud._see(next.position)
	if q.z > 0.0:                                     # whom it is for: a small egg-shaped ring
		var r := clampf(4200.0 / maxf(next.position.distance_to(g.player.position), 1.0), 5.0, 13.0)
		for i in 14:
			var a := TAU * i / 14.0
			c.draw_rect(Rect2((Vector2(q.x, q.y) + Vector2(cos(a) * r * 0.8, sin(a) * r)).round(), Vector2.ONE), col)


func tips() -> Array:
	return [
		["kit_cuckoo_egg", 1.0, "WHAT IS IN THE EGG?"],
		["kit_cuckoo_shot", 7.0, "%s: WHATEVER IS IN THE EGG" % Main.key("rocket")],
	]


