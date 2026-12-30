class_name Seats
extends Node3D
## Who the player is right now: the pilot, the bomber's tail gunner, or the man at the gunship's three guns. The same button (L3, N) goes
## round the seats a plane has. While he shoots, the plane flies itself; his left stick still nudges it.

## The gunship's guns. fast: m/s, soft / hard / wide: like a bomb's, gap: seconds between rounds (as in the real one: 1,800 and 120 a
## minute), clip and reload: so many, then wait. Against buildings: bite: how far a hit reaches (m), tear: how hard (1 = one whole room),
## wall: what it takes from what holds the building together, fire: how likely it starts one, heavy: can bring any building down.
## The 25 mm has none of these: Town.peck. glow, long, thick: what one sees of a round on its way.
const GUNS: Array[Dictionary] = [
	{"id": "25", "name": "25 MM", "gap": 0.0333, "fast": 1050.0, "soft": 9.5, "hard": 2.0, "wide": 6.5, "clip": 270, "reload": 2.4, "loose": 0.0048, "shake": 0.10, "say": "GUN25",
		"glow": Color(1.0, 0.34, 0.12), "long": 27.0, "thick": 0.15},
	{"id": "40", "name": "40 MM", "gap": 0.5, "fast": 800.0, "soft": 130.0, "hard": 36.0, "wide": 19.0, "clip": 8, "reload": 2.4, "loose": 0.0016, "shake": 0.30, "say": "GUN40",
		"bite": 3.7, "tear": 2.2, "wall": 34.0, "fire": 0.22, "glow": Color(1.0, 0.55, 0.20), "long": 16.0, "thick": 0.42},
	{"id": "105", "name": "105 MM", "gap": 0.6, "fast": 620.0, "soft": 520.0, "hard": 420.0, "wide": 52.0, "clip": 1, "reload": 4.0, "loose": 0.0, "shake": 0.75, "say": "GUN105",
		"bite": 9.5, "tear": 3.4, "wall": 118.0, "fire": 0.6, "heavy": true, "glow": Color(1.0, 0.78, 0.42), "long": 30.0, "thick": 0.95},
]
const FOV := 25.0
## The gunners' domes: how far each can turn from straight back (tail) or all round, and up and down from the plane's own level (radians).
const DOMES := {
	"tail": {"name": "TAIL GUNNER", "side": 1.25, "low": -0.75, "high": 1.05, "ahead": false},
	"top": {"name": "TOP GUNNER", "side": 9.0, "low": -0.10, "high": 1.42, "ahead": true},
	"belly": {"name": "BELLY GUNNER", "side": 9.0, "low": -1.42, "high": 0.12, "ahead": true},
	# ---- the helicopters. mid: which way he looks (0 = ahead, to the left), otherwise backwards
	"chin": {"name": "GUNNER", "side": 1.92, "low": -0.87, "high": 0.37, "ahead": true, "mid": 0.0, "wide": 44.0, "close": 9.5},
	"left": {"name": "LEFT DOOR", "side": 1.18, "low": -1.10, "high": 0.42, "ahead": false, "mid": PI * 0.5},
	"right": {"name": "RIGHT DOOR", "side": 1.18, "low": -1.10, "high": 0.42, "ahead": false, "mid": -PI * 0.5},
	# ---- HORNBILL: behind the pilot, looking back, and down at what hangs there
	"aft": {"name": "LOAD MASTER", "side": 1.55, "low": -1.40, "high": 0.10, "ahead": false, "mid": PI},
	# ---- KITE: back to back with the pilot, behind glass on top of the body. Whoever comes from below he can't reach
	"rear": {"name": "REAR GUNNER", "side": 1.45, "low": -0.16, "high": 1.30, "ahead": false},
	# ---- PUFFIN: five of them. None can shoot far down: below is the hull of a boat, and that is where one gets at it
	"bow": {"name": "NOSE GUNNER", "side": 1.15, "low": -0.30, "high": 0.95, "ahead": true, "mid": 0.0},
	"back": {"name": "TOP GUNNER", "side": 9.0, "low": -0.12, "high": 1.42, "ahead": true, "mid": 0.0},
	"port": {"name": "LEFT GUNNER", "side": 1.20, "low": -0.30, "high": 0.90, "ahead": false, "mid": PI * 0.5},
	"starboard": {"name": "RIGHT GUNNER", "side": 1.20, "low": -0.30, "high": 0.90, "ahead": false, "mid": -PI * 0.5},
	"stern": {"name": "TAIL GUNNER", "side": 1.25, "low": -0.30, "high": 1.05, "ahead": false, "mid": PI},
	# ---- ROC: two more under her belly, for what is below. The one below the cabin is the heavy one
	"keel": {"name": "HEAVY BELLY GUN", "side": 9.0, "low": -1.42, "high": 0.02, "ahead": true, "mid": 0.0, "wide": 44.0, "close": 9.5},
	"under": {"name": "BELLY GUNNER", "side": 9.0, "low": -1.42, "high": 0.10, "ahead": false, "mid": PI},
}
const LEVEL := 0.13               # POTOO's sight: so far below the horizon at the highest (the sine of it)
const BOUNCES := 70               # so many rounds that glance off fly about at the same time

var g: Game
var at := "pilot"
var was := "pilot"
var since := 9.0                  # how long he has been sitting there
var yaw := 0.0                    # the tail gunner's sight, in the world
var pitch := 0.0
var hold := 0.0                   # the height and the way the plane keeps meanwhile
var course := Vector3.FORWARD
var view: MeshInstance3D          # the tail guns before his eyes
var door: MeshInstance3D          # the open door round a door gunner
var kick := 0.0
var gap_t := 0.0
var loads := {}                   # a gun he has left while it was loading -> when it is ready (the next one must not wait for it)
var fired := 0
# ---- the gunship
var gun := 0
var spot := Vector3.ZERO          # where the sight lies on the ground
var hub := Vector3.ZERO           # what the plane circles
var round_r := 1050.0
var high := 900.0
var white := true                 # the thermal picture
var left := [270, 8, 1]           # rounds in each gun, and how long until it is loaded again
var wait := [0.0, 0.0, 0.0]
var shells: Array = []            # [place, speed, which gun, seconds left, the crew's, how bright]
var bounces: Array = []           # rounds that glanced off: [place, speed, seconds left, which gun]
var eye := Vector3.ZERO
var look := Basis.IDENTITY
var mate_t := 3.0


func _init(game: Game) -> void:
	g = game


func all() -> Array:
	return ["pilot"] + (g.plane.get("seats", []) as Array)


func gunning() -> bool:
	return at != "pilot"


## At a gun with a sight of its own instead of two barrels before his eyes (hud.gd: _turret_sight): the COBRA's, and the heavy one below ROC.
func through_glass() -> bool:
	return at in ["chin", "keel"]


## In one of the domes with two machine guns: tail, top or belly. Or at a helicopter's gun: chin, left or right.
func dome() -> bool:
	return DOMES.has(at)


func reset() -> void:
	at = "pilot"
	since = 9.0
	gap_t = 0.0
	loads.clear()
	shells.clear()
	bounces.clear()
	left = [GUNS[0].clip, GUNS[1].clip, GUNS[2].clip]
	wait = [0.0, 0.0, 0.0]


func sit(where: String) -> void:
	if where == at:
		return
	loads[at] = g.clock + maxf(gap_t, 0.0)
	was = at
	at = where
	gap_t = maxf(float(loads.get(at, 0.0)) - g.clock, 0.0) if dome() else 0.0
	Snd.bladed = g.player.rotor != null and at == "pilot"      # (at once: whose sticks these are is asked before the next moment of the game)
	since = 0.0
	g.view_t = 0.0
	g.view_was = g.view
	let_go()
	if dome():
		yaw = atan2(-g.player.att.z.x, -g.player.att.z.z) + (PI if DOMES[at].ahead else 0.0)
		pitch = {"tail": 0.0, "top": 0.25, "belly": -0.35, "rear": 0.06}.get(at, -0.12)
		if DOMES[at].has("mid"):
			yaw = _middle(DOMES[at])
			if g.mark and is_instance_valid(g.mark) and Crew.in_arc(at, Crew.angles(g.player, g.mark.position - g.player.position)):      # he looks where the pilot looked
				var to := g.mark.position - Crew.eye_of(g, at)
				yaw = atan2(-to.x, -to.z)
				pitch = asin(clampf(to.normalized().y, -0.9, 0.9))
	elif at == "guns":
		_find_hub()
	else:
		g.aim.reset()
		take_over()
	if view:                                          # (each seat has its own gun)
		view.queue_free()
		view = null
	if door:
		door.queue_free()
		door = null
	for m: Dictionary in g.player.moving:              # (his own barrels he has before his eyes already)
		if m.kind == "mount":
			(m.node as Node3D).visible = g.plane.seats[int(m.way) - 1] != at
	Snd.play("whoosh", -12.0, 1.2)
	g.say_feed("PILOT'S SEAT" if at == "pilot" else ("GUNNER" if at == "guns" else str(DOMES[at].name)), Pix.PAPER)


## Nobody has his hands on the sticks: it keeps its height, and a helicopter hovers or flies on, as he left it.
func let_go() -> void:
	hold = g.player.position.y
	course = Vector3(g.player.ahead().x, 0, g.player.ahead().z).normalized()
	if g.player.rotor:
		g.player.rotor.go = g.player.rotor.flat_speed() if g.player.rotor.flat_speed() > 14.0 else 0.0


## His hands are back on them.
func take_over() -> void:
	var r := g.player.rotor
	if r == null:
		return
	r.keep = r.flat_speed() if r.flat_speed() > 14.0 else 0.0
	r.go = INF
	g.player.lever = Rotor.REST if not g.hands.alone() else r.level_lever()


## The next seat this plane has.
func swap() -> void:
	var list := all()
	if list.size() < 2:
		g.say_feed("ONLY ONE SEAT IN THIS ONE", Pix.DIM)
		Snd.play("empty", -8.0)
		return
	if g.player.wheels and at == "pilot" and g.plane.has("gunship"):
		g.say_feed("TAKE OFF FIRST", Pix.DIM)
		Snd.play("empty", -8.0)
		return
	g.used["seat"] = true
	sit(list[(list.find(at) + 1) % list.size()])


## Keeps the plane flying while its pilot is shooting. The left stick turns and climbs, gently.
func fly(dt: float, s: Vector2) -> void:
	var p := g.player
	p.by_lever = false
	p.auto = true
	p.effort = 0.8
	p.brake = false
	if p.wheels and g.kit.afloat():                   # (nobody at the wheel: it drifts, and is mended meanwhile)
		p.want = Vector2.ZERO
		p.push = 0.0
		return
	if p.wheels and dome() and p.rotor == null:       # on its wheels: it stands, or comes to a stop, and doesn't start by itself
		p.want = Vector2.ZERO
		p.push = 0.0
		p.brake = true
		return
	if at == "guns":
		_circle(dt, s)
		return
	if p.rotor or p.pods and p.nozzle_to > 0.3:
		stand_by(dt, s)
		return
	if Snd.opt.invert:                                # (up is up: he isn't flying it)
		s.y = -s.y
	course = course.rotated(Vector3.UP, -s.x * 0.42 * dt).normalized()
	if absf(s.x) < 0.1 and g.goal_of == "home" and not p.wheels:      # hands off: it goes home by itself
		var to := Vector3(g.field.x - p.position.x, 0, g.field.z - p.position.z)
		if to.length() > 1500.0:
			course = course.slerp(to.normalized(), minf(dt * 0.12, 1.0)).normalized()
	var least := g.kit.keeps()
	hold = clampf(hold + s.y * 45.0 * dt, least.x, 9000.0)
	var up := _slope(maxf(hold, _low_ahead() + least.y), 300.0)
	p.aim_at((course + Vector3.UP * up).normalized(), 2.0)
	p.push = 0.75 if up > 0.3 else 0.0


## A helicopter while its pilot is at a gun: it stays where it is, or flies on along its course. The left stick turns it, and lets it climb or sink.
func stand_by(dt: float, s: Vector2) -> void:
	var p := g.player
	if Snd.opt.invert:                                # (that is for flying by hand; here up is up)
		s.y = -s.y
	var moves := p.speed > 14.0
	if p.wheels:
		p.want = Vector2.ZERO
		p.push = 0.0
		return
	hold = clampf(hold + s.y * 12.0 * dt, 4.0, 4000.0)
	var floor_here := World.floor_y(p.position.x, p.position.z)
	var least := (maxf(_low_ahead(), floor_here) + 26.0) if moves else floor_here + 5.0
	var turn := s.x * 0.8
	if absf(s.x) > 0.1:
		course = Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	elif moves:
		turn = clampf(Vector2(p.ahead().x, p.ahead().z).angle_to(Vector2(course.x, course.z)) * 1.6, -0.6, 0.6)
	p.want = Vector2(turn, clampf((maxf(hold, least) - p.position.y) * 0.09, -0.6, 1.0))
	p.push = 0.0


func _middle(k: Dictionary) -> float:
	var d := g.player.att * -(Basis(Vector3.UP, float(k.mid))).z
	return atan2(-d.x, -d.z)


## The highest ground on the way we are going.
func _low_ahead() -> float:
	var p := g.player
	var low := 0.0
	for i in 11:
		var q := p.position + p.vel * i * 0.9
		low = maxf(low, maxf(World.solid_y(q.x, q.z), g.town.roof_at(q.x, q.z, 20.0)))
	return low


func _slope(to: float, soft: float) -> float:
	return clampf((to - g.player.position.y) / soft - g.player.vel.y / maxf(g.player.speed, 1.0) * 0.8, -0.30, 0.45)


# ---------------------------------------------------------------- the gunship's circle

## Something worth circling: what the sortie is about, else what lies ahead.
func _find_hub() -> void:
	var p := g.player.position
	var to := Vector3.INF
	for f in g.foes:
		if f.side == 1 and f.alive() and (f.meant(g.goal_of) or (g.goal_of == "" and f.kind in ["site", "bot", "sea"])):
			if to == Vector3.INF or f.position.distance_squared_to(p) < to.distance_squared_to(p):
				to = f.position
	if to == Vector3.INF:
		to = g.shaded[0][0] if not g.shaded.is_empty() else p + g.player.ahead() * 1500.0
	hub = Vector3(to.x, World.floor_y(to.x, to.z), to.z)
	spot = hub
	high = clampf(p.y - hub.y, 720.0, 1300.0)


func _circle(dt: float, s: Vector2) -> void:
	var p := g.player
	if Snd.opt.invert:                                # (that is for flying; here up is up)
		s.y = -s.y
	if s.length() > 0.12:                             # the circle moves over the ground, the way the picture lies
		var right := Vector3(look.x.x, 0, look.x.z).normalized()
		var ahead := Vector3(-look.z.x, 0, -look.z.z).normalized()
		hub += (right * s.x + ahead * s.y) * 120.0 * dt
	var drift := Vector3(spot.x - hub.x, 0, spot.z - hub.z)
	if drift.length() > 420.0:                        # it follows what he looks at
		hub += drift.normalized() * minf((drift.length() - 420.0) * 0.10, 45.0) * dt
	hub.y = World.floor_y(hub.x, hub.z)
	var rel := Vector3(p.position.x - hub.x, 0, p.position.z - hub.z)
	var far := rel.length()
	var out := rel / maxf(far, 1.0)
	var way := out.rotated(Vector3.UP, PI * 0.5)      # against the clock: the guns look out to the left
	way = (way - out * clampf((far - round_r) / 420.0, -0.9, 0.9)).normalized()
	var up := _slope(maxf(hub.y + high, _low_ahead() + 260.0), 260.0)
	p.aim_at((way + Vector3.UP * up).normalized(), 1.7)
	p.push = 0.7 if up > 0.2 or p.speed < p.cruise * 0.85 else 0.0


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	since += dt
	kick = maxf(kick - dt * 6.0, 0.0)
	if at != "pilot" and (g.state != "fly" or dome() and not (g.plane.get("seats", []) as Array).has(at)):      # (another plane, and no such seat in it)
		at = "pilot"
	_shells(dt)
	for i in GUNS.size():
		if wait[i] > 0.0:
			wait[i] -= dt
			if wait[i] <= 0.0:
				left[i] = GUNS[i].clip
				if at == "guns" and i == gun:
					Snd.play("loaded", -8.0)
	if g.state == "fly" and g.pad.seat and not at in ["post", "ship"]:
		g.pad.seat = false
		if not g.strike.watching:
			swap()
	if dome():
		if not g.strike.watching:
			_tail(dt)
	elif at == "guns":
		_gunship(dt)
	elif g.plane.has("gunship") and g.state == "fly" and not g.player.wheels:
		_mate(dt)
	if view:
		view.visible = dome() and g.state == "fly" and since > 0.25 and not g.strike.watching
		view.position = Vector3(0, 0, kick * 0.05)
	if door:
		door.visible = view.visible
	var hot := 1.0 if at == "guns" and white and since > 0.35 and g.state == "fly" and not g.strike.watching else 0.0
	RenderingServer.global_shader_parameter_set("thermal", hot)


func thermal() -> bool:
	return at == "guns" and white


# ---------------------------------------------------------------- the tail

func tail_dir() -> Vector3:
	return -(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z


func _turn(dt: float, rate: Vector2, fine: float) -> Vector2:
	var speed: float = (0.35 + 0.13 * float(Snd.opt.aim_speed)) * fine
	return Vector2(g.pad.aim.x * rate.x, g.pad.aim.y * rate.y) * speed * dt + g.pad.aim_mouse * speed


func _tail(dt: float) -> void:
	var p := g.player
	var k: Dictionary = DOMES[at]
	if k.has("mid"):
		_beside(dt, k)
		return
	var d := _turn(dt, Vector2(1.7, 1.2), lerpf(1.0, 0.45, g.aim.zoom))
	yaw = wrapf(yaw - d.x, -PI, PI)
	pitch = clampf(pitch + d.y, -1.1, 1.3)
	var back := atan2(-p.att.z.x, -p.att.z.z)         # he can turn his guns so far, and no further
	yaw = wrapf(back + clampf(wrapf(yaw - back, -PI, PI), -float(k.side), float(k.side)), -PI, PI)
	var flat := asin(clampf(p.att.z.y, -1.0, 1.0)) * cos(wrapf(yaw - back, -PI, PI))       # how the plane itself is tilted that way
	pitch = clampf(pitch, flat + float(k.low), flat + float(k.high))
	if view == null:
		view = Models.make("tail_guns", 1.0, 0.0, false)
		view.layers = 1
		g.cam.add_child(view)
	gap_t -= dt
	if g.pad.fire and not g.jammed and gap_t <= 0.0:
		gap_t = 0.042
		fired += 1
		g.used["tail"] = true
		g.heat += 0.0085
		if g.heat >= 1.0:
			g.heat = 1.0
			g.jammed = true
			Snd.play("jam", -4.0)
		g.fired += 1
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		var s := Shot.new()
		var side := -1.0 if fired % 2 else 1.0
		s.pos = eye + b * Vector3(0.7 * side, -0.9, -5.0)
		var dir := tail_dir()
		var close := deg_to_rad(3.4)                  # a little help, as for the pilot
		for f in g.foes:
			if f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and not f.t.has("flat"):
				var to := g.lead_to(f)
				if to.length() < 1300.0 and dir.angle_to(to) < close:
					close = dir.angle_to(to)
					dir = to.normalized()
		s.vel = (dir + Fx.anywhere() * 0.004).normalized() * Stage.GUN_FAST + p.vel
		s.life = 1.35
		s.dmg = 6.0
		s.fat = 0.55
		s.col = Color(1.0, 0.82, 0.42)
		g.shots.append(s)
		kick = 1.0
		Snd.play("gun", -8.0, randf_range(0.84, 0.92))
		g.shake = maxf(g.shake, 0.12)
	g.heat = maxf(g.heat - dt * (0.40 if not g.pad.fire or g.jammed else 0.0), 0.0)
	if g.jammed and g.heat < 0.35:
		g.jammed = false


## A gunner in a helicopter: at the sight of the turret under the nose, or in a door. How far he can turn is counted from the machine as it lies
## now; when it turns away under him, the gun stops at its end and comes along.
func _beside(dt: float, k: Dictionary) -> void:
	var p := g.player
	var fine := lerpf(1.0, 0.45 if not through_glass() else 0.17, g.aim.zoom)
	var d := _turn(dt, Vector2(1.7, 1.2) if not through_glass() else Vector2(1.35, 0.95), fine)
	yaw = wrapf(yaw - d.x, -PI, PI)
	pitch = clampf(pitch + d.y, -1.4, 1.3)
	var a := Crew.angles(p, tail_dir())
	var side := wrapf(a.x - float(k.mid), -PI, PI)
	var b := Vector2(clampf(side, -float(k.side), float(k.side)), clampf(a.y, float(k.low), float(k.high)))
	if absf(b.x - side) + absf(b.y - a.y) > 0.0001:
		var out := p.att * -(Basis(Vector3.UP, float(k.mid) + b.x) * Basis(Vector3.RIGHT, b.y)).z
		yaw = atan2(-out.x, -out.z)
		pitch = asin(clampf(out.y, -0.99, 0.99))
	if view == null and not through_glass():
		view = Models.make("door_gun" if at in ["left", "right"] else "tail_guns", 1.0, 0.0, false)
		view.layers = 1
		g.cam.add_child(view)
	if door == null and at in ["left", "right"]:
		door = Models.make("door_frame", 1.0, 0.0, false)
		door.layers = 1
		g.cam.add_child(door)
	if door:                                          # (it turns with the machine, not with his head)
		door.basis = (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).inverse() * p.pose() * Basis(Vector3.UP, float(k.mid))
	gap_t -= dt
	var gun_of: Dictionary = (g.plane.crew as Dictionary)[at]
	var far: float = gun_of.get("reach", float(gun_of.far) * 1.25)
	if g.pad.fire and not g.jammed and gap_t <= 0.0:
		gap_t = float(gun_of.gap) * 0.85
		fired += 1
		g.used["tail"] = true
		g.heat += 0.0092 if at == "chin" else 0.0068
		if g.heat >= 1.0:
			g.heat = 1.0
			g.jammed = true
			Snd.play("jam", -4.0)
		g.fired += 1
		var turned := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		var dir := tail_dir()
		var close := deg_to_rad(2.6 if at != "chin" else 1.7)      # a little help, as for every other gunner
		for f in g.foes:
			if f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and not f.t.has("flat"):
				var to := g.lead_to(f)
				if to.length() < far and dir.angle_to(to) < close:
					close = dir.angle_to(to)
					dir = to.normalized()
		var from := Crew.eye_of(g, at) + turned * (Vector3(0.15, -0.9, -3.4) if at != "chin" else Vector3(0, -0.5, -2.2))
		if gun_of.has("shell"):
			_heavy(from, dir, far, int(gun_of.shell))
		else:
			Crew.shoot(g, from, dir, float(gun_of.get("his", float(gun_of.dmg) * 1.25)), far, at, true)
		kick = 1.0
		g.shake = maxf(g.shake, 0.12 if at != "chin" else 0.16)
	g.heat = maxf(g.heat - dt * (0.40 if not g.pad.fire or g.jammed else 0.0), 0.0)
	if g.jammed and g.heat < 0.35:
		g.jammed = false
	if at == "chin" and g.pad.rocket:                 # he has the missiles, too
		g.missile_away()


## The heavy gun under a belly (ROC): the shell goes where his sight meets the ground, or to whoever is right beside it.
func _heavy(from: Vector3, dir: Vector3, far: float, i: int) -> void:
	var to := _ground_at(from, dir)
	var close := deg_to_rad(2.6)
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and from.distance_to(f.position) < far:
			var there := Choice.middle(f) + f.vel * (from.distance_to(f.position) / float(GUNS[i].fast))
			if dir.angle_to(there - from) < close:
				close = dir.angle_to(there - from)
				to = there
	shell_to(from, to, i, false, g.player.vel)
	if g.veil.hides():
		g.veil.noise(2.4)


## A shell from there to that place. It keeps the speed v of whoever fires it and falls on its way: it is aimed ahead of both.
func shell_to(from: Vector3, to: Vector3, i: int, mate: bool, v: Vector3, loose := 0.0) -> void:
	var fast := float(GUNS[i].fast)
	var secs := from.distance_to(to) / fast
	var up := to
	for n in 3:
		up = to - v * secs + Vector3.UP * 0.5 * Craft.G * secs * secs
		secs = from.distance_to(up) / fast
	var dir := ((up - from).normalized() + Fx.anywhere() * loose).normalized()
	shells.append([from, dir * fast + v, i, 6.0, mate, 1.0])
	var near := clampf(1.0 - from.distance_to(g.cam.position) / 1500.0, 0.0, 1.0)
	if near > 0.0:
		Snd.play(["gun25", "gun40", "gun105"][i], [-7.0, -3.0, 2.0][i] - (7.0 if mate else 0.0) - 16.0 * (1.0 - near), randf_range(0.95, 1.05))
	g.fx.light(from + dir * 6.0, [22.0, 45.0, 130.0][i], [0.05, 0.10, 0.22][i])
	for n in [1, 4, 12][i]:
		g.fx.puff(from + dir * (4.0 + n * 1.8), v * 0.8 + dir * randf_range(15, 45) + Fx.anywhere() * [2.0, 5.0, 8.0][i], 1.2 + i, 3.0 + i * 4.0, randf_range(0.3, 0.9) + i * 0.4, Color(0.72, 0.70, 0.68), 0, 1.0, 1.5)
	g.fx.puff(from + dir * 4.0, v + dir * 20.0, [1.7, 5.0, 10.0][i], [2.6, 8.0, 16.0][i], [0.035, 0.06, 0.11][i], Color(1.0, 0.86, 0.6), 5)
	if not mate:
		g.shake = maxf(g.shake, float(GUNS[i].shake) * 0.8)
		Snd.rumble([0.0, 0.3, 0.9][i], [0.25, 0.6, 1.0][i], [0.05, 0.10, 0.28][i])


# ---------------------------------------------------------------- the gunship's guns

func _gunship(dt: float) -> void:
	var p := g.player
	if g.pad.view:
		g.pad.view = false
		white = not white
		Snd.play("tick", -5.0)
	for i in 3:
		if g.pad["gun_%d" % (i + 1)]:
			_take(i)
	if g.pad.next or g.pad.swap:
		_take((gun + 1) % 3)
	elif g.pad.swap_back:
		_take((gun + 2) % 3)
	g.pad.next = false
	g.pad.swap = false
	g.pad.swap_back = false
	var d := _turn(dt, Vector2(0.50, 0.42), lerpf(1.0, 0.34, g.aim.zoom))
	if g.plane.has("below"):
		_look_below(d)
	else:
		eye = p.position + p.att * Vector3(-2.6, -2.2, -4.0)
		var to := spot - eye
		if d != Vector2.ZERO:
			var a := atan2(-to.x, -to.z) - d.x
			var e := clampf(asin(clampf(to.normalized().y, -1.0, 1.0)) + d.y, -1.5, -0.13)
			spot = _ground_at(eye, -(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, e)).z)
			to = spot - eye
		look = Basis.looking_at(to.normalized(), Vector3.UP)
	if absf(g.pad.wheel) > 0.0:
		g.aim.zoom = clampf(g.aim.zoom + g.pad.wheel * 0.25, 0.0, 1.0)
	gap_t = maxf(gap_t - dt, -dt)
	var k: Dictionary = GUNS[gun]
	if g.pad.fire and gap_t <= 0.0 and left[gun] > 0:
		g.used["gunship"] = true
		while gap_t <= 0.0 and left[gun] > 0:         # (at a slow frame two rounds at once)
			_shoot(gun, spot)
			gap_t += float(k.gap)
	elif g.pad.fire and left[gun] <= 0 and gap_t <= 0.0:
		gap_t = 0.5
		Snd.play("empty", -12.0)


## Under the belly (POTOO): the sight goes everywhere, also through straight down and out on the other side. Up in the picture is where the nose points, so nothing turns round under him; what lies far
## off the plane turns its nose to by itself (kit_potoo.gd).
func _look_below(d: Vector2) -> void:
	var p := g.player
	eye = p.position + p.frame * ((g.plane.below as Vector3) * float(g.plane.size))
	var nose := Vector3(-p.frame.z.x, 0, -p.frame.z.z).normalized()
	var to := (spot - eye).normalized()
	if d != Vector2.ZERO:
		var b := Basis.looking_at(to, nose)
		to = -(b * Basis(Vector3.UP, -d.x) * Basis(Vector3.RIGHT, d.y)).z
		if to.y > -LEVEL:                             # (no higher than a little below the horizon)
			var on := Vector2(to.x, to.z).normalized() * sqrt(1.0 - LEVEL * LEVEL)
			to = Vector3(on.x, -LEVEL, on.y)
		spot = _ground_at(eye, to)
		to = (spot - eye).normalized()
	look = Basis.looking_at(to, nose)


## Where the guns are: out of its left side, or one beside the other in the turret below.
func _gun_at(i: int, to: Vector3) -> Vector3:
	var p := g.player
	if not g.plane.has("below"):
		return p.position + p.att * Vector3(-4.0, -1.0, [-6.0, 3.0, 5.0][i])
	var at_it := p.position + p.frame * ((g.plane.below as Vector3) * float(g.plane.size))
	return at_it + look.x * [-0.65, 0.6, 0.0][i] + (to - at_it).normalized() * 2.6 + look.y * -0.9


func _take(i: int) -> void:
	if i != gun:
		gun = i
		gap_t = 0.15
		Snd.play("tick", -4.0, 0.9 + 0.1 * i)


## Where this line of sight meets the ground.
func _ground_at(from: Vector3, dir: Vector3) -> Vector3:
	var t := clampf((from.y - World.floor_y(from.x, from.z)) * 0.6, 4.0, 200.0)
	var q := from
	for i in 160:
		q = from + dir * t
		var y := World.floor_y(q.x, q.z)
		if q.y <= y + 1.0:
			return Vector3(q.x, y, q.z)
		t += maxf((q.y - y) * 0.45, 4.0)
		if t > 4200.0:
			break
	return Vector3(q.x, World.floor_y(q.x, q.z), q.z)


func _shoot(i: int, where: Vector3, mate := false) -> void:
	var k: Dictionary = GUNS[i]
	if not mate:
		left[i] -= 1
		if left[i] <= 0:
			wait[i] = k.reload
		g.fired += 1
		if g.veil.hides():
			g.veil.noise([0.6, 1.2, 2.4][i])
	var p := g.player
	var from := _gun_at(i, where)
	# the round keeps the plane's own speed and falls on its way: aim ahead of that
	var to := where + Vector3.UP
	var secs := from.distance_to(to) / float(k.fast)
	for n in 2:
		var up := to - p.vel * secs + Vector3.UP * 0.5 * Craft.G * secs * secs
		secs = from.distance_to(up) / float(k.fast)
		to = where + Vector3.UP
	var dir := (to - p.vel * secs + Vector3.UP * 0.5 * Craft.G * secs * secs - from).normalized()
	dir = (dir + Fx.anywhere() * float(k.loose) * randf()).normalized()
	shells.append([from, dir * float(k.fast) + p.vel, i, 6.0, mate, randf_range(0.65, 1.0) if i == 0 else 1.0])
	g.shake = maxf(g.shake, float(k.shake) * (0.4 if mate else 1.0))
	if i > 0 or left[0] % 2 == 0:
		if g.plane.has("quiet"):                      # (sleeves on its barrels)
			Snd.play(["hush25", "hush40", "hush105"][i], [-9.0, -12.0, -1.0][i], randf_range(0.95, 1.05))
		else:
			Snd.play(["gun25", "gun40", "gun105"][i], [-7.0, -3.0, 2.0][i] - (8.0 if mate else 0.0), randf_range(0.95, 1.05))
	Snd.rumble([0.0, 0.3, 0.9][i], [0.25, 0.6, 1.0][i], [0.05, 0.10, 0.28][i])
	_muzzle(i, from + dir * 5.0, dir)


## What one sees of a shot at the gun: a flicker, a flash, or a ball of fire that lights up the whole plane.
func _muzzle(i: int, at_gun: Vector3, dir: Vector3) -> void:
	var v := g.player.vel
	if i > 0 or randf() < 0.4:
		g.fx.light(at_gun + dir * 4.0, [22.0, 45.0, 130.0][i], [0.05, 0.10, 0.22][i])
	if at == "guns" and since > 0.2:                  # his camera hangs right beside the barrels: a wisp of smoke in the picture, no more
		if i > 0:
			for n in [0, 2, 5][i]:
				g.fx.puff(at_gun + dir * (26.0 + n * 7.0), v + dir * randf_range(20, 60) + Fx.anywhere() * 4.0, 1.5, 7.0 + i * 3.0, randf_range(0.3, 0.7), Color(0.72, 0.70, 0.68), 0, 1.0, 1.0)
		return
	g.fx.puff(at_gun, v + dir * 20.0, [1.7, 5.0, 13.0][i] * randf_range(0.8, 1.2), [2.6, 8.0, 21.0][i], [0.035, 0.06, 0.11][i], Color(1.0, 0.86, 0.6), 5)
	if i == 0 and fmod(g.clock, 0.1) > 0.034:         # (thirty a second: not every one smokes)
		return
	for n in [1, 4, 16][i]:
		g.fx.puff(at_gun + dir * (n * 1.6), v * 0.7 + dir * [24.0, 34.0, 52.0][i] * randf_range(0.4, 1.0) + Fx.anywhere() * [2.0, 5.0, 9.0][i], 1.2 + i, 3.0 + i * 5.0, randf_range(0.3, 0.8) + i * 0.5, Color(0.72, 0.70, 0.68), 0, 1.0, 1.5)
	if i == 2:
		for n in 5:
			g.fx.puff(at_gun + dir * n * 2.5, v + dir * randf_range(20, 50), 3.0, 7.0, randf_range(0.10, 0.22), Color.WHITE, 1, 0.0, 2.0)
		g.war.ring(at_gun, 0.35)


func _shells(dt: float) -> void:
	var keep := []
	for s: Array in shells:
		var a: Vector3 = s[0]
		s[1] = (s[1] as Vector3) + Vector3.DOWN * Craft.G * dt
		var b: Vector3 = a + (s[1] as Vector3) * dt
		s[0] = b
		s[3] -= dt
		var hit := Vector3.INF
		var on: Foe = null
		var house: Town.Block = null
		var wall := g.town.struck(a, b)
		if not wall.is_empty():
			hit = wall[1]
			house = wall[0]
		for f in g.foes:
			if f.side == 1 and f.alive() and not f.shut and f.position.distance_squared_to(b) < 30000.0:
				var q: Variant = f.struck(a, b)
				if q != null and (hit == Vector3.INF or a.distance_squared_to(q) < a.distance_squared_to(hit)):
					hit = q
					on = f
					house = null
		if hit == Vector3.INF and b.y < 700.0 and b.y <= World.roof_y(b.x, b.z):
			hit = Vector3(b.x, World.floor_y(b.x, b.z), b.z)
		if hit == Vector3.INF and s[3] > 0.0:
			keep.append(s)
		elif hit != Vector3.INF:
			_burst(int(s[2]), hit, on, s[4], house, (s[1] as Vector3).normalized())
	shells = keep
	keep = []
	for s: Array in bounces:
		s[1] = (s[1] as Vector3) * (1.0 - 0.5 * dt) + Vector3.DOWN * 14.0 * dt
		s[0] = (s[0] as Vector3) + (s[1] as Vector3) * dt
		s[2] -= dt
		if s[2] > 0.0 and (s[0] as Vector3).y > World.floor_y(s[0].x, s[0].z):
			keep.append(s)
	bounces = keep


## It arrives. on: the machine it hit, house: the building, way: where it was going.
func _burst(i: int, where: Vector3, on: Foe, mate: bool, house: Town.Block = null, way := Vector3.DOWN) -> void:
	var k: Dictionary = GUNS[i]
	var wet := World.wet(where.x, where.z) and where.y < World.floor_y(where.x, where.z) + 2.0
	var razed := g.razed
	var hits := g.strike.blast(where, float(k.soft), float(k.hard), float(k.wide), false, 0.0, false, i == 0)
	if on and on.kind in ["air", "drone", "path"]:
		g.harm(on, float(k.soft) * 1.6, where)
		hits.append(on)
	if i == 0:
		if house:
			g.town.peck(house, where, k.soft)
	else:
		_on_the_town(k, where, house, way)
	var fell := g.razed - razed
	if fell > 0:
		g.strike._count_houses(fell)
	if not mate and (not hits.is_empty() or fell > 0 or on or house):
		g.landed += 1
	if wet:
		g.fx.splash(Vector3(where.x, World.floor_y(where.x, where.z) + 1.0, where.z), [3.0, 9.0, 24.0][i])
		return
	if on == null and bounces.size() < BOUNCES and randf() < [0.16, 0.10, 0.0][i]:       # off hard ground, a tin roof, concrete
		var up := Vector3(way.x, absf(way.y) * randf_range(0.2, 0.9), way.z).normalized()
		bounces.append([where + Vector3.UP, (up + Fx.anywhere() * 0.45).normalized() * randf_range(90.0, 240.0), randf_range(0.5, 1.9), i])
		if randf() < 0.4:
			Snd.at("ricochet", where, g.cam, -2.0)
	match i:
		0:
			g.fx.sparks(where + Vector3.UP, 3, 34.0)
			if randf() < 0.5:
				g.fx.puff(where + Vector3.UP, -way * 6.0 + Vector3.UP * 7.0, 1.4, 5.0, 0.9, (house.k.dust as Color) if house else Color(0.58, 0.52, 0.44), 0, 2.0, 1.2)
			g.fx.puff(where + Vector3.UP, Vector3.ZERO, 2.5, 4.0, 0.06, Color.WHITE, 5)
			if house and randf() < 0.22:
				g.fx.debris(where - way, 2, 14.0, 0.7, house.k.dust, Vector3.ONE, -way * 6.0)
			if randf() < 0.18:
				Snd.at("hit", where, g.cam, 2.0)
		1:
			g.fx.pop_small(where)
			g.fx.light(where + Vector3.UP * 4.0, 60.0, 0.35)
			g.fx.debris(where + Vector3.UP, 5, 24.0, 0.9, Color(0.42, 0.38, 0.32), Vector3(3, 1, 3))
			if house == null:
				g.ground.burn(where, 7.0, 0.7)
			g.bang(where, 0.6)
		2:
			if house == null:
				g.fx.crater(where, 21.0)
				g.fx.dust(where, 34.0)
				g.fx.debris(where + Vector3.UP * 2.0, 26, 48.0, 1.5, Color(0.42, 0.38, 0.32), Vector3(7, 2, 7))
				g.ground.burn(where, 21.0)
				g.strike._scar("crater", where, 0.8)
			else:                                     # inside a building: it comes back out of the hole
				g.fx.boom(where, 13.0)
				g.fx.boom(where + way * 6.0, 9.0)
				for n in 14:
					g.fx.puff(where - way * 2.0, (-way + Fx.anywhere() * 0.8).normalized() * randf_range(10, 46), 4.0, randf_range(10, 20), randf_range(1.4, 3.2), (house.k.dust as Color).lerp(Color(0.5, 0.47, 0.44), 0.5), 0, -3.0, 1.2)
			g.fx.light(where + Vector3.UP * 8.0, 170.0, 0.7)
			g.bang(where, 1.6)


## A shell and the buildings: the one it struck, and whatever stands close by.
func _on_the_town(k: Dictionary, where: Vector3, house: Town.Block, way: Vector3) -> void:
	var t := g.town
	if house:
		t.shell(house, where, way, k)
	var out: float = float(k.bite) * 2.2
	for q in t.around(where, out):
		if q == house or where.y > q.at.y + q.top + out:
			continue
		var far := 1.0 - Town.gap(q, where) / out
		if q.plan and not q.ours:
			t.jobs.append([q, t._near(q, where), float(k.bite) * 1.2, float(k.tear) * far * 0.8, 0 if k.has("heavy") else Town.SMALL, 0.6, true])
		if k.has("heavy") or q.full <= 200.0:
			t.hurt(q, float(k.wall) * far * 0.7, where)
	if house == null:
		t._villages(where, 420.0 if k.has("heavy") else 46.0, out, true)


## While he flies it himself the crew shoots: at robots, trucks and guns on the left.
func _mate(dt: float) -> void:
	mate_t -= dt
	if mate_t > 0.0 or g.plane.has("quiet"):          # (POTOO's crew waits for him: nobody creeps up on somebody with a gun going off)
		return
	mate_t = 0.45
	var best: Foe = null
	var far := 1900.0
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind in ["bot", "site", "sea"] and not f.t.has("flat"):
			var to := f.position - g.player.position
			if to.length() < far and (-g.player.att.x).dot(to.normalized()) > 0.45:
				far = to.length()
				best = f
	if best and fmod(g.clock, 4.0) < 2.4:
		_shoot(1, best.position + best.vel * (far / 800.0) + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), true)


# ---------------------------------------------------------------- the camera

func rig() -> Array:
	if at == "post":                                  # a gun on the ground: post.gd
		return g.beach.post.rig()
	if at == "ship":
		return g.ship.rig()
	var p := g.player
	if dome() and DOMES[at].has("mid"):
		var k: Dictionary = DOMES[at]
		eye = Crew.eye_of(g, at)
		return [eye, Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), lerpf(float(k.get("wide", 62.0)), float(k.get("close", 30.0)), g.aim.zoom)]
	if dome():
		var seat: Vector3 = g.plane[at + "_seat"]
		eye = p.position + p.pose() * (seat * float(g.plane.size))
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		var lean := atan2(p.att.x.y, p.att.y.y)       # the horizon tilts with the plane, seen backwards
		lean *= cos(wrapf(yaw - atan2(-p.att.z.x, -p.att.z.z), -PI, PI))
		return [eye, b * Basis(Vector3.BACK, lean * 0.85), lerpf(62.0, 30.0, g.aim.zoom)]
	return [eye, look, lerpf(FOV, 7.5, g.aim.zoom)]


## Nothing of our own plane before the gunner's eyes.
func hides_plane() -> bool:
	return at != "pilot" and at != "rear" and since > 0.2 and g.state == "fly" and not g.strike.watching and (not at in ["top", "back"] or pitch > 0.6)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("thermal", 0.0)
