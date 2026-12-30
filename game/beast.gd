class_name Beast
extends Foe
## One of those that live in the sea (beasts.gd brings them and takes them away again). Its body lies along a line of places, from its nose to its tail: the nose swims, and the rest comes after it (`_trail`);
## the shader bends the model along that (beast.gdshader). Whoever can hurt him is an enemy like any other, of the kind "beast": it can be picked, hit and driven off. The harmless ones are in nobody's list.

const JOINTS := 24
const SKIN := preload("res://beast.gdshader")
const INK := preload("res://beast_ink.gdshader")
## long: how long the model is, size: how many times as big it is drawn; go: slow, as a rule, in a hurry (m/s); turn: rad/s; sway: how far its tail swings (to the side, up and down), waves, how fast;
## thick: how fat it is along its length ([share, radius]), for hits and walls; flap: [from here out, how much, how fast]; see: so near one can tell what it is; bite: what it costs him.
const KINDS := {
	"whale": {"title": "HUMPBACK", "parts": ["whale"], "long": 31.0, "size": 1.0, "hp": 9999, "pts": 0, "go": [4.0, 9.0, 15.0], "turn": 0.16, "sway": [0.0, 1.5], "waves": 0.7, "beat": 1.0, "thick": [[0.0, 1.0], [0.3, 2.9], [0.6, 2.0], [1.0, 0.4]],
		"flap": [2.2, 0.16, 0.7], "see": 190.0, "bite": 0.0},
	"manta": {"title": "MANTA", "parts": ["manta"], "long": 9.0, "size": 1.0, "hp": 9999, "pts": 0, "go": [5.0, 9.0, 15.0], "turn": 0.4, "sway": [0.0, 0.25], "waves": 0.6, "beat": 1.6, "thick": [[0.0, 0.6], [0.4, 1.2], [1.0, 0.1]],
		"flap": [1.0, 0.42, 1.5], "see": 120.0, "bite": 0.0},
	"string": {"title": "STRING OF LIGHTS", "parts": ["string"], "long": 130.0, "size": 1.0, "hp": 9999, "pts": 0, "go": [2.0, 4.0, 6.0], "turn": 0.12, "sway": [3.0, 2.0], "waves": 2.2, "beat": 0.5, "thick": [[0.0, 1.5], [1.0, 1.0]], "see": 230.0, "bite": 0.0},
	"shark": {"title": "MEGALODON", "parts": ["shark"], "long": 26.0, "size": 1.35, "hp": 900, "pts": 2500, "go": [16.0, 30.0, 82.0], "turn": 0.75, "sway": [2.7, 0.0], "waves": 0.8, "beat": 2.6, "thick": [[0.0, 1.0], [0.3, 3.4], [0.6, 2.0], [1.0, 0.7]],
		"see": 150.0, "bite": 62.0, "jaw": ["shark_jaw", 4.4, -0.9, 0.10, 0.62]},
	"angler": {"title": "LANTERN JAW", "parts": ["angler"], "long": 24.0, "size": 1.35, "hp": 760, "pts": 2500, "go": [3.0, 9.0, 66.0], "turn": 0.9, "sway": [2.0, 0.0], "waves": 0.6, "beat": 1.6, "thick": [[0.0, 3.4], [0.35, 5.4], [0.7, 2.6], [1.0, 1.2]],
		"see": 70.0, "bite": 85.0, "jaw": ["angler_jaw", 4.9, -0.55, 0.12, 0.95]},
	"kraken": {"title": "KRAKEN", "parts": ["kraken"], "long": 32.7, "size": 1.15, "hp": 1500, "pts": 5000, "go": [6.0, 14.0, 60.0], "turn": 0.7, "sway": [0.0, 0.0], "waves": 0.5, "beat": 1.0, "thick": [[0.0, 2.6], [0.4, 4.4], [0.7, 3.2], [1.0, 0.4]],
		"see": 150.0, "bite": 7.0},
	"serpent": {"title": "SILVER SERPENT", "parts": ["serpent"], "long": 260.0, "size": 1.0, "hp": 4200, "pts": 8000, "go": [18.0, 34.0, 78.0], "turn": 0.42, "sway": [6.5, 2.5], "waves": 3.4, "beat": 1.25, "thick": [[0.0, 1.8], [0.06, 3.6], [0.4, 5.0], [0.8, 3.0], [1.0, 0.4]],
		"see": 190.0, "bite": 70.0, "jaw": ["serpent_jaw", 5.6, -0.35, 0.03, 0.55]},
}

var g: Game
var line := PackedVector3Array()
var ups := PackedVector3Array()
var shown := PackedVector3Array()
var way := Vector3.FORWARD
var phase := randf() * TAU
var act := "roam"                 # what it is doing, and since when
var act_t := 0.0
var home := Vector3.INF           # where it lives
var known := 0.0                  # so many seconds more he can tell where it is (the sonar, his lamps)
var stunned := 0.0
var tries := 0
var gape := 0.0                   # how wide its mouth is open: 0 .. 1
var bitten := false
var side_way := 1.0               # round him this way
var calls := 0.0
var skins: Array[ShaderMaterial] = []
var jaw: MeshInstance3D
var arms: Array[Dictionary] = []  # {n, mats, pts, ups, a: where round its mouth, long}
var rod := {}                     # the lantern: the same
var lure := Vector3.ZERO
var wriggled := 0.0               # how much he has shaken it
var shaken_was := Vector2.ZERO
var hurt_in_hold := 0.0
var squeeze_t := 0.0
var leaves := false               # it has had enough
var stiff := false                # its body is a rod (the kraken): it lies behind its head


func hatch(game: Game, what: String, at: Vector3, to: Vector3) -> void:
	g = game
	type = what
	t = KINDS[what]
	kind = "beast"
	tag = what
	hp = t.hp
	full = hp
	way = to.normalized()
	speed = t.go[1]
	home = at
	stiff = what == "kraken"
	side_way = [-1.0, 1.0].pick_random()
	body = Node3D.new()
	body.set_meta("size", 1.0)
	add_child(body)
	var r := clampf(float(t.long) * float(t.size) * 0.22, 3.0, 16.0)
	box = AABB(Vector3.ONE * -r, Vector3.ONE * r * 2.0)
	foot = box
	position = at
	line.resize(JOINTS)
	ups.resize(JOINTS)
	shown.resize(JOINTS)
	for i in JOINTS:
		line[i] = at - way * _seg() * i
		ups[i] = Vector3.UP if absf(way.y) < 0.9 else Vector3.BACK
	for part: String in t.parts:
		_wears(part, float(t.long), float(t.size), skins)
	if t.has("jaw"):
		jaw = _rigid(t.jaw[0])
	if what == "kraken":
		for i in 10:
			var long := 62.0 if i in [2, 7] else 38.0
			var a := {"a": TAU * (i + 0.5) / 10.0, "long": long * float(t.size), "mats": [] as Array[ShaderMaterial], "pts": PackedVector3Array(), "ups": PackedVector3Array(), "luck": randf() * TAU}
			a.n = _wears("kraken_club" if long > 40.0 else "kraken_arm", long, float(t.size), a.mats)
			a.pts.resize(JOINTS)
			a.ups.resize(JOINTS)
			for k in JOINTS:
				a.pts[k] = at + way * k * 1.5
				a.ups[k] = Vector3.UP
			arms.append(a)
	elif what == "angler":
		rod = {"mats": [] as Array[ShaderMaterial], "pts": PackedVector3Array(), "ups": PackedVector3Array()}
		rod.n = _wears("angler_rod", 15.0, float(t.size), rod.mats)
		rod.pts.resize(JOINTS)
		rod.ups.resize(JOINTS)
	_bend(0.0)


func _seg() -> float:
	return float(t.long) * float(t.size) / (JOINTS - 1)


## A part that is bent along a line. The node stands at zero: the line is in the world's own metres.
func _wears(part: String, long: float, size: float, list: Array[ShaderMaterial]) -> MeshInstance3D:
	var n := bent(part, long, size, list)
	n.top_level = true
	n.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	add_child(n)
	return n


## The same for anybody (the hall of the log shows them, too).
static func bent(part: String, long: float, size: float, list: Array[ShaderMaterial], spined := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Models.mesh(part)
	var m := ShaderMaterial.new()
	m.shader = SKIN
	var ink := ShaderMaterial.new()
	ink.shader = INK
	m.next_pass = ink
	for q: ShaderMaterial in [m, ink]:
		q.set_shader_parameter("spined", 1.0 if spined else 0.0)
		q.set_shader_parameter("long", long)
		q.set_shader_parameter("big", size)
		list.append(q)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## One that isn't bent: a jaw.
func _rigid(part: String) -> MeshInstance3D:
	var list: Array[ShaderMaterial] = []
	var n := bent(part, 1.0, 1.0, list, false)
	n.top_level = true
	add_child(n)
	skins.append_array(list)
	return n


# ---------------------------------------------------------------- how it swims

func _fat() -> float:
	var most := 0.0
	for q: Array in t.thick:
		most = maxf(most, float(q[1]))
	return most * float(t.size)


## Its nose turns towards this place, keeps clear of the rock, and the rest follows.
func _go(dt: float, to: Vector3, quick: float, turn := 1.0) -> void:
	var on := to - position
	on = on.normalized() if on.length() > 0.5 else way
	var room := _fat() + 7.0
	for i in range(1, 4):
		var q := position + way * (speed * 0.55 * i + room * 0.6)
		var r := Trench.room(q)
		if r < room:
			on = (on + Trench.away(q) * (2.1 - 0.4 * i)).normalized()
			break
	var a := way.angle_to(on)
	if a > 0.001:
		way = way.slerp(on, minf(1.0, float(t.turn) * turn * dt / a)).normalized() if a < 3.1 else way.rotated(Vector3.UP, float(t.turn) * dt)
	speed = move_toward(speed, quick, (18.0 if quick > float(t.go[1]) else 12.0) * dt * (2.2 if act == "strike" else 1.0))
	vel = way * speed
	position += vel * dt
	var here := Trench.room(position)
	if here < _fat() * 0.6:
		position += Trench.away(position) * minf(_fat() * 0.6 - here, 25.0 * dt)
	position.y = minf(position.y, -3.0 - _fat())
	_trail()


func _trail() -> void:
	line[0] = position
	var seg := _seg()
	if stiff:
		for i in range(1, JOINTS):
			line[i] = position - way * seg * i
		return
	for i in range(1, JOINTS):
		var d := line[i] - line[i - 1]
		var l := d.length()
		line[i] = line[i - 1] + (d / l if l > 0.01 else -way) * seg


## The line it lies along at this moment: with its swimming in it. Its back stays up as well as it can.
func _bend(dt: float) -> void:
	phase += float(t.beat) * dt * (0.45 + 0.75 * speed / maxf(float(t.go[1]), 1.0)) * TAU * 0.35
	var sx := float(t.sway[0])
	var sy := float(t.sway[1])
	for i in JOINTS:
		var on := (line[mini(i + 1, JOINTS - 1)] - line[maxi(i - 1, 0)]).normalized()
		var u := ups[i].lerp(Vector3.UP, 0.05 + 0.25 * (1.0 - absf(on.y)))
		u -= on * u.dot(on)
		u = u.normalized() if u.length_squared() > 0.0001 else ups[i]
		ups[i] = u
		var k := i / float(JOINTS - 1)
		var s := sin(phase - k * float(t.waves) * TAU) * (0.10 + 0.90 * k * k if t.long < 100.0 else 0.15 + 0.85 * smoothstep(0.0, 0.25, k))
		shown[i] = line[i] + u.cross(on) * sx * s + u * sy * s


## Its own axes at this share of its length: x to its right, y up, z towards its tail.
func at_share(k: float) -> Transform3D:
	var f := clampf(k, 0.0, 1.0) * (JOINTS - 1)
	var i := mini(int(f), JOINTS - 2)
	var on := (shown[i + 1] - shown[i]).normalized()
	var u := ups[i]
	u = (u - on * u.dot(on)).normalized()
	return Transform3D(Basis(u.cross(on), u, on), shown[i].lerp(shown[i + 1], f - i))


func _paint(what: String, v: Variant) -> void:
	for m in skins:
		m.set_shader_parameter(what, v)
	for a in arms:
		for m: ShaderMaterial in a.mats:
			m.set_shader_parameter(what, v)
	for m: ShaderMaterial in rod.get("mats", []):
		m.set_shader_parameter(what, v)


## (Overrides what the others do: no metal, no flames.)
func soot(_k: float) -> void:
	pass


func show_foe(dt: float, _now: float) -> void:
	var near := g.cam.position.distance_to(position) < 620.0 + float(t.long) or g.cam.position.distance_to(shown[JOINTS - 1]) < 500.0
	if near != visible:
		visible = near
		for n in get_children():
			(n as Node3D).visible = near
	blink = maxf(blink - dt * 7.0, 0.0)
	stunned = maxf(stunned - dt, 0.0)
	if not near:
		return
	_bend(dt)
	for q in skins.slice(0, 2):
		q.set_shader_parameter("spine", shown)
		q.set_shader_parameter("ups", ups)
	if t.has("flap"):
		var f := sin(phase * float(t.flap[2]) * 0.5) * float(t.flap[1])
		for q in skins.slice(0, 2):
			q.set_shader_parameter("flap", f)
			q.set_shader_parameter("flap_from", float(t.flap[0]))
	_paint("hurt", 0.55 if blink > 0.35 else 0.0)
	_paint("stun", minf(stunned, 1.0))
	_paint("lit", lerpf(0.05, 0.30, float(act in ["strike", "hold", "reach"])) if type != "angler" else (0.02 if act == "roam" else 0.16))
	if jaw:
		var s := float(t.size)
		var f := at_share(float(t.jaw[1]) / float(t.long))
		jaw.global_transform = Transform3D(f.basis * Basis(Vector3.RIGHT, -lerpf(float(t.jaw[3]), float(t.jaw[4]), gape)) * Basis.from_scale(Vector3.ONE * s), f.origin + f.basis * Vector3(0, float(t.jaw[2]) * s, 0))
	for a in arms:
		for q: ShaderMaterial in a.mats:
			q.set_shader_parameter("spine", a.pts)
			q.set_shader_parameter("ups", a.ups)
	if not rod.is_empty():
		_dangle(dt)
		for q: ShaderMaterial in rod.mats:
			q.set_shader_parameter("spine", rod.pts)
			q.set_shader_parameter("ups", rod.ups)
			q.set_shader_parameter("glow", 1.15 if act != "strike" else 0.5)


# ---------------------------------------------------------------- being hit

func big() -> bool:
	return true


func struck(a: Vector3, b: Vector3) -> Variant:
	var s := float(t.size)
	if a.distance_to(position) > float(t.long) * s + 60.0:
		return null
	for i in range(0, JOINTS, 1 if t.long < 100.0 else 2):
		var r := _thick(i / float(JOINTS - 1)) * s + 0.8
		var p := Geometry3D.get_closest_point_to_segment(line[i], a, b)
		if p.distance_squared_to(line[i]) < r * r:
			return p
	return null


func _thick(k: float) -> float:
	var list: Array = t.thick
	for i in list.size() - 1:
		if k <= float(list[i + 1][0]):
			return lerpf(float(list[i][1]), float(list[i + 1][1]), (k - float(list[i][0])) / maxf(float(list[i + 1][0]) - float(list[i][0]), 0.001))
	return float(list.back()[1])


## How near any part of it is to this place.
func reach_to(p: Vector3) -> float:
	var least := 1e9
	for i in JOINTS:
		least = minf(least, line[i].distance_to(p) - _thick(i / float(JOINTS - 1)) * float(t.size))
	return least


## The shock, or a hard hit: it lets go, and wants to be somewhere else for a while.
func shocked(secs: float) -> void:
	stunned = maxf(stunned, 1.4)
	if act in ["hold", "strike", "reach"]:
		tries += 1
	_do("shy")
	act_t = -secs


func _do(what: String) -> void:
	act = what
	act_t = 0.0
	bitten = false
	hurt_in_hold = 0.0
	wriggled = 0.0


# ---------------------------------------------------------------- what it does

func think(game: Game, dt: float) -> void:
	g = game
	act_t += dt
	calls -= dt
	known = maxf(known - dt, 0.0)
	var p := g.player
	var d := position.distance_to(p.position)
	if g.kit.deep() and _in_his_light(d):
		known = maxf(known, 1.2)
	shut = known <= 0.0 or not g.kit.deep()           # what he can't see or hear nothing of his can go for
	hunt = act in ["strike", "hold", "reach"]
	if hp < full * 0.30 and not leaves and type != "serpent":
		leaves = true
		_do("shy")
		act_t = -99.0
		g.beasts.driven_off(self)
	if LIVES.has(type) and act != "hold" and _too_far(20.0 if act != "strike" else 90.0) and not (type == "serpent" and g.kit.get("saved") == true):
		if act != "shy" and act != "roam":
			_do("roam")
		_back_home(dt)
		return
	match type:
		"shark": _shark(dt, d)
		"angler": _angler(dt, d)
		"kraken": _kraken(dt, d)
		"serpent": _serpent(dt, d)
		_: _drifts(dt)


## It lives between these depths (metres), and nobody gets it out of there.
const LIVES := {"shark": [90.0, 1520.0], "angler": [1200.0, 6000.0], "kraken": [2300.0, 4500.0], "serpent": [4900.0, 10600.0]}


## He has gone where it doesn't go: it lets him.
func _too_far(margin := 0.0) -> bool:
	var q: Array = LIVES[type]
	return -position.y > float(q[1]) + margin or -position.y < float(q[0]) - margin


func _back_home(dt: float) -> void:
	var q: Array = LIVES[type]
	gape = move_toward(gape, 0.0, dt)
	_go(dt, position + Vector3(way.x, 0, way.z) * 60.0 + Vector3.UP * (90.0 if -position.y > float(q[1]) else -90.0), t.go[2] * 0.8, 1.2)
	if position.distance_to(g.player.position) > 420.0:
		leaves = true


func _in_his_light(d: float) -> bool:
	if d > 230.0 or g.world.dark_down < 0.4:
		return d < 140.0
	return d < 45.0 or d < (125.0 if type != "angler" else 80.0) and (position - g.player.position).normalized().dot(-g.player.att.z) > 0.86


## Whales, rays, strings of lights: round about where they live, and never in his way.
func _drifts(dt: float) -> void:
	orbit += dt * 0.05 * side_way
	var r := 130.0 if type != "string" else 70.0
	var to := home + Vector3(cos(orbit) * r, sin(orbit * 2.3) * 14.0, sin(orbit) * r * 1.6)
	var d := position.distance_to(g.player.position)
	if d < _fat() + 24.0 and type != "string":
		to = position + (position - g.player.position).normalized() * 90.0
	_go(dt, to, t.go[1] if stunned <= 0.0 else t.go[2])
	if type == "whale" and calls <= 0.0 and g.kit.deep():
		calls = randf_range(9.0, 16.0)
		Snd.at("whale", position, g.cam, 4.0)


## MEGALODON: round him, just outside the light. Then straight at him, once. Whoever turns out of its way in the last second gets away.
func _shark(dt: float, d: float) -> void:
	var p := g.player
	match act:
		"shy":
			gape = move_toward(gape, 0.0, dt)
			_go(dt, position + (position - p.position).normalized() * 200.0 + Vector3.DOWN * (60.0 if leaves else 0.0), t.go[2] * 0.8, 1.2)
			if act_t > 0.0 and not leaves:
				_do("roam")
		"strike":
			gape = move_toward(gape, 1.0 if d < 95.0 else 0.25, dt * 3.4)
			var to := p.position + p.vel * clampf(d / maxf(speed + 20.0, 1.0), 0.0, 1.3) * 0.85
			_go(dt, to, maxf(t.go[2], p.speed + 40.0), 1.25 if d > 60.0 else 0.55)
			var mouth := shown[1]
			if not bitten and mouth.distance_to(p.position) < 11.5:
				bitten = true
				_bites(30.0)
			if bitten and act_t > 0.6 or act_t > 1.5 and (p.position - position).dot(way) < -8.0 or act_t > 7.0:
				_do("pass")
		"pass":
			gape = move_toward(gape, 0.0, dt * 1.4)
			_go(dt, position + way * 100.0 + Vector3.UP * 10.0 * side_way, t.go[2] * 0.75)
			if act_t > 2.4:
				tries += 1
				_do("roam")
		_:
			gape = move_toward(gape, 0.08, dt)
			orbit += dt * 0.24 * side_way
			var r := lerpf(170.0, 105.0, clampf(act_t / 9.0, 0.0, 1.0))
			_go(dt, p.position + p.vel * 1.2 + Vector3(cos(orbit), 0.18 * sin(orbit * 1.7), sin(orbit)) * r, clampf(p.speed * 0.95 + 20.0, t.go[1], 170.0), 1.5)
			if d < 420.0 and act_t > 6.5 + 3.0 * float(tries > 0) and _may() and Trench.room(p.position) > 12.0:
				_do("strike")
				Snd.at("roar", position, g.cam, 2.0)
				g.hands.say("SOMETHING IS COMING FOR YOU", Pix.RED)


## LANTERN JAW: only its lamp is to be seen. Whoever goes and looks finds out why.
func _angler(dt: float, d: float) -> void:
	var p := g.player
	match act:
		"shy":
			gape = move_toward(gape, 0.0, dt)
			_go(dt, position + (position - p.position).normalized() * 200.0 + Vector3.DOWN * 40.0, t.go[2] * 0.7, 1.1)
			if act_t > 0.0 and not leaves:
				home = position
				_do("roam")
		"strike":
			gape = move_toward(gape, 1.0, dt * 5.0) if not bitten else move_toward(gape, 0.0, dt * 7.0)
			_go(dt, p.position + p.vel * 0.30, t.go[2] if not bitten else t.go[1], 1.7)
			if not bitten and shown[2].distance_to(p.position) < 12.5:
				bitten = true
				_bites(34.0)
			if act_t > 2.6 or bitten and act_t > 0.9:
				_do("after")
		"after":                                      # (it is no swimmer: he gets away from it)
			gape = move_toward(gape, 0.35, dt * 1.5)
			_go(dt, p.position, 27.0)
			if act_t > 7.0 or d > 210.0:
				tries += 1
				home = position
				_do("roam")
			elif d < 34.0 and act_t > 2.8:
				_do("strike")
		_:
			gape = move_toward(gape, 0.30, dt * 0.4)
			orbit += dt * 0.12
			var to := home + Vector3(cos(orbit) * 9.0, sin(orbit * 1.9) * 5.0, sin(orbit) * 9.0)
			if d < 260.0:                             # it turns its lamp to him, and stays where it is
				to = position + (p.position - position).normalized() * 30.0
			_go(dt, to, t.go[0])
			if d < 260.0:
				position -= vel * dt * 0.8
				_trail()
			if lure.distance_to(p.position) < 46.0 and _may():
				_do("strike")
				Snd.at("roar", position, g.cam, 5.0)
				g.shake = maxf(g.shake, 0.7)


## THE KRAKEN: it comes arms first and takes hold. The shock, a hard hit from close up or a lot of shaking gets him free, and it goes off backwards behind its own ink.
func _kraken(dt: float, d: float) -> void:
	var p := g.player
	match act:
		"shy":
			var off := (position - p.position).normalized()
			var q := position + off * (t.go[2] as float) * 1.3
			if Trench.room(q) < _fat() + 8.0:
				off = (off + Trench.away(q) * 1.6).normalized()
			way = way.slerp(-off, 1.0 - exp(-2.0 * dt)).normalized()
			speed = move_toward(speed, t.go[2], 90.0 * dt)
			vel = off * speed
			position += vel * dt
			if act_t - floorf(act_t / 0.10) * 0.10 < dt and act_t < -3.0:
				g.fx.puff(position + way * 6.0 + Fx.anywhere() * 5.0, Fx.anywhere() * 4.0, 7.0, 26.0, 4.5, Color(0.02, 0.02, 0.035), 0, 0.0, 0.8)
			_trail()
			if act_t > 0.0 and not leaves:
				_do("roam")
		"reach":
			_go(dt, p.position, maxf(p.speed + 26.0, 44.0), 1.7)
			if d < 46.0:
				_do("hold")
				Snd.play("clank", 0.0, 0.6)
				Snd.at("roar", position, g.cam, 6.0)
				g.hands.say("IT HAS YOU", Pix.RED)
				g.shake = 1.0
			elif act_t > 9.0:
				tries += 1
				_do("roam")
		"hold":
			way = way.slerp((p.position - position).normalized(), 1.0 - exp(-3.0 * dt)).normalized()
			position = position.lerp(p.position - way * 25.0, 1.0 - exp(-2.6 * dt))
			speed = p.speed
			_trail()
			(g.kit as Diver).held_by(self, dt)
			squeeze_t -= dt
			if squeeze_t <= 0.0:                      # (once a second, not all the time: the whole picture would be red)
				squeeze_t = 1.0
				g.hit_me(float(t.bite), position, true, "the kraken")
				g.fx.light(p.position - way * 8.0, 44.0, 0.9, false, 2)
			var s: Vector2 = g.pad.steer
			wriggled += absf(s.x - shaken_was.x) + absf(s.y - shaken_was.y)
			shaken_was = s
			if wriggled > 26.0 or hurt_in_hold > 210.0 or act_t > 16.0:
				g.hands.say("FREE", Pix.GREEN)
				shocked(14.0)
		_:
			orbit += dt * 0.1
			var to := home + Vector3(cos(orbit), 0.3 * sin(orbit * 1.4), sin(orbit)) * 60.0
			if d < 330.0:
				to = p.position + (position - p.position).normalized() * 130.0
			_go(dt, to, t.go[1] if d < 330.0 else t.go[0])
			if d < 210.0 and act_t > 3.0 + 4.0 * float(tries > 0) and _may():
				_do("reach")
				Snd.at("roar", position, g.cam, 3.0)


## THE SILVER SERPENT: it swims rounds, up and down the narrows, and he is nothing to it. Shot at, or called too close to its ear, it turns round.
func _serpent(dt: float, d: float) -> void:
	var p := g.player
	var chases: bool = g.kit.get("saved") == true and p.position.y > position.y - 200.0      # (CHALLENGER DEEP, the way up: it comes after him, all the way to where the daylight begins)
	if chases and -p.position.y < 1300.0:
		leaves = true
		_go(dt, position + way * 90.0 + Vector3.DOWN * 70.0, t.go[1])
		return
	if chases and act_t < 60.0:
		speed = maxf(speed, minf(p.speed * 0.92, speed + 140.0 * dt))      # (it was lying there with its muscles tight)
	match act:
		"strike":
			gape = move_toward(gape, 1.0 if d < 130.0 else 0.2, dt * 2.6)
			_go(dt, p.position + p.vel * clampf(d / 90.0, 0.0, 1.0), t.go[2] if not chases else p.speed + lerpf(62.0, 26.0, clampf((d - 40.0) / 160.0, 0.0, 1.0)), (1.9 if d > 70.0 else 0.8) * (1.0 if not chases else 1.6))
			if not bitten and shown[0].distance_to(p.position) < 12.5:
				bitten = true
				_bites(38.0)
			if bitten and act_t > 0.8 or act_t > 13.0:
				tries += 1
				_do("roam")
		"shy":
			gape = move_toward(gape, 0.0, dt)
			_go(dt, position + Vector3.DOWN * 120.0 + way * 60.0, t.go[2])
			if act_t > 0.0:
				_do("roam")
		_:
			gape = move_toward(gape, 0.0, dt)
			orbit += dt * 0.20 * side_way             # a screw round the middle of the narrows, up and down
			var o := Trench.here(p.position)
			var deep := clampf(-p.position.y + sin(orbit * 0.33) * 150.0, 5200.0, 8200.0)
			var wide := Trench.wide(deep) * 0.50
			var z := clampf(p.position.z - o.z + sin(orbit) * 210.0, -2100.0, 2100.0)
			var to := o + Vector3(Trench.mid(z, deep) + cos(orbit) * wide, -deep, z)
			if chases:                                # beside him, and then at him again
				to = p.position + p.vel * 0.8 + Vector3(cos(orbit * 4.0), 0.0, sin(orbit * 4.0)) * 60.0
				if act_t > 3.2 and d < 330.0:
					_do("strike")
					Snd.at("roar", position, g.cam, 4.0)
			_go(dt, to, t.go[1] if not chases else p.speed + clampf((d - 90.0) * 0.6, -20.0, 70.0), 1.0 if not chases else 2.6)
			if reach_to(p.position) < 4.0 and calls <= 0.0:      # its side brushes past him
				calls = 1.0
				g.hit_me(9.0, position, true, "the serpent")
				p.position += (p.position - _nearest(p.position)).normalized() * 6.0


func _nearest(at: Vector3) -> Vector3:
	var best := line[0]
	for q in line:
		if q.distance_squared_to(at) < best.distance_squared_to(at):
			best = q
	return best


## May it go for him now? Not while he has just come, not two at once, not when he is safe.
func _may() -> bool:
	return g.state == "fly" and g.kit.deep() and g.safe <= 0.0 and stunned <= 0.0 and not leaves and not g.beasts.somebody_else(self)


func _bites(push: float) -> void:
	Snd.play("chomp", 2.0)
	Snd.rumble(1.0, 1.0, 0.5)
	g.shake = 1.0
	g.hit_me(float(t.bite) * (0.55 if type == "serpent" and g.kit.get("saved") == true else 1.0), position, true, str(t.title).to_lower())
	if g.state == "fly":
		g.player.position += way * push * 0.25
		(g.kit as Diver).shoved(way, push)
	for i in 14:
		g.fx.puff(g.player.position + Fx.anywhere() * 4.0, way * 9.0 + Fx.anywhere() * 9.0, 0.5, randf_range(1.2, 3.0), randf_range(0.7, 1.8), Color(0.84, 0.95, 1.0), 4, 9.0, 1.6)


## The rod on its forehead, and the lamp at the end of it: before its mouth, always a little late.
func _dangle(dt: float) -> void:
	var f := at_share(0.16)
	var s := float(t.size)
	var root := f.origin + f.basis * Vector3(0, 3.1, 0) * s
	var to := f.origin + f.basis * Vector3(1.4 * sin(phase * 0.6), 3.4 + 0.9 * sin(phase * 0.43), -11.0) * s
	lure = to if lure == Vector3.ZERO or dt <= 0.0 else lure.lerp(to, 1.0 - exp(-3.5 * dt))
	var a := root + f.basis * Vector3(0, 7.5, 1.0) * s
	var b := lure + f.basis * Vector3(0, 6.0, 2.5) * s
	for i in JOINTS:
		var k := i / float(JOINTS - 1)
		rod.pts[i] = root.bezier_interpolate(a, b, lure, k)
		rod.ups[i] = f.basis.x
	if visible and fmod(g.fx.now, 0.4) < dt:
		g.fx.light(lure, 46.0, 0.6, false, 1)


# ---------------------------------------------------------------- arms

## Where its ten arms are: trailing, reaching for him, or round him.
func wave_arms(dt: float) -> void:
	var f := at_share(0.0)
	var s := float(t.size)
	var on := way
	var x := f.basis.x
	var y := f.basis.y
	var p := g.player
	var quick := 1.0 - exp(-(2.6 if act in ["roam", "shy"] else 5.5) * dt)
	for a in arms:
		var out: Vector3 = x * cos(a.a) + y * sin(a.a)
		var root := position + on * 0.6 * s + out * 1.5 * s
		var long: float = a.long
		var luck: float = a.luck + phase * 0.55
		var tip := root + (on * (0.80 + 0.10 * sin(luck)) + out * (0.50 + 0.22 * sin(luck * 0.7)) + x * 0.16 * sin(luck * 1.3) + y * 0.16 * cos(luck * 1.1)) * long * 0.80
		if act == "shy":
			tip = root + (on * 0.95 + out * 0.10) * long * 0.92
		elif act == "reach":
			tip = root.lerp(p.position, 0.55) + out * 9.0 if root.distance_to(p.position) > long else p.position + out * 5.0
		var b1 := root + (on * 0.55 + out * 0.60) * long * 0.34
		var b2 := tip - on * long * 0.16 + out * long * (0.20 + 0.06 * sin(luck * 0.9))
		var touch := p.position - on * 5.0 + out * 6.5
		for i in JOINTS:
			var k := i / float(JOINTS - 1)
			var q: Vector3
			if act == "hold":
				var turn_at := 0.46
				if k < turn_at:
					q = root.bezier_interpolate(root + (on * 0.5 + out * 0.8) * 10.0, touch + out * 5.0 - on * 6.0, touch, k / turn_at)
				else:                                 # round and round him
					var w := (k - turn_at) / (1.0 - turn_at)
					var th: float = a.a + w * 6.4 * (1.0 if int(a.a * 5.0) % 2 == 0 else -1.0)
					var r := lerpf(6.5, 5.2, w) + 0.5 * sin(phase * 1.6 + a.a)
					q = p.position + (x * cos(th) + y * sin(th)) * r + on * (-5.0 + 13.0 * w)
			else:
				q = root.bezier_interpolate(b1, b2, tip, k) + (x * sin(luck * 1.5 - k * 5.0) + y * cos(luck * 1.2 - k * 5.0)) * 1.8 * k
			var was: Vector3 = a.pts[i]
			a.pts[i] = q if dt <= 0.0 or was.distance_squared_to(q) > 40000.0 or i == 0 else was.lerp(q, lerpf(1.0, quick, minf(k * 3.0, 1.0)))
			a.ups[i] = out if act != "hold" or k < 0.4 else (a.pts[i] - p.position).normalized()


## It sinks, and its lights go out.
func fall(game: Game, dt: float) -> bool:
	g = game
	dying -= dt
	twirl += dt
	speed = move_toward(speed, 4.0, 14.0 * dt)
	way = way.slerp((way + Vector3.DOWN * 0.8).normalized(), minf(dt * 0.6, 1.0)).normalized()
	position += (way * speed + Vector3.DOWN * 7.0) * dt
	var here := Trench.room(position)
	if here < 3.0:
		position += Trench.away(position) * (3.0 - here)
	_trail()
	act = "roam"
	_paint("glow", clampf(1.0 - twirl / 4.0, 0.0, 1.0))
	if type == "kraken":
		wave_arms(dt)
	show_foe(dt, 0.0)
	if fmod(twirl, 0.16) < dt:
		g.fx.puff(position - way * randf_range(0.0, float(t.long) * 0.6), Fx.anywhere() * 2.0 + Vector3.UP * 3.0, 1.2, 7.0, 2.6, Color(0.30, 0.05, 0.06), 0, 2.0, 0.8)
	return dying <= 0.0
