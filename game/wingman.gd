class_name Wingman
extends Foe
## A plane of ours that flies beside the player and takes orders: GOSHAWK's drones, the fighters that come along with OWL. It sits among everybody else (Game.foes,
## side 0), so its mark, its dot on the maps, its smoke and its fall are like theirs. Here is how it flies: simple paths (Craft.glide), six of them cost next to
## nothing. Whom it goes for, the one who leads them says (flight.gd); by itself it only keeps its place, stays clear of the hills and saves its skin.

const GAIN := 0.55                # how eagerly it goes to its place: so many m/s for every metre
const ROOM := 75.0                # so far it keeps from the ground, trees and roofs ...
const APART := 24.0               # ... and from him and the others
const EYE_S := 0.2                # so often it looks round
const FACES := 900.0              # whoever is after him turns on one of us that is nearer than this
const BOMB := 170.0               # what the bomb under its belly does (Planes: blast)
const HITS := 0.45                # so many of its missiles get there
const AIM_S := 5.0                # so long it takes until a missile has found its target
const MINI_S := 3.0               # small ones find theirs sooner ...
const MINI_HITS := 0.50           # ... and more of them get there
const AGAIN_S := 7.0              # so long beside him until one more is ready; while it fights twice as long
const DROP_H := 430.0             # ... let go from this high above the target
const OUT := Vector3(340, 45, -430)      # drawing their missiles away: so far out to the side and ahead, where he can see them do it

var nr := 1
var job := "place"                # place = beside him, strike = after its prey, bomb = the same with what hangs under it, draw = out to the side, with flares
var guards := false               # it went for this one by itself, because he was after us ...
var gently := false               # ... and only to drive him off: nobody has said anything
var at_side := Vector3.ZERO       # its place: to the right of him, up, back (m)
var mates: Array[Wingman] = []
var go := 200.0                   # how fast it wants to be
var top := -999.0                 # the highest ground on the next stretch
var eye_t := randf() * EYE_S      # (not all of them in the same picture)
var flare_t := 0.0
var flares := 0
var darts := 0                    # missiles left (GOSHAWK's drones: two small ones each)
var again_t := 0.0
var bomb := false
var dropped := false              # it has just let go of it
var tries := 0                    # so often it has flown up to something on the ground for nothing: hills in the way
var line_in := Vector3.ZERO       # ... then it comes along the lowest of all the ways in, and first flies out to where that begins
var out := false


static func call_in(g: Game, what: String, at: Vector3, dir: Vector3, fast_now: float) -> Wingman:
	var w := Wingman.new()
	g.add_child(w)
	w.set_up(what, 0.6)
	w.side = 0
	w.speed = fast_now
	w.position = at
	w.face(dir)
	w.go = fast_now
	w.stock_up()
	w.show_body(0.0, g.fx.now)
	g.foes.append(w)
	return w


func stock_up() -> void:
	hp = full
	soot(0.0)
	flares = t.flares
	darts = t.get("darts", 0)
	bomb = t.has("bay")


## Off for this one.
func strike(f: Foe, by_itself := false, only_drive_off := false) -> void:
	leave()
	prey = f
	guards = by_itself
	gently = only_drive_off
	tries = 0
	line_in = Vector3.ZERO
	out = false
	job = "bomb" if bomb and f.kind in GROUND else "strike"
	rocket_t = maxf(rocket_t, AIM_S if not t.has("mini") else 2.2)


## Back to its place.
func leave() -> void:
	prey = null
	guards = false
	gently = false
	job = "place"


func think(g: Game, dt: float) -> void:
	mode_t -= dt
	rest -= dt
	rocket_t -= dt
	flare_t -= dt
	eye_t -= dt
	if t.has("mini") and darts < int(t.darts):
		again_t += dt if job == "place" else dt * 0.5
		if again_t >= AGAIN_S:
			again_t = 0.0
			darts += 1
	var looks := eye_t <= 0.0
	if looks:
		eye_t = EYE_S
		_look(g)
	if job in ["strike", "bomb"] and (not is_instance_valid(prey) or not (prey as Foe).alive() or (prey as Foe).fled):
		leave()
	if fled:
		go = fast
		aim_at(Vector3(ahead().x, 0.22, ahead().z), 1.5)
	elif mode_t > 0.0 and mode == "jink":
		go = fast
		want = jink
	elif mode_t > 0.0 and mode == "break":
		go = maxf(cruise_speed(), speed)
		aim_at(break_dir, 2.0)
	elif job == "strike":
		_attack(g, dt)
	elif job == "bomb":
		_bomb_run(g, looks)
	elif job == "draw":
		_keep(g, OUT * Vector3(signf(at_side.x), 1, 1))
		_flare_up(g)
	else:
		_keep(g, at_side)
	_over_the_hills()
	cruise = clampf(go, slow, fast)
	boost = false
	brake = false
	glide(dt)
	_keep_apart(g, dt)
	boost = go > fast * 0.8
	thrust = lerpf(thrust, clampf(go / fast, 0.2, 1.0), 1.0 - exp(-3.0 * dt))
	if hp < full * 0.5:
		smoke_t -= dt
		if smoke_t <= 0.0:
			smoke_t = 0.06
			g.fx.puff(position, vel * 0.2 + Fx.anywhere() * 2.0, 1.4, 4.4, 1.2, Color(0.24, 0.23, 0.26), 0, 4.0, 1.2)


func cruise_speed() -> float:
	return float(t.go[1])


# ---------------------------------------------------------------- what it sees

## The ground on its way, missiles that are after it, and whoever sits behind it.
func _look(g: Game) -> void:
	top = -999.0
	if position.y < 2600.0:                           # (no mountain is higher)
		var step := 0.75 if not _dives() else 0.33     # (what lies behind the target is not in its way yet)
		for i in 5:
			var q := position + vel * i * step
			top = maxf(top, g.solid(q.x, q.z))
	if mode_t > 0.0 and mode == "jink":
		return
	for m in g.rockets:
		if not m.mine and not m.lost and m.target == self and m.position.distance_to(position) < 620.0:
			if job != "draw" and flares > 0:
				flares -= 1
				_flash(g, 5)
				m.lost = randf() < 0.75
			if not m.lost:
				_dodge()
			return
	for f in g.foes:
		if f.side == 1 and f.kind == "air" and is_instance_valid(f.prey) and f.prey == self and f.alive():
			var to := position - f.position
			if to.length() < 620.0 and f.ahead().dot(to.normalized()) > 0.95:
				tailed += EYE_S
				if tailed > 1.5:
					_dodge()
				return
	tailed = 0.0


func _dodge() -> void:
	tailed = 0.0
	mode = "jink"
	mode_t = randf_range(1.1, 2.0)
	jink = Vector2([-1.0, 1.0].pick_random(), randf_range(-0.4, 0.7))


func _flash(g: Game, n: int) -> void:
	for i in n:
		g.fx.puff(position + frame.z * 5.0, vel * 0.4 + frame.x * randf_range(-22, 22) + Vector3.DOWN * randf_range(2, 16), 2.0, 1.3, randf_range(1.0, 1.9), Color(1.0, 0.90, 0.65), 3, -12.0, 0.9)
	Snd.at("missile", position, g.cam, -12.0)


## Drawing them away: one flare after another, and a noise nobody can miss.
func _flare_up(g: Game) -> void:
	if flare_t > 0.0:
		return
	flare_t = 0.20
	g.fx.puff(position + frame.z * 4.0, vel * 0.4 + frame.x * randf_range(-26, 26) + Vector3.DOWN * randf_range(0, 14), 6.0, 3.5, randf_range(1.2, 2.0), Color(1.0, 0.90, 0.65), 3, -12.0, 0.9)
	g.fx.puff(position + frame.z * 6.0, vel * 0.2, 2.6, 11.0, 2.2, Color(0.95, 0.95, 0.97), 0, 1.0, 1.0)
	if randf() < 0.25:
		Snd.at("missile", position, g.cam, -12.0)


# ---------------------------------------------------------------- where it flies

## To a place beside him. From far away straight to where he will be; while he is on the ground, or has just lost his plane, round and round over him.
func _keep(g: Game, beside: Vector3) -> void:
	var him := g.player
	if him.wheels or him.speed < slow * 0.85 or not g.state in ["fly", "won", "pickup"]:
		var off := (position - him.position) * Vector3(1, 0, 1)
		var far := maxf(off.length(), 1.0)
		off /= far
		go = cruise_speed() * 0.8
		aim_at(off.cross(Vector3.UP) - off * clampf((far - 620.0) / 400.0, -0.8, 1.6) + Vector3.UP * clampf((him.position.y + 300.0 + 30.0 * nr - position.y) / 400.0, -0.35, 0.5), 2.0)
		return
	var to := him.position + him.frame * beside - position
	var far := to.length()
	if far > 750.0:
		var way := to + him.vel * minf(far / fast, 7.0)
		go = fast
		aim_at(way, 2.4)
		return
	var way := him.vel + (to * GAIN).limit_length(clampf(him.speed * 0.5, 55.0, 170.0) if to.dot(him.ahead()) < 0.0 else 210.0)      # (behind him it hurries)
	go = way.length()
	aim_at(way, 2.6)


## Behind him, and short bursts. Never at something that is falling already (think asks).
func _attack(g: Game, dt: float) -> void:
	var f := prey as Foe
	var low_one := f.kind in GROUND
	var to := Choice.middle(f) - position
	var dist := to.length()
	var lead := to + (f.vel - vel * 0.15) * (dist / 700.0)
	aim_at(lead, 2.8)
	var nose := ahead().dot(lead.normalized())
	go = fast if dist > 1100.0 else clampf(f.vel.length() + (dist - 240.0) * 0.28, slow, fast)
	if low_one and dist < 1500.0:
		go = cruise_speed()
	if out:
		_fly_out(f, 1900.0, 320.0)
		return
	if dist < (110.0 if not low_one else 120.0 + f.box.size.length() * 0.3 + speed * 0.9) or not low_one and dist < 430.0 and to.dot(f.ahead()) < -0.6 * dist:
		mode = "break"
		mode_t = randf_range(1.2, 2.0) if not low_one else 3.6
		if low_one and rest <= 0.0:                   # (not a single round: he never had it in front of him)
			_other_way(f)
		break_dir = (ahead() + frame.x * [-1.1, 1.1].pick_random() + Vector3.UP * randf_range(0.1, 0.6)).normalized()
		burst = 0
		return
	if nose > 0.94 and dist < 650.0 and f.kind == "air":
		f.tailed += dt * 1.7                          # (he notices, and throws himself about as he would before the player: Foe._fighter)
	if burst > 0:
		gap -= dt
		if gap <= 0.0:
			gap = 0.09
			burst -= 1
			_shoot(g, lead.normalized() if nose > 0.97 else ahead())
	elif rest <= 0.0 and nose > 0.984 and dist < 780.0:
		burst = int(t.rounds) * (1 if not low_one else 3)      # (over the ground there is only this one moment)
		gap = 0.0
		rest = float(t.rest) * randf_range(0.8, 1.3)
	if darts > 0 and not gently and rocket_t <= 0.0 and (not low_one or t.has("mini")) and nose > (0.93 if not low_one else 0.96) and dist > (420.0 if not t.has("mini") else 260.0) and dist < 1500.0:
		darts -= 1
		rocket_t = randf_range(6.0, 9.0) if not t.has("mini") else randf_range(MINI_S, MINI_S * 1.6)
		_dart(g, f)


func _shoot(g: Game, dir: Vector3) -> void:
	var s := Shot.new()
	s.pos = position + ahead() * 9.0
	s.by = type
	s.counts = false
	s.vel = (dir + Fx.anywhere() * 0.016).normalized() * 700.0 + vel
	s.life = 1.1
	s.dmg = float(t.bite) * (1.0 if not gently else 0.3)
	s.col = Color(0.6, 0.9, 1.0)
	g.shots.append(s)
	Snd.at("gun2", s.pos, g.cam, -7.0)


func _dart(g: Game, f: Foe) -> void:
	var m := Missile.new()
	m.by = type
	m.target = f
	m.position = position + ahead() * 9.0 + Vector3.DOWN * 2.0
	m.vel = vel
	m.speed = speed + 40.0
	m.turn = 1.8
	m.small = t.get("mini", 1.0)
	if f.kind in GROUND:                              # (that one can't shake it off)
		m.turn = 2.6
	elif randf() > (HITS if not t.has("mini") else MINI_HITS):                                # (he shakes it off: it burns out just short of him)
		m.life = 0.8 * f.position.distance_to(position) / 400.0
	g.add_child(m)
	g.rockets.append(m)
	Snd.at("missile", m.position, g.cam, 0.0)


## Over it at some height, and the guided bomb goes as soon as it can still get there.
func _bomb_run(g: Game, looks: bool) -> void:
	var f := prey as Foe
	if not bomb:
		leave()
		return
	var to := f.position - position
	var flat := Vector2(to.x, to.z).length()
	var high := DROP_H + 220.0 * tries                # (from higher up it falls more steeply, over the hill)
	if flat < 4500.0:                                 # (near already: from the height it has)
		high = clampf(position.y - f.position.y, high, maxf(high, 1200.0))
	go = cruise_speed() if flat < 4700.0 else fast       # (slow in time: faster it would fly over the place where it has to let go)
	if out:
		_fly_out(f, 3900.0, high)
		return
	aim_at(Vector3(to.x, 0, to.z).normalized() + Vector3.UP * clampf((f.position.y + high - position.y) / 700.0, -0.35, 0.35), 2.2)
	if looks and flat < 3200.0 and ahead().dot(Vector3(to.x, 0, to.z).normalized()) > 0.9:
		var end := Bomb.aim(position, vel)
		if Vector2((end[0] as Vector3).x - f.position.x, (end[0] as Vector3).z - f.position.z).length() < 380.0 and float(end[1]) > 2.0 and Bomb.way_free(position, vel, end, f.position):
			_let_go(g, f)
			return
	if flat < 260.0:                                  # over it already: out, and once more
		mode = "break"
		mode_t = 2.0
		break_dir = Vector3(ahead().x, 0.05, ahead().z)
		_other_way(f)


## It didn't work from here. Which way in lies lowest? (After the third time it gives up: whoever sent it hears of it.)
func _other_way(f: Foe) -> void:
	tries += 1
	if tries > 3:
		leave()
		return
	out = true
	var was := line_in
	var least := INF
	for i in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0)
		var worst := -60.0
		for k in range(1, 11):
			var q := f.position - d * 230.0 * k
			worst = maxf(worst, World.solid_y(q.x, q.z) - f.position.y - 46.0 * k)
		worst += 60.0 * maxf(d.dot(was), 0.0)         # (not the same one again)
		if worst < least:
			least = worst
			line_in = d


## To where the run begins.
func _fly_out(f: Foe, far: float, high: float) -> void:
	var to := f.position - line_in * far + Vector3.UP * high - position
	go = cruise_speed() * 1.2
	aim_at(Vector3(to.x, clampf(to.y, -0.4 * to.length(), 0.4 * to.length()), to.z), 2.2)
	if Vector2(to.x, to.z).length() < 950.0:         # (not nearer: it would circle round that place for ever, its turns are that wide)
		out = false


func _let_go(g: Game, f: Foe) -> void:
	bomb = false
	dropped = true
	var b := Bomb.new()
	b.kind = "smart"
	b.blast = BOMB * (0.6 if f.kind == "sea" else 1.0)      # (it takes more than four of them to sink a cruiser)
	b.goal = f
	b.vel = vel
	g.strike.add_child(b)
	b.position = position + Vector3.DOWN * 3.0
	b.basis = att
	b.set_meta("tally", {"hit": false})
	g.strike.drops.append(b)
	g.bombs_out += 1
	Snd.at("release", position, g.cam, 2.0)
	mode = "break"
	mode_t = 3.0
	break_dir = (ahead() + frame.x * [-0.9, 0.9].pick_random() + Vector3.UP * 0.35).normalized()
	leave()


## To shoot at something on the ground it has to go down.
func _dives() -> bool:
	return job == "strike" and mode_t <= 0.0 and is_instance_valid(prey) and (prey as Foe).kind in GROUND


func _over_the_hills() -> void:
	var danger := top + (ROOM if not _dives() else 28.0) - minf(position.y, position.y + vel.y * (1.5 if not _dives() else 1.1))
	if danger <= 0.0:
		return
	var turn := want.x
	aim_at(Vector3(ahead().x, 0, ahead().z).normalized() + Vector3.UP * clampf(0.3 + danger / 110.0, 0.3, 2.2), 3.2)
	want.x = lerpf(want.x, turn, 0.5)


## Gently aside: never through him, or through another one.
func _keep_apart(g: Game, dt: float) -> void:
	if g.player.visible:
		_aside(g.player.position, dt)
	for w in mates:
		if w and w != self:
			_aside(w.position, dt)


func _aside(from: Vector3, dt: float) -> void:
	var off := position - from
	var d := off.length()
	if d < APART:
		position += (off / d if d > 0.1 else frame.x) * (APART - d) * minf(1.4 * dt, 1.0)
