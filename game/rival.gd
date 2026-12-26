class_name Rival
extends Node
## One of their ships that shoots back in earnest: a destroyer (guns, and fans of torpedoes), a cruiser, or BEHEMOTH. She keeps her distance, finds the
## range salvo by salvo the way ours does, and loses it again when her target turns hard or disappears in smoke. Her splashes have a colour of their own.

const KINDS := {
	"destroyer": {"range": 2350.0, "reach": 3500.0, "load": 6.5, "barrels": 3, "dmg": 34.0, "fast": 16.5, "turn": 0.050, "learn": 0.030, "fish": 2, "tough": 1.15},
	"cruiser": {"range": 3250.0, "reach": 4700.0, "load": 11.0, "barrels": 6, "dmg": 60.0, "fast": 14.5, "turn": 0.034, "learn": 0.030, "fish": 0, "tough": 1.9},
	"behemoth": {"range": 3700.0, "reach": 5800.0, "load": 14.0, "barrels": 8, "dmg": 112.0, "fast": 13.5, "turn": 0.026, "learn": 0.028, "fish": 0, "tough": 1.0},
}

var s: SeaFight
var g: Game
var kind := ""
var k: Dictionary
var f: Foe
var hulk: Hulk                    # only BEHEMOTH has turrets of her own
var way := Vector3.FORWARD
var side := 1.0
var it: Foe                       # whom she shoots at
var look_t := 0.0
var fix := 0.0                    # how well she knows the range: 0..1
var bias := 0.0                   # how far she shoots over (or short) while she doesn't
var was := Vector3.ZERO           # its course when she began to count
var load_t := 6.0
var queue: Array = []             # barrels about to fire: [seconds, number]
var fish_left := 0
var fish_t := 9.0
var knows := false                # she has us: said once each time
var foam := 0.0
var burnt := 0


func _init(fight: SeaFight, what: String, at: Vector3, going: Vector3) -> void:
	s = fight
	g = s.g
	kind = what
	k = KINDS[what]
	way = going
	fish_left = k.fish
	f = g.spawn(what, at, going)
	f.position.y = 0.0
	f.mode = "led"
	f.tag = "rival"
	f.speed = k.fast
	f.hp *= float(k.tough)
	f.full = f.hp
	if not f.t.has("box"):                            # (their masts are part of the model: shells went off in the air beside them)
		f.box.size.y *= 0.56
	side = signf((at - s.heart).dot(s.way.cross(Vector3.UP)))
	if what == "behemoth":
		hulk = Hulk.new(what, false)
		f.body.add_child(hulk)
		f.mats.append_array(hulk.mats)


func tick(dt: float) -> bool:
	if not is_instance_valid(f) or not f.alive():
		if kind == "behemoth" and s.last_word == "":
			s.last_word = "sunk"
			g.say("a32")
			g.slowmo = 1.4
			g.world.flash = 0.8
			Snd.play("boom3", 3.0, 0.6)
		return false
	_steer(dt)
	_aim(dt)
	if hulk:
		hulk.tick(dt, g.fx.now)
		var gone := int((1.0 - f.hp / f.full) * 5.0)
		while burnt < mini(gone, 3):                  # one turret after the other falls silent
			var i: int = [3, 0, 2][burnt]
			burnt += 1
			var at := hulk.turrets[i].global_position + Vector3.UP * 5.0
			g.fx.boom(at, 34.0)
			g.bang(at, 1.6)
			g.say_feed("TURRET OUT", Pix.GOLD)
	return true


func _steer(dt: float) -> void:
	var ship: Foe = g.ship.foe
	var near := ship.position if g.ship.afloat() else s.heart
	var off := f.position - near
	off.y = 0.0
	var dist := off.length()
	var leave := s.over() or g.state == "lost"
	var want := s.way
	if leave:
		want = (f.position - s.heart).normalized()
		if kind == "behemoth" and s.last_word == "" and dist > 5200.0:
			s.last_word = "away"
	else:                                             # beside her, a little closer or further as it should be
		var out := s.way.cross(Vector3.UP) * side
		var far := float(k.range) * lerpf(0.42, 1.0, g.veil.murk if g.veil.dim() else 1.0)      # (in fog and at night the fight is at close quarters)
		want = (s.way * 700.0 + out * (far - off.dot(out)) * 0.9 + s.way * clampf((ship.position - f.position).dot(s.way) + 350.0, -500.0, 600.0) * 0.8).normalized()
	want = want.rotated(Vector3.UP, 0.22 * sin(f.twirl * 0.12 + f.pace))
	for i in 5:
		var clear := true
		for d: float in [260.0, 560.0, 900.0]:
			var q := f.position + want * d
			clear = clear and World.land(q.x, q.z) < -9.0
		if clear:
			break
		want = want.rotated(Vector3.UP, 0.5 * side)
	var a := Vector3(f.ahead().x, 0, f.ahead().z).normalized()
	a = a.rotated(Vector3.UP, clampf(a.signed_angle_to(want, Vector3.UP), -float(k.turn) * dt, float(k.turn) * dt)).normalized()
	way = a
	f.speed = move_toward(f.speed, float(k.fast) * (0.55 + 0.45 * f.hp / f.full), dt * 0.5)
	f.vel = a * f.speed
	f.position += f.vel * dt
	f.twirl += dt
	f.position.y = sin(f.twirl * 0.5) * 0.5
	f.frame = Basis.looking_at(a, Vector3.UP)
	f.att = f.frame * Basis(Vector3.BACK, sin(f.twirl * 0.4) * 0.015 + 0.10 * side * pow(1.0 - f.hp / f.full, 3.0))
	foam -= dt
	if foam <= 0.0:
		foam = 0.16
		var half := f.foot.size.z * 0.5
		g.fx.puff(f.position + f.frame.z * half + Vector3.UP * 0.8, f.frame.x * randf_range(-4, 4), f.foot.size.x * 0.25, f.foot.size.x * 0.8, 3.2, Color(0.92, 0.97, 1.0), 4, 0.0, 0.8)
		for e: float in [-1.0, 1.0]:
			g.fx.puff(f.position - f.frame.z * half * 0.86 + f.frame.x * e * 4.0 + Vector3.UP, f.frame.x * e * 9.0 + Vector3.UP * 4.0, 2.0, 7.0, 1.4, Color(0.94, 0.98, 1.0), 4, -5.0, 1.0)
		var hurt := 1.0 - f.hp / f.full
		if hurt > 0.25 and randf() < hurt:
			var p := f.position + f.frame.z * randf_range(-0.3, 0.35) * f.foot.size.z + Vector3.UP * f.foot.size.y * 0.4
			g.fx.puff(p, Vector3(2, 9, 2), 7.0, 26.0, 4.0, Color(0.15, 0.14, 0.16), 0, 8.0, 0.6)
			if randf() < 0.7:
				g.fx.puff(p, Vector3.UP * 8.0, 5.0, 12.0, 0.7, Color.WHITE, 1, 4.0, 1.0)


func _aim(dt: float) -> void:
	look_t -= dt
	if look_t <= 0.0 or not is_instance_valid(it) or not it.alive():
		look_t = 24.0
		var to := s._pick(f.position)
		if g.ship.afloat() and (kind == "behemoth" or randf() < 0.55):
			to = g.ship.foe
		if to != it:
			it = to
			_lose()
	if it == null or s.over():
		return
	var off := it.position - f.position
	var dist := off.length()
	var sees := dist < float(k.reach) * lerpf(1.0, g.veil.murk, 0.35) and not s.hidden(f.position, it.position)
	if not sees:
		if fix > 0.2 and s.hidden(f.position, it.position) and it == g.ship.foe:
			g.say_feed("THEY HAVE LOST US IN THE SMOKE", Pix.GREEN)
		_lose()
	else:
		fix = minf(fix + float(k.learn) * dt * lerpf(0.6, 1.0, g.veil.murk), 1.0)
		var goes := it.ahead()
		if absf(goes.signed_angle_to(was, Vector3.UP)) > 0.42:      # she has turned: the sums are worth nothing now
			if knows and it == g.ship.foe:
				g.say_feed("SHE HAS TO RANGE AGAIN", Pix.GREEN)
			var keep := fix * 0.45
			_lose()
			fix = keep
	if fix > 0.72 and not knows and it == g.ship.foe:
		knows = true
		g.say_feed("THEY HAVE OUR RANGE. TURN", Pix.RED)
		s._once("a27")
	var secs := SeaFight.secs_to(dist)
	var there := it.position + it.vel * secs
	var dir := SeaFight.shot_at(f.position + Vector3.UP * 10.0, there)
	if hulk:
		var l := f.frame.inverse() * dir
		var face := atan2(l.x, -l.z)
		for i in 4:
			if hulk.bears(i, face):
				hulk.train(i, rotate_toward(hulk.faces[i], face, 0.20 * dt), 0.0)
			hulk.turrets[i].get_child(0).rotation.x = move_toward(hulk.turrets[i].get_child(0).rotation.x, 0.0, dt)
	else:
		for n in f.guns:
			var size := n.scale.x
			if absf(n.global_basis.determinant()) > 0.001:
				n.global_basis = Basis(n.global_basis.orthonormalized().slerp(Basis.looking_at(dir, Vector3.UP), 1.0 - exp(-1.5 * dt))).scaled_local(Vector3.ONE * size * float(f.t.size))
	load_t -= dt
	if load_t <= 0.0 and sees:
		load_t = float(k.load) * randf_range(0.9, 1.15)
		var n := int(k.barrels) - burnt * 2
		for i in n:
			queue.append([0.05 + i * randf_range(0.08, 0.16), i])
	for i in range(queue.size() - 1, -1, -1):
		queue[i][0] -= dt
		if queue[i][0] <= 0.0:
			_shoot(int(queue[i][1]))
			queue.remove_at(i)
	if fish_left > 0 and sees and dist < 2700.0:
		fish_t -= dt
		if fish_t <= 0.0:
			fish_t = 34.0
			fish_left -= 1
			_fan(off)


func _lose() -> void:
	fix = 0.0
	knows = false
	bias = randf_range(0.05, 0.11) * [-1.0, 1.0].pick_random()
	was = it.ahead() if it else Vector3.FORWARD


## What the lookout says about her last shell: so far from the target it fell.
func saw(off: float) -> void:
	if off < 330.0:
		fix = minf(fix + 0.035, 1.0)
		bias *= 0.86


func _shoot(i: int) -> void:
	if not is_instance_valid(it):
		return
	var from := f.position + f.frame * Vector3(0, 12, [-0.32, -0.32, -0.22, -0.22, 0.22, 0.22, 0.32, 0.32][i % 8] * f.foot.size.z)
	if hulk:
		var order := [0, 0, 1, 1, 2, 2, 3, 3]
		var live: Array = [0, 1, 2, 3].filter(func(q: int) -> bool: return not q in [3, 0, 2].slice(0, burnt))
		var t: int = order[i % 8] if order[i % 8] in live else live.pick_random()
		from = hulk.mouth(t, i % 2)
	elif not f.guns.is_empty():
		from = f.guns[i % f.guns.size()].global_position + Vector3.UP * 1.5
	var off := it.position - from
	off.y = 0.0
	var dist := off.length()
	var secs := SeaFight.secs_to(dist)
	var along := off.normalized()
	var loose := lerpf(1.7, 0.9, fix) * lerpf(1.35, 0.85, g.skill)
	var at := it.position + it.vel * secs + Vector3.UP * 6.0 + along * (dist * bias * (1.0 - fix) + randfn(0.0, dist * 0.015 * loose)) + along.cross(Vector3.UP) * randfn(0.0, dist * 0.0085 * loose)
	var dir := SeaFight.shot_at(from, at)
	s.fire(from, dir * SeaFight.BIG_FAST, k.dmg, 1, SeaFight.DYES[kind], self)
	var big := 1.0 if kind == "destroyer" else (1.5 if kind == "cruiser" else 2.6)
	g.fx.puff(from, dir * 30.0, 6.0 * big, 12.0 * big, 0.13, Color(1.0, 0.86, 0.6), 5)
	g.fx.light(from, 90.0 * big, 0.25)
	for n in 5:
		g.fx.puff(from + dir * n * 4.0 * big, dir * randf_range(14, 40) + Fx.anywhere() * 6.0, 3.0 * big, 12.0 * big, randf_range(1.0, 2.6), Color(0.52, 0.47, 0.42), 0, 1.0, 1.4)
	Snd.at("gun105" if kind != "behemoth" else "gun16", from, g.cam, 4.0 if kind == "behemoth" else 0.0)


## Five torpedoes side by side, where he will be. To turn towards them is the way out.
func _fan(off: Vector3) -> void:
	var lead := off + it.vel * (off.length() / SeaFight.FAST)
	lead.y = 0.0
	for i in 5:
		s.send_fish(f.position + f.frame.z * (i - 2) * 9.0, lead.normalized().rotated(Vector3.UP, (i - 2) * 0.065))
	g.say_feed("TORPEDOES: FIVE OF THEM", Pix.RED)
	Snd.at("splash", f.position, g.cam, 2.0)
	s._once("a28")
