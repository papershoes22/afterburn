extends Flight
## STARLING, the leader of a flock. About sixty small drones fly wherever it flies, like the birds do: no two alike, and all of them together one thing that breathes and turns. The trick button pours them
## over whoever he points at, and calls them back; held, they close round him and catch what comes for him. Each one that hits something is gone, and new ones join all the time.
## None of them is a Foe or a node: a bird is one row in a few arrays, and all of them are two MultiMeshes (wings up, wings down). `how` says what it is doing. WITH him it is worked out from him (`off`: where,
## `v`: how fast, both seen from him), so that it can't fall behind however fast he is; everybody else flies by himself through the world (`at`, `v`).

enum {GONE, WITH, AFTER, COMES}

const MANY := 60
const SIZE := 1.45                # their model
const FAST := 400.0               # m/s, on their way to somebody
const TURNS := 5.5                # rad/s
const BITE := 2.7                 # what one peck does
const COST := 0.50                # ... and how often it is the last one. The others shoot past, turn round and come again: whoever they are after flies in a cloud of them
const DODGES := 0.20              # a fighter gets out of the way of most of them: so many hit
const HULLS := 0.45               # what a peck does to a ship
const POINTS := 11.0              # so near to where he points somebody has to be (degrees), and so near to him (m)
const FAR := 4500.0
const ON := 1900.0                # one down, they take the next one that is no further from there
const EVERY := 0.05               # one after the other: that makes a stream of them
const KEEPS := 10                 # so many always stay with him
const TIRED := 14.0               # so long one tries, then it comes back
const JOINS := Vector2(0.55, 2.0) # seconds until there is a new one: when hardly any are left, and when nearly all are there
const NEAR := 750.0               # beside him they peck at whoever hunts him nearer than this
const PECKS := 3
const WALL := 23.0                # metres, all round him
const CATCHES := 42.0             # a missile that comes so near meets the wall
const COSTS := 3                  # ... and so many of them
const STOPS := 0.8                # the share of bullets a whole wall stops
const WIDE := 164.0               # the panel

var how := PackedByteArray()
var off := PackedVector3Array()
var at := PackedVector3Array()
var v := PackedVector3Array()
var age := PackedFloat32Array()
var pass_t := PackedFloat32Array()
var ring := PackedFloat32Array()  # its place in the cloud: round him, how far out, how far ahead
var out := PackedFloat32Array()
var ahead_of := PackedFloat32Array()
var ball := PackedVector3Array()  # ... and in the wall
var beat := PackedFloat32Array()  # when it moves its wings
var after: Foe                    # whom they pour over ...
var on_it := false                # ... and that they do (he may be gone by now)
var spot := Vector3.ZERO          # where that one was last
var pour_t := 0.0
var join_t := 1.0
var peck_t := 0.0
var pecked: Foe                   # whom a few of them are after without a word
var walls := false
var wall_k := 0.0
var aimed: Foe
var aim_t := 0.0
var clock := 0.0
var lead := Vector3.ZERO          # where he is, and how fast
var lead_v := Vector3.ZERO
var facing := Basis.IDENTITY      # which way the cloud lies: after him, but softly
var up_there := false             # they are in the air
var high := 0.0
var danger := Vector3.ZERO        # from where the next missile comes, worked out once for every picture
var danger_at := -1.0
var caught := 0
var hits := 0
var spent := 0
var hit_t := 0.0
var packs: Array[MultiMesh] = []


func _init(game: Game) -> void:
	super(game)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in MANY:
		how.append(GONE)
		off.append(Vector3.ZERO)
		at.append(Vector3.ZERO)
		v.append(Vector3.ZERO)
		age.append(0.0)
		pass_t.append(0.0)
		ring.append(i * 2.39996 + r.randf() * 0.5)
		out.append(lerpf(17.0, 45.0, sqrt(r.randf())))
		ahead_of.append(lerpf(-14.0, 82.0, pow(r.randf(), 1.2)))
		var y := 1.0 - 2.0 * (i + 0.5) / MANY
		ball.append(Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y)))
		beat.append(r.randf() * TAU)


## A new plane in the air: they are there. On its wheels: they come when it has taken off.
func fresh() -> void:
	after = null
	on_it = false
	walls = false
	wall_k = 0.0
	var p := g.player
	if p.wheels and up_there:                         # (mended on the runway: they go round up there meanwhile)
		return
	up_there = false
	lead = p.position
	lead_v = p.vel
	facing = _level(p.ahead())
	for i in MANY:
		how[i] = GONE
	if not p.wheels:
		up_there = true
		for i in MANY:
			how[i] = WITH
			off[i] = _place(i)
			v[i] = Vector3.ZERO


func again() -> void:
	fresh()


func count(what := -1) -> int:
	return MANY - how.count(GONE) if what < 0 else how.count(what)


func here() -> int:
	return count()


static func _level(to: Vector3) -> Basis:
	var f := Vector3(to.x, clampf(to.y, -0.8, 0.8), to.z)
	return Basis.looking_at(f.normalized() if f.length() > 0.05 else Vector3.FORWARD, Vector3.UP)


# ---------------------------------------------------------------- orders

func trick(held: bool) -> void:
	if g.player.wheels:
		say("THE FLOCK COMES WHEN YOU FLY", Pix.DIM, "empty")
		return
	if held:
		_wall()
		return
	if not is_instance_valid(after):
		after = null
	var f := meant(POINTS, FAR, after)
	if f == null:
		if on_it or count(AFTER) > 0:
			_back()
			say("FLOCK: BACK TO ME", Pix.BLUE)
		else:
			say("FLOCK: POINT AT AN ENEMY", Pix.DIM, "empty")
		return
	if not hurtable(f):
		say("%s: TOO THICK FOR THEM" % f.t.title, Pix.DIM, "empty")
		return
	_go_for(f)
	g.used["kit_starling_pour"] = true
	Snd.play("swoop", -4.0, randf_range(0.95, 1.05))
	say("FLOCK: %s" % f.t.title, Pix.GOLD, "release")


func _go_for(f: Foe) -> void:
	after = f
	on_it = true
	spot = f.position
	pour_t = 0.0
	for i in MANY:
		if how[i] == AFTER:
			age[i] = 0.0
			pass_t[i] = 0.0


func _back() -> void:
	after = null
	on_it = false
	for i in MANY:
		if how[i] == AFTER:
			how[i] = COMES


func _wall() -> void:
	walls = true
	_back()
	g.used["kit_starling_wall"] = true
	Snd.play("swoop", -6.0, 1.3)
	say("FLOCK: ROUND ME", Pix.BLUE, "charge")


# ---------------------------------------------------------------- every moment

func tick(dt: float) -> void:
	var p := g.player
	_new_ones(dt)
	if p.wheels:
		walls = false
		return
	if not up_there and p.air_t > 1.2:                # they have been waiting for him: a long ribbon out of the sky behind him
		up_there = true
		for i in MANY:
			how[i] = COMES
			at[i] = p.position - p.ahead() * (260.0 + i * 13.0) + Vector3(randf_range(-30, 30), 60.0 + i * 1.6, randf_range(-30, 30))
			v[i] = p.vel
	if walls and not g.pad.trick_on:
		walls = false
	wall_k = move_toward(wall_k, 1.0 if walls else 0.0, dt * 3.2)
	aim_t -= dt
	if aim_t <= 0.0:
		aim_t = 0.1
		aimed = meant(POINTS, FAR, after if is_instance_valid(after) else null)
	_who_is_next()
	_pour(dt)
	_peck(dt)
	_catch(dt)


func _new_ones(dt: float) -> void:
	var n := count()
	if not up_there or n >= MANY:
		join_t = JOINS.y
		return
	join_t = minf(join_t, lerpf(JOINS.x, JOINS.y, float(n) / MANY)) - dt
	if join_t <= 0.0:
		join_t = JOINS.y
		var i := how.find(GONE)
		how[i] = COMES
		at[i] = lead + facing.z * 230.0 + Vector3(randf_range(-60, 60), randf_range(20, 90), randf_range(-60, 60))
		v[i] = lead_v


## That one is down: on to whoever is nearest to where it was, or back to him.
func _who_is_next() -> void:
	if not on_it:
		return
	if is_instance_valid(after) and can(after):
		spot = after.position
		return
	after = null
	var best: Foe = null
	var least := ON
	for f in g.foes:
		if can(f) and hurtable(f) and f.position.distance_to(lead) < FAR:
			var d := f.position.distance_to(spot)
			if d < least:
				least = d
				best = f
	if best:
		_go_for(best)
		say("FLOCK: NEXT, %s" % best.t.title, Pix.GOLD)
	else:
		_back()
		say("FLOCK: DONE, COMING BACK", Pix.BLUE)


## One after the other leaves the cloud, those first who are nearest to where they have to go.
func _pour(dt: float) -> void:
	if not on_it or walls:
		return
	pour_t -= dt
	while pour_t <= 0.0:
		pour_t += EVERY
		if count(WITH) <= KEEPS:
			return
		_send(after)


func _send(f: Foe) -> void:
	var to := (f.position - lead).normalized()
	var best := -1
	var far := -INF
	for i in MANY:
		if how[i] == WITH and off[i].dot(to) > far:
			far = off[i].dot(to)
			best = i
	if best >= 0:
		how[best] = AFTER
		at[best] = lead + off[best]
		v[best] = lead_v + v[best]
		age[best] = 0.0
		pass_t[best] = 0.0
		if f != after:
			age[best] = TIRED - 3.0                   # (only a peck)


## Whoever hunts him and comes close gets a few of them, also without a word.
func _peck(dt: float) -> void:
	peck_t -= dt
	if peck_t > 0.0 or on_it or walls or count(WITH) <= KEEPS:
		return
	peck_t = 0.5
	var best: Foe = null
	var least := NEAR
	for f in g.foes:
		if f.kind == "air" and can(f) and f.hunt and f.position.distance_to(lead) < least:
			least = f.position.distance_to(lead)
			best = f
	if best:
		spot = best.position
		pecked = best
		for n in PECKS:
			_send(best)


## The wall. A missile that gets there meets a few of them; so do most of the bullets. Without a wall now and then one of them is hit.
func _catch(dt: float) -> void:
	var n := count(WITH)
	if n == 0:
		return
	var share := clampf(n / 40.0, 0.0, 1.0) * wall_k
	if wall_k > 0.6:
		for m: Missile in g.rockets.duplicate():
			if m.mine or m.lost or m.target != g.player or m.position.distance_to(lead) > CATCHES:
				continue
			for k in mini(COSTS, n):
				_lose_near(m.position)
			g.fx.boom(m.position, 6.0, lead_v * 0.7)
			g.bang(m.position, 0.5)
			g.rockets.erase(m)
			m.queue_free()
			caught += 1
			g.score += 50
			g.say_feed("THE FLOCK HAS CAUGHT IT  +50", Pix.GREEN)
			n = count(WITH)
	for s: Shot in g.shots:
		if s.mine or s.life <= 0.0:
			continue
		var d := s.pos.distance_squared_to(lead)
		if d > CATCHES * CATCHES or (s.pos - (s.vel - lead_v) * dt).distance_squared_to(lead) < CATCHES * CATCHES:      # (each of them once: when it comes in)
			continue
		if randf() < STOPS * share:
			s.life = 0.0
			g.fx.sparks(s.pos, 2, 40.0, lead_v)
			if randf() < 0.25:
				_lose_near(s.pos)
		elif randf() < 0.05:
			_lose_near(s.pos)


func _lose_near(q: Vector3) -> void:
	var best := -1
	var least := INF
	for i in MANY:
		if how[i] == WITH and (lead + off[i]).distance_squared_to(q) < least:
			least = (lead + off[i]).distance_squared_to(q)
			best = i
	if best >= 0:
		_falls(best, lead + off[best], lead_v)


func _falls(i: int, q: Vector3, fast: Vector3) -> void:
	how[i] = GONE
	g.fx.puff(q, fast * 0.6 + Fx.anywhere() * 6.0, 0.9, 3.0, 0.5, Color(0.20, 0.20, 0.24), 0, 0.0, 1.5)
	g.fx.puff(q, fast * 0.8, 1.2, 1.8, 0.06, Color(1.0, 0.85, 0.5), 5)


func always(dt: float) -> void:
	clock += dt
	hit_t -= dt
	var p := g.player
	if g.state == "fly" or g.state == "runway":
		high = move_toward(high, 58.0 if p.wheels else 0.0, dt * 22.0)      # (he stands on the ground: over his head)
		lead = p.position + Vector3.UP * high
		lead_v = p.vel
		facing = facing.slerp(_level(p.ahead()), 1.0 - exp(-2.6 * dt)).orthonormalized()
	else:                                             # he is gone: they stay round where he was, slower and slower, higher and higher
		lead_v = lead_v.lerp(Vector3.UP * 5.0, 1.0 - exp(-1.2 * dt))
		lead += lead_v * dt
		lead.y = maxf(lead.y, World.solid_y(lead.x, lead.z) + 70.0)
	_fly(dt)
	_show()


## Where one of them belongs right now, seen from him. The cloud turns slowly round the line he flies along, breathes, gets long and thin and round again, and sways like a rope from front to back. Nobody
## flies right before his eyes or before the camera.
func _place(i: int) -> Vector3:
	var a := ahead_of[i]
	var form := 0.5 + 0.5 * sin(clock * 0.31)         # 0: a ball, 1: a ribbon
	var wave := clock * 1.15 - a * 0.030
	var r := out[i] * lerpf(1.05, 0.62, form) * (1.0 + 0.30 * sin(wave * 1.3 + ring[i]))
	var turn := ring[i] + clock * 0.34 + a * 0.012 * sin(clock * 0.2)
	var q := Vector3(cos(turn) * r * 1.25 + sin(wave) * 13.0 * form, sin(turn) * r * 0.80 + sin(wave * 0.73 + 1.0) * 8.0, -a * lerpf(0.8, 1.35, form))
	var side := Vector2(q.x, q.y)
	if side.length() < 13.0:
		side = side.normalized() * 13.0 if side.length() > 0.1 else Vector2(13.0, 0)
	return facing * Vector3(side.x, side.y, q.z)


func _in_the_wall(i: int) -> Vector3:
	var d := ball[i].rotated(Vector3.UP, clock * 1.9).rotated(Vector3.RIGHT, clock * 0.7)
	var from := _danger()
	if from != Vector3.ZERO:                          # (most of them on that side)
		d = (d + from * 1.1).normalized()
	return d * (WALL + 3.0 * sin(clock * 7.0 + beat[i]))


## From where the next missile comes.
func _danger() -> Vector3:
	if danger_at != clock:
		danger_at = clock
		danger = Vector3.ZERO
		var least := 1500.0
		for m: Missile in g.rockets:
			if not m.mine and not m.lost and m.target == g.player and m.position.distance_to(lead) < least:
				least = m.position.distance_to(lead)
				danger = (m.position - lead).normalized()
	return danger


func _fly(dt: float) -> void:
	var tight := wall_k > 0.0
	var pull := lerpf(4.5, 30.0, wall_k)
	var brake := lerpf(2.9, 8.5, wall_k)
	for i in MANY:
		match how[i]:
			WITH:
				var to := _place(i) if not tight else _place(i).lerp(_in_the_wall(i), wall_k)
				v[i] += ((to - off[i]) * pull - v[i] * brake) * dt
				off[i] += v[i] * dt
			AFTER:
				_after(i, dt)
			COMES:
				var goal := lead + _place(i)
				var to := goal - at[i]
				var far := to.length()
				var fast := lead_v.length() + clampf(far * 0.9, 25.0, 330.0)
				v[i] = v[i].lerp(to / maxf(far, 0.1) * fast, 1.0 - exp(-3.5 * dt))
				at[i] += v[i] * dt
				at[i].y = maxf(at[i].y, World.floor_y(at[i].x, at[i].z) + 6.0)
				if far < 45.0:
					how[i] = WITH
					off[i] = at[i] - lead
					v[i] = (v[i] - lead_v).limit_length(60.0)


## One on its way to somebody: in a screw round the straight line, and straight at the end.
func _after(i: int, dt: float) -> void:
	var f: Foe = after if on_it and is_instance_valid(after) else (pecked if is_instance_valid(pecked) and can(pecked) else null)
	age[i] += dt
	if f == null or age[i] > TIRED:
		how[i] = COMES
		return
	var was := at[i]
	var goal := Choice.middle(f)
	var far := was.distance_to(goal)
	var fast := maxf(FAST, f.vel.length() + 130.0)
	goal += f.vel * minf(far / fast, 1.2)
	var way := (goal - was).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	var a := beat[i] + clock * 3.0
	goal += (side * cos(a) + side.cross(way) * sin(a)) * clampf((far - 60.0) * 0.07, 0.0, 34.0)
	way = (goal - was).normalized()
	var now := v[i].normalized()
	var turn := now.angle_to(way)
	if turn > 0.001:
		now = now.slerp(way, minf(1.0, TURNS * dt / turn)).normalized()
	v[i] = now * move_toward(v[i].length(), fast, 420.0 * dt)
	at[i] = was + v[i] * dt
	var hit: Variant = null
	if far < 60.0 + f.foot.size.length():
		hit = f.struck(was, at[i] + now * 3.0)
		if hit == null and not f.big() and Geometry3D.get_closest_point_to_segment(f.position, was, at[i]).distance_to(f.position) < 8.0:
			hit = f.position
	if hit != null and age[i] > pass_t[i]:
		pass_t[i] = age[i] + 0.35                     # (once for every time it flies by)
		if f.kind == "air" and randf() > DODGES:
			return
		_bites(i, f, hit)
	elif at[i].y < World.floor_y(at[i].x, at[i].z) + 1.0:
		if f.kind in Foe.GROUND and far < 80.0:       # (beside it: that one is lost)
			_falls(i, at[i], Vector3.UP * 8.0)
		else:
			at[i].y = World.floor_y(at[i].x, at[i].z) + 1.0
			v[i] = Vector3(v[i].x, absf(v[i].y) + 20.0, v[i].z)


func _bites(i: int, f: Foe, where: Vector3) -> void:
	hits += 1
	if randf() < COST:
		how[i] = GONE
		spent += 1
		g.fx.puff(where, f.vel * 0.7 + Fx.anywhere() * 8.0, 1.4, 4.2, 0.45, Color(0.26, 0.25, 0.28), 0, 0.0, 1.5)
	g.fired += 1
	g.landed += 1
	g.fx.sparks(where, 3, 44.0, f.vel)
	g.fx.puff(where, f.vel, 1.6, 2.6, 0.06, Color(1.0, 0.86, 0.55), 5)
	if hit_t <= 0.0:                                  # (thirty a second: not each of them makes its own noise)
		hit_t = 0.07
		Snd.at("peck", where, g.cam, 2.0)
	g.gun_harm(f, BITE * float(f.t.get("armor", 1.0)) * (HULLS if f.kind == "sea" else 1.0), where)


# ---------------------------------------------------------------- how they look

func _show() -> void:
	if packs.is_empty():
		for part: String in ["starlet_up", "starlet_down"]:
			var like := Models.make(part, 1.0, 0.0)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = like.mesh
			mm.instance_count = MANY
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = like.material_override
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = like.layers
			mi.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
			add_child(mi)
			like.free()
			packs.append(mm)
			for i in MANY:
				mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var n: Array[int] = [0, 0]
	if g.state != "demo":
		for i in MANY:
			if how[i] == GONE:
				continue
			var q := lead + off[i] if how[i] == WITH else at[i]
			var way := lead_v * 0.45 + v[i] if how[i] == WITH else v[i]      # (their own way through the cloud counts more than his: one sees them turn)
			if way.length_squared() < 1.0:
				way = facing * Vector3.FORWARD
			var f := way.normalized()
			var b := Basis.looking_at(f, Vector3.UP if absf(f.y) < 0.97 else Vector3.BACK)
			var t := clock * 2.1 + beat[i]
			b = b * Basis(Vector3.BACK, clampf(-v[i].dot(b.x) * 0.030, -1.1, 1.1) if how[i] == WITH else sin(t * 2.0) * 0.8)
			var glides := how[i] == WITH and sin(t * 0.7) > 0.25
			var which := 1 if glides or fmod(clock * 6.5 + beat[i], 1.0) < 0.5 else 0
			packs[which].set_instance_transform(n[which], Transform3D(b.scaled_local(Vector3.ONE * SIZE), q))
			n[which] += 1
	for k in 2:
		packs[k].visible_instance_count = n[k]


func sounds(_dt: float) -> void:
	var near := count(WITH) / float(MANY) if g.state == "fly" and not g.player.wheels and not g.strike.watching else 0.0
	Snd.loop("flock", -60.0 if near <= 0.02 else -27.0 + 8.0 * near + 10.0 * wall_k * near, 0.92 + 0.22 * wall_k)


func tips() -> Array:
	return [["kit_starling_pour", 3.5, "POINT AT AN ENEMY.  %s: THE FLOCK POURS OVER IT" % Main.key("seat")],
		["kit_starling_wall", 16.0, "HOLD %s: A WALL AGAINST MISSILES AND BULLETS" % Main.key("seat")]]


# ---------------------------------------------------------------- what he reads

## The flock's own panel: how many there are, what they are doing, and what the button would do now.
func draw(c: Control, w: float, _h: float) -> void:
	_on_them(c)
	var o := Vector2(w - WIDE - 4.0, 34.0)
	Pix.panel(c, Rect2(o, Vector2(WIDE, 35)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	var n := count()
	Pix.text(c, o + Vector2(5, 5), "FLOCK", Pix.DIM)
	Pix.text(c, o + Vector2(54, 5), str(n), Pix.PAPER if n > 20 else Pix.FIRE, 1, 2)
	for i in 15:                                      # four birds each
		c.draw_rect(Rect2(o.x + 58.0 + i * 3.0, o.y + 5.0, 2, 6), Pix.PAPER if n > i * 4 else Color(0.25, 0.27, 0.34))
	var word := ["WALL", Pix.BLUE] if walls else (["ATTACK", Pix.GOLD] if on_it else (["WITH YOU", Pix.BLUE] if up_there else ["WAITING", Pix.DIM]))
	Pix.text(c, o + Vector2(WIDE - 4.0, 5.0), word[0], word[1], 1, 2)
	var tap := _would()
	Pix.text(c, o + Vector2(5, 15), tap[0], tap[1])
	Pix.text(c, o + Vector2(5, 25), "HOLD %s: WALL ROUND YOU" % Main.key("seat") if not walls else "IT CATCHES WHAT COMES", Pix.PAPER if not walls else Pix.BLUE)


func _would() -> Array:
	var key := Main.key("seat")
	if g.player.wheels:
		return ["THEY COME WHEN YOU FLY", Pix.DIM]
	if is_instance_valid(aimed) and can(aimed):
		return ["%s: POUR OVER %s" % [key, str(aimed.t.title).left(11)], Pix.GOLD] if hurtable(aimed) else ["%s: TOO THICK" % str(aimed.t.title).left(12), Pix.DIM]
	if on_it:
		return ["%s: BACK TO ME" % key, Pix.BLUE]
	return ["POINT AT AN ENEMY", Pix.DIM]


func _on_them(c: Control) -> void:
	if is_instance_valid(aimed) and can(aimed) and hurtable(aimed) and not g.player.wheels:
		var q := see(c, Choice.middle(aimed))
		if q.z > 0.0:
			var word := "%s: FLOCK" % Main.key("seat")
			Pix.panel(c, Rect2(roundf(q.x - Pix.wide(word) * 0.5) - 3.0, roundf(q.y) + 13.0, Pix.wide(word) + 6.0, 11.0), Color(0.04, 0.05, 0.10, 0.70), Color(Pix.GOLD, 0.7))
			Pix.text(c, Vector2(q.x, q.y + 15.0), word, Pix.GOLD, 1, 1)
