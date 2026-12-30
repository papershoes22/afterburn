class_name Wounds
extends RefCounted
## What has been shot off the player's plane (game.wounds), and how it flies without it. Every part has a strength of its own besides the hull: wing tips, the outer half of each wing, ailerons, both
## halves of the tail, fins, engines. What is gone is cut away by the shader (wound.gdshaderinc) and flies off as a piece of the same model, so no plane needs a model of it. Craft reads the numbers below
## (area, ail_k, tail_k ...); landing mends everything. Helicopters, OSPREY, the rockets and what lives on the water have only their hull.

const SHARE := {"tip": 0.17, "wing": 0.32, "ail": 0.13, "stab": 0.19, "fin": 0.21, "eng": 0.30}      # how much each can take, of the hull's strength
const SIZE := {"tip": 0.55, "wing": 0.90, "ail": 0.40, "stab": 0.65, "fin": 0.60, "eng": 0.55}       # how often it is hit
const BODY := 1.5                 # ... and how often only the body between them
const TIP := 0.76                 # a wing without its tip ends here (of half the span)
const WING := 0.50                # ... and one that has lost its outer half here, but never inside the tail's span
const TIP_LIFT := 0.16            # so much of one wing's lift goes with it
const WING_LIFT := 0.40
const STUMP_S := 7.0              # so long it smokes where something is missing
const CLIP_S := 0.45              # after a brush with a tree or a roof nobody asks for so long whether the stump touches it, too
const INSIDE := preload("res://inside.gdshader")
const NAMES := {"tip": "WING TIP", "wing": "HALF THE WING", "ail": "AILERON", "stab": "HALF THE TAIL", "fin": "FIN", "eng": "ENGINE"}

var g: Game
var p: Craft
var on := false
var parts := {}                   # name -> {"kind", "side" (-1 left, 0, 1 right), "hp", "full", "at" (model), "gone", "node" (a part that moves: it goes with it), "age"}
var half := 7.0                   # half its span
var tip_in := 5.0                 # where a wing ends without its tip (m) ...
var wing_in := 4.0                # where a wing ends without its outer half
var engines: Array = []            # where each of its engines is: four of them are two parts, but every one gives its own share
var tee := false                  # its tail sits on top of its fin
var last := ""                    # what was hit a moment ago: the next rounds of a burst go there, too
var last_t := -9.0
var clip_t := -9.0
var smoke_t := 0.0
var seen_t := 0.0


func _init(game: Game, craft: Craft) -> void:
	g = game
	p = craft
	var pl := g.plane
	for no: String in ["rotors", "pods", "rocket", "trident", "shuttle", "ship", "sea", "carries"]:
		if pl.has(no):
			return
	on = true
	half = (pl.tips as Vector3).x
	var tail_out := 0.0
	var fins := []
	for i in p.moving.size():
		var m: Dictionary = p.moving[i]
		var box := (m.node as MeshInstance3D).mesh.get_aabb()
		var mid := box.get_center()
		var side := int(signf(mid.x)) if absf(mid.x) > 0.25 else 0
		match m.kind:
			"ail":
				if side != 0 and not parts.has(_n("ail", side)):
					_add("ail", side, mid, m.node)
			"elev":
				if side != 0 and not parts.has(_n("stab", side)):
					_add("stab", side, mid, m.node)
					var q: Dictionary = parts[_n("stab", side)]
					var near := box.position.x if side > 0 else -box.end.x
					var far := box.end.x if side > 0 else -box.position.x
					var front := _front(box, side)
					if front > _most(box) - 0.04 and not _is_wing(box, side, front):      # (else nothing goes but the part that moves)
						q["cut"] = Vector4(near + (far - near) * 0.10, front, mid.y, box.end.z + 0.4)
					tail_out = maxf(tail_out, far)
					q["far"] = far
			"canard":
				if side != 0 and not parts.has(_n("stab", side)):      # (small wings in front do the tail's work)
					_add("stab", side, mid, m.node)
			"rud":
				fins.append([side, box, m.node])
	for f: Array in fins:
		var box: AABB = f[1]
		var side: int = f[0] if fins.size() > 1 else 0
		if parts.has(_n("fin", side)):
			continue
		_add("fin", side, box.get_center(), f[2])
		parts[_n("fin", side)]["cut"] = Vector4(box.position.y + maxf(box.size.y * 0.12, 0.38), _front(box, side), box.get_center().x if side != 0 else 0.0, box.size.x * 0.5 + (0.30 if side != 0 else 0.45))
		var stab: Dictionary = parts.get(_n("stab", side), {})
		if stab.has("cut") and absf(box.get_center().x) > float(stab.far) - 0.7:      # it stands on the end of that half of the tail: gone with it, and what trails behind it as well
			stab["ends"] = true
			stab.cut.w = Models.mesh("%s_b" % pl.id).get_aabb().end.z + 0.5
		if parts.has("stab_l") and (parts.stab_l.at as Vector3).y > box.get_center().y:
			tee = true
	wing_in = clampf(maxf(half * WING, tail_out + 0.12), half * WING, half * 0.66)
	tip_in = half * TIP
	var own: Vector2 = pl.get("torn", Vector2.ZERO)      # (where the usual place would leave a float or half a fin hanging in the air: tools/torn.py)
	tip_in = own.x if own.x > 0.0 else tip_in
	wing_in = own.y if own.y > 0.0 else wing_in
	var back: float = pl.tips.z
	for side: int in [-1, 1]:
		_add("tip", side, Vector3(half * 0.88 * side, pl.tips.y, back))
		_add("wing", side, Vector3(half * 0.55 * side, pl.tips.y * 0.6, back * 0.6))
	engines = _engines()
	for q: Vector3 in engines:
		var side := int(signf(q.x)) if absf(q.x) > 0.25 else 0
		if not parts.has(_n("eng", side)):
			_add("eng", side, q)
	heal()


static func _n(kind: String, side: int) -> String:
	return kind + ("_l" if side < 0 else ("_r" if side > 0 else ""))


func _add(kind: String, side: int, at: Vector3, node: Node3D = null) -> void:
	parts[_n(kind, side)] = {"kind": kind, "side": side, "at": at, "node": node, "hp": 1.0, "full": 1.0, "gone": false, "age": 99.0}


func _engines() -> Array:
	if not (g.plane.flames as Array).is_empty():
		return g.plane.flames
	return p.moving.filter(func(m: Dictionary) -> bool: return m.kind == "prop").map(func(m: Dictionary) -> Vector3: return m.at)


## Is it no tail of its own but the wing's back edge, as on a flying wing? Then the plane goes on beside it, further out.
func _is_wing(box: AABB, side: int, front: float) -> bool:
	var out := (box.end.x if side > 0 else -box.position.x) + 0.5
	var y := box.get_center().y
	var tri := Models.mesh("%s_b" % g.plane.id).get_faces()
	for i in range(0, tri.size(), 3):
		var a := AABB(tri[i], Vector3.ZERO).expand(tri[i + 1]).expand(tri[i + 2])
		if (a.end.x if side > 0 else -a.position.x) > out and a.position.z < box.position.z and a.end.z > lerpf(front, box.position.z, 0.5) and a.position.y < y + 0.9 and a.end.y > y - 0.9:
			return true
	return false


## ... and no further forward than this: there the wing begins.
static func _most(box: AABB) -> float:
	return box.position.z - box.size.z * 2.6


## Where a tail surface begins, in front of the part of it that moves: forward from there as long as there is something of the plane beside its body at that height.
func _front(box: AABB, side: int) -> float:
	var lies := box.size.x > box.size.y               # a tail lies, a fin stands
	var lo := box.position + box.size * 0.35
	var hi := box.end - box.size * 0.10
	if lies and side < 0:
		lo.x = box.position.x + box.size.x * 0.10
		hi.x = box.end.x - box.size.x * 0.35
	var spans := []
	var tri := Models.mesh("%s_b" % g.plane.id).get_faces()
	for i in range(0, tri.size(), 3):
		var a := AABB(tri[i], Vector3.ZERO).expand(tri[i + 1]).expand(tri[i + 2])
		if a.end.x < lo.x or a.position.x > hi.x or a.end.y < lo.y - (0.35 if lies else 0.0) or a.position.y > hi.y + (0.35 if lies else 0.0) or a.size.x > half * 0.9:
			continue
		spans.append(Vector2(a.position.z, a.end.z))
	var z := box.position.z
	var most := _most(box)
	for n in 12:
		var was := z
		for q: Vector2 in spans:
			if q.x < z and q.y > z - 0.12:
				z = maxf(q.x, most)
		if z == was:
			break
	return z - 0.05


# ---------------------------------------------------------------- whole again, and hit

func heal() -> void:
	last = ""
	for n: String in parts:
		var q: Dictionary = parts[n]
		q.full = float(g.plane.hull) * float(SHARE[q.kind])
		q.hp = q.full
		q.gone = false
		q.age = 99.0
		if q.node:
			(q.node as Node3D).visible = true
	_show()
	_reckon()


## A bit of repair in flight (Stage.heal): what still hangs on gets stronger, what is gone stays gone.
func patch(share: float) -> void:
	for q: Dictionary in parts.values():
		if not q.gone:
			q.hp = minf(float(q.hp) + share * float(q.full), q.full)


func hurt() -> bool:
	return parts.values().any(func(q: Dictionary) -> bool: return q.hp < q.full * 0.70)


func lost() -> int:
	return parts.values().filter(func(q: Dictionary) -> bool: return q.gone).size()


func _is_gone(n: String) -> bool:
	return parts.has(n) and parts[n].gone


## The plane has been hit from there. What the hull loses is reckoned elsewhere (Game.hit_me); here: which part it was.
func hit(dmg: float, from: Vector3) -> void:
	if not on:
		return
	var many := 1 if dmg < 14.0 else 2                # a missile takes more than one
	for i in many:
		var n := _where(from)
		if n == "":
			continue
		last = n
		last_t = g.clock
		var q: Dictionary = parts[n]
		q.hp = float(q.hp) - dmg * (1.0 if many == 1 else 0.8)
		if q.hp <= 0.0:
			lose(n)
		if g.state != "fly":
			return
	_reckon()


func _where(from: Vector3) -> String:
	if last != "" and not parts[last].gone and g.clock - last_t < 0.6 and randf() < 0.62:
		return last
	var way := p.att.inverse() * (from - p.position).normalized()
	var all := BODY
	var odds := {}
	for n: String in parts:
		var q: Dictionary = parts[n]
		if q.gone or q.kind == "wing" and not _is_gone(_n("tip", q.side)) and randf() < 0.5:      # (first the tip, mostly)
			continue
		var k := float(SIZE[q.kind]) * (1.0 + 1.2 * maxf(way.dot((q.at as Vector3).normalized()), 0.0))
		odds[n] = k
		all += k
	var x := randf() * all
	for n: String in odds:
		x -= float(odds[n])
		if x < 0.0:
			return n
	return ""


## It comes off. quiet: only that it is so (a wreck that looks like the plane did).
func lose(n: String) -> void:
	var q: Dictionary = parts[n]
	if q.gone:
		return
	var with := [n]
	if q.kind == "wing":                              # with everything that hangs on it
		with.append_array([_n("tip", q.side), _n("ail", q.side)])
		if engines.all(func(e: Vector3) -> bool: return e.x * float(q.side) < 0.25 or e.x * float(q.side) > wing_in):
			with.append(_n("eng", q.side))
		for n_out: String in [_n("fin", q.side), _n("stab", q.side)]:      # (BLACKBIRD's fins stand on its engines, out there)
			if parts.has(n_out) and absf((parts[n_out].at as Vector3).x) > wing_in + 0.2:
				with.append(n_out)
	elif q.kind == "stab" and q.get("ends", false):
		with.append(_n("fin", q.side))
	elif q.kind == "fin" and tee:
		with.append_array(["stab_l", "stab_r"])
	if q.kind != "eng":
		_flies_off(q)
	for w: String in with:
		if parts.has(w) and not parts[w].gone:
			parts[w].gone = true
			parts[w].hp = 0.0
			parts[w].age = 0.0
			if parts[w].node:
				(parts[w].node as Node3D).visible = false
	_show()
	_reckon()
	var side := "" if int(q.side) == 0 else ("LEFT " if int(q.side) < 0 else "RIGHT ")
	g.say_feed("%s%s %s" % [side, NAMES[q.kind], "GONE" if q.kind != "eng" else "DEAD"], Pix.RED)
	if p.eng_k <= 0.0 and (q.kind == "eng" or q.kind == "wing"):
		g.say_feed("NO ENGINE: GLIDE TO A RUNWAY OR EJECT", Pix.GOLD)
	elif p.tail_k <= 0.0 and q.kind in ["stab", "fin"] and not Snd.easy():
		g.say_feed("NO TAIL: MORE THROTTLE CLIMBS, LESS SINKS", Pix.GOLD)
	Snd.play("rip" if q.kind != "eng" else "boom1", 1.0, randf_range(0.85, 1.1))
	Snd.rumble(0.9, 1.0, 0.35)
	g.shake = maxf(g.shake, 0.6)
	var at := _place(q.at)
	g.fx.sparks(at, 16, 45.0, p.vel * 0.8)
	if q.kind == "eng":
		g.fx.boom(at, 5.0, p.vel * 0.8)
	p.rates.z += -float(q.side) * {"tip": 0.8, "wing": 2.2}.get(q.kind, 0.0)      # (it drops that way)
	if _is_gone("wing_l") and _is_gone("wing_r"):
		g._smash(p.position, false, "both wings gone")


func _place(at: Vector3) -> Vector3:
	return p.position + p.pose() * (at * float(g.plane.size))


# ---------------------------------------------------------------- to look at

## What the shader has to leave out.
func _cuts() -> Dictionary:
	var w := Vector4(1000.0, 1000.0, 0.0, 1.0 if lost() > 0 else 0.0)
	for side: int in [-1, 1]:
		var x := wing_in if _is_gone(_n("wing", side)) else (tip_in if _is_gone(_n("tip", side)) else 1000.0)
		if side < 0:
			w.x = x
		else:
			w.y = x
	var out := {"lost_w": w, "lost_l": Vector4.ZERO, "lost_r": Vector4.ZERO, "lost_f": Vector4.ZERO}
	for n: String in ["stab_l", "stab_r"]:
		if _is_gone(n) and parts[n].has("cut"):
			out["lost_l" if n == "stab_l" else "lost_r"] = parts[n].cut
	var fins := ["fin", "fin_l", "fin_r"].filter(func(n: String) -> bool: return _is_gone(n))
	if fins.size() == 1:
		out.lost_f = parts[fins[0]].cut
	elif fins.size() == 2:                            # both: one cut for the two
		var c: Vector4 = parts[fins[0]].cut
		out.lost_f = Vector4(c.x, c.y, c.z, c.w + 10.0)
	return out


func _show() -> void:
	dress(p.mats, _cuts())
	if not (g.plane.flames as Array).is_empty():
		for i in mini(p.flames.size(), engines.size()):
			p.flames[i].visible = not _is_dead(engines[i])
	for m: Dictionary in p.moving:
		if m.kind == "prop":
			m["dead"] = _is_dead(m.at)
	var sm := g.shade.material_override as ShaderMaterial if g.shade else null
	if sm:
		dress([sm], _cuts(), false)


## The hollow of a wing drawn once while the flight begins, where nobody sees it: else the picture stands still when the first piece comes off, because the graphics chip has never had that shader.
static func warm_up(game: Game) -> void:
	var speck := MeshInstance3D.new()
	speck.mesh = Models.mesh("viper")
	var m := ShaderMaterial.new()
	m.shader = INSIDE       # (nothing is missing on it, so it leaves out every point)
	speck.material_override = m
	speck.layers = 1 | SunCam.LAYER
	speck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	speck.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	game.add_child(speck)
	game.get_tree().create_timer(0.6).timeout.connect(speck.queue_free)
	if Snd.me:
		Snd.me._stream("rip")


## Tells these materials what is missing, and hangs the hollow of the wing on them.
static func dress(mats: Array, cuts: Dictionary, hollow := true) -> void:
	var torn: bool = (cuts.lost_w as Vector4).w > 0.5
	for m: ShaderMaterial in mats:
		if m.shader.resource_path.ends_with("rotor.gdshader"):
			continue
		var end := m
		for one: ShaderMaterial in [m, m.next_pass]:
			if one:
				end = one
				for k: String in cuts:
					one.set_shader_parameter(k, cuts[k])
		if not hollow:
			continue
		var has: bool = end.shader.resource_path.ends_with("inside.gdshader")
		if torn and not has and end.next_pass == null:
			var i := ShaderMaterial.new()
			i.shader = INSIDE
			end.next_pass = i
		var last_one := end.next_pass as ShaderMaterial if not has else end
		if last_one:
			for k: String in cuts:
				last_one.set_shader_parameter(k, cuts[k])


## The same model, only the missing piece of it, tumbling away.
func _flies_off(q: Dictionary) -> void:
	var cuts := {"lost_w": Vector4(1000.0, 1000.0, 1.0, 1.0), "lost_l": Vector4.ZERO, "lost_r": Vector4.ZERO, "lost_f": Vector4.ZERO}
	var part: String = g.plane.id
	match q.kind:
		"tip", "wing":
			var x := tip_in if q.kind == "tip" else wing_in
			cuts.lost_w = Vector4(x if int(q.side) < 0 else 1000.0, x if int(q.side) > 0 else 1000.0, 1.0, 1.0)
		"stab":
			if q.has("cut"):
				cuts["lost_l" if int(q.side) < 0 else "lost_r"] = q.cut
		"fin":
			cuts.lost_f = q.cut
	if q.kind == "ail" or q.kind == "stab" and not q.has("cut"):      # it is a part of its own already
		part = ""
	let_fly(g, part, float(g.plane.size), q.at, p, cuts, (q.node as MeshInstance3D).mesh if part == "" else null)


static func let_fly(game: Game, part: String, size: float, at: Vector3, from: Craft, cuts: Dictionary, own: Mesh = null) -> void:
	var n := Node3D.new()
	var m := Models.make(part if own == null else str(game.plane.id), size)
	if own:
		m.mesh = own
	else:
		dress([m.material_override], cuts)
	m.position = -at * size
	n.add_child(m)
	game.add_child(n)
	n.position = from.position + from.pose() * (at * size)
	n.basis = from.pose()
	var out := (from.pose() * Vector3(signf(at.x), 0.4, 0.6)).normalized()
	game.bits.append([n, from.vel * randf_range(0.62, 0.8) + out * randf_range(8.0, 20.0), Fx.anywhere() * randf_range(4.0, 9.0), 0.0])


# ---------------------------------------------------------------- how it flies now

func _reckon() -> void:
	p.torn = lost() > 0
	var l := Vector2.ONE
	for side: int in [-1, 1]:
		var k := 1.0
		if _is_gone(_n("wing", side)):
			k = 1.0 - WING_LIFT
		elif _is_gone(_n("tip", side)):
			k = 1.0 - TIP_LIFT
		elif parts.has(_n("wing", side)) and parts[_n("wing", side)].hp < parts[_n("wing", side)].full * 0.5:      # full of holes
			k = 0.95
		if side < 0:
			l.x = k
		else:
			l.y = k
	p.area = l
	p.ail_k = _left("ail") * (0.5 + 0.25 * (l.x + l.y))
	p.tail_k = _left("stab")
	if not parts.has("stab_l") and not parts.has("stab"):      # no tail: the ailerons do its work as well
		p.tail_k = 0.35 + 0.65 * _left("ail")
	p.fin_k = _left("fin")
	p.eng_k = 1.0
	p.eng_side = 0.0
	for e: Vector3 in engines:
		if _is_dead(e):
			p.eng_k -= 1.0 / engines.size()
			p.eng_side += (signf(e.x) if absf(e.x) > 0.25 else 0.0) * 2.0 / engines.size()
	p.rough = 0.22 * lost()


## This engine: shot dead, or gone with the wing it hung on.
func _is_dead(e: Vector3) -> bool:
	var side := int(signf(e.x)) if absf(e.x) > 0.25 else 0
	return _is_gone(_n("eng", side)) or side != 0 and _is_gone(_n("wing", side)) and absf(e.x) > wing_in


## How much of this kind there still is, 0 to 1.
func _left(kind: String) -> float:
	var all := 0.0
	var good := 0.0
	for n: String in parts:
		if parts[n].kind == kind:
			all += 1.0
			good += 0.0 if parts[n].gone else 1.0
	return good / all if all > 0.0 else 1.0


## Where a wing ends now (of its half span): the ground asks.
func reach(side: int) -> float:
	return wing_in / half if _is_gone(_n("wing", side)) else (tip_in / half if _is_gone(_n("tip", side)) else 1.0)


## A wing tip has touched a tree, a roof or a hill there. True: that cost the tip, or half the wing, and it flies on. False: more of the plane is in the way than that.
func clips(side: int, at: Vector3) -> bool:
	if not on:
		return false
	if g.clock - clip_t < CLIP_S:
		return true
	var n := _n("tip", side) if not _is_gone(_n("tip", side)) else _n("wing", side)
	if _is_gone(n):
		return false
	for t: float in [0.0, 0.12, 0.25]:                # is the way free for its body?
		var q := p.position + p.vel * t
		if q.y - 2.4 * float(g.plane.size) < World.roof_y(q.x, q.z) or g._in_a_building(q) or g.town.inside(q) != null:
			return false
	clip_t = g.clock
	lose(n)
	if g.state != "fly":
		return true
	g.fx.dust(at, 9.0)
	g.fx.debris(at, 10, 24.0, 1.2, Color(0.42, 0.40, 0.36), Vector3(3, 2, 3))
	Snd.play("crash", -7.0, 1.2)
	p.rates.y += float(side) * -0.5
	g.hit_me(float(g.plane.hull) * 0.10, at, true, "a wing in the trees")
	return true


## Too fast or too hard (full real): what goes first is what sticks out into the wind.
func strained() -> bool:
	if not on:
		return false
	var all := ["ail_l", "ail_r", "stab_l", "stab_r", "tip_l", "tip_r"].filter(func(n: String) -> bool: return parts.has(n) and not parts[n].gone)
	if lost() >= 2 or all.is_empty():
		return false
	lose(all.pick_random())
	return true


func tick(dt: float) -> void:
	if not on or not p.torn or g.state != "fly":
		return
	seen_t += dt
	smoke_t -= dt
	var puffs := smoke_t <= 0.0
	if puffs:
		smoke_t = 0.05
	for n: String in parts:
		var q: Dictionary = parts[n]
		if not q.gone:
			continue
		q.age = float(q.age) + dt
		if not puffs:
			continue
		if q.kind == "eng":                           # it burns for a while, and smokes all the way home
			var at := _place(q.at)
			g.fx.puff(at, p.vel * 0.25 + Fx.anywhere() * 2.0, 1.2, 4.6, 1.3, Color(0.10, 0.09, 0.10), 0, 3.0, 1.4)
			if float(q.age) < 5.0:
				g.fx.puff(at, p.vel * 0.5, 1.2, 2.4, 0.35, Color.WHITE, 1, 1.0, 1.0)
		elif q.kind in ["tip", "wing"] and float(q.age) < STUMP_S and not (q.kind == "tip" and _is_gone(_n("wing", q.side))):      # fuel out of the torn wing, a white thread
			var x := (wing_in if q.kind == "wing" else tip_in) * float(q.side)
			g.fx.puff(_place(Vector3(x, (q.at as Vector3).y, (q.at as Vector3).z)), p.vel * 0.12 + Fx.anywhere() * 1.0, 0.5, 2.2, 0.9, Color(0.86, 0.87, 0.90), 0, 0.5, 1.6)


# ---------------------------------------------------------------- the small picture of it beside the hull's bar

func draw(c: Control, at: Vector2) -> void:
	if not on or not hurt():
		return
	Pix.panel(c, Rect2(at, Vector2(27, 24)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	var o := at + Vector2(13, 2)
	c.draw_rect(Rect2(o.x - 1, o.y, 3, 19), Pix.DIM)
	for q: Array in [["tip", 8, 9, 4, 2], ["wing", 2, 7, 6, 3], ["ail", 4, 11, 5, 1], ["stab", 2, 16, 4, 2]]:
		for side: int in [-1, 1]:
			var n := _n(q[0], side)
			if parts.has(n):
				c.draw_rect(Rect2(o.x + (int(q[1]) if side > 0 else -int(q[1]) - int(q[3]) + 1), o.y + int(q[2]), q[3], q[4]), _colour(parts[n]))
	for n: String in ["fin", "fin_l", "fin_r"]:
		if parts.has(n):
			c.draw_rect(Rect2(o.x + 2 * int(parts[n].side), o.y + 13, 1, 5), _colour(parts[n]))
	for n: String in ["eng", "eng_l", "eng_r"]:
		if parts.has(n):
			c.draw_rect(Rect2(o.x + 2 * int(parts[n].side), o.y + 19, 1, 2), _colour(parts[n]))


func _colour(q: Dictionary) -> Color:
	if q.gone:
		return Color(0.36, 0.05, 0.05) if float(q.age) > 3.0 or fmod(float(q.age), 0.4) < 0.2 else Pix.RED
	var k := float(q.hp) / float(q.full)
	return Pix.RED if k < 0.35 else (Pix.GOLD if k < 0.70 else Pix.DIM)


# ---------------------------------------------------------------- everybody else

## An enemy's fighter or bomber that goes down leaves a wing behind, mostly. at_once: only the tip, and it flies on.
static func rip(game: Game, f: Foe, tip := false) -> void:
	if f.has_meta("torn") and tip or f.type == "heli" or f.mats.is_empty() or f.body.get_child_count() == 0:
		return
	var mesh := f.body.get_child(0) as MeshInstance3D
	if mesh == null:
		return
	var span := mesh.mesh.get_aabb().end.x
	var side := -1 if randf() < 0.5 else 1
	var x := span * (randf_range(0.34, 0.55) if not tip else 0.78)
	var cuts := {"lost_w": Vector4(x if side < 0 else 1000.0, x if side > 0 else 1000.0, 0.0, 1.0), "lost_l": Vector4.ZERO, "lost_r": Vector4.ZERO, "lost_f": Vector4.ZERO}
	f.set_meta("torn", true)
	dress(f.mats, cuts)
	var away := cuts.duplicate()
	away.lost_w = Vector4(cuts.lost_w.x, cuts.lost_w.y, 1.0, 1.0)
	let_fly(game, str(f.t.part), float(f.t.size), Vector3((x + span) * 0.5 * side, 0.0, mesh.mesh.get_aabb().get_center().z), f, away)
